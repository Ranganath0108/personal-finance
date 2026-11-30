resource "google_artifact_registry_repository" "api" {
  repository_id = "api"
  location      = var.region
  format        = "DOCKER"
  description   = "FastAPI container images"

  # Free tier is 0.5 GB (D-22, task 5.2). Images are ~50 MB; keep the 3 newest, drop the rest.
  # KEEP rules win over DELETE rules, so the image Cloud Run runs is never removed.
  cleanup_policy_dry_run = false

  cleanup_policies {
    id     = "keep-recent"
    action = "KEEP"
    most_recent_versions {
      keep_count = 3
    }
  }

  cleanup_policies {
    id     = "delete-older"
    action = "DELETE"
    condition {
      tag_state  = "ANY"
      older_than = "86400s"
    }
  }
}
