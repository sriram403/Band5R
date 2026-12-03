"""Adoption B4 check evidence/kept (2026-12-03): a failed walk's picture and game log survive in its run folder.

  python tools/method/evidence_check.py play     two failing play_walk.sh runs of v8untilfail (lane a)
  python tools/method/evidence_check.py record   one failing record_walk.sh take of v8untilfail (the recording wrapper)

Per failing run: exit 1 and "WALK END: FAILED"; in <run folder>: fail_<i>.png decodes to a non-empty picture
written after the run started; game.log holds "[live] run <this run id>" and the "[walk] FAIL" marker and this
run's walk.log FAIL line; <i>.gamelog.txt starts at "[walk] step <failed step> (", holds the FAIL line, and no
other step's begin line. play: after the SECOND run, the first run's three files are byte-identical (sha256) and
the second run's own files exist apart from them.
Plants (each must FAIL): EVIDENCE_OFF=1 (nothing kept), EVIDENCE_OFF=pic (no picture), EVIDENCE_OFF=log (no logs);
pass the env to this script, it reaches the game and the wrappers. Result lines append to
appdata/method/evidence_check.txt. Exit 0 PASS, 1 FAIL.
"""
import hashlib
import json
import os
import subprocess
import sys
import time

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LIVE = os.path.join(ROOT, "appdata", "playtest", "FindingNaresh", "live")
WALK = "v8untilfail"
BASH = r"C:\Program Files\Git\usr\bin\bash.exe"


def sha(p):
    return hashlib.sha256(open(p, "rb").read()).hexdigest()


def run_walk(tool):
    """One failing run; returns (rc, run id, start unix, output lines)."""
    env = dict(os.environ, AUTOQ="0")
    env.pop("LANE", None)
    t0 = time.time()
    cmd = [BASH, tool, WALK, "--fresh"]
    p = subprocess.run(cmd, cwd=ROOT, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
                       encoding="utf-8", errors="replace", timeout=600)
    out = p.stdout.splitlines()
    run = ""
    for ln in out:
        if ln.startswith("RUN "):
            run = ln.split()[1]
            break
    if not run:   # record_walk prints the client's lines; the RUN line is among them
        for ln in out:
            if "RUN " in ln and "(points:" in ln:
                run = ln.split("RUN ", 1)[1].split()[0]
                break
    return p.returncode, run, t0, out


def judge(rc, run, t0, out):
    """[] when this failing run's evidence is all there, else the misses."""
    miss = []
    last = out[-1] if out else ""
    if rc != 1:
        miss.append("exit %s, not 1" % rc)
    if not last.startswith("WALK END: FAILED"):
        miss.append("last line %r, not 'WALK END: FAILED ...'" % last[:120])
    if not run:
        return miss + ["no RUN line in the output"]
    rdir = os.path.join(LIVE, "points", run)
    try:
        end = json.load(open(os.path.join(rdir, "end.json"), encoding="utf-8"))
    except (OSError, ValueError) as ex:
        return miss + ["no end.json (%r)" % ex]
    i = end.get("failed_index", -1)
    step = str(end.get("failed_step", ""))
    if not isinstance(i, int) or i < 0:
        return miss + ["end.json failed_index %r" % i]
    pic = os.path.join(rdir, "fail_%d.png" % i)
    if not os.path.isfile(pic):
        miss.append("fail_%d.png missing" % i)
    else:
        try:
            from PIL import Image
            im = Image.open(pic)
            im.load()
            w, h = im.size
            ext = im.convert("L").getextrema()
            if w < 100 or h < 100 or ext[0] == ext[1]:
                miss.append("fail_%d.png is %dx%d, extrema %s (empty)" % (i, w, h, ext))
        except Exception as ex:
            miss.append("fail_%d.png does not decode (%r)" % (i, ex))
        if os.path.getmtime(pic) < t0 - 1:
            miss.append("fail_%d.png older than the run start" % i)
    gl = os.path.join(rdir, "game.log")
    if not os.path.isfile(gl):
        miss.append("game.log missing")
    else:
        g = open(gl, encoding="utf-8", errors="replace").read()
        if ("[live] run %s" % run) not in g:
            miss.append("game.log lacks '[live] run %s'" % run)
        if "[walk] FAIL " not in g:
            miss.append("game.log lacks the [walk] FAIL marker")
        wl = os.path.join(rdir, "walk.log")
        fl = [ln for ln in open(wl, encoding="utf-8", errors="replace").read().splitlines()
              if ln.startswith("FAIL ")] if os.path.isfile(wl) else []
        if not fl or ("[walk] " + fl[0]) not in g:
            miss.append("game.log lacks this run's walk.log FAIL line")
    sp = os.path.join(rdir, "%d.gamelog.txt" % i)
    if not os.path.isfile(sp):
        miss.append("%d.gamelog.txt missing" % i)
    else:
        s = open(sp, encoding="utf-8").read().splitlines()
        if not s or not s[0].startswith("[walk] step %s (" % step):
            miss.append("%d.gamelog.txt does not start at the failed step's begin line" % i)
        if not any(ln.startswith("[walk] FAIL ") for ln in s):
            miss.append("%d.gamelog.txt lacks the FAIL line" % i)
        if any(ln.startswith("[walk] step ") and not ln.startswith("[walk] step %s (" % step) for ln in s):
            miss.append("%d.gamelog.txt holds another step's lines" % i)
    return miss


