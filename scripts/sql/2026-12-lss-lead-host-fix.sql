-- One-off data fix: lead host first for the Dec 2026 Live Support Sessions.
-- Paste into the Supabase SQL editor (production). Safe to re-run.
--
-- Sets lss_session_hosts.position (0 = lead) and refreshes
-- lss_sessions.coach_names for the two sessions whose order was wrong:
--   Mon Dec 28, 12 PM Central  → Kim & Isak    (was Isak & Kim)
--   Tue Dec 22,  7 PM Central  → Kelly & Isak  (was Isak & Kelly)
-- The Google event titles were already patched (sendUpdates none).
-- Not a migration: it is keyed on these sessions' Google event ids.

begin;

with wanted(google_event_id, first_name, pos) as (
  values
    ('f7vem488k657tihr2g9qtkfgg4', 'Kim',   0),
    ('f7vem488k657tihr2g9qtkfgg4', 'Isak',  1),
    ('bd5osi9temrt0c790jcumv063c', 'Kelly', 0),
    ('bd5osi9temrt0c790jcumv063c', 'Isak',  1)
)
update public.lss_session_hosts h
   set position = w.pos
  from wanted w
  join public.lss_sessions s on s.google_event_id = w.google_event_id
  join public.lss_coaches  c on c.first_name = w.first_name
 where h.session_id = s.id
   and h.coach_id   = c.id;

-- coach_names = first names by position: "A", "A & B", "A, B & C".
update public.lss_sessions s
   set coach_names = n.names
  from (
    select h.session_id,
           case when count(*) = 1 then max(c.first_name)
                else array_to_string((array_agg(c.first_name order by h.position))[1:count(*) - 1], ', ')
                     || ' & ' || (array_agg(c.first_name order by h.position))[count(*)]
           end as names
      from public.lss_session_hosts h
      join public.lss_coaches c on c.id = h.coach_id
     group by h.session_id
  ) n
 where n.session_id = s.id
   and s.google_event_id in ('f7vem488k657tihr2g9qtkfgg4', 'bd5osi9temrt0c790jcumv063c');

commit;

-- Check all December sessions: hosts by position must match coach_names.
select to_char(s.starts_at at time zone 'America/Chicago', 'Dy Mon DD HH12:MI AM') as starts_central,
       s.coach_names,
       string_agg(c.first_name, ' > ' order by h.position) as hosts_by_position
  from public.lss_sessions s
  left join public.lss_session_hosts h on h.session_id = s.id
  left join public.lss_coaches c on c.id = h.coach_id
 where s.starts_at >= '2026-12-01T06:00:00Z' and s.starts_at < '2027-01-01T06:00:00Z'
 group by s.id, s.starts_at, s.coach_names
 order by s.starts_at;
