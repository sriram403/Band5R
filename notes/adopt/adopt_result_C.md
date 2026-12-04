# Adoption part C: RESULT

## C1 (walk routed, fresh producer)

Builder: Claude Opus 5.5 (high), PERSONAL account, a fresh child (task `main/notes/adopt/build_C1.md`). Start ~16:40,
end ~17:30 (PC clock, 2026-12-04). Branch adopt, commits `bf5b6bd` (the routed legs + the carry profile), `1615b1e`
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
