#!/usr/bin/env bash
# Refuses to let plaintext secrets into Git. Checks every file Git would commit.
#
# Usage: ./scripts/check-secrets.sh                  check now
#        ./scripts/check-secrets.sh --install-hook   run automatically before every commit
set -uo pipefail
cd "$(git rev-parse --show-toplevel)" || exit 1

if [ "${1:-}" = "--install-hook" ]; then
  ln -sf ../../scripts/check-secrets.sh .git/hooks/pre-commit
  echo "Installed: every 'git commit' now runs this check first."
  exit 0
fi

fail=0
while IFS= read -r f; do
  [ -f "$f" ] || continue
  case "$f" in
    talos/_running/*|talos/clusterconfig/*|*.agekey|*keys.txt|*talosconfig|*kubeconfig)
      echo "  MUST NOT BE IN GIT:  $f"; fail=1; continue ;;
    .sops.yaml) continue ;;
    *.sops.yaml|*.sops.yml)
      grep -q '^sops:' "$f" || { echo "  NOT ENCRYPTED:       $f   (run: sops --encrypt --in-place $f)"; fail=1; }
      continue ;;
    *.template|*.md|scripts/check-secrets.sh)
      continue ;;
  esac
  if grep -qIE -- '-----BEGIN [A-Z ]*PRIVATE KEY-----|AGE-SECRET-KEY-1' "$f"; then
    echo "  PRIVATE KEY IN:      $f"; fail=1
  fi
  lines="$(grep -nIiE '^[[:space:]-]*(password|passwd|secret|token|apikey|api_key|client_secret)[[:space:]]*:[[:space:]]*[^[:space:]]' "$f" \
           | grep -viE ':[[:space:]]*("?\$\{|""|change-me|<)' | cut -d: -f1 | tr '\n' ' ')"
  if [ -n "$lines" ]; then
    echo "  POSSIBLE SECRET IN:  $f  (line $lines) -> move it to a *.sops.yaml file"; fail=1
  fi
done < <(git ls-files --cached --others --exclude-standard)

if [ "$fail" -ne 0 ]; then
  echo
  echo "Blocked: fix the files above before committing."
  exit 1
fi
echo "Secret check passed: nothing in plaintext."
