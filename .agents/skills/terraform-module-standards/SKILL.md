---
name: terraform-module-standards
description: Standards for our shared Terraform modules. Use when writing or changing modules in terraform-modules.
---

# Terraform module standards

* One module per directory under `modules/`, with `main.tf`, `variables.tf`, `outputs.tf` and a README.
* Every variable has a type and a description. No defaults for anything security-relevant (CIDRs, public access, encryption).
* Encryption at rest is always on; no variable may turn it off.
* Tag every resource with `cost-centre`, `data-classification` and `owner`.
* Changes to modules used in production need a version tag; consumers pin versions.
