"""v8 (notes/v8/spec_merged.md section 6 + spec_tspeed T1): measured step times, step limits and the walk's test
speed policy, shared by tools/live.py and the offline controls (tools/method/v8_offline.py).

  tools/live/<walk>.times.json   {step name: {hash, game_s, run, date}}: written ONLY after a fresh, unplanted, DONE
                                 play-profile run (not a probe, repair, recording, autoq child or control run); an
                                 entry is never overwritten while its step is unchanged; a changed step = unmeasured.
                                 Excluded from tree_id's hashes, so a new measurement voids no qualified point.
  limits (in the walk MESSAGE)   {name: ms} = 3 x game_s + 2 s, checked on game ms; unmeasured steps keep their max.
  tspeed                         1 or 2 at the top level and per step (absent = 1); resolved here into every step
                                 (the canonical per-step policy that is sent, hashed and judged); a step that drives
                                 (or runs an unreviewed helper / expression) must be 1.
"""
import datetime
import hashlib
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
LIVE_DIR = os.path.join(HERE, "..", "live")

# the commands / helpers that drive the van (refused above 1x: "drives stay 1x", the user) and the helpers reviewed as
# safe at 2x (LiveControl.gd DRIVE_FNS / REVIEWED_2X say the same)
DRIVE_FNS = ("drive_until", "van_to", "seat_p1_driver", "mz_pad_drive", "ramp_drive_off", "t_drive", "auto_drive")
REVIEWED_2X = ("place_player", "_to_tarp_corner", "_to_door", "walk_breath_bot", "go_to",
               "v8_box_far")     # v8 fix check: a test-only plant helper (boxes a far creature in; no input, no drive)
SAFE_2X = ("wait", "until", "tap", "hold", "down", "up", "pad_tap", "pad_hold", "pad_down", "pad_up", "pad_axis", "mouse",
           "look", "walk", "job", "menu", "shot", "state", "marker")


def step_hash(step):
    return hashlib.sha1(json.dumps(step, sort_keys=True).encode()).hexdigest()[:16]


def times_path(walk_name, live_dir=LIVE_DIR):
    return os.path.join(live_dir, "%s.times.json" % walk_name)


def load_times(walk_name, live_dir=LIVE_DIR):
    p = times_path(walk_name, live_dir)
    if not os.path.exists(p):
        return {}
    with open(p, encoding="utf-8") as f:
        return json.load(f)


def limits(walk, live_dir=LIVE_DIR):
    """{step name: limit ms} for the steps measured with their CURRENT content."""
    t = load_times(walk.get("name", "walk"), live_dir)
    out = {}
    for st in walk.get("steps", []):
        e = t.get(st.get("name", ""))
        if isinstance(e, dict) and e.get("hash") == step_hash(st) and isinstance(e.get("game_s"), (int, float)):
            out[st["name"]] = int(round((3.0 * float(e["game_s"]) + 2.0) * 1000.0))
    return out


def may_write(end, run_meta):
    """-> (ok, why): only a fresh, unplanted, DONE play-profile run with no probe / repair / recording / child /
    control flag writes measured times."""
    why = []
    if not isinstance(end, dict) or end.get("status") != "DONE":
        why.append("status %r (DONE only)" % (end or {}).get("status"))
    if (end or {}).get("plants"):
        why.append("planted %s" % end.get("plants"))
    if run_meta.get("from"):
        why.append("a resume (from %r)" % run_meta.get("from"))
    if run_meta.get("profile", "play") != "play":
        why.append("profile %r (play only)" % run_meta.get("profile"))
    for k in ("probe", "repair", "recording", "child", "control"):
        if run_meta.get(k):
            why.append(k)
    if not isinstance((end or {}).get("step_ms"), list):
        why.append("no step_ms")
    return (not why), "; ".join(why)


