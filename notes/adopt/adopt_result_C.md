# Adoption part C: RESULT

## C1 (walk routed, fresh producer)

Builder: Claude Opus 5.5 (high), PERSONAL account, a fresh child (task `main/notes/adopt/build_C1.md`). Start ~16:40,
end ~17:23 (PC clock, 2026-12-04). Branch adopt, commits `bf5b6bd` (the routed legs + the carry profile), `1615b1e`
(step 9's carry goes behind P1 first), + the notes commit with this page. No push or merge.

**In one line:** the walk now passes step 9 on routed legs (4 / 4 exact ARRIVED, no contact) and fails at **step 10**
on its first routed carry leg: the box, held at ground level by the crouched P2, sweeps **two loose shells** lying on
P2's new B1 stand (TowerShell7, TowerShell6). Call: **test** (my B1 stand sits on the shells) + **a game question**
(a crouched carrier's box rides on the ground every tick).

Running tally (sampler `appdata/adopt_c1/cpu.tsv`, every ~2.5 s; one game at a time, adopt lane a only):

| when | run | lane | game s | CPU mean / max | total game min |
|---|---|---|---|---|---|
| 17:08:52-17:10:29 | prove_cw carry_profile_off (nav_clear clean + planted) | a | 96 | ~40 / 80 % | 1.6 |
| 17:11:31-17:14:50 | producer 1 `tower_20261204_171131_21128` (FAILED step 9) | a | ~200 | ~40 / 80 % | ~5.0 |
| 17:16:08-17:21:30 | producer 2 `tower_20261204_171608_12344` (FAILED step 10) | a | ~320 | ~40 / 80 % | **10.4** |

**Game minutes: 10.4** (cap 22). Builder time ~50 min.

### The carry profile (F2's finding, fixed first)
- `PlayTest.nav_walk_to(..., prof)`: "player" (the body, 0.45 m, as before) or "carry". `nav_carry_radius` measures it
  once from the game's own `hold_point`: **1.58 m = 0.45 + reach 1.13** (hold point 1.00 m ahead, 0.42 m right; head
  0.00 ahead of the body; box half depth 0.47; body 0.34). Baked on the tower patch's own map (`nav_profile_patch`).
  Live walk steps opt in with `"profile": "carry"`; NavBench's cw_nav_carry uses it.
- Plant `carry_profile_off` (a carry leg on the body profile), prove_cw row `carry_profile_off` (nav_clear):
  **PROVED.** Planted `nav_clear__carry_profile_off__1796384381.log`: ARRIVED WITH HELD CONTACT (the box hits P1 x15
  ticks and the Barrel x25 ticks, F2's spot). Clean `nav_clear__clean__1796384333.log`: cw_nav_carry ARRIVED, 0
  contacts, 0 held contacts; every nav_clear check PASS, no engine errors.

### Legs changed (old -> new, one line each)
| Step | Who | Old | New |
|---|---|---|---|
| 9 | P2 (box) | hand to `tw_round_end('H2','B1')`, hand to `tw_hide('B1', 0.9, 1.8)` | routed carry to `tw_hide('H2', -0.9, 3.5)` (3.5 m behind P1), routed carry to `tw_round_end('H2','B1')`, routed carry to `tw_hide('B1', -0.9, 1.8)` |
| 9 | P1 | hand to `tw_hide('B1', -0.9)` | routed to `tw_hide('B1', 0.9)` (sides swapped at B1) |
| 9 | expect | P1 at B1 -0.9, P2 at B1 +0.9 / 1.8 | P1 at B1 +0.9, P2 at B1 -0.9 / 1.8 |
| 10 | P2 (box) | hand to `tw_round_end('B1','B3')`, hand to `tw_hide('B3', 0.6, 1.8)` | one routed carry leg to `tw_hide('B3', 0.6, 1.8)` |
| 11 | P1 | hand to `tw_round_end('B1','B3')`, hand to `tw_hide('B3', -0.9, 1.8)` | routed to `tw_hide('B3', 0.0, 3.5)` (behind P2), routed to `tw_hide('B3', -0.9, 1.8)` |
| 12 | P1 | hand to `tw_shell_stand()`, hand to `tw_throw_stand()` | both routed (the shell stand follows A1's shell spot by itself) |
| kept | | steps 4-8 (outside the 52 m patch: lay-by, H1, the box stack, the van), 13-14 (ramp / deck), 17-18 (deck, van) | unchanged (R21) |

**P1's wait stand on P2's carrying line (the task's question):** yes, twice.
- **Step 10 (C0's snag):** P1 waited on B1's B3 side, on P2's line round the wall's end. Moved: P1 and P2 swap sides
  at B1 (P2 with the box on the B3 side, P1 on the H2 side). Producer 2 confirms it: P2's step-10 leg had **no partner
  contact**.
- **Step 9 (found by producer 1):** P1 waits at the wall stub's B1-side end at H2, on P2's straight line to the
  stub's end point. Producer 1: `ARRIVED WITH HELD CONTACT`, held partner Player1 x56 ticks (48-103). Picture
  `adopt/FindingNaresh/_shots/test_navwalk_contact_live_walk_to_[1346.2,_25.7,_-85.3].png` (looked at: crouched P2's box
  pressed against crouched P1's shoulder at the stub's end). The old hand leg took the same line but had no contact
  check. Fix (my one allowed fix of my own C1 edit): P2 goes by a point 3.5 m behind P1 first. P1's spot is not moved.

### The producer runs
- **Producer 1** `tower_20261204_171131_21128` (`STAGE_SHOTS=9,10,11 AUTOQ=0 tools/play_walk.sh tower --fresh`,
  commit `bf5b6bd`): steps 1-8 PASS, **FAILED step 9** on its first routed carry leg (the partner, above). Test.
- **Producer 2** `tower_20261204_171608_12344` (same command, commit `1615b1e`): **fresh**, not resumed. Why: the task
  asks for a fresh producer, so C2's point 9 is proof-grade; the fix sat in step 9 itself.
  - Steps 1-8 PASS; step times (start, game s): 1 0, 2 6, 3 23, 4 24, 5 33, 6 56, 7 67, 8 91, 9 107, 10 212; FAILED at
    300 s.
  - **Step 9 PASS** ("both at B1, never seen"), 105 s, most of it the wait for the keeper's far side. Its 4 routed legs:
    behind P1 ARRIVED 1.60 s; stub's end ARRIVED 2.30 s; B1 stand ARRIVED 6.53 s (all carry r 1.58, 0 contacts,
    0 held contacts, hold gap <= 0.34 m, every tick observed); P1 to B1 ARRIVED 6.70 s (player r 0.45, 0 contacts).
  - **Step 10 FAIL.** Line: `NAV WALK live walk to [1366.2, 27.8, -106.0]: ARRIVED WITH HELD CONTACT in 8.98 s ...
    held / worn [held loose TowerShell7 x25 ticks 1-25; held loose TowerShell6 x1 ticks 45-45]; ... hold gap max 1.23 m
    ... support { "held Terrain": 539, ... }; ticks observed 539 / elapsed 539`. The leg reached the B3 stand (0.57 m
    from the goal); the step failed on the contacts, so P2 never got under the box.
  - Pictures (looked at):
    - `adopt/FindingNaresh/_shots/test_navwalk_contact_live_walk_to_[1366.2,_27.8,_-106.0].png`: P2 crouched behind
      B1, the box held low with its bottom on the grass. Two shells lie at its front corner and just in front. P1 is
      ~3 m off on the other side, not touching.
    - `adopt/FindingNaresh/_shots/test_walk_fail.png` (also `fail_9.png` in the run folder): P2's view is filled by the
      box at the B3 stand; P1's view shows B1's wall. Nothing else odd.
  - **Game or test:** both, with evidence.
    - **Test:** my new P2 stand at B1 (`tw_hide('B1', -0.9, 1.8)`, ~(1357.1, -91.6)) sits on the shells
      (contacts at (1357.11, -91.29) and (1357.09, -92.16)). In C0, TowerShell7 was at P1's old corner there.
    - **Game question for the referee (picture above):** the crouched carrier's box touches the ground on every tick of
      the leg (`held Terrain` 539 / 539). So it sweeps anything lying on the ground, which also fits C0 take 1's
      "ground only" snag. Should a crouched player's held box ride clear of the ground? Not fixed (a game change).
- **Stealth line:** step 12 not reached: **UNRESOLVED**. Step 9's routed legs passed "never seen" with the keeper
  awake on its round (the CLEAN tracker: suspicion < 0.3, no creak, nobody taken).

### Staged points left for C2
- **Point 9** (step 10's start, P2 holding the box at B1's B3 side, P1 on the H2 side) from fresh producer 2:
  `appdata/playtest/FindingNaresh/live/points/tower_20261204_171608_12344/9.json` (+ `point_9_views.png`,
  `point_9_side.png`), identity head `1615b1e`.
- Points 10 and 11: not reached.
- Retry command (F5): `STAGE=1 AUTOQ=0 FROM_POINT=tower_20261204_171608_12344/9 tools/play_walk.sh tower --from "<step
  10's exact name>"`. **A walk edit to step 10 changes the walk identity:** check that the selector still picks point 9
  (a REPAIR) before timing it.
- **Leads for C2's first step-10 retry** (not tried):
  - (a) P2 stands up for the carry legs. B1 hides a standing player (the wall's own comment). A standing carrier's box
    should ride higher; check the `held Terrain` count.
  - (b) Move P2's B1 stand off the shells. The shells are loose, so the box may push them anyway.
  - (c) The game question above, for the referee.

### Not tested
- Step 11 onward, so the routed legs of steps 11-12 (behind P2, the B3 stand, the shell stand, the throw stand) never
  ran.
- The look commands still turn by code (`look` without `"by": "input"`). No carry leg turns by a look command, but F2
  advised input looks for C.
- The carry radius at other pitches or items: it is measured on the first carry leg only, for the box.

### Changes from the task and why
- Step 9 keeps a hand-picked first point on P2's carry (behind P1, then the stub's end). It dodges the PARTNER (not in
  the map), not a piece.
- P1 / P2 swap sides at B1. Step 12's stands are unchanged.

### Parked (not hunted)
- Producer 2's step 10 hold gap reached 1.23 m (9 ticks far and not closing; the obstruction rule needs 15). It came
  while sweeping the shells; it may go away with the contacts.

### Notes and ledger
- Mistake log: `notes/ROUGH_NOTES.md` "2026-12-04 (adoption C1), a routed carry still meets the PARTNER".
- Ledger: `notes/CHANGE_LEDGER.md` "2026-12-04 Adoption C1".
- Tool fixes for main: none.

## Neon Job 1 (steps 13-18 staged, make it work first)

Builder: Gemini 4 Neon (high), a fresh builder child (task `main/notes/neon_trial/job1_steps13_18.md`). Start 22:24,
end ~22:48 (PC clock, 2026-12-04; ~24 wall min). Branch `adopt` only, commits `9b1c51f` (C2 edits committed cleanly)
and the Job 1 commit below. No game code changed; test / walk fixes only. No push, merge, or fresh recording (Job 2).

**In one line:** steps 13-18 all PASS staged (`WALK END: DONE`, `RESULT: ok`, 0 game edits, 5.85 total game min across
6 short staged runs), completing the full 18-step staged chain (`171608` 1-6 -> `175325` 7-12 -> `223901` 13-17 ->
`224451` 18).

### Already-passed prefix (steps 7-12, stealth resolved)
- Cancelled C2 run `tower_20261204_175325_21136` (resumed staged from `171608/6` with `StageV2.gd`
  `Input.flush_buffered_events()` and P2's B1 stand moved 1.5 m back to `tw_hide('B1', -0.9, 3.3)` — committed in
  `9b1c51f`) passed steps **7, 8, 9, 10, 11, and 12** cleanly (0 contacts, 0 held contacts, stealth **RESOLVED**: unseen
  through step 12 with `sus_max 0.00`, gulls flushed cleanly). Left eligible point `tower_20261204_175325_21136/12`.

### Steps 13-18 staged results
| Step | Result | Passing run | Measured s | Changed (test / game) | Retries |
|---|---|---|---|---|---|
| 13 P1 to ramp foot and up to deck | PASS | `tower_20261204_223901_9732` | 13 s | Test (`make_tower.py`): P1 stands up (`up CTRL`) at step 13 start (was crouched, taking 25 s and pushing step 14 into K4->K1) | 0 (passed in Run 1 too, sped up for step 14) |
| 14 P2 follows up ramp once P1 is off | PASS | `tower_20261204_223901_9732` | 14 s | Test (`make_tower.py`): P2 stands up (`pad_up B`), climbs centerline to `tw_deck(0.0, 2.2)` before `tw_deck(1.2, 0.8)` (avoids right handrail), `wait(0.3)` settle for eligible point 14 | 2 (Run 1 seen by keeper; Run 2 handrail) |
| 15 (1x) P2 sights lighthouse; P1 miss pin | PASS | `tower_20261204_223901_9732` | 8 s | Test (`PlayTest.gd`): `tw_pencil_to` waits on `process_frame` (0.0 m off) | 0 |
| 16 (1x) P1 pins sand by lighthouse | PASS | `tower_20261204_223901_9732` | 2 s | Test (`PlayTest.gd`): `tw_pencil_to` waits on `process_frame` x2 + cap 120 + final settle (was `physics_frames(2)`, piling mouse deltas and overshooting ~50 m into the sea) | 1 (Run 3 overshot to `(1864, 251)` miss) |
| 17 P1 closes map; watch keeper leave | PASS | `tower_20261204_223901_9732` | 46 s | None | 0 |
| 18 Both down ramp and back in van | PASS | `tower_20261204_224451_21172` | 63 s | Test (`make_tower.py`): route off deck via `tw_deck(0.0, 0.0)` -> `tw_deck(0.0, 2.2)` -> `tw_ramp_foot()` (clears bench), then `B3 -> B1 -> H2 -> van_side(-2.6, -5.4)` -> door (clears Tile30 trees and H1 lobster pots) | 2 (Run 4 Tile30 tree; Run 5 H1 lobster pots) |

### Full 18-step measured times (for Job 2 fresh take planning)
- Steps 1-6 (`tower_20261204_171608_12344`): 1: 6 s, 2: 17 s, 3: 1 s, 4: 9 s, 5: 23 s, 6: 11 s (**67 s**).
- Steps 7-12 (`tower_20261204_175325_21136`): 7: 24 s, 8: 16 s, 9: 105 s, 10: 165 s, 11: 30 s, 12: 22 s (**362 s**).
- Steps 13-18 (`223901` 13-17 + `224451` 18): 13: 13 s, 14: 14 s, 15: 8 s, 16: 2 s, 17: 46 s, 18: 63 s (**146 s**).
- **Expected fresh walk duration:** ~575 s (~9.6 game min; ~10-10.5 wall min with startup + recording).

### Pictures looked at
- `appdata/playtest/FindingNaresh/live/points/tower_20261204_222610_20660/stuck_13_creature_TowerCreature.png` + `FindingNaresh/_shots/test_walk_fail.png`: keeper in `TAKE` state caught on the green wooden sign post (`@StaticBody3D@2997`) beside the ramp foot while chasing spotted standing P2; P2 mid-ramp, P1 crouched on deck facing roof corner.
- `appdata/playtest/FindingNaresh/live/points/tower_20261204_223256_17632/stuck_13_P2.png` + `test_walk_fail.png`: P2 standing halfway up the ramp pressed squarely into the right handrail (`tw_deck(1.2, 0.8)` pulled off centerline).
- `appdata/playtest/FindingNaresh/live/points/tower_20261204_223442_3660/fail_15.png`: P1's map zoomed 6.0x showing Rose Valley contours (zoomed before moving cursor to Bessi); P2 looking over deck rail with white lighthouse visible ahead.
- `appdata/playtest/FindingNaresh/live/points/tower_20261204_223901_9732/stuck_17_P1.png` + `test_walk_fail.png`: P1 stopped nose-first against a dark tree trunk (`Tile30` at `(1334.4, -80.0)`), with open grass and B1 wall visible to the left.
- `appdata/playtest/FindingNaresh/live/points/tower_20261204_224228_6040/stuck_17_P1.png` + `test_walk_fail.png`: P1 wedged behind the H1 lobster pots at `(1311.5, -60.8)` trying to cut straight from `tw_h1_out(1, 1.0)` through the pots to the van's front on the road shoulder; clear lane visible from H2 directly onto the road shoulder beside the van.

### Parked (non-blocking, polish later)
- `TowerCreature` chasing a spotted player toward the ramp foot got stuck on the green wooden sign post (`@StaticBody3D@2997` at `[1380.8, 28.1, -114.2]`, Run 1) — clean walk stays unseen, parked for polish.
- Step 15 zooms the paper map to 6.0x around `(0.5, 0.5)` before moving the pencil to Bessi, so the pin lands accurately off the zoomed viewport (`fail_15.png`) — cosmetic polish if the user wants the zoomed view centered on Bessi in the video.
- Godot exit leaks (`12 ObjectDB instances were leaked at exit`, `5 resources still in use at exit`) and `Realtime Skies` radiance size / `NavPatch` GPU mesh parsing warnings — pre-existing, non-blocking, parked.
- P1's camera stays pitched up (`+52 deg`, facing the green roof underside) after climbing the ramp until step 15/17 moves look (`test_walk_fail.png` Runs 1-2) — cosmetic polish.

### Running tally (Job 1, adopt lane a, watched every 10 s; CPU sampled via `Win32_Processor.LoadPercentage` on each check)
| when | run | lane | game s | CPU samples (%) | total game min |
|---|---|---|---|---|---|
| 22:26:10-22:26:51 | Run 1 `tower_20261204_222610_20660` (from `175325/12`; 13 PASS, 14 FAIL seen) | a | 34 | 20, 46 (mean 33 / max 46) | 0.57 |
| 22:32:56-22:33:28 | Run 2 `tower_20261204_223256_17632` (from `175325/12`; 13 PASS, 14 FAIL rail) | a | 27 | 40, 24 (mean 32 / max 40) | 1.02 |
| 22:34:42-22:35:51 | Run 3 `tower_20261204_223442_3660` (from `175325/12`; 13-15 PASS, 16 FAIL miss) | a | 63 | 36, 48 (mean 42 / max 48) | 2.07 |
| 22:39:01-22:41:05 | Run 4 `tower_20261204_223901_9732` (from `175325/12`; 13-17 PASS, 18 FAIL tree) | a | 119 | 55, 57, 40, 51 (mean 51 / max 57) | 4.05 |
| 22:42:28-22:43:19 | Run 5 `tower_20261204_224228_6040` (from `223901/17`; 18 FAIL lobster pots) | a | 44 | 53, 49 (mean 51 / max 53) | 4.78 |
| 22:44:51-22:46:01 | Run 6 `tower_20261204_224451_21172` (from `223901/17`; **18 PASS, DONE**) | a | 64 | 37, 48, 25 (mean 37 / max 48) | **5.85** |

**Game minutes: 5.85** (cap 20). **Wall minutes: ~24** (cap 50).

### Eligible staged points left (verified with `--gate-check`)
- `tower_20261204_175325_21136/12` (step 13 start — 0 steps back)
- `tower_20261204_223901_9732/14` (step 15 start — both on deck, settled)
- `tower_20261204_223901_9732/17` (step 18 start — keeper gone, both on deck)

### Not tested
- Fresh end-to-end run from step 1 (`tools/record_walk.sh tower --fresh`) — deferred to Job 2 as instructed.
- Other puzzles / scenes (tower only).

## Neon Job 2 (retire 2 patrol checks + fresh 25 fps recorded take — stopped at step 12 per 1-retry cap)

Builder: Gemini 4 Neon (high), a fresh builder child (task `main/notes/neon_trial/job2_fresh_record.md`). Start 22:51,
end ~23:13 (PC clock, 2026-12-04; ~22 wall min). Branch `adopt` only, commits `64468c5` (retire 2 unreachable patrol
rows in `prove_cw.py`), `ad2936d` (`tw_arrive_setup` 25 fps fix in `PlayTest.gd`), + the notes commit below. No game
code changed; no push or merge.

**In one line:** retired the 2 unreachable `cw_navround` rows (`64468c5`), caught and fixed a 25 fps setup race in
`tw_arrive_setup` (`ad2936d`), and got **steps 1-11 PASSING fresh end-to-end at 25 fps Movie Maker** (0 contacts, 0
held contacts, stealth unseen, 408 game s), then **FAILED on step 12** (`tw_throw_stand` nav leg: `ARRIVED WITH HELD
CONTACT` — held shell clipped Terrain while P1 stayed pitched straight down after pickup, plus P1 grazed the B3
`Barrel`). Stopped per the task's 1-fresh-retry cap and reported with pictures and logs.

### Step 1: Retired 2 unreachable patrol checks (user OK = Option A, 2026-12-04 22:25 IST)
- `tools/method/prove_cw.py` (commit `64468c5`): removed `"nav_round_wide"` and `"keeper_no_lastbit"` (`cw_navround`
  rows) with a comment noting user approval. Kept `"keeper_no_lastbit@lastbit"` (`cw_lastbit`); `Plant.gd` and
  `Creature.gd` untouched. `py_compile` clean.

### Step 2: Fresh 25 fps recorded takes (2 runs: 1 aborted + 1 retry)

#### Run 1 (aborted at step 4, 25 fps setup race found & fixed)
- Run: `tower_20261204_225305_9672` (`AUTOQ=0 tools/record_walk.sh tower --fresh`, watched every 15 s).
- What happened: watched log caught `[test] tw tracker: ["seen: suspicion 1.00 at 48.2 s (leg)"]` and `[taken] P2` at
  step 4; stopped lane `a` immediately (`tools/method/stop_lane.sh a --own`, ~48 game s / ~2 wall min spent).
- Root cause (`PlayTest.gd`, `tw_arrive_setup()`): it called `_cw_both_out()` (leaving P1 and P2 on foot at the lay-by,
  90 m < 130 m `WAKE`), teleported only the van to 150 m, then called `cw.reset(true)` + `await physics_frames(3)`
  **before** `_cw_both_in()`. At 25 fps Movie Maker, `CoastWatch._check_t` expired during those 3 frames while the
  players were still standing at the lay-by, spawning the keeper early so `tap(KEY_X)` immediately triggered `van_mode`
  and drew the keeper down to the lay-by!
- Fix (test-only, commit `ad2936d`): call `await _cw_both_in()` **before** `cw.reset(true)` in `tw_arrive_setup()` so
  both players and the van are at 150 m (> 130 m `WAKE`) when the puzzle resets. Verified in Retry 1: keeper spawned
  naturally in step 2 with zero `van_mode`.

#### Retry 1 (`tower_20261204_225725_15648`: steps 1-11 PASS, step 12 FAIL)
- Command: `AUTOQ=0 tools/record_walk.sh tower --fresh`, watched every 15 s (0 alerts through step 11).
- Measured step times (fresh at 25 fps Movie Maker, game s; start -> next start):
  - Step 1: 4 s (0->4) | Step 2: 17 s (4->21) | Step 3: 1 s (21->22) | Step 4: 9 s (22->31) | Step 5: 23 s (31->54)
  - Step 6: 11 s (54->65) | Step 7: 24 s (65->89) | Step 8: 16 s (89->105) | Step 9: 105 s (105->210)
  - Step 10: 165 s (210->375) | Step 11: 33 s (375->408) | Step 12: FAILED at 428 s.
- All routed nav legs in steps 9-11 + step 12's shell pickup (`tw_shell_stand`) passed with **0 contacts, 0 held
  contacts, 0 unexplained turns**, stealth unseen (`sus_max 0.00`).
- **Step 12 FAIL** (`11.gamelog.txt`): on `nav(1, "expr:tw_throw_stand()", 0.5, 15)` (`[1376.3, 27.7, -105.3]`):
  - `ARRIVED WITH HELD CONTACT in 9.85 s, end 0.39 m from the goal, path 7 points, last_bit 0.00`
  - **Contact 1 (held Terrain x4 ticks, ticks 23-26):** `held contact with Terrain (shape 0) at (1368.09, 27.75, -104.81),
    normal (0.00, -1.00, -0.03)`. Look at `test_walk_fail.png`: after `look(1, "expr:tw_shell_at()", 0.3)` + `tap E`,
    step 12 never pitches P1's camera back up from the ground, so P1 walks crouched staring straight into the grass and
    drags the held shell (`TowerShell4`) through the ground.
  - **Contact 2 (player Barrel x8 ticks, ticks 71-78):** `player contact with Barrel (shape 0) at (1368.77, 28.46, -104.38)`
    (x3) and `(1368.77, 28.46, -104.35)` (x5). Look at `test_navwalk_contact_live_walk_to_[1376.3,_27.7,_-105.3].png`:
    `tw_shell_stand()` sits in the tight pocket between the B3 chimney block and the brown `Barrel`; at 25 fps turning
    rate, `nav_walk_to` chose the 7-point route squeezing right past the Barrel (in `175325` at 60 fps it took the
    16-point route around the open left side of the chimney).
- **Game or test:** **test / walk** (pure `make_tower.py` fix, 0 game code needed):
  1. After `tap E` in step 12, pitch P1 back up (`look(1, "expr:tw_throw_stand()", 0.3)`) so P1 isn't staring at the
     grass while holding the shell.
  2. Route out of the shell pocket via the open left side of B3 (`nav(1, "expr:tw_hide('B3', -1.8, 1.8)", 0.6, 15)` or
     `tw_hide('B3', -0.9, 1.8)`) before `nav(1, "expr:tw_throw_stand()", 0.5, 15)` so P1 doesn't squeeze past the Barrel.
- **Partial artifacts saved:** `appdata/videos/tower.parts/part1.mp4` (435.76 s, steps 1-11 PASS), point
  `appdata/playtest/FindingNaresh/live/points/tower_20261204_225725_15648/11.json` (+ `game.log`, `11.gamelog.txt`,
  `fail_11.png`).

### Pictures looked at
- `FindingNaresh/_shots/test_navwalk_contact_live_walk_to_[1376.3,_27.7,_-105.3].png`: crouched P1 (yellow) wedged in the
  tight pocket between the red B3 chimney block and the brown Barrel, white shell (`TowerShell4`) touching the grass
  right beside P1's feet; P2 (blue) well clear in the foreground.
- `FindingNaresh/_shots/test_walk_fail.png` (also `tower_20261204_225725_15648/fail_11.png`): P1's left half is staring
  straight down into grass holding `Shell [E] Drop [LMB] Throw`; P2's right half shows B3 chimney, gulls perched on the
  ramp rail, and clear grass.

### Running tally (Job 2, adopt lane a, watched every 15 s; CPU via `Win32_Processor.LoadPercentage`)
| when | run | lane | game s | CPU samples (%) | total game min |
|---|---|---|---|---|---|
| 22:53:05-22:54:50 | Fresh 1 `tower_20261204_225305_9672` (aborted step 4: `tw_arrive_setup` race) | a | 48 | 38, 27, 15 (mean 27 / max 38) | 0.80 |
| 22:57:25-23:08:19 | Retry 1 `tower_20261204_225725_15648` (steps 1-11 PASS, step 12 FAIL) | a | 428 | 21, 31, 18, 30, 37, 17, 7, 14, 20, 32, 34, 20, 25, 30, 31, 28, 35 (mean 25 / max 37; ffmpeg 100) | **7.93** |

**Game minutes: 7.93** (cap 25). **Wall minutes: ~22** (cap 50).

### Not done (deferred to next job per 1-retry cap)
- Fresh end-to-end `tower.mp4` + `tower_puzzle_only.mp4` + full grids/stills + MM:SS table + 3x step maxes in `make_tower.py`.
