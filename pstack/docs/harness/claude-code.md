# pstack in Claude Code

pstack skills use Cursor names. In Claude Code, read this file once per session, then map each Cursor name in a skill with the tables below. `<pstack>` means the folder that holds `skills/` and `docs/`. If a Cursor field has no row, drop it and say so. Never pass a field or value the tool schema rejects.

## Tools

| Cursor | Claude Code |
| --- | --- |
| `Task` | `Agent` |
| `AskQuestion` | `AskUserQuestion`. In `-p` mode it is absent, so ask in plain text. |
| Open a todolist, or copy steps into the todolist tool | Use `TodoWrite` if the session offers it. Otherwise keep the list in your reply and update it at each phase. |
| Run another pstack skill (`/name` or "the **name** skill") | `Read` `<pstack>/skills/<name>/SKILL.md` and follow it. The `Skill` tool refuses most pstack skills. When you tell the user to type it, write `/pstack:<name>`. |
| `Grep`, `Glob` | `Bash` with `rg` when the session has no `Grep` or `Glob`. |

## Subagent fields

| Cursor | Claude Code |
| --- | --- |
| `subagent_type: generalPurpose` | `subagent_type: "general-purpose"` |
| `poteto-agent`, `comment-sicko` | `pstack:poteto-agent`, `pstack:comment-sicko` |
| The `model:` line in `poteto-agent`'s file | It holds a Cursor slug. Pass `model` and `effort` on every `Agent` call that spawns `pstack:poteto-agent`, mapped with the Models table, so that slug never reaches the API. |
| `readonly: true` | `subagent_type: "Explore"`. It keeps `Bash`, so the brief also says "do not edit files", and you check `git status` afterward. |
| `readonly: false` | `general-purpose`. It keeps the session's MCP servers. |
| `environment: "cloud"` | `isolation: "worktree"`. Name the branch or commit the worker checks out. |
| `environment: "local"` | Omit. |
| `cloud_base_branch: <b>` | Tell the worker to check out `<b>` first. |
| `run_in_background: true` | Omit. Subagents run in the background by default and notify you when they finish. |
| `resume` | Spawn a new agent and paste the earlier result into its brief. |
| `file_attachments` | List the paths in the brief. |

The first line of a kickoff names the tool: `Read <path>/worker.md with the Read tool before anything else.` Without it, a new session opens the file with `cat`, and a repo's hook can refuse that.

## Models

| Cursor | Claude Code |
| --- | --- |
| `claude-<family>-<version>-<effort>[-fast]`, such as `claude-opus-5-5-xhigh` | `model: "opus"` and `effort: "xhigh"`. `model` takes only `opus`, `sonnet`, `haiku`, `fable`. Drop `-fast`. |
| A `gemini-*` or other non-Claude slug | Omit `model` so the agent runs on the session model, and say so. |
| `auto` or `inherit-parent` | Omit `model`. |
| The `pstack-models.mdc` rule, `~/.cursor/rules/pstack-models.mdc` | `~/.claude/rules/pstack-models.md`. Claude Code loads it into every new session, so its role lines are already in context. If they are not, read the file. If the file or the role's line is missing, use the skill's default slug. |
| A role value `<model> <effort>`, such as `opus high` | `model: "opus"` and `effort: "high"`. |

## setup-pstack

Claude Code loads every `.md` file in `~/.claude/rules/` into each new session, so `setup-pstack` writes its rule there. Follow its steps with these changes:

- Detect. The detected models are the `model` values that the `Agent` tool schema lists, each with an effort from its `effort` values. Write a real model as `<model> <effort>`, such as `opus xhigh`. The effort is the last token, so the budget step works as written.
- Defaults. Map each default slug with the rows above: `claude-opus-5-5-xhigh-fast` is `opus xhigh`, `claude-opus-5-5-high-fast` is `opus high`, `claude-fable-5-2-high` is `fable high`, and `gemini-4-neon-xhigh` is `inherit-parent`.
- Write. Write `~/.claude/rules/pstack-models.md` with no frontmatter, then the comment lines, the `# budget` line, and one line per role from step 5. Overwrite the whole file. Never put the role lines in `CLAUDE.md` or `AGENTS.md`.

## Shell

The Bash tool runs zsh on macOS. Write `"${VAR}:path"`, or quote the whole `ref:path` argument. In zsh an unbraced `$VAR:c…`, `$VAR:u…`, `$VAR:h…` or `$VAR:t…` is a history modifier, not a path.

zsh does not split an unquoted variable into words, so `X="-g a -g b"; rg $X` passes one argument. Put flags in an array, `X=(-g a -g b); rg "${X[@]}"`, or write them in the command.

