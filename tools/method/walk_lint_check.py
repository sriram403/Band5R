"""The walk tools' own check, without a game, under a minute (2026-12-23):  python tools/method/walk_lint_check.py

  faults    one bad walk per fault kind: walk_lint.py names it, at its step, and nothing else
  driver    walk_lint.py's kinds, pads and axes are the ones LiveControl.gd reads (they can't drift apart)
  walks     every walk in tools/live passes; the ones that truly have a fault are listed by name (KNOWN)
  wrappers  play_walk.sh and record_walk.sh stop on a bad walk file, before the game guard
  dry       tools/live.py with a stand-in for the game: the dry check's list (the game's + the log's), exit 7
  endings   a run that broke off names its own step and reason, never an older run's
  screen    walk_screen.sed drops the noise and keeps every line other tools read
The dry check inside the game (LiveControl.gd) is NOT covered here: it needs the game.
"""
import glob
import json
import os
import re
import shutil
import subprocess
import sys
import threading
import time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, HERE)
import walk_end  # noqa: E402
import walk_lint  # noqa: E402

LIVE = os.path.join(ROOT, "tools", "live")
TMP = os.path.join(ROOT, "appdata", "tmp", "walk_lint_check")
BASH = r"C:\Program Files\Git\usr\bin\bash.exe" if os.name == "nt" else "bash"
# files in tools/live that are not walks: plain command lists, sent with `tools/live.py @<file>`
KNOWN = {"f3_fuel.json": "not a walk", "f3_to_recall.json": "not a walk"}
FAILS = []


def rec(name, ok, got=""):
    print("%s %s%s" % ("PASS" if ok else "FAIL", name, "" if ok else ": got %s" % str(got)[:600]), flush=True)
    if not ok:
        FAILS.append(name)


def good():
    return {"name": "t", "setup": [], "steps": [
        {"name": "one", "max": 20, "do": [{"do": "call", "fn": "place_player", "args": ["p1", "expr:Vector3(1, 0, 1)", 0.0]},
                                         {"do": "down", "key": "W"}, {"do": "wait", "s": 1}, {"do": "up", "key": "w"}],
         "expect": [{"name": "a", "expr": "true", "within": 1}]},
        {"name": "two", "needs": ["a"], "do": [{"do": "look", "who": 1, "at": [0, 1, 2]}, {"do": "until", "expr": "true", "max": 3, "late": True}],
         "expect": [{"name": "b", "expr": "true", "within": 1, "late": True}]}]}


