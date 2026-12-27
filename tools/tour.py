"""Play through the class picker and the round-break shop and screenshot them.

Runs on a private copy of the Plutonium folder, so the scripts installed for
play are never touched. HUD text problems only show up in the real client:
the hidden server happily accepts text that the game never draws.

    python tools/tour.py OUTDIR             real game, muted 1280x720 window
    python tools/tour.py OUTDIR --hidden    no window, two bots: script errors, class and shop
                                            for both players, but nothing about readable text
    --scripts DIR                           test other vd_*.gsc files than this repo's
    --also --port N                         hidden run next to another hidden run
    --set vd_tour_late=1                    hidden run where player 2 joins a running match
    --set vd_tour_busy=1                    hidden run with boss, elites, mutators and challenges

The window mode takes the mouse and keyboard focus. Run it only while nobody
uses the PC; it closes the game as soon as somebody touches mouse or keyboard.
"""
import argparse
import ctypes
import ctypes.wintypes as wt
import glob
import os
import re
import shutil
import subprocess
import threading
import time

HERE = os.path.dirname(os.path.abspath(__file__))
REAL = os.path.join(os.environ["LOCALAPPDATA"], "Plutonium")
GAME = r"C:\Program Files (x86)\Steam\steamapps\common\Call of Duty Black Ops"
EXE = "plutonium-bootstrapper-win32.exe"
BAD = re.compile(r"script (compile|runtime|load)? ?error|unknown function|bad syntax|uninitiali[sz]ed|"
                 r"could not find script|unresolved external|exceeded maximum|undefined is not|overflow|"
                 r"Com_ERROR|not precached|cannot cast|bad opcode|infinite loop", re.I)
u32 = ctypes.windll.user32


def script_errors(text):
    """(errors in this mod or at load time, runtime errors in the stock scripts only).

    The real client always reports two stock clientscripts as missing; that is harmless.
    """
    text = re.sub(r"\x1b\[[0-9;]*[A-Za-z]|Plutonium r\d+ > ", "", text)
    lines = [x.strip() for x in text.splitlines() if x.strip()]
    ours, stock = [], []
    for i, line in enumerate(lines):
        if "script runtime error" in line:
            block = lines[i + 1:i + 40]
            ends = [n for n, x in enumerate(block) if x.startswith("locals")]
            if ends:  # else the console has not printed all of it yet
                block = block[:ends[0]]
                (ours if any("/vd_" in x for x in block) else stock).append(" ".join(block[:2]))
        elif BAD.search(line) and "warn/[" not in line and "clientscripts/" not in line:
            ours.append(line)
    return ours, stock


class SomebodyIsHere(Exception):
    pass


class Guard:
    """Notices real mouse or keyboard use. Input sent by this script or the game does not count.

    Only looks at whether an event came from a device, never at which key it was.
    """

    def __init__(self):
        self.touched, self.ready = "", threading.Event()
        threading.Thread(target=self._listen, daemon=True).start()
        if not self.ready.wait(5) or self.touched == "no hook":
            raise SystemExit("Cannot watch for mouse and keyboard use, so the game was not started.")

    def _listen(self):
        proc_type = ctypes.WINFUNCTYPE(ctypes.c_ssize_t, ctypes.c_int, wt.WPARAM, wt.LPARAM)
        user = ctypes.WinDLL("user32", use_last_error=True)
        user.SetWindowsHookExW.argtypes = [ctypes.c_int, proc_type, wt.HINSTANCE, wt.DWORD]
        user.SetWindowsHookExW.restype = wt.HHOOK
        user.CallNextHookEx.argtypes = [wt.HHOOK, ctypes.c_int, wt.WPARAM, wt.LPARAM]
        user.CallNextHookEx.restype = ctypes.c_ssize_t

        def watch(kind, flags_at, injected):
            def proc(code, wparam, lparam):
                if code >= 0 and not ctypes.cast(lparam, ctypes.POINTER(wt.DWORD))[flags_at] & injected:
                    self.touched = self.touched or kind
                return user.CallNextHookEx(None, code, wparam, lparam)
            return proc_type(proc)

        procs = watch("keyboard", 2, 0x10), watch("mouse", 3, 0x01)
        hooks = [user.SetWindowsHookExW(n, f, None, 0) for n, f in zip((13, 14), procs)]
        if not all(hooks):
            self.touched = "no hook"
        self.ready.set()
        msg = wt.MSG()
        while user.GetMessageW(ctypes.byref(msg), None, 0, 0) > 0:
            pass

    def check(self):
        if self.touched:
            raise SomebodyIsHere(self.touched)


