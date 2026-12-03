"""Adoption B3 (2026-12-03): the stop script and the WALK END line, checked live (spec 4 B3, review R5).

  python tools/method/stop_lane_check.py 1      stop MID-WALK from outside (+ a concurrent lane-b walk that must survive)
  python tools/method/stop_lane_check.py 2      a busy lane / a guard refusal: both entry points end <= 10 s, last line
                                                "WALK END: REFUSED ...", exit 3 (no game started)
  python tools/method/stop_lane_check.py 3      an ordinary walk ending by itself: its own cleanup (--own) leaves the game
                                                gone, the lane free and "WALK END: FAILED ..." last (the walk fails on
                                                purpose: v8untilfail)
  python tools/method/stop_lane_check.py 4      an ordinary RECORDING to DONE still finalizes (an mp4, WALK END: DONE)
  python tools/method/stop_lane_check.py 5      a stop while the game BOOTS: every pid of the walk's tree the check saw
                                                (tracked by the check itself from the launch) is gone, the lock free
Plants (env, passed through to the tools): STOP_LANE_OLD=1 (check 1 must FAIL: the wrapper and the lock survive a
game-only stop: a deliberately missed live child), END_LINE_OFF=1 (check 2 must FAIL: no end line).
Before the stop, check 1 captures the launch's identity from the live system: the lock token + owner pid, the owner's
process tree (pid + creation time: python live.py, tee, the bash wrappers, the Godot pair), the game's own pid
(instance.json). After it, each is checked GONE by pid + creation time in a fresh process listing (not the finder),
the lock is acquired and released by this check, and lane b's game, wrapper and lock are checked ALIVE.
One line per case; last line "STOP_LANE_CHECK <n> PASS|FAIL <why>". Appends to appdata/method/stop_lane_check.txt.
"""
import json
import os
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, HERE)
import lanelock  # noqa: E402
import lanestop  # noqa: E402

BASH = r"C:\Program Files\Git\usr\bin\bash.exe"
OUT = os.path.join(ROOT, "appdata", "method", "stop_lane_check.txt")
TMP = os.path.join(ROOT, "appdata", "tmp")
# a short recording that ends DONE (cases 2 and 4). Port to main (2026-12-03): adopt used walk `snagsmoke`, which needs
# puzzle #7 test helpers main lacks; main's own `gateprobe_clean` (2 steps, ~10 game s, no make file: NO_MAKE=1)
REC_DONE = "NO_MAKE=1 tools/record_walk.sh gateprobe_clean --fresh"


def start(cmd, env_extra, log):
    env = dict(os.environ, **env_extra)
    f = open(log, "w", encoding="utf-8")
    return subprocess.Popen([BASH, "-c", cmd], cwd=ROOT, env=env, stdout=f, stderr=subprocess.STDOUT), f


def lines(log):
    try:
        return [ln.rstrip("\r\n") for ln in open(log, encoding="utf-8", errors="replace")]
    except OSError:
        return []


def wait_for(log, text, mx):
    t0 = time.time()
    while time.time() - t0 < mx:
        if any(text in ln for ln in lines(log)):
            return True
        time.sleep(0.5)
    return False


def last_line(log):
    ls = [ln for ln in lines(log) if ln.strip()]
    return ls[-1] if ls else ""


def alive(procs, cap):
    return [p for p, d in cap.items() if p in procs and procs[p]["created"] == d["created"]]


def cleanup(lane):
    subprocess.run([BASH, "tools/method/stop_lane.sh", lane], cwd=ROOT, env=dict(os.environ, STOP_LANE_OLD="", STOP_GRACE="5"),
                   capture_output=True)


