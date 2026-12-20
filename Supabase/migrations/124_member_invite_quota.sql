-- Migration 124 — NYE vitality: members can read how many invite codes they have left.

-- 124 — NYE vitality: the member's invite quota, readable by the member.
create or replace function public.invite_quota_left(p_room_id uuid)
returns integer
language plpgsql
stable
security definer
set search_path to ''
as $function$
declare
  v_user uuid := public.current_user_id();
  v_quota int;
  v_used int;
begin
  if v_user is null then
    raise exception 'Not authenticated' using errcode = '42501';
  end if;
  select r.member_invite_quota into v_quota
  from public.rooms r
  join public.room_memberships m on m.room_id = r.id
  where r.id = p_room_id and m.user_id = v_user and m.membership_status = 'active';
  if v_quota is null then
    return null;
  end if;
  select count(*) into v_used
  from public.join_codes
  where room_id = p_room_id and generated_by = v_user and redeemed_at is null;
  return greatest(v_quota - v_used, 0);
end;
$function$;
grant execute on function public.invite_quota_left(uuid) to authenticated;
