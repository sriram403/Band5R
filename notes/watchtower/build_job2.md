# Build job 2 of 4: puzzle #7, the coast watchtower: proofs of L1-L2, then L3 (mist, beams), L4 (boxes + pile),
# L5 (map drop), L7 (box your partner)

You are a fresh Claude builder. You build exactly what the spec says for these layers; you add no ideas of your own.
Anything you had to change or could not do goes in your report.

## Read-only / do-not-touch
- Work ONLY in `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev` (branch `g16`). Never edit anything in `...\main`.
- Leave `dev\notes\tscale\*` and `dev\meter_held_build10.log` alone (not yours).
- No push, no merge. Commit after every sub-step, `git add` each file by name, read `git diff --cached --stat` first,
  message ends with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Read first, in order
1. Load the skills by name: game-dev, testing-and-verification, first-principles-solving, project-memory.
2. `dev\CLAUDE.md` (the user's rules; obey them: watch every run, debug with pictures, the check list grows, built for
   humans, lived in, nothing on C:).
3. `dev\notes\watchtower\spec.md`, the whole file, **and its last section "REVIEW AMENDMENTS" which overrides the rest**
   (scope = the LEAN version); the review it applies: `dev\notes\watchtower\review_gpt.md` ("Apply:" texts binding).
4. Job 1's report: `dev\notes\watchtower\job1_report.md`, and job 1's entries at the end of `dev\notes\CHANGE_LEDGER.md`
   and of the "Assumed -> reality -> fix" section in `dev\notes\ROUGH_NOTES.md`. The spec's "Measured" table.
5. `dev\design\PUZZLE_CHANGES.md` section "## 7." to the end; `dev\notes\TESTING_METHOD.md` v7 + v8.

## The job, in order
0. **Finish job 1's proofs first:** `LANE=b python tools/method/prove_cw.py cw_place cw_round` (re-prove all L1 plants
   after job 1's late fixes; run the 11 L2 plants for the first time). Calibrate `round_reversed` so it really fails
   (the window is 67 s against 11.6 s needed) and the sweep-picture wait job 1 added (it never ran). A plant that won't
   fail = a check that can't fail: fix the check, not the plant. Look at the corner-sweep pictures (the keeper must be in them).
1. **L3** mist + eye beams, **L4** boxes + the pile (box identities tracked, review #12), **L5** the map falls at the pile
   when its carrier is taken (no carry animation, review #13; the one owner value for the tower pickup, review #9),
   **L7** box your partner (both ways, both devices, review #8). For each: build -> its checks -> its plants in
   `core/Plant.gd` (each check seen FAILING on its plant and PASSING clean) -> pictures from where a player stands,
   LOOKED AT by you (beams on / off at the same pose, at 1x) -> a `notes/CHANGE_LEDGER.md` entry -> commit.
- **Decided by the main thread (the user may change it):** the sea that shows straight down Beach Road toward Bessi
  is accepted (job 1's question, A). Don't work on it.
- The look is the polish stage (the user): place by own judgement, realistic, lived in, nothing floating or sunk.

## How to run (in `dev`)
- Scenarios: `tools/run_test.sh <name,name>`; live looks: `tools/run_test.sh live` + `python tools/live.py ...`; a
  second game `LANE=b`. Compile first; never edit files a running test loads.
- **Watch every run every few seconds** (its log / progress); off plan -> stop it, take a picture, look.
- 2-3 failed fixes on one issue -> a bench, causes from the most obvious down. A loop with no gain -> stop and report.
- Every "assumed -> reality" slip into `dev\notes\ROUGH_NOTES.md` at once. Edit files with Edit / Write, never Python
  through a shell heredoc or `sed -i`. Count game minutes from the run logs as you go (job 1 lost its count to
  overwritten reruns: keep a running tally in your report file).

## Budget
About 5 builder hours and about 75 game minutes (about 30 of them for step 0's proofs, in lane b where they can run
beside your other work). At 80 % of either, stop at the next clean commit and report.

## Report
Write it to `dev\notes\watchtower\job2_report.md` (commit it), and give the same as your last message, short and plain:
per layer done / not done, checks and plants PROVED / NOT PROVED, measured numbers, the pictures you looked at and
what you saw, what you changed from the spec and why, commits, game minutes (tallied) and builder time, and what job 3
must know.
