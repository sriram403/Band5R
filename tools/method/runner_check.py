"""Is the test runner honest? Offline: no game, no window, under a minute.

    python tools/method/runner_check.py

Runs the real tools/run_test.sh, test_plan.sh and run_test_headless.sh in throwaway
copies (appdata/tmp/runner_check) with a FAKE GAME in place of tools/run_game.sh.
The fake game takes its order from PlayTest.gd's own asked_order() (run as Python),
quits after a scenario that reloads the scene and fails whatever shares a launch
with an opening, as the real one does. Each point is tried on the clean files, then
with a fault planted: the clean one must pass and every planted one must be caught.
Not covered: PlayTest.gd compiling and running in the real engine.
"""
import os
import re
import shutil
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..")).replace("\\", "/")
WORK = ROOT + "/appdata/tmp/runner_check"
PT = "FindingNaresh/scripts/dev/PlayTest.gd"
NOISE = 300


# ---- the fake game ------------------------------------------------------------

def asked_order(text):
    """PlayTest.gd's asked_order(), its lines turned into Python."""
    m = re.search(r"^static func (asked_order)\(selection: String\) -> Array:\n((?:\t.*\n|\n)+)", text, re.M)
    body = m.group(2).replace("var ", "").replace(":=", "=")
    space = {}
    exec("def asked_order(selection):\n" + body, space)
    return space["asked_order"]


