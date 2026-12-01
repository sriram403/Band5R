# Audit of spec_gpt.md by Claude (Opus 5.5), 2026-12-01

Read in `dev` (v8 = cfc2ce1). Skills: testing-and-verification, first-principles-solving. Paths: `FindingNaresh/scripts/...`.

## 1. Claims checked against the code
- RIGHT, and spec_claude misses them (keep): (a) the helpers stop on their own first: `_walk_to_raw` breaks after 1.5 s
  under 0.3 m (PlayTest:8155), `_pad_walk_to_raw` after 2.0 s (:11358), and LiveControl "walk" then sidesteps 3x (:324-331).
  A 2 s watcher rule loses that race for P1 and ties for P2. (b) `stop_after` sets `_stopped`, which SKIPS the open-watch
  wait (LiveControl:929-934), so a 1x replay stopped after step i can "pass" with that step's `within` watches never
  judged: a permanent false 1x mark. (c) Camper is `VehicleBody3D` (Camper.gd:2); Ghat's director hands the creature its
  speed (Ghat:295-315); `walkgate.classify_walk` / `repair_check` / `QUALIFIABLE_KINDS` exist (:717, :969, :782).
- WRONG / unsafe: (d) §2 "read contacts in Camper `_integrate_forces`": Camper has none; adding one plus contact monitoring
  is new van GAME code for a report. (e) §7 "scale only the horizontal velocity, jump and gravity unchanged": a 2x player
  then jumps 2x as FAR at the same height (PlayerRig:497-530), so gap jumps change. `PlayerRig.slow()` already scales
  speed, accel, gravity x f² and jump x f so the arc keeps its exact shape (:494-531, :1541): use that path.
  (f) §6 timings keyed by "game/tool identity" and §8 "bind ... timings in identity/receipts": every code change voids
  every measurement, and every new measurement voids the qualified points (`gate_identity` hashes the steps, live.py:98).
  (g) §6 `el_ms` = max(wall, game) (PlayTest:279): a timing taken under CPU load is wall-inflated; store game ms.

