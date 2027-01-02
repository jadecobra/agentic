#!/bin/bash
# Replay the jadecobra branch onto upstream main and rebuild the generated harness.
# Run before any edit (the reflect overlay calls it) and weekly from CI.
# usage: jadecobra/sync.sh [--push]
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

REGEN_SUBJECT="jadecobra: regenerate harness"
BRANCH=${JADECOBRA_BRANCH:-jadecobra}
REPO=${GITHUB_REPOSITORY:-jadecobra/agentic}  # never let gh guess: `upstream` is cursor/plugins
MODE=${1:-}  # --push publishes; without it the run only proves the replay and build (PR checks)

[ "$(git branch --show-current)" = "$BRANCH" ] || { echo "sync: not on $BRANCH" >&2; exit 1; }
git diff --quiet && git diff --cached --quiet || { echo "sync: working tree is dirty" >&2; exit 1; }

git fetch -q upstream main

# CI rewrites the branch on every replay, so a local copy can hold the same changes under other ids.
# When origin already has every local source commit (compared by patch, not id), adopt origin's branch.
if git fetch -q origin "$BRANCH" 2>/dev/null && git rev-parse -q --verify "origin/$BRANCH" >/dev/null; then
  local_only=$(git cherry -v "origin/$BRANCH" HEAD | grep '^+' | grep -v " $REGEN_SUBJECT$" || true)
  if [ -z "$local_only" ] && [ "$(git rev-parse HEAD)" != "$(git rev-parse "origin/$BRANCH")" ]; then
    git reset -q --hard "origin/$BRANCH"
    echo "sync: adopted origin/$BRANCH, which already has every local commit"
  fi
fi
orig=$(git rev-parse HEAD)

# $BRANCH is rewritten on every replay. Installs read `dist`, which only fast-forwards: each publish adds one
# commit holding $BRANCH's exact tree on top of the previous `dist`, because some hosts (Grok) update with
# `git pull --ff-only`. Nothing is published when `dist` already has this tree.
publish() {
  local tree commit
  tree=$(git rev-parse "HEAD^{tree}")
  if git fetch -q origin dist 2>/dev/null && git rev-parse -q --verify origin/dist >/dev/null; then
    [ "$(git rev-parse "origin/dist^{tree}")" = "$tree" ] && return 0
    commit=$(git commit-tree "$tree" -p origin/dist -m "dist: $BRANCH $(git rev-parse --short HEAD) on upstream $(git rev-parse --short upstream/main)")
  else
    commit=$(git rev-parse HEAD)
  fi
  git push -q origin "$commit:refs/heads/dist"
  echo "sync: published dist $(git rev-parse --short "$commit")"
}

push() {
  if [ "${1:-}" = "--push" ]; then
    git push -q --force-with-lease origin "$BRANCH"
    publish
  fi
}

# Skills bundled from elsewhere in this repo, listed once in package.json `pi.skills`. pi reads them in place.
bundled() { node -p 'require("./package.json").pi.skills.filter(p => p !== "./pstack/skills").join(" ")'; }

