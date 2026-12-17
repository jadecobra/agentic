# jadecobra additions

These add to `SKILL.md`. Where they disagree, this file wins.

- Staggered scheduled workflows that mutate overlapping committed snapshots, or depend on upstream merge timing, are concurrent actors too. Chain downstream rebuilds from upstream changes, or separate write ownership, instead of relying on separate calendar schedules.
