# Build job 3 (job 2's open items, L6, L8, L9, L10, edges): the builders' report

First builder: started 2026-12-01 18:01, stopped by the user after step 0 (committed `5048c78`).
Second builder (a fresh Claude, this report): 21:51-~23:00, ~1.2 builder hours of 4.5. Branch `g16` in `dev`.
**Stopped at ~80 % of the game-minute budget** (~63 of 80) at a clean commit. Not done: the edge cases 3, 6, 7, 9
and 6 of L8's 11 plant proofs (below).

## Running tally (game minutes = each run's own "time <scenario> X s" line; lane a / b)
| When | Who | What | Game min | Total (2nd builder) |
|---|---|---|---|---|
| 18:02-18:16 | 1st | 0a the 6 L4 plants, 0c / 0d clean runs, box_head_out, ramp_slow | ~13 | - |
| 21:52-22:09 | 2nd | L6: 5 clean `cw_sounds_ramp` runs (fix rounds) | 10.1 | 10.1 |
| 22:09-22:13 | 2nd | `cw_round` clean again after the creature changes | 5.6 | 15.7 |
| 22:09-22:29 | 2nd | L6 plants: 14 rows + a clean + throw_hits_self again (lane b) | ~14.4 | 30.1 |
| 22:31-22:46 | 2nd | L8: 3 clean `cw_leave` (242, 264, 274 s); L9: 2 clean `cw_pin` (71, 72 s); L10: 1 clean `cw_texts` (9 s) | 15.5 | 45.6 |
| 22:47-22:56 | 2nd | proofs: L9 11 rows + a clean (lane a), L8 5 rows, L10 3 rows (lane b) | ~17 | ~63 |
CPU: one or two games at once all along (lanes a + b), as job 2.

## 0. Job 2's open items
- **0a, 0c, 0d: done by the first builder** (`5048c78`): L4 plants 6 / 6 PROVED; the head above the box fixed
  (`cw_box_head_hidden` + `box_head_out` PROVED); the carried box in the keeper's hands (picture check).
- **0b `cw_ramp_window`: UNCERTIFIED, needs the user's OK.** The one climb-side try `ramp_slow` (the ramp at a
  crouch's pace) gave a 18.9 s climb against a 67.25 s window (need 22.7 s): still PASS. From the round's front half
  the ramp's own slab hides a climber; nothing realistic shortens the window below ~55 s.

## L6, the creak, the gulls, the shell: DONE
- Kept ALL of the stopped builder's diff (it matched the spec); fixed its misplaced L7 doc comment and four test slips.
- **Bugs found and fixed:** the keeper walked UNDER the deck / ramp to reach the ramp's foot and stuck (now round its
  side); at the ramp's entry it stood still for ever (now on up once on the ramp); a thrown thing hit its own thrower
  (general: passes through the thrower 0.3 s); a shell flew parallel to the crosshair and missed a partner 3 m off
  (now hand -> crosshair point, as the snowball); a shell clicked while picked up; shells rolled / crept and clicked
  on the slopes (now set out still until picked up). Tried and removed: a "look up at a noise" exception (its plant
  showed it isn't needed).
- **Checks:** clean 11 / 11 (`cw_hear_margins`, `cw_creak`, `cw_creak_seen`, `cw_creak_single`, `cw_gulls_flush`,
  `cw_shells_still` new, `cw_gulls_triggers`, `cw_shell_look`, `cw_shell_hits`, `cw_gulls_return`, `cw_shell_shots`).
- **Plants: 12 PROVED** (creak_off, creak_single, gulls_silent, gulls_far, gulls_tame, shell_lure, shell_dull,
  gulls_pop, under_ramp, stuck_at_entry, shell_rolls, shell_from_hand). **NOT PROVED: throw_hits_self** (the self-hit
  shows only when the held shell still swings through the body after a quick turn: 1 of 2 planted runs).
- Measured: creak heard 30 m (farthest round point 27.2 m); gulls 25 m, not the spec's 30 (the front leg was 0.06 m
  inside 30): front leg >= 30.3 m, back leg <= 16.3 m; first creak = suspicion 0.25 (no search); creaking on the ramp
  with it on its front leg: it comes round its side, sees them from the foot at 16 s, takes one at 19.5 s; gulls back
  60.0 s after a flush, flying in from 49-62 m; a shell 8 m off: it turns in 0.28 s, suspicion 0.25, never walks over.

