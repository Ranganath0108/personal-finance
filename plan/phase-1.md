# Phase 1: Core cashflow & budgeting

**Outcome:** a tester can sign up, add accounts, log income/expenses/transfers, set monthly category budgets and see correct dashboards. Data is isolated per user and every merge auto-deploys.

Each task is one small sitting (minutes, not hours) with one checkable result. Tick a box only when it is done and verified. Stories group the tasks; build in order.

---

## S1 · Repo foundation
- [x] 1.1 `git init` on branch `main`
- [x] 1.2 Add `.gitignore` (node, python, env files, `.DS_Store`)
- [x] 1.3 Add stub `README.md`
- [x] 1.4 First commit (CLAUDE.md, DECISIONS.md, plan/, README, .gitignore)
- [x] 1.5 Create private GitHub repo and push (outward-facing: confirm first)

## S2 · App scaffolding
Branch: `story/s2-app-scaffolding` (first story that gets a PR).
- [x] 2.1 Scaffold `web/` with create-next-app (TS, Tailwind, App Router)
- [x] 2.2 Scaffold `api/` FastAPI with `/health`
- [x] 2.3 Lint/format config: ESLint + Prettier (web), Ruff (api)
- [x] 2.4 `.env.example` for web and api (no secrets)
- [x] 2.5 Export `api/openapi.json` from the FastAPI app (script + commit the file); Swagger stays at `/docs`

## S3 · Cloud accounts
- [x] 3.1 Create Supabase project
- [x] 3.2 `supabase init` and link to the project
- [x] 3.3 Create GCP project (project ID: `ranganath-project`, org `ranganathswamy-ys-org`, shared personal project)
- [x] 3.4 Set GCP budget alert (~₹100) (a "₹100 Monthly budget alert" already exists; verify its scope and notification email instead of creating another)
- [x] 3.5 Enable Cloud Run and Artifact Registry APIs
- [x] 3.6 Create and link Vercel project (project `personal-finance-web`, team `Ranganath_team` Hobby, root `web`, live at personal-finance-web-psi.vercel.app; Vercel Git integration deploys for now, see D-21)
- [x] 3.7 Re-verify free-tier limits and spend-cap behaviour; note results in DECISIONS.md
- [x] 3.8 Create a spend-cap budget scoped to Cloud Run only in `ranganath-project` (after 3.5; D-20) (created `cloud-run-spend-cap`: ₹300 monthly, Cloud Run only, alerts 50/80/100%; tune the amount in 5.7)

## S4 · CI (pull requests)
- [x] 4.1 Workflow: web lint + build
- [x] 4.2 Workflow: api lint + test
- [x] 4.3 `api/Dockerfile`
- [x] 4.4 CI step: Docker build
- [x] 4.6 CI step: fail if `api/openapi.json` is out of date with the code (contract drift check) (runs as part of pytest in api-ci, confirmed green on the S4 PR)
- [x] 4.5 Vercel preview deploy per PR (Vercel Git integration builds a preview on every PR, confirmed on the S4 PR)

