"""v8/tspeed_walk (spec_tspeed T5 + GPT audit #10 / #11): a fresh ghat walk at 1x against a fresh ghat walk at 2x.
    python tools/method/tspeed_walk.py <1x run dir> <2x run dir>              -> PASS / FAIL with one line per finding
    python tools/method/tspeed_walk.py <1x run dir> <2x run dir> --controls   -> each walk risk's evidence deleted once:
                                                                                  its own named failure must appear
Judged: both runs fresh, DONE, distinct, exactly one step_ms row per step; each step ran at the speed scheduled (the
1x run 1x / 60 everywhere; the 2x run 2x / 120 where its walk says 2, 1x / 60 on the drives); every 2x step's GAME
time within max(0.5 s, 3 %) of the 1x run's; and in BOTH runs the three walk risks the gym doesn't cover:
  net      steps 7 and 11: the net put on exactly once, each player's pulling work > 0 before it (the hand-over);
  spring   pours in steps 16 and 18 (coolant up each time), the radiator down to 104 C in step 15, before the engine
           starts again in step 19;
  windows  steps 9 and 12 (both encounters, the second after the cap blew): it leans in at BOTH windows, each visit
           met by that player's held breath and its release, and no search restart.
Note (GPT audit #10): the 1x run is the recorded take (Movie Maker, 25 fps): a cross-profile comparison; its wall
time is not the play profile's, so no wall-time saving is inferred from it (each run's wall time is reported alone)."""
import copy
import json
import os
import sys


def load(p):
    with open(p, encoding="utf-8") as f:
        return json.load(f)


def events(d):
    p = os.path.join(d, "events.jsonl")
    if not os.path.exists(p):
        return []
    return [json.loads(x) for x in open(p, encoding="utf-8") if x.strip()]


def num(name):
    return name.split(" ")[0]


def risks(tag, walk, evs):
    """-> [(risk name, why)] for one run."""
    idx = {num(s["name"]): i for i, s in enumerate(walk["steps"])}
    out = []
    for n in ("7", "11"):
        on = [e for e in evs if e["ev"] == "net_on" and e["i"] == idx[n]]
        if len(on) != 1:
            out.append(("net", "%s step %s: the net put on %d times (exactly 1)" % (tag, n, len(on))))
        elif not (on[0].get("p1_work", 0) > 0 and on[0].get("p2_work", 0) > 0):
            out.append(("net", "%s step %s: pulling work P1 %s / P2 %s (both > 0: the hand-over)" % (tag, n, on[0].get("p1_work"), on[0].get("p2_work"))))
    for n in ("16", "18"):
        if not [e for e in evs if e["ev"] == "pour" and e["i"] == idx[n] and e["to"] > e["from"]]:
            out.append(("spring", "%s step %s: no pour (coolant up)" % (tag, n)))
    # the first crossing from step 15 on (the step passes on the tick the needle reaches 104 C, so the watcher's next
    # sample can already sit in step 16: the 1x take of 2026-12-01)
    cool = [e for e in evs if e["ev"] == "cool104" and idx["15"] <= e["i"] <= idx["16"]][:1]
    start = [e for e in evs if e["ev"] == "engine" and e["v"] is True and e["i"] == idx["19"]]
    if not cool:
        out.append(("spring", "%s step 15: the radiator never came down to 104 C" % tag))
    elif not start or start[0]["ms"] < cool[0]["ms"]:
        out.append(("spring", "%s: the engine started again before the 104 C crossing (or never in step 19)" % tag))
    for n in ("9", "12"):
        se = [e for e in evs if e["i"] == idx[n]]
        roles = set()
        cur = ""
        for k, e in enumerate(se):
            if e["ev"] == "window":
                cur = e["v"]
                if not cur:
                    continue
                roles.add(cur)
                who = "p1_hold" if cur == "driver" else "p2_hold"
                rest = se[k + 1:]
                # up to the NEXT visit (the release lands a sample after the window clears)
                nxt = next((j for j, x in enumerate(rest) if x["ev"] == "window" and x["v"]), len(rest))
                held = [x for x in rest[:nxt + 1] if x["ev"] == who]
                if not (held and held[0]["v"] is True and any(x["v"] is False for x in held)):
                    out.append(("windows", "%s step %s: the %s window's visit has no held breath + release (%s)" % (tag, n, cur, held)))
        if roles != {"driver", "passenger"}:
            out.append(("windows", "%s step %s: windows visited %s (both needed)" % (tag, n, sorted(roles))))
        if [e for e in se if e["ev"] == "restarts"]:
            out.append(("windows", "%s step %s: the search restarted (a missed hold)" % (tag, n)))
    return out


