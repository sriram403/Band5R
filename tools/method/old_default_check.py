"""Adoption R9 (2026-12-03, the review's "old default" gap): check a staged run's receipt of what the OLD path (no STAGE)
would have chosen, kept by the game in run.json ("old_default", written by tools/live.py old_default_receipt).

python tools/method/old_default_check.py <staged run> [--doctor]
  PASS when: the receipt exists; its identity equals the run's own identity (matching identity); and re-deciding NOW
  (walkgate.default_start + walkgate.admit, read-only, on the run's own walk and identity) gives the same choice: the
  plain default's from / point / mode, and the explicit --from's refused-or-admitted choice.
  --doctor: the offline wrong-choice control: the recorded choice flipped in memory (fresh <-> resume, refused <->
  admitted) -> the check must FAIL.
Limit (say so): it re-decides now, so run it before the next run of the same walk changes the walk's last_fail or
qualified points (a staged run never writes last_fail: no_last_fail).
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, ".."))
import live  # noqa: E402  (tools/live.py: LIVE, old_default_receipt)


def main(a):
    doctor = "--doctor" in a
    run = [x for x in a if not x.startswith("--")][0]
    pts = os.path.join(live.LIVE, "points")
    rj = json.load(open(os.path.join(pts, run, "run.json"), encoding="utf-8"))
    od = rj.get("old_default")
    fails = []
    if not isinstance(od, dict):
        print("FAIL old_default: no receipt in %s/run.json" % run)
        return 1
    if doctor:
        d = od["default"]
        d["from"] = None if d.get("from") else "<doctored>"
        e = od["explicit"]
        e["choice"] = "rv1 gate evaluation" if e["choice"].startswith("fresh") else "fresh (refused)"
        print("CONTROL (--doctor): the recorded choice flipped in memory")
    if od.get("identity") != rj.get("identity"):
        fails.append("identity: the receipt's identity is not the run's")
    walk = json.load(open(os.path.join(pts, run, "walk.json"), encoding="utf-8"))
    now = live.old_default_receipt(walk, od["explicit"]["target"], od["explicit"]["point"], rj.get("identity"), pts)
    for k in ("from", "point", "mode"):
        if now["default"].get(k) != od["default"].get(k):
            fails.append("plain default %s: recorded %r, re-decided %r" % (k, od["default"].get(k), now["default"].get(k)))
    if now["explicit"]["choice"] != od["explicit"]["choice"]:
        fails.append("explicit --from: recorded %r, re-decided %r" % (od["explicit"]["choice"], now["explicit"]["choice"]))
    print("receipt: %s" % od.get("summary"))
    print("re-decided: %s" % now["summary"])
    print("%s old_default: %s" % ("FAIL" if fails else "PASS", "; ".join(fails) if fails else "same choice under the run's identity"))
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
