#!/usr/bin/env bash
# Fast-forward a read-only clone of the `dist` branch so Antigravity (which reads a
# plugin folder, with no git source or update command of its own) sees published updates.
# Never runs sync.sh and never pushes. Refuses a dirty tree. Logs every run.
set -euo pipefail

CLONE="${PSTACK_DIST_CLONE:-$HOME/.local/share/pstack-dist}"
REPO="${PSTACK_DIST_REPO:-https://github.com/jadecobra/agentic.git}"
LOG="${PSTACK_DIST_LOG:-$HOME/Library/Logs/pstack-antigravity-update.log}"
mkdir -p "$(dirname "$LOG")"

log() { printf '%s %s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$*" >> "$LOG"; }
trap 'log "FAILED (exit $?)"' ERR

if [ ! -d "$CLONE/.git" ]; then
  log "cloning $REPO (dist) into $CLONE"
  git clone --quiet --branch dist --single-branch "$REPO" "$CLONE"
fi

cd "$CLONE"
if [ -n "$(git status --porcelain)" ]; then
  log "REFUSED: dirty tree in $CLONE"
  exit 1
fi

before=$(git rev-parse HEAD)
git fetch --quiet origin dist
git merge --ff-only --quiet origin/dist
after=$(git rev-parse HEAD)

if [ "$before" = "$after" ]; then
  log "up to date at ${after:0:9}"
else
  log "updated ${before:0:9} -> ${after:0:9}"
fi
