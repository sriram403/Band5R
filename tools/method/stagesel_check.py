"""Adoption part S (spec 12 R1 / F5, 2026-12-03): the staged-resume SELECTOR, proved offline both ways.

The naked `python tools/method/stagesel.py <walk> <dir> <step> <point>` passes an EMPTY current identity, so it is no
eligibility proof (review F5). This check calls the selector the way its real caller does:
  positive  stagesel.select(producer folder, the producer's own walk, its failed step, run/<i>, the producer's OWN
            identity) -> must pick exactly point run/<i> (the failed step's own start).
  negative  the same, but the identity's `game` hash changed by one character (a game edit) -> must go FRESH, and every
            searched point must name the game-code reason.
  caller    `STAGE=1 FROM_POINT=<run>/<i> python tools/live.py --gate-check --walk <producer walk.json> --from <step>`
            in THIS copy (the real caller, the live identity of this copy): printed for the record; with
            EXPECT=pick it must print "STAGE from '<step>' (point <run>/<i>", with EXPECT=fresh "STAGE fresh: ".
Usage: python tools/method/stagesel_check.py <producer run folder> [<point index>]   (index default: the run's
       end.json failed_index). The folder may live in another copy (read only); it is copied into this copy's
       points folder for the caller case (the caller reads only there).
Exit 0 = every case as expected; 1 = not. One line per case + a verdict line.
"""
import json
import os
import shutil
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, HERE)
import stagesel  # noqa: E402

POINTS = os.path.join(ROOT, "appdata", "playtest", "FindingNaresh", "live", "points")


def main(a):
    src = os.path.abspath(a[0])
    run = os.path.basename(src.rstrip("/\\"))
    load = lambda n: json.load(open(os.path.join(src, n), encoding="utf-8"))
    rr, walk, end = load("run.json"), load("walk.json"), load("end.json")
    i = int(a[1]) if len(a) > 1 else int(end.get("failed_index"))
    names = [s.get("name", "") for s in walk.get("steps", [])]
    target, pid = names[i], "%s/%d" % (run, i)
    ident = dict(rr.get("identity") or {})
    bad = []
    pos = stagesel.select(os.path.dirname(src), walk, target, pid, ident)
    ok = pos["from"] == target and pos["point"] == pid
    print("positive (producer identity %s): %s -> %s" % (ident.get("game"), "PICK " + pos["point"] if pos["from"] else
                                                       "FRESH", "ok" if ok else "WRONG (%s)" % pos["why"]))
    if not ok:
        bad.append("positive")
    neg_id = dict(ident)
    g = neg_id.get("game") or "0"
    neg_id["game"] = ("1" if g[0] != "1" else "2") + g[1:]
    neg = stagesel.select(os.path.dirname(src), walk, target, pid, neg_id)
    rows_ok = bool(neg["search"]) and all(any(w.startswith("game code ") for w in s["why"]) for s in neg["search"])
    ok = neg["from"] is None and rows_ok
    print("negative (game %s): %s, %d point(s) searched, game reason on each: %s -> %s" % (
        neg_id["game"], "FRESH" if neg["from"] is None else "PICK " + neg["point"], len(neg["search"]), rows_ok,
        "ok" if ok else "WRONG"))
    if not ok:
        bad.append("negative")
    # the real caller, this copy's live identity
    dst = os.path.join(POINTS, run)
    if os.path.normcase(dst) != os.path.normcase(src):
        if os.path.exists(dst):
            shutil.rmtree(dst)
        shutil.copytree(src, dst)
    env = dict(os.environ, STAGE="1", AUTOQ="0", FROM_POINT=pid)
    p = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "live.py"), "--gate-check", "--walk",
                        os.path.join(src, "walk.json"), "--from", target], cwd=ROOT, env=env, capture_output=True,
                       text=True, encoding="utf-8", errors="replace")
    last = [ln for ln in p.stdout.splitlines() if ln.startswith("STAGE ")]
    print("caller (this copy's identity): %s" % (last[-1][:220] if last else "NO STAGE LINE (rc %d: %s)" % (
        p.returncode, (p.stdout + p.stderr).strip()[-300:])))
    exp = os.environ.get("EXPECT")
    if exp == "pick" and not (last and last[-1].startswith("STAGE from '%s' (point %s," % (target, pid))):
        bad.append("caller pick")
    if exp == "fresh" and not (last and last[-1].startswith("STAGE fresh: ")):
        bad.append("caller fresh")
    if not last:
        bad.append("caller printed no STAGE line")
    print("STAGESEL CHECK %s %s%s" % ("PASS" if not bad else "FAIL", pid, "" if not bad else ": " + ", ".join(bad)))
    return 0 if not bad else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
