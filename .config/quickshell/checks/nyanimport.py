#!/usr/bin/env python3
"""Run: python3 checks/nyanimport.py

Imports a made-up sheet of known measurements from a zip, and checks that
what isn't a sheet is refused and that --remove can't leave its directory.
"""
import io, json, os, subprocess, sys, tempfile, zipfile
from PIL import Image

SCRIPT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../assets/icons/nyan/import.py")

sheet = Image.new("RGBA", (768, 192))
for cell in range(12):
    for x in range(2, 30):  # trail: 8px period, rows 20..38
        for y in range(20, 39):
            sheet.putpixel((cell * 64 + x, 64 + y), ((x - 2) % 8 * 30, y * 6, 0, 255))
    for x in range(30, 44):  # cat: 14x22, starting two rows above the trail
        for y in range(18, 40):
            sheet.putpixel((cell * 64 + x, 64 + y), (255, 153, 255, 255))

with tempfile.TemporaryDirectory() as home:
    def run(*args):
        return subprocess.run([sys.executable, "-I", SCRIPT, *args], capture_output=True, text=True,
                              env={**os.environ, "HOME": home})

    root = os.path.join(home, ".local/share/crackshell/nyan")
    packs = lambda: json.load(open(os.path.join(root, "packs.json")))
    png = io.BytesIO()
    # twice the size: whole multiples are shrunk back
    sheet.resize((1536, 384), Image.NEAREST).save(png, "PNG")
    pack = os.path.join(home, "pack.zip")
    with zipfile.ZipFile(pack, "w") as z:
        z.writestr("../../escape.png", b"not a png")
        z.writestr("Test - Sprite Sheet.png", png.getvalue())

    r = run(pack, "Ñandú / Test", "nota")
    assert r.stdout.strip() == "nandu-test", r
    assert packs() == [{"key": "nandu-test", "name": "Ñandú / Test", "note": "nota", "catWidth": 14,
                        "catHeight": 22, "catTop": -2, "tileWidth": 8, "tileHeight": 19}], packs()
    assert len(os.listdir(os.path.join(root, "nandu-test"))) == 7
    assert run(pack, "Ñandú / Test").stdout.strip() == "nandu-test-2"

    assert run(SCRIPT, "x").stderr.strip() == "sheet"
    assert run("/nope", "x").stderr.strip() == "missing"
    assert run("http://127.0.0.1:1/x.zip", "x").stderr.strip() == "download"

    run("--remove", "../..")
    assert os.path.exists(pack) and len(packs()) == 2
    run("--remove", "nandu-test")
    assert [p["key"] for p in packs()] == ["nandu-test-2"]
    assert not os.path.exists(os.path.join(root, "nandu-test"))
print("ok")
