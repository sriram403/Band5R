# Task: BUILD idea test 2, resume "load still, then trigger" (builder, a fresh Claude child)

Written by the main thread (referee), 2026-12-02 ~11:58 PM. You are a fresh Claude Opus 5.5 (high). One job: this file.

## 0. Read-only / do-not-touch (read this first)
- **Work ONLY in** `D:\mine\Agentics\T3_Code_Works\FindingNaresh\rs2` (git worktree, branch `rs2`, made from `g16` at
  `ab22ea7`). It has its own `appdata\`, a copy of `tools\godot\` (both not in git) and a copied import cache.
- **Do NOT edit anything in** `...\FindingNaresh\dev` (another thread's uncommitted files sit there), `...\main`,
  `...\nav1`, `...\engine_trial`, `...\diag_h1`, `...\speed_replay`, `...\extras`. Reading notes and logs in `dev`
  and `nav1` is fine.
- No merge, no push, no branch other than `rs2`. Commit on `rs2` as you go (`git add` each file BY NAME, read
  `git diff --cached --stat` first; messages end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`).
- Python heredocs, `cat >>` and `sed -i` are blocked or break: use the Edit / Write tools (or a `.py` file written
  with Write).
- Start no other agent. No GPT. No game outside `rs2`.
- Skills to load FIRST, by name (the Skill tool): game-dev, testing-and-verification, first-principles-solving,
  project-memory. Then read, in order:
  1. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\rs2\CLAUDE.md` (the project's rules).
  2. **The spec:** `...\rs2\notes\idea_tests\resume_spec.md`. **Its last section "REVIEW AMENDMENTS" (R1-R6)
     OVERRIDES everything above it.** The review behind it: `...\dev\notes\idea_tests\resume_review_gpt.md`.
  3. The mistake log at the end of `D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\notes\ROUGH_NOTES.md`
     ("Assumed -> reality -> fix"), last ~25 entries; the newest one is about idea test 1's result page.
  4. For the bench pattern that worked last time: `...\nav1\notes\idea_tests\nav_result.md` and its two reviews
     `...\dev\notes\idea_tests\nav_result_review_gpt.md`, `nav_result_audit.md` (what they caught).

## 1. The job (R1's final set)
Build the staging mechanism and run **S1, S3, S4-16, S5, S6, the edited bench retry (S1b) and the two plants**, as
the spec's REVIEW AMENDMENTS say. Cut cases: one line each in the result page, "UNTESTED", with R1's reason.
Test code only; any game-code change you find unavoidable: say why in the result page and the ledger.

## 2. The clock, budget, cap
- Note your start time (PC clock) in the result page's header.
- **Budget ~4-5 builder h, 24-30 game min at 1x. CHECKPOINT at 2 builder h:** write it into the result page and
  commit (what works, what is still missing, game minutes so far).
- **Report at 36 game min; hard cap 45 game min or 5.5 builder h, whichever first.** At the cap: stop, mark the cases
  not reached INCOMPLETE with where they got, commit, report. Keep a running game-minute tally in the result page.
- Lane a (`rs2` has its own appdata). Windows behind the user's. Never spend the reserve fixing the tower walk.

## 3. How to run (the project's rules that bite here)
- **Never fire and forget:** watch every run every few seconds (the run log, the step, errors). Off plan -> stop it
  at once, take a picture of that moment from an angle that shows it, solve from the picture.
- **Compile / parse check first.** Confirm an edit landed before a run.
- **Two or three failed fixes on one thing -> a test bench**, causes from the most obvious down.
- **Check the tester before the system** (the test's own carried state, the observer starting late, R4).
- **Look at every picture yourself, critically.**
- Assumed met reality -> one entry in `rs2\notes\ROUGH_NOTES.md` "Assumed -> reality -> fix" at once.
- A real GAME bug found on the way: picture + one line in the result page; don't fix it here.
- Usage limit hit mid-job: commit what you have first; the main thread restarts you with a RESUME section.

## 4. The result page `...\rs2\notes\idea_tests\resume_result.md` (every field required: idea test 1's lesson)
Per scenario: what it tried; **same outcome as the fresh run? Y / N / UNRESOLVED** (R4's material list, not "it got
there"); side effects seen (contacts, sightings, transfers, events during the hold); **the old start the old resume
picks** and why; both timings with MATCHED end points (else "not comparable"); the pictures looked at; the verdict
**YES / PARTLY / NO / UNRESOLVED / INCOMPLETE**. Plus: every spec "say so" item answered; what was NOT tested.

## 5. Your report (your last message, short, plain)
The per-scenario rows; builder time and game minutes used; what you changed from the spec and why; game bugs seen;
the commits on `rs2`; what was not tested.
