"""Shared guard checks for shell commands. No harness I/O: each adapter reads its own payload."""

from __future__ import annotations

import re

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


def evaluate_gh_heredoc(command_line: str) -> dict[str, str]:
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


CHECK_CMD_RE = re.compile(
    r"\b(?:pytest|mypy|pyright|ruff|eslint|tsc|vitest|jest|(?:pnpm|npm)\s+test|bun\s+(?:test|run)|make\s+check)\b"
)
CHECK_SCRIPT_RE = re.compile(
    r"(?:\b(?:node|bun|python3?|bash|sh)\s+(?:-\S+\s+)*|(?:^|[;&|]\s*)(?=\S*/))(?:\S*/)?check-[\w.-]+",
    re.MULTILINE,
)
MASKING_PIPE_RE = re.compile(r"\|\s*(?:tail|head|grep)\b")
PIPE_THEN_AND_RE = re.compile(r"(?<!\|)\|&?\s*(?:tail|head|tee)\b(?:[^;&|\n]|\d?>&\d)*&&")
PIPEFAIL_RE = re.compile(r"\bset\s+(?:-[A-Za-z]*o\s+pipefail|-o\s+pipefail)\b")


def evaluate_pipefail(command_line: str) -> dict[str, str]:
    if PIPEFAIL_RE.search(command_line):
        return {"decision": "allow"}
    if PIPE_THEN_AND_RE.search(command_line):
        return {
            "decision": "deny",
            "reason": (
                "A pipe into tail/head/tee returns 0 even when the first command fails, so the "
                "command after && still runs. Start with `set -o pipefail;`, or use `;` when the "
                "next command does not depend on the first."
            ),
        }
    if MASKING_PIPE_RE.search(command_line) and (
        CHECK_CMD_RE.search(command_line) or CHECK_SCRIPT_RE.search(command_line)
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


RECURSIVE_GREP_RE = re.compile(
    r"(?:^|[;&|]\s*)(?!git\s+grep\b)(?:\S*/)?grep\b[^;&|]*?(?:\s--recursive\b|\s-[A-Za-z]*[rR][A-Za-z]*\b)"
)
EXCLUDE_DIR_RE = re.compile(r"--exclude-dir\b")


def evaluate_recursive_grep(command_line: str) -> dict[str, str]:
    if RECURSIVE_GREP_RE.search(command_line) and not EXCLUDE_DIR_RE.search(command_line):
        return {
            "decision": "deny",
            "reason": (
                "Unbounded recursive grep descends into .venv, node_modules, and build caches. "
                "Use rg or git grep, or pass --exclude-dir exclusions."
            ),
        }
    return {"decision": "allow"}


GUARDS = (evaluate_gh_heredoc, evaluate_pipefail, evaluate_recursive_grep)


def evaluate_all(command_line: str) -> dict[str, str]:
    for guard in GUARDS:
        verdict = guard(command_line)
        if verdict["decision"] == "deny":
            return verdict
    return {"decision": "allow"}
