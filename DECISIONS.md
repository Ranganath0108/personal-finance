# Decision Log

Append new entries at the bottom of "Decisions". Never delete; mark reversed ones `Superseded by D-xx`.
Format: **Context / Options / Decision / Why / Consequences**.

## Decisions

### D-01 (2026-11-29) Zero recurring infrastructure cost
- **Context:** Personal project; hosting, DB, auth and jobs must all be free.
- **Decision:** Only permanent free tiers. A card-gated service is acceptable only if its free tier is permanent and generous.
- **Consequences:** Free-tier limits shape every choice below. Limits change, so verify before relying on one.

### D-02 (2026-11-29) Four-phase roadmap
- **Decision:** P1 cashflow and budgets; P2 multi-asset investments and net worth; P3 SMS/email ingestion and auto-categorisation; P4 AI assistant.
- **Why:** Each phase is shippable alone; the architecture stays modular so later phases plug in.

### D-03 (2026-11-29) Developer profile
- **Decision:** Owner is a working full-stack developer (Java at work, Python too). No hand-holding on general concepts.

### D-04 (2026-11-29) Backend: FastAPI (Python)
- **Options:** FastAPI vs Spring Boot.
- **Decision:** FastAPI.
- **Why:** JVM needs far more RAM and has slow cold starts on free tiers. Python is better for parsing (Phase 3), LLM SDKs (Phase 4) and price libraries such as `yfinance` / `mftool` (Phase 2).

### D-05 (2026-11-29) Multi-user from day one
- **Context:** Only the owner at first, but many testers soon.
- **Decision:** Real auth, `user_id` on every table, Postgres row-level security.
- **Why:** Cheap now, a painful rewrite later.

### D-06 (2026-11-29) UI: responsive web app, equal phone/desktop priority
- **Decision:** Responsive web. Dark mode, offline support and quick-add expense are wanted but **later**; design for them (theme tokens, sync-tolerant API, lightweight add endpoint) without building them in Phase 1.

### D-07 (2026-11-29) Pluggable bank/UPI parsers
- **Context:** Support must scale to many testers' banks, not just the owner's.
- **Decision:** One parse rule per bank/UPI format in a table (`parse_rules`); no per-bank code. Unmatched alerts go to an "unparsed" inbox. LLM fallback parser possible later.
- **Alert sources:** Email and SMS both. SMS needs a phone-side forwarder (Android app / iOS Shortcut) posting to a webhook, since no free server-side SMS API exists. PDF/CSV statement upload is the accepted fallback.

### D-08 (2026-11-29) Investments: manual entry first
- **Decision:** Manual entry for stocks and MFs; CSV import later; **no auto-sync** (not realistically free in India). Daily closing price/NAV only. One generic "gold" asset type (covers physical, digital, SGB, ETF). FD/RD/bonds entered manually.
- **Why:** Avoid bloat; the data model does not change when CSV is added.
- **Status:** Prices-daily and generic-gold were defaulted by the assistant; owner has not objected.

### D-09 (2026-11-29) AI privacy and autonomy
- **Decision:** Anonymise before sending to a free-tier LLM API (category totals, amounts, dates, generic merchant; strip account numbers, names, UPI IDs, phones). Opt-in per user with consent. Provider must not train on our data (verify). Assistant is **suggest-and-approve**; it never changes data on its own.
- **Why:** Local models are impractical on free hosting; raw data to a third party is too risky for testers' data.

### D-10 (2026-11-29) Architecture: Supabase-centric (Option A)
- **Options:** A) Supabase + FastAPI + hosted frontend; B) FastAPI monolith + Neon + own auth; C) self-hosted on Oracle Cloud Always Free (needs a card, self-ops).
- **Decision:** A.
- **Why:** Auth and RLS come built in; fastest MVP; data is standard Postgres so it is portable.
- **Consequences:** Supabase free tier: ~500 MB DB, ~50k MAU, pauses after ~1 week inactive (mitigate with a keep-alive ping).

