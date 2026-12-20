-- 123: the chip economy, made to add up (a casino table, not two ledgers).
--
-- Live defect (2026-12-20). Three things disagreed with each other:
--   * withdraw_casino_chips only RESERVED points (balance never moved),
--     and "available" was balance - last_scan - taken_since, so a
--     cash-out made you look broke.
--   * record_member_scan settled `scanned - ONE withdrawal row` (an
--     unordered single row, not the sum), and a re-scan after a top-up
--     updated the scan row but posted no transaction at all.
--   * a member who cashed out had no way to take chips again.
-- (121 also rebuilt the function from 070's pre-074 body and lost the
-- entitlement math in the process.)
--
-- One rule, matching what the UI already promises ("120 in your hand.
-- 80 stays in the bank"):
--
--   points_balance  = the BANK. Money on the table is not in it.
--   take chips X    = bank -= X; hand += X.      (a reservation row)
--   hand            = sum of withdrawals since the last cash-out.
--   cash out C      = bank += C;               (the stack is back)
--                     season += C - hand.      (profit of this hand)
--   rescan C'       = bank += C' - C; season += C' - C.
--   never scanned   = finalize forfeits the open hand: season -= hand.
--
-- So take 200 -> cash out 240 -> take 100 -> cash out 150 leaves
-- the bank at 290 (+90 for the night), and the season agrees.

begin;

-- ---------------------------------------------------------------------
-- 1. record_member_scan — a cash-out settles the hand
-- ---------------------------------------------------------------------
create or replace function public.record_member_scan(
  p_session_id uuid,
  p_vision_amount_points bigint,
  p_vision_snapshot jsonb default '{}'::jsonb,
  p_member_id uuid default null
)
returns boolean
language plpgsql
security definer
as $function$
declare
  v_caller uuid := public.current_user_id();
  v_is_service boolean := current_setting('role', true) = 'service_role';
  v_member uuid;
  v_room_id uuid;
  v_provider text;
  v_host uuid;
  v_snapshot_source text;
  v_existing_id uuid;
  v_prev_value bigint;
  v_prev_at timestamptz;
  v_taken bigint;
  v_balance_delta bigint;
  v_season_delta bigint;
  v_detection_source text;
  v_confidence double precision;
begin
  -- Who is being counted? Service records for anyone; a host may
  -- record for a member (the manual carve-out); anyone else records
  -- only themselves.
  if v_is_service then
    if p_member_id is null then
      raise exception 'Service role must pass p_member_id' using errcode = '42501';
    end if;
    v_member := p_member_id;
  else
    if v_caller is null then
      raise exception 'Not authenticated' using errcode = '42501';
    end if;
    v_member := coalesce(p_member_id, v_caller);
  end if;

  select e.room_id into v_room_id
    from public.events e where e.id = p_session_id;
  if v_room_id is null then
    raise exception 'Session not found' using errcode = 'P0002';
  end if;

  if not v_is_service and v_member <> v_caller then
    if not exists (
      select 1 from public.rooms r
       where r.id = v_room_id
         and (r.created_by = v_caller or public.is_room_host(r.id, v_caller))
    ) then
      raise exception 'Not authorized to record for this member' using errcode = '42501';
    end if;
  end if;

  -- 121 — a host never types a host's count.
  if not v_is_service
     and coalesce(p_vision_snapshot->>'source', '') = 'manual'
     and exists (
       select 1 from public.room_memberships h
        where h.room_id = v_room_id and h.user_id = v_member
          and h.role = 'host' and h.membership_status = 'active'
     ) then
    raise exception 'A host''s count has to come from the camera' using errcode = '42501';
  end if;

  -- Hosted-vision rooms: member-role counting is closed (070).
  if not v_is_service then
    select crc.vision_provider, r.created_by into v_provider, v_host
      from public.events e
      join public.rooms r on r.id = e.room_id
      left join public.casino_room_config crc on crc.room_id = e.room_id
      where e.id = p_session_id;
    if v_provider = 'minimax_vision' then
      v_snapshot_source := coalesce(p_vision_snapshot->>'source', '');
      if v_host is distinct from v_caller or v_snapshot_source <> 'manual' then
        raise exception 'Member counting is closed for this room: scans are recorded by the hosted vision service' using errcode = '42501';
      end if;
    end if;
  end if;

  -- You can only cash out a hand you actually took.
  if not exists (
    select 1 from public.casino_withdrawals cw
     where cw.session_id = p_session_id and cw.member_id = v_member
  ) then
    raise exception 'You have not taken chips in this session' using errcode = 'P0002';
  end if;

  v_detection_source := coalesce(p_vision_snapshot->>'source', 'on_device');
  v_confidence := (p_vision_snapshot->>'confidence_avg')::double precision;

  select cs.id, cs.vision_amount_points, cs.recorded_at
    into v_existing_id, v_prev_value, v_prev_at
    from public.casino_scans cs
    where cs.session_id = p_session_id and cs.member_id = v_member;

  -- The hand: chips taken since the last cash-out (all of them if
  -- this is the first).
  select coalesce(sum(cw.points_withdrawn), 0) into v_taken
    from public.casino_withdrawals cw
    where cw.session_id = p_session_id
      and cw.member_id = v_member
      and cw.withdrawn_at >= coalesce(v_prev_at, '-infinity'::timestamptz);

  if v_existing_id is not null and v_taken = 0 then
    -- Rescan of the stack already settled: only the difference moves.
    v_balance_delta := p_vision_amount_points - v_prev_value;
    v_season_delta := v_balance_delta;
  else
    -- Fresh cash-out: the stack comes back to the bank; the profit
    -- (stack - hand) goes to the season.
    v_balance_delta := p_vision_amount_points;
    v_season_delta := p_vision_amount_points - v_taken;
  end if;

  if v_existing_id is null then
    insert into public.casino_scans (
      session_id, room_id, member_id,
      vision_amount_points, vision_snapshot,
      detection_source, confidence_avg,
      did_not_scan, recorded_at
    )
    values (
      p_session_id, v_room_id, v_member,
      p_vision_amount_points, p_vision_snapshot,
      v_detection_source, v_confidence,
      false, clock_timestamp()
    );
  else
    update public.casino_scans
      set vision_amount_points = p_vision_amount_points,
          vision_snapshot = p_vision_snapshot,
          detection_source = v_detection_source,
          confidence_avg = v_confidence,
          recorded_at = clock_timestamp()
      where id = v_existing_id;
  end if;

  if v_balance_delta <> 0 or v_season_delta <> 0 then
    insert into public.transactions (
      room_id, session_id, member_id, kind, amount_points, meta, created_by
    )
    values (
      v_room_id, p_session_id, v_member, 'casino_settlement', v_season_delta,
      jsonb_build_object(
        'vision_snapshot', p_vision_snapshot,
        'hand', v_taken,
        'scanned_value', p_vision_amount_points,
        'balance_delta', v_balance_delta
      ),
      v_member
    );

    update public.room_memberships
      set points_balance = points_balance + v_balance_delta,
          season_score   = season_score   + v_season_delta
      where user_id = v_member and room_id = v_room_id;
  end if;

  return true;
end;
$function$;

grant execute on function public.record_member_scan(uuid, bigint, jsonb, uuid)
  to authenticated, service_role;

-- ---------------------------------------------------------------------
-- 2. withdraw_casino_chips — a buy-in moves the money out of the bank
-- ---------------------------------------------------------------------
create or replace function public.withdraw_casino_chips(
  p_session_id uuid,
  p_member_id uuid,
  p_points integer
)
returns table(
  id uuid, session_id uuid, member_id uuid,
  points_withdrawn bigint, withdrawn_at timestamptz, withdrawn_by uuid
)
language plpgsql
security definer
set search_path = public
as $function$
declare
  v_caller uuid := public.current_user_id();
  v_room_id uuid;
  v_bank bigint;
begin
  if v_caller is null then
    raise exception 'Not authenticated' using errcode = '42501';
  end if;

  if p_points is null or p_points <= 0 then
    raise exception 'Points must be positive' using errcode = '23514';
  end if;

  select e.room_id into v_room_id
    from public.events e where e.id = p_session_id;
  if v_room_id is null then
    raise exception 'Session not found' using errcode = 'P0002';
  end if;

  if v_caller <> p_member_id
     and not exists (
       select 1 from public.rooms r
        where r.id = v_room_id
          and (r.created_by = v_caller or public.is_room_host(r.id, v_caller))
     ) then
    raise exception 'Not authorized to withdraw for this member' using errcode = '42501';
  end if;

  select m.points_balance into v_bank
    from public.room_memberships m
    where m.user_id = p_member_id and m.room_id = v_room_id;
  if v_bank is null then
    raise exception 'Member is not in the event room' using errcode = 'P0002';
  end if;
  if v_bank < p_points then
    raise exception 'Not enough in the bank' using errcode = '23514';
  end if;

  update public.room_memberships
    set points_balance = points_balance - p_points
    where user_id = p_member_id and room_id = v_room_id;

  insert into public.transactions (room_id, session_id, member_id, kind, amount_points, created_by)
  values (v_room_id, p_session_id, p_member_id, 'casino_withdrawal', -p_points, v_caller);

  insert into public.casino_withdrawals (session_id, member_id, points_withdrawn, withdrawn_by, withdrawn_at)
  values (p_session_id, p_member_id, p_points, v_caller, clock_timestamp());

  return query
    select cw.id, cw.session_id, cw.member_id, cw.points_withdrawn, cw.withdrawn_at, cw.withdrawn_by
    from public.casino_withdrawals cw
    where cw.session_id = p_session_id and cw.member_id = p_member_id
    order by cw.withdrawn_at desc
    limit 1;
end;
$function$;

-- ---------------------------------------------------------------------
-- 3. finalize — a hand nobody cashed in is lost
-- ---------------------------------------------------------------------
create or replace function public.finalize_casino_session(p_session_id uuid)
returns integer
language plpgsql
volatile
security definer
set search_path = public
as $function$
declare
  v_caller uuid := public.current_user_id();
  v_room_id uuid;
  v_forfeited integer := 0;
  v_member uuid;
  v_taken bigint;
  v_has_scan boolean;
begin
  if v_caller is null then
    raise exception 'Not authenticated' using errcode = '42501';
  end if;

  select e.room_id into v_room_id
    from public.events e where e.id = p_session_id;
  if v_room_id is null then
    raise exception 'Session not found' using errcode = 'P0002';
  end if;

  if not exists (select 1 from public.rooms r
                 where r.id = v_room_id and (r.created_by = v_caller OR public.is_room_host(r.id, v_caller))) then
    raise exception 'Only the room host can finalize the session' using errcode = '42501';
  end if;

  for v_member in
    select distinct cw.member_id
      from public.casino_withdrawals cw
     where cw.session_id = p_session_id
  loop
    -- The hand left on the table: withdrawals since the last cash-out.
    select coalesce(sum(cw.points_withdrawn), 0) into v_taken
      from public.casino_withdrawals cw
      where cw.session_id = p_session_id
        and cw.member_id = v_member
        and cw.withdrawn_at >= coalesce((
          select cs.recorded_at from public.casino_scans cs
           where cs.session_id = p_session_id and cs.member_id = v_member
        ), '-infinity'::timestamptz);
    continue when v_taken <= 0;

    select exists (
      select 1 from public.casino_scans cs
       where cs.session_id = p_session_id and cs.member_id = v_member
    ) into v_has_scan;

    if not v_has_scan then
      insert into public.casino_scans (
        session_id, room_id, member_id,
        vision_amount_points, vision_snapshot,
        detection_source, confidence_avg,
        did_not_scan, recorded_at, finalized_at
      )
      values (
        p_session_id, v_room_id, v_member,
        0, '{"source":"did_not_scan"}'::jsonb,
        'did_not_scan', 0.0,
        true, now(), now()
      );
    end if;

    -- The money already left the bank when they took the chips; the
    -- loss is the profit line for the night.
    insert into public.transactions (
      room_id, session_id, member_id, kind, amount_points, meta, created_by
    )
    values (
      v_room_id, p_session_id, v_member, 'casino_settlement', -v_taken,
      jsonb_build_object('source', 'did_not_scan', 'forfeited', v_taken),
      v_caller
    );

    update public.room_memberships
      set season_score = season_score - v_taken
      where user_id = v_member and room_id = v_room_id;

    v_forfeited := v_forfeited + 1;
  end loop;

  update public.casino_scans
    set finalized_at = coalesce(finalized_at, now())
    where session_id = p_session_id;

  return v_forfeited;
end;
$function$;

grant execute on function public.finalize_casino_session(uuid) to authenticated;

-- ---------------------------------------------------------------------
-- 4. get_event_working_hands — the hand is chips ON the table
-- ---------------------------------------------------------------------
drop function if exists public.get_event_working_hands(uuid);
create function public.get_event_working_hands(p_event_id uuid)
returns table (
  member_id uuid,
  display_name text,
  working_hand bigint,
  points_balance bigint,
  has_scanned boolean,
  scanned_value bigint
)
language sql
stable
security definer
set search_path = public
as $$
  select
    m.user_id as member_id,
    u.display_name as display_name,
    coalesce((
      select sum(cw.points_withdrawn)
      from public.casino_withdrawals cw
      where cw.session_id = p_event_id
        and cw.member_id = m.user_id
        and cw.withdrawn_at >= coalesce((
          select cs.recorded_at
          from public.casino_scans cs
          where cs.session_id = p_event_id and cs.member_id = m.user_id
        ), '-infinity'::timestamptz)
    ), 0)::bigint as working_hand,
    m.points_balance as points_balance,
    exists (
      select 1 from public.casino_scans cs
      where cs.session_id = p_event_id and cs.member_id = m.user_id
    ) as has_scanned,
    (
      select cs.vision_amount_points
      from public.casino_scans cs
      where cs.session_id = p_event_id and cs.member_id = m.user_id
      limit 1
    ) as scanned_value
  from public.room_memberships m
  join public.events e on e.id = p_event_id
  join public.users u on u.id = m.user_id
  where m.room_id = e.room_id
    and exists (
      select 1 from public.room_memberships rm
      where rm.room_id = e.room_id
        and rm.user_id = public.current_user_id()
    )
  order by
    case when m.role = 'host' then 0 else 1 end,
    u.display_name;
$$;

grant execute on function public.get_event_working_hands(uuid) to authenticated;

-- ---------------------------------------------------------------------
-- 5. get_withdrawal_balance — what the bank holds
-- ---------------------------------------------------------------------
create or replace function public.get_withdrawal_balance__inner(p_event_id uuid, p_user_id uuid)
returns bigint
language sql
stable
security definer
set search_path = public
as $function$
  select m.points_balance::bigint
  from public.room_memberships m
  join public.events e on e.id = p_event_id
  where m.room_id = e.room_id and m.user_id = p_user_id
  limit 1;
$function$;

commit;
