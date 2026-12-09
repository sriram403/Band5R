"""#9, "The Five Roses" at Bessi beach (notes/roses_neon/job4_walk_and_video.md):
Clean real-input co-op walkthrough:
  python tools/live/make_roses.py -> tools/live/roses.json
  trial:  tools/play_walk.sh roses --fresh
  record: tools/record_walk.sh roses --fresh

Players: Split-screen (boot._on_joy_changed(0, true)), P1 = Keyboard + Mouse,
P2 = Gamepad 0.
Clean run ONLY (zero intentional mistakes); real inputs only — zero teleports
after F1 -> Puzzles -> The Five Roses.
"""
import json
import os


def wait(s):
    return {"do": "wait", "s": s}


def look(who, to, s=0.3):
    return [{"do": "look", "who": who, "at": to}, wait(s)]


def walk(who, to, arrive=0.7, mx=30):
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


def until(expr, mx):
    return {"do": "until", "expr": expr, "max": mx}


def mouse(btn, is_down):
    return {"do": "mouse", "btn": btn, "down": is_down}


ROSES = "get_tree().get_first_node_in_group('roses')"
EVID = "get_tree().get_first_node_in_group('evidence')"
STEPS_NODE = "boot.world.find_child('EastSteps', true, false)"
POST_NODE = "boot.world.find_child('DriftwoodPost', true, false)"

# Ring slots (Roses.SLOT_SYMBOL = ["ramp", "star", "windmill", "wave", "water"]):
#   0 = ramp (CRUSTED, order #3)
#   1 = star (order #5, Naresh's crimson bowl)
#   2 = windmill (order #1)
#   3 = wave (CRUSTED, order #4)
#   4 = water (order #2)
def seal(slot):
    return f"expr:{ROSES}.seal_positions[{slot}]"


def carving(slot, y=1.22):
    return f"expr:{ROSES}.carvings[{slot}].global_position + Vector3(0, {y}, 0)"


def centre_off(x, y, z):
    return f"expr:{ROSES}.centre + Vector3({x}, {y}, {z})"


def camp_pt(x, y, z):
    return f"expr:{EVID}.camp_root.transform * Vector3({x}, {y}, {z})"


def ev_item(name, y=0.25):
    return f"expr:{EVID}.camp_root.get_node('Evidence_{name}').global_position + Vector3(0, {y}, 0)"


