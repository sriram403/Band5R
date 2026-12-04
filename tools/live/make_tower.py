"""#7, the coast watchtower (notes/watchtower/spec.md section 5 + REVIEW AMENDMENTS 8 / 10, job 3's notes, the user's
job 4 decisions): the ONE clean walk, python tools/live/make_tower.py -> tools/live/tower.json;
trial: tools/play_walk.sh tower; record: tools/record_walk.sh tower --fresh.

P1 = keyboard + mouse (the map, never touches a box); P2 = the pad (the binoculars, the box). Real inputs throughout
(keys, pad, mouse, walking with W / the stick); the waits on the keeper read its round the way a peeking player does
(`tw_far_side()`, declared helpers, not hidden).

Declared (the only setup by code): step 1 puts the van 150 m back up Beach Road with both in and the engine on, so the
walk can arrive by driving in at 1x (amendment 10). Every placement after that is walked.

What changed from the spec's table (job 4, measured / built facts):
- The spec's B2 and A2 hides don't exist (amendment 3: five or six hides): way B is H2 -> B1 -> B3 -> the ramp's foot.
- The box gag is at B3 (the keeper's road-side leg passes it ~5 m off; B1 is 22 m from it: no gag there). P1 waits
  at B1 meanwhile (B3 lies in its K1 corner's sweep) and comes on once it has passed.
- S1 (box your partner) is NOT in this walk: amendment 8's "P1 never holds a box" and the dropped mistake clip leave no
  place for it (the wearer lifts the partner's box off and holds it). Proved in t_cw_partner; the user tries it.
- P2 can't peek or use the binoculars holding a box (PlayerRig), so before each "go" P2 sets the box down (a short
  toss at its feet behind the cover) and picks it up again after (amendment 8: put the box down before peeking).
"""
import json
import os


def wait(s):
    return {"do": "wait", "s": s}


def look(who, to, s=0.3):
    return [{"do": "look", "who": who, "at": to}, wait(s)]


def walk(who, to, arrive=0.6, mx=40):
    return {"do": "walk", "who": who, "to": to, "arrive": arrive, "max": mx}


def nav(who, to, arrive=0.6, mx=40, carry=False):
    """C1 (notes/adopt/build_C1.md): a leg routed on the tower patch's map (only exact ARRIVED passes: a contact, a
    stall or no path ends the step). carry=True: P2 holding the box, routed on the "carry" profile (the box's reach in
    front, measured from the game's hold point; F2 saw the body-wide route brush the barrel with the box)."""
    w = walk(who, to, arrive, mx)
    w["route"] = "nav"
    if carry:
        w["profile"] = "carry"
    return w


def call(fn, *args):
    return {"do": "call", "fn": fn, "args": list(args)}


def until(expr, mx):
    return {"do": "until", "expr": expr, "max": mx}


def pad(btn, s=None):
    return {"do": "pad_hold", "btn": btn, "s": s} if s else {"do": "pad_tap", "btn": btn}


def lt(v):
    """P2's left trigger (the binoculars, on foot). The walk tools count every LT as a pedal ("drives stay 1x"): the
    helper tw_lt presses the same real trigger and refuses if P2 is seated (then it would be one)."""
    return call("tw_lt", v)


def crouch_both():
    return [{"do": "down", "key": "CTRL"}, {"do": "pad_down", "btn": "B"}, wait(0.4)]


def stand_both():
    return [{"do": "up", "key": "CTRL"}, {"do": "pad_up", "btn": "B"}, wait(0.4)]


def p1_go_cue():
    """P1, crouched behind the cover, peeks (holds RMB) at the keeper: the visible "go" for P2."""
    return look(1, "expr:tw_kp_eye()", 0.2) + [{"do": "mouse", "btn": "right", "down": True}, wait(1.5),
                                                 {"do": "mouse", "btn": "right", "down": False}, wait(0.2)]


def p2_go_cue():
    """P2 sets the box down at its feet, peeks through the binoculars (holds LT) at the keeper: the "go" for P1."""
    return [call("tw_box_down", "p2"), wait(0.3)] + look(2, "expr:tw_kp_eye()", 0.2) + [
        lt(1.0), wait(1.5), lt(0.0), wait(0.2)]