## S5 · CD (merge to main)
Branch: `story/s5-cd`. Terraform runs in GitHub Actions, not on laptops (D-22). Cloud Run region: `asia-south1` (Mumbai), tentative until 5.2 confirms the free quota applies there.
- [x] 5.1 `infra/bootstrap.sh` (run once by the owner): GCS state bucket, Workload Identity Federation pool and GitHub provider, read-only plan service account and apply service account (apply usable only from `refs/heads/main` of this repo) (run and verified; five GitHub variables set)
- [x] 5.2 Verify Cloud Run and Artifact Registry free-tier rules for `asia-south1`; record in DECISIONS.md (Mumbai confirmed Tier 1 from Google; Artifact Registry quota only from third-party sources, mitigated by cleanup policy; see DECISIONS.md)
- [x] 5.3 `infra/` Terraform skeleton with GCS backend; `terraform fmt` and `validate` in CI (local fmt and validate pass; CI runs on the first S5 PR)
- [x] 5.4 Workflow: `terraform plan` on PRs touching `infra/**` (plan service account, read-only) (first real run happens on the S5 PR)
- [x] 5.5 Workflow: `terraform apply` on merge to `main` (apply service account, serialised, state locking) (first real run after the S5 PR merges)
- [x] 5.6 Terraform: Artifact Registry repo with an image cleanup policy (repo `api` in asia-south1, keeps 3 newest images; created on merge by 5.5)
- [x] 5.7 Terraform: Cloud Run runtime service account (minimal roles) (`api-runtime`, no roles in Phase 1)
- [x] 5.8 Terraform: Cloud Run service (scale to zero, max 2 instances, small CPU/memory, public) (placeholder image until 5.9; created on merge by 5.5)
- [x] 5.9 Workflow: on merge, build, push and deploy the API to Cloud Run, then smoke-test the live `/health` (job `api` in deploy.yml waits on job `infra`; deploy service account in Terraform; first real run after the S5 PR merges)
- [x] 5.10 Verify the Vercel production deploy on merge (D-21) (confirmed: Production deployment of 7d8ef3d on main, Ready, triggered by the S5 merge)
- [x] 5.11 Cloud Run spend cap as code if Terraform supports it, otherwise document the manual step (D-20) (Terraform support unconfirmed and would need billing-account rights for tf-apply; kept manual and documented, see D-23)
- [x] 5.12 Verify the spend cap with a tiny test cap, then restore the real limit (₹300) (dropped by decision: see D-24; the cap is trusted per Google docs, not live-tested)
- [x] 5.13 Turn on GitHub branch protection for `main` (require PR and passing `web-ci`/`api-ci`, no force push) and restrict fork-PR workflows, enable secret scanning and push protection (ruleset `protect-main` active, secret scanning and push protection on; fork-PR approval setting skipped, see D-25)

(The Supabase migrations workflow moves to S6, after the first migration exists.)

## S6 · Schema & RLS
- [x] 6.1 Migration: `profiles` + auto-create on signup (verified on local Supabase: signup trigger, RLS isolation, API exposure)
- [x] 6.2 Migration: `accounts` (verified on local Supabase: RLS isolation, constraints, grants)
- [x] 6.3 Migration: `categories` (NULL `user_id` = system) (verified on local Supabase)
- [x] 6.4 Migration: `transactions` (dedupe unique index, soft delete) (one row per transfer, composite keys to accounts; verified on local Supabase with pgTAP tests)
- [x] 6.5 Migration: `budgets` (three kinds: total spending limit, category limit, total income target; verified on local Supabase with pgTAP tests)
- [x] 6.6 RLS policies for all tables (reviewed on the live database: 15 policies, RLS on everywhere; found and removed extra TRUNCATE/REFERENCES/TRIGGER/MAINTAIN privileges, added guard tests; see D-30)
- [x] 6.7 Seed default categories (19 expense and 8 income system categories; verified with pgTAP)
- [x] 6.8 `docker-compose` Postgres 17 with a small Supabase shim (roles, `auth.users`, `auth.uid()`) that runs all migrations, so the database tests can run against plain Postgres (`docker/db/test.sh`; all 112 assertions pass)
- [x] 6.9 RLS and database tests in CI: run `supabase/tests/database/` on every PR (pgTAP tests exist for every table, plus security guards from 6.6; uses the 6.8 database) (workflow `db-ci`, job `db`; make it a required check in the ruleset)
- [ ] 6.10 Workflow: apply Supabase migrations on merge to `main` (needs a Supabase access token and DB password as GitHub secrets) (one run at a time via a `concurrency` group)

