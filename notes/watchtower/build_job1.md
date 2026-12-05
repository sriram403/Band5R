# Build job 1 of 4: puzzle #7, the coast watchtower: L0 (the jump), L1 (the place), L2 (the keeper's round)

You are a fresh Claude builder. You build exactly what the spec says for these layers; you add no ideas of your own.
Anything you had to change or could not do goes in your report.

## Read-only / do-not-touch
- Work ONLY in `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev` (branch `g16`). Never edit anything in `...\main`.
- Leave the three modified files under `dev\notes\tscale\` alone (an earlier thread's outputs).
- No push, no merge. Commit after every sub-step, `git add` each file by name, read `git diff --cached --stat` first,
  message ends with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Read first, in order
1. Load the skills by name: game-dev, testing-and-verification, first-principles-solving, project-memory.
2. `dev\CLAUDE.md` (the user's rules; obey them, especially: watch every run, debug with pictures, the check list
   grows, built for humans, lived in, nothing on C:).
3. `dev\notes\watchtower\spec.md`: the whole file, **and its last section "REVIEW AMENDMENTS" which overrides the rest**;
   the review it applies: `dev\notes\watchtower\review_gpt.md` (its "Apply:" texts are binding). Scope = the LEAN version.
4. The agreed design: `dev\design\PUZZLE_CHANGES.md` section "## 7." to the end.
5. `dev\notes\TESTING_METHOD.md` v7 + v8; the last 30 entries of "Assumed -> reality -> fix" in `dev\notes\ROUGH_NOTES.md`.

## The job
Build layers **L0, L1, L2** of the spec (with the amendments: 1-15 where they touch these layers, e.g. #3 five or six
hides, #4 each hide proved with a facing keeper, #5 the safe window measured as ALL ramp samples unseen, #15 both
arrivals on the tower side). For each layer: build -> its checks -> its planted bugs (in `core/Plant.gd`, each check seen
FAILING on its plant and PASSING on the clean game) -> pictures from where a player stands, LOOKED AT by you -> a
`notes/CHANGE_LEDGER.md` entry -> commit. Fill the spec's "Measured" table for every number you measure (loop time,
climb time, safe window, the lay-by spot, sea visible before / after the dunes, ...).
The environment artist places things by own judgement (no look pictures for the user now), but lived in, realistic,
nothing floating or sunk, no rows.

## How to run (in `dev`)
- Scenarios: `tools/run_test.sh <name,name>` (dev has its own `appdata/`). Live looks: `tools/run_test.sh live` +
  `python tools/live.py ...`. A second game: `LANE=b`. Compile first; never edit files a running test loads.
- **Watch every run every few seconds** (its log / progress); off plan -> stop it, take a picture of that moment, look.
- 2-3 failed fixes on one issue -> a bench (gym / bare scene), causes from the most obvious down. A loop with no gain
  -> stop and report instead of going round.
- Write every "assumed -> reality" slip into `dev\notes\ROUGH_NOTES.md` at once. Edit files with the Edit / Write tools,
  never Python through a shell heredoc or `sed -i`.

## Budget
About 5.5 builder hours and about 40 game minutes of test runs for this job. At 80 % of either, stop at the next
clean commit and report where you are.

## Report (last message, short, plain)
Per layer: done / not done, the checks and plants with PROVED / NOT PROVED, the measured numbers, the pictures' paths
you looked at and what you saw, what you had to change from the spec and why, the commits, game minutes and builder
time used, and anything job 2 must know.
