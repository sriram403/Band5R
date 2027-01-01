"""The one way to test: python tools/t.py <tests...>      (how and why: notes/TESTING_METHOD.md)
  t.py l14_van l16_mirrors          these, side by side, nothing drawn, as fast as the PC can
  t.py l16_headon:L16_ONLY=ROAD     one part of a test (more settings: another :NAME=value)
  t.py traffic_yard/l14_nails       in another test map than its usual one
  t.py old                          every old feature from the start to the windmill
  t.py doubtful                     those that failed on 2026-12-31: the test or the game? not sorted yet
  t.py set:puzzles                  a set of tools/test_plan.sh
  t.py --draw l16_mirrors           with pictures (_shots_t<n>)          --alone: one at a time (frame rate, tight timing)
  t.py --plant=<name> l14_van       with a planted fault                 --once: a failure is not tried a second time
  t.py --rounds=5 l14_nails         the same test five times             --limit=<s>: seconds for one test
  t.py --movie=D:/x.avi m1_tub      films it, 25 pictures a second, with its sound (ffmpeg makes it small)
  t.py --failed                     what failed the last time
  t.py --stop                       ends the game that stays up five minutes for the next call (before you take the copy away)
  t.py --fresh old                  every test in a game of its own (slow: else one game runs several, a new world for each)
  t.py --alone --draw --size=2560x1440 lag        frame rate
  t.py --copy ../join18 list18 [from]   a new work copy that can play and test at once
Checks that the scripts compile, waits while the user plays, never runs more games than the PC takes (all copies share the
places), longest first, stops a test at its first script error, tries a failure once more. 0 = all passed.
"""
import ctypes, hashlib, json, math, msvcrt, os, re, shutil, subprocess, sys, threading, time
from pathlib import Path

HERE = Path(__file__).resolve().parent.parent
PLACES = 6                     # Ryzen 5600G: six cores (8 tried 2027-01-01: each test slower, no sooner done, two chance reds); one more for a run of one or two tests, or a long list never lets it in
COMMON = Path(subprocess.run(["git", "-C", str(HERE), "rev-parse", "--path-format=absolute", "--git-common-dir"],
                             capture_output=True, text=True).stdout.strip()).parent / "appdata" / "slots"
SETUP = json.loads((HERE / "tools" / "tests.json").read_text())
TIMES = COMMON / "times.json"
TESTS_A_GAME = 12              # then a new one is started
STAY = 1                       # games left up for the next call
EXE = "Godot_v4.7.1-stable_win64_console.exe"
lock = threading.Lock()


def times():
    try: return json.loads(TIMES.read_text())
    except (OSError, ValueError): return {}


def user_plays():
    """A game window that is no test: the user's. Asked at most every 10 s."""
    with lock:
        if time.time() - user_plays.at > 10:
            ps = ("Get-CimInstance Win32_Process -Filter \"Name like 'Godot%'\" | Where-Object { $_.CommandLine -match 'FindingNaresh' "
                  "-and $_.CommandLine -notmatch '--playtest|--headless|--net|--shot|--gym|--write-movie' } | ForEach-Object { $_.ProcessId }")
            out = subprocess.run(["powershell.exe", "-NoProfile", "-NonInteractive", "-Command", ps], capture_output=True, text=True).stdout
            user_plays.now, user_plays.at = bool(out.strip()), time.time()
        return user_plays.now
user_plays.at, user_plays.now = 0.0, False


class Place:
    """One of the PC's places, shared by every copy. Windows frees it by itself when the program ends."""
    def __init__(self, first, count): self.first, self.count = first, count
    def __enter__(self):
        COMMON.mkdir(parents=True, exist_ok=True)
        told = False
        while True:
            if user_plays():
                if not told: print("  the user is playing: waiting", flush=True)
                told = True; time.sleep(10); continue
            for n in range(self.first, self.first + self.count):
                f = open(COMMON / f"place{n}.lock", "a+")
                try:
                    f.seek(0); msvcrt.locking(f.fileno(), msvcrt.LK_NBLCK, 1)
                    self.f, self.n = f, n
                    return n
                except OSError: f.close()
            time.sleep(1)
    def __exit__(self, *_): self.f.close()


