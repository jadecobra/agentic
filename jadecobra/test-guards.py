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
    "gh-heredoc": (
        ["gh issue comment 1 --body \"`oops`\""],
        ["gh issue comment 1 --body-file - <<'EOF'\n`ok`\nEOF"],
    ),
    "pipefail": (
        [
            "pytest tests | tail -5",
            "pytest | tail -n 3 && gh api -X PATCH x",
            "node scripts/check-ste.mjs --issue f | tail -n 3 && gh api -X PATCH x",
            "bun run verify | tail -n 3 && git push",
            "bun test | tail -n 3 && git push",
            "make check | grep -v ok && git push",
            "pytest | tee log && git push",
            "./verify 2>&1 | tail -n 3 2>&1 && git push",
            "./scripts/check-ste.mjs f | grep -v ok",
        ],
        [
            "set -o pipefail; pytest tests | tail -5",
            "set -o pipefail; node scripts/check-ste.mjs f | tail -n 3 && git push",
            "git log | grep fix && echo found",
            "ls | head -3; git status",
            "ls | head -3\ncd src && ls",
            "./verify || tail -n 3 log && ls",
            "cat scripts/check-ste.mjs | head -20",
        ],
    ),
    "recursive-grep": (["grep -r foo ."], ["rg foo"]),
}


def run(argv, stdin):
    return subprocess.run(argv, input=stdin, capture_output=True, text=True, check=True).stdout


class Antigravity(unittest.TestCase):
    def verdict(self, guard, command):
        payload = json.dumps({"toolCall": {"args": {"CommandLine": command}}})
        return json.loads(run(["python3", os.path.join(AGY, f"guard-{guard}.py")], payload))["decision"]

    def test_each_guard(self):
        for guard, (blocked, allowed) in GUARDS.items():
            for command, expected in [(c, "deny") for c in blocked] + [(c, "allow") for c in allowed]:
                with self.subTest(guard=guard, command=command):
                    self.assertEqual(self.verdict(guard, command), expected)


class ClaudeCode(unittest.TestCase):
    def verdict(self, command):
        out = run(["python3", CLAUDE_HOOK], json.dumps({"tool_name": "Bash", "tool_input": {"command": command}}))
        return json.loads(out)["hookSpecificOutput"]["permissionDecision"] if out else "allow"

    def test_each_guard(self):
        for guard, (blocked, allowed) in GUARDS.items():
            for command, expected in [(c, "deny") for c in blocked] + [(c, "allow") for c in allowed]:
                with self.subTest(guard=guard, command=command):
                    self.assertEqual(self.verdict(command), expected)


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
            for command, expected in [(c, "deny") for c in blocked] + [(c, "allow") for c in allowed]:
                with self.subTest(guard=guard, command=command):
                    self.assertEqual(self.verdict(command), expected)


if __name__ == "__main__":
    unittest.main()
