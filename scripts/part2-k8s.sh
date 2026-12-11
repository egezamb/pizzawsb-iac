#!/usr/bin/env bash
# Part 2 — Kubernetes lab, fully scripted on a local multi-node kind cluster.
# Demonstrates self-healing, horizontal scaling, and a zero-downtime rolling update.
# Every step's output is saved under lab-logs/part2/. Run from the repo root:
#   bash scripts/part2-k8s.sh
# Prereq: docker running, plus kind and kubectl installed. GHCR package should be
# public (or the image already built locally).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG="$ROOT/lab-logs/part2"
CLUSTER="pizzawsb"
NS="pizzawsb"
IMG="ghcr.io/egezamb/pizzawsb:latest"
mkdir -p "$LOG"

cap() { # cap <logfile> <banner> <cmd...>
  local logfile="$LOG/$1"; shift
  local banner="$1"; shift
  echo; echo "============================================================"
  echo ">>> $banner"
  echo "============================================================"
  "$@" 2>&1 | tee "$logfile"
}

for bin in docker kind kubectl; do
  command -v "$bin" >/dev/null || { echo "ERROR: $bin not found"; exit 1; }
done

# --- Cluster ---------------------------------------------------------------
if kind get clusters 2>/dev/null | grep -qx "$CLUSTER"; then
  echo ">>> kind cluster '$CLUSTER' already exists, reusing it."
else
  cap "00-create-cluster.txt" "kind create multi-node cluster" \
    kind create cluster --name "$CLUSTER" --config "$ROOT/k8s/kind-cluster.yaml"
fi
kubectl config use-context "kind-$CLUSTER" >/dev/null
kubectl wait --for=condition=Ready nodes --all --timeout=120s >/dev/null
cap "08-nodes.txt" "kubectl get nodes (1 control-plane + 2 workers)" \
  kubectl get nodes -o wide

# --- Image into the cluster ------------------------------------------------
echo; echo ">>> Loading image $IMG into the cluster..."
docker pull "$IMG" 2>/dev/null || echo "   (pull failed — using locally built image if present)"
kind load docker-image "$IMG" --name "$CLUSTER"

# --- Deploy ----------------------------------------------------------------
cap "09a-apply.txt" "kubectl apply -k k8s/" kubectl apply -k "$ROOT/k8s/"
echo ">>> Waiting for pods to become Ready..."
kubectl wait --for=condition=Available deploy/pizzawsb deploy/postgres -n "$NS" --timeout=180s || true
cap "09b-get-all.txt" "kubectl get all -n $NS" kubectl get all -n "$NS"

# --- Experiment 1: Self-healing -------------------------------------------
cap "10a-pods-before.txt" "Pods before deletion" kubectl get pods -n "$NS" -o wide
echo ">>> Deleting the app pods..."
kubectl delete pod -l app=pizzawsb -n "$NS"
sleep 5
cap "10b-pods-after.txt" "Pods after deletion (auto-recreated)" kubectl get pods -n "$NS" -o wide
kubectl wait --for=condition=Ready pod -l app=pizzawsb -n "$NS" --timeout=120s || true
cap "11-events.txt" "Events (Killing -> Created -> Started)" \
  bash -c "kubectl get events -n $NS --sort-by=.lastTimestamp | tail -20"

# --- Experiment 2: Horizontal scaling -------------------------------------
kubectl scale deploy/pizzawsb --replicas=5 -n "$NS"
kubectl rollout status deploy/pizzawsb -n "$NS" --timeout=120s || true
cap "12-pods-scaled.txt" "5 pods across the 2 workers" kubectl get pods -n "$NS" -o wide
cap "13-endpoints.txt" "Service endpoints (5 IPs behind the Service)" \
  kubectl get endpoints pizzawsb -n "$NS" -o wide
kubectl scale deploy/pizzawsb --replicas=2 -n "$NS"
kubectl rollout status deploy/pizzawsb -n "$NS" --timeout=120s || true

# --- Experiment 3: Rolling update (zero downtime) --------------------------
echo; echo ">>> Starting a background request loop to prove zero downtime..."
( kubectl -n "$NS" port-forward svc/pizzawsb 8080:80 >/dev/null 2>&1 ) &
PF_PID=$!
sleep 4
: > "$LOG/14-zero-downtime.txt"
( for _ in $(seq 1 60); do
    code=$(curl -s -o /dev/null -w '%{http_code}' http://localhost:8080/health 2>/dev/null || echo 000)
    printf '%s ' "$code"; sleep 0.3
  done; echo ) | tee "$LOG/14-zero-downtime.txt" &
LOOP_PID=$!
sleep 2
kubectl set env deploy/pizzawsb APP_VERSION=v2 -n "$NS"
cap "15-rollout-status.txt" "Rolling update status" \
  kubectl rollout status deploy/pizzawsb -n "$NS" --timeout=180s
wait "$LOOP_PID" 2>/dev/null || true
kill "$PF_PID" 2>/dev/null || true
echo ">>> Zero-downtime loop (should be all 200s):"; cat "$LOG/14-zero-downtime.txt"
cap "16-rollout-history.txt" "Rollout history" kubectl rollout history deploy/pizzawsb -n "$NS"

echo; echo "============================================================"
echo "DONE. Logs saved in $LOG"
ls -1 "$LOG"
echo
echo ">>> To tear down:  kubectl delete -k k8s/ && kind delete cluster --name $CLUSTER"
