# Hand-over: puzzle #7, the coast watchtower (2026-12-01, ~2:15 PM)

**The user picked A (2026-12-01): the coast watchtower is the next part of the game, in its own thread.**
(B was the fishing village: fuel in a locked net shed, Naresh as a decoy. Kept for later.)

## What is true now
- `main` is clean and pushed (the keyboard fix `13bcc44` + notes). `../dev` is on branch `focusfix` (merged): start a
  new branch there from `main` (e.g. `g16`).
- Puzzle tuning so far: #1 water works, #2 windmill, #3 barn maze, #4 lookout boards, #5 CUT (seesaw), #6 the ghat
  (done, video OK'd). #7 = the coast watchtower.
- The watchtower already exists as a first build (Milestone D11): `FindingNaresh/scripts/world/CoastWatch.gd`
  (138 lines): a creature paces an oval round the tower's base (`PATROL_R` 13 m), wakes when someone on foot is within
  `WAKE` 130 m (or the van parked, engine off); cover, crouch, peek, cardboard boxes by the road; up the ramp; from the
  deck, stamp the beach (Bessi) on the paper map; the nav follows the stamp.
- Design sources: `design/BEAT_CHART.md` (21:00, "Coast watchtower": first sight of the sea and Bessi beach; teach
  hiding on foot, lean to peek, the cardboard box; stamp the beach on the map), `design/WAY_OUT.md`,
  `design/PUZZLE_CHANGES.md` (its per-puzzle pages; note at l.1674: the ghat's "sneaking on foot" idea brushes against
  #7, keep them different), `design/CREATURES.md`, `design/PUZZLES.md` (catalogue + rules).

## The job
1. Load the skills, read `CLAUDE.md`, this file, `notes/TODO.md` "Right now", the mistake log's last entries.
2. Have a look at what's built: jump there (F1 -> Puzzles -> 7, or the dev menu jump) in a short watched run, and take
   pictures from where a player stands (`testing-and-verification` §4). Note what works and what doesn't.
3. Write the proposal for the user, the way they want it (`CLAUDE.md` rules; `game-dev` §1.2): the door problem
   sweep (roles -> questions with your pick each), **the hardest, craziest version first (the 10 / 10)**, plain words,
   no technical detail, both players on foot each with a job, no repeat of an earlier puzzle (say so if one creeps in:
   the ghat already did "hide the van and peek"), at least three fun mechanics, mistakes with real consequences,
   your own ideas as S1, S2... Put it as a new section in `design/PUZZLE_CHANGES.md` and send it to the user with
   the questions in ONE marked block (A / B, your pick each).
4. The two-model rule (CLAUDE.md): a design before a build gets two blind specs (Claude + GPT Astra 6.2 high,
   Standard tier), cross-audits, the main thread referees. Usage is scarce: keep it lean, say the cost first.
5. Build only after the user's answers. Then a recorded walk (`tools/record_walk.sh`), watched, sent with times.

## Rules that bite here
- Every update opens with the time left on the current task; no emoji; no technical detail to the user; questions in
  one marked block at the top or bottom.
- Watch every run. Nothing on C:. `git add` each file by name. TODO "Right now" after each sub-step.
- Test games now start behind a keyboard guard (`tools/run_game.sh` -> `tools/focus_guard.ps1`, ledger 2026-12-01).
  Not yet tried on a walk or a recording: the first one here is its check. A recording that looks odd -> suspect it
  first and tell the user.
- If work loops (2-3 rounds, no clear gain), stop and offer `brainstorm-together` (A / B).
