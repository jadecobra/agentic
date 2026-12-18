#!/usr/bin/env python3
"""PreToolUse hook blocking piped test, lint, or typecheck commands without pipefail."""

from __future__ import annotations

import json
import re
import sys

CHECK_CMD_RE = re.compile(
    r"\b(?:pytest|mypy|pyright|ruff|eslint|tsc|vitest|jest|(?:pnpm|npm)\s+test)\b"
)
MASKING_PIPE_RE = re.compile(r"\|\s*(?:tail|head|grep)\b")
PIPEFAIL_RE = re.compile(r"\bset\s+(?:-[A-Za-z]*o\s+pipefail|-o\s+pipefail)\b")


def evaluate(command_line: str) -> dict[str, str]:
    if (
        CHECK_CMD_RE.search(command_line)
        and MASKING_PIPE_RE.search(command_line)
        and not PIPEFAIL_RE.search(command_line)
    ):
        return {
            "decision": "deny",
            "reason": (
                "Piping a test, lint, or typecheck command into tail/head/grep "
                "without `set -o pipefail` masks non-zero exit codes as 0. "
                "Run unpiped or enable `set -o pipefail`."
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
