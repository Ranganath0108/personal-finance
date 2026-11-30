#!/usr/bin/env bash
# One-time GCP bootstrap for Terraform-in-CI (D-22). Run once by the project owner.
#
# Creates only what CI needs before it can take over:
#   - GCS bucket for Terraform state (versioned, private)
#   - Workload Identity Federation pool + GitHub provider (keyless auth, this repo only)
#   - two service accounts: tf-plan (read-only, any PR) and tf-apply (main branch only)
# Everything else (Artifact Registry, Cloud Run, ...) is managed by Terraform in CI.
#
# Safe to re-run: existing resources are skipped. Preview without changing anything:
#   DRY_RUN=1 ./infra/bootstrap.sh
set -euo pipefail

PROJECT_ID="${PROJECT_ID:-ranganath-project}"
GITHUB_REPO="${GITHUB_REPO:-Ranganath0108/personal-finance}"
# us-central1 keeps the state bucket inside the GCS always-free tier
STATE_LOCATION="${STATE_LOCATION:-us-central1}"
BUCKET="${BUCKET:-${PROJECT_ID}-tfstate}"
POOL="github"
PROVIDER="github-oidc"
DRY_RUN="${DRY_RUN:-0}"

PLAN_EMAIL="tf-plan@${PROJECT_ID}.iam.gserviceaccount.com"
APPLY_EMAIL="tf-apply@${PROJECT_ID}.iam.gserviceaccount.com"

run() {
  if [ "$DRY_RUN" = 1 ]; then echo "+ $*"; else "$@"; fi
}

# new service accounts take a few seconds to become visible to IAM
retry() {
  if [ "$DRY_RUN" = 1 ]; then echo "+ $*"; return 0; fi
  for _ in 1 2 3 4 5 6; do
    "$@" && return 0
    sleep 5
  done
  echo "FAILED after retries: $*" >&2
  return 1
}

echo "Project : $PROJECT_ID"
echo "Repo    : $GITHUB_REPO"
echo "Bucket  : gs://$BUCKET ($STATE_LOCATION)"
echo "Account : $(gcloud config get-value account 2>/dev/null || echo unknown)   <-- must be the PERSONAL Google account that owns $PROJECT_ID"
if [ "$DRY_RUN" = 1 ]; then
  echo "DRY RUN: nothing will be changed."
else
  read -r -p "Create/verify these resources? [y/N] " answer
  [ "$answer" = "y" ] || { echo "Aborted."; exit 1; }
fi

if [ "$DRY_RUN" = 1 ]; then
  PROJECT_NUMBER="PROJECT_NUMBER"
else
  PROJECT_NUMBER="$(gcloud projects describe "$PROJECT_ID" --format='value(projectNumber)')"
fi

# Pin the provider to the numeric repo id too, so a deleted-and-recreated repo
# with the same name cannot reuse this trust.
REPO_ID="$(curl -fsS "https://api.github.com/repos/${GITHUB_REPO}" |
  python3 -I -c 'import json,sys; print(json.load(sys.stdin)["id"])')"
echo "Repo id : $REPO_ID"

echo "== APIs =="
run gcloud services enable \
  iam.googleapis.com iamcredentials.googleapis.com sts.googleapis.com \
  cloudresourcemanager.googleapis.com serviceusage.googleapis.com storage.googleapis.com \
  --project "$PROJECT_ID"

echo "== State bucket =="
if ! gcloud storage buckets describe "gs://$BUCKET" >/dev/null 2>&1; then
  run gcloud storage buckets create "gs://$BUCKET" --project "$PROJECT_ID" \
    --location "$STATE_LOCATION" --uniform-bucket-level-access --public-access-prevention
fi
run gcloud storage buckets update "gs://$BUCKET" --versioning
LIFECYCLE="$(mktemp)"
echo '{"rule":[{"action":{"type":"Delete"},"condition":{"isLive":false,"numNewerVersions":10}}]}' >"$LIFECYCLE"
run gcloud storage buckets update "gs://$BUCKET" --lifecycle-file="$LIFECYCLE"

echo "== Workload Identity Federation =="
if ! gcloud iam workload-identity-pools describe "$POOL" --project "$PROJECT_ID" --location global >/dev/null 2>&1; then
  run gcloud iam workload-identity-pools create "$POOL" --project "$PROJECT_ID" \
    --location global --display-name "GitHub Actions"
fi
if ! gcloud iam workload-identity-pools providers describe "$PROVIDER" --project "$PROJECT_ID" \
  --location global --workload-identity-pool "$POOL" >/dev/null 2>&1; then
  run gcloud iam workload-identity-pools providers create-oidc "$PROVIDER" \
    --project "$PROJECT_ID" --location global --workload-identity-pool "$POOL" \
    --display-name "GitHub OIDC" \
    --issuer-uri "https://token.actions.githubusercontent.com" \
    --attribute-mapping "google.subject=assertion.sub,attribute.repository=assertion.repository,attribute.ref=assertion.ref" \
    --attribute-condition "assertion.repository=='${GITHUB_REPO}' && assertion.repository_id=='${REPO_ID}'"
