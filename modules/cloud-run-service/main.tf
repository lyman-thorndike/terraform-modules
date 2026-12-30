# cloud-run-service module
#
# One Cloud Run service sized to cost nothing while idle: it scales to zero, gets CPU
# only while serving a request, and has a hard cap on instances. It runs as an account
# created elsewhere (the service-identity module), so the Terraform that calls this
# module needs no IAM rights over service accounts. CI deploys new images; Terraform
# owns everything else about the service.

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

resource "google_cloud_run_v2_service" "this" {
  project             = var.project_id
  name                = var.name
  location            = var.region
  ingress             = "INGRESS_TRAFFIC_ALL"
  deletion_protection = false
  labels              = local.labels

  template {
    service_account = var.service_account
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

# The deployer can roll out new revisions of this service, nothing more. Acting as the
# runtime account is granted with the account.
resource "google_cloud_run_v2_service_iam_member" "deployer" {
  for_each = toset(var.deployer_members)
  project  = var.project_id
  location = var.region
  name     = google_cloud_run_v2_service.this.name
  role     = "roles/run.developer"
  member   = each.value
}

# A custom hostname, mapped by Cloud Run itself: no load balancer, so it stays free.
# Google issues and renews the certificate once the hostname's DNS points at it (see
# the dns_records output); until then, creating the mapping may wait.
#
# Only a verified owner of the domain can create a mapping, and a service account
# often can't be made one, so a mapping is commonly created by hand and imported.
# Everything below that would replace it, and so need an owner again, is left alone:
# a mapping's labels can't change after it's created (so it gets none), and the
# fields Cloud Run fills in for a hand-made mapping are ignored.
resource "google_cloud_run_domain_mapping" "this" {
  count    = var.custom_domain == null ? 0 : 1
  project  = var.project_id
  location = var.region
  name     = var.custom_domain

  metadata {
    namespace = var.project_id
  }

  spec {
    route_name = google_cloud_run_v2_service.this.name
  }

  lifecycle {
    ignore_changes = [
      metadata[0].labels,
      metadata[0].terraform_labels,
      metadata[0].annotations,
      spec[0].certificate_mode,
      spec[0].force_override,
    ]
  }
}
