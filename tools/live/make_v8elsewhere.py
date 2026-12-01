"""v8 fix round (GPT results audit #4): a stuck creature far from the players is REPORTED, not a FAIL.
python tools/live/make_v8elsewhere.py -> tools/live/v8elsewhere.json
The ghat jump (the players ~1 km from the fishing village), then 35 game s of waiting. With the plant shed_patrol (the
village creature's old leg through the net shed) the creature sticks on the fish crates: walk.log must show an
"ELSEWHERE in the world" line naming it, with its picture, and the walk must still end DONE. 1x."""
import json
import os

steps = [
    {"name": "1 F1 Puzzles: the ghat (far from the fishing village)", "max": 25,
     # plant far_box: the far village creature boxed in where it stands (a certain stuck to report); nothing unplanted
     "do": [{"do": "menu", "tab": "Puzzles", "row": "The ghat pace notes"}, {"do": "wait", "s": 2.0},
            {"do": "call", "fn": "v8_box_far", "args": ["VillageCreature2"]}],
     "expect": [{"name": "at the ghat", "expr": "p1().seat != null and gh().phase == ''", "within": 4}]},
    # 70 s (was 35): the old leg's crate stall depends on how it meets the crate corner; one 35 s run slid round in 5 s
    {"name": "2 the world goes on for 70 s", "max": 95,
     "do": [{"do": "wait", "s": 70.0}],
     # GPT fix check #4: DONE alone can't catch a missing report: the walk's last expect requires it
     "expect": [{"name": "the elsewhere report came", "expr": "v8_elsewhere_n > 0", "within": 2}]},
]
# tspeed 2: both ghat walks that met the stall ran these first steps at 2x; two 1x tries slid round the crates
walk_def = {"name": "v8elsewhere", "tspeed": 2, "setup": [{"do": "eval", "expr": "boot._on_joy_changed(0, true)"}], "steps": steps}
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "v8elsewhere.json")
with open(out, "w", encoding="utf-8") as f:
    json.dump(walk_def, f, indent=1)
print(out, len(steps), "steps")
