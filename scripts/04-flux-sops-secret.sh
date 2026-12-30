#!/usr/bin/env bash
# Gives Flux your age private key so it can decrypt *.sops.yaml files from Git.
set -euo pipefail
KEY_FILE="${SOPS_AGE_KEY_FILE:-$HOME/.config/sops/age/keys.txt}"
[ -f "$KEY_FILE" ] || { echo "No age key at $KEY_FILE. Create one with: mkdir -p "$(dirname "$KEY_FILE")" && age-keygen -o "$KEY_FILE" (then put its public key in .sops.yaml)."; exit 1; }
kubectl create namespace flux-system --dry-run=client -o yaml | kubectl apply -f -
kubectl -n flux-system create secret generic sops-age \
  --from-file=age.agekey="$KEY_FILE" --dry-run=client -o yaml | kubectl apply -f -
echo "Secret flux-system/sops-age is in place."
