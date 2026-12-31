#!/usr/bin/env python3
"""The two things about a drawing tablet that Hyprland won't tell the shell.

tablet.py info            -> one JSON line: name, size in mm, its buttons; or null
tablet.py listen '<json>' -> presses keys for the tablet's own buttons, where the
                             JSON is {"<evdev code>": ["CTRL", "z"], ...}

Needs to read /dev/input, i.e. the user in the `input` group.
"""
import fcntl, glob, json, os, re, select, signal, socket, struct, sys, time

EVENT = struct.Struct("llHHi")
EV_KEY, BTN_0, BTN_TOOL_PEN = 1, 0x100, 0x140


def bits(words):
    """'e080ff 0 1' (most significant word first) -> set of bit numbers."""
    out = set()
    for i, word in enumerate(reversed(words.split())):
        n = int(word, 16)
        out |= {i * 64 + b for b in range(64) if n >> b & 1}
    return out


def nodes(text):
    """The blocks of /proc/bus/input/devices that are part of a tablet."""
    found = []
    for block in text.split("\n\n"):
        ids = re.search(r"Vendor=(\w+) Product=(\w+)", block)
        event = re.search(r"\bevent(\d+)", block)
        keys = re.search(r"^B: KEY=(.*)$", block, re.M)
        if not (ids and event and keys):
            continue
        keys = bits(keys[1])
        kind = "pen" if BTN_TOOL_PEN in keys else "pad" if BTN_0 in keys else None
        if kind:
            found.append({"kind": kind, "id": ids[1] + ":" + ids[2], "keys": keys,
                          "node": "/dev/input/event" + event[1],
                          "name": re.search(r'Name="(.*)"', block)[1]})
    return found


def tablet():
    """(pen, pad) of the first tablet plugged in; pad may be None."""
    with open("/proc/bus/input/devices") as f:
        found = nodes(f.read())
    pen = next((n for n in found if n["kind"] == "pen"), None)
    pad = pen and next((n for n in found if n["kind"] == "pad" and n["id"] == pen["id"]), None)
    return pen, pad


def size(node):
    """Millimetres, the way libinput works them out: range over resolution."""
    out = []
    fd = os.open(node, os.O_RDONLY | os.O_NONBLOCK)
    try:
        for axis in (0, 1):
            raw = fcntl.ioctl(fd, 0x80184540 + axis, bytes(24))  # EVIOCGABS
            _, low, high, _, _, res = struct.unpack("6i", raw)
            out.append((high - low) / res if res else 0)
    finally:
        os.close(fd)
    return out


def describe(device):
    """Name and button codes from libwacom, which knows them by heart."""
    for path in glob.glob("/usr/share/libwacom/*.tablet"):
        with open(path, errors="replace") as f:
            text = f.read()
        if "|" + device.lower().replace(":", "|") in text.lower():
            name = re.search(r"^Name=(.*)$", text, re.M)
            codes = re.search(r"^EvdevCodes=(.*)$", text, re.M)
            codes = [BTN_0 + int(c[4:]) for c in re.split("[; ]+", codes[1]) if re.fullmatch(r"BTN_\d", c)] if codes else []
            return name and name[1], codes
    return None, []


def info():
    pen, pad = tablet()
    if not pen:
        return None
    width, height = size(pen["node"])
    name, codes = describe(pen["id"])
    return {"name": name or pen["name"], "width": round(width, 2), "height": round(height, 2),
            "buttons": codes or sorted(k for k in (pad["keys"] if pad else ()) if BTN_0 <= k < BTN_TOOL_PEN)}


def command(action, down):
    mods, key = action
    assert re.fullmatch(r"[A-Z ]*", mods) and re.fullmatch(r"\w+", key), action
    return 'dispatch hl.dsp.send_key_state({ mods = "%s", key = "%s", state = "%s", window = "activewindow" })' % (
        mods, key, "down" if down else "up")


def commands(data, actions):
    """What a chunk read from the pad asks Hyprland for."""
    for _, _, kind, code, value in EVENT.iter_unpack(data[:len(data) // EVENT.size * EVENT.size]):
        if kind == EV_KEY and value in (0, 1) and str(code) in actions:
            yield command(actions[str(code)], value == 1)


def send(line):
    path = "%s/hypr/%s/.socket.sock" % (os.environ["XDG_RUNTIME_DIR"], os.environ["HYPRLAND_INSTANCE_SIGNATURE"])
    with socket.socket(socket.AF_UNIX) as s:
        s.settimeout(1)
        s.connect(path)
        s.sendall(line.encode())
        return s.recv(256)


def listen(actions):
    while True:
        pad = None
        try:
            pad = tablet()[1]
            if pad:
                fd = os.open(pad["node"], os.O_RDONLY | os.O_NONBLOCK)
                try:
                    while select.select([fd], [], []):
                        for line in commands(os.read(fd, EVENT.size * 64), actions):
                            send(line)
                finally:
                    os.close(fd)
        except OSError as error:  # unplugged, most likely
            print(error, file=sys.stderr)
        # ponytail: looks again every 3 s, udev events if that ever shows
        time.sleep(3)


if __name__ == "__main__":
    signal.signal(signal.SIGINT, signal.SIG_DFL)
    if sys.argv[1] == "info":
        print(json.dumps(info()))
    else:
        listen(json.loads(sys.argv[2]))
