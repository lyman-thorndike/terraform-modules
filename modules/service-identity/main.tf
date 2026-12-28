# service-identity module
#
# The Google identities one service needs, with no key anywhere:
#
# - runtime: the account the service runs as. It has no roles.
# - deploy: CI's publish and deploy. Pushes images to the shared repository and may
#   act as the runtime account. Cloud Run's own grant on the service comes from the
#   cloud-run-service module.
# - infra (optional): applies the service's own Terraform. Cloud Run, acting as the
#   runtime account, and the service's state bucket; no IAM outside those.
# - plan (optional): plans that Terraform. Read-only, apart from the state lock.
#
# CI gets each identity from a Keycard zone through workload identity federation.
# Every CI identity has its own provider in the pool, which accepts only tokens for
# its audience whose subject is its Keycard application.
#
# None of these accounts can create service accounts or change IAM outside what is
# listed here, so the service's own pipelines can't widen their access. Whoever
# applies this module owns that.

terraform {
  required_version = ">= 1.9"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 6.0"
    }
  }
}

locals {
  pool_id = element(split("/", var.workload_identity_pool), 5)

  ci_inputs = merge(
    { deploy = var.deploy },
    var.infra == null ? {} : { infra = var.infra },
    var.plan == null ? {} : { plan = var.plan },
  )

  ci = {
    for key, identity in local.ci_inputs : key => {
      audience    = identity.audience
      subject     = identity.subject
      account_id  = coalesce(identity.account_id, "${var.name}-${key}")
      provider_id = coalesce(identity.provider_id, "${var.name}-${key}")
    }
  }
}

resource "google_service_account" "runtime" {
  project      = var.project_id
  account_id   = "${var.name}-run"
  display_name = "${var.name} Cloud Run runtime (no roles)"
}

resource "google_service_account" "ci" {
  for_each     = local.ci
  project      = var.project_id
  account_id   = each.value.account_id
  display_name = "${var.name} ${each.key}, from Keycard"
}

resource "google_iam_workload_identity_pool_provider" "ci" {
  for_each                           = local.ci
  project                            = var.project_id
  workload_identity_pool_id          = local.pool_id
  workload_identity_pool_provider_id = each.value.provider_id
  display_name                       = substr("${var.name} ${each.key}", 0, 32)
  description                        = "Keycard tokens for ${each.value.audience} whose subject is ${each.value.subject}"

  oidc {
    issuer_uri        = var.keycard_issuer
    allowed_audiences = [each.value.audience]
  }

  attribute_mapping = {
    "google.subject" = "assertion.sub"
  }
  attribute_condition = "assertion.sub == '${each.value.subject}'"
}

resource "google_service_account_iam_member" "federation" {
  for_each           = local.ci
  service_account_id = google_service_account.ci[each.key].name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principal://iam.googleapis.com/${var.workload_identity_pool}/subject/${each.value.subject}"
}

# --- deploy ----------------------------------------------------------------------

resource "google_artifact_registry_repository_iam_member" "deploy" {
  project    = var.project_id
  location   = var.artifact_registry_repository.location
  repository = var.artifact_registry_repository.name
  role       = "roles/artifactregistry.writer"
  member     = google_service_account.ci["deploy"].member
}

# deploy and infra both set the runtime account on the service.
resource "google_service_account_iam_member" "act_as_runtime" {
  for_each           = toset([for key in ["deploy", "infra"] : key if contains(keys(local.ci), key)])
  service_account_id = google_service_account.runtime.name
  role               = "roles/iam.serviceAccountUser"
  member             = google_service_account.ci[each.key].member
}

# --- infra and plan ----------------------------------------------------------------

# Cloud Run has no narrower grant that lets Terraform create a service, so this
# covers every Cloud Run service in the project. One project per team would close
# that.
resource "google_project_iam_member" "infra" {
  for_each = {
    for key, role in { infra = "roles/run.admin", plan = "roles/run.viewer" } : key => role
    if contains(keys(local.ci), key)
  }
  project = var.project_id
  role    = each.value
  member  = google_service_account.ci[each.key].member
}

# Both write the state lock.
resource "google_storage_bucket_iam_member" "state" {
  for_each = toset([for key in ["infra", "plan"] : key if contains(keys(local.ci), key)])
  bucket   = var.state_bucket
  role     = "roles/storage.objectUser"
  member   = google_service_account.ci[each.key].member
}
