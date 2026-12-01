-- READ-ONLY. Live Support Sessions: what /admin/lss "Preview" would add.
-- Changes nothing, sends nothing.
--
-- ONLY ACCURATE BEFORE A MONTH'S FIRST SEND, while that month's Google events
-- have only their hosts as guests. After the first send, use Preview in
-- /admin/lss instead: it compares against the live Google guest lists, and
-- this query would still count every client as "added".
--
-- Run in the Supabase SQL editor. Uses the same client rule as
-- supabase/queries/lss-invite-list.sql and the invite window from
-- lss_settings.invite_window_days. Like Preview, it ignores
-- client_invites_paused (it shows what a sync WOULD add if invites were on).
-- Needs the lss_invite_exclusions table.
--
-- Expected result: one row per upcoming linked session, soonest first.
--   Sessions starting inside the invite window: clients_added = the
--     distinct_clients figure from lss-invite-list.sql; before the first
--     send it should match the "+N" Preview in /admin/lss shows.
--   Later sessions: clients_added = 0, note "outside invite window: hosts only".
--   total_adds = clients_added summed over all sessions.
-- Sessions that have already started are not listed (the sync skips them).

with eligible as (
  select distinct lower(coalesce(u.email, p.email)) as email
    from public.studios st
    join public.profiles p on p.id = st.owner_user_id
    left join auth.users u on u.id = p.id
   where st.subscription_tier in ('scale', 'lifetime')
     and p.role = 'studio_owner'
     and coalesce(u.email, p.email) is not null
     and not exists (select 1 from public.lss_invite_exclusions e where e.user_id = p.id)
     and not exists (select 1 from public.lss_coaches c
                      where lower(c.email) in (lower(coalesce(u.email, p.email)), lower(coalesce(p.email, ''))))
),
cfg as (select invite_window_days from public.lss_settings where id),
sess as (
  select s.starts_at, s.coach_names,
         s.starts_at < now() + make_interval(days => cfg.invite_window_days) as in_window
    from public.lss_sessions s, cfg
   where s.google_event_id is not null
     and s.starts_at >= greatest(now(), '2026-12-01T06:00:00Z')
)
select to_char(starts_at at time zone 'America/Chicago', 'Dy Mon DD HH12:MI AM') as session_central,
       coach_names,
       case when in_window then (select count(*) from eligible) else 0 end as clients_added,
       case when in_window then '' else 'outside invite window: hosts only' end as note,
       sum(case when in_window then (select count(*) from eligible) else 0 end) over () as total_adds
  from sess
 order by starts_at;
