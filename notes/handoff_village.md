# Puzzle #12 | The fishing village, the fish truck

**Background tests, 2026-12-12.** Use headless tests or tools/run_game.sh on a private Windows desktop. Verify [test desktop] in rendered test logs. Stop if isolation fails. No SHOW, direct Godot windows, global input or focus hand-back. Check each working copy before launching. Rendered --playtest runs start a separate, minimized Finding Naresh spectator by default. Click its taskbar icon or use Alt+Tab to watch. Never activate it for the user. Minimize to stop requesting pictures, or close it without stopping the game. Headless and --nodraw runs have no viewer.


## Live 2026-12-12, started 4.29 pm IST

Separate ../commands on g22 from 1bd834e. No changes to dev. First job in
../commands/notes/jobs12/first.md. Do not expand until visual comparison.
Baseline in main/FindingNaresh/_shots/test_live_{base12,v12,follow12,both12,pad12,together12}.png.
GYM=naresh bash tools/run_test.sh live. No connected pad. V on Naresh
opened Follow me / Wait here, then he followed P1. In a fresh game with
the test pad connected, D-Up opened P2's wheel. P1 strafed and P2 backed
away together. Naresh moved from (-3,35) to (-6.9,38.9) following P2.
Both heard him. InputDevice -> PlayerRig wheel -> Naresh.jobs_for ->
CommandWheel in each PlayerHUD -> Naresh.command -> FOLLOW -> _walk_to.
The old t_naresh moves P2 away. Keep it for regression only.

**Rejected 2026-12-12.** The local g21 overhead demo is separate from the game.
Do not merge it or cite its 38 checks as proof of the feature. The promised rebuild
was never started. Gate 2 stands. Use the existing first-person split screen, player
movement, Naresh and command controls. A small test area can use simple props.
Before splitting work, launch the real game, verify both views and trace one real
command end to end. Include that requirement in every builder and reviewer brief.

## Gate 2 approved, 2026-12-12

- Q4 B confirmed. Make the truck the only practical passage with believable
  geography. Keep the ways of clearing it open. No invisible barriers or action checks.
- Current work covers local split-screen only, including testing. Preserve existing
  online work. Online support and checks for #12 wait for polish.
- All other Gate 2 picks accepted. See design/PUZZLE_CHANGES.md section 12.
  Game-dev v12 and game-polish v1 installed. Use the latter at polish.
- First build is the command playground. Players try a real mechanism,
  queue their own solution, launch it alongside both human jobs, correct a blocked
  step and resume. Verify both views and the cost of doing the work manually.

## Gate 1 approved 2026-12-12

Read [Naresh](../design/NARESH.md), [sandbox freedom](PRINCIPLES.md) and the
[approved direction](../design/PUZZLE_CHANGES.md#12-the-fishing-village).
The user took all recommendations including the refrigerated truck, parallel
winch job and optional rescue basket. Replace the earlier decoy for this stop.
The inspection below describes the old game. Preserve existing local edits.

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
