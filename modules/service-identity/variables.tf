variable "name" {
  type        = string
  description = "Service name, which prefixes the accounts and providers it creates. 1-19 lowercase letters, digits and hyphens, so that <name>-infra fits a provider ID and <name>-plan an account ID."

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{0,18}$", var.name))
    error_message = "name must be 1-19 lowercase letters, digits and hyphens, starting with a letter."
  }
}

variable "project_id" {
  type        = string
  description = "Google Cloud project the service runs in."
}

variable "workload_identity_pool" {
  type        = string
  description = "Full name of the workload identity pool that trusts Keycard, projects/<number>/locations/global/workloadIdentityPools/<id>, in project_id."

  validation {
    condition     = can(regex("^projects/[0-9]+/locations/global/workloadIdentityPools/[a-z0-9-]+$", var.workload_identity_pool))
    error_message = "workload_identity_pool must be projects/<number>/locations/global/workloadIdentityPools/<id>."
  }
}

variable "keycard_issuer" {
  type        = string
  description = "URL of the Keycard zone that signs the CI identities' tokens."
}

variable "artifact_registry_repository" {
  type = object({
    location = string
    name     = string
  })
  description = "The repository in project_id that deploy pushes images to."
}

variable "deploy" {
  type = object({
    audience    = string
    subject     = string
    account_id  = optional(string)
    provider_id = optional(string)
  })
  description = "The Keycard resource (audience) and application (subject) publish and deploy use. account_id and provider_id default to <name>-deploy; set them to adopt existing ones."
}

variable "infra" {
  type = object({
    audience    = string
    subject     = string
    account_id  = optional(string)
    provider_id = optional(string)
  })
  description = "The Keycard resource and application that apply the service's Terraform, or null for none. Needs state_bucket."
  default     = null
}

variable "plan" {
  type = object({
    audience    = string
    subject     = string
    account_id  = optional(string)
    provider_id = optional(string)
  })
  description = "The Keycard resource and application that plan the service's Terraform, or null for none. Needs state_bucket."
  default     = null
}

variable "state_bucket" {
  type        = string
  description = "Bucket holding the service's Terraform state, which infra and plan may read and lock. Required with either."
  default     = null

  validation {
    condition     = (var.infra == null && var.plan == null) || var.state_bucket != null
    error_message = "state_bucket is required when infra or plan is set."
  }
}
