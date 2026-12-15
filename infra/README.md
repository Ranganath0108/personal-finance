# infra/

Terraform for GCP runs **only in GitHub Actions** (D-22). This folder also holds the one-time bootstrap that lets CI take over.

## One-time bootstrap (project owner only)

Creates the state bucket, the Workload Identity Federation pool (keyless GitHub auth, this repo only) and two service accounts: `tf-plan` (read-only, usable from any PR) and `tf-apply` (usable only from `refs/heads/main`).

1. Use a **separate gcloud configuration for the personal Google account** that owns the GCP project. Do not run this with a work account.
   ```
   gcloud config configurations create personal
   gcloud auth login            # sign in with the PERSONAL Google account
   gcloud config set project ranganath-project
   gcloud config get-value account    # must print the personal account
   ```
2. Preview, nothing is changed:
   ```
   DRY_RUN=1 ./infra/bootstrap.sh
   ```
3. Run it for real (it asks for confirmation and prints the active account first):
   ```
   ./infra/bootstrap.sh
   ```
4. Add the five values it prints as GitHub repository **variables** (Settings > Secrets and variables > Actions > Variables): `GCP_PROJECT_ID`, `GCP_WIF_PROVIDER`, `TF_PLAN_SA`, `TF_APPLY_SA`, `TF_STATE_BUCKET`. None of them is a secret, and there are no keys or tokens to store.

The script is safe to re-run: existing resources are skipped.

## Who can do what

| Identity | Can be used from | Can do |
|---|---|---|
| `tf-plan` | any workflow run of this repo, pull requests included | read project, read Terraform state, take the state lock (lock files only) |
| `tf-apply` | only a run on `refs/heads/main` of this repo | manage Cloud Run, Artifact Registry and service accounts; write Terraform state |

Fork pull requests carry a different repository claim and match neither account.

## API runtime config (task 7.10)

Cloud Run gets `SUPABASE_URL`, `SUPABASE_ANON_KEY` and `ALLOWED_ORIGINS` as environment variables from Terraform. CI passes them as `TF_VAR_*` from GitHub repository **variables**: `SUPABASE_PROJECT_REF` (already set for migrations; the URL is `https://<ref>.supabase.co`), `SUPABASE_ANON_KEY` (the publishable key) and `ALLOWED_ORIGINS` (the Vercel production URL, no trailing slash). All three are public values; the service-role key is never given to Cloud Run (D-27).

## Cloud Run spend cap (manual, D-20 / D-23)

Not managed by Terraform. In the Cloud Console, Billing > Budgets & alerts, the budget `cloud-run-spend-cap` is scoped to project `ranganath-project` and the Cloud Run service only, ₹300 per month, spend cap enabled, alerts at 50/80/100%. When it triggers, new Cloud Run usage pauses until the next month or until the cap is lifted; nothing is deleted. Enforcement lags, so small overages are still billed. Change it only in the console.

## Teardown

Delete the two service accounts, the `github` workload identity pool, and the state bucket from the console or with `gcloud`, in that order. Terraform-managed resources must be destroyed first.