def make_box(pluto, scripts):
    """Copy Plutonium without the login token and without any installed scripts."""
    t5 = os.path.join(REAL, "storage", "t5")
    done = subprocess.run(["robocopy", REAL, pluto, "/MIR", "/MT:8", "/XF", "config.json", "console.log",
                           "/XD", os.path.join(t5, "scripts"), os.path.join(t5, "scripts_disabled"),
                           "/NFL", "/NDL", "/NJH", "/NJS", "/NP"], stdout=subprocess.DEVNULL)
    if done.returncode >= 8:
        raise SystemExit("Could not copy the Plutonium folder (robocopy %d)." % done.returncode)
    box_scripts = os.path.join(pluto, "storage", "t5", "scripts")
    zom = os.path.join(box_scripts, "sp", "zom")
    shutil.rmtree(box_scripts, ignore_errors=True)
    os.makedirs(zom)
    files = glob.glob(os.path.join(scripts, "vd_*.gsc"))
    if not files:
        raise SystemExit("No vd_*.gsc files in " + scripts)
    for f in files + [os.path.join(HERE, "tour", "vd_tour.gsc")]:
        shutil.copy(f, zom)


def find_window(pid):
    found = []

    @ctypes.WINFUNCTYPE(ctypes.c_bool, wt.HWND, wt.LPARAM)
    def each(hwnd, _):
        owner, r = wt.DWORD(), wt.RECT()
        u32.GetWindowThreadProcessId(hwnd, ctypes.byref(owner))
        u32.GetClientRect(hwnd, ctypes.byref(r))
        if owner.value == pid and u32.IsWindowVisible(hwnd) and r.right >= 640 and r.bottom >= 400:
            found.append((r.right * r.bottom, hwnd))
        return True

    u32.EnumWindows(each, 0)
    return max(found)[1] if found else None


def picture(hwnd):
    from PIL import ImageGrab
    r, pt = wt.RECT(), wt.POINT(0, 0)
    u32.GetClientRect(hwnd, ctypes.byref(r))
    u32.ClientToScreen(hwnd, ctypes.byref(pt))
    return ImageGrab.grab((pt.x, pt.y, pt.x + r.right, pt.y + r.bottom)).convert("RGB"), pt


def grab(pid, path):
    hwnd = find_window(pid)
    if not hwnd:
        return False
    u32.SetForegroundWindow(hwnd)
    picture(hwnd)[0].save(path, quality=88)
    return True


def key(name):
    code, far = {"enter": (0x1C, 0), "down": (0x50, 1)}[name]  # arrows are extended keys
    u32.keybd_event(0, code, 8 | far, 0)
    time.sleep(0.08)
    u32.keybd_event(0, code, 10 | far, 0)


def start_kino(pid, out, guard):
    """Title screen, Zombies, Solo, Kino. "+map" would skip scripts/sp/zom."""
    last, still, hwnd = None, 0, None
    for _ in range(120):
        time.sleep(0.4)
        guard.check()
        hwnd = find_window(pid)
        if not hwnd:
            continue
        u32.SetForegroundWindow(hwnd)
        now = list(picture(hwnd)[0].resize((64, 36)).convert("L").getdata())
        # The title screen is the first picture that is neither black nor moving.
        same = last and max(abs(x - y) for x, y in zip(now, last)) < 6 and sum(now) / len(now) > 25
        still, last = (still + 1 if same else 0), now
        if still >= 4:
            break
    for name, pause in (("enter", 3), ("down", 0.6), ("enter", 2), ("down", 0.6), ("enter", 2)):
        if not hwnd or u32.GetForegroundWindow() != hwnd:
            raise SystemExit("The game window is not in front, so nothing more was sent.")
        guard.check()
        key(name)
        time.sleep(pause)
    grab(pid, os.path.join(out, "menu.jpg"))
    if u32.GetForegroundWindow() != hwnd:
        raise SystemExit("The game window lost focus, so nothing more was sent.")
    guard.check()
    pt = picture(hwnd)[1]
    for x in (338, 341):
        u32.SetCursorPos(pt.x + x, pt.y + 186)
        time.sleep(0.3)
    u32.mouse_event(2, 0, 0, 0, 0)
    time.sleep(0.08)
    u32.mouse_event(4, 0, 0, 0, 0)


