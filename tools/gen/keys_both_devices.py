"""One-off (2026-12-01, trial 3 bug "map E shown to the pad player"): game text that names a keyboard key
also names the pad button, in the game's own style "(Ctrl / B)". Each replacement must match the expected
number of times, else nothing is written. Run from the repo root: python tools/gen/keys_both_devices.py"""
import pathlib, sys

R = pathlib.Path(__file__).resolve().parents[2] / "FindingNaresh" / "scripts"
EDITS = {
    "story/Story.gd": [
        ('["Read the message from Naresh\'s mother (P)", "The phone', '["Read the message from Naresh\'s mother (P / D-pad right)", "The phone', 1),
        ('["Read the message from Naresh\'s mother (P)", "P or', '["Read the message from Naresh\'s mother (P / D-pad right)", "P or', 1),
        ("X starts the engine; release", "X / D-pad up starts the engine; release", 1),
        ("Hold E at the working pump, then hold E at the van's filler.", "Hold E / X at the working pump, then at the van's filler.", 1),
        ("hold E on the nuts", "hold E / X on the nuts", 1),
        ("Carry each to the rear rack and press E.", "Carry each to the rear rack and press E / X.", 1),
        ("Open the kitchen drawer with E, carry the batteries and press F.", "Open the kitchen drawer with E / X, carry the batteries and press F / Y.", 1),
        ("hold E to fill it", "hold E / X to fill it", 1),
        ("Look at the paper on the crate and press E.", "Look at the paper on the crate and press E / X.", 1),
        ("Pick it up (E), carry it to the back of the van and stow it on the rack (E).", "Pick it up (E / X), carry it to the back of the van and stow it on the rack (E / X).", 1),
        ("X starts the engine, W to go.", "X / D-pad up starts the engine, W / RT to go.", 1),
        ("Head-butt them back (G).", "Head-butt them back (G / RB).", 1),
        ("One holds the lever (E)", "One holds the lever (E / X)", 1),
        ("(E, then W)", "(E / X, then forward)", 1),
        ("(look at the top of the ladder, E, then S)", "(look at the top of the ladder, E / X, then back)", 1),
        ("your map (M) help", "your map (M / D-pad down) help", 1),
        ("hold E at the grille", "hold E / X at the grille", 1),
        ("hold E at a back corner", "hold E / X at a back corner", 1),
        ("one crouches on the crate (C)", "one crouches on the crate (Ctrl / B)", 1),
        ("opens it (M), moves", "opens it (M / D-pad down), moves", 1),
        ("Touch them (E) in the order", "Touch them (E / X) in the order", 1),
        ("what's there (E).", "what's there (E / X).", 1),
        ("(V on the handle:", "(V / D-pad up on the handle:", 1),
        ("you two (hold E) and Naresh (V on the boat:", "you two (hold E / X) and Naresh (V / D-pad up on the boat:", 1),
        ("or V on the van (Get in the back)", "or V / D-pad up on the van (Get in the back)", 1),
        ("(V on the ground far off", "(V / D-pad up on the ground far off", 1),
        ("hold E at the fuel filler", "hold E / X at the fuel filler", 1),
    ],
    "map/MapState.gd": [("Go and take it off them (E).", "Go and take it off them (E / X).", 1)],
    "vehicle/Camper.gd": [("(hold E at a back corner)", "(hold E / X at a back corner)", 1)],
    "puzzles/WindmillPower.gd": [
        ("stick it in (M, then click)", "stick it in (M / D-pad down, then click / A)", 1),
        ("Head-butt them back (G).", "Head-butt them back (G / RB).", 1),
    ],
    "puzzles/RampJump.gd": [("crouched by the crate (C)", "crouched by the crate (Ctrl / B)", 1)],
}

out = {}
bad = []
for rel, eds in EDITS.items():
    p = R / rel
    t = p.read_bytes().decode("utf-8")      # bytes: line endings kept as they are
    for old, new, n in eds:
        c = t.count(old)
        if c != n:
            bad.append(f"{rel}: {old!r} found {c}x, expected {n}")
        t = t.replace(old, new)
    out[p] = t
if bad:
    print("\n".join(bad))
    sys.exit(1)
for p, t in out.items():
    p.write_bytes(t.encode("utf-8"))
print(f"ok: {sum(len(e) for e in EDITS.values())} replacements in {len(EDITS)} files")
