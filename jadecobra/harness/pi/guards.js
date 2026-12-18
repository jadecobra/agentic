import { spawnSync } from "node:child_process";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const GUARDS_DIR = join(dirname(fileURLToPath(import.meta.url)), "..", "guards");
const RUNNER = "import sys, guards; v = guards.evaluate_all(sys.stdin.read()); print(v.get('reason', ''))";

export function check(command) {
  const run = spawnSync("python3", ["-c", RUNNER], { input: command, cwd: GUARDS_DIR, encoding: "utf8" });
  if (run.status !== 0) return null;
  return run.stdout.trim() || null;
}

export default function (pi) {
  pi.on("tool_call", (event) => {
    if (event.toolName !== "bash" || typeof event.input?.command !== "string") return;
    const reason = check(event.input.command);
    if (reason) return { block: true, reason };
  });
}
