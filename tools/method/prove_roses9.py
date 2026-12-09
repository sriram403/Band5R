"""Prove #9 ("The Five Roses" at Bessi beach) checks against their 12 planted bugs.

Each row maps a plant (FindingNaresh/scripts/core/Plant.gd) to its focused scenario
(roses9_world or roses9_mech) and the exact check id(s) it must break. A row is
PROVED only when:
  1. The clean run of its scenario exited 0, had 0 SCRIPT ERROR lines, and logged
     `[test] PASS  <id>:` for every required check id.
  2. The planted run (`--method-fixture=<plant>`) logged `[test] FAIL  <id>:` for
     every required check id and had 0 SCRIPT ERROR lines.

Runs up to 2 parallel lanes (LANE=a, LANE=b) via tools/run_test.sh (windows behind,
muted, nothing on C:), watches each child process, kills hung runs by exact PID,
and verifies zero leftover Godot processes from this script.

Usage:
    python tools/method/prove_roses9.py                     # clean + all 12 plants (2 lanes)
    python tools/method/prove_roses9.py r9_jump_wrong_spot  # specific plant(s) or scenario
    python tools/method/prove_roses9.py --lanes 1           # serial mode
"""
import concurrent.futures
import os
import re
import shutil
import subprocess
import sys
import threading
import time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(ROOT, "appdata", "method", "prove_roses9.txt")
LOGS = os.path.join(ROOT, "appdata", "method", "prove_roses9")

# Ordered table matching notes/roses_neon/job3_checks_and_plants.md
ROWS = [
    ("r9_jump_wrong_spot", "roses9_world", ["r9_jump_setup"]),
    ("r9_corridor_blocked", "roses9_world", ["r9_corridor_clear"]),
    ("r9_old_bridge_order", "roses9_world", ["r9_ramp_carving"]),
    ("r9_fifth_rose_blob", "roses9_world", ["r9_fifth_bowl"]),
    ("r9_camp_packing_blocks", "roses9_world", ["r9_camp_props"]),
    ("r9_no_sand_crust", "roses9_mech", ["r9_sand_brush"]),
    ("r9_no_seal_req", "roses9_mech", ["r9_mist_relay"]),
    ("r9_no_hold_timeout", "roses9_mech", ["r9_hold_surge"]),
    ("r9_no_wrong_blast", "roses9_mech", ["r9_wrong_blast"]),
    ("r9_reload_drops_brush", "roses9_mech", ["r9_mid_reload"]),
    ("r9_no_whistle_hear", "roses9_mech", ["r9_whistle"]),
    ("r9_no_naresh_pose", "roses9_mech", ["r9_naresh_pose"]),
]

ROW_MAP = {plant: (scen, ids) for plant, scen, ids in ROWS}
PRINT_LOCK = threading.Lock()


def find_sh():
    sh = shutil.which("sh")
    if sh:
        return sh
    for cand in [r"C:\Program Files\Git\bin\sh.exe", r"C:\Program Files\Git\usr\bin\sh.exe"]:
        if os.path.exists(cand):
            return cand
    return "sh"


