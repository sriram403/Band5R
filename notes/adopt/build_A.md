# Task: BUILD part A of the adoption, pathfinding for real (builder 3, a fresh Claude child)

Written by the main thread (referee), 2026-12-03. You are a fresh Claude Opus 5.5 (high), PERSONAL account (the user, 2026-12-03 ~21:05). One job, then
stop: part A only (A0-A8 + A-close). Part C (the tower walk) is the next builder's job.

## 0. Read-only / do-not-touch (read this first)
- You work in the existing copy `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt`, branch `adopt`. Commit there
  only. No push, no merge into `g16` or `main`, no other branch.
- Read only, never change: `...\main` (the referee works there), `...\dev`, `...\nav1`, `...\rs2`, `...\toolfix`.
  Never run a stop / kill tool against another copy: only `adopt`'s own lanes, by EXACT pid, excluding your own shell.
  Use absolute paths (a `cd` inside a background command sent builder 1's commands into the wrong copy).
- Do not read `D:\mine\Agentics\T3_Code_Works\FindingNaresh\extras\`, `...\engine_trial\`, `...\diag_h1\`.
- Python heredocs, `cat >>` and `sed -i` are blocked or break: use Write / Edit.
- Start no other agent.
- **This part changes GAME code** (the shells' placement, the bake helper, the keeper). Only what the spec and the
  amendments name; anything else you see that is wrong in the game: picture + log line in the report, or fix it if it
  is small and clearly a bug (say so).
- Skills to load FIRST, by name: game-dev, testing-and-verification, first-principles-solving, project-memory.

## 1. The job
Read: the spec `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\adopt\adopt_spec.md` §1, §5 (part A), §7 (the
role view), §9 (the result template), §11 **with the user's answers** (U1-U4 all A: keep the faster keeper; a target
off the mapped ground -> the keeper continues its ordinary pursuit) and **§12 REVIEW AMENDMENTS** (binding: F1, F2
and R10-R20, R22; where the spec and the review differ, the review wins). The review
`...\main\notes\adopt\adopt_review_gpt.md`: its rows **A0-A8 and A-close are your acceptance text, word for word**.
Then the two earlier builders' result pages in `...\adopt\notes\adopt\` (`adopt_result_S_C0_B.md`,
`adopt_result_B_rest.md`) and the mistake-log entries they wrote in `...\adopt\notes\ROUGH_NOTES.md`; and idea test
1's `...\nav1\notes\idea_tests\nav_result.md` + its two reviews in `...\dev\notes\idea_tests\` (`nav_result_*`).
Most important, from the reviews: the keeper's agent must be BOUND to its map (F2: `set_navigation_map`; check map
RID equality; a wrong-map plant must FAIL); the REAL P1 / P2 walk helpers routed, not only the bench follower (R13);
"arrived with contact" is a FAIL, with per-tick contacts and the floor excluded by the floor-angle rule; trunks from
live physics shapes with a positive count (R12); a MOVING P2 chase with a real take (R14); shells only for the
placement fix, with a close-up from a player's height of the moved shell (R11, the role view).
Every check: its plant FAILS, the clean run PASSES (game plants in `scripts/core/Plant.gd`, rows in the matching
manifest / prove script); entries in `notes/CHANGE_LEDGER.md`; mistakes into `notes/ROUGH_NOTES.md` at once. Look at
every new or moved thing from where a player stands (CLAUDE.md "built for humans").

## 2. Rules (the user's, from `main\CLAUDE.md`)
- Watch every run every few seconds (step, movement, errors); off plan -> stop it at once, look, write it down. A
  planted run that goes past its point: stop it.
- A failed walk resumes from the failed step, never step 1 for a fix after it. Debug from pictures; look at every
  picture you cite, critically. After 2-3 failed fixes: a bench. CPU load beside every timing; a frame-rate check
  that fails while another game runs is rerun alone.
- Commit by name, read `git diff --cached --stat`; messages end with
  `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- A loop past 3 rounds on one item: stop and report.

## 3. Budget (the user's usage is scarce)
- Estimate (the review, R24): 2-3.5 h, 25-40 game min. **Hard caps: 5 h builder time, 53 game min; at 80 % (42 game
  min or 4 h) stop and write the report.** Tally game minutes per run on the result page. The referee runs a game
  meter on `adopt`.
- Checkpoints (a line each on the result page, keep going): after A0; after A1 + A2 (the map); after A4 (the keeper).

## 4. Report
The result page `D:\mine\Agentics\T3_Code_Works\FindingNaresh\adopt\notes\adopt\adopt_result_A.md` in the spec's §9
template (per item works Y / N / UNRESOLVED, the check, its plant FAIL + clean PASS with run ids, game min, CPU;
movement rows with contact apart from arrival; stealth resolved / unresolved; speed only with matched end points;
pictures named and looked at; not tested; changes from the spec and why; game bugs seen; mistake-log and ledger
entries; any pure tool bug fix for `main`). Commit it. Your last message, short: what works, what doesn't, game minutes
and builder time used.
