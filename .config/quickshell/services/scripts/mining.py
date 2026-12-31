#!/usr/bin/env python3
"""Mines coins in Club Penguin Journey: walk to a random spot, dance, repeat.

mining.py <x> <y> <w> <h> <walk s> <mine s> <jitter s>

The area is in screen coordinates, as slurp gives them; the game is the window
under it. Prints a JSON line for every step: {"state": ..., "cycle": n,
"seconds": n}, or {"error": ...} before leaving.

Ported from the user's own cpj_miner. Hyprland does the pointing and the
focusing, in the same coordinates as slurp whatever the monitors. Placing the
pointer that way isn't told to the window, so the last pixel and the click are
a Wayland virtual pointer's; the keys are /dev/uinput's (the user must be in
the `input` group), because the game wants Alt held while the pointer arrives.
"""
import fcntl, json, os, random, signal, socket, struct, subprocess, sys, time

EV_KEY = 1
KEY_ALT, KEY_D, BTN_LEFT = 56, 32, 0x110
SET_EVBIT, SET_KEYBIT = 0x40045564, 0x40045565
DEV_SETUP, DEV_CREATE, DEV_DESTROY = 0x405C5503, 0x5501, 0x5502


def say(**what):
    # Also how it ends if the shell goes away: the pipe breaks.
    print(json.dumps(what), flush=True)


class Failed(Exception):
    pass


# --- what is on screen -------------------------------------------------------

def inside(window, x, y):
    return (window["at"][0] <= x < window["at"][0] + window["size"][0]
            and window["at"][1] <= y < window["at"][1] + window["size"][1])


def on_top(clients, monitors, x, y):
    """The window that would get a click at (x, y), or None."""
    shown = set()
    for m in monitors:
        if m["x"] <= x < m["x"] + m["width"] / m["scale"] and m["y"] <= y < m["y"] + m["height"] / m["scale"]:
            special = (m.get("specialWorkspace") or {}).get("id")
            shown = {special or m["activeWorkspace"]["id"]}
    here = [c for c in clients if c["mapped"] and not c["hidden"] and inside(c, x, y)
            and (c["workspace"]["id"] in shown or c["pinned"])]
    # Pinned over fullscreen over floating over tiled, then the last one used.
    here.sort(key=lambda c: (not c["pinned"], not c["fullscreen"], not c["floating"], c["focusHistoryID"]))
    return here[0] if here else None


def ask(what):
    return json.loads(subprocess.run(["hyprctl", what, "-j"], capture_output=True, text=True, timeout=5).stdout)


def do(action):
    subprocess.run(["hyprctl", "dispatch", action], capture_output=True, timeout=5)


def locked():
    return subprocess.run(["hyprctl", "locked"], capture_output=True, text=True, timeout=5).stdout.strip() == "true"


# --- keys and button ---------------------------------------------------------

class Keyboard:
    def __init__(self):
        self.fd = os.open("/dev/uinput", os.O_WRONLY | os.O_NONBLOCK)
        fcntl.ioctl(self.fd, SET_EVBIT, EV_KEY)
        # It needs a keyboard's worth of keys to be taken for one.
        for key in range(1, 120):
            fcntl.ioctl(self.fd, SET_KEYBIT, key)
        fcntl.ioctl(self.fd, DEV_SETUP, struct.pack("<HHHH80sI", 3, 0x1234, 0x5678, 1, b"CrackShell mining keyboard", 0))
        fcntl.ioctl(self.fd, DEV_CREATE)

    def send(self, key, value):
        for event in ((EV_KEY, key, value), (0, 0, 0)):
            os.write(self.fd, struct.pack("llHHi", 0, 0, *event))

    def close(self):
        fcntl.ioctl(self.fd, DEV_DESTROY)
        os.close(self.fd)


