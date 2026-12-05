"""Idea test 2 (2026-12-02): compare a STAGED run with its fresh producer, step by step (resume_spec.md 2 + R4).
Adoption B2 (2026-12-03, adopt_spec 4 B2 + REVIEW AMENDMENTS F4 / R4 / R9): rebuilt on the review's rules.

python tools/method/stage_bench.py [--points <dir>] [--brief] <fresh run> <staged run> [<step index> ...]
  (runs: folder names under <dir>, default this copy's appdata/playtest[_<LANE>]/.../live/points; --points reads
   another copy's run folders or an archived fixture, read-only)

Per step the staged run played, three verdicts: SAME / DIFFERENT / UNRESOLVED (with every reason):
- the named outcome lines (PASS / FAIL lines of THIS step; the walk-total line "FAILED <walk> in N s" / "DONE ..." is
  NOT a step outcome and is left out: it compared the run length; plant env CMP_TOTAL_OLD=1 puts it back);
- the FAIL's kind / check / mover (a changed BLOCKER alone is UNRESOLVED: "one matched repeat", never SAME);
- the test events of THIS step (events.jsonl rows carry the step index `i`; order kept, payloads compared, times
  reported apart). The step observer's receipt (<i>.stepobs.json: observer_done + events_n) tells a lost log from
  zero events: no receipt or a count that doesn't match the file = UNRESOLVED (events), never SAME;
- the observer's receipts (seen threshold, takes, hands / box over the step, hearing: the puzzle's sounds by kind);
- the end state (the NEXT point's stage block, or end_stage.json when the step was the run's last): hands / box, the
  landing of every item that moved in the step (> 0.5 m apart = DIFFERENT); missing = UNRESOLVED;
- the keeper's path at matched game ages (R9, kp_path every 0.25 s): > 0.5 m apart at any matched age = DIFFERENT;
  one arm without it = UNRESOLVED.
Reported, not judged: times, peak suspicion, contacts, the step's dispatch vs its first physical input, the UI overlay
texts beside the staged start's pictures vs the producer's (point_<i>_ui.json / stage_<i>_ui.json). Every field the
tool can't fill reads MISSING.
"""
import json
import math
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
PTS = os.path.join(HERE, "..", "..", "appdata", "playtest" + ("_" + os.environ["LANE"] if os.environ.get("LANE") else ""),
                   "FindingNaresh", "live", "points")
MISSING = "MISSING"
NUM_TOL = 0.01                       # an event's number payload: |a - b| <= 0.01 (values are snapped to 0.001 / 0.1)
LAND_M = 0.5                         # an item's landing apart more than this = DIFFERENT
MOVED_M = 0.3                        # ... for items that moved more than this in the step (either arm)
KP_M = 0.5                           # the keeper's path apart more than this at a matched age = DIFFERENT
TOTAL_RX = re.compile(r"^(FAILED|DONE|STOPPED) \S+ in \d+ s")


