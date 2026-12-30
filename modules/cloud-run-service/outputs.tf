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
  value       = var.service_account
}

output "custom_domain_url" {
  description = "The service's URL on custom_domain, or null when there is none."
  value       = var.custom_domain == null ? null : "https://${var.custom_domain}"
}

output "dns_records" {
  description = "The DNS records custom_domain needs, as Cloud Run reports them (for a subdomain, one CNAME to ghs.googlehosted.com), or an empty list. Create them unproxied, so Google can issue the certificate."
  value = var.custom_domain == null ? [] : [
    for record in google_cloud_run_domain_mapping.this[0].status[0].resource_records : {
      name   = record.name
      type   = record.type
      rrdata = record.rrdata
    }
  ]
}
