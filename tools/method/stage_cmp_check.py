"""Adoption B2 + R9 (2026-12-03, adopt_spec 4 B2 + REVIEW AMENDMENTS R4 / R9): the compare tool's checks.
Each prints PASS / FAIL lines and exits 1 on any FAIL. Offline checks need no game.

python tools/method/stage_cmp_check.py total            stage/cmp_total: the archived S1' pair (tower step 10): the
        walk-total line is not a step outcome -> the outcome lines SAME. Plant env CMP_TOTAL_OLD=1 -> lines differ -> FAIL
python tools/method/stage_cmp_check.py phantom          stage/cmp_events_old: the archived S4-16 pair (ghat step 16):
        the tool must SEE the old phantom `cool104` (in the staged arm only) and must not call the step SAME
python tools/method/stage_cmp_check.py controls <fresh> <staged> <i>   offline controls on a clean NEW pair (copies in
        appdata/tmp/cmpctl/, the runs untouched): the pair itself SAME; one event DROPPED (row + receipt) -> DIFFERENT;
        one event CHANGED -> DIFFERENT; an event line LOST (row gone, receipt kept) -> UNRESOLVED; the observer receipt
        deleted -> UNRESOLVED; the end state deleted -> UNRESOLVED. Each verdict exact, never SAME over a gap.
python tools/method/stage_cmp_check.py same <fresh> <staged> <i> [<i>...]   stage/cmp_events + stage/worn_box: every
        listed step SAME with receipts on both arms (events_same, observer done). A planted staged run FAILS it.
python tools/method/stage_cmp_check.py kp <fresh> <staged> <i>   stage/kp_path: the keeper's path sampled in both arms;
        SAME needs max apart <= 0.5 m. Plant stage_kp_perturb's staged run -> DIFFERENT -> FAIL.
"""
import json
import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import stage_bench  # noqa: E402

FIX = os.path.join(HERE, "fixtures", "stage_cmp")
TMP = os.path.join(HERE, "..", "..", "appdata", "tmp", "cmpctl")
fails = []


def say(ok, name, why):
    print("%s %s: %s" % ("PASS" if ok else "FAIL", name, why), flush=True)
    if not ok:
        fails.append(name)


def row(res, i):
    return [r for r in res["rows"] if r["i"] == i][0]


def total():
    r = row(stage_bench.compare("tower_20261202_234143_10920", "tower_20261202_235910_16196", [9], FIX), 9)
    ok = r["lines_same"] and "outcome lines differ" not in r["material"]
    say(ok, "stage/cmp_total", "fresh %s | staged %s" % (r["fresh_lines"], r["staged_lines"]))
    say(r["verdict"] != "SAME", "stage/cmp_total (no SAME without receipts)", "verdict %s: %s" % (r["verdict"], r["unresolved"]))


def phantom():
    r = row(stage_bench.compare("ghat_20261203_000339_11524", "ghat_20261203_001159_11960", [15], FIX), 15)
    d = r["events"]["differences"]
    seen = any((x.get("staged") or {}).get("ev") == "cool104" and x.get("fresh") is None or
               (x.get("staged") or {}).get("ev") == "cool104" for x in d)
    say(seen, "stage/cmp_events_old", "differences %s" % json.dumps(d)[:300])
    say(r["verdict"] != "SAME", "stage/cmp_events_old (never SAME)", "verdict %s" % r["verdict"])


def _copy(pts, run, tag):
    dst = os.path.join(TMP, tag, run)
    if os.path.exists(dst):
        shutil.rmtree(dst)
    shutil.copytree(os.path.join(pts, run), dst, ignore=shutil.ignore_patterns("*.png", "game.log", "*.gamelog.txt"))
    return os.path.join(TMP, tag)


def _rows(path):
    return [json.loads(x) for x in open(path, encoding="utf-8") if x.strip()]


def _write_rows(path, rows):
    with open(path, "w", encoding="utf-8") as f:
        for x in rows:
            f.write(json.dumps(x) + "\n")


