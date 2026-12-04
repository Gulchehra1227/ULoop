-- ═══════════════════════════════════════════════════════════════
--  ULoop · UniHire — database schema + Row Level Security
--  Run this whole file once in Supabase → SQL Editor → New query → Run.
--  It is safe to re-run: it drops and recreates policies/functions.
-- ═══════════════════════════════════════════════════════════════

-- ───────────────────────── TABLES ─────────────────────────

create table if not exists public.profiles (
  id                    uuid primary key references auth.users(id) on delete cascade,
  full_name             text not null default '' check (char_length(full_name) <= 120),
  role                  text not null default 'student'
                          check (role in ('student','alumni','employer','admin')),
  verified              boolean not null default false,
  avatar_url            text check (avatar_url is null or avatar_url ~ '^https?://'),
  university            text default 'Webster University Tashkent' check (char_length(university) <= 120),
  major                 text check (char_length(major) <= 120),
  year                  text check (char_length(year) <= 40),
  -- student fields
  skills                text[] not null default '{}',
  projects              text check (char_length(projects) <= 2000),
  linkedin_url          text check (linkedin_url is null or linkedin_url ~ '^https://www\.linkedin\.com/'),
  portfolio_url         text check (portfolio_url is null or portfolio_url ~ '^https?://'),
  looking_for           text check (looking_for is null or looking_for in
                          ('Internship','Full-time','Part-time','Remote','Not looking')),
  visible_to_employers  boolean not null default false,
  -- alumni fields
  job_title             text check (char_length(job_title) <= 120),
  company               text check (char_length(company) <= 120),
  city                  text check (char_length(city) <= 80),
  industry              text check (char_length(industry) <= 80),
  grad_year             int  check (grad_year is null or grad_year between 1950 and 2100),
  student_story         text check (char_length(student_story) <= 2000),
  advice                text check (char_length(advice) <= 2000),
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now()
);

create table if not exists public.companies (
  id           uuid primary key default gen_random_uuid(),
  owner_id     uuid unique references public.profiles(id) on delete set null,
  name         text not null check (char_length(name) between 1 and 120),
  logo_url     text check (logo_url is null or logo_url ~ '^https?://'),
  industry     text check (char_length(industry) <= 80),
  description  text check (char_length(description) <= 2000),
  website      text check (website is null or website ~ '^https?://'),
  created_at   timestamptz not null default now()
);

create table if not exists public.jobs (
  id           uuid primary key default gen_random_uuid(),
  company_id   uuid not null references public.companies(id) on delete cascade,
  posted_by    uuid references public.profiles(id) on delete set null,
  title        text not null check (char_length(title) between 1 and 140),
  type         text not null check (type in ('Internship','Full-time','Part-time','Remote')),
  location     text not null default 'Tashkent' check (char_length(location) <= 80),
  skills       text[] not null default '{}',
  deadline     date,
  description  text check (char_length(description) <= 5000),
  status       text not null default 'open' check (status in ('open','closed')),
  created_at   timestamptz not null default now()
);

create table if not exists public.applications (
  id          uuid primary key default gen_random_uuid(),
  job_id      uuid not null references public.jobs(id) on delete cascade,
  student_id  uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  note        text check (char_length(note) <= 1000),
  status      text not null default 'submitted'
                check (status in ('submitted','reviewed','accepted','rejected')),
  created_at  timestamptz not null default now(),
  unique (job_id, student_id)              -- no duplicate applications
);

create table if not exists public.saved_jobs (
  user_id     uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  job_id      uuid not null references public.jobs(id) on delete cascade,
  created_at  timestamptz not null default now(),
  primary key (user_id, job_id)
);

create table if not exists public.events (
  id           uuid primary key default gen_random_uuid(),
  kind         text not null default 'event' check (kind in ('event','news')),
  title        text not null check (char_length(title) between 1 and 160),
  description  text check (char_length(description) <= 3000),
  location     text check (char_length(location) <= 120),
  event_date   date not null,
  created_by   uuid default auth.uid() references public.profiles(id) on delete set null,
  created_at   timestamptz not null default now()
);

create table if not exists public.event_rsvps (
  event_id    uuid not null references public.events(id) on delete cascade,
  user_id     uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  created_at  timestamptz not null default now(),
  primary key (event_id, user_id)
);

