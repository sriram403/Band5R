"""Adoption B3 (2026-12-03): a walk that just waits, for tools/method/stop_lane_check.py check 1 (stop MID-WALK, a
second lane alive meanwhile). python tools/live/make_slcwait.py -> tools/live/slcwait.json
  1  a 60 game s until wait that never comes true (a FAIL, e.g. the stop's abort, ends it at once: v8fix/until_fail)
(v8untilfail can't serve: its check runs it with until_ignores_fail planted, so an abort waited out its 20 s.)
"""
import json
import os

steps = [
    {"name": "1 wait 60 game s, mid-walk, for a stop from outside", "max": 90,
     "do": [{"do": "until", "expr": "false", "max": 60}],
     "expect": [{"name": "the game is up", "expr": "true", "within": 5}]},
]
walk = {"name": "slcwait", "tspeed": 1, "steps": steps}
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "slcwait.json")
with open(out, "w", encoding="utf-8") as f:
    json.dump(walk, f, indent=1)
print(out)
