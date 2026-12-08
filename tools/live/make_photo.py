"""#8, "The photo" at Bessi beach (notes/photo/job5_walk_and_video.md):
Clean real-input co-op walkthrough:
  python tools/live/make_photo.py -> tools/live/photo.json
  trial:  tools/play_walk.sh photo --fresh
  record: tools/record_walk.sh photo --fresh

Players: Split-screen (boot._on_joy_changed(0, true)), P1 = Keyboard + Mouse
(scout + stand-in), P2 = Gamepad 0 (photo holder + photographer).
Real inputs only — zero teleports after F1 -> Puzzles -> The photo.
"""
import json
import os


def wait(s):
    return {"do": "wait", "s": s}


def look(who, to, s=0.3):
    return [{"do": "look", "who": who, "at": to}, wait(s)]


def walk(who, to, arrive=0.8, mx=30):
    return {"do": "walk", "who": who, "to": to, "arrive": arrive, "max": mx}


def tap(key):
    return {"do": "tap", "key": key}


def down(key):
    return {"do": "down", "key": key}


def up(key):
    return {"do": "up", "key": key}


def pad(btn, s=None):
    return {"do": "pad_hold", "btn": btn, "s": s} if s else {"do": "pad_tap", "btn": btn}


def pad_down(btn):
    return {"do": "pad_down", "btn": btn}


def pad_up(btn):
    return {"do": "pad_up", "btn": btn}


def pad_axis(axis, v):
    return {"do": "pad_axis", "axis": axis, "v": v}


def until(expr, mx):
    return {"do": "until", "expr": expr, "max": mx}


BESSI = "get_tree().get_first_node_in_group('bessi')"
ROSES = "get_tree().get_first_node_in_group('roses')"
PHOTO_AIM = "expr:" + BESSI + ".photo_xf.origin - " + BESSI + ".photo_xf.basis.z * 35.0"

