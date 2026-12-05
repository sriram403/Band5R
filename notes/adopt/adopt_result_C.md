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

## Neon Job 3 (step 12 fix verified staged 11-18; fresh take caught & fixed step 9 `tw_box_up` snag)

Builder: Gemini 4 Neon (high), a fresh builder child (task `main/notes/neon_trial/job3_step12_and_record.md`). Start
23:12:15, end ~23:39 (PC clock, 2026-12-04; ~27 wall min). Branch `adopt` only, commits `ed9002a` (step 12 fix in
`make_tower.py` + `tower.json`), `2552af8` (`tw_box_up` smooth turn in `PlayTest.gd`), + the notes commit below. No
game code changed; no push or merge.

**In one line:** fixed step 12 and proved **steps 11-18 PASS end-to-end staged** (`tower_20261204_231839_8568`,
`WALK END: DONE`, 0 contacts, 0 held contacts, gulls flushed 0.2 m off, both pins 0.0 m off); then started the ONE
fresh 25 fps recorded take (`tower_20261204_232258_5284`), where watched monitoring caught a rare pre-existing test
bug at the end of step 9 (`tw_box_up` snapping yaw 180 deg in 1 tick via `_pad_walk_to_raw`, snagging the cardboard
box at 2.4 m from `hold_point` on Terrain). Stopped lane `a` immediately, fixed `tw_box_up` (`2552af8`), proved step 9
PASSES cleanly staged (`tower_20261204_233320_20592`), and stopped per the 1-fresh-take / 80%-cap rule rather than
burning a second 10-min recording over budget.

### Step 1-2: Step 12 fix & staged verification (steps 11-18 `WALK END: DONE`)
- **Staged Run 1** (`tower_20261204_231433_14416`, from `tower_20261204_225725_15648/10`, 35 game s):
  - Pitching level with `look(1, "expr:tw_throw_stand() + Vector3(0, 1.0, 0)", 0.3)` eliminated `held Terrain` (0 ticks),
    but looking at `tw_throw_stand()` pointed P1 straight `+X` into the red Chimney face right in front of P1 before
    turning out (`held contact Chimney x37 ticks 13-49`; verified in `test_navwalk_contact_live_walk_to_[1367.4,_27.8,_-107.7].png`).
- **Fix (`ed9002a`, `make_tower.py` + `tower.json`):** look level toward the open left exit instead:
  `look(1, "expr:tw_hide('B3', -0.9, 1.8) + Vector3(0, 1.0, 0)", 0.3)`, then step out to `tw_hide('B3', -0.9, 1.8)`
  before `until("tw_at_k3()", 120)` -> `nav(1, "expr:tw_throw_stand()", 0.5, 15)`.
- **Staged Run 2** (`tower_20261204_231705_8524`, 30 game s): hit a 1-tick inverted `Terrain` normal
  `(-0.00, -1.00, -0.05)` at exact grid seam `x=1360.00` during step 11 (`test_navwalk_contact_live_walk_to_[1365.6,_27.8,_-107.5].png`
  shows P1 walking across completely open flat grass). Parked in `notes/POLISH.md`.
- **Staged Run 3** (`tower_20261204_231839_8568`, from `225725/10`, **197 game s, `WALK END: DONE`, `RESULT: ok`**):
  - Step 11: 30 s PASS | Step 12: 21 s PASS (all 3 nav legs: `tw_shell_stand` 1.47 s, `tw_hide('B3', -0.9, 1.8)` 0.70 s,
    `tw_throw_stand` 4.57 s 14-point open-left route; **0 contacts, 0 held contacts, 0 Terrain support**, gulls flushed
    0.2 m off, unseen)
  - Step 13: 12 s PASS | Step 14: 15 s PASS | Step 15: 8 s PASS (pin 0.0 m off) | Step 16: 2 s PASS (pin 0.0 m off)
  - Step 17: 45 s PASS (keeper gone at 60 m) | Step 18: 63 s PASS (`both back in the van`, `to_beach`).

