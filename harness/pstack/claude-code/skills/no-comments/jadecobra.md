# jadecobra additions

These add to `SKILL.md`. Where they disagree, this file wins.

- Step 1: pass the raw `git diff` output and full new file paths verbatim, with no author summary or pre-declared verdict. Split into per-file `git diff -- <path>` calls when a combined diff would truncate. A shell-less auditor cannot run `git diff` to tell changed hunks from untouched lines.
- Step 2: when `comment-sicko` runs read-only without edit tools, apply or explicitly refute every item flagged for deletion. `MUST KILL flags: none` is not a clean pass by itself.
