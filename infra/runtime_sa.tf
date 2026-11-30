# Identity the API container runs as. No roles on purpose: Phase 1 serves only /health.
# Add the narrowest role per need later (e.g. Secret Manager accessor), never project-wide editor.
resource "google_service_account" "api_runtime" {
  account_id   = "api-runtime"
  display_name = "FastAPI runtime (Cloud Run)"
}
