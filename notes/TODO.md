# Finding Naresh: what is open

Only open work, one line each. Done = delete the line (the ledger keeps what was done). Before 2026-12-31:
`notes/archive/TODO_until_2026-12-31.md`.

## Next: List 17 (branch `list17`, copy `join17`; the user's words: notes/polish/08_list_17.md)
1. Mirrors as on a real van: left and right on the doors, the rear one in the middle, all three seen by the driver.
2. Thought bubbles that fit the moment; the "turn back for fuel" one goes.
3. The queue at the nails can stand across the turning into P2's drive for 2 minutes (1 of 3 whole drives).
   Likely why: the drive is no `Turning`, a queue leaves only real turnings free. (Dents there: mended; case 9 of `l16_headon` TURN with L16_SEED=2 still gets stuck, see the ledger.)
   The nails with other cars (`l14_nails_busy`) came in 7 of 9 runs.
4. Pulling away in third with the clutch slipped a lot stalls (`wheel_clutch`; two fixes failed: bare test map next).
5. `l14_crossing`: walking out the second way, the car just misses the walker.
6. Things bounce off the gap between the front seats, and take up to 3 s to lie still.
7. Two far cars overlapped once, 500 m away. A car hit the standing van from behind once (older version).

8. Sort the failing older tests: `python tools/t.py doubtful`, each one: old test or real fault? Likely real: the ground lies over the
   home road in 12 places (`l10_bump`); a thrown thing misses the bin and a tyre cannot be picked out again (`l7_bin`).

## Waiting for the user
- Their play of List 16, then List 17. Then main: their yes, `tools/regression.sh`, their yes for the push.
- Unreal Engine 5: a talk, nothing built before it.
- Ideas on hold until their word: P2 learns the tyre change; the cave; the mountain road in manual; P2's house further up;
  the windmill puzzle changed; the coolant puzzle replaced (design/COOLANT_NEW.md); chests (design/CHESTS.md).
- The real racing wheel: set up and driven by them.

## Known faults, parked
- The truck that cuts in and brakes: does the scene still work on today's road? Its old tests were for the old road.
- The first 3 s of driving off have 30 to 40 ms frames.
- Map picture: the sea shows bands; smoke puffs are coarse close up. More: `notes/POLISH.md`.

## Later
- Everything after P2's house: puzzles in order, texts, flow. One full run of the whole game.
- Sound pass and music, settings (text speed), saving checked, the Windows .exe, final look agreed with the user.
- LAST OF ALL, when the whole game is finished (the user, 2026-12-30): online. Begun: branch `l16-online`.
