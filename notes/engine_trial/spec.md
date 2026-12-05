# Engine trial: Godot 4.7 vs Unreal 5.8 (spec)

Planner: a fresh Claude (Opus 5.5), 2026-12-02, from `notes/engine_trial/plan_task.md`. Read-only planning: nothing
built, no game or editor run, nothing installed. Skills used: game-dev, testing-and-verification,
first-principles-solving, unreal-vfx, project-memory. Shape: brainstorm round 2 + GPT's reply
(`main/notes/brainstorm/2026-12-02_round2*.md`), made concrete here. For: GPT review -> fresh Claude builders -> the
user's report.

**The core, one line:** which engine gives two-player puzzles whose bots and creatures don't get stuck, that restart
cleanly from a still moment, and that an AI can change and replay fastest, judged on merit only (moving the project
is a one-time cost and is NOT counted).

**Main-thread updates folded in (2026-12-02, three of them):** the user picked **C++** for UE. A first install failed
for lack of C: space; the user then freed C: (~14 GB free) and the VS update (to MSVC >= 14.50.35723; 14.50.35717 is on
UE 5.8's banned list) + the Windows SDK (its default C: path) are installing now. So: **path A, C++** (Blueprints only
where C++ is clumsy), with the UE builder's FIRST step a toolchain preflight; **if it fails, path B: Blueprint-only**
(graphs written as text through the editor's Blueprint toolset + editor Python + the MCP server + text `.ini`, as in
the `unreal-vfx` skill), and the UE edit timing is marked "without C++" (section 4.1). The UE project and every UE
cache live on **Z:** (103 GB free); the Godot yard stays on D:. No UE caches on C: (section 8 watches it).

---

## 0. Facts checked for this spec (read-only)

| What | Where / how checked | Why it matters |
|---|---|---|
| Player: capsule r 0.34, height 1.72 / crouched 1.05; walk 4.3, crouch 2.1, sprint 7.6 m/s; accel 12; gravity 22; jump 4.7 m/s | `dev/FindingNaresh/scripts/player/PlayerRig.gd:14-24` | The yard's player numbers |
| Keeper: r 0.30, height 2.6, FOV 110 deg, close sense 3 m, catch 1.5 m, TAKE 7.0 m/s, round walk 1.5 m/s (`KEEPER_SPEED`), eyes at height - 0.27 | `scripts/creatures/Creature.gd:21-25,47`, `:500`; `scripts/world/CoastWatch.gd:877` | The yard's keeper numbers |
| Sight: standing 35 m (day), crouched half that; two rays (head + body); suspicion +1/1.5 per s near, +1/4 per s at the edge, -0.07 per s; "clean" = suspicion < 0.3 | `Creature.gd:26-28,497-545`; `PlayerRig.gd:1159-1176`; tower walk's `tw_clean` | The yard's sight rule (section 2.4) |
| Corner look: sweep 3.0 s outward to 90 deg, hold 1.0, back 1.5, body turns 1.5 (7 s a corner) | `CoastWatch.gd:880-884, 960-990` | The keeper's round (section 2.3) |
| The game's chimney: a box 1.0 x 1.2 x 2.8 lying on its side, yaw 12; a barrel r 0.33, 0.92 high beside it | `CoastWatch.gd:364-368` | The yard's chimney, raised to 1.4 m (section 1.3) |
| Split screen is side by side (P1 left, P2 right) | `scripts/core/Boot.gd:302-304` | Same in both yards |
| Controls: per-player devices read directly (one keyboard can never move the other player); solo test = ONE keyboard, TAB switches player, held keys stay held for the parked one; pad = Xbox layout | `scripts/core/InputDevice.gd:1-70` | "Keyboard + keyboard" = this TAB mode; "keyboard + pad" = P1 KBM, P2 pad |
| The game uses no engine pathfinding (0 uses) | `dev/notes/idea_tests/nav_spec.md` section 0 | C1 / C2 are new ground in both engines |
| UE 5.8.3 at `Z:\app\UE5\UE_5.8`; plugins present: `ModelContextProtocol`, `ToolsetRegistry`, `PythonScriptPlugin`, `Toolsets\EditorToolset` (has a Blueprint text format, `blueprint_dsl.py`), `AIModuleToolset`, `AutomationTestToolset`, `LiveCodingToolset` | `ls Z:\app\UE5\UE_5.8\Engine\Plugins\Experimental\...` | How the AI drives the editor |
| VS Enterprise 2026 at `D:\Core_Apps\MVS\18\Enterprise`, MSVC 14.50.35717 (banned by UE 5.8) when checked; Windows SDK: `C:\Program Files (x86)\Windows Kits\10` had no `Include` / `Lib`, no registry key. Both being installed now (main thread, update 3) | `vswhere`, `ls`, `reg query` | The toolchain preflight decides path A / B (4.1) |
| The editor's Blueprint toolset writes Blueprint graphs from text (an s-expression format: events, functions, if / for / while; "never guess node type ids: look them up first") | `Toolsets\EditorToolset\Content\Python\editor_toolset\toolsets\blueprint_dsl.py`, `skills\blueprint_basics.py` | Path B: how the AI writes UE logic without C++ |
| Free space when checked: C: 3.4 GB (since freed to ~14 GB, then the installs), D: 24 GB, Z: 103 GB | `df -h` | Caches to Z:; videos' frames to Z: |
| Godot 4.7.1 binary: `dev/tools/godot/Godot_v4.7.1-stable_win64_console.exe`; the game's launcher redirects `APPDATA` / `LOCALAPPDATA` and starts `tools/focus_guard.ps1` before a quiet test game | `dev/tools/run_game.sh`, `dev/tools/focus_guard.ps1` | Reused as engine-neutral tools in both yards |

---

## 1. The yard (ONE table, built by hand in each engine; no shared importer)

### 1.1 Frame and conversion (get this right first: the TABLE check in 3.1 catches a slip)
- **Table frame:** metres; `x` right, `y` forward (up the page in the sketch), `h` up. **Facing yaw** (characters,
  cameras): degrees, 0 = facing +y, positive = counter-clockwise seen from above (90 = facing -x). **Box yaw** (objects):
  the object's local x axis turned the same way. Box sizes are `(sx, sy, sh)` along the object's local x, y, up.
- **Godot:** position `(x, h, -y)`; `rotation.y = yaw` (radians) for both facing and box yaw; `BoxShape3D.size =
  (sx, sh, sy)`; ground pitch about +X (positive raises the table +y end).
- **UE:** location in cm `(100x, -100y, 100h)`; box yaw -> UE yaw `-yaw`; facing yaw -> UE yaw `-90 - yaw`; a 1 m
  engine cube scaled `(sx, sy, sh)`; ground pitch = roll of 10 deg with the sign that lifts UE -Y (table +y).
- **Everything logged is in table coordinates** (each engine converts back), so one judge reads both (section 3).

### 1.2 Top-down sketch (not to scale; y up the page)