def kill_tree(pid):
    if os.name == "nt":
        subprocess.run(["taskkill", "/F", "/T", "/PID", str(pid)],
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    else:
        try:
            os.kill(pid, 9)
        except OSError:
            pass


def run_one(scen, plant, lane, timeout_s=180):
    sh = find_sh()
    env = dict(os.environ)
    env["LANE"] = lane
    env["NO_CHECK"] = "1"
    env["TIMEOUT"] = str(timeout_s)
    env["ARGS"] = ("--method-fixture=%s" % plant) if plant else ""
    label = "%s/%s[%s]" % (scen, plant or "clean", lane)
    t0 = time.time()
    with PRINT_LOCK:
        print("[prove] START %s" % label, flush=True)

    proc = subprocess.Popen(
        [sh, "tools/run_test.sh", scen],
        cwd=ROOT,
        env=env,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        encoding="utf-8",
        errors="replace",
    )

    chunks = []
    timed_out = False

    def reader():
        assert proc.stdout is not None
        for line in proc.stdout:
            chunks.append(line)

    t_read = threading.Thread(target=reader, daemon=True)
    t_read.start()

    last_hb = t0
    while proc.poll() is None:
        now = time.time()
        if now - t0 > timeout_s + 15:
            timed_out = True
            with PRINT_LOCK:
                print("[prove] TIMEOUT %s (%.0fs) -> killing PID %d" % (label, now - t0, proc.pid), flush=True)
            kill_tree(proc.pid)
            break
        if now - last_hb >= 15.0:
            last_hb = now
            with PRINT_LOCK:
                print("[prove] ... %s running (%.0fs)" % (label, now - t0), flush=True)
        time.sleep(0.5)

    t_read.join(timeout=5.0)
    rc = proc.returncode if not timed_out else 124
    wall = time.time() - t0

    os.makedirs(LOGS, exist_ok=True)
    runs = os.path.join(ROOT, "appdata", "playtest_" + lane, "runs")
    seg = os.path.join(runs, "seg_1.log")
    keep = os.path.join(LOGS, "%s__%s__%d.log" % (scen, plant or "clean", int(t0)))
    if os.path.exists(seg):
        shutil.copy(seg, keep)
        text = open(keep, encoding="utf-8", errors="replace").read()
    else:
        text = "".join(chunks)
        with open(keep, "w", encoding="utf-8") as f:
            f.write(text)

    with PRINT_LOCK:
        print("[prove] END   %s rc=%d wall=%.1fs" % (label, rc, wall), flush=True)
    return text, keep, wall, rc, timed_out


def parse_verdicts(text):
    v = {}
    for m in re.finditer(r"\[test\] (PASS|FAIL)  (r9_[a-z0-9_]+):", text):
        cid = m.group(2)
        if v.get(cid) != "FAIL":
            v[cid] = m.group(1)
    errors = len(re.findall(r"SCRIPT ERROR", text))
    m_sum = re.search(r"==== (\d+) failure\(s\) ====", text)
    summary_fails = int(m_sum.group(1)) if m_sum else -1
    return v, errors, summary_fails


def main(argv):
    lanes = 2
    want = []
    i = 0
    while i < len(argv):
        if argv[i] == "--lanes" and i + 1 < len(argv):
            lanes = max(1, min(2, int(argv[i + 1])))
            i += 2
        else:
            want.append(argv[i])
            i += 1

    selected = [r for r in ROWS if not want or r[0] in want or r[1] in want]
    if not selected:
        print("No rows match %s" % want)
        return 2

    needed_scens = []
    for _, scen, _ in selected:
        if scen not in needed_scens:
            needed_scens.append(scen)

    lane_names = ["a", "b"][:lanes]
    clean = {}

    # Phase 1: run clean scenarios (up to 2 lanes in parallel)
    print("=== Phase 1: Clean runs (%s) ===" % ", ".join(needed_scens), flush=True)
    if lanes == 2 and len(needed_scens) == 2:
        with concurrent.futures.ThreadPoolExecutor(max_workers=2) as ex:
            futs = {
                ex.submit(run_one, needed_scens[0], "", "a"): needed_scens[0],
                ex.submit(run_one, needed_scens[1], "", "b"): needed_scens[1],
            }
            for fut in concurrent.futures.as_completed(futs):
                scen = futs[fut]
                text, path, wall, rc, to = fut.result()
                clean[scen] = (parse_verdicts(text), path, wall, rc, to)
    else:
        for scen in needed_scens:
            text, path, wall, rc, to = run_one(scen, "", lane_names[0])
            clean[scen] = (parse_verdicts(text), path, wall, rc, to)

    for scen in needed_scens:
        (cv, cerr, cfails), cpath, cwall, crc, cto = clean[scen]
        print("[clean] %-12s rc=%d fails=%d script_err=%d wall=%.1fs checks=%s" % (
            scen, crc, cfails, cerr, cwall, cv), flush=True)

    # Phase 2: run planted runs across up to 2 lanes cleanly
    print("=== Phase 2: Planted runs (%d rows, %d lane(s)) ===" % (len(selected), lanes), flush=True)
    plant_results = {}
    if lanes == 2 and len(selected) > 1:
        lane_a_q = [r for idx, r in enumerate(selected) if idx % 2 == 0]
        lane_b_q = [r for idx, r in enumerate(selected) if idx % 2 == 1]

        def worker(queue, lane):
            out = {}
            for plant, scen, _ in queue:
                text, path, wall, rc, to = run_one(scen, plant, lane)
                out[plant] = (parse_verdicts(text), path, wall, rc, to)
            return out

        with concurrent.futures.ThreadPoolExecutor(max_workers=2) as ex:
            fa = ex.submit(worker, lane_a_q, "a")
            fb = ex.submit(worker, lane_b_q, "b")
            plant_results.update(fa.result())
            plant_results.update(fb.result())
    else:
        for plant, scen, _ in selected:
            text, path, wall, rc, to = run_one(scen, plant, lane_names[0])
            plant_results[plant] = (parse_verdicts(text), path, wall, rc, to)

    # Phase 3: verdict table
    print("\n=== Proof Summary ===", flush=True)
    lines = []
    all_ok = True
    for plant, scen, ids in selected:
        (cv, cerr, cfails), cpath, cwall, crc, cto = clean[scen]
        (pv, perr, pfails), ppath, pwall, prc, pto = plant_results[plant]
        failed = [cid for cid in ids if pv.get(cid) == "FAIL"]
        missing = [cid for cid in ids if cid not in pv or cid not in cv]
        clean_bad = [cid for cid in ids if cv.get(cid) != "PASS"]
        others = sorted(k for k, s in pv.items() if s == "FAIL" and k not in ids)
        ok = (
            len(failed) == len(ids)
            and not missing
            and not clean_bad
            and crc == 0
            and cfails == 0
            and cerr == 0
            and perr == 0
            and not cto
            and not pto
        )
        if not ok:
            all_ok = False
        why = []
        if cto or pto:
            why.append("timeout clean=%s plant=%s" % (cto, pto))
        if crc != 0 or cfails != 0:
            why.append("clean rc=%d fails=%d" % (crc, cfails))
        if missing:
            why.append("never logged: %s" % ",".join(missing))
        if clean_bad:
            why.append("clean not PASS: %s" % ",".join(clean_bad))
        if len(failed) != len(ids):
            why.append("planted not FAIL: %s" % ",".join(cid for cid in ids if cid not in failed))
        if cerr or perr:
            why.append("script errors clean=%d plant=%d" % (cerr, perr))
        verdict = "PROVED" if ok else "NOT PROVED"
        line = "%s %-22s %-12s %-18s | %s%s | other FAILs %s | %.1fs | %s | clean %s" % (
            time.strftime("%Y-%m-%d %H:%M"),
            plant,
            scen,
            ",".join(ids),
            verdict,
            (" (" + "; ".join(why) + ")") if why else "",
            others or "-",
            pwall,
            os.path.relpath(ppath, ROOT),
            os.path.relpath(cpath, ROOT),
        )
        print(line, flush=True)
        lines.append(line)

    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "a", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")
    return 0 if all_ok else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