def case1():
    why = []
    la, lb = os.path.join(TMP, "slc1_a.out"), os.path.join(TMP, "slc1_b.out")
    walk = "AUTOQ=0 tools/play_walk.sh slcwait --fresh"     # one 60 game s wait (tools/live/make_slcwait.py)
    pa, fa = start(walk, {"LANE": ""}, la)
    pb, fb = start(walk, {"LANE": "b"}, lb)
    if not (wait_for(la, "step 1 ", 120) and wait_for(lb, "step 1 ", 120)):
        why.append("a walk never reached step 2 (a: %s | b: %s)" % (last_line(la)[:80], last_line(lb)[:80]))
        cleanup("")
        cleanup("b")
        return why, {}
    time.sleep(2)
    sa, sb = lanestop.state(""), lanestop.state("b")
    cap_a = {int(p): d for p, d in sa["targets"].items()}
    cap_b = {int(p): d for p, d in sb["targets"].items()}
    names = sorted(set(d["name"] for d in cap_a.values()))
    rec = {"lock_a": sa["lock"], "lock_b": sb["lock"], "a_pids": {p: d["name"] for p, d in cap_a.items()},
           "b_pids": {p: d["name"] for p, d in cap_b.items()}}
    if not any(n.lower().startswith("godot") for n in names) or not any(n.lower() == "python.exe" for n in names):
        why.append("the captured lane-a tree lacks the game or live.py: %s" % names)
    try:
        inst = json.load(open(os.path.join(lanestop.live_dir(""), "instance.json"), encoding="utf-8"))
        rec["instance_pid"] = inst.get("pid")
        if int(inst.get("pid", -1)) not in cap_a:
            why.append("the game's own pid %s is not in the captured tree" % inst.get("pid"))
    except (OSError, ValueError) as e:
        why.append("no instance.json (%s)" % e)
    t0 = time.time()
    r = subprocess.run([BASH, "tools/method/stop_lane.sh"], cwd=ROOT, capture_output=True, text=True, errors="replace")
    rec["stop"] = {"rc": r.returncode, "s": round(time.time() - t0, 1), "out": r.stdout.strip()[-300:]}
    time.sleep(2)
    procs = lanestop.listing()
    a = alive(procs, cap_a)
    if a:
        why.append("lane a still alive after the stop: %s" % ", ".join("%d %s" % (p, procs[p]["name"]) for p in a))
    tok, h = lanelock.acquire("stop_lane_check", os.getpid(), "check1", lanestop.live_dir(""))
    if tok:
        lanelock.release(tok, lanestop.live_dir(""))
    else:
        why.append("lane a's lock still held: %s" % h)
    b_alive = alive(procs, cap_b)
    if sorted(b_alive) != sorted(cap_b):
        why.append("lane b was hit: alive %d of %d captured" % (len(b_alive), len(cap_b)))
    if not lanelock.holder(lanestop.live_dir("b")):
        why.append("lane b's lock is gone")
    rec["a_last_line"] = last_line(la)
    rec["graceful"] = rec["a_last_line"].startswith("WALK END:")
    # lane b ends by itself (its 60 s wait, then its expect's end): its own end line
    pb.wait(timeout=180)
    rec["b_last_line"] = last_line(lb)
    # its 60 s until never comes true: the walk ends FAILED "'until' did not work" by itself, never by the stop
    if not rec["b_last_line"].startswith("WALK END: FAILED") or "did not work" not in rec["b_last_line"] or \
            "stop requested" in rec["b_last_line"]:
        why.append("lane b's walk did not end on its own wait: %r" % rec["b_last_line"][:160])
    try:
        pa.wait(timeout=30)
    except subprocess.TimeoutExpired:
        pass
    fa.close()
    fb.close()
    if why:
        cleanup("")
    return why, rec


def case2():
    why, rec = [], {}
    sleeper = subprocess.Popen([sys.executable, "-c", "import time; time.sleep(90)"])
    tok, h = lanelock.acquire("stop_lane_check_holder", sleeper.pid, "busy", lanestop.live_dir(""))
    if not tok:
        sleeper.kill()
        return ["could not hold the lane for the test: %s" % h], rec
    try:
        for name, cmd in (("play_walk", "AUTOQ=0 tools/play_walk.sh v8untilfail --fresh"),
                          ("record_walk", REC_DONE)):
            log = os.path.join(TMP, "slc2_%s.out" % name)
            t0 = time.time()
            p, f = start(cmd, {"LANE": ""}, log)
            try:
                rc = p.wait(timeout=10)
            except subprocess.TimeoutExpired:
                p.kill()
                rc = None
            f.close()
            dt = round(time.time() - t0, 1)
            ll = last_line(log)
            rec[name + " busy"] = {"rc": rc, "s": dt, "last": ll}
            if rc is None:
                why.append("%s did not end within 10 s on a busy lane" % name)
            elif ll != "WALK END: REFUSED lane busy" or rc != 3:
                why.append("%s on a busy lane: exit %s, last line %r" % (name, rc, ll[:100]))
    finally:
        lanelock.release(tok, lanestop.live_dir(""))
        sleeper.kill()
    # the guard's refusal (a fake game of this copy's lane a, GUARD_INJECT): both entry points
    fake = "99999\t%s\\tools\\godot\\Godot_v4.7.1-stable_win64.exe --path %s/FindingNaresh -- --playtest=live --lane= " % (
        ROOT, ROOT.replace("\\", "/"))
    for name, cmd in (("play_walk", "AUTOQ=0 tools/play_walk.sh v8untilfail --fresh"),
                      ("record_walk", REC_DONE)):
        log = os.path.join(TMP, "slc2g_%s.out" % name)
        t0 = time.time()
        p, f = start(cmd, {"LANE": "", "GUARD_INJECT": fake}, log)
        try:
            rc = p.wait(timeout=10)
        except subprocess.TimeoutExpired:
            p.kill()
            rc = None
        f.close()
        ll = last_line(log)
        rec[name + " guard"] = {"rc": rc, "s": round(time.time() - t0, 1), "last": ll}
        if rc != 3 or not ll.startswith("WALK END: REFUSED guard: a game of this copy runs in lane 'a'"):
            why.append("%s on a guard refusal: exit %s, last line %r" % (name, rc, ll[:120]))
    if lanelock.holder(lanestop.live_dir("")):
        why.append("the lane is still held after the refusals")
    return why, rec


