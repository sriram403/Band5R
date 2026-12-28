# Finding Naresh: Bessi and the 5 Roses

Godot 4.7 project: a two-player co-op road-trip demo, built from
`Finding_Naresh_Game_Demo_Build_Prompt.md`. **Current build: Milestone B foundations
and greybox, with Milestone A's playable story** from the homestead through the water
works to the broken bridge. The 4 x 4 km map also contains block-out locations for
the later journey; their story and mechanics are not yet built. All six cloud PRs
are merged. The next work is the three test levels, then Milestone C's opening.
For the live handoff, read `notes/MASTER_PROMPT.md` and `notes/TODO.md`.

Everything lives inside this folder. Nothing is installed to `C:`.

```
MPG/
  Play.bat            double-click to play
  OpenEditor.bat      open the project in the Godot editor
  FindingNaresh/      the Godot project
    scripts/          all gameplay code (GDScript)
    scenes/Main.tscn  entry point (a single node running Boot.gd)
    scripts/dev/      PlayTest.gd, the automated play-test
    _shots/           screenshots from the capture and play-test modes
  appdata/            user:// (settings, logs, shader cache, future saves) - created on demand
  tools/godot/        portable Godot 4.7.1, self-contained
  tools/run_game.sh   run from a shell with the same data redirect as Play.bat
```

Godot normally writes editor config and `user://` data into `%APPDATA%` on C:. Editor data
is redirected by the `._sc_` marker next to the executable (`tools/godot/editor_data/`).
`user://` is always rooted at `%APPDATA%`, so `Play.bat` and `OpenEditor.bat` set `APPDATA`
and `LOCALAPPDATA` to `MPG\appdata` for the game process. That also catches the graphics
driver's shader cache. **Launch through the .bat files**; starting the exe directly puts
user data back on C: (the game prints a warning in the console if it detects that).
Moving the MPG folder needs no changes.

## Setup after cloning

The Godot binaries are not in the repository (the editor is 171 MB, over GitHub's
file limit). Download **Godot 4.7.1 stable, Windows 64-bit, standard (not .NET)** from
<https://godotengine.org/download/archive/4.7.1-stable/>. Put both
`Godot_v4.7.1-stable_win64.exe` and `Godot_v4.7.1-stable_win64_console.exe` into
`tools/godot/`, next to the existing `._sc_` marker. Then use `Play.bat` as below.
The first launch rebuilds Godot's import cache, which takes a few extra seconds.

See `FUTURE.md` for ideas planned after the demo.

## Running it

Double-click **`Play.bat`**. The world takes several seconds to generate. The title menu
offers **New game / Play online / Load game / Settings / Quit** (Play online: Steam or an address; see
`notes/ONLINE_STEAM_TEST.md`) (W/S or arrows + Enter; D-pad + A on a pad).

**Settings** (title or pause menu; A/D or Left/Right change a row, saved at once): graphics
preset (High / Balanced / Low), edge smoothing, shadows, ambient shading, frame rate,
fullscreen and mouse sensitivity. Use **Low** when another program, such as a local AI
model, is using most of the graphics card: it keeps the game smooth while sharing it.

There is no export/`.exe` build yet; that comes with the finished demo.

## Controls

Player 1 is keyboard + mouse. Player 2 is the first connected controller.

**No controller?** You get a **solo view**: one player full screen. **TAB** jumps the
keyboard, mouse and screen to the other player, so one person can try both roles.
**F2** cycles solo / side-by-side / stacked. Plug a pad in at any time: it becomes
Player 2 and the game switches to split-screen on its own.

| | Keyboard + mouse | Controller |
|---|---|---|
| Move | WASD | Left stick |
| Look | Mouse | Right stick |
| Sprint | Shift | L3 |
| Crouch | Ctrl | B |
| Jump | Space | A |
| Interact / get out | **E** | **X** |
| Flashlight | F | Y |
| Throw what you carry | Left mouse (or G) | RB |
| Paper map | M | D-pad Down |
| Whistle | Q | L3 (standing still) |
| Right a tipped-over van | R | View |

Carrying: **E** picks up a loose item (fuel cans, crates, the coolant jug) and **E** drops
it. Looking at something that takes it (the van's fuel filler, the rear rack, the
radiator) turns **E** into that action - hold it to pour.

Paper map (while it is up): mouse / right stick moves the pencil, **Q / E** (LB / RB)
choose a stamp, **left click** (A) places it, **right click** (X) rubs it out, **mouse
wheel or + / -** (Y / B) zooms. The van's dashboard nav points at your most recent
stamp - it never points at Bessi for you.