def faults(fns):
    call = lambda fn, *a: {"do": "call", "fn": fn, "args": list(a)}
    # fault kind -> (the action put first in step 2, or a change to the walk; the words its line must have)
    rows = [
        ("unknown action", {"do": "wlak", "to": [0, 0, 0]}, "unknown action \"wlak\" (did you mean \"walk\"?)"),
        ("no action at all", {"key": "E"}, "\"do\" is missing"),
        ("missing key", {"do": "wait"}, "\"s\" is missing"),
        ("misspelt key", {"do": "walk", "to": [0, 0, 0], "arive": 1}, "unknown key \"arive\" (did you mean \"arrive\"?)"),
        ("unknown function", call("place_playr", "p1"), "no function \"place_playr\" (did you mean \"place_player\"?)"),
        ("too few arguments", call("place_player", "p1"), "takes 3 argument(s) (p, pos, yaw), got 1"),
        ("too many arguments", call("engine_on", 1, 2, 3, 4, 5, 6), "engine_on takes"),
        ("a number for a player", call("place_player", 1, "expr:Vector3(0, 0, 0)", 0.0), "\"p\" got 1 where a player is needed"),
        ("a list for a position argument", call("place_player", "p1", [0, 0, 0], 0.0), "\"pos\" got [0, 0, 0] where a Vector3"),
        ("text for a number argument", call("place_player", "p1", "expr:Vector3(0, 0, 0)", "north"), "\"yaw\" got \"north\" where a number"),
        ("a player sent by spawn", dict(call("place_player", "p1", None, 0), do="spawn"), "sent as plain text by \"spawn\""),
        ("unknown key name", {"do": "tap", "key": "Esc"}, "unknown key name \"Esc\""),
        ("unknown pad button", {"do": "pad_tap", "btn": "L1"}, "unknown button \"L1\""),
        ("unknown pad axis", {"do": "pad_axis", "axis": "LZ", "v": 1}, "unknown axis \"LZ\""),
        ("unknown mouse button", {"do": "mouse", "btn": "rigt", "down": False}, "unknown button \"rigt\""),
        ("who is not 1 or 2", {"do": "look", "who": 3, "at": [0, 0, 0]}, "\"who\" must be 1 or 2"),
        ("a bad position", {"do": "look", "at": "p1().position"}, "\"at\" must be [x, y, z]"),
        ("text for a number", {"do": "wait", "s": "2"}, "\"s\" must be a number"),
        ("a key left down", {"do": "down", "key": "Shift"}, "key SHIFT is pressed and never released"),
        ("a pad button left down", {"do": "pad_down", "btn": "X"}, "pad button X is pressed and never released"),
        ("a mouse button left down", {"do": "mouse", "btn": "right", "down": True}, "right mouse button is pressed and never released"),
        ("a repeated expect name", lambda w: w["steps"][1]["expect"][0].update(name="a"), "expect \"a\": step 1 has an expect with this name"),
        ("a repeated step name", lambda w: w["steps"][1].update(name="one"), "step 2 \"one\": step 1 has the same name"),
        ("a misspelt step key", lambda w: w["steps"][1].update(alow=[]), "unknown key \"alow\" (did you mean \"allow\"?)"),
        ("a misspelt expect key", lambda w: w["steps"][1]["expect"][0].update(witin=1), "unknown key \"witin\" (did you mean \"within\"?)"),
        ("an expect that checks nothing", lambda w: w["steps"][1]["expect"][0].pop("expr"), "\"expr\" is missing"),
        ("a need nobody set", lambda w: w["steps"][1].update(needs=["zz"]), "needs \"zz\", which no earlier step expects"),
        ("a bad test speed", lambda w: w["steps"][1].update(tspeed=3), "tspeed 3 is not 1 or 2"),
        ("a creature call not declared", {"do": "creature_call"}, "creature_call needs"),
    ]
    rec("faults: the clean walk they start from passes", walk_lint.lint(good(), fns) == ([], []), walk_lint.lint(good(), fns))
    for name, change, words in rows:
        w = good()
        if callable(change):
            change(w)
        else:
            w["steps"][1]["do"].insert(0, change)
        p, _n = walk_lint.lint(w, fns)
        rec("faults: %s" % name, len(p) == 1 and words in p[0] and "step 2" in p[0], p)
    w = good()
    w["steps"][1]["do"].insert(0, {"do": "down", "key": "E"})
    w["steps"][1]["do"].insert(1, {"do": "down", "key": "e"})
    w["steps"][1]["do"].append({"do": "up", "key": "E"})
    p, _n = walk_lint.lint(w, fns)
    rec("faults: a key pressed twice", len(p) == 1 and "pressed again" in p[0], p)
    w = good()
    w["steps"][0]["do"].insert(0, {"do": "up", "key": "Q"})
    rec("faults: a release never pressed is a note, not a stop", walk_lint.lint(w, fns)[0] == [] and len(walk_lint.lint(w, fns)[1]) == 1)
    # today's walk (2026-12-23) with its two faults a file can show, both named in one go
    with open(os.path.join(LIVE, "wwstart.json"), encoding="utf-8") as f:
        w = json.load(f)
    w["steps"][0]["do"][0]["args"][0] = 1
    w["steps"][2]["expect"][0]["name"] = w["steps"][1]["expect"][0]["name"]
    p, _n = walk_lint.lint(w, fns)
    rec("faults: today's recording, both faults at once", len(p) == 2 and p[0].startswith("step 1 ") and p[1].startswith("step 3 "), p)