steps = [
    {
        "name": "01_arrive_and_zoom",
        "tspeed": 1,
        "max": 40,
        "do": [
            {"do": "menu", "tab": "Puzzles", "row": "The photo"},
            wait(0.8),
        ]
        + look(1, "expr:boot.world.find_child('PromenadeSign', true, false).global_position + Vector3(0, 1.72, 0)", 0.9)
        + look(2, "poi:bessi_van_park", 0.9)
        + look(1, [1869.0, 2.8, 790.0], 0.2)
        + look(2, [1872.0, 2.8, 790.0], 0.2)
        + [
            until("boot.story.flags.has('photo_sent') and boot.story.photo_texture != null", 12.0),
            wait(0.8),
            # P2 opens phone -> Messages (16%) -> Photo Zoom (RB x3) -> back -> close
            pad("RIGHT"),
            wait(1.8),
            pad("X"),
            wait(0.4),
            pad("RB"),
            wait(0.3),
            pad("RB"),
            wait(0.3),
            pad("RB"),
            wait(1.6),
            pad("X"),
            wait(0.5),
            pad("RIGHT"),
            wait(0.4),
        ],
        "expect": [
            {
                "name": "photo arrived and inspected cleanly",
                "expr": "boot.story.current()['id'] == 'photo' and boot.story.flags.has('photo_sent') and not p2().phone_open and p2().phone_battery > 0.14",
                "within": 35,
            }
        ],
    },
    {
        "name": "02_radio_stall_note",
        "tspeed": 1,
        "max": 45,
        "do": [
            # Both walk north along the clear promenade centerline to Radio Chai Stall (z = 805)
            down("SHIFT"),
            walk(1, [1868.8, 0.0, 830.0], 0.9, 18),
            walk(1, [1868.8, 0.0, 805.0], 0.8, 18),
            up("SHIFT"),
            walk(1, "poi:radio_stall", 0.5, 12),
            pad_down("L3"),
            walk(2, [1871.5, 0.0, 830.0], 0.9, 18),
            walk(2, [1871.5, 0.0, 805.0], 0.8, 18),
            pad_up("L3"),
        ]
        + look(2, "expr:boot.world.find_child('NareshNote_bessi_radio_chai', true, false).global_position + Vector3(0, 0.4, 0)", 0.25)
        + look(1, "expr:boot.world.find_child('NareshNote_bessi_radio_chai', true, false).global_position", 0.35)
        + [
            tap("E"),
            wait(2.8),
        ]
        # Pitch P1 level looking north along the promenade before walking on
        + look(1, [1874.0, 2.8, 760.0], 0.25),
        "expect": [
            {
                "name": "Naresh's radio stall note read",
                "expr": "note_read('bessi_radio_chai')",
                "within": 40,
            }
        ],
    },
    {
        "name": "03_walk_north_and_scout_clues",
        "tspeed": 2,
        "max": 120,
        "do": [
            # P2 jogs north along the curved promenade centerline to the stone ledge area (z = 625)
            pad_down("L3"),
            walk(2, [1876.5, 0.0, 750.0], 1.2, 25),
            walk(2, [1880.5, 0.0, 700.0], 1.2, 25),
            walk(2, [1876.5, 0.0, 660.0], 1.2, 25),
            walk(2, [1874.5, 0.0, 633.0], 1.0, 20),
            pad_up("L3"),
            walk(2, [1874.8, 0.0, 625.0], 0.6, 12),
        ]
        + look(2, "poi:photo_ledge", 0.25)
        + [
            # P1 jogs north past Decoy 1 ("ICE / SODA"), exits via the z=633 kerb-gap stone ramp onto sand
            down("SHIFT"),
            walk(1, [1871.0, 0.0, 802.0], 1.0, 10),
            walk(1, [1876.5, 0.0, 750.0], 1.2, 25),
            walk(1, [1880.5, 0.0, 700.0], 1.2, 25),
            walk(1, [1876.5, 0.0, 660.0], 1.2, 25),
            walk(1, [1875.5, 0.0, 633.0], 0.9, 20),
            up("SHIFT"),
            # Walk down the z=633 kerb-gap access ramp cleanly onto the sand (clear of naresh_photo_spot)
            walk(1, [1882.5, 0.0, 633.0], 0.8, 15),
            # Approach TRUE teal kiosk's fallen "SUNSET CHAI" signboard
            walk(1, [1891.6, 0.0, 618.4], 0.5, 22),
        ]
        + look(1, "expr:boot.world.find_child('FallenSignArea', true, false).global_position", 0.35)
        + [
            tap("E"),
            wait(2.0),
        ]
        # Pitch level toward Boat "07" and walk out to inspect & tag it
        + look(1, [1909.2, 2.2, 598.4], 0.25)
        + [
            walk(1, [1909.2, 0.0, 598.4], 0.6, 25),
        ]
        + look(1, "expr:boot.world.find_child('MastBoat', true, false).get_node('BoatArea').global_position", 0.35)
        + [
            tap("E"),
            wait(1.8),
            tap("T"),
            wait(0.6),
        ]
        # Pitch level back toward the north side of TRUE Kiosk
        + look(1, [1893.0, 2.2, 608.5], 0.25),
        "expect": [
            {
                "name": "P2 at ledge approach, P1 at Boat 07",
                "expr": "p1().global_position.distance_to(boot.builder.poi['mast_boat']) < 5.0 and p2().global_position.distance_to(boot.builder.poi['photo_ledge']) < 5.0",
                "within": 115,
            }
        ],
    },
    {
        "name": "04_ledge_viewfinder_and_pose",
        "tspeed": 1,
        "max": 60,
        "do": [
            # P2 walks to the inland StepStone and hops smoothly onto StepStone then CameraLedge
            walk(2, [1875.55, 0.0, 625.0], 0.25, 10),
        ]
        + look(2, "expr:boot.builder.poi['photo_ledge'] + Vector3(1.5, 0.9, 0.0)", 0.2)
        + [
            pad_axis("LY", -0.60),
            pad("A"),
            wait(0.32),
            pad_axis("LY", 0.0),
            wait(0.18),
            pad_axis("LY", -0.60),
            pad("A"),
            wait(0.32),
            pad_axis("LY", 0.0),
            wait(0.22),
            walk(2, "poi:photo_ledge", 0.30, 8),
        ]
        # P2 aims along photo_xf, opens phone -> Camera Viewfinder -> aligns BOTH pairs crisply
        + look(2, PHOTO_AIM, 0.25)
        + [
            pad("RIGHT"),
            wait(0.45),
            pad_axis("LT", 1.0),
            wait(0.15),
            pad_axis("LT", 0.0),
            wait(0.35),
        ]
        + look(2, PHOTO_AIM, 0.45)
        + [
            # P1 walks cleanly around the north side of TRUE Kiosk to staging point just outside BUTTON_RADIUS
            down("SHIFT"),
            walk(1, [1893.0, 0.0, 608.5], 0.9, 18),
            up("SHIFT"),
            walk(1, [1882.2, 0.0, 620.0], 0.45, 15),
        ]
        + look(1, "poi:photo_ledge", 0.3),
        "expect": [
            {
                "name": "P2 perched on ledge with aligned viewfinder, P1 staged for pose",
                "expr": (
                    "p2().phone_open and p2().phone_mode == 'camera' and "
                    + BESSI + ".evaluate_shot(p2())['on_ledge'] and "
                    + BESSI + ".evaluate_shot(p2())['far_aligned'] and "
                    + BESSI + ".evaluate_shot(p2())['cross_aligned'] and "
                    + BESSI + ".evaluate_shot(p2())['facing_ok'] and "
                    + "not " + BESSI + ".button_clicked"
                ),
                "within": 55,
            }
        ],
    },
    {
        "name": "05_match_snap_button_and_smoke",
        "tspeed": 1,
        "max": 45,
        "do": [
            # P1 steps onto naresh_photo_spot and faces P2 on the ledge
            walk(1, "poi:naresh_photo_spot", 0.35, 10),
        ]
        + look(1, "expr:p2().head.global_position", 0.15)
        + [
            # P2 immediately snaps the matching photo BEFORE the 2.0s buried button fires (16% -> 12%)
            pad("X"),
            # Let viewer see "YOUR PHOTO" | "NARESH'S PHOTO" side-by-side review cleanly, then lower phone
            # just before the 2.0s buried stone button clicks so the sand dust puff is 100% unobstructed!
            wait(1.30),
            pad("RIGHT"),
            until(BESSI + ".button_clicked and boot.story.flags.has('photo_spot')", 4.5),
            wait(2.2),
        ]
        # Both turn east toward the sea and watch the white smoke bank roll in toward the dune
        + look(1, "expr:" + ROSES + "._sea_at + Vector3(0, 3.0, 0)", 0.2)
        + look(2, "expr:" + ROSES + "._sea_at + Vector3(0, 3.0, 0)", 0.2)
        + [
            until(ROSES + ".phase in ['smoke', 'rising', 'up']", 12.0),
            wait(4.5),
        ],
        "expect": [
            {
                "name": "match snapped, buried button clicked, Five Roses smoke rolling in",
                "expr": (
                    "boot.story.flags.has('photo_spot') and "
                    + BESSI + ".button_clicked and "
                    + BESSI + ".last_snap_eval.get('all_match', false) and "
                    + "boot.story.current()['id'] == 'roses' and "
                    + ROSES + ".phase in ['smoke', 'rising', 'up'] and "
                    + "p2().photo_gallery.size() >= 1"
                ),
                "within": 40,
            }
        ],
    },
]

walk_def = {
    "name": "photo",
    "tspeed": 1,
    "setup": [{"do": "eval", "expr": "boot._on_joy_changed(0, true)"}],
    "steps": steps,
}
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "photo.json")
with open(out, "w", encoding="utf-8") as f:
    json.dump(walk_def, f, indent=1)
print(out, len(steps), "steps")
