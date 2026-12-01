"""v8 probe walk (notes/v8/spec_merged.md section 8): python tools/live/make_v8probe.py -> tools/live/v8probe.json
(and v8probe_scope.json: the same walk, P1's step allowing p2_still, for the row v8/p1_scope).

From the F1 Story jump "Nearly out of fuel" (the village: both players on foot by the van, Naresh with them):
P1 walks 15 m, P2 pad-walks 15 m, Naresh is sent (GO) 15 m, a creature is called 12-18 m off and wanders 10 m on a set
goal, then P1 drives the van ~35 m along the road. Each mover's line is picked at runtime (PlayTest.v8_pick: the
first of 24 directions that is clear and level); each planted obstacle is placed by PlayTest.v8_plant / creature_call
and does nothing without its plant (tools/method/prove_v8.py starts the game with PLANT=<name>).
Declared setup (not proven): every creature but the one the call takes put to rest (the probe judges only its own
movers), the lines picked, the van set on the road facing along it, the creature call itself.
Everything at 1x (tspeed 1): the probe judges the stuck rule, not the test speed."""
import json
import os


def wait(s):
    return {"do": "wait", "s": s}


def call(fn, *args):
    return {"do": "call", "fn": fn, "args": list(args)}


steps = [
    {"name": "1 F1 Story: nearly out of fuel (the village, on foot by the van)", "max": 25,
     "do": [{"do": "menu", "tab": "Story", "row": "Nearly out of fuel"}, wait(2.0), call("v8_rest_others")],
     "expect": [{"name": "at the village, on foot", "expr": "boot.story.current()['id'] == 'village' and p1().seat == null and p2().seat == null", "within": 4}]},
    {"name": "2 P1 walks 15 m", "max": 60,
     "do": [call("v8_pick", "P1", 15.0),
            call("v8_plant", "rock_in_path", "expr:p1().global_position", "expr:v8_target('P1')"),
            {"do": "walk", "who": 1, "to": "expr:v8_target('P1')", "arrive": 0.8, "max": 20}],
     "expect": [{"name": "P1 walked 15 m", "expr": "Vector2(p1().global_position.x - v8_target('P1').x, p1().global_position.z - v8_target('P1').z).length() < 1.5", "within": 3}]},
    {"name": "3 P2 pad-walks 15 m", "max": 60,
     "do": [call("v8_pick", "P2", 15.0),
            call("v8_plant", "rock_in_path_p2", "expr:p2().global_position", "expr:v8_target('P2')"),
            {"do": "walk", "who": 2, "to": "expr:v8_target('P2')", "arrive": 0.8, "max": 20}],
     "expect": [{"name": "P2 walked 15 m", "expr": "Vector2(p2().global_position.x - v8_target('P2').x, p2().global_position.z - v8_target('P2').z).length() < 1.5", "within": 3}]},
    {"name": "4 P1 sends Naresh 15 m (GO)", "max": 60,
     # the pen goes up round his GO goal right AFTER he is sent: built first, P1's aim landed on its wall and his
     # goal became the wall face (planted run 1, 2026-12-01)
     "do": [call("v8_pick", "naresh", 15.0),
            {"do": "job", "who": 1, "at": "expr:v8_target('naresh')", "job": "go"},
            call("v8_plant", "naresh_wall", "expr:boot.naresh.global_position", "expr:boot.naresh.go_point")],
     "expect": [{"name": "Naresh went 15 m", "expr": "Vector2(boot.naresh.global_position.x - v8_target('naresh').x, boot.naresh.global_position.z - v8_target('naresh').z).length() < 3.0", "within": 40}]},
    {"name": "5 a creature called 12-18 m off, out of both views; it wanders 10 m on", "max": 40,
     "do": [{"do": "look", "who": 2, "at": "expr:v8_behind_p1(15.0)"}, wait(0.3),
            {"do": "creature_call", "dist": 15}],
     "expect": [{"name": "the call: on the ground, 12-18 m, out of both views", "expr": "call_ok()", "within": 2}]},
    {"name": "6 the called creature wanders 10 m on its set goal", "max": 40,
     "do": [call("creature_wander_to", 10.0), wait(10.0)],
     "expect": [{"name": "the creature wandered on", "expr": "called_moved() > 4.0", "within": 3}]},
    {"name": "7 the creature put to rest; the van set on the road; P1 drives it ~35 m", "max": 90,
     "do": [call("creature_rest"), call("v8_van_on_road", 35.0),
            call("v8_plant", "van_log", "expr:camper().global_position", "expr:v8_target('van_log')"),
            call("walk_in_driver", "p1"), call("engine_on"), call("v8_drive")],
     "expect": [{"name": "the van drove on", "expr": "camper().global_position.distance_to(v8_target('van')) < 12.0", "within": 5}]},
]

HERE = os.path.dirname(os.path.abspath(__file__))
for name, allow in (("v8probe", None), ("v8probe_scope", "p2_still")):
    st = json.loads(json.dumps(steps))
    if allow:
        st[1]["allow"] = [allow]          # v8/p1_scope: an allow for P2 must not exempt P1
    walk_def = {"name": name, "tspeed": 1, "creature_call": True,
                "setup": [{"do": "eval", "expr": "boot._on_joy_changed(0, true)"}], "steps": st}
    out = os.path.join(HERE, "%s.json" % name)
    with open(out, "w", encoding="utf-8") as f:
        json.dump(walk_def, f, indent=1)
    print(out, len(st), "steps")
