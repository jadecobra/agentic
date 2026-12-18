# jadecobra additions

These add to `SKILL.md`. Where they disagree, this file wins.

Under "break the behavior":

- **Realistic fixtures.** Include surrounding production structure in UI and API mocks (sibling columns, layout navigation, character encoding, async timing, appended error suffixes), so unanchored selectors and loose prefix matches fail as they would on the real surface.
- **Negative and fault tests.** Assert both the exact expected failure mechanism and that unaffected paths stay green. Checking only a non-zero exit code or one error substring passes when unrelated paths break at the same time.
- **No cross-step UI sentinel shortcuts.** Don't reuse an earlier step's partial DOM state to skip setup in a downstream end-to-end check. Isolate setup, or verify the full upstream invariant before proceeding.
- **Property-based tests.** Assert branch-independent algebraic or metamorphic invariants (monotonicity, conservation, idempotence, boundary continuity) with explicit tie or edge strategies and magnitude-scaled tolerances, rather than duplicating the target function's conditionals as the expected oracle.
