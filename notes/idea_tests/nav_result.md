# Idea test 1: Godot's own pathfinding at the tower chimney (result)

Builder: a fresh Claude (Opus 5.5), branch `nav1`, worktree `D:\mine\Agentics\T3_Code_Works\FindingNaresh\nav1`.
**Started 2026-12-02 22:34 (PC clock).** Spec: `nav_spec.md` (REVIEW AMENDMENTS A1-A10 rule). Task: `build_nav1.md`.

(work in progress: filled as the cases run)

## Running tally (game = the scenario's own time line; process = launch to exit, wall clock)
| When | What | Game s | Process s | Game min total |
|---|---|---|---|---|
| 22:43 | bake run 1 (parse took the whole map; the map query wasn't ready) | 2.7 | ~40 | 0.05 |
| 22:46 | bake run 2 (patch parse, ready-by-query, known pair PASS) | 2.6 | ~35 | 0.09 |