def driver():
    with open(os.path.join(ROOT, "FindingNaresh", "scripts", "dev", "LiveControl.gd"), encoding="utf-8") as f:
        src = f.read()
    body = src[src.index("func _do(c: Dictionary)"):src.index("func _spawn_helper(")]
    arms = set(re.findall(r'^\t\t"(\w+)":$', body, re.M))
    rec("driver: the kinds are LiveControl's", arms == set(walk_lint.KINDS), arms ^ set(walk_lint.KINDS))
    for name in ("PAD", "AXIS"):
        block = re.search(r"const %s := \{(.*?)\}" % name, src, re.S).group(1)
        want = set(re.findall(r'"(\w+)":', block))
        rec("driver: %s names" % name, want == set(getattr(walk_lint, name)), want ^ set(getattr(walk_lint, name)))
    # every key the actions read is a key the pre-flight knows
    read = set(re.findall(r'\bc(?:\.get\(|\[)"(\w+)"', body)) - {"do"}
    known = {k for must, may in walk_lint.KINDS.values() for k in must + may}
    rec("driver: every key an action reads is known", read <= known, read - known)


def walks(fns):
    n, bad = 0, {}
    for p in sorted(glob.glob(os.path.join(LIVE, "*.json"))):
        name = os.path.basename(p)
        if name.endswith(".times.json"):
            continue
        n += 1
        with open(p, encoding="utf-8") as f:
            problems, notes = walk_lint.lint(json.load(f), fns)
        if problems:
            bad[name] = problems
            print("  %s: %s" % (name, "; ".join(problems)))
        for x in notes:
            print("  note, %s: %s" % (name, x))
    odd = [k for k in set(bad) | set(KNOWN) if k not in bad or k not in KNOWN or KNOWN[k] not in bad[k][0]]
    rec("walks: %d files, %d pass, %d known not to be walks" % (n, n - len(bad), len(KNOWN)), n > 80 and not odd, odd)


def wrappers():
    p = os.path.join(LIVE, "zz_lint_check.json")
    w = good()
    w["steps"][1]["do"].insert(0, {"do": "tap", "key": "Esc"})
    with open(p, "w", encoding="utf-8") as f:
        json.dump(w, f)
    try:
        for tool in ("play_walk.sh", "record_walk.sh"):
            # --from a step with no point: were the pre-flight to miss it, the gate check would still start no game
            env = dict(os.environ, NO_MAKE="1", LANE="zz")
            env.pop("FROM_POINT", None)
            r = subprocess.run([BASH, "-lc", "tools/%s zz_lint_check --from two" % tool], cwd=ROOT, env=dict(env, CHERE_INVOKING="1"),
                               capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=50)
            out = r.stdout.strip().splitlines()
            rec("wrappers: %s stops, names the step, ends plainly" % tool, r.returncode == 7 and
                any("step 2 \"two\"" in ln and "Esc" in ln for ln in out) and not any(ln.startswith("ok: ") for ln in out) and
                out[-1] == "WALK END: NOT STARTED the walk file has problems (listed above)", (r.returncode, r.stdout, r.stderr))
    finally:
        os.remove(p)
        shutil.rmtree(os.path.join(ROOT, "appdata", "videos_zz"), ignore_errors=True)


def put(path, d):
    with open(path + ".tmp", "w", encoding="utf-8") as f:
        json.dump(d, f)
    os.replace(path + ".tmp", path)