### D-11 (2026-11-29) Backend hosting: GCP Cloud Run (not Render)
- **Decision:** Cloud Run, scale-to-zero, max 2 instances, budget alert (~₹100), prune old images (Artifact Registry free tier 0.5 GB).
- **Why:** Permanent free tier, 1-3 s cold starts (Render free is 30-60 s), best fit for GitHub Actions with Workload Identity Federation (no stored keys).
- **Consequences:** Requires a credit card on the GCP billing account; overage is billed. Owner accepted.

### D-12 (2026-11-29) Frontend: Next.js (App Router) on Vercel Hobby
- **Options:** React + Vite SPA (assistant's recommendation) vs Next.js.
- **Decision:** Next.js, chosen by owner.
- **Consequences:** Hosting moves to Vercel Hobby (non-commercial; if monetised, move to Cloudflare via OpenNext or self-host on Cloud Run). Next.js is **UI only**; no business logic in its API routes.

### D-13 (2026-11-29) CI/CD from day one
- **Decision:** GitHub Actions: PR runs lint/test/build + Vercel preview; merge to main deploys Cloud Run, Vercel (`--prebuilt --prod`) and Supabase migrations.

### D-14 (2026-11-29) Phase 1 schema
- **Decision:** `profiles`, `accounts`, `categories` (NULL `user_id` = system default), `transactions` (income/expense/transfer; `source` + `external_ref` unique for dedupe; soft delete), `budgets` (unique per user/category/month). Money is `numeric(14,2)`, INR only. Dashboards via Postgres views/RPC. Later-phase tables are deferred but hooked.

### D-15 (2026-11-29) Documentation process
- **Decision:** No decision here is permanent. Any of them can be changed later: add a new entry, mark the old one `Superseded by D-xx`, and (with approval) update CLAUDE.md to match.
- **Decision:** CLAUDE.md is edited only with the owner's approval. This file records decisions and is updated as they happen (assistant tells the owner what was added).

### D-16 (2026-11-29) Plan folder, story by story
- **Decision:** `plan/` holds one file per phase with stories (ID, goal, acceptance checklist, dependencies, status). Phase 1 is fully detailed (stories S1 to S13, with small numbered tasks; S2 = app scaffolding was split out of S1 on 2026-11-29); Phases 2-4 are outlines refined when reached.
- **Why:** Plan story by story, phase by phase, without over-specifying distant phases.

### D-17 (2026-11-29) Git workflow
- **Decision:** Repo-local author identity (personal username/email); no Claude co-author or "Generated with" lines anywhere; one commit per task; one branch (`story/s<N>-<name>`) and one PR per story; tasks 1.1-1.5 go straight on `main` as bootstrap. **Claude asks for approval before every commit**, and before any push, remote or PR.
- Never push directly to `main`; changes reach `main` only via a PR from a feature/temporary branch (added 2026-11-29). Only exception: the one-time initial push into the empty GitHub repo, with explicit approval.
- **Why:** Owner wants full control of history and clean, reviewable, story-sized PRs.
- **Consequences:** Rules live in CLAUDE.md "Git conventions" and apply to all future sessions.

### D-18 (2026-11-29) Contract-first for FastAPI endpoints, Swagger on
- **Options:** A) contract-first for FastAPI endpoints with committed `openapi.json` and a CI drift check; B) code-first with auto docs only; C) route all CRUD through FastAPI.
- **Decision:** A. Swagger UI (`/docs`) and `/openapi.json` are on by default. Each FastAPI endpoint's OpenAPI contract is written in the story PR before the implementation; `api/openapi.json` is committed and CI fails on drift. Web types are generated from the spec once the web app calls FastAPI (Phase 3).
- **Why:** Real API-first discipline at almost no cost. Supabase CRUD stays direct (D-10) and is covered by Supabase's own generated OpenAPI.
- **Consequences:** New tasks 2.5 (export spec) and 4.6 (drift check).

