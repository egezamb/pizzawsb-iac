# PizzaWSB — Infrastructure as Code & Kubernetes Lab

**Author:** Ege Zambelli
**Course / Lab:** <fill in>
**Date:** <fill in>
**GitHub repository:** https://github.com/egezamb/pizzawsb-iac

> This report documents provisioning the PizzaWSB three-tier application with
> Terraform on Render, and running it on a multi-node Kubernetes cluster to
> demonstrate self-healing, horizontal scaling, and zero-downtime rolling
> updates. Export to PDF for submission.

---

## 1. Architecture overview

PizzaWSB is a three-tier app: a browser (tier 1) talks to a Flask web service
(tier 2), which stores visit counts and a guestbook in PostgreSQL (tier 3). The
same container image runs on Render (reading `DATABASE_URL`) and on Kubernetes
(reading `DB_HOST`/`DB_USER`/…), so one artifact serves both targets.

---

## 2. Part 1 — Terraform & Render

### 2.1 Configuration

Brief description of the files: `versions.tf` pins the `render-oss/render`
provider; `main.tf` declares a `render_postgres` database, a
`render_registry_credential` for GHCR, and a `render_web_service` that deploys
the image and injects the database connection string. Secrets live in
`terraform.tfvars` (git-ignored, excluded from the .zip).

### 2.2 Lifecycle execution

**`terraform plan`**

> 📸 [SCREENSHOT: plan output — "3 to add"]

**`terraform apply`**

> 📸 [SCREENSHOT: Apply complete! + outputs with the service URL]

**Running app on Render**

> 📸 [SCREENSHOT: PizzaWSB page on the *.onrender.com URL]
> 📸 [SCREENSHOT: Render dashboard — web service + PostgreSQL both live]

**In-place update**

> 📸 [SCREENSHOT: plan showing "~ update in-place", then apply]

**`terraform destroy`**

> 📸 [SCREENSHOT: Destroy complete! — 3 destroyed]

### 2.3 Conclusions — Part 1

> [WRITE YOUR OWN OBSERVATIONS: what the declarative workflow gave you
>  (idempotency, a reviewable plan before changes, one command to tear down),
>  and anything that surprised you — e.g. the free plan needing no payment card for a
>  web service, or how the in-place update behaved.]

---

## 3. Part 2 — Kubernetes

### 3.1 Multi-node cluster & deployment

> 📸 [SCREENSHOT: kubectl get nodes — control-plane + 2 workers Ready]
> 📸 [SCREENSHOT: kubectl get all -n pizzawsb]

### 3.2 Experiment 1 — Self-healing

> 📸 [SCREENSHOT: pod deleted → replacement created; event log]
>
> [WRITE: what the controller did and why the pod count returned to 2.]

### 3.3 Experiment 2 — Horizontal scaling & load balancing

> 📸 [SCREENSHOT: 5 pods across 2 nodes; Service endpoints with 5 IPs]
>
> [WRITE: how the Service distributed traffic across the ready pods.]

### 3.4 Experiment 3 — Rolling update (zero downtime)

> 📸 [SCREENSHOT: unbroken 200s during rollout; rollout status "successfully rolled out"]
>
> [WRITE: how maxUnavailable=0 / maxSurge=1 kept the app serving throughout.]

### 3.5 Conclusions — Part 2

> [WRITE YOUR OWN OBSERVATIONS comparing the three Kubernetes guarantees to a
>  single container on Render: what Kubernetes adds and what it costs in
>  complexity.]

---

## 4. Overall conclusion

> [2–4 sentences in your own words: Terraform manages the *provisioning* of
>  infrastructure declaratively; Kubernetes manages the *runtime* resilience of
>  the workload. Together they cover the lifecycle from "create the resources"
>  to "keep the app healthy under failure, load, and updates".]
