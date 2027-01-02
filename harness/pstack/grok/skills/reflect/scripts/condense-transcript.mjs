#!/usr/bin/env node
// Condense Claude Code transcripts into parts that one file read can hold.
// usage: condense-transcript.mjs <out-dir> <transcript.jsonl>...
// <out-dir> is a new or empty folder. Writes <out-dir>/summary.md (one row per transcript), and for each transcript <name>/part-NNN.md and <name>/errors.md.
import fs from "node:fs";
import path from "node:path";
import readline from "node:readline";

const PART_CHARS = 50_000;
const COMMAND_CHARS = 300;
const ERROR_CHARS = 1500;
const LINE_CHARS = 200;

class UsageError extends Error {}

const cut = (text, max) => (text.length > max ? `${text.slice(0, max)}… [${text.length - max} more characters]` : text);
const oneLine = (text, max) => cut(text.replace(/\s+/g, " ").trim(), max);
const blocksOf = (content) => (typeof content === "string" ? [{ type: "text", text: content }] : (content ?? []));
const textOf = (content) =>
  blocksOf(content)
    .map((b) => (b.type === "text" ? b.text : `[${b.type}]`))
    .join("\n");

const HARNESS_BLOCK = /<(system-reminder|[\w-]+-event)>[\s\S]*?<\/\1>/g;

// A record with no origin can hold the user's words after text the harness added, so only the harness's blocks go.
function typedText(text, { origin, isMeta, isCompactSummary }) {
  if (origin?.kind === "human") return text;
  if (origin || isMeta || isCompactSummary) return "";
  return text.replace(HARNESS_BLOCK, "").trim();
}

const callText = (input, max) =>
  oneLine(input.command ?? input.file_path ?? input.skill ?? input.pattern ?? input.description ?? JSON.stringify(input), max);

const SKILL_FILE = /skills\/([\w-]+\/[\w./-]+\.md)\b/g;

function skillFiles({ name, input }) {
  if (name === "Skill") return [input.skill];
  if (name !== "Read" && name !== "Bash") return [];
  return [...(input.file_path ?? input.command ?? "").matchAll(SKILL_FILE)].map((m) => m[1]);
}

// Errors group by their first line. A hook's refusal goes on to quote the command, so it groups by its first sentence.
function errorKind(text) {
  const first = text.split("\n").find((l) => l.trim()) ?? "(empty)";
  const kind = /hook error:/.test(first) ? first.split(/`|\. /)[0] : first;
  return oneLine(kind.replace(/\d+/g, "#"), 100);
}

async function condense(file) {
  const entries = [];
  const errors = [];
  const calls = new Map();
  const skills = new Set();
  let typed = 0;
  let recognized = false;
  let lineNumber = 0;

  const user = (text, when) => {
    typed++;
    entries.push(`## User (${when})\n\n${text}`);
  };

  const userRecord = (d) => {
    const blocks = blocksOf(d.message.content);
    const texts = blocks.filter((b) => b.type === "text").map((b) => b.text);
    const words = texts.map((t) => typedText(t, d)).filter(Boolean);
    if (words.length) user(words.join("\n\n"), d.timestamp);
    else if (d.isCompactSummary) entries.push("[compaction: the harness replaced the earlier context with a summary]");
    else if (texts.length) entries.push(`[harness] ${oneLine(texts.join(" "), LINE_CHARS)}`);

    for (const b of blocks.filter((b) => b.type === "tool_result")) {
      const call = calls.get(b.tool_use_id) ?? { name: "unknown tool", input: {} };
      const text = textOf(b.content);
      if (b.is_error) {
        errors.push({ line: lineNumber, call, text });
        entries.push(`  ERROR ${errors.length}: ${oneLine(text, LINE_CHARS)}`);
      } else if (call.name === "AskUserQuestion") user(text, d.timestamp);
    }
  };

  const assistantRecord = (d) => {
    for (const b of blocksOf(d.message.content)) {
      if (b.type === "text") entries.push(`## Agent\n\n${b.text}`);
      if (b.type !== "tool_use") continue;
      calls.set(b.id, b);
      skillFiles(b).forEach((s) => skills.add(s));
      entries.push(`- ${b.name}: ${callText(b.input, LINE_CHARS)}`);
    }
  };

  for await (const line of readline.createInterface({ input: fs.createReadStream(file), crlfDelay: Infinity })) {
    lineNumber++;
    if (!line.trim()) continue;
    let d;
    try {
      d = JSON.parse(line);
    } catch {
      throw new UsageError(`${file}:${lineNumber}: not JSON. Only Claude Code transcripts (.jsonl) are supported.`);
    }
    if ((d.type === "user" || d.type === "assistant") && d.message && d.sessionId) {
      recognized = true;
      if (d.type === "user") userRecord(d);
      else assistantRecord(d);
    } else if (d.type === "attachment" && d.attachment?.type === "queued_command") {
      // A message sent while the agent works is recorded here and in no user record.
      const { prompt, origin } = d.attachment;
      if (origin?.kind === "human") user(textOf(prompt), d.timestamp);
      else entries.push(`[harness] ${oneLine(textOf(prompt), LINE_CHARS)}`);
    }
  }
  if (!recognized) throw new UsageError(`${file}: no Claude Code user or assistant record. Other transcript formats are not supported.`);
  return { entries, errors, skills: [...skills].sort(), typed };
}

