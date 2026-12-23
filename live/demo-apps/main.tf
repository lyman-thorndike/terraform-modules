# demo-apps: the Google Cloud project that hosts the estate's mocked demo services.
#
# Everything here is sized for Google's free tier: services scale to zero, CPU is billed
# only while serving, instances are capped, and old images are cleaned up. The project
# itself is created by hand (it needs billing-account permissions); this configuration
# manages what runs inside it.

terraform {
  required_version = ">= 1.6"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 7.0"
    }
  }
  backend "gcs" {
    # Set with -backend-config="bucket=<project_id>-tfstate"; see README.md.
    prefix = "demo-apps"
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
}

locals {
  labels = {
    cost-centre         = var.cost_centre
    data-classification = "public"
    owner               = var.owner
  }
}

resource "google_project_service" "services" {
  for_each = toset([
    "run.googleapis.com",
    "artifactregistry.googleapis.com",
    "iam.googleapis.com",
    "billingbudgets.googleapis.com",
  ])
  service            = each.value
  disable_on_destroy = false
}

# One repository for every demo service's images. Only the newest few versions of each
# image are kept, so storage stays inside the free 0.5 GB.
resource "google_artifact_registry_repository" "images" {
  repository_id = "demo-apps"
  location      = var.region
  format        = "DOCKER"
  description   = "Images for the mocked demo services"
  labels        = local.labels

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

  depends_on = [google_project_service.services]
}

resource "google_artifact_registry_repository_iam_member" "deployer" {
  for_each   = toset(var.deployer_members)
  location   = google_artifact_registry_repository.images.location
  repository = google_artifact_registry_repository.images.name
  role       = "roles/artifactregistry.writer"
  member     = each.value
}

module "fx_aggregator" {
  source = "../../modules/cloud-run-service"

  name                = "fx-aggregator"
  project_id          = var.project_id
  region              = var.region
  public              = true
  deployer_members    = var.deployer_members
  health_check_path   = "/actuator/health/readiness"
  cost_centre         = var.cost_centre
  data_classification = "public"
  owner               = "sam-whitaker"

  depends_on = [google_project_service.services]
}

# Optional spend alert on this project's spend.
resource "google_billing_budget" "demo_apps" {
  count           = var.billing_account == null ? 0 : 1
  billing_account = var.billing_account
  display_name    = "demo-apps"

  budget_filter {
    projects = ["projects/${data.google_project.this.number}"]
  }

  amount {
    specified_amount {
      currency_code = "USD"
      units         = tostring(var.monthly_budget_usd)
    }
  }

  threshold_rules {
    threshold_percent = 0.5
  }
  threshold_rules {
    threshold_percent = 1.0
  }
}

data "google_project" "this" {}
