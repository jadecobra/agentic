#!/bin/bash
# Make every skill that has a jadecobra.md load it: add one pointer line after the SKILL.md heading.
# Idempotent. Exits 1 if a SKILL.md has no `# ` heading to anchor on.
# usage: jadecobra/pointer.sh
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

LINE='Read `jadecobra.md` in this folder once per session, and again after a compaction. It adds to this file and wins where they disagree.'
status=0
for overlay in pstack/skills/*/jadecobra.md; do
  skill="$(dirname "$overlay")/SKILL.md"
  grep -qF "$LINE" "$skill" && continue
  if ! grep -q '^# ' "$skill"; then echo "pointer: no heading in $skill" >&2; status=1; continue; fi
  awk -v line="$LINE" '!done && /^# /{print; print ""; print line; done=1; next} 1' "$skill" > "$skill.tmp" && mv "$skill.tmp" "$skill"
  echo "pointer: added to $skill"
done
exit $status
