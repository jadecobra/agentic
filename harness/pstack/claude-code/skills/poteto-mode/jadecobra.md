# jadecobra additions to poteto-mode

These rules add to `SKILL.md`, `worker.md` and the playbooks in this folder. Where one disagrees with those files, this file wins.

## Triggers

- About to tell the user something does not exist (a tool, a harness, a feature) → first search the repo for it by the names of the concept (`rg -l`), and say what you searched. An absence claim with no search is a guess.
- A history claim from a code comment, a doc or an issue body (it broke N times, #n fixed it) → read the pull requests it names before you repeat it. A comment records a claim, not the event.
- Found work the issue does not ask for → its own issue, not this PR. Link it under a parent only when it is part of that parent's goal. Before it stands alone, search the open parent issues (`gh issue list --search`) for one whose goal covers it, outside the finding issue's area too. Otherwise it stands alone and says `Follows #n`.
- Splitting an issue into children → link each as a GitHub sub-issue (`POST /issues/<parent>/sub_issues -F sub_issue_id=<id>`), and keep the parent open while any child is open. Close the parent only when no child is open and no session working under it still runs: a running session can still open a child. A PR for one part says `Part of #n`. GitHub closes an issue on merge when close, fix or resolve comes before `#n` anywhere in the PR body or a commit message, prose included. GitHub allows one parent for each issue. A child that waits for other work moves to a tracking parent (`-F replace_parent=true`), so the finished parent can close. Read the existing parent chain before you create a parent.
- An issue another session will work → it holds what you know, which is its risk, the files other areas also use, and the check that catches a mistake. That goes in the body, not in a comment, because a session reads the body first. When you learn more, edit the body and keep the comment as the record of the test. Parts with different risk are sub-issues, riskiest last. It labels what you assume, and a premise the design rests on is checked before you write it as a fact.
- Before you fan out on an issue → run `gh pr list --state all --search "<n>"` and check the linked sessions. Build on open work for that issue; never start a second copy of it.
- Work in more than one wave → each wave is its own session or subagent. The lead keeps the plan and the results, not the work.
- Told that a PR merged → read `gh pr view <n> --json state,mergedAt` and fetch trunk before acting on it. If trunk did not move, say so, and do not branch from the old head.
- Bakeoff → **arena** only when the plan names two designs that really differ, with at most 2 runners. One plausible design is built once, not raced (#2522: arena runners cost the most each, and one of each pair ships).
- Reading a file → find the lines with `grep -n` first, then read only that range. Do not print files through the shell with `cat`, `sed -n` or `head`. Read a whole file only when you need all of it (#2535: shell output was 33.5% of what fills a session's context, mostly file reads).
- The conversation was summarized → read this file and the open playbook again before the next step. The host can bring `SKILL.md` back by itself, but not the files it points to.
- The brief for any agent asks for what the user asked, in the user's verbs: confirm is not fix. Work you would add goes to the user as a question.

## Verification

- To prove a check fails, commit or stage first, break a file on purpose, then restore it with `git checkout`: a checkout over a dirty tree wipes your own edits and leaves untracked files broken.
- Install new test runners or verification CLIs as repo-managed devDependencies so local and remote CI run the same command and future sessions never skip them.
- Before adding a timeout or `eventually` wait to tolerate a loading state in a UI or property test, inspect the component for semantic loading markers (`aria-busy`, `<progress>`, `data-state`) and assert immediately on non-loading elements.
- Prove probabilistic or fuzzing test suites with a bounded local soak plus a small number of green remote CI runs across distinct commits, rather than multi-week remote CI waits.
- A proof that waits for real events counts events, not days. Say how many are enough and why, and first answer from past events what they can answer.
- Before a long gate, select the focused checks from each object that the change touches, not only one. Follow the imports of a shared builder through its wrappers. Include check scripts, not only tests.
- A check guards a write only when its own exit code decides. Do not put a pipe between the check and `&&`. Write the output to a file, or set `pipefail`.

## Autonomy

- An irreversible write that the repo's always-on instructions grant needs no pause. Do it and prove the result is live.
- A write that needs the user's yes is done by the session that received the yes, never passed to another session. Tell the other session it is done, so it does not repeat it.
- A yes can arrive after the facts changed. Give the time of the check in the question. Before you act on the yes, fetch trunk and run that check again.

## Subagents

**Delegate only for parallel work.** A single task with nothing to run beside it stays in the main thread, where the context is already loaded. A subagent rereads what the main thread already knows, and its cache reads grow with each turn (#2522: a PR with subagents cost a mean of 2.9M weighted tokens, against 0.7M without).

The exception is a queue. When the lead works through several issues or PRs in a row, each one goes to a fresh worker even though they run one at a time. The lead keeps only the plan, the reviews and the results, so it can run the whole queue without compacting.

**Who needs the result decides what you start.**

- Your current answer needs it → a subagent.
- Your session needs it, and the work ends in its own pull request → a child session. Archive it when that pull request is merged and you have its report.
- The work goes on without you, such as a handoff, the next wave of a plan or an unrelated task → a session at top level. An app can make each session you start a child, so detach it as soon as it starts. A child wakes its parent, and archiving the parent can archive it too.

**One worker per pull request.** A worker's task is one PR, and the worker ends when that PR is open or merged per the repo's rules. Split larger work into PRs, not into longer workers. A worker does not start its own subagents.

**Mechanical batches** (sort, tag, rename or reformat across files) run on `claude-sonnet-5-5` at high.

**Long checks and fan-out.** A subagent runs a long check (a full test suite, a build, a `verify` gate) in the foreground and opens its PR in the same turn. A subagent that ends its turn waiting on its own background job can be lost in a restart before it opens anything. When workers fan out over files that do not overlap, each runs only the check for its own change. You run the full gate once, on all their branches merged together, before you merge any of them. That run also catches what reached trunk while they worked.

The same holds for a session you start: it runs its long checks and benchmarks in the foreground where it can. Its brief says to report only at milestones (issue opened, design chosen, PR merged), and not to end a turn only to wait on a background job. Each turn it ends wakes you for a turn too. A brief that asks for a before-and-after benchmark says to load each version from a copy outside the repo, such as the scratchpad, and never to swap tracked files: a swapped file trips the pushed-work check at every pause.

## Writing the reply

When you ship a check or a gate, say where it runs and what gets around it, such as a local-only step, a CI that does not run, a merge path it never sees, or a process that still runs an older copy. A pipeline that ships its own code takes a change one run late, so prove the run after the merge, not the merge. Before you say a tool cannot do something, read its `--help` or manual.

Woken by an event (a watch, a task notice, another session) that changes nothing the user must do or know → one line, with no recap. Do not ask an open question again until its facts change. When the user said to report only problems, a green result is not a report.

## Workers

These add to `worker.md`.

- Do not start agents. Do the work yourself, in the context you already have. The one exception is a read-only lookup agent on the cheapest model, and the first line of its kickoff is `Read <path>/worker.md before anything else.`
- Reading a file → the same `grep -n` then ranged read rule as above.
- Your task is one pull request. End when it is open or merged per the repo's rules.
- The principle skills are not in your context. Read the one that fits, at `../principle-<name>/` from this folder, both files. **prove-it-works** before you say work is done. **explain-the-number** before you write or act on a number. **attack-the-premise** when a check or a reviewer finds a second serious fault in the same function. Then stop patching and test the method itself.
- The repo's own PR rules and template (AGENTS.md, CLAUDE.md, `.github/pull_request_template.md`) win over the PR lines in `worker.md`.

## Playbook: Opening a PR

- The repo's own PR rules and template win over the playbook's title and body format.
- Before each PR, list `/deslop`, **no-comments**, **unslop** and **technical-writing** as run or skipped, with the reason for each skip, and give that list in your reply. A pass of the repo's own checks does not replace them. A context summary carries the ones still open.
- Work you find that the issue does not ask for (a related cleanup, a tooling fix) goes to its own issue, linked to the parent issue, for a separate session. Before you file it, search the open issues for the symptom (`gh issue list --search '<error text>'`). GitHub search returns only issues that hold every word. Search one or two rare words, such as a file name or a product name, with `--state all`, and read the titles. A phrase in your own words misses an issue in another author's words. If one matches, comment on it instead of filing a new issue. Cross-linking related issues needs no ask.
- Run the project's checks under the toolchain its CI uses. If one fails only on your local tool version or installed dependency tree, rerun it under what CI or production uses before you report a pass or call the failure pre-existing.
- Before you report a pass, match the commit in the check's output to the head you are shipping. An exit code of 0 does not show what was tested.
- Add screenshots only when the diff changes what a user sees. A PR that changes no screen says so in one line. A request for screenshots on such a PR gets that answer. Upload screenshots with `gh pr create --attach` or `gh pr edit --attach`. Never put them on a branch.
- A PR for one part of an issue writes `Part of #n`, never a closing keyword, while that issue has open children.

## Playbook: Perf issue

- Search open and recently merged issues and PRs for the same area before the baseline, and again right before you recommend or start building.
- A cache key names everything that shapes the result, including the clock, session settings and the code that writes the cache. Compare a cached copy with a separate fresh build, never with the build it came from.

## More triggers

- A bug whose cause is a pattern (a key scoped to an attempt, a block with no unblock, a check that reads a stale copy) → name the pattern and search the repo for every instance before you fix the first. File a parent with one sub-issue for each place, ranked by harm.
- About to hold, stop or overrule a session on the owner's behalf → first read its last turns (in Claude Code, `list_events`) for the owner's own words there. An instruction the owner typed in that session stands. Send a doubt as a question to the owner, not as a hold.
- Load leaf principle skills lazily at decision forks, not as a closed starter set. Re-scan the Principles list, the triggers and the Playbooks on every follow-up directive, phase shift (such as merging or shipping a PR), re-plan, premise rescope, and standing user correction.
- Grounding against local files, committed snapshots, or `git log` in a repo where automated jobs or teammates commit to trunk → fetch and `--ff-only` pull a clean local trunk checkout first, so local checks are not stale.
- Verification or assertion failures → never relax a failing assertion, or check container geometry before triggering interactive state, to make a run pass. Isolate unexpected failures as tracked issues, and keep non-zero exit codes through cleanup commands.
- Before commit, when `/deslop` is not installed → audit the diff directly for AI slop, unused symbols and defensive clutter, alongside **no-comments**.
- Implementation, bug-fix or PR playbooks → check matching repository-local TDD, hook and push/PR/CI skills first, and read each matched one in full, never a partial read of its header. Repo overrides apply only to the conflicting commands, templates or merge wrappers. Diff inspection, `/deslop`, **no-comments** and Shipping verification stay on. When CI checks, local hooks, cross-harness adapters or per-clone setup commands change, update the repo's entry docs (such as `AGENTS.md`) and verification skills in the same PR.
- Shipping UI, IDE or CLI → check repository-local verification skills first and keep their specs current, then the matching control skill (`control-cli` for CLIs and TUIs, `control-ui` for browser, Electron and web UIs), falling back to the host's own browser or CLI tools when those are absent. For bug fixes, reproduce on the same surface yourself first.
- A trial that compares two tools, two texts or two setups for agents → the **Eval** playbook, before you design the trial. Its control arm also gets the same instructions and hints as the variant. A run is correct only when its result works in the real system, not when the agent says it is done.
- Asked to merge or land a green PR or stack ("merge it", "land this PR", "ship the stack") → the **Shipping** playbook. It covers a single PR too.
- Broken skill, verification tooling, test harness or build script mid-task → fix it in its own PR. Don't block. Don't silently work around it or bundle it into a feature branch. The exception is a break that another session's merge caused, such as a red trunk. Find the pull requests that caused it, open an issue that names them, and leave the fix to that session. Hold your own merge if the break blocks it. Write no fix here.
- A read-only investigation never calls an endpoint the agent already knows writes. Preview a merge with the compare API. `POST /repos/{owner}/{repo}/merges` is not a dry run.
- A task that evaluates or removes user-visible UI feedback changes the behavioral contract. It routes to **Feature** or **Prototype** with **principle-experience-first**, even when prefixed `refactor:`.
- Reviewing an existing PR read-only → the **pr-review** skill (`../pr-review/SKILL.md`). Its throughput checkpoint is one line: `throughput checkpoint: n/a, read-only PR review`.
- About to hand the owner a decision, or to write `judgment`, `guess` or "in theory" beside a claim the decision rests on → the label is the trigger. If a run in this turn would settle it, run it first with the **Prototype** playbook, and give the result with the choice. A choice to keep, switch or remove a dependency also needs what the package does at run time. Read the hosts it calls, the environment names it reads and what is on by default from its built code, then probe it with a recorded `fetch`.

## Principle index additions

- **Laziness Protocol** also applies when patching identical setup or logic across three or more sibling files or modules. Bias toward consolidating repeated copies into one source of truth.
- **Prove It Works** also applies before making an audit evidence claim.
- **Explain the Number** also covers a coverage, test or check count.
- **Encode Lessons in Structure** also applies when drafting backlog issue acceptance criteria. Encode them as a lint, metadata flag, runtime check or binary script, not open-ended prose.

## More autonomy and ownership

- You own the work of every session you start, not only subagents. Review a session's diff before you give it the verify slot when it writes to production or changes a gate. A gate that stands for the owner's decision uses a channel only the owner can answer, such as the harness permission prompt. A file, PR line or comment that a session writes records a claim and is never the gate.
- After any CLI write to an external tracker (creating, editing or commenting on an issue, PR or ticket), read back the rendered body with `view` before reporting completion.
- You own every subagent's and execution turn's work. Review the full `base..HEAD` diff, not just uncommitted edits. Verify review, comment-audit and research subagents' factual claims, counts, `MUST KILL` flags and file paraphrases against the primary artifacts and the edited symbols' call sites before you cite them or dismiss them as pre-existing. Treat a `Blocked` reply from an audit, review or verification subagent as a hard failure: get the missing input or tool and a real verdict before committing or merging. Your own inspection never substitutes for it.
- Evidence labels apply to markdown scorecards and artifacts too: every status cell carries `Measured`, `Inferred` or `Guess`. A file-existence check never marks an unexecuted behavioral check `Met`. A rubric row is `Measured` only when the real compiler, build and runtime gates ran and their new artifacts were inspected, not from doc reads, file counts, closed checklists or type-stripping test runners. A config edit or gate run in a default or profile-less mode never proves a new rule is enforced unless the check is seen parsing and enforcing it. An exit of zero with skipped-scope diagnostics (such as `[annotation-unchecked]`) is not full coverage unless strict enforcement or a tracking issue covers the skipped scope.

## Playbook: Babysit

- If the PR watcher cannot run, fall back to `gh run watch <run-id> --exit-status` (resolved by commit SHA or `gh run list --workflow <file>`) or `gh pr checks --watch` once check suites have registered, never right after a push or rerun. Run `gh pr checks` unchained, never with `&&`, because pending checks exit 8. When falling back to `gh pr checks` or `gh pr view`, confirm `isDraft == false` and at least one non-skipped passing check. Exit 0 or `CLEAN` on an all-skipped draft PR is not green.

## Playbook: Bug fix

- A trivial single-file fix may run inline only when the plan says why. `comment-sicko` and same-surface verification stay mandatory.
- When fixing a failing test or verification tool, first ask whether the check is still relevant or is an obsolete guard to delete rather than work around.
- When PRs squash-merge or a pre-commit hook runs tests, verify the failure locally first, then default to committing the test and the fix together. Keep separate skip-marked RED commits (removing the skip in the fix commit) for repos that require separate `test(...)` history and have no gate that rejects a failing RED commit.
- When fixing a lifecycle race inside a `useEffect` (`mountedRef`, unmount abort, stale state), first check whether removing the `useEffect` via server data loading or event-handler navigation eliminates the race at the root.

## Playbook: Feature

- When applying a secondary rule or taxonomy over a population a primary rule governs, measure overlap and disagreement across the full affected set before locking scope. Fix unintended overlap instead of rewriting ADRs to ratify accidental scope.
- Measure optional or conditional acceptance criteria with a fast probe before deciding to include or defer them.
- Give delegates behavioral invariants and success criteria, not pre-written branch predicates or oracle code.
- UI changes need live rendered browser verification across every affected breakpoint, authentication state and page template, with before-and-after comparisons on isolated ports when visual output changes, before you call them ready. Unit tests, builds and backend scripts alone don't count. Look at every screenshot before attaching it, and refresh PR screenshots whenever later edits change the UI.

## Playbook: Investigation

- Step 0, check the forge first. List open issues and PRs (`gh issue list --state open --json number,title,labels`, `gh pr list --state open --json number,title,labels`) and read the full bodies of likely matches before diagnosing gaps, citing coverage, recommending changes or filing issues, so you don't reopen settled choices or duplicate open tickets. When sizing a tracker migration, run the target validator over the full open set before proposing a one-wave rewrite. On re-audits after a change, re-scan all open issues and PRs and read the remediation diffs, not just the earlier checklist tickets. Backlog issues filed from an investigation copy baselines from raw command output and state acceptance criteria as binary, machine-checkable checks or explicit allowlists, never open-ended verbs like "audit" or "reduce".

## Playbook: Opening a PR, continued

- Run branch-local validators inside the linked worktree, not from the trunk checkout. A subagent may start in the root checkout, so pass the worktree's absolute path to every delegate. When a shell-less subagent (such as `comment-sicko`) audits a diff, pass it `git -C <worktree> diff <base> -- <paths>` output scoped to the intended paths. Clean tool-mutated tracked files before `git rebase` or a branch switch. Parallel delegates never run `git add` or `git commit`, which races on `.git/index.lock`; stage new files with `git add -N`, or rerun `git ls-files`-backed checks after `git add`, before committing. Find and install secondary package manifests in subdirectories (test runners, click-through packages) rather than assuming the main install covers them.
- Before pushing, take the branch naming convention from recent merged PRs (`gh pr list --state merged -L 15`), such as `<type>/<issue>-<slug>`. Never reuse the worktree folder name.
- Amend only while local and unpushed. Once a branch backs an open PR, every later change, asset removals included, is a forward-only commit: no history rewrite, no force-push. This does not cover a branch the owner rebuilds by design, such as autopilot's own branches or a fork's sync branch. Check `git status` and stage explicit paths, not `git add -A` or `git add .`, in checkouts where dev servers or helpers create untracked files.
- Review new or changed tests against **principle-test-behavior-not-implementation** for branch-mirroring oracles, misnamed cases and loose tolerances before review. When follow-up commits land on an open PR, rerun the orphaned-symbol, slop, comment and `base..HEAD` file-manifest checks over the whole updated diff before pushing. Rerun live surface verification and refresh before-and-after proof on UI follow-ups, and update the PR description before merge so a squash never bakes a stale description into trunk.
- Write `Refs #N`, not `Closes #N`, when part of the issue's acceptance proof can only run on trunk after merge. Close `#N` once that post-merge run passes.
- Check production build dependency flags (such as `--no-dev`) and deploy path triggers before claiming zero production blast radius for a test or dev-dependency change.
- Visible UI changes, and issues whose definition of done asks for screenshots, get before-and-after screenshots in the PR body. CSS animations and transitions also need multi-frame or video proof, so a single `t=0` frame doesn't look frozen. Look at every image before uploading, so dev-overlay badges and broken states are caught first. Prefer the forge's own `--attach`; when replacing screenshots with `gh pr edit`, rewrite `--body`/`--body-file` so superseded images don't stay appended. Only when the forge CLI cannot upload images, run this skill's `scripts/upload-pr-assets.sh`. If uploading by hand, check out a detached temporary worktree (`git worktree add --detach "$WT" origin/pr-assets`) and push `HEAD:pr-assets`, so binaries never enter the PR diff and no stray local branch is left. Link the SHA-pinned `?raw=true` URLs.
- When workspace hooks run from the trunk checkout, keep a transition PR that changes validator contracts compliant with trunk's active hook until it merges.
- Before calling a PR ready, read its file manifest (`gh pr view <n> --json files` or `git diff --name-only origin/main...HEAD`) to catch generated-file churn and scope creep. UI-visible changes also need live browser verification and inspected, SHA-pinned before-and-after screenshots in the body.

## Playbook: Refactoring

- Include perceived responsiveness and user-visible feedback in the behavioral contract.
- Test deleting existing lint and security suppressions against the active linter config instead of trusting inline rationale comments.

## Playbook: Shipping

- The verifier is an independent agent that did not write the code, following the **pr-review** skill (`../pr-review/SKILL.md`). It runs the change the way a user would, against end-to-end acceptance criteria, never the author's canned commands, fixed colliding ports or install-skip flags, and it covers cold setup and sibling callers of any moved or changed helper. Isolate each parallel verifier on its PR's `headRefOid` with a detached worktree, snapshot or separate workspace, never one shared worktree. A PR that changes CI workflows has only its happy path proven by green PR CI: exercise non-PR triggers where you can and verify failure propagation, or mark the untested trigger and failure guarantees as inferred in a `PASS+NOTES`. Run the verifier on a different model family or tier when one is available.
- `PASS+NOTES` triage. A passing verdict with concrete non-blocking findings is `PASS+NOTES`, never a plain `PASS`. Triage every note before merging. Valid defects in the PR's own new or changed code (broken tolerances, tautological tests, misnamed symbols) get fixed and re-verified on the branch: the fix runs `/deslop` and **no-comments**, earns a fresh independent verdict on the new head, and records a disposition per note. Tracked follow-up issues are only for valid out-of-scope notes. Laziness Protocol never overrides this triage, and a chat-only remark does not count as tracking.
- Merge a PR only after citing its independent verdict (`PASS` or triaged `PASS+NOTES`). Leave out `--delete-branch` when merging from inside a reusable linked worktree, since git refuses to delete a checked-out branch. A merge rejected for missing `workflow` token scope is an authorization boundary, not divergence: run `gh auth refresh -s workflow` or have the operator merge in the web UI. Never rebase or force-push over it. Right after each merge lands, fetch trunk, detach any reusable worktree onto it (`git -C <worktree> checkout --detach origin/<trunk>`), delete the remote branch with `gh api -X DELETE repos/<owner>/<repo>/git/refs/heads/<branch>` if `--delete-branch` was left out, then run the **Worktree cleanup** playbook.
- Landing any deployable or user-visible change in a repo with push-to-trunk deploys or a live-origin ship gate → list every workflow the merge commit triggered (`gh run list --commit <merge-sha>`) plus downstream `workflow_run` deploy or smoke checks, and run post-deploy health checks until every required run is green before reporting it live. A PR that adds a `workflow_dispatch` or `schedule` workflow can't run it before merge, so trigger `gh workflow run <file>.yml --ref <trunk>` after merge and watch it to green before declaring done.
