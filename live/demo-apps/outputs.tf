output "fx_aggregator_url" {
  description = "fx-aggregator's run.app URL."
  value       = module.fx_aggregator.uri
}

output "image_repository" {
  description = "Where CI pushes images: <region>-docker.pkg.dev/<project>/demo-apps."
  value       = "${google_artifact_registry_repository.images.location}-docker.pkg.dev/${var.project_id}/${google_artifact_registry_repository.images.repository_id}"
}