# A Cursor-format tree for a host that reads one: pstack/ plus jadecobra/harness/<host>/, the bundled skills,
# and one line per SKILL.md that sends the agent to that host's adapter. Agent `model:` lines hold Cursor
# slugs that these hosts reject (Antigravity skips the agent), so they are dropped.
cursor_tree() {
  local host=$1 label=$2 dir=harness/pstack/$1 extra
  rm -rf "$dir" && mkdir -p "$dir"
  cp -R pstack/. "$dir"/
  cp -R "jadecobra/harness/$host/." "$dir"/
  for extra in $(bundled); do cp -R "$extra" "$dir"/skills/; done
  LABEL="$label" HOST="$host" node -e '
    const fs = require("fs"), path = require("path");
    const dir = process.argv[1], { LABEL, HOST } = process.env;
    const line = `In ${LABEL}, read [the ${LABEL} adapter](../../docs/harness/${HOST}.md) once per session, and again after a compaction, before you follow this skill. It maps the Cursor names in pstack skills to ${LABEL}.`;
    for (const s of fs.readdirSync(path.join(dir, "skills"))) {
      const f = path.join(dir, "skills", s, "SKILL.md");
      if (!fs.existsSync(f)) continue;
      const t = fs.readFileSync(f, "utf8");
      if (/^# /m.test(t) && !t.includes(line)) fs.writeFileSync(f, t.replace(/^(# .*)\n+/m, `$1\n\n${line}\n\n`));
    }
    for (const m of [path.join(dir, "plugin.json"), path.join(dir, ".cursor-plugin", "plugin.json")]) {
      const j = JSON.parse(fs.readFileSync(m, "utf8"));
      j.displayName = "pstack"; j.logo = "assets/logo.png";
      fs.writeFileSync(m, JSON.stringify(j, null, 2) + "\n");
    }
    for (const a of fs.readdirSync(path.join(dir, "agents"))) {
      const f = path.join(dir, "agents", a);
      fs.writeFileSync(f, fs.readFileSync(f, "utf8").replace(/^model:.*\n/m, ""));
    }
  ' "$dir"
}

# Build every harness tree and give the installable ones a version of their own. Claude Code and Grok update a
# plugin only when the version string changes, and the fork would otherwise keep upstream's.
# Stamp: <upstream>-jadecobra.<UTC time of $1>.
build() {
  node scripts/generate-pstack-harness-trees.mjs >/dev/null
  local extra
  for extra in $(bundled); do cp -R "$extra" harness/pstack/claude-code/skills/; done
  # Upstream's generator writes this line. lint fails if upstream rewords it and this stops matching.
  perl -pi -e 's/ once per session before you follow this skill\./ once per session, and again after a compaction, before you follow this skill./' \
    harness/pstack/claude-code/skills/*/SKILL.md
  cursor_tree antigravity "Antigravity"
  cp jadecobra/harness/guards/guards.py harness/pstack/antigravity/scripts/
  mkdir -p harness/pstack/claude-code/hooks
  cp jadecobra/harness/claude-code/hooks/* jadecobra/harness/guards/guards.py harness/pstack/claude-code/hooks/
  cursor_tree grok "Grok Build"

  local base stamp
  base=$(node -p 'require("./pstack/.cursor-plugin/plugin.json").version')
  stamp=$(TZ=UTC git log -1 --format=%cd --date=format-local:%Y%m%d%H%M%S "$1")
  V="$base-jadecobra.$stamp" node -e 'const fs=require("fs");for(const f of process.argv.slice(1)){const j=JSON.parse(fs.readFileSync(f));j.version=process.env.V;fs.writeFileSync(f,JSON.stringify(j,null,2)+"\n")}' \
    harness/pstack/claude-code/plugin.json harness/pstack/claude-code/.claude-plugin/plugin.json \
    harness/pstack/antigravity/plugin.json harness/pstack/antigravity/.cursor-plugin/plugin.json \
    harness/pstack/grok/plugin.json harness/pstack/grok/.cursor-plugin/plugin.json
}

# Fail the sync on a broken skill tree before anything is committed or pushed.
lint() { node jadecobra/lint-skill-tree.mjs; }

# Each harness adapter must block and allow the commands its guards name. Runs the built trees, which is what ships.
guard_tests() { python3 jadecobra/test-guards.py; }

# Already on upstream with the harness commit last and current: change nothing, so commit ids stay stable.
if [ "$(git merge-base HEAD upstream/main)" = "$(git rev-parse upstream/main)" ] \
  && [ "$(git log -1 --format=%s)" = "$REGEN_SUBJECT" ] \
  && ! git log --format=%s upstream/main..HEAD~1 | grep -qx "$REGEN_SUBJECT"; then
  build HEAD~1
  # No replay has started, so the branch is untouched: drop the rebuilt harness and stop.
  { lint && guard_tests; } || { git checkout -q -- harness && git clean -qfd harness; exit 1; }
  if [ -z "$(git status --porcelain harness)" ]; then
    echo "sync: $BRANCH is current on upstream $(git rev-parse --short upstream/main)"
    push "${1:-}"; exit 0
  fi
  git checkout -q -- harness && git clean -qfd harness
fi

on_conflict() {
  # Called with a cherry-pick stopped on a conflict. $@ holds the conflicted paths.
  # Restore the branch, say what collided, and from a CI publish run leave an issue a person will see.
  # A PR check fails red instead: its conflict belongs to the PR, not to the branch.
  local onto report
  onto=$(git rev-parse --short upstream/main)
  report="Replaying $BRANCH onto upstream $onto stopped at ${c:0:7}, conflicts in: ${*:-none, so the pick failed for another reason}"
  case " $* " in *jadecobra.md*) report="$report (a jadecobra.md file conflicted, which upstream never has: check the remotes)";; esac
  git cherry-pick --abort 2>/dev/null || true
  git reset -q --hard "$orig"
  echo "sync: $report" >&2
  if [ "${CI:-}" = "true" ] && [ "$MODE" = "--push" ]; then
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

build HEAD
lint  # the ERR trap restores $BRANCH on failure
guard_tests
git add harness
git diff --cached --quiet || git commit -q -m "$REGEN_SUBJECT"
trap - ERR

echo "sync: $BRANCH is $(git rev-list --count upstream/main..HEAD) commits on upstream $(git rev-parse --short upstream/main)"
push "${1:-}"
