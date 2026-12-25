"""Does the game really end when its window is closed? A real start (no --playtest) on a private desktop, no sound.
  python tools/test_desktop.py <python.exe> tools/closing_check.py <case> [old]
case: loading (the cross while the world is built), title (the cross on the title page).  old: the fault put back."""
import ctypes as c, os, subprocess, sys, time
from ctypes import wintypes as w
if not os.environ.get("FN_TEST_DESKTOP"):
    sys.exit("only through tools/test_desktop.py")
case, old = sys.argv[1], "old" in sys.argv[2:]
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
data = os.path.join(root, "appdata", "playtest_close_" + case + ("_old" if old else ""))
os.makedirs(os.path.join(data, "local"), exist_ok=True)
env = dict(os.environ, APPDATA=data, LOCALAPPDATA=os.path.join(data, "local"))
log = os.path.join(data, "closing.log")
args = [os.path.join(root, "tools/godot/Godot_v4.7.1-stable_win64.exe"), "--audio-driver", "Dummy", "--path", os.path.join(root, "FindingNaresh")]
if old:
    args += ["--", "--method-fixture=window_gone"]
out = open(log, "wb")
p = subprocess.Popen(args, env=env, stdout=out, stderr=out)
user = c.WinDLL("user32")
def windows():
    found = []
    @c.WINFUNCTYPE(w.BOOL, w.HWND, w.LPARAM)
    def each(h, _):
        pid = w.DWORD(); user.GetWindowThreadProcessId(w.HWND(h), c.byref(pid))
        name = c.create_unicode_buffer(99); user.GetClassNameW(w.HWND(h), name, 99)
        if pid.value == p.pid and name.value == "Engine": found.append(h)
        return True
    user.EnumWindows(each, 0)
    return found
def until(words, secs):
    t = time.time()
    while time.time() - t < secs and p.poll() is None:
        if words in open(log, encoding="utf8", errors="replace").read(): return True
        time.sleep(0.1)
    return False
try:
    ok = until("[World] roads" if case == "loading" else "far joined: all in place", 150)
    if case == "title": time.sleep(3)
    ws = windows()
    print("[closing] %s%s: reached %s, windows %s" % (case, " (fault put back)" if old else "", ok, len(ws)), flush=True)
    if case == "title":              # made small it has to live on
        for h in ws: user.ShowWindowAsync(w.HWND(h), 6)
        time.sleep(4)
        print("[closing] %s  made small: it lives on" % ("PASS" if p.poll() is None else "FAIL"), flush=True)
    for h in ws: user.PostMessageW(w.HWND(h), 0x0010, 0, 0)
    t = time.time()
    while p.poll() is None and time.time() - t < 45: time.sleep(0.1)
    gone = p.poll() is not None
    print("[closing] %s  %s: the game %s (%.1f s), windows left %d" % ("PASS" if ok and gone else "FAIL", case, "ended" if gone else "STILL RUNS without a window", time.time() - t, len(windows())), flush=True)
finally:
    if p.poll() is None: p.kill()
