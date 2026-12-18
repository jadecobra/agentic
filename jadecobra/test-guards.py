#!/usr/bin/env python3
"""Each harness adapter blocks and allows the commands its guards name. Run after sync.sh builds harness/."""

import json
import os
import subprocess
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AGY = os.path.join(ROOT, "harness/pstack/antigravity/scripts")
CLAUDE_HOOK = os.path.join(ROOT, "harness/pstack/claude-code/hooks/guard-bash.py")
PI_EXT = os.path.join(ROOT, "jadecobra/harness/pi/guards.js")

GUARDS = {
    "gh-heredoc": ("gh issue comment 1 --body \"`oops`\"", "gh issue comment 1 --body-file - <<'EOF'\n`ok`\nEOF"),
    "pipefail": ("pytest tests | tail -5", "set -o pipefail; pytest tests | tail -5"),
    "recursive-grep": ("grep -r foo .", "rg foo"),
}


def run(argv, stdin):
    return subprocess.run(argv, input=stdin, capture_output=True, text=True, check=True).stdout


class Antigravity(unittest.TestCase):
    def verdict(self, guard, command):
        payload = json.dumps({"toolCall": {"args": {"CommandLine": command}}})
        return json.loads(run(["python3", os.path.join(AGY, f"guard-{guard}.py")], payload))["decision"]

    def test_each_guard(self):
        for guard, (blocked, allowed) in GUARDS.items():
            with self.subTest(guard=guard):
                self.assertEqual(self.verdict(guard, blocked), "deny")
                self.assertEqual(self.verdict(guard, allowed), "allow")


class ClaudeCode(unittest.TestCase):
    def verdict(self, command):
        out = run(["python3", CLAUDE_HOOK], json.dumps({"tool_name": "Bash", "tool_input": {"command": command}}))
        return json.loads(out)["hookSpecificOutput"]["permissionDecision"] if out else "allow"

    def test_each_guard(self):
        for guard, (blocked, allowed) in GUARDS.items():
            with self.subTest(guard=guard):
                self.assertEqual(self.verdict(blocked), "deny")
                self.assertEqual(self.verdict(allowed), "allow")


class Pi(unittest.TestCase):
    def verdict(self, command):
        script = (
            f'import ext from "{PI_EXT}"; let h; ext({{ on: (_, f) => (h = f) }});'
            f"console.log(JSON.stringify(h({{ toolName: 'bash', input: {{ command: {json.dumps(command)} }} }}) ?? null));"
        )
        result = json.loads(run(["node", "--input-type=module", "-e", script], None))
        return "deny" if result and result.get("block") else "allow"

    def test_each_guard(self):
        for guard, (blocked, allowed) in GUARDS.items():
            with self.subTest(guard=guard):
                self.assertEqual(self.verdict(blocked), "deny")
                self.assertEqual(self.verdict(allowed), "allow")


if __name__ == "__main__":
    unittest.main()
