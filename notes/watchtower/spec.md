# Puzzle #7, the coast watchtower: the build spec ("the keeper's round")

Written 2026-12-01 by a fresh Claude planner (task: `notes/watchtower/plan_task.md`). For: GPT Astra 6.2 to review,
then a fresh Claude builder to build exactly this. The builder adds no ideas of its own. Where this spec says
CHOSEN, it is a decision; where it says TO MEASURE, the builder measures it the stated way, writes the number into
this file's "Measured" table (end of file) and into `notes/CHANGE_LEDGER.md`, and uses it.

Agreed design: `design/PUZZLE_CHANGES.md` §7, Rounds 1-4 (the later round wins). In short: Q1 = B (it walks off into
the mist after the pin; no getting down) + leaving before the pin brings the keeper to the van (heat rule); Q2 A
(3 boxes, a caught one goes on its pile); Q3 A (the map falls); Q4 changed: ONE beach, the pin near the lighthouse;
Q5-Q10 A; S1 box your partner, S3 throw a shell, S4 the pile, S5 the creak, S6 the map falls, S7 gulls: yes;
S2 dropped; no look pictures before placing (the environment artist places by judgement).

Words used here: **the keeper** = the tower's creature. **Local frame** = the tower's own frame (`CoastWatch.tower_xf`):
origin at the tower's middle on the ground, -Z towards Bessi (the front), +Z towards the ramp (the back). MEASURED:
the tower faces `ROSE_CENTRE` (1720, 640) from `COAST_TOWER` (1395, -85), so local -Z = world (0.409, 0, 0.912) and
local +X = world (-0.912, 0, 0.409) (Godot `Basis.looking_at`: x = up x z). So **+X is the road side (west-south-west)
and -X is the sea side (east)**. All positions below are local (x, z) in metres unless they say "world".

---

## 0. What is true today (MEASURED in the code, 2026-12-01, branch g16 = main f40c559)

| Fact | Value | Where |
|---|---|---|
| Tower | deck 16 m up, 6.4 x 5.2 m, legs at x +-2.8, z +-2.3, ramp 1.8 m wide at 28 deg on +Z, rails 1 m | `LevelLandmarks._lookout(COAST_TOWER, 16.0, ...)` |
| Ramp run | (16 - foot_rel) / tan 28 deg, ~30 m if the ground is level; foot poi = ramp end + 1.5 m | same; `poi.coast_tower_ramp_foot` |
| Road | the nearest beach_road point is ~47 m from the tower, at about local (32, -35) (on the front side) | `poi.coast_road_stop`, `BEACH_ROAD` |
| Lighthouse | world (1905, 290), rock top `SEA_Y + 2.5`; 633 m from the tower | `Bessi.LIGHTHOUSE`, `poi.lighthouse` |
| Sea | east of the tower (coast at world x ~1840 near z 0); the tower sits on the Ghat's east shoulder (mound (1380, -60), r 380, h 30) | `LevelLayout.COAST`, `MOUNDS` |
| Built cover | 4 grey boxes in a line along the road-to-ramp line; 3 boxes in a row; sign post in front of its card | `CoastWatch.setup` |
| Built creature | a plain `Creature` on a 10-point oval (r 13 / 18 m) round the legs; spawns when someone is on foot within 130 m, or the van is parked engine-off within 130 m, at ANY story step | `CoastWatch._physics_process`, `spawn` |
| The Puzzles jump | still puts both players at the tower's middle and the van at tower + (-18, 0, 6) world (the "Fixed in the build" note in §7 is NOT in the code; ROUGH_NOTES 2026-12-01 says "Fix (in the #7 build)") | `DevMenu.play_puzzle`, `PUZZLES` row 7 |
| Creature sight | from the BODY's forward, FOV 110 deg, flat; ranges from `PlayerRig.sight_range`: day 35 standing, 17.5 crouched, 45 sprint; box 3 still / 6 moving; peeking = standing; CLOSE_SENSE 3 m; RISE_NEAR 1/1.5 per s at 10 m | `Creature._look`, `PlayerRig` |
| Creature head | turns to `look_point` (cosmetic only today, +-110 deg) | `Creature._show` |
| Director | a puzzle can steer a creature in WANDER (goal, speed, face); with a director the creature has NO van senses and NO heat rule of its own (the puzzle does it, as the ghat's Problem) | `Creature.director`, `_look_van`, line 316 |
| Funnels | `Creature.funnels` [{box: AABB, entry}]: a goal inside the box makes it walk to the entry first | `Creature._move` |
| Speeds | creature wander 1.3, curious 1.9, search 3.2, take 7.0, van 1.6; player walk 4.3, sprint 7.6, crouch 2.1 | `Creature.SPEED`, `PlayerRig` |
| Hearing radii | crouch step 2, walk 8, sprint 18, landing 10, thrown item lands 15 (LURE_STEP 0.35), engine idle 40 / drive 60 / rev 90, horn 150 | `Hearing`, `Creature._listen` |
| Heat rule | `VanAttack.creature_interested(c, dt)` each tick while interested: heats (0.6 deg/s off, more driving), leaks 4 L/min up to 17.5 L; ends 1 s after the last tick | `VanAttack` |
| Taken | 120 s grace, wake 150-400 m away at a drop point; both taken (partner >30 m off) = both at the van with a leak | `Taken` |
| Drop point near the tower | the pass (world 1050, -80) + (8, 8) is ~337 m away: the one a take near the tower uses | `LevelBuilder` drops |
| Paper map | covers 4000 m; zoom 1x-6x in x1.5 steps (`map_zoom_in/out`); relief printed from a 520 px grid (7.7 m a texel) with the sea blue and the beach sandy; sheet = min(0.94 w, 0.90 h) of the view (~902 px in a 960 x 1080 half: ~4.4 m a px at 1x, ~0.74 at 6x) | `PaperMap`, `MapState` |
| Napin | one pin; `MapState.add_stamp` moves it; `Story.stamp_beach` counts a pin within 300 m of `poi.beach` | `MapState`, `Story` |
| Map holder | `MapState.holder`: -1 = on the desk at P2's, else a player index | `MapState` |
| Mood | 0.62 at the tower (way-out curve) | `Mood.WAY_OUT` |
| Sounds that exist | Sfx: creak, click, caw, pickup, drop, hit_soft...; NoiseLoop: WIND, WATER, HUM | `Sfx`, `NoiseLoop` |
| Naresh | not with them on the way out (met at the "naresh" step, after Bessi) | `Story` order |
| Test speed | `Engine.time_scale = k` with physics ticking k times as often; drives stay 1x; walk JSON `"tspeed"` per step | TESTING_METHOD v8 |

---

## 1. Layer order (each layer = one job, ends in its own tests)

| Layer | Job | Why here |
|---|---|---|
| L0 | The Puzzles jump puts you at the lay-by, the van out of reach; `t_tower` re-homed | Every later test starts from this jump |
| L1 | The place: lay-by, dunes + casuarina belt hiding the sea, lived-in hiding spots on two ways in, the box stack and sign | The keeper's numbers (window, spot safety) are measured against this ground |
| L2 | The keeper's round: corners, head sweep, never looks back; sight follows the head; story gate | The core of the puzzle |
| L3 | Mist and the two eye beams | Moved up from L9 (CHOSEN): the beams are how a player reads L2, and L9's lighthouse check needs the real mist |
| L4 | Boxes and the keeper's pile | Uses L2's catch |
| L5 | The map falls when its carrier is taken | Uses L4's pile and carry |
| L6 | The ramp creak, the gulls, the shell | Sounds that break the round; need L2 |
| L7 | Box your partner (S1) | Needs L4's boxes; small |
| L8 | Leaving before the pin brings the keeper to the van | Needs the pin rule's "pin good" flag stub (built in L8, filled in L9) |
| L9 | The pin near the lighthouse, both on the deck, the deck reveal, the keeper walks off | Needs L3's mist for the readability check |
| L10 | Sound bed, Naresh's note, all texts | Last: texts name the final rules |
| L11 | The walks (clean + mistakes), proofs, the recordings | Only once every check is proved |

---

## L0. The menu jump

**What the player sees and does.** F1 -> Puzzles -> "The coast watchtower": both stand on the verge beside the van,
in the lay-by ~90 m from the tower, the engine off, the handbrake on. The keeper is far off, pacing its round. P1
has the map with the napin; P2 has binoculars.

**Rules.**
- New poi `coast_layby` (world, on the road): the beach_road sample on the PASS side of `coast_road_stop` whose flat
  distance to the tower is closest to 90 m. TO MEASURE: log it at build (expected about world (1305, -55), local
  about (94, 9)). Keep `coast_road_stop` unchanged (the D13 drive ends there).
- `DevMenu.PUZZLES` row 7: place `coast_layby`; in `play_puzzle` add a `"tower"` branch (like the ghat's): van to
  `coast_layby` facing down the road (towards the tower), `repair_all()`, engine off, handbrake on, headlights off;
  both players out on the van's TOWER-side doors (`teleport(van_xf * Vector3(+-3.2, 0, -1.0))`, the sign of x set by
  which side faces the tower: TO MEASURE, log it); P2 `has_binoculars = true`, P1 none (CHOSEN: one pair, so the jobs
  split); `map_state.holder = 0`, `map_state.napin = true`, stamps cleared; `CoastWatch.reset()`.
- The jump still sets the mood with `set_now(1.0)` for way-out steps. TO MEASURE: 10 s after the jump the mood value
  at the lay-by is 0.62 +- 0.05; if not, the tower branch sets `mood.set_now(0.62)`.
- `Story.to_tower` done: `_near_on_foot("coast_tower", 100.0) or _van_near("coast_tower", 100.0)` (was 90 / 70: the
  lay-by is ~90 m out).

**Checks** (scenario `t_cw_jump`, 2x).
| Check | Holds when | Plant (`core/Plant.gd`) |
|---|---|---|
| `cw_jump_place` | after the jump: van within 3 m of `coast_layby`, engine off, handbrake on; both players on foot, on the floor, within 6 m of the van, on the tower side; the keeper (once spawned) >= 60 m from both players and the van | `jump_at_tower` (the old placement) |
| `cw_jump_calm` | 15 s after the jump: keeper suspicion < 0.3; `camper.attack.interested()` false; fuel unchanged | `jump_at_tower` |
| `cw_jump_kit` | P2 has binoculars, P1 the map, napin true, no stamp | `jump_no_kit` (skip those three lines) |

`t_tower` (QUICK_WORLD smoke "tower") is rewritten as a short smoke over the new rules: jump, keeper on its round,
seen standing in the open, hidden crouched behind B1, both up the ramp in the window, a good pin. Its old body goes.

---

## L1. The place

**What the player sees.** Driving down from the pass, a gravel lay-by on the left verge with an old fence (4 posts,
uneven, one leaning, sagging wire), Naresh's note pinned to the post nearest the van (the note's text is L10), the
"FREE BOXES - take one" card on its own post BEHIND the card (seen from the road), three cardboard boxes stacked
(two at the bottom, one on top a little askew). Beyond: rough headland grass running up to the tower on its legs; a
dune ridge with casuarina trees behind it hides the sea. Between the road and the tower: lobster pots, an upturned
rowing boat on two logs, two net poles with a net heaped at their foot, the fallen wall of an old coast-guard hut
with its chimney lying nearby, clumps of half-sunk rocks in dune grass. Shells lie scattered in the grass.

