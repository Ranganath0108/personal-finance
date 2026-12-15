resource "google_cloud_run_v2_service" "api" {
  name     = "api"
  location = var.region
  ingress  = "INGRESS_TRAFFIC_ALL"

  # ponytail: teardown is `terraform destroy`; turn protection on once there is real data behind the API.
  deletion_protection = false

  template {
    service_account = google_service_account.api_runtime.email

    # Scale to zero when idle, never more than 2 instances (hard constraint in CLAUDE.md).
    scaling {
      min_instance_count = 0
      max_instance_count = 2
    }

    containers {
      # Placeholder so the service can exist before our first image is pushed.
      # Task 5.9 deploys the real image; ignore_changes below stops Terraform reverting it.
      image = "us-docker.pkg.dev/cloudrun/container/hello"

      resources {
        limits = {
          cpu    = "1"
          memory = "256Mi"
        }
        cpu_idle = true # CPU only while handling a request (request-based billing, free tier)
      }

      env {
        name  = "SUPABASE_URL"
        value = var.supabase_url
      }
      env {
        name  = "SUPABASE_ANON_KEY"
        value = var.supabase_anon_key
      }
      env {
        name  = "ALLOWED_ORIGINS"
        value = var.allowed_origins
      }
    }
  }

  lifecycle {
    ignore_changes = [
      template[0].containers[0].image,
      client,
      client_version,
    ]
  }
}

# Public API: Supabase auth and RLS protect data, not network access. Docs stay at /docs.
resource "google_cloud_run_v2_service_iam_member" "public" {
  name     = google_cloud_run_v2_service.api.name
  location = google_cloud_run_v2_service.api.location
  role     = "roles/run.invoker"
  member   = "allUsers"
}

output "api_url" {
  value = google_cloud_run_v2_service.api.uri
}
