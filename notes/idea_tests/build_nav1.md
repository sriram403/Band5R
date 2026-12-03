# Task: BUILD idea test 1, Godot's own pathfinding at the real tower chimney (builder, a fresh Claude child)

Written by the main thread (referee), 2026-12-02 ~11:00 PM. You are a fresh Claude Opus 5.5 (high). One job: this file.

## 0. Read-only / do-not-touch (read this first)
- **Work ONLY in** `D:\mine\Agentics\T3_Code_Works\FindingNaresh\nav1` (git worktree, branch `nav1`, made from `g16`
  at `40e904d`). It has its own `appdata\`, a copy of `tools\godot\` (both not in git) and a copied import cache.
- **Do NOT edit anything in** `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev` (another thread's uncommitted files
  sit there: leave them) or `...\FindingNaresh\main`, `...\engine_trial`, `...\diag_h1`, `...\speed_replay`, `...\extras`.
  Reading `dev\notes\watchtower\*` and `dev\appdata\videos\tower.parts\*` (job 4's evidence) is fine.
- No merge, no push, no branch other than `nav1`. Commit on `nav1` as you go (`git add` each file BY NAME, read
  `git diff --cached --stat` first; messages end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`).
- Python heredocs and `sed -i` are blocked by a guard: use the Edit / Write tools (or a `.py` file written with Write).
- Start no other agent. No GPT. No game outside `nav1`.
- Skills to load FIRST, by name (the Skill tool): game-dev, testing-and-verification, first-principles-solving,
  project-memory. Then read, in order:
  1. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\nav1\CLAUDE.md` (the project's rules).
  2. **The spec:** `D:\mine\Agentics\T3_Code_Works\FindingNaresh\nav1\notes\idea_tests\nav_spec.md`. **Its last
     section "REVIEW AMENDMENTS" (A1-A10) OVERRIDES everything above it.** The review behind it:
     `...\nav1\notes\idea_tests\nav_review_gpt.md`.
  3. The mistake log at the end of `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\ROUGH_NOTES.md`
     ("Assumed -> reality -> fix"), last ~25 entries.
  4. Job 4's evidence for S2 / S4: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\watchtower\job4_report.md`,
     `...\dev\notes\watchtower\j4_rec10_game.log` (take 2, likely), `...\dev\appdata\videos\tower.parts\part1.client.log`
     and `part1.json`, the picture `...\dev\notes\watchtower\shots_job4\take2_step12_keeper_stuck_chimney.png`.

## 1. The job (the lean set, A1)
Build the bench and run **S1, S2, S3, S4, S8** exactly as the spec's REVIEW AMENDMENTS say:
1. `scripts/dev/NavBench.gd` (test code) + `t_nav_*` entries in `PlayTest.gd` (their own list, not in smoke).
   The local patch bake (A4): one clearance profile, a top-view picture checked against the chimney + barrel, a known
   connected pair queried. Log parse / bake ms.
2. The bot (A5): real P1 look + crouch + W inputs, one path per fixed goal, one retry on a stall, stall evidence.
3. The keeper's opt-in nav branch in `Creature.gd` (A6), null = today's code byte for byte; checked with the switch OFF.
4. The cases (A7), baselines only on S2 + S4 (A3). S3's ten pairs frozen in a committed file BEFORE any S3 run.
5. The edit-to-first-input wall time at the chimney, three launches (A8).
6. The result page `D:\mine\Agentics\T3_Code_Works\FindingNaresh\nav1\notes\idea_tests\nav_result.md` + pictures in
   `...\nav1\notes\idea_tests\shots_nav\`; one ledger entry in `nav1\notes\CHANGE_LEDGER.md` for the Creature change.
Cut cases (S2b, S5, S6, S7, S7b, S3c, S2c): one line each in the result page, "UNTESTED", with A1's reason.

## 2. The clock, budget, cap
- Note your start time (PC clock) in the result page's header.
- **Budget ~2.8 builder h, 10-17 game min. CHECKPOINT at 90 builder min** (A2): write the checkpoint section into
  `nav_result.md` and commit it (mesh picture, the S2 straight + routed attempts, retry time, what's missing; S4
  PENDING if not run).
- **Hard cap: 3.5 builder h or 25 game min, whichever first.** At the cap: stop, mark the cases not reached
  INCOMPLETE with where they got, commit, report. Keep a running game-minute tally in the result page.
- Every run at **1x**, lane a (`nav1` has its own appdata, so nothing else is disturbed). Windows behind the user's.

## 3. How to run (the project's rules that bite here)
- **Never fire and forget:** watch every run every few seconds (the run log, the bot's position / step, errors). Off
  plan -> stop it at once, take a picture of that moment from an angle that shows it, solve from the picture.
- **Compile / parse check first** so a typo fails in seconds, not at a timeout. Confirm an edit landed before a run.
- **Two or three failed fixes on one thing -> a test bench** (the smallest scene / script), causes from the most
  obvious (what the picture shows) down.
- **Check the tester before the system:** a stall may be the bot (turn rate, waypoint radius, a deadline reset), the
  bake (5 m terrain grid vs a 1 m sample, a missed collider) or the endpoint, before it is Godot (A9).
- **Look at every picture yourself, critically,** from where a player stands; side-on at every stall.
- Assumed met reality -> one entry in `nav1\notes\ROUGH_NOTES.md` "Assumed -> reality -> fix" at once.
- A real GAME bug found on the way: write it down (picture + one line) in the result page; don't fix it in this trial.
- Usage limit hit mid-job: commit what you have first; the main thread restarts you with a RESUME section.

## 4. Your report (your last message, short, plain)
- Per scenario one row: **YES / PARTLY / NO / SAME / INCOMPLETE**, what worked, what didn't, the time, stuck count,
  the picture path.
- Builder time used, game minutes used, the bake's ms, the edit-to-first-input seconds (3 launches).
- What you changed from the spec and why; any Godot limit hit (named, with the smallest case that shows it).
- Any game bug seen. The commits on `nav1`. What was NOT tested.