### Step 3: Fresh 25 fps recorded take (`tower_20261204_232258_5284`) -> step 9 `tw_box_up` snag caught & fixed
- Command: `AUTOQ=0 tools/record_walk.sh tower --fresh`, watched every 15 s.
- **Steps 1-8 PASSED cleanly** (4, 17, 1, 9, 23, 11, 23, 17 s; keeper spawned naturally at K3, 0 `van_mode`, 0 alerts).
- **Step 9:** all 4 routed nav legs (3 carry legs for P2 + 1 player leg for P1) PASSED with **0 contacts, 0 held
  contacts, hold gap max <= 0.38 m**. At the very end of step 9 (`p2_box_up()`), watched log caught:
  `[carry] cardboard box snagged 2.4 m from the hold point (1352.7, 26.71, -90.89) at (1350.42, 26.92, -91.67) (holder at (1351.70, 26.51, -91.21)); touching [&"Terrain"]`.
  Confirmed P2 walked back empty-handed and stalled on `tw_holds_box(2)`; stopped lane `a` immediately (~215 game s
  spent instead of burning the 195 s expect timeout).
- **Root cause (`PlayTest.gd`, `tw_box_up()` + `_pad_walk_to_raw()`):** `tw_box_up` waited only 3 physics frames
  (50 ms) after pressing `X` to grab the box, then immediately called `_tw_walk(pl, _tw_box_hide, ...)`, which calls
  `_pad_walk_to_raw` -> `q.yaw = atan2(-d.x, -d.z)` — **teleporting P2's yaw 180 degrees in 1 physics tick**. The hold
  point jumped from `-1.1 m` in front of P2 to `+1.05 m` behind P2 (`2.4 m > SNAG_DISTANCE`), so `Carryable` dropped
  the box as snagged (confirmed visually in `appdata/videos/tower_grids/step9_snag_strip.jpg`, frames 3-5).
- **Fix (`2552af8`, test-only in `PlayTest.gd` `tw_box_up()`):** after picking up the box (`pl.held != null`), wait
  `0.35 s` for the box to lift into `hold_point`, then turn smoothly toward `_tw_box_hide` using real right-stick input
  (`look_turn_step(pl, want_yaw, 0.0)` + `look_input_release(pl)`) before calling `_tw_walk`.
- **Staged verify (`tower_20261204_233320_20592`, from `tower_20261204_232258_5284/6`, 147 game s):**
  - Steps 7, 8, and 9 ALL PASSED cleanly (`PASS both at B1, never seen (0.0 s)`, 0 snags, 0 contacts, 0 held contacts).
  - Stopped lane `a` cleanly at step 10 start (0 s into step 10) to save game minutes.

### Pictures looked at
- `FindingNaresh/_shots/test_navwalk_contact_live_walk_to_[1367.4,_27.8,_-107.7].png`: crouched P1 facing straight `+X`
  into the red B3 Chimney wall holding the white shell against it (`tw_throw_stand()` look aimed through the Chimney).
- `FindingNaresh/_shots/test_navwalk_contact_live_walk_to_[1365.6,_27.8,_-107.5].png`: crouched P1 walking across
  completely flat open grass at `x=1360.00` (confirms 1-tick inverted `Terrain` normal `-1.00` seam flake).
- `appdata/videos/tower_grids/step9_snag_strip.jpg`: frames 3-5 show P2 grabbing the box behind B1, then instantly
  snapping 180 deg back toward B1 with the box dropped behind P2, then sitting frozen empty-handed.

### Running tally (Job 3, adopt lane a, watched every 15 s; CPU via `Win32_Processor.LoadPercentage`)
| when | run | lane | game s | CPU samples (%) | total game min |
|---|---|---|---|---|---|
| 23:14:33-23:15:34 | Staged 1 `tower_20261204_231433_14416` (from `225725/10`; 11 PASS, 12 FAIL Chimney look) | a | 35 | 23, 21 (mean 22 / max 23) | 0.58 |
| 23:17:05-23:18:01 | Staged 2 `tower_20261204_231705_8524` (from `225725/10`; 11 FAIL 1-tick terrain seam) | a | 30 | 43 (mean 43 / max 43) | 1.08 |
| 23:18:39-23:22:22 | Staged 3 `tower_20261204_231839_8568` (from `225725/10`; **11-18 PASS, DONE**) | a | 197 | 25, 49, 51, 43, 52, 49 (mean 45 / max 52) | 4.37 |
| 23:22:58-23:28:48 | Fresh 1 `tower_20261204_232258_5284` (25 fps rec; 1-8 PASS, stopped step 9 `tw_box_up` snag) | a | ~215 | 37, 34, 28, 21, 22, 56, 45, 30 (mean 34 / max 56) | 7.95 |
| 23:33:20-23:36:33 | Staged 4 `tower_20261204_233320_20592` (from `232258/6`; **7-9 PASS**, stopped at step 10) | a | 147 | 34, 46, 65, 57 (mean 51 / max 65) | **10.40** |

