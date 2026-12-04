"""Prove #7's (the coast watchtower) checks against their planted bugs (notes/watchtower/spec.md §4, review #14).

Each row: a plant (core/Plant.gd), the scenario that exercises it, and the exact check ids it must break. A row is
PROVED only when, in a run with ONLY that plant, every one of its ids logged "FAIL  <id>:" AND, in a clean run of the
same scenario, every one of them logged "PASS  <id>:". A check id that never logged at all (zero exposures) leaves
the row NOT PROVED (uncertified), whatever else failed. Other failures in the planted run are listed, not counted.

Usage: python tools/method/prove_cw.py <row|scenario> ...      (no names: every row)
       LANE=b python tools/method/prove_cw.py cw_jump           (in the second lane while the first builds)
       CLEAN=<file> reuses a clean run's log instead of running it again (one clean per scenario per call anyway)
Output: appdata/method/prove_cw.txt (appended, one line per row, with the run logs' paths).
"""
import os
import re
import shutil
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "appdata", "method", "prove_cw.txt")
LOGS = os.path.join(ROOT, "appdata", "method", "prove_cw")

# plant: (scenario, [its own check ids])
ROWS = {
    # L0, the menu jump
    "jump_at_tower": ("cw_jump", ["cw_jump_place", "cw_jump_calm"]),
    "jump_no_kit": ("cw_jump", ["cw_jump_kit"]),
    "jump_bright": ("cw_jump", ["cw_jump_mood"]),
    # L1, the place
    "no_dunes": ("cw_place", ["cw_sea_hidden"]),
    "belt_tall": ("cw_place", ["cw_deck_view"]),
    "no_tower_lane": ("cw_place", ["cw_deck_view"]),
    "cover_low": ("cw_place", ["cw_spots_hide"]),
    "peek_blocked": ("cw_place", ["cw_spots_peek"]),
    "first_far": ("cw_place", ["cw_first_spot"]),
    "spot_on_round": ("cw_place", ["cw_spacing"]),
    "float_boat": ("cw_place", ["cw_grounded"]),
    "rows": ("cw_place", ["cw_not_rows"]),
    "sign_post_front": ("cw_place", ["cw_sign_readable"]),
    "boxes_row": ("cw_place", ["cw_boxes_stacked"]),
    # L2, the keeper's round (each planted run ends at its target check: t_cw_round's _cw_stop_for)
    "spawn_any_story": ("cw_round", ["cw_spawn_story"]),
    "keeper_blind": ("cw_round", ["cw_seen_open"]),
    "no_ramp_funnel": ("cw_round", ["cw_ramp_chase"]),
    "sight_body": ("cw_round", ["cw_sight_head"]),
    "fov_wide": ("cw_round", ["cw_blind_behind"]),
    "keeper_fast": ("cw_round", ["cw_speed"]),
    "no_corner_stop": ("cw_round", ["cw_round_corners"]),
    "no_sweep": ("cw_round", ["cw_sweep"]),
    "looks_back": ("cw_round", ["cw_never_back"]),
    "sees_up": ("cw_round", ["cw_deck_unseen"]),
    # job 2: the reversed round leaves the ramp's window as long (the round is symmetric about the ramp): the corner
    # order catches it; the window gets its own calibrated plant (review #5)
    "round_reversed": ("cw_round", ["cw_round_corners"]),
    # L3, mist and the eye beams (job 2)
    "beams_body": ("cw_mist", ["cw_beams_follow_head"]),
    "beam_collide": ("cw_mist", ["cw_beams_no_block"]),
    # job 4: the beams' hard straight edges (job 3's gulls picture)
    "beam_hard": ("cw_mist", ["cw_beam_soft"]),
    "beam_slab": ("cw_mist", ["cw_beam_endon"]),
    # job 4: the edge cases 3, 6, 7, 9 (spec section 3)
    "keeper_follows_naresh": ("cw_edges", ["cw_naresh_absent"]),
    "box_wide": ("cw_edges", ["cw_ramp_box"]),
    "reset_keeps_pile": ("cw_edges", ["cw_reset_jump"]),
    "load_keeps_deck": ("cw_edges", ["cw_load_back_road"]),
    "beams_off": ("cw_mist", ["cw_keeper_readable"]),
    "mist_thick": ("cw_mist", ["cw_lighthouse_mist"]),
    # beam_zfight: no row; cw_mist_clip is a picture check (job 2: the flicker score couldn't tell the plant apart)
    # L4, the boxes and the keeper's pile
    "box_seen_far": ("cw_boxes", ["cw_box_still_safe"]),
    "box_ignored": ("cw_boxes", ["cw_box_moves_looked"]),
    "box_caught_takes": ("cw_boxes", ["cw_box_caught_pile"]),
    "carry_sees": ("cw_boxes", ["cw_carry_passive"]),
    "box_dropped_where_caught": ("cw_boxes", ["cw_pile_tally"]),
    "box_spawn_new": ("cw_boxes", ["cw_three_boxes"]),
    # L5, the map falls on the pile
    "map_goes_with": ("cw_map", ["cw_map_drops"]),
    "drop_inside": ("cw_map", ["cw_drop_point"]),
    "map_text_desk": ("cw_map", ["cw_map_text"]),
    "map_desk_too": ("cw_map", ["cw_map_one_owner"]),
    "map_pickup_dead": ("cw_map", ["cw_map_pickup"]),
    "both_wake_far": ("cw_map", ["cw_both_taken"]),
    "both_text_stale": ("cw_map", ["cw_both_texts"]),
    # L7, box your partner
    "box_partner_off": ("cw_partner", ["cw_box_partner"]),
    # job 3, the one climb-side try for the window: the ramp at a crouch's pace (2.1 m/s)
    "ramp_slow": ("cw_round", ["cw_ramp_window"]),
    # L6, the creak, the gulls, the shell (job 3)
    "creak_off": ("cw_sounds_ramp", ["cw_creak", "cw_creak_seen"]),
    "creak_single": ("cw_sounds_ramp", ["cw_creak_single"]),
    "gulls_silent": ("cw_sounds_ramp", ["cw_gulls_flush"]),
    "gulls_far": ("cw_sounds_ramp", ["cw_gulls_flush", "cw_hear_margins"]),
    "gulls_tame": ("cw_sounds_ramp", ["cw_gulls_triggers"]),
    "shell_lure": ("cw_sounds_ramp", ["cw_shell_look"]),
    "shell_dull": ("cw_sounds_ramp", ["cw_shell_hits"]),
    "gulls_pop": ("cw_sounds_ramp", ["cw_gulls_return"]),
    "throw_hits_self": ("cw_sounds_ramp", ["cw_shell_hits"]),
    "shell_from_hand": ("cw_sounds_ramp", ["cw_shell_hits"]),
    "under_ramp": ("cw_sounds_ramp", ["cw_creak_seen"]),
    "shell_rolls": ("cw_sounds_ramp", ["cw_shells_still"]),
    "stuck_at_entry": ("cw_sounds_ramp", ["cw_creak_seen"]),
    # L8, leaving before the pin (job 3)
    "leave_free": ("cw_leave", ["cw_leave_engine"]),
    "keeper_keeps_van": ("cw_leave", ["cw_leave_calm"]),
    "trigger_on_idle": ("cw_leave", ["cw_arrival_quiet"]),
    "drive_free": ("cw_leave", ["cw_leave_drive"]),
    "van_unseen": ("cw_leave", ["cw_van_close"]),
    "drive_through_free": ("cw_leave", ["cw_drive_through"]),
    "arm_parked_only": ("cw_leave", ["cw_drive_through"]),
    "heat_near_only": ("cw_leave", ["cw_no_drive_away"]),
    "no_leash": ("cw_leave", ["cw_leash"]),
    "pin_no_release": ("cw_leave", ["cw_pin_beats_van"]),
    "leave_after_pin": ("cw_leave", ["cw_after_pin_free"]),
    # L9, the pin near the lighthouse (job 3)
    "lighthouse_on_map": ("cw_pin", ["cw_deck_reveal"]),
    "pin_one": ("cw_pin", ["cw_pin_both"]),
    "pin_unseen": ("cw_pin", ["cw_pin_unseen"]),
    "pin_in_sea": ("cw_pin", ["cw_pin_rule"]),
    "pin_any": ("cw_pin", ["cw_pin_rule"]),
    "pin_tiny": ("cw_pin", ["cw_pin_readable"]),
    "pin_old_rule": ("cw_pin", ["cw_pin_near"]),
    "keeper_stays": ("cw_pin", ["cw_walk_off"]),
    "to_beach_old": ("cw_pin", ["cw_to_beach_lighthouse"]),
    "pad_no_zoom": ("cw_pin", ["cw_map_zoom_pad"]),
    "bino_label_low": ("cw_pin", ["cw_bino_label"]),
    # L10, sound, the note, the texts (job 3)
    "note_missing": ("cw_texts", ["cw_note"]),
    "creak_silent": ("cw_texts", ["cw_sounds_logged"]),
    "tower_keys_kb": ("cw_texts", ["cw_texts_keys"]),
    # job 3: the head above the box (the avatar had no crouch pose)
    "box_head_out": ("cw_partner", ["cw_box_head_hidden"]),
    # adoption part A (notes/adopt/adopt_spec.md §5 + §12; the result page notes/adopt/adopt_result_A.md)
    "shell_in_chimney": ("cw_place", ["cw_shells_clear"]),
    "nav_no_trees": ("nav_bake", ["cw_nav_trees_in"]),
    "nav_tight": ("nav_clear", ["cw_nav_clear"]),
    "nav_lastbit_any": ("nav_lastbit", ["cw_nav_no_path"]),
    "nav_lastbit_off": ("nav_lastbit", ["cw_nav_lastbit"]),
    "keeper_wrong_map": ("cw_nav", ["cw_keeper_map"]),
    "keeper_no_nav": ("cw_nav", ["cw_keeper_map", "cw_keeper_chase_moving"]),
    "sidestep_full": ("cw_nav", ["cw_sidestep_short"]),
    # r1c: the keeper caught on the height-map ground beside the chimney (no lift at the side-step's start)
    "sidestep_no_lift": ("cw_nav", ["cw_sidestep_short"]),
    "nav_leak": ("cw_nav", ["cw_nav_lifetime", "cw_nav_no_engine_errors"]),
    "nav_query_early": ("cw_nav", ["cw_nav_no_engine_errors"]),
    # r1 (2026-12-03): NOT reached on the final code (fix 2 masks fix 1 on the round; the keeper ignores the margin):
    # kept, not removed (removing a planted control needs the user's OK)
    "nav_round_wide": ("cw_navround", ["cw_keeper_round_time"]),
    "keeper_no_lastbit": ("cw_navround", ["cw_keeper_round_time"]),
    # r1b: the round's time check gets a keeper-only plant that must exceed its 3 % (5 % slower on its map), and
    # fix 1 its own scene (a goal 0.6 m beyond the map's edge). "<plant>@<tag>": the same plant on another row.
    "keeper_nav_slow": ("cw_navround", ["cw_keeper_round_time"]),
    "keeper_no_lastbit@lastbit": ("cw_lastbit", ["cw_keeper_last_bit"]),
    "keeper_no_offpatch": ("cw_nav", ["cw_keeper_off_patch"]),
    # F1 (notes/adopt/build_F1.md): the held / worn box's contacts on a live routed step, and no unwatched ticks
    "box_contact_ignored": ("nav_held", ["cw_nav_held_brush"]),
    "observe_skip_on_shot": ("nav_held", ["cw_nav_every_tick"]),
    "observe_skip_on_shot@chase": ("cw_nav", ["cw_chase_every_tick"]),
    "keeper_offmap_drag": ("cw_navround", ["cw_keeper_round_time"]),
    # F2 (notes/adopt/build_F2.md): the test's players turn only by their own look input; the held box obstructed
    "instant_turn": ("nav_held", ["cw_nav_turn_input"]),
    "instant_turn@shell": ("cw_place", ["cw_shell_aim_input"]),
    "box_obstruct_ignored": ("nav_held", ["cw_nav_held_obstruct"]),
    # C1 (notes/adopt/build_C1.md): P2's box legs route on the "carry" profile (the box's reach in front)
    "carry_profile_off": ("nav_clear", ["cw_nav_carry"]),
    # cw_ramp_window has NO proving plant (job 2, uncertified): measured windows with the keeper mutated: reversed
    # 67.0 s, head_inward (60 deg in on its legs) 63.0 s, round_small (front leg 12 m before the ramp's foot) 31.5 s,
    # fov_wide with two loops 62.75 s, all >= 11.6 s needed: from the round's front half the ramp's own slab hides a
    # climber. The plants stay in the game (Plant.gd) for job 3; a climb-side plant (a slowed ramp) is the next try.
}