def write_times(walk, end, run_meta, live_dir=LIVE_DIR):
    """Write the steps not yet measured (or changed) from a qualifying run. -> (written names, why not)."""
    ok, why = may_write(end, run_meta)
    if not ok:
        return [], why
    name = walk.get("name", "walk")
    t = load_times(name, live_dir)
    by_name = {st.get("name"): st for st in walk.get("steps", [])}
    written = []
    for row in end["step_ms"]:
        if not (isinstance(row, list) and len(row) == 3):
            continue
        nm, ms = row[1], row[2]
        st = by_name.get(nm)
        if st is None or not isinstance(ms, (int, float)):
            continue
        h = step_hash(st)
        if isinstance(t.get(nm), dict) and t[nm].get("hash") == h:
            continue                              # measured already: never overwritten
        t[nm] = {"hash": h, "game_s": round(float(ms) / 1000.0, 3), "run": run_meta.get("run", ""),
                 "date": datetime.date.today().isoformat()}
        written.append(nm)
    if written:
        p = times_path(name, live_dir)
        tmp = p + ".tmp"
        with open(tmp, "w", encoding="utf-8") as f:
            json.dump(t, f, indent=1, sort_keys=True)
        os.replace(tmp, p)
    return written, ""


# ---- the test speed ---------------------------------------------------------------------------------------------
def _num_ok(v):
    return isinstance(v, (int, float)) and not isinstance(v, bool) and float(v) in (1.0, 2.0)


DRIVE_RULE_PATH = os.path.join(HERE, "..", "..", "FindingNaresh", "scripts", "dev", "drive_rule.json")


def drive_rule():
    with open(DRIVE_RULE_PATH, encoding="utf-8") as f:
        return json.load(f)


def drives(c, rule=None, seated=None):
    """v8 fix round (GPT results audit #11): THE shared rule (drive_rule.json, also read by LiveControl.gd): a drive,
    a drive helper, or a throttle / brake / steer input of any length, whatever the seat. Seat-dependent pad buttons
    (B: the handbrake when seated) count only when `seated` is True; the preflight passes None (it can't see seats) and
    leaves them to the game's check, which knows the seat."""
    r = rule or drive_rule()
    if c.get("do", "") in r.get("pad_btn_cmds", []) and c.get("btn", "") in r.get("seated_pad_btns", []):
        return seated is True
    what = c.get("do", "")
    if what in r["cmds"]:
        return True
    if what in ("call", "spawn"):
        fn = c.get("fn", "")
        return fn in r["fns"] or any(w in fn for w in r["fn_words"])
    if what in r["key_cmds"] and c.get("key", "") in r["keys"]:
        return True
    if what in r["axis_cmds"] and c.get("axis", "") in r["axes"]:
        return True
    return False


def cmd_class(c):
    """'drive' | 'unreviewed' | 'ok' for one command at a speed above 1x."""
    what = c.get("do", "")
    if drives(c):
        return "drive"
    if what in ("call", "spawn"):
        return "ok" if c.get("fn", "") in REVIEWED_2X else "unreviewed"
    if what in ("eval", "creature_call"):
        return "unreviewed"
    return "ok" if what in SAFE_2X else "unreviewed"


def resolve_tspeed(walk):
    """-> (resolved walk, refusals). Every step gets its effective `tspeed` (the step's, else the walk's, else 1)."""
    why = []
    top = walk.get("tspeed", 1)
    if not _num_ok(top):
        why.append("the walk's tspeed %r is not 1 or 2" % (top,))
        top = 1
    out = dict(walk)
    steps = []
    for i, st in enumerate(walk.get("steps", [])):
        v = st.get("tspeed", top)
        if not _num_ok(v):
            why.append("step %d (%s): tspeed %r is not 1 or 2" % (i + 1, st.get("name", ""), v))
            v = 1
        s2 = dict(st)
        s2["tspeed"] = int(v)
        if int(v) > 1:
            for c in st.get("do", []):
                k = cmd_class(c)
                if k == "drive":
                    why.append("step %d (%s): drives stay 1x (the user): %s at tspeed %d" % (i + 1, st.get("name", ""), json.dumps(c)[:80], v))
                elif k == "unreviewed":
                    why.append("step %d (%s): %s at tspeed %d is not reviewed for 2x (set the step's tspeed to 1)" % (
                        i + 1, st.get("name", ""), json.dumps(c)[:80], v))
        steps.append(s2)
    out["steps"] = steps
    return out, why


def creature_call_refusals(walk):
    if walk.get("creature_call") is True:
        return []
    return ["step %d (%s): creature_call needs the walk's top-level \"creature_call\": true" % (i + 1, st.get("name", ""))
            for i, st in enumerate(walk.get("steps", [])) for c in st.get("do", []) if c.get("do") == "creature_call"]
