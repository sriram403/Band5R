"""Run a Windows test on a new, noninteractive desktop. Never switch desktops.
The console wrapper and its children inherit this desktop and the test log pipes.
Fail closed if Windows cannot create the desktop or the process.
"""
import ctypes as c
from ctypes import wintypes as w
import os
from pathlib import Path
import subprocess
import sys
import uuid


def spectator(args, name):
    """Only rendered playtests publish pictures. No game input crosses desktops."""
    if os.environ.get("FN_VIEW", "0") == "0" or "--nodraw" in args or not any(a.startswith("--playtest") for a in args):
        return
    script = Path(__file__).resolve().with_name("spectator.ps1")
    folder = script.parent.parent / "appdata" / "spectator" / name
    try:
        folder.mkdir(parents=True)
        startup = subprocess.STARTUPINFO()
        startup.dwFlags = subprocess.STARTF_USESHOWWINDOW
        startup.wShowWindow = 7  # SW_SHOWMINNOACTIVE
        label = next(a for a in args if a.startswith("--playtest")).partition("=")[2]
        with (folder / "viewer.log").open("w") as log:
            subprocess.Popen(["powershell.exe", "-NoProfile", "-NonInteractive", "-STA",
                              "-ExecutionPolicy", "Bypass", "-File", str(script), str(folder),
                              str(os.getpid()), script.parent.parent.name + " / " + (label or "test")[:48]],
                             startupinfo=startup, creationflags=subprocess.CREATE_NO_WINDOW,
                             stdin=subprocess.DEVNULL, stdout=log, stderr=log)
        os.environ["FN_SPECTATOR"] = folder.as_posix()
    except OSError as error:
        print("[spectator] unavailable:", error, flush=True)


class Startup(c.Structure):
    _fields_ = [
        ("cb", w.DWORD), ("reserved", w.LPWSTR), ("desktop", w.LPWSTR),
        ("title", w.LPWSTR), ("dimensions", w.DWORD * 7), ("flags", w.DWORD),
        ("show", w.WORD), ("reserved_size", w.WORD), ("reserved_ptr", c.c_void_p),
        ("stdin", w.HANDLE), ("stdout", w.HANDLE), ("stderr", w.HANDLE),
    ]


class Process(c.Structure):
    _fields_ = [("process", w.HANDLE), ("thread", w.HANDLE),
                ("pid", w.DWORD), ("tid", w.DWORD)]


def run(args):
    user = c.WinDLL("user32", use_last_error=True)
    kernel = c.WinDLL("kernel32", use_last_error=True)
    user.CreateDesktopW.restype = w.HANDLE
    user.CreateDesktopW.argtypes = [w.LPCWSTR, w.LPCWSTR, c.c_void_p, w.DWORD, w.DWORD, c.c_void_p]
    user.CloseDesktop.argtypes = [w.HANDLE]
    kernel.CreateProcessW.argtypes = [w.LPCWSTR, w.LPWSTR, c.c_void_p, c.c_void_p, w.BOOL,
                                     w.DWORD, c.c_void_p, w.LPCWSTR, c.POINTER(Startup), c.POINTER(Process)]
    kernel.CloseHandle.argtypes = [w.HANDLE]
    kernel.WaitForSingleObject.argtypes = [w.HANDLE, w.DWORD]
    kernel.GetExitCodeProcess.argtypes = [w.HANDLE, c.POINTER(w.DWORD)]
    name = "FN_Test_" + uuid.uuid4().hex
    desktop = user.CreateDesktopW(name, None, None, 0, 0x0002 | 0x0001 | 0x0080, None)
    if not desktop:
        raise c.WinError(c.get_last_error())
    try:
        spectator(args, name)
        os.environ["FN_TEST_DESKTOP"] = name
        # Deaf to the PC's own pads and wheels: a play-test pretends to be pad 0, and whoever plays another game beside
        # it was pressing its buttons too (List 12). Switches SDL's Windows drivers off; FN_REAL_PADS=1 leaves them on.
        if not os.environ.get("FN_REAL_PADS"):
            for driver in ("JOYSTICK_DIRECTINPUT", "XINPUT_ENABLED", "JOYSTICK_HIDAPI", "JOYSTICK_RAWINPUT",
                           "JOYSTICK_GAMEINPUT", "JOYSTICK_WGI"):
                os.environ["SDL_" + driver] = "0"
        info = Startup(cb=c.sizeof(Startup), desktop=name, flags=subprocess.STARTF_USESTDHANDLES)
        proc = Process()
        import msvcrt
        with open(os.devnull, "rb") as empty:
            for field, stream in (("stdin", empty), ("stdout", sys.stdout), ("stderr", sys.stderr)):
                h = msvcrt.get_osfhandle(stream.fileno())
                os.set_handle_inheritable(h, True)
                setattr(info, field, h)
            line = c.create_unicode_buffer(subprocess.list2cmdline(args))
            if not kernel.CreateProcessW(args[0], line, None, None, True, subprocess.CREATE_NO_WINDOW,
                                         None, None, c.byref(info), c.byref(proc)):
                raise c.WinError(c.get_last_error())
        kernel.CloseHandle(proc.thread)
        try:
            print("[test desktop]", name, "pid", proc.pid, flush=True)
            code = w.DWORD()
            if kernel.WaitForSingleObject(proc.process, 0xffffffff) != 0:
                raise c.WinError(c.get_last_error())
            if not kernel.GetExitCodeProcess(proc.process, c.byref(code)):
                raise c.WinError(c.get_last_error())
            return code.value
        finally:
            kernel.CloseHandle(proc.process)
    finally:
        user.CloseDesktop(desktop)


if __name__ == "__main__":
    sys.exit(run(sys.argv[1:]))
