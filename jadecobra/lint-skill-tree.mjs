// Lint pstack/ and the built harness/ before sync pushes. Prints one line per failure, each naming the file. Exits 1 on any failure.
// usage: node jadecobra/lint-skill-tree.mjs   (from anywhere inside the repo)
import fs from "node:fs";
import path from "node:path";
import { execFileSync } from "node:child_process";

const root = execFileSync("git", ["rev-parse", "--show-toplevel"], { encoding: "utf8" }).trim();
const rel = (...p) => path.join(...p);
const abs = (p) => path.join(root, p);
const exists = (p) => fs.existsSync(abs(p));
const read = (p) => fs.readFileSync(abs(p), "utf8");
const dirs = (p) => (exists(p) ? fs.readdirSync(abs(p), { withFileTypes: true }).filter((d) => d.isDirectory()).map((d) => d.name) : []);
const files = (p) => (exists(p) ? fs.readdirSync(abs(p), { withFileTypes: true }).filter((d) => d.isFile()).map((d) => d.name) : []);

// Allowlist of files excluded from a check, one per upstream failure: { "<path>": <issue number> }.
const ALLOW = {};

const failures = [];
const fail = (file, msg) => {
  if (file in ALLOW) return;
  failures.push(`${file}: ${msg}`);
};

