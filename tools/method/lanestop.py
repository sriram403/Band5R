"""Stop ONE lane of this copy for real (adoption B3, 2026-12-03; spec 4 B3 + review R5 / F3): the game AND, on an
external stop, the wrapper that owns the lane (play_walk.sh / record_walk.sh, their live.py, tee, the game launcher),
by EXACT pid, verified from sources that do not share the finder's blind spot.

Why (bench, notes/adopt/adopt_result_S_C0_B.md B3): the old stop asked godot_guard's finder before and after a kill
and stopped the game only. A stop mid-walk left play_walk.sh, its live.py and tee alive holding the lane lock until
live.py's own 30 s STALLED rule (or its 180 s timeout); the next walk read "lane busy". (A "booting game missed by
the finder" seen on the bench was the bench's own error: the stop ran in another copy's folder. Idea test 2's
"game gone (verified)" with the game alive 4 min stays untraced.) A boot-time stop of this script's first version
orphaned the walk's `live.py | tee` pipeline (started after the capture): the owner tree is captured again right
before the kill, and children of every killed pid are swept.

    python tools/method/lanestop.py stop [lane] [--own]      exit 0 = verified gone (+ lane free), 4 = not
    python tools/method/lanestop.py state [lane]             the lane's identity now (JSON): what a stop would act on

  --own   the lane's OWNER cleans up after its own walk (play_walk.sh / record_walk.sh at their end): quit the game,
          kill what is left of it, verify; the wrappers and the lock are the caller's (it releases the lock itself).
  default an EXTERNAL stop (a person or a watcher aborting a run): (1) graceful: the abort file into the lane's live
          folder: the game FAILs the walk ("abort"), the owner gets its result, keeps its evidence, prints its WALK END
          line and frees the lock; wait up to STOP_GRACE s (25); (2) what is still alive then is killed bottom-up:
          the lock owner's whole process tree, captured BEFORE any kill, plus every game pid; never this command's
          own ancestry; (3) a lock whose owner is dead is removed (same token re-read first).
Verification (both modes): every captured pid is gone (a pid alive with the same creation time = still alive), no
Godot process names this copy + lane (the finder), the game's own pid from instance.json is gone, and (external)
the lane lock can be held. A failed process query is "not verified", never "gone" (fail closed).
Game pids come from three sources: godot_guard's finder, the game's own instance.json pid (with its creation time
and a Godot exe name), and the Godot processes in the owner's tree (a booting game has no instance.json yet).
"""
import json
import os
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, HERE)
import godot_guard  # noqa: E402
import lanelock  # noqa: E402


class QueryFailed(Exception):
    pass


def listing():
    """Every process: {pid: {ppid, name, created, cmd}}. Raises QueryFailed (fail closed)."""
    ps = ("Get-CimInstance Win32_Process | ForEach-Object { \"$($_.ProcessId)`t$($_.ParentProcessId)`t$($_.Name)`t"
          "$($_.CreationDate.ToString('o'))`t$($_.CommandLine)\" }")
    r = subprocess.run(["powershell.exe", "-NoProfile", "-NonInteractive", "-Command", ps], capture_output=True,
                       text=True, errors="replace")
    out = {}
    for ln in r.stdout.splitlines():
        p = ln.rstrip("\r").split("\t", 4)
        if len(p) < 4 or not p[0].isdigit():
            continue
        out[int(p[0])] = {"ppid": int(p[1]) if p[1].isdigit() else -1, "name": p[2], "created": p[3],
                          "cmd": p[4] if len(p) > 4 else ""}
    if r.returncode != 0 or len(out) < 5:
        raise QueryFailed("process query rc %d, %d processes, %s" % (r.returncode, len(out), r.stderr.strip()[:200]))
    return out


def ancestry(procs, pid):
    seen = set()
    while pid in procs and pid not in seen:
        seen.add(pid)
        pid = procs[pid]["ppid"]
    seen.add(pid)
    return seen


