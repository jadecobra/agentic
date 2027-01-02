---
name: principle-prove-it-works
description: "Apply after completing a task, before declaring done. Verify against the real artifact (run the feature, read the actual value, inspect the diff), not a proxy, self-report, or 'it compiles.'"
disable-model-invocation: true
---

# Prove It Works

In Antigravity, read [the Antigravity adapter](../../docs/harness/antigravity.md) once per session, and again after a compaction, before you follow this skill. It maps the Cursor names in pstack skills to Antigravity.

Read `jadecobra.md` in this folder once per session, and again after a compaction. It adds to this file and wins where they disagree.

Verify every output by checking the real thing directly: run the feature, read the actual value, inspect the diff. Proxies (file mtimes, self-reports, cached output, "it compiles") do not count. When a check fails, suspect the observation method before the system.

Script the check when you can. A deterministic script that reruns the comparison beats a one-time look. Keep its output where the human can see it, and commit it only when the trail must be auditable later.
