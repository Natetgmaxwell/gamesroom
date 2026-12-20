-- 121: NYE — the manual-count carve-out is for members only.
--
-- Migration 070 lets the room host type a chip count by hand (source
-- = 'manual') when the hosted camera can't read a stack. That opened
-- a door: a host who can type a count can type their own.
--
-- Rule (the app enforces it in ManualCountSheet too; this is the
-- server's half): a host's count is never typed — not their own, not
-- another host's. Hosts cash out on camera like everyone else. A
-- member's typed count is entered by the host and confirmed by the
-- member on the phone before it records.
--
-- Up:   psql ... -f Supabase/migrations/121_manual_count_members_only.sql
-- Down: psql ... -f Supabase/migrations/121_manual_count_members_only.down.sql

begin;

create or replace function public.record_member_scan(
  p_session_id uuid,
  p_vision_amount_points bigint,
  p_vision_snapshot jsonb default '{}'::jsonb,
  p_member_id uuid default null
)
returns boolean
language plpgsql
security definer
as $$
declare
  v_caller uuid := public.current_user_id();
  v_is_service boolean := current_setting('role', true) = 'service_role';
  v_member uuid;
  v_room_id uuid;
  v_provider text;
  v_host uuid;
  v_snapshot_source text;
  v_withdrawn bigint;
  v_net_delta bigint;
  v_existing_id uuid;
  v_detection_source text;
  v_confidence double precision;
begin
  -- Caller class: service role records on behalf of p_member_id (the
  -- scan-settle edge function); the room host (migration 070) may
  -- also pass p_member_id to record on behalf of a member; anyone
  -- else records as themselves.
  if v_is_service then
    if p_member_id is null then
      raise exception 'Service role must pass p_member_id' using errcode = '42501';
    end if;
    v_member := p_member_id;
  else
    if v_caller is null then
      raise exception 'Not authenticated' using errcode = '42501';
    end if;
    v_member := v_caller;
    if p_member_id is not null then
      v_member := p_member_id;
    end if;
  end if;

  -- Derive room from the event/session id.
  select e.room_id into v_room_id
    from public.events e where e.id = p_session_id;
  if v_room_id is null then
    raise exception 'Session not found' using errcode = 'P0002';
  end if;

  -- 121 — a host never types a host's count. Hosts cash out on the
  -- camera like everyone else; the manual carve-out is for members
  -- only, so no one can key in their own stack.
  if not v_is_service
     and coalesce(p_vision_snapshot->>'source', '') = 'manual'
     and exists (
       select 1 from public.room_memberships h
        where h.room_id = v_room_id and h.user_id = v_member
          and h.role = 'host' and h.membership_status = 'active'
     ) then
    raise exception 'A host''s count has to come from the camera' using errcode = '42501';
  end if;

  -- Hosted-vision rooms: member-role counting is closed. The room
  -- host keeps a manual carve-out for the degenerate case (no
  -- camera, model down) — 070. The host may also record on behalf
  -- of a member via p_member_id.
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
      -- host manual carve-out: host is the recorded member unless p_member_id names a member
    end if;
  end if;

  -- Member must have withdrawn in this session.
  select cw.points_withdrawn into v_withdrawn
    from public.casino_withdrawals cw
    where cw.session_id = p_session_id and cw.member_id = v_member;
  if v_withdrawn is null then
    raise exception 'You have not withdrawn chips in this session' using errcode = 'P0002';
  end if;

  -- Extract detection_source + confidence from the snapshot if present.
  v_detection_source := coalesce(p_vision_snapshot->>'source', 'on_device');
  v_confidence := (p_vision_snapshot->>'confidence_avg')::double precision;

  -- Net delta = vision value - withdrawn. The member sees the net P&L
  -- (positive = won, negative = lost). The transaction row records the
  -- net delta so the balance update is exactly what the member confirmed.
  v_net_delta := p_vision_amount_points - v_withdrawn;

  -- Idempotent: check if a scan row already exists.
  select cs.id into v_existing_id
    from public.casino_scans cs
    where cs.session_id = p_session_id and cs.member_id = v_member;

  if v_existing_id is null then
    insert into public.casino_scans (
      session_id, room_id, member_id,
      vision_amount_points, vision_snapshot,
      detection_source, confidence_avg,
      did_not_scan
    )
    values (
      p_session_id, v_room_id, v_member,
      p_vision_amount_points, p_vision_snapshot,
      v_detection_source, v_confidence,
      false
    );

    -- Ledger write. The transaction's amount_points is the net delta
    -- so points_balance and season_score both move by the same number.
    insert into public.transactions (
      room_id, session_id, member_id, kind, amount_points, meta, created_by
    )
    values (
      v_room_id, p_session_id, v_member, 'casino_settlement', v_net_delta,
      jsonb_build_object(
        'vision_snapshot', p_vision_snapshot,
        'withdrawn', v_withdrawn,
        'scanned_value', p_vision_amount_points
      ),
      v_member
    );

    -- Apply the net delta to both points_balance and season_score.
    update public.room_memberships
      set points_balance = points_balance + v_net_delta,
          season_score   = season_score   + v_net_delta
      where user_id = v_member and room_id = v_room_id;
  else
    -- Re-record path: a rescan produced a different result. Update the
    -- scan row in place; do NOT re-write the ledger (the original ledger
    -- row stays as the audit trail). The new vision_amount is recorded
    -- for the live board's display; the board surfaces a "rescanned" badge.
    update public.casino_scans
      set vision_amount_points = p_vision_amount_points,
          vision_snapshot = p_vision_snapshot,
          detection_source = v_detection_source,
          confidence_avg = v_confidence,
          recorded_at = now()
      where id = v_existing_id;
  end if;

  return true;
end;
$$;

grant execute on function public.record_member_scan(uuid, bigint, jsonb, uuid)
  to authenticated, service_role;

commit;
