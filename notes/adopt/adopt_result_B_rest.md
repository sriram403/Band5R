# Adoption part B, the rest (B1, B2, R9, leftovers): RESULT

Builder: Claude Opus 5.5, work account (builder 2, a fresh builder child of the referee thread), start ~13:20 IST,
end ~14:15 IST (~0.9 h of the 3 h cap). Branch `adopt`, commits: d7feac8 (code: test + tools), then the notes commit
with this page.

**All four items done and proved; under the caps.** 24.2 game-process min of the 40 (stop line 32). B2's live compare
found two real restore gaps in a staged ghat point (the van's cap-blow count; the van's temperature running on through
the hold). Both are fixed and each has its own plant.

## Checkpoints
- **After B1 (13:39):** the worn box is staged WORN on its own short bench (`stage_worn`, ~15 s); clean SAME, plant
  `stage_no_wear` STAGE BAD before the step's first input.
- **After R9 (13:40):** hold every tick (plant `stage_hold_blip`), keeper path (plant `stage_kp_perturb`), old-default
  receipt (`--doctor`), first input, UI overlay: each PROVED on the worn bench.
- **B2 (13:42-14:03):** offline total / phantom PROVED; the live ghat pair took three producers. Producer 2's retry
  showed a staged-only `cap 0` event (gap 1: cap_blows). Producer 3's retries read cool104 at 103.8 vs 104.0 in both
  retries (gap 2: the van cooled through the hold). Producer 4 is SAME with receipts, its 6 controls are exact, and
  3 plants FAIL.
- **Leftovers (14:08):** snag verdict, snag query and side picture each PROVED (4 snag rounds; 3 of them were my own
  scenario errors, see the mistake log).

## Running tally (game-process minutes from `appdata/cpu/session_b2.tsv`, the CPU sampler beside every run)
| when | run | game min | CPU mean / max while a game ran | total |
|---|---|---|---|---|
| 13:35-13:39 | B1 worn: fresh + staged clean + 3 plants (5 short runs) | 3.2 | 54 / 85 % | 3.2 |
| 13:39-13:42 | ghat producer 1 (FAILED step 4, the note) + snag smoke r1 + its orphaned r2 (lane b) | 2.9 | 55 / 83 % | 6.0 |
| 13:42-13:47 | ghat producer 2 (to step 16) | 3.7 | 38 / 71 % | 9.7 |
| 13:47-13:49 | ghat staged retry (gap 1 found) | 0.2 | 46 / 59 % | 9.9 |
| 13:49-13:53 | ghat producer 3 (cap fix) | 3.6 | 40 / 80 % | 13.5 |
| 13:53-13:56 | ghat retries x3 (gap 2 found) | 1.0 | 42 / 71 % | 14.5 |
| 13:56-14:00 | ghat producer 4 (temp fix) + snag smoke r2 x3 (lane b; chain bug) | 5.7 | 52 / 93 % | 20.2 |
| 14:00-14:03 | ghat retries x4 (clean + 3 plants) | 1.4 | 45 / 82 % | 21.6 |
| 14:03-14:05 | snag smoke r3: clean + 2 plants | 1.2 | 46 / 71 % | 22.8 |
| 14:05-14:08 | snag smoke r4: clean + 2 plants | 1.4 | 37 / 66 % | 24.2 |
Two games ran at once from 13:39 to 13:42 and from 13:56 to 14:00 (counted twice). The sampler takes one reading every ~2.6 s. No speed claim is
made on this page.