## S7 · Auth & app shell
Per D-27, the web app calls FastAPI for all data; Supabase is used for sign-in only.
- [ ] 7.1 Supabase client setup (`@supabase/ssr`)
- [ ] 7.2 Sign-up page
- [ ] 7.3 Sign-in page
- [ ] 7.4 Sign-out
- [ ] 7.5 Protect routes (redirect when logged out)
- [ ] 7.6 Responsive layout shell (nav works on phone and desktop)
- [ ] 7.7 Theme tokens (ready for dark mode later)
- [ ] 7.8 API: verify the Supabase access token on requests; Supabase client that forwards the user's token (RLS still applies); a protected `GET /me` to prove it (contract first)
- [ ] 7.9 Web: API client helper that sends the user's token (TanStack Query)

## S8 · Accounts
API first (contract-first, D-18), then the UI calls it. Task 8.5 comes before 8.1 to 8.4.
- [ ] 8.1 List accounts
- [ ] 8.2 Create account form
- [ ] 8.3 Edit and archive account
- [ ] 8.4 Show current balance per account
- [ ] 8.5 API: accounts endpoints (list, create, edit/archive, balance), contract first

## S9 · Transactions
API first (9.10 to 9.12), then the UI calls it. A transfer is a single row with two accounts (D-28).
- [ ] 9.1 Add expense form
- [ ] 9.2 List transactions (basic)
- [ ] 9.3 Add income
- [ ] 9.4 Add transfer between accounts
- [ ] 9.5 Edit transaction
- [ ] 9.6 Soft-delete transaction
- [ ] 9.7 Filters: date, account, category, kind
- [ ] 9.8 Pagination
- [ ] 9.9 Custom user categories
- [ ] 9.10 API: transaction endpoints (create expense/income, list with filters and pagination, edit, soft-delete), contract first
- [ ] 9.11 API: transfer endpoint (a transfer is one row with two accounts, so no database function is needed; D-28)
- [ ] 9.12 API: category endpoints (list system and own, create custom); reject a custom name that duplicates an active system default of the same kind (not enforced in the database)

## S10 · Budgets
API first (10.5), then the UI calls it.
- [ ] 10.1 Set a category budget for a month
- [ ] 10.2 List budgets for a month
- [ ] 10.3 Copy last month's budgets
- [ ] 10.4 Spent vs budget with over-budget highlight
- [ ] 10.5 API: budget endpoints (set, list, copy last month, spent vs budget), contract first; the API owns the business rules (category is system or own and an expense category, warn when category budgets exceed the total limit; D-29)

## S11 · Dashboard queries
The Postgres views/RPCs stay; task 11.6 serves them through FastAPI.
- [ ] 11.1 `monthly_summary`
- [ ] 11.2 `spend_by_category`
- [ ] 11.3 `budget_vs_actual`
- [ ] 11.4 Monthly trend
- [ ] 11.5 Fixture tests (transfers excluded from income/expense)
- [ ] 11.6 API: dashboard endpoints serving 11.1 to 11.4

## S12 · Dashboard UI
- [ ] 12.1 Month selector
- [ ] 12.2 Summary cards (income, expense, net)
- [ ] 12.3 Spend-by-category chart
- [ ] 12.4 Budget vs actual chart
- [ ] 12.5 6-month trend chart
- [ ] 12.6 Empty states

## S13 · Tester readiness
- [ ] 13.1 Error and loading states
- [ ] 13.2 Input validation
- [ ] 13.3 Supabase keep-alive ping
- [ ] 13.4 Document the invite process
- [ ] 13.5 End-to-end smoke test against production

## S14 · Run everything with Docker Compose
For developers (friends contributing) and end users who self-host (D-31). Builds on the test database from 6.8. Do after the app has real features.
- [ ] 14.1 `web/Dockerfile` (small multi-stage Next.js image) and `.dockerignore`
- [ ] 14.2 Extend `docker-compose.yml` with Supabase Auth, the API and the web app behind a profile, leaving the test database as it is
- [ ] 14.3 `.env.example` for the stack plus a script that generates the JWT secret and keys (no secrets committed)
- [ ] 14.4 Self-hosting guide in the README: start, first sign-up, backup, update
- [ ] 14.5 CI check that the stack starts and the API `/health` and the web app respond
