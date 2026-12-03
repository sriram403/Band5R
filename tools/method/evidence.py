"""Adoption B4 (2026-12-03): a failed walk's evidence KEPT in its own run folder.

  python tools/method/evidence.py <run folder> <game stdout log>

Called by tools/play_walk.sh and tools/record_walk.sh AFTER the game has exited (after stop_lane.sh --own), so the
shutdown output is in the log too. Before this, the game's stdout went to appdata/live_run<lane>.log, which the next
run of the lane rewrites: a failed run's log was gone by the time anyone looked (and the failure picture, the shared
_shots/test_walk_fail.png, the same). The game itself keeps the picture as <run folder>/fail_<i>.png (LiveControl).

Writes, never overwriting (a run folder belongs to one run):
  <run folder>/game.log          the whole game stdout of this run
  <run folder>/<i>.gamelog.txt   only the failed step's lines: from "[walk] step <name> (" to the FAIL block's end
                                 ("[walk] LOOK FIRST" or the next step / end line), i = end.json failed_index
Plant: EVIDENCE_OFF=1 (or =log) keeps nothing (the old behaviour); EVIDENCE_OFF=pic is the game's switch.
Never changes the walk's exit: it prints one "evidence:" line and exits 0.
"""
import json
import os
import shutil
import sys


def step_lines(lines, step):
    """The failed step's lines: its begin marker -> the FAIL block's end. [] when the marker isn't there."""
    begin = "[walk] step %s (" % step
    start = None
    for k, ln in enumerate(lines):
        if ln.startswith(begin):
            start = k
    if start is None:
        return []
    out = []
    seen_fail = False
    for ln in lines[start:]:
        if out and ln.startswith("[walk] step ") and not ln.startswith(begin):
            break
        out.append(ln)
        if ln.startswith("[walk] FAIL "):
            seen_fail = True
        if seen_fail and ln.startswith("[walk] LOOK FIRST"):
            break
    return out


def keep(rdir, runlog):
    off = os.environ.get("EVIDENCE_OFF", "")
    if off in ("1", "log"):
        return "evidence: OFF (EVIDENCE_OFF=%s, a plant): nothing kept" % off
    if not rdir or not os.path.isdir(rdir):
        return "evidence: no run folder (%s): nothing kept" % rdir
    if not os.path.isfile(runlog):
        return "evidence: no game log at %s: nothing kept" % runlog
    said = []
    gl = os.path.join(rdir, "game.log")
    if os.path.exists(gl):
        said.append("game.log exists already (kept as it was)")
    else:
        shutil.copyfile(runlog, gl)
        said.append("game.log (%d bytes)" % os.path.getsize(gl))
    end = os.path.join(rdir, "end.json")
    try:
        e = json.load(open(end, encoding="utf-8"))
    except (OSError, ValueError):
        e = {}
    i = int(e.get("failed_index", -1)) if isinstance(e.get("failed_index", -1), int) else -1
    if i >= 0:
        lines = open(runlog, encoding="utf-8", errors="replace").read().splitlines()
        part = step_lines(lines, str(e.get("failed_step", "")))
        sp = os.path.join(rdir, "%d.gamelog.txt" % i)
        if os.path.exists(sp):
            said.append("%d.gamelog.txt exists already" % i)
        elif part:
            with open(sp, "w", encoding="utf-8") as f:
                f.write("\n".join(part) + "\n")
            said.append("%d.gamelog.txt (%d lines)" % (i, len(part)))
        else:
            said.append("the failed step's begin line is not in the game log (no %d.gamelog.txt)" % i)
    pic = os.path.join(rdir, "fail_%d.png" % i) if i >= 0 else ""
    if pic:
        said.append("fail_%d.png %s" % (i, "kept" if os.path.isfile(pic) else "MISSING"))
    return "evidence: kept in %s: %s" % (rdir, "; ".join(said))


if __name__ == "__main__":
    if len(sys.argv) != 3:
        print(__doc__)
        sys.exit(2)
    try:
        print(keep(sys.argv[1], sys.argv[2]))
    except Exception as ex:  # never fail the walk for its evidence; say it
        print("evidence: ERROR %r" % ex)
    sys.exit(0)