**Game minutes: 10.40** (cap 22; 80% = 17.6 — a second 9.6-min fresh take would hit 20.0 game min / ~43 wall min, past 80%). **Wall minutes: ~27** (cap 45).

### Not done (ready for fresh Job 4 child)
- ONE fresh end-to-end 25 fps recorded take (`AUTOQ=0 tools/record_walk.sh tower --fresh`) from clean `HEAD` (`2552af8` + notes commit), plus `tower_puzzle_only.mp4` trim, full frame grids & 4 key stills inspection, MM:SS step table, and 3x step maxes in `make_tower.py`. All 18 steps are now verified across `232258` (1-8), `233320` (7-9), `225725` (1-11), and `231839` (11-18).

## Neon Job 4 (fresh end-to-end recorded take: DONE)

Builder: Gemini 4 Neon (high), a fresh builder child (task `main/notes/neon_trial/job4_fresh_record.md`, 2026-12-04
23:40-23:58 IST; hit quota right after finishing the recording and generating all grids/stills; referee completed the
clean 7.5 s menu trim, visual inspection, 3x step `max` update, and notes wrap-up on 2026-12-05 11:20 IST).
Branch `adopt` only (`HEAD` `3deddb9` for the recording; zero game code edited across the entire Neon trial).

**In one line:** **ALL 18 STEPS PASSED IN ONE SINGLE FRESH RECORDED TAKE (`tower_20261204_234038_6040`, `DONE tower in
573 s`, zero joins, zero contacts, zero alerts, stealth unseen throughout)** -> `appdata/videos/tower.mp4` (580.54 s)
and menu-trimmed `appdata/videos/tower_puzzle_only.mp4` (573.04 s, 9:33, 1600x900 25 fps + 48 kHz AAC audio).

### Fresh recorded run (`tower_20261204_234038_6040`)
- Command: `AUTOQ=0 tools/record_walk.sh tower --fresh` (head `3deddb9`, game hash `9ff58138afbe3a6c`, profile `rec25`).
- Recording wall time: `00:13:48` (70% of real-time speed); referee game meter: **13.8 min** (`meter_neon_1.log`, total
  trial meter: **48.8 proc/wall min** across Jobs 1-4).
- Runtime errors in `game.log`: **none** (0 `FAIL`, 0 `snagged`, 0 `ARRIVED WITH`, 0 script errors; only pre-existing
  `6 resources still in use at exit`, already parked in `POLISH.md`).
- Joins: `[]` (single unbroken fresh take from step 1 to step 18).

