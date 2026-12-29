#!/usr/bin/env bash
# Commit + push your changes, then tell Flux to deploy them right away.
# Usage: ./scripts/sync.sh "what I changed"
set -euo pipefail
cd "$(dirname "$0")/.."
msg="${1:-update}"

git pull --rebase --autostash          # Flux may have pushed image-tag commits
git add -A
if git diff --cached --quiet; then
  echo "Nothing new to commit."
else
  git commit -m "$msg"                 # the secret check runs here (pre-commit hook)
fi
git push
flux reconcile kustomization flux-system --with-source
flux get kustomizations
