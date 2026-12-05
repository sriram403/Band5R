"""Adoption leftover (2026-12-03): a snag's side pictures must not start inside a body (C0's picture "a" started inside
the van hull). PlayTest.shot_side logs, per picture, what the camera point is inside ("camera inside: nothing" or the
body names; its placement ray now hits from inside: plant shot_inside_old = the old ray, which could not).

python tools/method/snag_shot_check.py <run> [<run>...]
  PASS when the run's game.log has at least one shot_side line and every one reads "camera inside: nothing".
  A run made with PLANT=shot_inside_old where a picture starts inside the van FAILS (camera inside: Camper).
"""
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
PTS = [os.path.join(HERE, "..", "..", "appdata", d, "FindingNaresh", "live", "points") for d in ("playtest", "playtest_b")]


def check(run):
    log = next((os.path.join(p, run, "game.log") for p in PTS if os.path.exists(os.path.join(p, run, "game.log"))), None)
    if log is None:
        print("FAIL %s: no game.log kept for the run" % run)
        return False
    lines = [x for x in open(log, encoding="utf-8", errors="replace") if "[test] shot_side" in x]
    inside = [re.sub(r".*/", "", x.strip()) for x in lines if not x.rstrip().endswith("camera inside: nothing")]
    if not lines:
        print("FAIL %s: no shot_side picture line" % run)
        return False
    if inside:
        print("FAIL %s: %d of %d pictures start inside a body: %s" % (run, len(inside), len(lines), "; ".join(inside)))
        return False
    print("PASS %s: %d pictures, every camera outside" % (run, len(lines)))
    return True


if __name__ == "__main__":
    ok = all([check(r) for r in sys.argv[1:]])
    print("RESULT: %s" % ("PASS" if ok else "FAIL"))
    sys.exit(0 if ok else 1)
