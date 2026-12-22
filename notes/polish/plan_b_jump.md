# Plan B: awkward moments and landing (Dec 22 2026)

Plan only. Nothing built, no game run for this file.
**Read** = seen in the code or in the audit logs. **Suspect** = reasoned, not
proved. Line numbers are main at 5766a40. Paths are under FindingNaresh/scripts.

## 1. Awkward moments: the causes

A jump moves the body and sets speed to zero. It ends only the van seat
(DevMenu.teleport, 1409). Every other state carries on at the new place.

| Moment | Cause (Read) | Result in stuck.log |
|---|---|---|
| Ladder | `ladder` stays set, so PlayerRig._climb (1226) puts you back on the rung every tick | 2277 m off |
| Crane cab | `crane` stays set, _physics_process (396) returns after crane.drive. HarbourCrane.driver stays too | right place, still in the controls |
| Taken | the Taken node runs on; `_move_player` moves you after the white-in. Taken.cancel() exists, only tests call it | 281 m off |
| Cardboard box | `in_box` and `box` stay set | right place, still under it |
| Water | `swimming` stays set and `_swim` heads for the old bank | 2 m off, still swimming |
| Old messages | nothing hides the HUD note or speech. Only #10 and #11 call dismiss_note, and that leaves speech | note 9 s or more |
| Map, phone | nothing closes them, except the phone at #8 to #11 | open |

Same family, not in the findings:

- **Ramp miss, then a jump (Read).** RampJump._fail (587) waits 1.8 s, then
  puts the van and anyone on foot back at the run-up. reset() clears `failing`
  but does not stop the wait. The black fade is a tween on the player, so it
  also runs on.
- **Maze pit, then a jump (Read).** BarnMaze._fall_in (1163) runs a tween that
  ends in `_out_of_drain`, which moves you to the maze gate. reset() (1948) does
  not stop it or clear `_falling`.
- **Under the falling windmill (Read).** `_land` sets `whiteout` to 1. Only
  `_restart` (414) clears it, and it also moves everyone in `_crushed`. A Travel
  jump gets pulled back. A #2 reset sets `falling` false, so `_restart` never
  runs: the view would stay white (Suspect).
- **TAB keep-holding (Read, effect Suspect).** InputDevice.kept keeps W or E
  held for the parked player, who could walk off after the jump.
- **"Bring the van here" and "Both in"** have the same gaps. "Both in" from the
  crane or a ladder leaves the old state set.

## 2. The fix: one "let go of everything" step

### On the player: `PlayerRig.let_go_of_everything()`

In this order. No sounds or messages of its own.

1. `leave_box(false)`: the box stays where it was. Then `drop_held()`.
2. `ladder = null`.
3. Crane: `crane.leave(self)`, new. Move the exit lines of HarbourCrane.drive
   (181 to 188) into it (lever, pressed, aimed, wipers, driver, set_crane_cab
   with null) and let drive() call it. One way out, not two copies.
4. Bench, basket, cart: `if bench != null: bench.stand(self)`.
5. Van seat: `exit_vehicle()`. Clear `force_exit`.
6. Close: map, maze plan, phone, journal, job wheel. `cancel_phone_charging(false)`.
7. Clear the body: swimming, knocked_t, taken_hold, taken_grace, _butt_wind,
   _butt_t, dazed_t, straw_t, _smoke_white_t, flash_dazzle_t, wet_t, _shiver_t,
   _shove, bob_offset, peek_offset, cam_roll all to zero. `whiteout = 0`,
   `fade_color = WHITE_FADE`, `_mesh_root.rotation = Vector3.ZERO`, `slime(0.0)`,
   velocity and `_plan_vel` zero. Remove the `_knock_van` collision exception.
8. `dev.kept.clear()`.

Leave alone: torch, phone charge, binoculars, map holder, photos. Those belong
to plan A.

### On the menu: `DevMenu._let_go_all()`

1. `cancel()` every node in group "taken". First, so none can move anyone.
2. Stop the three delayed moves:
   - BarnMaze: keep the tween in `_falling[p]` instead of `true`. New
     `let_go(p)` kills it and erases the entry. reset() calls it for all.
   - WindmillPower: clear `_crushed`. Also in reset().
   - RampJump: a try counter. `_fail` remembers it, checks it after each wait
     and stops if it changed. Keep and kill the fade tweens. reset() raises it.
3. `let_go_of_everything()` on both players.

**Where it is called.** At the top of `run()` for "teleport", "jump", "puzzle"
and "van_seat", and at the top of `teleport_to()` because tests call that
directly. Not in `teleport()`: play_puzzle and go_to_step use it halfway, after
P2 has been handed the flare gun.