def p2_box_up():
    return [call("tw_box_up", "p2"), wait(0.3)]


CLEAN = "tw_clean()"         # the whole-walk tracker: never seen, no creak, nobody taken, P1 never with a box


steps = [
    {"name": "1 F1 Puzzles: the coast watchtower; (declared) the van back up the road (150 m from the tower), both in, engine on", "max": 30,
     "do": [{"do": "menu", "tab": "Puzzles", "row": "The coast watchtower"}, wait(1.0), call("tw_arrive_setup"), wait(1.0)],
     "expect": [{"name": "both in, engine on, up the road", "expr": "p1().seat != null and p2().seat != null and camper().engine_on and tw_van_to_layby() > 50.0", "within": 10}]},
    {"name": "2 drive in down Beach Road and STOP at the lay-by; engine off", "max": 90,
     "do": [{"do": "drive", "road": "beach_road", "to": "expr:_cw().layby", "kmh": 30, "max": 70}, wait(0.6),
            {"do": "tap", "key": "X"}, wait(0.8)],
     "expect": [{"name": "parked at the lay-by, engine off, the keeper on its round, nothing coming", "expr": "tw_van_to_layby() < 8.0 and camper().linear_velocity.length() < 0.5 and not camper().engine_on and _cw().creature != null and not _cw().van_mode", "within": 85}]},
    {"name": "3 both out on the tower side", "max": 15,
     "do": [{"do": "tap", "key": "E"}, wait(0.5), pad("X"), wait(1.0)],
     "expect": [{"name": "both on foot", "expr": "p1().seat == null and p2().seat == null and " + CLEAN, "within": 10}]},
    {"name": "4 P1 reads Naresh's note on the fence post (E)", "max": 40,
     "do": [walk(1, "expr:tw_note_stand()", 0.4, 25)] + look(1, "expr:tw_note_at()", 0.4) + [{"do": "tap", "key": "E"}, wait(6.0)],
     "expect": [{"name": "the note read", "expr": "note_read('tower') and " + CLEAN, "within": 35}]},
    {"name": "5 both crouch behind the lobster pots; P2 watches it through the binoculars (LT) till it stops at a corner and looks out", "max": 140,
     # (P2 got out of the passenger door, on the van's far side: round its front first; walk 4 met the hull)
     "do": [walk(1, "expr:tw_hide('H1', -0.9)", 0.5, 25), walk(2, "expr:van_side(2.6, -5.4)", 0.8, 15),
            walk(2, "expr:van_side(-2.6, -5.4)", 0.8, 15), walk(2, "expr:tw_hide('H1', 0.9)", 0.5, 25)]
           + crouch_both() + look(1, "expr:tw_kp_eye()", 0.2) + look(2, "expr:tw_kp_eye()", 0.2)
           + [lt(1.0), call("tw_track_keeper", "p2", 130.0)],
     "expect": [{"name": "P2 looking, it at a corner", "expr": "_cw().kp_phase == 'corner' and " + CLEAN, "within": 135}]},
    {"name": "6 (1x) P2's view pans slowly across it and its beams in the mist", "max": 20,
     "do": [call("tw_pan", "p2", 10.0), lt(0.0), wait(0.3)],
     "expect": [{"name": "the beams showing", "expr": "_cw().creature.beam_alpha() > 0.0 and " + CLEAN, "within": 15}]},
    {"name": "7 both stand and walk on to the broken wall stub (open, safe ground)", "max": 50,
     # (walk runs 1-4 + a bench, job 4: straight on from H1 both met the lobster pots and scattered the box stack; P2
    # crouches in the pocket between the van's side and the pots: it leaves the way it came in, along the van; P1 backs
    # off the pots; both then pass the stack's far side, 3-4 m clear of it)
     "do": stand_both() + [walk(1, "expr:tw_h1_out(0, 1.0)", 0.6, 15), walk(2, "expr:van_side(-2.6, -5.4)", 0.8, 15),
                           walk(1, "expr:tw_h1_out(1, 1.0)", 0.6, 20), walk(2, "expr:tw_h1_out(1, -1.0)", 0.6, 25),
                           walk(1, "expr:tw_hide('H2', -0.9)", 0.6, 40), walk(2, "expr:tw_hide('H2', 0.9)", 0.6, 40)],
     "expect": [{"name": "both at H2, never seen", "expr": "tw_near(1, tw_hide('H2', -0.9), 1.5) and tw_near(2, tw_hide('H2', 0.9), 1.5) and " + CLEAN, "within": 45}]},
    {"name": "8 P2 walks back to the box stack, takes a box, comes back to H2", "max": 80,
     "do": [walk(2, "expr:tw_stack_stand()", 0.5, 40)] + look(2, "expr:tw_stack_top()", 0.4) + [pad("X"), wait(0.6),
            walk(2, "expr:tw_hide('H2', 0.9, 1.8)", 0.6, 40)],
     "expect": [{"name": "P2 holds a box at H2", "expr": "tw_holds_box(2) and tw_near(2, tw_hide('H2', 0.9, 1.8), 1.6) and " + CLEAN, "within": 75}]},
    {"name": "9 hop 1 to the fallen hut wall: P1 peeks and says go when it's round the far side; P2 (with the box) goes, then P1 on P2's go", "max": 200,
     # (walk run 5: the box P2 holds out in front caught the wall stub's end: round the end first)
     # C1: the legs routed; P2's on the carry profile. P1 waits at the stub's B1-side end, on P2's straight line to the
     # end point (C1 producer 1: the box pressed into P1 for 56 ticks there): P2 goes by a point 3.5 m behind P1 first,
     # then the stub's end point (both keep the box off the PARTNER, not a piece). At B1 the two swap sides (C0: P2
     # carried the box into P1 behind B1's wall on step 10: P1 stood on B3's side, on P2's line): P2 (box) on B1's B3
     # side, P1 on the H2 side, where it arrives without passing P2
     # C2 (lead b): P2's B1 stand 1.5 m further back (back 1.8 -> 3.3). At 1.8 it stood between two loose shells
     # (TowerShell6 / 7, ~1.9-2.1 m behind the hide) and the set-down box came to rest against one: step 10's carry
     # swept both (C1 producer 2). From 3.3 the box lands ~2 m behind the shells and the line to B3 passes >1.2 m off them
     "do": crouch_both() + [until("tw_far_side_early()", 150)] + p1_go_cue()
           + [nav(2, "expr:tw_hide('H2', -0.9, 3.5)", 0.6, 20, True), nav(2, "expr:tw_round_end('H2', 'B1')", 0.6, 20, True),
              nav(2, "expr:tw_hide('B1', -0.9, 3.3)", 0.6, 30, True)] + p2_go_cue() + [nav(1, "expr:tw_hide('B1', 0.9)", 0.6, 25)] + p2_box_up(),
     "expect": [{"name": "both at B1, never seen", "expr": "tw_near(1, tw_hide('B1', 0.9), 1.8) and tw_near(2, tw_hide('B1', -0.9, 3.3), 1.8) and tw_holds_box(2) and " + CLEAN, "within": 195}]},
    {"name": "10 P2 alone on to the chimney while it is round the far side; there, under the box, keeping still while it walks the road-side leg past", "max": 220,
     # C1: one routed carry leg (was: B1's end point by hand, then the stand); P1 is on B1's other side now (step 9)
     "do": [until("tw_far_side_early()", 150)] + p1_go_cue() + [nav(2, "expr:tw_hide('B3', 0.6, 1.8)", 0.6, 30, True),
            wait(0.3), pad("X"), wait(0.5),
            until("tw_passed_b3()", 150)],
     "expect": [{"name": "it walked past P2's box and never knew", "expr": "p2().in_box and tw_passed_b3() and " + CLEAN, "within": 215}]},
    {"name": "11 behind it now: P2 lifts the box off and sets it down; P1 comes on to the chimney on P2's go", "max": 160,
     # (walk run 8: P1 went straight from behind B1, stuck on B1's own end, and then 1 m short against the chimney
     #  block: round B1's end first, and 1.8 m back from the chimney like P2)
     # C1: routed (was: B1's end point by hand). P2 waits on B3's B1 side, on P1's straight line to its stand: P1
     # goes by a point 1.4 m behind P2 first (the partner, not a piece), then on to its stand
     "do": [pad("X"), wait(0.5), until("tw_far_side_early()", 120)] + p2_go_cue() + [nav(1, "expr:tw_hide('B3', 0.0, 3.5)", 0.6, 30),
                                                                                    nav(1, "expr:tw_hide('B3', -0.9, 1.8)", 0.6, 20)],
     "expect": [{"name": "both at B3, P2's box left there, never seen", "expr": "tw_near(1, tw_hide('B3', -0.9, 1.8), 1.8) and tw_near(2, tw_hide('B3', 0.6, 1.8), 1.8) and p2().held == null and not p2().in_box and " + CLEAN, "within": 155}]},
    {"name": "12 P1 picks up a shell, and when it stops at the far front corner creeps ~8 m closer and throws it among the gulls", "max": 140,
     # C1: both legs routed; the shell stand follows the shell's new spot (A1: pushed clear of every piece)
     # Neon Job 3: pitch P1 level after shell pickup (prevents held shell dipping into Terrain) and step back out to
     # the open left side behind B3 (prevents squeezing past the Barrel at 25 fps) before creeping to tw_throw_stand.
     "do": [nav(1, "expr:tw_shell_stand()", 0.4, 15)] + look(1, "expr:tw_shell_at()", 0.3) + [{"do": "tap", "key": "E"}, wait(0.4)]
           + look(1, "expr:tw_hide('B3', -0.9, 1.8) + Vector3(0, 1.0, 0)", 0.3)
           + [nav(1, "expr:tw_hide('B3', -0.9, 1.8)", 0.5, 15),
              until("tw_at_k3()", 120), nav(1, "expr:tw_throw_stand()", 0.5, 15), call("tw_throw_gulls", "p1"), wait(1.0)],
     "expect": [{"name": "the gulls flushed, it didn't hear", "expr": "_cw().gull_state != 'rail' and _cw().creature.suspicion < 0.2 and " + CLEAN, "within": 135}]},
    {"name": "13 P1 walks to the ramp's foot and up to the deck", "max": 40,
     # Neon Job 1: P1 stands up here (was still crouched from step 9, crawling up the ramp in 25 s so by step 14
     # the keeper had already turned down K4->K1 and spotted P2 leaving B3). P2 stays crouched behind B3 meanwhile.
     "do": [{"do": "up", "key": "CTRL"}, wait(0.3), walk(1, "expr:tw_ramp_foot()", 0.7, 15), walk(1, "expr:tw_deck(0.0, 0.0)", 0.7, 25)],
     "expect": [{"name": "P1 on the deck, never seen, no creak", "expr": "tw_on_deck(1) and " + CLEAN, "within": 35}]},
    {"name": "14 P2 follows up the ramp once P1 is off it", "max": 60,
     # Neon Job 1: walk straight up the ramp centerline (x=0, top at z=2.6) before stepping aside on the deck;
     # aiming straight for tw_deck(1.2, 0.8) from the foot drifted P2 into the right handrail halfway up.
     "do": [{"do": "pad_up", "btn": "B"}, wait(0.3), walk(2, "expr:tw_ramp_foot()", 0.7, 20),
            walk(2, "expr:tw_deck(0.0, 2.2)", 0.7, 25), walk(2, "expr:tw_deck(1.2, 0.8)", 0.7, 10), wait(0.3)],
     "expect": [{"name": "both on the deck, never seen, no creak, P1 never with a box", "expr": "tw_on_deck(1) and tw_on_deck(2) and " + CLEAN, "within": 55}]},
    {"name": "15 (1x) P2 finds the lighthouse through the binoculars; P1 opens the map, zooms in, and pins it 120 m off: a miss", "max": 40,
     "do": [call("tw_sight", "p2"), {"do": "tap", "key": "M"}, wait(0.6), call("tw_zoom_in", "p1"),
            call("tw_pencil_to", "p1", "expr:tw_pin_miss()"), {"do": "mouse", "btn": "left", "down": True}, wait(0.1),
            {"do": "mouse", "btn": "left", "down": False}, wait(1.6)],
     "expect": [{"name": "the pin came out with the line", "expr": "tw_miss_seen() and boot.story.current()['id'] == 'stamp_beach'", "within": 30}]},
    {"name": "16 (1x) P1 moves the pencil to the sand by the lighthouse and pins it", "max": 30,
     "do": [call("tw_pencil_to", "p1", "expr:tw_pin_good()"), {"do": "mouse", "btn": "left", "down": True}, wait(0.1),
            {"do": "mouse", "btn": "left", "down": False}, wait(1.5)],
     "expect": [{"name": "the pin stuck: tower_done, on to the beach", "expr": "boot.story.flags.has('tower_done') and boot.story.current()['id'] == 'to_beach'", "within": 25}]},
    {"name": "17 P1 closes the map; both watch from the rail as it walks off into the mist", "max": 90,
     "do": [{"do": "tap", "key": "M"}, wait(0.5), walk(1, "expr:tw_rail_sea(-0.8)", 0.4, 10), walk(2, "expr:tw_rail_sea(0.8)", 0.4, 10),
            call("tw_watch_leave", 80.0)],
     "expect": [{"name": "it's gone, it took nobody", "expr": "_cw().creature == null and " + CLEAN, "within": 85}]},
    {"name": "18 both down the ramp and back in the van", "max": 120,
     # Neon Job 1: route clear of the deck bench (-1.6, 1.6) to the ramp top (0, 2.2), then back along the proven
     # clear open corridor (B3 -> B1 -> H2 -> van_side) clear of Tile30 trees and the H1 lobster pots.
     "do": [walk(1, "expr:tw_deck(0.0, 0.0)", 0.6, 10), walk(1, "expr:tw_deck(0.0, 2.2)", 0.6, 10),
            walk(1, "expr:tw_ramp_foot()", 0.8, 30), walk(1, "expr:tw_hide('B3', 0.0, 3.5)", 1.0, 15),
            walk(1, "expr:tw_hide('B1', 0.9, 3.5)", 1.0, 15), walk(1, "expr:tw_hide('H2', 0.9, 3.5)", 1.0, 20),
            walk(1, "expr:van_side(-2.6, -5.4)", 1.0, 25),
            walk(1, "expr:tw_door('driver')", 0.5, 15)] + look(1, "expr:tw_door_at('driver')", 0.3)
           + [{"do": "tap", "key": "E"}, wait(0.6),
              walk(2, "expr:tw_deck(0.0, 0.0)", 0.6, 10), walk(2, "expr:tw_deck(0.0, 2.2)", 0.6, 10),
              walk(2, "expr:tw_ramp_foot()", 0.8, 30), walk(2, "expr:tw_hide('B3', 0.0, 3.5)", 1.0, 15),
              walk(2, "expr:tw_hide('B1', 0.9, 3.5)", 1.0, 15), walk(2, "expr:tw_hide('H2', 0.9, 3.5)", 1.0, 20),
              walk(2, "expr:van_side(-2.6, -5.4)", 1.0, 25),
              walk(2, "expr:van_side(2.6, -5.4)", 0.8, 15), walk(2, "expr:tw_door('passenger')", 0.5, 15)] + look(2, "expr:tw_door_at('passenger')", 0.3)
           + [pad("X"), wait(0.8)],
     "expect": [{"name": "both back in the van", "expr": "p1().seat != null and p2().seat != null and tw_p1_never_box()", "within": 115}]},
]

# Test speed (v8): the whole walk at 1x (job 4): almost every step calls a tw_* helper, and a helper runs at 2x only
# once it is reviewed (tools/method/steptimes.py REVIEWED_2X; amendment 10: 2x only with reviewed helpers). The game
# minutes are the same; the trial then plays at the recording's speed. After the first clean run every step's `max`
# becomes 3x its measured time.
walk_def = {"name": "tower", "tspeed": 1, "setup": [{"do": "eval", "expr": "boot._on_joy_changed(0, true)"}], "steps": steps}
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "tower.json")
with open(out, "w", encoding="utf-8") as f:
    json.dump(walk_def, f, indent=1)
print(out, len(steps), "steps")
