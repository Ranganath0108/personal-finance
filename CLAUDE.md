# Personal Finance & AI Financial Assistant

Web app to track cashflow and budgets, then investments, then auto-ingest bank/UPI alerts, then an AI advisor. Indian context (INR, UPI, FD/RD, MF, gold). Multi-user from day one (owner + testers).

## Hard constraint: zero recurring cost
Only permanent free tiers. No paid services. The one card-gated service allowed is GCP Cloud Run (permanent free tier) with a budget alert and max 2 instances. Free-tier limits change: verify before depending on one.

## Public repo
The GitHub repo is public. Never commit secrets, keys or tokens (project IDs and URLs are fine). Secret scanning and push protection are on (D-25).

## Stack (decided)
| Layer | Choice |
|---|---|
| Frontend | Next.js (App Router) + TypeScript, Tailwind, Recharts, TanStack Query |
| Frontend hosting | Vercel Hobby (non-commercial; if monetised, move to Cloudflare/OpenNext or Cloud Run) |
| Auth + DB | Supabase (Postgres, Auth, RLS), `@supabase/ssr` |
| Backend | FastAPI (Python) on GCP Cloud Run, scale-to-zero, max 2 instances |
| Python tooling | uv (lockfile `api/uv.lock`), Ruff, pytest |
| Jobs | GitHub Actions cron (Phase 2+) |
| CI/CD | GitHub Actions; infrastructure is Terraform, run only in CI (D-22); GCP via Workload Identity Federation (no stored keys) |
| AI (Phase 4) | Free-tier LLM API, anonymised input, suggest-and-approve |

## Repo layout (monorepo)
- `web/` Next.js app
- `api/` FastAPI app
- `supabase/migrations/` SQL migrations (source of truth for schema)
- `infra/` Terraform for GCP (Artifact Registry, Cloud Run, service accounts) plus the one-time `bootstrap.sh`
- `.github/workflows/` CI/CD

## Architecture rules
- **Next.js is UI only.** Pages + Supabase auth. No business logic in Next.js API routes.
- **All Phase 1 CRUD goes through FastAPI (D-27).** The web app signs in with Supabase Auth and calls the API with the user's token; FastAPI calls Supabase with that token so RLS still applies. Dashboard numbers come from Postgres views/RPC functions (`monthly_summary`, `budget_vs_actual`, `spend_by_category`), served by FastAPI, not JS aggregation.
- **Anything smart lives in FastAPI:** ingestion webhooks, parsing, prices, AI. FastAPI uses the Supabase service-role key server-side only and not for user data; never expose it to the browser.
- FastAPI grows with the stories (D-27); each endpoint is contract-first.
- **FastAPI endpoints are contract-first (D-18).** Write the endpoint's OpenAPI contract in the story PR before implementing it. `api/openapi.json` is committed and is the source of truth; CI fails on drift. Swagger UI stays on at `/docs`.

## Data rules
- Every user-owned table has `user_id` and an RLS policy `user_id = auth.uid()`. No table ships without RLS and a test for it.
- `categories.user_id IS NULL` = system default, readable by all.
- Money is `numeric(14,2)`, INR only for now. Never use floats.
- Soft-delete transactions (`deleted_at`).
- `transactions` dedupe: unique `(user_id, source, external_ref)`; `source` is manual | sms | email | statement.
- Schema changes only via migrations in `supabase/migrations/`. Conventions in `supabase/README.md`: forward-only, header per file, applied only by CI, depend only on the listed Supabase objects (D-26).

### Phase 1 tables
`profiles`, `accounts` (bank/cash/credit_card/wallet), `categories`, `transactions` (income/expense/transfer), `budgets` (unique per user, category, month).

### Deferred (hooks exist, do not build yet)
- Phase 2: `instruments`, `holdings`, `holding_transactions`, `prices` (daily close/NAV only; one generic "gold" type). Manual entry first, CSV later. No auto-sync.
- Phase 3: `raw_messages`, `parse_rules`. Parsers are pluggable: one rule row per bank/UPI format, never hardcoded per bank. Unmatched alerts go to an "unparsed" inbox. SMS needs a phone-side forwarder posting to the webhook; email via Gmail API/forwarding; PDF/CSV statement upload as fallback.
- Phase 4: `ai_consents`, `ai_suggestions`. See AI rules below.

## AI rules (Phase 4)
- Opt-in per user with a consent screen.
- Anonymise before sending: category totals, amounts, dates, generic merchant labels. Strip account numbers, names, UPI IDs, phone numbers.
- Pick a provider whose free-tier terms don't train on our data.
- Assistant is suggest-and-approve: it never changes money data on its own.

