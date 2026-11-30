# All service accounts and what they may do, in one place.
# (tf-plan and tf-apply are created by bootstrap.sh, outside Terraform.)

data "google_project" "this" {}

# --- api-runtime: identity the API container runs as ---
# No roles on purpose: Phase 1 serves only /health.
# Add the narrowest role per need later (e.g. Secret Manager accessor), never project-wide editor.
resource "google_service_account" "api_runtime" {
  account_id   = "api-runtime"
  display_name = "FastAPI runtime (Cloud Run)"
}

# --- deploy: identity the deploy workflow uses to push the image and roll out Cloud Run ---
# Separate from tf-apply (infrastructure) so each can only do its own job.
resource "google_service_account" "deploy" {
  account_id   = "deploy"
  display_name = "API deploy (GitHub Actions)"
}

# Only runs on refs/heads/main of the repo restricted in the WIF provider (bootstrap.sh).
resource "google_service_account_iam_member" "deploy_wif" {
  service_account_id = google_service_account.deploy.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/projects/${data.google_project.this.number}/locations/global/workloadIdentityPools/github/attribute.ref/refs/heads/main"
}

resource "google_artifact_registry_repository_iam_member" "deploy_push" {
  repository = google_artifact_registry_repository.api.name
  location   = google_artifact_registry_repository.api.location
  role       = "roles/artifactregistry.writer"
  member     = "serviceAccount:${google_service_account.deploy.email}"
}

resource "google_cloud_run_v2_service_iam_member" "deploy_run" {
  name     = google_cloud_run_v2_service.api.name
  location = google_cloud_run_v2_service.api.location
  role     = "roles/run.developer"
  member   = "serviceAccount:${google_service_account.deploy.email}"
}

# Deploying a revision that runs as api-runtime requires "act as" on it.
resource "google_service_account_iam_member" "deploy_acts_as_runtime" {
  service_account_id = google_service_account.api_runtime.name
  role               = "roles/iam.serviceAccountUser"
  member             = "serviceAccount:${google_service_account.deploy.email}"
}
