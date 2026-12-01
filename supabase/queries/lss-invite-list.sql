-- READ-ONLY. Live Support Sessions: the client invite list. Changes nothing.
--
-- Run in the Supabase SQL editor. Mirrors eligibleClientEmails() in
-- src/lib/lss-sync.ts (coach + exclusion rules added Dec 2026):
--   owner of a studio on Scale or Lifetime, profile role studio_owner,
--   has a login email, login/profile email NOT in lss_coaches,
--   owner NOT in lss_invite_exclusions.
-- Needs the lss_invite_exclusions table
-- (migration 20261201000001_lss_invite_exclusions.sql).
--
-- Expected result: distinct_clients should match each synced session's guest
-- count in /admin/lss minus its 2 hosts (sessions past the invite window have
-- hosts only until the nightly sync reaches them). The count changes as
-- studios change tier or accounts are added to lss_invite_exclusions.
-- distinct_clients is the number of
-- people who get an invite: it equals total_rows unless one email owns more
-- than one eligible studio (that person gets one invite, not two).
-- No row should be a coach, a Graduate/Free studio, or an excluded account.
--
-- NOT the older "section D" query: that one had no coach or exclusion rules.

with eligible as (
  select distinct lower(coalesce(u.email, p.email)) as email, st.subscription_tier, st.name as studio
    from public.studios st
    join public.profiles p on p.id = st.owner_user_id
    left join auth.users u on u.id = p.id
   where st.subscription_tier in ('scale', 'lifetime')
     and p.role = 'studio_owner'
     and coalesce(u.email, p.email) is not null
     and not exists (select 1 from public.lss_invite_exclusions e where e.user_id = p.id)
     and not exists (select 1 from public.lss_coaches c
                      where lower(c.email) in (lower(coalesce(u.email, p.email)), lower(coalesce(p.email, ''))))
)
select studio, subscription_tier, email,
       count(*) over () as total_rows,
       (select count(distinct email) from eligible) as distinct_clients
  from eligible
 order by subscription_tier, studio;
