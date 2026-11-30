terraform {
  required_version = ">= 1.9"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 7.0"
    }
  }

  # State lives in the bucket created by bootstrap.sh. Backend blocks cannot use
  # variables, so the name is literal (not a secret).
  backend "gcs" {
    bucket = "ranganath-project-tfstate"
    prefix = "terraform/state"
  }
}
