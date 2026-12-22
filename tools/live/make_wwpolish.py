"""The water works' final polish (2026-12-22) as a short recorded walk: only what
changed. The valves, tanks and jug are set by code between the moments; the
walking, the hints, the pump, the tap and the radiator are real input.
python tools/live/make_wwpolish.py -> tools/live/wwpolish.json"""
import json
import os

ST = "station()"
CAP = "boot.camper.find_child('RadiatorCap', true, false).global_position"
JUG = "boot.world.find_child('HouseCoolantJug', true, false)"


def at(x, y, z):
    return "expr:ww_at(%s, %s, %s)" % (x, y, z)


def ev(e):
    return {"do": "eval", "expr": e}


def wait(s):
    return {"do": "wait", "s": s}


def hint(s=3.0):
    return {"do": "hold", "key": "H", "s": s}


walk = {"name": "wwpolish", "setup": [ev("boot._on_joy_changed(0, true)")], "steps": [
    {"name": "1 the goal and the hint at the locked door; the tank names", "max": 60,
     "do": [{"do": "menu", "tab": "Puzzles", "row": "The water works"}, wait(1.0),
            {"do": "walk", "who": 2, "to": at(2.5, 0.2, -1.6), "arrive": 0.5, "max": 20},
            {"do": "look", "who": 2, "at": at(7.7, 4.0, 3.0)},
            {"do": "walk", "who": 1, "to": at(1.0, 0.2, 2.1), "arrive": 0.6, "max": 20},
            {"do": "look", "who": 1, "at": at(-0.62, 1.3, 2.1)}, hint()],
     "expect": [{"name": "the goal: get into the pump house", "expr": "boot.story.objective_text() == 'Get into the pump house'", "within": 1}]},
    {"name": "2 the door open (by code): the hint for the valves, then for the pump", "max": 90,
     "do": [ev(ST + ".unlock(null)"), wait(1.2),
            {"do": "walk", "who": 1, "to": at(-1.6, 0.2, 2.1), "arrive": 0.5, "max": 15},
            {"do": "walk", "who": 1, "to": at(-3.5, 0.2, 3.7), "arrive": 0.4, "max": 15},
            {"do": "look", "who": 1, "at": at(-3.5, 1.2, 5.2)}, hint(),
            {"do": "look", "who": 2, "at": at(2.5, 1.05, -3.0)},
            {"do": "call", "fn": "ww_pump_strokes", "args": [2]}, {"do": "pad_tap", "btn": "X"}, wait(4.0),
            {"do": "call", "fn": "place_player", "args": ["p2", at(8.0, 0.3, -1.6), 0.0]}, wait(0.3),   # crates stand in the way
            {"do": "look", "who": 2, "at": at(8.0, 1.05, -3.0)},
            {"do": "call", "fn": "ww_wait_pressure_off"}, {"do": "pad_tap", "btn": "X"}, wait(0.5), hint()],
     "expect": [{"name": "both valves to the blue tank", "expr": ST + ".route() == 'coolant'", "within": 1}]},
    {"name": "3 the last strokes (the tank nearly full and the jug gone, by code): one message", "max": 60,
     "do": [{"do": "walk", "who": 2, "to": at(9.9, 0.2, 1.75), "arrive": 0.4, "max": 15},
            {"do": "look", "who": 2, "at": at(9.9, 0.8, 2.8)},
            ev(JUG + ".unstow()"), ev(JUG + ".put_back(Transform3D(Basis(), ww_at(0, 0.5, 200)))"),
            ev(ST + ".set('slips', 2)"), ev(ST + ".fill.merge({'coolant': 0.95}, true)"),
            {"do": "call", "fn": "ww_pump_until", "args": ["slip_or_solved", 15]}, wait(7.0)],
     "expect": [{"name": "full", "expr": ST + ".solved", "within": 1}]},
    {"name": "4 the old can off the bench, filled, into the van", "max": 120,
     "do": [{"do": "walk", "who": 1, "to": at(-7.7, 0.2, 5.5), "arrive": 0.4, "max": 15},
            {"do": "look", "who": 1, "at": at(-8.8, 1.1, 5.55)}, wait(0.5), {"do": "tap", "key": "E"},
            {"do": "until", "expr": "p1().held != null", "max": 3},
            {"do": "walk", "who": 1, "to": at(-1.6, 0.2, 2.1), "arrive": 0.5, "max": 15},
            {"do": "walk", "who": 1, "to": at(1.0, 0.2, 2.1), "arrive": 0.5, "max": 15},
            {"do": "walk", "who": 2, "to": at(7.75, 0.2, 0.0), "arrive": 0.5, "max": 15},
            {"do": "call", "fn": "place_player", "args": ["p1", at(9.9, 0.3, 1.75), 0.0]}, wait(0.3),
            {"do": "look", "who": 1, "at": at(9.9, 0.8, 2.8)}, wait(0.3), {"do": "hold", "key": "E", "s": 4.6}, hint(2.5),
            {"do": "call", "fn": "place_player", "args": ["p1", "expr:boot.camper.global_transform * Vector3(0, 0.3, -5.4)", 0.0]}, wait(0.5),
            {"do": "look", "who": 1, "at": "expr:" + CAP}, wait(0.5), {"do": "hold", "key": "E", "s": 2.8}, wait(2.5)],
     "expect": [{"name": "the hose sealed, the goal moves on", "expr": "not boot.camper.coolant_leak and boot.story.current()['id'] == 'to_bridge'", "within": 3}]},
]}
# FULL=1 adds the old can (the scenario ww_polish plays it on every run)
if not os.environ.get("FULL"):
    walk["steps"] = walk["steps"][:3]
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "wwpolish.json")
with open(out, "w", encoding="utf-8") as f:
    json.dump(walk, f, indent=1)
