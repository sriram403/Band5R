# Plan A: replay faults (findings section A)

Helper A, Dec 22 2026. Read from the code at 5766a40 plus the audit logs in
`appdata/menu/`. Nothing was run or built. "Read" = seen in the code or a log.
"Suspect" = not proven. Paths are under `FindingNaresh/scripts/`.

## The shape of the fix

One rule for all of it: **each puzzle's own `reset()` puts back everything a play
of it changes: its state, its story flags, its loose things.** The menu keeps only
its list of which reset belongs to which step, and hands out the players' kit.

Order inside one menu press (`DevMenu.run("jump")`, line 571). The game is paused
in the menu, so no physics tick runs between these:

1. let go of everything (job B's step)
2. `Story.jump_to` (flags, then every `match_story`)
3. NEW `_fresh_kit()`: torches and phones
4. `reset_way_out` (each puzzle's `reset()`)
5. `go_to_step` / the per-place jumps, which may override the kit (#8, #10, #11)

Two traps to respect:

- **`WindmillPower.from_dict` calls `reset()` (line 544).** A load restores the
  story first (`SaveGame.gd:224`), the windmill later (244). Clearing flags in
  `reset()` as it stands would wipe `windmill_power` and `napin` from every save.
- **Move things back, never delete and remake them.** Online, both games build one
  list of loose bodies at the start (`NetCoop._list_things`); a remade one is not in it.

## 1. #12 the fish truck (the big one)

**Cause (read).** Nothing resets the harbour.
- `WAY_OUT_RESETS` (`DevMenu.gd:45`) has no harbour row, and `Harbour.gd` has no
  `reset()` and is in no group.
- The jump's `match_story` call reaches group `fishing_village` only.
  `FishingVillage.setup` returns before joining it when the harbour is in use
  (lines 64 to 67). It is the old village and is switched off: leave it alone.
- `go_to_step("village")` (`DevMenu.gd:776`) moves only the van and players.
- `rescued` is a variable in `HarbourLife.gd:13`, not a story flag.
- Fuel: lines 784 to 786 save the fuel, repair, then put the old fuel back.

**What has to go back, and who owns it**

| Thing | Where | How |
|---|---|---|
| Truck, hoist trolley, 3 pallets, hook, sling, lift | `HarbourCrane` | `restore_checkpoint` with the fresh copy |
| Driver in the cab | `HarbourCrane.driver` and `PlayerRig.crane` | both sides: `set_crane_cab(null, ...)` first |
| `supported`, `guide`, the guide wheel | `Harbour` | `restore_checkpoint` |
| Axle trolley and fish-box cart | the two `Workshop` winches | `amount = 0`, then `_moved()` |
| "Home / I / II" catches | `WorkshopStop` | follow the winch through `_moved()` |
| Bird, walker, `rescued`, `spotted`, `greeted`, `cleared` | `HarbourLife` | its `restore_checkpoint` |
| Bench and signal lift | `TogetherSeat`, `PersonnelBasket` | `clear_seats()` on both |
| 2 fish boxes | `FishBox0`, `FishBox1` | `put_back` (section 6) |
| Naresh's leftovers | `Naresh` | see below |

`Harbour.restore_checkpoint` alone is **not enough**: it does not touch the
winches, and with `supported` false it does not move the trolley (line 174). The
load code does winches, then crane, then harbour (`SaveGame.gd:312` to 326). Copy
that order.

**Smallest fix.** The harbour keeps a copy of itself as first built, and `reset()`
restores it with the same code a load uses:

```gdscript
# Harbour.gd
var _fresh := {}
var _box_home := {}

# at the END of _ready() (children are ready by then):
	add_to_group("fishing_harbour")
	_fresh = {"crane": machine.checkpoint(), "transfer": checkpoint()}
	for i in 2:
		_box_home["FishBox%d" % i] = get_node("FishBox%d" % i).transform

func reset() -> void:
	var boot := get_tree().current_scene
	for p: PlayerRig in boot.players:
		if p.crane == machine:
			p.set_crane_cab(null, p.global_transform, true)
	$TogetherSeat.clear_seats()
	$PersonnelBasket.clear_seats()
	for bay in [$Workshop, $CartBay]:
		bay.winch.amount = 0.0
		bay.winch._moved()          # trolley, drum, is_done and the catches follow
		bay.platform.reset_physics_interpolation()
	machine.restore_checkpoint(_fresh.crane, boot.players)
	$HarbourLife.listener.back_to_post()
	restore_checkpoint(_fresh.transfer)
	# then the fish boxes (put_back) and Naresh (below)
```

Menu: add `["fishing_harbour", "village"]` to `WAY_OUT_RESETS`. The existing loop
then covers "pick #12 again" and "go back to #1 to #11" with no special case. A
jump past #12 leaves the harbour alone, as today.

**Naresh.** If a creature left him on the signal tower he is `TAKEN`, and
`Naresh.command` refuses every order while `TAKEN` (line 605). So the jump moves
him beside you but he stays "taken" and keeps waiting for the lift. In `reset()`,
only when `taken_near == SIGNAL_DECK`: `riding_basket = false`,
`taken_near = ""`, `state = State.IDLE`. Always: `bird_walk = 0`,
`bird_after_work = false`, `watching_bird = false`, `rail_cooldown = -1`. (Read in
the code, not seen in a run.) An order list still running is job B's "let go".

**Fuel.** Delete lines 784 and 786 so `repair_all()` fills the tank, as at nearly
every other row. The log shows 14 L after #11 and 1 L in the mess run. The lines
came with commit 1e48259; I found no reason written down.

**What it could break**
- *Saves: no format change.* `_fresh` is never saved. A load builds a new scene,
  so `_fresh` is taken before the save is applied. Keep the capture in `_ready()`,
  never later.
- *Online: no effect.* `use_harbour()` is false in an online game, so there is no
  harbour, the group is empty and the loop skips it.
- *The truck coming back on top of something.* On the #12 row the van and players
  are moved in the same press, so it is safe. **Story rows that do not move you
  (rows 1 to 21, findings D) are not:** with the van or a player where the truck
  returns, the bodies overlap and may be thrown. Build this with the Story-tab fix,
  or put the van at the #12 start spot when it is within 10 m of the truck.
- *Old village tests* (`decoy`, `step_jumps`, `return_run`): no harbour, unaffected.
- *Not reset on purpose:* the odometer and what the map has revealed. The menu
  has never put those back for any row.

**Checks.** New `t_harbour_replay`, with a real finish, not only variables:
1. Jump to #12 and record crane, harbour, both winches and box places.
2. Set it as finished: both winches at 0.75 through `_moved()`, truck on the
   trolley and turned (`guide = 1`, `_steer()`), Ice pallet moved, sling on,
   P1 in the cab, P2 in the lift, `rescued` true, boxes 13 m off, fuel 1 L.
3. Pick #12. Expect: truck and pallets within 1 cm; winches 0 and not done;
   "Home" catch done, "II" not; `supported` false; `guide` 0; no driver and
   `p1.crane == null`; P2 on foot; `rescued` false; boxes within 0.3 m; fuel 70.
4. Wait 2 s: the truck has not moved and the van has not been thrown.
5. Repeat step 2, pick #1, then look at the harbour: same expectations.
6. Attach the sling and lift, to show the reset crane still works.

Today 3 and 5 fail (the log has `supported` true and the truck 9 m off). Rerun
`harbour_save`, `harbour_rescue` and `harbour_wait` beside it: they guard loading.
Plant: `harbour_no_reset` (skip `reset()`).

## 2. #2 the windmill

**Cause (read).** `WindmillPower.reset()` (571) clears the machine but not the
flags set at 457 (`windmill_power`) and 533 (`napin`). `Story.gd:78` and `:81`
then count both steps done, so the story runs on to choose_road (log: index 3 to 5).

**Fix.** Rename today's body to `_fresh()`. `from_dict()` calls `_fresh()`.
`reset()` calls `_fresh()` and then erases the two flags.

**Could break.** Saves, only if the split is skipped (trap above). The map pin is
already handled by `reset_way_out` (`lose_napin`, line 940).

**Check.** In `puzzle_resets`, set both flags before picking the row. After 1 s the
step must still be `windmill`. Second check: a finished windmill, saved and loaded,
still has both flags. That one passes today and must keep passing; it fails if
someone clears flags in the shared part. Plant: `windmill_flags_stay`.

## 3. #5 the ramp jump

**Cause (read).** `RampJump.reset()` (653) leaves the flag set at line 389, and
`Story.gd:102` counts the step done (log: index 11 to 13).

**Fix.** Erase `ramp_jumped` in `reset()`. Safe here: `RampJump.from_dict` does not
call `reset()`. `just_landed()` does, but the menu sets the flag straight after it
(line 913).

**Could break.** Any other caller of `just_landed()` must set the flag itself; the
menu is the only one in the game code.

**Check.** In `puzzle_resets`, set the flag first; after 1 s the step must still be
`bridge`. Also keep: Story row "wheel" stays on `wheel` with the flag set. Plant:
`ramp_flag_stays`.

## 4. #16 used flares

**Cause (read).** Only the tunnel jump clears `flares_used` (`DevMenu.gd:763`). The
mast jump hands over the gun (870 to 875) without clearing it.

**Fix.** Add `flares_used` to `Story.BESSI_FLAGS` (line 311). **Not** in
`go_to_step`: `CallHome` copies the number in `_reset()` during `match_story`
(1127) and spots a new flare by comparing (729). Cleared later, its copy would be 3
against 0; its next tick corrects that, but clearing first avoids it. Call
`_refresh_prompt()` on the gun after handing it over, or its label can still say
"0 left".

**Could break.** Saves: no, `jump_to` is only a menu and test path. Keep
`flare_gun_found` out of the list: the end-of-game tracker counts it.

**Check.** Set `flares_used` to 3 and pick #16: `flares_left()` is 3, P2 holds the
gun, its label says 3 left, and one shot leaves 2. Fails today at 0. Plant:
`mast_flares_stay`.

**Related, suspect.** The gun is handed over only if nobody holds it and P2's hands
are empty (line 873). If P1 has it, P2 gets none; if it is on the van's rack it is
picked up from there. Job B's "let go" first covers P1.

## 5. Players' kit

### Binoculars at #1 to #5
**Cause (read).** `has_binoculars` is only ever switched on. A taken pair is
deleted (`BinocularPickup.gd:35`) with flag `taken_<tag>`, so neither the lookout
pair nor the Last Fuel pair can come back.

**Fix.** When the target step is `bridge` or earlier, in `reset_way_out`: both
players' `has_binoculars` off, both `taken_` flags erased, the pairs put out again.
To put one out again, the pickup writes its tag, name and place on its parent in
`_ready()` (a meta value, and the parent joins group `binocular_home`). A static
`BinocularPickup.put_all_back()` makes a new one where none is left. This keeps
"taken = deleted", which `SaveGame.gd:239` and the binoculars gym test
(`PlayTest.gd:3570`) both expect.

**Could break.** Skip a pickup already queued for deletion when checking for one.
Later rows still hand binoculars out after the reset (ghat 994, tower 1367,
coast 869). A test that gives binoculars and *then* jumps to an early step will
lose them: rerun the lookout and tagging tests. Online this is no worse than today,
since taking a pair is not sent across either.

**My pick:** none at #5 too, matching #5 picked on a fresh game. The other way is to
leave them at #5, since a real player has usually passed Last Fuel.

**Check.** Take the lookout pair through its own pick-up, go to #7, back to #4:
nobody has binoculars, the pair is on the bench, and taking it works. Then save and
load: still taken. Plant: `bino_stay_taken`.

### Torches and phones
**Cause (read).** Only #8 to #11 set phones and only #10 and #11 set torches
(1103, 1163, 1222 to 1225, 1294 to 1297). #10's 120 s and #8's 16% then follow you.

**Fix.** One `_fresh_kit()` before `reset_way_out`: torch 600 s and switched off,
phone 1.0, `_dead_beeped` false, phone charging cancelled. #8 (P2 at 16%) and #10
(120 s) still override it afterwards, because they are part of those puzzles.

**Could break.** Nothing saved changes shape. P2's torch starts empty in the
opening until the drawer is opened; a jump ends the opening, so a full torch is
right. Walking on from #7 to #8 still gives P2 16%: `photo_battery_init` is cleared
by the jump and `Bessi.gd:1518` applies it.

**Check.** Set torches and phones to 0. Pick all 16 rows. Expect 600 s and 100%
everywhere except #8 (P2's phone 16%) and #10 (torches 120 s). Fails today at 1 to
7, and at 8, 9 and 12 to 16 for the torch. Plant: `kit_stays`.

## 6. Loose things not put back

**One helper**, because `Ghat.reset` and `CoastWatch.reset` already do this by hand:

```gdscript
# Carryable.gd
func put_back(at: Transform3D, set_out := false) -> void:
	for h in holders.duplicate():
		h.drop_held()
	if stowed_in != null:
		unstow()
	global_transform = at
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_last_safe = at
	freeze = set_out
	sleeping = false
	reset_physics_interpolation()
```

| Thing | Cause (read) | Fix |
|---|---|---|
| Crate0 to Crate3 (#1, #5) | Made in `LevelBuilder.gd:471`; `CoolingStation.reset` never touches them | Put back to `poi["crate0..3"]` in `CoolingStation` |
| Leaky oil can (#5) | `_place_bench_things(true)` runs only in `reset()`, so only up to step `coolant`; also skipped if held | Same new function |
| HutCrate (#5, #6) | Made in `RampJump.gd:320`; `reset()` never touches it | Remember its local place, `put_back` in `reset()` and `solve_quietly()` |
| 10 shells (#7) | `shell_laid` keeps places only; `CoastWatch.reset` ignores them | Remember full transforms, `put_back(..., true)` |
| 2 fish boxes (#12) | No harbour reset | Section 1 |

Details that matter:
- For #1 and #5, make `CoolingStation.put_loose_back()`. Call it from `reset()` and
  from `reset_way_out` beside `solve_quietly()` (907). `solve_quietly()` returns
  early when already solved, so inside it the crates would be missed.
- Shells: only when `keep_story` is false. `CoastWatch.after_load` also calls
  `reset(true)` for a save made mid-puzzle, and a load must not move the shells.
  `set_out` must be true: loose shells creep on the slope (`CoastWatch.gd:520`).
- Find crates by name with `boot.world.find_child(name, true, false)`. `unstow()`
  moves a thing to the world root, so a fixed path stops working once it has been
  on the van's rack.
- `put_back` takes a world place. Turn local ones (HutCrate, fish boxes) into world
  ones first.

**Could break.** Saves: names and kinds are unchanged. Online: bodies are moved,
not remade, so both lists still match. Do not call it from any `from_dict`.

**Check.** The audit's "mess" test as a permanent one: at #1, #5, #6, #7 and #12
throw every listed thing 13 m off, put one on the van's rack and one in P2's hands,
pick the row again, wait 1 s: each within 0.5 m of its first place. The log shows
all of them 13 m off today. Shells must also be frozen. Plant: `loose_stay`.

## 7. Existing tests to change

- `puzzle_resets` (`PlayTest.gd:2992`) sets machine state but no story flags, which
  is why it missed #2 and #5. Add the flags a real finish leaves.
- `step_jumps` switches the harbour off (`FishingVillage.gd:55`). Leave it; the new
  harbour gets its own test, whose name must not be in that list.
- Keep one general guard from `audit.patch`: snapshot each row fresh, finish it,
  pick it again, compare. Ignore clocks, the odometer, the map and creature ages.
  Its #12 "finish" should also move the winches; the audit's did not, so
  **the winches staying wound is read from the code, not seen in a run.**

## 8. Build order

1. `put_back` and `_fresh_kit`
2. Flags: #2 (with the split), #5, flares
3. Harbour `reset()` and its row
4. Loose things, then binoculars
5. New checks, each shown failing on its plant; then `puzzle_resets`, `dev`,
   `teleports`, `bessi_jumps`, `cw_jump`, `ghat_menu`, the three harbour tests and
   one save and load of a finished windmill

## 9. Not settled

- Whether the returning truck really throws a van parked in its place. Needs a run.
- Whether #12 should have a full tank or a set amount. My pick: full.
- Whether F1 on the joining PC of an online game does anything sensible. I saw
  nothing in the online code that handles it. Not made worse by this plan.
- `NetCoop` has no code that sends puzzle state on a rejoin, only bodies, the van,
  the players and the held levers, so I found no rejoin path for these fixes to break.
