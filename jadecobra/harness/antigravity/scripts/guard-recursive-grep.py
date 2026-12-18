#!/usr/bin/env python3
"""PreToolUse hook blocking unbounded recursive grep over dependency caches."""

from __future__ import annotations

import json
import re
import sys

RECURSIVE_GREP_RE = re.compile(
    r"(?:^|[;&|]\s*)(?!git\s+grep\b)(?:\S*/)?grep\b[^;&|]*?(?:\s--recursive\b|\s-[A-Za-z]*[rR][A-Za-z]*\b)"
)
EXCLUDE_DIR_RE = re.compile(r"--exclude-dir\b")


def evaluate(command_line: str) -> dict[str, str]:
    if RECURSIVE_GREP_RE.search(command_line) and not EXCLUDE_DIR_RE.search(command_line):
        return {
            "decision": "deny",
            "reason": (
                "Unbounded recursive grep descends into .venv, node_modules, and build caches. "
                "Use rg or git grep, or pass --exclude-dir exclusions."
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