### D-19 (2026-11-29) Infrastructure as code: manual S3, Terraform for GCP in S5
- **Options:** all manual; Terraform from the start; manual now and Terraform for GCP only when S5 starts.
- **Decision:** S3 (accounts, projects, budget alert, Vercel link) is done manually. Terraform (or OpenTofu) is adopted in S5 for the GCP resources only (Artifact Registry, Cloud Run, service accounts, IAM), with state in a GCS bucket in the same project. No Terraform for Supabase or Vercel. **Revised by D-22: Terraform runs in GitHub Actions, not on laptops.**
- **Why:** S3 is a few one-time clicks and the Supabase provider is immature; S5 is fiddly IAM work where code is reviewable and repeatable.
- **Consequences:** S5 gets Terraform tasks when we plan it. Billing account and card setup stay manual.

### D-20 (2026-11-29) Real spending cut-off on GCP (revised same day)
- **Context:** GCP budgets of type "alerts only" never stop spending. Owner requires a real cut-off. While researching we found GCP's native **spend cap enforcement** (Budgets and caps), which supports Cloud Run.
- **Original idea (dropped):** Terraform kill-switch, budget -> Pub/Sub -> Cloud Function that detaches billing from the project. Dropped because it stops every app in the shared project and needs custom code.
- **Decision:** (1) Keep the existing ₹100 monthly alert (3.4). (2) Create a **spend-cap budget scoped to Cloud Run only in `ranganath-project`** (new task 3.8, after the Cloud Run API is enabled in 3.5). (3) In S5, manage it as code only if Terraform supports spend caps, otherwise document the manual console step (5.6), and verify it works (5.7). First defences remain Cloud Run max 2 instances and scale-to-zero.
- **Why:** Native, no custom code, scoped to one service so it never pauses the owner's other apps; resumes automatically next month.
- **Consequences / limits:** Not a hard cap: usage reporting lags and overage in that window is billed. Uses estimated list prices (ignores credits). Does not pause fixed charges of persistent resources (e.g. storage), and only covers the capped service, so Artifact Registry storage is kept small by image pruning. Check GA status and exact behaviour in 3.7. Dedicated GCP project is no longer required for this.

### D-21 (2026-11-29) Vercel deploys via its Git integration for now
- **Options:** A) Vercel's own Git integration (auto prod deploy on `main`, preview per PR); B) GitHub Actions runs `vercel deploy --prebuilt`; also considered GitHub Pages (needs a public repo or paid plan, static export only) and Cloud Run (shares the GCP free quota, no PR previews).
- **Decision:** Keep D-12 (Vercel Hobby). Use option A now: the project `personal-finance-web` (root directory `web`) deploys automatically. Switch to option B in S4/S5 (tasks 4.5, 5.4) when CI/CD is written, if we want strict ordering (migrations, then API, then web).
- **Why:** Zero setup, no tokens or secrets, no card; previews come free. The switch later is small (turn off auto-deploy, add token and IDs as GitHub secrets).
- **Consequences:** Vercel deploys independently of GitHub Actions checks until the switch. Only the `web` app is imported; the API goes to Cloud Run. Hobby plan is non-commercial.

### D-22 (2026-11-30) Terraform runs in CI; repo is public
- **Context:** Friends will contribute, so infrastructure changes must not depend on anyone's laptop or GCP login. The GitHub repo is **public** (confirmed 2026-11-30), not private as first assumed.
- **Decision:** (1) Terraform runs only in GitHub Actions: `plan` on PRs touching `infra/**` with a read-only service account; `apply` on merge to `main` with a separate apply service account that Workload Identity Federation allows only from `refs/heads/main` of this repo; state in GCS with locking, applies serialised. (2) The owner runs a one-time `infra/bootstrap.sh` (state bucket, WIF, the two service accounts). (3) Cloud Run and Artifact Registry go in `asia-south1` (Mumbai), tentative until the free-quota rules are checked (task 5.2). (4) Because the repo is public, GitHub branch protection on `main` is available and gets enabled (task 5.13); the Supabase migrations workflow moves to S6 (task 6.10).
- **Why:** Reviewed, repeatable infra changes for a team; no long-lived keys; a friend's PR branch can never obtain apply rights.
- **Consequences:** Public repo means nothing secret may ever be committed (project IDs, URLs and the commit author email are already public and non-secret). Fork PRs get no secrets by default; require approval for outside contributors' workflows. GitHub Actions is free for public repos, which also settles the open Actions-minutes question. The apply account is powerful, so its roles stay narrow.