steps = [
    {
        "name": "01_arrive_note_and_rise",
        "tspeed": 1,
        "max": 45,
        "do": [
            {"do": "menu", "tab": "Puzzles", "row": "The Five Roses"},
            wait(0.6),
            # P2 steps up the east stone steps onto the north plaza rim for a wide view of the rising roses
            walk(2, f"expr:{STEPS_NODE}.transform * Vector3(-1.8, 0.0, 2.5)", 0.7, 12),
        ]
        + look(2, centre_off(0.0, 12.0, 0.0), 0.25)
        + [
            # P1 steps cleanly around the foot of the east steps (clear of the north stone cheek)
            # to read Naresh's driftwood entrance note
            walk(1, f"expr:{STEPS_NODE}.transform * Vector3(-1.2, 0.0, -6.2)", 0.7, 12),
            walk(1, f"expr:{POST_NODE}.global_position + {POST_NODE}.global_transform.basis.z * 1.55", 0.5, 12),
        ]
        + look(1, "poi:roses_entry_note", 0.35)
        + [
            tap("E"),
            wait(2.4),
            # P1 returns smoothly up the east stone steps onto the south plaza rim beside P2
            walk(1, f"expr:{STEPS_NODE}.transform * Vector3(-1.2, 0.0, -6.2)", 0.7, 12),
            walk(1, f"expr:{STEPS_NODE}.transform * Vector3(1.6, 0.0, 2.5)", 0.7, 14),
        ]
        + look(1, centre_off(0.0, 12.0, 0.0), 0.25)
        + look(2, centre_off(0.0, 12.0, 0.0), 0.25)
        + [
            until(f"{ROSES}.phase == 'up'", 24.0),
            wait(1.6),
        ],
        "expect": [
            {
                "name": "entrance note read and all five roses risen through sea-smoke",
                "expr": f"note_read('roses_entry') and {ROSES}.phase == 'up' and boot.story.flags.has('roses_up')",
                "within": 40,
            }
        ],
    },
    {
        "name": "02_brush_sand_and_relay_1_2",
        "tspeed": 1,
        "max": 75,
        "do": [
            # P1 routes cleanly around the plaza center (clear of star plinth) to sand-crusted ramp seal (slot 0)
            down("SHIFT"),
            walk(1, centre_off(5.0, 0.0, -5.0), 1.0, 14),
            up("SHIFT"),
            walk(1, seal(0), 0.45, 16),
        ]
        + look(1, carving(0, 1.22), 0.3)
        + [
            # Brush coastal dune sand clean off the ramp carving (1.5 s hold)
            down("E"),
            wait(1.75),
            up("E"),
            wait(0.8),
            # P2 routes cleanly across the south side of the plaza to sand-crusted wave seal (slot 3)
            walk(2, centre_off(4.0, 0.0, 6.0), 1.2, 18),
            walk(2, seal(3), 0.45, 20),
        ]
        + look(2, carving(3, 1.22), 0.3)
        + [
            # Brush coastal dune sand clean off the wave carving (1.5 s hold)
            pad_down("X"),
            wait(1.75),
            pad_up("X"),
            wait(0.8),
            # P1 walks across open plaza onto Rose #1: windmill seal (slot 2)
            down("SHIFT"),
            walk(1, centre_off(5.5, 0.0, 4.0), 1.0, 14),
            up("SHIFT"),
            walk(1, seal(2), 0.45, 16),
        ]
        + look(1, carving(2, 1.22), 0.35)
        + [
            # Wake Rose 1 (windmill) — glowing crimson channel lights up; P1 stays planted on the seal!
            tap("E"),
            wait(1.2),
            # P2 walks from wave (slot 3) to adjacent Rose #2: water drop seal (slot 4)
            walk(2, seal(4), 0.45, 16),
        ]
        + look(2, carving(4, 1.22), 0.35)
        + [
            # Wake Rose 2 (water) — Rose 1 locks permanently!
            pad("X"),
            wait(1.2),
        ],
        "expect": [
            {
                "name": "both sand-crusted carvings brushed and Roses 1 & 2 awakened via Mist Relay",
                "expr": (
                    f"int(boot.story.flags.get('roses_open', 0)) == 2 and "
                    f"boot.story.flags.has('rose_brushed_ramp') and "
                    f"boot.story.flags.has('rose_brushed_wave') and "
                    f"{ROSES}.live_slot == 4"
                ),
                "within": 70,
            }
        ],
    },
    {
        "name": "03_whistle_and_relay_3_4_5",
        "tspeed": 1,
        "max": 75,
        "do": [
            # P1's windmill seal is now locked — step toward plaza center, whistle (Q) across the mist!
            walk(1, centre_off(5.0, 0.0, 6.0), 0.9, 12),
        ]
        + look(1, centre_off(-8.0, 2.2, -3.0), 0.25)
        + [
            tap("Q"),
            wait(0.85),
            # P1 hustles onto Rose #3: ramp seal (slot 0) well within P2's 22 s hold window
            down("SHIFT"),
            walk(1, seal(0), 0.55, 14),
            up("SHIFT"),
            walk(1, seal(0), 0.4, 8),
        ]
        + look(1, carving(0, 1.22), 0.3)
        + [
            # Wake Rose 3 (ramp) — Rose 2 (water) locks permanently!
            tap("E"),
            wait(1.1),
            # P2 walks from water (slot 4) back to adjacent Rose #4: wave seal (slot 3)
            walk(2, seal(3), 0.45, 16),
        ]
        + look(2, carving(3, 1.22), 0.3)
        + [
            # Wake Rose 4 (wave) — Rose 3 (ramp) locks permanently!
            pad("X"),
            wait(1.1),
            # P1 hustles from ramp (slot 0) to adjacent Rose #5: star seal (slot 1)
            down("SHIFT"),
            walk(1, seal(1), 0.55, 14),
            up("SHIFT"),
            walk(1, seal(1), 0.4, 8),
        ]
        + look(1, carving(1, 1.22), 0.3)
        + [
            # Wake Rose 5 (star) — all 5 roses lock and the 5th rose lowers into the crimson bowl!
            tap("E"),
            wait(0.4),
            # P1 backs ~6 m toward plaza center (outside MEET=7 m and clear of camp) and turns to watch the bowl unfold
            walk(1, centre_off(8.2, 0.0, -2.6), 0.7, 12),
        ]
        + look(1, f"expr:{ROSES}.naresh_seat + Vector3(0, 1.4, 0)", 0.25)
        + [
            # P2 walks slightly inward toward plaza center and turns to watch the 5th rose bowl reveal too
            walk(2, centre_off(-3.5, 0.0, 4.5), 0.9, 14),
        ]
        + look(2, f"expr:{ROSES}.naresh_seat + Vector3(0, 1.4, 0)", 0.25)
        + [
            until(f"{ROSES}.phase == 'done'", 14.0),
            wait(1.8),
        ],
        "expect": [
            {
                "name": "all 5 roses opened, 5th rose bowl lowered, Naresh seated cross-legged",
                "expr": (
                    f"{ROSES}.phase == 'done' and "
                    f"int(boot.story.flags.get('roses_open', 0)) == 5 and "
                    f"boot.naresh != null and boot.naresh.sitting and "
                    f"p1().whistle_count >= 1"
                ),
                "within": 70,
            }
        ],
    },
    {
        "name": "04_meet_naresh_and_camp",
        "tspeed": 1,
        "max": 75,
        "do": [
            # P2 moves closer on the south-west open plaza side for a clear panoramic view of camp & Naresh
            walk(2, camp_pt(-5.2, 0.0, -4.8), 0.8, 16),
        ]
        + look(2, f"expr:{ROSES}.naresh_seat + Vector3(0, 1.1, 0)", 0.2)
        + [
            # P1 walks cleanly around the open +X side of camp (clear of tripod & duffel) to greet Naresh
            # so Naresh walks straight across open stone to PackDuffel when packing starts
            walk(1, camp_pt(2.5, 0.0, -2.0), 0.7, 12),
            walk(1, camp_pt(2.4, 0.0, 1.2), 0.7, 12),
            walk(1, camp_pt(1.5, 0.0, 2.6), 0.6, 12),
        ]
        + look(1, f"expr:{ROSES}.naresh_seat + Vector3(0, 1.15, 0)", 0.3)
        + [
            # Naresh stands up ("You came! He said you would.") and walks off to pack at PackDuffel
            until("boot.story.flags.has('naresh_met')", 5.0),
            until("boot.story.flags.has('packing')", 8.0),
            wait(1.0),
            # P1 sweeps cleanly across the plaza-side (-Z) front of camp to inspect 3 items with zero backtracking
            # 1) Tripod camera with blinking red 10 s self-timer
            walk(1, camp_pt(2.35, 0.0, -1.35), 0.45, 12),
        ]
        + look(1, ev_item("camera", 0.95), 0.35)
        + [
            tap("E"),
            wait(2.4),
        ]
        # Level camera slightly before stepping beside spare sleeping bag
        + look(1, camp_pt(0.3, 1.1, -0.8), 0.2)
        + [
            # 2) Rolled green spare sleeping bag in translucent plastic with "NEW Rs 1499" tag
            walk(1, camp_pt(0.95, 0.0, -1.75), 0.4, 12),
        ]
        + look(1, ev_item("spare", 0.25), 0.35)
        + [
            tap("E"),
            wait(2.4),
        ]
        # Level camera before walking over to the open notebook
        + look(1, camp_pt(-0.3, 1.2, -2.5), 0.2)
        + [
            # 3) Open notebook ("~~I~~ we got to Bessi today...")
            walk(1, camp_pt(-0.45, 0.0, -2.55), 0.4, 12),
        ]
        + look(1, ev_item("notebook", 0.16), 0.35)
        + [
            tap("E"),
            wait(2.6),
            until("boot.story.flags.has('packed')", 8.0),
            wait(1.6),
        ]
        # Level P1 pitch toward Naresh before Step 5
        + look(1, "expr:boot.naresh.global_position + Vector3(0, 1.2, 0)", 0.25),
        "expect": [
            {
                "name": "Naresh met, 3 camp items inspected, Naresh finished packing",
                "expr": (
                    "boot.story.flags.has('naresh_met') and "
                    "boot.story.flags.has('packed') and "
                    "boot.story.flags.has('seen_spare') and "
                    "boot.story.flags.has('seen_camera') and "
                    "boot.story.flags.has('seen_notebook') and "
                    "boot.story.current()['id'] == 'batteries'"
                ),
                "within": 70,
            }
        ],
    },
    {
        "name": "05_camera_pose_and_footprints",
        "tspeed": 1,
        "max": 45,
        "do": [
            # P1 steps onto open flat stone on the +X/plaza side so Naresh walks cleanly clear of camp props
            walk(1, camp_pt(2.2, 0.0, -5.8), 0.5, 12),
        ]
        + look(1, "expr:boot.naresh.global_position + Vector3(0, 1.2, 0)", 0.25)
        + look(2, "expr:boot.naresh.global_position + Vector3(0, 1.15, 0)", 0.25)
        + [
            # Wait briefly until Naresh walks within ~5.5 m for a crisp portrait frame
            until("p1().global_position.distance_to(boot.naresh.global_position) < 6.2", 5.0),
            # Open phone -> Camera viewfinder (P, then RMB tap)
            tap("P"),
            wait(0.45),
            mouse("right", True),
            wait(0.12),
            mouse("right", False),
            wait(0.35),
        ]
        # Re-aim straight at Naresh's chest/head right before snapping
        + look(1, "expr:boot.naresh.global_position + Vector3(0, 1.15, 0)", 0.3)
        + [
            # Snap photo! Triggers Naresh's "Get both of us!" lean & outstretched-arm pose
            tap("E"),
            wait(0.85),
            # Lower phone so P1's unobstructed full view clearly shows Naresh holding his pose!
            tap("P"),
        ]
        + look(1, "expr:boot.naresh.global_position + Vector3(0, 1.10, 0)", 0.2)
        + look(2, "expr:boot.naresh.global_position + Vector3(0, 1.10, 0)", 0.2)
        + [
            wait(2.4),
            # Walk cleanly across the open plaza out to the east dune steps (clear of camp & plinths)
            down("SHIFT"),
            walk(1, camp_pt(-3.0, 0.0, -6.5), 1.0, 12),
            walk(1, f"expr:{STEPS_NODE}.transform * Vector3(0.4, 0.0, 2.0)", 0.9, 14),
            up("SHIFT"),
            walk(1, "poi:roses_entry", 0.55, 12),
        ]
        # Look down the cleared sandy footprint trail leading back toward Bessi beach
        + look(1, f"expr:{EVID}.print_points[int({EVID}.print_points.size() * 0.36)] + Vector3(0, 0.2, 0)", 0.35)
        + [
            walk(2, f"expr:{STEPS_NODE}.transform * Vector3(-1.4, 0.0, 1.4)", 0.7, 16),
        ]
        + look(2, f"expr:{EVID}.print_points[int({EVID}.print_points.size() * 0.36)] + Vector3(0, 0.2, 0)", 0.35)
        + [
            wait(2.4),
        ],
        "expect": [
            {
                "name": "Naresh camera pose triggered, photo saved, clean ending at east steps",
                "expr": "boot.naresh.last_pose_ms > 0 and p1().photo_gallery.size() >= 1",
                "within": 40,
            }
        ],
    },
]

walk_def = {
    "name": "roses",
    "tspeed": 1,
    "setup": [{"do": "eval", "expr": "boot._on_joy_changed(0, true)"}],
    "steps": steps,
}
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "roses.json")
with open(out, "w", encoding="utf-8") as f:
    json.dump(walk_def, f, indent=1)
print(out, len(steps), "steps")
