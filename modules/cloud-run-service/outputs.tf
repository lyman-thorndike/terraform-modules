output "uri" {
  description = "The service's run.app URL."
  value       = google_cloud_run_v2_service.this.uri
}

output "name" {
  description = "The Cloud Run service name."
  value       = google_cloud_run_v2_service.this.name
}

output "runtime_service_account" {
  description = "Email of the service account the service runs as."
  value       = google_service_account.runtime.email
}