create index if not exists jobs_status_idx        on public.jobs(status);
create index if not exists jobs_company_idx       on public.jobs(company_id);
create index if not exists applications_job_idx   on public.applications(job_id);
create index if not exists applications_stu_idx   on public.applications(student_id, created_at);
create index if not exists profiles_role_idx      on public.profiles(role);

-- ───────────────────── HELPER FUNCTIONS ─────────────────────
-- SECURITY DEFINER so policies can read the caller's profile without recursion.

create or replace function public.my_role() returns text
language sql stable security definer set search_path = public as $$
  select role from public.profiles where id = auth.uid()
$$;

create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role = 'admin')
$$;

create or replace function public.is_verified_employer() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles
                 where id = auth.uid() and role = 'employer' and verified)
$$;

-- Students who applied to one of the caller's jobs (so employers can see applicants).
create or replace function public.applied_to_my_job(p_student uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.applications a
    join public.jobs j on j.id = a.job_id
    where a.student_id = p_student and j.posted_by = auth.uid()
  )
$$;

create or replace function public.owns_job(p_job uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.jobs where id = p_job and posted_by = auth.uid())
$$;

-- Has the caller applied to this job? (students keep seeing jobs they applied to, even when closed)
create or replace function public.i_applied(p_job uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.applications where job_id = p_job and student_id = auth.uid())
$$;

-- RSVP counts per event (counts only, no names).
create or replace function public.event_rsvp_counts()
returns table (event_id uuid, going bigint)
language sql stable security definer set search_path = public as $$
  select event_id, count(*) from public.event_rsvps group by event_id
$$;

-- ───────────────────────── TRIGGERS ─────────────────────────

-- 1) Create a profile automatically at signup. Role comes from the signup form,
--    but "admin" can never be chosen there. Students are verified at once;
--    alumni and employers stay "pending" until an admin approves them.
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  r text := coalesce(new.raw_user_meta_data->>'role', 'student');
begin
  if r not in ('student','alumni','employer') then r := 'student'; end if;
  insert into public.profiles (id, full_name, role, verified, year)
  values (
    new.id,
    left(coalesce(new.raw_user_meta_data->>'full_name', ''), 120),
    r,
    r = 'student',
    nullif(left(coalesce(new.raw_user_meta_data->>'year', ''), 40), '')
  )
  on conflict (id) do nothing;
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- 2) Users cannot change their own role or verification status.
--    (Admins can. The SQL editor, where auth.uid() is null, can too.)
create or replace function public.protect_profile_fields() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is not null and not public.is_admin() then
    new.role     := old.role;
    new.verified := old.verified;
  end if;
  new.updated_at := now();
  return new;
end $$;

drop trigger if exists protect_profile_fields on public.profiles;
create trigger protect_profile_fields
  before update on public.profiles
  for each row execute function public.protect_profile_fields();

-- 3) Spam protection: max 10 applications per hour and 30 per day per student.
create or replace function public.limit_applications() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if (select count(*) from public.applications
      where student_id = new.student_id and created_at > now() - interval '1 hour') >= 10 then
    raise exception 'RATE_LIMIT: too many applications this hour, please try again later';
  end if;
  if (select count(*) from public.applications
      where student_id = new.student_id and created_at > now() - interval '1 day') >= 30 then
    raise exception 'RATE_LIMIT: daily application limit reached';
  end if;
  return new;
end $$;

drop trigger if exists limit_applications on public.applications;
create trigger limit_applications
  before insert on public.applications
  for each row execute function public.limit_applications();

-- ─────────────────── ROW LEVEL SECURITY ───────────────────

alter table public.profiles     enable row level security;
alter table public.companies    enable row level security;
alter table public.jobs         enable row level security;
alter table public.applications enable row level security;
alter table public.saved_jobs   enable row level security;
alter table public.events       enable row level security;
alter table public.event_rsvps  enable row level security;

-- Drop old policies so the file can be re-run.
do $$
declare p record;
begin
  for p in select policyname, tablename from pg_policies
           where schemaname = 'public'
             and tablename in ('profiles','companies','jobs','applications','saved_jobs','events','event_rsvps')
  loop
    execute format('drop policy if exists %I on public.%I', p.policyname, p.tablename);
  end loop;
end $$;

