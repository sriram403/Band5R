# Task B-G: build test H1 in the GODOT yard (fresh Claude, Opus 5.5 high; cap 23 min ON THE CLOCK)

## Read-only / do-not-read (read this first)
- You change only `D:\mine\Agentics\T3_Code_Works\FindingNaresh\engine_trial\` (own git): a NEW branch `h1_godot` made
  from `h1_judge`. Never switch to or touch `edit_godot` / `edit_ue` / `master` content. Commit by name, no merge, no
  push; messages end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- **Must not read:** the Unreal yard (`Z:\FindingNaresh_engine_trial\`), anything named `ue` in `engine_trial\results\`,
  `engine_trial\edit\`, `engine_trial\report\`, `engine_trial\diag*`, the brainstorm notes, `h1_review_gpt.md`'s
  sections other than those the spec's amendments point to, any task file but this one.
- The judge (`engine_trial\judge\`) is NOT yours: a suspected judge or layout bug -> stop that case, write it in your
  report with the run folder. Never tune the layout.
- Install nothing; nothing on C:; Python heredocs and `sed -i` are blocked (use Edit / Write); start no agent.
- Skills, if your session loads them by name: testing-and-verification, game-dev. Don't stop if it can't.

## First action
Write the wall time to `engine_trial\results\godot_h1_clock.md`. Cap: 23 minutes from then, everything included
(reading, code, runs, retries, proofs, the HANDOVER lines, the report). At the cap: stop, commit, report INCONCLUSIVE
with each check's state and the newest run folders.

## Read (only what you need)
1. `D:\mine\Agentics\T3_Code_Works\FindingNaresh\dev\notes\engine_trial\round2\h1_spec.md`: sections 1, 3.3, 4.2, 6,
   7 and **the REVIEW AMENDMENTS at the end** (they override; the layout comes from `trial_geom.py`'s H1 block).
2. `engine_trial\godot_yard\HANDOVER.md`, `engine_trial\judge\SCHEMA.md`, the H1 block in `judge\trial_geom.py`.

## The job
Godot's normal way: a noise list + a state machine in `keeper.gd` (round / listen / investigate / search / return /
chase / caught) on `NavigationAgent3D`; P1's knock key (F) through the yard's existing device-level injector (real
inputs only); the cases H1N and H1F as the judge defines them; `KEEPER|` decision lines in `engine.log` (spec section
6); the numbers where this yard keeps such values (script constants). Plants as command-line switches: `skip_look`,
`seek_hidden`, `hear_all`. Done = H1N clean PASS, H1F clean PASS, the three plants PROVED (`judge\prove.py`), every run
folder judged and committed. Watch every run while it runs (`watch.py` in the foreground, read what it prints; off
plan -> stop, look at the plan view / shot, then act). Games behind the user's windows (focus guard), one at a time.
Then add an "H1" section to the yard's HANDOVER: where hearing, each number (file + line), the state machine, search,
plants and the decision log live; the exact commands.

## Report (last message + `results\godot_h1_clock.md`)
Start / stop times or INCONCLUSIVE; per check verdict; per plant PROVED / not with run folders; pictures looked at;
minutes split (reading / code / game runs / retries, each retry's cause); hearing setup minutes (first hearing code ->
first heard knock); what you changed from the spec and why; suspected judge bugs.