class Mouse:
    """zwlr_virtual_pointer_v1, spoken by hand: it is three messages."""
    MANAGER = b"zwlr_virtual_pointer_manager_v1"

    def __init__(self):
        self.sock = socket.socket(socket.AF_UNIX)
        self.sock.settimeout(3)
        self.sock.connect(os.path.join(os.environ["XDG_RUNTIME_DIR"], os.environ["WAYLAND_DISPLAY"]))
        self._say(1, 1, struct.pack("I", 2))  # display.get_registry -> 2
        self._say(1, 0, struct.pack("I", 3))  # display.sync -> 3
        name, data = None, b""
        while True:
            data += self.sock.recv(65536)
            done = False
            while len(data) >= 8:
                who, size = struct.unpack_from("II", data)
                if len(data) < size >> 16:
                    break
                body, data = data[8:size >> 16], data[size >> 16:]
                if who == 2 and body[8:8 + len(self.MANAGER)] == self.MANAGER:
                    name = struct.unpack_from("I", body)[0]
                done = done or who == 3
            if done:
                break
        if name is None:
            raise OSError("no virtual pointer")
        text = self.MANAGER + b"\0"
        self._say(2, 0, struct.pack("II", name, len(text)) + text + bytes(-len(text) % 4) + struct.pack("II", 1, 4))
        self._say(4, 0, struct.pack("II", 0, 5))  # create_virtual_pointer -> 5
        self.sock.setblocking(False)

    def _say(self, who, what, body=b""):
        self.sock.sendall(struct.pack("II", who, (8 + len(body)) << 16 | what) + body)

    def _event(self, what, *args):
        try:
            while self.sock.recv(65536):  # nothing it says matters by now
                pass
        except BlockingIOError:
            pass
        self._say(5, what, struct.pack("Iii", int(time.monotonic() * 1000) & 0xFFFFFFFF, *args))
        self._say(5, 4)  # frame

    def nudge(self):
        self._event(0, 256, 256)  # one pixel right and down, in 24.8

    def button(self, down):
        self._event(2, BTN_LEFT, down)

    def close(self):
        self.sock.close()


class Hands:
    def __init__(self):
        try:
            self.mouse = Mouse()
            self.keyboard = Keyboard()
        except OSError:
            raise Failed("input")
        time.sleep(0.8)  # until the compositor has taken them in

    def close(self):
        self.keyboard.close()
        self.mouse.close()

    def alt_click(self, x, y):
        self.keyboard.send(KEY_ALT, 1)
        try:
            # With Alt down the game ignores the other penguins, but it only
            # notices once the pointer moves.
            time.sleep(0.15)
            for off in (4, 2, 0):
                do(f"hl.dsp.cursor.move({{ x = {x - off - 1}, y = {y - off - 1} }})")
                self.mouse.nudge()
                time.sleep(0.025)
            time.sleep(0.09)
            self.mouse.button(1)
            time.sleep(0.07)
            self.mouse.button(0)
            time.sleep(0.08)  # or the browser opens its menu bar
        finally:
            self.keyboard.send(KEY_ALT, 0)

    def dance(self):
        self.keyboard.send(KEY_D, 1)
        time.sleep(0.07)
        self.keyboard.send(KEY_D, 0)


# --- the round ---------------------------------------------------------------

def spot(game, area, off):
    """A random place of the area, wherever the game's window is now."""
    return (game["at"][0] + off[0] + random.randrange(area[2]),
            game["at"][1] + off[1] + random.randrange(area[3]))


def ready(address, area, off, cycle):
    """Waits until the game can be clicked, so that nothing else ever is."""
    told = False
    while True:
        clients = ask("clients")
        game = next((c for c in clients if c["address"] == address), None)
        if not game:
            raise Failed("closed")
        x, y = spot(game, area, off)
        top = on_top(clients, ask("monitors"), x, y)
        if top and top["address"] == address and not locked():
            do(f'hl.dsp.focus({{ window = "address:{address}" }})')
            time.sleep(0.1)
            return x, y
        if not told:
            say(state="hidden", cycle=cycle, seconds=0)
            told = True
        time.sleep(2)


def main(area, walk, mine, jitter):
    game = on_top(ask("clients"), ask("monitors"), area[0] + area[2] // 2, area[1] + area[3] // 2)
    if not game:
        raise Failed("nothing")
    off = area[0] - game["at"][0], area[1] - game["at"][1]
    hands = Hands()
    try:
        cycle = 0
        while True:
            cycle += 1
            x, y = ready(game["address"], area, off, cycle)
            hands.alt_click(x, y)
            say(state="walking", cycle=cycle, seconds=walk)
            time.sleep(walk)
            ready(game["address"], area, off, cycle)
            hands.dance()
            seconds = max(1, round(mine + random.uniform(-jitter, jitter)))
            say(state="mining", cycle=cycle, seconds=seconds)
            time.sleep(seconds)
    finally:
        hands.close()


if __name__ == "__main__":
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))
    try:
        numbers = [int(a) for a in sys.argv[1:8]]
        main(numbers[:4], *numbers[4:])
    except Failed as e:
        say(error=str(e))
    except BrokenPipeError:
        os._exit(0)
