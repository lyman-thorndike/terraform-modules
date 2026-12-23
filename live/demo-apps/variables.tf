variable "project_id" {
  type        = string
  description = "The demo-apps Google Cloud project, created by hand on the billing account."
}

variable "region" {
  type        = string
  description = "Region for Cloud Run and Artifact Registry. Pick one of Cloud Run's free-tier regions."
  default     = "us-central1"
}

variable "deployer_members" {
  type        = list(string)
  description = "IAM members CI deploys as: the Google identity behind Keycard's google:deploy resource."
}

variable "cost_centre" {
  type        = string
  description = "cost-centre label for every resource."
  default     = "markets-demo"
}

variable "owner" {
  type        = string
  description = "owner label for shared resources (the repository and budget)."
  default     = "platform-engineering"
}

variable "billing_account" {
  type        = string
  description = "Billing account ID for the spend alert, or null for no alert."
  default     = null
}

variable "monthly_budget_usd" {
  type        = number
  description = "Monthly budget the alert measures against, in US dollars."
  default     = 5
}