-- PROFILES
create policy "profiles: read" on public.profiles for select to authenticated using (
  id = auth.uid()
  or public.is_admin()
  or (role = 'alumni'   and verified)                        -- verified alumni are public to members
  or (role = 'employer' and verified)
  or (role = 'student'  and visible_to_employers and public.is_verified_employer())
  or (role = 'student'  and public.applied_to_my_job(id))    -- employers see their applicants
);
create policy "profiles: insert own" on public.profiles for insert to authenticated
  with check (id = auth.uid() and role in ('student','alumni','employer') and verified = (role = 'student'));
create policy "profiles: update own" on public.profiles for update to authenticated
  using (id = auth.uid() or public.is_admin())
  with check (id = auth.uid() or public.is_admin());
create policy "profiles: admin delete" on public.profiles for delete to authenticated
  using (public.is_admin());

-- COMPANIES
create policy "companies: read" on public.companies for select to authenticated using (true);
create policy "companies: employer creates own" on public.companies for insert to authenticated
  with check ((owner_id = auth.uid() and public.my_role() = 'employer') or public.is_admin());
create policy "companies: owner updates" on public.companies for update to authenticated
  using (owner_id = auth.uid() or public.is_admin())
  with check (owner_id = auth.uid() or public.is_admin());
create policy "companies: owner deletes" on public.companies for delete to authenticated
  using (owner_id = auth.uid() or public.is_admin());

-- JOBS
create policy "jobs: read open or own" on public.jobs for select to authenticated using (
  status = 'open' or posted_by = auth.uid() or public.is_admin() or public.i_applied(id)
);
create policy "jobs: verified employer posts" on public.jobs for insert to authenticated with check (
  public.is_admin()
  or (
    posted_by = auth.uid()
    and public.is_verified_employer()
    and exists (select 1 from public.companies c where c.id = company_id and c.owner_id = auth.uid())
  )
);
create policy "jobs: owner updates" on public.jobs for update to authenticated
  using (posted_by = auth.uid() or public.is_admin())
  with check (posted_by = auth.uid() or public.is_admin());
create policy "jobs: owner deletes" on public.jobs for delete to authenticated
  using (posted_by = auth.uid() or public.is_admin());

-- APPLICATIONS
create policy "applications: read own or my job" on public.applications for select to authenticated using (
  student_id = auth.uid() or public.owns_job(job_id) or public.is_admin()
);
create policy "applications: students apply to open jobs" on public.applications for insert to authenticated with check (
  student_id = auth.uid()
  and public.my_role() = 'student'
  and exists (select 1 from public.jobs j where j.id = job_id and j.status = 'open'
              and (j.deadline is null or j.deadline >= current_date))
);
create policy "applications: employer updates status" on public.applications for update to authenticated
  using (public.owns_job(job_id) or public.is_admin())
  with check (public.owns_job(job_id) or public.is_admin());
create policy "applications: student withdraws" on public.applications for delete to authenticated
  using (student_id = auth.uid() or public.is_admin());

-- SAVED JOBS
create policy "saved_jobs: own" on public.saved_jobs for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- EVENTS (news + events)
create policy "events: read" on public.events for select to authenticated using (true);
create policy "events: admin insert" on public.events for insert to authenticated with check (public.is_admin());
create policy "events: admin update" on public.events for update to authenticated
  using (public.is_admin()) with check (public.is_admin());
create policy "events: admin delete" on public.events for delete to authenticated using (public.is_admin());

-- EVENT RSVPS
create policy "rsvps: read own" on public.event_rsvps for select to authenticated
  using (user_id = auth.uid() or public.is_admin());
create policy "rsvps: add own" on public.event_rsvps for insert to authenticated
  with check (user_id = auth.uid());
create policy "rsvps: remove own" on public.event_rsvps for delete to authenticated
  using (user_id = auth.uid());

-- Functions callable by logged-in users only.
revoke execute on function public.event_rsvp_counts() from public, anon;
grant  execute on function public.event_rsvp_counts() to authenticated;

-- ═══════════════════════════════════════════════════════════════
--  MAKE YOURSELF ADMIN (run once, after you sign up on the site):
--
--    update public.profiles set role = 'admin', verified = true
--    where id = (select id from auth.users where email = 'YOUR_EMAIL@webster.edu');
-- ═══════════════════════════════════════════════════════════════