```
  y
 32 +--------------------------------------------------+  back wall (all 4 walls 4.0 m tall, 0.5 thick)
    |  P1 start (-9,30)            P2 start (2,30) [MC] |  plateau, h 2.116 (y 28..32)    MC = map crate
 28 |--------------------------------------------------|
    |   slope 10 deg, rises with y                      |  P2 watch spot P2W (5,26)
 16 |--------------------------------------------------|
    |                  CS1 x (-4.3,13.6)                |  CS1 = cover behind wall W, crouched
 13 |=========| A |===============|...|=====| B |========|  wall W, 1.4 m high; openings A x -7..-5, B x 5..7
    | [M] box M parked (-15,9)                          |
    |                 CS2 x (0.31,6.88)                 |  CS2 = cover behind the chimney, crouched
  6 |              [====chimney====]o barrel            |  chimney centre (0.5,6), yaw 12; barrel (1.66,5.12)
    |                                                   |
 -2 |      K1 o-------------->----------o K2            |  keeper's round, K1 -> K2 -> K3 -> K4 -> K1
    |         |       G x (1.5,-6.4)    |               |  G = the hut's door (the C1a goal)
 -7 |         |    [     hut      ]     |               |  hut 6 x 4 x 3, centre (0,-9)
    |         ^                         v               |
-16 |      K4 o--------------<----------o K3            |
-20 +--------------------------------------------------+
  x=-20                    0                         20
```

### 1.3 The objects (every one solid, static, on the world collision layer; players and the keeper don't collide
with each other's sight rays)

| Name | Shape | Size (sx, sy, sh) m | Centre (x, y, h) | Box yaw | Notes |
|---|---|---|---|---|---|
| G1 ground flat | box | 40 x 36 x 1.0 | (0, -2, -0.5) | 0 | top h 0 for y -20..16 |
| G2 ground slope | box | 40 x 12.185 x 1.0 | (0, 22.087, 0.566) | 0, **pitched +10** (raises +y end) | top runs (y 16, h 0) -> (y 28, h 2.116) |
| G3 plateau | box | 40 x 4 x 1.0 | (0, 30, 1.616) | 0 | top h 2.116 for y 28..32 |
| Wall N / S | box | 40.5 x 0.5 x 4.0 | (0, 32.25, 1.5) / (0, -20.25, 1.5) | 0 | boundary |
| Wall W / E (yard sides) | box | 0.5 x 52.5 x 4.0 | (-20.25, 6, 1.5) / (20.25, 6, 1.5) | 0 | boundary |
| W1 / W2 / W3 (wall W) | box | 13 x 0.3 x 1.4 / 10 x 0.3 x 1.4 / 13 x 0.3 x 1.4 | (-13.5, 13, 0.7) / (0, 13, 0.7) / (13.5, 13, 0.7) | 0 | leaves openings **A x -7..-5** and **B x 5..7**, 2.0 m clear |
| CH chimney | box | 2.8 x 1.0 x **1.4** | (0.5, 6.0, 0.7) | **12** | game's is 1.2 high; raised so a crouched player (head point 1.05) is hidden from the keeper's 2.33 m eyes beyond ~4 m. Footprint corners: (1.765, 6.780), (1.973, 5.802), (-0.765, 5.220), (-0.973, 6.198) |
| BR barrel | cylinder r 0.33 | h 0.92 | (1.66, 5.12, 0.46) | - | south side, east end; leaves a 0.27 m crevice: blocked for both |
| HUT | box | 6 x 4 x 3 | (0, -9, 1.5) | 0 | door panel (visual) on its +y face at x 1.5 |
| M box M | box | 1.6 x 1.0 x 1.2 | parked (-15, 9, 0.6) | 0 | C2 moves it to (-6, 13, 0.6): fills opening A, 0.2 m gaps |
| MC map crate | box | 0.6 x 0.6 x 0.8 | (3.5, 28.8, 2.516) | 0 | the map lies on top at start |
| MAP | flat box 0.3 x 0.4 x 0.02 | | on MC | | a held item; "use" shows the map overlay (2.6) |

Ground probe points for the TABLE check (downward ray, h expected): (0, 0) 0 · (-10, 10) 0 · (0, 19) 0.529 ·
(5, 22) 1.058 · (-5, 25) 1.587 · (0, 30) 2.116 · (10, -15) 0. Tolerance 2 cm.

### 1.4 Named spots

| Spot | (x, y) | Facing yaw | Use |
|---|---|---|---|
| P1 start | (-9, 30) on the plateau | 180 | every case's start |
| P2 start | (2, 30) | 180 | |
| MC stand | (3.5, 29.6) | 180 | P2 picks up the map here |
| P2W | (5.0, 26.0) | 180 | P2's watch spot (C3) |
| CS1 | (-4.3, 13.6) | 180 | cover: behind W2, just east of opening A |
| CS2 | (0.31, 6.88) | 192 | cover: hugging the chimney's +y face (centre 0.40 m from it) |
| G | (1.5, -6.4) | 180 | the hut door; arriving within 0.5 m = inside, safe |
| K1 / K2 / K3 / K4 | (-8, -2) / (8, -2) / (8, -16) / (-8, -16) | | the keeper's round corners |

### 1.5 Bodies and movement

