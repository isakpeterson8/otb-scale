-- One-off data fix: Drive docs missing from /education/resources.
-- ALREADY APPLIED to production on 2026-12-08 (through the REST API).
-- Safe to re-run: skips any doc whose Drive file id is already in a resources url.
--
-- public.resources was bulk-loaded on 2026-05-27 and nothing syncs it with Drive,
-- so docs added to "Outside the Bachs - Client Assets" after that never appeared
-- (reported: searching "tuition" did not find "Group Tuition Calculations").
-- Left out on purpose: the Social Media Posting/WIP folder (Reddit Tracker) and a
-- shortcut to a doc that is already listed.

insert into public.resources (title, url, icon_type, category, position)
select w.title, w.url, w.icon_type, w.category,
       (select coalesce(max(position), -1) from public.resources)
         + row_number() over (order by w.n)
  from (values
    (1, 'Group Tuition Calculations', '1xSm8YmoDNh5V-BbpS9wTB4tos42_TawlpQhGkToBoQw', 'https://docs.google.com/document/d/1xSm8YmoDNh5V-BbpS9wTB4tos42_TawlpQhGkToBoQw/edit?usp=sharing', 'doc', 'Policies & Rates'),
    (2, 'Rate Increase Calculation', '1knOEigB3TBD1f9o7as73is_XPgfaiuWnmsKsXWVkvpA', 'https://docs.google.com/document/d/1knOEigB3TBD1f9o7as73is_XPgfaiuWnmsKsXWVkvpA/edit?usp=sharing', 'doc', 'Policies & Rates'),
    (3, 'Travel Rate Calculation', '1WWiuyZVl4TBINeCJp9vywFe8KXC61zfdsPs6TSL6eso', 'https://docs.google.com/document/d/1WWiuyZVl4TBINeCJp9vywFe8KXC61zfdsPs6TSL6eso/edit?usp=sharing', 'doc', 'Policies & Rates'),
    (4, 'Lesson Package Pricing Calculation', '1DPoJHqS60wY_DwDHii06GzC1WUXHZPy8vu89EzEJv-I', 'https://docs.google.com/document/d/1DPoJHqS60wY_DwDHii06GzC1WUXHZPy8vu89EzEJv-I/edit?usp=sharing', 'doc', 'Summer Programming'),
    (5, 'Consult Deflection - Not a Fit', '1T2t-5M6ftsjZiIT9djoD2iIj3BXyNvAVcFOCocZC0-4', 'https://docs.google.com/document/d/1T2t-5M6ftsjZiIT9djoD2iIj3BXyNvAVcFOCocZC0-4/edit?usp=sharing', 'doc', 'Consultations'),
    (6, 'Sample Scheduling Worksheet', '1bhKAMC8LFNo-kYLa56Qrvkd_vdI6RpN26-c7A-HZxA8', 'https://docs.google.com/spreadsheets/d/1bhKAMC8LFNo-kYLa56Qrvkd_vdI6RpN26-c7A-HZxA8/edit?usp=sharing', 'sheet', 'Customer Service'),
    (7, 'Chaz''s Clarinet Student Warm Up Routine', '1rFwlp5f-8UBs5J50D0X5zNtaRIAM717k', 'https://drive.google.com/file/d/1rFwlp5f-8UBs5J50D0X5zNtaRIAM717k/view?usp=sharing', 'pdf', 'Setup & Curriculum Resources'),
    (8, 'Chaz''s Student Warm Up Sample', '1JaRz4fy51BX4DM_1SX2Xd8eTNSCHmlKT1CL4Pn7YKDY', 'https://docs.google.com/spreadsheets/d/1JaRz4fy51BX4DM_1SX2Xd8eTNSCHmlKT1CL4Pn7YKDY/edit?usp=sharing', 'sheet', 'Setup & Curriculum Resources'),
    (9, 'Squarespace Website Design Support', '1_xoWH0mm7Td7TCkohrYa1DouHZTh-fnzRhx0DZkHfD8', 'https://docs.google.com/document/d/1_xoWH0mm7Td7TCkohrYa1DouHZTh-fnzRhx0DZkHfD8/edit?usp=sharing', 'doc', 'General')
  ) as w(n, title, drive_id, url, icon_type, category)
 where not exists (
   select 1 from public.resources r where strpos(r.url, w.drive_id) > 0
 );

-- Verification: expect "Group Tuition Calculations" among the rows.
select category, title, position
  from public.resources
 where title ilike '%tuition%'
 order by position;