def compare(d1, d2, ev1=None, ev2=None):
    why = []
    e1, e2 = load(os.path.join(d1, "end.json")), load(os.path.join(d2, "end.json"))
    w1, w2 = load(os.path.join(d1, "walk.json")), load(os.path.join(d2, "walk.json"))
    r1, r2 = load(os.path.join(d1, "run.json")), load(os.path.join(d2, "run.json"))
    if os.path.abspath(d1) == os.path.abspath(d2) or r1.get("run") == r2.get("run"):
        why.append(("runs", "the same run twice"))
    for tag, e, r in (("1x", e1, r1), ("2x", e2, r2)):
        if e.get("status") != "DONE":
            why.append(("runs", "%s run %s (DONE needed): %s" % (tag, e.get("status"), e.get("text", "")[:120])))
        if r.get("from") or r.get("from_point"):
            why.append(("runs", "%s run is a resume (fresh needed)" % tag))
        if e.get("plants") and tag == "2x":
            why.append(("runs", "%s run planted %s" % (tag, e.get("plants"))))
    rows = []
    for tag, e, w, rec in (("1x", e1, w1, bool(r1.get("recording"))), ("2x", e2, w2, bool(r2.get("recording")))):
        n = len(w["steps"])
        sm = e.get("step_ms", [])
        if sorted(x[0] for x in sm) != list(range(n)):
            why.append(("steps", "%s: step_ms rows %s (one per step 0..%d)" % (tag, [x[0] for x in sm], n - 1)))
        for x in sm:
            if not (isinstance(x[2], (int, float)) and x[2] > 0):
                why.append(("steps", "%s: step %d game ms %r" % (tag, x[0], x[2])))
        for x in e.get("step_rec", []):
            i, sched = x[0], (1 if rec else int(w["steps"][x[0]].get("tspeed", w.get("tspeed", 1))))
            if abs(x[3] - sched) > 1e-6 or x[4] != 60 * sched:
                why.append(("speed", "%s step %s ran at %sx / %s ticks (scheduled %dx / %d)" % (tag, num(w["steps"][i]["name"]), x[3], x[4], sched, 60 * sched)))
    g1 = {x[0]: x for x in e1.get("step_rec", [])}
    for x in e2.get("step_rec", []):
        a = g1.get(x[0])
        nm = num(w2["steps"][x[0]]["name"])
        if a is None:
            continue
        diff = x[5] - a[5]
        bound = max(500.0, 0.03 * a[5])
        rows.append((nm, x[2], a[5], x[5], diff, a[6], x[6], bound))
        if x[2] > 1 and abs(diff) > bound:
            why.append(("time", "step %s: %.2f game s at 2x vs %.2f at 1x (%+.2f s; bound %.2f s)" % (nm, x[5] / 1000, a[5] / 1000, diff / 1000, bound / 1000)))
    why += risks("1x", w1, events(d1) if ev1 is None else ev1)
    why += risks("2x", w2, events(d2) if ev2 is None else ev2)
    return why, rows


def main(a):
    if len(a) < 2:
        print(__doc__)
        return 2
    d1, d2 = a[0], a[1]
    why, rows = compare(d1, d2)
    print("step  tspeed  1x game s  2x game s   diff s   1x wall s  2x wall s")
    for nm, k, g1, g2, df, wl1, wl2, _b in rows:
        print("%-5s %-7s %9.2f  %9.2f  %+7.2f  %9.1f  %9.1f" % (nm, k, g1 / 1000, g2 / 1000, df / 1000, wl1 / 1000, wl2 / 1000))
    print("walls: 1x %.0f s, 2x %.0f s (each alone; cross-profile, no saving inferred from the movie)" % (
        sum(r[5] for r in rows) / 1000, sum(r[6] for r in rows) / 1000))
    for k, w in why:
        print("FINDING [%s] %s" % (k, w))
    print("v8/tspeed_walk clean: %s" % ("PASS" if not why else "FAIL (%d findings)" % len(why)))
    rc = 0 if not why else 1
    if "--controls" in a:
        ev2 = events(d2)
        ok_all = True
        for name, drop in (("net", lambda e: e["ev"] == "net_on"), ("spring", lambda e: e["ev"] == "pour"),
                           ("windows", lambda e: e["ev"] == "p2_hold" and e["v"] is False)):
            first = next((k for k, e in enumerate(ev2) if drop(e)), None)
            if first is None:
                print("CONTROL %s: no such event to delete: BAD" % name)
                ok_all = False
                continue
            mut = copy.deepcopy(ev2)
            del mut[first]
            w2, _ = compare(d1, d2, ev2=mut)
            hit = [w for k, w in w2 if k == name and w.startswith("2x")]
            print("CONTROL %s: delete %s -> %s" % (name, json.dumps(ev2[first]), ("FAILS by name: " + hit[0]) if hit else "NOT caught: BAD"))
            ok_all = ok_all and bool(hit)
        rc = rc or (0 if ok_all else 1)
    return rc


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
