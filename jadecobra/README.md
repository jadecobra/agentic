# jadecobra

pstack from [cursor/plugins](https://github.com/cursor/plugins), plus lessons collected across Claude Code, pi, Antigravity and Grok. The `jadecobra` branch is upstream `main` with a few commits on top.

## How the fork stays small

Local rules live in each skill's `jadecobra.md`, never in upstream lines. `SKILL.md` gets one pointer line that loads it. Upstream never has a `jadecobra.md`, so a rebase only conflicts when upstream rewrites the line next to a pointer.

## Tools

- `sync.sh [--push]` replays the source commits onto upstream `main`, rebuilds `harness/`, stamps the Claude Code version (`<upstream>-jadecobra.<UTC time>`) and pushes. It changes nothing when the branch is already current. On a conflict it restores the branch; in CI it also opens or comments on an issue. Run it before any edit. The `reflect` overlay does.
- `pointer.sh` adds the pointer line to every skill that has a `jadecobra.md`.
- `.github/workflows/jadecobra-sync.yml` runs `sync.sh --push` every Monday at 09:17 UTC and after every push to `jadecobra` except its own, with a GitHub App token limited to Contents and Workflows write.
- `.github/workflows/jadecobra-pr.yml` runs `sync.sh` without `--push` on each PR, then squash-merges a green non-draft PR from a branch in this repo. A fork's PR is checked but waits for the owner.

## Install

Everything installs from `dist`, the default branch. `jadecobra` is rewritten on every sync; `dist` gets one new commit with the same files each time, so it only moves forward.

- Claude Code: `claude plugin marketplace add jadecobra/agentic`, then `claude plugin install pstack@jadecobra`.
- Grok Build: `grok plugin install 'jadecobra/agentic@dist#harness/pstack/grok' --trust`.
- Antigravity: `agy plugin install` copies a git source once and cannot update it, so a launchd job fast-forwards a read-only clone of `dist` and the plugin symlink points at that clone. See `antigravity-update/README.md`.
- pi: `pi install https://github.com/jadecobra/agentic`.

Generated output stays in one last commit, `jadecobra: regenerate harness`. Never edit `harness/` by hand.
