"""The test speed's proof (the user, 2026-12-01: A): the same ts_ scenarios in the ghat gym at 1x and at 2x
(Engine.time_scale), every measure in GAME time, must come out the SAME within each measure's tolerance.

Usage: python tools/method/tscale_diff.py <1x seg log> <2x seg log> [--expect-different <scenario,...>]
       python tools/method/tscale_diff.py --check          (offline self-test of the comparer)
Each log holds "[test] TSCALE <scenario> {json}" lines (PlayTest._ts_end). Exit 0 when every scenario present in
both is SAME (or, with --expect-different, exactly the listed ones are DIFFERENT: a planted run)."""
import json
import math
import re
import sys

RX = re.compile(r"\[test\] TSCALE (\w+) (\{.*\})\s*$")


def dist(a, b):
    return math.sqrt(sum((x - y) ** 2 for x, y in zip(a, b)))


def num(tol, rel=0.0):
    def f(a, b):
        lim = max(tol, rel * max(abs(a), abs(b)))
        return abs(a - b) <= lim, "%s vs %s (tolerance %.3g)" % (a, b, lim)
    return f


def eq(a, b):
    return a == b, "%s vs %s" % (a, b)


def pos(tol):
    def f(a, b):
        if not a or not b:
            return a == b, "%s vs %s" % (a, b)
        d = dist(a, b)
        return d <= tol, "%.3f m apart (tolerance %.2f m)" % (d, tol)
    return f


def path(tol):
    def f(a, b):
        n = min(len(a), len(b))
        if n == 0 or abs(len(a) - len(b)) > 2:
            return False, "%d vs %d samples" % (len(a), len(b))
        worst = max(dist(a[i], b[i]) for i in range(n))
        return worst <= tol, "%d / %d samples, worst %.3f m apart (tolerance %.2f m)" % (len(a), len(b), worst, tol)
    return f


def walk(a, b):
    ok1, w1 = eq(a["ok"], b["ok"])
    ok2, w2 = num(0.12, 0.03)(a["s"], b["s"])
    ok3, w3 = pos(0.35)(a["end"], b["end"])
    return ok1 and ok2 and ok3, "arrived %s; game s %s; end %s" % (w1, w2, w3)


def timeline(a, b):
    if not a or [e[0] for e in a] != [e[0] for e in b]:
        return False, "phases %s vs %s" % ([e[0] for e in a], [e[0] for e in b])
    bad = []
    for ea, eb in zip(a, b):
        lim = max(0.3, 0.005 * max(ea[1], eb[1]))       # under the 1.2 s breath grace (GPT review #6)
        d = dist(ea[2], eb[2])
        if abs(ea[1] - eb[1]) > lim or d > 1.0:
            bad.append("%s at %.2f vs %.2f s, %.2f m apart" % (ea[0], ea[1], eb[1], d))
    return not bad, ("; ".join(bad) if bad else "%d phases, same order, starts and places within tolerance (%s)" % (
        len(a), " > ".join("%s %.1f/%.1f" % (ea[0], ea[1], eb[1]) for ea, eb in zip(a, b))))


def both_pos(a, b):
    ok = a > 0.3 and b > 0.3 and abs(a - b) <= 0.15
    return ok, "%.3f / %.3f m outside the van's box (both > 0.3, within 0.15 of each other)" % (a, b)


SPEC = {
    "ts_clocks": {"cool_to_restart_s": num(0.1, 0.005), "hearing_kept_ms": num(40.0), "cap_first_blew": eq,
                  "cap_gap_s": num(0.04)},
    "ts_parked": {"van_moved_m": num(0.03), "van_end": pos(0.05), "van_v_late": num(0.05),
                  "van_bob_late_m": num(0.01), "jug_end": pos(0.3), "crate_end": pos(0.3), "items_v_late": num(0.1)},
    "ts_holds": {"on_s": num(0.04), "stayed_on": eq, "off_s": num(0.04)},
    "ts_spring": {"out": walk, "path_out": path(0.35), "picked": eq, "litres_half": num(0.03), "litres": num(0.03),
                  "back": walk, "path_back": path(0.35), "held_end": eq},
    "ts_round": {"timeline": timeline, "stops_done": eq, "search_restarts": eq, "breath_events": eq,
                 "inside_margin_m": both_pos, "taken": eq, "end": pos(1.5)},
}


## Design values, judged on EACH lane alone (GPT review #4: two equally broken lanes are not a proof).
ABS = {
    "ts_clocks": {"hearing_kept_ms": (1950.0, 2100.0), "cap_gap_s": (2.95, 3.1), "cap_first_blew": (True, True),
                  "cool_to_restart_s": (0.5, 119.0)},
    "ts_holds": {"on_s": (3.95, 4.15), "off_s": (1.95, 2.15), "stayed_on": (True, True)},
    "ts_spring": {"picked": (True, True), "held_end": (True, True), "litres": (2.4, 2.6)},
    "ts_round": {"stops_done": (4, 99), "taken": (0, 0)},
}


