# jadecobra additions to poteto-mode

These rules add to `SKILL.md`, `worker.md` and the playbooks in this folder. Where one disagrees with those files, this file wins.

## Triggers

- About to tell the user something does not exist (a tool, a harness, a feature) → first search the repo for it by the names of the concept (`rg -l`), and say what you searched. An absence claim with no search is a guess.
- Found work the issue does not ask for → its own issue, not this PR. Link it under a parent only when it is part of that parent's goal. Before it stands alone, search the open parent issues (`gh issue list --search`) for one whose goal covers it, outside the finding issue's area too. Otherwise it stands alone and says `Follows #n`.
- Splitting an issue into children → link each as a GitHub sub-issue (`POST /issues/<parent>/sub_issues -F sub_issue_id=<id>`), and keep the parent open while any child is open. Close the parent only when no child is open and no session working under it still runs: a running session can still open a child. A PR for one part says `Part of #n`. GitHub closes an issue on merge when close, fix or resolve comes before `#n` anywhere in the PR body or a commit message, prose included. GitHub allows one parent for each issue. A child that waits for other work moves to a tracking parent (`-F replace_parent=true`), so the finished parent can close. Read the existing parent chain before you create a parent.
- An issue another session will work → it holds what you know, which is its risk, the files other areas also use, and the check that catches a mistake. Parts with different risk are sub-issues, riskiest last. It labels what you assume, and a premise the design rests on is checked before you write it as a fact.
- Before you fan out on an issue → run `gh pr list --state all --search "<n>"` and check the linked sessions. Build on open work for that issue; never start a second copy of it.
- Work in more than one wave → each wave is its own session or subagent. The lead keeps the plan and the results, not the work.
- Bakeoff → **arena** only when the plan names two designs that really differ, with at most 2 runners. One plausible design is built once, not raced (#2522: arena runners cost the most each, and one of each pair ships).
- Reading a file → find the lines with `grep -n` first, then read only that range. Do not print files through the shell with `cat`, `sed -n` or `head`. Read a whole file only when you need all of it (#2535: shell output was 33.5% of what fills a session's context, mostly file reads).
- The brief for any agent asks for what the user asked, in the user's verbs: confirm is not fix. Work you would add goes to the user as a question.

## Verification

- To prove a check fails, commit or stage first, break a file on purpose, then restore it with `git checkout`: a checkout over a dirty tree wipes your own edits and leaves untracked files broken.

## Autonomy

- An irreversible write that the repo's always-on instructions grant needs no pause. Do it and prove the result is live.
- A write that needs the user's yes is done by the session that received the yes, never passed to another session. Tell the other session it is done, so it does not repeat it.

## Subagents

**Delegate only for parallel work.** A single task with nothing to run beside it stays in the main thread, where the context is already loaded. A subagent rereads what the main thread already knows, and its cache reads grow with each turn (#2522: a PR with subagents cost a mean of 2.9M weighted tokens, against 0.7M without).

**One worker per pull request.** A worker's task is one PR, and the worker ends when that PR is open or merged per the repo's rules. Split larger work into PRs, not into longer workers. A worker does not start its own subagents.

**Mechanical batches** (sort, tag, rename or reformat across files) run on `claude-sonnet-5-5` at high.

**Long checks and fan-out.** A subagent runs a long check (a full test suite, a build, a `verify` gate) in the foreground and opens its PR in the same turn. A subagent that ends its turn waiting on its own background job can be lost in a restart before it opens anything. When workers fan out over files that do not overlap, each runs only the check for its own change. You run the full gate once, on all their branches merged together, before you merge any of them. That run also catches what reached trunk while they worked.

The same holds for a session you start: it runs its long checks and benchmarks in the foreground where it can. Its brief says to report only at milestones (issue opened, design chosen, PR merged), and not to end a turn only to wait on a background job. Each turn it ends wakes you for a turn too. A brief that asks for a before-and-after benchmark says to load each version from a copy outside the repo, such as the scratchpad, and never to swap tracked files: a swapped file trips the pushed-work check at every pause.

## Writing the reply

When you ship a check or a gate, say where it runs and what gets around it, such as a local-only step, a CI that does not run, a merge path it never sees, or a process that still runs an older copy. A pipeline that ships its own code takes a change one run late, so prove the run after the merge, not the merge. Before you say a tool cannot do something, read its `--help` or manual.

## Workers

These add to `worker.md`.

- Do not start agents. Do the work yourself, in the context you already have. The one exception is a read-only lookup agent on the cheapest model, and the first line of its kickoff is `Read <path>/worker.md before anything else.`
- Reading a file → the same `grep -n` then ranged read rule as above.
- Your task is one pull request. End when it is open or merged per the repo's rules.
- The repo's own PR rules and template (AGENTS.md, CLAUDE.md, `.github/pull_request_template.md`) win over the PR lines in `worker.md`.

## Playbook: Opening a PR

- The repo's own PR rules and template win over the playbook's title and body format.
- Work you find that the issue does not ask for (a related cleanup, a tooling fix) goes to its own issue, linked to the parent issue, for a separate session. Before you file it, search the open issues for the symptom (`gh issue list --search '<error text>'`). If one matches, comment on it instead of filing a new issue. Cross-linking related issues needs no ask.
- Run the project's checks under the toolchain its CI uses. If one fails only on your local tool version or installed dependency tree, rerun it under what CI or production uses before you report a pass or call the failure pre-existing.
- Before you report a pass, match the commit in the check's output to the head you are shipping. An exit code of 0 does not show what was tested.
- Add screenshots only when the diff changes what a user sees. A PR that changes no screen says so in one line. A request for screenshots on such a PR gets that answer. Upload screenshots with `gh pr create --attach` or `gh pr edit --attach`. Never put them on a branch.
- A PR for one part of an issue writes `Part of #n`, never a closing keyword, while that issue has open children.

## Playbook: Perf issue

- Search open and recently merged issues and PRs for the same area before the baseline, and again right before you recommend or start building.
- A cache key names everything that shapes the result, including the clock, session settings and the code that writes the cache. Compare a cached copy with a separate fresh build, never with the build it came from.