class Test:
    def __init__(self, text):
        self.text = text
        name, *sets = text.split(":")
        gym, _, self.name = name.rpartition("/")
        self.gym = gym if "/" in name else SETUP["map"].get(self.name, "")
        if self.gym == "world": self.gym = ""
        self.env = dict(s.split("=", 1) for s in sets)
        self.key = f"{self.gym or 'world'}/{self.name}" + "".join(":" + s for s in sorted(sets))


def born(pid):
    """When the running process with this number was started (0: it has ended). Numbers are used again: never stop one
    without this being the same as when it was ours."""
    k = ctypes.WinDLL("kernel32"); k.OpenProcess.restype = ctypes.c_void_p
    h = ctypes.c_void_p(k.OpenProcess(0x00101000, False, pid))
    if not h: return 0
    t = [ctypes.c_ulonglong() for _ in range(4)]
    try: return t[0].value if k.WaitForSingleObject(h, 0) != 0 and k.GetProcessTimes(h, *map(ctypes.byref, t)) else 0
    finally: k.CloseHandle(h)


class Game:
    """A started game that runs one test after another (FindingNaresh/scripts/dev/TestQueue.gd). One or two stay up for
    the next call of t.py and end by themselves after five minutes without work; changed scripts: a new one."""
    def __init__(self, root, n, read):
        self.data = root / "appdata" / f"playtest_t{n}"
        self.box = self.data / "queue"; self.box.mkdir(parents=True, exist_ok=True)
        (self.data / "runs").mkdir(exist_ok=True)
        self.card, self.log = self.box / "game.json", root / "appdata" / "t" / f"game_{n}.log"
        self.log.parent.mkdir(parents=True, exist_ok=True)
        try: c = json.loads(self.card.read_text())
        except (OSError, ValueError): c = {}
        if c:
            self.pid, self.born, self.done, self.seen, self.readsum = c["pid"], c["born"], c["done"], c["seen"], c["read"]
            if self.up() and c["read"] == read and self.done < TESTS_A_GAME: return
            self.stop()
        (self.box / "job.txt").unlink(missing_ok=True)
        self.done, self.seen, self.readsum = 0, 0, read
        env = dict(os.environ, APPDATA=str(self.data), LOCALAPPDATA=str(self.data / "local"), MPG_DATA=str(self.data), FN_GROUND=str(COMMON))
        with open(self.log, "wb") as out:
            self.pid = subprocess.Popen([sys.executable, str(HERE / "tools/test_desktop.py"), str(root / "tools/godot" / EXE), "--path", str(root / "FindingNaresh"),
                                   "--headless", "--fixed-fps", "60", "res://scenes/TestQueue.tscn", "--", "--playtest=queue", f"--queue={self.box.as_posix()}"],
                                  stdout=out, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL, env=env, creationflags=subprocess.CREATE_NEW_PROCESS_GROUP).pid
        self.born = born(self.pid)
        self.keep()

    def keep(self):
        self.card.write_text(json.dumps({"pid": self.pid, "done": self.done, "seen": self.seen, "read": self.readsum, "born": self.born}))

    def up(self): return self.born != 0 and born(self.pid) == self.born

    def read(self):
        with open(self.log, "rb") as f:
            f.seek(self.seen); new = f.read()
        new = new[:new.rfind(b"\n") + 1]; self.seen += len(new)
        return new.decode("utf-8", "replace")

    def give(self, args, env):
        self.done += 1
        job = self.box / "job.new"; job.write_text("\n".join([str(self.done), "\t".join(args), "\t".join(f"{k}={v}" for k, v in env.items())]), newline="\n")
        job.replace(self.box / "job.txt")
        return str(self.done)

    def stop(self):
        if self.up(): subprocess.run(["taskkill", "/T", "/F", "/PID", str(self.pid)], capture_output=True)    # its own game only
        for k in range(50):
            if not self.up(): break
            time.sleep(0.1)
        self.card.unlink(missing_ok=True)


games = {}            # place -> the game standing there


def shared_run(t, root, o, n, log, args, limit):
    """In the game that stands at this place. Gives (the test's own lines, what went wrong)."""
    g = games.get(n)
    if g is None or not g.up() or g.done >= TESTS_A_GAME:
        if g: g.stop()
        g = games[n] = Game(root, n, o["read"])
    num, start, text, why, over = g.give(args, t.env), time.time(), "", "", False
    while not over and not why:
        time.sleep(0.1)
        ended = not g.up()
        text += g.read()
        over = f"[queue] end {num} " in text
        if over: break
        if ended: why = "the game ended by itself"
        elif "SCRIPT ERROR" in text: time.sleep(1); text += g.read(); why = "script error"
        elif time.time() - start > limit: why = f"no end after {limit:.0f} s"
        elif time.time() - start > 40 and g.done == 1 and "[test desktop]" not in g.log.read_text("utf-8", "replace")[:400]: why = "not on the test desktop"
    log.write_text(text, "utf-8")
    if why or "SCRIPT ERROR" in text: games.pop(n).stop()
    else: g.keep()
    return text, why