def run(scen, plant):
    lane = os.environ.get("LANE", "")
    env = dict(os.environ)
    env["ARGS"] = ("--method-fixture=%s" % plant.split("@")[0]) if plant else ""
    env["NO_CHECK"] = env.get("NO_CHECK", "")
    t0 = time.time()
    out = subprocess.run(["sh", "tools/run_test.sh", scen], cwd=ROOT, env=env, capture_output=True, text=True,
                         encoding="utf-8", errors="replace")
    os.makedirs(LOGS, exist_ok=True)
    runs = os.path.join(ROOT, "appdata", "playtest" + ("_" + lane if lane else ""), "runs")
    seg = os.path.join(runs, "seg_1.log")
    keep = os.path.join(LOGS, "%s__%s__%d.log" % (scen, plant or "clean", int(t0)))
    if os.path.exists(seg):
        shutil.copy(seg, keep)
    text = open(keep, encoding="utf-8", errors="replace").read() if os.path.exists(keep) else out.stdout
    return text, keep, time.time() - t0


def verdicts(text):
    v = {}
    for m in re.finditer(r"\[test\] (PASS|FAIL)  (cw_[a-z0-9_]+):", text):
        cid = m.group(2)
        # a check that ran twice: any FAIL wins
        if v.get(cid) != "FAIL":
            v[cid] = m.group(1)
    errors = len(re.findall(r"SCRIPT ERROR", text))
    # adoption A6: cw_nav_no_engine_errors is judged on the WHOLE process output through its exit (engine lines are
    # not test lines): any ERROR naming navigation, a map query before sync, or leaked RIDs (the message's detail can
    # sit on the next line, so each ERROR is read with its following line)
    if "[nav] patch parsed" in text:
        bad = nav_engine_errors(text)
        v["cw_nav_no_engine_errors"] = "FAIL" if bad else "PASS"
        if bad:
            print("  engine errors: %s" % bad[:4])
    return v, errors


