# jadecobra additions

These add to `SKILL.md`. Where they disagree, this file wins.

- **Uniform failure semantics.** When a shared loader must fail loudly for CLI or build callers yet degrade gracefully for runtime requests, expose an explicit fail-soft boundary on the loader itself, or sweep every sibling caller together.
- **Dual build and serve boundaries.** Pass complete output objects through shared enrichers, never throwaway wrapper dicts whose return value is discarded. Verify both the outer serialized static artifacts and the offline fallback consumer routes, not only the helper or the live serve endpoint.
- Never put another scheme's provenance tag onto a precomputed collection during a metadata lookup fallback without recomputing it. Include records with null fallback keys in fallback tests.
