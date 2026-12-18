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

push() { if [ "${1:-}" = "--push" ]; then git push -q --force-with-lease origin "$BRANCH"; fi; }

# Build the harness and give it a version of its own. Claude Code updates a plugin only when the version
# string changes, and the fork would otherwise keep upstream's. Stamp: <upstream>-jadecobra.<UTC time of $1>.
build() {
  node scripts/generate-pstack-harness-trees.mjs >/dev/null
  # Skills bundled from elsewhere in this repo are listed once, in package.json `pi.skills`.
  # pi reads them in place. Claude Code installs the harness, so copy them in, fresh each build.
  local extra
  for extra in $(node -p 'require("./package.json").pi.skills.filter(p => p !== "./pstack/skills").join(" ")'); do
    cp -R "$extra" harness/pstack/claude-code/skills/
  done

  # Antigravity reads the Cursor-format tree: pstack/ plus the fork's Antigravity extras, the bundled
  # skills, and one line per SKILL.md that sends it to the Antigravity adapter.
  local ag=harness/pstack/antigravity
  rm -rf "$ag" && mkdir -p "$ag"
  cp -R pstack/. "$ag"/
  cp -R jadecobra/harness/antigravity/. "$ag"/
  for extra in $(node -p 'require("./package.json").pi.skills.filter(p => p !== "./pstack/skills").join(" ")'); do
    cp -R "$extra" "$ag"/skills/
  done
  node -e '
    const fs = require("fs"), path = require("path");
    const dir = process.argv[1];
    const line = "In Antigravity, read [the Antigravity adapter](../../docs/harness/antigravity.md) once per session before you follow this skill. It maps the Cursor names in pstack skills to Antigravity.";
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
    // Agent files carry a Cursor model slug that Antigravity rejects, which makes it skip the agent. Drop it: the agent runs on the session model.
    for (const a of fs.readdirSync(path.join(dir, "agents"))) {
      const f = path.join(dir, "agents", a);
      fs.writeFileSync(f, fs.readFileSync(f, "utf8").replace(/^model:.*\n/m, ""));
    }
  ' "$ag"

  local base stamp
  base=$(node -p 'require("./pstack/.cursor-plugin/plugin.json").version')
  stamp=$(TZ=UTC git log -1 --format=%cd --date=format-local:%Y%m%d%H%M%S "$1")
  V="$base-jadecobra.$stamp" node -e 'const fs=require("fs");for(const f of process.argv.slice(1)){const j=JSON.parse(fs.readFileSync(f));j.version=process.env.V;fs.writeFileSync(f,JSON.stringify(j,null,2)+"\n")}' \
    harness/pstack/claude-code/plugin.json harness/pstack/claude-code/.claude-plugin/plugin.json
}

# Already on upstream with the harness commit last and current: change nothing, so commit ids stay stable.
if [ "$(git merge-base HEAD upstream/main)" = "$(git rev-parse upstream/main)" ] \
  && [ "$(git log -1 --format=%s)" = "$REGEN_SUBJECT" ] \
  && ! git log --format=%s upstream/main..HEAD~1 | grep -qx "$REGEN_SUBJECT"; then
  build HEAD~1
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

build HEAD
git add harness
git diff --cached --quiet || git commit -q -m "$REGEN_SUBJECT"
trap - ERR

echo "sync: $BRANCH is $(git rev-list --count upstream/main..HEAD) commits on upstream $(git rev-parse --short upstream/main)"
push "${1:-}"