def case3():
    why, rec = [], {}
    log = os.path.join(TMP, "slc3.out")
    p, f = start("AUTOQ=0 tools/play_walk.sh v8untilfail --fresh", {"LANE": ""}, log)
    rc = p.wait(timeout=240)
    f.close()
    ll = last_line(log)
    rec = {"rc": rc, "last": ll, "stop_line": [x for x in lines(log) if x.startswith("stop: ")][-1:]}
    if rc != 1 or not ll.startswith("WALK END: FAILED"):
        why.append("exit %s, last line %r (exit 1, WALK END: FAILED ... needed)" % (rc, ll[:120]))
    if not any("gone (verified" in x for x in rec["stop_line"]):
        why.append("its own stop did not verify: %s" % rec["stop_line"])
    st = lanestop.state("")
    if st["games"] or lanelock.holder(lanestop.live_dir("")):
        why.append("after it: games %s, lock %s" % (st["games"], st["lock"]))
    return why, rec


def track(root_pid, seen):
    """Add the tree under root_pid (the check's own bash) to seen {pid: {name, created}}; returns the listing."""
    procs = lanestop.listing()
    found = lanestop.tree(procs, root_pid) if root_pid in procs else []
    # the Godot pair hangs off an MSYS process that exits (exec): not reachable by parent pid; the finder names it
    found += [p for p in lanestop.game_pids(procs, "", []) if p not in found]
    for p in found:
        seen.setdefault(p, {"name": procs[p]["name"], "created": procs[p]["created"]})
    return procs


def case5():
    """A stop while the game BOOTS (no ready line yet, no instance.json, the walk's pipeline not started): the check
    tracks the walk's whole tree itself from its launch until after the stop; every pid it ever saw must be gone."""
    why, rec, seen = [], {}, {}
    log = os.path.join(TMP, "slc5.out")
    runlog = os.path.join(ROOT, "appdata", "live_run.log")
    p, f = start("AUTOQ=0 tools/play_walk.sh slcwait --fresh", {"LANE": ""}, log)
    t0 = time.time()
    booting = False
    while time.time() - t0 < 60:
        procs = track(p.pid, seen)
        if any(d["name"].lower().startswith("godot") for q, d in seen.items() if q in procs):
            booting = True
            break
        time.sleep(0.3)
    try:
        ready = "[live] ready" in open(runlog, encoding="utf-8", errors="replace").read()
    except OSError:
        ready = False
    rec["stopped_at_boot"] = booting and not ready
    if not rec["stopped_at_boot"]:
        why.append("not a boot-time stop (game seen %s, ready line %s)" % (booting, ready))
    sp, sf = start("tools/method/stop_lane.sh", {"LANE": ""}, os.path.join(TMP, "slc5_stop.out"))
    while sp.poll() is None:              # keep tracking while the stop works (children started meanwhile count)
        track(p.pid, seen)
        time.sleep(0.3)
    sf.close()
    rec["stop"] = {"rc": sp.returncode, "out": " | ".join(lines(os.path.join(TMP, "slc5_stop.out")))[-300:]}
    time.sleep(2)
    procs = lanestop.listing()
    a = alive(procs, {q: d for q, d in seen.items() if q != p.pid})
    rec["tracked"] = {q: d["name"] for q, d in seen.items()}
    if a:
        why.append("still alive after the stop: %s" % ", ".join("%d %s" % (q, procs[q]["name"]) for q in a))
    if lanelock.holder(lanestop.live_dir("")):
        why.append("the lane lock is still held")
    if sp.returncode != 0:
        why.append("the stop's exit %s" % sp.returncode)
    try:
        p.wait(timeout=20)
    except subprocess.TimeoutExpired:
        p.kill()
    f.close()
    if why:
        cleanup("")
    return why, rec


