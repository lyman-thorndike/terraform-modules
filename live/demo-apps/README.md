# demo-apps

The Google Cloud project that hosts the estate's mocked demo services, starting with
`fx-aggregator`. Every service uses `modules/cloud-run-service`, so each one scales to
zero, is billed for CPU only while serving and is capped at one instance. Images go to
one Artifact Registry repository that keeps only the newest few versions. The aim is a
bill of $0 inside Google's free tier.

## First-time setup

1. Create the project by hand and link it to the billing account (Terraform here doesn't
   manage the project itself).
2. Create a bucket for state: `gcloud storage buckets create gs://<project_id>-tfstate --project <project_id> --location <region> --uniform-bucket-level-access`.
3. Copy `terraform.tfvars.example` to `terraform.tfvars` and fill it in. `deployer_members`
   is the Google identity Keycard's `urn:shortrib-io:resource:google:deploy` resource
   issues tokens for.
4. `terraform init -backend-config="bucket=<project_id>-tfstate"`, then `terraform apply`.

The first apply starts each service on Google's sample image. Its CI deploys the real
one, and later applies leave the image alone.
