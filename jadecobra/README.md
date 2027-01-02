# jadecobra

pstack from [cursor/plugins](https://github.com/cursor/plugins), plus lessons collected across Claude Code, pi, Antigravity and Grok. The `jadecobra` branch is upstream `main` with a few commits on top.

## How the fork stays small

Local rules live in each skill's `jadecobra.md`, never in upstream lines. `SKILL.md` gets one pointer line that loads it. Upstream never has a `jadecobra.md`, so a rebase only conflicts when upstream rewrites the line next to a pointer.

## Tools

- `sync.sh [--push]` replays the source commits onto upstream `main`, rebuilds `harness/`, stamps the Claude Code version (`<upstream>-jadecobra.<UTC time>`) and pushes. It changes nothing when the branch is already current. On a conflict it restores the branch; in CI it also opens or comments on an issue. Run it before any edit. The `reflect` overlay does.
- `pointer.sh` adds the pointer line to every skill that has a `jadecobra.md`.
- `.github/workflows/jadecobra-sync.yml` runs `sync.sh --push` every Monday at 09:17 UTC and after every push to `jadecobra` except its own, with a GitHub App token limited to Contents and Workflows write.
- `.github/workflows/jadecobra-pr.yml` runs `sync.sh` without `--push` on each PR, then squash-merges a green non-draft PR from a branch in this repo. A fork's PR is checked but waits for the owner.
- Upstream's `validate-plugins.yml` is disabled in this repo's Actions settings (`gh workflow disable validate-plugins.yml -R jadecobra/agentic`). Its harness check wants upstream's exact trees, so it fails on every PR that touches `pstack/`. `jadecobra-pr.yml` runs its other steps on the replayed tree. When upstream adds a step to that file, copy it over.

## Guard hooks

`jadecobra/harness/guards/guards.py` holds the checks (gh heredoc with backticks, a piped check or a `tail`, `head` or `tee` pipe before `&&` without `pipefail`, recursive grep without `--exclude-dir`) with no harness I/O. Each harness has a thin adapter: Antigravity `scripts/guard-*.py`, Claude Code `hooks/hooks.json` plus `hooks/guard-bash.py`, pi `jadecobra/harness/pi/guards.js` (a `tool_call` extension listed in `package.json`, which calls the same module). `sync.sh` copies `guards.py` beside the Antigravity and Claude Code adapters and runs `jadecobra/test-guards.py` against the built trees. pi has no build step, so it needs `python3` on PATH and lets the command through without it.

## Install

Everything installs from `dist`, the default branch. `jadecobra` is rewritten on every sync; `dist` gets one new commit with the same files each time, so it only moves forward.

- Claude Code: `claude plugin marketplace add jadecobra/agentic`, then `claude plugin install pstack@jadecobra`.
- Claude desktop app: it loads the Claude Code install above, unless the claude.ai account has its own copy of pstack. The account copy then wins, and it stays at the version claude.ai last read from GitHub. To update it, open Settings, Plugins, pstack in the app. That page shows the version claude.ai holds, and an Update button when the app is behind it. Claude's docs also name a "Sync automatically" setting for a marketplace, but the app did not show it on 2027-01-02 (#14). To see whether the account copy won, search `~/Library/Logs/Claude/main.log` for `exists in both remote and local`.
- Grok Build: `grok plugin install 'jadecobra/agentic@dist#harness/pstack/grok' --trust`.
- Antigravity: `agy plugin install` copies a git source once and cannot update it, so a launchd job fast-forwards a read-only clone of `dist` and the plugin symlink points at that clone. See `antigravity-update/README.md`.
- pi: `pi install https://github.com/jadecobra/agentic`. A plain `pi update` skips packages and pi has no setting that updates them on start, so the Antigravity daily job also runs `pi update https://github.com/jadecobra/agentic`.

Generated output stays in one last commit, `jadecobra: regenerate harness`. Never edit `harness/` by hand.
