"""The live control line's client (dev/LiveControl.gd).

Start the game waiting for commands (window behind yours, as the tests are):
    tools/run_test.sh live            (in the background; GYM=<name> for a gym)
Then, one step at a time:
    python tools/live.py '{"do": "state"}'
    python tools/live.py '[{"do": "menu", "tab": "Story", "row": "Nearly out of fuel"}, {"do": "shot", "name": "a"}]'
    python tools/live.py --quit
A planned walk (a watched run): python tools/live.py --walk tools/live/<w>.json
  resumes BY DEFAULT from the step its last run failed at (save points at
  every step); --fresh starts from step 1; --from "<step>" picks one.
It waits for the game's answer and prints it (results, messages, state,
the screenshot's path). Commands are listed at the top of LiveControl.gd.
"""
import json
import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "method"))
import walk_end  # noqa: E402
# T4 v2 lanes: LANE=b -> appdata/playtest_b and appdata/live_run_b.log (lane a: the usual folders).
# LIVE_DIR overrides the folder (only the misroute control uses it: the lane check then refuses).
LANE = os.environ.get("LANE", "")
LIVE = os.environ.get("LIVE_DIR") or os.path.join(HERE, "..", "appdata", "playtest" + ("_" + LANE if LANE else ""), "FindingNaresh", "live")
# the game's output when started as: tools/run_test.sh live > appdata/live_run.log
LOG = os.path.join(HERE, "..", "appdata", "live_run%s.log" % ("_" + LANE if LANE else ""))
SEEN = os.path.join(LIVE, "log_seen")
# the dry check's window in the game's log ("[dry] <expression's place>" ... "[dry] end"): an error printed inside it
# belongs to that expression, and is judged with the others (dry_step), never as an error of the walk
DRY = {"at": None, "errors": []}


def lane_ok():
    """T4 v2: the game in this folder must be this lane's (instance.json, written at ready)."""
    ip = os.path.join(LIVE, "instance.json")
    if not os.path.exists(ip):
        return True, "no game has answered here yet"
    try:
        with open(ip, encoding="utf-8") as f:
            inst = json.load(f)
    except (ValueError, OSError):
        return False, "instance.json unreadable"
    if inst.get("lane", "") != LANE:
        return False, "MISROUTED: lane '%s' asked, the game in %s is lane '%s' (pid %s)" % (LANE or "a", LIVE, inst.get("lane") or "a", inst.get("pid"))
    return True, "lane '%s' pid %s" % (LANE or "a", inst.get("pid"))


def new_errors() -> list:
    """Script errors printed since the last call (a frozen Naresh was a stack
    overflow only the log showed)."""
    if not os.path.exists(LOG):
        return []
    seen = 0
    if os.path.exists(SEEN):
        try:
            seen = int(open(SEEN).read() or 0)
        except ValueError:
            seen = 0
    with open(LOG, "rb") as f:
        pos = seen if seen <= os.path.getsize(LOG) else 0
        f.seek(pos)
        data = f.read()
        data = data[:data.rfind(b"\n") + 1]         # whole lines only: the rest of a half-written one comes next time
        pos += len(data)
        lines = data.decode("utf-8", errors="replace").splitlines()
    with open(SEEN, "w") as f:
        f.write(str(pos))
    # errors only, with the "at:" line that follows one (a WARNING's "at:"
    # line, "possibly benign", stopped a whole run once)
    out = []
    after_error = False
    for ln in lines:
        if ln.startswith("[walk] "):
            DRY["at"] = None                         # a step's line: whatever the dry check did, it is over
        if ln.startswith("[dry] "):
            DRY["at"] = None if ln.startswith("[dry] end") else ln[len("[dry] "):]
            after_error = False
        elif DRY["at"] is not None:
            if "ERROR" in ln:
                DRY["errors"].append((DRY["at"], ln.strip()))
        elif "ERROR" in ln:
            after_error = True
            if not out or out[-1] != ln:
                out.append(ln)
        elif after_error and ln.strip().startswith("at: "):
            out.append(ln)
            after_error = False
        else:
            after_error = False
    return out[:12]


