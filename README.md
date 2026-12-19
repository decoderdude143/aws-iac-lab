# aws-iac-lab

A hands-on lab for learning how infrastructure teams deploy AWS environments with
Infrastructure as Code, a CI/CD pipeline and Policy as Code security gates.
Follow the lab guide (AWS IaC end-to-end deployment lab) step by step.

## Layout

| Path | What it is |
| --- | --- |
| `bootstrap/` | Run once from your Mac: state bucket, GitHub OIDC trust, plan and apply roles |
| `infra/` | The environment itself: VPC, flow logs, EC2 (SSM only), S3 log bucket |
| `policies/` | Organisation rules as code (OPA Rego), checked against every plan |
| `.github/workflows/terraform.yml` | Pipeline: scan, plan on pull request, approved apply on main |
| `.github/workflows/drift.yml` | Daily check for changes made outside the pipeline |
| `.github/workflows/destroy.yml` | Manual, approved clean-up |
| `.devcontainer/` | GitHub Codespaces setup: all tools run in the cloud, nothing on your computer |
| `bootstrap/cloudshell-setup.sh` | Installs Terraform in AWS CloudShell for the one-time bootstrap |
| `.github/CODEOWNERS` | Changes to pipeline, policies and bootstrap need your review |

## Quick start

1. Edit `bootstrap/terraform.tfvars` and `.github/CODEOWNERS` with your GitHub username.
2. In AWS CloudShell (as sandbox admin): upload the `bootstrap/` files, run `bash cloudshell-setup.sh`, then `terraform init && terraform apply`.
3. In GitHub: Settings > Secrets and variables > Actions > Variables, add
   `TF_STATE_BUCKET`, `AWS_PLAN_ROLE_ARN`, `AWS_APPLY_ROLE_ARN` from the outputs.
4. Settings > Environments > New environment `sandbox`, add yourself as required reviewer.
5. Settings > Branches: protect `main` (require pull request, status checks, code owner review).
6. Open a pull request that changes anything in `infra/`, review the plan, merge, approve.

## Run the scanners in your codespace before you push

```bash
terraform -chdir=infra fmt -check
checkov --directory infra --framework terraform --compact
trivy config --severity HIGH,CRITICAL infra
```
