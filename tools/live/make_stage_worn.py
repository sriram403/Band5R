"""Adoption B1 (2026-12-03, adopt_spec 4 B1 + REVIEW AMENDMENTS R3): the SHORT worn-box bench for the staged resume.
A test of the staging only, never of the puzzle. python tools/live/make_stage_worn.py -> tools/live/stage_worn.json

The tower's own bench (stage_bench) starts ~150 m up the road, far from the box stack (the review), so this one has a
DECLARED start beside a real box (PlayTest.sw_setup): the van 115 m up Beach Road (inside the keeper's 130 m wake,
so it spawns and walks its round far off in the mist: its path after a staged start is compared too, R9), engine
off, handbrake on, both out; the lay-by stack's top box (TowerBox2) set on the ground 1.4 m out from P2.
Real inputs after step 1:
  2  P2 looks at the box and picks it up (the pad's X)
  3  P2 gets under it (X): P2 WEARS the box
  4  (the worn start: staged from HERE, index 3) P2 lifts the box off (X), sets it down at its feet (RB, aimed at the
     ground), waits for it to land
  5  P1 walks a few metres beside the van (W): a physical input of the keyboard player after the staged start
  6  a short wait (its point is step 5's end state)
The moving-van and open-map fallback starts stay in stage_bench (unchanged).
"""
import json
import os


def wait(s):
    return {"do": "wait", "s": s}


steps = [
    {"name": "1 F1 Puzzles: the coast watchtower; (declared) the van 115 m up the road, both out, a box beside P2", "max": 40,
     "do": [{"do": "menu", "tab": "Puzzles", "row": "The coast watchtower"}, wait(1.0), {"do": "call", "fn": "sw_setup", "args": []},
            wait(1.0)],
     "expect": [{"name": "both on foot by the van, the box upright beside P2, the keeper out on its round",
                 "expr": "p1().seat == null and p2().seat == null and sw_box().global_position.distance_to(p2().global_position) < 2.2 and sw_box().global_transform.basis.y.y > 0.95 and _cw().creature != null",
                 "within": 10}]},
    {"name": "2 P2 picks the box up (X)", "max": 15,
     "do": [{"do": "look", "who": 2, "at": "expr:sw_box_mid()"}, wait(0.4), {"do": "pad_tap", "btn": "X"}, wait(0.6)],
     "expect": [{"name": "P2 holds TowerBox2", "expr": "p2().held == sw_box()", "within": 3}]},
    {"name": "3 P2 gets under the box (X)", "max": 15,
     "do": [{"do": "pad_tap", "btn": "X"}, wait(1.0)],
     "expect": [{"name": "P2 wears TowerBox2", "expr": "p2().in_box and p2().box == sw_box() and p2().held == null", "within": 3}]},
    {"name": "4 P2 lifts the box off (X) and sets it down at its feet (RB)", "max": 20,
     "do": [{"do": "pad_tap", "btn": "X"}, wait(0.5), {"do": "call", "fn": "tw_box_down", "args": ["p2"]}, wait(1.5)],
     "expect": [{"name": "P2 out of the box, hands empty, the box down and still",
                 "expr": "not p2().in_box and p2().held == null and p2().box == null and sw_box().holders.is_empty() and sw_box().linear_velocity.length() < 0.2",
                 "within": 5}]},
    {"name": "5 P1 walks a few metres beside the van", "max": 25,
     "do": [{"do": "walk", "who": 1, "to": "expr:van_side(-3.0, -1.0)", "arrive": 0.4, "max": 15}, wait(0.4)],
     "expect": [{"name": "P1 at the spot beside the van", "expr": "tw_near(1, van_side(-3.0, -1.0), 0.6)", "within": 5}]},
    {"name": "6 a short wait", "max": 10,
     "do": [wait(0.3)],
     "expect": [{"name": "the bench's end", "expr": "true", "within": 2}]},
]

walk_def = {"name": "stage_worn", "tspeed": 1, "setup": [{"do": "eval", "expr": "boot._on_joy_changed(0, true)"}], "steps": steps}
here = os.path.dirname(os.path.abspath(__file__))
with open(os.path.join(here, "stage_worn.json"), "w", encoding="utf-8") as f:
    json.dump(walk_def, f, indent=1)
print("stage_worn.json", len(steps), "steps")
