"""#1 round 4, the mistake that teaches the kick, as a short recorded walk
(2026-12-22). Set by code: the door, the valves, the blue tank's level twice.
python tools/live/make_wwclot.py -> tools/live/wwclot.json"""
import json
import os

ST = "station()"


def at(x, y, z):
    return "expr:ww_at(%s, %s, %s)" % (x, y, z)


def ev(e):
    return {"do": "eval", "expr": e}


def put(who, a):
    return {"do": "call", "fn": "place_player", "args": [who, a, 0.0]}


def look(who, a):
    return {"do": "look", "who": who, "at": a}


def wait(s):
    return {"do": "wait", "s": s}


X = {"do": "pad_tap", "btn": "X"}
B = at(8.0, 1.05, -3.0)
GLASS = at(10.5, 0.45, -0.8)
BACK = put("p2", at(8.0, 0.3, -4.7))
walk = {"name": "wwclot", "setup": [ev("boot._on_joy_changed(0, true)")], "steps": [
    {"name": "1 the mistake: B slips, he pumps on, B is turned back", "max": 60,
     "do": [{"do": "menu", "tab": "Puzzles", "row": "The water works"},
            ev(ST + ".unlock(null)"), ev(ST + ".set('valve_a', 'b')"), ev(ST + ".set('valve_b', 'coolant')"),
            ev(ST + "._update_pointers()"), ev(ST + ".fill.merge({'coolant': 0.27}, true)"),
            put("p1", at(-3.5, 0.3, 3.7)), look(1, at(-3.5, 1.6, 5.2)),
            put("p2", at(9.2, 0.3, -2.2)), look(2, GLASS), wait(1.0),
            {"do": "call", "fn": "ww_pump_strokes", "args": [2]}, BACK, look(2, at(8.3, 0.9, -2.6)),
            {"do": "call", "fn": "ww_pump_until", "args": ["slip_or_solved", 20]},
            {"do": "call", "fn": "ww_pump_strokes", "args": [4]}, X, wait(0.15), look(2, at(10.2, 0.5, -1.0)), wait(3.5)],
     "expect": [{"name": "the clot shot through", "expr": "not " + ST + ".clot and " + ST + ".valve_b == 'coolant'", "within": 1}]},
    {"name": "2 the pipe plugs; looking round", "max": 60,
     "do": [ev(ST + ".fill.merge({'coolant': 0.74}, true)"),
            {"do": "call", "fn": "ww_pump_until", "args": ["slip_or_solved", 20]},
            put("p2", at(9.2, 0.3, -2.2)), look(2, GLASS), wait(2.5),
            BACK, look(2, at(8.0, 0.95, -3.5)), wait(3.0)],
     "expect": [{"name": "plugged", "expr": ST + ".blocked", "within": 1}]},
    {"name": "3 the same mistake on purpose", "max": 60,
     "do": [look(2, B), X, wait(0.6), {"do": "call", "fn": "ww_kick", "args": [0.86]}, look(2, at(10.2, 0.5, -1.0)), wait(1.0),
            look(2, at(10.5, 5.5, 5.0)), wait(4.0)],
     "expect": [{"name": "full, the shutter open", "expr": ST + ".solved and " + ST + ".shutter_open", "within": 1}]},
]}
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "wwclot.json")
with open(out, "w", encoding="utf-8") as f:
    json.dump(walk, f, indent=1)
