"""The start, recorded (2026-12-23): the menu, New game, the yard, the van out
of its tent, the traffic, both closed roads, the menu's pages last.
python tools/live/make_wwstart.py -> tools/live/wwstart.json"""
import json
import os

HOME = "boot.world.get_node('Homestead').global_transform"
CAM = "camper()"


def home(x, y, z):
    return "expr:_on_ground(%s * Vector3(%s, 0, %s)) + Vector3(0, %s, 0)" % (HOME, x, z, y)


def block(nm, x, y, z):
    return "expr:_on_ground(boot.world.get_node('%s').global_transform * Vector3(%s, 0, %s)) + Vector3(0, %s, 0)" % (nm, x, z, y)


def ev(e):
    return {"do": "eval", "expr": e}


def look(a):
    return {"do": "look", "who": 1, "at": a}


def walk_to(a, mx=14):
    return {"do": "walk", "who": 1, "to": a, "max": mx}


def wait(s):
    return {"do": "wait", "s": s}


def tap(k):
    return {"do": "tap", "key": k}


def at_block(nm):
    return [ev("p1().set('force_exit', true)"), wait(0.2),
            {"do": "call", "fn": "place_player", "args": ["p1", block(nm, 1.5, 0.3, 17), 0.0]},
            look(block(nm, 0, 1.2, 0)), wait(3.0), {"do": "down", "key": "W"}, wait(3.5), {"do": "up", "key": "W"},
            look(block(nm, 14, 1.2, 0)), wait(1.5), look(block(nm, -14, 1.2, 0)), wait(1.5)]


P1_START = {"do": "call", "fn": "place_player", "args": ["p1", "expr:boot.builder.player_spawns[0].origin", 0.0]}
walk = {"name": "wwstart", "setup": [], "steps": [
    {"name": "1 the menu and its pages", "max": 60,
     "do": [P1_START, ev("boot.show_title()"), wait(4.0),
            tap("DOWN"), wait(0.4), tap("DOWN"), wait(0.4), tap("ENTER"), wait(3.5), tap("ESCAPE"), wait(0.6),
            tap("DOWN"), wait(0.4), tap("ENTER"), wait(3.5), tap("ESCAPE"), wait(0.8)],
     "expect": [{"name": "back on the title", "expr": "boot.menu == 'title'", "within": 1}]},
    {"name": "2 New game, straight into the yard", "max": 60,
     "do": [ev("boot.set('menu_sel', 0)"), tap("ENTER"), wait(3.0)],
     "expect": [{"name": "the game is on", "expr": "boot.started and boot.split.visible", "within": 3}]},
    {"name": "3 round the yard", "max": 70,
     "do": [look(home(0, 3, 0)), wait(2.5), look(home(-12, 1.5, 15)), wait(1.5), walk_to(home(-6.5, 0, 19)), look(home(0, 2, 4)), wait(2.5),
            look(home(-12, 1.6, 15)), wait(2.0), look(home(-14, 1.5, 30)), wait(1.0)],
     "expect": [{"name": "in the yard", "expr": "p1().seat == null", "within": 1}]},
    {"name": "4 the van out of its tent", "max": 60,
     "do": [{"do": "call", "fn": "seat_p1_driver", "args": []}, wait(1.5), ev(CAM + ".toggle_engine()"), wait(1.5),
            ev(CAM + ".set_parking_brake(false)"), {"do": "down", "key": "W"},
            {"do": "until", "expr": "float(boot.builder.network.nearest(camper().global_position.x, camper().global_position.z)['dist']) < 5.0", "max": 14},
            {"do": "up", "key": "W"}, {"do": "hold", "key": "S", "s": 0.9}, wait(1.0)],
     "expect": [{"name": "on the lane", "expr": "float(boot.builder.network.nearest(camper().global_position.x, camper().global_position.z)['dist']) < 8.0", "within": 1}]},
    {"name": "5 the lane, people passing", "max": 60,
     "do": [ev("p1().set('force_exit', true)"), wait(0.2), ev("c_away()"),
            {"do": "call", "fn": "place_player", "args": ["p1", home(-4, 0.3, 30), 0.0]},
            look(home(25, 1.5, 42)), wait(9.0), look(home(-25, 1.5, 42)), wait(9.0)],
     "expect": [{"name": "still there", "expr": "boot.started", "within": 1}]},
    {"name": "6 West Road, the fallen tree", "max": 60, "do": at_block("RoadBlockWest"),
     "expect": [{"name": "the tree holds", "expr": "(boot.world.get_node('RoadBlockWest').global_transform.affine_inverse() * p1().global_position).z > -1.0", "within": 1}]},
    {"name": "7 Tower Road, the council truck", "max": 60, "do": at_block("RoadBlockTower"),
     "expect": [{"name": "the truck holds", "expr": "(boot.world.get_node('RoadBlockTower').global_transform.affine_inverse() * p1().global_position).z > -1.0", "within": 1}]},
]}
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "wwstart.json")
with open(out, "w", encoding="utf-8") as f:
    json.dump(walk, f, indent=1)
