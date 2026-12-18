#!/usr/bin/env python3
"""PreToolUse hook blocking unquoted heredocs with backticks in gh commands."""

from __future__ import annotations

import json
import re
import sys

GH_SUBCOMMAND_RE = re.compile(
    r"\bgh\s+(?:issue\s+(?:create|edit|comment|close)|pr\s+(?:create|edit|comment|close)|api)\b"
)
GH_MUTATION_RE = re.compile(
    r"\bgh\s+(?:issue|pr)\s+(?:create|edit|comment|close)\b"
)
UNQUOTED_HEREDOC_RE = re.compile(r"<<-?\s*[A-Za-z_][A-Za-z0-9_]*\b")
DOUBLE_QUOTED_BODY_RE = re.compile(
    r"(?:--body|--comment|-b|-c)(?:=|\s+)\"(?:[^\"\\]|\\.)*`(?:[^\"\\]|\\.)*\""
)


def evaluate(command_line: str) -> dict[str, str]:
    if (
        GH_SUBCOMMAND_RE.search(command_line)
        and UNQUOTED_HEREDOC_RE.search(command_line)
        and "`" in command_line
    ):
        return {
            "decision": "deny",
            "reason": (
                "Unquoted heredoc with backticks in gh command triggers shell command "
                "substitution. Use --body-file - <<'EOF' (single-quoted delimiter) "
                "or write to a file instead."
            ),
        }
    if GH_MUTATION_RE.search(command_line) and DOUBLE_QUOTED_BODY_RE.search(command_line):
        return {
            "decision": "deny",
            "reason": (
                "Double-quoted --body or --comment with backticks triggers shell command "
                "substitution. Use --body-file - <<'EOF' (or post via gh issue comment "
                "--body-file - <<'EOF' before gh issue close)."
            ),
        }
    return {"decision": "allow"}


def main() -> int:
    try:
        payload = json.load(sys.stdin)
    except json.JSONDecodeError:
        print(json.dumps({"decision": "allow"}))
        return 0
    args = payload.get("toolCall", {}).get("args", {})
    command_line = args.get("CommandLine", "") if isinstance(args, dict) else ""
    print(json.dumps(evaluate(str(command_line))))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
