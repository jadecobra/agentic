# pstack in Antigravity

pstack skills use Cursor names. In Antigravity, read this file once per session, then map each Cursor name in a skill with the tables below. `<pstack>` means the folder that holds `skills/` and `docs/`, normally `~/.gemini/config/plugins/pstack`. If a Cursor field has no row, drop it and say so. Never pass a field or value the tool schema rejects.

The rows come from the hand-adapted Antigravity copy this fork replaced. Check a row against the tool schema in front of you before relying on it, and fix this file in the fork when Antigravity changes.

## Tools

| Cursor | Antigravity |
| --- | --- |
| `Task` | `invoke_subagent`. See Subagent fields. |
| `AskQuestion` | `ask_question`. Never collect a decision through a `RequestFeedback` artifact: its one-click approval sends an empty prompt, and an empty approval is never consent for unchosen bulk changes. |
| Open a todolist, or copy steps into the todolist tool | `update_steps`. It caps title length and item count, so use short stage titles and fold sub-steps into their stage. |
| Run another pstack skill (`/name` or "the **name** skill") | Read `<pstack>/skills/<name>/SKILL.md` and follow it. Skills with `disable-model-invocation: true` have no catalog entry, so the bare name cannot be followed any other way. |
| Partial file reads | The read tool's `StartLine` and `EndLine`. Read a matched repo-local skill in full, never a header excerpt. |
| Plan mode | `enter_plan_mode`, `exit_plan_mode`. The executor cannot improvise past a locked plan, so before `exit_plan_mode`, load every playbook the plan will reach and write every required subagent delegation, `comment-sicko` and same-surface verification included, into the plan. |
| `create-skill` | `agy-customizations` (`docs/rules.md`, `docs/skills.md`). |

## Subagent fields

| Cursor | Antigravity |
| --- | --- |
| `subagent_type: generalPurpose`, `readonly: false` | `invoke_subagent` with `TypeName: "self"`. |
| `readonly: true` | `TypeName: "research"`. It is offline and read-only, so use it only for diff and unit-test audits when no runtime or UI surface changed. |
| Browser or UI verification | `TypeName: "browser"`, or `self` driving the repo's local verification harness. |
| `poteto-agent`, `comment-sicko` | If the host provisions them read-only, without edit or shell tools, send code-writing or execution work to `self` or a write-enabled `define_subagent` instead. |
| `environment: "cloud"`, Cursor cloud agents | No equivalent. Run the work locally in a worktree, and name the branch or commit the worker checks out. |
| `run_in_background: true` | Background tasks wake you when they finish. Wait for that wakeup. Never poll with `manage_task(Action='status')`, `manage_subagents(Action='list')`, `schedule` or a `TimerCondition`. |
| `resume` | Spawn a new subagent and paste the earlier result into its brief. |
| `file_attachments` | List the paths in the brief. |

## Models

Model names change. Take them from the `Model` values the `invoke_subagent` schema lists, or from `agy models` (the `gemini-4-*` family as of Dec 2026), never from this file.

| Cursor | Antigravity |
| --- | --- |
| A strong slug such as `claude-opus-5-5-xhigh` | The strongest listed model at the same effort. |
| A fast slug such as `claude-opus-5-5-high-fast`, `grok-4.7-xhigh-fast` | A faster listed model at that effort. |
| `auto` or `inherit-parent` | Omit the model, or pass `inherit`. |
| The `model:` line in `poteto-agent`'s file | Removed in this tree, because Antigravity skips an agent whose model it rejects. Pass a model on the call instead. |
| The `pstack-models.mdc` rule | `~/.gemini/config/rules/pstack-models.md`. Antigravity does not inject it, so read it at the start of any skill that spawns subagents. If the file or the role's line is missing, use the skill's default mapped with this table. |
| "Another vendor's model" for a cross-model review | Antigravity lists Gemini and Claude models, so take the reviewer from the other family. |

## setup-pstack

Write `~/.gemini/config/rules/pstack-models.md` with no `alwaysApply` frontmatter, and reference it from `~/.gemini/GEMINI.md`. Detect models from the `invoke_subagent` `Model` values. In this fork that file is a symlink to `jadecobra/models/antigravity.md`, so commit the change there.

## Paths

| Cursor | Antigravity |
| --- | --- |
| `.cursor/skills/`, `~/.cursor/skills/` | `.agents/skills/`, `~/.gemini/config/skills/` |
| `~/.cursor/plugins/`, `.cursor-plugin/plugin.json` | `~/.gemini/config/plugins/`, `.cursor-plugin/plugin.json` |
| `.cursor/rules/*.mdc`, always-applied rules | `~/.gemini/config/rules/*.md` and `GEMINI.md` |
| Transcripts in `~/.cursor/projects/<slug>/agent-transcripts/` | `~/.gemini/antigravity/brain/<conversation-id>/.system_generated/logs/transcript.jsonl`. The conversation id is in `<user_information>`. Read `transcript_full.jsonl` for entries marked `"truncated_fields"`. Scratch files go in `~/.gemini/antigravity/brain/<conversation-id>/scratch/`. |

## Hooks

`hooks.json` registers four `PreToolUse` guards on `run_command`: unquoted heredocs or backticks in `gh` bodies, test or lint output piped into `tail`, `head` or `grep` without `pipefail`, recursive `grep` without exclusions, and CI watch commands with `NotificationTimeoutSeconds` under 600. A denied command comes with its reason. Fix the command, don't route around the guard.

## Sandbox

Try standard sandbox mode first. If `git` fails reading `~/.config/git/claude-hooks.gitconfig` or `gh` (including `scripts/bin/gh`) fails reading `~/.config/gh/config.yml` or accessing the network, re-run only that command with `BypassSandbox: true`.

## Cursor-only features

Antigravity has no Cursor Automations, Bugbot or built-in PR tool. When a step needs one, put one line in your reply, `Skipped in Antigravity: <step>. <reason>.`, then go on. Bugbot comments on a GitHub PR are ordinary review threads. A built-in PR tool maps to the forge command the step gives.
