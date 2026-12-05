"""Idea test 2 (2026-12-02): pick the point a STAGED resume starts from (resume_spec.md R3).

The target step is the step to play again (the failed one, or --from). From the target back to step 2, nearest
first, the first point of the PRODUCER run that is eligible wins; every closer point's reasons are reported. Eligible:
  - the point file and its `stage` record exist (an older point without one is ineligible, with a reason);
  - its `stage.refuse` is empty (judged in the game, on the live objects, in the point's own tick);
  - the walk's setup and every step BEFORE the point are unchanged (they made the world the point holds);
  - the game code is the producer's (a game-code edit changes what the world does: every point is out).
Steps from the point to the target are PLAYED (an edited target step's new actions included: that is the retry).
None eligible -> fresh from step 1, with the reasons (the unresolved replay cost).
"""
import json
import os

import walkgate


def refusal(st):
    """adoption B5 (GPT finding 7): a stage record's refusal reasons; [] = eligible. A record with NO refusal list, a
    list of the wrong type or a non-empty list is refused (StageV2.eligibility in the game has the same rule).
    Plant SEL_OLD=1: the old trust, `.get("refuse", [])` (a missing list reads as empty = eligible)."""
    if os.environ.get("SEL_OLD") == "1":
        old = st.get("refuse", [])
        return ["refused: %s" % r for r in old] if isinstance(old, list) else []
    if "refuse" not in st:
        return ["refused: stage record has no refusal list"]
    rf = st["refuse"]
    if not isinstance(rf, list):
        return ["refused: stage record's refusal list is not a list (%s)" % type(rf).__name__]
    return ["refused: %s" % r for r in rf]


def select(points_dir, walk, target, point_id, ident):
    names = [s.get("name", "") for s in walk.get("steps", [])]
    out = {"target": target, "from": None, "point": "", "search": [], "why": ""}
    if target not in names:
        out["why"] = "no step %r in this walk" % target
        return out
    k = names.index(target)
    if "/" not in point_id:
        out["why"] = "no producer point named (FROM_POINT=<run>/<i>)"
        return out
    run = point_id.rsplit("/", 1)[0]
    prun = os.path.join(points_dir, run)
    try:
        rr = walkgate.load(os.path.join(prun, "run.json"))
        old_walk = walkgate.load(os.path.join(prun, "walk.json"))
    except (OSError, ValueError) as e:
        out["why"] = "the producer run %s can't be read (%s)" % (run, e)
        return out
    pid = rr.get("identity") or {}
    game_same = pid.get("game") == ident.get("game") and bool(pid.get("game"))
    notes = []
    for key in ("testcode", "tools", "test"):
        if pid.get(key) != ident.get(key):
            notes.append("%s changed since the producer (allowed: test side)" % key)
    out["identity_notes"] = notes
    old_names = [s.get("name", "") for s in old_walk.get("steps", [])]
    for j in range(k, 0, -1):
        why = []
        pj = os.path.join(prun, "%d.json" % j)
        if not os.path.exists(pj):
            why.append("no point file %s/%d" % (run, j))
        else:
            try:
                point = walkgate.load(pj)
            except ValueError as e:
                point = None
                why.append("point unreadable (%s)" % e)
            if isinstance(point, dict):
                st = point.get("stage")
                if not isinstance(st, dict):
                    why.append("an older point: no stage record")
                else:
                    why += refusal(st)
                if j >= len(old_names) or j >= len(names) or old_names[j] != names[j]:
                    why.append("step %d's name differs from the producer's" % j)
        if walkgate.steps_hash(old_walk.get("steps", [])[:j]) != walkgate.steps_hash(walk.get("steps", [])[:j]) or \
                walkgate.steps_hash(old_walk.get("setup", [])) != walkgate.steps_hash(walk.get("setup", [])):
            why.append("the setup or a step before it changed (its producer made another world)")
        if not game_same:
            why.append("game code %s != the producer's %s (a game edit changes the world)" % (ident.get("game"), pid.get("game")))
        out["search"].append({"index": j, "step": names[j] if j < len(names) else "?", "distance": k - j, "why": why})
        if not why:
            out["from"] = names[j]
            out["point"] = "%s/%d" % (run, j)
            out["why"] = "point %s, %d step(s) before the target" % (out["point"], k - j)
            return out
    out["why"] = "no point from the target back to step 2 can be staged: fresh from step 1 (replay cost unresolved)"
    return out


def show(sel):
    lines = ["STAGE target '%s'" % sel["target"]]
    for s in sel.get("search", []):
        lines.append("  point %d (%d back) '%s': %s" % (s["index"], s["distance"], s["step"][:60],
                                                        "ELIGIBLE" if not s["why"] else "; ".join(s["why"])))
    for n in sel.get("identity_notes", []):
        lines.append("  note: " + n)
    lines.append("STAGE %s" % (("from '%s' (%s)" % (sel["from"], sel["why"])) if sel["from"] else "fresh: " + sel["why"]))
    return "\n".join(lines)


if __name__ == "__main__":
    import sys
    w = json.load(open(sys.argv[1], encoding="utf-8"))
    print(json.dumps(select(sys.argv[2], w, sys.argv[3], sys.argv[4], {}), indent=1))
