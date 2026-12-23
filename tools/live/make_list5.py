"""List 5 as a player sees it (2026-12-23), about 100 s: the start opening up, homes, petrol, the journal and batteries,
the road down, traffic from the wheel, the wheel that flies off, the windmill yard, saving. Not a test: look at the video.
python tools/live/make_list5.py -> tools/live/list5.json"""
import json
import os

P1, P2 = "p1()", "p2()"
VAN = "camper()"
T = "camper().tyre"
HOUSE = "boot.world.get_node('P2Home')"
TOWN = "boot.world.get_node('TownFuel')"
LANE = "boot.builder.network.road('home_lane')"
CAR = "boot.world.find_child('FastCar%d', true, false)"


def ev(e):
    return {"do": "eval", "expr": e}


def wait(s):
    return {"do": "wait", "s": s}


def tap(k):
    return {"do": "tap", "key": k}


def vec(x, y, z):
    return "Vector3(%s, %s, %s)" % (x, y, z)


def van(x, y, z):
    return "(camper()._body_root.global_transform * %s)" % vec(x, y, z)


def of(node, x, y, z):
    return "(%s.global_transform * %s)" % (node, vec(x, y, z))


def ground(at):
    return "_on_ground(%s)" % at


def part(node, name):
    return "%s.find_child('%s', true, false).global_position" % (node, name)


def look(who, to):
    """Turn the eyes there. Set directly: a test helper that waits cannot be started from `eval`."""
    d = "((%s) - %s.head.global_position)" % (to, who)
    return {"do": "eval", "expr": "[{0}.set('yaw', atan2(-{1}.x, -{1}.z)), {0}.set('rotation', Vector3(0, atan2(-{1}.x, -{1}.z), 0)), "
            "{0}.set('pitch', atan2({1}.y, Vector2({1}.x, {1}.z).length()))]".format(who, d)}


def put(who, at, to):
    """Stand there and look at that (a moment for the feet to settle, then the eyes)."""
    return [ev("{0}.set('global_position', {1})".format(who, at)), ev(who + ".set('velocity', Vector3(0, 0, 0))"),
            ev(who + ".reset_physics_interpolation()"), wait(0.15), look(who, to)]


def at_tyre(what, way):
    p = "%s.point('%s')" % (T, what)
    return put(P1, ground("%s + %s * 1.5" % (p, way)), p)


def out():
    return [ev("p1().set('force_exit', true)"), ev("p2().set('force_exit', true)"), wait(0.2)]


def van_at(xf):
    return [ev(VAN + ".set('freeze', false)"), ev(VAN + ".set('linear_velocity', Vector3(0, 0, 0))"),
            ev(VAN + ".set('angular_velocity', Vector3(0, 0, 0))"), ev(VAN + ".set('global_transform', %s)" % xf),
            ev(VAN + ".snap_visuals()"), ev(VAN + ".set_parking_brake(true)"), wait(0.6)]


def step(name, do):
    return {"name": name, "max": 90, "do": do,
            "expect": [{"name": "still running after " + name.split(" ")[0], "expr": "boot.started", "within": 1}]}


JUG, SPARE_CAN = HOUSE + ".coolant_jug", TOWN + ".spare"
SLOT = VAN + ".storage_slots[%d]"
BACK = VAN + ".global_basis.z"
CAR_AHEAD = "%s.route.point(int(%s.progress) + %s.direction * 28)"


def by_the_road(k, side):
    c = CAR % k
    return ground("%s + %s.route.right(int(%s.progress) + %s.direction * 28) * %s" % (CAR_AHEAD % (c, c, c), c, c, c, side))


WM = "wm()"
HUT = "wm().wire.get_node('SwitchHouse')"
TRACK = "boot.builder.traffic.turnings['town_end'].track"
E = {"do": "tap", "key": "E"}


def lane_van(i, v=0):
    return van_at("Transform3D(Basis(Vector3(0, 1, 0), atan2(-{0}.forward({1}).x, -{0}.forward({1}).z)), {0}.point({1}) - {0}.right({1}) * 2.0 + Vector3(0, 0.9, 0))".format(LANE, i))