Driving (once you are in the driver's seat):

| | Keyboard | Controller |
|---|---|---|
| Throttle | W | RT |
| Brake / reverse | S | LT |
| Steer | A / D | Left stick |
| Handbrake on / off (driver or passenger) | Space | B |
| Engine on / off | **Q** | D-pad Up |
| Horn | **H** | L3 |
| Manual gears: move the lever | hold right mouse, move the mouse | hold RB, right stick |
| Manual gears: up / down, that gear | mouse wheel, 1-4, 0, R | RB / LB |
| Headlights | L | D-pad Left |
| Swap seats (stopped) | C | LB |
| Get out (stopped) | E | X |
| Travel journal (parked) | J | RB |
| Swing the nav screen to the passenger / back (either seat) | N | A |
| Phone (on foot too) | arrow Up, then only the arrows: Up / Down choose, Right in, Left back and away | D-pad Right, then D-pad, A, B |

Two door mirrors and a rear-view mirror show the road behind. Swung aside, the nav
screen can only be read from the passenger seat: the driver has to be told the way.

The handbrake is the only thing that holds the van: the red **P** lamp on the dash shows
it is on. Leave it off and the van rolls on any slope, with or without anyone in it.
Pulling away with the engine running lets it off. With the engine off, S is the brake
pedal (it stops a van rolling back after a stall).

**Saving:** only a rose saves. Red rose petals lie in empty places, 21 in all, and combine
three at a time into a Memory Rose. Leaving the game is free: Continue goes on from there. In the parked van, open the travel journal and
write to one of three slots - it tells you the cost first and uses one rose. Load from
the title or pause menu. Saves live in `MPG/appdata/FindingNaresh/saves/`.

You can only get out, or swap seats, once the van has (nearly) stopped. The prompt
under the crosshair always shows what you can do right now; while driving it stays
empty so the road is clear. The control reminder at the top fades after ~14 s.

Other keys: **[ / ]** mouse sensitivity (saved) · **TAB** switch player (solo) ·
**F2** layout · **F11** fullscreen · **F3** teleport both players to the camper ·
**ESC** pause (resume / load / quit; quitting warns about unsaved progress).

## The opening (Milestone C, 5-10 minutes)

A new game starts split: P1 at the homestead beside a nearly dry van, P2 in the
kitchen of their own house across town with a dead torch. Each player has their
own objective line and a read-only phone (**arrow Up** / **D-pad Right**); the story and
the other player text it.

- **P1:** read Naresh's mother's text, start the van and drive to **Town Fuel**,
  fill the empty can at the pump (hold E) and pour it in, then head for P2. The
  roadworks past town puncture a tyre: park on the handbrake, take the spare off
  the back, jack, nuts, flat off, spare on, jack down. Then up P2's steep drive
  (about 20 %; the handbrake holds it there).
- **P2:** batteries from the kitchen drawer (F fits them), the shed's empty can
  filled at the drum, the windmill stamped on the paper map, then watch for the
  van from the upstairs window (or wait by the drive).
- **Pick-up:** stow P2's can and the half coolant jug on the rack (the jug only
  fits the right-hand slot), both get in, and the shared journey carries on
  from "drive up the lane to the windmill". The parents' letter on the porch
  is still there as an extra.

## Milestone A walkthrough

