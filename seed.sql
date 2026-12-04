-- ═══════════════════════════════════════════════════════════════
--  ULoop · UniHire — SEED DATA (optional, for demos)
--  Run AFTER schema.sql. Everything here is marked so you can delete it:
--  see "REMOVE ALL SEED DATA" at the bottom.
-- ═══════════════════════════════════════════════════════════════

-- 1) Career event (real, from the brief)
insert into public.events (kind, title, description, location, event_date, created_by)
values (
  'event',
  'Meeting with NBU partners',
  'Meet representatives from our NBU partners, learn about internship and career opportunities, and ask your questions in person. [seed]',
  'Webster University Tashkent',
  '2026-12-15',
  null
);

-- 2) A clearly labelled SAMPLE company and SAMPLE jobs, so the Jobs tab is not empty
--    during a demo. They are fictional. Delete them before real launch.
with c as (
  insert into public.companies (owner_id, name, industry, description, website)
  values (null, 'Sample Company (demo)', 'Technology',
          'Fictional company used to demo UniHire. Not a real employer. [seed]', null)
  returning id
)
insert into public.jobs (company_id, posted_by, title, type, location, skills, deadline, description)
select c.id, null, j.title, j.type, j.location, j.skills, j.deadline, j.description
from c, (values
  ('Frontend Intern (sample)',        'Internship', 'Tashkent', array['React.js','HTML','CSS'],          date '2027-01-31',
   'Sample listing for demo purposes. Build UI components with a small product team. [seed]'),
  ('UI/UX Design Intern (sample)',    'Internship', 'Remote',   array['Figma','UI/UX design'],           date '2027-01-15',
   'Sample listing for demo purposes. Design screens and run quick user tests. [seed]'),
  ('Junior Data Analyst (sample)',    'Full-time',  'Tashkent', array['Excel','SQL','Python'],           date '2027-02-28',
   'Sample listing for demo purposes. Turn data into weekly reports. [seed]')
) as j(title, type, location, skills, deadline, description);

-- 3) Example student profile — Husnida.
--    Profiles belong to real accounts, so Husnida first signs up on the site
--    (role: Student) with her own email. Then put that email below and run this block.
--    Husnida: please check these details yourself and edit them on your profile.
update public.profiles set
  full_name            = 'Husnida',
  university           = 'Webster University Tashkent',
  major                = 'Computer Science & Economics',
  year                 = 'Junior',
  skills               = array['React.js','Figma','UI/UX design','AI API integration'],
  projects             = 'ULoop — campus AI super-app (finalist, AlemPlus AI Hackathon 2026)',
  linkedin_url         = 'https://www.linkedin.com/in/xusnida-abditolibova-511042350/',
  looking_for          = 'Internship',
  visible_to_employers = true
where id = (select id from auth.users where email = 'HUSNIDA_EMAIL_HERE');

-- ═══════════════════════════════════════════════════════════════
--  REMOVE ALL SEED DATA (copy, uncomment, run):
--
--  delete from public.events    where description like '%[seed]%';
--  delete from public.companies where description like '%[seed]%';   -- also deletes its jobs
-- ═══════════════════════════════════════════════════════════════
