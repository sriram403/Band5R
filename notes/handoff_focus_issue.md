# Hand-over: test runs grab the user's mouse / keyboard and pop in front (2026-12-01, 1:30 PM)

**The user picked A (2026-12-01): fix this in its own thread, before the game work.**

## The issue (the user's words)
Test runs take over the user's mouse and keyboard and sometimes pop in front of their windows. "Before we didn't have
this issue." It breaks the rule "tests stay behind the user's windows" (`notes/MASTER_PROMPT.md` section 3).

## What is true now
- v8 (stuck watch, measured step limits, creature call, test speed per step) is MERGED into `main` and PUSHED
  (`33000f4`, TODO `98e39e1`). `main` is clean. `../dev` is still on branch `v8` (merged): start a new branch there
  from `main` (e.g. `focusfix`).
- How tests are meant to stay behind: `tools/run_test.sh` starts the game off screen (`--position 4000,0`), sends it
  behind and hands focus back (`--refocus=${FG:-0}`); `--show` runs are the visible ones.

## Suspects, check in this order (from today's runs)
1. The two-lane FAST gym runs (`tools/method/tscale_run.sh`).
2. The walk runs (`tools/play_walk.sh`, `tools/record_walk.sh`, `tools/live.py`): do they pass the off-screen /
   refocus flags like `run_test.sh`?
3. Test key presses (`PlayTest.key`, `pad_button`, mouse moves): real OS input, or Godot `Input.parse_input_event`
   only? Any `Input.warp_mouse` / mouse-mode capture (`MOUSE_MODE_CAPTURED`) in a test run grabs the real mouse.
4. `--fixed-fps 60 --disable-vsync` (FAST=1) or the time scale changing a window flag.

## How to do it
- Reproduce first with ONE short run (a gym scenario, ~10 s) while something is typed in another window (e.g. a
  PowerShell `SendKeys` loop into Notepad, or check the foreground window via `GetForegroundWindow` every 0.2 s
  during the run). Measure: did the foreground change? did the cursor move? Numbers before opinions.
- Fix it; give it its own check that FAILS on the bug (plant it back via `core/Plant.gd` or a test-tool switch) and
  add it to `notes/CHANGE_LEDGER.md` + the manifest.
- It is a bug fix: once its check passes, commit, merge into `main`, push (no asking).
- Budget: one build + one check round. If it loops, stop and offer `brainstorm-together` (A / B).

## Then
Ask the user which part of the game comes next (A / B with your pick), from `notes/TODO.md` and the game design pages.
