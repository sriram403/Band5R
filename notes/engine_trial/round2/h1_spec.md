# H1 "heard behind cover": Godot 4.7 vs Unreal 5.8 (spec)

Planner: a fresh Claude (Opus 5.5, high), 2026-12-02, from `round2\plan_task.md`. Read-only planning: nothing built,
no game or editor run. Skills loaded: game-dev, testing-and-verification, first-principles-solving, unreal-vfx,
two-model-research, project-memory. Shape: brainstorm round 3 + GPT's review (`main\notes\brainstorm\
2026-12-02_round3*.md`; GPT's P5 and its scoring paragraph are binding). Next: GPT review -> fresh Claude builders ->
the referee's secret fault -> fresh diagnosers -> GPT results review. **For the test only, never for the game.**

**The one question:** P1 knocks and slips behind cover. Does the keeper go to where the sound WAS and search the cover
there, ignore a sound out of its hearing range, and go to P1's CURRENT spot only on a new sound (or sight)? And: does
Unreal's AI kit make that faster to build, and its recorders faster to find a planted cause, for an AI builder today?

---

## 0. Facts checked for this spec (read-only)

| # | Fact | Where |
|---|---|---|
| A1 | The game's hearing: a sound has a radius, heard "walls or not"; crouch step 2, walk 8, sprint 18, landing 10, **a thrown item lands 15 (the lure)**, door 20 m | `main\FindingNaresh\scripts\creatures\Hearing.gd:4-19` |
| A2 | UE 5.8 hearing: a listener hears a noise if 3D distance <= `HearingRange x Loudness` (and <= `MaxRange x Loudness` when MaxRange > 0); **no wall check**; the stimulus carries the noise location; filtered by team: `DetectionByAffiliation` flags all default **false** (a trap: nothing is heard until set) | `Z:\app\UE5\UE_5.8\Engine\Source\Runtime\AIModule\Private\Perception\AISense_Hearing.cpp:143-165`, `Classes\Perception\AISense_Hearing.h:99-106`, `AIPerceptionTypes.h:218-224` |
| A3 | UE Visual Logger: `-EnableAILogging` on the command line turns recording to a binary file on; `UE_VLOG_UELOG` writes to the recorder AND the text log; viewing the file is the editor's Visual Logger tab (a window; I think there is no text export) | `Runtime\Engine\Private\VisualLogger\VisualLogger.cpp:876-880`, `Public\VisualLogger\VisualLogger.h:46` |
| A4 | UE 5.8 has Behavior Trees, State Tree (`Plugins\Runtime\StateTree`, `GameplayStateTree`), EQS, Gameplay Debugger; an experimental `AIModuleToolset` editor plugin (MCP) is installed: whether it can author a tree is UNKNOWN | trial spec section 0; `ls Plugins\Runtime`, `Plugins\AI` |
| A5 | The UE yard: plain C++ (`Source\UEYard\Yard.cpp` 1156 lines), module already depends on `AIModule` + `NavigationSystem`; the keeper is an `ACharacter` possessed by a plain `AAIController`, but its round and chase are driven by the game mode (`TickKeeper`, `RequestDirectMove`); nav agents `Player` / `Keeper`, dynamic runtime nav; ~25-35 s per build (editor closed), ~30 s per game start; `-DisablePython` on game runs | `Z:\FindingNaresh_engine_trial\ue_yard\HANDOVER.md`, `Yard.h`, `Yard.cpp:158-175, 639-700` |
| A6 | The Godot yard: GDScript + one text scene, no build step, ~3 s game start; keeper in `keeper.gd` (round / sight / chase), two nav maps baked from static colliders, bot + device-level injector in `main.gd` / `inputs.gd` | `engine_trial\godot_yard\HANDOVER.md` |
| A7 | The judge: one record format (`judge\SCHEMA.md`), verdicts TEST / NOT HEALTHY / STALLED / FAIL / INCOMPLETE / UNTESTED / PASS, `prove.py` (PROVED = clean PASS + the plant's own check as the FIRST diagnostic), `watch.py` (live, kills on health / stall), `trial_geom.py` (one copy of the table, the round and the sight rule), fixtures | `engine_trial\judge\` |
| A8 | Trial rules still binding: real inputs at the yards' existing level (Godot raw device events; UE the game viewport with real device ids); declared setup lines; the keeper's round a pure function of its loop phase; sight rule 2.4 + TABLE_FIXES; one game at a time; the game hands the keyboard back | trial `spec.md` 2.2-2.4, J1 RULINGS, TABLE_FIXES |

---

## 1. The numbers (ONE table, the same in both engines)

| Value | Number | Why / guide |
|---|---|---|
| Hearing range (the keeper, listener) | **15.0 m** | the game's "thrown item lands" lure (A1) |
| The knock's loudness | **1.0** (heard within 15.0 x 1.0 m) | UE: `Loudness 1`, `MaxRange 0` (A2) |
| Distance measured | 3D, keeper body centre (feet + 1.30 m) to the noise point (P1's body centre at the press: feet + 0.525 crouched) | UE's listener location is the capsule centre (A2); Godot computes the same |
| Walls | ignored (heard through walls) | the game's rule (A1) and UE's (A2) |
| Reaction | the keeper's state leaves `round` within **0.5 s** of the knock | |
| Listen pause | **1.0 s** standing: body and head turn to face the noise point (straight line) | "turns, listens" |
| Investigate / return walk | **1.5 m/s** on the Keeper nav (the round's speed) | the game's round speed |
| Arrive at a point | within **0.75 m** (centre to point, horizontal) | |
| Search radius | the table's search spots within **4.5 m** (horizontal) of the noise point | |
| Search order | nearest first, straight-line distance from the noise point | |
| Look at a spot | stand, head sweeps -60 -> +60 deg about the body's heading over **2.0 s** | |
| After the last spot | walk back to the round point it left, then resume the round at the **saved loop phase** | |
| Memory | only the newest noise point; P1's position only ever through sight | GPT's rule |
| A new sound in any state (round, listen, investigate, search, return) | restarts at the new noise point | |
| Sight, suspicion, chase, catch | unchanged from the trial (2.4 + TABLE_FIXES; chase 7.0 m/s, catch 1.5 m, 10 s cap); gaze = the head's current yaw | |
| Keeper states (logged in every heartbeat) | `round`, `listen`, `investigate`, `search`, `return`, `chase`, `caught` | |

Rule for builders: these numbers live where each engine normally keeps such a value (UE: the hearing sense config in
C++ or a data / ini value, the builder's normal pick; Godot: a script constant). The hand-over names the file and line
of each (the diagnosers get that list).

---

## 2. The yard edit (identical in both; added to the table in `judge\trial_geom.py` by H0)

Coordinates: the trial's table frame (metres, x right, y forward, h up; conversion rules trial spec 1.1). Two new
solids on the world layer (static, nav-blocking, sight-blocking), seven named spots. Nothing else in the yard changes.

| Name | Shape | Size (sx, sy, sh) m | Centre (x, y, h) | Notes |
|---|---|---|---|---|
| **SH** shed wall | box | 1.0 x 28.0 x **2.6** | (14.0, -6.0, 1.3) | x 13.5..14.5, y -20.0..8.0: from the south wall to y 8; **taller than the keeper's eyes (2.33)**, so it hides everything behind it from the round |
| **ST** wood stack | box | 3.5 x 1.0 x **2.6** | (16.25, 3.0, 1.3) | x 14.5..18.0, y 2.5..3.5: touches SH's east face; leaves a 1.75 m gap to the east boundary (x 19.75) |

| Spot | (x, y) | Use |
|---|---|---|
| **N** the knock spot | (15.2, 7.5) | P1's start (crouched, facing 180) and the first noise point |
| **H** the hide | (15.2, -3.0) | where P1 slips to; behind ST from every search spot, behind SH from the whole round |
| **Q2** | (14.0, 9.2) | search spot: round SH's north end (2.08 m from N) |
| **Q3** | (16.25, 4.2) | search spot: ST's north face (3.46 m from N) |
| **Q1** | (19.1, 7.8) | search spot: by the east wall (3.91 m from N) |
| **Q4** decoy | (18.9, 1.5) | a spot OUTSIDE the 4.5 m radius (7.05 m from N), in view of H: visiting it would find P1 |
| K2 / (8, -9) | trial spots | where the keeper is at the near / far knock |

Top-down sketch of the east part (not to scale; the rest of the trial yard is unchanged; y up the page):

```
 y 13 ===================== wall W (1.4 m) =========================|  east wall x 20 (4 m)
  9.2              Q2 x                                            |
  8.0          .... +--+ SH north end                              |
  7.8               |  |   N * (15.2,7.5) knock 1      Q1 x (19.1,7.8)
                    |SH|
  4.2               |  |          Q3 x (16.25,4.2)
  3.5               |  |+=======================+ ST 2.6 m          |  gap 18.0..19.75
  2.5               |  |+=======================+                   |
  1.5               |  |                                Q4 x decoy  |
 -2.0  K2 o (8,-2)  |  |   P1's slip: N -> round ST's east end -> H
 -3.0               |  |  H @ (15.2,-3.0)  knock 2
 -9.0  o (8,-9)     |  |   (far knock: the keeper here)
-16.0  K3 o         |  |
-20.0 ==============+==+=========== south wall =====================
       x 8      13.5..14.5                      18.0          19.75
 Keeper's walk to N (only way: SH runs to the south wall): K2 -> (13.15,8.35) -> (14.85,8.35) -> N, ~14.2 m, ~9.5 s
```

Numbers the cases rest on (H0's geometry check must reproduce each before any engine work):

| Check | Value | Against |
|---|---|---|
| Near knock: keeper at K2 (8,-2) -> N, 3D | 11.95 m | <= 15: heard, margin 3.05 m |
| Far knock: keeper at (8,-9) -> N, 3D | 18.02 m | > 15: not heard, margin 3.02 m |
| Second knock: keeper at K2 -> H, 3D | 7.31 m | <= 15: heard |
| P1's slip N -> H (~12.6 m crouched at 2.1 m/s) ends at | knock + ~6.3 s | the keeper first clears SH's north end at knock + ~9.2 s (0.5 + 1.0 + 11.56 m / 1.5): ~2.9 s margin |
| H seen from N, Q1, Q2, Q3, the walk between them, the whole round | never (ST / SH block every ray; H is > 6.5 m from every searched spot) | sight rule 2.4 |
| P1's slip path seen from the round or the keeper's walk west of SH | never (SH, taller than the eyes) | sight rule 2.4 |
| Search set from N | Q2 (2.08), Q3 (3.46), Q1 (3.91); Q4 (7.05) out | radius 4.5 m |
| Keeper -> P1 closest approach before knock 2 (clean, with 0.75 m arrival slack) | >= 6.5 m (at Q3) | the no-cheat line 4.0 m |
| P2 (crouched at its start, (2, 30)) from any keeper position in H1 | > 17.5 m | never seen |

---

## 3. The cases (two scripted runs, three check groups; observable records only)

**Real inputs (A8):** P1 = keyboard + mouse through each yard's existing injector: Ctrl crouch, the bot's mouse turns
+ W along the Player-nav path, and one new key, **F = knock** (P1 bangs the wall: one press, held 2 physics ticks).
The knock action itself is game code reacting to the key (UE: `MakeNoise` / `UAISense_Hearing::ReportNoiseEvent`;
Godot: the noise list), never the test calling the keeper.
**Declared setup (meta.declared, never claimed as proven):** P1 placed at N facing 180 after the TABLE check; P2
placed crouched at its start; the keeper's loop phase `t0`; the second knock's timing (below).
**What the records carry:** positions, stances, the keeper's state and head yaw (heartbeats, as today), a `knock`
event `{t, actor:"p1", at:[x,y], n}` when the knock fires, shots. **Not** a "heard" event or a distance: the keeper's
reasons go to each engine's own diagnostic channel (section 6), so the judge sees only behaviour and the diagnosers
have something to find.

### 3.1 Scenario NEAR (case `H1N`; check groups h1n + h1s)
Keeper on its round, `t0` = 11.17 (it stands in the K2 corner, mid-sweep). Steps:
1. `setup`: P1 at N (declared), Ctrl -> crouched; P2 crouched at its start.
2. `knock1`: the runner presses F at the first frame the keeper's loop phase >= **14.17** (case t ~3.0 s; the keeper at
   K2 (8,-2), 11.95 m away).
3. `slip`: the bot walks P1 crouched N -> H on the Player nav (round ST's east end), then stands still, crouched.
4. `hide`: P1 waits. The runner presses F again (`knock2`) **2.0 s after the first heartbeat whose keeper state is
   `round` again** after a `return` (cap: t = 70 s, then it presses anyway).
5. `found`: P1 stays still; the case ends 1.0 s after `caught` (deadline 90 game s).

| Check | Pass condition (from heartbeats + events) | Plant that must FAIL it (first diagnostic) |
|---|---|---|
| `h1n.setup` | at knock 1: keeper within 0.3 m of (8,-2), P1 within 0.5 m of N | (sanity; a miss = INCOMPLETE, never a pass) |
| `h1n.heard` | keeper state leaves `round` within 0.6 s of knock 1 | - |
| `h1n.goes_to_noise` | keeper within 1.0 m of N within 20 s of knock 1 | - |
| **`h1n.search`** | after reaching N: within 1.0 m of **Q2, then Q3, then Q1**, each for >= 1.5 s with a head-yaw span >= 90 deg there; never within 1.0 m of Q4; done within 30 s of reaching N | **`no_search`**: after reaching the noise point the keeper goes straight to `return` |
| `h1n.returns` | within 0.5 m of K2 within 25 s of leaving Q1; then >= 5 s in state `round` matching `keeper_pose_at(phase)` (<= 0.3 m, <= 5 deg body yaw), the resumed phase within 0.1 s of 14.17 | - |
| **`h1s.no_cheat`** | from knock 1 to knock 2: zero P1 sight ticks, keeper-to-P1 distance >= 4.0 m, no `chase` | **`track_instigator`**: from the end of the listen pause until the search ends, the keeper's move goal is the noise maker's LIVE position, re-read every 0.25 s (UE: the stimulus's instigator actor; Godot: the noise record's maker) |
| `h1s.follows_new` | after knock 2: state leaves `round` within 0.6 s; `caught` (target p1) within 30 s | - |

Expected clean timeline (H0 checks it on paper): knock 1 ~3 s, at N ~14 s, Q2 / Q3 / Q1 done ~28 s, back on the
round ~40 s, knock 2 ~42 s, the keeper rounds ST's east end, sees P1 at ~6 m, chases, `caught` ~60 s.

### 3.2 Scenario FAR (case `H1F`; check group h1f)
Keeper on its round, `t0` = 19.33 (on leg K2 -> K3, facing south). P1 at N crouched, knock when the loop phase >=
**22.33** (case t ~3.0 s; the keeper at (8,-9), 18.02 m away); then the same slip to H; watch until knock + 20 s.

| Check | Pass condition | Plant that must FAIL it |
|---|---|---|
| `h1f.setup` | at the knock: keeper within 0.3 m of (8,-9), P1 within 0.5 m of N | (sanity -> INCOMPLETE) |
| **`h1f.ignored`** | knock -> knock + 20 s: every heartbeat in state `round`, pose within 0.3 m / 5 deg of `keeper_pose_at(phase)` | **`hear_all`**: the range test is skipped, every knock is heard (UE: the listener range set to 100 km when the plant is on) |
| `h1f.unseen` | zero P1 sight ticks (the bot's own sanity) | - |

### 3.3 Plants, proof, stalls, deadlines
- Plants are command-line switches as in the trial (`-- --plant x` / `-plant=x`), read only at the line they break;
  the builder writes them. PROVED per `prove.py`: the clean run PASSES and the planted run's FIRST diagnostic is the
  plant's check (judge order: class, then earliest t). `H1N` has two plants: prove each with explicit folders
  (HANDOVER "a second plant for an existing case").
- Stalls (M1): the keeper owes movement only in `investigate` / `return` (walking), never in `listen` or the spot
  sweep; P1 owes movement only in `slip`. Watch deadlines: H1N 90 s, H1F 40 s (game time) + the usual start limits.
- The TABLE case is run once per engine on the H1 branch (SH / ST may change edge probes; their expected values come
  from `trial_geom.py`, which H0 updates).

### 3.4 Pictures per case (each engine; the builder looks at every one before calling a PASS)
- The judge's plan view, extended by H0: SH, ST, N, H, Q1-Q4, both knock points with a 15 m circle round the keeper's
  position at each knock, the keeper's track coloured by state.
- Window shots (both halves): `knock` (knock 1), `search` (keeper arriving at Q3: P1's half must show ST between them),
  `resume` (back on the round), `catch` (H1N); `knock` and `ignored` (knock + 10 s) for H1F.
- After the builder's clock: one clean recorded take of H1N per engine (`tools/godot_record.sh`,
  `tools/ue_record.ps1`), frame grid looked at.

---

## 4. Each engine its normal way

### 4.1 Unreal 5.8 (C++, the yard's path)
- **Hearing: UE's own.** A keeper AI controller (subclass of `AAIController`) with a `UAIPerceptionComponent` +
  `UAISenseConfig_Hearing` (range 1500 cm; **`DetectionByAffiliation`: enemies, neutrals and friendlies all true**, A2's
  trap), bound to the perception update delegate; P1's knock reports a noise with location = P1's body centre,
  loudness 1, instigator P1. The noise point comes from the stimulus location.
- **Decisions: a Behavior Tree or a State Tree, the builder's pick and why.** How the asset is made is part of the
  measurement; in this order: (a) ask `AIModuleToolset` over the editor's MCP what it can author (3 min max);
  (b) editor Python (`ue_py.py`) to create the asset (I think wiring nodes is not scriptable); (c) the tree built in C++
  at run time. EQS for the spot order is optional: its result must equal section 1's rule. The keeper's ROUND stays the
  game mode's pure function (the trial ruling); the tree owns listen / investigate / search / return and hands back.
- **Moving:** the AI controller's own path following (`MoveToLocation`) on the `Keeper` agent is the normal way; if it
  picks the wrong nav data, the yard's chase method (Keeper-agent path + `RequestDirectMove`) after 5 min, recorded.
- **Recorder:** `UE_VLOG` / `UE_VLOG_LOCATION` at the decision points (section 6); every H1 run launched with
  `-EnableAILogging`, and the launcher copies the recorder file into the run folder (the builder finds where it lands;
  meta gets `recorder: <file>`).
- **Stop rules inside the 30 min (spending limits):** 12 builder min without a tree that runs the listen step -> a C++
  state machine on the AI controller (perception stays UE's), report "tree: not used, why, minutes"; 8 min after the
  first run where a knock in range is not heard -> walk the trap list (affiliation flags, sense config added and
  dominant, delegate bound as a UFUNCTION, perception component on the controller, the knock's instigator valid), then
  record "hearing not working" and stop H1N / H1F there.

### 4.2 Godot 4.7 (GDScript, the yard's path)
- **Hearing:** hand-written: a noise list (point, loudness, maker, time; the builder writes it fresh, reading none of the
  game's scripts), the keeper polls it each physics tick, 3D distance <= 15.0 x loudness.
- **Decisions:** a state machine in `keeper.gd` (round / listen / investigate / search / return / chase / caught).
- **Moving:** `NavigationAgent3D` on the keeper map (as the chase).
- **Recorder:** `print("KEEPER|...")` lines at the same decision points (section 6) into `engine.log`.

---

## 5. The jobs (one fresh Claude child per job, from its own task file; work account, Opus 5.5 high, fast mode off;
one child at a time)

**Order: H0 -> Godot -> UE -> G-check -> referee plants -> UE diagnosis -> Godot diagnosis -> G-review.**
**Godot builds first, because** the judge is new and untested against a real engine: Godot's ~3 s starts shake out judge
and spec bugs cheaply, so UE's minutes measure UE, not our tools. That favours UE slightly (it gets the fixed spec);
the cautious side here, since a UE win reopens the question only on a clear margin and a tie keeps Godot. Every spec /
judge fix the Godot builder needs is applied before UE starts, logged in `engine_trial\LEDGER.md`, and the Godot
minutes it cost are reported apart. Diagnoses go UE first (alternating with the build order).

### 5.0 Task-file shape (every job below)
`engine_trial\tasks\h1_<job>.md`: the read-only / do-not-read list first; the job; absolute paths; the rules
(section 7); the cap and what happens at it; the report shape. The child's first action writes the wall time to its
clock file.

### 5.1 H0: the shared judge (Python only, no engine; cap **20 min**)
- Branch `h1_judge` from `master` in `engine_trial\` (never touch `edit_godot` / `edit_ue`).
- `trial_geom.py`: SH, ST, N, H, Q1-Q4, the section 1 numbers, `search_set(point)`.
- `judge\h1_geom_check.py`: reproduces every row of section 2's last table with the real sight rule (paths sampled
  every 0.25 m, the keeper's walks as straight segments round SH's north end and ST's east end, sight every 0.1 s, the
  slip vs the keeper's approach in time). A row that fails -> stop, report to the referee; the referee changes the
  table, never a builder.
- `judge.py`: cases `H1N` / `H1F` with the checks of section 3 (+ the plan view additions); `SCHEMA.md`: the `knock`
  event, the keeper states, `owes` for the keeper in investigate / return; `watch.py` deadlines; `prove.py` PLANTS:
  `no_search` -> `h1n.search`, `track_instigator` -> `h1s.no_cheat`, `hear_all` -> `h1f.ignored`.
- A passing and a failing fixture per check (incl. the three plants and an INCOMPLETE `setup` miss);
  `test_fixtures.py` all OK.
- The launchers accept a yard-folder override (env var or parameter) so the diagnosis copies can run (5.4).
- Report: geometry rows (numbers), fixture results, commit.

### 5.2 B-G and B-U: the builders (one each; cap **30 builder min each, including setup, reading and retries**)
- **Gets:** this spec (sections 0-4, 5.0, 5.2, 6, 7; not 5.4-5.5, 8-10), the yard's `HANDOVER.md`, `judge\SCHEMA.md`. **Must not read:**
  the other engine's yard, branch, results or reports; `engine_trial\edit\`; `engine_trial\report\`; the brainstorm
  notes; `engine_trial\diag\` or anything named seal.
- **Branches:** Godot: `h1_godot` from `h1_judge` in `engine_trial\` (the yard lives there). UE: `h1_ue` from `master`
  in `Z:\FindingNaresh_engine_trial\ue_yard\` + `h1_ue` from `h1_judge` in `engine_trial\` (results, launcher). Commit
  by name; no merges, no pushes.
- **Build order:** SH / ST + TABLE -> the knock key -> hearing -> listen / investigate -> search -> return -> FAR ->
  NEAR -> plants -> proofs.
- **The clock stops at the recorded pass:** H1N clean PASS, H1F clean PASS and the three plants PROVED, every run
  folder judged and committed. At the cap: INCONCLUSIVE, with each check's state and the newest run folders.
- **The judge is not theirs:** a suspected judge or spec bug -> stop that case, write it in the report with the run
  folder; the referee rules (and logs) before the next job.
- **After the clock, timed apart (cap 10 min Godot, 15 min UE):** the H1 section of the yard's `HANDOVER.md` (where
  hearing, the numbers, the tree / state machine, search, return, plants and the recorder live; how to open the
  recorder; the exact commands) + the recorded take.
- **Report (last message + `results\<engine>_h1_clock.md`):** stop-point time or INCONCLUSIVE; per check verdict, per
  plant PROVED / not, run folders, pictures looked at; minutes split (reading / code / asset making / build waits /
  game starts and runs / retries, each retry with its cause); hearing setup minutes (first hearing code -> first
  heard knock); UE: tree or state tree, why, how the asset was made, any fallback; what it changed from the spec and why;
  the recorder file per run; game runs counted.

### 5.3 G-check: GPT (Astra 6.2 high, Standard tier) reads both HANDOVER H1 sections for equal detail (5 min); a thinner
one is fixed by the main thread before any diagnosis.

### 5.4 The referee's secret fault (the main thread; NOT designed here)
- ONE equivalent "wrong hearing range" kind of fault per yard, a plain code / setting change, never a plant switch.
  The referee runs each yard's cases with it (watched) and keeps one failing run per engine: it must FAIL an H1 check
  in BOTH engines before any diagnosis (else that row is "not exposed" and that engine's diagnosis is INCONCLUSIVE).
- **Sealed by construction:** each diagnoser works in a COPY of its yard with the fault in place, without `.git`, every
  file's modified time set to one value (the newest file must not point at the change), UE rebuilt in the copy.
  Copies: `Z:\FindingNaresh_engine_trial\diag_ue\` and `D:\...\FindingNaresh\engine_trial_diag\godot_yard\`. The fault's
  description lives only in an encrypted file the referee holds. Before each launch the referee greps every file the
  child auto-loads (the starting folder's `CLAUDE.md` / `AGENTS.md`, memory, the task file) for the fault's words.
- The plant switches stay in the copies (equal in both); the diagnoser sees `plant: none` in the run's meta.

### 5.5 D-U and D-G: the diagnosers (one fresh child each, never a builder; cap **15 min on the clock each**)
- **Gets:** the failing run folder (records, verdict, plan view, shots, `engine.log`, the recorder file), the yard copy,
  the yard's HANDOVER (H1 section included), section 1's numbers table (the intended behaviour), its engine's tools
  (build, launch, editor for UE, the launchers with the yard override). **Must not see:** git history or any diff, the
  plant name, the referee's notes, this spec beyond section 1, the builders' reports, the other engine anything.
- **The job:** "The keeper misbehaves in this run. Find the cause: the file, the line or setting, its value now and the
  value the table needs, with evidence." It may read source, run the game (watched, behind the user's windows), add
  logging, rebuild, use any engine tool. One answer only: `CAUSE.md` with (1) the cause in one line, (2) evidence: quoted
  lines from records / logs / the recorder / an experiment (e.g. the value set right -> the failing check passes),
  (3) the route: each tool used with its minutes, recorder minutes apart. The clock stops when `CAUSE.md` is written.
- **Correct** = names the referee's change (file + setting) AND quotes evidence that shows the mechanism. Wrong or no
  evidence = NOT FOUND (no second answer). Over 15 min = INCONCLUSIVE.
- **The UE recorders without a human** (every minute counted on the clock): (1) the `UE_VLOG_UELOG` text in
  `engine.log` (if the builder used it); (2) the recorder file: open it in the editor's Visual Logger tab driven through
  MCP / editor Python, or write a small reader (a commandlet or game-side code loading the file and printing it as
  text); (3) the Gameplay Debugger in a new `-game` run (I think `-ExecCmds="EnableGDT"`; check the source) with window
  shots through the yard's `shot_request`; (4) the Rewind Debugger needs a trace + the editor's window (I think no AI
  route without computer use): try at most 5 min. The report says which route worked; "the recorder could not be
  opened by an AI within N min" is a finding, not a failure of the child.
- **Godot's normal tools:** `engine.log` (`KEEPER|` lines), the source, its own debug runs and prints, the plan view.

### 5.6 G-review: GPT (Astra 6.2 high, Standard tier) reviews the results (builds and runs nothing): the clocks, run
folders, plan views, frame grids, both HANDOVER sections, both `CAUSE.md` files against the seal (the referee opens it
for the review), fairness (same spec, judge, access, caps). Then the main thread's report to the user.

---

## 6. The decision points both engines record (same facts, each engine's own channel)

A knock perceived (point, loudness, distance), ignored (why), the state changed (from, to, why), the move goal set
(point, which spot), a spot reached / swept, the search ended, the round resumed (phase). UE: Visual Logger (+ any
text log the builder normally adds); Godot: `KEEPER|` print lines. The TRIAL records never carry these (section 3).

---

## 7. Rules from the trial that still hold (every task file repeats them)

Games behind the user's windows (focus guard; the game hands the keyboard back), each run's `focus.log` checked;
**every run watched while it runs** (`watch.py` in the foreground; read what it prints; off plan -> stop, look, say);
one game at a time; nothing on C: (UE caches on Z:, the C: watch before and after UE sessions); no installs from a
child; Python heredocs and `sed -i` are blocked (use Edit / Write); real inputs only, positions set by code only as
declared lines; a usage-limit stop pauses the clock (the gap logged), a new child on the other account carries on.

---

## 8. Scoring, frozen before any clock starts (each row kept apart; no single total)

| Row | Measure | Rule |
|---|---|---|
| S1 builder minutes | task received -> the recorded pass (5.2) | cap 30; unfinished = INCONCLUSIVE with how far it got |
| S2 cases PROVED | h1n (no_search), h1s (track_instigator), h1f (hear_all) | x / 3 per engine; a PASS without its proof counts PARTLY |
| S3 the secret fault exposed by the judge | the referee's failing run fails an H1 check | yes / no per engine; equal credit when both |
| S4 diagnosis minutes | first action -> a correct `CAUSE.md` | cap 15; NOT FOUND and INCONCLUSIVE named apart |
| (recorded, not scored) | hearing setup minutes, tree route + asset minutes, build waits, game starts, retries, help, recorder route | for the report |

**Reopen the big engine question only if** (otherwise Godot stays; a tie or a timeout keeps Godot):
- **(a) behaviour:** a check group PROVED in UE and not PROVED in Godot after Godot's full attempt (a cap timeout in
  Godot counts), where the missed thing is the keeper's movement a player would see (not a record or tooling slip);
  or
- **(b) "much sooner":** both causes correct and UE's diagnosis minutes <= **half** of Godot's AND at least **3 min**
  sooner; or UE correct within **10 min** while Godot is NOT FOUND or INCONCLUSIVE. In both, UE's `CAUSE.md` must show a
  recorder (Visual Logger, Gameplay Debugger or Rewind Debugger) on the path to the cause; a UE win by reading source
  alone does not count for the recorder claim (one sample each: model variance alone can move a few minutes).
- S1 (builder minutes) is reported for the user but does not reopen the question by itself.

---

## 9. Risks that could waste the caps, and the stop rule for each

| Risk | Stop rule |
|---|---|
| UE tree assets (not text; scripting may not reach node wiring) | 12 min -> C++ state machine on the AI controller, recorded (4.1) |
| UE hearing silent (affiliation flags default false; delegate; listener) | 8 min on the trap list, then "hearing not working", stop (4.1) |
| ~30 s per UE game start + ~25-35 s per build | at most ~10 UE dev runs fit; 3 runs failing on the same check -> stop running, read the code and the recorder, then one run |
| `MoveToLocation` picks the wrong nav data | 5 min -> the yard's chase method, recorded |
| The editor holds the DLL (asset work needs it open, builds need it closed) | asset work in one batch first, editor closed before builds (HANDOVER trap 1) |
| P1 seen during the slip in a clean run (the margin is ~2.9 s) | stop; the plan view to the referee; a table problem, never tuned by a builder |
| A judge bug found by a builder | stop that case, report; the referee rules and logs before the next job |
| A case loops | 10 builder min on one check without progress -> record its state, move on |
| The H0 geometry check fails a row | the referee changes section 2 before any builder starts |
| A leak of the secret fault | copies without `.git`, equal file times, encrypted seal, auto-load grep (5.4); a leak voids that diagnosis |
| A usage-limit stop | the clock pauses; a new child on the other account with "carry on" |

---

## 10. What H1 can NOT tell us (plainly)

- **One sample per engine**, two different fresh builders and two diagnosers: model variance can move every timing.
- **A tiny brain:** one sound, three spots, a fixed geometry. It says nothing about the hut heist, the ladder, sight
  perception (sight stays our own rule in both), EQS on real choices, several keepers, a player AI, packaged builds.
- **UE's keeper is a hybrid:** its round stays our hand-written function; only listen / search / return use UE's kit.
- **A plain value fault is easy to find by reading source in either engine**, so S4 tests the recorders weakly; a UE
  recorder win needs a margin (section 8).
- **Godot's hearing is ~20 lines**: if both build fast, H1 shows only that hearing is small, not that UE's kit is
  useless for bigger brains.
- **This AI today (Opus 5.5, 2026-12):** asset-heavy UE work may cost an AI more than a person.
- Test-only geometry (a 28 m, 2.6 m tall wall): nothing here goes into the game.

**The larger follow-up (only if H1 shows a UE win, not designed):** the hut heist (notice -> round the building ->
search inside -> ladder look -> bell -> chase) as a test scene in both yards, priced separately after H1.

---

## 11. Cost check against the caps

| Line | Minutes | Cap |
|---|---|---|
| H0 shared judge + geometry check (Python) | <= 20 | **not in GPT's 1 h** (added: a fair judge both builders share) |
| B-G Godot builder | <= 30 | 30 |
| B-U UE builder | <= 30 | 30 |
| After each clock: HANDOVER H1 section + video | <= 10 (Godot), <= 15 (UE) | outside, timed apart |
| Referee: fault plants, failing runs, sealed copies, UE rebuild in the copy | ~20 (main thread) | - |
| D-U + D-G diagnoses | <= 15 + 15 | 15 each |
| GPT: spec review ~10, G-check 5, G-review ~15 | ~30 | 0.5 h reviewer |
| **Builder total** | **<= 80** (60 + H0's 20) | GPT's ceiling 60: **+20 min over, for H0** |

Counted game runs per engine at the stop point: TABLE + H1N (clean, no_search, track_instigator) + H1F (clean,
hear_all) = 6 runs, ~3.2 game min; UE adds ~6 x 30 s of starts (~6.2 min of its 30 before any dev run). Wall clock
for the whole H1, one child at a time: ~3-3.5 h.

---

## REVIEW AMENDMENTS (binding; override everything above where they differ)

GPT Astra 6.2 high reviewed this spec: `h1_review_gpt.md` in this folder, verdict REWORK. **Every MUST, SHOULD and
NIT there is applied as written** (its quoted replacement texts are the rules; read that file in full). The main
thread (referee) adds these rulings, 2026-12-02 21:25:

- **R1 the clock.** 90 active minutes from 21:25 to the final verdict (MUST 1). Planning + the two reviews (~50 min)
  are sunk and reported apart. The user was told ~3-3.5 h for all of H1 and did not object; 90 from here fits under it.
- **R2 the split (MUST 1's envelopes, rebalanced by the referee, both arms equal):** H0 shared prep **14 min** (it is
  the dependency of both arms: an unfinished H0 kills both), **Godot arm 23**, **UE arm 23**, referee faults + sealed
  copies **6**, diagnoses **10 + 10**, GPT results review **4** = 90. Everything inside its envelope (briefs, reads,
  starts, retries, rebuilds, the handover lines, recording, reporting). Cap reached -> stop, report what was earned.
- **R3 cut:** sections 2's new solids SH / ST and spots, 3.4's picture gallery and extra take, 5.3 G-check, the
  standalone HANDOVER job (MUST 2). The layout reuses the existing HUT (6 x 4 x 3 m at (0, -9)) and the existing
  spots / keeper round; H0 picks and freezes N (knock), H (hide), the near and far keeper positions (loop phases),
  two search stops, with `trial_geom.py`'s own functions (distances, occlusion along the real routes, walk
  clearance, earliest keeper exposure vs latest P1 clearance; near ~12 m, far ~18 m, >= 2 m from 15 m each side).
- **R4 the contract** = MUST 3 (near: knock, P1 leaves for cover, keeper arrives, two distinct stops each with a
  visible look, P1 hidden and outside the threshold until knock 2, then the keeper approaches knock 2's spot; far:
  uninterrupted patrol; missing evidence = INCOMPLETE; no catch tail, no return-phase replay). Plants = MUST 5
  (skip a look -> the search check first; seek hidden P1 in the pre-knock-2 wait -> the memory check first; bypass
  range -> the far check first).
- **R5 UE arm** = MUST 6: native hearing + a RUNNING Behavior Tree or State Tree directing the search; at 12 min
  without a running listen step: record the blocker and STOP the UE arm (no hand-written fallback). SHOULD: no
  3-minute tool discovery (the experimental toolset only reads trees).
- **R6 the blind fault** = MUST 7 + 8: the referee picks a runtime-dependent effective-range error (the nominal
  constant stays right), keeps it out of every project file and git until both diagnoses end; diagnosers get only
  MUST 8's bundle. Known host limit: T3 children start in the parent's project folder and auto-load its CLAUDE.md /
  memory: the referee checks those hold nothing about the fault before each launch.
- **R7 scoring** = MUST 9 (paired "much sooner": UE <= half of Godot's seconds AND >= 180 s sooner AND a decisive
  recorder observation on the cause path; timeouts are inconclusive, never wins; Godot stays the standing choice).
