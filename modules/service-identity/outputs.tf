output "runtime_service_account" {
  description = "Email of the account the service runs as: pass it to cloud-run-service."
  value       = google_service_account.runtime.email
}

output "ci" {
  description = "For each CI identity (deploy, and infra and plan when set): the service account to impersonate and the workload identity provider to exchange Keycard's token at."
  value = {
    for key, account in google_service_account.ci : key => {
      service_account            = account.email
      workload_identity_provider = google_iam_workload_identity_pool_provider.ci[key].name
    }
  }
}