### D-23 (2026-11-30) Cloud Run spend cap stays a manual console step
- **Context:** Task 5.11 asked whether the D-20 spend cap can be managed as Terraform. Google's [spend-cap docs](https://docs.cloud.google.com/billing/docs/how-to/budgets-spend-caps) show caps are created through the Cloud Billing Budget API (`spendCap` field) at billing-account level (`billing.budgets.configureSpendCap`, e.g. Billing Account Administrator) or project level. They are limited to one project and one eligible service (Cloud Run is eligible). Terraform support for `spend_cap` in `google_billing_budget` is **not confirmed**: only open provider pull requests were found, and the registry page would not load for us.
- **Options:** (a) Terraform when the provider supports it, (b) call the Budget API from CI, (c) keep the console budget and document it.
- **Decision:** (c) for now. The cap `cloud-run-spend-cap` (created in task 3.8: Cloud Run only, project `ranganath-project`, ₹300/month, alerts 50/80/100%) stays a manual console setting, documented in `infra/README.md`.
- **Why:** Managing it would mean giving `tf-apply` billing-account permissions, which is far more power than its Cloud Run and Artifact Registry roles and cuts against D-22. An enforced cap also cannot be edited or deleted until lifted, and an alerts-only budget cannot be converted into a cap, so importing the existing one into Terraform is awkward.
- **Consequences:** The cap is not reviewed in PRs; the owner changes it in the console. Revisit when the provider documents `spend_cap`; then import with a billing-scoped identity only if the owner accepts that grant. Enforcement is not instant and overages are still billed. Cap pauses new Cloud Run usage; nothing is deleted.

### D-24 (2026-11-30) Skip the live spend-cap test (task 5.12)
- **Context:** Task 5.12 planned to trip a tiny test cap to prove enforcement, then restore ₹300.
- **Options:** (a) run the live test, (b) skip it and rely on Google's documented behaviour.
- **Decision:** (b). Task 5.12 is dropped.
- **Why:** Billing data lags by hours and the API scales to zero and costs almost nothing, so a tiny cap may not trip soon. An enforced cap cannot be edited or deleted until lifted, so a test could pause the live API until next month. The behaviour is documented by Google (D-23).
- **Consequences:** The cap and its 50/80/100% alerts are trusted, not proven. The ₹100 budget alert and the free-tier usage stay the first line of defence; check the billing report now and then. Revisit if cost ever becomes non-trivial.

### D-25 (2026-11-30) Branch protection on `main` (task 5.13)
- **Context:** The repo is public and friends will contribute (D-22). `main` auto-deploys the API and applies Terraform, so it must only change through reviewed, tested PRs.
- **Decision:** A GitHub ruleset `protect-main` on the default branch, no bypass actors (it applies to the owner too): pull request required with 0 approvals (a solo owner cannot approve their own PR), required checks `web`, `api`, `api-docker`, `infra` with "up to date before merging", no deletion, no force push. CI workflows `web-ci`, `api-ci` and `infra-ci` lost their `paths:` filters and got unique job names, because a required check that never runs blocks the PR. `infra-plan` stays path-filtered and is not required. Secret scanning and push protection are on.
- **Extras GitHub enabled:** linear history and Copilot code review rules came on by default. Linear history is harmless (rebase-merge); Copilot review can be removed in the ruleset if unwanted.
- **Skipped:** "Require approval for all external contributors" for fork-PR workflows. GitHub's default for first-time contributors already requires approval, and `infra-plan` skips fork PRs. Revisit if outside contributions start.
- **Consequences:** Nobody pushes to `main` directly. Every change, including plan ticks, goes through a PR. Raise the required approvals above 0 once a second maintainer exists. If a required job is renamed, update the ruleset or PRs will wait forever.

