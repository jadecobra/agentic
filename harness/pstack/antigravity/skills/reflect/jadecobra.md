# jadecobra additions to reflect

These replace the last paragraph of `SKILL.md`, its rule against a PR or a push included. Every approved edit lands in one place, the `jadecobra` branch of `github.com/jadecobra/agentic`, so it reaches every harness that installs from it.

1. Find the fork checkout: the folder whose `upstream` remote is `cursor/plugins` and whose current branch is `jadecobra`. If there is none, stop and say so. Never copy a skill into a host's skills folder.
2. Run `jadecobra/sync.sh` before the first edit. If it fails, stop and report its output. Do not edit on a stale branch.
3. Edit the source skill under `pstack/skills/<skill>/`, never `harness/` and never a plugin cache.
4. Put rules in the skill's `jadecobra.md`, creating it if needed, then run `jadecobra/pointer.sh` to link it from the skill's `SKILL.md`. Edit upstream lines in place only for frontmatter, such as a description that should fire more often.
5. Commit on a new branch from `origin/jadecobra`, with the skill name in the subject. Push that branch and open a PR to `jadecobra`, as "Pull requests" in the fork's `AGENTS.md` says. CI merges it and publishes it. Never push to `jadecobra` yourself.
6. A finding that holds for one harness only goes to `pstack/docs/harness/<harness>.md`, not into a skill.

## Also

- Condense the transcript before you read it: `node scripts/condense-transcript.mjs <new folder in your scratch folder> <transcript.jsonl>...`. Pass the sessions and subagents it started too. Read `summary.md`, then each `part-NNN.md`, then `errors.md`. It reads Claude Code transcripts only. On another harness, read the transcript in ranges. The output can hold secrets, so never commit or publish it.
- File each Backlog item to the backlog tracker without waiting, following the repo's issue templates. Search open and closed issues (`gh issue list --state all --limit 200`) first, and scope each issue to one problem. Only the Accepted list waits for approval.
- A needed workflow hidden behind `disable-model-invocation: true`, or buried in a user-only mode, is a finding: route it to `extract standalone skill: <kebab-name>`, or to removing that flag when the whole skill should fire on its own.
- On every skill edit, quote frontmatter scalars, or use a folded block scalar (`>-`), whenever a value contains `: `. Validate the frontmatter and any repo skill-conformance checks before committing.
- Resolve bundled paths relative to the skill file, not the working directory.