### Measured fresh times, 3x `max` updates, and video timestamps (`tower_puzzle_only.mp4`, trimmed `-ss 7.5` from `tower.mp4`)
| Step | What | Measured game s | New `max` / `within` | `tower.mp4` start | `tower_puzzle_only.mp4` start |
|---|---|---|---|---|---|
| 1 | Menu jump + van setup (trimmed) | 4 s | 15 / 10 | 0:02 (frame 46) | *(trimmed)* |
| 2 | Drive down Beach Road, stop at lay-by, engine off | 17 s | 55 / 50 | 0:09 (frame 215) | **0:01** |
| 3 | Both out on tower side | 1 s | 15 / 10 | 0:25 (frame 631) | **0:18** |
| 4 | P1 reads Naresh's note on fence post | 9 s | 30 / 25 | 0:27 (frame 676) | **0:20** |
| 5 | Crouch behind lobster pots, P2 watches keeper through binoculars | 23 s | 70 / 65 | 0:35 (frame 886) | **0:28** |
| 6 | Slow pan across keeper and its eye beams in the mist | 11 s | 35 / 30 | 0:59 (frame 1476) | **0:52** |
| 7 | Stand and walk to broken wall stub (H2) | 23 s | 70 / 65 | 1:09 (frame 1737) | **1:02** |
| 8 | P2 fetches cardboard box from stack, returns to H2 | 17 s | 55 / 50 | 1:33 (frame 2330) | **1:26** |
| 9 | Leapfrog 1 to fallen hut wall (B1): P1 peeks, P2 with box, P1 follows | 105 s | 315 / 310 | 1:50 (frame 2744) | **1:42** |
| 10 | P2 carries box to chimney (B3), hides under box as keeper walks past | 165 s | 495 / 490 | 3:35 (frame 5363) | **3:27** |
| 11 | P2 lifts box off and sets down; P1 joins at chimney | 32 s | 100 / 95 | 6:20 (frame 9496) | **6:12** |
| 12 | P1 picks up shell, steps clear, throws it to flush gulls unseen | 21 s | 65 / 60 | 6:52 (frame 10304) | **6:45** |
| 13 | P1 stands and climbs ramp to tower deck | 13 s | 40 / 35 | 7:13 (frame 10813) | **7:05** |
| 14 | P2 stands and follows up ramp centerline to deck | 14 s | 45 / 40 | 7:25 (frame 11131) | **7:18** |
| 15 | P2 sights white lighthouse; P1 opens map, zooms, miss-pins 120 m off | 8 s | 25 / 20 | 7:40 (frame 11495) | **7:32** |
| 16 | P1 pins Bessi beach beside lighthouse (sticks: `tower_done`) | 2 s | 15 / 10 | 7:48 (frame 11691) | **7:40** |
| 17 | P1 closes map; both watch from rail as keeper walks off into mist | 46 s | 140 / 135 | 7:50 (frame 11740) | **7:42** |
| 18 | Both walk down ramp and back into the van (`to_beach`) | 62 s | 190 / 185 | 8:35 (frame 12882) | **8:28** (ends **9:33**) |

### Video & frame-grid inspection (looked at by the referee)
- `appdata/videos/tower_grids/start_strip.jpg` & `_pick_start.jpg`: F1 dev menu clears at ~5 s, `tw_arrive_setup` seats both players in the van by ~7 s.
- `appdata/videos/tower_grids/start_clean.jpg`: frame 0 of `tower_puzzle_only.mp4` opens cleanly inside the moving van (2 km/h) on Beach Road approaching the tower, zero dev menu or teleport flash.
- `appdata/videos/tower_grids/grid_1.jpg` (0:00-5:00) & `grid_2.jpg` (5:00-9:40): every 10-second slice checked end to end — smooth drive, readable note, clear binoculars & beams in mist, clean box carry behind H2/B1/B3, unbroken climb up the ramp, lighthouse sighting, map pinning, first sight of the sea, keeper leaving into mist, clean walk back to van.
- `appdata/videos/tower_grids/_pick_box2.jpg`: through the box eye-slit, the keeper and its sweeping beams pass right in front of P2's box without noticing.
- `appdata/videos/tower_grids/key_gulls.jpg`: P1 aims up at the 3 gulls perched on the ramp rail and flushes them while P2 waits safely behind B3.
- `appdata/videos/tower_grids/_pick_pin2.jpg`: P2's binoculars frame the white lighthouse on Bessi rocks with clear caption; P1's paper map opens crisply.
- `appdata/videos/tower_grids/key_leave.jpg` & `end_clean.jpg`: both watch the keeper walk away from the deck rail overlooking the sea, then finish seated in the van ready for Bessi beach.
- Cosmetic items visible in the video (already parked in `notes/POLISH.md`, non-blocking): (1) P1 looks up at the green deck roof underside for a few seconds between finishing the climb and opening the map; (2) step 15 zooms the map on the map center before sliding the pencil to the coast, so the final pin lands off-screen in the zoomed frame.

### Neon Trial totals (complete)
- **Active working time (wall):** ~1 h 36 min across 2026-12-04 22:20-23:58 IST + ~8 min wrap-up on 2026-12-05 11:19-11:27 IST (~1 h 44 min total active; quota pause overnight excluded).
- **Total game minutes (referee meter `extras/referee/meter_neon_1.log`):** **48.8 proc / wall min** (Job 1: 7.8, Job 2: 12.4, Job 3: 14.8, Job 4: 13.8).
- **Children used:** 4 fresh Gemini 4 Neon (high) children (Jobs 1-4).
- **Game-code edits:** **0** (all fixes were test/walk/resume code on branch `adopt`).
- **Claude asks:** 0. **GPT reviews:** 0 (skipped since 0 game code changed, saving review overhead per user rule).