## L8, leaving before the pin: DONE (6 plants not run)
- Built per spec + review #2: armed on approach (engine on or off, both still in); triggers (a) engine started,
  (b) driven > 10 m from where the van first stood, (c) seen moving (45 m in view / 15 m), (d) driving on past the
  departure line without stopping; heat + leak while interested; calm 25 s after switch-off; leash 150 m; a good pin
  ends it. New `Creature.hears_van` (keeper only false): its own engine-hearing put it in the plain van state.
- **Changed from the spec (measured):** driving off with it interested boils the van dry in ~20 s (~180-270 m), so
  `cw_no_drive_away` = "keeps heating > 60 m from it until it boils"; the leash is its own case `cw_leash`.
- **Checks: clean 10 / 10** (`cw_leave_engine`, `cw_leave_calm`, `cw_arrival_quiet`, `cw_leave_drive`,
  `cw_van_close`, `cw_drive_through` new, `cw_no_drive_away`, `cw_leash` new, `cw_pin_beats_van`, `cw_after_pin_free`).
- **Plants PROVED: leave_free, keeper_keeps_van, trigger_on_idle, drive_free** (+ van_unseen: see the proof table).
  **NOT RUN (budget, ~4 game min each):** drive_through_free, arm_parked_only, heat_near_only, no_leash,
  pin_no_release, leave_after_pin (rows ready in `prove_cw.py`; reuse `CLEAN=appdata/method/prove_cw/cw_leave__clean__job3.log`).

## L9, the pin near the lighthouse: DONE
- Deck reveal; the binocular sighting (the OTHER one must find it from the deck, review #7); the pin rule (50 m AND
  on the printed sand, both up; else out after 1 s with a line; a stale timer never takes out a good pin); the
  keeper walks off to the sea and fades; the mist eases out; story texts; to_beach by the lighthouse.
- **A general HUD bug found in a picture and fixed:** the binoculars' zoom label sat on the controls line in split
  screen (now 130 px up; check `cw_bino_label`).
- **Checks: clean 15 / 15** after the label fix (`cw_deck_reveal`, `cw_pin_both`, `cw_pin_unseen`, `cw_bino_label`,
  `cw_sighting`, `cw_pin_rule`, `cw_pin_miss`, `cw_pin_readable`, `cw_pin_near`, `cw_pin_stale`, `cw_walk_off`,
  `cw_to_beach_lighthouse`, `cw_map_zoom_pad`, `cw_pin_swapped` (both ways round, both devices), `cw_pin_shots`).
- Measured: sheet 748 px; R_PIN 9.4 px at 1x / 56.1 at 6x; at z 290: 1875 / 1855 count, 1854 / 1920 (sea) don't; a
  wrong pin stays 1.00 s; the keeper gone 60 m out after 46 s, nobody taken; mist 0 after.
- **Plants:** see the proof table.

## L10, sound, the note, the texts: DONE
- The note on the fence post nearest the van; the keeper's first line, the tower / stamp_beach texts (keys as
  "(keyboard / pad)": the game's key scan rejects keyboard-only text, so not per-device glyphs); the deck's wind and
  surf heard within 25 m; every sound logs "[cw] sound <name> at <pos>".
