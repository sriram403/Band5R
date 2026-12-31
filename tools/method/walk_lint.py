"""The offline pre-flight of a walk file (2026-12-23): every fault a walk can be seen to have without a game, all of
them at once, in seconds. tools/play_walk.sh, tools/record_walk.sh and tools/live_all.sh run it before any launch.

  python tools/method/walk_lint.py tools/live/<walk>.json     exit 0 = fine, 7 = problems (listed, each with its step)

Why: recording a 7-step walk took four launches: a repeated pass name, `place_player` given 1 instead of "p1" (seen
only in the game), then an expression naming a property that doesn't exist, 35 s in. What an expression means only the
game knows: LiveControl.gd's dry check reads every one before step 1. This file covers the rest:
  the kinds of action and their keys (LiveControl.gd _do), helper names and arguments (PlayTest.gd's func lines), key
  and pad names, positions, numbers, repeated names, needs, keys left down, the test speed rules (steptimes.py).
Checks: python tools/method/walk_lint_check.py (a bad walk per fault kind; every walk in tools/live).
A NOTE is shown but stops nothing (a release of something never pressed: harmless).
"""
import difflib
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import steptimes  # noqa: E402

PLAYTEST = os.path.join(HERE, "..", "..", "FindingNaresh", "scripts", "dev", "PlayTest.gd")

# kind -> (keys it must have, keys it may have): what LiveControl.gd's _do reads
KINDS = {
    "state": ((), ()), "marker": ((), ()), "stall": ((), ("ms",)), "creature_call": ((), ("dist",)),
    "eval": (("expr",), ()), "wait": (("s",), ()), "until": (("expr",), ("max", "late")),
    "call": (("fn",), ("args",)), "spawn": (("fn",), ("args",)),
    "tap": (("key",), ()), "hold": (("key",), ("s",)), "down": (("key",), ()), "up": (("key",), ()),
    "pad_tap": (("btn",), ()), "pad_hold": (("btn",), ("s",)), "pad_down": (("btn",), ()), "pad_up": (("btn",), ()),
    "pad_axis": (("axis", "v"), ()), "mouse": (("btn", "down"), ()),
    "look": (("at",), ("who", "by")), "walk": (("to",), ("who", "arrive", "max", "route", "profile")),
    "job": (("at",), ("who", "job", "zoom")), "menu": (("row",), ("tab",)),
    "drive": ((), ("road", "to", "until", "kmh", "max", "lane", "late")), "shot": ((), ("name",)),
}
WALK_KEYS = ("name", "setup", "steps", "tspeed", "creature_call")
STEP_KEYS = ("name", "do", "expect", "max", "allow", "needs", "tspeed")
EXPECT_KEYS = ("name", "expr", "within", "watch", "late")
NUMBERS = ("s", "max", "arrive", "ms", "dist", "v", "kmh", "lane", "within")
FLAGS = ("late", "watch", "zoom", "down")
PAD = ("A", "B", "X", "Y", "LB", "RB", "UP", "DOWN", "LEFT", "RIGHT", "BACK", "START", "L3", "R3")
AXIS = ("LX", "LY", "RX", "RY", "LT", "RT")
MOUSE = ("left", "right", "middle")
# Godot's key names (OS.find_keycode_from_string; upper or lower case is the same to it)
KEYS = ["Escape", "Tab", "Backtab", "Backspace", "Enter", "KP Enter", "Insert", "Delete", "Pause", "Print", "SysReq",
        "Clear", "Home", "End", "Left", "Up", "Right", "Down", "PageUp", "PageDown", "Shift", "Ctrl", "Windows", "Alt",
        "CapsLock", "NumLock", "ScrollLock", "Menu", "Space", "Apostrophe", "Comma", "Minus", "Period", "Slash",
        "Semicolon", "Equal", "BracketLeft", "BackSlash", "BracketRight", "QuoteLeft",
        "KP Multiply", "KP Divide", "KP Subtract", "KP Period", "KP Add"]