def run(t, root, o):
    with Place(1, PLACES + (1 if o["few"] else 0)) as n:
        data = root / "appdata" / f"playtest_t{n}"
        runs = data / "runs"; runs.mkdir(parents=True, exist_ok=True)
        log = root / "appdata" / "t" / (re.sub(r"[^\w=.-]+", "_", t.key) + (f"_{t.round}" if t.round else "") + ".log")
        log.parent.mkdir(parents=True, exist_ok=True)
        prog = runs / "progress.txt"; prog.write_text("")
        draw = o["draw"] or o["movie"] or t.name in SETUP["draw"]
        env = dict(os.environ, APPDATA=str(data), LOCALAPPDATA=str(data / "local"), MPG_DATA=str(data), **t.env)
        cmd = [sys.executable, str(HERE / "tools/test_desktop.py"), str(root / "tools/godot" / EXE), "--path", str(root / "FindingNaresh")]
        cmd += ["--resolution", o["size"]] if draw else ["--headless", "--fixed-fps", "60"]
        cmd += ["--write-movie", o["movie"], "--fixed-fps", "25"] if o["movie"] else []
        cmd += o["engine"].split()
        cmd += ["--", f"--playtest={t.name}", *([f"--gym={t.gym}"] if t.gym else []), "--world-cache", "--refocus=0",
                f"--progress={prog.as_posix()}", f"--shots-dir=res://{o['shots'] or f'_shots_t{n}'}", *o["args"].split()]
        cmd += [f"--method-fixture={o['plant']}"] if o["plant"] else []
        cmd += [] if draw else ["--nodraw"]
        limit = o["limit"] or SETUP["limit"].get(t.name) or max(180, 4 * times().get(t.key, 60))
        start, text, why = time.time(), "", ""
        shared = not (draw or o["alone"] or o["fresh"] or o["plant"] or o["engine"] or o["args"] or t.name in SETUP["own_game"])
        t.fresh = not shared
        if shared: text, why = shared_run(t, root, o, n, log, cmd[cmd.index("--") + 1:], limit)
        else:
          env["FN_GROUND"] = str(COMMON)
          with open(log, "wb") as out:
              p = subprocess.Popen(cmd, stdout=out, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL, env=env)
              while p.poll() is None:
                  time.sleep(0.5)
                  if time.time() - start > limit: why = f"no end after {limit:.0f} s"
                  elif "SCRIPT ERROR" in (text := log.read_text("utf-8", "replace")): why = "script error"; time.sleep(1)
                  elif time.time() - start > 20 and "[test desktop]" not in text: why = "not on the test desktop"
                  if why:
                      subprocess.run(["taskkill", "/T", "/F", "/PID", str(p.pid)], capture_output=True)   # its own game only
                      p.wait(); break
        text = log.read_text("utf-8", "replace")
    t.took, t.log = time.time() - start, log
    t.fails = [l.split("FAIL", 1)[1].strip(" :") for l in text.splitlines() if l.startswith("[test]") and "FAIL" in l]
    t.passes = len(re.findall(r"^\[test\] PASS", text, re.M))
    if not why and "SCRIPT ERROR" in text: why = "script error"
    if not why and not re.search(r"==== \d+ failure\(s\) ====", text): why = "broke off before its end"
    if not why and f"[test] time {t.name}" not in text: why = "never ran (no such test?)"
    if why: t.fails.insert(0, why + "".join("\n      " + l.strip() for l in re.findall(r"SCRIPT ERROR.*(?:\n +at:.*)?", text)[:2]))
    t.ok = not t.fails and "==== 0 failure(s) ====" in text
    if t.ok and not t.passes and t.name not in SETUP["draw"]: t.note = "checked nothing"
    if t.ok:
        with lock:
            all_ = times(); all_[t.key] = round(t.took, 1)
            TIMES.write_text(json.dumps(all_, indent=1, sort_keys=True))
    return t


