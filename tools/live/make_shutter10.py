"""#10, "The store shutter" ("Chai for the Shutter") at Bessi Stores:
Clean real-input split-screen co-op walkthrough (Job 4):
  python tools/live/make_shutter10.py -> tools/live/shutter10.json
  trial:  sh tools/play_walk.sh shutter10 --fresh
  record: sh tools/record_walk.sh shutter10 --fresh

Players: Split-screen (boot._on_joy_changed(0, true)), P1 = Keyboard + Mouse,
P2 = Gamepad 0.
Clean run ONLY (zero deliberate mistakes); 100% real keyboard & gamepad inputs
after F1 -> Puzzles -> The store shutter (zero teleports).
"""
import json
import os


def wait(s):
    return {"do": "wait", "s": s}


def look(who, to, s=0.3):
    return [{"do": "look", "who": who, "at": to}, wait(s)]


def walk(who, to, arrive=0.45, mx=20):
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


BT = "get_tree().get_first_node_in_group('bessi_tasks')"


def st_pt(x, y, z):
    return f"expr:{BT}.store.global_position + Vector3({x}, {y}, {z})"


def ing(name, dy=0.14):
    return f"expr:{BT}.ingredient_nodes['{name}'].global_position + Vector3(0.08, {dy}, 0)"


