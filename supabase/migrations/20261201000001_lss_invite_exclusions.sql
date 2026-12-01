-- Live Support Sessions: accounts that never get CLIENT invites.
--
-- For test and internal accounts that own a Scale/Lifetime studio (e.g. the
-- RLS probe studio, design@outsidethebachs.com). Only the LSS invite list
-- reads this table: tier, role, dashboard access and /live-support are
-- unchanged. Coaches (lss_coaches) are excluded in code and need no row here.
--
-- Staff only. Additive. Safe to re-run.

begin;

create table if not exists public.lss_invite_exclusions (
  user_id     uuid primary key references auth.users (id) on delete cascade,
  reason      text not null,
  created_at  timestamptz not null default now()
);

alter table public.lss_invite_exclusions enable row level security;
revoke all on public.lss_invite_exclusions from anon;

drop policy if exists "Staff manage lss_invite_exclusions" on public.lss_invite_exclusions;
create policy "Staff manage lss_invite_exclusions" on public.lss_invite_exclusions
  for all to authenticated
  using (public.is_staff(auth.uid()))
  with check (public.is_staff(auth.uid()));

commit;

notify pgrst, 'reload schema';