**Rules.**
- The old four grey blocks and the old box row and sign go (`CoastWatch.setup` rewritten).
- The keeper's round (L2) is the rectangle with corners K1 (+8, Fz+3), K2 (-8, Fz+3), K3 (-8, -7), K4 (+8, -7), where
  Fz = local z of `poi.coast_tower_ramp_foot` (TO MEASURE, log; ~34 if the ground is level). Nothing solid stands
  on or within 1.5 m of the round's lines (it walks straight lines).
- **Hiding spots** (centre positions; each may move <= 2 m to fit the ground; rotations varied, never square to each
  other). Each gives cover a crouched player can hide behind and peek over or past. Heights are the cover's top
  above the ground.

| Spot | What it is | Centre (x, z) | Top | Way |
|---|---|---|---|---|
| H1 | 5 lobster pots (3 stacked, 2 tumbled) + a coil of rope | 4-6 m from the van's tower-side doors, on the verge | 1.2 m | start |
| H2 | a leaning concrete coast-guard post + a broken wall stub 2.5 x 0.4 m | (46, 16) | 1.3 m | split |
| A0 | a stack of lobster pots + a broken fish crate | (42, Fz-2) | 1.2 m | A (wide, round the boat) |
| A1 | rowing boat upturned on two logs, 4.2 x 1.4 m | (34, Fz+12) | 1.25 m | A |
| A2 | two net poles 2.2 m, the net heaped between them (solid heap 2.2 x 0.9) | (22, Fz+16) | 1.2 m | A |
| A3 | 3 half-sunk rocks (tops 0.9-1.4 m) in a dune-grass clump | (11, Fz+11) | 1.3 m | A |
| B1 | the fallen hut wall, 4.5 m long, tilted, a broken window frame in it | (30, 20) | 1.6 m (hides standing) | B (short, round the hut wall) |
| B2 | 2 half-sunk boulders + a small one | (19, Fz-6) | 1.3 m | B |
| B3 | the hut's chimney lying on its side + a rusty water barrel | (12, Fz) | 1.2 m | B |

  Rules on the spots (CHOSEN, from the sight numbers): H1 at most 6 m from the van's door (issue 4: the first cover
  was 9 m off); H2 just outside standing sight of every round point (>= 36 m: day standing sight is 35 m); each hop
  along a way 8-17 m (crouched 2.1 m/s: 4-8 s in the open); every spot's nearest edge >= 4 m from the round's lines
  (CLOSE_SENSE 3 m + 1); the last spots A3 / B3 are 12-16 m from the ramp foot. Hide point of each spot = its centre
  + (centre - nearest round point), flat, normalised x (cover half-depth + 0.5 m).
- **Dressing, not cover** (lived in, never in rows): 6-10 dune-grass clumps, 2 more lone rocks half-sunk 20-40 %,
  a broken oar, roof tiles near B1, a fish crate, 8-12 shells (`Carryable`, kind `"shell"`, mass 0.2) spread among the
  spots (at least 2 within 3 m of each of A1, A3, B2, B3).