## Later, but design for it now
Dark mode (use theme tokens), offline/PWA sync, quick-add expense (lightweight endpoint). Do not build in Phase 1.

## Pipeline (from day one)
- PR: checks `web`, `api`, `api-docker`, `infra`, `db` and `api-it`, Vercel preview, and `terraform plan` for `infra/**` changes.
- Merge to main: Terraform apply, then build, push and deploy the API to Cloud Run with a live `/health` smoke test. The Vercel Git integration deploys production (D-21). Supabase migrations arrive in task 6.10.
- Terraform runs only in GitHub Actions, never on laptops.
- Artifact Registry keeps the 3 newest images (cleanup policy; free tier is 0.5 GB).
- GCP: budget alert (about 100 INR) and a Cloud Run spend cap, a manual console setting (D-23).

## Phase 1 plan
The stories S1-S14 live as GitHub issues, with tasks as checklists; `plan/phase-1.md` stays only as history.

1. Foundations: repo, Supabase project, GCP project + budget alert, verify free-tier limits.
2. Pipeline first (above).
3. Schema + RLS migrations, seed default categories, RLS tests.
4. Auth and responsive app shell, theme-ready.
5. Accounts, transaction CRUD with filters, monthly category budgets.
6. Dashboards: income vs expense, spend by category, budget vs actual, monthly trend.
7. Tester readiness: demo data, empty/error states, invite flow.

Done when a new tester can sign up, add accounts, log transactions, set budgets and see correct dashboards, with data isolated per user and every merge auto-deployed.

## Documentation rules
- **Ask before editing CLAUDE.md.** Whenever a decision, convention or constraint seems to warrant a CLAUDE.md change, propose the change and wait for approval. Never edit it silently.
- **Log decisions in [DECISIONS.md](DECISIONS.md).** Each decision gets an entry (date, context, options considered, decision, why, consequences). Add entries as they are made during discussion or implementation; reversed decisions are marked superseded, never deleted. Adding entries to DECISIONS.md does not need prior approval, but tell the user what was added.
- Open questions and parked ideas go in the "Open questions / parked" section of DECISIONS.md.

## Git conventions
- **One commit per task.** Each story is a GitHub issue with its tasks as a checklist; tick the task there when its commit is made. `plan/phase-1.md` is no longer the tracker.
- **Commit messages: Conventional Commits.** Subject `type(scope): imperative summary (#<story issue>)`, 72 chars or fewer, no trailing full stop (e.g. `feat(db): add transactions table (#12)`). Types: `feat`, `fix`, `docs`, `ci`, `build`, `refactor`, `test`, `chore`. Non-trivial changes get a body explaining why, wrapped at 72 chars. End with a `Refs #<story issue>` footer. Commits made before this rule (task-number subjects) stay as they are.
- **No Claude attribution.** Never add `Co-Authored-By: Claude` (or any Claude/Anthropic co-author or "Generated with" line) to commit messages or PR descriptions. Commits are authored by the repo-local git identity only.
- Commit identity is repo-local (`git config --local`); never touch the global git config.
- **Branch per story, PR per story.** Work on `story/s<N>-<name>` cut from `main`, one commit per task. When a story's last task is done, tell the user and ask before opening the PR (title = story name, description lists the tasks and ends with `Closes #<story issue>`, no Claude attribution). The user reviews and merges; then update local `main` and cut the next story branch.
- **Exception, bootstrap:** tasks 1.1-1.5 (no remote yet) go directly on `main`. From 2.1 onward, use story branches.
- **Ask before every commit.** Make the change, show what changed, and wait for the user's go-ahead before running `git commit`. This is a standing rule for all sessions; approval for one commit does not carry over to the next.
- **Never push directly to `main`.** Always push a feature/story/temporary branch and get changes into `main` only through a PR that the user merges. Never force-push `main`. The only possible exception is the one-time initial push that creates `main` in the empty GitHub repo, and only with the user's explicit approval. Enforced by the `protect-main` ruleset: a PR is required and the checks `web`, `api`, `api-docker`, `infra`, `db` and `api-it` must pass. If a required job is renamed, update the ruleset.
- Don't push, create remotes or open PRs without asking first.

## Working style
Keep it minimal: no speculative abstractions, no scaffolding for later phases. Mark deliberate shortcuts with a `ponytail:` comment naming the ceiling and upgrade path. Developer is a Java/Python full-stack dev: explain Next.js/Supabase specifics, not general concepts.
