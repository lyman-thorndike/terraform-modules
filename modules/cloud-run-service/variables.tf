variable "name" {
  type        = string
  description = "Service name. Also the prefix of the runtime service account, so 1-24 lowercase letters, digits and hyphens."
}

variable "project_id" {
  type        = string
  description = "Google Cloud project the service runs in."
}

variable "region" {
  type        = string
  description = "Cloud Run region, for example us-central1."
}

variable "public" {
  type        = bool
  description = "Whether anyone on the internet may call the service. No default: decide it per service."
}

variable "deployer_members" {
  type        = list(string)
  description = "IAM members CI deploys as, for example serviceAccount:deploy@example.iam.gserviceaccount.com. They get roles/run.developer on the service and may act as its runtime account."
}

variable "initial_image" {
  type        = string
  description = "Image the first apply starts the service with, before CI has deployed one. Later changes are ignored."
  default     = "us-docker.pkg.dev/cloudrun/container/hello"
}

variable "max_instances" {
  type        = number
  description = "Hard cap on instances, which also caps cost."
  default     = 1
}

variable "cpu" {
  type        = string
  description = "CPU limit per instance."
  default     = "1"
}

variable "memory" {
  type        = string
  description = "Memory limit per instance."
  default     = "512Mi"
}

variable "health_check_path" {
  type        = string
  description = "HTTP path for the startup probe, or null for Cloud Run's default TCP check."
  default     = null
}

variable "cost_centre" {
  type        = string
  description = "cost-centre label."
}

variable "data_classification" {
  type        = string
  description = "data-classification label."
}

variable "owner" {
  type        = string
  description = "owner label: lowercase letters, digits, hyphens and underscores only."
}