def go(tests, root, o):
    """All of them, longest first. What nobody timed yet counts as long."""
    known = times()
    todo = sorted(tests, key=lambda t: -known.get(t.key, 999))
    def worker():
        while True:
            with lock:
                if not todo: return
                t = todo.pop(0)
            run(t, root, o)
            with lock:
                print(f"  {'ok  ' if t.ok else 'FAIL'} {t.key}  {t.took:.0f} s, {t.passes} checks" + (f"  ({t.note})" if t.note else ""), flush=True)
                for f in t.fails[:6]: print("      " + f, flush=True)
    o["few"] = len(tests) <= 2
    # starting a game takes about as long as 20 s of tests: no second one for less
    crew = [threading.Thread(target=worker) for _ in range(1 if o["alone"] else min(PLACES, len(tests), math.ceil(sum(known.get(t.key, 60) for t in tests) / 20)))]
    for c in crew: c.start()
    for c in crew: c.join()
    for k, n in enumerate(sorted(games)):
        if k >= STAY: games[n].stop()
    games.clear()


def state(root):
    """The game's files as three sums: what Godot must take in first (files, pictures, class names), every script, and the
    scripts a standing game has read (all but the tests' own files: those are read anew each time)."""
    first, scripts, read = hashlib.sha1(), hashlib.sha1(), hashlib.sha1()
    for p in sorted((root / "FindingNaresh").rglob("*")):
        part = p.relative_to(root / "FindingNaresh").parts
        if part[0] == ".godot" or part[0].startswith("_shots") or p.suffix.upper() == ".TMP" or p.suffix == ".uid" or p.name.startswith("~") or not p.is_file(): continue
        first.update("/".join(part).encode())
        if p.suffix == ".gd":
            text = p.read_bytes()
            first.update(b"".join(re.findall(rb"^(?:class_name|extends|@tool).*$", text, re.M)))
            scripts.update(text)
            if "tests" not in part: read.update(text)
        else: first.update(p.read_bytes() if p.suffix in (".tscn", ".tres", ".godot", ".cfg", ".gdshader", ".import", ".gdextension") else str(p.stat().st_size).encode())
    return [first.hexdigest(), scripts.hexdigest(), read.hexdigest()]


def compiles(root, o=None):
    """Godot reads every script once (13 to 17 s). The same files passed already: not again. Only lines changed inside
    scripts: it runs beside the tests (o["beside"]), and the run counts as failed if it finds something."""
    seen, now = root / "appdata" / "t" / "compiled.txt", state(root)
    had = seen.read_text().split() if seen.exists() else []
    if o is not None: o["read"] = now[0] + now[2]
    if had == now: return True
    def check():
        seen.unlink(missing_ok=True)
        good = _compiles(root)
        if good: seen.write_text("\n".join(now if had[:1] == now[:1] else state(root)))      # it may have written .import files itself
        return good
    if o is None or had[:1] != now[:1]:
        good = check()
        if o is not None: now = state(root); o["read"] = now[0] + now[2]
        return good
    def beside(): o["bad"] = not check()
    o["beside"] = threading.Thread(target=beside); o["beside"].start()
    return True


def _compiles(root):
    log = root / "appdata" / "t" / "compile.log"; log.parent.mkdir(parents=True, exist_ok=True)
    data = root / "appdata"
    with open(log, "wb") as f:
        subprocess.run([str(root / "tools/godot" / EXE), "--path", str(root / "FindingNaresh"), "--headless", "--import"], stdout=f,
                       stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL, env=dict(os.environ, APPDATA=str(data), LOCALAPPDATA=str(data / "local")))
    bad = [l for l in log.read_text("utf-8", "replace").splitlines() if "SCRIPT ERROR" in l and "depended scripts" not in l]
    for l in bad[:10]: print("  " + l)
    return not bad