def case4():
    why = []
    log = os.path.join(TMP, "slc4.out")
    mp4 = os.path.join(ROOT, "appdata", "videos", "gateprobe_clean.mp4")
    t_start = time.time()
    p, f = start(REC_DONE, {"LANE": ""}, log)
    rc = p.wait(timeout=400)
    f.close()
    ll = last_line(log)
    ok_mp4 = os.path.exists(mp4) and os.path.getmtime(mp4) >= t_start and os.path.getsize(mp4) > 10000
    rec = {"rc": rc, "last": ll, "mp4": mp4 if ok_mp4 else "missing/old"}
    if rc != 0 or ll != "WALK END: DONE" or not ok_mp4:
        why.append("exit %s, last line %r, mp4 %s" % (rc, ll[:100], rec["mp4"]))
    return why, rec


def case6():
    """A stop that NAMES lane a (`stop_lane.sh a`, as tools/method/lane_sentinel.sh documents) mid-walk: lane a's game
    carries `--lane=` (empty) and lives in appdata/playtest; the stop must find it, its wrapper and its lock (found
    2026-12-03 by the B5 check: "game gone (verified: 0 pids)" while the game ran on). Plant LANE_A_RAW=1 FAILS."""
    why, rec = [], {}
    log = os.path.join(TMP, "slc6.out")
    try:   # the last run's walk.log read "step 1" before play_walk removed it (the plant run's capture came too early)
        os.remove(os.path.join(lanestop.live_dir(""), "walk.log"))
    except OSError:
        pass
    p, f = start("AUTOQ=0 tools/play_walk.sh slcwait --fresh", {"LANE": ""}, log)
    if not wait_for(os.path.join(lanestop.live_dir(""), "walk.log"), "step 1", 90):
        why.append("the walk never reached step 1")
    st = lanestop.state("")
    cap = {int(q): d for q, d in st["targets"].items()} if isinstance(st.get("targets"), dict) else {}
    rec["captured"] = {q: d.get("name") for q, d in cap.items()}
    if not any(str(d.get("name", "")).lower().startswith("godot") for d in cap.values()):
        why.append("no game captured before the stop (the check's own view)")
    sp, sf = start("tools/method/stop_lane.sh a", {"LANE": ""}, os.path.join(TMP, "slc6_stop.out"))
    sp.wait(timeout=90)
    sf.close()
    rec["stop"] = {"rc": sp.returncode, "out": " | ".join(lines(os.path.join(TMP, "slc6_stop.out")))[-300:]}
    time.sleep(2)
    procs = lanestop.listing()
    a = alive(procs, cap)
    if a:
        why.append("still alive after `stop_lane.sh a`: %s" % ", ".join("%d %s" % (q, procs[q]["name"]) for q in a))
    if lanelock.holder(lanestop.live_dir("")):
        why.append("the lane lock is still held")
    try:
        p.wait(timeout=30)
    except subprocess.TimeoutExpired:
        p.kill()
    f.close()
    if why:
        cleanup("")
    return why, rec


def main(a):
    n = a[0] if a else "1"
    fn = {"1": case1, "2": case2, "3": case3, "4": case4, "5": case5, "6": case6}[n]
    plants = [k for k in ("STOP_LANE_OLD", "END_LINE_OFF", "LANE_A_RAW") if os.environ.get(k) == "1"]
    why, rec = fn()
    line = "STOP_LANE_CHECK %s %s%s%s" % (n, "PASS" if not why else "FAIL", " [plants %s]" % ",".join(plants) if plants else "",
                                         "" if not why else ": " + "; ".join(why))
    print(json.dumps(rec, indent=1, default=str)[:3000])
    print(line)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "a", encoding="utf-8") as f:
        f.write("%s %s\n" % (time.strftime("%Y-%m-%d %H:%M:%S"), line))
    return 0 if not why else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