**Messages.** New `PlayerHUD.clear_messages()`: dismiss_note plus hide speech
(`_speech_t = 0`). Call it at the END of "teleport", "jump" and "puzzle", so it
also removes lines a reset just said. #10 and #11 already dismiss at the end.
Lines the new place says on later frames still show.

### What it could break

| Risk | Answer |
|---|---|
| A held item is left at the old place | Same as now: Carryable lets go when the hold point is too far (178). The audit's can also ended up not held |
| Flare gun for the mast and after | go_to_step hands it to P2 later, if nobody holds it and P2's hands are empty. Letting go first helps. A Travel jump leaves it behind, as now |
| #7's boxes | CoastWatch.reset handles worn, held and carried boxes. Letting go first is the same state |
| Naresh on the bench | TogetherSeat.stand releases him if you lead him. Wanted |
| Crane load | leave() must not touch the load. Plan A resets it |
| Dropping off a ladder on a Story row that does not move you | You fall. Goes away when plan C gives those rows places |
| `taken_grace = 0` | A creature can take you at once after a jump. That is the normal first-visit state |
| Saves | None: the step runs only from the menu. HarbourCrane.leave must behave as drive's exit does today |
| Online | Not settled. The step changes the host's own state, which is sent out as usual. NetCoop has its own seat copy on the other PC. Run the existing online test once with a jump from the crane |

### Checks

New test `menu_let_go`, from the kept `t_menu_rows_stuck` in
appdata/menu/audit.patch. Its last line is `check(true, ...)`, so today it cannot
fail. Turn each case into a real check, for P1 and for P2:

| Case | Passes when, 1.6 s after the jump |
|---|---|
| ladder, crane, box, swim | under 3 m from the normal landing, that state clear, on the floor; crane also `driver == null` |
| taken | same, and still there after 8 s |
| ladder, crane, taken, swim | after 1 s of holding W the player has moved over 1 m |
| map, phone, plan, wheel | all closed |
| old message | show a marked note and speech line, jump, neither visible on the next frame |
| ramp miss | start `_fail`, jump to #9 after 0.5 s, wait 4 s: van and players still at #9, view clear |
| maze pit | start the fall, jump after 0.5 s, wait 4 s: still at the new place |
| windmill crash | crushed, then once a Travel jump and once #2: view clear, not pulled back |
| kept W | parked player with W kept, jump, wait 2 s: moved under 0.5 m |
| already fine | basket, bench, cart, can, knocked down, Naresh's four cases stay fine |

By the audit log, ladder, crane, box, swim, taken, map and phone fail today. Run
the new cases on the old code first to see that they fail. Plant `menu_no_let_go`
skips the step, so every fixed case can be shown failing again.

## 3. Landing: the causes

- **P2 looks at P1's head (Read, seen in pictures #1, #3, #4, #16).** teleport()
  puts P1 exactly on the point and P2 1.5 m beside it. P2 is turned to face the
  point, which is where P1 stands.
- **P1 faces anywhere (Read).** Within 0.5 m of the point P1 is not turned, so
  the old facing stays. If that was towards P2, P1 sees P2's head.
- **Nose on a wall (Read).** When the point is inside a building, safe_spot
  returns the first free ring, as close as it fits, facing the middle. It never
  checks the view ahead.
- **#3** calls teleport() with a spot beside the van, so there is nothing to
  face. **#4** uses the point under the deck, not the box.
- **Van at the dock.** van_here asks for 8 m ahead of P1, over the water at the
  dock. van_spot then searches rings round THAT point (3, 6, 10, 15, 22 m), so
  the distance adds up. It has no water check (Read).
- **Photo spot and stone ledge (Read).** Same point, 0.1 m apart in height
  (Bessi.gd 849, 850).

## 4. The landing rule

New `DevMenu.land(stand, look, clear)`. teleport() keeps its search as the
fallback.

1. Forward = from `stand` to `look`, level.
2. Try the pair together: feet 1.1 m left and 1.1 m right of the middle, as #8
   to #11 do. Each must pass the present safe_spot tests.
3. Feet heights within 0.5 m of each other, so both are on the same floor.
4. From each eye, a ray along forward is free for `clear` metres. Repeat 0.3 m
   to each side, so a post does not slip through.
5. If it fails, move the middle: back from the thing in 1 m steps up to 8 m,
   then to the sides, then round the thing.
6. Both get the same yaw, along forward. Pitch 0, or up to 0.3 up for tall things.
7. Narrow places (marked N): one behind the other is not allowed. Try 0.7 m
   each side, then turn to the longest open view of 12 directions.
8. Nothing fits: today's safe_spot, facing the most open of 12 directions, and
   a log line. The test fails on that line.

Add the facing data as a small table beside PLACES. Do not change the poi
points: story, creatures and drop points use them.

