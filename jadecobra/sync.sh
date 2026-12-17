#!/bin/bash
# Replay the jadecobra branch onto upstream main and rebuild the generated harness.
# Run before any edit (the reflect overlay calls it) and weekly from CI.
# usage: jadecobra/sync.sh [--push]
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

REGEN_SUBJECT="jadecobra: regenerate harness"
BRANCH=${JADECOBRA_BRANCH:-jadecobra}
REPO=${GITHUB_REPOSITORY:-jadecobra/agentic}  # never let gh guess: `upstream` is cursor/plugins

[ "$(git branch --show-current)" = "$BRANCH" ] || { echo "sync: not on $BRANCH" >&2; exit 1; }
git diff --quiet && git diff --cached --quiet || { echo "sync: working tree is dirty" >&2; exit 1; }

git fetch -q upstream main
orig=$(git rev-parse HEAD)

push() { if [ "${1:-}" = "--push" ]; then git push -q --force-with-lease origin "$BRANCH"; fi; }

# Already on upstream with the harness commit last and current: change nothing, so commit ids stay stable.
if [ "$(git merge-base HEAD upstream/main)" = "$(git rev-parse upstream/main)" ] \
  && [ "$(git log -1 --format=%s)" = "$REGEN_SUBJECT" ] \
  && ! git log --format=%s upstream/main..HEAD~1 | grep -qx "$REGEN_SUBJECT"; then
  node scripts/generate-pstack-harness-trees.mjs >/dev/null
  if [ -z "$(git status --porcelain harness)" ]; then
    echo "sync: $BRANCH is current on upstream $(git rev-parse --short upstream/main)"
    push "${1:-}"; exit 0
  fi
  git checkout -q -- harness && git clean -qfd harness
fi

on_conflict() {
  # Called with a cherry-pick stopped on a conflict. $@ holds the conflicted paths.
  # Restore the branch, say what collided, and in CI leave an issue a person will see.
  local onto report
  onto=$(git rev-parse --short upstream/main)
  report="Replaying $BRANCH onto upstream $onto stopped at ${c:0:7}, conflicts in: ${*:-none, so the pick failed for another reason}"
  case " $* " in *jadecobra.md*) report="$report (a jadecobra.md file conflicted, which upstream never has: check the remotes)";; esac
  git cherry-pick --abort 2>/dev/null || true
  git reset -q --hard "$orig"
  echo "sync: $report" >&2
  if [ "${CI:-}" = "true" ]; then
    local title="sync: replay onto upstream conflicts" open
    open=$(gh issue list -R "$REPO" --state open --search "\"$title\" in:title" --json number --jq '.[0].number // empty')
    if [ -n "$open" ]; then gh issue comment -R "$REPO" "$open" --body "$report"
    else gh issue create -R "$REPO" --title "$title" --body "$report. Locally: \`git rebase upstream/main\`, resolve the source files, \`git rebase --skip\` the regenerate commit, then \`jadecobra/sync.sh --push\`."; fi
  fi
}

# Source commits only. The generated harness is rebuilt below, so its commits are dropped wherever they sit.
commits=$(git log --reverse --format='%H %s' "$(git merge-base HEAD upstream/main)..HEAD" | grep -v " $REGEN_SUBJECT$" | cut -d' ' -f1 || true)

# From here the branch is rewritten, so any failure puts it back where it was.
trap 'git cherry-pick --abort 2>/dev/null; git reset -q --hard "$orig"; echo "sync: failed, $BRANCH restored to ${orig:0:7}" >&2' ERR
git reset -q --hard upstream/main
for c in $commits; do
  if ! git cherry-pick --allow-empty "$c" >/dev/null 2>&1; then
    trap - ERR
    on_conflict $(git diff --name-only --diff-filter=U)
    exit 1
  fi
done

node scripts/generate-pstack-harness-trees.mjs >/dev/null
git add harness
git diff --cached --quiet || git commit -q -m "$REGEN_SUBJECT"
trap - ERR

echo "sync: $BRANCH is $(git rev-list --count upstream/main..HEAD) commits on upstream $(git rev-parse --short upstream/main)"
push "${1:-}"
