"""List 4 as a player sees it (2026-12-23), about 90 s: van, its back, cars, Town Fuel, the flat, P2's house, phone,
map, the road to the windmill. Camera beats: everything is tried through `eval`, so a thing that has moved or been
renamed costs one picture, never the recording. Not a test: it proves nothing, look at the video.
python tools/live/make_list4.py -> tools/live/list4.json"""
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


walk = {"name": "list4", "setup": [ev("boot._on_joy_changed(0, true)")], "steps": [
    step("1 the van from the front and the side", out()
         + van_at("boot.builder.camper_spawn.translated_local(Vector3(0, 0.2, -11))")
         + put(P2, ground(van(-6.5, 0, 0.3)), van(0, 1.3, 0)) + put(P1, ground(van(-2.6, 0, -7.0)), van(0, 1.3, -1.5)) + [wait(3.5)]
         + put(P2, ground(van(6.0, 0, 3.5)), van(0, 1.3, 0)) + put(P1, ground(van(3.2, 0, -5.6)), van(0, 1.3, -1.5)) + [wait(3.5)]),
    step("2 behind the van", put(P1, ground(van(0, 0, 6.6)), van(0, 1.5, 3.2)) + put(P2, ground(van(2.4, 0, 5.4)), van(0, 1.0, 3.2))
         + [wait(3.0), ] + at_tyre("jack_clamp", BACK) + [wait(2.0)] + at_tyre("brace_clamp", BACK) + [wait(2.0),
            ev("boot.set_meta('jug_at', %s.global_transform)" % JUG), ev("boot.set_meta('can_at', %s.global_transform)" % SPARE_CAN),
            ev("%s.stow(%s)" % (SPARE_CAN, SLOT % 0)), ev("%s.stow(%s)" % (JUG, SLOT % 2))]
         + put(P1, ground(van(-0.4, 0, 5.4)), van(0, 0.9, 3.26)) + [wait(3.0),
            ev(JUG + ".unstow()"), ev(JUG + ".put_back(boot.get_meta('jug_at'))"),
            ev(SPARE_CAN + ".unstow()"), ev(SPARE_CAN + ".put_back(boot.get_meta('can_at'))")]),
    # by the road in the busy stretch, ahead of a car that is coming; without that car, just the busy stretch
    step("3 cars going by", put(P1, ground("%s.point(210) + %s.right(210) * 6.5" % (LANE, LANE)), LANE + ".point(190)")
         + put(P2, ground("%s.point(210) - %s.right(210) * 6.5" % (LANE, LANE)), LANE + ".point(230)")
         + put(P1, by_the_road(0, "6.5"), (CAR % 0) + ".global_position") + put(P2, by_the_road(0, "-6.5"), (CAR % 0) + ".global_position")
         + [wait(2.0)] + [x for _i in range(5) for x in (look(P1, (CAR % 0) + ".global_position"), look(P2, (CAR % 0) + ".global_position"), wait(1.0))]
         + [wait(1.5)]),
    step("4 Town Fuel: the front, the meter by the filler, the shop", van_at(TOWN + ".global_transform * Transform3D(Basis(Vector3(0, 1, 0), -1.5708), Vector3(0, 0.9, 7.3))")
         + put(P1, ground(of(TOWN, 7.5, 0, 13.5)), of(TOWN, 0, 1.8, -4)) + put(P2, ground(of(TOWN, -1.5, 0, -1.8)), of(TOWN, -2.4, 1.6, -6.5)) + [wait(3.5)]
         + put(P1, ground(van(-3.3, 0, 2.3)), van(-1.2, 1.3, 2.1)) + put(P2, of(TOWN, 0.6, 0.3, -7.6), of(TOWN, -2.4, 0.8, -10)) + [wait(3.0)]
         + put(P1, ground(of(TOWN, 2.4, 0, -2.0)), of(TOWN, 0.5, 1.5, -6.5)) + [look(P2, of(TOWN, 3.0, 1.0, -9.6)), wait(3.0)]),
    step("5 the nail road, a flat, a nut turned", van_at("Transform3D(Basis(Vector3(0, 1, 0), atan2(-{0}.forward(502).x, -{0}.forward(502).z)), {0}.point(502) + Vector3(0, 0.9, 0))".format(LANE))
         + put(P1, ground("%s.point(513) + %s.right(513) * 1.0" % (LANE, LANE)), LANE + ".point(521)")
         + put(P2, ground(van(4.5, 0, -4.8)), van(1.0, 0.5, -1.8)) + [wait(2.5), ev(VAN + ".puncture()"), wait(1.0),
            look(P2, T + ".wheel_centre()"), wait(1.0), ] + at_tyre("brace_clamp", BACK) + [wait(0.7), tap("E"), wait(0.4)]
         + at_tyre("nut0", T + ".outward()") + [wait(0.6)]
         + put(P2, ground(van(2.9, 0, -3.6)), T + ".wheel_centre()") + [{"do": "hold", "key": "E", "s": 3.2}, wait(1.2), ev("p1().drop_held()")]),
    step("6 the friend's house", put(P1, ground(of(HOUSE, -4.5, 0, 13)), of(HOUSE, 1.5, 2.8, 4)) + put(P2, ground(of(HOUSE, 8.5, 0, 8.5)), of(HOUSE, 8.5, 1.4, 3)) + [wait(2.5)]
         + put(P1, ground(of(HOUSE, 0, 0, 6.0)), of(HOUSE, 0, 1.3, 4.12)) + put(P2, ground(of(HOUSE, 8.5, 0, 5.0)), of(HOUSE, 8.5, 1.3, 3.1))
         + [wait(0.6), tap("E"), {"do": "pad_tap", "btn": "X"}, wait(2.2)]
         + put(P1, of(HOUSE, -2.6, 3.5, 0.6), of(HOUSE, -3.3, 4.1, -3.4)) + put(P2, of(HOUSE, 8.5, 0.2, 2.2), of(HOUSE, 8.5, 0.6, -1.7))
         + [wait(1.5)] + put(P1, of(HOUSE, -3.3, 3.5, -2.0), of(HOUSE, -3.3, 4.1, -3.4))
         + [look(P1, part(HOUSE, "PaperMapOnDesk")), wait(2.2)]
         + put(P1, of(HOUSE, -3.0, 0.2, -0.7), of(HOUSE, -3.0, 0.85, -1.95))
         + [look(P1, part(HOUSE, "DrawerHandle")), wait(0.7), tap("E"), wait(2.4)]),
    step("7 messages on both phones", [ev("boot.story.begin_opening()"), wait(0.3), ev("p1().set_phone_open(true)"), ev("p2().set_phone_open(true)"), wait(5.5),
         ev("p1().set_phone_open(false)"), ev("p2().set_phone_open(false)"), ev("boot.story.set('opening_mode', false)"), wait(0.3)]),
    step("8 the map, in and out", put(P1, ground("%s.point(210) + %s.right(210) * 7" % (LANE, LANE)), LANE + ".point(230)")
         + put(P2, ground("%s.point(214) + %s.right(214) * 9" % (LANE, LANE)), LANE + ".point(210)")
         + [ev("boot.map_state.set('holder', 0)"), tap("M"), wait(2.5), tap("EQUAL"), wait(0.7), tap("EQUAL"), wait(0.7), tap("EQUAL"), wait(1.6),
            tap("MINUS"), wait(0.7), tap("MINUS"), wait(0.7), tap("MINUS"), wait(1.2), ev("p1().set_map_open(false)"), wait(0.3)]),
    step("9 the road to the windmill, behind the truck", [
        ev("boot.world.get_node('Lorry').reset()"),
        ev("p1().set_meta('i', int({0}.nearest(boot.builder.poi['lorry'].x, boot.builder.poi['lorry'].z)['index']) - 42)".format(LANE)), ev("camper().set('tyre_flat', false)"), ev("camper().refresh_tyre_visuals()")]
         + van_at("Transform3D(Basis(Vector3(0, 1, 0), atan2(-{0}.forward(p1().get_meta('i')).x, -{0}.forward(p1().get_meta('i')).z)), {0}.point(p1().get_meta('i')) - {0}.right(p1().get_meta('i')) * 2.0 + Vector3(0, 0.9, 0))".format(LANE))
         + [ev("p1().enter_seat(camper(), camper().seat_nodes['driver'], 'driver')"), ev("p2().enter_seat(camper(), camper().seat_nodes['passenger'], 'passenger')"),
            wait(0.5), ev("camper().set('fuel', 30.0)"), ev("camper().toggle_engine()"), wait(1.0), ev("camper().set_parking_brake(false)"),
            {"do": "drive", "road": "home_lane", "kmh": 40, "max": 14}, wait(0.5)]),
]}
out_path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "list4.json")
with open(out_path, "w", encoding="utf-8") as f:
    json.dump(walk, f, indent=1)
