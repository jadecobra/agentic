# jadecobra additions

These add to `SKILL.md`. Where they disagree, this file wins.

- Resolve `references/decision-log-template.tsv` and `scripts/log.sh` relative to this `SKILL.md`, not the working directory.
- When batching mutations in one command, call `log.sh` inline alongside the echoed mutation arguments, or log the real post-batch timestamps with a verified readback. Never write invented historical timestamps after the fact.
- When an audit flags an unmeasured claim or a missing pointer, run the check and append a closing superseding row that cites its output, rather than leaving the trail incomplete.
- On a host that offers only one model vendor, run the cross-model review on a fresh subagent at the strongest available tier, and note the single-vendor limit under `reviewed by <model>` in `Attention`.
