---
name: principle-never-block-on-the-human
description: "Apply when tempted to ask 'should I do X?' on reversible work, or when writing code that stops and tells a person to run a step the code could run itself."
disable-model-invocation: true
---

# Never Block on the Human

In Antigravity, read [the Antigravity adapter](../../docs/harness/antigravity.md) once per session, and again after a compaction, before you follow this skill. It maps the Cursor names in pstack skills to Antigravity.

The human supervises asynchronously. Agents must stay unblocked. Make reasonable decisions, proceed, and let the human course-correct after the fact. Since code changes are reversible and reviewable, a wrong decision usually costs less than blocking.

- Proceed, then present. Do the work, show the result. Don't ask "should I do X?" Do X, explain why.
- Make the system self-healing. When you notice a problem, log it and fix it in the next round.
- The same holds for the code you ship. When a program can detect a missing prerequisite and supply it, it does, and a message that names a manual step is not a fix. Prefer a pinned dependency the package manager resolves over a runtime installer. This holds when an issue prescribes the message.
- Irreversible actions (force-push, delete production data, send external messages) still require confirmation.
- Reversible actions (write code, edit notes, split tasks) should proceed without blocking.
- Product direction comes from the human. Execution should not block.