## Per item
| Item | Works? | Check(s) | Plant FAILS? (run, line) | Clean PASS? (run, line) | PROVED? |
|---|---|---|---|---|---|
| B1 worn box staged worn | Y | walk `stage_worn` + `stage_cmp_check.py same <fresh> <staged> 3 4` (row adopt/stage_worn) | `stage_no_wear` `stage_worn_20261203_133726_17076`: STAGE BAD "p2.held:  vs TowerBox2; p2.in_box: true vs false; p2.box ...; p2.crouching", FAILED in 1 s, no step-4 line | fresh `stage_worn_20261203_133515_15752`, staged `..._133641_15944`: stage check PASS, compare SAME (box landing 0.001 m, keeper path 0.0 m / 15 samples, events 0 / 0 with receipts) | Y |
| B2 walk-total line | Y | `stage_cmp_check.py total` (adopt/cmp_total) | env `CMP_TOTAL_OLD=1`: FAIL (lines differ) | PASS (lines SAME; verdict not SAME without receipts) | Y |
| B2 phantom (old pair) | Y | `stage_cmp_check.py phantom` (adopt/cmp_events_old) | (the archived rs2 pair IS the bug: the tool must name it) | PASS: staged-only `cool104` named, verdict UNRESOLVED (old runs have no receipts) | Y |
| B2 events per step, live ghat | Y | `stage_cmp_check.py same 135640_3108 140036_17716 15` (adopt/cmp_events) | `stage_ev_fresh` `ghat_20261203_140103_20224`: STAGE BAD "event logger state differs from the point (16): boiled: true vs <missing>, ..." | `ghat_20261203_140036_17716`: SAME, events 2 / 2, receipts 2 / 2 | Y |
| B2 controls (dropped / changed / lost / no receipt / no end) | Y | `stage_cmp_check.py controls` (adopt/cmp_controls) | each control's verdict exact: dropped DIFFERENT, changed DIFFERENT, lost / no_receipt / no_end UNRESOLVED | clean pair SAME | Y |
| B2 gap 1: van cap_blows | Y (new) | stage check (adopt/stage_capblows) | `stage_no_capblows` `ghat_20261203_140156_10960`: STAGE BAD "van.cap_blows: 1.0 vs 0" | `..._140036_17716` check PASS | Y |
| B2 gap 2: van temp through the hold | Y (new) | stage check at the release (adopt/stage_temp) | `stage_temp_drift` `ghat_20261203_140130_20364`: STAGE BAD "van.temp at the release: 103.9967 vs 103.8275" | `..._140036_17716`: "set back 103.8275 -> 103.9967", cool104 104.0 / 104.0 | Y |
| R9 hold every tick | Y | stage hold compare (adopt/hold_every_tick) | `stage_hold_blip` `stage_worn_20261203_133826_1308`: "van.coolant 1.0 -> 1.1 (hold tick 10); ends-only compare: none", STAGE BAD | every clean retry: "events during the hold (every tick): none" | Y |
| R9 keeper path after release | Y | `stage_cmp_check.py kp` (adopt/kp_path) | `stage_kp_perturb` `stage_worn_20261203_133752_17752`: 2.005 m apart, FAIL | worn pair 0.0 m | Y |
| R9 old default's receipt | Y | `old_default_check.py <staged>` (adopt/old_default) | `--doctor` (the choice flipped): FAIL | worn + ghat staged runs: PASS (fresh fallback; --from refused with reasons) | Y |
| R9 dispatch vs first input | Y (reported) | stepobs `first_input` + compare line | report only | ghat 0.45 / 0.45 game s; worn 0.0 / 0.0 | n/a |
| R9 UI overlay difference | Y (reported) | `<tag>_ui.json` beside each picture + compare line | report only | worn: only the producer had "[E] Sit in the driver's seat" + the keeper panel; ghat: only the retry had the new-game controls footer | n/a |
| Snag verdict (floor-angle faces are support) | Y | snagsmoke step 4 (adopt/snag_verdict) | `snag_verdict_old` `snagsmoke_20261203_140610_5852`: FAILED step 4 (the replay never read "piece"; the step ran out its 2.6 s) | `snagsmoke_20261203_140538_20220`: C0's snag -> "piece" | Y |
| Snag query (full mask) | Y | snagsmoke step 3 (adopt/snag_query) | `snag_query_old` `snagsmoke_20261203_140645_18320`: FAILED step 3 (CreatureLayerProbe missing) | `..._140538_20220`: touching names Player1 + CreatureLayerProbe | Y |
| Side picture not inside a hull | Y | `snag_shot_check.py <run>` (adopt/snag_shot) | `shot_inside_old` `..._140610_5852`: FAIL "snag_2_1_a.png ... camera inside: Camper" | `..._140538_20220`: PASS, 2 pictures, every camera outside | Y |

## Stealth
Not in this job (no leg judged for being seen).

## Speed
No speed claim. The staged retries' "load + hold + check + pictures" took ~860 wall ms (a log line, not a claim).