def dry_merge(problems, errors):
    """The dry check's list: the game's own problems plus the errors only its log shows (one line per place)."""
    out = [dict(p) for p in problems]
    seen = {p.get("where") for p in out}
    for where, ln in errors:
        if where not in seen:
            seen.add(where)
            out.append({"where": where, "expr": "", "error": ln})
    return out


def dry_step(run_dir):
    """The game has tried the walk's expressions and holds still for our word (dry.json): add what its log shows,
    answer in dry_verdict.json. -> True once answered."""
    p = os.path.join(run_dir, "dry.json")
    if not os.path.exists(p):
        return False
    try:
        with open(p, encoding="utf-8") as f:
            d = json.load(f)
    except (ValueError, OSError):
        return False
    problems = dry_merge(d.get("problems", []), DRY["errors"])
    tmp = os.path.join(run_dir, "dry_verdict.json.tmp")
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump({"verdict": "STOP" if problems else "OK", "problems": problems}, f)
    os.replace(tmp, os.path.join(run_dir, "dry_verdict.json"))
    return True


def dry_lines(problems):
    """What a person reads when the dry check stops a walk."""
    out = ["REFUSED (walk): the dry check stopped it before step 1: %d expression(s) don't work in the game" % len(problems)]
    for i, p in enumerate(problems, 1):
        out.append("  %d. %s: %s%s" % (i, p.get("where"), p.get("error"), "   [%s]" % p["expr"] if p.get("expr") else ""))
    out.append("  (one that can only work later in the walk: add \"late\": true to that expect / until)")
    return out


def resume_step(walk: dict, ident: dict):
    """autoq (2026-11-17): the default start is ONE decision (walkgate.default_start, shared by --gate-check and the
    walk call): a qualified point (>= 2 valid SAME receipts, no DIFFERENT) as a resume or a REPAIR; otherwise fresh,
    with the reason printed. No more exit 5 + a manual --fresh for a stale point."""
    import walkgate
    d = walkgate.default_start(os.path.join(LIVE, "points"), walk, ident)
    global RESUME_POINT
    RESUME_POINT = d.get("point", "")
    if d["from"] is None:
        print("START fresh: %s" % d["why"], flush=True)
        return None
    print("RESUME (%s) from step '%s', point %s: %s. Start over: --fresh" % (d["mode"], d["from"], d["point"], d["why"]), flush=True)
    return d["from"]


RESUME_POINT = ""


def old_default_receipt(walk, target, from_point, ident, points=None):
    """adoption R9: the OLD path's choice for a retry of `target` (no STAGE): (a) the plain default (`play_walk.sh <w>`,
    walkgate.default_start: a qualified point or fresh) and (b) the explicit `--from <target>` with the same FROM_POINT
    through the rv1 gate's refusal (walkgate.admit: refused -> the real prefix, fresh). Read-only, no game."""
    import walkgate
    points = points or os.path.join(LIVE, "points")
    d = walkgate.default_start(points, walk, ident)
    why, k, _prun, _note = walkgate.admit(points, walk, target, from_point, ident)
    dflt = {"from": d.get("from"), "point": d.get("point", ""), "mode": d.get("mode", ""), "why": d.get("why", "")}
    expl = {"target": target, "point": from_point, "refused": list(why), "choice": "fresh (refused)" if why else "rv1 gate evaluation"}
    summ = "plain default: %s; --from '%s' %s: %s" % (
        "fresh (%s)" % dflt["why"] if dflt["from"] is None else "resume %s (%s)" % (dflt["point"], dflt["mode"]),
        target, from_point or "(no point)", expl["choice"] + (" [" + "; ".join(why)[:200] + "]" if why else ""))
    return {"v": 1, "identity": ident, "default": dflt, "explicit": expl, "summary": summ}


