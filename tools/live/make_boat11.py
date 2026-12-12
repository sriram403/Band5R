"""#11, "The upturned boat" ("Heave on the Wave") at Bessi Beach:
Clean real-input split-screen co-op walkthrough (Job 4):
  python tools/live/make_boat11.py -> tools/live/boat11.json
  trial:  NO_CHECK=1 tools/play_walk.sh boat11 --fresh
  record: NO_CHECK=1 tools/record_walk.sh boat11 --fresh

Players: Split-screen (call p2_pad), P1 = Keyboard + Mouse, P2 = Gamepad 0.
Clean run ONLY (zero deliberate mistakes; Naresh's scripted wrong-side sea-splash
happens automatically the first time he is ordered to push). 100% real keyboard
& gamepad inputs after F1 -> Puzzles -> The upturned boat (zero teleports).
"""
import json
import os


def wait(s):
    return {"do": "wait", "s": s}


def look(who, to, s=0.3):
    return [{"do": "look", "who": who, "at": to}, wait(s)]


def walk(who, to, arrive=0.5, mx=20):
    return {"do": "walk", "who": who, "to": to, "arrive": arrive, "max": mx}


def tap(key):
    return {"do": "tap", "key": key}


def down(key):
    return {"do": "down", "key": key}


def up(key):
    return {"do": "up", "key": key}


def pad(btn, s=None):
    return {"do": "pad_hold", "btn": btn, "s": s} if s else {"do": "pad_tap", "btn": btn}


def until(expr, mx):
    return {"do": "until", "expr": expr, "max": mx}


BT = "get_tree().get_first_node_in_group('bessi_tasks')"
SF = "get_tree().get_first_node_in_group('storm_front')"
RO = "get_tree().get_first_node_in_group('roses')"


def b_pt(dx, dy, dz):
    return f"expr:{BT}._boat_base + Vector3({dx}, {dy}, {dz})"


def w_pt(x, y, z):
    return [x, y, z]


def behind_drum_expr(tx, tz, dist=1.35):
    """World point `dist` m behind BoatDrum along the line from BoatDrum toward (tx, tz)."""
    return (
        f"expr:{BT}.drum.global_position + "
        f"(Vector3({BT}.drum.global_position.x - {tx}, 0, {BT}.drum.global_position.z - {tz}).normalized() * {dist})"
    )


def aim_through_drum_expr(tx, tz):
    # Aim parallel to the drum-to-target line even if the player stopped a little off centre.
    return (
        f"expr:p1().head.global_position + Vector3(0, -1.6, 0) + "
        f"(Vector3({tx} - {BT}.drum.global_position.x, 0, {tz} - {BT}.drum.global_position.z).normalized() * 5.0)"
    )


def roll_shove(tx, tz, dist=1.25, p2_side=None):
    """Line up behind the resting drum, push, then jog alongside the other player."""
    cmds = [
        until(f"not {BT}.drum.rolling", 8.0),
        {"do": "call", "fn": "log_line", "args": [f"expr:'DRUM ' + str({BT}.drum.global_position) + ' P1 ' + str(p1().global_position)"]},
        walk(1, behind_drum_expr(tx, tz, dist), 0.30, 14),
    ] + look(1, aim_through_drum_expr(tx, tz), 0.20) + [
        tap("G"),
        until(f"{BT}.drum.rolling", 1.0),
    ]
    if p2_side:
        cmds.extend(p2_side)
    return cmds