// Split between entries. An entry longer than a part continues in the next one, so nothing is dropped.
function split(entries) {
  const parts = [""];
  for (const entry of entries) {
    let rest = `${entry}\n\n`;
    if (parts.at(-1) && parts.at(-1).length + rest.length > PART_CHARS) parts.push("");
    while (rest.length > PART_CHARS) {
      parts[parts.length - 1] = rest.slice(0, PART_CHARS);
      rest = rest.slice(PART_CHARS);
      parts.push("");
    }
    parts[parts.length - 1] += rest;
  }
  return parts;
}

function errorsPage(errors) {
  const items = errors.map(
    ({ line, call, text }, i) => `## ${i + 1}. ${call.name} (line ${line})\n\nCall: ${callText(call.input, COMMAND_CHARS)}\n\n${cut(text, ERROR_CHARS)}\n`,
  );
  return `# ${errors.length} errors\n\n${items.join("\n")}`;
}

function summaryRow({ name, typed, errors, skills, parts }) {
  const kinds = new Map();
  for (const { text } of errors) kinds.set(errorKind(text), (kinds.get(errorKind(text)) ?? 0) + 1);
  const byKind = [...kinds].sort((a, b) => b[1] - a[1]).map(([kind, n]) => `${n}× ${kind}`);
  const cells = [name, parts, typed, errors.length, byKind.join("<br>"), skills.join("<br>")];
  return `| ${cells.map((c) => String(c).replaceAll("|", "\\|")).join(" | ")} |`;
}

async function main([out, ...files]) {
  if (!out || files.length === 0) throw new UsageError("usage: condense-transcript.mjs <out-dir> <transcript.jsonl>...");
  const names = files.map((f) => path.basename(f, ".jsonl"));
  const repeated = names.find((n, i) => names.indexOf(n) !== i);
  if (repeated) throw new UsageError(`two transcripts are named ${repeated}`);
  if (fs.existsSync(out) && fs.readdirSync(out).length) throw new UsageError(`${out} is not empty. Name a new folder.`);

  const rows = [];
  for (const [i, file] of files.entries()) {
    const result = await condense(file);
    const dir = path.join(out, names[i]);
    fs.mkdirSync(dir, { recursive: true });
    const parts = split(result.entries);
    parts.forEach((p, n) => fs.writeFileSync(path.join(dir, `part-${String(n + 1).padStart(3, "0")}.md`), p));
    fs.writeFileSync(path.join(dir, "errors.md"), errorsPage(result.errors));
    rows.push(summaryRow({ ...result, name: names[i], parts: parts.length }));
  }
  // A transcript can hold secrets. Git ignores the output wherever the caller put it.
  fs.writeFileSync(path.join(out, ".gitignore"), "*\n");
  const head = "| Transcript | Parts | User messages | Errors | Errors by kind | Skill files opened |\n| --- | --- | --- | --- | --- | --- |";
  fs.writeFileSync(path.join(out, "summary.md"), `${head}\n${rows.join("\n")}\n`);
  console.log(path.join(out, "summary.md"));
}

try {
  await main(process.argv.slice(2));
} catch (e) {
  if (!(e instanceof UsageError) && e.code !== "ENOENT") throw e;
  console.error(`condense-transcript: ${e.message}`);
  process.exitCode = 1;
}