- **Sea hidden.** A dune ridge 4-6 m high with a 20-30 m wide base, curving on the sea side from about (-25, -40)
  through (-35, 0) and (-38, 30) to (-30, Fz+26), at least 25 m from the round; casuarina clumps of 3-7 trees on and
  behind it (trunk + cone as the beach's, `LevelPlaces` lines ~195-199), heights 8-12 m within 60 m of the tower, up
  to 16 m further off, each leaning 3-8 deg away from the sea. The builder extends the belt (more clumps, and a dune
  bank with casuarinas on the sea side of the road's next bend, never on the road) until `cw_sea_hidden` passes and
  `cw_deck_view` still passes. TO MEASURE first: run the sea probe on today's world and log where the sea shows. If
  hiding the sea down the road corridor needs more than 1.5 h extra, stop that part and report it.
- Nothing floats, nothing sinks beyond its kind (rocks sink 20-40 % on purpose; everything else <= 0.10 m into the
  ground and no gap > 0.08 m under it).

**Numbers.** Lay-by ~90 m (CHOSEN: the agreed "~90 m off, out of its round"; MEASURED by sampling the road).
Spot positions CHOSEN as above from: standing sight 35 m, crouched 17.5 m, CLOSE_SENSE 3 m, crouch 2.1 m/s.

**Checks** (scenario `t_cw_place`, 2x; probes run without players moving).
| Check | Holds when | Plant |
|---|---|---|
| `cw_sea_hidden` | rays from eye points (1.6 m up) at the lay-by, H1, 4 points along each way, every spot's hide and stand point, and the ramp foot, to 40 sea points spread over the whole sea arc seen from each, ALL hit something before the water | `no_dunes` (ridge + belt not built) |
| `cw_deck_view` | from the deck eye: clear rays to the lighthouse lamp, its rock top, 3 promenade points and 10 sea points | `belt_tall` (belt trees 22 m) |
| `cw_spots_hide` | for each spot, a crouched player at its hide point is NOT seen (the keeper's real `_look`) from 16 round samples where the cover lies between (cover centre nearer the keeper than the hider and within 2 m of the line) | `cover_low` (every cover's height x 0.5) |
| `cw_spots_peek` | at each hide point, facing the tower, crouched, `PlayerRig._peek_offset()` is not zero | `peek_blocked` (every cover 2.5 m tall and 1 m wider) |
| `cw_first_spot` | H1 within 6 m of the van's tower-side door at the lay-by | `first_far` (H1 15 m off) |
| `cw_spacing` | hops 8-17 m on both ways; every spot >= 4 m from the round's lines | `spot_on_round` (B3 moved onto the road-side line) |
| `cw_grounded` | every placed piece passes the float / sink rule above (4 corner rays) | `float_boat` (boat 0.5 m up) |
| `cw_not_rows` | no 3 or more pieces (cover, dressing, fence posts) within 1.0 m of one straight line at even spacing (+-15 %) | `rows` (the old 4-block layout added back) |
| `cw_sign_readable` | from 3 m in front on the road side, the card's text is not crossed by the post (a ray to each corner of the text box hits the card first) | `sign_post_front` (the old sign) |
| `cw_boxes_stacked` | 3 boxes: 2 touching on the ground, 1 resting on them | `boxes_row` (the old row) |
| `cw_place_shots` | pictures from a player's eye at the lay-by (towards the tower: no sea), at H2, behind B1 crouched, at A1, and the ramp foot; LOOKED AT by the builder (visible, reachable, nothing floating) | (a picture check; the plants above show in it) |

---

## L2. The keeper's round

**What the player sees.** A tall thin figure (the creature, a head taller than a person) walks a slow round of the
tower like a coast guard: along one side, stop at the corner, a slow look out (its head turns across the view),
turn, walk on. It walks the same way every time. It never looks back the way it came.

**Rules.**
- The keeper is a `Creature` with: `keeps_post = true` (never drawn to Naresh), `light = 0` (day sight), a
  `director` = `CoastWatch._keeper_round()`, `turn_cap = 60` deg/s, and two new options (default off, so no other
  creature changes): `sight_head := true` (its FOV is centred on `head_forward()`, not the body) and
  `sight_up_deg := 35.0` (a player more than 35 deg above its eye's horizontal is not seen; others: INF).
  Body colour darker for a clear silhouette against the pale mist: albedo (0.10, 0.11, 0.13, 0.9) for the keeper only.
- **The round, in this order, for ever:** K1 -> K2 (the back leg, walking -X behind the ramp foot) -> K3 (the sea-side
  leg, walking -Z: the ramp is behind it) -> K4 (the front leg, walking +X) -> K1 (the road-side leg, walking +Z:
  facing the ramp and the road-side ground). Walk speed 1.5 m/s (CHOSEN: a steady guard's walk; the plain wander is
  1.3; this gives a loop of ~104 s).
- **On a leg:** it walks the straight line, its head straight ahead (look_point INF), so it sees 55 deg to each side
  of its way and nothing behind.
- **At each corner** (dA = the leg it came along, dB = the next leg, O = normalise(dA - dB), the outward diagonal):
  stop facing dA; the head turns from dA through O to -dB at 30 deg/s (3.0 s); holds 1.0 s; then the body and head
  turn together from -dB back through O and dA to dB at 60 deg/s (3.0 s for 180 deg), never through -dA; then walks
  on. Corner stop = 7.0 s (CHOSEN). The head never points within 90 deg of -dA, so a wedge 70 deg wide behind it
  (around the way it came) is never seen.
- **After a disturbance** (it heard or saw something, went curious, carried a box, the van): the director picks the
  corner nearest to it, walks there and carries on in round order.
- Everything else is the plain creature: it sees and hears as today (a sound stops it and turns its body for
  `ATTEND` 2.5 s; suspicion 0.3 = curious and walks to look; 1 = takes at 7 m/s; gives up 10 s after losing sight).
- **It never climbs the ramp except to take someone it has seen on it:** while the keeper exists, CoastWatch adds a
  funnel {box: the AABB of the ramp and deck, its bottom 1.2 m above the highest ground under it; entry: the ramp
  foot}; removed on reset and when it leaves. So a chase goes to the ramp foot and up the ramp's middle, never into
  the rails.
- **Story gate:** the keeper spawns only while the story is at `to_tower`, `tower` or `stamp_beach` and the flag
  `tower_done` is not set (built today it spawns at any step). Spawn conditions otherwise as today (on foot within
  130 m, or the van parked engine-off within 130 m). It spawns at K3 (the far side) facing dB.

**Numbers.**
| Number | Value | Source |
|---|---|---|
| Walk speed | 1.5 m/s | CHOSEN (above) |
| Corner stop | 7.0 s: sweep 90 deg at 30 deg/s, hold 1 s, turn 180 deg at 60 deg/s | CHOSEN: slow enough to read, short enough that a loop is under 2 min |
| Round size | x +-8, z -7 to Fz+3 (~16 x ~44 m) | CHOSEN: the ramp inside the round, its back leg 3 m behind the ramp foot, the front leg clear of the deck (2.6) by 4.4 m |
| Loop time | ~104 s (120 m / 1.5 + 4 x 7) | from the two above; TO MEASURE in a run |
| Blind wedge | 70 deg behind (180 - 2 x 55) | FOV 110 (MEASURED) |
| Climb time | TO MEASURE: P1 walking (not sprinting) from the ramp foot to the deck, real inputs; expected ~8-9 s (34 m at 4.3 m/s on the slope) | a run |
| Safe window | TO MEASURE: per loop, the longest stretch during which a STANDING player at ANY 1 m step of the ramp (foot to deck) is not visible to the keeper's real sight; expected ~45-52 s (from leaving K2 to leaving K4) | probe over one loop, 0.25 s steps |
| Window rule | window >= max(climb + 2 s, 1.2 x climb) (the user's Round 3: "~12 s if the climb is ~10 s") | the user |

  If the window fails the rule: first lower the walk speed to 1.3 m/s; if still failing, report (do not change the
  round's shape without the user).

**Checks** (scenario `t_cw_round`, 2x, the keeper called near per v8's creature call where not about finding).
| Check | Holds when | Plant |
|---|---|---|
| `cw_round_corners` | over one loop it stops at K1, K2, K3, K4 in that order, 6.5-7.5 s each, within 1.0 m of each corner | `no_corner_stop` (walks through corners) |
| `cw_sweep` | at each corner the head's yaw from dA reaches >= 80 deg towards -dB | `no_sweep` (head stays forward) |
| `cw_never_back` | over two loops with no disturbance, `head_forward()` is never within 90 deg of -dA | `looks_back` (the sweep goes to the -dA side) |
| `cw_sight_head` | at a corner with the head at -dB: a standing player 15 m out along -dB is seen; one 15 m along dA after the turn passed it (now outside the head's FOV) is not | `sight_body` (FOV from the body, as today) |
| `cw_blind_behind` | a standing player 10 m behind it, inside the wedge, is never seen during a whole leg | `fov_wide` (FOV 250 deg) |
| `cw_deck_unseen` | a standing player at each of 9 deck points (middle, 4 corners, 4 rail mids) is never seen from 64 round samples | `sees_up` (no 35 deg limit) |
| `cw_ramp_window` | the measured safe window meets the window rule | `round_reversed` (the round walked the other way: the safe leg faces the ramp) |
| `cw_seen_open` | a player standing in the open 16 m in front of it is seen at once and taken within 6 s | `keeper_blind` (sight 0) |
| `cw_speed` | leg speed 1.5 +- 0.1 m/s | `keeper_fast` (3.0 m/s) |
| `cw_spawn_story` | no keeper with the story at `ghat` or `to_beach` with players on foot at the tower; a keeper at `tower`; none after `tower_done` | `spawn_any_story` (today's rule) |
| `cw_ramp_chase` | a player seen standing on the lower ramp: the keeper goes to the ramp foot, then up the middle; it never touches a rail | `no_ramp_funnel` |
| `cw_round_shots` | pictures: the keeper at a corner mid-sweep from H2 and from behind B1 (peeking); LOOKED AT | (picture) |

---

## L3. Mist and the eye beams

**What the player sees.** Late afternoon, a sea mist rolling in, thicker low down towards the water. The keeper's
eye glow shows as two faint beams in the mist, so you can read where it looks from far off. From the deck the
lighthouse still shows through the binoculars.

**Rules.**
- `Mood` gets `mist` (0..1). CoastWatch sets it from the nearest player's flat distance to the tower: 1 within 300 m,
  falling to 0 at 500 m (CHOSEN: the play area plus the drive in). Starting values (TO MEASURE by the two picture
  checks below, then fixed): `fog_depth_begin` lerp to 25 m, `fog_depth_end` lerp to 1000 m, `fog_density` lerp to
  0.70, `fog_light_color` lerp to (0.74, 0.78, 0.82), height fog `fog_height = SEA_Y + 15`, `fog_height_density`
  0.05 x mist (thicker near the water: real). Applied like `fog_boost` in `Mood._apply` (and the per-player copies).
- Two beams on the keeper's head pivot, one per eye: a cone (radius 0.03 m at the eye, 1.0 m at the end, 14 m long)
  along the head's -Z, unshaded, additive, alpha fading to 0 along its length, alpha at the eye = 0.10 x mist x
  (0.5 + 0.5 x its eye level); no collision, no shadow, layer 1 (both players see them).
- Mist and beams go to 0 when the keeper leaves (L9) over its fade.

**Checks** (scenario `t_cw_mist`, 2x; the camera clip 1x).
| Check | Holds when | Plant |
|---|---|---|
| `cw_beams_follow_head` | each beam's axis within 3 deg of `head_forward()` through a corner sweep; alpha > 0 with mist > 0.5; 0 with mist 0 | `beams_body` (beams fixed to the body) |
| `cw_beams_no_block` | rays on every layer the game uses (sight, peek, interact) pass through the beams | `beam_collide` (a collision shape on the beam) |
| `cw_lighthouse_mist` | from the deck through binoculars at 8x aimed at the lighthouse: the mean luminance of the lighthouse tower's pixels differs from the 20-px ring round it by >= half the difference in the same shot with mist 0 (TO MEASURE: log both) | `mist_thick` (fog end 300 m) |
| `cw_keeper_readable` | from H1 and from H2, picture with the keeper 40-60 m off: >= 30 beam-coloured pixels (hue 190-210, value > 0.6) near its head; LOOKED AT | `beams_off` |
| `cw_mist_clip` | a 1x moving-camera clip (10 s, round the keeper at 20 m and along the beams) shows no flicker or z-fighting; LOOKED AT frame by frame (v7 item 5) | `beam_zfight` (a second beam coplanar with the first) |

---

## L4. Boxes and the keeper's pile

**What the player sees and does.** Take a box from the stack; E puts it over you. Still, you are a box. Move while it
looks and it comes to stare. If it catches you in the box, it lifts the box off you (you stand there, exposed),
carries the box in both arms to a pile under the deck by its front sea-side leg and drops it there. Three boxes,
no more: the pile is a tally of your mistakes, and you can sneak in and take one back.

**Rules.**
- Boxes as today (`CardboardBox`): sight 3 m still / 6 m moving; a box moving in its FOV within 35 m makes it curious
  (cap 0.65), it walks to 4.5 m and stares.
- New: a keeper in TAKE whose target is in a box, on reaching CATCH (1.5 m), does NOT call `Taken.take`. It calls
  `CoastWatch.box_catch(player)`: `player.leave_box(false)` (box off, the player not taken, no grace), the box
  reparented to the keeper's rig at chest height (local (0, 1.6, -0.45)), arms forward 70 deg, 1.0 s lift, then it
  walks to the pile at 1.5 m/s and puts the box down there (unstowed, a real body again). While lifting and carrying
  it is `passive` (sees and hears nothing: hands full, CHOSEN: gives the caught player the carry time to hide;
  open question Q1). Then the round resumes from the nearest corner.
- Pile point P = (-2.0, -3.6) local (inside the round, under the deck's front edge by the front sea-side leg).
  Each box lands within 1.5 m of P, tumbled (yaw random, no grid).
- An EMPTY box anywhere is just a box: it ignores it (no catch, no carry).
- Always exactly 3 `TowerBox` nodes exist (after catches, resets, saves and loads).

**Checks** (scenario `t_cw_boxes`, 2x).
| Check | Holds when | Plant |
|---|---|---|
| `cw_box_still_safe` | a player in a box, still, 4 m from a leg, while it walks the leg past: not caught, suspicion < 0.3 | `box_seen_far` (box still sight 10 m) |
| `cw_box_moves_looked` | a box moving in its FOV at 20 m: it goes curious, walks to 4.5 +- 0.7 m and stares | `box_ignored` (moving box not seen) |
| `cw_box_caught_pile` | a boxed player it takes: box off, `taken_grace` stays 0, the box ends within 1.5 m of P, then it is back on its round within 25 s | `box_caught_takes` (Taken instead) |
| `cw_carry_passive` | while carrying, a player standing in the open 10 m in front is not taken | `carry_sees` |
| `cw_three_boxes` | exactly 3 TowerBox nodes after 2 catches, after `reset()`, after save + load | `box_spawn_new` (a caught box is replaced at the stack) |
| `cw_pile_tally` | boxes on the pile = catches so far | `box_dropped_where_caught` |
| `cw_box_shots` | pictures: the lift, the carry, the pile from the round; LOOKED AT (nothing floating, the box in its arms) | (picture) |

---

## L5. The map falls when its carrier is taken

**What the player sees.** The player with the map is taken: the usual white-out, they wake at the pass. The keeper
walks to its pile holding the paper map and drops it there. Someone has to sneak in and take it back.

**Rules.**
- When the keeper takes the map holder (`MapState.holder == player.index`) while the story is at `tower` or
  `stamp_beach`: `holder = -2` (new value: "at the watchtower"). A folded paper-map mesh (0.3 x 0.02 x 0.2 m) appears
  in the keeper's right hand at the take; it walks to P (`passive` while carrying, as L4) and drops a `TowerMap`
  pickup within 1.5 m of P, on the ground: an interact area "Pick up the map" (E / X). Picking it up sets
  `holder` = that player; the pickup goes.
- `MapState.who_has_it` for -2: "The map fell at the foot of the watchtower, on its pile." `to_dict` / `from_dict`
  keep -2; on load the pickup is remade at P (but see the load rule, edge case 6).
- A take on the ramp: the same (it walks down the ramp to P).
- Both taken (today's rule: both wake at the van, a leak): the map stays at the pile; the keeper back on its round.

**Checks** (scenario `t_cw_map`, 2x).
| Check | Holds when | Plant |
|---|---|---|
| `cw_map_drops` | P1 holding the map, taken in the open: holder -2; the keeper carries the map mesh to P; a TowerMap pickup lies within 1.5 m of P on the ground | `map_goes_with` (holder kept) |
| `cw_map_drops_ramp` | the same with P1 taken on the lower ramp | `map_goes_with` |
| `cw_map_pickup` | P2 (pad, X) at the pile picks it up: holder 1; the pickup gone; P2 can open it | `map_pickup_dead` (no interact area) |
| `cw_map_text` | `who_has_it(-2)` gives the line above for both players | `map_text_desk` (the -1 text) |
| `cw_both_taken` | P2 taken, then P1 taken > 30 m away: both by the van, a leak on, the map at the pile, the keeper on its round within 30 s | `both_wake_far` (the both-rule off) |
| `cw_drop_point` | a take near the tower wakes you at the pass drop point, 150-400 m away, > 130 m from the tower | `drop_inside` (wake at the tower's drop point) |

---

## L6. The creak, the gulls, the shell

**What the player sees and hears.**
- Two people on the ramp at once and it creaks: the keeper stops and turns to the ramp.
- Three gulls sit on the ramp's road-side rail. Walk up close and they flap off screeching, out over the dunes; the
  keeper turns to the noise if it is near enough. A minute later they fly back, one by one, and land on the rail.
- Throw a shell: it clicks where it lands and the keeper stops and looks there for a moment, then walks on.

**Rules.**
- **Creak:** while both players stand on the ramp's top surface (inside its box) at once: `Hearing.emit(ramp middle,
  30.0, "creak")` + Sfx "creak", every 1.0 s while it lasts. CHOSEN 30 m: the farthest round point from the ramp's
  middle (K3 / K4) is ~26 m, so it is heard all round. Each creak is a normal sound for the creature (step 0.25,
  stop and turn for ATTEND): two creaks = curious, it walks to look.
- **Gulls:** 3 gull bodies (white and grey, wings folded, small idle bob) on the road-side rail top, between 55 %
  and 75 % of the way down the ramp, 0.6-1.0 m apart. Flush when a player comes within 6 m (3 m crouched; CHOSEN:
  real gulls flush at about a walking person's 5-10 m), a thrown thing lands within 4 m, or a box moves within 4 m.
  Flush = they fly off towards the sea (-X), climbing, gone from the rail; `Hearing.emit(their middle, 30.0,
  "gulls")` + a screech (Sfx "caw" pitched x1.6, TO CHECK by ear). CHOSEN 30 m: heard from the back and side legs,
  not from the front leg (K3 / K4 are ~38 m away) so shooing them while it is on the front costs nothing. They fly
  back 60 s after the flush (CHOSEN: one safe window), land one by one 1-3 s apart. A gull never appears: it flies in.
- **Shell:** a `"shell"` Carryable (mass 0.2: a throw flies ~9 m/s, lands ~8-10 m off). Its landing emits radius
  12 m, what = `"shell"` (CHOSEN: a small click). In `Creature._listen`, a `"shell"` sound raises suspicion by 0.25
  but never past 0.29 (so it stops and turns to look for ATTEND 2.5 s and never walks off: "a helper only").

**Checks** (scenario `t_cw_sounds_ramp`, 2x).
| Check | Holds when | Plant |
|---|---|---|
| `cw_creak` | both on the ramp: a creak within 1.0 s; the keeper (anywhere on its round) turns its body within 30 deg of the ramp's middle within 3 s; suspicion >= 0.25 | `creak_off` |
| `cw_creak_single` | one player walking up the whole ramp: no creak | `creak_single` (creaks for one) |
| `cw_creak_seen` | both standing on the ramp with the keeper on the front leg: it turns, sees them, takes one | `creak_off` |
| `cw_gulls_flush` | P1 walking within 6 m: the gulls flush and screech; with the keeper on a back corner (within 30 m) it turns to them within 3 s; with it on the front leg it does not react | `gulls_silent` (no sound), `gulls_far` (radius 200 m) |
| `cw_gulls_return` | they land back on the rail 60 +- 5 s after a flush, each flying in from > 20 m away | `gulls_pop` (put back at once on the rail) |
| `cw_shell_look` | a shell landing 8 m from it: it stops, turns towards the landing within 2.5 s, suspicion stays < 0.3, back on its round after | `shell_lure` (a shell counts as a lure: 0.35 and walks there) |
| `cw_shell_shots` | pictures: the gulls on the rail from the ramp foot, mid-flush; LOOKED AT (on the rail, not floating) | (picture) |

---

## L7. Box your partner (S1)

**What the player does.** Holding a box, face your partner within 1.6 m: "[E / X] Put the box over P2". They are
under it (crouched, as if they had put it on themselves); they lift it off with E / X as usual.

**Rules.** Allowed when the partner is on the floor, not seated, not on a ladder, holding nothing, not in a box,
not taken. `partner.enter_box` path with your held box (a new `PlayerRig.box_partner(q)`: drop the box, `q.box = b`,
`q.in_box = true`, `b.wear(q, q._box_slot)`). Prompt texts use `dev.glyph`. Naresh: not now.

**Checks** (scenario `t_cw_partner`, 2x).
| Check | Holds when | Plant |
|---|---|---|
| `cw_box_partner` | P1 (keyboard) holding a box, facing P2 at 1.2 m, presses E: P2 in a box, P1 holds nothing; P2 (pad) presses X: the box off and in P2's hands. And the same P2 -> P1 on the pad | `box_partner_off` (no prompt) |
| `cw_box_partner_hides` | P2 boxed by P1, still, 4 m from a leg: not caught as it passes | `box_seen_far` |

---

## L8. Leaving before the pin brings the keeper to the van

**What the player sees.** Before the pin is on the map, someone starts the van (or drives off): far off, the keeper
turns, leaves its round and walks towards the van. The needle climbs and fuel drips (the ghat's rule). Switch off
and keep still: about 25 s later it loses interest and walks back to its round. After a good pin, starting the van
does nothing.

**Rules** (CoastWatch drives it, as the ghat's Problem; the keeper has a director, so it has no van senses of its own).
- Before `tower_done` and while the keeper exists, the keeper goes to **van mode** when: (a) the engine goes from
  off to on; or (b) the van, engine on, moves more than 10 m from where it stood when the keeper appeared; or (c) the
  van moves faster than 1.5 m/s within 45 m of it and inside its head's FOV, or is within 15 m of it (the plain
  creature's van sight). Arriving with the engine on and getting out with it idling, without driving, does NOT
  trigger it.
- Van mode: its director goal = walk to the van and round it at 7 m (`VAN_ORBIT`), speed 1.6 m/s; it still sees and
  takes players on foot as usual. Each physics tick in van mode, CoastWatch calls
  `camper.attack.creature_interested(keeper, delta)` (heat + leak wherever the van is).
- Interest: kept while the engine runs. When the engine is off it ends 25 s later (CHOSEN: fixed so tests are
  deterministic; the plain creature's 20-40 s van memory). Then it walks back to its round (nearest corner).
- Leash: it follows the van at most 150 m from the tower, then stands and faces it (CHOSEN: it does not wander the
  world); interest and heat go on while the engine runs (no driving away). A van driven on with it interested boils
  dry as on the ghat.
- A good pin (L9) ends van mode at once: interest off (heat stops 1 s later), the keeper leaves (L9).

**Checks** (scenario `t_cw_leave`, 2x; the drives in it 1x).
| Check | Holds when | Plant |
|---|---|---|
| `cw_leave_engine` | no pin: P1 in the driver's seat starts the engine (real key): within 2 s `attack.interested()`, the keeper's goal is at the van, it walks there | `leave_free` (no van mode) |
| `cw_leave_drive` | no pin, engine already on since arrival: the van driven 12 m: van mode | `drive_free` (only (a) triggers) |
| `cw_van_close` | no pin: the van driven to 12 m of the keeper: van mode | `van_unseen` (no (c)) |
| `cw_arrival_quiet` | arrive with the engine on, both out, engine left idling 30 s, nobody drives: no van mode | `trigger_on_idle` |
| `cw_leave_calm` | engine off: interest ends 25 +- 1 s later, heat stops within 1.5 s of that, the keeper back on its round within 60 s | `keeper_keeps_van` (interest never ends) |
| `cw_no_drive_away` | interested, the van driven 300 m off (1x): the temperature keeps rising; the keeper stops at 150 m from the tower | `heat_near_only` (no heat beyond 60 m) |
| `cw_pin_beats_van` | in van mode, a good pin placed: interest off within 1.0 s, the keeper leaving | `pin_no_release` |
| `cw_after_pin_free` | after a good pin: engine start and a 50 m drive: no van mode, no heat | `leave_after_pin` |

---

## L9. The pin near the lighthouse

**What the player sees and does.** Both on the deck. The one with binoculars (P2) finds the white lighthouse on its
rock at the north end of Bessi beach, far down the coast through the mist. It is not on the map. They talk the map
player in: where it stands against the shore and the roads now seen from up here. The map player opens the map,
zooms in and sticks the napin. A miss pops out: "That's not it. It doesn't match what I can see." A good pin sticks;
the story moves on; the keeper stops, turns to the sea and walks off into the mist, its eyes fading.

**Rules.**
- **The deck reveal:** the first time either player stands on the deck, the map gets what you see from up there:
  the rest of Beach Road, the Bessi loop, the Coast Road from the loop north to world z -250, and the landmark
  "roses" (Bessi). NOT the lighthouse and NOT the "beach" landmark (CHOSEN, Round 1: "the paper map shows the coast
  and the roads but NOT the lighthouse"). The printed coast (relief) is already there.
- **A good pin:** within R_PIN = 50 m (flat, world) of `poi.lighthouse`, placed while BOTH players stand on the deck
  (inside its 6.4 x 5.2 m, feet within 0.5 m of its floor). CHOSEN 50 m: in the middle of the user's 40-60 m; at 6x
  zoom it is ~68 px on a ~902 px sheet (TO MEASURE: log the sheet's size in the side-by-side view and check R_PIN
  >= 30 px at 6x and >= 6 px at 1x). Then: flag `tower_done`; `Story.stamp_beach` done =
  `flags.has("tower_done")`; the keeper leaves.
- **A miss** (pin > 50 m off) while the story is at `stamp_beach`: the pin stays 1.0 s, then is removed; the map
  player's partner says (to both screens): "That's not it. It doesn't match what I can see." Try again, no limit.
- **Only one on the deck:** the pin is removed after 1.0 s with: "You need the other one up here too: one on the
  binoculars, one on the map."
- **The keeper leaves:** `passive = true`; it turns to face -X (the sea), walks at 1.3 m/s; after 40 m it fades
  (eyes, beams, body alpha) over 6 s; removed at 60 m; the funnel removed; mist eases to 0 over 20 s. It never spawns
  again (`tower_done`).
- **Map zoom:** exists (1x-6x). TO CHECK: the pad's `map_zoom_in / out` are mapped in `InputDevice`; if not, map them
  to RB / LB while the map is open.
- **Story texts:** `stamp_beach` text "From the top: find the lighthouse at Bessi and put the napin on it"; hint:
  "One looks through the binoculars (hold <zoom>): the white lighthouse stands on the rocks at the north end of Bessi
  beach. It isn't on the map: tell the one with the map where it is, against the shore and the roads. Open the map
  (<map>), zoom in (<map zoom>) and stick the napin on it." (keys by `dev.glyph`, both devices).
- **to_beach** done also when on foot within 120 m of `poi.lighthouse` (the nav now points at the pin by the
  lighthouse, the promenade's north end): `_near_on_foot("beach", 90) or _near_on_foot("photo_spot", 60) or
  _near_on_foot("lighthouse", 120)`.

**Checks** (scenario `t_cw_pin`, 1x for the map steps, 2x for the rest).
| Check | Holds when | Plant |
|---|---|---|
| `cw_pin_near` | both on the deck, a pin 40 m from the lighthouse placed with the real map controls (mouse LMB): sticks; `tower_done`; story at `to_beach` | `pin_old_rule` (300 m round `poi.beach`) |
| `cw_pin_miss` | a pin 80 m off: gone 1.0 s later, the line shown, story still `stamp_beach` | `pin_any` (any pin sticks) |
| `cw_pin_both` | only P1 on the deck, a good pin: removed, the line shown | `pin_one` |
| `cw_pin_readable` | side-by-side layout: R_PIN in screen px at 6x >= 30 and at 1x >= 6 (logs the sheet size) | `pin_tiny` (R_PIN 5 m) |
| `cw_deck_reveal` | after the first deck visit: the listed roads and "roses" revealed; the lighthouse never a landmark; "beach" still hidden | `lighthouse_on_map` (adds it) |
| `cw_walk_off` | after the pin: it walks towards -X, is gone by 60 m, takes nobody on the way (a player standing in its path at 10 m), never respawns | `keeper_stays` (stays on its round) |
| `cw_to_beach_lighthouse` | story at `to_beach`, P1 on foot 100 m from the lighthouse: done | `to_beach_old` |
| `cw_map_zoom_pad` | P2 on the pad, map open, zoom in: zoom 1.5 | `pad_no_zoom` |
| `cw_pin_shots` | pictures: the deck through binoculars at the lighthouse; the map at 6x with the pin; LOOKED AT side by side (the shore and roads read in both) | (picture) |

---

## L10. Sound, Naresh's note, texts

**Rules.**
- Sound bed: wind (NoiseLoop WIND) and surf (NoiseLoop WATER) from a source on the deck, `max_distance` 25 m (heard
  on the deck and the upper ramp only); the keeper's hum (exists); creak, gulls, shell click (Sfx "click"), box lift
  (Sfx "pickup" at the box), map drop (Sfx "paper_close"). Each sound prints a log line `[cw] sound <name> at <pos>`.
- Naresh's note: a `NareshNote` (as the ghat milestone's) on the fence post nearest the van: "They like high places.
  This one keeps watch like the coast guard did: it walks round, looks out at every corner, and never looks back
  the way it came. Stay behind it, and keep quiet: it turns to a noise. - N." Read flag `note_tower`.
- The keeper's first line (on spawn): "Something tall is walking round the watchtower, slow, like a guard on his
  round. It stops at each corner and looks out. Keep low (<crouch>) behind things and peek (hold <zoom>) to watch
  it."
- `tower` hint: "It walks round the tower and looks out at each corner, never back the way it came. Move when its
  back is to you: one peeks and says go, the other moves, then swap. One up the ramp at a time: two on it and it
  creaks. Mind the gulls on the rail. The boxes by the road: keep still when it looks."
- Every key in these texts through `dev.glyph` (both devices).

**Checks** (scenario `t_cw_texts`, 2x).
| Check | Holds when | Plant |
|---|---|---|
| `cw_note` | P1 reads the note at the lay-by (real E): `note_tower` set; text box fits (`t_hud_text` rules) | `note_missing` |
| `cw_sounds_logged` | in one scripted pass every sound above logs once at the right place; the deck bed is silent at the ramp foot | `creak_silent` (creak with no Sfx) |
| `cw_texts_keys` | the new texts pass `t_hud_text`'s key scan for both devices | `tower_keys_kb` (keyboard keys only) |

---

## 3. Edge cases (each rule and its check)

| # | Case | Rule | Check |
|---|---|---|---|
| 1 | One player taken on the ramp holding the map | L5: the keeper walks down the ramp to its pile with the map; the partner fetches it | `cw_map_drops_ramp` |
| 2 | Both taken | today's rule: both at the van with a leak; the map stays at the pile; the keeper back on its round | `cw_both_taken` |
| 3 | A box left on the ramp | it is just a box (the keeper ignores empty boxes); 0.95 m of the 1.8 m ramp, so a player walks past it; if it slides, it stops on the ramp or at its foot | `cw_ramp_box` (P1 walks up past a box set mid-ramp, the box ends on the ramp or within 3 m of the foot; plant `box_wide`: box 1.7 m wide) |
| 4 | The keeper going for the van while someone places the pin | the pin beats everything: van mode ends, it leaves | `cw_pin_beats_van` |
| 5 | A pin placed, then the van started | nothing comes | `cw_after_pin_free` |
| 6 | Quitting / loading mid-puzzle | `SaveGame.apply` calls group `coast_watch` `match_story`: with the story at `tower` or `stamp_beach` -> story back to `tower` (CHOSEN, open question Q3), `CoastWatch.reset()` (keeper gone until someone comes near, boxes back on the stack, pile empty, gulls on the rail, a map at the pile back to P1, a pin removed), both players at the lay-by beside the van (van to the lay-by if it is within 300 m of the tower) | `cw_load_back_road` (save on the deck, load: all of that; plant `load_keeps_deck`) |
| 7 | A story or Puzzles jump to `tower` or earlier after mistakes | `reset()` as above (it is in `WAY_OUT_RESETS`); `reset()` grows to cover boxes, pile, map, gulls, mist, funnel, flags `tower_done`, `note_tower` | `cw_reset_jump` (plant `reset_keeps_pile`) |
| 8 | The player who never picks up a box | boxes are optional: the clean walk's P1 never touches one | the clean walk (P1 never holds a box: a walk check `p1_no_box`) |
| 9 | Naresh absent | the keeper exists only at `to_tower` / `tower` / `stamp_beach`, before Naresh is met; `keeps_post` keeps it on its round if a dev-menu Naresh is near | `cw_naresh_absent` (at the jump `boot.naresh` is null or not in the tree; a dev-spawned Naresh 10 m off doesn't pull it off its round; plant `keeper_follows_naresh`: keeps_post false) |
| 10 | Players stop at the nearest road point (47 m) instead of the lay-by | allowed: closer and in sight of its front corners (their mistake); van rule (c) applies if they drive near | `cw_van_close` |
| 11 | A player sprints between spots | sprint is heard 18 m and seen 45 m: the plain rules | `cw_seen_open` covers sight; no new check |

---

## 4. The manifest (frozen before the proofs)

Every check above, its plant, and where it runs. Scenarios run at 2x unless marked; the walks per §5.

| Group (scenario) | Checks | Speed |
|---|---|---|
| `t_cw_jump` | cw_jump_place, cw_jump_calm, cw_jump_kit | 2x |
| `t_cw_place` | cw_sea_hidden, cw_deck_view, cw_spots_hide, cw_spots_peek, cw_first_spot, cw_spacing, cw_grounded, cw_not_rows, cw_sign_readable, cw_boxes_stacked, cw_place_shots | 2x (probes static) |
| `t_cw_round` | cw_round_corners, cw_sweep, cw_never_back, cw_sight_head, cw_blind_behind, cw_deck_unseen, cw_ramp_window, cw_seen_open, cw_speed, cw_spawn_story, cw_ramp_chase, cw_round_shots | 2x |
| `t_cw_mist` | cw_beams_follow_head, cw_beams_no_block, cw_lighthouse_mist, cw_keeper_readable, cw_mist_clip | 2x; the clip 1x |
| `t_cw_boxes` | cw_box_still_safe, cw_box_moves_looked, cw_box_caught_pile, cw_carry_passive, cw_three_boxes, cw_pile_tally, cw_box_shots | 2x |
| `t_cw_map` | cw_map_drops, cw_map_drops_ramp, cw_map_pickup, cw_map_text, cw_both_taken, cw_drop_point | 2x |
| `t_cw_sounds_ramp` | cw_creak, cw_creak_single, cw_creak_seen, cw_gulls_flush, cw_gulls_return, cw_shell_look, cw_shell_shots | 2x |
| `t_cw_partner` | cw_box_partner, cw_box_partner_hides | 2x |
| `t_cw_leave` | cw_leave_engine, cw_leave_drive, cw_van_close, cw_arrival_quiet, cw_leave_calm, cw_no_drive_away, cw_pin_beats_van, cw_after_pin_free | 2x; drives 1x |
| `t_cw_pin` | cw_pin_near, cw_pin_miss, cw_pin_both, cw_pin_readable, cw_deck_reveal, cw_walk_off, cw_to_beach_lighthouse, cw_map_zoom_pad, cw_pin_shots | map steps 1x, rest 2x |
| `t_cw_texts` | cw_note, cw_sounds_logged, cw_texts_keys | 2x |
| `t_cw_edges` | cw_ramp_box, cw_load_back_road, cw_reset_jump, cw_naresh_absent | 2x |
| walk `tower` | every step's expects + p1_no_box + the always-on rules (v8 stuck rule, no script error) | §5 |
| walk `tower_mistakes` | its expects (§5) | §5 |

The eight issues from the look (§7 "What I saw"), each with its check: 1 the jump -> `cw_jump_place` (first);
2 grey blocks in a line -> `cw_not_rows` + `cw_place_shots`; 3 the sea in view from the ground -> `cw_sea_hidden`;
4 the first cover 9 m off -> `cw_first_spot`; 5 only one needs to go up -> `cw_pin_both`; 6 the sign's post and the
box row -> `cw_sign_readable`, `cw_boxes_stacked`; 7 the keeper hard to see at 37 m -> `cw_keeper_readable`;
8 nothing special to the place -> `cw_box_caught_pile`, `cw_map_drops`, `cw_creak`, `cw_gulls_flush`.

Plants: every name above goes into `core/Plant.gd`'s header list with one line each, read only at the line it
breaks (`Plant.on("name")`), as today. Proofs: each plant alone, the named check FAILS with it and PASSES clean;
before proving, each scenario logs a count of the state its plants break (a catch happened, a creak happened...).
Proofs run in lane b (`LANE=b`) while lane a builds or walks. Every check and plant goes into
`notes/CHANGE_LEDGER.md` as it lands.

---

## 5. The walks

Both walks: `tools/live/make_tower.py` -> `tools/live/tower.json` (and `make_tower_mistakes.py` ->
`tower_mistakes.json`), shaped like `make_ghat.py`: setup `boot._on_joy_changed(0, true)` (P2 on the pad, split
screen); P1 = keyboard + mouse, P2 = pad; real inputs only (walk, tap, hold, pad, mouse, look); crouch = `down` CTRL
/ `pad_down` B before a walk and `up` after (TO CHECK `_key("CTRL")` works; add it if not). Walk default
`"tspeed": 2`; per-step overrides as marked. PlayTest helpers to add (call keys never "p1" / "p2"): `cw()`, `kp()`
(the keeper), `kp_phase()` ("leg" / "corner" / "van" / "carry" / "leave" / ""), `kp_corner()` (1-4 or 0),
`ramp_safe()` (true inside the measured safe window), `spot_hide("B1")`, `spot_peek("B1")`, `gulls_away()`,
`on_deck(i)`, `kp_away_from(spot)` (that spot outside the keeper's head FOV and > 20 m from it), `pin_at(dx, dz)` (a world point near the lighthouse). Waits on the keeper use `until` on these (the
test player reads the round the way a peeking player does; declared, not hidden). Every `max` below is a first cap:
after the first clean run each becomes 3x the measured time (v8).

### Walk `tower` (the clean path)
| # | Step | Expect (within) | Speed | Save point holds |
|---|---|---|---|---|
| 1 | F1 Puzzles -> The coast watchtower | at the lay-by, van parked engine off, keeper spawned and on its round, P2 binoculars, P1 the map (6 s) | 2x | resumable (standing, empty hands, engine off) |
| 2 | P1 walks to the fence, reads Naresh's note (E) | `note_tower` (20 s) | 2x | resumable |
| 3 | both crouch behind H1; P2 peeks with the binoculars (hold LT) at the keeper until it is mid-sweep at a corner | P2 peeking, `kp_phase()=="corner"` (120 s) | 2x | NOT resumable (crouched): resumes from 2 |
| 4 | the slow camera pass: P2's view pans across the keeper and its beams for 10 s | the beams visible (alpha > 0) (15 s) | **1x** | not resumable (crouched) |
| 5 | both stand, walk to H2 (open, safe ground) | both within 1.5 m of H2's hide point, never seen (40 s) | 2x | resumable |
| 6 | P2 walks back to the stack, takes a box, returns to H2 | P2 holds a box at H2 (60 s) | 2x | NOT resumable (held item): resumes from 5 |
| 7 | leapfrog way B, hop 1: P1 peeks; when `kp_away_from("B1")` (B1 outside its head's FOV), P2 (box carried) crouch-runs to B1; then P2 peeks and P1 crouch-runs to B1 the same way | both at B1, never seen (150 s) | 2x | not resumable (crouch / box) |
| 8 | hop 2: the same to B2; P2 gets under the box at B2 and keeps still while the keeper walks the road-side leg past | P2 in the box, not caught, keeper passed B2 (150 s) | 2x | not resumable |
| 9 | P2 lifts the box off and puts it over P1 (box your partner), then lifts it off P1 again and leaves it at B2 | P1 was boxed by P2, both empty-handed after (20 s) | 2x | not resumable |
| 10 | hop 3 to B3 (P1 then P2) | both at B3, never seen (150 s) | 2x | not resumable (crouched) |
| 11 | P1 picks up a shell at B3 and, when the keeper is on the front leg, throws it at the gulls | the gulls flush; the keeper does not turn (out of earshot) (120 s) | 2x | not resumable |
| 12 | on `ramp_safe()`: P1 walks to the ramp foot and up the ramp | P1 on the deck, never seen, no creak (40 s) | 2x | resumable on the deck (standing) |
| 13 | P2 waits for the next safe stretch if needed, then walks up | both on the deck, never seen, no creak, P1 never held a box (150 s) | 2x | resumable |
| 14 | P2 binoculars at the lighthouse (look + hold LT); P1 opens the map (M), zooms in to 6x (wheel), pins 120 m off the lighthouse (LMB) | the pin gone after 1 s, the miss line shown (30 s) | **1x** | resumable (map closed at step start) |
| 15 | P1 moves the pencil to the lighthouse (`pin_at(15, -10)`), LMB | `tower_done`, story `to_beach` (30 s) | **1x** | resumable |
| 16 | the keeper walks off into the mist; P1 closes the map and watches from the rail | keeper gone, never took anyone (60 s) | 2x | resumable |

Recorded (`tools/record_walk.sh tower --fresh`, always 1x, `appdata/videos/`): only the puzzle (no credits, nothing
from elsewhere). Before sending: the builder watches it, makes a frame grid (`fps=1/10`), and checks the mist / beams
for flicker frame by frame around step 4; sends it with the step times and what to judge (the round reads at a
glance, the beams, the leapfrog, the box gags, the gulls, the view, the miss and the good pin, the walk-off).

### Walk `tower_mistakes` (each promised mistake happens once)
| # | Step | Expect | Speed |
|---|---|---|---|
| 1 | Puzzles jump; P1 in the driver's seat starts the engine (X) | van mode, `attack.interested()` (10 s) | 1x (engine) |
| 2 | engine off, both stay seated, wait | interest ends ~25 s after, keeper back on its round (90 s) | 2x |
| 3 | both out; P1 (with the map) walks into the open in front of the round | P1 taken; the keeper carries the map to its pile; P1 wakes at the pass (40 s) | 2x |
| 4 | P2 (pad) sneaks in on way A to the pile, takes the map (X) | holder = 1 (240 s) | 2x |
| 5 | P2 takes a box, gets under it 5 m from a leg, moves while it looks; it comes, stares, catches the box | box on the pile, P2 not taken (120 s) | 2x |
| 6 | P1 walks back from the pass to the lay-by | P1 at the lay-by (150 s) | 2x |
| 7 | both reach the ramp foot (shortcut: declared `place_player` to B3 for both, the walk-in proven in `tower`) and climb together | the creak, the keeper turns and takes one of them (60 s) | 2x |
Recorded the same way (1x) and sent with the clean one.

---

## 6. What could break elsewhere (for `notes/CHANGE_LEDGER.md`)

| Change | Could break | Covered by |
|---|---|---|
| `to_tower` done radii 100 / 100 | D13 (`PlayTest.t_way_out`, `tools/run_test.sh way_out`, the J1 -> tower drive): its check accepts `hide_van / to_tower / tower`; `coast_road_stop` unchanged | D13 rerun once at the milestone; `t_cw_jump` now |
| Keeper story gate | tests that park near the tower at other steps (PlayTest ~11174 puts the van at tower + (30, 0, 30) for a Bessi test: today a keeper could spawn there; after: none) | that test's group (`beach` / `photo`) |
| `stamp_beach` rule (lighthouse, both on deck) | `t_tower` (rewritten), `t_puzzle_resets` (checks only the story step), any walk / test stamping `beach` (grep `add_stamp` and `stamp_beach`) | grep + those groups |
| `to_beach` also near the lighthouse | E2 Bessi arrival, the photo step's start (PHOTO_DELAY after `photo` begins), `t_beach`, `t_photo`, the E walks | those groups |
| `MapState.holder = -2` | anything reading `holder` (`who_has_it`, PlayerRig map open / take-off, saves) | `t_map`, `t_save`, `cw_map_*` |
| Deck reveal | map tests that count revealed roads (`revealed_fraction`) | `t_map` |
| `Creature` options `sight_head`, `sight_up_deg`, box-catch hook, `"shell"` cap | every creature: defaults must leave them unchanged (village, salt pans watcher, mast, ghat Problem) | `ghat` suite (`method_run.sh ghat`), `decoy`, `saltpans`, `mast` groups once; the v8 stuck rule |
| `Creature.funnels` gets a tower entry | funnels are global: only while the keeper exists; removed on reset / leave | `cw_ramp_chase`, `cw_reset_jump`, `decoy` (uses funnels) |
| `Mood.mist` | fog everywhere if it sticks (must fall to 0 by 500 m) | `t_mood` + a check in `t_cw_mist` that mist = 0 at Bessi |
| `SaveGame.apply` group `coast_watch` | loads at other steps (must do nothing outside `tower` / `stamp_beach`) | `t_save` |
| `DevMenu` tower branch, `WAY_OUT_RESETS` reset growth | other puzzle jumps (`t_puzzle_resets`), `t_teleports` (both read the watchtower) | those groups |
| `PlayerRig.box_partner` | carrying, boxes, prompts | `t_carry`, `t_cw_partner` |
| Nav to the pin by the lighthouse | the nav's road snapping near Bessi (NO SIGNAL inside 420 m of the roses: the lighthouse is 396 m off) | `t_cw_pin` logs the nav target; the E walk at the milestone |
| The new `Plant` names | none (off by default, debug build only) | — |

---

## 7. Budget

| Layer | Builder hours (estimate) | Game minutes per test run |
|---|---|---|
| L0 jump + `t_tower` smoke | 1.0 | 1 |
| L1 place + probes | 3.5 | 2 (probes) |
| L2 round + sight | 3.0 | 4 (two loops at 2x ~3.5 min) |
| L3 mist + beams | 1.5 | 2 |
| L4 boxes + pile | 2.0 | 3 |
| L5 map drop | 1.5 | 3 |
| L6 creak, gulls, shell | 2.0 | 4 (the gulls' 60 s return) |
| L7 box your partner | 0.75 | 1 |
| L8 leaving before the pin | 2.0 | 5 (the 300 m drive at 1x) |
| L9 the pin + walk-off | 2.0 | 3 |
| L10 sound, note, texts | 1.0 | 1 |
| Edges | 1.0 | 3 |
| Proofs (~62 plants, each alone, lane b) | 1.5 (setup) | ~90 game min, in parallel |
| L11 walks + recordings | 2.0 | clean walk ~7 min at 2x; mistakes ~8 min; recordings ~10 + ~12 min at 1x |
| **Total** | **~25 h** | |

This is well above the 4-6 h told to the user (§7 "Cost"): the eleven checked layers, ~62 plants and two walks are
what the agreed test plan asks for. See Q5.

---

## 8. Open questions for the user (my pick each; built as my pick unless told otherwise)

- **Q1. Caught in a box.** A) it carries the box to its pile and leaves you standing there (you get the carry time to
  hide); B) box to the pile AND you're taken. **My pick: A** (the box saves you once; losing it is the cost).
- **Q2. The sea from the pass.** On the drive down from the pass (110 m up) the sea may show faintly through the fog
  before the tower. A) leave it (the issue was the tower's ground); B) hide it too (more dunes / thicker fog up
  there). **My pick: A.**
- **Q3. Loading a save made on the deck.** A) back at the road, climb again; B) keep you on the deck. **My pick: A**
  (the climb is the puzzle).
- **Q4. Seen on the ramp.** A) it follows you up the ramp to take you; B) it waits at the foot until you come down.
  **My pick: A** (a real consequence; the deck stays out of its sight).
- **Q5. Cost.** ~25 builder hours, not 4-6. A) build all of it; B) drop the gulls and box-your-partner (~3 h less).
  **My pick: A.**

---

## Measured (the builder fills this in)

| Number | Value | How |
|---|---|---|
| `coast_layby` (world, local) | world (1310.0, -55.5), local (89.7, 7.9), 90.0 m (beach_road sample 130) | road sampling |
| Van's tower-side door side | the van's LEFT (local -x) | log |
| Fz (local z of the ramp foot), foot_rel | Fz 31.74 (the poi stands 1.5 m past it, at 33.24); foot_rel 0.00 | poi + log |
| Mood at the lay-by 10 s after the jump | 1.000 (the curve doesn't reach it at 90 m) -> the jump sets 0.62 (check `cw_jump_mood`) | log |
| Sea visible today (before L1) | from 19 of 24 ground eye points (40 sea points over the arc: 60 m and 2 km out on 20 bearings); not from the lay-by itself; mostly far NE / E / SE | probe (`no_dunes`) |
| Sea visible after L1 | from 1 of 24 (B3, one far SSE line) + ~20 lines that run straight down Beach Road towards Bessi (0.5-3 m over the road; nothing beside a road hides them); the deck sees all 15 targets | probe, picture `test_cw_place_b3_bessi.png` |
| Hops (measured after placement) | way B: H2-B1 16.0, B1-B3 16.8, B3-foot 15.5 m; way A: B1-A1 16.3, A1-A3 16.1, A3-foot 14.3 m; the way in H1 -> H2 stays >= 37.0 m from the round; nearest solid edge to the round 6.2 m (the chimney) | `cw_spacing` log |
| Loop time | 104.1 s (corners 7.0 s each, within 0.3 m; legs 1.50 m/s) | `t_cw_round` trace, 2 loops |
| Climb time (walk, ramp foot -> deck) | 9.6 s (P1, W held, the test steering) -> the window rule needs 11.6 s | run, real inputs |
| Safe window per loop | 67.25 s with ALL ramp points (every 1 m of slope) unseen, cyclic over a loop, sight_up 24 deg | probe (its real sight every 0.25 s) |
| Deck: lowest look-up angle in its sight | 25.0 deg (so `sight_up_deg` is 24, not the spec's 35: at 35 the back corners showed 118 times a loop) | probe |
| Paper sheet size (side-by-side), m per px at 1x / 6x | 748 px (1600 x 900 window); 5.35 m a px at 1x, 0.89 at 6x; R_PIN 50 m = 9.4 / 56.1 px (job 3) | `cw_pin_readable` log |
| L6 hearing (3D, real ground) | creak heard 30 m, farthest round point 27.2 m; gulls 25 m (spec 30: the front leg was 0.06 m outside), front leg >= 30.3 m, back leg <= 16.3 m; the gulls 5.8 m up (job 3) | `cw_hear_margins` log |
| L8 drive-off | at 35 km/h with it interested the van boils dry ~20 s after the trigger (~180-270 m from the tower); leash 149.7 m (job 3) | `t_cw_leave` |
| Fog values after tuning | | picture checks |
| Lighthouse contrast, mist 0 / mist on | | picture |
| Walk step times (clean run) -> caps 3x | | first clean walk |

---

## REVIEW AMENDMENTS (binding; they override the sections above where they differ)

Applied by the main thread (referee) from GPT Astra 6.2's review `notes/watchtower/review_gpt.md` (2026-12-01):
every finding 1-15 is accepted as written; its **"Apply:"** text is part of this spec, word for word. No disputes.
In short (the review file is the authority on the exact text):
1. Pin: accepted only on printed beach sand within the radius (sea rejected); the walk's pin click is on sand; the
   boundary cases x=1875 accept, 1920 reject, 1854 reject at z=290; a stale rejected-stamp timer never erases a good pin.
2. Arrival / departure: the encounter arms on approach whether or not anyone got out; driving through or crossing
   the beachward departure boundary before the pin = the same pursuit, heat and fuel loss; quiet arrival = no attack;
   each trigger proved alone; normal departure after the pin.
3. Five or six hides (not nine), two ways in, every exposed hop and nearest solid edge measured after placement; the
   last cover clears the keeper's round and the ramp.
4. Every hide proved in a scenario with a facing keeper in range: open seen, crouched hidden, real held peek seen,
   release hidden; zero qualifying samples = INCOMPLETE; keep the old smoke's crouch / peek / story assertions.
5. The safe window = the longest stretch where ALL ramp samples are unseen at EVERY observation (loop wrap included),
   >= measured climb + margin; a real late-start climb from the last cover; the back-look probes at 0 / +-30 degrees
   about the back direction; calibrated plants.
6. Hearing in 3D over each whole leg on the final ground; the gulls' spot / radius with a measured audible and
   inaudible margin; per-event suspicion for creak, gull, shell (the first creak never jumps to searching; a shell
   never lowers suspicion); real throws reach the gulls.
7. The pin needs BOTH jobs: the partner's binocular sighting of the lighthouse from the deck enables the map holder's
   pin, both on the deck, tested both ways round and on both devices; the sheet's real size and sand width recorded;
   placing by the visible shore and road bend, coordinates only for boundary checks.
8. Walk controls: put the box down before peeking; both players give a visible "go"; the wearer removes the partner's
   box with their own button; S1 shown both ways; guarded states don't change ownership.
9. The dropped map: one owner value for the tower pickup (not the desk's); one road reset on a mid-puzzle load (van and
   both players back at the lay-by even if the van was driven far); saves during carry, on deck, after a valid pin, from
   another story step; either player can pick the map up.
10. Acceptance: the jump stays its own scenario; the walk starts by driving in at 1x and ends back at the van after the
    keeper leaves; judged from the players' views; real inputs throughout the fresh recording; the keyboard check with
    the user's window observed in the first run; speeds as §7 Round 2 of the design, 2x only with reviewed helpers;
    save points are candidates until two SAME receipts.
11. Check what reaches the player: real split-screen frames for road, approaches, deck, sign, lighthouse, beams
    (on / off at the same pose, at 1x); recorded sounds heard, one muted to prove the check notices; the keeper's
    height against a player; valid support points for rocks and the boat.
12. Box identities tracked (pile = deliveries minus removals); return deadlines from route length and measured speed;
    the van's leak shown apart from normal fuel use; the ramp chase from both sides with real collisions.
13. The map FALLS at the pile when its carrier is taken (no carry animation for the map; the box keeps its carry); the
    shell's hit on the ground, the partner and the van seen and heard; other thrown things keep their old reaction.
14. A frozen proof table (rule, state, clean outcome, single mutation, failing assertion, evidence); a wrong earlier
    failure or zero exposures leaves the row uncertified; existing checks kept; the scoped short all-systems check;
    game minutes, wall minutes, CPU load, concurrent runs and builder hours recorded apart.
15. Pad zoom uses the existing Y / B bindings; both arrivals on the tower-facing side of the van, at distinct spots.

**Scope: the LEAN version (review "Cost and proof decisions", ~17 builder hours), the referee's pick, told to the
user.** It keeps all agreed moves, consequences, gulls and S1; it drops the extra hides beyond 5-6, a map carry
animation, per-bird gull timers, and the second feature-length mistakes take (short 1x clips of each mistake instead).
Q1-Q4: A as picked (the review agrees). Q5: neither offered option; the lean scope.
