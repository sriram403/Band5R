"""Honest endings (2026-12-23): a failed walk's last lines name THIS run, its step and its own reason.

Why: a take that broke off at step 3 ended "TAKE FAILED at '1 the menu...' (point <an older run>)" and "FAILED at None:
None": the wrapper read <walk>_last_fail.json, which this run never got to write (a script error stopped it first).

  why_failed(res, lines, aborted)   used by tools/live.py: the step and the reason when the game's answer has none
  python tools/method/walk_end.py <client log> <points folder> <walk> <parts folder>
        tools/record_walk.sh after a failed part: prints "FAILED at <step>: <why>" (one line); keeps the part's resume
        point only if last_fail is THIS run's (resume_step / resume_point, gate_step / gate_point); else says there is
        none and leaves what a resumed take already had.
Checks: tools/method/walk_lint_check.py.
"""
import json
import os
import re
import sys

STEP_RX = re.compile(r"^step (.*) \(\d+ s, frame \d+\)$")      # LiveControl.gd's line when a step begins


def begun(lines):
    """The last step these lines say began, "" = none."""
    got = [m.group(1) for m in map(STEP_RX.match, lines) if m]
    return got[-1] if got else ""


def why_failed(res, lines, aborted=""):
    """(step, reason) of a failed walk: the game's own words, else what this run's lines and log show."""
    step, why = res.get("failed_step"), res.get("fail")
    if not why:
        own = [ln[5:] for ln in lines if ln.startswith("FAIL ")]
        why = own[0] if own else ("script error: " + aborted if aborted else
                                  "the walk broke off without a reason (read this run's game log)")
    return step or begun(lines) or "the start (no step had begun)", why


def ending(text):
    """(run, the one line that says how it ended) from a client log (tools/live.py's output)."""
    lines = text.replace("\r", "").split("\n")
    run = next((ln.split()[1] for ln in lines if ln.startswith("RUN ")), "")
    res = next((ln[len("RESULT: "):] for ln in lines if ln.startswith("RESULT: ")), "")
    if not res:
        why = next((ln for ln in reversed(lines) if ln.startswith(("STALLED", "no answer", "REFUSED"))), "")
        why = why or "the client stopped without a result: " + next((ln for ln in reversed(lines) if ln.strip()), "nothing printed")
        res = "FAILED at %s: %s" % (begun(lines) or "the start (no step had begun)", why)
    return run, res


def own_point(run, last_fail):
    """(step, point) if last_fail is this run's record, else None."""
    if run and isinstance(last_fail, dict) and last_fail.get("run") == run and last_fail.get("point") and last_fail.get("step"):
        return last_fail["step"], last_fail["point"]
    return None


def main(a):
    if len(a) != 4:
        print(__doc__)
        return 2
    client, points, walk, parts = a
    with open(client, encoding="utf-8", errors="replace") as f:
        run, line = ending(f.read())
    try:
        with open(os.path.join(points, "%s_last_fail.json" % walk), encoding="utf-8") as f:
            last = json.load(f)
    except (OSError, ValueError):
        last = None
    own = own_point(run, last)
    if own:
        for name, text in (("resume_step", own[0]), ("gate_step", own[0]), ("resume_point", own[1]), ("gate_point", own[1])):
            with open(os.path.join(parts, name), "w", encoding="utf-8", newline="") as f:
                f.write(text)
    print(line)
    return 0


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    sys.exit(main(sys.argv[1:]))
