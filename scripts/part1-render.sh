#!/usr/bin/env bash
# Part 1 — Terraform & Render, fully scripted.
# Prereq: terraform/terraform.tfvars filled in (render_api_key, render_owner_id, ghcr_token).
# Every command's output is saved under lab-logs/part1/ with numbered filenames
# matching the report sections. Run from the repo root:  bash scripts/part1-render.sh
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TF="$ROOT/terraform"
LOG="$ROOT/lab-logs/part1"
mkdir -p "$LOG"

if [[ ! -f "$TF/terraform.tfvars" ]]; then
  echo "ERROR: $TF/terraform.tfvars not found."
  echo "Run:  cp $TF/terraform.tfvars.example $TF/terraform.tfvars  and fill in your secrets."
  exit 1
fi

run() { # run <logfile> <banner> <cmd...>
  local logfile="$LOG/$1"; shift
  local banner="$1"; shift
  echo; echo "============================================================"
  echo ">>> $banner"
  echo "============================================================"
  # tee to screen and log; strip ANSI colors in the log for a clean paste
  ( cd "$TF" && "$@" 2>&1 ) | tee >(sed -E 's/\x1b\[[0-9;]*m//g' > "$logfile")
}

run "01-init.txt"     "terraform init"     terraform init -no-color
run "02-validate.txt" "terraform validate" terraform validate -no-color
run "03-plan.txt"     "terraform plan"     terraform plan -no-color

echo; read -r -p ">>> Review the plan above (3 to add). Press ENTER to APPLY, Ctrl-C to abort. "
run "04-apply.txt"    "terraform apply"    terraform apply -auto-approve -no-color

echo; echo ">>> Service URL:"
( cd "$TF" && terraform output -raw web_service_url 2>/dev/null ) | tee "$LOG/05-url.txt"; echo
echo ">>> Open that URL in a browser and screenshot the running app + the Render dashboard."

echo; read -r -p ">>> Press ENTER to run the IN-PLACE UPDATE (image_tag=v2). "
run "06-update.txt"   "terraform apply (in-place update)" terraform apply -auto-approve -no-color -var=image_tag=v2

echo; read -r -p ">>> Press ENTER to DESTROY everything. "
run "07-destroy.txt"  "terraform destroy"  terraform destroy -auto-approve -no-color

echo; echo "DONE. Logs saved in $LOG"
ls -1 "$LOG"
