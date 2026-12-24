# cloud-run-service module
#
# One Cloud Run service sized to cost nothing while idle: it scales to zero, gets CPU
# only while serving a request, and has a hard cap on instances. The service runs as
# its own service account with no roles. CI deploys new images; Terraform owns
# everything else about the service.

terraform {
  required_version = ">= 1.6"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 6.0"
    }
  }
}

locals {
  labels = {
    cost-centre         = var.cost_centre
    data-classification = var.data_classification
    owner               = var.owner
  }
}

resource "google_service_account" "runtime" {
  project      = var.project_id
  account_id   = "${var.name}-run"
  display_name = "${var.name} Cloud Run runtime (no roles)"
}

resource "google_cloud_run_v2_service" "this" {
  project             = var.project_id
  name                = var.name
  location            = var.region
  ingress             = "INGRESS_TRAFFIC_ALL"
  deletion_protection = false
  labels              = local.labels

  template {
    service_account = google_service_account.runtime.email
    labels          = local.labels

    scaling {
      min_instance_count = 0
      max_instance_count = var.max_instances
    }

    containers {
      # CI deploys real images; this is only what the first apply starts with.
      image = var.initial_image

      ports {
        container_port = 8080
      }

      resources {
        limits = {
          cpu    = var.cpu
          memory = var.memory
        }
        # Bill CPU only while a request is being served.
        cpu_idle          = true
        startup_cpu_boost = false
      }

      dynamic "startup_probe" {
        for_each = var.health_check_path == null ? [] : [1]
        content {
          http_get {
            path = var.health_check_path
          }
          period_seconds    = 1
          failure_threshold = 10
        }
      }
    }
  }

  lifecycle {
    # CI owns the running image and the deploy metadata it writes.
    ignore_changes = [
      template[0].containers[0].image,
      client,
      client_version,
    ]
  }
}

resource "google_cloud_run_v2_service_iam_member" "public" {
  count    = var.public ? 1 : 0
  project  = var.project_id
  location = var.region
  name     = google_cloud_run_v2_service.this.name
  role     = "roles/run.invoker"
  member   = "allUsers"
}

# The deployer can roll out new revisions and act as the runtime account, nothing more.
resource "google_cloud_run_v2_service_iam_member" "deployer" {
  for_each = toset(var.deployer_members)
  project  = var.project_id
  location = var.region
  name     = google_cloud_run_v2_service.this.name
  role     = "roles/run.developer"
  member   = each.value
}

resource "google_service_account_iam_member" "deployer_act_as" {
  for_each           = toset(var.deployer_members)
  service_account_id = google_service_account.runtime.name
  role               = "roles/iam.serviceAccountUser"
  member             = each.value
}
