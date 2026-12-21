-- Migration 125 — stats for nerds / the ledger grid: every night in the room, no active-season gate.

create or replace function public.get_season_grid(p_room_id uuid, p_season_id uuid default null::uuid)
returns table(session_id uuid, played_at timestamp with time zone, member_id uuid, display_name text, points bigint)
language sql
stable
security definer
set search_path to 'public'
as $function$
  -- NYE — the grid is every night in this room, not "every night in
  -- the active season". A season only exists after a host closes one,
  -- so a room that has never been closed returned nothing and the
  -- stats page said "No nights played yet" after a real night.
  -- p_season_id (the season-history view) still bounds the range.
  select t.session_id,
         coalesce(e.played_at, min(t.created_at)) as played_at,
         t.member_id,
         coalesce(u.display_name, 'Member') as display_name,
         sum(t.amount_points)::bigint as points
  from public.transactions t
  left join public.events e on e.id = t.session_id
  left join public.users u on u.id = t.member_id
  where t.room_id = p_room_id
    and t.kind in ('casino_settlement', 'round_score')
    and t.session_id is not null
    and exists (
      select 1 from public.room_memberships rm
      where rm.room_id = p_room_id
        and rm.user_id = public.current_user_id()
    )
    and (
      p_season_id is null
      or exists (
        select 1 from public.seasons s
        where s.id = p_season_id
          and s.room_id = p_room_id
          and t.created_at >= s.started_at
          and t.created_at <= coalesce(s.ended_at, now())
      )
    )
  group by t.session_id, e.played_at, t.member_id, u.display_name
  order by 2, 3;
$function$;
