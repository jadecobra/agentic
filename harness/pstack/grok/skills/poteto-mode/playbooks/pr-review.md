### PR review

**You own the verdict. Check the diff, the logs, and the head.**

PR reviews are read-only until the user asks to fix findings.

1. Read the PR metadata, linked issue, diff, and workflow files. Reconcile PR prose, labels, draft state, and claims against the actual diff and workflows.
2. Inspect raw CI job logs (`gh run view <run_id> --log`), not just check badges, for hidden warnings or teardown failures. Run changed or CI-skipped test and verification scripts locally against the PR head.
3. Use the harness's code-review skill for defect, boundary, and maintainability checks. Route unfamiliar subsystems through **how** (`../../how/SKILL.md`) and design-history questions through **why** (`../../why/SKILL.md`).
4. Throughput checkpoint stays one line: `throughput checkpoint: n/a, read-only PR review`.
5. Apply the **unslop** skill (`../../unslop/SKILL.md`) to the reply.

No code edits, no PR mutations, no merge unless requested. If the user asks to fix findings, re-route to Bug fix or Feature on the PR branch.

**Reply:** verdict (`PASS`, `PASS+NOTES`, or `FAIL`), blocking and non-blocking findings with file and line citations, what you ran against the PR head, and open questions. A passing review with concrete non-blocking findings is `PASS+NOTES`, so the Shipping playbook triages them before merge.