def client(play):
    """tools/live.py --walk against a stand-in for the game: play(live folder, run folder, message, log) -> its answer."""
    live = os.path.join(TMP, "live")
    shutil.rmtree(live, ignore_errors=True)
    os.makedirs(live)
    logp = os.path.join(ROOT, "appdata", "live_run_zz.log")
    with open(logp, "w", encoding="utf-8") as f:
        f.write("[live] ready\n")
    with open(os.path.join(live, "walk.log"), "w", encoding="utf-8") as f:
        f.write("step 9 an older run's step (3 s, frame 9)\nFAIL an older run's failure\nFAILED t in 9 s\n")
    walkp = os.path.join(TMP, "walk.json")
    with open(walkp, "w", encoding="utf-8") as f:
        json.dump(good(), f)

    def log(text):
        with open(logp, "a", encoding="utf-8", newline="\n") as f:
            f.write(text + "\n")

    def game():
        cmd = os.path.join(live, "cmd.json")
        for _ in range(600):
            if os.path.exists(cmd):
                break
            time.sleep(0.05)
        time.sleep(0.1)
        with open(cmd, encoding="utf-8") as f:
            msg = json.load(f)
        run = os.path.join(live, "points", msg["run"])
        os.makedirs(run)
        put(os.path.join(live, "res.json"), dict(play(live, run, msg, log), id=msg["id"]))

    t = threading.Thread(target=game, daemon=True)
    t.start()
    r = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "live.py"), "--walk", walkp, "--fresh"], cwd=ROOT,
                       env=dict(os.environ, LANE="zz", LIVE_DIR=live), capture_output=True, text=True, encoding="utf-8",
                       errors="replace", timeout=50)
    t.join(5)
    os.remove(logp)
    return r.returncode, r.stdout + r.stderr


def dry_round(run, log, tried, problems):
    for where, err in tried:
        log("[dry] " + where)
        if err:
            log("ERROR: %s\n   at: get_node (scene/main/node.cpp:1)" % err)
    log("[dry] end: %d expressions read" % len(tried))
    put(os.path.join(run, "dry.json"), {"problems": problems})
    for _ in range(200):
        if os.path.exists(os.path.join(run, "dry_verdict.json")):
            break
        time.sleep(0.05)
    with open(os.path.join(run, "dry_verdict.json"), encoding="utf-8") as f:
        return json.load(f)


def dry_and_endings():
    seen = {}

    def stops(live, run, msg, log):
        v = dry_round(run, log, [("step 1 \"one\", expect \"a\"", ""), ("step 2 \"two\", expect \"b\"", "Node not found: \"Yard\"")],
                      [{"where": "step 1 \"one\", expect \"a\"", "expr": "p1().is_dead", "error": "Invalid named index 'is_dead'"}])
        seen["stop"] = v
        return {"ok": False, "refused": "dry check", "fail": "x", "problems": v["problems"]}
    rc, out = client(stops)
    rec("dry: both expressions named (the game's and the log's), exit 7", rc == 7 and seen["stop"]["verdict"] == "STOP" and
        "2 expression(s)" in out and "is_dead" in out and "Node not found" in out and "\"late\": true" in out, (rc, out))
    rec("dry: a dry check's log error is not taken for the walk's own", not os.path.exists(os.path.join(TMP, "live", "abort")))
    rec("endings: an older run's lines are not shown", "older run" not in out, out)

    def breaks(live, run, msg, log):
        seen["ok"] = dry_round(run, log, [("step 1 \"one\", expect \"a\"", "")], [])
        with open(os.path.join(live, "walk.log"), "w", encoding="utf-8") as f:
            f.write("step one (0 s, frame 4)\nPASS a (0.1 s)\nstep two (1 s, frame 30)\n")
        log("[walk] step two (1 s, frame 30)\nSCRIPT ERROR: Invalid access to property 'phase' on a null instance.")
        for _ in range(100):
            if os.path.exists(os.path.join(live, "abort")):
                break
            time.sleep(0.05)
        return {}                        # a script error broke the walk off: no reason in the answer
    rc, out = client(breaks)
    rec("dry: nothing wrong = the walk goes on", seen["ok"] == {"verdict": "OK", "problems": []}, seen["ok"])
    rec("endings: a broken-off run names its own step and reason", rc == 1 and
        "RESULT: FAILED at two: script error: SCRIPT ERROR: Invalid access to property 'phase'" in out and "None" not in
        [ln for ln in out.splitlines() if ln.startswith("RESULT")][0], (rc, out))

    # record_walk.sh's last lines: today's case, an older run's record lying there
    parts = os.path.join(TMP, "parts")
    points = os.path.join(TMP, "points")
    for d in (parts, points):
        shutil.rmtree(d, ignore_errors=True)
        os.makedirs(d)
    clog = os.path.join(TMP, "client.log")
    with open(clog, "w", encoding="utf-8") as f:
        f.write(out)
    run = walk_end.ending(out)[0]
    old = {"step": "1 the menu", "run": "t_20261223_161437_1", "point": "t_20261223_161437_1/0"}
    put(os.path.join(points, "t_last_fail.json"), old)
    cmd = [sys.executable, os.path.join(HERE, "walk_end.py"), clog, points, "t", parts]
    r = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8")
    rec("endings: an older run's record is not used", r.stdout.startswith("FAILED at two: script error") and not os.listdir(parts), (r.stdout, os.listdir(parts)))
    put(os.path.join(points, "t_last_fail.json"), {"step": "two", "run": run, "point": run + "/1"})
    subprocess.run(cmd, capture_output=True)
    kept = {n: open(os.path.join(parts, n), encoding="utf-8").read() for n in sorted(os.listdir(parts))}
    rec("endings: this run's own record gives the resume point", kept == {
        "gate_point": run + "/1", "gate_step": "two", "resume_point": run + "/1", "resume_step": "two"}, kept)
    line = walk_end.ending("RUN r1 (points: x)\nstep one (0 s, frame 1)\nno answer in 180 s\n")
    rec("endings: a game that never answered", line == ("r1", "FAILED at one: no answer in 180 s"), line)


