"""Adoption B2 (2026-12-03, review R4): archive the compare tool's two OLD fixtures from idea test 2's runs (rs2, read
only) into tools/method/fixtures/stage_cmp/<run>/, trimmed to what the compare reads for the compared step:
  false total: tower fresh tower_20261202_234143_10920 vs staged tower_20261202_235910_16196, step index 9 (S1': the
               only differing line was the walk total "FAILED tower in 430 s" vs "221 s")
  phantom event: ghat fresh ghat_20261203_000339_11524 vs staged ghat_20261203_001159_11960, step index 15 (S4-16:
               the staged logger started empty and logged `cool104` 84 ms after the release)
python tools/method/fixtures/make_stage_cmp.py [<rs2 points dir>]   (run once; the archive is committed)
"""
import json
import os
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "..", "..", "..", "..", "rs2", "appdata", "playtest",
                                                         "FindingNaresh", "live", "points")
DST = os.path.join(HERE, "stage_cmp")
PAIRS = [("tower_20261202_234143_10920", "tower_20261202_235910_16196", 9),
         ("ghat_20261203_000339_11524", "ghat_20261203_001159_11960", 15)]


def trim_point(src, dst):
    if os.path.exists(src):
        with open(src, encoding="utf-8") as f:
            p = json.load(f)
        with open(dst, "w", encoding="utf-8") as f:
            json.dump({"stage": p.get("stage"), "point_id": p.get("point_id"), "live_step": p.get("live_step")}, f)


for fresh, staged, i in PAIRS:
    for run in (fresh, staged):
        s, d = os.path.join(SRC, run), os.path.join(DST, run)
        os.makedirs(d, exist_ok=True)
        for fn in ("walk.log", "walk.json", "run.json", "end.json", "events.jsonl", "%d.stepobs.json" % i,
                   "%d.stage_check.json" % i):
            if os.path.exists(os.path.join(s, fn)):
                shutil.copyfile(os.path.join(s, fn), os.path.join(d, fn))
        for k in (i, i + 1):
            trim_point(os.path.join(s, "%d.json" % k), os.path.join(d, "%d.json" % k))
        mv = os.path.join(s, "movers.jsonl")
        if os.path.exists(mv):
            with open(mv, encoding="utf-8", errors="replace") as f, open(os.path.join(d, "movers.jsonl"), "w", encoding="utf-8") as g:
                for ln in f:
                    try:
                        if int(json.loads(ln).get("i", -99)) == i:
                            g.write(ln)
                    except ValueError:
                        pass
    print("archived", fresh, staged, i)
