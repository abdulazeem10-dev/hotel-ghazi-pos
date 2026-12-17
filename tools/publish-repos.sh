#!/usr/bin/env bash
# Publishes the committed code from this full project to all three GitHub repos:
#   origin          abdulazeem10-dev/hotel-ghazi-pos          everything
#   samir-frontend  sameer-810/hotel-ghazi-pos-frontend       frontend/ at the top + mobile/ + APK workflow
#   samir           sameer-810/hotel-ghazi-pos-backend        backend/ at the top
# Usage (from anywhere in the project, after committing on main):  bash tools/publish-repos.sh
set -euo pipefail
ROOT=$(git rev-parse --show-toplevel)
cd "$ROOT"
REV=$(git rev-parse --short HEAD)
MSG="Publish from hotel-ghazi-pos $REV"

git push origin main

# Backend repo: the backend/ folder with its own history.
git branch -D -q split-backend 2>/dev/null || true
git subtree split -q --prefix=backend -b split-backend
git push samir split-backend:main

# Frontend repo: website files at the top, plus the Android app and its build workflow.
git fetch -q samir-frontend main
WT=$(mktemp -d)
git worktree add -q --detach "$WT" samir-frontend/main
trap 'git -C "$ROOT" worktree remove --force "$WT"' EXIT
git -C "$WT" rm -rq --ignore-unmatch .
git archive HEAD frontend | tar -x -C "$WT" --strip-components=1
git archive HEAD mobile .github/workflows/build-android.yml | tar -x -C "$WT"
git -C "$WT" add -A
if git -C "$WT" diff --cached --quiet; then
  echo "Frontend repo already up to date."
else
  git -C "$WT" commit -q -m "$MSG"
  git -C "$WT" push samir-frontend HEAD:main
fi