### D-26 (2026-11-30) Database change conventions
- **Context:** First migration (6.1). Questions raised: why plain SQL and not Liquibase, relational vs `jsonb`, who ran and who authored a change, concurrent runs, and running the same migrations on a plain Postgres in docker-compose later.
- **Options:** (a) plain SQL via the Supabase CLI, (b) Liquibase or Flyway against Supabase's Postgres.
- **Decision:** (a). Migrations are forward-only plain SQL in `supabase/migrations/`, applied only by CI on merge (6.10) with a `concurrency` group; conventions live in `supabase/README.md`. Each file carries a header (task, author, purpose). Core money data uses real columns; `jsonb` only for variable or as-received payloads (Phase 3 and 4). Migrations may depend only on a short list of Supabase objects (`anon`, `authenticated`, `service_role`, `auth.users`, `auth.uid()`) so a shim lets plain Postgres run them (task 6.10).
- **Why:** The Supabase CLI already tracks applied versions and gives local reset and cloud push; Liquibase would add a JVM and a second tracking table. Relational columns give constraints, fast aggregates and a smaller database on the 500 MB free tier.
- **Consequences:** No down migrations; fixes go forward. The Supabase CLI takes no database lock (tested locally 2026-11-30: two concurrent `db push` runs both started applying, and the second failed with a duplicate-key error), so serialisation is ours: the workflow `concurrency` group and the ruleset's "up to date" requirement. A Postgres advisory lock stays a parked option if more people get database access. The history table records versions and statements, not authors, so authorship comes from the file header and git.

### D-27 (2026-11-30) All Phase 1 CRUD goes through FastAPI (supersedes the "CRUD straight to Supabase" rule)
- **Context:** The original rule (CLAUDE.md, D-18 context) was: Next.js talks to Supabase directly under RLS for CRUD, and FastAPI is only for ingestion, parsing, prices and AI. Raised while planning S9: the owner wants all business logic and CRUD in the Python API.
- **Options:** (a) keep direct Supabase CRUD, (b) transactions only through FastAPI, (c) all Phase 1 CRUD through FastAPI.
- **Decision:** (c). Accounts, transactions, transfers, categories, budgets and the dashboard queries are served by FastAPI. The web app signs in with Supabase Auth, then calls the API with the user's access token. FastAPI verifies the token and calls Supabase **with the user's own token**, so RLS still applies (defence in depth); the service-role key is not used for user data. Every endpoint is contract-first (D-18). Transfers call a Postgres function so both rows are written atomically.
- **Why:** One place for validation and business rules, a documented OpenAPI contract for all CRUD, a layered backend the owner is comfortable with, and the same service later hosts ingestion and AI.
- **Consequences:** More code than direct CRUD (an endpoint, contract and test per operation). Cloud Run cold starts after idle add a second or two to the first request, so the UI needs loading states (13.1). Free-tier use rises with every UI action but stays far below the 2M-request quota. S6 schema and RLS are unchanged and still the last line of defence. Plan updated: new API tasks in S7 to S11 (tasks 7.8, 7.9, 8.5, 9.10 to 9.12, 10.5, 11.6). CLAUDE.md architecture rules need updating (proposed to the owner, needs approval).

### D-28 (2026-11-30) Transactions design
- **Context:** Task 6.4, designed step by step with the owner.
- **Decisions:** (1) A transfer is **one row** with two accounts (`account_id` = source, `to_account_id` = destination), not two linked rows. (2) `occurred_at` is a timestamp with time zone (IST for display); `note` is the only free-text field; no merchant/payee field. (3) A transaction's accounts are linked with **composite foreign keys** `(user_id, account_id)` so the database rejects another user's account. Categories use a plain foreign key because system categories have no owner; the API checks the category is a system one or the caller's own, and that its kind matches (9.10). (4) `kind` is locked after creation; other fields are editable; delete is soft (`deleted_at`). (5) Dedupe is unique `(user_id, source, external_ref)`; manual rows have no ref and can repeat.
- **Options rejected:** two linked rows per transfer (more pairing logic); event sourcing (D-28 rationale: projections, extra tables and sync for a small free-tier app; the Phase 3 `raw_messages` log gives the replay benefit where it matters; a `transaction_history` audit table can be added later with a normal migration).
- **Consequences:** Task 9.11 needs no database function (one row). Category-kind matching and system-duplicate names are API checks, not database constraints.

