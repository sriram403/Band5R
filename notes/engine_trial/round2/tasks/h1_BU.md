# Task B-U: build test H1 in the UNREAL yard (fresh Claude, Opus 5.5 high; cap 23 min ON THE CLOCK)

## Read-only / do-not-read (read this first)
- You change only: `Z:\FindingNaresh_engine_trial\ue_yard\` (own git) on a NEW branch `h1_ue` from `master`, and
  `D:\mine\Agentics\T3_Code_Works\FindingNaresh\engine_trial\` (own git) on a NEW branch `h1_ue` from `h1_judge`
  (results, launcher only). Never switch to or touch `edit_godot` / `edit_ue`. Commit by name, no merge, no push;
  messages end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- **Must not read:** the Godot yard (`engine_trial\godot_yard\`), branch `h1_godot`, anything named `godot` in
  `engine_trial\results\`, `engine_trial\edit\`, `engine_trial\report\`, `engine_trial\diag*`, the brainstorm notes,
  any task file but this one.
- The judge (`engine_trial\judge\`) is NOT yours: a suspected judge or layout bug -> stop that case, write it in your
  report with the run folder. Never tune the layout.
- Install nothing; nothing on C: (UE caches stay on Z:; run the C: watch before and after); Python heredocs and
  `sed -i` are blocked (use Edit / Write); start no agent.
- Skills, if your session loads them by name: unreal-vfx, testing-and-verification, game-dev. Don't stop if it can't.

## First action
Write the wall time to `engine_trial\results\ue_h1_clock.md`. Cap: 23 minutes from then, everything included
(reading, code, asset making, builds, game starts, runs, retries, proofs, the HANDOVER lines, the report). At the cap:
stop, commit, report INCONCLUSIVE with each check's state and the newest run folders.

## Read (only what you need)
1. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\engine_trial\round2\h1_spec.md`: sections 0 (A2-A5), 1,
   3.3, 4.1, 6, 7 and **the REVIEW AMENDMENTS at the end** (they override: the layout comes from `trial_geom.py`'s H1
   block; R5 is your stop rule).
2. `Z:\FindingNaresh_engine_trial\ue_yard\HANDOVER.md` (its traps), `engine_trial\judge\SCHEMA.md`, the H1 block in
   `engine_trial\judge\trial_geom.py`.

## The job
Unreal's own kit: a keeper AI controller with `UAIPerceptionComponent` + hearing config (range 15 m;
`DetectionByAffiliation` all true: the default-false trap), P1's knock (F, through the yard's existing viewport-level
input with real device ids; NOT the test action-injection helper) reports a noise at P1's body centre, loudness 1,
instigator P1. **A RUNNING Behavior Tree or State Tree directs listen / investigate / search / return** (your pick and
why; how you made the asset is part of the measurement: C++ at run time, editor Python, whatever works). The round
stays the game mode's function. Measure the real listener height (SHOULD 1) and log it. Visual Logger lines at the
decision points (spec section 6), runs launched with AI logging on, the recorder file copied into each run folder.
Plants as switches: `skip_look`, `seek_hidden`, `hear_all`. **Stop rule (R5): 12 minutes in without a tree that runs
the listen step -> record the blocker and STOP (no hand-written fallback).** Done = H1N clean PASS, H1F clean PASS,
the three plants PROVED (`judge\prove.py`), every run folder judged and committed. Watch every run while it runs;
off plan -> stop, look, act. One game at a time; the game hands the keyboard back (focus guard). Batch editor work,
close the editor before builds (HANDOVER trap). Then an "H1" section in the yard's HANDOVER: where hearing, each
number (file + line), the tree, search, plants and the recorder live; how to open the recorder; the exact commands.

## Report (last message + `results\ue_h1_clock.md`)
Start / stop times or INCONCLUSIVE / STOPPED at 12 min; per check verdict; per plant PROVED / not with run folders;
minutes split (reading / code / asset making / build waits / game starts and runs / retries, each retry's cause);
hearing setup minutes; tree or state tree, why, how made; the recorder file per run; what you changed from the spec.
