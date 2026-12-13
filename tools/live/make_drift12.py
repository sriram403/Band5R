"""Reach the signal basket from Fish truck without moving actors or alerting the patrol by code."""
import json
from pathlib import Path

folder = Path(__file__).parent
route = json.loads((folder / "operation12.json").read_text())
route["name"] = "drift12"
steps = route["steps"][:1]
life = "boot.world.get_node('FishingHarbour/HarbourLife')"
basket = "boot.world.get_node('FishingHarbour/PersonnelBasket')"


def step(name, actions, check, within=3, rescue=False):
    steps.append({"name": name, "max": 45, "do": actions,
                  "expect": [{"name": name, "expr": check, "within": within}],
                  "allow": ["naresh_taken"] if rescue else []})


def walk(x, z):
    return {"do": "walk", "who": 1, "to": [x, 2.13, z], "arrive": 0.35, "max": 16}


def look(x, y, z, who=1):
    return {"do": "look", "who": who, "by": "input", "at": [x, y, z]}


def wait(seconds):
    return {"do": "wait", "s": seconds}


use = {"do": "tap", "key": "E"}
step("Walk towards the truck", [walk(1651.2, -668), look(1660, 3.4, -668), look(1651.5, 3.3, -664.5),
     look(1651, 3.5, -664, 2)], f"{life}.spotted and {life}.thought>0 and {life}.listener.passive", 14)
step("Stay beside him", [wait(4)], f"{life}.listener.naresh_drawn and not nz().alone()")
step("Ask him to wait", [look(1653, 2.13, -665), {"do": "tap", "key": "V"}, wait(0.6)],
     "nz().save_state().state=='WAIT'")
step("Go back to the workshop", [walk(1655, -659), walk(1659, -648.5)],
     f"nz().state==7 and nz().global_position.distance_to({basket}.drop_point())<0.4", 14, True)
step("Walk past the bench", [walk(1677, -648.5), walk(1677, -656), walk(1684, -656),
     walk(1687.1, -656.8), look(1688, 10.5, -661.35), wait(1)], "nz().state==7", rescue=True)
step("Board", [look(1687, 3.07, -658.1), use, wait(0.6)], f"p1().bench=={basket}", rescue=True)
step("Collect Naresh", [use, wait(3), look(1688, 10.5, -661.35), wait(3)],
     f"{basket}.at_top() and nz().riding_basket", rescue=True)
step("Bring him down", [use, wait(5.7), {"do": "tap", "key": "Space"}, wait(1)],
     f"{basket}.at_bottom() and nz().state==1 and nz().leader==p1() and p1().bench==null", rescue=True)
route["steps"] = steps
(folder / "drift12.json").write_text(json.dumps(route, indent=1) + "\n")

# Keep the explicit Wait walk. Here the players never send any order.
rescue_steps = steps[5:]
steps = steps[:2]
step("Follow his detour with the camera", [look(1666, 3.4, -663)],
     "nz().bird_walk>0 and nz().state==1 and nz().global_position.x>1657 and not nz().alone()", 10)
shared = steps.copy()
step("Watch the walker close in", [wait(0.4)],
     f"nz().alone() and nz().bird_walk>0 and {life}.listener.naresh_drawn and nz().state==1", 8)
step("Caught without an order", [wait(1)],
     f"nz().state==7 and nz().global_position.distance_to({basket}.drop_point())<0.4", 14, True)
step("Head to the basket", [walk(1655, -659), walk(1659, -648.5)], "nz().state==7", rescue=True)
steps.extend(rescue_steps)
route.update(name="wander12", steps=steps)
(folder / "wander12.json").write_text(json.dumps(route, indent=1) + "\n")

steps = shared.copy()
step("Whistle him back", [{"do":"tap", "key":"Q"}, wait(0.5)],
     "nz().last_whistle_react_ms>=0 and nz().bird_walk==0 and nz().state==1")
step("Back beside us", [wait(10)], "nz().state==1 and nz().global_position.distance_to(p1().global_position)<4")
route.update(name="recall12", steps=steps)
(folder / "recall12.json").write_text(json.dumps(route, indent=1) + "\n")

steps = steps.copy()
step("Still close before thirty seconds", [wait(18)],
     "nz().rail_cooldown>0 and nz().rail_cooldown<=32 and nz().bird_walk==0 and nz().global_position.distance_to(p1().global_position)<4")
step("Distracted again without work", [wait(0.5)],
     "nz().rail_cooldown<0 and nz().bird_walk>0 and nz().global_position.x>1657 and nz().said_since('Did you see that splash',0)", 37)
step("Whistle a second time", [{"do":"tap", "key":"Q"}, wait(0.5)],
     "nz().rail_cooldown>29 and nz().rail_cooldown<=60 and nz().bird_walk==0")
step("Safe again", [wait(6)], "nz().state==1 and nz().global_position.distance_to(p1().global_position)<4")
route.update(name="repeat12", steps=steps)
(folder / "repeat12.json").write_text(json.dumps(route, indent=1) + "\n")

steps = shared
step("Walk with him", [walk(1656, -662), walk(1661, -662)],
     "nz().watching_at_rail() and not nz().alone()", 9)
step("He comes back by himself", [wait(12)],
     "nz().bird_walk==0 and nz().state==1 and nz().global_position.distance_to(p1().global_position)<4", 6)
route.update(name="guard12", steps=steps)
(folder / "guard12.json").write_text(json.dumps(route, indent=1) + "\n")
