# jadecobra/agentic

pstack from cursor/plugins plus the owner's lessons. `jadecobra/README.md` explains the layout. Read it before changing anything.

## Changing pstack

- Run `jadecobra/sync.sh` before the first edit.
- Put rules in the skill's `jadecobra.md`, then run `jadecobra/pointer.sh`. Never edit upstream lines (frontmatter aside), `harness/`, or files upstream owns.

## Pull requests

- Target `jadecobra`. Never target `dist`, which the sync publishes, or `main`, which mirrors upstream.
- Open the PR and stop. `.github/workflows/jadecobra-pr.yml` replays it onto upstream and rebuilds the harness. Once that passes, it squash-merges any non-draft PR from a branch in this repo, and the merge starts "jadecobra sync", which publishes `dist`. Open a draft to hold a PR back.
- A red check means the PR is wrong. Fix it on the branch. Never merge around it.
- `Closes #n` does nothing here: GitHub closes issues only from PRs merged into the default branch, which is `dist`. After the merge, close the issue by hand: `gh issue close <n> -R jadecobra/agentic -c "Done in #<pr>."`.
- Squash is the only merge method, because the sync replays commits with cherry-pick, which cannot replay a merge commit.
- `jadecobra` is rewritten on every sync. If the check fails on a conflict in `harness/`, rebase the PR onto the new `jadecobra`.