| | Player (P1, P2) | Keeper |
|---|---|---|
| Capsule | r 0.34, height 1.72; crouched 1.05 | r 0.30, height 2.6 |
| Speeds | walk 4.3, crouch 2.1 m/s; accel 12 m/s2; gravity 22; max floor angle 52; step 0.35 | round 1.5, chase 7.0 m/s; accel >= 30 m/s2 |
| Eyes / sight targets | eye 1.60 standing, 0.95 crouched; sight targets: head = feet + eye + 0.10, body = feet + 0.55 x eye | eye at feet + 2.33 |
| Camera | third person: 3.5 m behind, 1.2 m above the head, looking at the head; turns with the player | - |
| Look input | mouse: 0.15 deg per pixel; right stick full = 180 deg/s | - |
| Nav agent (each engine's own nav) | radius 0.40, height 1.75, climb 0.35, slope 40 | radius 0.35, height 2.6, climb 0.35, slope 40 |

---

## 2. The rules every yard implements the same way

### 2.1 Controls (two modes, both required)
- **KP:** P1 keyboard + mouse (W A S D, Ctrl crouch, E use / pick up, M map, Q shout, mouse look); P2 pad 0
  (left stick move, right stick look, B crouch, X use, D-pad down map, LB shout).
- **KK (the game's solo mode):** one keyboard + mouse; TAB switches which player it drives; keys held at the switch
  stay held for the parked player until let go after switching back.
- One device can never move the other player (the game's rule).

### 2.2 Real inputs only (no position setting except a declared setup line)
- The bot sends inputs at the **device-event level**, the first thing after the operating system:
  - **Godot:** `Input.parse_input_event()` with `InputEventKey` (physical keycode), `InputEventMouseMotion`,
    `InputEventJoypadMotion` / `InputEventJoypadButton` (device 0).
  - **UE path A (C++):** the platform message handler, `FSlateApplication::Get()` as the
    `FGenericApplicationMessageHandler` (key down / up, raw mouse move, controller analog / button), so keys go
    through Slate -> the player controllers -> Enhanced Input like a real device. *I think these entry points are
    right; the preflight (4.1 step 5) proves a key and a stick reach the right player with the window behind.*
    Fallback (20 min cap): `APlayerController::InputKey` per player (one level higher).
  - **UE path B (Blueprint-only):** the device level is C++ only. The preflight looks up the lowest Blueprint node
    that feeds a KEY to one player's input (*I don't know that one exists*); else Enhanced Input's **Inject Input
    For Action / Inject Input Vector For Action** per local player (the ACTION level: the same path a key takes after
    its mapping). Then the device-to-player wiring is skipped, so C4's device rows and the `p2_reads_p1` plant can't
    be proven by the bot in UE: they rest on the user's 3-minute real-device check, else UNTESTED.
  - Report the level each engine used.
- The bot turns with the look input toward its next path point (cap 360 deg/s), then walks with W / the left stick.
  Holds each press at least 2 physics ticks.
- **Declared setup** (positions put by code, never claimed as proven), one line each in the run's meta: C1b's
  keeper and P1 placement; C2's box move and the dormant keeper; the C3 save point's freeze; the keeper's start phase.

### 2.3 The keeper's round (a pure function of time, so the bot can predict it)
- Loop K1 -> K2 -> K3 -> K4 -> K1 at 1.5 m/s on the keeper's nav. Legs: 16, 14, 16, 14 m. On a leg its head looks
  along its way. At each corner (7 s): head sweeps from the arriving direction to the OUTWARD side (the reverse of
  the next leg's direction) over 3.0 s, holds 1.0 s, comes back over 1.5 s, then the body turns to the next leg over
  1.5 s. Loop = 68.0 s. So K2's sweep looks at the yard (+y); K1's looks -x; K3's +x; K4's -y.
- `keeper_pose_at(phase, phase_time)` returns its position, body yaw and gaze yaw; the keeper logs `phase` and
  `phase_time` each heartbeat. Start phase is a declared setup value (`t0`).
- **Chase:** on a heard shout (within 25 m) or when suspicion reaches 1.0, it chases the target's live position at
  7.0 m/s for up to 10 s on its nav path; `caught` when the horizontal centre distance <= 1.5 m. It never teleports
  and has no unstick hop (a stuck keeper is a fail, not something to hide).

### 2.4 The sight rule (identical in both; each engine's own traces, no perception-system defaults)
- Checked 10 times a second. Seen if: within 3.0 m (close sense), OR all of: horizontal angle from the gaze <= 55
  deg; distance <= 35 m standing / 17.5 m crouched; at least one of two rays from the keeper's eye (to the head
  point, to the body point) hits nothing on the world layer.
- Suspicion while seen: + (1/1.5 per s at <= 10 m, falling linearly to 1/4 per s at the range limit); while not
  seen: -0.07 per s, floor 0. **Spotted** = suspicion >= 0.3 (logged event).
- `would_be_seen(point, stance, keeper_pose)`: the same rule for a hypothetical body at `point` and a keeper pose
  (from 2.3). Both engines may use this same sight information; nothing else about the keeper is read.

### 2.5 The bot's WHEN rule (same in both) and WHERE (each engine's native way, optional)
- **WHEN:** at a cover spot (crouched, still), before the next leg: take the leg's path from the engine's nav,
  sample it every 1.0 m; go only if, for every sample `p_i` reached at `t_i` = path distance / 2.1 m/s, the keeper
  predicted at `now + t_i + 0.5 s` can't see `p_i` crouched. Re-check 10 times a second while waiting; the wait has
  a 70 s cap (more than one loop) -> INCOMPLETE "no window".
- **WHERE (optional, max 20 builder min per engine, report which ran):** UE: a runtime route cost (a nav modifier
  carried by the keeper over its view area, a costly nav area class, dynamic-modifier nav generation). Godot: no
  moving per-area cost exists (regions only: `travel_cost` / `enter_cost`), so a fixed costly band or nothing. A
  cost changes WHERE the path goes, never WHEN to step out; C1a is judged on the WHEN rule's result.

### 2.6 The map (the held item for C3)
- E (P2: X) at the crate picks it up; it attaches to the holder's hand point. M (P2: D-pad down) toggles an overlay
  on the holder's half of the screen: the yard drawn top-down from the table, a dot for the holder and a dot for the
  keeper (live positions). It logs `map_dot` (the keeper dot's table position) when shown.

### 2.7 Plants (a planted failure per case)
- Command line: Godot `-- --plant <name>`, UE `-plant=<name>`. Read only at the line it breaks; nothing judges by
  it (the judge only labels the run). Required plants: `table_off` (chimney placed 0.5 m off in x), `bot_no_wait`,
  `keeper_straight` (keeper steers straight at its goal, no path), `box_off_map` (the moved box doesn't change the
  nav), `save_drops_holder` (the save skips who holds the map), `p2_reads_p1` (P2's controls read P1's device).

---

## 3. Running, watching and judging (engine-neutral, one judge for both)

### 3.1 The run record (each engine writes the same JSONL)
- **How it's written (same in both):** the game prints each record as one log line `TRIAL|{json}` (UE: `UE_LOG` /
  Print String to the log, launched with `-abslog=<run_dir>\engine.log -FORCELOGFLUSH` so lines reach the file at
  once; this also works on path B, where a Blueprint has no plain "write a file" node. Godot: `print()` to stdout redirected to `engine.log`, with the
  project setting `application/run/flush_stdout_on_print` on). `watch.py` copies the `TRIAL|` lines into `run.jsonl`
  as they arrive. One parser for both engines.
- `results/<engine>/<case>/<run_id>/run.jsonl`, first line `{"kind":"meta","engine","engine_version","case",
  "plant","seed","t0","res":[1920,1080],"input_level","build_stamp","declared":[...]}`.
- Heartbeat every 0.25 game s: `{"kind":"hb","t","wall_ms","p1":[x,y,h,yaw,stance],"p2":[...],"keeper":[x,y,h,
  body_yaw,gaze_yaw,state,phase,phase_time],"susp","seen":[...],"bot":{"goal","waiting","path":[[x,y],...]},
  "frame_ms"}` (the path only when it changes).
- Events: `table` (6 markers + 7 ground probes, table coordinates), `arrive`, `spotted`, `caught`, `stuck`,
  `box_moved`, `contact` (bot or keeper within 0.02 m of a named object, from the engine's own query), `saved`,
  `loaded`, `released`, `sweep_start`, `map_use`, `map_dot`, `first_input` (wall ms), `shot` (file), `case_end`,
  `error`.
- `build_stamp` (the "did my edit land" guard): UE: a `-game` run loads the DLL on disk and the SAVED assets. Path A:
  the module's compile time (a generated header) vs the newest file in `Source\` (a Live Coding patch changes only the
  open editor, so a `-game` run would test old code). Both paths: the launcher (`ue.ps1 run`) first has the open
  editor save every changed asset (editor Python, save dirty packages), refuses to start if any stays unsaved, and
  writes the newest `.uasset` time into the meta line. Godot: the hash of the scripts read at start. The judge gives
  **TEST (stale)** when a stamp is older than the newest edited file.
- Engine log: Godot stderr to `engine.log`; UE `-abslog=<run_dir>\engine.log`.

### 3.2 Tools (job J0, section 6), in `D:\mine\Agentics\T3_Code_Works\FindingNaresh\engine_trial\judge\`
- `watch.py <run_dir> --case X --pid <pid> --deadline s`: runs in the foreground while the game runs, reads the
  JSONL every 1 s, prints only changes (step, events, warnings), and **kills the game at the first**: no heartbeat
  for 5 s wall (NOT HEALTHY), the bot not waiting and moving < 0.3 m in 2.0 game s (STALLED), the keeper chasing and
  moving < 0.3 m in 1.0 game s outside catch range (STALLED), an engine error line (Godot `SCRIPT ERROR` / `ERROR:`;
  UE `Error:`, `Fatal`, `Ensure condition failed`, `Accessed None`), the case deadline. This is "check every few
  seconds" made a tool, not a habit.
- `judge.py <run_dir>`: one verdict per run, earliest first: **TEST** (bad record, stale build, TABLE check off),
  **NOT HEALTHY**, **STALLED**, **FAIL** (names the check), **INCOMPLETE** (names the missing work), **PASS**. It also
  draws the **plan view** (table geometry, both players' and the keeper's tracks, the keeper's cone at named
  moments, spotted / caught / contact marks) to `plan.png`: the same picture style for both engines.
- `window_check.py`: from the table, the round (2.3) and the sight rule (2.4, rays against the boxes and cylinder),
  lists for each C1a leg the times in the 68 s loop when the WHOLE leg is unseen. Run before any engine is built:
  if a leg has no window, the yard is wrong, not the engines (fix the table, tell the main thread).
- `prove.py <engine> <case>`: runs the case clean and with its plant; **PROVED** only when the clean run PASSES and
  the planted run FAILS on the named check.
- Fixtures: a hand-made passing and failing JSONL per check; `judge.py` must give the right verdict on each before
  any engine run counts.

### 3.3 The cases

Every case first passes the **TABLE check** (the `table` event: markers K1-K4, chimney centre, P1 start within 2 cm
of the table; the 7 ground probes within 2 cm). Plant `table_off` must turn it to TEST.

**C1a: through cover, unseen.** Keeper live on its round. P1 bot crouched from P1 start -> CS1 -> CS2 -> round an end
of the chimney -> G, the WHEN rule at the start, CS1 and CS2; nav paths between spots; preferred way through A. P2
stands at its start. 3 runs, keeper start phase `t0` = 0, 23, 46 s into its loop.
- PASS a run: arrives at G (<= 0.5 m) within 150 game s; max suspicion < 0.3 throughout; no stall outside waits; no
  `contact` with the chimney or barrel; logs which end it rounded. Case: PASS 3 / 3, PARTLY 2 / 3, else FAIL.
- Plant `bot_no_wait`: must be spotted in at least one of the 3 runs (`t0` = 0 puts the K2 sweep on the open leg).
- Pictures: the plan view per run; a window shot (both halves) as P1 rounds the chimney's end.

**C1b: the keeper lured round the same corner.** Declared setup: P1 standing still at T, the keeper at K facing P1,
in its round state, at 3 angles through the chimney's centre: broadside, past the barrel, end-on:

| Angle | P1 at T (x, y) | Keeper at K (x, y) |
|---|---|---|
| 0 (broadside) | (-0.415, 10.304) | (2.163, -1.825) |
| 50 (past the barrel: the straight line clips it) | (-3.384, 8.065) | (7.562, 2.245) |
| 75 (end-on, along the chimney) | (-3.894, 6.230) | (8.489, 5.582) |

P1 presses shout (a real Q / LB press) -> the keeper chases. PASS a run: `caught` within 10 game s of the shout; no
STALLED; logs min clearance to chimney / barrel and path length. Case PASS 3 / 3, else FAIL with the angle named.
Plant `keeper_straight`: at least one angle fails (broadside will). Pictures: the plan view; a window shot at the
catch.

**C2: a moved box.** Keeper dormant at (15, -18), sight off (declared). P1 bot walks (standing) from P1 start to CS2.
- C2-0 control: nothing moves -> must cross wall W through **A** (x -7..-5 at y 13). Proves A is preferred.
- C2-1: when P1 first goes below y = 22 (on the slope, ~9 m from A), box M moves to (-6, 13) (declared) -> must cross
  through **B** (x 5..7), never `contact` box M, no stall, arrive at CS2 within 30 game s. Logs the re-plan delay
  (game s from the move to the first input turned toward B) and the nav update cost (ms).
- Plant `box_off_map`: the bot heads for A and stalls or touches the box -> FAIL. Pictures: plan view of C2-0 and
  C2-1 side by side; a window shot at the re-route.

**C3: load still, then trigger.** A mini walk with real inputs: (1) P2 walks to the MC stand, presses use -> holds the
map; (2) P2 walks to P2W; (3) P1 bot crouches to CS1. The keeper waits dormant at K1 until step 3 ends (declared),
then walks to K2. (4) **Step start = the tick the keeper reaches K2.** The world freezes in that tick (Godot: the
tree paused; UE: the game paused / time dilation 0) and is saved with **the engine's own save system** (UE: a
`USaveGame` subclass, `SaveGameToSlot`; Godot: the builder's pick of Godot's own tools, e.g. a `Resource` +
`ResourceSaver`, or JSON via `FileAccess`). The process quits.
Relaunch with `--load step4` -> load: all bodies at the saved poses, speeds zero, P1 crouched, the map in P2's hand,
the keeper at K2 with its corner timer at 0, world still. Hold still 1.0 s; a window shot (both halves). **Release
once:** the keeper's sweep starts. (5) P2 presses map; P1 goes on to CS2 under the WHEN rule.
- Checks: `c3.still` (from load to release nothing moved > 1 cm or turned > 0.5 deg, and every body within 2 cm /
  1 deg of its saved pose); `c3.held` (the map attached to P2's hand point, <= 5 cm, and P2's held item = map);
  `c3.views` (each half of the still shot is not blank: pixel spread above a floor; the builder looks too);
  `c3.release` (exactly one `sweep_start`, within 0.2 s of release; the keeper then walks to K3); `c3.map` (overlay
  on within 0.5 s of the press; `map_dot` within 1 m of the keeper); `c3.p1` (P1 at CS2 within 60 game s);
  `c3.like_fresh` (a fresh run with no reload, released the same way: the keeper's position 5 s after release within
  0.3 m of the loaded run's; not bit-exact, the user's own rule).
- Plant `save_drops_holder` -> `c3.held` FAILS. Measures: save + load code size (lines; nodes if any Blueprint),
  save file size, relaunch-to-still seconds, builder minutes on C3.

**C4: co-op basics.**
- `c4.split`: side by side at 1920 x 1080 windowed, P1 left, P2 right, each camera following its player; the window
  shot shows both.
- `c4.inputs` in KP and KK: W for 1 s moves only the driven player (>= 3 m; the other < 1 cm); 200 px of mouse turns
  only its yaw; P2's left stick for 1 s moves only P2; KK: TAB then W moves P2 and not P1; the kept-key rule (hold
  W on P1, TAB: P1 keeps walking, P2 still). Plant `p2_reads_p1` -> FAIL.
