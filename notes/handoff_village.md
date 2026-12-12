# Puzzle #12 | The fishing village (R1, the decoy)

## Latest direction, 2026-12-12

Read [Naresh](../design/NARESH.md) and [sandbox freedom](PRINCIPLES.md) first.
Gate 1 revision. The user likes the full crane, ground guide, kingfisher, ordered
commands and the other recommendations. Replace the boat on the road. A large van
was suggested. Players must figure out a real third job and time it alongside
the lift. Generator setup alone finishes too soon. Keep shared and private moments.
The exact obstruction, third job and revised rescue are open. No Gate 2 yet.

Proposal to discuss only. A refrigerated fish truck has a collapsed rear axle.
Lift the rear while the guide steadies it and Naresh draws a wheeled platform
under it with a winch. Let any workable route through count. Keep the fuel earned
in #11. A separate harbour basket could serve a preventable rescue.

Inspection at c310cf0 is complete. See appdata/videos/village12-look.mp4 (village
from 0:13), appdata/v12inspection.log and appdata/live_run_v12r.log. All 26 checks
passed including saves. A post-storm test drive cut 70 L to 1.3 L in 48 m near the
village. This was not a continuous #11 replay. Bringing the drum remains untested.

## Earlier inspection brief, 2026-12-12

The user asked for a fresh thread to prepare the next puzzle. Start at Gate 1.
No #12 proposal or build has been approved. Main includes #11 at 953c069, pushed
with the earlier online co-op merge preserved. Use the main copy on D: for inspection.
Leave the separate boat copy and its local evidence intact.

## Where to look

- Start with AGENTS.md, CLAUDE.md, notes/MASTER_PROMPT.md and notes/TODO.md
  (Right now). Check notes/LESSONS.md, notes/PRINCIPLES.md, notes/TESTING_METHOD.md
  and relevant mistakes in notes/ROUGH_NOTES.md before testing.
- Read design/RETURN.md decision 5, design/BEAT_CHART.md, design/PUZZLES.md R1,
  design/NARESH.md and design/PUZZLE_CHANGES.md for previous mechanics.
- Launch D:/mine/Agentics/T3_Code_Works/FindingNaresh/main/Play.bat.
  F1 > Puzzles > The fishing village (the decoy), directly after The upturned boat.
  Inspect FindingNaresh/scripts/world/FishingVillage.gd, the village jump in
  FindingNaresh/scripts/dev/DevMenu.gd and the existing decoy, decoy_save and
  decoy_save_verify checks in FindingNaresh/scripts/dev/PlayTest.gd.
- Existing design: Naresh draws two creatures onto the jetty. One player looks
  for the key in the boat on the shed roof. The other watches and calls him back.
  The shed holds fuel. Naresh later uses the empty can. Verify what actually works.
- Check continuous arrival as well as the jump. #11 now requires pouring fuel before
  the storm. Does the low-fuel reason for stopping here still hold? Check how the
  new drum interacts with the full and empty cans. Keep #11 closed unless blocked.

## First handover to the user

Show a brief player-height look at the current village and what works. Follow the
project's three gates and model roles. Compare repeats against #1-11, especially
another fuel stop, the earlier lure, and Naresh's wrong-side gag. Hold for the
user after Gate 1 and after the role view. No build or new worktree yet.
Keep runs watched, muted, behind windows, with project data on D:. The user's
recording waiver applied only to the final #11 drum fix. No full-game run.

## #11 evidence

See notes/boat/job4_result.md and notes/boat/drum_release_result.md. Both release
checks caught the planted bug, 17 focused checks passed, and the five-step input
check passed. A later repeat hit the van area and stopped short, logged in
notes/POLISH.md. The two earlier complete walks passed. No retuning requested.
