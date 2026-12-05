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
    # (adoption leftover, 2026-12-03: P1 stood INTO the held box, then the box moved 3 m off: the snag is recorded at the
    #  let-go from the last HELD snapshot, which must name P1: the old query used the item's own mask and left players
    #  out; plant snag_query_old. Run 1 moved the box 3 m in one tick into P1: the held snapshot never saw P1. Run 2: the
    #  box's own mask includes players (layer 2), so the plant hid nothing there: a still body on the creature layer 32,
    #  which that mask leaves out, now stands in the box too)
    {"name": "3 (declared) P1 stood into the held box, then the box moved 3 m off: a forced snag against P1", "max": 15,
     "do": [{"do": "call", "fn": "snag_p1_into_box"}, {"do": "call", "fn": "snag_probe32_into_box"}, wait(0.2),
            {"do": "call", "fn": "snag_box_off", "args": ["expr:Vector3(3.0, 0.3, 0.0)"]},
            wait(1.5)],
     "expect": [{"name": "the box let go", "expr": "p2().held == null", "within": 5},
                {"name": "the snag's record names P1 among the touching bodies", "expr": "snag_last().find('Player1') >= 0", "within": 5},
                {"name": "the snag's record names the creature-layer body (the box's own mask leaves layer 32 out)",
                 "expr": "snag_last().find('CreatureLayerProbe') >= 0", "within": 5}]},
    # (adoption leftover: the surface verdict on C0's real tower snag, archived: Terrain under the box is SUPPORT, the
    #  loose shell TowerShell7 is the block -> "piece"; the old rule said "mixed"; plant snag_verdict_old)
    {"name": "4 the surface verdict replayed on C0's archived tower snag", "max": 10,
     "do": [wait(0.2)],
     "expect": [{"name": "C0's snag: the shell blocks, the ground under it is support", "expr": "snag_replay('snag_c0_tower_9_1.json') == 'piece'", "within": 3}]},
]

walk = {"name": "snagsmoke", "tspeed": 1, "setup": [{"do": "eval", "expr": "boot._on_joy_changed(0, true)"}], "steps": steps}
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "snagsmoke.json")
with open(out, "w", encoding="utf-8") as f:
    json.dump(walk, f, indent=1)
print(out)
