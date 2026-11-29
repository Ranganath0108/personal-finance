# Phase 1: Core cashflow & budgeting

**Outcome:** a tester can sign up, add accounts, log income/expenses/transfers, set monthly category budgets and see correct dashboards. Data is isolated per user and every merge auto-deploys.

Each task is one small sitting (minutes, not hours) with one checkable result. Tick a box only when it is done and verified. Stories group the tasks; build in order.

---

## S1 · Repo foundation
- [x] 1.1 `git init` on branch `main`
- [x] 1.2 Add `.gitignore` (node, python, env files, `.DS_Store`)
- [ ] 1.3 Add stub `README.md`
- [ ] 1.4 First commit (CLAUDE.md, DECISIONS.md, plan/, README, .gitignore)
- [ ] 1.5 Create private GitHub repo and push (outward-facing: confirm first)
- [ ] 1.6 Scaffold `web/` with create-next-app (TS, Tailwind, App Router)
- [ ] 1.7 Scaffold `api/` FastAPI with `/health`
- [ ] 1.8 Lint/format config: ESLint + Prettier (web), Ruff (api)
- [ ] 1.9 `.env.example` for web and api (no secrets)

## S2 · Cloud accounts
- [ ] 2.1 Create Supabase project
- [ ] 2.2 `supabase init` and link to the project
- [ ] 2.3 Create GCP project
- [ ] 2.4 Set GCP budget alert (~₹100)
- [ ] 2.5 Enable Cloud Run and Artifact Registry APIs
- [ ] 2.6 Create and link Vercel project
- [ ] 2.7 Re-verify free-tier limits; note results in DECISIONS.md

## S3 · CI (pull requests)
- [ ] 3.1 Workflow: web lint + build
- [ ] 3.2 Workflow: api lint + test
- [ ] 3.3 `api/Dockerfile`
- [ ] 3.4 CI step: Docker build
- [ ] 3.5 Vercel preview deploy per PR

## S4 · CD (merge to main)
- [ ] 4.1 GCP Workload Identity Federation for GitHub
- [ ] 4.2 Workflow: deploy api to Cloud Run (max 2 instances)
- [ ] 4.3 Step: prune old images
- [ ] 4.4 Workflow: `vercel deploy --prebuilt --prod`
- [ ] 4.5 Workflow: apply Supabase migrations

## S5 · Schema & RLS
- [ ] 5.1 Migration: `profiles` + auto-create on signup
- [ ] 5.2 Migration: `accounts`
- [ ] 5.3 Migration: `categories` (NULL `user_id` = system)
- [ ] 5.4 Migration: `transactions` (dedupe unique index, soft delete)
- [ ] 5.5 Migration: `budgets`
- [ ] 5.6 RLS policies for all tables
- [ ] 5.7 Seed default categories
- [ ] 5.8 RLS tests: user A cannot touch user B's rows

## S6 · Auth & app shell
- [ ] 6.1 Supabase client setup (`@supabase/ssr`)
- [ ] 6.2 Sign-up page
- [ ] 6.3 Sign-in page
- [ ] 6.4 Sign-out
- [ ] 6.5 Protect routes (redirect when logged out)
- [ ] 6.6 Responsive layout shell (nav works on phone and desktop)
- [ ] 6.7 Theme tokens (ready for dark mode later)

## S7 · Accounts
- [ ] 7.1 List accounts
- [ ] 7.2 Create account form
- [ ] 7.3 Edit and archive account
- [ ] 7.4 Show current balance per account

## S8 · Transactions
- [ ] 8.1 Add expense form
- [ ] 8.2 List transactions (basic)
- [ ] 8.3 Add income
- [ ] 8.4 Add transfer between accounts
- [ ] 8.5 Edit transaction
- [ ] 8.6 Soft-delete transaction
- [ ] 8.7 Filters: date, account, category, kind
- [ ] 8.8 Pagination
- [ ] 8.9 Custom user categories

## S9 · Budgets
- [ ] 9.1 Set a category budget for a month
- [ ] 9.2 List budgets for a month
- [ ] 9.3 Copy last month's budgets
- [ ] 9.4 Spent vs budget with over-budget highlight

## S10 · Dashboard queries
- [ ] 10.1 `monthly_summary`
- [ ] 10.2 `spend_by_category`
- [ ] 10.3 `budget_vs_actual`
- [ ] 10.4 Monthly trend
- [ ] 10.5 Fixture tests (transfers excluded from income/expense)

## S11 · Dashboard UI
- [ ] 11.1 Month selector
- [ ] 11.2 Summary cards (income, expense, net)
- [ ] 11.3 Spend-by-category chart
- [ ] 11.4 Budget vs actual chart
- [ ] 11.5 6-month trend chart
- [ ] 11.6 Empty states

## S12 · Tester readiness
- [ ] 12.1 Error and loading states
- [ ] 12.2 Input validation
- [ ] 12.3 Supabase keep-alive ping
- [ ] 12.4 Document the invite process
- [ ] 12.5 End-to-end smoke test against production
