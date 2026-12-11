# PizzaWSB — IaC & Kubernetes Lab

Provision and run the **PizzaWSB** three-tier app (Flask + PostgreSQL) two ways:

- **Part 1 — Terraform on Render:** a managed PostgreSQL database and a Docker
  web service that pulls its image from GHCR, all declared as code.
- **Part 2 — Kubernetes:** the same image on a multi-node cluster, demonstrating
  self-healing, horizontal scaling, and zero-downtime rolling updates.

## Layout

```
app/                     PizzaWSB application (Flask) + Dockerfile
terraform/               Render provider, PostgreSQL, Docker web service (GHCR)
k8s/                     Kubernetes manifests + kind multi-node cluster config
.github/workflows/       Build & push the image to GHCR
docs/RUNBOOK.md          Step-by-step commands (run these yourself)
docs/REPORT.md           Report template to fill with your screenshots
```

## Quick start

Full instructions are in **[docs/RUNBOOK.md](docs/RUNBOOK.md)**.

```bash
# Part 1
cd terraform
cp terraform.tfvars.example terraform.tfvars   # fill in your secrets
terraform init && terraform apply

# Part 2
kind create cluster --name pizzawsb --config k8s/kind-cluster.yaml
kubectl apply -k k8s/
```

## Create the GitHub repo

```bash
cd pizzawsb-iac
git init -b main
git add .
git commit -m "PizzaWSB: Terraform (Render) + Kubernetes lab"
gh repo create pizzawsb-iac --public --source=. --remote=origin --push
```

## Security notes

- `terraform.tfvars` holds the Render API key and GHCR token. It is git-ignored
  and must be excluded from the submitted `.zip`.
- The Kubernetes `postgres-secret.yaml` uses a demo password for reproducibility.
  In production it would come from a secret manager, not git.

Built on a self-authored 3-tier Flask + PostgreSQL application. Licensed MIT.
