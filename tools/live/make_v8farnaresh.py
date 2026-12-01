"""v8 fix check (GPT #4): the "elsewhere in the world" exemption is for creatures only: a commanded Naresh stuck far
from the players still FAILS the step. python tools/live/make_v8farnaresh.py -> tools/live/v8farnaresh.json
The village jump; P1 sends Naresh 15 m (GO); with the plant naresh_wall a pen goes up round his goal; both players are
then moved 200 m away (declared setup), so Naresh is > 150 m from them when he sticks at the pen. Planted: FAIL kind
stuck, mover Naresh (not an ELSEWHERE line). Clean: he arrives, DONE. 1x."""
import json
import os


def call(fn, *args):
    return {"do": "call", "fn": fn, "args": list(args)}


steps = [
    {"name": "1 F1 Story: nearly out of fuel (the village, on foot by the van)", "max": 25,
     "do": [{"do": "menu", "tab": "Story", "row": "Nearly out of fuel"}, {"do": "wait", "s": 2.0}, call("v8_rest_others")],
     "expect": [{"name": "at the village, on foot", "expr": "boot.story.current()['id'] == 'village' and p1().seat == null", "within": 4}]},
    {"name": "2 P1 sends Naresh 15 m; the players then go 200 m away", "max": 60,
     "do": [call("v8_pick", "naresh", 15.0),
            {"do": "job", "who": 1, "at": "expr:v8_target('naresh')", "job": "go"},
            call("v8_plant", "naresh_wall", "expr:boot.naresh.global_position", "expr:boot.naresh.go_point"),
            call("place_player", "p2", "expr:v8_far_spot(203.0)", 0.0),
            call("place_player", "p1", "expr:v8_far_spot(200.0)", 0.0)],
     "expect": [{"name": "the players are far from Naresh", "expr": "p1().global_position.distance_to(boot.naresh.global_position) > 160.0", "within": 3},
                # within 2 m of his own goal: the pen's walls stand 2.2 m from it (the first planted run passed a 3 m test)
                {"name": "Naresh went his 15 m", "expr": "Vector2(boot.naresh.global_position.x - boot.naresh.go_point.x, boot.naresh.global_position.z - boot.naresh.go_point.z).length() < 2.0", "within": 30}]},
]
walk_def = {"name": "v8farnaresh", "tspeed": 1, "setup": [{"do": "eval", "expr": "boot._on_joy_changed(0, true)"}], "steps": steps}
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "v8farnaresh.json")
with open(out, "w", encoding="utf-8") as f:
    json.dump(walk_def, f, indent=1)
print(out, len(steps), "steps")