### Puzzles that need their own landing

| Puzzle | Stand | Face |
|---|---|---|
| #1 | in the yard on the van's side of the valves | middle of valve_a and valve_b, clear 3 |
| #3 | beside the parked van in the yard, as now | maze_gate, clear 5. Suspect: barn or silo may hide the gate from there. If so, move both 10 m towards it, the van stays |
| #4 | lookout_ramp_foot, 4 m from the box | relay_box, clear 3 |
| #16 | mast_foot | the generator, clear 3, both side by side |

#2, #5, #6 start in the van. #8 to #11 already do this. #7, #12 to #15 set their
own facing, only add them to the check.

### The 51 places

"Now" is the audit's free view for P1 (99 = open). "Clear" is what the check
should ask for, in metres. Facing targets are existing named points unless marked
offset. An offset must be looked at in a picture before it is kept.

| # | Place (key) | Now | Face | Clear |
|---|---|---|---|---|
| 1 | Homestead (homestead) | 0.5 WALL | the porch: letter, from the front yard | 5 |
| 2 | Porch letter (letter) | 99 | letter, standing on the ground in front | 1.5 |
| 3 | Town Fuel (town_fuel) | 99 | town_empty, by the pump | 3 |
| 4 | Roadworks (roadworks_nails) | 99 | along the road to the nails, offset | 5 |
| 5 | P2's house (p2_home) | 5.2 | p2_home from p2_drive_mid, the front | 5 |
| 6 | P2's upstairs window (p2_window) | 99 | out of the window, offset | 1.5 N |
| 7 | Windmill junction (j1) | 99 | windmill | 10 |
| 8 | The windmill (windmill) | 99 | windmill, from windmill_lever's side | 6 |
| 9 | Junction gate (windmill_gate) | 99 | windmill_gate, from 5 m on the home side | 4 |
| 10 | Windmill walkway (windmill_top) | 99, P2 2 m lower | out over j1 | 2 N |
| 11 | Mirror Lake dock (dock) | 99 | fragment_dock, along the deck | 8 N |
| 12 | The billboard (billboard) | 99 | the board's front, from the road, offset | 8 |
| 13 | The barn (barn) | 1.0 WALL | barn, from barn_yard | 8 |
| 14 | Barn silo top (silo_top) | 99 | maze, looking down | 2 N |
| 15 | Maze, the way in (maze_gate) | 5.9 | maze, through the gate from 4 m out | 4 |
| 16 | Maze, the middle (maze) | 3.7 | the bell, offset | 2.5 |
| 17 | Lookout (lookout) | 17.6, under the deck | lookout, from lookout_ramp_foot | 5 |
| 18 | Lookout deck (lookout_deck) | 99 | relay_board_1, over the rail | 2 |
| 19 | Lookout supply box (relay_box) | 99, on the box | relay_box, from lookout_ramp_foot | 3 |
| 20 | The wreck (wreck) | 28.5, on it | wreck, from 5 m on the road side | 3 |
| 21 | Last Fuel (j2) | 99 | gas_station | 8 |
| 22 | Water works (facility) | 99 | middle of valve_a and valve_b | 3 |
| 23 | The turbine (turbine) | 1.5 WALL | turbine, from 8 m, look up | 6 |
| 24 | Dead bridge hut (bridge_hut) | 1.7 WALL | bridge_panel, from inside the door | 1.5 N |
| 25 | The ramp (ramp_foot) | 99 | ramp_lip, from ramp_approach's side | 8 |
| 26 | Hut over the gap (far_hut) | 1.7 WALL | far_hut, from bridge_far, its door side | 4 |
| 27 | Far side of the gap (bridge_far) | 99 | far_hut | 5 |
| 28 | Foot of the ghat (j3) | 99 | hairpin_1 | 10 |
| 29 | First hairpin (hairpin_1) | 99 | up the road, offset | 8 |
| 30 | Second hairpin (hairpin_2) | 99 | up the road, offset | 8 |
| 31 | The pass (ghat_pass) | 99 | coast_layby | 10 |
| 32 | Coast watchtower (coast_tower) | 99, under it | coast_tower, from coast_tower_ramp_foot | 5 |
| 33 | Watchtower deck (coast_tower_deck) | 99 | lighthouse | 2 |
| 34 | Bessi south arrival (bessi_arrival) | 99 | north up the promenade, as #8 | 10 |
| 35 | Bessi car park (bessi_carpark) | 99 | bessi_arrival | 5 |
| 36 | Bessi beach (beach) | 99 | lighthouse | 10 |
| 37 | Five Roses entrance (roses_entry) | 99 | roses, as #9 | 5 |
| 38 | The Five Roses (roses) | 99 | rose_windmill, from the plaza's middle | 4 |
| 39 | The memorial (memorial) | 0.8 WALL | memorial, from 6 m on the plaque side (+Z), look up | 4 |
| 40 | The promenade (promenade_north) | 99 | south along the stalls, offset | 10 |
| 41 | Radio stall (radio_stall) | 1.4 | the counter and note, from 2.5 m in front, offset | 2 |
| 42 | Camera stone ledge (photo_ledge) | 99 | drop the row, same spot as 43 | - |
| 43 | The photo spot (photo_spot) | 99, P2 off the ledge | memorial_spire | 5 N |
| 44 | Fishing village (fishing_village) | 12.1 | the harbour, offset | 8 |
| 45 | Salt pans (salt_pans) | 99, at the gantry | salt_gantry, from salt_heap_first's side | 8 |
| 46 | Estuary bridge (estuary_bridge) | 99 | swing_controls, from swing_near | 8 |
| 47 | Rail tunnel (tunnel) | 1.3 WALL | tunnel_gate, from 6 m on the arrival side | 5 |
| 48 | Radio mast (radio_mast) | 0.9 WALL | radio_mast, from mast_foot, look up | 3 |
| 49 | Naresh's home (naresh_home) | 1.9 WALL | naresh_door, from naresh_home_road | 5 |
| 50 | The old watchtower (end_tower) | 99, under it | end_tower, from end_tower_ramp_foot | 5 |
| 51 | Old watchtower deck (end_tower_deck) | 99 | radio_mast | 2 |

