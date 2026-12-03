"""Prove v8's checks (tools/method/v8_manifest.json) the way prove_ghat.py does: a row is PROVED only when its check
FAILS with its plant (the exact kind / mover / blocker / evidence the manifest names) and the clean probe PASSES.

Run a probe (watch it while it runs: CLAUDE.md "never fire and forget"):
    AUTOQ=0 tools/play_walk.sh v8probe --fresh                              the clean run
    AUTOQ=0 PLANT=rock_in_path tools/play_walk.sh v8probe --fresh           a planted run
    AUTOQ=0 NO_MAKE=1 PLANT=rock_in_path tools/play_walk.sh v8probe_scope --fresh
Judge it:
    python tools/method/prove_v8.py clean <run>        -> CLEAN PASS / FAIL (the probe ended DONE, every step passed)
    python tools/method/prove_v8.py row <row> <run> [<clean run>]   -> PROVED / NOT PROVED with the reasons
<run>: the RUN id the client prints (a folder in appdata/playtest[_b]/FindingNaresh/live/points/).
Results are appended to appdata/method/prove_v8.txt.
"""
import json
import os
import struct
import sys
import zlib

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
MAN = os.path.join(HERE, "v8_manifest.json")
OUT = os.path.join(ROOT, "appdata", "method", "prove_v8.txt")


def points_dir(run):
    for lane in ("", "_b"):
        d = os.path.join(ROOT, "appdata", "playtest" + lane, "FindingNaresh", "live", "points", run)
        if os.path.isdir(d):
            return d, lane
    return None, None


def load(p):
    with open(p, encoding="utf-8") as f:
        return json.load(f)


def png_ok(path):
    """A real, decodable PNG of 1280x720: signature, IHDR, and the image data inflates to its full size."""
    try:
        with open(path, "rb") as f:
            b = f.read()
    except OSError:
        return False, "not found"
    if b[:8] != b"\x89PNG\r\n\x1a\n":
        return False, "not a PNG"
    w, h = struct.unpack(">II", b[16:24])
    pos, idat = 8, b""
    while pos < len(b):
        n = struct.unpack(">I", b[pos:pos + 4])[0]
        t = b[pos + 4:pos + 8]
        if t == b"IDAT":
            idat += b[pos + 8:pos + 8 + n]
        pos += 12 + n
    try:
        raw = zlib.decompress(idat)
    except zlib.error as e:
        return False, "image data broken: %s" % e
    if (w, h) != (1280, 720) or len(raw) < h * (w * 3 + 1):
        return False, "%dx%d, %d bytes of pixels" % (w, h, len(raw))
    return True, "%dx%d" % (w, h)


def clean(run):
    d, _ = points_dir(run)
    if d is None:
        return False, ["no run folder %s" % run]
    e = load(os.path.join(d, "end.json"))
    why = []
    if e.get("status") != "DONE":
        why.append("status %s (%s)" % (e.get("status"), e.get("text", "")[:200]))
    if e.get("plants"):
        why.append("planted %s" % e["plants"])
    w = load(os.path.join(d, "walk.json"))
    if len(e.get("step_ms", [])) != len(w.get("steps", [])):
        why.append("step_ms has %d of %d steps" % (len(e.get("step_ms", [])), len(w.get("steps", []))))
    return not why, why


