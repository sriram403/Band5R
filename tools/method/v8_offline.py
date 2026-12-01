"""v8's offline rows (tools/method/v8_manifest.json; no game): each case must come out as named, and each row has a
case that must be REFUSED / FAIL and one that must pass, so every check is seen able to fail.
    python tools/method/v8_offline.py          -> one line per case, then "<n> / <m> OK"; exit 0 only if all OK
Rows: v8/call_flag, v8/limit, v8/tspeed_drive, v8/tspeed_1x_points (+ the clock-format controls of GPT audit #9)."""
import copy
import json
import os
import shutil
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import steptimes   # noqa: E402
import tree_id     # noqa: E402
import walkgate    # noqa: E402

RES = []


def case(row, name, ok, detail=""):
    RES.append(ok)
    print("%-22s %-62s %s %s" % (row, name, "OK " if ok else "BAD", detail))


def walk_of(steps, **top):
    w = {"name": "zz_v8_fixture", "setup": [], "steps": steps}
    w.update(top)
    return w


def st(name, do, **kw):
    d = {"name": name, "do": do, "expect": [{"name": name + " done", "expr": "true", "within": 2}]}
    d.update(kw)
    return d


def call_flag():
    w = walk_of([st("a", [{"do": "creature_call", "dist": 15}])])
    case("v8/call_flag", "a walk without the flag: creature_call refused", bool(steptimes.creature_call_refusals(w)))
    w2 = walk_of([st("a", [{"do": "creature_call", "dist": 15}])], creature_call=True)
    case("v8/call_flag", "the same walk with \"creature_call\": true: allowed", not steptimes.creature_call_refusals(w2))
    # the game side refuses too (LiveControl._do: ok false, nothing changed): read in the code
    src = open(os.path.join(HERE, "..", "..", "FindingNaresh", "scripts", "dev", "LiveControl.gd"), encoding="utf-8").read()
    i = src.find('"creature_call":\n')
    block = src[i:i + 700]
    case("v8/call_flag", "the game refuses it before calling PlayTest.creature_call",
         i > 0 and block.find("creature_call refused") < block.find("pt.creature_call("))


def limit():
    tmp = tempfile.mkdtemp(prefix="v8lim_", dir=os.path.join(HERE, "..", "..", "appdata", "tmp"))
    try:
        w = walk_of([st("s1", [{"do": "wait", "s": 4}], max=300), st("s2", [{"do": "wait", "s": 1}], max=300)])
        w, _ = steptimes.resolve_tspeed(w)
        end = {"status": "DONE", "plants": [], "step_ms": [[0, "s1", 4000], [1, "s2", 1000]]}
        meta = {"run": "r1", "from": "", "profile": "play"}
        wrote, _w = steptimes.write_times(w, end, meta, tmp)
        lim = steptimes.limits(w, tmp)
        case("v8/limit", "4 s clean -> limit 14 s", wrote == ["s1", "s2"] and lim.get("s1") == 14000, str(lim))
        for nm, e2, m2 in (("a failed run", dict(end, status="FAILED"), meta),
                           ("a partial (STOPPED) run", dict(end, status="STOPPED"), meta),
                           ("a probe run", end, dict(meta, probe=True)),
                           ("a planted run", dict(end, plants=["rock_in_path"]), meta),
                           ("a resume", end, dict(meta, **{"from": "s2"})),
                           ("a recording", end, dict(meta, recording=True, profile="rec25")),
                           ("an autoq child", end, dict(meta, child=True))):
            t2 = tempfile.mkdtemp(dir=tmp)
            wr, why = steptimes.write_times(w, e2, m2, t2)
            case("v8/limit", nm + " never writes times.json", not wr and not os.path.exists(steptimes.times_path(w["name"], t2)), why)
        w3 = copy.deepcopy(w)
        w3["steps"][0]["do"][0]["s"] = 5
        case("v8/limit", "a changed step is unmeasured (its max)", "s1" not in steptimes.limits(w3, tmp) and "s2" in steptimes.limits(w3, tmp))
        wr2, _ = steptimes.write_times(w, dict(end, step_ms=[[0, "s1", 9000], [1, "s2", 9000]]), meta, tmp)
        case("v8/limit", "a measured step is never overwritten", wr2 == [] and steptimes.limits(w, tmp)["s1"] == 14000)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    # the gate's identity is unchanged by a new times.json (excluded from tree_id), but not by another tools/live file
    live = os.path.join(HERE, "..", "live")
    a = tree_id.identity()
    p = os.path.join(live, "zz_v8_probe.times.json")
    with open(p, "w", encoding="utf-8") as f:
        f.write('{"x": 1}')
    try:
        b = tree_id.identity()
    finally:
        os.remove(p)
    case("v8/limit", "a new times.json leaves the gate's identity (test / full) unchanged",
         a["test"] == b["test"] and a["full"] == b["full"], "%s / %s" % (a["test"], b["test"]))
    p2 = os.path.join(live, "zz_v8_probe.json")
    with open(p2, "w", encoding="utf-8") as f:
        f.write('{"x": 1}')
    try:
        c = tree_id.identity()
    finally:
        os.remove(p2)
    case("v8/limit", "(control) another tools/live file DOES change it", a["test"] != c["test"])