### D-29 (2026-11-30) Budgets design
- **Context:** Task 6.5, designed with the owner. CLAUDE.md said "budgets (unique per user, category, month)"; the owner wants three kinds.
- **Decision:** One `budgets` table with `kind`: `total_expense` (overall spending limit), `category_expense` (limit for one category) and `total_income` (overall inflow target), per month (`month` is the first day of the month). Unique per user, month and kind, and per category for category budgets. Per-category income targets are left out for now. Only `amount` is editable; to change month, kind or category, delete and re-create. Budgets are really deleted (nothing depends on them).
- **Split of rules (owner's call):** The database keeps only structural rules that protect integrity: amount above 0, month is a first-of-month date, a total kind has no category and a category kind has one, uniqueness, and RLS. Business rules live in the API (10.5): the category is a system one or the caller's own and is an expense category; a warning when category budgets exceed the total spending limit; copying last month; any new kind.
- **Why:** The API can change business rules with a code release; the few database rules are the ones whose violation would silently corrupt data or break uniqueness.
- **Consequences:** The CLAUDE.md line about budgets is now incomplete (it omits the total kinds); update it when next editing CLAUDE.md.

### D-30 (2026-12-02) API roles get no automatic privileges on tables (task 6.6)
- **Context:** The 6.6 review of the live local database found that, with auto-grant off, new tables in `public` still gave `anon`, `authenticated` and `service_role` TRUNCATE, REFERENCES, TRIGGER and MAINTAIN through the database's default privileges. TRUNCATE ignores RLS. The Data API cannot issue it, so nothing was exploitable, but it broke least privilege.
- **Decision:** Migration `revoke_extra_api_privileges` revokes those privileges on existing tables, removes all table privileges from `anon`, and changes the default privileges so new tables and sequences created by `postgres` in `public` start with no API grants. Every table must grant explicitly (already a rule). Guard tests in `supabase/tests/database/security_guards.test.sql` fail CI if a table lacks RLS, if API roles hold broad privileges, if a new table gets automatic grants, or if `anon`/`authenticated` can execute public functions.
- **Consequences:** Needs PostgreSQL 17 (`MAINTAIN`); the docker-compose database (6.8) must be Postgres 17. The cloud project's defaults were not inspected; the migration is idempotent and applies there with 6.10. Any future public function meant to be callable by API roles must change the guard deliberately.

### D-31 (2026-12-02) Whole app runnable with Docker Compose (new story S14)
- **Context:** The owner wants the whole app runnable with one command, both for developers who contribute and for end users who want to self-host their own copy.
- **Decision:** Add story S14 near the end of Phase 1: a `web` Dockerfile and a compose stack of database, Supabase Auth (GoTrue), API and web, with an `.env.example`, a key-generation script, a self-hosting guide and a CI check. The database-only compose file from 6.8 stays the test setup and the full stack builds on it.
- **Why later:** There is nothing worth packaging until the web app and API have real features.
- **Consequences:** Self-hosters generate their own keys; nothing secret is committed. Hosted use (Vercel, Cloud Run, Supabase cloud) is unchanged. Self-hosting is best effort and not covered by the zero-cost hosting constraint, since users run it on their own machines.

### D-32 (2026-12-17) `api-it` becomes a required check (issue #31)
- **Context:** The `api-it` job runs the real API against Postgres and PostgREST. It passed on its first run on GitHub's runners (PR #32). The plan was to make it required only after it proved stable.
- **Options considered:** wait for a few more PRs, or require it now.
- **Decision:** Require it now, by adding `api-it` to the `protect-main` ruleset's required checks, which are now `web`, `api`, `api-docker`, `infra`, `db` and `api-it`.
- **Why:** The run is short, uses the same script as local runs, and has no flaky parts (throwaway key, fresh containers). A required check that never runs would block PRs, but this workflow has no path filter, so it always runs.
- **Consequences:** If it proves flaky, remove it from the ruleset (Settings > Rules) rather than ignoring red checks. Renaming the job means updating the ruleset.

## Free-tier limits (verified 2026-11-29, task 3.7)
Re-check before relying on any number; providers change them. Sources are the providers' own pages.

| Service | Limit that matters to us |
|---|---|
| Supabase Free | 500 MB database per project, 50,000 MAU, 5 GB egress, max 2 active free projects. **Project pauses after about a week of low activity** (email warning first; paused projects can be restored for 90 days). Needs a keep-alive (task 13.3). Sources: supabase.com/pricing, supabase.com/kb/faqs/platform/free-project-pausing |
| GCP Cloud Run (always free) | Request-based billing: 2M requests, 180,000 vCPU-seconds, 360,000 GiB-seconds per month, **aggregated per billing account** (all projects share it). Source: cloud.google.com/run/pricing |
| Cloud Run region `asia-south1` (verified 2026-11-30, task 5.2) | Google's [locations page](https://docs.cloud.google.com/run/docs/locations) lists Mumbai under **Tier 1 pricing** (Delhi `asia-south2` is Tier 2, avoid). Free tier is a spend-based discount at Tier 1 prices, so Mumbai is covered per the pricing page and secondary sources. The `run/pricing` page text could not be extracted this time, so the quota figures above are from the 3.7 check. Decision: stay on `asia-south1`; the Cloud Run spend cap and ₹100 alert catch any surprise. |
| GCP Artifact Registry | 0.5 GB free storage per month (aggregated per billing account); about $0.10/GB above it; same-region pulls to Cloud Run are free, cross-region is charged. **Not confirmed from Google's page** (it would not load for us), only from third-party summaries; no evidence the free storage is region-specific. Mitigation: image cleanup policy (5.6) keeps storage far below 0.5 GB (image is about 49 MB), repo created in `asia-south1` next to Cloud Run. |
| GCP free trial | 90 days / about ₹28,569 credit (shown in console). **If we do nothing when it ends, billing is disabled and resources are deleted after a 30-day grace period.** Upgrading to a paid billing account before then keeps resources and keeps the Always Free tier; we are then charged only above the free quota. Source: cloud.google.com/signup-faqs |
| GCP spend caps | Per project and per single service, Cloud Run supported, not a hard cap (reporting lag), uses list prices, resets monthly. Source: docs.cloud.google.com/billing/docs/how-to/budgets-spend-caps |
| Vercel Hobby | Non-commercial use only; about 100 GB fast data transfer, 1M function invocations, 100 deployments/day, 10 GB deployment storage per month; Vercel may change or remove Hobby deployments. Sources: vercel.com/docs/plans/hobby, vercel.com/docs/limits |
| GitHub Actions (Free, private repo) | Sources conflict: 2,000 minutes/month (pricing page) vs a dollar allowance of about $12 of compute (newer plans doc). Keep CI lean either way. Sources: github.com/pricing, docs.github.com/en/billing/concepts/product-billing/github-actions |

**Action needed from owner:** the GCP trial started 2026-11-29, so it ends around **2027-02-27**. Before then, decide whether to upgrade the billing account (needed to keep Cloud Run running; stays at ₹0 within the free quota, protected by the ₹100 alert and the Cloud Run spend cap).

## Open questions / parked
- Verify current free-tier limits (Supabase, Cloud Run, Vercel Hobby, GitHub Actions) at setup.
- LLM provider choice for Phase 4 (check no-training terms).
- SMS forwarder choice (Android vs iOS support for testers).
- Keep-alive mechanism for Supabase pause (e.g. scheduled ping).
- Gold and daily-price defaults in D-08 await explicit owner confirmation.
- Upgrade the GCP billing account before the free trial ends (~2027-02-27) to keep Cloud Run running; decide timing.
- GitHub Actions free allowance: 2,000 minutes vs dollar-based, check the live billing page when CI is written (S4).
