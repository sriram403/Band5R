Read-only main. Do not access dev or g21. Work only in D:/mine/Agentics/T3_Code_Works/FindingNaresh/commands on g22.
Read AGENTS.md, notes/handoff_village.md top, ../main/design/PUZZLE_CHANGES.md §12,
notes/TESTING_METHOD.md safety, notes/ROUGH_NOTES.md top. Inspect appdata/lift_grid.jpg
and tools/live/lift12.json. Original real game baseline appdata/base_crane.jpg.
First lift passed 7 steps. Preserve actual first-person split, player movement,
Naresh and commands, one cab operator and partner rigging the rear, front axle grounded.
Build only handling. Add controllable travel or slewing with braking, wind and swing,
capacity and balance with recoverable mistakes. Let the same hook pick up and
relocate other suitable loads. Show consequences to both players and allow
unplanned positions. Keep the existing simple truck lift working. Leave clear
state for later saves. No workshop, separate launcher, simulation or online work.
Scope ~450 lines in HarbourCrane.gd, optional load helper, player/input/HUD if
needed, and focused tools/live/handling12.json. Keep lift12 checks. No new cab
instruments, wipers, horn or checkpoint in this job. Budget 20 min.
Check isolation here first. Hidden C:/Program Files/Git/bin/bash.exe, GYM=crane
NO_MAKE=1 LANE=b bash tools/record_walk.sh handling12 --fresh. Verify [test desktop],
muted, game-only input, minimized spectator. No SHOW or direct windows. Watcher
every few seconds stops failures, one bounded blocking wait, no manual polling.
Prove mechanics in real views at normal speed and inspect. Stop on isolation failure.
Report controls, evidence, changed files, remaining limitations. No commits, push,
merge, deletes or delegation. Lead handles shared notes and commits.