def tspeed_drive():
    for nm, do in (("a drive command", {"do": "drive", "road": "ghat_road", "kmh": 30}),
                   ("drive_until through call", {"do": "call", "fn": "drive_until", "args": []}),
                   ("a nested drive helper (spawn)", {"do": "spawn", "fn": "mz_pad_drive", "args": []}),
                   ("a raw throttle key held", {"do": "hold", "key": "W", "s": 1}),
                   ("an unreviewed helper", {"do": "call", "fn": "some_helper", "args": []}),
                   ("an expression (eval)", {"do": "eval", "expr": "camper().engine_on = true"})):
        _w, why = steptimes.resolve_tspeed(walk_of([st("x", [do])], tspeed=2))
        case("v8/tspeed_drive", nm + " at tspeed 2: refused", bool(why), (why or [""])[0][:70])
    _w, why = steptimes.resolve_tspeed(walk_of([st("x", [{"do": "drive", "road": "ghat_road"}], tspeed=1)], tspeed=2))
    case("v8/tspeed_drive", "(clean) the drive pinned to 1 inside a 2x walk: allowed", not why, str(why))
    _w, why = steptimes.resolve_tspeed(walk_of([st("x", [{"do": "walk", "who": 1, "to": [0, 0, 0]}, {"do": "call", "fn": "place_player", "args": []}])], tspeed=2))
    case("v8/tspeed_drive", "(clean) on-foot input + a reviewed helper at 2x: allowed", not why, str(why))
    for bad in (3, 1.5, "2", True, None):
        _w, why = steptimes.resolve_tspeed(walk_of([st("x", [{"do": "wait", "s": 1}], tspeed=bad)]))
        case("v8/tspeed_drive", "step tspeed %r: refused (1 or 2 only)" % (bad,), bool(why))
    w, why = steptimes.resolve_tspeed(walk_of([st("a", [{"do": "wait", "s": 1}]), st("b", [{"do": "wait", "s": 1}], tspeed=1)], tspeed=2))
    case("v8/tspeed_drive", "inheritance resolved into every step (2, then 1)", [s["tspeed"] for s in w["steps"]] == [2, 1])
    g = json.load(open(os.path.join(HERE, "..", "live", "ghat.json"), encoding="utf-8"))
    gw, why = steptimes.resolve_tspeed(g)
    pins = [s["name"].split(" ")[0] for s in gw["steps"] if s["tspeed"] == 1]
    case("v8/tspeed_drive", "the ghat walk: admitted, steps 3 5 6 19 at 1x, the rest 2x", not why and pins == ["3", "5", "6", "19"], str(why)[:80] + str(pins))