KEYS += ["F%d" % i for i in range(1, 36)] + ["KP %d" % i for i in range(10)]
KEYS += [chr(c) for c in range(ord("A"), ord("Z") + 1)] + [str(i) for i in range(10)]
KEY_SET = {k.upper() for k in KEYS}
ENUMS = ("Key", "JoyButton", "JoyAxis", "MouseButton")
VALUE_TYPES = ("Array", "Dictionary", "Vector2", "Vector3", "Vector2i", "Vector3i", "Transform3D", "Basis", "Color", "Callable")


def is_num(v):
    return isinstance(v, (int, float)) and not isinstance(v, bool)


def split_top(text):
    """'a: int, b := f(1, 2)' -> its parts at the top level's commas."""
    out, depth, quote, cur = [], 0, "", ""
    for ch in text:
        if quote:
            quote = "" if ch == quote else quote
        elif ch in "\"'":
            quote = ch
        elif ch in "([{":
            depth += 1
        elif ch in ")]}":
            depth -= 1
        elif ch == "," and depth == 0:
            out.append(cur)
            cur = ""
            continue
        cur += ch
    return [p.strip() for p in out + [cur] if p.strip()]


def param(text):
    """'yaw: float' / 'back := 0.0' / 'p' -> (name, type or "", has a default)."""
    m = re.match(r"(\w+)\s*(?::\s*(\w+)(?:\[[^\]]*\])?)?\s*(:?=)?\s*(.*)$", text, re.S)
    name, kind, eq, default = m.group(1), m.group(2) or "", m.group(3), m.group(4).strip()
    if eq == ":=" and not kind:
        kind = ("bool" if default in ("true", "false") else "String" if default[:1] in "\"'" else
                "float" if re.fullmatch(r"-?\d+(\.\d+)?", default) else "")
    return name, kind, bool(eq)


def functions(path=PLAYTEST):
    """{helper name: [(param, type, has a default)]} from PlayTest.gd's func lines (a long one may run on)."""
    with open(path, encoding="utf-8") as f:
        src = f.read()
    more = path.replace("PlayTest.gd", "PlayTestWorld.gd")
    if more != path and os.path.exists(more):
        with open(more, encoding="utf-8") as f:
            src += "\n" + f.read()
    out = {}
    for m in re.finditer(r"^(?:static )?func (\w+)\(", src, re.M):
        depth, i = 1, m.end()
        while depth and i < len(src):
            depth += {"(": 1, ")": -1}.get(src[i], 0)
            i += 1
        out[m.group(1)] = [param(p) for p in split_top(src[m.end():i - 1])]
    return out


def near(word, words):
    got = difflib.get_close_matches(str(word), list(words), n=1, cutoff=0.6)
    return " (did you mean \"%s\"?)" % got[0] if got else ""


def bad_arg(v, kind, resolved):
    """Why value v can't be given to a parameter of this type ("" = it can, or only the game can tell).
    resolved: `call` turns "p1", "p2" and "expr:..." into the real thing first; `spawn` sends them as plain text."""
    if v is None:
        return ""
    if isinstance(v, str) and resolved and v.startswith("expr:"):
        return "" if v[5:].strip() else "an empty \"expr:\""
    player = isinstance(v, str) and v in ("p1", "p2")
    if player and resolved:
        return "a player where a %s is needed" % kind if kind in ("int", "float", "bool", "String", "StringName") + ENUMS + VALUE_TYPES else ""
    if kind == "PlayerRig":
        if player:
            return "\"%s\" is sent as plain text by \"spawn\" (only \"call\" turns it into the player)" % v
        return "%s where a player is needed: write \"p1\" or \"p2\"" % json.dumps(v)
    shown = json.dumps(v)[:60]
    if kind in ("int", "float", "bool") + ENUMS:
        need = "true / false" if kind == "bool" else "a number"
        return "" if isinstance(v, (bool, int, float)) else "%s where %s is needed" % (shown, need)
    if kind in ("String", "StringName"):
        return "" if isinstance(v, str) else "%s where text is needed" % shown
    if kind == "Array":
        return "" if isinstance(v, list) else "%s where a list is needed" % shown
    if kind == "Dictionary":
        return "" if isinstance(v, dict) else "%s where a dictionary is needed" % shown
    if kind in ("", "Variant"):
        return ""
    return "%s where a %s is needed: write \"expr:...\"" % (shown, kind)