steps = [
    {
        "name": "01_arrive_and_hold",
        "tspeed": 1,
        "max": 45,
        "do": [
            {"do": "menu", "tab": "Puzzles", "row": "The store shutter"},
            wait(0.8),
        ]
        # Brief arrival look across Bessi Stores signboard, shutter & bolted chain pulley
        + look(1, st_pt(3.5, 2.65, -1.10), 1.2)
        + look(2, st_pt(3.4, 1.40, 0.50), 1.2)
        + [
            # P1 steps up slightly toward the shutter doorway (clear of Naresh's path)
            walk(1, st_pt(6.00, 0.0, -1.75), 0.45, 12),
        ]
        + look(1, "expr:" + BT + ".handle.global_position + Vector3(0.10, 0.10, 0)", 0.55)
        + [
            # Command Naresh to hold the chain pulley (V wheel -> Hold)
            {"do": "job", "who": 1, "at": "expr:" + BT + ".handle.global_position + Vector3(0.10, 0.10, 0)", "job": "hold"},
            # P2 frames Naresh walking to the chain pulley & lifting the shutter
        ]
        + look(2, "expr:" + BT + ".handle.global_position + Vector3(0.10, 0.35, -0.40)", 0.35)
        + look(1, st_pt(3.30, 1.35, -0.45), 0.3)
        + [
            until(f"{BT}.handle.amount >= 0.99", 18.0),
            wait(1.4),
        ],
        "expect": [
            {
                "name": "Naresh holding chain pulley with shutter at crouch height",
                "expr": f"{BT}.handle.amount >= 0.99 and {BT}.shutter.position.y >= 1.20 and {BT}.shutter.position.y <= 1.40",
                "within": 40,
            }
        ],
    },
    {
        "name": "02_crouch_in_and_shut_in",
        "tspeed": 1,
        "max": 45,
        "do": [
            # Both players line up cleanly on two parallel lanes in front of the shutter doorway (z = -1.80 & -0.85)
            walk(2, st_pt(5.35, 0.0, -0.85), 0.35, 12),
            walk(1, st_pt(5.35, 0.0, -1.80), 0.35, 12),
        ]
        # Aim straight -X into Bessi Stores along parallel lanes
        + look(1, st_pt(-2.5, 0.95, -1.80), 0.3)
        + look(2, st_pt(-2.5, 0.95, -0.85), 0.3)
        + [
            # Both crouch (CTRL + pad B) and duck under the shutter simultaneously!
            down("CTRL"),
            pad_down("B"),
            wait(0.4),
            down("W"),
            pad_axis("LY", -1.0),
            until(
                f"{BT}.inside(p1()) and {BT}.inside(p2()) and "
                f"p1().global_position.x < {BT}.store.global_position.x + 1.0 and "
                f"p2().global_position.x < {BT}.store.global_position.x + 1.0",
                8.0,
            ),
            up("W"),
            pad_axis("LY", 0.0),
            wait(0.2),
            # Stand up inside Bessi Stores
            up("CTRL"),
            pad_up("B"),
            wait(0.4),
        ]
        # Look around at the Battery Crate & back toward the shutter while Naresh slips & shuts them in
        + look(1, "expr:" + BT + ".box.global_position + Vector3(0, 0.35, 0)", 0.7)
        + look(2, st_pt(3.30, 1.35, -1.25), 0.6)
        + [
            until(f"boot.story.flags.has('n1_slip') and {BT}.handle.amount <= 0.02", 8.0),
        ]
        # Turn toward the barred serving window as Naresh calls out his chai order
        + look(1, "expr:" + BT + ".tea_window.global_position", 0.45)
        + look(2, "expr:" + BT + ".tea_window.global_position", 0.45)
        + [
            until(f"boot.naresh.global_position.distance_to(boot.builder.poi['store_window_out']) < 1.2", 10.0),
            wait(1.6),
        ],
        "expect": [
            {
                "name": "both crouched inside, shutter slammed shut, Naresh at barred window",
                "expr": (
                    f"{BT}.inside(p1()) and {BT}.inside(p2()) and "
                    f"boot.story.flags.has('n1_slip') and {BT}.tea_phase == 'need_tea' and "
                    f"{BT}.handle.amount <= 0.02 and not p1().crouching and not p2().crouching"
                ),
                "within": 40,
            }
        ],
    },
    {
        "name": "03_coop_chai_brewing",
        "tspeed": 1,
        "max": 85,
        "do": [
            # P1 switches on torch (F) and walks to wall Chai Recipe Card; P2 walks to Naresh's IOU note & window
            tap("F"),
            walk(1, st_pt(0.10, 0.0, 2.25), 0.35, 12),
            walk(2, st_pt(1.05, 0.0, 2.40), 0.35, 12),
        ]
        + look(1, "expr:" + BT + ".recipe_card.global_position", 0.45)
        + look(2, "expr:" + BT + ".iou_note.global_position", 0.45)
        + [
            # Both read shop clues side-by-side in split-screen!
            tap("E"),
            pad("X"),
            wait(2.2),
        ]
        # P2 turns to barred serving window, checks Naresh's order (X), and switches on torch (Y)
        + look(2, "expr:" + BT + ".tea_window.global_position", 0.4)
        + [
            pad("X"),
            wait(1.6),
            pad("Y"),
            # P1 starts base recipe on lower shelf: 2 Water
            walk(1, st_pt(-1.55, 0.0, 0.72), 0.35, 12),
        ]
        + look(1, ing("water", 0.17), 0.4)
        + [
            tap("E"),
            wait(0.6),
            tap("E"),
            wait(0.55),
            # P1 moves south to 2 Assam Tea while P2 heads toward Sugar on upper shelf
            walk(1, st_pt(-1.55, 0.0, 1.75), 0.35, 12),
            walk(2, st_pt(-1.55, 0.0, 0.70), 0.35, 14),
        ]
        + look(1, ing("tea", 0.15), 0.35)
        + look(2, ing("sugar", 0.12), 0.35)
        + [
            # Both scoop side-by-side: P1 adds 2 Assam Tea, P2 adds 2 Sugar!
            tap("E"),
            pad("X"),
            wait(0.65),
            tap("E"),
            pad("X"),
            wait(0.55),
        ]
        # P2 glances at the look-alike SALT jar and carefully skips it
        + look(2, ing("salt", 0.12), 0.8)
        + [
            # P1 moves south to 2 Milk
            walk(1, st_pt(-1.55, 0.0, 2.68), 0.35, 12),
        ]
        + look(1, ing("milk", 0.16), 0.4)
        + [
            tap("E"),
            wait(0.6),
            tap("E"),
            wait(0.55),
            # P1 heads east to the stove while P2 steps past Salt to Ginger
            walk(1, st_pt(0.95, 0.0, 1.25), 0.35, 14),
            walk(2, st_pt(-1.55, 0.0, 2.22), 0.35, 12),
        ]
        + look(2, ing("ginger", 0.11), 0.4)
        + [
            # P2 adds 1 pinch of Ginger (skipping Chilli!)
            pad("X"),
            wait(0.65),
        ]
        + look(2, ing("chilli", 0.11), 0.75)
        + [
            # P2 walks back to the counter aisle to watch the pot boil & Naresh through the window
            walk(2, st_pt(0.75, 0.0, 1.90), 0.35, 14),
        ]
        + look(2, "expr:" + BT + ".tea_pot.global_position + Vector3(0, 0.18, 0)", 0.35)
        + look(1, "expr:" + BT + ".tea_stove.global_position + Vector3(-0.04, 0.09, -0.26)", 0.35),
        "expect": [
            {
                "name": "exact chai recipe split across P1 & P2 in pot (2W, 2T, 2M, 2S, 1G, 0 salt/chilli)",
                "expr": (
                    f"{BT}.pot_counts['water'] == 2 and {BT}.pot_counts['tea'] == 2 and "
                    f"{BT}.pot_counts['milk'] == 2 and {BT}.pot_counts['sugar'] == 2 and "
                    f"{BT}.pot_counts['ginger'] == 1 and {BT}.pot_counts['salt'] == 0 and "
                    f"{BT}.pot_counts['chilli'] == 0 and {BT}.tea_boil_state == 'raw' and "
                    f"p1().flashlight.visible and p2().flashlight.visible"
                ),
                "within": 80,
            }
        ],
    },
    {
        "name": "04_boil_chai_on_stove",
        "tspeed": 1,
        "max": 35,
        "do": [
            # P1 turns the stove ON (E) — orange flame ring & firelight glow under the pot!
            tap("E"),
            wait(0.45),
        ]
        # Both admire the gleaming golden-brown chai & rising steam puffs while it heats up
        + look(1, "expr:" + BT + ".tea_pot.global_position + Vector3(0, 0.15, 0)", 0.4)
        + look(2, "expr:" + BT + ".tea_pot.global_position + Vector3(0, 0.18, 0)", 0.4)
        + [
            until(f"{BT}.tea_boil_state == 'ready'", 8.0),
            # Hold briefly so the steaming-hot alert & rising steam are unmistakable before switching off
            wait(1.4),
        ]
        # P1 aims cleanly at the red stove control deck & turns the stove OFF before boil-over!
        + look(1, "expr:" + BT + ".tea_stove.global_position + Vector3(-0.04, 0.09, -0.26)", 0.35)
        + [
            tap("E"),
            wait(1.1),
        ],
        "expect": [
            {
                "name": "chai boiled steaming hot and stove turned off cleanly before boil-over",
                "expr": f"{BT}.tea_boil_state == 'ready' and not {BT}.stove_on and {BT}.boil_overs == 0",
                "within": 30,
            }
        ],
    },
    {
        "name": "05_pour_serve_and_full_lift",
        "tspeed": 1,
        "max": 50,
        "do": [
            # P2 steps back slightly to frame both P1 serving and the shutter behind
            walk(2, st_pt(0.45, 0.0, 1.25), 0.35, 10),
            # P1 steps south beside the ceramic cup tray and pours a steaming cup of chai
            walk(1, st_pt(1.10, 0.0, 2.25), 0.35, 10),
        ]
        + look(2, "expr:" + BT + ".tea_window.global_position", 0.3)
        + look(1, "expr:" + BT + ".tea_cups.global_position + Vector3(0, 0.08, 0)", 0.45)
        + [
            tap("E"),
            wait(0.9),
        ]
        # P1 aims straight through the barred serving window at Naresh and serves the cup!
        + look(1, "expr:" + BT + ".tea_window.global_position", 0.6)
        + [
            tap("E"),
            until(f"{BT}.tea_phase == 'tasting'", 3.0),
            # Watch Naresh raise the cup, sip (1.4 s), and cheer!
            until(f"{BT}.tea_phase == 'done' and boot.story.flags.has('n1_tea_done')", 5.0),
            wait(1.4),
        ]
        # Both turn north-east toward the shutter to watch Naresh haul it all the way up to 2.25 m!
        + look(1, st_pt(3.30, 1.75, -1.25), 0.35)
        + look(2, st_pt(3.30, 1.75, -1.10), 0.35)
        + [
            until(f"{BT}.handle.amount >= 0.99 and {BT}.shutter.position.y >= 2.15", 16.0),
            wait(1.5),
        ],
        "expect": [
            {
                "name": "perfect chai served, Naresh cheered & hauled shutter to full standing height",
                "expr": (
                    f"{BT}.tea_phase == 'done' and {BT}.last_tea_verdict == 'perfect' and "
                    f"boot.story.flags.has('n1_tea_done') and {BT}.handle.amount >= 0.99 and "
                    f"{BT}.shutter.position.y >= 2.15"
                ),
                "within": 45,
            }
        ],
    },
    {
        "name": "06_coop_carry_out_and_unpack",
        "tspeed": 1,
        "max": 60,
        "do": [
            # Both players walk to opposite north (-Z) and south (+Z) sides of the BatteryBox on StockPallet
            walk(1, st_pt(-0.40, 0.0, -2.15), 0.4, 12),
            walk(1, st_pt(-1.90, 0.0, -2.15), 0.3, 12),
            walk(2, st_pt(-0.40, 0.0, -0.55), 0.4, 12),
            walk(2, st_pt(-1.90, 0.0, -0.55), 0.3, 12),
        ]
        # Both look at the heavy BatteryBox and grab it together (E & pad X)
        + look(1, "expr:" + BT + ".box.global_position + Vector3(0, 0.25, 0)", 0.4)
        + look(2, "expr:" + BT + ".box.global_position + Vector3(0, 0.25, 0)", 0.4)
        + [
            tap("E"),
            pad("X"),
            until(f"{BT}.box.holders.size() == 2", 3.0),
            wait(0.6),
        ]
        # Both align strictly parallel straight +X through the wide-open 2.25 m doorway!
        + look(1, st_pt(12.0, 1.35, -2.15), 0.35)
        + look(2, st_pt(12.0, 1.35, -0.55), 0.35)
        + [
            # Walk upright TOGETHER straight out through the full-height doorway onto the open promenade (clear of awning post at x=5.07)
            down("W"),
            pad_axis("LY", -1.0),
            until(
                f"p1().global_position.x >= {BT}.store.global_position.x + 7.15 and "
                f"p2().global_position.x >= {BT}.store.global_position.x + 7.15",
                14.0,
            ),
            up("W"),
            pad_axis("LY", 0.0),
            wait(0.3),
        ]
        # Both turn north (-Z) together toward BatteryBench (x_local = +6.20, z_local = -4.05) along parallel x ~ +7.2
        + look(1, st_pt(7.20, 1.25, -12.0), 0.3)
        + look(2, st_pt(7.20, 1.25, -12.0), 0.3)
        + [
            # Carry crate right up beside the outside Loading Bench -> auto-unpacks & snaps open!
            down("W"),
            pad_axis("LY", -1.0),
            until("boot.story.flags.has('batteries_got')", 10.0),
            up("W"),
            pad_axis("LY", 0.0),
            wait(0.25),
            # Both step neatly to clear side-by-side viewpoints facing the unpacked battery crate & Naresh
            walk(1, st_pt(7.55, 0.0, -4.55), 0.35, 10),
            walk(2, st_pt(7.90, 0.0, -3.20), 0.35, 10),
        ]
        # Turn to admire the unpacked crate with 6 gleaming D-cell batteries & Naresh joining them
        + look(1, "expr:" + BT + ".battery_bench.global_position + Vector3(0, 0.95, 0)", 0.35)
        + look(2, "expr:" + BT + ".battery_bench.global_position + Vector3(0, 0.95, 0)", 0.35)
        + [
            until("boot.story.current()['id'] == 'drum'", 3.0),
            wait(3.0),
        ],
        "expect": [
            {
                "name": "battery crate carried upright out & unpacked on bench, torches refilled (~600 s), story -> drum",
                "expr": (
                    f"boot.story.flags.has('batteries_got') and {BT}.box.freeze and "
                    f"p1().flashlight_seconds >= 580.0 and p2().flashlight_seconds >= 580.0 and "
                    f"boot.story.current()['id'] == 'drum'"
                ),
                "within": 55,
            }
        ],
    },
]

walk_def = {
    "name": "shutter10",
    "tspeed": 1,
    "setup": [{"do": "eval", "expr": "boot._on_joy_changed(0, true)"}],
    "steps": steps,
}

out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "shutter10.json")
with open(out, "w", encoding="utf-8") as f:
    json.dump(walk_def, f, indent=1)
print(out, len(steps), "steps")