def read(path):
    if not os.path.exists(path):
        return ""
    with open(path, encoding="utf-8", errors="replace") as f:
        return f.read()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("out")
    ap.add_argument("--hidden", action="store_true")
    ap.add_argument("--scripts", default=os.path.join(HERE, "..", "scripts", "sp", "zom"))
    ap.add_argument("--seconds", type=float, default=200)
    ap.add_argument("--also", action="store_true")
    ap.add_argument("--port", default="28995")
    ap.add_argument("--set", action="append", default=[], help="name=value game setting, can be repeated")
    a = ap.parse_args()
    if not (a.hidden and a.also) and EXE in subprocess.run(["tasklist"], capture_output=True, text=True).stdout.lower():
        print("The game is already running.")
        return 2
    os.makedirs(a.out, exist_ok=True)
    box = os.path.join(os.environ["TEMP"], "vd-tour-" + a.port)
    pluto = os.path.join(box, "Plutonium")
    make_box(pluto, a.scripts)
    log = os.path.join(pluto, "storage", "t5", "main", "vd_tour.log")
    if os.path.exists(log):
        os.remove(log)
    sets = {"g_log": "vd_tour.log", "g_logSync": "2", "vd_class_time": "120", "vd_shop_time": "120", "vd_arena": "0"}
    args = [os.path.join(pluto, "bin", EXE), "t5sp", GAME, "-lan"]
    flags = 0
    if a.hidden:
        args += ["-dedicated"]
        sets.update({"net_port": a.port, "sv_maxclients": "4", "sv_maprotation": "map zombie_theater", "vd_tour_bots": "1",
                     "developer": "2", "developer_script": "1"})  # else runtime script errors stay silent
        flags = 0x08000000  # no console window
    else:
        u32.SetProcessDPIAware()
        args += ["-name", "Tour"]
        sets.update({"r_fullscreen": "0", "r_mode": "1280x720", "snd_menu_master": "0", "com_introPlayed": "1",
                     "com_skipintro": "1", "com_startupIntroPlayed": "1"})
    sets.update(x.split("=", 1) for x in a.set)
    if "vd_tour_late" in sets:
        # Stock code trips over a player without a score, and developer mode ends the match for that.
        sets.update({"developer": "0", "developer_script": "0"})
    for k, v in sets.items():
        args += ["+set", k, v]
    if a.hidden:
        args += ["+map_rotate"]
    console = os.path.join(a.out, "console.txt")
    start, seen, result = time.time(), 0, "TIME RAN OUT"
    guard = None if a.hidden else Guard()
    with open(console, "wb") as sink:
        p = subprocess.Popen(args, cwd=pluto, env=dict(os.environ, LOCALAPPDATA=box), stdin=subprocess.PIPE,
                             stdout=sink, stderr=subprocess.STDOUT, creationflags=flags)
        try:
            if not a.hidden:
                start_kino(p.pid, a.out, guard)
            sent_map = False
            while time.time() - start < a.seconds:
                time.sleep(0.15)
                text = read(log)
                if not a.hidden:
                    guard.check()
                    shots = re.findall(r"SHOT (\w+)\n", text)
                    for name in shots[seen:]:
                        print(name, grab(p.pid, os.path.join(a.out, name + ".jpg")), flush=True)
                    seen = len(shots)
                elif not sent_map and "signed in" in read(console):
                    sent_map = True
                    time.sleep(1)
                    p.stdin.write(b"map zombie_theater\n")
                    p.stdin.flush()
                if "TOUR DONE" in text:
                    result = "DONE"
                    break
                if script_errors(read(console))[0]:
                    time.sleep(2)
                    result = "SCRIPT ERROR"
                    break
                if p.poll() is not None:
                    result = "THE GAME CLOSED"
                    break
        except SomebodyIsHere as who:
            result = "SOMEBODY USED THE %s, STOPPED" % str(who).upper()
        finally:
            p.kill()
            p.wait()
    text, said = read(log), read(console)
    for line in re.findall(r"TOUR (?!DONE|FAIL)(.*)", text):
        print(line)
    ours, stock = script_errors(said)
    problems = re.findall(r"TOUR FAIL.*", text) + ours
    for line in sorted(set(stock)):
        print("note, stock script error:", line.encode("ascii", "replace").decode()[:200])
    for line in problems[:20]:
        print(line.encode("ascii", "replace").decode())
    print("%s after %.0fs, %d screens, %d problems" % (result, time.time() - start, text.count("SHOT "), len(problems)))
    return 0 if result == "DONE" and not problems else 1


if __name__ == "__main__":
    raise SystemExit(main())