def load(p, default=None):
    try:
        with open(p, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return default


def strip(line):
    line = re.sub(r"\(\d+\.\d s(, watched)?\)", "", line)
    return line.strip()


def step_lines(pts, run, name):
    out, on = [], False
    p = os.path.join(pts, run, "walk.log")
    if not os.path.exists(p):
        return None
    for ln in open(p, encoding="utf-8", errors="replace").read().splitlines():
        if ln.startswith("step "):
            if on:
                break
            on = ln.startswith("step %s (" % name)
            continue
        if not on:
            continue
        if TOTAL_RX.match(ln) and os.environ.get("CMP_TOTAL_OLD") != "1":
            continue                 # the walk's total line: run length, not this step's outcome (F4)
        if ln.startswith(("PASS ", "FAIL ", "  walk:", "stuck picture", "stage: TELL")) or (
                os.environ.get("CMP_TOTAL_OLD") == "1" and ln.startswith(("PASS", "FAIL"))):
            out.append(ln)
    return out


def events(pts, run, i):
    """This step's event rows in order: ([payload without ms / i], [ms]); None if the file is absent."""
    p = os.path.join(pts, run, "events.jsonl")
    if not os.path.exists(p):
        return None
    rows, ms = [], []
    for ln in open(p, encoding="utf-8", errors="replace"):
        try:
            r = json.loads(ln)
        except ValueError:
            continue
        if int(r.get("i", -99)) != i:
            continue
        ms.append(r.get("ms"))
        rows.append({k: v for k, v in r.items() if k not in ("ms", "i")})
    return rows, ms


def same_payload(a, b):
    if set(a) != set(b):
        return False
    for k in a:
        x, y = a[k], b[k]
        if isinstance(x, (int, float)) and isinstance(y, (int, float)) and not isinstance(x, bool) and not isinstance(y, bool):
            if abs(float(x) - float(y)) > NUM_TOL:
                return False
        elif x != y:
            return False
    return True


def contacts(pts, run, i):
    """movers.jsonl: {mover: {blocker name: samples}} in step i (rows carry the step index)."""
    out = {}
    p = os.path.join(pts, run, "movers.jsonl")
    if not os.path.exists(p):
        return MISSING
    for ln in open(p, encoding="utf-8", errors="replace"):
        try:
            r = json.loads(ln)
        except ValueError:
            continue
        if int(r.get("i", -99)) != i:
            continue
        for mv, m in (r.get("m") or {}).items():
            if mv.startswith("creature:") and mv != "creature:TowerCreature":
                continue                 # creatures far from this scene
            t = str(m.get("touch", "") or "")
            for nm in [x.strip() for x in t.split(",") if x.strip()]:
                out.setdefault(mv, {}).setdefault(nm, 0)
                out[mv][nm] += 1
    return out


def stage_at(pts, run, i):
    """The stage block at the START of step i (its point), or None."""
    p = load(os.path.join(pts, run, "%d.json" % i))
    return p["stage"] if isinstance(p, dict) and "stage" in p else None


def end_state(pts, run, i):
    """The world at the end of step i: the NEXT point's stage block, else end_stage.json when step i was the run's last
    one played (not failed); None = missing."""
    s = stage_at(pts, run, i + 1)
    src = "point %d" % (i + 1)
    if s is None:
        e = load(os.path.join(pts, run, "end_stage.json"))
        if isinstance(e, dict) and int(e.get("next_i", -1)) == i + 1 and not e.get("failed") and "stage" in e:
            s, src = e["stage"], "end_stage.json"
    if s is None:
        return None
    return {"src": src, "van": s["van"]["pos"], "engine": s["van"]["engine_on"], "brake": s["van"]["parking_brake"],
            "players": [(x["pos"], x["seat"], x["held"], x["in_box"], x.get("box", ""), x["crouching"], x["map_open"]) for x in s["players"]],
            "items": {it["name"]: it for it in s.get("items", [])},
            "keeper": (s.get("groups", {}).get("coast_watch", {}).get("creature") or {}).get("pos")}


def dist(a, b):
    return math.dist([float(x) for x in a], [float(x) for x in b])


def kinds(lst):
    out = []
    for s in lst or []:
        if isinstance(s, dict):
            out.append(str(s.get("kind", s.get("what", s.get("type", sorted(s.items()))))))
        elif isinstance(s, (list, tuple)) and s:
            out.append(str(s[1] if len(s) > 1 else s[0]))
        else:
            out.append(str(s))
    return out


def seq(track):
    """A [[t, value], ...] track's values in order (times dropped)."""
    return [x[1] for x in (track or [])]


def ui(pts, run, tag):
    d = load(os.path.join(pts, run, "%s_ui.json" % tag))
    if not isinstance(d, dict):
        return None
    # Godot's generated node names (@Label@5318) differ per game: keep the class, drop the number
    return [re.sub(r"@(\w+)@\d+", r"\1", t) for t in d.get("texts", [])]


def compare(fresh, staged, idxs=None, pts=None):
    pts = pts or PTS
    fe, se = load(os.path.join(pts, fresh, "end.json"), {}), load(os.path.join(pts, staged, "end.json"), {})
    walk = load(os.path.join(pts, staged, "walk.json"), {})
    names = [s["name"] for s in walk.get("steps", [])]
    run = load(os.path.join(pts, staged, "run.json"), {})
    start = names.index(run.get("from")) if run.get("from") in names else 0
    played = sorted({int(x[0]) for x in se.get("outcomes", [])} | {int(x[0]) for x in se.get("step_ms", [])}
                    | ({int(se["failed_index"])} if se.get("failed_index", -1) >= 0 else set()))
    idxs = idxs or [i for i in played if i >= start]
    rows = []
    for i in idxs:
        nm = names[i] if i < len(names) else MISSING
        unres, mat = [], []
        fl0, sl0 = step_lines(pts, fresh, nm), step_lines(pts, staged, nm)
        fl = [strip(x) for x in fl0] if fl0 is not None else MISSING
        sl = [strip(x) for x in sl0] if sl0 is not None else MISSING
        r = {"i": i, "step": nm, "fresh_lines": fl, "staged_lines": sl}
        if MISSING in (fl, sl):
            unres.append("outcome lines MISSING (walk.log)")
        elif fl != sl:
            mat.append("outcome lines differ")
        r["lines_same"] = fl == sl and fl != MISSING
        # the FAIL (F4: kind / check / mover material; the blocker alone -> one matched repeat)
        fails = {}
        for nm2, e in (("fresh", fe), ("staged", se)):
            fails[nm2] = {k: e.get(k) for k in ("kind", "check", "mover", "blocker")} if e.get("failed_index") == i else None
            ms = {int(x[0]): x[2] for x in e.get("step_ms", [])}
            r[nm2 + "_game_s"] = round(ms[i] / 1000.0, 2) if i in ms else MISSING
        r["fresh_fail"], r["staged_fail"] = fails["fresh"], fails["staged"]
        ff, sf = fails["fresh"] or {}, fails["staged"] or {}
        if {k: ff.get(k) for k in ("kind", "check", "mover")} != {k: sf.get(k) for k in ("kind", "check", "mover")}:
            mat.append("FAIL kind / check / mover differ")
        elif ff.get("blocker") != sf.get("blocker"):
            unres.append("the blocker changed (%s -> %s): one matched repeat, then unresolved if unexplained" % (ff.get("blocker"), sf.get("blocker")))
        # the observer's receipts
        fo = load(os.path.join(pts, fresh, "%d.stepobs.json" % i))
        so = load(os.path.join(pts, staged, "%d.stepobs.json" % i))
        r["obs_missing"] = [x for x, o in (("fresh", fo), ("staged", so)) if not o]
        if r["obs_missing"]:
            unres.append("observer receipt MISSING (%s)" % ", ".join(r["obs_missing"]))
        fo, so = fo or {}, so or {}
        rec = {}
        for k in ("sus_max", "seen_first_s", "states", "takes", "creaks", "gull_flushes", "box_events", "sounds", "held",
                  "in_box", "map_open", "engine", "dir_calls", "dir_stale", "coolant0", "coolant1", "end_game_s",
                  "first_input", "dispatch_unix", "events_n"):
            rec[k] = {"fresh": fo.get(k, MISSING), "staged": so.get(k, MISSING)}
        r["obs"] = rec
        if fo and so:
            sf_, ss_ = fo.get("seen_first_s", -1), so.get("seen_first_s", -1)
            if (sf_ is not None and sf_ >= 0) != (ss_ is not None and ss_ >= 0):
                mat.append("seen threshold crossed in one arm only")
            if sorted(fo.get("takes", [])) != sorted(so.get("takes", [])):
                mat.append("takes differ")
            if kinds(fo.get("sounds")) != kinds(so.get("sounds")):
                mat.append("hearing differs (sounds %s vs %s)" % (kinds(fo.get("sounds")), kinds(so.get("sounds"))))
            for k in ("held", "in_box"):
                a, b = fo.get(k), so.get(k)
                if a is not None and b is not None and [seq(x) for x in a] != [seq(x) for x in b]:
                    mat.append("%s over the step differs (%s vs %s)" % (k, [seq(x) for x in a], [seq(x) for x in b]))
        # events (F4): this step's rows by index, order kept, payloads compared; the receipt decides lost vs none
        ev = {}
        for nm2, o, rn in (("fresh", fo, fresh), ("staged", so, staged)):
            got = events(pts, rn, i)
            rows_, ms_ = got if got is not None else ([], [])
            n_rec = o.get("events_n") if o else None
            if not o or not o.get("observer_done") or n_rec is None:
                state = "no receipt (an older run or a lost observer)"
            elif got is None and int(n_rec) > 0:
                state = "LOST: receipt says %d, no events file" % int(n_rec)
            elif len(rows_) != int(n_rec):
                state = "LOST: receipt says %d, the file has %d" % (int(n_rec), len(rows_))
            else:
                state = "ok"
            ev[nm2] = {"rows": rows_, "ms": ms_, "receipt": n_rec if n_rec is not None else MISSING, "state": state}
        diff = []
        a, b = ev["fresh"]["rows"], ev["staged"]["rows"]
        for k in range(max(len(a), len(b))):
            x = a[k] if k < len(a) else None
            y = b[k] if k < len(b) else None
            if x is None or y is None or not same_payload(x, y):
                diff.append({"n": k, "fresh": x, "staged": y})
        ev["differences"] = diff
        r["events"] = ev
        if any(ev[x]["state"] != "ok" for x in ("fresh", "staged")):
            unres.append("events: %s" % "; ".join("%s %s" % (x, ev[x]["state"]) for x in ("fresh", "staged") if ev[x]["state"] != "ok"))
        elif diff:
            mat.append("events differ (%d): %s" % (len(diff), json.dumps(diff)[:300]))
        r["events_same"] = (not diff) and all(ev[x]["state"] == "ok" for x in ("fresh", "staged"))
        # the end state (missing = UNRESOLVED, F4) and the landing of what moved
        ef, es = end_state(pts, fresh, i), end_state(pts, staged, i)
        r["end_state_src"] = {"fresh": ef["src"] if ef else MISSING, "staged": es["src"] if es else MISSING}
        if not ef or not es:
            unres.append("end state MISSING (%s)" % ", ".join(x for x, e in (("fresh", ef), ("staged", es)) if not e))
        else:
            r["end_van_m"] = round(dist(ef["van"], es["van"]), 3)
            r["end_players_m"] = [round(dist(p[0], q[0]), 3) for p, q in zip(ef["players"], es["players"])]
            if ef["keeper"] and es["keeper"]:
                r["end_keeper_m"] = round(dist(ef["keeper"], es["keeper"]), 3)
            if [(p[2], p[3], p[4]) for p in ef["players"]] != [(p[2], p[3], p[4]) for p in es["players"]]:
                mat.append("hands / box at the step's end differ")
            s0f, s0s = stage_at(pts, fresh, i), stage_at(pts, staged, i)
            land = {}
            for nm3, it_f in ef["items"].items():
                it_s = es["items"].get(nm3)
                if it_s is None:
                    continue
                moved = 0.0
                for s0, it_e in ((s0f, it_f), (s0s, it_s)):
                    st0 = {x["name"]: x for x in (s0 or {}).get("items", [])}
                    if nm3 in st0:
                        moved = max(moved, dist(st0[nm3]["pos"], it_e["pos"]))
                if moved > MOVED_M:
                    d = round(dist(it_f["pos"], it_s["pos"]), 3)
                    land[nm3] = {"moved_m": round(moved, 3), "apart_m": d, "held": [it_f.get("held"), it_s.get("held")]}
                    if d > LAND_M and not it_f.get("held") and not it_s.get("held"):
                        mat.append("%s landed %.2f m apart" % (nm3, d))
            r["landing"] = land
        # the keeper's path at matched game ages (R9)
        kf, ks = fo.get("kp_path"), so.get("kp_path")
        if kf is None and ks is None:
            r["keeper_path"] = "n/a (no keeper sampled in either arm)" if fo and so else MISSING
        elif kf is None or ks is None:
            r["keeper_path"] = MISSING
            unres.append("keeper path MISSING in one arm")
        else:
            n = min(len(kf), len(ks))
            gaps = [round(math.dist(kf[k][1:3], ks[k][1:3]), 3) for k in range(n)]
            legs = [k for k in range(n) if kf[k][3:5] != ks[k][3:5]]
            r["keeper_path"] = {"samples": [len(kf), len(ks)], "max_apart_m": max(gaps) if gaps else MISSING,
                                "at_age_s": kf[gaps.index(max(gaps))][0] if gaps else MISSING, "leg_differs_at": legs[:5]}
            if gaps and max(gaps) > KP_M:
                mat.append("keeper path apart %.2f m at %.2f s" % (max(gaps), r["keeper_path"]["at_age_s"]))
            if legs:
                mat.append("keeper leg / phase differs at %d matched ages" % len(legs))
        # reported only: dispatch vs first physical input, contacts, UI overlay at the staged start's pictures
        r["dispatch_to_first_input_s"] = {x: (o.get("first_input") or {}).get("game_s", MISSING) if o else MISSING
                                          for x, o in (("fresh", fo), ("staged", so))}
        r["contacts"] = {"fresh": contacts(pts, fresh, i), "staged": contacts(pts, staged, i)}
        if i == start:
            uf, us = ui(pts, fresh, "point_%d" % i), ui(pts, staged, "stage_%d" % i)
            r["ui_overlay"] = MISSING if uf is None or us is None else {
                "only_fresh": sorted(set(uf) - set(us)), "only_staged": sorted(set(us) - set(uf))}
        r["material"] = mat
        r["unresolved"] = unres
        r["verdict"] = "DIFFERENT" if mat else ("UNRESOLVED" if unres else "SAME")
        rows.append(r)
    t = {}
    for nm2, e in (("fresh", fe), ("staged", se)):
        t0 = float(e.get("t0_unix") or 0.0)
        fa = e.get("first_action_unix") or {}
        t[nm2] = {k: round(float(v) - t0, 1) for k, v in fa.items()} if t0 else MISSING
    return {"fresh": fresh, "staged": staged, "staged_from": run.get("from", MISSING), "stage": se.get("stage", MISSING),
            "rows": rows, "timing_invoked_to_dispatch_s": t, "fresh_status": fe.get("status", MISSING),
            "staged_status": se.get("status", MISSING), "fresh_text": fe.get("text", MISSING), "staged_text": se.get("text", MISSING)}


def brief(res):
    out = ["%s vs %s (staged from %s; %s / %s)" % (res["fresh"], res["staged"], res["staged_from"], res["fresh_status"], res["staged_status"])]
    for r in res["rows"]:
        out.append("  step %d %s: %s" % (r["i"], str(r["step"])[:50], r["verdict"]))
        for m in r["material"]:
            out.append("    DIFFERENT: " + m)
        for u in r["unresolved"]:
            out.append("    UNRESOLVED: " + u)
        out.append("    events %s / %s rows (receipts %s / %s); keeper path %s; first input %s; landing %s" % (
            len(r["events"]["fresh"]["rows"]), len(r["events"]["staged"]["rows"]), r["events"]["fresh"]["receipt"],
            r["events"]["staged"]["receipt"], json.dumps(r.get("keeper_path")), json.dumps(r["dispatch_to_first_input_s"]),
            json.dumps(r.get("landing", MISSING))))
        if "ui_overlay" in r:
            out.append("    UI overlay (producer point vs staged start): %s" % json.dumps(r["ui_overlay"])[:400])
    return "\n".join(out)


if __name__ == "__main__":
    a = sys.argv[1:]
    pts = None
    if "--points" in a:
        k = a.index("--points")
        pts = a[k + 1]
        del a[k:k + 2]
    br = "--brief" in a
    if br:
        a.remove("--brief")
    res = compare(a[0], a[1], [int(x) for x in a[2:]] or None, pts)
    print(brief(res) if br else json.dumps(res, indent=1)[:30000])
