-- 122: NYE — where people can find you.
--
-- A member can put four links on their profile: X, LinkedIn,
-- Instagram, a website. The point is the week after a games night:
-- you sat next to someone, you tap their seat, you find them.
--
-- Visible only to people who share a room with you: the columns ride
-- `get_room_members` (security definer, caller must be an active
-- member). `users` RLS already lets a user read and update their own
-- row; nobody else reads the table directly.
--
-- Up:   psql ... -f Supabase/migrations/122_profile_links.sql
-- Down: psql ... -f Supabase/migrations/122_profile_links.down.sql

begin;

alter table public.users
  add column if not exists x_url text,
  add column if not exists linkedin_url text,
  add column if not exists instagram_url text,
  add column if not exists website_url text;

drop function if exists public.get_room_members(uuid);

create function public.get_room_members(p_room_id uuid)
returns table (
  user_id uuid,
  room_id uuid,
  display_name text,
  role text,
  points_balance bigint,
  season_score bigint,
  team text,
  joined_at timestamptz,
  last_seen_at timestamptz,
  preferences_social text,
  preferences_conversation_prompt text,
  preferences_default_set boolean,
  notifications_enabled boolean,
  invited_by uuid,
  invite_tier int,
  x_url text,
  linkedin_url text,
  instagram_url text,
  website_url text
)
language sql
security definer
stable
set search_path = ''
as $$
  select m.user_id, m.room_id, u.display_name, m.role::text,
         m.points_balance, m.season_score, m.team,
         m.joined_at, m.last_seen_at,
         m.preferences_social, m.preferences_conversation_prompt,
         m.preferences_default_set,
         coalesce(m.notifications_enabled, false) as notifications_enabled,
         i.user_id as invited_by,
         m.invite_tier,
         u.x_url, u.linkedin_url, u.instagram_url, u.website_url
  from public.room_memberships m
  join public.users u on u.id = m.user_id
  left join public.room_memberships i
    on i.room_id = m.room_id
   and i.user_id = m.invited_by
   and i.membership_status = 'active'
  where m.room_id = p_room_id
    and m.membership_status = 'active'
    -- Caller must hold an active membership in this room. Live had no
    -- such check, which is the anon-read hole described in the header.
    and exists (
      select 1 from public.room_memberships c
      where c.room_id = p_room_id
        and c.user_id = public.current_user_id()
        and c.membership_status = 'active'
    )
  order by case when m.role = 'host' then 0 else 1 end,
           m.season_score desc,
           u.display_name asc;
$$;


revoke all on function public.get_room_members(uuid) from public, anon;
grant execute on function public.get_room_members(uuid) to authenticated, service_role;


commit;