def drive_rule_shared():
    """v8 fix round (GPT results audit #11): one rule for the preflight and the game: short taps and seated steer
    count; an on-foot step at 2x still passes; LiveControl reads the very same file."""
    for nm, do in (("a W tap", {"do": "tap", "key": "W"}), ("a SPACE tap (brake)", {"do": "tap", "key": "SPACE"}),
                   ("an S press (down)", {"do": "down", "key": "S"}), ("an A hold (steer)", {"do": "hold", "key": "A", "s": 0.2}),
                   ("a seated pad steer (LX)", {"do": "pad_axis", "axis": "LX", "v": 0.5}),
                   ("a pad throttle (RT)", {"do": "pad_axis", "axis": "RT", "v": 1.0})):
        _w, why = steptimes.resolve_tspeed(walk_of([st("x", [do])], tspeed=2))
        case("v8/tspeed_drive (fix)", nm + " at tspeed 2: refused", bool(why) and "drives stay 1x" in why[0], (why or [""])[0][:60])
    _w, why = steptimes.resolve_tspeed(walk_of([st("x", [{"do": "walk", "who": 2, "to": [0, 0, 0]}, {"do": "tap", "key": "E"},
                                                          {"do": "pad_tap", "btn": "X"}, {"do": "pad_hold", "btn": "B", "s": 1}])], tspeed=2))
    case("v8/tspeed_drive (fix)", "(clean) an on-foot step at 2x (walk, E, pad X / B): allowed", not why, str(why))
    # GPT fix check #11: the pad's B (the handbrake when seated) is seat-dependent, one rule for both classifiers
    b = {"do": "pad_tap", "btn": "B"}
    case("v8/tspeed_drive (fix)", "a SEATED pad B tap is a driving input (refused at 2x)", steptimes.drives(b, seated=True))
    case("v8/tspeed_drive (fix)", "the same pad B tap ON FOOT is not (passes at 2x)", not steptimes.drives(b, seated=False))
    _w, why = steptimes.resolve_tspeed(walk_of([st("x", [b])], tspeed=2))
    case("v8/tspeed_drive (fix)", "the preflight (no seats known) leaves pad B to the game's seat check", not why, str(why))
    src = open(os.path.join(HERE, "..", "..", "FindingNaresh", "scripts", "dev", "LiveControl.gd"), encoding="utf-8").read()
    case("v8/tspeed_drive (fix)", "the game's classifier uses the same seat-dependent list (seated_pad_btns, P2's seat)",
         'r["seated_pad_btns"]' in src and "pt.p2().seat != null" in src)
    case("v8/tspeed_drive (fix)", "the game's refusal reads the same rule file", 'res://scripts/dev/drive_rule.json' in src
         and os.path.normpath(steptimes.DRIVE_RULE_PATH).endswith(os.path.normpath("FindingNaresh/scripts/dev/drive_rule.json")))


def autoq_forms():
    """v8 fix round (GPT results audit #7): autoq reads the generator file in the form live.py saves (speeds resolved)."""
    import autoq
    raw_p = os.path.join(HERE, "..", "live", "ghat.json")
    raw = json.load(open(raw_p, encoding="utf-8"))
    saved, _ = steptimes.resolve_tspeed(raw)                       # what the producer's walk.json holds
    case("autoq (fix)", "(the bug) the raw file differs from the saved walk", walkgate.walk_hash(raw) != walkgate.walk_hash(saved))
    case("autoq (fix)", "an unchanged walk with inherited speeds: the same walk", walkgate.walk_hash(autoq.load_walk(raw_p)) == walkgate.walk_hash(saved))
    tmp = os.path.join(HERE, "..", "..", "appdata", "tmp", "zz_ghat_speededit.json")
    ed = copy.deepcopy(raw)
    ed["steps"][1]["tspeed"] = 1                                     # a real speed change on an earlier step (2)
    json.dump(ed, open(tmp, "w", encoding="utf-8"))
    try:
        cw = walkgate.classify_walk(saved, autoq.load_walk(tmp), 13)
    finally:
        os.remove(tmp)
    case("autoq (fix)", "a speed change on step 2 refuses a point-14 resume", cw["mode"] == "refuse", cw["why"][:70])