fi

echo "== Service accounts =="
for sa in tf-plan tf-apply; do
  if ! gcloud iam service-accounts describe "${sa}@${PROJECT_ID}.iam.gserviceaccount.com" \
    --project "$PROJECT_ID" >/dev/null 2>&1; then
    run gcloud iam service-accounts create "$sa" --project "$PROJECT_ID" \
      --display-name "Terraform ${sa#tf-} (GitHub Actions)"
  fi
done

POOL_PRINCIPAL="principalSet://iam.googleapis.com/projects/${PROJECT_NUMBER}/locations/global/workloadIdentityPools/${POOL}"

echo "== Who may impersonate which account =="
# plan: any run of this repo (pull requests included). The account itself is read-only.
retry gcloud iam service-accounts add-iam-policy-binding "$PLAN_EMAIL" --project "$PROJECT_ID" \
  --role roles/iam.workloadIdentityUser --member "${POOL_PRINCIPAL}/attribute.repository/${GITHUB_REPO}"
# apply: only runs on refs/heads/main. Pull-request runs carry refs/pull/N/merge and cannot match.
retry gcloud iam service-accounts add-iam-policy-binding "$APPLY_EMAIL" --project "$PROJECT_ID" \
  --role roles/iam.workloadIdentityUser --member "${POOL_PRINCIPAL}/attribute.ref/refs/heads/main"

echo "== Roles: tf-plan (read-only) =="
for role in roles/viewer roles/iam.securityReviewer; do
  retry gcloud projects add-iam-policy-binding "$PROJECT_ID" --condition=None --quiet \
    --member "serviceAccount:${PLAN_EMAIL}" --role "$role" --format=none
done
retry gcloud storage buckets add-iam-policy-binding "gs://$BUCKET" \
  --member "serviceAccount:${PLAN_EMAIL}" --role roles/storage.objectViewer --format=none
# The GCS backend writes a lock object even for plan. Allow that, for *.tflock objects only,
# so tf-plan still cannot change the state file itself.
retry gcloud storage buckets add-iam-policy-binding "gs://$BUCKET" \
  --member "serviceAccount:${PLAN_EMAIL}" --role roles/storage.objectUser \
  --condition='title=tflock-only,expression=resource.name.endsWith(".tflock")' --format=none

echo "== Roles: tf-apply =="
# ponytail: serviceAccountAdmin can still widen access to service accounts; tighten with
# IAM conditions if more people ever get merge rights.
for role in roles/viewer roles/run.admin roles/artifactregistry.admin \
  roles/iam.serviceAccountAdmin roles/iam.serviceAccountUser; do
  retry gcloud projects add-iam-policy-binding "$PROJECT_ID" --condition=None --quiet \
    --member "serviceAccount:${APPLY_EMAIL}" --role "$role" --format=none
done
retry gcloud storage buckets add-iam-policy-binding "gs://$BUCKET" \
  --member "serviceAccount:${APPLY_EMAIL}" --role roles/storage.objectAdmin --format=none

echo "== Initial empty Terraform state =="
# tf-plan cannot write the state file, and Terraform tries to create it on first init.
# Seed an empty one once so PR plans work before the first apply. --no-clobber means a
# real state file is never overwritten.
STATE_OBJECT="gs://$BUCKET/terraform/state/default.tfstate"
if [ "$DRY_RUN" = 1 ]; then
  echo "+ upload empty state to $STATE_OBJECT (only if missing)"
else
  SEED="$(mktemp)"
  python3 -I -c 'import json,uuid; print(json.dumps({"version":4,"terraform_version":"1.9.0","serial":0,"lineage":str(uuid.uuid4()),"outputs":{},"resources":[],"check_results":None}))' >"$SEED"
  gcloud storage cp --no-clobber "$SEED" "$STATE_OBJECT"
  rm -f "$SEED"
fi

cat <<OUT

Done. Add these as GitHub repository *variables* (Settings > Secrets and variables > Actions > Variables).
None of them is a secret.

  GCP_PROJECT_ID    = ${PROJECT_ID}
  GCP_WIF_PROVIDER  = projects/${PROJECT_NUMBER}/locations/global/workloadIdentityPools/${POOL}/providers/${PROVIDER}
  TF_PLAN_SA        = ${PLAN_EMAIL}
  TF_APPLY_SA       = ${APPLY_EMAIL}
  TF_STATE_BUCKET   = ${BUCKET}
OUT
