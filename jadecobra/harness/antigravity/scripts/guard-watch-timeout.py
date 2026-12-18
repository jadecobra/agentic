#!/usr/bin/env python3
"""PreToolUse hook blocking short NotificationTimeoutSeconds on CI watch commands."""

from __future__ import annotations

import json
import re
import sys

WATCH_CMD_RE = re.compile(r"(?:\bgh\s+(?:pr\s+checks|run\s+watch)\b.*--watch|\bgh\s+run\s+watch\b|\bwatch-pr\b)")
MIN_TIMEOUT_SECONDS = 600


def evaluate(args: dict[str, object]) -> dict[str, str]:
    command_line = str(args.get("CommandLine", ""))
    timeout = args.get("NotificationTimeoutSeconds")
    if (
        WATCH_CMD_RE.search(command_line)
        and isinstance(timeout, (int, float))
        and timeout < MIN_TIMEOUT_SECONDS
    ):
        return {
            "decision": "deny",
            "reason": (
                f"CI watch commands often exceed {int(timeout)}s during preview/E2E runs. "
                f"Set NotificationTimeoutSeconds >= {MIN_TIMEOUT_SECONDS} or omit it."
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
    print(json.dumps(evaluate(args if isinstance(args, dict) else {})))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
