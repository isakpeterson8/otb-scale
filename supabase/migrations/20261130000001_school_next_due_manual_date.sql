-- "Next due date" sort for /school-outreach: include the manual next step.
--
-- Replaces public.next_due_on(school_outreach) from 20261103000001, which
-- only read cadence_enrollments. Schools where the user set a "Next Step Due
-- Date" (school_outreach.next_step_due_date) but had no active cadence sorted
-- to the bottom as if they had no date.
--
-- The due date is now the EARLIER of:
--   1. the cadence date (unchanged): the school's most recent enrollment by
--      created_at, if active, and the due date of its next email —
--        current_email_number 0 ("Email 1 ready") → today: it can go out now
--        current_email_number 1/2/3 → email_2/3/4_due_at
--      as UTC days, like the badge's todayStr; and
--   2. s.next_step_due_date (already a date column).
-- LEAST ignores NULLs, so a school with only one of the two gets that date,
-- and a school with neither stays NULL (sorted last by nullslast). The
-- cadence lookup is a scalar subquery, so a school with no enrollments at all
-- still returns its manual date (the old function returned no row then).
--
-- SECURITY INVOKER: RLS on cadence_enrollments applies, so the cadence date is
-- based on the same enrollments the page shows in the badge. Safe to re-run.

create or replace function public.next_due_on(s public.school_outreach)
returns date
language sql
stable
security invoker
set search_path = public
as $$
  select least(
    (
      select case
               when e.status is distinct from 'active' then null
               when coalesce(e.current_email_number, 0) = 0
                 then (now() at time zone 'utc')::date
               else (case e.current_email_number
                       when 1 then e.email_2_due_at
                       when 2 then e.email_3_due_at
                       when 3 then e.email_4_due_at
                     end at time zone 'utc')::date
             end
      from public.cadence_enrollments e
      where e.school_id = s.id
      order by e.created_at desc
      limit 1
    ),
    s.next_step_due_date
  )
$$;

revoke all on function public.next_due_on(public.school_outreach) from public;
grant execute on function public.next_due_on(public.school_outreach) to authenticated, service_role;

notify pgrst, 'reload schema';