def both_in():
    return [ev("p1().enter_seat(camper(), camper().seat_nodes['driver'], 'driver')"), ev("p2().enter_seat(camper(), camper().seat_nodes['passenger'], 'passenger')"),
            wait(0.4), ev("camper().set('fuel', 40.0)"), ev("camper().set('engine_on', true)"), ev("camper().set_parking_brake(false)")]


walk = {"name": "list5", "setup": [ev("boot._on_joy_changed(0, true)")], "steps": [
    step("1 the friend's house, lit", put(P1, ground(of(HOUSE, -4.5, 0, 12)), of(HOUSE, 1.0, 2.6, 4)) + put(P2, of(HOUSE, -0.6, 0.1, 2.0), of(HOUSE, -2.2, 1.2, -3.0)) + [wait(3.0)]
         + put(P1, of(HOUSE, -2.75, 3.45, -2.3), of(HOUSE, -2.9, 4.05, -3.4)) + [look(P1, part(HOUSE, "HouseJournal")), wait(1.2), E, wait(2.0)]
         + put(P1, of(HOUSE, -3.0, 0.2, -0.7), of(HOUSE, -3.0, 0.85, -1.95)) + [look(P1, part(HOUSE, "DrawerHandle")), wait(0.6), E, wait(2.0)]),
    step("2 petrol into the can", [ev("p1().drop_held()"), ev("p1().pick_up(%s.fuel_can)" % HOUSE)]
         + put(P1, HOUSE + ".drum.to_global(Vector3(0, 0.1, 1.85))", HOUSE + ".drum.to_global(Vector3(0, 0.95, 0.6))") + [wait(1.0), {"do": "hold", "key": "E", "s": 4.0}, wait(1.2), ev("p1().drop_held()")]),
    step("3 the road down", put(P1, ground(TRACK + ".point(20)"), TRACK + ".point(44) + Vector3(0, 1.5, 0)") + put(P2, ground("{0}.point(24) + {0}.right(24) * 6.0".format(TRACK)), TRACK + ".point(44)")
         + [wait(1.0), {"do": "hold", "key": "W", "s": 4.0}, wait(2.0)]),
    step("4 the tape in the shop", put(P1, ground(of(TOWN, 3.35, 0, -8.4)), TOWN + ".tape.global_position") + [wait(1.5), E, wait(1.5), ev("p1().drop_held()"), wait(0.8)]),
    step("5 traffic from the wheel", lane_van(240) + both_in() + [{"do": "drive", "road": "home_lane", "kmh": 45, "max": 26}, wait(0.5)]),
    step("6 loose nuts", lane_van(420) + [ev("camper().puncture(true, camper().to_global(Vector3(2.0, 0, -3.0)))"), ev(T + ".set('hub', 'wheel')"), ev(T + ".nuts.assign([0.0, 0.0, 1.0, 1.0, 1.0])"),
         ev("camper().refresh_tyre_visuals()")] + both_in() + [{"do": "hold", "key": "W", "s": 8.0}, wait(1.5)]
         + out() + put(P1, ground("camper().to_global(Vector3(5.2, 0, -5.4))"), "camper().to_global(Vector3(1.0, 0.3, -2.0))") + [wait(3.5)]),
    step("7 the windmill", out() + put(P1, "boot.builder.poi['windmill_lever']", WM + ".global_transform * Vector3(0, 7, 0)")
         + put(P2, ground(WM + ".global_transform * Vector3(1.5, 0, -8.5)"), WM + ".global_transform * Vector3(-7.5, 0.8, -6)") + [wait(3.0)]
         + put(P1, ground(HUT + ".global_transform * Vector3(-0.6, 0, -2.9)"), HUT + ".global_transform * Vector3(-0.6, 1.3, -1.2)") + [wait(0.8), E, wait(1.4), {"do": "hold", "key": "W", "s": 1.1}, look(P1, HUT + ".global_transform * Vector3(1.0, 1.2, 1.7)"), wait(2.5)]),
    step("8 saving", [tap("ESCAPE"), wait(1.0), tap("DOWN"), wait(0.6), tap("ENTER"), wait(1.0), tap("ENTER"), wait(2.0), tap("ESCAPE"), wait(0.5), tap("ESCAPE"), wait(0.5)]),
]}
out_path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "list5.json")
with open(out_path, "w", encoding="utf-8") as f:
    json.dump(walk, f, indent=1)