def tspeed_1x_points():
    good_obs = {"meta": {"wall_ms": 1000, "stamp_ms": 900, "clock": "game", "time_scale": 1.0, "tps": 60}, "fields": {}}
    good_pt = {"clock": "game", "stamp_ms": 900, "real_wall_ms": 1000, "time_scale": 1.0, "tps": 60, "wall_ms": 900}
    F = walkgate.CLOCK_V
    case("v8/tspeed_1x_points", "(clean) a 1x / 60 observation and point: admitted",
         not walkgate.clock_rules(good_obs, F, "obs") and not walkgate.clock_rules(good_pt, F, "point"))
    o2 = copy.deepcopy(good_obs)
    o2["meta"].update(time_scale=2.0, tps=120)
    p2 = dict(good_pt, time_scale=2.0, tps=120)
    case("v8/tspeed_1x_points", "an observation taken at tspeed 2: refused", bool(walkgate.clock_rules(o2, F, "obs")))
    case("v8/tspeed_1x_points", "a point taken at tspeed 2: refused", bool(walkgate.clock_rules(p2, F, "point")))
    o3 = copy.deepcopy(good_obs)
    o3["meta"]["tps"] = 120
    case("v8/tspeed_1x_points", "1x but 120 ticks per s: refused", bool(walkgate.clock_rules(o3, F, "obs")))
    case("v8/tspeed_1x_points", "(running sample) a 2x +3 s observation is not a boundary: allowed",
         not walkgate.clock_rules(o2, F, "t3", boundary=False))
    # GPT audit #9: each field removed, both removed, invalid numbers -> refused; a legacy run (no clock in its identity) -> legacy
    for k in ("clock", "stamp_ms", "wall_ms", "time_scale", "tps"):
        o = copy.deepcopy(good_obs)
        del o["meta"][k]
        case("v8/tspeed_1x_points", "observation without %s: refused" % k, bool(walkgate.clock_rules(o, F, "obs")))
    for k in ("clock", "stamp_ms", "real_wall_ms"):
        p = dict(good_pt)
        del p[k]
        case("v8/tspeed_1x_points", "point without %s: refused" % k, bool(walkgate.clock_rules(p, F, "point")))
    o = copy.deepcopy(good_obs)
    del o["meta"]["clock"]
    del o["meta"]["stamp_ms"]
    case("v8/tspeed_1x_points", "observation without clock AND stamp_ms: refused (not read as legacy)", bool(walkgate.clock_rules(o, F, "obs")))
    for bad in (float("nan"), float("inf"), "900", None, True):
        o = copy.deepcopy(good_obs)
        o["meta"]["stamp_ms"] = bad
        case("v8/tspeed_1x_points", "stamp_ms %r: refused" % (bad,), bool(walkgate.clock_rules(o, F, "obs")))
    case("v8/tspeed_1x_points", "(legacy) a run with no clock in its identity: legacy rules", not walkgate.clock_rules({"meta": {}}, None, "obs"))
    case("v8/tspeed_1x_points", "an unknown clock format: refused", bool(walkgate.clock_rules(good_obs, "game-9", "obs")))


def main():
    call_flag()
    limit()
    tspeed_drive()
    drive_rule_shared()
    autoq_forms()
    tspeed_1x_points()
    print("%d / %d OK" % (sum(RES), len(RES)))
    return 0 if all(RES) else 1


if __name__ == "__main__":
    sys.exit(main())