NAV_ERR = re.compile(r"navigation|NavMap|NavRegion|map query|map synchroni[sz]ation|RID allocations|leaked at exit", re.I)


def nav_engine_errors(text):
    lines = text.splitlines()
    out = []
    for i, l in enumerate(lines):
        if l.startswith("ERROR") or l.startswith("WARNING: ObjectDB") or "leaked at exit" in l:
            both = l + " " + (lines[i + 1] if i + 1 < len(lines) else "")
            if NAV_ERR.search(both):
                out.append(both.strip()[:200])
    return out


def main(argv):
    want = argv or list(ROWS)
    rows = [r for r in ROWS if r in want or ROWS[r][0] in want]
    if not rows:
        print("no rows match %s" % want)
        return 2
    clean = {}
    lines = []
    for r in rows:
        scen, ids = ROWS[r]
        reuse = os.environ.get("CLEAN", "")
        if scen not in clean and reuse and os.path.basename(reuse).startswith(scen + "__clean__"):
            # a clean run of the same test code (only plant-guarded lines changed since): its log, read again
            text = open(reuse, encoding="utf-8", errors="replace").read()
            clean[scen] = (verdicts(text), reuse, 0.0)
            print("clean %s: reused %s, %s" % (scen, os.path.basename(reuse), clean[scen][0][0]))
        if scen not in clean:
            text, path, wall = run(scen, "")
            clean[scen] = (verdicts(text), path, wall)
            print("clean %s: %.0f s wall, %s" % (scen, wall, clean[scen][0][0]))
        (cv, cerr), cpath, _ = clean[scen]
        text, path, wall = run(scen, r)
        pv, perr = verdicts(text)
        failed = [i for i in ids if pv.get(i) == "FAIL"]
        missing = [i for i in ids if i not in pv or i not in cv]
        clean_bad = [i for i in ids if cv.get(i) != "PASS"]
        others = sorted(k for k, s in pv.items() if s == "FAIL" and k not in ids)
        ok = len(failed) == len(ids) and not missing and not clean_bad and cerr == 0
        why = []
        if missing:
            why.append("never logged: %s" % ",".join(missing))
        if clean_bad:
            why.append("clean not PASS: %s" % ",".join(clean_bad))
        if len(failed) != len(ids):
            why.append("planted not FAIL: %s" % ",".join(i for i in ids if i not in failed))
        if cerr or perr:
            why.append("script errors clean %d planted %d" % (cerr, perr))
        line = "%s %-16s %-10s ids %s | %s%s | other FAILs %s | %.0f s | %s | clean %s" % (
            time.strftime("%Y-%m-%d %H:%M"), r, scen, ",".join(ids), "PROVED" if ok else "NOT PROVED",
            (" (" + "; ".join(why) + ")") if why else "", others or "-", wall, os.path.relpath(path, ROOT),
            os.path.relpath(cpath, ROOT))
        print(line)
        lines.append(line)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "a", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")
    return 0 if all("| PROVED" in l for l in lines) else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
