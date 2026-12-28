# service-identity

The Google identities one service needs, trusted from a Keycard zone through workload
identity federation, so nothing holds a key:

| Identity | Account | Can |
| --- | --- | --- |
| runtime | `<name>-run` | nothing: the service runs as it |
| `deploy` | `<name>-deploy` | push to the image repository, act as runtime |
| `infra` (optional) | `<name>-infra` | `roles/run.admin` on the project, act as runtime, read and write the state bucket |
| `plan` (optional) | `<name>-plan` | `roles/run.viewer` on the project, read the state bucket and take its lock |

Each CI identity gets its own provider in the pool. It accepts only tokens for its
Keycard resource (the audience) whose subject is its Keycard application.

This module is for whoever owns the project's identities, the platform team, and not
for the service's own Terraform: none of these accounts can create service accounts or
change IAM beyond what's listed, so a service's pipelines can't widen their own access.
The one gap is `roles/run.admin`, which reaches every Cloud Run service in the project;
a project per team closes it.

Pass the runtime account to `cloud-run-service`, which grants `deploy` its role on the
service itself.

```hcl
module "fx_aggregator" {
  source = "git::ssh://git@github.com/lyman-thorndike/terraform-modules.git//modules/service-identity?ref=service-identity/v0.1.0"

  name                         = "fx-aggregator"
  project_id                   = "lyman-thorndike"
  workload_identity_pool       = google_iam_workload_identity_pool.keycard.name
  keycard_issuer               = "https://jqp41bege1awcemf8tlvo5o97c.keycard.cloud"
  artifact_registry_repository = { location = "us-west1", name = "services" }

  deploy = {
    audience = "urn:lyman-thorndike:markets:resource:google:cloud-run"
    subject  = "urn:lyman-thorndike:markets:application:fx-aggregator-release"
  }
}
```

`account_id` and `provider_id` on each identity adopt an existing account or provider
whose name doesn't follow the pattern.