- `c4.perf` (run in J5 for both engines back to back, nothing else running): both players at their starts facing the
  yard, the keeper on its round; 10 s warm-up + 60 s measured; 1920 x 1080 windowed, vsync off, no frame cap, behind
  the user's windows, muted. In-engine frame ms each frame (median, p95, p99, max); outside sampler every 1 s
  (private MB, working set MB, CPU %; `main/tools/method/cpu_sampler.ps1` copied). Each engine's new-project
  rendering defaults (UE: Lumen GI, virtual shadow maps, TSR; Godot: Forward+), plus the builder's tuned settings if
  it tuned: both reported, and the report says the pictures differ in quality.
- `c4.two`: two instances at once, each running the perf scene for 60 s: both frame stats + total memory.
- `c4.behind`: every launch of every case: the foreground window, sampled every 50 ms by a small outside script from
  launch to exit, is never a game or editor window (the user's keyboard rule). The launchers start the focus guard
  first (copied from `main/tools/focus_guard.ps1`; UE: process name `UnrealEditor`).
- **Real devices:** injection proves routing from the device-event level up. The user's own keyboard + pad is an
  optional 3-minute check per engine at the report (press W, TAB, the pad stick: who moves); not done = UNTESTED.

**Deferred, named UNTESTED in the report:** random start / end pairs, a ladder, crowd avoidance, the isolated
no-path refusal, a carried box's width, the van (vehicle feel), the real tower.

### 3.4 Watching, recording, pictures
- Every run: the launcher starts the game behind the user's windows, then `watch.py` in the foreground with the
  case's deadline; the builder reads what it prints (every change shows within ~1 s) and looks at the stop shot on
  any non-PASS. Never only the end.
- **The video** (the project rule): per engine one clean recorded take of C1a (`t0` = 0) + C1b (broadside).
  Godot: `--write-movie <file>.avi --fixed-fps 30` (compact MJPEG). UE: `-benchmark -fps=30 -dumpmovie` writes every
  frame as an image (*I think; the preflight proves it*) to `Z:\FindingNaresh_engine_trial\frames\`, then ffmpeg ->
  mp4 in `engine_trial/results/`, frames deleted. Fallback: window shots at the named moments only, video UNTESTED.
  Frame-time runs are never recording runs.
- Pictures per case per engine: the judge's plan view + the window shot(s) named in 3.3. The builder looks at every
  one before calling a case PASS (frame grid for videos: `ffmpeg -vf fps=1,scale=400:-1,tile=5x6`).

---

## 4. Per engine: where it lives, how the builder drives it

### 4.1 Unreal 5.8: C++ first; Blueprint-only if the toolchain preflight fails
- **Project:** `Z:\FindingNaresh_engine_trial\ue_yard\UEYard.uproject`, its own local git (`.gitignore`: `Binaries/`,
  `Intermediate/`, `Saved/`, `DerivedDataCache/`). The `.uproject`, `Config\*.ini` and (path A) `Source\` are written
  by hand as text. Run records are copied by the launcher to
  `D:\mine\Agentics\T3_Code_Works\FindingNaresh\engine_trial\results\ue\`.
- **Caches, all on Z:** under `Z:\FindingNaresh_engine_trial\_ue_cache\`. The launcher
  (`engine_trial\tools\ue.ps1`; every build, editor and game start goes through it) sets `UE-LocalDataCachePath =
  ...\_ue_cache\ddc`, `TEMP` / `TMP = ...\_ue_cache\tmp`; the project's `Config\DefaultEngine.ini` sets
  `[Zen.AutoLaunch] DataPath=Z:/FindingNaresh_engine_trial/_ue_cache/zen` (*I think that key; the preflight checks
  the running zenserver's `--data-dir`*). A Zen server already running from another project with a C: data path is
  stopped first, only if no other UE editor is open. **The C: watch:** before and after every UE session, C: free
  bytes + the sizes of `%LOCALAPPDATA%\UnrealEngine`, `%LOCALAPPDATA%\UnrealBuildTool`, `%APPDATA%\Unreal Engine`,
  `%LOCALAPPDATA%\Temp`; stop rule in section 8.
- **Shared by both paths:** nav agents, runtime nav generation, split screen (two players side by side; pad 0 to
  player 2 via the "skip assigning gamepad to player 1" setting), rendering and input settings in `Config\*.ini`
  (text); the level built by ONE re-runnable editor Python script from the table (engine cubes scaled, the cylinder,
  a nav bounds volume, lights, the spots as named markers); Enhanced Input assets (KBM for player 1, pad for player 2)
  and plain colour materials made by editor Python.
- **Nav:** two supported agents (`Player` r 40 cm, h 175; `Keeper` r 35, h 260; step 35; slope 40), Recast,
  runtime generation **Dynamic** (C2 needs it; Dynamic Modifiers Only + a nav modifier on box M is fine if it's the
  normal way: say which). The keeper uses its AI controller's path following on the `Keeper` agent; the bot queries
  paths for the `Player` agent.
- **Driving the editor** (`unreal-vfx` skill): plugins `ModelContextProtocol`, `ToolsetRegistry`, `EditorToolset`,
  `PythonScriptPlugin`, `AIModuleToolset`; MCP autostart port 8000 (8001 if taken), Python remote execution on,
  `bThrottleCPUWhenNotForeground=False`; the editor OPEN BEHIND other windows, **never minimized** (a minimized editor
  stops its viewport; captures fail); restore with `ShowWindow(hwnd, 4)` (no focus). Skill traps: code containing the
  text `.py` is read as a file path; `unreal.Rotator(roll, pitch, yaw)` order; `create_asset` returns None if the
  asset exists.
- **Every counted case run is a separate `-game` process** (`UnrealEditor.exe UEYard.uproject /Game/Yard -game
  -windowed -ResX=1920 -ResY=1080 -nosound -abslog=... -FORCELOGFLUSH -case=... -plant=...`), like the Godot game, so
  the editor never affects a run; PIE only for the builder's own quick looks. *I think `-game` can run beside an open
  editor (the preflight proves it; else close the editor before counted runs, and the cycle time says so).*

**Path A, C++ (the user's pick; used when the preflight's step 0 passes)**

| Part | How |
|---|---|
| Game mode (creates local player 2), player character, per-player input routing incl. TAB swap, keeper character + controller (round, sight with line traces, suspicion, chase), bot driver (path query, WHEN rule, device-level injection, 2.2), case runner (command line, steps, `TRIAL|` lines, plants, screenshots, quit), save / load (`USaveGame` subclass), map overlay (each player's HUD canvas) | C++ in `Source\UEYard\` |
| Blueprint child classes only to assign meshes / materials to the C++ classes (no graphs) | Blueprint, made by editor Python |

- **Edit -> run:** UBT (`Engine\Build\BatchFiles\Build.bat UEYardEditor Win64 Development -Project=... -WaitMutex`)
  with the editor closed, or Live Coding with it open (logic-only changes; new classes / properties need a full
  build). Live Coding patches only the open editor: a `-game` run loads the DLL on disk, so the stale check (3.1)
  compares the module's compile time with the newest source file. Every build's seconds logged.

**Path B, Blueprint-only (only if step 0 fails; the UE edit timing is then marked "without C++")**

| Part | How |
|---|---|
| The same logic list as path A | Blueprint graphs written in the editor toolset's text format (`blueprint_dsl.py`; look node ids and pin names up, never guess), compiled + saved through the editor; each graph's text kept in git as `bp_src\<name>.lisp` (the source, re-applied on a rebuild) |
| Save / load; map overlay | a SaveGame Blueprint class + Save Game To Slot / Load Game From Slot; HUD draw nodes |
| Run records | Print String to the log (Blueprint has no plain file-write node), the same `TRIAL|` route as 3.1 |

- What path B changes: the bot's input drops to the action level (2.2), so C4's device rows rest on the user's check;
  no compile step, but graph round-trips through an experimental text format; the stale check compares the newest
  saved `.uasset` (the launcher saves every changed asset first). Path A fixed later = a separate UE column in the
  report, never mixed.

**Preflight = job J1p (one-time setup, outside the 2 h build clock, cap 60 min), in this order:**
0. **Toolchain (decides the path):** write the minimal C++ project by hand (`.uproject` with one module,
   `Source\UEYard\UEYard.Build.cs` + module files, `UEYard.Target.cs`, `UEYardEditor.Target.cs`) and run `Build.bat`
   through the launcher. Pass: the log names MSVC >= 14.50.35723 (not 14.50.35717) and a Windows 10 SDK, and the
   build succeeds; record the clean build seconds and a one-line incremental rebuild's seconds. Fail, 15 min cap: stop
   trying, write the exact UBT error line, tell the main thread, take path B (drop `Modules` / `Source\`). Never
   install anything from a child.
1. `Config\DefaultEngine.ini` (Zen path, nav agents, split screen) + `Config\DefaultEditorPerProjectUserSettings.ini`
   (MCP autostart, Python remote execution, no CPU throttle in the background), written as text.
2. First editor open through the launcher (behind windows): shader compile minutes; the C: watch shows no growth;
   Z: `_ue_cache` grows; zenserver's data dir is on Z:.
3. MCP `initialize` answers; one Python remote command answers. A tiny logic round trip on the chosen path (A: a C++
   actor that prints `TRIAL|{"kind":"meta"}` on start and quits; B: the same as a 3-node graph through the text
   tools): edit, build or compile, save, run `-game`, the line is in the log within 1 s. Record the seconds from the
   edit's save to that line: the first warm edit-to-replay number.
4. A `-game` run of an empty level behind the user's windows: the focus check passes; the window still draws (two
   window shots 1 s apart differ while a cube spins); it runs beside the open editor (or record that it can't).
5. Input smoke: the injection level reached (2.2), proven by one move reaching local player 1 and one reaching
   player 2, with the window behind.
6. `-dumpmovie` smoke: 30 frames written to Z:.
Each step's result + minutes into `engine_trial/results/ue_preflight.md`, the path taken on its first line.

### 4.2 Godot 4.7 (GDScript)
- **Project:** `D:\mine\Agentics\T3_Code_Works\FindingNaresh\engine_trial\godot_yard\project.godot` (in
  engine_trial's git). Binary copied to `engine_trial\tools\godot\` (gitignored). Launcher `engine_trial\tools\
  godot.sh`: `APPDATA` / `LOCALAPPDATA` -> `godot_yard\appdata\` (as the game's `run_game.sh`), the focus guard,
  `--resolution 1920x1080`, `--audio-driver Dummy`, `-- --case X --plant Y`.
- **All GDScript + text scenes** (the AI writes `.tscn` and `.gd` directly; no editor needed, no C#, no
  GDExtension). No game code reused, and the builder reads none of the game's scripts (numbers come from this table).
- **Nav:** two navigation maps (agents of different sizes can't share one): a `NavigationRegion3D` per map baked from
  the yard's static colliders (`parsed_geometry_type` static colliders, world layer only), player map (r 0.40, h 1.75)
  and keeper map (r 0.35, h 2.6), cell size 0.2 / height 0.1; wait for the map's first sync before any query (a query
  on a fresh map returns an empty path). Keeper: `NavigationAgent3D` on the keeper map. Bot:
  `NavigationServer3D.map_get_path` on the player map. C2: the builder's pick of Godot's way (an async rebake of the
  region after the box moves, ms logged, is the honest "the map changes" path; a `NavigationObstacle3D` only steers
  avoidance and doesn't change the path).
- **Setup** (first part of J2, recorded apart, outside the 2 h, cap 15 min): copy the binary, skeleton project, the
  same smokes as UE's steps 4-6 (behind-window draw, injected key + stick to the right player, `--write-movie`).
### 4.3 What the game's existing code would add on the Godot side (for the report; not counted)
The yards start fresh on purpose. The real Godot game already has, and a move to UE would have to rebuild: per-player
device input incl. TAB solo mode (`InputDevice.gd`), side-by-side split screen, the walk runner with watched steps,
save points and exact resume (`PlayTest.gd`, `ResumeV1.gd`, autoq), the stuck watcher (`MoverWatch.gd`), planted-bug
switches (`Plant.gd`), the focus guard and recording tools, the creature's full senses. It has **no** engine
pathfinding, so for C1 / C2 it adds nothing; for C3 its exact resume is a different (heavier) design than "load
still, then trigger".

---

## 5. The unseen edit (how it's run and timed; the edit itself is the referee's, kept from every builder)

- **Order:** Godot first, then UE (the yards went UE first: swapped).
- **Who:** a FRESH Claude child per engine (J3, J4), never a yard builder. It gets only the referee's task file
  (`engine_trial\edit\edit_<engine>_task.md`, the same change in both, written after both yards are done) and the
  yard's `HANDOVER.md`.
- **The yard's HANDOVER.md** (written by each yard builder in its last 15 min, one page, this template): how to open /
  build / run a case (exact commands), where each part lives (file list), how to add a case step, a check (JSONL
  event + judge rule) and a plant, the tuning values and where they live, known traps. GPT reads both before the edits
  (5 min) for equal detail; a thinner one gets fixed by the main thread before its edit starts.
- **The clock:** starts when the child receives the task (its first action writes the wall time to
  `results\<engine>_edit_clock.md`; the main thread notes the launch time too). Stops at **a recorded pass after
  reopening the project:** UE editor fully closed and reopened (cold open timed separately), Godot from a fresh
  process; then the judge PASSES the new check, C2-1 still PASSES (nothing broke), and the change's planted version
  FAILS its check; the take is recorded. Cap 30 min -> INCOMPLETE with where it stood.
- **Recorded:** total minutes, split (reading, editing, build / compile waits, runs); retries (each failed run);
  manual help (any message beyond the task and "carry on", any human click on a dialog), each with its minutes; the
  cold-open seconds; **three warm edit-to-replay times**: the referee names one tuning value and three settings; per
  setting, from the edited file's save time (mtime) to the run's `first_input` wall ms (it includes any compile and
  launch; the child may implement the value wherever its engine normally would, and says where).
- A usage-limit stop pauses the clock (the gap logged); the main thread relaunches on the other account.

---

## 6. The jobs (one fresh Claude child each, from its own task file in `engine_trial\tasks\`; personal account first)

| Job | What | Cap | Report (its last message + a file) |
|---|---|---|---|
| J0 judge | `engine_trial\` folder + its local git; the judge tools (3.2) with fixtures; `window_check.py` run on the table (windows per C1a leg); launch / focus-check / sampler scripts copied and adapted for both engines | 0.4 h (from the shared hour) | the windows found, fixture results, tool list |
| J1p UE preflight | 4.1's steps 0-6 (step 0, the toolchain, picks path A or B); run once the main thread says the installs are done | 60 min, one-time setup, outside the build caps | the path taken (+ the UBT line if B); each step pass / fail + minutes; build seconds (A); input level; shader minutes; C: watch numbers |
| J1 UE yard | yard + TABLE, split + inputs (C4 inputs), C2, C1b, C1a, C3, proofs, video, HANDOVER, on the path J1p chose | **2.0 h** | the path (A C++ / B Blueprint); per case verdict + PROVED / not + pictures; minutes waiting on builds, compiles, saves, editor opens; setup vs build minutes; path B: graph text that failed to apply (count, why); what it changed from this spec and why; the input level used |
| J2 Godot yard | same list, setup first (15 min, apart) | **2.0 h, reserved even if J1 overran** | same shape |
| J3 Godot edit | section 5 | 0.5 h | section 5's record |
| J4 UE edit | section 5 | 0.5 h | section 5's record |
| J5 measure + report | C4 perf + two-instance runs for both engines back to back (nothing else running, UE editor closed), any rerun a proof needs, the report draft (section 7) | 0.6 h (rest of the shared hour) | the report path |
| G1 GPT review | reads the spec, results, judge outputs, plan views, videos' frame grids, HANDOVERs, clocks, code; per row keep / doubt with evidence; fairness (same rules, same judge, equal time); builds and runs nothing | review time, ~0.3 h | `engine_trial\review_gpt.md` |

- **Build order inside a yard job** (most decisive and most reused first, so a stopped job still leaves something the
  edit can use): setup check -> yard + TABLE + runner / JSONL -> split screen + both players + C4 inputs -> C2 (the
  bot + nav) -> C1b (keeper chase) -> C1a (sight + WHEN) -> C3 (save / load + map) -> proofs -> video -> HANDOVER.
  At 1:00 write progress to `results\<engine>_clock.md`; at 1:45 stop features, write HANDOVER, commit; 2:00 hard stop.
- **Per case loop limit (both engines, same):** 20 builder minutes on one case without a PASS -> record its verdict
  and pictures and move on (no test-bench detours inside a 2 h trial).
- **A PASS counts only if PROVED** (its plant failed it); a PASS without a proof is reported PARTLY.
- GPT runs on the work account (GPT Astra 6.2, high, Standard tier), per the project rule.

---

## 7. The report the user gets (plain words; `engine_trial\report\report.md` + pictures + videos)

1. **One table**, a row per case, a column per engine: works / doesn't / untested, + the plan view and the window
   shot. Rows: hiding behind cover (C1a, x / 3), the keeper getting round the chimney (C1b, x / 3), a box moved in
   the way (C2), restarting from a still moment with the map in hand (C3), two views + both control sets (C4).
2. **The edit:** minutes from receiving it to a recorded pass, retries, help needed, cold-open seconds, the three
   warm change-to-replay times; the UE column says "C++" or "without C++" (the path that ran).
3. **Co-op basics:** frame times (median / worst 1 %) and memory at 1920 x 1080 split screen, two at once, behind the
   user's windows (yes / no); the input level each engine reached; the real-device check (done / untested).
4. **Build cost:** setup minutes (one-time) and build minutes per engine; compile waits in UE.
5. **The decision rule applied** (plain words): prefer the engine that delivers the required co-op behaviour (all
   five rows working) AND the shorter repeatable puzzle-edit cycle (edit minutes + the median warm replay time).
   Timings **overlap** when they differ by less than 25 % or 5 min. A case one engine passes (proved) and the other
   fails is a point for the passer. If cases are unfinished, or the cases and the edit point different ways, or
   timings overlap: name the ONE remaining test that could change the pick (e.g. "a second unseen edit in both").
6. **Not tested:** random pairs, ladder, crowd avoidance, no-path refusal, a carried box, the van's feel, the real
   tower. If one engine leads: next, one representative tower corner in it, and the user drives the van on a slope
   (braking, turning).
7. **What the Godot game already has** (4.3), not counted.
8. **Licence:** Godot is MIT (keep the notice). Unreal: 5 % royalty on lifetime product revenue above US$1 million
   (Epic's standard terms, with exclusions).

---

## 8. Risks that could waste the budget, and the stop rule for each

| Risk | Stop rule |
|---|---|
| Toolchain: UBT still finds the banned MSVC or no SDK | J1p step 0, 15 min: stop, write the exact UBT line, tell the main thread, take path B; never install from a child |
| Path A: C++ builds eat the 2 h | every build's seconds logged; one build + launch cycle > 5 min: say so, iterate with Live Coding + PIE, count only `-game` runs after a UBT build |
| Path A: Live Coding, then a `-game` run tests old code | the stale TEST verdict (3.1) |
| Path B: something needs C++ | find the Blueprint / Python / ini way for 15 min, then record that part UNTESTED, reason "needs C++" |
| Path B: the Blueprint text format is experimental (wrong node ids, a graph won't compile) | look node types and pin names up first (the toolset's rule); 3 failed compiles of one graph: rebuild it smaller, then the 20-min case limit; count every failed apply for the report |
| **C: fills** (UE writes caches to `%LOCALAPPDATA%` despite the redirects; C: is small and the toolchain now lives there) | J1p records C: free after the installs as the baseline; then C: free < 3 GB, or > 200 MB growth in one session, or any watched folder > 50 MB growth: stop at once, close UE, report the folder |
| Zen DDC won't move to Z: | 15 min trying, then stop and report (no guessing at more ini keys) |
| First shader compile is long | recorded as setup; J1p over 60 min: stop and report; the main thread decides (more setup time, or UE UNTESTED for what's left) |
| MCP server / experimental plugins won't start, or port taken | 10 min, then Python remote execution only; then `UnrealEditor-Cmd.exe -run=pythonscript` for the level script; report which |
| Minimized editor stops the viewport | never minimize; runs are `-game` processes, so case pictures never depend on the editor's viewport |
| Unfocused editor ~8 fps slows scripted calls | `bThrottleCPUWhenNotForeground=False` + `t.IdleWhenNotForeground 0` |
| Editor waits eat the 2 h (graph compiles, saves, `-game` start-up, the editor's own slowness) | every wait's seconds logged; one edit -> run cycle > 5 min: say so, iterate in PIE, count only `-game` runs |
| A `-game` run tests an unsaved asset | the launcher saves first and the stale TEST verdict (3.1) |
| `-game` can't run while the editor holds the project | close the editor before counted runs; the cycle time includes the reopen; reported |
| No injection reaches a game behind windows | 20 min, then the next level down (2.2); report the level; never bring the window to the front |
| The UE game window takes focus at launch | the focus guard adapted to `UnrealEditor`; the focus check fails the run otherwise |
| `-dumpmovie` / `--write-movie` fails | 10 min, then window shots only; video UNTESTED for that engine |
| C1a has no window (a yard design bug, not an engine one) | `window_check.py` in J0 before any engine work; fix the table there |
| A case loops | 20 builder min per case, then its verdict and move on (6) |
| A child stops at the usage limit | the clock pauses; relaunch on the other account (project rule), a new child with "carry on" |
| Two engines measured under different PC load | perf only in J5, back to back, nothing else running; CPU % logged beside every timing |

---

## 9. Cost check against the caps

| Line | Hours | Cap (round 2) |
|---|---|---|
| J1 UE yard | 2.0 | 2.0 |
| J2 Godot yard | 2.0 | 2.0 |
| J3 + J4 edits | 1.0 | 2 x 0.5 |
| J0 judge 0.4 + J5 measure / report 0.6 | 1.0 | 1.0 shared |
| **Builder total** | **6.0** | **~6** |
| Outside the caps (one-time setup, recorded apart) | J1p <= 1.0, Godot setup <= 0.25 | "setup recorded apart" |
| Outside (not builder time) | GPT HANDOVER look 0.1, G1 review ~0.3, the referee's edit task, the user's optional device check 2 x 3 min | - |

Wall clock if run one after another: about 7.5-8.5 h. J0 and J1p can run at the same time (J0 is Python only).
Game minutes per engine: ~20-25 (C1a 6 runs incl. plants ~9 min, C3 3 runs ~6 min, the rest short).

---

## 10. Doubts: what could make the trial unfair or its answer weak

1. **2 h per engine is tight for this list** (a yard, two nav agents, a keeper with sight, a bot with real inputs,
   split screen with two control modes, save / load, a map overlay, JSONL, six plants). Expect UNTESTED rows in both;
   the build order puts the reused parts first so the edit still has a yard to change.
2. **One edit per engine is one sample**, done by two different fresh children (model variance). The timings are a
   first estimate; overlapping numbers -> "a second unseen edit" is the named next test.
3. **The AI's familiarity is part of the result:** text scenes + GDScript vs C++ (or, on path B, Blueprint graphs
   through an experimental text format) + editor-driven binary assets. That's the real future cost for this AI today
   (AI limit, Opus 5.5, 2026-12). If path B runs, UE is measured with one hand tied (no C++ on this PC); the report
   says so and marks the UE edit "without C++".
4. **Setup isn't in the build caps** (the toolchain check, UE's first shader compile, the project skeletons). Fair for a one-time cost; the report
   shows it separately so it isn't hidden either.
5. **Frame times aren't like for like:** UE's default renderer does far more (Lumen GI, virtual shadows); the report
   says so and shows both the defaults and any tuning.
6. **The input level may differ:** Godot injects device events; UE path A should too, path B probably only actions.
   Movement results (C1-C3) stay comparable; on path B the device-to-player wiring (C4) is proven by the bot in Godot
   only, and in UE only by the user's 3-minute check.
7. **The sight rule and the WHEN rule are ours**, the same in both, so C1a mostly measures nav paths + timing
   plumbing, not UE's perception system; UE's runtime route costs (its edge) only show in WHERE, which is optional.
8. **The chimney is 1.4 m, not the game's 1.2 m,** and lies along x: a bench, not the tower. The tower corner comes
   after a lead appears.
9. **C2 moves the box by code** (declared); a box knocked by a player, and a carried box's width, stay untested.
10. **The edit's tuning value can dodge a compile in UE** (an ini or data value) while Godot never compiles; the
    child says where it put the value, and the report shows it.
11. **UE runs a separate `-game` process from the editor's binaries**, not a packaged game; Godot also runs unexported.
    Both are "developer runs", equal; packaged performance is untested.
12. Facts marked *I think* (the Slate injection entry points; on path B which injection nodes Blueprint can call;
    the Zen `DataPath` key; `-dumpmovie`; `-game` beside an open editor) are checked by J1p before any build time is
    spent on them.
13. **The edit cycle differs in kind by path:** path A adds C++ build waits (and editor restarts for structural
    changes); path B has no compile but graph round-trips. Only the path that ran is timed; a later run on the other
    path would be its own column, never mixed.

---

## REVIEW AMENDMENTS (GPT Astra 6.2 high review `review_gpt.md`, applied by the main thread 2026-12-02; BINDING)

Every builder reads `review_gpt.md` in this folder in full; its MUST, SHOULD and NIT items override this spec where
they differ. In short:
- **M1 the watcher knows who owes movement and the phase:** a movement timeout only while that actor owes movement
  (P1 stands still in C1b, P2 collects the map in C3, nobody moves in the perf sample); heartbeat enforced only after
  readiness; wall time through the paused hold; save and reload linked across the intended process exit; keep the
  first diagnostic and capture the view before any kill.
- **M2 freeze what proves each case, incl. the expected negative:** a plant is proved by ITS named check / actor /
  phase, whatever the verdict class (TEST, STALLED or FAIL); a crash, an unrelated timeout or a missing run never
  proves it. Report proved passes, observed failures and untested variants apart (two passes + one unrun is not an
  engine failure). The per-case independent observations in the review's table (TABLE, C1a incl. the choice of what
  "unseen" means: decide ZERO sight ticks, C1b, C2 incl. the path through A observed before the move in that run, C3,
  C4 with distinguishable moves of both players at once) are required.
- **M3 the judge's evidence:** per-frame aggregates (not one sample per 0.25 s) for p99, event-time crossings,
  per-player sight maxima, held-item and camera-ownership observations, paired save / load snapshots; screenshots
  checked against body motion and map use; a missing-evidence fixture that must give UNTESTED.
- **M4 protect the edit timing:** both editors get the same proved baseline and hand-over detail; a missing
  prerequisite holds the paired timing (untested); the sealed task and the first editor's results stay out of the
  second editor's context; same model / settings / access / help; one external clock for save-to-first-input; the
  changed value seen taking effect after reopening; help and account switches logged; cold open, three warm samples
  and total edit time reported apart.
- **M5 the decision rule frozen before results:** proved required behaviour is the gate (a point per case can't
  override a missing co-op requirement); total edit minutes and median warm replay seconds compared separately, each
  with its own stated tolerance and denominator (no 5-minute overlap floor); mixed / unproved / tie -> one named
  deciding test; report both renderers' defaults, internal resolution, quality settings and PC load.
- **SHOULD:** one short video per engine (changed route, held map through reload, input swap, chase) + the edit's
  recorded pass; the 6 h ledger visible; reuse neutral tools first; equal tuning time; one table and one set of case
  limits for both (C3: make the 60 s reach and the 70 s wait rule consistent).
- **NIT:** "one keyboard with TAB swap", not "hardware tested", unless a physical keyboard + pad check was observed;
  the results review gets its own file name; footage timestamps; CPU private bytes vs working set.
- UE facts checked by the review (installed 5.8 source): Slate input handlers exist, background delivery UNKNOWN;
  Blueprint action injection yes, device-level injection unverified; Zen `-ZenDataPath=` override exists, verify the
  running server's path and watch growth DURING a session; `-dumpmovie` writes under GameScreenshotSaveDirectory (set
  or discover it; dump mode skips the window / UI screenshot path); a game beside the editor: unknown here. The C++
  gate: a successful UBT build with a supported SDK decides, not the installer's word.

## J0 TABLE FIXES + open-point decisions (J0 builder, 2026-12-02; applied by the main thread; BINDING)
Full text: `D:\mine\Agentics\T3_Code_Works\FindingNaresh\engine_trial\TABLE_FIXES.md` (read it). Found by
`judge\window_check.py` on the table: **F1** the WHEN rule checks the keeper over `t_i - 0.5 .. t_i + 1.0` every
0.1 s with path samples every 0.25 m (a single check at `t_i + 0.5` let sweeping gazes see the bot at starts 0 and
46); **F2** P2 crouches at its start in C1a (standing reached suspicion 0.98); **F3** P2 crouches at the watch spot
in C3 (standing reached 1.47 = a chase). Decisions where the spec was open: loop time 0 = the keeper leaving K1 for
K2; C1a "unseen" = zero sight ticks for P1; sight distances horizontal; head sweeps and body turns move evenly along
the shortest turn. The record format both yards write: `engine_trial\judge\SCHEMA.md`. Every tool reads the yard
from `judge\trial_geom.py`.

## J1 RULINGS (the main thread, 2026-12-02 ~18:05, after the UE yard; BINDING for both engines)
- **C4 input level:** "the game viewport with real device ids" (UE) counts as the device level: the engine, not our
  code, still decides which player each device drives (the UE builder's offline check: clean run PASS, `p2_reads_p1`
  PROVED). The judge accepts it; the report names each engine's exact level, and the user's optional 3-min
  real-device check stays the backstop. J5 applies the relabel and reruns the C4 proof.
- **Shared rules taken from J1's changes (Godot does the same):** the keeper walks its ROUND along its timed path
  directly (pure function of time, 2.3); only the CHASE uses the navigation path. C3's second process continues the
  game clock from the save. C4 steps get 0.4 s of quiet before and 0.6 s after each input. In C1b, P1 is placed at its
  spot after the TABLE check runs. The optional route-cost part is not built in either engine.
- **Engine-only (not shared):** UE's motion blur off + camera cut at the reload (a render-smear fix for still pictures).
- **One game at a time** unless a case needs two; a game window that takes the keyboard must hand it back itself.
