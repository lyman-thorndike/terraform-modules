# cloud-run-service

A Cloud Run service that costs nothing while nobody uses it:

- scales to zero (`min_instance_count = 0`) and is capped at `max_instances` (default 1);
- CPU is allocated only while a request is being served (`cpu_idle = true`);
- 1 vCPU and 512 MiB by default.

The service runs as its own service account with no roles. `public` has no default:
each service decides whether anyone may call it.

CI deploys images. Terraform starts the service on `initial_image` and then ignores the
image, so an apply never rolls back a deploy. The members in `deployer_members` get
`roles/run.developer` on this service and may act as its runtime account; give them
`roles/artifactregistry.writer` on the image repository separately.

Every resource carries the `cost-centre`, `data-classification` and `owner` labels.

```hcl
module "fx_aggregator" {
  source = "../../modules/cloud-run-service"

  name                = "fx-aggregator"
  project_id          = "lt-demo-apps"
  region              = "us-central1"
  public              = true
  deployer_members    = ["serviceAccount:deploy@lt-demo-apps.iam.gserviceaccount.com"]
  health_check_path   = "/actuator/health/readiness"
  cost_centre         = "markets-demo"
  data_classification = "public"
  owner               = "sam-whitaker"
}
```
