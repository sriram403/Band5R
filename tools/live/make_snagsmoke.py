"""Adoption C0 (2026-12-03): a ~20 game s smoke of the SNAG hook (scripts/dev/SnagWatch.gd), never a puzzle or carry
test. python tools/live/make_snagsmoke.py -> tools/live/snagsmoke.json

  1  F1 Puzzles: the coast watchtower (the jump puts the players at the arrival point)
  2  DECLARED, a forced snag: P2 is handed the stack's top box by code (PlayerRig.pick_up) from the arrival point,
     metres from it: the game's carry finds the box past its 2.4 m snag distance in the next tick and lets it go; the
     hook must write snag_1_1.json + two pictures in the run folder and end.json "snags" must name it.
(Runs 1-3 walked P2 to the stack by real input: wedged in the lobster pots, then out of step time: a hook smoke needs
no walk, so the walk went.)
"""
import json
import os


def wait(s):
    return {"do": "wait", "s": s}


steps = [
    {"name": "1 F1 Puzzles: the coast watchtower", "max": 30,
     "do": [{"do": "menu", "tab": "Puzzles", "row": "The coast watchtower"}, wait(1.5)],
     "expect": [{"name": "both on foot at the tower", "expr": "p1().seat == null and p2().seat == null and _cw() != null", "within": 10}]},
    # (run 4: handed from metres away, the box snagged in the very tick it was handed, before any snapshot of it held:
    # a real carry holds for many ticks first, so the smoke now does too)
    {"name": "2 (declared) P2 handed the top box at its hold point, held 1 s", "max": 15,
     "do": [{"do": "eval", "expr": "_cw().boxes[2].set('global_position', p2().hold_point(_cw().boxes[2]))"},
            {"do": "eval", "expr": "p2().pick_up(_cw().boxes[2])"}, wait(1.0)],
     "expect": [{"name": "P2 holds the box", "expr": "tw_holds_box(2)", "within": 5}]},
    {"name": "3 (declared) the held box moved 3 m off its hold point: a forced snag", "max": 15,
     "do": [{"do": "eval", "expr": "p2().held.set('global_position', p2().held.global_position + Vector3(3.0, 0.3, 0.0))"},
            wait(1.5)],
     "expect": [{"name": "the box let go", "expr": "p2().held == null", "within": 5}]},
]

walk = {"name": "snagsmoke", "tspeed": 1, "setup": [{"do": "eval", "expr": "boot._on_joy_changed(0, true)"}], "steps": steps}
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "snagsmoke.json")
with open(out, "w", encoding="utf-8") as f:
    json.dump(walk, f, indent=1)
print(out)