def fake_game(root, args):
    text = open(root + "/" + PT, encoding="utf-8").read()
    with open(root + "/launches.txt", "a", encoding="utf-8") as f:
        f.write(" ".join(args) + "\n")
    if "--import" in args:
        return 0
    opt = dict(a[2:].split("=", 1) for a in args if a.startswith("--") and "=" in a)
    only, gym, progress = opt["playtest"], opt.get("gym", ""), opt.get("progress", "")
    fake = [x.split(":") for x in os.environ.get("FAKE", "").split(",") if x]
    bad = {kind: [s for k, s in fake if k == kind] for kind in ("fail", "fps", "error", "drop", "crash", "hang")}
    key = gym + "|" + only
    say = lambda s: print(s, flush=True)

    def note(line):
        if progress:
            with open(progress, "a", encoding="utf-8", newline="") as f:
                f.write(line + "\n")

    if only == "live":
        say("[live] ready")
        return 0
    say("[test desktop] FAKE pid 1")
    presets = {"smoke": "SMOKE_GYM" if gym else "SMOKE_WORLD", "quick": "QUICK_GYM" if gym else "QUICK_WORLD"}
    if only in presets:
        order = re.findall(r'"(\w+)"', re.search(r"^const %s := (.*)$" % presets[only], text, re.M).group(1))
    else:
        order = asked_order(text)(only)
    done = set()
    if progress and os.path.exists(progress):
        done = {f[2] for f in (l.rstrip("\n").split("\t") for l in open(progress, encoding="utf-8")) if f[0] == "done" and f[1] == key}
    reloads = [re.search(r"func t_(\w+)", text[:m.start()][text[:m.start()].rindex("\nfunc "):]).group(1)
               for m in re.finditer(r'PlayTest\.resume = "[a-z]', text)]
    say("[test] plan " + ",".join(order))
    note("plan\t%s\t%s" % (key, ",".join(order)))
    fails = []
    for s in order:
        if s in done or s in bad["drop"]:
            continue
        with open(root + "/ran.txt", "a", encoding="utf-8") as f:
            f.write(s + "\n")
        say("[test] ---- %s ----" % s)
        print("[test] PASS  a check\n[rig] noise\n" * (NOISE // 2), end="")
        if s in bad["crash"]:
            return 1
        if s in bad["hang"]:
            time.sleep(3)
            return 1
        if s in bad["error"]:
            for _ in range(5):
                say("SCRIPT ERROR: planted in %s\n   at: t_%s (res://scripts/dev/PlayTest.gd:1)" % (s, s))
        mine = []
        if s in bad["fail"]:
            mine.append("the door opens")
        if s in bad["fps"]:
            mine.append("the storm keeps the frame rate (31 fps)")
        if only.startswith("opening") and not s.startswith("opening"):
            mine.append("the game is in opening mode")
        for m in mine:
            say("[test] FAIL  " + m)
            note("fail\t%s\t%s\t%s" % (key, s, m))
        fails += mine
        say("[test] time %s 1.0 s" % s)
        note("done\t%s\t%s" % (key, s))
        if s in reloads:
            break           # the scene reloaded: nothing after it runs
    say("[test] ==== %d failure(s) ====" % len(fails))
    for m in fails:
        say("[test]   - " + m)
    return 1 if fails else 0


# ---- running the real scripts ---------------------------------------------------

def find_sh():
    for c in (shutil.which("sh"), r"C:\Program Files\Git\bin\sh.exe", r"C:\Program Files\Git\usr\bin\sh.exe"):
        if c and os.path.exists(c):
            return c
    sys.exit("runner_check: no sh found")


class Copy:
    """A throwaway copy of the runner; `plant` = (file, old text, new text)."""

    def __init__(self, name, plant=None):
        self.root = WORK + "/" + name
        for f in ("tools/run_test.sh", "tools/test_plan.sh", "tools/run_test_headless.sh", PT):
            os.makedirs(os.path.dirname(self.root + "/" + f), exist_ok=True)
            text = open(ROOT + "/" + f, encoding="utf-8").read()
            if plant and plant[0] == f:
                assert text.count(plant[1]) == 1, "the plant for %s no longer fits %s" % (name, f)
                text = text.replace(plant[1], plant[2])
            with open(self.root + "/" + f, "w", encoding="utf-8", newline="\n") as out:
                out.write(text)
        os.makedirs(self.root + "/FindingNaresh/.godot")
        self.game = self.root + "/fake_game.sh"
        with open(self.game, "w", encoding="utf-8", newline="\n") as out:
            out.write('#!/bin/sh\nexec "%s" "%s" --fake "%s" "$@"\n' % (
                sys.executable.replace("\\", "/"), os.path.abspath(__file__).replace("\\", "/"), self.root))

    def run(self, *args, script="run_test.sh", **env):
        for f in ("launches.txt", "ran.txt"):
            if os.path.exists(self.root + "/" + f):
                os.remove(self.root + "/" + f)
        e = {k: v for k, v in os.environ.items() if k not in (
            "GYM", "ARGS", "LANE", "FAST", "ENGINE_ARGS", "TIMEOUT", "VERBOSE", "NO_CHECK", "SEGMENT", "LOG", "FAKE", "MPG_DATA")}
        e.update(GAME_CMD=self.game, GODOT=self.game, LOAD_CMD="echo 5|", NO_CHECK="1")
        e.update(env)
        t = time.time()
        p = subprocess.run([SH, "tools/" + script] + list(args), cwd=self.root, env=e, stdin=subprocess.DEVNULL, text=True,
                           stdout=subprocess.PIPE, stderr=subprocess.STDOUT, encoding="utf-8", errors="replace", timeout=50)
        self.secs, self.out, self.rc = time.time() - t, p.stdout, p.returncode
        read = lambda f: open(self.root + "/" + f, encoding="utf-8").read().splitlines() if os.path.exists(self.root + "/" + f) else []
        self.args, self.ran = read("launches.txt"), read("ran.txt")
        self.launches = [re.search(r"--playtest=(\S+)", a).group(1) for a in self.args if "--playtest=" in a]
        return self

    def file(self, name, lane=""):
        return open("%s/appdata/playtest%s/runs/%s" % (self.root, lane, name), encoding="utf-8").read()


def need(problems, ok, what):
    if not ok:
        problems.append(what)


# ---- the six points -------------------------------------------------------------

def p1(c, bad):
    c.run("mood,save")
    need(bad, c.ran == ["mood", "save"] and c.rc == 0 and "2 scenario(s), 0 failure(s) ====" in c.out,
         "mood,save ran %s, exit %d" % (c.ran, c.rc))
    c.run("bessi_save,mood,decoy_save")
    need(bad, c.ran == ["bessi_save", "mood", "decoy_save"] and c.rc == 0, "three with two reloads ran %s" % c.ran)
    order = asked_order(open(c.root + "/" + PT, encoding="utf-8").read())
    need(bad, order("save,mood,climb,mood") == ["mood", "climb", "save"], "one launch would run %s" % order("save,mood,climb,mood"))


def p2(c, bad):
    c.run("mood,solo,climb", FAKE="drop:solo")
    need(bad, c.rc == 4 and "INCOMPLETE, asked but not finished: solo\n" in c.out, "one never ran: exit %d" % c.rc)
    c.run("resume")
    need(bad, c.rc == 0 and c.ran == ["solo"], "resume after it ran %s, exit %d" % (c.ran, c.rc))
    c.run("smoke", FAKE="drop:mirrors")
    need(bad, c.rc == 4 and "finished: mirrors\n" in c.out, "one of smoke never ran: exit %d" % c.rc)
    c.run("mood,solo,save", FAKE="crash:solo")
    need(bad, c.rc == 3 and "finished: solo, save\n" in c.out and "broke off before its end" in c.out, "a crash: exit %d" % c.rc)
    c.run("mood,mooood")
    if c.secs >= 1.0:
        c.run("mood,mooood")            # a busy PC: one more try
    need(bad, c.rc == 2 and "mooood" in c.out and not c.args and c.secs < 1.0,
         "a typo: exit %d, %d launch(es), %.1f s" % (c.rc, len(c.args), c.secs))
    c.run("mood,solo", script="run_test_headless.sh", FAKE="drop:solo")
    need(bad, c.rc == 4 and "finished: solo" in c.out, "headless, one never ran: exit %d" % c.rc)


def p3(c, bad):
    c.run("opening,story,solo,save,opening_p2,title,mood")
    need(bad, c.launches == ["opening", "story", "solo,mood", "opening_p2", "title", "save"], "launches %s" % c.launches)
    need(bad, c.rc == 0 and "0 failure(s) ====" in c.out, "false failures, exit %d" % c.rc)
    need(bad, c.out.count("split into separate launches: opening | story | solo,mood | opening_p2 | title | save\n") == 1, "the split isn't said")
    c.run("mood,solo")
    need(bad, c.launches == ["mood,solo"] and "split" not in c.out, "a plain list was split")


def p4(c, bad):
    c.run("solo,mood,climb,audio")
    need(bad, c.ran == ["solo", "mood", "climb", "audio"], "ran %s" % c.ran)


def p5(c, bad):
    c.run("mood,perf", FAKE="fps:perf,fail:mood", LOAD_CMD="echo 81|blender")
    need(bad, c.out.count("PC load at the ") == 2 and "PC load at the start: CPU 81 %, other games or heavy programs: blender (HIGH)" in c.out,
         "the load isn't said at both ends")
    need(bad, re.search(r"- \[world\] perf: .*31 fps\)  \[RERUN ON A QUIET PC\]", c.out), "the frame-rate failure isn't marked")
    need(bad, c.out.count("RERUN") == 1 and c.rc == 1 and "2 failure(s) ====" in c.out, "marked too much, or passed: exit %d" % c.rc)
    c.run("mood,perf", FAKE="fps:perf")
    need(bad, "RERUN" not in c.out and "(ok)" in c.out and c.rc == 1, "a quiet PC was blamed")


def p6(c, bad):
    c.run("mood,solo,climb", FAKE="fail:mood,error:solo")
    lines = c.out.splitlines()
    need(bad, len(lines) < 25, "%d lines on the screen" % len(lines))
    for want in ("==== segment 1: world | mood,solo,climb ====", "[test] FAIL  the door opens", "SCRIPT ERROR: planted in solo",
                 "   at: t_solo (res://scripts/dev/PlayTest.gd:1)", "[test] time climb 1.0 s", "[test desktop] FAKE pid 1",
                 "==== RUN 'mood,solo,climb': 1 segment(s), 3 scenario(s), 1 failure(s) ====", "  - [world] mood: the door opens"):
        need(bad, lines.count(want) == 1, "not once on the screen: " + want)
    log = c.file("seg_1.log")
    need(bad, log.startswith("==== launch ") and log.count("[test] PASS") == 3 * (NOISE // 2) and log.count("SCRIPT ERROR") == 5
         and re.search(r"==== (\d+) failure\(s\) ====", log), "the log isn't the full text")
    need(bad, c.rc == 1 and c.file("summary.txt").startswith("==== RUN "), "exit %d or summary.txt" % c.rc)


def uses(c, bad):
    """Every use that worked before."""
    c.run("smoke")
    need(bad, c.rc == 0 and c.launches == ["smoke", "smoke"] and "--gym=base" in c.args[0] and "--gym" not in c.args[1], "smoke")
    c.run()
    need(bad, c.rc == 0 and c.launches == ["smoke", "smoke"], "no argument")
    c.run("set:opening")
    need(bad, c.rc == 0 and c.launches == ["opening", "opening_save", "opening_p2", "opening_skip", "opening_full"], "set:opening")
    c.run("mouse,taps", GYM="base", LANE="b", ARGS="--extent=4000 --nodraw", FAST="1", ENGINE_ARGS="--quiet", NO_CHECK="")
    need(bad, c.rc == 0 and "--headless --import" in c.args[0] and re.search(
        r"--fixed-fps 60 --disable-vsync --max-fps 0 --quiet -- --playtest=mouse,taps --gym=base --extent=4000 --nodraw --refocus=0 --progress=\S+/playtest_b/runs/progress.txt$",
        c.args[1]), "GYM / LANE / ARGS / FAST / ENGINE_ARGS / the compile check: %s" % c.args)
    need(bad, c.file("seg_1.log", "_b"), "lane b's log")
    c.run("mood", FAKE="hang:mood", TIMEOUT="1")
    need(bad, c.rc == 3, "TIMEOUT: exit %d" % c.rc)
    c.run("resume")
    need(bad, c.rc == 0 and c.ran == ["mood"], "resume after a hang")
    c.run("resume")
    need(bad, c.rc == 0 and "Nothing to resume" in c.out and not c.args, "resume with nothing to do")
    c.run("live")
    need(bad, "[live] ready" in c.out, "live's output is for tools/live.py")
    c.run("mood", VERBOSE="1")
    need(bad, c.out.count("[test] PASS") == NOISE // 2, "VERBOSE")
    c.run("a", "b")
    need(bad, c.rc == 2 and not c.args, "two arguments")
    c.run("mood,story", script="run_test_headless.sh")
    need(bad, c.rc == 0 and c.launches == ["mood", "story"], "headless: %s exit %d" % (c.launches, c.rc))
    plan = 'for p in smoke full set:opening set:gyms set:puzzles set:creatures set:driving set:world set:bessi set:return set:world_full; do test_plan $p; done | unknown_names'
    sh = lambda s: subprocess.run([SH, "-c", ". tools/test_plan.sh; " + s, "x"], cwd=c.root, text=True, capture_output=True)
    r = sh(plan)
    need(bad, r.returncode == 0 and r.stdout + r.stderr == "", "the plans name scenarios that don't exist: %s" % (r.stdout + r.stderr))
    for one in ("ramp,c2_more", "ghat_heat,ghat_looks,ghat_net,ghat_places,ghat_jug,ghat_spring,ghat_marks"):
        need(bad, sh("test_plan " + one).stdout == "|" + one + "\n", "tools/method_run.sh's list was split: " + one)
    game = open(c.root + "/" + PT, encoding="utf-8").read()
    run = game[game.index("\nfunc _run()"):game.index("\nstatic func asked_order")]
    need(bad, "asked_order(selection)" in run and '_append_progress("plan\\t' in run and 'log_line("plan "' in run,
         "PlayTest's _run doesn't use asked_order or say its plan")


T, G = "tools/run_test.sh", "tools/test_plan.sh"
POINTS = [
    ("1 nothing is lost after save", p1, [
        ("save shares a launch", (G, 'if (s == "save") last = 1\n\t\t\telse if (s in alone ||', 'if (')),
        ("PlayTest leaves save where it is", (PT, 'if s != "save" and not s in order:', "if not s in order:"))]),
    ("2 asked is compared with done", p2, [
        ("nobody compares", (T, 'missing() { echo "$SEGMENTS" | not_done "$PROGRESS" | in_a_line; }', "missing() { :; }")),
        ("names aren't checked", (T, 'wrong=$(echo "$SEGMENTS" | unknown_names | in_a_line)', "wrong="))]),
    ("3 launches that can't disturb each other", p3, [
        ("an opening shares a launch", (G, "s in alone || s ~ /^opening/", "s in alone"))]),
    ("4 the asked order", p4, [
        ("PlayTest sorts them its own way", (PT, '\tif "save" in selection.split(","):\n\t\torder.append', '\torder.sort()\n\tif "save" in selection.split(","):\n\t\torder.append'))]),
    ("5 a busy PC is said", p5, [
        ("a busy PC counts as quiet", (T, "level=HIGH", "level=ok"))]),
    ("6 a short screen, a full log", p6, [
        ("everything on the screen", (T, '[ -n "$VERBOSE" ] ||', "true ||")),
        ("the log is cut too", (T, '| tee -a "$seg_log" | screen', '| screen | tee -a "$seg_log"'))]),
    ("+ every existing use", uses, []),
]


def attempt(job):
    name, test, plant = job
    bad = []
    try:
        test(Copy(name, plant), bad)
    except Exception as e:
        bad.append("%s: %s" % (type(e).__name__, e))
    return bad


def main():
    t0 = time.time()
    shutil.rmtree(WORK, ignore_errors=True)
    jobs, rows = [], []
    for i, (title, test, plants) in enumerate(POINTS):
        rows.append((title, None))
        jobs.append(("p%d" % i, test, None))
        for k, (what, plant) in enumerate(plants):
            rows.append((title, what))
            jobs.append(("p%d_plant%d" % (i, k), test, plant))
    with ThreadPoolExecutor(8) as pool:
        results = list(pool.map(attempt, jobs))
    wrong = 0
    for (title, planted), bad in zip(rows, results):
        broken = any(re.match(r"\w+(Error|Expired): ", b) for b in bad)      # the check itself fell over: proves nothing
        ok = not broken and (bool(bad) if planted else not bad)
        wrong += not ok
        if planted:
            print("%s     planted: %s -> %s" % ("ok  " if ok else "FAIL", planted, bad[0] if bad else "NOT CAUGHT"))
        else:
            print("%s %s%s" % ("ok  " if ok else "FAIL", title, "".join("\n       " + b for b in bad)))
    print("RUNNER_CHECK %s: %d of %d as expected, %.0f s" % ("FAIL" if wrong else "PASS", len(rows) - wrong, len(rows), time.time() - t0))
    if not wrong:
        shutil.rmtree(WORK, ignore_errors=True)
    return 1 if wrong else 0


if __name__ == "__main__":
    if sys.argv[1:2] == ["--fake"]:
        sys.exit(fake_game(sys.argv[2], sys.argv[3:]))
    SH = find_sh()
    sys.exit(main())