## 2. Keep / change / cut, per section
1. KEEP (Naresh's final aim after the funnel, van along-road metres, goal released before braking).
2. CHANGE: "Players / Naresh / creature: `get_slide_collision` after `move_and_slide`, floor hits (normal.y > 0.6) skipped.
   Van: wheel `get_contact_body()` every report; the body shape query + 3 forward rays of `van_stuck_report` only at FAIL
   time (moved into MoverWatch without its P2 teleport). No `_integrate_forces`, no contact monitor." Naming as spec_claude §2.
3. KEEP, shortened to spec_claude §3 (Naresh `plan` full / part-way / none; 4-ray "line clear / blocked by X"; never judged).
4. CHANGE the progress rule to ONE formula: "progress = the mover's own displacement projected on the direction to its
   current goal (as of the previous tick), SIGNED, summed over a sliding 2.0 game-s window; stuck when < 0.3 m, outside
   arrive + 0.5 m, not in the first 0.5 s after a goal is set. Van: `ad.progress` up >= 2 samples in 2 s." Signed sum: pacing
   nets ~0, a moving leader can't reset it. CUT the 0.10 m increments and the second high-water mark.
   CHANGE the helper race to: "Players under a helper: the helper's own stall break + the 3 sidesteps stay as today; when the
   command finally fails, MoverWatch writes the FAIL (kind `stuck`, blocker, picture) instead of a bare `do` FAIL. The 2 s
   rule judges players only when no helper owns them." Add `stuck` to `walkgate.QUALIFIABLE_KINDS`. Allow names: KEEP
   (`p1_still` ... matches today's `van_still` / `naresh_still`). ADD: the old 5 s van / 6 s Naresh rules stay (removal needs OK).
5. CHANGE: no physics hold. Latch positions + contact in the FAIL tick; render the side picture first thing in `_end_walk`
   (a stuck mover isn't moving). Rest KEEP (side-on, both sides tried, path in FAIL line + end.json, judge looks first).
6. CHANGE: "`tools/live/<walk>.times.json` (tracked), key = step name + sha1(step json) + dial, value = game s from the
   first fresh DONE run; never overwritten. Limit = 3 x game s + 2 s, checked on game ms, passed as top-level `limits`,
   OUTSIDE `steps` and identity. Unmeasured: today's `max` / 300 s, logged." CUT profile/identity keys, first-writer locking.
7. CHANGE: field `dial` (not `speed`: clashes with `SPEED=fast` and the director's "speed" key); absent = 1, so existing
   walks don't change; `make_ghat.py` sets 2 and marks drives / encounters / cooling 1. Players via the `slow()` path (e);
   `gait_speed() = planar / dial` for steps, Hearing, Sfx, head bob, wet. Creatures: WANDER with no director only.
   Every dial use inside `if dial != 1.0:` so dial 1 runs the original lines (lint-checkable). KEEP: van 1x, no clock touched.
8. CHANGE to spec_claude's `dial_replay.py` (after autoq, `dial_override` in the message, never a receipt, no walkgate REPAIR
   change) PLUS GPT's rule (b): "the replay runs on until every watch armed in step i is judged; only then PASS -> mark
   1x". Marks in `tools/live/<walk>.dial.json`, merged by live.py and every `make_<walk>.py` (can only lower to 1).
9. KEEP (12-18 m, out of both views, ground + clearance checks, flag per walk, never the ghat). CHANGE "preserve AI state"
   to "reset to WANDER, suspicion 0": a teleported creature mid-SEARCH/TAKE carries a stale target.
10. CHANGE to the table in §4 below. 11. CHANGE the estimate (§5). 12. KEEP all three picks (A, A, A).

## 3. Missing
- Held items: `Carryable` drops a held item past `SNAG_DISTANCE` 2.4 m and caps it at `max_v` 3.2-10 m/s (Carryable:13,
  :128-144): a 2x carry drops heavy items. Scale `max_v` and `response` by the players' dial while held.
- Ladders (`_climb`) and seated players: say "1x this round".
- Benefit not measured: spec_claude §0 puts the ghat saving at ~5 % (most time is drives, encounters, cooling at 1x);
  the real win is the stuck rule + measured limits. Say so to the user.
- No `make_ghat.py` 1x list named ("audit at encounter boundaries"): take spec_claude's steps 3, 6, 9, 12, 15, 19; the
  builder confirms against the generated step names.
- Identity: this build voids ghat point 14 (new producer); autoq re-qualifies on the next failure. Say it.

## 4. Its planted-control table
- Can't fail as written: v8/progress "stops in 2.0-2.2 s" for P1 (helper + 3 sidesteps take ~9 s); v8/van `force_dial`
  plants a code path that doesn't exist (van is 1x) and asks bit-equal physics traces; v8/leg and v8/replay have "or" /
  three plants in one row: one row = one plant.
- Redundant: v8/contact, v8/picture (fold into the progress row: FAIL names `rock_planted`, "line blocked by", picture
  exists, this run's dir, decodes); v8/dial p2 (same PlayerRig code as p1); director (cut with WANDER-only); timer_dial
  (the lint covers direct use).
- Minimal set (live unless marked): progress p1 (`rock_in_path`, + allow `p2_still` must not exempt P1), progress p2,
  naresh (`naresh_wall`), creature (`creature_wall`, called creature), van (`van_log`); dial p1 / naresh / creature
  (`ignore_dial_*`: 15 m flat takes ~half the ticks); `walk_heard_as_sprint`; `dial_snag` (fails at 2x, replay says fake,
  writes dial.json); `fuel_dial` (lint FAIL + 5 s idle fuel = 5 x FUEL_IDLE_PER_S); `call_in_view`; OFFLINE (0 min):
  `limit_tiny` / `learn_failed`, `drop_override` (regenerate keeps the mark), `pin_on_refusal`, `call_bypasses_purpose`,
  dial-lint guard. Restore: `wrong_boundary_dial` on the re-qualified point 14.

## 5. Cost
GPT's 15-19 min is not believable: "3-5 min" covers ~25 plant variants, and it has no boot time. Mine: clean probe ~1.2 +
11 live plants ~1 each (stop at the FAIL) + replay ~0.5 + fresh ghat at dial 2 ~6.3 (measures times, video) + 2 resumes
~2.4 each + `wrong_boundary_dial` ~2.4 = **~27 game min, ~15-17 wall min in two lanes**, plus ~20 s boot per run.
