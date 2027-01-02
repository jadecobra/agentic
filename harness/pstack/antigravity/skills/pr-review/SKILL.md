---
name: pr-review
description: "Review an existing pull request and return a verdict: PASS, PASS+NOTES or FAIL. Use for 'review PR 123', 'review 123', 'is this PR safe to merge', or a second look after the author's fixes. Read-only: it runs the change at the PR's head, opens each screen the PR touches, and reports findings."
---

# PR review

In Antigravity, read [the Antigravity adapter](../../docs/harness/antigravity.md) once per session, and again after a compaction, before you follow this skill. It maps the Cursor names in pstack skills to Antigravity.

**You own the verdict. Check the diff, the logs, and the head.**

PR reviews are read-only until the user asks to fix findings.

1. Read the PR metadata, linked issue, diff, and workflow files. Reconcile PR prose, labels, draft state, and claims against the actual diff and workflows.
2. Inspect raw CI job logs (`gh run view <run_id> --log`), not just check badges, for hidden warnings or teardown failures. Run changed or CI-skipped test and verification scripts locally against the PR head.
3. Open each screen the PR adds or changes, at the PR head, with the repo's own verification skill or route command and its local data. A screen that passes on test fixtures can still be empty in the app. An empty screen is not proven: report the missing data as a finding.
4. For each outside service the change calls, run the case where it stalls, refuses, stops halfway or is turned off. Check that the user sees the failure and loses no work.
5. Use the harness's code-review skill for defect, boundary, and maintainability checks. Route unfamiliar subsystems through **how** (`../how/SKILL.md`) and design-history questions through **why** (`../why/SKILL.md`).
6. Before you report, read the PR head again. If it moved, review the new commits or name them as not reviewed.
7. Apply the **unslop** skill (`../unslop/SKILL.md`) to the reply.

No code edits, no PR mutations, no merge unless requested. If the user asks to fix findings, use the Bug fix or Feature playbook of **poteto-mode** (`../poteto-mode/SKILL.md`) on the PR branch.

**Reply:** verdict (`PASS`, `PASS+NOTES`, or `FAIL`), blocking and non-blocking findings with file and line citations, what you ran against the PR head, and open questions. A passing review with concrete non-blocking findings is `PASS+NOTES`, so the Shipping playbook triages them before merge.