def tree(procs, root):
    """root and every descendant (by parent pid), deepest first."""
    kids = {}
    for p, d in procs.items():
        kids.setdefault(d["ppid"], []).append(p)
    out, todo = [], [(root, 0)]
    seen = set()
    while todo:
        p, depth = todo.pop()
        if p in seen:
            continue
        seen.add(p)
        out.append((depth, p))
        for c in kids.get(p, []):
            if procs.get(c, {}).get("created", "") >= procs.get(p, {}).get("created", ""):   # a reused parent pid
                todo.append((c, depth + 1))
    return [p for _, p in sorted(out, reverse=True) if p in procs]


def live_dir(lane):
    return os.path.join(ROOT, "appdata", "playtest" + ("_" + lane if lane else ""), "FindingNaresh", "live")


def game_pids(procs, lane, owner_tree):
    """{pid: source} for this copy's lane's game processes."""
    out = {}
    lines = ["%d\t%s" % (p, d["cmd"]) for p, d in procs.items() if d["name"].lower().startswith("godot")]
    for ln in godot_guard.mine(lines, lane):
        out[int(ln.split("\t")[0])] = "finder"
    try:
        inst = json.load(open(os.path.join(live_dir(lane), "instance.json"), encoding="utf-8"))
        ip = int(inst.get("pid", -1))
        if ip in procs and procs[ip]["name"].lower().startswith("godot") and \
                os.path.normcase(os.path.abspath(str(inst.get("dir", "")))).startswith(os.path.normcase(ROOT)):
            out.setdefault(ip, "instance.json")
    except (OSError, ValueError, TypeError):
        pass
    for p in owner_tree:
        if procs.get(p, {}).get("name", "").lower().startswith("godot"):
            out.setdefault(p, "owner tree")
    return out


def state(lane):
    procs = listing()
    mine = ancestry(procs, os.getpid())
    lk = lanelock.read(live_dir(lane))
    owner = int(lk.get("pid", -1)) if lk else -1
    owner_alive = lk is not None and lanelock.pid_alive(owner)
    otree = [p for p in tree(procs, owner) if p not in mine] if owner_alive and owner in procs else []
    games = game_pids(procs, lane, otree)
    want = {p: {"name": procs[p]["name"], "created": procs[p]["created"], "why": games.get(p, "owner tree"),
                "cmd": procs[p]["cmd"][:160]} for p in list(otree) + list(games) if p in procs and p not in mine}
    return {"lane": lane or "a", "lock": lk, "owner_alive": owner_alive, "owner_tree": otree, "games": games,
            "targets": want}


def kill(pid):
    subprocess.run(["taskkill", "/PID", str(pid), "/F"], capture_output=True)


def still_alive(procs, captured):
    """captured {pid: {created}}: those alive with the SAME creation time."""
    return [p for p, d in captured.items() if p in procs and procs[p]["created"] == d["created"]]


def verify(lane, captured, external):
    why = []
    try:
        procs = listing()
    except QueryFailed as e:
        return ["not verified: " + str(e)]
    a = still_alive(procs, captured)
    if a:
        why.append("still alive: " + ", ".join("%d %s" % (p, procs[p]["name"]) for p in a))
    orphans = [p for p, d in procs.items() if d["ppid"] in captured and p not in captured
               and d["created"] >= captured[d["ppid"]]["created"]]
    if external and orphans:
        why.append("orphaned children of stopped pids: " + ", ".join("%d %s" % (p, procs[p]["name"]) for p in orphans))
    g = game_pids(procs, lane, [])
    if g:
        why.append("a game of this lane runs: " + ", ".join("%d (%s)" % (p, s) for p, s in g.items()))
    if external:
        h = lanelock.holder(live_dir(lane))
        if h:
            why.append("the lane lock is held by live pid %s (%s)" % (h.get("pid"), h.get("owner")))
    return why


