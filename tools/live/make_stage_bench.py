"""Idea test 2 (2026-12-02, resume_spec.md R1): the SHORT bench walk for the staged resume. A test of the staging only,
never of the puzzle. python tools/live/make_stage_bench.py -> tools/live/stage_bench.json (+ stage_bench_edit.json).

Real inputs after step 1's declared setup (the tower walk's own: the van 150 m up Beach Road, both in, engine on, the
handbrake released on purpose, PlayTest.tw_arrive_setup):
  2  W down till the van rolls faster than 6.5 m/s, W up: the boundary of step 3 is a ROLLING van (S3's refused start)
  3  S down till it stops, S up, the handbrake on: the matched stopping outcome
  4  engine off, both out
  5  P1 walks a few metres beside the van (S1b's edited action: stage_bench_edit.json walks it to another spot)
  6  P1 opens the map (M): the boundary of step 7 has the map OPEN on screen (S5's refused start)
  7  P1 closes it (M)
"""
import copy
import json
import os


def wait(s):
    return {"do": "wait", "s": s}


steps = [
    {"name": "1 F1 Puzzles: the coast watchtower; (declared) the van back up the road, both in, engine on", "max": 30,
     "do": [{"do": "menu", "tab": "Puzzles", "row": "The coast watchtower"}, wait(1.0), {"do": "call", "fn": "tw_arrive_setup", "args": []},
            wait(1.0)],
     "expect": [{"name": "both in, engine on, up the road, at rest", "expr": "p1().seat != null and p2().seat != null and camper().engine_on and tw_van_to_layby() > 50.0 and camper().linear_velocity.length() < 0.3", "within": 10}]},
    {"name": "2 throttle down Beach Road, then off the throttle still rolling", "max": 40,
     "do": [{"do": "down", "key": "W"}, {"do": "until", "expr": "camper().linear_velocity.length() > 6.5", "max": 25},
            {"do": "up", "key": "W"}],
     "expect": [{"name": "rolling faster than 5 m/s, off the throttle", "expr": "camper().linear_velocity.length() > 5.0", "within": 2}]},
    {"name": "3 brake to a stop, handbrake on", "max": 30,
     "do": [{"do": "down", "key": "S"}, {"do": "until", "expr": "camper().linear_velocity.length() < 0.3", "max": 15},
            {"do": "up", "key": "S"}, wait(0.2), {"do": "tap", "key": "SPACE"}, wait(0.5)],
     "expect": [{"name": "stopped, handbrake on", "expr": "camper().linear_velocity.length() < 0.3 and camper().parking_brake", "within": 5}]},
    {"name": "4 engine off, both out", "max": 20,
     "do": [{"do": "tap", "key": "X"}, wait(0.6), {"do": "tap", "key": "E"}, wait(0.5), {"do": "pad_tap", "btn": "X"}, wait(1.2)],
     "expect": [{"name": "both on foot, engine off", "expr": "p1().seat == null and p2().seat == null and not camper().engine_on", "within": 10}]},
    {"name": "5 P1 walks a few metres beside the van", "max": 25,
     "do": [{"do": "walk", "who": 1, "to": "expr:van_side(-3.0, -1.0)", "arrive": 0.4, "max": 15}, wait(0.4)],
     "expect": [{"name": "P1 at the spot", "expr": "tw_near(1, van_side(-3.0, -1.0), 0.6)", "within": 5}]},
    {"name": "6 P1 opens the map (M)", "max": 15,
     "do": [{"do": "tap", "key": "M"}, wait(0.8)],
     "expect": [{"name": "P1's map open, on screen", "expr": "p1().map_open and p1().paper_map.visible", "within": 3}]},
    {"name": "7 P1 closes the map (M)", "max": 15,
     "do": [{"do": "tap", "key": "M"}, wait(0.6)],
     "expect": [{"name": "P1's map closed", "expr": "not p1().map_open and not p1().paper_map.visible", "within": 3}]},
]

walk_def = {"name": "stage_bench", "tspeed": 1, "setup": [{"do": "eval", "expr": "boot._on_joy_changed(0, true)"}], "steps": steps}
here = os.path.dirname(os.path.abspath(__file__))
with open(os.path.join(here, "stage_bench.json"), "w", encoding="utf-8") as f:
    json.dump(walk_def, f, indent=1)
# S1b: the same walk with step 5's ACTION edited (a spot 4 m further along the van), its expect to match; nothing else
ed = copy.deepcopy(walk_def)
ed["steps"][4]["do"][0]["to"] = "expr:van_side(-3.0, -5.0)"
ed["steps"][4]["expect"][0]["expr"] = "tw_near(1, van_side(-3.0, -5.0), 0.6)"
with open(os.path.join(here, "stage_bench_edit.json"), "w", encoding="utf-8") as f:
    json.dump(ed, f, indent=1)
print("stage_bench.json, stage_bench_edit.json", len(steps), "steps")