def screen():
    keep = ["RUN t_1 (points: x)", "RESULT: FAILED at two: " + "y" * 500, "REFUSED (gate, before any input): z", "GATE layer 1+2: SAME ",
            "PASS a (0.1 s)", "FAIL two: 'walk' did not work", "FAILED t in 9 s", "DONE t in 9 s", "START fresh: why", "LOOK FIRST: a.png",
            "gate: layer 1+2 DIFFERENT before any input", "marker at frame 12", "a line nobody listed"]
    drop = ["  speed: tspeed 1.0 (asked 1; engine 1.00x, 60 ticks/s); limit: unmeasured (max 60 s)", "shot: x.png", "p1: {\"pos\":[1]}",
            "creatures: []", "naresh: {\"pos\":[1]}", "step times: none written (status)", "run t_1; inputs sent 4, dropped by the gate 0",
            "inputs held at the failure picture: []; presses dropped", "gate: layer 1+2 SAME (t/1)"]
    text = "\n".join(keep + drop + ["step one (0 s, frame 4)", "FAIL " + "q" * 900]) + "\n"
    r = subprocess.run([BASH, "-lc", "sed -uE -f tools/method/walk_screen.sed"], cwd=ROOT, env=dict(os.environ, CHERE_INVOKING="1"),
                       input=text.encode(), capture_output=True)
    out = r.stdout.decode().replace("\r", "").splitlines()
    rec("screen: what tools read is whole, the noise is gone", out[:len(keep)] == keep and out[len(keep)] == "step one (0 s)" and
        len(out) == len(keep) + 2 and len(out[-1]) < 340, (out, r.stderr))


def main():
    t0 = time.time()
    os.makedirs(TMP, exist_ok=True)
    fns = walk_lint.functions()
    faults(fns)
    driver()
    walks(fns)
    wrappers()
    dry_and_endings()
    screen()
    shutil.rmtree(TMP, ignore_errors=True)
    print("WALK LINT CHECK: %s in %.0f s" % ("all passed" if not FAILS else "%d FAILED: %s" % (len(FAILS), "; ".join(FAILS)), time.time() - t0))
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
