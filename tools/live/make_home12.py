"""Play from Fish truck to departure via the optional basket. No actor setup."""
import json
from pathlib import Path

folder = Path(__file__).parent
route = json.loads((folder / "wander12.json").read_text())
work = json.loads((folder / "operation12.json").read_text())
steps = route["steps"]
life = "boot.world.get_node('FishingHarbour/HarbourLife')"


def walk(x, z):
    return {"do": "walk", "who": 1, "to": [x, 2.13, z], "arrive": 0.45, "max": 16}


def wait(s):
    return {"do": "wait", "s": s}


def step(name, actions, expr, within=3):
    steps.append({"name": name, "max": within + 35, "do": actions,
                  "expect": [{"name": name, "expr": expr, "within": within}]})


q = {"do": "tap", "key": "Q"}
steps[5]["do"].extend([q, wait(1)])
steps[5]["expect"][0]["expr"] += " and nz().said_since('Up on the signal tower!',0)"
steps[-1]["expect"][0]["expr"] += f" and {life}.rescued and nz().rail_cooldown>27"
step("Return past the bench", [walk(1677,-656), walk(1677,-648.5), walk(1659,-648.5),
     walk(1655,-659), walk(1651.2,-668), {"do":"look","who":1,"by":"input","at":[1660,3.4,-674]},
     {"do":"look","who":1,"by":"input","at":[1666,3.4,-663]}],
     "nz().state==1 and nz().bird_walk==0 and nz().global_position.distance_to(p1().global_position)<5", 12)
step("A safe second look", [wait(1)],
     f"nz().alone() and nz().watching_at_rail() and {life}.listener.passive", 65)
step("Come home on his own", [wait(7)],
     "nz().state==1 and nz().bird_walk==0 and nz().global_position.distance_to(p1().global_position)<4", 16)
steps.extend(work["steps"][1:])
next(s for s in steps if s["name"]=="Take the crane")["do"].insert(1,
    {"do":"look","who":1,"by":"input","at":[1660,3.4,-674]})
lift = next(s for s in steps if s["name"]=="Lift and hold")
lift["expect"][1].update(name="The rescue holds through work", expr=f"{life}.rescued and {life}.listener.passive and {life}.cleared")
steps[-1]["expect"][0]["expr"] += " and nz().save_state().state=='SEATED'"
route.update(name="home12")
(folder / "home12.json").write_text(json.dumps(route, indent=1) + "\n")
