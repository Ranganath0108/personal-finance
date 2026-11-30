# supabase/

Schema lives only in `supabase/migrations/` as plain SQL (D-26). Nothing is changed in the dashboard or by hand.

## How migrations run
- Create one with `supabase migration new <verb_object>` (for example `add_accounts`). One purpose per file, one file per task.
- They are applied **only by CI** on merge to `main` (task 6.9), one run at a time (a GitHub Actions `concurrency` group). Never run `supabase db push` by hand against the cloud project.
- Locally, test with `supabase start` / `supabase db reset`. Later, a `docker-compose` Postgres with a small Supabase shim runs the same files (task 6.10).

## Writing rules
- **Forward-only.** Never edit a merged migration. Fix mistakes with a new one. No down migrations.
- **Header on every file**, so authorship is explicit (git history and the PR hold the rest):
  ```
  -- Task:     6.1
  -- Author:   <git username>
  -- Purpose:  one line
  -- Decision: D-xx (if any)
  ```
- **Naming:** `snake_case`, plural table names. Policies `<table>_<action>_<who>` (e.g. `profiles_select_own`), indexes `<table>_<column>_idx`, constraints `<table>_<column>_<kind>`.
- **Every new table:** `user_id`, RLS enabled, policies, explicit grants (this project does not auto-grant to API roles), and a pgTAP test in `supabase/tests/database/<table>.test.sql`, added in the same PR as the migration. Run them with `supabase test db` (local Supabase must be running).
- **Money** is `numeric(14,2)`, never float. Use real columns for anything we filter, sum or join on; `jsonb` only for payloads that vary or are stored as received.
- **`SECURITY DEFINER` functions** set `search_path = ''` and revoke `execute` from `public, anon, authenticated`.
- Mind long locks: avoid `ACCESS EXCLUSIVE` operations on big tables in a single step.

## Stay portable: depend only on these Supabase objects
A plain Postgres (docker-compose, CI) must be able to run every migration, so migrations may use only:
- roles `anon`, `authenticated`, `service_role`
- table `auth.users` (`id`, `email`, `raw_user_meta_data`)
- function `auth.uid()`

Need anything else? Extend the shim (task 6.10) in the same PR and add it to this list.
