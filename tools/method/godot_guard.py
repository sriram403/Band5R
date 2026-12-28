"""At most 2 games on this PC, and none of this copy's lane already running (T4 v2 / T3 v2 lanes).

A game is 2 processes (the _console.exe wrapper starts the game): games are counted without the
wrapper (T1's lesson). Lane folder: appdata/playtest (lane a) or appdata/playtest_<lane>.
  python tools/method/godot_guard.py [lane]          exit 0 = may launch, 3 = refused (why printed)
  python tools/method/godot_guard.py --pids [lane]   the game pids of this copy's lane (one per line)
  GUARD_INJECT="pid\\tcommand line\\n..."            test-only fake process lines (the refusal control)
"""
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))


MOST = 4      # games at once on this PC (the user, 2026-12-28: as many as it takes; four and the processor is at 100 %)


def processes():
    ps = ("Get-CimInstance Win32_Process -Filter \"Name like 'Godot%'\" | "
          "ForEach-Object { \"$($_.ProcessId)`t$($_.CommandLine)\" }")
    r = subprocess.run(["powershell.exe", "-NoProfile", "-NonInteractive", "-Command", ps],
                       capture_output=True, text=True, errors="replace")
    if r.returncode != 0 and not os.environ.get("GUARD_INJECT"):
        # adoption B3 (2026-12-03): a failed query is never "no game" (fail closed: the launch is refused, a stop
        # is not verified)
        print("REFUSED: the process query failed (rc %d): %s" % (r.returncode, r.stderr.strip()[:200]))
        sys.exit(3)
    lines = [ln.strip("\r") for ln in r.stdout.splitlines() if ln.strip()]
    inj = os.environ.get("GUARD_INJECT", "")
    if inj:
        lines += [ln for ln in inj.replace("\\t", "\t").replace("\\n", "\n").splitlines() if ln.strip()]
    return lines


def games(lines):
    return [ln for ln in lines if "_console.exe" not in ln.lower()]


def lane_of(cmdline):
    """A game's lane from its command line: --lane=<x> (walks), else --shots-dir=..._shots_<x> (method_run lane b),
    else --progress=.../appdata/playtest_<x>/... (run_test.sh with LANE=b names its lane only there: job 4, 2026-12-02,
    a lane-b scenario run was read as lane a and refused a lane-a walk)."""
    import re
    m = (re.search(r"--lane=(\w*)", cmdline) or re.search(r"--shots-dir=\S*_shots_(\w+)", cmdline)
         or re.search(r"--progress=\S*/appdata/playtest_(\w+)/", cmdline.replace("\\", "/")))
    return m.group(1) if m else ""


def norm_lane(lane):
    """Lane "a" IS the default lane: its game carries `--lane=` (empty) and its folder is appdata/playtest. Before this
    (adoption B4/B5, 2026-12-03) `stop_lane.sh a` looked for `--lane=a` and appdata/playtest_a: it found no game and
    no lock and said "game gone (verified)" while the game ran on. Plant LANE_A_RAW=1: the old literal name."""
    if os.environ.get("LANE_A_RAW") == "1":
        return lane
    return "" if lane in ("", "a") else lane


TEST_ARGS = ("--playtest", "--nettest", "--shot", "--write-movie", "--gym", "--headless", "--lane=")


def is_players(cmdline):
    """The user's own game (Play.bat: no test argument at all). It counts towards the games at most (MOST), but it is
    never a lane's game: a lane-a walk refused to start beside it, and its stop would have closed it (2026-12-23)."""
    return not any(t in cmdline for t in TEST_ARGS)


def mine(lines, lane):
    """This copy's test games in this lane (never the user's own game)."""
    root = ROOT.replace("\\", "/").lower()
    return [ln for ln in games(lines) if root in ln.replace("\\", "/").lower() and not is_players(ln) and lane_of(ln) == lane]


def main(a):
    pids = False
    if a and a[0] == "--pids":
        pids = True
        a = a[1:]
    lane = norm_lane(a[0] if a else os.environ.get("LANE", ""))
    lines = processes()
    g = games(lines)
    m = mine(lines, lane)
    if pids:
        for ln in m:
            print(ln.split("\t")[0])
        return 0
    if m:
        print("REFUSED: a game of this copy runs in lane '%s': %s" % (lane or "a", m[0][:160]))
        return 3
    if len(g) >= MOST:
        print("REFUSED: %d games already run on this PC (at most %d): %s" % (len(g), MOST, " | ".join(x[:80] for x in g)))
        return 3
    print("ok: %d game(s) on the PC, lane '%s' free" % (len(g), lane or "a"))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
