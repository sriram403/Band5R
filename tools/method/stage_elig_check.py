"""Adoption B5 check stage/refuse_missing (2026-12-03): a stage record without a valid, empty refusal list is never
staged, by the selector (tools/method/stagesel.py) NOR by the game (StageV2.eligibility), each on its own.

  python tools/method/stage_elig_check.py offline   the selector on copies of a real producer point (no game)
  python tools/method/stage_elig_check.py live      one game; staged resumes sent to it past the selector

Copies: the producer run PRODUCER (tower step 10, index 9: its point is eligible as recorded) is copied to new run
folders whose 9.json `stage` has: `refuse` deleted (missing), `refuse` = ["b5 planted reason"] (nonempty),
`refuse` = "x" (badtype), and the untouched copy (control).
offline: the selector, given the producer's own identity, picks <copy>/9 for the control only; for missing /
nonempty / badtype point 9's reasons name the refusal. Plant SEL_OLD=1 (the old .get) -> missing picked -> FAIL.
live: STAGE_DIRECT=1 (test-only: the selector bypassed) sends missing / nonempty / badtype as staged resumes to ONE
game: each is refused by the game BEFORE the setup: the client's FAIL names "REFUSED before setup", the game prints
"[stage] REFUSED before setup", and no step began, nothing was restored, no input was sent (no "[walk] step" /
"resumed" line, the game's input trace empty). Then the normal path with SEL_OLD=1 (the selector guard off, the game
guard on): the selector picks missing/9 and the game refuses it. Plant PLANT=stage_refuse_old (the game guard off):
the direct missing send is loaded (a step begins) -> FAIL. Results append to appdata/method/stage_elig_check.txt.
"""
import json
import os
import shutil
import subprocess
import sys
import time

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "tools", "method"))
LIVE = os.path.join(ROOT, "appdata", "playtest", "FindingNaresh", "live")
POINTS = os.path.join(LIVE, "points")
PRODUCER = os.environ.get("B5_PRODUCER", "tower_20261203_122346_13116")
IDX = 9
CASES = {"missing": "del", "nonempty": ["b5 planted reason"], "badtype": "x", "control": None}
BASH = r"C:\Program Files\Git\usr\bin\bash.exe"


def make_copies():
    stamp = time.strftime("%H%M%S")
    out = {}
    for name, how in CASES.items():
        run = "b5%s_%s" % (name, stamp)
        dst = os.path.join(POINTS, run)
        shutil.copytree(os.path.join(POINTS, PRODUCER), dst)
        pp = os.path.join(dst, "%d.json" % IDX)
        p = json.load(open(pp, encoding="utf-8"))
        if how == "del":
            p["stage"].pop("refuse", None)
        elif how is not None:
            p["stage"]["refuse"] = how
        json.dump(p, open(pp, "w", encoding="utf-8"))
        out[name] = run
    return out


def producer_walk():
    return json.load(open(os.path.join(POINTS, PRODUCER, "walk.json"), encoding="utf-8"))


def offline():
    import stagesel
    walk = producer_walk()
    target = walk["steps"][IDX]["name"]
    ident = json.load(open(os.path.join(POINTS, PRODUCER, "run.json"), encoding="utf-8"))["identity"]
    runs = make_copies()
    miss, lines = [], []
    for name, run in runs.items():
        s = stagesel.select(POINTS, walk, target, "%s/%d" % (run, IDX), ident)
        first = s["search"][0] if s["search"] else {}
        lines.append("%s: picked %s; point %d reasons %s" % (name, s["point"] or "none", IDX, first.get("why")))
        picked9 = s["point"] == "%s/%d" % (run, IDX)
        if name == "control":
            if not picked9:
                miss.append("control not picked (%s)" % s["why"])
        else:
            if picked9:
                miss.append("%s picked at point %d" % (name, IDX))
            elif not any(w.startswith("refused: ") for w in first.get("why", [])):
                miss.append("%s: point %d's reasons name no refusal" % (name, IDX))
    return miss, lines


def sh(args, env=None, timeout=120):
    p = subprocess.run([BASH, "-c", args], cwd=ROOT, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                       text=True, encoding="utf-8", errors="replace", timeout=timeout)
    return p.returncode, p.stdout


def client(run, walkfile, target, extra):
    env = dict(os.environ, STAGE="1", AUTOQ="0", FROM_POINT="%s/%d" % (run, IDX), **extra)
    env.pop("LANE", None)
    p = subprocess.run([sys.executable, "tools/live.py", "--walk", walkfile, "--from", target], cwd=ROOT, env=env,
                       stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, encoding="utf-8", errors="replace",
                       timeout=240)
    return p.returncode, p.stdout


