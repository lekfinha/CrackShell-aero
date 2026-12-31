#!/usr/bin/env python3
"""Run: python3 checks/equalizer.py

Starts a PipeWire of its own — separate runtime directory, no hardware — with
a silent sink, plays tones through the equaliser and measures what comes out.
Nothing here touches the sound of the session it's run from.
"""
import array, math, os, shutil, signal, subprocess, sys, tempfile, time, wave

HERE = os.path.dirname(os.path.abspath(__file__))
JS = os.path.join(HERE, "../services/equalizer.js")
RATE = 48000


def js(expression):
    return subprocess.run(["node", "-e", f"const eq=require({JS!r});process.stdout.write({expression})"],
                          capture_output=True, text=True, check=True).stdout


# a config edited by hand can't break out of the file
assert "Gain\" 0.00" in js("eq.props('1 } evil', [])") and "evil" not in js("eq.config('1 } evil', ['x'])")
assert '"band0:Gain" 15.00' in js("eq.props(0, [99])")

tmp = tempfile.mkdtemp()
env = {**os.environ, "XDG_RUNTIME_DIR": tmp, "PIPEWIRE_RUNTIME_DIR": tmp, "XDG_STATE_HOME": tmp,
       "XDG_CONFIG_HOME": tmp, "DBUS_SESSION_BUS_ADDRESS": "unix:path=/nonexistent"}
env.pop("PIPEWIRE_REMOTE", None)
running = []


def start(*args):
    p = subprocess.Popen(args, env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    running.append(p)
    return p


def pw(*args):
    return subprocess.run(["pw-cli", *args], env=env, capture_output=True, text=True, timeout=10)


def tone(freq):
    path = os.path.join(tmp, f"{freq}.wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes(array.array("h", (round(3000 * math.sin(2 * math.pi * freq * (i // 2) / RATE))
                                        for i in range(RATE * 2 * 2))).tobytes())
    return path


def level(freq, sink):
    """dB of `freq` at the sink's monitor, against the tone that was played."""
    out = os.path.join(tmp, "out.wav")
    player = start("pw-play", tone(freq))
    time.sleep(0.5)
    # Linked by hand: asked for the sink's monitor, WirePlumber hands over the
    # equaliser's instead, which is the sound from before it.
    recorder = start("pw-record", "--target", "0", "-P", "{ node.name = probe }",
                     "--rate", str(RATE), "--channels", "2", "--format", "s16", out)
    time.sleep(0.4)
    ports = subprocess.run(["pw-link", "-oi"], env=env, capture_output=True, text=True).stdout.split()
    monitor = [p for p in ports if p.startswith(sink + ":monitor_")]
    for a, b in zip(monitor, ("probe:input_FL", "probe:input_FR")):
        subprocess.run(["pw-link", a, b], env=env, check=True)
    time.sleep(0.9)
    recorder.send_signal(signal.SIGINT); recorder.wait(5)
    player.terminate(); player.wait(5)
    with wave.open(out) as w:
        left = array.array("h", w.readframes(w.getnframes()))[::2]
    left = left[-RATE // 2:]
    assert len(left) == RATE // 2, "nothing was recorded"
    c = sum(v * math.cos(2 * math.pi * freq * i / RATE) for i, v in enumerate(left))
    s = sum(v * math.sin(2 * math.pi * freq * i / RATE) for i, v in enumerate(left))
    return 20 * math.log10(max(1e-9, 2 * math.hypot(c, s) / len(left)) / 3000)


def expect(freq, sink, want):
    got = level(freq, sink)
    print(f"{sink:6} {freq:6} Hz  {got:+6.2f} dB  (want {want:+})")
    assert abs(got - want) < 0.7, "off"


try:
    start("pipewire"); time.sleep(0.6)
    start("wireplumber", "-p", "policy"); time.sleep(1)

    def sink(name, position, priority):
        r = pw("create-node", "adapter", "{ factory.name=support.null-audio-sink node.name=%s media.class=Audio/Sink "
               "object.linger=true audio.position=[%s] monitor.channel-volumes=true priority.session=%d }" % (name, position, priority))
        assert r.returncode == 0, r.stderr

    sink("first", "FL FR", 1000)
    time.sleep(0.5)
    expect(1000, "first", 0)

    conf = os.path.join(tmp, "eq.conf")
    with open(conf, "w") as f:
        f.write(js("eq.config(-3, [0,0,0,0,0,9,0,0,0,-12])"))
    eq = start("pipewire", "-c", conf); time.sleep(1)
    expect(1000, "first", 6)
    expect(16000, "first", -15)
    expect(100, "first", -3)

    # the knobs, over flat bands
    r = pw("set-param", "crackshell_eq", "Props", js("eq.props(0, [], [8, -8])"))
    assert r.returncode == 0, r.stderr
    expect(30, "first", 8)
    expect(1000, "first", 0)
    expect(20000, "first", -8)

    # moved while it runs
    r = pw("set-param", "crackshell_eq", "Props", js("eq.props(0, [0,0,0,0,0,-6,0,0,0,0])"))
    assert r.returncode == 0, r.stderr
    expect(1000, "first", -6)

    # a better output turns up, with a DAC's channel names: it follows
    sink("dac", "AUX0 AUX1", 2000); time.sleep(0.8)
    expect(1000, "dac", -6)

    eq.terminate(); eq.wait(5); time.sleep(0.5)
    expect(1000, "dac", 0)
    print("ok")
finally:
    for p in reversed(running):
        if p.poll() is None:
            p.terminate()
            try:
                p.wait(3)
            except subprocess.TimeoutExpired:
                p.kill()
    shutil.rmtree(tmp, ignore_errors=True)
