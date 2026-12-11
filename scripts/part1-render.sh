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

# Auto-fill render_owner_id from the API key if it is still the placeholder.
if grep -q 'render_owner_id = "usr-x' "$TF/terraform.tfvars"; then
  KEY=$(sed -nE 's/^render_api_key[[:space:]]*=[[:space:]]*"([^"]*)".*/\1/p' "$TF/terraform.tfvars")
  OWNER=$(curl -s https://api.render.com/v1/owners -H "Authorization: Bearer $KEY" \
    | python3 -c 'import sys,json; print(json.load(sys.stdin)[0]["owner"]["id"])' 2>/dev/null || true)
  if [[ -z "$OWNER" ]]; then
    echo "ERROR: could not fetch owner ID — check render_api_key in terraform.tfvars."; exit 1
  fi
  sed -i '' "s|render_owner_id = \".*\"|render_owner_id = \"$OWNER\"|" "$TF/terraform.tfvars"
  echo ">>> render_owner_id set to $OWNER"
fi

# A leftover placeholder token would create a broken registry credential: blank it.
sed -i '' 's|^ghcr_token[[:space:]]*=[[:space:]]*"ghp_x*".*|ghcr_token      = ""|' "$TF/terraform.tfvars"

run() { # run <logfile> <banner> <cmd...>
  local logfile="$LOG/$1"; shift
  local banner="$1"; shift
  echo; echo "============================================================"
  echo ">>> $banner"
  echo "============================================================"
  # tee to screen and log; strip ANSI colors in the log for a clean paste
  ( cd "$TF" && "$@" 2>&1 ) | tee >(sed -E 's/\x1b\[[0-9;]*m//g' > "$logfile")
}

# Pass "update" as the first argument to resume at the in-place update step.
if [[ "${1:-}" != "update" ]]; then
  run "01-init.txt"     "terraform init"     terraform init -no-color
  run "02-validate.txt" "terraform validate" terraform validate -no-color
  run "03-plan.txt"     "terraform plan"     terraform plan -no-color

  echo; read -r -p ">>> Review the plan above. Press ENTER to APPLY, Ctrl-C to abort. "
  run "04-apply.txt"    "terraform apply"    terraform apply -auto-approve -no-color

  echo; echo ">>> Service URL:"
  ( cd "$TF" && terraform output -raw web_service_url 2>/dev/null ) | tee "$LOG/05-url.txt"; echo
  echo ">>> Open that URL in a browser and screenshot the running app + the Render dashboard."
  echo; read -r -p ">>> Press ENTER to run the IN-PLACE UPDATE. "
fi

# In-place update: rename the database. (Updating the web service itself fails on
# Render's free tier, see the comment on render_web_service in main.tf.)
run "06-update.txt"   "terraform apply (in-place update)" terraform apply -auto-approve -no-color -var=db_display_name=pizzawsb-db-v2

echo; read -r -p ">>> Press ENTER to DESTROY everything. "
run "07-destroy.txt"  "terraform destroy"  terraform destroy -auto-approve -no-color -var=db_display_name=pizzawsb-db-v2

echo; echo "DONE. Logs saved in $LOG"
ls -1 "$LOG"