def stop(lane, own):
    try:
        st = state(lane)
    except QueryFailed as e:
        print("stop: lane '%s' NOT VERIFIED: %s" % (lane or "a", e))
        return 4
    captured = dict(st["targets"])
    live = live_dir(lane)
    if own:
        # the owner's own cleanup: the game quits by command, then whatever is left of it is killed
        subprocess.run([sys.executable, os.path.join(ROOT, "tools", "live.py"), "--quit", "--timeout", "8"],
                       env=dict(os.environ, LANE=lane), capture_output=True)
        t0 = time.time()
        while time.time() - t0 < 15:
            try:
                if not game_pids(listing(), lane, []) and not still_alive(listing(), {p: d for p, d in captured.items() if p in st["games"]}):
                    break
            except QueryFailed:
                pass
            time.sleep(1)
        try:
            procs = listing()
        except QueryFailed as e:
            print("stop: lane '%s' NOT VERIFIED: %s" % (lane or "a", e))
            return 4
        mine = ancestry(procs, os.getpid())
        for p in list(game_pids(procs, lane, [])) + [p for p in captured if p in st["games"]]:
            if p in procs and p not in mine:
                kill(p)
        captured = {p: d for p, d in captured.items() if p in st["games"]}
    else:
        if st["owner_alive"]:
            with open(os.path.join(live, "abort"), "w", encoding="utf-8") as f:
                f.write("stop requested (tools/method/lanestop.py stop, an external stop)")
            grace = float(os.environ.get("STOP_GRACE", "25"))
            t0 = time.time()
            while time.time() - t0 < grace:
                time.sleep(1)
                if not verify(lane, captured, True):
                    break
            print("stop: graceful wait %.0f s (abort file): %s" % (time.time() - t0,
                  "the owner ended on its own" if not verify(lane, captured, True) else "still running: killing"))
        try:
            procs = listing()
        except QueryFailed as e:
            print("stop: lane '%s' NOT VERIFIED: %s" % (lane or "a", e))
            return 4
        mine = ancestry(procs, os.getpid())
        # bottom-up: the owner's tree captured AGAIN now (a walk's `live.py | tee` pipeline starts only once the game is
        # ready: a boot-time stop's first capture missed it and it was orphaned), the first capture, any game pid now
        owner = int(st["lock"].get("pid", -1)) if st["lock"] else -1
        fresh = tree(procs, owner) if owner in procs and lanelock.pid_alive(owner) and \
            procs[owner]["created"] == captured.get(owner, procs[owner])["created"] else []
        order = [p for p in fresh if p not in mine] + [p for p in st["owner_tree"] if p not in fresh] + \
            [p for p in game_pids(procs, lane, []) if p not in fresh and p not in st["owner_tree"]]
        for p in order:
            if p in procs and p not in mine and (p not in captured or procs[p]["created"] == captured[p]["created"]):
                kill(p)
                captured.setdefault(p, {"name": procs[p]["name"], "created": procs[p]["created"]})
        # a child started between the capture and its parent's kill: children of every killed pid, until none
        for _ in range(3):
            time.sleep(0.5)
            try:
                procs = listing()
            except QueryFailed:
                break
            late = [p for p, d in procs.items() if d["ppid"] in captured and p not in captured and p not in mine
                    and d["created"] >= captured[d["ppid"]]["created"]]
            if not late:
                break
            for p in late:
                kill(p)
                captured[p] = {"name": procs[p]["name"], "created": procs[p]["created"]}
        h = lanelock.read(live)
        if h is not None and not lanelock.pid_alive(h.get("pid")):
            h2 = lanelock.read(live)
            if h2 is not None and h2.get("token") == h.get("token"):
                try:
                    os.remove(lanelock.lock_path(live))
                except OSError:
                    pass
    time.sleep(1.5)
    why = verify(lane, captured, not own)
    if why:
        time.sleep(3)
        why = verify(lane, captured, not own)
    if why:
        print("stop: lane '%s' STILL RUNNING / NOT VERIFIED: %s" % (lane or "a", "; ".join(why)))
        return 4
    print("stop: lane '%s' %s gone (verified: %d pid(s) by creation time, no game of this lane, %s)" % (
        lane or "a", "game" if own else "game and its owner", len(captured), "lock left to its owner" if own else "lock free"))
    return 0


def main(a):
    own = "--own" in a
    a = [x for x in a if x != "--own"]
    if a[:1] == ["stop"]:
        return stop(godot_guard.norm_lane(a[1] if len(a) > 1 else os.environ.get("LANE", "")), own)
    if a[:1] == ["state"]:
        try:
            print(json.dumps(state(godot_guard.norm_lane(a[1] if len(a) > 1 else os.environ.get("LANE", ""))), indent=1))
            return 0
        except QueryFailed as e:
            print("NOT VERIFIED: %s" % e)
            return 4
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
