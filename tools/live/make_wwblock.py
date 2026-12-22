"""#1 round 3, the blockage, as a short recorded walk (2026-12-22). The door, the
valves and the tank at three quarters are set by code at the start; the pump,
the valve and every kick are real keys and pad.
python tools/live/make_wwblock.py -> tools/live/wwblock.json"""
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
walk = {"name": "wwblock", "setup": [ev("boot._on_joy_changed(0, true)")], "steps": [
    {"name": "1 the yard in white blocks, then the pipe plugs", "max": 60,
     "do": [{"do": "menu", "tab": "Puzzles", "row": "The water works"},
            ev(ST + ".unlock(null)"), ev(ST + ".set('valve_a', 'b')"), ev(ST + ".set('valve_b', 'coolant')"),
            ev(ST + "._update_pointers()"), ev(ST + ".set('slips', 1)"), ev(ST + ".fill.merge({'coolant': 0.70}, true)"),
            put("p1", at(-3.5, 0.3, 3.7)), look(1, at(-3.5, 1.2, 5.2)),
            put("p2", at(9.0, 0.3, -7.5)), look(2, at(4.0, 1.6, 2.0)), wait(1.5),
            {"do": "call", "fn": "ww_pump_until", "args": ["slip_or_solved", 20]},
            put("p2", at(8.6, 0.3, -1.4)), look(2, at(10.5, 0.45, -0.8)),
            {"do": "call", "fn": "ww_pump_strokes", "args": [3]}, wait(1.5)],
     "expect": [{"name": "plugged", "expr": ST + ".blocked", "within": 1}]},
    {"name": "2 nearly", "max": 60,
     "do": [put("p2", at(8.0, 0.3, -1.6)), look(2, B), {"do": "call", "fn": "ww_wait_pressure_off"}, X, wait(0.6),
            {"do": "call", "fn": "ww_kick", "args": [0.70]}, wait(2.5)],
     "expect": [{"name": "it shifted", "expr": ST + ".shifts == 1 and " + ST + ".blocked", "within": 1}]},
    {"name": "3 now! and the burst", "max": 60,
     "do": [X, wait(0.6), {"do": "call", "fn": "ww_kick", "args": [0.88]},
            look(2, at(10.5, 5.5, 5.0)), wait(1.2),
            put("p1", at(-3.2, 0.3, 1.9)), look(1, at(8.0, 1.2, -5.5)), wait(2.0),
            put("p2", at(5.5, 0.3, -5.5)), look(2, at(-3.4, 1.7, 1.0)), wait(3.0),
            look(1, at(-9.0, 1.4, -22.0)), wait(2.5)],
     "expect": [{"name": "full, the shutter open", "expr": ST + ".solved and " + ST + ".shutter_open", "within": 1}]},
]}
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "wwblock.json")
with open(out, "w", encoding="utf-8") as f:
    json.dump(walk, f, indent=1)