1. **Homestead.** (Before Milestone C this was the start: read the letter on the
   crate by the porch and stow the red fuel can on the van's rear rack.)
2. **The lane** runs east through the little town (Town Fuel) past P2's house, then
   north to the windmill. At the **windmill junction** choose: the
   scenic **Valley Road** (Mirror Lake with a dock, a faded billboard, a red barn) or
   the steep gravel **Ridge Track** (shorter, runs the engine hotter; a lookout tower
   you can climb, a wreck). Both reach **Last Fuel**.
3. **Last Fuel.** The pumps are dead; cans are stashed behind the kiosk - one is empty
   (it is light; the prompt says so). Refuel at the filler on the van's left side.
   Read the info board: it sketches the area onto your paper map.
4. **Pump House Road.** The coolant hose splits on the way: steam, climbing
   temperature, lost power. Push it too far and the engine cuts out until it cools.
5. **The water works** (co-op puzzle). One player works the red hand pump and keeps
   the pressure needle in the green; the other sets valves A and B in the yard so the
   line feeds the **blue** tank - follow the pipes to see which way each valve sends
   the water. Valve B kicks back twice during a two-player fill, briefly stopping
   progress until it is reset. Over-pumping pops the relief valve (a short stall). The blue tank
   gives a coolant jug and a Memory Fragment; pour the jug into the radiator at the
   front of the van.
6. **Optional:** a fragment glints on the tool shed roof - build a crate staircase (one
   crate, then two stacked) to reach it. There are fragments on each route too (the
   dock end, the lookout deck), so a first Memory Rose is within reach.
7. **Clues:** the visitor log by the pump house door and the campsite toward the river.
8. **The old bridge** is out. That is the end of milestone A.

## Van condition

- **Fuel** gauge + HUD bar. Idling burns fuel too (~0.9 L a minute) - switch off when
  you stop. Cargo on the rack raises consumption.
- **Temperature** rises on long climbs and while idling (no airflow).
- **Coolant** (HUD bar): a split hose drains it and the engine heats faster the lower
  it gets; past 122 C the engine cuts out and will not restart until it cools.
- The parking brake holds the van when engaged. With it off, the van can roll on a
  slope even with the engine off or nobody at the wheel.

## Feel pass (2026-09-23)

The first build felt bad to play. An automated play-test (`scripts/dev/PlayTest.gd`)
drove it through the real input path, measured each problem, and was re-run after
every fix. What it found and what changed:

| Problem | Fix |
|---|---|
| ~40% of quick key taps (E, X, F, C) were lost on the 144 Hz monitor; below 60 fps they would fire twice | Input is polled once per physics tick, and taps are latched from input events so none are dropped |
| View and movement updated only 60 times a second on a 144 Hz screen (judder) | Physics interpolation on; mouse look and camera run every rendered frame |
| Solo testing showed half a screen of an idle player | Solo full-screen view by default with no controller; TAB / F2 |
| Driver's view mostly dashboard: a dark plank across the windscreen, huge dials | Cab rebuilt: dash below the sightline, small readable cluster, slight downward default look |
| Nav screen text was buried inside its own box | Centre-console screen facing the passenger, readable, shows distance and direction to Bessi |
| E threw you out of a van doing 45 km/h | Doors only open below ~9 km/h |
| Engine hit 114 °C on one normal lap (warning at 104) | Temperature model retuned: ~88 °C cruising, only long climbs overheat; uphill/downhill were also swapped |
| Parked van crept downhill | This early auto-hold was replaced by a manual parking brake: engage it to hold, release it to let the van roll |
| Walked through rocks, far trees and the rose monuments; walking into the Five Roses plaza put you inside it | Colliders on all of those; the plaza now sits flush on a flat plateau |
| A flipped van could never be recovered | R / View rights it |
| "Sit in the driver's seat" shown for a taken seat, button did nothing | Says who is in it instead |
| No sensitivity setting | [ / ] in game, shown in the pause menu, saved |
| Big shadows read as blue water; glare spot on the windscreen; control hints overlapped gauges | Softer ambient tint, matte glass, prompts moved |
| Engine audio could run dry on a frame hitch | Larger audio buffer; 0 underruns in 12 s of driving |
| `user://` data (13 MB) was being written to C: despite the project setting | See the folder notes above |

Run the windowed play-test behind your other windows:

```
tools/run_test.sh                  (Smoke: base gym controls + one short world check per system, ~2.5 min)
tools/run_test.sh ghat,ghat_menu   (just these scenarios: after a fix, the ones for the change)
tools/run_test.sh set:puzzles      (one area: set:opening / gyms / puzzles / creatures / driving / world)
tools/run_test.sh full             (Full: everything, before a push or a hand-over; GitHub runs it on every push)
tools/run_test.sh resume           (carry on with a run that broke off: crash, timeout, PC restart; done scenarios are skipped)
python tools/gen/layout_check.py  (Road check when roads or hills change, ~2 s)
SHOW=1 tools/run_test.sh drive     (on screen, with sound, to watch it)
```

Each run ends with one summary of all its parts (also saved in
`appdata/playtest/runs/summary.txt`, with a log per part next to it). A failing
part no longer stops the run; a part that crashes or hangs (killed after
`TIMEOUT` seconds, default 3600) does, and `tools/run_test.sh resume` then
carries on from the scenario it was in, keeping the results so far.

By default the window starts at the screen edge, then goes **behind** your other
windows and hands focus back to whatever you were using (about 3 seconds). It is
muted and never grabs the mouse. Click it or its taskbar button to watch (sound comes
on while it has focus); click anything else and it goes back behind. Keys you press
while it has focus reach the game and can fail a check; that scenario is just re-run. It prints `PASS`/`FAIL`
lines, per-scenario times, and `_shots/test_*.png`. The plans (which game
process runs which scenarios) are in `tools/test_plan.sh`, shared with the
headless runner: while working, run the scenarios for the change, then smoke;
the long playthroughs (the opening, the puzzles, the drives) are in the sets and
in full.

## What is in this build

- **Split-screen co-op**: two independent views and HUDs, per-player input isolation
  (keyboard + mouse and a controller never cross over), solo view with TAB for testing.
- **First person**: walk, sprint, crouch, jump, flashlight, contextual prompts with the
  right glyph per device, surface-aware footsteps.
- **Carrying**: physical items with weight (cans, crates, jugs), drop, throw, nudge;
  use-with (pour, stow) and a safety net so physics can never lose an item.
- **The camper**: raycast-wheel driving, seats, dashboard dials and lamps, fuel,
  temperature, coolant, battery, parking brake, rear storage rack, fuel filler,
  radiator, a nav screen that follows your map stamps, right-it-up recovery.
- **The journey map** (greybox, Milestone B): 4 x 4 km with the sea on the east. The
  way out (homestead, town, P2's home, windmill junction, valley road or gravel ridge
  track, Last Fuel, water works, the broken bridge, Ghat hairpins, coast watchtower,
  Bessi beach and the Five Roses), the way back along the coast (fishing village, salt
  pans, estuary bridge, the old rail tunnel, radio mast, Naresh's home) and the drive
  home past the ending watchtower. 17.5 km of road, about 16 minutes to drive all of
  it. Layout checked by `tools/gen/layout_check.py`; built in about 4.7 s in the
  headless build measurement after the world-generation optimization. Places past
  the bridge are simple blocks for now.
- **Paper map**: discovery by travel and info boards, shared stamps, zoom, no
  position marker.
- **Story**: parents' letter, objective line with hints, old texts from Naresh, clues.
- **Water works**: the hose breakdown and the cooling-station co-op puzzle.
- **Memory Fragments, Memory Roses and the travel journal** (three manual save slots),
  title and pause menus, a bookmark on leaving (Continue).
- **Sound**: CC0 effects plus procedural engine, pour, steam and wind.

## Not in this build yet

Milestones C-G: the split opening and tyre puncture, traffic, the crossing puzzle,
creature encounters and hiding, the Five Roses puzzle, Naresh, the return and ending,
settings menu, and a Windows `.exe`. There is no planned health / downed / revive
system: being caught separates the players. Later ideas are in `FUTURE.md`.
`design/PUZZLES.md`, `design/WAY_OUT.md`, `design/CREATURES.md`, `design/NARESH.md`,
`design/BESSI.md` and `design/RETURN.md` are proposals for discussion, not approved
build instructions.

## Architecture notes

`scenes/Main.tscn` is deliberately almost empty: one node running `Boot.gd`. The world
is assembled in code from data tables so it can be iterated on quickly and re-authored
into scene files later without changing the systems.

| File | Role |
|---|---|
| `scripts/core/Boot.gd` | Session root: builds the world, players and split-screen shell; device assignment, menus (title / pause / load), explore ticks for the map. |
| `scripts/core/InputDevice.gd` | One per player. Reads keyboard/mouse or a specific joypad; actions, latching of quick taps, prompt glyphs. |
| `scripts/core/SaveGame.gd` | Journal save slots: collect / apply the whole world state (JSON in `user://saves`). |
| `scripts/core/ToonMat.gd` | Every material in the game. Change the art direction here. |
| `scripts/core/Build.gd` | Primitive-mesh helpers and `interact_area()`. |
| `scripts/player/PlayerRig.gd` | First-person `CharacterBody3D`: movement, look, interaction, carrying, map, journal, seating. |
| `scripts/items/Carryable.gd` (+ `FuelCan`, `CoolantJug`, `Crate`, `MemoryFragment`) | Physical items and pickups. |
| `scripts/vehicle/Camper.gd` | Chassis, driving model, condition systems, dashboard, seats, filler, radiator, rack. Tuning constants at the top. |
| `scripts/vehicle/EngineAudio.gd` | Recorded engine loop with a virtual gearbox, starter sound and procedural road noise. |
| `scripts/world/Route.gd`, `RoadNetwork.gd` | Road and river centrelines: splines, pinned junction heights, nearest queries, chaining. |
| `scripts/world/Landscape.gd` | Height layers, the grid-stamped terrain (mesh + height-map collision), roads, river, pads. |
| `scripts/world/LevelBuilder.gd` (+ `LevelLayout`, `LevelScatter`, `LevelPlaces`, `LevelLandmarks`) | The world's assembly, split by job, each file extending the one before: the layout data and helpers, the trees and rocks, the greybox places, the Milestone A landmarks, then the build order, roads, spawns and items. |
| `scripts/map/MapState.gd`, `PaperMap.gd` | Shared discovery + stamps; the drawn paper map. |
| `scripts/story/Story.gd` | Objectives, hints, story beats, fragments and roses. |
| `scripts/puzzles/CoolingStation.gd` | The water works co-op puzzle. |
| `scripts/audio/Sfx.gd`, `NoiseLoop.gd` | Sample one-shots by name; procedural pour / steam / wind. |
| `scripts/ui/PlayerHUD.gd`, `JournalPanel.gd` | Per-player HUD, notes, objective line; the travel journal. |
| `scripts/dev/PlayTest.gd` | Automated play-test: injects keys, mouse and a virtual gamepad, measures, screenshots. |

Extension points for the next stage: `Build.interact_area()` already gives any object a
prompt and a callback, so carryables, puzzle levers and the journal hook straight in;
`Camper`'s condition fields are plain state ready to be serialised by the save system;
`LevelLayout` holds route and place data; `LevelBuilder` assembles the world.

### Notable technical decisions

- **GodotPhysics3D is forced** in `project.godot` rather than the default, because
  `VehicleBody3D` is best supported there.
- **Terrain collision uses `backface_collision = true`.** `create_trimesh_shape()`
  produced a shape the ray and the wheels fell straight through otherwise.
- **Terrain normals are computed analytically** from the height field instead of from
  triangle winding, which produced flat, unlit ground.
- **Input is polled in `Boot._physics_process`**, not per rendered frame, because every
  consumer of `just_pressed()` runs in the physics step. `InputDevice.feed_event()` also
  latches presses from input events so a tap shorter than one tick still counts.
- **Physics interpolation is on.** The cameras are placed by `PlayerRig._process` from
  `get_global_transform_interpolated()`, so they set their own interpolation mode to off.
- **A stopped van is frozen** (`Camper._update_parked`), because raycast-wheel brakes
  still creep a few cm/s on a 14% grade. Any throttle or brake input unfreezes it.
- **Seated players are never reparented** into the camper. The body stays in the world
  with its collider disabled and is snapped onto the seat marker each physics tick.
  Reparenting a `CharacterBody3D` under a moving `VehicleBody3D` made GodotPhysics
  launch the van at ~19 000 km/h on exit.
- **Positive `engine_force` drives this rig toward +Z**, so drive forces are negated in
  `Camper._physics_process`; `steering` is likewise positive-left while the input is
  positive-right.

## Assets and licences

All art and geometry is generated at runtime from Godot primitives and code. Sound
effects are CC0 samples from Kenney; see `CREDITS.md` for every third-party asset.

## Dev capture mode

`Play.bat` with `-- --shot` appended runs a short scripted sequence and writes
screenshots to `FindingNaresh/_shots/`. Used to review the look without playing:

```
tools/run_game.sh --resolution 1600x900 -- --shot
```

## Play-test without a screen (Linux, GitHub)

`tools/run_test_headless.sh` runs the same automated play-test on Linux with no
window and no graphics card: logic, physics, story and puzzles, but no screenshots,
sound or frame rates. Simulated time is fixed at 60 fps (`--fixed-fps 60`), so a
run gives the same result on any machine. It needs the Linux build of Godot 4.7.1
(`tools/godot/Godot_v4.7.1-stable_linux.x86_64`, or set `GODOT=`):

```
tools/run_test_headless.sh                 smoke
tools/run_test_headless.sh full            everything (what GitHub runs)
tools/run_test_headless.sh waterworks      one scenario
GYM=base tools/run_test_headless.sh        the base gym
```

GitHub runs it on every push and pull request (`.github/workflows/playtest.yml`),
after the road check (`tools/gen/layout_check.py`). The result shows as a green
tick or a red cross next to each commit; the log is attached to the run.
Looks, sound and smoothness still need a run on the PC (`tools/run_test.sh`).
The headless shell script requires the Linux Godot build; the Windows PC uses
`tools/run_test.sh` for local windowed testing.
