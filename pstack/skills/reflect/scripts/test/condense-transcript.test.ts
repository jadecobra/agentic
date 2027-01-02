import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { test } from "node:test";

const script = path.join(import.meta.dirname, "../condense-transcript.mjs");
const scratch = () => fs.mkdtempSync(path.join(os.tmpdir(), "condense-"));
const base = { sessionId: "s", timestamp: "2027-01-01T00:00:00Z" };
const human = { kind: "human" };

const user = (content: unknown, extra = {}) => ({ ...base, type: "user", message: { content }, ...extra });
const call = (id: string, name: string, input: object) => ({
  ...base,
  type: "assistant",
  message: { content: [{ type: "tool_use", id, name, input }] },
});
const result = (id: string, content: string, is_error = false) =>
  user([{ type: "tool_result", tool_use_id: id, content, is_error }]);

function run(transcripts: Record<string, object[] | string>, out = path.join(scratch(), "out")) {
  const dir = scratch();
  const files = Object.entries(transcripts).map(([name, records]) => {
    const file = path.join(dir, `${name}.jsonl`);
    fs.writeFileSync(file, typeof records === "string" ? records : records.map((r) => JSON.stringify(r)).join("\n"));
    return file;
  });
  const r = spawnSync(process.execPath, [script, out, ...files], { encoding: "utf8" });
  const read = (p: string) => fs.readFileSync(path.join(out, p), "utf8");
  const parts = (name: string) =>
    fs
      .readdirSync(path.join(out, name))
      .filter((f) => f.startsWith("part-"))
      .sort()
      .map((f) => read(path.join(name, f)));
  return { ...r, out, read, parts };
}

test("a typed message longer than a part is kept in full, in parts one read can hold", () => {
  const typed = Array.from({ length: 20_000 }, (_, i) => `word${i}`).join(" ");
  const r = run({ a: [user("first", { origin: human }), user(typed, { origin: human })] });
  assert.equal(r.stderr, "");
  const parts = r.parts("a");
  assert.ok(parts.length > 1);
  for (const p of parts) assert.ok(p.length <= 50_000);
  assert.ok(parts.join("").includes(typed));
});

test("a message sent while the agent works and an answer to a question are user messages", () => {
  const r = run({
    a: [
      user("start", { origin: human }),
      { ...base, type: "attachment", attachment: { type: "queued_command", prompt: "no, use the other file", origin: human } },
      call("q", "AskUserQuestion", { questions: [] }),
      result("q", "The user answered: the second one"),
    ],
  });
  const text = r.parts("a").join("");
  assert.match(text, /## User .*\n\nno, use the other file/);
  assert.match(text, /## User .*\n\nThe user answered: the second one/);
  assert.match(r.read("summary.md"), /\| a \| 1 \| 3 \| 0 \|/);
});

test("words typed after a harness reminder are kept and harness messages are not counted as the user's", () => {
  const r = run({
    a: [
      user("<system-reminder>\nharness\n</system-reminder>\nplease stop"),
      user("<ci-monitor-event>a check failed</ci-monitor-event>"),
      user("<task-notification>done</task-notification>", { origin: { kind: "task-notification" } }),
      user("skill text", { isMeta: true }),
      user("long summary", { isCompactSummary: true }),
    ],
  });
  assert.match(r.parts("a").join(""), /## User .*\n\nplease stop/);
  assert.match(r.read("summary.md"), /\| a \| 1 \| 1 \| 0 \|/);
});

test("each failed call is listed with its command, and successful output is left out", () => {
  const command = `run ${"x".repeat(400)}`;
  const r = run({
    a: [
      call("1", "Bash", { command, description: "Do it" }),
      result("1", "PreToolUse:Bash hook error: no recursive grep", true),
      call("2", "Bash", { command: "ls" }),
      result("2", "secret listing"),
    ],
  });
  const errors = r.read("a/errors.md");
  assert.match(errors, /^# 1 errors/);
  assert.ok(errors.includes(command.slice(0, 300)));
  assert.ok(!errors.includes(command));
  assert.match(errors, /no recursive grep/);
  assert.doesNotMatch(r.parts("a").join(""), /secret listing/);
});

test("the summary has one row per transcript with its errors by kind and the skill files it opened", () => {
  const r = run({
    a: [
      call("1", "Bash", { command: "x" }),
      result("1", "PreToolUse:Bash hook error: blocked. `x` reads a file", true),
      call("2", "Bash", { command: "y" }),
      result("2", "PreToolUse:Bash hook error: blocked. `y` reads a file", true),
    ],
    b: [call("1", "Read", { file_path: "/p/skills/how/SKILL.md" }), result("1", "text")],
  });
  const rows = r.read("summary.md").trim().split("\n").slice(2);
  assert.equal(rows.length, 2);
  assert.match(rows[0], /\| 2 \| 2× PreToolUse:Bash hook error: blocked \|/);
  assert.match(rows[1], /\| 0 \| +\| how\/SKILL\.md \|/);
});

test("another format, and a folder that holds files, are refused with a message", () => {
  for (const other of ["plain text\n", '{"role":"user","content":"hi"}\n']) {
    const r = run({ a: other });
    assert.equal(r.status, 1);
    assert.match(r.stderr, /^condense-transcript: .*(supported)/);
  }
  const full = scratch();
  fs.writeFileSync(path.join(full, ".gitignore"), "dist\n");
  const r = run({ a: [user("hi", { origin: human })] }, full);
  assert.equal(r.status, 1);
  assert.match(r.stderr, /not empty/);
  assert.equal(fs.readFileSync(path.join(full, ".gitignore"), "utf8"), "dist\n");
});