steps = [
    {
        "name": "01_arrive_and_note",
        "tspeed": 1,
        "max": 45,
        "do": [
            {"do": "menu", "tab": "Puzzles", "row": "The upturned boat"},
            wait(0.6),
        ]
        # Brief arrival look across shaped upturned Boat "12", peeking blue 40 L drum & perched gulls
        + look(1, b_pt(-0.3, 0.55, -0.4), 0.7)
        + look(2, b_pt(2.8, 1.50, -6.2), 0.8)
        + [
            # P1 walks to overturned fisherman's crate (front +Z face); P2 heads north toward the bow mooring post
            walk(1, b_pt(-4.2, 0.0, -1.7), 0.45, 12),
            walk(2, b_pt(-3.2, 0.0, -4.8), 0.55, 12),
            walk(2, b_pt(-1.55, 0.0, -4.6), 0.45, 12),
        ]
        + look(1, f"expr:{BT}.boat_note.global_position", 0.35)
        + look(2, f"expr:{BT}.bow_rope.global_position + Vector3(0.0, 0.55, 0.20)", 0.3)
        + [
            # P1 reads Naresh's haul-out note on the crate
            tap("E"),
            wait(1.8),
        ],
        "expect": [
            {
                "name": "arrived at upturned boat haul-out spot and read Naresh's note",
                "expr": f"boot.story.current()['id'] == 'drum' and not {BT}.boat.is_done",
                "within": 35,
            }
        ],
    },
    {
        "name": "02_untie_and_clear_sand",
        "tspeed": 1,
        "max": 55,
        "do": [
            # P2 unties the taut bow mooring rope (pad X) -> snaps to coiled loose rope on sand
            pad("X"),
            wait(0.7),
            # P2 steps over toward palm roller #2 while P1 walks around the stern (well clear of BoatRoller_1 at -4.6, +4.4)
            walk(2, b_pt(-7.8, 0.0, -7.2), 0.55, 16),
            walk(1, b_pt(-4.2, 0.0, 1.5), 0.55, 12),
            walk(1, b_pt(-1.8, 0.0, 3.8), 0.55, 12),
            walk(1, b_pt(2.5, 0.0, 3.8), 0.55, 14),
            walk(1, b_pt(2.65, 0.0, 0.35), 0.45, 12),
        ]
        + look(1, f"expr:{BT}.sand_berm.global_position + Vector3(0.0, 0.35, 0.0)", 0.35)
        + [
            # P1 brushes away the wet sand berm on the seaward rim (E) -> wet sand bursts & disappears
            tap("E"),
            wait(0.9),
            # P1 walks back around the stern to the south-west handle of the pry-beam (keeps Naresh on wide-open sand!)
            walk(1, b_pt(2.5, 0.0, 3.8), 0.55, 14),
            walk(1, b_pt(-1.8, 0.0, 3.8), 0.55, 14),
            walk(1, b_pt(-4.0, 0.0, 0.2), 0.55, 12),
            walk(1, b_pt(-3.6, 0.0, -0.85), 0.45, 12),
        ],
        "expect": [
            {
                "name": "bow mooring rope untied and seaward wet sand berm cleared",
                "expr": f"{BT}.boat_rope_untied and {BT}.boat_sand_cleared",
                "within": 45,
            }
        ],
    },
    {
        "name": "03_pry_and_tuck_rollers",
        "tspeed": 1,
        "max": 80,
        "do": look(1, f"expr:{BT}.pry_pivot.global_position + Vector3(-1.45, 0.15, 0)", 0.35)
        + [
            # P1 taps the pry-beam handle (E) -> slides wooden wedge underneath & tilts hull rim up clearly!
            tap("E"),
            until(f"{BT}.boat_pry_wedged", 3.0),
            wait(0.7),
            # P1 loops WEST of the fisherman's crate to palm roller #0 (keeps Naresh out of the crate/pry pocket!)
            walk(1, b_pt(-6.2, 0.0, -1.8), 0.55, 12),
            walk(1, f"expr:{BT}.rollers[0].global_position + Vector3(0.05, 0.0, 0.82)", 0.30, 10),
        ]
        # P1 picks up BoatRoller_0 (dead center of log cylinder, then pitch level before walking!)
        + [wait(0.3)]
        + look(1, f"expr:{BT}.rollers[0].global_position", 0.3)
        + [
            tap("E"),
            until(f"p1().held == {BT}.rollers[0]", 3.0),
        ]
        + look(1, b_pt(-6.2, 1.45, 0.0), 0.2)
        + [
            walk(1, b_pt(-6.2, 0.0, -1.2), 0.55, 12),
            walk(1, b_pt(-4.8, 0.0, 0.35), 0.55, 12),
            walk(1, b_pt(-3.05, 0.0, 0.20), 0.45, 12),
        ]
        + look(1, f"expr:{BT}.boat.global_position + Vector3(-0.6, 0.45, 0.0)", 0.3)
        + [
            tap("E"),
            until(f"{BT}.boat_rollers_placed >= 1 and p1().held == null", 3.0),
            wait(0.35),
            walk(1, b_pt(-2.9, 0, -1.4), 0.4, 8),
            # P2 picks up BoatRoller_2 near the beach access kerb
            walk(2, b_pt(-8.6, 0.0, -7.2), 0.45, 12),
        ]
        + [wait(0.3)]
        + look(2, f"expr:{BT}.rollers[2].global_position", 0.3)
        + [
            pad("X"),
            until(f"p2().held == {BT}.rollers[2]", 3.0),
        ]
        + look(2, b_pt(-6.5, 1.45, -1.0), 0.2)
        + [
            walk(2, b_pt(-6.6, 0.0, -2.2), 0.55, 14),
            walk(2, b_pt(-5.0, 0.0, 1.4), 0.55, 14),
            walk(2, b_pt(-3.05, 0.0, 1.55), 0.45, 14),
        ]
        + look(2, f"expr:{BT}.boat.global_position + Vector3(-0.6, 0.45, 1.3)", 0.3)
        + [
            pad("X"),
            until(f"{BT}.boat_rollers_placed >= 2 and p2().held == null", 3.0),
            wait(0.35),
            walk(2, b_pt(-2.5, 0, 2.85), 0.4, 8),
            # P1 grabs BoatRoller_1 on the south sand and tucks the 3rd & final palm roller!
            walk(1, f"expr:{BT}.rollers[1].global_position + Vector3(0.35, 0.0, -0.95)", 0.45, 14),
        ]
        + [wait(0.3)]
        + look(1, f"expr:{BT}.rollers[1].global_position", 0.3)
        + [
            tap("E"),
            until(f"p1().held == {BT}.rollers[1]", 3.0),
        ]
        + look(1, b_pt(-3.05, 1.45, 0.0), 0.2)
        + [
            walk(1, b_pt(-3.05, 0.0, -0.35), 0.45, 12),
        ]
        + look(1, f"expr:{BT}.boat.global_position + Vector3(-0.6, 0.45, -0.3)", 0.3)
        + [
            tap("E"),
            until(f"{BT}.boat_rollers_placed == 3 and p1().held == null", 3.0),
            wait(0.8),
        ],
        "expect": [
            {
                "name": "all 3 palm rollers tucked under pried hull and wedge popped clear",
                "expr": f"{BT}.boat_rollers_placed == 3 and not {BT}.boat_pry_wedged",
                "within": 75,
            }
        ],
    },
    {
        "name": "04_naresh_wrong_splash_and_redirect",
        "tspeed": 1,
        "max": 45,
        "do": [
            # Both players line up cleanly on the landward push side (leaving z = +1.9 open for Naresh)
            walk(1, b_pt(-2.50, 0.0, -0.45), 0.4, 10),
            walk(2, b_pt(-2.50, 0.0, 0.75), 0.4, 10),
        ]
        + look(1, f"expr:{BT}.boat.global_position + Vector3(0.0, 0.70, 0.0)", 0.3)
        + look(2, f"expr:{BT}.boat.global_position + Vector3(0.0, 0.70, 0.0)", 0.25)
        + [
            # P1 commands Naresh "work" on the upturned boat -> Naresh runs to the seaward side!
            {"do": "job", "who": 1, "at": f"expr:{BT}.boat.global_position + Vector3(0.0, 0.70, 0.0)", "job": "work"},
            until(f"{BT}.naresh_wrong and boot.naresh.global_position.x > {BT}.boat.global_position.x + 1.0", 12.0),
        ]
        # Frame Naresh on the sea side in both viewports so his foaming wave splash & "Pffft! Salty!" shine!
        + look(1, "expr:boot.naresh.global_position + Vector3(0, 0.9, 0)", 0.2)
        + look(2, "expr:boot.naresh.global_position + Vector3(0, 0.9, 0)", 0.2)
        + [
            until(f"{BT}.naresh_splashes >= 1", 10.5),
            wait(1.3),
            # P1 redirects Naresh ("work" on boat again) -> "Oh! THAT way! Right!" -> scrambles to landward side!
            {"do": "job", "who": 1, "at": f"expr:{BT}.boat.global_position + Vector3(0.0, 0.70, 0.0)", "job": "work"},
            until(f"not {BT}.naresh_wrong and {BT}._naresh_pushing_land_side(boot.naresh)", 14.0),
            wait(0.6),
        ],
        "expect": [
            {
                "name": "Naresh splashed by sea wave and redirected to landward push side",
                "expr": f"not {BT}.naresh_wrong and {BT}.naresh_splashes >= 1 and {BT}._naresh_pushing_land_side(boot.naresh)",
                "within": 40,
            }
        ],
    },
    {
        "name": "05_three_wave_heaves",
        "tspeed": 1,
        "max": 60,
        "do":
        # --- Heave 1 ---
        look(1, f"expr:{BT}.boat.global_position + Vector3(-0.2, 0.55, -0.3)", 0.2)
        + look(2, f"expr:{BT}.boat.global_position + Vector3(-0.2, 0.55, 0.5)", 0.2)
        + [
            # Wait for dry phase first so we catch the fresh start of a full 3.0 s wave surge (zero dry-heave risk)
            until(f"not {BT}.boat_wave_surge and not {BT}._boat_tween_active", 5.0),
            # Both players brace against the hull while waiting for the big wave!
            tap("E"),
            wait(0.25),
            pad("X"),
            until(f"{BT}.ready_hands() >= 3", 3.0),
            until(f"{BT}.boat_wave_surge and {BT}._heave_cd <= 0.0 and not {BT}._boat_tween_active", 10.0),
            wait(0.25),
            tap("E"),
            until(f"{BT}.boat_heaves >= 1 and not {BT}._boat_tween_active", 4.5),
            # --- Heave 2: both step forward 2 m with the hull ---
            walk(1, f"expr:{BT}.boat.global_position + Vector3(-2.35, 0.0, -0.45)", 0.4, 8),
            walk(2, f"expr:{BT}.boat.global_position + Vector3(-2.35, 0.0, 0.75)", 0.4, 8),
        ]
        + look(1, f"expr:{BT}.boat.global_position + Vector3(-0.2, 0.55, -0.3)", 0.2)
        + look(2, f"expr:{BT}.boat.global_position + Vector3(-0.2, 0.55, 0.5)", 0.2)
        + [
            until(f"not {BT}.boat_wave_surge and not {BT}._boat_tween_active", 5.0),
            until(f"{BT}.boat_wave_surge and {BT}._heave_cd <= 0.0 and not {BT}._boat_tween_active", 10.0),
            wait(0.25),
            tap("E"),
            wait(0.15),
            pad("X"),
            until(f"{BT}.boat_heaves >= 2 and not {BT}._boat_tween_active", 4.5),
            # --- Heave 3: step forward again -> launch Boat "12" flush into surf, scatter gulls, free 40 L drum! ---
            walk(1, f"expr:{BT}.boat.global_position + Vector3(-2.35, 0.0, -0.45)", 0.4, 8),
            walk(2, f"expr:{BT}.boat.global_position + Vector3(-2.35, 0.0, 0.75)", 0.4, 8),
        ]
        + look(1, f"expr:{BT}.boat.global_position + Vector3(-0.2, 0.55, -0.3)", 0.2)
        + look(2, f"expr:{BT}.boat.global_position + Vector3(-0.2, 0.55, 0.5)", 0.2)
        + [
            until(f"not {BT}.boat_wave_surge and not {BT}._boat_tween_active", 5.0),
            until(f"{BT}.boat_wave_surge and {BT}._heave_cd <= 0.0 and not {BT}._boat_tween_active", 10.0),
            wait(0.25),
            tap("E"),
            wait(0.15),
            pad("X"),
            until(f"{BT}.boat_heaves == 3 and {BT}.boat.is_done", 4.5),
            wait(0.35),
        ]
        # P2 looks up at the 3 startled sea-gulls flapping seaward; P1 looks at Boat "12" flush in surf & freed blue drum!
        + look(2, b_pt(8.0, 6.5, -8.0), 0.4)
        + look(1, f"expr:{BT}.drum.global_position + Vector3(0.0, 0.40, 0.0)", 1.8)
        + [
            until(f"not {BT}._boat_tween_active", 3.0),
            wait(0.5),
        ],
        "expect": [
            {
                "name": "3 wave-timed heaves launched Boat 12 flush into surf, gulls scattered, 40 L drum free",
                "expr": (
                    f"{BT}.boat_heaves == 3 and {BT}.boat.is_done and "
                    f"boot.story.flags.has('drum_free') and {BT}.gulls_scattered and "
                    f"{BT}.dry_heave_fails == 0"
                ),
                "within": 55,
            }
        ],
    },
    {
        "name": "06_barrel_roll_smooth_ramp_to_van",
        "tspeed": 1,
        "max": 115,
        "do": [
            walk(2, w_pt(1902, 0, 589), 0.6, 8),
            walk(1, w_pt(1907.6, 0, 583.5), 0.45, 8),
        ]
        # Lift clear of the hull and pry beam before bowling down the open lane.
        + [walk(1, behind_drum_expr(1873, 585), 0.25, 8), wait(0.25)]
        + look(1, f"expr:{BT}.drum.global_position + Vector3(0, 0.4, 0)")
        + [tap("E"), until(f"p1().held == {BT}.drum", 1.5)]
        + look(1, w_pt(1873, 0.35, 585))
        + [walk(1, w_pt(1901.5, 0, 585), 0.25, 12), wait(0.4),
           tap("E"), until("p1().held == null", 1.5), wait(0.8)]
        # Call Naresh after passing him, so he follows behind the drum and can be heard at the van.
        + [{"do": "job", "who": 1, "at": "expr:boot.naresh.global_position + Vector3(0, 1, 0)", "job": "follow"},
           until("boot.naresh.leader == p1()", 2)]
        + roll_shove(1873, 585, p2_side=[down("W"), walk(2, w_pt(1870, 0, 589), 0.7, 16), up("W")]
                     + look(2, w_pt(1874, 0.3, 585)))
        + roll_shove(1837.18, 593.25, p2_side=[down("W"), walk(2, w_pt(1847, 0, 596), 0.7, 16), up("W")]
                     + look(2, w_pt(1838, 2.2, 592)))
        + [until(f"not {BT}.drum.rolling", 8.0),
           {"do": "call", "fn": "log_line", "args": [f"expr:'DRUM END ' + str({BT}.drum.global_position) + ' cap ' + str(camper().filler_point()) + ' hits ' + str({BT}.drum.bowl_hits)"]},
           walk(1, w_pt(1842, 0, 594.8), 0.6, 16),
           walk(1, w_pt(1836.5, 0, 594.8), 0.5, 8)],
        "expect": [
            {
                "name": "40 L fuel drum barrel-rolled up to van left fuel side (within 2.6 m of FuelInlet)",
                "expr": (
                    f"Vector2({BT}.drum.global_position.x - camper().filler_point().x, "
                    f"{BT}.drum.global_position.z - camper().filler_point().z).length() <= 2.55 and {BT}.drum.bowl_hits == 0"
                ),
                "within": 2,
            }
        ],
    },
    {
        "name": "07_pour_fuel_and_storm",
        "tspeed": 1,
        "max": 45,
        "do": [
            # P1 steps to the van's left fuel filler cap; P2 frames the Five Roses to the SE!
            walk(1, "expr:camper().filler_stand()", 0.45, 12),
        ]
        + look(1, "expr:camper().filler_point()", 0.35)
        + look(2, f"expr:{RO}.centre + Vector3(0, 10, 0)", 0.25)
        + [
            # P1 holds E (~4.1 s) pouring >= 20 L from the nearby rolled fuel drum into the van tank
            until("boot.naresh.global_position.distance_to(p1().global_position) < 38", 8),
            down("E"),
            until(f"{BT}.boat_van_fuelled and camper().fuel >= 34.0", 9.0),
            up("E"),
            wait(0.35),
        ]
        # P1 turns inland toward the black storm cloud wall & lightning; P2 watches the Five Roses sink into the sand!
        + look(1, f"expr:{SF}.root.global_position + Vector3(0, 105, 0)", 0.3)
        + look(2, f"expr:{RO}.centre + Vector3(0, 10, 0)", 0.3)
        + [
            until(f"{SF}.started and boot.story.current()['id'] == 'storm'", 6.0),
            # Hold 4.0 s so black storm clouds, lightning, thunder, sinking Five Roses & Naresh's north line play cleanly!
            wait(4.0),
        ],
        "expect": [
            {
                "name": "van fuelled >= 34 L, storm broke over hills, Five Roses sinking, story -> storm",
                "expr": (
                    f"{BT}.boat_van_fuelled and camper().fuel >= 34.0 and "
                    f"{SF}.started and boot.story.current()['id'] == 'storm' and "
                    f"{RO}.phase in ['sinking', 'gone'] and {SF}.flashes > 0 and "
                    "boot.naresh.said_since('we should go north', 0)"
                ),
                "within": 40,
            }
        ],
    },
]

walk_def = {
    "name": "boat11",
    "tspeed": 1,
    "setup": [{"do": "call", "fn": "p2_pad", "args": []}],
    "steps": steps,
}

out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "boat11.json")
with open(out, "w", encoding="utf-8") as f:
    json.dump(walk_def, f, indent=1)
print(out, len(steps), "steps")
