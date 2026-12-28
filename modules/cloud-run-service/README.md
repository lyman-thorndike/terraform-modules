# cloud-run-service

A Cloud Run service that costs nothing while nobody uses it:

- scales to zero (`min_instance_count = 0`) and is capped at `max_instances` (default 1);
- CPU is allocated only while a request is being served (`cpu_idle = true`);
- 1 vCPU and 512 MiB by default.

The service runs as `service_account`, which the caller creates: the service-identity
module makes one with no roles. So the Terraform that calls this module needs Cloud Run
rights and nothing over IAM. `public` has no default: each service decides whether
anyone may call it.

CI deploys images. Terraform starts the service on `initial_image` and then ignores the
image, so an apply never rolls back a deploy. The members in `deployer_members` get
`roles/run.developer` on this service. Acting as the runtime account and writing to the
image repository are granted with the identities (service-identity does both).

v0.2.0 stopped creating the runtime account. Upgrading from v0.1.0: adopt the account
elsewhere (an `import` of `<name>-run`) and add `removed` blocks with `destroy = false`
for `google_service_account.runtime` and `google_service_account_iam_member.deployer_act_as`
in this module, so neither is deleted.

Every resource carries the `cost-centre`, `data-classification` and `owner` labels.

Consumers pin a version tag, per the module standards:

```hcl
module "fx_aggregator" {
  source = "git::ssh://git@github.com/lyman-thorndike/terraform-modules.git//modules/cloud-run-service?ref=cloud-run-service/v0.2.0"

  name                = "fx-aggregator"
  project_id          = "lyman-thorndike"
  region              = "us-west1"
  service_account     = "fx-aggregator-run@lyman-thorndike.iam.gserviceaccount.com"
  public              = true
  deployer_members    = ["serviceAccount:cloud-run-deployer@lyman-thorndike.iam.gserviceaccount.com"]
  health_check_path   = "/actuator/health/readiness"
  cost_centre         = "markets-demo"
  data_classification = "public"
  owner               = "sam-whitaker"
}
```
