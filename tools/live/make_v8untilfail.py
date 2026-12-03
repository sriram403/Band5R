"""2026-12-03 (idea test 2's stale plant found it): a FAIL raised while a walk's `until` wait runs must end the walk at
once. Before the fix the wait ran on to its max with the inputs cut (~80 s in the stale-plant run).
python tools/live/make_v8untilfail.py -> tools/live/v8untilfail.json
Step 1 arms a watch that can never pass (1 game s allowed). Step 2 waits `until false` for up to 20 game s, so the
watch FAILS ~1 s into that wait. Clean: FAILED on that watch, end.json fail_to_end_g_ms <= 2000. Planted
`until_ignores_fail` (the old loop): the same FAIL, then ~19 game s more (>= 15000). Judge:
python tools/method/prove_v8.py untilfail <planted run> <clean run>. No jump: the world as the game starts. 1x."""
import json
import os

steps = [
    {"name": "1 a watch that never passes (1 game s allowed)", "max": 20,
     "do": [{"do": "wait", "s": 0.1}],
     "expect": [{"name": "never true", "expr": "false", "within": 1, "watch": True}]},
    {"name": "2 a 20 s until wait the watch fails during", "max": 40,
     "do": [{"do": "until", "expr": "false", "max": 20}],
     "expect": [{"name": "after the wait", "expr": "true", "within": 2}]},
]
walk_def = {"name": "v8untilfail", "tspeed": 1, "setup": [], "steps": steps}
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "v8untilfail.json")
with open(out, "w", encoding="utf-8") as f:
    json.dump(walk_def, f, indent=1)
print(out, len(steps), "steps")