A `PreToolUse` hook reads the text of a command before the shell runs it. A `$VAR` path stays a name, and a file that the same command writes does not exist yet. Write the file in one call, then pass its full path in the next. One refused part stops the whole command.

## Long commands

Claude Code can move a foreground command to the background after a few minutes, whatever `timeout` says. The worker's turn ends, and the harness wakes it when the command exits. A brief that asks for a foreground check also says to commit and push first, then wait for the run and open the PR. The lead reads "waiting on its own background work" as normal and starts no second worker.

## Sessions in the desktop app

`start_session` makes a child of the session that calls it. `detach_session` (`mcp__ccd_session_mgmt__detach_session`) moves that child to top level. Only the session that started it can call it, and it cannot be undone. The tool refuses a session that the user started from a suggested-task card, so ask the user to choose "Detach to top level" in the sidebar.

## Cloud sessions

A `claude.ai/code/cshk_…` link is a share link, not a session id. The id is `session_` plus the first 24 characters after `cshk_`. Pass that id to the cloud `list_events` tool and to `SendMessage`. The local session tools do not know cloud sessions.

A cloud session has no `.jsonl` on this machine. To read the transcript of one that this session started, give a subagent its id and the `list_events` tool, with `kinds` `user`, `assistant` and `result`, and `limit` 100. Page back with `before_id` set to the `first_id` of the last page, until `has_more` is no longer true. A page is often too large for the context, and then Claude Code saves it to a file and names the file. Read the saved pages with a script.

"Not found" for that id means this account cannot reach the session: it ended, or another account owns it. An "untrusted device" error is also final. Do not retry either one. Say so, and leave the message as a comment on the session's pull request when the user agrees.

A cloud machine can stop minutes after a turn ends, and a detached process (`nohup`, `&`, a detached spawn) dies with it. Start long work with `run_in_background`, so the session tracks it.

## Compaction

A compaction summary can be written long before the compaction takes effect, so its time is not the time of the compaction. The `compact_boundary` record in the session's `.jsonl` has the real time. In one session the gaps were 47 and 21 minutes. Read that record before you say when a compaction happened, or what the session did after it. It prints the times in UTC:

```bash
grep -h '"subtype":"compact_boundary"' <session>.jsonl | grep -o '"timestamp":"[^"]*"'
```

## Paths

| Cursor | Claude Code |
| --- | --- |
| `.cursor/skills/`, `~/.cursor/skills/` | `.claude/skills/`, `~/.claude/skills/` |
| `~/.cursor/plugins/`, `.cursor-plugin/plugin.json` | `~/.claude/plugins/`, `.claude-plugin/plugin.json` |
| `.cursor/rules/*.mdc`, always-applied rules | `CLAUDE.md`, or `AGENTS.md` when no `CLAUDE.md` exists. Claude Code never reads `.mdc` files. The model rule is the exception. See Models. |
| `https://github.com/cursor/plugins/blob/main/pstack/<path>` | `<pstack>/<path>` when that file exists. The plugin ships the skills, `docs/guide/`, and `README.md`. Read the local copy and never fetch it. Give the user the URL when they need a link. |
| Transcripts in `~/.cursor/projects/<slug>/agent-transcripts/` | `~/.claude/projects/<slug>/<session>.jsonl`. The slug is the workspace path with each `/` and `.` changed to `-`, so `/Users/you/proj` is `-Users-you-proj`. The newest `.jsonl` directly in that folder is the current session. Its `<session>/subagents/` folder holds subagent transcripts. Read only this workspace's folder. |

## Cursor-only features

Claude Code has no Cursor Automations, Bugbot, Cursor cloud agents, or built-in PR tool. When a step needs one, put one line in your reply, `Skipped in Claude Code: <step>. <reason>.`, then go on to the next step. Do not stop, ask, or retry. When a later step needs what the skipped step made, such as a URL or a key, leave a placeholder and name it in the line.

| Cursor | Claude Code |
| --- | --- |
| Cursor Automations: routines, `update_state` routine calls, `api2.cursor.sh/automations` webhooks, routine wakes, and `SendToUser` secret requests | Skip with the line. |
| Bugbot | Bugbot comments on a GitHub PR are ordinary review threads, so triage them with the forge command that the step gives. Skip a step that starts, waits for, or configures Bugbot when the PR has no Bugbot check or comment. |
| Cursor cloud agents | `environment: "cloud"` maps to a worktree, as in Subagent fields. Skip a step that needs the cloud agent itself, such as its dashboard status or its own machine. |
| A built-in PR tool | Use the forge command that the step gives, such as `gh pr create`. That is not a skip, so write no line. |