## Pictures (every one named AND looked at; `points/` = `appdata/playtest/FindingNaresh/live/points/`)
| File | what it shows | judged |
|---|---|---|
| `points/stage_worn_20261203_133515_15752/point_3_views.png` | P2 under the box, the prompt "[X] Lift the box off"; P1 by the van | the worn start is the real worn state |
| `.../point_3_side.png` | far out, the scene small | framing was cut earlier (known); not used to judge |
| `points/ghat_20261203_133919_10064/fail_3.png` | P1's aim dot on Naresh's note, NO "[E]" prompt on screen | the note step failed with no prompt (cause not traced, below) |
| `points/ghat_20261203_135640_3108/point_15_views.png` | P1 at the bonnet, "[E] Open the radiator cap - 103 C", steam puffs; P2 holds the pot "2.5 L of water" | the step-16 start, fresh |
| `points/ghat_20261203_140036_17716/stage_15_views.png` | the same views, prompts and pot; NO steam puffs yet; the controls footer on both halves | same state; two overlay-only differences (steam, footer), named by the compare |
| `appdata/playtest_b/.../snagsmoke_20261203_135642_20328/snag_2_1_a.png` | outside; P2 with the box overhead, P1 metres away | the camera fix worked; the scenario never put P1 at the box (r2 error) |
| `points/snagsmoke_20261203_140610_5852/snag_2_1_a.png` | INSIDE the van: seats, a table, the players seen through the window | the plant reproduces C0's inside-the-hull picture |
| `points/snagsmoke_20261203_140538_20220/snag_2_1_a.png` | outside: P1 and P2 side by side, the box flying off to the left | the fixed picture, readable |

## Not tested, one line each
- R9's keeper path on a real chase: only the worn bench's idle keeper (0.0 m). The ghat's Problem creature is not sampled by the keeper path.
- The phantom cool104 end-to-end with the restored logger on a point whose cool-down ended in the step before: only indirect (producer 2's retry, which had the cap gap, showed no cool104); the plant is proved by the direct logger check.
- `stage_hold_blip` and the every-tick hold on the ghat: proved on the worn bench only (the ghat retries logged "none" every tick).
- The old-default check re-decides NOW: run it before the next run of the same walk (its stated limit).
- The ghat note-step flake: 1 of 4 fresh ghat runs failed step 4 (no "[E]" prompt), while two games ran. Not chased.
- The staged start has no steam puffs yet and shows the new-game controls footer. Reported, not judged material (overlay only).
- The worn bench's setup is declared (the van 115 m up the road, the box placed beside P2 by code); everything after is real input.
- The tower fixtures in `tools/method/fixtures/stage_cmp/` are 1.8 MB each (mostly mover rows); not trimmed further.

## Changes from the spec, and why
- B1 on its own short bench (`stage_worn`, ~15 s of walk) instead of tower steps 8 / 9: each worn run costs seconds, not ~6 game min.
- A STOP_AFTER retry has no next point, so LiveControl writes `<run>/end_stage.json` at the walk's end; the compare reads the step's end state from it.
- The observer receipt lives in `<i>.stepobs.json` (`events_n`, `observer_done`). The controls split "dropped" (row and receipt both gone: DIFFERENT) from "lost" (row gone, receipt kept: UNRESOLVED).
- New, from B2's evidence: cap_blows and the van's temperature restored and checked (two plants). The field-by-field logger check at the release was added because the end-to-end phantom only shows on some points.
- The snag-query plant aims at the creature layer (32; a still test body stands in for the keeper, whose AI would end the smoke), since the old mask already includes players.
- The side-picture fix gets a log check (`snag_shot_check.py`) rather than a walk expectation (no extra game run).

## Game bugs seen (picture + log line), fixed or reported
- None in game code. Both B2 gaps were in the test's staged restore. Gap 1 would also hide a real behaviour in a retry: a second
  cap blow not bringing the Problem back (`Ghat.gd:793`, `van.cap_blows > _cap_blows_seen`).

## Mistake-log entries written (ROUGH_NOTES), ledger entries written (CHANGE_LEDGER)
- ROUGH_NOTES (2026-12-03, builder 2): eval of an async helper; stopping a chain script orphaned a walk; a tools edit
  between a producer and its retry; UI generated node names; the note-step flake; the cap_blows gap; the hold let the
  van's temperature run; a plant that matches the default is invisible; the chain ran plants after a failed clean run;
  the snag smoke's one-tick move never showed P1; the query plant hid nothing on players; json.dump reformatted the
  manifest.
- CHANGE_LEDGER: B1; B2 (compare tool); B2 findings (cap_blows, temperature); R9; the snag / picture leftovers.

## Commits for main (pure tool bug fixes)
- None as separate commits. Two small fixes would also help main, each a few lines:
  - `PlayTest.shot_side`: `rq.hit_from_inside = true` plus the "camera inside" log line. It sits in the code commit, together with this job's other PlayTest helpers.
  - `stage_bench.py`'s walk-total line. Main has no stage_bench.
  Port either by hand if wanted.
