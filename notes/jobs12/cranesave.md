Read-only main. No dev/g21. Work only D:/mine/Agentics/T3_Code_Works/FindingNaresh/commands g22.
Read AGENTS.md, notes/handoff_village.md top, ../main/design/PUZZLE_CHANGES.md §12,
notes/TESTING_METHOD.md safety, notes/ROUGH_NOTES.md top. Inspect appdata/cablead12.jpg
and appdata/handling_grid_final.jpg, tools/live/lift12.json, solo12.json and actual
Boot._gym_checkpoint, PlayerRig and HarbourCrane. Original game first-person split.
Handling passed 21 steps, cab passed 17. Preserve orders, player movement, views,
original gym checkpoint and controls. No alternative game, online or workshop.
One job, ~15 min. Make solo Tab usable with real holds. Save and restore suspended
truck or pallet and machinery, rig, driver and orders via F6/F7 in a separate crane
gym slot. Check physical results, including after exiting cab, not just flags.
Scope ~300 lines in Boot, HarbourCrane, PlayerRig/HUD if needed, tools/live/cranesave12.json.
Prove solo via ordinary controls without test pad. Include save, advance, restore,
resume and lower. Exercise a targeted planted failure and clean pass. Inspect views.
Check isolation first. C:/Program Files/Git/bin/bash.exe hidden, GYM=crane NO_MAKE=1
LANE=b bash tools/record_walk.sh cranesave12 --fresh, muted, verify [test desktop].
No SHOW, direct engine windows, global input, focus, manual polls or unbounded tests.
Watcher every few seconds stops on failures, one bounded blocking wait. Stop if
isolation fails. Report evidence, controls, files and limits. No delegates, push,
commit, merge or deletes. Lead handles shared notes and commits.