def live():
    plant = os.environ.get("PLANT", "")
    runs = make_copies()
    walk = producer_walk()
    target = walk["steps"][IDX]["name"]
    walkfile = os.path.join("appdata", "tmp", "b5_walk.json")
    os.makedirs(os.path.join(ROOT, "appdata", "tmp"), exist_ok=True)
    json.dump(walk, open(os.path.join(ROOT, walkfile), "w", encoding="utf-8"), indent=1)
    tok =subprocess.run([sys.executable, "tools/method/lanelock.py", "acquire", "stage_elig_check", str(os.getpid()),
                          "b5"], cwd=ROOT, stdout=subprocess.PIPE, text=True).stdout.strip()
    if not tok:
        return ["lane a busy: not run"], []
    miss, lines = [], []
    runlog = os.path.join(ROOT, "appdata", "live_run.log")
    try:
        rc, g = sh("python tools/method/godot_guard.py")
        if rc != 0:
            return ["guard refused: " + g.strip()], []
        for f in ("log_seen", "walk.log", "instance.json", "res.json", "cmd.json", "abort"):
            try:
                os.remove(os.path.join(LIVE, f))
            except OSError:
                pass
        env = dict(os.environ, LANE_TOKEN=tok, WALK_PROFILE="play")
        env.pop("LANE", None)
        env["MPG_DATA"] = os.path.join(ROOT, "appdata", "playtest").replace("\\", "/")
        fx = (" --method-fixture=" + plant) if plant else ""
        launch = ("nohup tools/run_game.sh --resolution 1600x900 --position 4000,0 -- --playtest=live --refocus=0 "
                  "--lane= --shots-dir=res://_shots%s > appdata/live_run.log 2>&1 &" % fx)
        subprocess.run([BASH, "-c", launch], cwd=ROOT, env=env)
        for _ in range(90):
            time.sleep(2)
            t = open(runlog, encoding="utf-8", errors="replace").read() if os.path.exists(runlog) else ""
            if "[live] ready" in t or "SCRIPT ERROR" in t or "Parse Error" in t:
                break
        t = open(runlog, encoding="utf-8", errors="replace").read()
        if "[live] ready" not in t:
            return ["the game didn't start: " + t[-400:]], []
        sends = [("direct " + n, runs[n], {"STAGE_DIRECT": "1"}) for n in ("missing", "nonempty", "badtype")]
        if not plant:
            sends.append(("selector off (SEL_OLD=1) missing", runs["missing"], {"SEL_OLD": "1"}))
        else:
            sends = sends[:1]
        for label, run, extra in sends:
            before = len(open(runlog, encoding="utf-8", errors="replace").read().splitlines())
            crc, out = client(run, walkfile, target, extra)
            time.sleep(1)
            after = open(runlog, encoding="utf-8", errors="replace").read().splitlines()[before:]
            refused_c = "REFUSED before setup" in out
            refused_g = any(ln.startswith("[stage] REFUSED before setup") for ln in after)
            began = [ln for ln in after if ln.startswith("[walk] step ") or "resumed (STAGED)" in ln]
            sel_line = next((ln for ln in out.splitlines() if ln.startswith("STAGE")), "")
            lines.append("%s: client rc %s, client refusal %s, game refusal %s, steps begun %d; %s" % (
                label, crc, refused_c, refused_g, len(began), sel_line[:120]))
            if not (refused_c and refused_g) or began:
                miss.append("%s: not refused before setup (client %s, game %s, began %s)" % (label, refused_c, refused_g, began[:1]))
                break   # the world may be changed now: no later send is trustworthy in this game
        # (inputs: the game sends them only from the setup and the steps; a refusal returns before the setup, so "no
        # step begun" + the refusal line in the game's log is the receipt; the code order is LiveControl's start)
    finally:
        rc, out = sh("tools/method/stop_lane.sh --own")
        lines.append(out.strip().splitlines()[-1] if out.strip() else "stop: no output")
        subprocess.run([sys.executable, "tools/method/lanelock.py", "release", tok], cwd=ROOT)
    return miss, lines


def main(mode):
    plant = ", ".join("%s=%s" % (k, os.environ[k]) for k in ("SEL_OLD", "PLANT") if os.environ.get(k))
    miss, lines = offline() if mode == "offline" else live()
    verdict = "PASS" if not miss else "FAIL"
    msg = "%s stage/refuse_missing %s%s: %s" % (time.strftime("%H:%M:%S"), mode, (" plant " + plant) if plant else "",
                                                verdict + (" (" + "; ".join(miss) + ")" if miss else ""))
    os.makedirs(os.path.join(ROOT, "appdata", "method"), exist_ok=True)
    with open(os.path.join(ROOT, "appdata", "method", "stage_elig_check.txt"), "a", encoding="utf-8") as f:
        f.write(msg + "\n" + "".join("    " + ln + "\n" for ln in lines))
    print("\n".join(lines))
    print(msg)
    return 0 if verdict == "PASS" else 1


if __name__ == "__main__":
    if len(sys.argv) != 2 or sys.argv[1] not in ("offline", "live"):
        print(__doc__)
        sys.exit(2)
    sys.exit(main(sys.argv[1]))
