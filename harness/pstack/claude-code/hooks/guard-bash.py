#!/usr/bin/env python3
"""Claude Code PreToolUse hook on Bash: deny a command a shared guard rejects."""

from __future__ import annotations

import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.join(HERE, "..", "..", "guards")]

from guards import evaluate_all  # noqa: E402


def main() -> int:
    try:
        payload = json.load(sys.stdin)
    except json.JSONDecodeError:
        return 0
    tool_input = payload.get("tool_input", {}) if isinstance(payload, dict) else {}
    command = tool_input.get("command", "") if isinstance(tool_input, dict) else ""
    verdict = evaluate_all(str(command))
    if verdict["decision"] == "deny":
        print(json.dumps({
            "hookSpecificOutput": {
                "hookEventName": "PreToolUse",
                "permissionDecision": "deny",
                "permissionDecisionReason": verdict["reason"],
            }
        }))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
