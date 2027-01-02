# jadecobra additions

These add to `SKILL.md`. Where they disagree, this file wins.

- **Phase A.** Ground first, then commit. Verify external ticket premises, live failure state and affected modules directly against the code, test suites and CI workflows before scoring or classifying.
- **Phase B.** For batch classification or tagging runs, define explicit inclusion and exclusion boundaries for ambiguous labels before applying batch edits. Put per-unit trail logging inside each Phase C step in the todolist, so trail writing never batches up at the end.
- **Phase C.** Log each unit's decision row as it lands.
- **Phase D** is the end-of-run audit of the trail, through **show-me-your-work**. Short, interactive, fully reversible non-code runs at low rigor are exempt from TSV trails and cross-model review, and rely on direct command readback instead. Commit the trail when the work is ambitious enough that a reviewer needs it in the PR.
- **Phase E.** If later turns in the same conversation change trail-tracked state, append superseding rows, refresh the affected artifacts and re-verify before replying.
