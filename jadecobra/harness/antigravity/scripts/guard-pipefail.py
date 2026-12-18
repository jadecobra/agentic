#!/usr/bin/env python3
"""PreToolUse hook: blocking piped test, lint, or typecheck commands without pipefail."""

from __future__ import annotations

import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.join(HERE, "..", "..", "guards")]

from guards import evaluate_pipefail  # noqa: E402


def main() -> int:
    try:
        payload = json.load(sys.stdin)
    except json.JSONDecodeError:
        print(json.dumps({"decision": "allow"}))
        return 0
    args = payload.get("toolCall", {}).get("args", {})
    command_line = args.get("CommandLine", "") if isinstance(args, dict) else ""
    print(json.dumps(evaluate_pipefail(str(command_line))))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
