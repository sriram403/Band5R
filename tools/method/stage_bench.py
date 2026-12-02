"""Idea test 2 (2026-12-02): compare a STAGED run with its fresh producer, step by step (resume_spec.md 2 + R4).

python tools/method/stage_bench.py <fresh run> <staged run> [<step index> ...]   (runs: folder names under points/)
For each step the staged run played: the named outcome lines (PASS / FAIL, times stripped), the FAIL kind / check /
mover / blocker, the step-local observer's receipts (stepobs: keeper suspicion max, first seen, states, takes,
creaks, gulls, box events, sounds, hands, box, map, engine, coolant, director calls / stale ones), the movers' contacts
(movers.jsonl: touching names per mover in that step), the step's game time, where the van and players were at the
NEXT step's point (the step's end state), and the retry timing (invoked -> first action of each step).
Material (R4): crossing the seen threshold, a take, a changed blocker, a missed transfer -> DIFFERENT; times, the
exact peak suspicion and contact sample counts are reported, not judged.
"""
import json
import math
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
PTS = os.path.join(HERE, "..", "..", "appdata", "playtest" + ("_" + os.environ["LANE"] if os.environ.get("LANE") else ""),
                   "FindingNaresh", "live", "points")


def load(p, default=None):
    try:
        with open(p, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return default


def strip(line):
    line = re.sub(r"\(\d+\.\d s(, watched)?\)", "", line)
    return line.strip()


def step_lines(run, name):
    out, on = [], False
    log = open(os.path.join(PTS, run, "walk.log"), encoding="utf-8", errors="replace").read().splitlines()
    for ln in log:
        if ln.startswith("step "):
            if on:
                break
            on = ln.startswith("step %s (" % name)
            continue
        if on and ln.startswith(("PASS", "FAIL", "  walk:", "stuck picture", "stage: TELL")):
            out.append(ln)
    return out


def contacts(run, i):
    """movers.jsonl: {mover: {blocker name: samples}} in step i (rows carry the step index)."""
    out = {}
    p = os.path.join(PTS, run, "movers.jsonl")
    if not os.path.exists(p):
        return None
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


def end_state(run, i):
    """The world at the NEXT point (the end of step i), or None."""
    p = load(os.path.join(PTS, run, "%d.json" % (i + 1)))
    if not isinstance(p, dict) or "stage" not in p:
        return None
    s = p["stage"]
    return {"van": s["van"]["pos"], "engine": s["van"]["engine_on"], "brake": s["van"]["parking_brake"],
            "players": [(x["pos"], x["seat"], x["held"], x["in_box"], x["crouching"], x["map_open"]) for x in s["players"]],
            "keeper": (s.get("groups", {}).get("coast_watch", {}).get("creature") or {}).get("pos")}


def dist(a, b):
    return math.dist([float(x) for x in a], [float(x) for x in b])


def compare(fresh, staged, idxs=None):
    fe, se = load(os.path.join(PTS, fresh, "end.json"), {}), load(os.path.join(PTS, staged, "end.json"), {})
    walk = load(os.path.join(PTS, staged, "walk.json"), {})
    names = [s["name"] for s in walk.get("steps", [])]
    run = load(os.path.join(PTS, staged, "run.json"), {})
    start = names.index(run.get("from")) if run.get("from") in names else 0
    played = sorted({int(x[0]) for x in se.get("outcomes", [])} | {int(x[0]) for x in se.get("step_ms", [])}
                    | ({int(se["failed_index"])} if se.get("failed_index", -1) >= 0 else set()))
    idxs = idxs or [i for i in played if i >= start]
    rows = []
    for i in idxs:
        nm = names[i]
        fl, sl = [strip(x) for x in step_lines(fresh, nm)], [strip(x) for x in step_lines(staged, nm)]
        fo = load(os.path.join(PTS, fresh, "%d.stepobs.json" % i), {})
        so = load(os.path.join(PTS, staged, "%d.stepobs.json" % i), {})
        r = {"i": i, "step": nm, "fresh_lines": fl, "staged_lines": sl, "lines_same": fl == sl}
        for nm2, e in (("fresh", fe), ("staged", se)):
            r[nm2 + "_fail"] = {k: e.get(k) for k in ("kind", "check", "mover", "blocker")} if e.get("failed_index") == i else None
            ms = {int(x[0]): x[2] for x in e.get("step_ms", [])}
            r[nm2 + "_game_s"] = round(ms[i] / 1000.0, 2) if i in ms else None
        rec = {}
        for k in ("sus_max", "seen_first_s", "states", "takes", "creaks", "gull_flushes", "box_events", "sounds", "held",
                  "in_box", "map_open", "engine", "dir_calls", "dir_stale", "coolant0", "coolant1", "tw_at_entry", "tw_at_end",
                  "end_game_s"):
            a, b = fo.get(k), so.get(k)
            rec[k] = {"fresh": a, "staged": b}
        r["obs"] = rec
        r["obs_missing"] = [x for x, o in (("fresh", fo), ("staged", so)) if not o]
        r["contacts"] = {"fresh": contacts(fresh, i), "staged": contacts(staged, i)}
        ef, es = end_state(fresh, i), end_state(staged, i)
        r["end_state"] = {"fresh": ef, "staged": es}
        if ef and es:
            r["end_van_m"] = round(dist(ef["van"], es["van"]), 3)
            r["end_players_m"] = [round(dist(a[0], b[0]), 3) for a, b in zip(ef["players"], es["players"])]
            if ef["keeper"] and es["keeper"]:
                r["end_keeper_m"] = round(dist(ef["keeper"], es["keeper"]), 3)
        # material (R4): seen threshold, a take, the FAIL's kind / mover / blocker, hands / box at the end, the outcome lines
        mat = []
        if not r["lines_same"]:
            mat.append("outcome lines differ")
        if (r["fresh_fail"] or {}) != (r["staged_fail"] or {}):
            mat.append("FAIL kind / check / mover / blocker differ")
        sf, ss = fo.get("seen_first_s", -1), so.get("seen_first_s", -1)
        if fo and so and ((sf is not None and sf >= 0) != (ss is not None and ss >= 0)):
            mat.append("seen threshold crossed in one arm only")
        if fo and so and sorted(fo.get("takes", [])) != sorted(so.get("takes", [])):
            mat.append("takes differ")
        if ef and es and [(p[2], p[3]) for p in ef["players"]] != [(p[2], p[3]) for p in es["players"]]:
            mat.append("hands / box at the step's end differ")
        r["material"] = mat
        r["verdict"] = "UNRESOLVED (an observer missing)" if r["obs_missing"] else ("SAME" if not mat else "DIFFERENT")
        rows.append(r)
    t = {}
    for nm2, e in (("fresh", fe), ("staged", se)):
        t0 = float(e.get("t0_unix") or 0.0)
        fa = e.get("first_action_unix") or {}
        t[nm2] = {k: round(float(v) - t0, 1) for k, v in fa.items()} if t0 else None
    return {"fresh": fresh, "staged": staged, "staged_from": run.get("from"), "stage": se.get("stage"), "rows": rows,
            "timing_invoked_to_first_action_s": t, "fresh_status": fe.get("status"), "staged_status": se.get("status"),
            "fresh_text": fe.get("text"), "staged_text": se.get("text")}


if __name__ == "__main__":
    a = sys.argv[1:]
    res = compare(a[0], a[1], [int(x) for x in a[2:]] or None)
    print(json.dumps(res, indent=1)[:20000])
