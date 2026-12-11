# PizzaWSB — Execution Runbook

Every command you need to run, in order, with the point in each step where you
should **take a screenshot** for the report. Nothing here is automatic — you run
each command yourself so the screenshots and conclusions are your own work.

Prerequisites: `terraform`, `docker`, `kubectl`, `kind`, a GitHub account, and a
Render account.

---

## Part 0 — Build and publish the image to GHCR

The image is built by GitHub Actions on push to `main`, or you can build locally.

**Option A — via GitHub Actions (recommended, matches the report's CI screenshot):**

1. Create the repo and push (see `README.md`).
2. The workflow `.github/workflows/docker-publish.yml` runs automatically and
   pushes `ghcr.io/<you>/pizzawsb:latest`.
3. In GitHub → your profile → Packages, open the `pizzawsb` package →
   **Package settings** → set visibility to **Public** (simplest for the lab so
   both Render and Killercoda can pull it without credentials).
   📸 *Screenshot: Actions run green + the package page.*

**Option B — build locally and load into kind (for the K8s part only):**

```bash
docker build -t ghcr.io/egezamb/pizzawsb:latest ./app
```

---

## Part 1 — Terraform & Render

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
# edit terraform.tfvars: render_api_key, render_owner_id, ghcr_token, github_username
```

- `render_api_key`: Render dashboard → Account Settings → API Keys → Create.
- `render_owner_id`: in the dashboard URL (starts `usr-` or `tea-`).
- `ghcr_token`: GitHub → Settings → Developer settings → Personal access tokens
  → classic → scope **read:packages**. (Not needed if the package is public, but
  keep a valid value so the credential resource applies.)

### Core workflow

```bash
terraform init
terraform validate
terraform plan      # 📸 Screenshot: the plan summary (3 to add)
terraform apply     # type yes   📸 Screenshot: Apply complete + outputs
```

Open the `web_service_url` output in a browser.
📸 *Screenshot: the running PizzaWSB page on its onrender.com URL.*
📸 *Screenshot: Render dashboard showing the web service + PostgreSQL database.*

### In-place update

Change the image tag (or push a new image and point to its tag):

```bash
# rebuild/push a new tag, then:
terraform apply -var="image_tag=v2"
```

📸 *Screenshot: plan showing `~ update in-place` on render_web_service.web, then apply.*

### Destroy

```bash
terraform destroy   # type yes   📸 Screenshot: Destroy complete (3 destroyed)
```

---

## Part 2 — Kubernetes

Use the Killercoda "Kubernetes multi-node" playground **or** a local kind cluster.

### Create the cluster (local)

```bash
kind create cluster --name pizzawsb --config k8s/kind-cluster.yaml
kubectl get nodes          # 📸 Screenshot: 1 control-plane + 2 workers Ready
```

If you built the image locally (Part 0 Option B), load it so the nodes can use it:

```bash
kind load docker-image ghcr.io/egezamb/pizzawsb:latest --name pizzawsb
```

### Deploy

```bash
kubectl apply -k k8s/
kubectl get all -n pizzawsb        # 📸 Screenshot: pods, deployments, services
kubectl wait --for=condition=Available deploy/pizzawsb deploy/postgres \
  -n pizzawsb --timeout=120s
```

Reach the app:

```bash
# kind: forward the NodePort to localhost
kubectl -n pizzawsb port-forward svc/pizzawsb 8080:80
# then open http://localhost:8080   (on Killercoda use the node IP:30080)
```

---

### Experiment 1 — Self-healing

```bash
kubectl get pods -n pizzawsb -o wide          # note the pod names and nodes
kubectl delete pod -l app=pizzawsb -n pizzawsb --wait=false
kubectl get pods -n pizzawsb -w               # watch new pods appear (Ctrl-C to stop)
kubectl get events -n pizzawsb --sort-by=.lastTimestamp | tail -20
```

📸 *Screenshot: the deleted pods terminating and fresh ones created; the event log
lines `Killing` → `Created` → `Started`.*

**What to observe (write in your own words):** the Deployment controller noticed
the pod count fell below `replicas` and created replacements to restore it.

---

### Experiment 2 — Horizontal scaling & load balancing

```bash
kubectl scale deploy/pizzawsb --replicas=5 -n pizzawsb
kubectl get pods -n pizzawsb -o wide          # 📸 5 pods spread across the 2 workers
kubectl get endpoints pizzawsb -n pizzawsb    # 📸 5 endpoint IPs behind the Service
```

Show the Service load-balancing across pods (each pod shows its own hostname via
the `app_host` field the app renders):

```bash
for i in $(seq 1 10); do
  kubectl run curl-$i --rm -i --restart=Never --image=curlimages/curl \
    -n pizzawsb -- -s http://pizzawsb/health
done
```

📸 *Screenshot: endpoints list with 5 IPs; the app page footer showing different
pod hostnames on refresh.*

Scale back down:

```bash
kubectl scale deploy/pizzawsb --replicas=2 -n pizzawsb
```

---

### Experiment 3 — Rolling update (zero downtime)

In one terminal, hammer the health endpoint to prove no requests fail:

```bash
kubectl -n pizzawsb port-forward svc/pizzawsb 8080:80 &
while true; do curl -s -o /dev/null -w "%{http_code} " http://localhost:8080/health; sleep 0.3; done
```

In another terminal, trigger a rollout:

```bash
kubectl set env deploy/pizzawsb APP_VERSION=v2 -n pizzawsb
kubectl rollout status deploy/pizzawsb -n pizzawsb     # 📸 progressing → complete
kubectl rollout history deploy/pizzawsb -n pizzawsb
```

📸 *Screenshot: the curl loop showing an unbroken stream of `200` during the
rollout; `rollout status` reaching "successfully rolled out".*

Roll back to prove the history works:

```bash
kubectl rollout undo deploy/pizzawsb -n pizzawsb
```

---

### Clean up

```bash
kubectl delete -k k8s/
kind delete cluster --name pizzawsb
```