def controls(fresh, staged, i):
    pts = stage_bench.PTS
    r0 = row(stage_bench.compare(fresh, staged, [i], pts), i)
    say(r0["verdict"] == "SAME", "control/clean pair", "verdict %s %s %s" % (r0["verdict"], r0["material"], r0["unresolved"]))
    ev_p = os.path.join(pts, staged, "events.jsonl")
    n_ev = len([x for x in _rows(ev_p) if int(x.get("i", -1)) == i]) if os.path.exists(ev_p) else 0
    if n_ev == 0:
        say(False, "control/events present", "the staged run has no event in step %d: drop / change controls need one" % i)
    else:
        for tag in ("dropped", "changed", "lost"):
            base = _copy(pts, staged, tag)
            _copy(pts, fresh, tag)
            ep = os.path.join(base, staged, "events.jsonl")
            rows = _rows(ep)
            k = [j for j, x in enumerate(rows) if int(x.get("i", -1)) == i][0]
            if tag == "changed":
                x = rows[k]
                num = [kk for kk, v in x.items() if kk not in ("ms", "i") and isinstance(v, (int, float)) and not isinstance(v, bool)]
                if num:
                    x[num[0]] = float(x[num[0]]) + 0.5
                else:
                    x["ev"] = str(x.get("ev")) + "_changed"
            else:
                del rows[k]
            _write_rows(ep, rows)
            if tag == "dropped":     # the game never emitted it: the receipt agrees with the file
                op = os.path.join(base, staged, "%d.stepobs.json" % i)
                o = json.load(open(op, encoding="utf-8"))
                o["events_n"] = int(o["events_n"]) - 1
                json.dump(o, open(op, "w", encoding="utf-8"))
            r = row(stage_bench.compare(fresh, staged, [i], base), i)
            want = "UNRESOLVED" if tag == "lost" else "DIFFERENT"
            say(r["verdict"] == want, "control/event %s" % tag, "verdict %s (want %s): %s %s" % (r["verdict"], want, r["material"][:2], r["unresolved"][:2]))
    for tag, fn in (("no_receipt", "%d.stepobs.json" % i), ("no_end", "%d.json" % (i + 1))):
        base = _copy(pts, staged, tag)
        _copy(pts, fresh, tag)
        for f in (fn, "end_stage.json") if tag == "no_end" else (fn,):
            p = os.path.join(base, staged, f)
            if os.path.exists(p):
                os.remove(p)
        r = row(stage_bench.compare(fresh, staged, [i], base), i)
        say(r["verdict"] == "UNRESOLVED", "control/%s" % tag, "verdict %s: %s" % (r["verdict"], r["unresolved"][:2]))


def same(fresh, staged, idxs):
    res = stage_bench.compare(fresh, staged, idxs)
    for i in idxs:
        r = row(res, i)
        rec = r["events"]["fresh"]["receipt"], r["events"]["staged"]["receipt"]
        ok = r["verdict"] == "SAME" and r["events_same"]
        say(ok, "stage/same step %d" % i, "verdict %s, events %s / %s rows, receipts %s; %s %s" % (
            r["verdict"], len(r["events"]["fresh"]["rows"]), len(r["events"]["staged"]["rows"]), rec, r["material"][:3], r["unresolved"][:3]))


def kp(fresh, staged, i):
    r = row(stage_bench.compare(fresh, staged, [i]), i)
    k = r.get("keeper_path")
    ok = isinstance(k, dict) and min(k["samples"]) > 0 and k["max_apart_m"] <= stage_bench.KP_M and not k["leg_differs_at"]
    say(ok, "stage/kp_path", "keeper path %s; verdict %s %s" % (json.dumps(k), r["verdict"], r["material"][:2]))


if __name__ == "__main__":
    a = sys.argv[1:]
    {"total": lambda: total(), "phantom": lambda: phantom(),
     "controls": lambda: controls(a[1], a[2], int(a[3])),
     "same": lambda: same(a[1], a[2], [int(x) for x in a[3:]]),
     "kp": lambda: kp(a[1], a[2], int(a[3]))}[a[0]]()
    print("RESULT: %s" % ("FAIL " + ", ".join(fails) if fails else "PASS"))
    sys.exit(1 if fails else 0)