def files_of(run):
    rdir = os.path.join(LIVE, "points", run)
    end = json.load(open(os.path.join(rdir, "end.json"), encoding="utf-8"))
    i = end["failed_index"]
    return [os.path.join(rdir, n) for n in ("fail_%d.png" % i, "game.log", "%d.gamelog.txt" % i)]


def main(mode):
    plant = os.environ.get("EVIDENCE_OFF", "")
    tool = "tools/play_walk.sh" if mode == "play" else "tools/record_walk.sh"
    lines = []
    rc, run, t0, out = run_walk(tool)
    print("\n".join(out[-6:]))
    miss = judge(rc, run, t0, out)
    lines.append("run 1 %s: %s" % (run, "all kept" if not miss else "; ".join(miss)))
    if mode == "play" and not miss:
        before = {p: sha(p) for p in files_of(run)}
        rc2, run2, t02, out2 = run_walk(tool)
        print("\n".join(out2[-6:]))
        miss2 = judge(rc2, run2, t02, out2)
        lines.append("run 2 %s: %s" % (run2, "all kept" if not miss2 else "; ".join(miss2)))
        miss += miss2
        if run2 == run:
            miss.append("the second run has the first run's id")
        for p, h in before.items():
            if not os.path.isfile(p) or sha(p) != h:
                miss.append("%s changed after the second run" % os.path.basename(p))
        if not miss2:
            lines.append("run 1 files unchanged after run 2: %s" % ("yes" if not any("changed" in m for m in miss) else "NO"))
    verdict = "PASS" if not miss else "FAIL"
    msg = "%s evidence/kept %s%s: %s" % (time.strftime("%H:%M:%S"), mode, (" plant EVIDENCE_OFF=%s" % plant) if plant else "",
                                         verdict + (" (" + "; ".join(miss) + ")" if miss else ""))
    os.makedirs(os.path.join(ROOT, "appdata", "method"), exist_ok=True)
    with open(os.path.join(ROOT, "appdata", "method", "evidence_check.txt"), "a", encoding="utf-8") as f:
        f.write(msg + "\n" + "".join("    " + ln + "\n" for ln in lines))
    print("\n".join(lines))
    print(msg)
    return 0 if verdict == "PASS" else 1


if __name__ == "__main__":
    if len(sys.argv) != 2 or sys.argv[1] not in ("play", "record"):
        print(__doc__)
        sys.exit(2)
    sys.exit(main(sys.argv[1]))
