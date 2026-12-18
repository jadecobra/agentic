# jadecobra/agentic

pstack from cursor/plugins plus the owner's lessons. `jadecobra/README.md` explains the layout. Read it before changing anything.

## Changing pstack

- Run `jadecobra/sync.sh` before the first edit.
- Put rules in the skill's `jadecobra.md`, then run `jadecobra/pointer.sh`. Never edit upstream lines (frontmatter aside), `harness/`, or files upstream owns.

## Pull requests

- Target `jadecobra`. Never target `dist`, which the sync publishes, or `main`, which mirrors upstream.
- A PR merges once it is green. After opening it, watch its checks to a green terminal state, then squash-merge: `gh pr merge <n> --squash --delete-branch`. Fix a red check, never merge around it. Squash is the only merge method, because the sync replays commits with cherry-pick, which cannot replay a merge commit.
- No check runs on PRs yet (see issue #2). Until one does, run `jadecobra/sync.sh` without `--push` on the PR branch, plus `agy plugin validate harness/pstack/antigravity --strict` and `grok plugin validate harness/pstack/grok`, and say in the PR that you did.
- After the merge, publish with `gh workflow run "jadecobra sync" -R jadecobra/agentic`. It rebuilds the harness and moves `dist`.
- `jadecobra` is rewritten on every sync, so rebase an open PR onto the new `jadecobra` before merging.
