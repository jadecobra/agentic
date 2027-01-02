# jadecobra additions

These add to `SKILL.md`. Where they disagree, this file wins.

- After the check passes, commit the proven files locally in the same turn. Don't wait to be asked. This overrides a harness default of committing only on request. Stage only the files the check proved, and push only when the task or the repo's rules say to.
- Read the actual value, not a cached or derived representation. Computed style is the winner of the cascade, not the stylesheet.
- A gate is unproven until it fails on the real artifact in the reader state that shows the bug. A green run on the current pin, or a fixture that omits the structure the rewrite keys on, does not count.
- When testing an optimization or idempotency guard meant to skip work, verify the second run (the cache hit or bypass path), not only the cold run that populates state.
- When moving package manifests or editing dependency bootstrap, CI workflows or asset-fetching scripts, verify on a clean checkout or an isolated empty cache directory (`XDG_CACHE_HOME` isolated, override env vars unset), without cached dependencies or install-skip flags, across every sibling consumer.
- Run environment-conditional logic in its target environment. A fallback run proves only non-regression. A gate, permission or time limit that also holds on another kind of machine is unproven until it ran there. Size a limit from the slowest machine.
- A command your change prints for others, in a refusal, an error or a help text, is part of the change. Run it as printed, in the real repo with its hooks on.
- When an upstream classification or calculation rule changes, check value-level parity on existing entries in committed or derived snapshots, and refresh affected and newly targeted rows before shipping. Key-presence coverage alone is not enough.
- Don't infer test coverage from top-of-file constants or fixture imports. Read the full test bodies for `skipTest` or network guards, or watch an unskipped run.
- Don't cite green E2E CI on a route as proof of transient loading or error UX without confirming the runner exercises and asserts those intermediate states for every affected consumer.
- Never claim a repo-wide sweep or search is complete from truncated output previews, even split with `head` and `tail`, until the full saved output is read or filtered line counts are verified.
- When your own script stands in for the real caller, copy how the caller starts the program: its input, environment, group size and parallel count. Run one case that is known to pass before you trust a failure.
- After a change to a test runner, compare what each test prints on the old and the new runner, and include a test that must fail. Status 0 does not show that a test ran.
