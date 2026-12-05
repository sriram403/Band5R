# RESUME (2026-12-01, new thread; read this first)
The first job-3 builder was stopped by the user after step 0. You are a FRESH builder carrying on.
- DONE and committed (`5048c78`): step 0a (L4 plants 6/6), 0c (the head above the box: fixed, `box_head_out`
  proved), 0d (the carried box in the keeper's hands, picture check). Do not redo them.
- UNCOMMITTED work of the stopped builder sits in `dev` (not run, not proved): `core/Plant.gd` (plants `ramp_slow`,
  `creak_off`, `creak_single`, `creak_silent`, `gulls_*`, `shell_lure`, `shell_dull`), `creatures/Creature.gd`
  (EVENT_STEP / EVENT_CAP for creak / gulls / shell), `items/Carryable.gd` (`_shell_hit`), `player/PlayerRig.gd`
  (`ramp_slow`), `world/CoastWatch.gd` (+241 lines), `dev/PlayTest.gd` (+448 lines), `tools/method/prove_cw.py`
  (rows for 0b + L6). Read `git diff` first: keep what is sound and matches the spec, drop the rest, say which in
  your report. `notes/tscale/*` in the diff are NOT yours: never stage them.
- `job3_report.md` has the first builder's start: continue that file (keep its tally, add yours).
- Carry on from **0b** (ramp window), then L6, L8, L9, L10, the edge cases, as below.
- Budget for you: about 4.5 builder hours and about 80 game minutes (the stopped run used little). Stop at 80 %.

# Build job 3 of 4: puzzle #7, the coast watchtower: job 2's open items, then L6 (creak, gulls, shell),
# L8 (leaving before the pin), L9 (the pin), L10 (sound, note, texts), the edge cases (spec section 3)

You are a fresh Claude builder. You build exactly what the spec says for these layers; you add no ideas of your own.
Anything you had to change or could not do goes in your report.

## Read-only / do-not-touch
- Work ONLY in `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev` (branch `g16`). Never edit anything in `...\main`.
- Leave `dev\notes\tscale\*` and `dev\meter_held_build*.log` alone (not yours).
- No push, no merge. Commit after every sub-step, `git add` each file by name, read `git diff --cached --stat` first,
  message ends with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- Do NOT start the walks or the recording (job 4). Do NOT change where the map falls (it falls at the pile; the user
  decides later, polish stage).

## Read first, in order
1. Load the skills by name: game-dev, testing-and-verification, first-principles-solving, project-memory.
2. `dev\CLAUDE.md` (the user's rules; obey them: watch every run, debug with pictures, the check list grows, built for
   humans, lived in, nothing floating, nothing on C:).
3. `dev\notes\watchtower\spec.md`, the whole file, **and its last section "REVIEW AMENDMENTS" which overrides the rest**
   (scope = the LEAN version); the review it applies: `dev\notes\watchtower\review_gpt.md` ("Apply:" texts binding).
4. Job 1's and job 2's reports: `dev\notes\watchtower\job1_report.md`, `dev\notes\watchtower\job2_report.md` (its
   "What job 3 must know" is binding), their entries at the end of `dev\notes\CHANGE_LEDGER.md` and of the
   "Assumed -> reality -> fix" section in `dev\notes\ROUGH_NOTES.md`.
5. `dev\design\PUZZLE_CHANGES.md` section "## 7." to the end; `dev\notes\TESTING_METHOD.md` v7 + v8.

## The job, in order
0. **Job 2's open items first:**
   a. Prove the 6 L4 plants (job 2 report "What job 3 must know" 1, lane b, ~5 game min).
   b. `cw_ramp_window`: try ONE realistic climb-side plant (e.g. a slowed ramp climb). Fails on it -> proved. Won't ->
      stop, write it as "uncertified, needs the user's OK" in the report. No more than ~5 game min on this.
   c. **Bug seen by the main thread in `_shots/test_cw_partner_boxed.png`: the boxed player's head pokes out of the
      top of the box** (the partner's view shows a whole head above the box). Find the cause from pictures (box too
      short? crouch not applied / still easing in? the box placed at standing height?), fix it, add a check that
      fails on it (a plant in `core/Plant.gd`, seen FAILING planted and PASSING clean), pictures from the partner's
      eyes at 0.1 s, 0.5 s and 2 s after boxing: no head, no hair, nothing above the box.
   d. **Seen by the main thread in `_shots/test_cw_box_lift.png`: the box the keeper carries hangs in the air in
      front of it, its arms down at its sides: it reads as floating.** Make the keeper visibly hold it (arms up to
      the box's sides, or the box against its chest in its hands), simple block-out, no animation system. Picture
      from a hide while it carries: hands on the box. A picture check is enough here (say so in the ledger).
1. **L6** the creak, the gulls, the shell; **L8** leaving before the pin brings the keeper to the van; **L9** the pin
   near the lighthouse; **L10** sound, Naresh's note, the texts (all old texts replaced, Naresh's voice); then the
   **edge cases** of spec section 3. For each: build -> its checks -> its plants in `core/Plant.gd` (each check seen
   FAILING on its plant and PASSING clean) -> pictures from where a player stands, LOOKED AT by you -> a
   `notes/CHANGE_LEDGER.md` entry -> commit.
- The look is the polish stage (the user): place by own judgement, realistic, lived in, nothing floating or sunk.

## How to run (in `dev`)
- Scenarios: `tools/run_test.sh <name,name>`; live looks: `tools/run_test.sh live` + `python tools/live.py ...`; a
  second game `LANE=b`; proofs `LANE=b python tools/method/prove_cw.py <scenario>` (one per call, `CLEAN=<log>` reuse
  only while that scenario's test code is unchanged). Compile first; never edit files a running test loads.
- Pad tests call `boot._on_joy_changed(0, true)` first; `_cw_calm` cancels every take (call the keeper first).
- **Watch every run every few seconds** (its log / progress); off plan -> stop it, take a picture, look.
- 2-3 failed fixes on one issue -> a bench, causes from the most obvious down. A loop with no gain -> stop and report.
- Every "assumed -> reality" slip into `dev\notes\ROUGH_NOTES.md` at once. Edit files with Edit / Write, never Python
  through a shell heredoc or `sed -i`. Keep a running tally of game minutes in your report file as you go.

## Budget
About 5 builder hours and about 90 game minutes (job 2 used 59 game min in 1.1 h: game minutes bind first; run
proofs in lane b beside other work, reuse clean logs). At 80 % of either, stop at the next clean commit and report.

## Report
Write it to `dev\notes\watchtower\job3_report.md` (commit it), and give the same as your last message, short and plain:
per item / layer done / not done, checks and plants PROVED / NOT PROVED, measured numbers, the pictures you looked at
and what you saw, what you changed from the spec and why, commits, game minutes (tallied) and builder time, and what
job 4 (the walk + the recording: ONE clean run, no mistakes in it) must know.