class Lint:
    def __init__(self, fns):
        self.fns = fns
        self.problems = []
        self.notes = []
        self.held = {}

    def bad(self, where, what):
        self.problems.append("%s: %s" % (where, what))

    def keys(self, where, d, must, may):
        for k in must:
            if k not in d:
                self.bad(where, "\"%s\" is missing" % k)
        for k in d:
            if k not in must and k not in may and k != "do":
                self.bad(where, "unknown key \"%s\"%s" % (k, near(k, tuple(must) + tuple(may))))
        for k in NUMBERS:
            if k in d and not is_num(d[k]):
                self.bad(where, "\"%s\" must be a number, not %s" % (k, json.dumps(d[k])[:60]))
        for k in FLAGS:
            if k in d and not isinstance(d[k], bool):
                self.bad(where, "\"%s\" must be true or false, not %s" % (k, json.dumps(d[k])[:60]))
        for k in ("expr", "until"):
            if k in d and not (isinstance(d[k], str) and d[k].strip()):
                self.bad(where, "\"%s\" must be an expression in text, not %s" % (k, json.dumps(d[k])[:60]))

    def position(self, where, k, v):
        if isinstance(v, list) and len(v) == 3 and all(is_num(x) for x in v):
            return
        if isinstance(v, str) and re.match(r"(expr|poi):\s*\S", v):
            return
        self.bad(where, "\"%s\" must be [x, y, z], \"poi:<name>\" or \"expr:<expression>\", not %s" % (k, json.dumps(v)[:60]))

    def helper(self, where, c):
        fn, args = c.get("fn"), c.get("args", [])
        if fn is None:
            return
        if not isinstance(fn, str) or fn not in self.fns:
            self.bad(where, "PlayTest.gd has no function \"%s\"%s" % (fn, near(fn, self.fns)))
            return
        if not isinstance(args, list):
            self.bad(where, "\"args\" must be a list, not %s" % json.dumps(args)[:60])
            return
        ps = self.fns[fn]
        least = sum(1 for p in ps if not p[2])
        if not least <= len(args) <= len(ps):
            self.bad(where, "%s takes %s argument(s) (%s), got %d" % (
                fn, least if least == len(ps) else "%d to %d" % (least, len(ps)), ", ".join(p[0] for p in ps) or "none", len(args)))
        for (name, kind, _d), v in zip(ps, args):
            why = bad_arg(v, kind, c.get("do") == "call")
            if why:
                self.bad(where, "%s's \"%s\" got %s" % (fn, name, why))

    def press(self, where, step, what, down):
        if down and what in self.held:
            self.bad(where, "%s is pressed again, still down since %s" % (what, self.held[what]))
        elif down:
            self.held[what] = step
        elif what in self.held:
            del self.held[what]
        else:
            self.notes.append("%s: %s is released but was never pressed" % (where, what))

    def action(self, step, n, c):
        where = "%s, action %d" % (step, n)
        if not isinstance(c, dict):
            self.bad(where, "not an action: %s" % json.dumps(c)[:60])
            return
        what = c.get("do")
        if what is None:
            self.bad(where, "\"do\" is missing%s" % "".join(near(k, ("do",)) for k in c)[:40])
            return
        if not isinstance(what, str) or what not in KINDS:
            self.bad(where, "unknown action \"%s\"%s" % (what, near(what, KINDS)))
            return
        where += " (%s)" % what
        self.keys(where, c, *KINDS[what])
        for k in ("at", "to"):
            if k in c:
                self.position(where, k, c[k])
        if "who" in c and c["who"] not in (1, 2):
            self.bad(where, "\"who\" must be 1 or 2, not %s" % json.dumps(c["who"]))
        for k, ok in (("by", ("input",)), ("route", ("nav",)), ("profile", ("player", "carry")), ("axis", AXIS),
                      ("btn", MOUSE if what == "mouse" else PAD)):
            if k in c and c[k] not in ok:
                self.bad(where, "unknown %s \"%s\": one of %s" % ({"btn": "button"}.get(k, k), c[k], ", ".join(ok)))
        if "key" in c and str(c["key"]).upper() not in KEY_SET:
            self.bad(where, "unknown key name \"%s\"%s" % (c["key"], near(str(c["key"]).capitalize(), KEYS)))
        if what in ("call", "spawn"):
            self.helper(where, c)
        if what in ("down", "up") and "key" in c:
            self.press(where, step, "key %s" % str(c["key"]).upper(), what == "down")
        elif what in ("pad_down", "pad_up") and "btn" in c:
            self.press(where, step, "pad button %s" % c["btn"], what == "pad_down")
        elif what == "mouse" and "btn" in c and isinstance(c.get("down"), bool):
            self.press(where, step, "%s mouse button" % c["btn"], c["down"])

    def walk(self, w):
        if not isinstance(w, dict) or not isinstance(w.get("steps"), list):
            self.bad("the file", "not a walk (a walk has a \"steps\" list)")
            return
        if not w["steps"]:
            self.bad("the file", "no steps")
        self.keys("the walk", w, ("name", "steps"), WALK_KEYS)
        for n, c in enumerate(w.get("setup", []), 1):
            self.action("setup", n, c)
        steps, passes, shaped = {}, {}, True
        for i, st in enumerate(w["steps"], 1):
            if not isinstance(st, dict):
                self.bad("step %d" % i, "not a step: %s" % json.dumps(st)[:60])
                shaped = False
                continue
            nm = str(st.get("name", "step %d" % (i - 1)))         # the driver's own name for a step without one
            step = "step %d \"%s\"" % (i, nm)
            self.keys(step, st, (), STEP_KEYS)
            if nm in steps:
                self.bad(step, "step %d has the same name: give each its own" % steps[nm])
            steps.setdefault(nm, i)
            needs = st.get("needs", [])
            for need in needs if isinstance(needs, list) else []:
                if str(need) not in passes:
                    self.bad(step, "needs \"%s\", which no earlier step expects%s" % (need, near(need, passes)))
            for k in ("needs", "allow", "do", "expect"):
                if k in st and not isinstance(st[k], list):
                    self.bad(step, "\"%s\" must be a list" % k)
                    shaped = False
            do, expect = st.get("do", []), st.get("expect", [])
            for n, c in enumerate(do if isinstance(do, list) else [], 1):
                self.action(step, n, c)
                shaped = shaped and isinstance(c, dict)
            for n, e in enumerate(expect if isinstance(expect, list) else [], 1):
                if not isinstance(e, dict):
                    self.bad("%s, expect %d" % (step, n), "not an expect: %s" % json.dumps(e)[:60])
                    continue
                en = str(e.get("name", nm))
                self.keys("%s, expect \"%s\"" % (step, en), e, ("expr",), EXPECT_KEYS)
                if en in passes:
                    self.bad("%s, expect \"%s\"" % (step, en), "step %d has an expect with this name, so this one would "
                             "never be checked: give each its own" % passes[en])
                passes.setdefault(en, i)
        for what, since in self.held.items():
            self.bad(since, "%s is pressed and never released" % what)
        if shaped:
            self.problems += steptimes.resolve_tspeed(w)[1] + steptimes.creature_call_refusals(w)


def lint(walk, fns=None):
    """-> (problems, notes), each a plain line naming its step."""
    x = Lint(functions() if fns is None else fns)
    x.walk(walk)
    return x.problems, x.notes


def main(a):
    if len(a) != 1:
        print(__doc__)
        return 2
    name = os.path.basename(a[0])
    try:
        with open(a[0], encoding="utf-8") as f:
            walk = json.load(f)
    except (OSError, ValueError) as ex:
        print("WALK FILE %s can't be read: %s" % (name, ex))
        return 7
    problems, notes = lint(walk)
    for n in notes:
        print("note: %s" % n)
    if problems:
        print("WALK FILE %s has %d problem(s); no game was started:" % (name, len(problems)))
        for i, p in enumerate(problems, 1):
            print("  %d. %s" % (i, p))
        return 7
    print("walk file ok: %s, %d steps" % (name, len(walk["steps"])))
    return 0


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    sys.exit(main(sys.argv[1:]))