def gate_identity(walk):
    import tree_id
    import walkgate
    d = tree_id.identity()
    d["schema"] = walkgate.SCHEMA
    d["profile"] = os.environ.get("WALK_PROFILE", "play")
    # v8: the steps are hashed AFTER the test speed is resolved into each step (steptimes.resolve_tspeed), so the
    # effective per-step speed policy is part of the receipt identity (GPT review of tscale #8, audit #8)
    d["walk"] = walkgate.steps_hash(walk.get("steps", []))
    d["tspeed"] = [s_.get("tspeed", 1) for s_ in walk.get("steps", [])]
    d["clock"] = walkgate.CLOCK_V        # v8 (GPT audit #9): this run's records carry the game clock format
    return d


def main() -> int:
    args = sys.argv[1:]
    ok, why = lane_ok()
    if not ok and "--gate-check" not in args:
        print("REFUSED (lane): " + why, flush=True)
        return 6
    timeout = 180.0
    quit_after = False
    if "--quit" in args:
        quit_after = True
        args.remove("--quit")
    if "--timeout" in args:
        i = args.index("--timeout")
        timeout = float(args[i + 1])
        del args[i:i + 2]
    walk_from = None
    if "--from" in args:
        i = args.index("--from")
        walk_from = args[i + 1]
        del args[i:i + 2]
    gate_check_only = False
    if "--gate-check" in args:        # T4 v2: the gate's refusal before any launch (no game needed)
        gate_check_only = True
        args.remove("--gate-check")
    fresh = False
    if "--fresh" in args:
        fresh = True
        args.remove("--fresh")
    walk = None
    if "--walk" in args:
        i = args.index("--walk")
        with open(args[i + 1], encoding="utf-8") as f:
            walk = json.load(f)
        del args[i:i + 2]
        timeout = max(timeout, 3600.0)
        import walkgate
        # step-9 round 2 (2026-11-25): the driver skips a pass name already passed, so a repeated one is a
        # step never checked (the ghat's 17 / 18): refuse the walk before any launch or gate work
        rep = walkgate.repeated_names(walk)
        if rep:
            print("REFUSED (walk): %s: the driver skips a name already passed, so the later step is never "
                  "checked; give each its own name (tools/live/make_<walk>.py, then regenerate)" % "; ".join(rep), flush=True)
            return 7
        # v8 (spec_tspeed T1, GPT audit #3): the test speed resolved into every step (1 or 2; drives and unreviewed
        # helpers / expressions 1); the creature call only in a walk that declares it
        import steptimes
        walk, tsw = steptimes.resolve_tspeed(walk)
        tsw += steptimes.creature_call_refusals(walk)
        if tsw:
            print("REFUSED (walk): %s" % "; ".join(tsw), flush=True)
            return 7
        # By default a walk resumes from the step its last run failed at (the
        # user, 2026-11-10: a model restarted 10 trial plays from step 1 though
        # the save points were there). --fresh starts over; --from picks a step.
        ident = gate_identity(walk)
        explicit = walk_from is not None
        stage_sel = None
        old_default = None
        if os.environ.get("STAGE") == "1" and walk_from is not None:
            # idea test 2: a STAGED resume: the nearest eligible point at or before the target, its prefix played
            import stagesel
            if os.environ.get("STAGE_DIRECT") == "1":
                # adoption B5, TEST ONLY: the selector bypassed; FROM_POINT goes to the game as a staged resume as it is
                # (the game's own eligibility guard must refuse a bad point: it doesn't trust the client)
                stage_sel = {"target": walk_from, "from": walk_from, "point": os.environ.get("FROM_POINT", ""),
                             "search": [], "why": "STAGE_DIRECT (test only): the selector bypassed"}
                print("STAGE DIRECT (test only): the selector bypassed, point %s sent as it is" % stage_sel["point"], flush=True)
            else:
                stage_sel = stagesel.select(os.path.join(LIVE, "points"), walk, walk_from, os.environ.get("FROM_POINT", ""), ident)
                print(stagesel.show(stage_sel), flush=True)
            # adoption R9 (the review's old-default gap): what the OLD path (no STAGE) would have done with this retry,
            # decided now under this run's identity; the game keeps it in run.json (tools/method/old_default_check.py)
            old_default = old_default_receipt(walk, walk_from, os.environ.get("FROM_POINT", ""), ident)
            print("OLD DEFAULT: %s" % old_default["summary"], flush=True)
            if gate_check_only:
                return 0
            walk_from = stage_sel["from"]
            explicit = False
        if walk_from is None and not fresh and stage_sel is None:
            walk_from = resume_step(walk, ident)
        point_id = (os.environ.get("FROM_POINT", "") if explicit else "") if walk_from else ""
        if stage_sel is not None:
            point_id = stage_sel["point"]
        if walk_from and not point_id:
            point_id = RESUME_POINT
        run_id = "%s_%s_%d" % (walk.get("name", "walk"), time.strftime("%Y%m%d_%H%M%S"), os.getpid())
        k, prun, repair, l3_on = -1, "", False, True
        if walk_from and stage_sel is None:
            # T4 v2: refuse an unusable point BEFORE any input is sent
            why, k, prun, probe_note = walkgate.admit(os.path.join(LIVE, "points"), walk, walk_from, point_id, ident,
                                                      probe=os.environ.get("GATE_PROBE") == "1")
            repair = probe_note.startswith("REPAIR")
            l3_on = True
            if repair and not why:
                # autoq (GPT audit #2): layer 3 live only if every step in the producer's +3 s window is unchanged
                t3p = os.path.join(prun, "%d.t3.json" % k)
                l3_on, l3_why = walkgate.spill_ok(walkgate.load(os.path.join(prun, "walk.json")), walk, k,
                                                  walkgate.load(t3p) if os.path.exists(t3p) else None)
                print("GATE: %s: layers 1 + 2 and the final pre-input check decide; layer 3 %s" % (
                    probe_note, "ON (its window's steps are unchanged)" if l3_on else "n/a: " + l3_why), flush=True)
            elif probe_note:
                print("GATE PROBE (test only): the point would be refused (%s); restoring anyway to show layer 2" % probe_note, flush=True)
            if why:
                print("REFUSED (gate, before any input): %s" % "; ".join(why), flush=True)
                print("  -> play the real prefix: --fresh (the ghat's only real producer is step 1, F1 Puzzles)", flush=True)
                return 5
        if gate_check_only:
            print("GATE CHECK: %s" % ("resume from %s (%s) admitted to gate evaluation" % (point_id, walk_from) if walk_from else "fresh walk"), flush=True)
            return 0
    src = args[0] if args else "[]"
    if src.startswith("@"):          # a saved walk: tools/live/<name>.json
        with open(src[1:], encoding="utf-8") as f:
            src = f.read()
    cmds = json.loads(src)
    if isinstance(cmds, dict):
        cmds = [cmds]
    res_path = os.path.join(LIVE, "res.json")
    last = -1
    if os.path.exists(res_path):
        try:
            with open(res_path, encoding="utf-8") as f:
                last = int(json.load(f).get("id", -1))
        except (ValueError, OSError):
            pass
    cid = max(last + 1, int(time.time() * 10) % 1000000000)
    if walk is not None:
        try:                             # an earlier run's lines are never this run's (the game starts the file anew)
            os.remove(os.path.join(LIVE, "walk.log"))
        except OSError:
            pass
        new_errors()                     # only errors from now on (read before the walk is sent: none of its own lost)
        DRY.update(at=None, errors=[])
    tmp = os.path.join(LIVE, "cmd.tmp")
    with open(tmp, "w", encoding="utf-8") as f:
        msg = {"id": cid, "cmds": cmds, "quit": quit_after}
        if walk is not None:
            msg = {"id": cid, "walk": walk, "from": walk_from or "", "from_point": point_id, "run": run_id, "identity": ident}
            if os.environ.get("AUTOQ_CHILD") == "1":       # autoq child (qualification / probe): last_fail untouched
                msg["no_last_fail"] = True
                msg["mode"] = os.environ.get("AUTOQ_MODE", "qualify")
            if os.environ.get("WIDE_OBS") == "1":          # the wide diagnostic observation (restore check)
                msg["wide"] = True
            if os.environ.get("STOP_AFTER"):               # a probe: end the walk after this step (the walk stays whole)
                nms = [s_.get("name", "") for s_ in walk.get("steps", [])]
                if os.environ["STOP_AFTER"] not in nms:
                    print("STOP_AFTER: no step '%s'" % os.environ["STOP_AFTER"], flush=True)
                    return 4
                msg["stop_after"] = nms.index(os.environ["STOP_AFTER"])
            if os.environ.get("WALK_FAIL_AT"):           # test-only control: "<step index>:<game s>"
                st_, s_ = os.environ["WALK_FAIL_AT"].split(":")
                msg["fail_at"] = {"step": int(st_), "s": float(s_)}
            if os.environ.get("GATE_L2_CONTINUE") == "1":    # test-only control: past a layer 1+2 DIFFERENT
                msg["l2_continue"] = True
            if os.environ.get("GATE_DROP"):              # test-only control (resume fix v1): "hearing", "vars", "bodies"
                msg["drop"] = os.environ["GATE_DROP"].split(",")
            if os.environ.get("GATE_PERTURB"):           # test-only control: "van:0.2"
                w_, dx_ = os.environ["GATE_PERTURB"].split(":")
                msg["perturb"] = {"what": w_, "dx": float(dx_)}
            # v8 (spec 6): the measured steps' limits travel in the MESSAGE, never in the walk (no point voided)
            import steptimes
            msg["limits"] = steptimes.limits(walk)
            # idea test 2: when the retry was invoked (both arms), the producer's pictures, the staged resume
            msg["t0_unix"] = float(os.environ.get("WALK_T0") or time.time())
            if os.environ.get("STAGE_SHOTS"):
                msg["stage_shots"] = [int(x) for x in os.environ["STAGE_SHOTS"].split(",") if x.strip()]
            if stage_sel is not None and walk_from:
                msg["stage"] = True
                msg["stage_target"] = stage_sel["target"]
                msg["stage_search"] = stage_sel["search"]
                msg["no_last_fail"] = True          # the producer's last_fail stays the record
            if old_default is not None:
                msg["old_default"] = old_default    # adoption R9: the old path's choice, kept in run.json
        json.dump(msg, f)
    for _ in range(50):
        try:
            os.replace(tmp, os.path.join(LIVE, "cmd.json"))
            break
        except PermissionError:      # the game is reading the old one (Windows)
            time.sleep(0.05)
    t0 = time.time()
    walk_log = os.path.join(LIVE, "walk.log")
    shown = 0
    gate_state = {}
    if walk is not None:
        print("RUN %s (points: %s)" % (run_id, os.path.join(LIVE, "points", run_id)), flush=True)
        if walk_from and stage_sel is None:
            gate_state = {"k": k, "prun": prun, "rrun": os.path.join(LIVE, "points", run_id), "l2": False, "l3": False,
                          "l2f": False, "repair": repair, "l3_on": l3_on}
    end_seen = None
    lines, aborted, dry_done = [], "", False
    while time.time() - t0 < timeout:
        time.sleep(0.1)
        if walk is not None:
            # the walk's lines as they come, and a script error stops it
            if os.path.exists(walk_log):
                with open(walk_log, encoding="utf-8", errors="replace") as f:
                    lines = f.read().splitlines()
                for ln in lines[shown:]:
                    print(ln, flush=True)
                    if (ln.startswith("FAILED ") or ln.startswith("DONE ")) and " in " in ln and end_seen is None:
                        end_seen = time.time()
                shown = len(lines)
            # dry.json is looked for BEFORE the log is read: what the log says of the dry check is then all there
            dry_ready = not dry_done and os.path.exists(os.path.join(LIVE, "points", run_id, "dry.json"))
            errs = new_errors()
            if dry_ready:
                dry_done = dry_step(os.path.join(LIVE, "points", run_id))
            if errs:
                aborted = aborted or errs[0]
                with open(os.path.join(LIVE, "abort"), "w", encoding="utf-8") as f:
                    f.write(errs[0])
            if gate_state:
                gate_step(gate_state)
        try:
            with open(res_path, encoding="utf-8") as f:
                res = json.load(f)
        except (ValueError, OSError):
            res = {}
        # autoq (2026-11-17; GPT results audit F3: the result is read FIRST): the walk printed its end, but no matching
        # result came in 30 s (a lost rename once cost 13 min) -> STALLED, exit 2
        if walk is not None and end_seen is not None and time.time() - end_seen > 30 and int(res.get("id", -2)) != cid:
            print("STALLED: the walk ended (its end line is printed) but no result came in 30 s", flush=True)
            return 2
        if int(res.get("id", -2)) == cid:
            if walk is not None:
                if res.get("refused") == "dry check":
                    print("\n".join(dry_lines(res.get("problems", []))), flush=True)
                    return 7
                if gate_state:
                    gate_final(gate_state)
                print("RESULT:", "ok" if res.get("ok") else "FAILED at %s: %s" % walk_end.why_failed(res, lines, aborted))
                print("run %s; inputs sent %s, dropped by the gate %s, held at the failure picture %s" % (
                    res.get("run"), res.get("input_sends"), res.get("blocked_sends"), res.get("held_at_shot")))
                if res.get("shot"):
                    print("shot:", res["shot"])
                if res.get("picture"):
                    print("LOOK FIRST: %s" % res["picture"], flush=True)
                # v8 (spec 6): measured step times from a fresh, unplanted, DONE play-profile run only
                import steptimes
                endp = os.path.join(LIVE, "points", run_id, "end.json")
                try:
                    end = walkgate.load(endp)
                except (OSError, ValueError):
                    end = None
                meta = {"run": run_id, "from": walk_from or "", "profile": os.environ.get("WALK_PROFILE", "play"),
                        "probe": bool(os.environ.get("STOP_AFTER") or os.environ.get("GATE_PROBE") == "1"),
                        "repair": bool(repair), "recording": os.environ.get("WALK_PROFILE", "play") != "play",
                        "child": os.environ.get("AUTOQ_CHILD") == "1",
                        "control": any(os.environ.get(x) for x in ("WALK_FAIL_AT", "GATE_L2_CONTINUE", "GATE_DROP", "GATE_PERTURB"))}
                wrote, why_not = steptimes.write_times(walk, end, meta)
                print("step times: %s" % (("wrote %d step(s) to %s" % (len(wrote), steptimes.times_path(walk.get("name", "walk"))))
                                          if wrote else "none written (%s)" % (why_not or "every step measured already")), flush=True)
                for k in ("naresh", "p1", "p2", "creatures", "story"):
                    if k in res.get("state", {}):
                        print("%s: %s" % (k, json.dumps(res["state"][k], separators=(",", ":"))))
                return 0 if res.get("ok") else 1
            for r in res.get("results", []):
                print("result:", json.dumps(r, separators=(",", ":")))
            for m in res.get("messages", []):
                print("msg:", m)
            for k, v in res.get("state", {}).items():
                print("%s: %s" % (k, json.dumps(v, separators=(",", ":"))))
            if res.get("shot"):
                print("shot:", res["shot"])
            for e in new_errors():
                print("ERROR in log:", e)
            return 0 if all(r.get("ok", True) for r in res.get("results", [])) else 1
    print("no answer in %.0f s%s (is the game running? tools/run_test.sh live)" % (
        timeout, ", last step begun: %s" % (walk_end.begun(lines) or "none") if walk is not None else ""))
    return 2