def copy(folder, branch, start="HEAD"):
    new = Path(folder).resolve()
    has = subprocess.run(["git", "-C", str(HERE), "rev-parse", "-q", "--verify", "refs/heads/" + branch], capture_output=True).returncode == 0
    if not new.exists():
        subprocess.run(["git", "-C", str(HERE), "worktree", "add", *([] if has else ["-b", branch]), str(new), *([branch] if has else [start])], check=True)
    listed = subprocess.run(["git", "-C", str(HERE), "worktree", "list", "--porcelain"], capture_output=True, text=True).stdout
    full = [Path(l[9:]) for l in listed.splitlines() if l.startswith("worktree ")]
    src = next(w for w in [HERE] + full if (w / "tools/godot" / EXE).exists() and (w / "FindingNaresh/.godot").exists())
    for exe in (src / "tools/godot").glob("*.exe"):
        if not (new / "tools/godot" / exe.name).exists(): os.link(exe, new / "tools/godot" / exe.name)
    if not (new / "FindingNaresh/.godot").exists():
        shutil.copytree(src / "FindingNaresh/.godot", new / "FindingNaresh/.godot")
    print(("ready: " if compiles(new) else "DOES NOT COMPILE: ") + str(new))


def main(args):
    if "--copy" in args: return copy(*args[args.index("--copy") + 1:])
    o = {"draw": "--draw" in args, "alone": "--alone" in args, "fresh": "--fresh" in args, "plant": "", "shots": "", "movie": "", "args": "", "engine": "", "size": "1600x900", "limit": 0.0, "rounds": 1, "root": str(HERE)}
    for a in args:
        k, _, v = a.lstrip("-").partition("=")
        if a.startswith("--") and v: o[k] = type(o[k])(v)
    root = Path(o["root"]).resolve()
    if "--stop" in args:
        for card in (root / "appdata").glob("playtest_t*/queue/game.json"):
            g, c = Game.__new__(Game), json.loads(card.read_text())
            g.card, g.pid, g.born = card, c["pid"], c["born"]
            g.stop()
        return 0
    names = []
    for a in (a for a in args if not a.startswith("--")):
        for one in a.split(","):
            if one in ("old", "doubtful"): names += SETUP[one]
            elif one.startswith("set:"):
                out = subprocess.run(["sh", "-c", f". tools/test_plan.sh; test_plan {one}"], cwd=HERE, capture_output=True, text=True).stdout
                names += [f"{l.split('|')[0] or 'world'}/{n}" for l in out.split() for n in l.split("|")[1].split(",")]
            else: names.append(one)
    if "--failed" in args: names = [t["test"] for t in json.loads((root / "appdata/t/result.json").read_text()) if not t["ok"]]
    tests = []
    for name in dict.fromkeys(names):
        for r in range(o["rounds"]):
            t = Test(name); t.round = r; t.note = ""; tests.append(t)
    dev = root / "FindingNaresh/scripts/dev"
    have = {p.stem for p in (dev / "tests").glob("*.gd")} | {n for f in dev.glob("PlayTest*.gd") for n in re.findall(r"^func t_(\w+)\(", f.read_text("utf-8"), re.M)}
    wrong = [t.name for t in tests if t.name not in have]
    if wrong or not tests: print("No such test: " + ", ".join(wrong) if wrong else __doc__); return 2
    start = time.time()
    if not compiles(root, o): print("The scripts do not compile: nothing run."); return 1
    print(f"{len(tests)} test(s), compiled in {time.time() - start:.0f} s", flush=True)
    go(tests, root, o)
    again = [t for t in tests if not t.ok and not (t.fresh and "script error" in t.fails[0])] if "--once" not in args else []
    if again:
        print(f"once more, each in a game of its own: {len(again)}")
        o["fresh"] = True
        first = {id(t): list(t.fails) for t in again}
        go(again, root, o)
        for t in again:
            if t.ok: t.note = "failed once, passed the second time: " + first[id(t)][0]
    if o.get("beside"): o["beside"].join()
    bad = [t for t in tests if not t.ok]
    wall = time.time() - start
    print(f"==== {len(tests) - len(bad)} of {len(tests)} passed, {wall:.0f} s (one after another: {sum(t.took for t in tests):.0f} s) ====")
    for t in tests:
        if t.ok and t.note: print(f"  now and then: {t.key}: {t.note}")
    for t in bad: print(f"  FAIL {t.key}: {t.fails[0] if t.fails else '?'}   {t.log}")
    (root / "appdata/t/result.json").write_text(json.dumps([{"test": t.key, "ok": t.ok, "s": round(t.took), "checks": t.passes, "note": t.note, "fails": t.fails} for t in tests], indent=1))
    if o.get("bad"): print("==== THE SCRIPTS DO NOT COMPILE (above): the results do not count ====")
    return 1 if bad or o.get("bad") else 0


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    sys.exit(main(sys.argv[1:]))
