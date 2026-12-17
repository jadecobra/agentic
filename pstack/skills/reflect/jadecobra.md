# jadecobra additions to reflect

These replace the destination rule at the end of `SKILL.md`. Every approved edit lands in one place, the `jadecobra` branch of `github.com/jadecobra/agentic`, so it reaches every harness that installs from it.

1. Find the fork checkout: the folder whose `upstream` remote is `cursor/plugins` and whose current branch is `jadecobra`. If there is none, stop and say so. Never copy a skill into a host's skills folder.
2. Run `jadecobra/sync.sh` before the first edit. If it fails, stop and report its output. Do not edit on a stale branch.
3. Edit the source skill under `pstack/skills/<skill>/`, never `harness/` and never a plugin cache.
4. Put rules in the skill's `jadecobra.md`. If it has none, create it and add one line after the skill's `# ` heading: ``Read `jadecobra.md` in this folder once per session. It adds to this file and wins where they disagree.`` Edit upstream lines in place only for frontmatter, such as a description that should fire more often.
5. Commit with the skill name in the subject, then run `jadecobra/sync.sh --push`. That rebuilds the generated harness and pushes the branch. No PR.
6. A finding that holds for one harness only goes to `pstack/docs/harness/<harness>.md`, not into a skill.