def gate_step(g):
    """During a resume: layer 1 + 2 as soon as the restored observation exists (the game waits for it
    before the step's first input); layer 3 as soon as the resume's +3 s sample exists (DIFFERENT
    stops the walk: a step resumed from a point that fails the gate doesn't count)."""
    import walkgate
    k = g["k"]
    ro = os.path.join(g["rrun"], "%d.restored.obs.json" % k)
    if not g["l2"] and os.path.exists(ro):
        try:
            robs = walkgate.load(ro)
        except ValueError:
            return
        pobs = walkgate.load(os.path.join(g["prun"], "%d.obs.json" % k))
        # v8 (GPT audits #2 / #9): the restored observation is on the game clock and taken at 1x / 60 ticks
        l1 = walkgate.layer1(robs) + walkgate.clock_rules(robs, walkgate.CLOCK_V, "restored observation")
        d = walkgate.layer2(pobs, robs)
        v = "SAME" if not (l1 or d) else ("REFUSED" if l1 else "DIFFERENT")
        why = "; ".join(l1 + ["%s: %s -> %s" % (x[0], str(x[1])[:60], str(x[2])[:60]) for x in d[:12]]) + (" (+%d more)" % (len(d) - 12) if len(d) > 12 else "")
        tmp = os.path.join(g["rrun"], "%d.l2.json.tmp" % k)
        with open(tmp, "w", encoding="utf-8") as f:
            json.dump({"verdict": v, "why": why, "diffs": d, "layer1": l1}, f)
        os.replace(tmp, os.path.join(g["rrun"], "%d.l2.json" % k))
        print("GATE layer 1+2: %s %s" % (v, why[:400]), flush=True)
        g["l2"] = True
    fo = os.path.join(g["rrun"], "%d.final.obs.json" % k)
    if g["l2"] and not g.get("l2f") and os.path.exists(fo):
        # resume fix v1: the final pre-input check (the world as it will start the step, still paused)
        try:
            fobs = walkgate.load(fo)
        except ValueError:
            return
        pobs = walkgate.load(os.path.join(g["prun"], "%d.obs.json" % k))
        d = walkgate.layer2(pobs, fobs)
        cr = walkgate.clock_rules(fobs, walkgate.CLOCK_V, "final observation")
        v = "SAME" if not (d or cr) else ("REFUSED" if cr else "DIFFERENT")
        why = "; ".join(cr + ["%s: %s -> %s" % (x[0], str(x[1])[:60], str(x[2])[:60]) for x in d[:12]])
        tmp = os.path.join(g["rrun"], "%d.l2f.json.tmp" % k)
        with open(tmp, "w", encoding="utf-8") as f:
            json.dump({"verdict": v, "why": why, "diffs": d}, f)
        os.replace(tmp, os.path.join(g["rrun"], "%d.l2f.json" % k))
        print("GATE final pre-input check: %s %s" % (v, why[:400]), flush=True)
        g["l2f"] = True
    rt = os.path.join(g["rrun"], "%d.t3.json" % k)
    if not g.get("l3_on", True):
        return
    if g["l2"] and not g["l3"] and os.path.exists(rt):
        try:
            rt3 = walkgate.load(rt)
        except ValueError:
            return
        ft = os.path.join(g["prun"], "%d.t3.json" % k)
        d3 = walkgate.layer3(walkgate.load(ft) if os.path.exists(ft) else None, rt3)
        print("GATE layer 3 (+3 game s): %s %s" % ("SAME" if not d3 else "DIFFERENT", "; ".join(d3)[:600]), flush=True)
        if d3 and os.environ.get("GATE_NOABORT") != "1":
            with open(os.path.join(LIVE, "abort"), "w", encoding="utf-8") as f:
                f.write("gate layer 3 DIFFERENT: " + "; ".join(d3)[:300])
        g["l3"] = True


def gate_final(g):
    import walkgate
    rt = os.path.join(g["rrun"], "%d.t3.json" % g["k"])
    for _ in range(100 if g.get("l3_on", True) else 0):    # the +3 s sample may land just after the walk's end
        if os.path.exists(rt):
            break
        time.sleep(0.1)
    gate_step(g)
    rec = walkgate.judge_resume(g["prun"], g["k"], g["rrun"], repair=bool(g.get("repair")))
    with open(os.path.join(g["rrun"], "%d.gate.json" % g["k"]), "w", encoding="utf-8") as f:
        json.dump(rec, f, indent=1)
    print("GATE receipt %s: %s (failed layers %s)" % (os.path.join(g["rrun"], "%d.gate.json" % g["k"]), rec["verdict"], rec["failed_layers"]), flush=True)


if __name__ == "__main__":
    sys.exit(main())