- **Checks: clean 3 / 3** (`cw_note`, `cw_sounds_logged`, `cw_texts_keys`). Plants: see the proof table.
- Not done: hearing the recorded sounds / one muted (review #11): job 4's recording.

## Edge cases (spec section 3)
- Covered: 1 (map drops on the ramp: job 2), 2 (both taken: job 2), 4 (`cw_pin_beats_van`), 5 (`cw_after_pin_free`),
  10 (`cw_van_close`), 11 (`cw_seen_open`). 8 (P1 never holds a box) is a walk check: job 4.
- **NOT DONE (budget):** 3 `cw_ramp_box`, 6 `cw_load_back_road` (the mid-puzzle load rule: `SaveGame.apply` ->
  `CoastWatch.match_story` only remakes a map on the pile today), 7 `cw_reset_jump` (`reset()` now covers boxes,
  pile, map, gulls, van mode, pin state; not the flags tower_done / note_tower, not proved), 9 `cw_naresh_absent`.

## Proof table (`appdata/method/prove_cw.txt`; each planted run alone, its check FAILS planted and PASSES clean)
| Layer | PROVED | NOT PROVED / NOT RUN |
|---|---|---|
| 0b | - | ramp_slow (cw_ramp_window: uncertified) |
| L6 (clean `cw_sounds_ramp__clean__1796144203.log`) | creak_off, creak_single, gulls_silent, gulls_far, gulls_tame, shell_lure, shell_dull, gulls_pop, under_ramp, stuck_at_entry, shell_rolls, shell_from_hand (12) | throw_hits_self (not caught reliably) |
| L8 (clean `cw_leave__clean__job3.log`, 10 / 10) | leave_free, keeper_keeps_van, trigger_on_idle, drive_free, van_unseen (5) | NOT RUN: drive_through_free, arm_parked_only, heat_near_only, no_leash, pin_no_release, leave_after_pin |
| L9 (clean `cw_pin__clean__1796145427.log`, 15 / 15) | lighthouse_on_map, pin_one, pin_unseen, pin_in_sea, pin_any, pin_tiny, pin_old_rule, keeper_stays, to_beach_old, pad_no_zoom, bino_label_low (11) | cw_sighting, cw_pin_stale, cw_pin_swapped have no plant of their own |
| L10 (clean `cw_texts__clean__job3.log`, 3 / 3) | note_missing, creak_silent, tower_keys_kb (3) | - |
Total this job (2nd builder): **31 PROVED**, 1 not caught, 6 not run, 1 uncertified (0b).

## Pictures I looked at (and what I saw)
- `test_cw_gulls_rail.png`: three gulls perched on the road-side rail, from the ramp's foot and from below: on the
  rail, not floating. `test_cw_gulls_flush.png`: 3 s into the flush, specks over the trees heading to the sea.
- `test_cw_creak_seen.png`: P2 on the ramp looking down: the keeper at the foot, its beam up the ramp.
- `test_cw_pin_bino.png`: through P2's binoculars the white lighthouse on its rocks, clearly; (the zoom label over
  the controls line: fixed). `test_cw_pin_map.png`: P1's map at 6x, the pin on the sand strip by the water.
- `test_cw_walk_off.png`: first taken after it had faded (nothing to see): moved to 25 m out (not looked at again).
- `test_cw_note.png`: the note pinned to the post, the wire behind, the prompt, the text box readable.

## What I changed from the spec (why)
1. Gulls heard 25 m, not 30 (measured: 30 reached the front leg). 2. `cw_no_drive_away` + new `cw_leash` (the van
boils long before 300 m). 3. New checks for bugs found: cw_shells_still, cw_pin_unseen, cw_sighting, cw_pin_rule,
cw_pin_stale, cw_pin_swapped, cw_bino_label, cw_drive_through, cw_leash. 4. Texts name both devices' keys
"(keyboard / pad)", not per-device glyphs (the existing key scan). 5. `Creature.hears_van` (keeper only).
6. Shells set out frozen until picked up. 7. Note id "tower" (the journal), no separate `note_tower` flag.

## Mistakes of mine (logged in `notes/ROUGH_NOTES.md`)
- Edited `CoastWatch.gd` while lane b's proof runner was going (each row starts a new game): caught between rows,
  the runner stopped and the two cut rows rerun.
- One note appended to `ROUGH_NOTES.md` with a shell heredoc (`cat >>`) instead of Edit / Write (text only, no damage).
- First L8 runs: reset the keeper before moving the van away, so it woke at once and the next X counted as the
  engine started: fixed (van first, then reset).

## Commits (branch g16)
`a40e6bc` L6 (+ the L8 game code); the last commit: L8, L9, L10, this report.

## What job 4 (the walk + the recording) must know
1. Run first: the 6 L8 rows not run (see L8), and the edge cases 3, 6, 7, 9 need building + proving before the walk
   if the walk relies on them (a mid-puzzle load does NOT yet put you back at the lay-by).
2. The keeper now wakes for a van coming down the road (engine on): the walk's 1x drive-in must STOP at the lay-by
   and not drive past; arriving with the engine idling is safe; restarting the engine or driving on before the pin
   brings it (by design). Stopping at the 47 m road point puts the van inside its sight of the front corners (c).
3. The pin: both on the deck, the binocular holder must look at the lighthouse (binoculars up, ~0.5 s on the lamp)
   BEFORE the map holder pins; the pin must be on the sand strip within 50 m (the walk's step 15 point must be on
   sand: e.g. world (1872, 268), 40 m off; (1920, 280) is in the sea and now fails).
4. Throwing a shell at the gulls: from B3 (17 m) it falls short; walk ~8 m closer first (a 9 m throw lands among them).
5. Two on the ramp creak: the keeper comes round its side to the foot and runs up the middle; one at a time is safe.
6. Lanes share `FindingNaresh/_shots`: a lane-b proof overwrites lane a's pictures; copy clean pictures first.