def read(path_):
    """({scenario: record}, problems): a scenario logged twice, a run that never reached its summary line or
    a script error are problems (GPT review #3)."""
    out, probs, done = {}, [], False
    with open(path_, encoding="utf-8", errors="replace") as fh:
        for line in fh:
            m = RX.search(line)
            if m:
                if m.group(1) in out:
                    probs.append("%s logged twice" % m.group(1))
                out[m.group(1)] = json.loads(m.group(2))
            if "SCRIPT ERROR" in line:
                probs.append("script error: " + line.strip()[:120])
            if "[test] FAIL " in line:
                probs.append("a check failed: " + line.strip()[7:140])
            if re.search(r"==== \d+ failure\(s\) ====", line):
                done = True
    if not done:
        probs.append("the run never reached its summary line (crashed or cut off)")
    return out, probs


def absolute(rec, scen):
    bad = []
    for key, (lo, hi) in ABS.get(scen, {}).items():
        v = rec.get(key)
        if v is None or not (lo <= v <= hi):
            bad.append("%s = %s, design %s..%s" % (key, v, lo, hi))
    return bad


def compare(a, b):
    """{scenario: (same, [(measure, ok, why)])} for the scenarios in both."""
    res = {}
    for scen, spec in SPEC.items():
        if scen not in a or scen not in b:
            continue
        rows = []
        for key, fn in spec.items():
            if key not in a[scen] or key not in b[scen]:
                rows.append((key, False, "missing"))
                continue
            ok, why = fn(a[scen][key], b[scen][key])
            rows.append((key, ok, why))
        res[scen] = (all(r[1] for r in rows), rows)
    return res


def self_check():
    base = {"ts_holds": {"on_s": 2.5, "stayed_on": True, "off_s": 1.5, "k": 1.0}}
    same = {"ts_holds": {"on_s": 2.52, "stayed_on": True, "off_s": 1.5, "k": 2.0}}
    diff = {"ts_holds": {"on_s": 5.0, "stayed_on": True, "off_s": 3.0, "k": 2.0}}
    tl = [["watch", 0.0, [0, 0, 0]], ["follow", 2.5, [0, 0, 0]]]
    r1 = compare(base, same)["ts_holds"][0]
    r2 = compare(base, diff)["ts_holds"][0]
    r3 = timeline(tl, [["watch", 0.0, [0, 0, 0]], ["follow", 2.53, [0.2, 0, 0]]])[0]
    r4 = timeline(tl, [["watch", 0.0, [0, 0, 0]], ["follow", 5.0, [0, 0, 0]]])[0]
    r5 = timeline(tl, [["watch", 0.0, [0, 0, 0]], ["come", 2.5, [0, 0, 0]]])[0]
    r6 = path(0.35)([[0, 0, 0], [1, 0, 0]], [[0, 0, 0], [1.2, 0, 0]])[0]
    r7 = path(0.35)([[0, 0, 0], [1, 0, 0]], [[0, 0, 0], [2, 0, 0]])[0]
    ok = r1 and not r2 and r3 and not r4 and not r5 and r6 and not r7
    print("tscale_diff --check: %s (same %s, different caught %s, timeline %s/%s/%s, path %s/%s)" % (
        "PASS" if ok else "FAIL", r1, not r2, r3, not r4, not r5, r6, not r7))
    return 0 if ok else 1


def _opt(argv, name, default):
    if name in argv:
        i = argv.index(name)
        return argv[i + 1], argv[:i] + argv[i + 2:]
    return default, argv


def main(argv):
    if "--check" in argv:
        return self_check()
    expect, argv = _opt(argv, "--expect-different", "")
    expect = set(x for x in expect.split(",") if x)
    scen_s, argv = _opt(argv, "--scen", ",".join(SPEC))
    want_k, argv = _opt(argv, "--k", "2")
    want_k = float(want_k)
    big = "--big" in argv
    argv = [x for x in argv if x != "--big"]
    scens = [s for s in scen_s.split(",") if s]
    (a, pa), (b, pb) = read(argv[1]), read(argv[2])
    bad = False
    for lane, probs in (("1x lane", pa), ("%gx lane" % want_k, pb)):
        for p in probs:
            if expect and p.startswith("a check failed"):
                print("   (planted run, allowed) %s: %s" % (lane, p))
                continue
            print("INCOMPLETE: %s: %s" % (lane, p))
            bad = True
    for s in scens:
        for lane, rec, k in (("1x lane", a, 1.0), ("%gx lane" % want_k, b, want_k)):
            if s not in rec:
                print("INCOMPLETE: %s: no %s record" % (lane, s))
                bad = True
                continue
            tps = rec[s].get("tps")
            want_tps = 60 if (big or k == 1.0) else int(round(60 * k))
            if rec[s].get("k") != k or tps != want_tps:
                print("INCOMPLETE: %s: %s ran at k %s, %s ticks/s (asked k %s, %s ticks/s)" % (lane, s, rec[s].get("k"), tps, k, want_tps))
                bad = True
    res = compare({s: a[s] for s in scens if s in a}, {s: b[s] for s in scens if s in b})
    for scen, (same, rows) in res.items():
        abs_bad = absolute(a[scen], scen) + absolute(b[scen], scen)
        verdict = "SAME" if same and not abs_bad else "DIFFERENT"
        want = "DIFFERENT" if scen in expect else "SAME"
        print("%s %s (%sx vs %sx)%s" % (scen, verdict, a[scen].get("k"), b[scen].get("k"),
                                       "" if verdict == want else "   <-- expected " + want))
        for key, ok, why in rows:
            print("   %s %-16s %s" % ("ok " if ok else "XX ", key, why))
        for w in abs_bad:
            print("   XX  off its design: %s" % w)
        bad = bad or verdict != want
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
