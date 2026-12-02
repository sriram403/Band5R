# Job J1: the Unreal 5.8 yard, path A (C++) (a fresh Claude builder)

## Read-only / do-not-touch (read this first)
- Work in `Z:\FindingNaresh_engine_trial\ue_yard` (the UE project, its own local git, made by J1p) and the shared
  trial folder `D:\mine\Agentics\T3_Code_Works\FindingNaresh\engine_trial\` (its own git: results, LEDGER, scripts;
  `git add` by name; messages end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`). Read anything under
  `...\FindingNaresh\dev` and `...\main`; change nothing there. Don't change the judge's rules (`engine_trial\judge\`)
  to make a case pass; a judge bug -> write it down, fix it with a fixture that fails on the bug, say so in the report.
- **Install nothing. Nothing on C:** (C: free ~7.5 GB; run `tools\c_watch.ps1` during every session; its stop rules
  are in spec 8). Launch UE ONLY from PowerShell through `tools\ue.ps1` (quoted map, `-unattended -nosplash`,
  `-DisablePython` for game runs). Every window behind the user's windows, never taking the keyboard (run the focus
  watch); the user is working on this PC. Cleanups match exact process names / our own paths only (a loose pattern
  stopped a browser helper in J1p).
- Watch every run every few seconds (the live watcher `judge\watch.py`); off plan -> stop, look at a picture, say so.
- Do NOT read or look for the "unseen edit". Start no other agent. Python heredocs and `sed -i` are blocked.
- Skills to load first, by name: unreal-vfx, game-dev, testing-and-verification, first-principles-solving,
  project-memory.

## Read first
1. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\engine_trial\spec.md` in full, incl. the REVIEW
   AMENDMENTS and the J0 TABLE FIXES at the end, and `review_gpt.md` beside it (binding).
2. `engine_trial\TABLE_FIXES.md`, `engine_trial\judge\SCHEMA.md` (the record you must write), `engine_trial\README.md`.
3. J1p's results: `engine_trial\results\ue_preflight.md` and `results\ue\preflight\`. Facts from it: path A works
   (MSVC 14.52.37029 + SDK 10.0.22621); close the editor before every C++ build (else the game silently runs old code:
   stamp and check the build revision); Live Coding off with `Startup=Manual`; test input at the GAME-VIEWPORT level
   (device level never reaches a background window; game-viewport still routes keyboard -> P1, pad -> P2); `-dumpmovie`
   writes to `Saved\Screenshots\WindowsEditor\` (~2.4 MB / frame, ~2x slower; delete frames after making the video).

## The job: J1 (spec 6)
Yard + TABLE check, split screen + inputs (C4 inputs), C2, C1b, C1a, C3, the plant proofs, one short video, and a
HANDOVER file for the edit builder (the review's M4: the same proved baseline + hand-over detail the Godot side will
get). Native UE navigation for WHERE; the shared WHEN / sight rules from the spec (both engines identical). Prove each
case right after building it (review: don't leave every plant, video and hand-over to the last 15 minutes). Unfinished
= UNTESTED, never guessed. Record setup vs build minutes and every wait (builds, editor opens, saves) in the ledger.

## Budget and report
- Cap **2.0 builder h** (spec 9). Over it: stop and report what's proved; the Godot yard's 2 h is reserved regardless.
- Last message (spec 6, J1 row): the path (A); per case verdict + PROVED / not + picture paths; minutes waiting on
  builds / editor opens / saves; setup vs build minutes; what you changed from the spec and why; the input level
  used; C: free at start / end; the video path; the HANDOVER path.

## RESUME (2026-12-02 ~17:10 IST): the first J1 builder stopped at ~17:04 (usage limit, personal account)
- You are the second J1 builder (work account). The first one ran 16:51-17:04 (~14 min) and left UNCOMMITTED work:
  in `Z:\FindingNaresh_engine_trial\ue_yard`: `Source\UEYard\Yard.h`, `Source\UEYard\Yard.cpp` (57 KB, last write
  17:04: may be cut off mid-edit), `Content\Yard.umap`, `tools\make_yard_level.txt`; in the trial folder:
  `results\ue_clock.md` (start row only), the LEDGER J1 row "(running)". No UE or game process is running now.
- First: read those files, check Yard.cpp compiles and is whole (finish or trim what was cut off), then carry on
  with the job. Keep what is sound; don't redo it for style.
- Clock: the 14 min used count against the cap -> **~106 builder min left** (stop by ~19:00 IST at the latest).
  Add a ledger note "builder 1 stopped 17:04 (usage limit); builder 2 from <time>".
