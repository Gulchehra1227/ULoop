# ULoop · UniHire setup

UniHire stores real accounts, jobs, applications and events in **Supabase** (a free Postgres database with logins). Setup takes about 10 minutes and happens once.

## 1. Create the Supabase project
1. Go to **supabase.com** → **Start your project** → sign in with GitHub.
2. **New project** → name it `uloop` → choose a database password (save it) → region **Frankfurt** (closest to Tashkent) → **Create**.
3. Wait about 2 minutes until the project is ready.

## 2. Create the tables and security rules
1. In Supabase, open **SQL Editor** → **New query**.
2. Open `supabase/schema.sql` from this repository, copy **everything**, paste it in, and click **Run**. The result should say "Success".
3. *(Optional, for demos)* Open a new query and run `supabase/seed.sql`. It adds the "Meeting with NBU partners" event (15 Dec 2026) and three clearly labelled **sample** jobs. You can remove them later with the delete lines at the bottom of that file.

## 3. Login settings
In **Authentication → Sign In / Providers → Email**:
- For a hackathon demo, turn **Confirm email** **off**, so people can log in straight after signing up.
- For real launch, turn it back **on**. People then get a confirmation email first, and the site already handles this.

In **Authentication → URL Configuration**, set **Site URL** to your Vercel link (e.g. `https://u-loop.vercel.app`).

## 4. Connect Vercel
1. In Supabase: **Project Settings → API**. Copy the **Project URL** and the **anon public** key. Never use the `service_role` key.
2. In Vercel: your ULoop project → **Settings → Environment Variables**. Add:

| Name | Value |
|---|---|
| `SUPABASE_URL` | Project URL, e.g. `https://abcd1234.supabase.co` |
| `SUPABASE_ANON_KEY` | the anon public key |
| `OPENROUTER_API_KEY` | your OpenRouter key (for the AI in Professor Feedback) |

3. **Deployments → ⋮ → Redeploy**.

The anon key is meant to be public. Row Level Security in `schema.sql` decides who can read and change each row.

## 5. Make yourself admin
1. Sign up on the site with your own email.
2. In Supabase **SQL Editor**, run this, using your email:
```sql
update public.profiles set role = 'admin', verified = true
where id = (select id from auth.users where email = 'YOUR_EMAIL@webster.edu');
```
3. Log out and back in. An **🛡️ Admin** tab appears in UniHire.

## 6. Husnida's example profile
Husnida signs up as a **Student** with her own email. Then put her email into the last block of `supabase/seed.sql` and run that block. She should check the details and edit them on her profile.

---

## Testing checklist

**As a student**
- [ ] Sign up (homepage or UniHire) with role **Student**. You're logged in on both pages.
- [ ] Jobs: search "figma", use the type chips and the location filter.
- [ ] Save a job (☆ → ★); it shows under **Saved**.
- [ ] Apply with a note → button turns **Applied ✓**; it shows in **My applications**.
- [ ] You can't apply to the same job twice.
- [ ] Students tab: an invalid LinkedIn URL (e.g. `linkedin.com/in/x`) shows an error. A valid `https://www.linkedin.com/...` URL saves.
- [ ] "Visible to employers" is **off** at first. Turn it on and save.
- [ ] Career News: RSVP to "Meeting with NBU partners" → **Going ✓**, count goes up.

**As an alumni**
- [ ] Sign up with role **Alumni** → "Pending verification" banner.
- [ ] Alumni tab: fill in job title, company, story and advice → save.
- [ ] You're not in the directory yet. After an admin approves you, you appear, and students can filter by industry or company and message you.

**As an employer**
- [ ] Sign up with role **Employer** → "Pending verification" banner.
- [ ] Employers tab: create your company. A website without `https://` is rejected.
- [ ] Before approval, "Post a position" and the Students search are blocked.
- [ ] After admin approval: post a position. It shows under **My postings** and in the company directory.
- [ ] Students tab: you only see students who turned on "Visible to employers". Search by skill.
- [ ] Open **Applicants**, change a status, then **Close** the job. Students no longer see it in the list, but it stays in their "My applications".

**As an admin**
- [ ] Admin tab: approve or revoke alumni and employers.
- [ ] Career News: add, edit and delete news and events.

## Spam protection
- One application per student per job, enforced by the database.
- Max **10 applications per hour** and **30 per day** per student.
- Users can't change their own role or verification status, even with direct API calls.