// Top-level frontmatter keys and their values. Continuation lines (indented) fold into the previous key.
function frontmatter(text) {
  const m = text.match(/^---\r?\n([\s\S]*?)\r?\n---(\r?\n|$)/);
  if (!m) return null;
  const fm = { raw: m[1], bytes: Buffer.byteLength(m[0]), keys: {} };
  let key = null;
  for (const line of m[1].split(/\r?\n/)) {
    const k = line.match(/^([A-Za-z_][\w-]*):\s*(.*)$/);
    if (k) {
      key = k[1];
      fm.keys[key] = k[2];
    } else if (key && /^\s+\S/.test(line)) fm.keys[key] += " " + line.trim();
  }
  for (const k of Object.keys(fm.keys)) fm.keys[k] = fm.keys[k].trim().replace(/^(["'])(.*)\1$/, "$2");
  return fm;
}

// Skills
const skillsDir = "pstack/skills";
for (const dir of dirs(skillsDir)) {
  const file = rel(skillsDir, dir, "SKILL.md");
  if (!exists(file)) {
    fail(rel(skillsDir, dir), "no SKILL.md");
    continue;
  }
  const text = read(file);
  const fm = frontmatter(text);
  if (!fm) {
    fail(file, "no frontmatter");
    continue;
  }
  if (fm.bytes > 4096) fail(file, `frontmatter is ${fm.bytes} bytes, over 4096`);
  const { name, description } = fm.keys;
  if (!name) fail(file, "frontmatter has no name");
  else {
    if (name !== dir) fail(file, `name "${name}" differs from folder "${dir}"`);
    if (name.length > 64) fail(file, `name is ${name.length} characters, over 64`);
  }
  if (!description) fail(file, "frontmatter has no description");
  else if (description.length > 1024) fail(file, `description is ${description.length} characters, over 1024`);
  if (exists(rel(skillsDir, dir, "jadecobra.md")) && !text.includes(POINTER())) {
    fail(file, "has a jadecobra.md but no pointer line (run jadecobra/pointer.sh)");
  }
}

function POINTER() {
  const m = read("jadecobra/pointer.sh").match(/^LINE='(.*)'$/m);
  if (!m) throw new Error("jadecobra/pointer.sh: cannot find LINE");
  return m[1];
}

// Agents
const agentsDir = "pstack/agents";
for (const f of files(agentsDir).filter((n) => n.endsWith(".md"))) {
  const file = rel(agentsDir, f);
  const fm = frontmatter(read(file));
  if (!fm) {
    fail(file, "no frontmatter");
    continue;
  }
  const stem = f.slice(0, -3);
  if (fm.keys.name !== stem) fail(file, `name "${fm.keys.name ?? ""}" differs from file stem "${stem}"`);
  if (!fm.keys.description) fail(file, "frontmatter has no description");
  if ("mcpServers" in fm.keys) fail(file, "declares mcpServers");
  if ("hooks" in fm.keys) fail(file, "declares hooks");
  if (fm.keys.permissionMode === "bypassPermissions") fail(file, "sets permissionMode: bypassPermissions");
}

// Principles
const pokeFile = "pstack/skills/poteto-mode/SKILL.md";
const poke = read(pokeFile);
const section = (title) => {
  const m = poke.match(new RegExp(`^## ${title}\\s*\\n([\\s\\S]*?)(?=^## |(?![\\s\\S]))`, "m"));
  if (!m) fail(pokeFile, `no "## ${title}" section`);
  return m ? m[1] : "";
};
const kebab = (t) =>
  t.toLowerCase().replace(/[^a-z0-9\s-]/g, "").trim().replace(/\s+/g, "-");

const indexed = new Set();
for (const line of section("Principles").split("\n")) {
  const m = line.match(/^- \*\*(.+?)\*\*(?:\s*\(\*\*(principle-[\w-]+)\*\*\))?/);
  if (!m) continue;
  indexed.add(m[2] || "principle-" + kebab(m[1].replace(/\.$/, "")));
}
if (indexed.size === 0) fail(pokeFile, "no principles found in the Principles index");
const folders = new Set(dirs(skillsDir).filter((d) => d.startsWith("principle-")));
for (const p of indexed) if (!folders.has(p)) fail(pokeFile, `indexes ${p}, but ${rel(skillsDir, p)} does not exist`);
for (const p of folders) if (!indexed.has(p)) fail(rel(skillsDir, p), `is not in the Principles index of ${pokeFile}`);

// Playbooks: upstream's comma-separated line, plus fork additions named as `playbooks/<name>.md` in jadecobra.md.
const pbDir = "pstack/skills/poteto-mode/playbooks";
const named = new Set();
for (const t of section("Playbooks").split("\n").filter((l) => l.trim() && !/^(Match|Large)/.test(l)).join(" ").split(",")) {
  if (t.trim()) named.add(kebab(t.replace(/\.$/, "")));
}
const forkFile = "pstack/skills/poteto-mode/jadecobra.md";
if (exists(forkFile)) for (const m of read(forkFile).matchAll(/playbooks\/([\w-]+)\.md/g)) named.add(m[1]);
if (named.size === 0) fail(pokeFile, "no playbooks found in the Playbooks section");
const present = new Set(files(pbDir).filter((n) => n.endsWith(".md")).map((n) => n.slice(0, -3)));
for (const n of named) if (!present.has(n)) fail(pokeFile, `names playbook "${n}", but ${rel(pbDir, n + ".md")} does not exist`);
for (const n of present) if (!named.has(n)) fail(rel(pbDir, n + ".md"), `is not named in the Playbooks section of ${pokeFile} or ${forkFile}`);

// Built skills: the line that names the harness adapter
let adapterLines = 0;
for (const host of dirs("harness/pstack")) {
  for (const dir of dirs(rel("harness/pstack", host, "skills"))) {
    const file = rel("harness/pstack", host, "skills", dir, "SKILL.md");
    if (!exists(file)) continue;
    const line = read(file).split("\n").find((l) => /\[the .+ adapter\]\(/.test(l));
    if (!line) continue;
    adapterLines++;
    if (!line.includes("and again after a compaction")) fail(file, "the adapter line does not say to read it again after a compaction");
  }
}

// Shell scripts
const shellFiles = [];
const walk = (d) => {
  for (const e of fs.readdirSync(abs(d), { withFileTypes: true })) {
    const p = rel(d, e.name);
    if (e.isDirectory()) walk(p);
    else if (e.name.endsWith(".sh")) shellFiles.push(p);
  }
};
walk("pstack");
walk("jadecobra");
for (const f of shellFiles) {
  try {
    execFileSync("bash", ["-n", abs(f)], { stdio: "pipe" });
  } catch (e) {
    fail(f, `bash -n failed: ${String(e.stderr).trim()}`);
  }
}

if (failures.length) {
  console.error(failures.map((f) => `lint-skill-tree: ${f}`).join("\n"));
  console.error(`lint-skill-tree: ${failures.length} failure(s)`);
  process.exit(1);
}
console.log(`lint-skill-tree: ok (${dirs(skillsDir).length} skills, ${indexed.size} principles, ${named.size} playbooks, ${adapterLines} adapter lines, ${shellFiles.length} shell scripts)`);