def judge(row, run, clean_run=None):
    man = {r["row"]: r for r in load(MAN)["rows"]}
    r = man.get(row)
    if r is None or r["kind"] != "live":
        return False, ["no live row %s" % row]
    d, lane = points_dir(run)
    if d is None:
        return False, ["no run folder %s" % run]
    e = load(os.path.join(d, "end.json"))
    rr = load(os.path.join(d, "run.json"))
    f = r["fail"]
    why = []
    if rr.get("plants") != [r["plant"]]:
        why.append("run planted %s, the row needs [%s]" % (rr.get("plants"), r["plant"]))
    if rr.get("walk") != r["walk"]:
        why.append("walk %s, the row needs %s" % (rr.get("walk"), r["walk"]))
    if e.get("status") != "FAILED":
        why.append("status %s (FAILED needed)" % e.get("status"))
    if e.get("kind") != f["kind"]:
        why.append("kind %r (%r needed): %s" % (e.get("kind"), f["kind"], e.get("text", "")[:200]))
    if "check" in f and e.get("check") != f["check"]:
        why.append("check %r (%r needed)" % (e.get("check"), f["check"]))
    if f["kind"] == "stuck":
        mv = e.get("mover", "")
        if "mover" in f and mv != f["mover"]:
            why.append("mover %r (%r needed)" % (mv, f["mover"]))
        if "mover_prefix" in f and not mv.startswith(f["mover_prefix"]):
            why.append("mover %r (%s... needed)" % (mv, f["mover_prefix"]))
        bl = e.get("blocker", "")
        if "blocker_has" in f and f["blocker_has"] not in bl:
            why.append("blocker %r (needs %r)" % (bl, f["blocker_has"]))
        if f.get("blocker_named_or_unknown") and not bl:
            why.append("no blocker named")
        if f.get("picture"):
            pic = (e.get("stuck") or {}).get("picture", "")
            if not pic or os.path.normcase(os.path.dirname(os.path.abspath(pic))) != os.path.normcase(os.path.abspath(d)):
                why.append("picture %r is not in this run's folder" % pic)
            else:
                ok, w = png_ok(pic)
                if not ok:
                    why.append("picture %s: %s" % (pic, w))
            if e.get("picture") != pic:
                why.append("end.json picture (look first) %r is not the stuck picture" % e.get("picture"))
        if "still_s" in f:
            s = (e.get("stuck") or {}).get("still_s", -1)
            if not (f["still_s"][0] <= s <= f["still_s"][1]):
                why.append("no progress for %.1f s at the FAIL (needs %s)" % (s, f["still_s"]))
        if "plan_in" in f:
            line = (e.get("stuck") or {}).get("line", "")
            if not any(("plan " + p) in line for p in f["plan_in"]):
                why.append("plan %r (needs one of %s)" % (line, f["plan_in"]))
        if "sidesteps" in f:
            # the walk helper's own tries, from the run's own walk.log (the lane's game log is replaced by the next run)
            want = "  walk: %s gave up after %d sidestep(s)" % (f.get("mover", "P1"), f["sidesteps"])
            lines = open(os.path.join(d, "walk.log"), encoding="utf-8", errors="replace").read().splitlines()
            if want not in lines:
                why.append("walk.log has no %r" % want.strip())
    if clean_run:
        ok, cw = clean(clean_run)
        if not ok:
            why.append("the clean run %s did not pass: %s" % (clean_run, "; ".join(cw)))
    else:
        why.append("no clean run named")
    return not why, why


def untilfail(planted, clean_run):
    """v8fix/until_fail (2026-12-03): both runs FAIL the never-passing watch during step 2's until wait; the clean run
    ends <= 2000 game ms after its FAIL, the planted (until_ignores_fail) one runs on >= 15000 game ms."""
    why = []
    for run, plants, lo, hi in ((planted, ["until_ignores_fail"], 15000, None), (clean_run, [], None, 2000)):
        d, _ = points_dir(run)
        if d is None:
            why.append("no run folder %s" % run)
            continue
        e = load(os.path.join(d, "end.json"))
        rr = load(os.path.join(d, "run.json"))
        tag = "planted" if plants else "clean"
        if rr.get("walk") != "v8untilfail":
            why.append("%s: walk %s (v8untilfail needed)" % (tag, rr.get("walk")))
        if (rr.get("plants") or []) != plants:
            why.append("%s: planted %s (%s needed)" % (tag, rr.get("plants"), plants))
        if e.get("status") != "FAILED" or e.get("kind") != "watch" or e.get("check") != "never true":
            why.append("%s: %s %s %s (FAILED on the watch 'never true' needed)" % (tag, e.get("status"), e.get("kind"), e.get("check")))
        if e.get("failed_index") != 1:
            why.append("%s: failed in step %s (step index 1, the until wait, needed)" % (tag, e.get("failed_index")))
        f2e = e.get("fail_to_end_g_ms")
        if not isinstance(f2e, int) or f2e < 0:
            why.append("%s: no fail_to_end_g_ms (%r)" % (tag, f2e))
        elif lo is not None and f2e < lo:
            why.append("%s: ran on only %d game ms after the FAIL (>= %d needed: the plant did not act)" % (tag, f2e, lo))
        elif hi is not None and f2e > hi:
            why.append("%s: ran on %d game ms after the FAIL (<= %d needed)" % (tag, f2e, hi))
    return not why, why


def main(a):
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    if a[:1] == ["untilfail"] and len(a) == 3:
        ok, why = untilfail(a[1], a[2])
        line = "v8fix/until_fail %s %s %s %s" % ("PROVED" if ok else "NOT PROVED", a[1], a[2], "; ".join(why))
    elif a[:1] == ["clean"] and len(a) == 2:
        ok, why = clean(a[1])
        line = "CLEAN %s %s %s" % ("PASS" if ok else "FAIL", a[1], "; ".join(why))
    elif a[:1] == ["row"] and len(a) >= 3:
        ok, why = judge(a[1], a[2], a[3] if len(a) > 3 else None)
        line = "%s %s %s %s" % (a[1], "PROVED" if ok else "NOT PROVED", a[2], "; ".join(why))
    else:
        print(__doc__)
        return 2
    print(line)
    with open(OUT, "a", encoding="utf-8") as f:
        f.write(line + "\n")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
