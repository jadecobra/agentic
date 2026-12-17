# jadecobra additions

These add to `SKILL.md`. Where they disagree, this file wins.

- When encoding a structural check after an incident, quantify the assertion over the full generating collection (every scheduled workflow, every committed data asset, every catalog link), not only the instances that broke.
- **Decompose apparent semantic drift into deterministic proxies first.** Before treating doc or schema drift as judgment work for human memory, encode verifiable proxies (struct-to-schema field parity, route-to-doc presence, directory-to-index coverage). Put any residual periodic staleness check in repository-hosted scheduled CI.
- **Generate mirrored metadata instead of linting duplicates.** When two artifacts mirror the same metadata (indexes, manifests, catalogs), generate the derived one from the single source and assert zero diff in CI, rather than writing parity linters between hand-edited copies.
- **Audit before allowlisting.** Before encoding a lint allowlist or exception budget over existing call sites, check that each surviving entry needs to exist. Delete unneeded delays, fallbacks or client effects, and file tracked removal issues for larger migrations, instead of ratifying accidental complexity in the allowlist.
- **Anchor path-keyed rules to the config directory.** Resolve path-keyed custom lint allowlists relative to the lint config file's own directory (such as `import.meta.dirname`), not `context.cwd`, and add a test that runs the linter from another working directory such as the repo root.
- **Verify cross-harness adapter parity.** When bridging hooks or rules across agent harnesses, match source selectors as patterns, not exact strings, forward every lifecycle event and payload field, and assert parity against the full source config.
