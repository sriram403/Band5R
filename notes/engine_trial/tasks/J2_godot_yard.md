# Job J2: the Godot 4.7 yard (a fresh Claude builder)

## Read-only / do-not-touch (read this first)
- Work in `D:\mine\Agentics\T3_Code_Works\FindingNaresh\engine_trial\godot_yard\` (new; inside the trial folder's own
  git: `git add` by name; messages end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`) and the rest of
  the trial folder (results, LEDGER, tools). Read anything under `...\FindingNaresh\dev` and `...\main` EXCEPT the
  game's scripts (spec 4.2: no game code reused or read; numbers come from the table). Change nothing in dev / main.
- Don't change the judge's rules (`engine_trial\judge\`) to make a case pass; a judge bug -> write it down, fix it with
  a fixture that fails on the bug, say so in the report.
- **Install nothing. Nothing on C:** (run `tools\c_watch.ps1`; stop rules in spec 8). The Godot binary: copy the one
  the game uses (`D:\mine\Agentics\T3_Code_Works\FindingNaresh\main\tools\godot\`) into `engine_trial\tools\godot\`
  (gitignored). Launch only through `tools\godot.sh` (APPDATA / LOCALAPPDATA -> `godot_yard\appdata\`).
- **The user is working on this PC.** Every window behind theirs, never taking the keyboard. The UE builder found a
  game window CAN take the keyboard when it first appears (twice, 5 s and 37 s), and an outside guard can't take it
  back: check on your first launch whether a Godot window takes the foreground (focus log); if it can, the game itself
  must hand it back. **One game at a time** unless a case needs two. Cleanups match exact process names / our own
  paths only.
- Watch every run every few seconds (`judge\watch.py`); off plan -> stop, look at a picture, say so.
- Do NOT read or look for the "unseen edit". Start no other agent. Python heredocs and `sed -i` are blocked: use
  Edit / Write.
- Skills to load first, by name: game-dev, testing-and-verification, first-principles-solving, project-memory.

## Read first
1. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\engine_trial\spec.md` in full, incl. the REVIEW
   AMENDMENTS, the J0 TABLE FIXES and the J1 RULINGS at the end, and `review_gpt.md` beside it (binding). Your
   engine's part is 4.2.
2. `engine_trial\TABLE_FIXES.md`, `engine_trial\judge\SCHEMA.md` (the record you must write), `engine_trial\README.md`.
3. What the UE side did, ONLY for matching the shared rules (not for copying its design):
   `engine_trial\results\ue_yard_j1.md` ("changes from the spec"; the spec's J1 RULINGS section lists the ones that
   now bind both engines) and `results\ue_clock.md` (its incidents).

## The job: J2 (spec 6)
Setup first (spec 4.2, recorded apart, cap 15 min, outside the 2 h): binary, skeleton project, behind-window draw,
injected key + stick reaching the right player, `--write-movie`. Then, in the spec's build order: yard + TABLE + runner
/ JSONL -> split screen + both players + C4 inputs -> C2 -> C1b -> C1a -> C3 -> proofs -> video -> HANDOVER (the same
proved baseline + hand-over detail the UE side gave: `Z:\FindingNaresh_engine_trial\ue_yard\HANDOVER.md` shows the
SHAPE; write yours at `engine_trial\godot_yard\HANDOVER.md`). Godot's native navigation for WHERE (spec 4.2: two maps,
wait for first sync); the shared WHEN / sight rules from the spec. Prove each case right after building it. Unfinished
= UNTESTED, never guessed. Record setup vs build minutes and every wait in `results\godot_clock.md`; add a LEDGER row
from your first minute.

## Budget and report
- Cap **2.0 builder h** after setup (spec 9). At 1:00 progress in the clock file; at 1:45 stop features, HANDOVER,
  commit; 2:00 hard stop. 20 min on one case without a PASS -> record its verdict + pictures, move on.
- Last message (spec 6, J1 row shape): per case verdict + PROVED / not + picture paths; minutes waiting (imports,
  bakes, launches); setup vs build minutes; what you changed from the spec and why; the input level used; whether a
  Godot window ever took the foreground; C: free at start / end; the video path; the HANDOVER path.
