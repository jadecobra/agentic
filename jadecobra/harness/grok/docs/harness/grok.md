# pstack in Grok Build

pstack skills use Cursor names. In Grok Build, read this file once per session, then map each Cursor name in a skill with the tables below. `<pstack>` means the folder that holds `skills/` and `docs/`. If a Cursor field has no row, drop it and say so. Never pass a field or value the tool schema rejects.

The rows come from the Grok port this fork replaced (`grok-pstack`, pinned at pstack 0.15.32). Check a row against the tool schema in front of you before relying on it, and fix this file in the fork when Grok Build changes.

## Tools

| Cursor | Grok Build |
| --- | --- |
| `Task` | `spawn_subagent`. Only the top-level chat spawns. A child never calls `spawn_subagent`. |
| `AskQuestion` | `ask_user_question`, with `multi_select` for several answers. |
| Open a todolist, or copy steps into the todolist tool | Keep the list in your reply and update it at each phase, unless the session offers a todo tool. |
| Run another pstack skill (`/name` or "the **name** skill") | Read `<pstack>/skills/<name>/SKILL.md` and follow it. When you tell the user to type it, write `/<name>`. |
| Read, search, shell | `read_file`, `grep`, `list_dir`, `run_terminal_command`. |
| `create-skill` | `/create-skill`. |
| Custom Mode | None. Type `/poteto-mode` for each task. Plan mode exists. |

## Subagent fields

| Cursor | Grok Build |
| --- | --- |
| `subagent_type: generalPurpose` | Omit `subagent_type`. |
| `poteto-agent`, `comment-sicko` | `pstack:poteto-agent`, `pstack:comment-sicko`. |
| `readonly: true` | No flag exists. Say "do not edit files" in the brief and check `git status` afterward. MCP stays available through `search_tool` and `use_tool`. |
| `environment: "cloud"`, Cursor cloud agents | `isolation: "worktree"`. There are no cloud VMs: the laptop has to stay up, and a Grok restart kills running children. Pushed branches and PRs survive. |
| `environment: "local"` | `isolation: "none"`. |
| `cloud_base_branch: <b>` | Tell the worker to check out `<b>` first. |
| `run_in_background: true` | `background: true`. |
| `resume` | `resume_from`. Use `send_subagent_message` only when it is enabled. |
| `file_attachments` | List the paths in the brief. |

## Models

Model names change. Take them from `grok models` (`grok-4.6`, `grok-4.5` as of Dec 2026), never from this file.

| Cursor | Grok Build |
| --- | --- |
| `claude-<family>-<version>-<effort>[-fast]`, a strong slug | The strongest listed model, with the effort as a separate token: `grok-4.6 xhigh`. Drop `-fast`. |
| A fast slug, or a second panel seat | The next listed model: `grok-4.5 high`. A panel stays two entries when two different models exist. |
| `auto` or `inherit-parent` | Omit `model`. |
| `spawn_subagent` has no `model` argument | Set `[features] subagent_model_inheritance = false` in `~/.grok/config.toml` and start a new session, unless `GROK_SUBAGENT_MODEL_INHERITANCE`, `GROK_CONFIG`, `GROK_CONFIG_PATH`, `requirements.toml` or MDM pins it. |
| The `pstack-models.mdc` rule | `~/.grok/rules/pstack-models.md`, plain Markdown with no frontmatter. Every file in `~/.grok/rules/` applies on every turn. In this fork it is a symlink to `jadecobra/models/grok.md`. |
| "Another vendor's model" for a cross-model review | Grok offers one vendor. Use a different listed model, and say the review is single-vendor. |

## Paths

| Cursor | Grok Build |
| --- | --- |
| `.cursor/skills/`, `~/.cursor/skills/` | `.grok/skills/`, `~/.grok/skills/` |
| `~/.cursor/plugins/`, `.cursor-plugin/plugin.json` | `~/.grok/installed-plugins/`, `plugin.json` |
| `.cursor/rules/*.mdc`, always-applied rules | `~/.grok/rules/*.md`. Project config is `.grok/config.toml`, which honors only `mcp_servers`, `plugins` and `permission`. |
| Transcripts in `~/.cursor/projects/<slug>/agent-transcripts/` | `~/.grok/sessions/<percent-encoded cwd>/<session-id>/chat_history.jsonl`, with `updates.jsonl` beside it. `GROK_HOME` overrides `~/.grok`. A name over 255 bytes becomes a slug plus a hash, with a `.cwd` file that holds the path. |

## Cursor-only features

Grok Build has no Cursor Automations, Routines panel, webhook routine, `update_state` or secret-request card, Bugbot, or built-in PR tool. Wakes are `/loop` or `scheduler_create`. A fire cannot see the chat, so its stored prompt must stand alone. When a step needs a missing feature, put one line in your reply, `Skipped in Grok Build: <step>. <reason>.`, then go on. Bugbot comments on a GitHub PR are ordinary review threads. A built-in PR tool maps to the forge command the step gives.