The nine nose-on-wall places are 1, 13, 23, 24, 26, 39, 47, 48 and 49.
P2's kitchen and the net shed are in the menu's table but not in this world.

**The photo spot pair.** Keep photo_spot, drop the ledge row (50 places left).
Keep the photo_ledge point itself, the tests may use it. The ledge may be too
small for two. If so, P1 on it and P2 beside it is fine: only one takes the photo.

### Bring the van here

- Try beside P1 first, not only ahead: ahead, right, left, behind, at 5, 6.5 and
  8 m. Take the first clear one that is not in water. Then van_spot as now.
- Judge distance from P1, not from the point ahead.
- Keep a clear gap to both players: van_spot leaves players out of its search.
- Say the truth: "The van is N m away, the nearest clear ground" when over 10 m.
- At the dock the nearest ground may really be about 10 m off. Not settled.

### What it could break

- `teleports` allows 35 m from the point, so the new spots pass. Leave it as is.
- `bessi_jumps`, `cw_jump`, `step_jumps` and `ghat_menu` cover jumps with their
  own placing. Not touched, rerun them.
- Recorded walks that start at #1, #3, #4 or #16 may lean on today's landing.
  Search tools/live for them before changing those four.
- Standing back from a place can start something near by (a creature, a story
  line). Watch the watchtowers and the net shed's area most.
- Saves and online: no new state. Only positions and facing change.

### Checks

New test `menu_landing`, for all 51 places (50 after the drop) and the 16
puzzles. On foot, for both players, 0.7 s after the jump:

1. On the floor, feet heights within 0.5 m. Fails today at the windmill walkway.
2. 1.3 to 2.6 m apart, and the two facings within 5 degrees.
3. The partner is not in the middle 60 degrees of the view within 4 m. By the
   pictures this fails today at #1, #3, #4 and #16.
4. The free view ahead is at least the table's Clear. Fails today at the nine.
5. The facing is within 15 degrees of the table's target.
6. A second run with both players first turned the other way gives the same
   result. Catches P1's left-over facing.

For the van: from every Travel place, the van is upright, dry, and within 10 m
of P1 or the note says how far. The dock fails today.

Pictures: one of each place, both views, looked at one by one. The rays cannot
tell if the thing is nice to look at. Plant `menu_old_landing` puts back the old
teleport, so checks 2 to 4 can be shown failing.

## 5. Build order

1. Let go step, HarbourCrane.leave, clear_messages, then `menu_let_go`.
2. The three delayed moves (ramp, maze, windmill) and their cases.
3. `land()`, the four puzzles, then the nine wall places, then the rest.
4. Bring the van here.
5. Rerun: dev, puzzle_resets, teleports, step_jumps, bessi_jumps, cw_jump,
   ghat_menu, and the harbour, maze, windmill and ramp tests.

Plan A also changes reset() in the ramp, maze and windmill. One person should do
those three files.

## 6. Not settled

- Online: which PC may open the menu, and whether the other PC follows a jump
  out of the crane or off a ladder.
- Offset facings and narrow spots (N): need one picture each.
- Whether #3's gate can be seen from the barn yard.
- The dock: how close dry, level ground for the van really is.
