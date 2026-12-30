"""Does the game know that its window is active when that happens while it loads? A real start (no --playtest), no sound.
(The user, Dec 29: "the cam is not moving". The engine ignores a captured mouse while it thinks its window is not active.)

  python tools/test_desktop.py <python.exe> tools/method/focus_check.py [old]

The window is told "not active" before the world is built and "active" in the middle of the building; no real input is
sent. old: the fault put back, must FAIL. Exit code 0: the game noticed."""
import ctypes as c, os, re, subprocess, sys, time
from ctypes import wintypes as w
if not os.environ.get("FN_TEST_DESKTOP"):
    sys.exit("only through tools/test_desktop.py")
old = "old" in sys.argv[1:]
root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
data = os.path.join(root, "appdata", "playtest_focus" + ("_old" if old else ""))
os.makedirs(os.path.join(data, "local"), exist_ok=True)
log = os.path.join(data, "focus.log")
args = [os.path.join(root, "tools/godot/Godot_v4.7.1-stable_win64.exe"), "--audio-driver", "Dummy", "--path", os.path.join(root, "FindingNaresh"),
        "--", "--freemouse"] + (["--method-fixture=focus_lost"] if old else [])
out = open(log, "wb")
p = subprocess.Popen(args, env=dict(os.environ, APPDATA=data, LOCALAPPDATA=os.path.join(data, "local")), stdout=out, stderr=out)
user = c.WinDLL("user32")


def tell(active):
    told = []
    @c.WINFUNCTYPE(w.BOOL, w.HWND, w.LPARAM)
    def each(h, _):
        pid = w.DWORD(); user.GetWindowThreadProcessId(w.HWND(h), c.byref(pid))
        name = c.create_unicode_buffer(99); user.GetClassNameW(w.HWND(h), name, 99)
        if pid.value == p.pid and name.value == "Engine":
            told.append(bool(user.PostMessageW(w.HWND(h), 0x0006, active, 0)))
        return True
    user.EnumWindows(each, 0)
    print("[focus] told the window active=%d: %s" % (active, told), flush=True)
    return told == [True]


def until(words, secs):
    t = time.time()
    while time.time() - t < secs and p.poll() is None:
        text = open(log, encoding="utf8", errors="replace").read()
        if words in text: return text
        time.sleep(0.05)
    return ""


try:
    ok = bool(until("our page is up", 60)) and tell(0)
    ok = bool(until("[World] roads", 60)) and tell(1) and ok
    said = (re.findall(r"window active: (\w+)", until("[World] undergrowth", 50)) or ["nothing"])[-1]      # some pieces later
    good = ok and said == "true"
    print("[focus] %s%s: clicked into while it loaded, the game thinks its window active: %s" % ("PASS" if good else "FAIL", " (fault put back)" if old else "", said), flush=True)
    sys.exit(0 if good else 1)
finally:
    if p.poll() is None: p.kill()
