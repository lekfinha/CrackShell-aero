#!/usr/bin/env python3
"""Import a Nyan Cat pack from nyancatcollection.com into a seek bar skin.

    python3 import.py <sheet.png | pack.zip | https://…zip> <name> [description]
    python3 import.py --all <folder>      every "<Name> - All files.zip" in it
    python3 import.py --remove <key>

This is what the player's settings popup runs. The result goes to
~/.local/share/crackshell/nyan/<key>/, with everything the bar needs to know
about it in packs.json beside it; services/NyanPacks.qml reads that.

Every pack on that site is the same product with different sprites: each ships
a "<Pack> - Sprite Sheet - 768x192.png", a 12x3 grid of 64x64 cells, and its
middle row is the mirrored cat — the one a seek bar wants, head at the right,
trail going left. Six of those twelve cells are the animation. A sheet that's
a whole multiple of that size is shrunk back to it.

Two things this measures instead of assuming, both of which matter:

  * the rainbow's horizontal period, found by column equality rather than
    taken as a constant, because it differs between packs;
  * the cat, recovered by tiling that period back over each frame at the
    frame's own phase and subtracting it. Keying out colours instead
    would destroy Black & White, where the cat and its trail share greys.

Colours are matched within a tolerance of 3 because some sheets re-encode
a step off (Apple's green is 51,254,0 where the tile's is 51,255,0), and
components under 6px are dropped to clear anti-aliasing specks.

The rainbow is written at 4x: Image.sourceSize in QML only ever SHRINKS an
image, so a 16x19 tile asked for at 24px came back at 19 and wrapped.

Archives are never unpacked to disk: only the one sheet is read out, into
memory, so nothing an archive calls its files can land anywhere.
"""

import glob, io, json, os, re, shutil, subprocess, sys, tempfile, unicodedata
import urllib.parse, urllib.request, zipfile

from PIL import Image

ROOT = os.path.expanduser("~/.local/share/crackshell/nyan")
MAX_DOWNLOAD = 600 * 1024 * 1024  # the "All files" packs carry 4K videos
MAX_SHEET = 20 * 1024 * 1024


def fail(message):
    sys.exit(message)


def near(a, b):
    return all(abs(p - q) <= 3 for p, q in zip(a, b))


def col(px, x, y0, y1):
    return tuple(px[x, y] for y in range(y0, y1))


def cut(sheet, d):
    """Slice the sheet into d/{cat-1..6,rainbow}.png and return its numbers."""
    cells = [sheet.crop((i * 64, 64, i * 64 + 64, 128)) for i in range(12)]
    if any(c.getbbox() is None for c in cells):
        fail("sheet")
    # content bbox across all frames
    L = min(c.getbbox()[0] for c in cells)
    T = min(c.getbbox()[1] for c in cells)
    B = max(c.getbbox()[3] for c in cells)
    # rainbow vertical extent: from the far-left strip of frame 0
    p0 = cells[0].load()
    ys = [y for y in range(64) if any(p0[x, y][3] for x in range(L, L + 16))]
    ry0, ry1 = min(ys), max(ys) + 1
    # horizontal period, measured on the strip left of the tail (x < 20)
    P = next((p for p in range(2, 19)
              if all(col(p0, x, ry0, ry1) == col(p0, x + p, ry0, ry1)
                     for x in range(L, 21 - p))), None)
    if P is None:
        fail("no rainbow")
    tile = cells[0].crop((L, ry0, L + P, ry1))
    tp = tile.load()
    # per-frame rainbow phase, then knock the rainbow out to leave the cat
    cats = []
    for c in cells:
        cp = c.load()
        # the tail reaches into the rainbow, so score phases instead of
        # demanding an exact match and take the best one.
        def score(s):
            return sum(all(near(cp[x, y], tp[(x - L + s) % P, y - ry0])
                           for y in range(ry0, ry1))
                       for x in range(L, 21))
        s = max(range(P), key=score)
        out = c.copy(); op = out.load()
        for y in range(ry0, ry1):
            for x in range(L, 64):
                if near(op[x, y], tp[(x - L + s) % P, y - ry0]):
                    op[x, y] = (0, 0, 0, 0)
        # a stray anti-aliased rainbow pixel survives the exact-match
        # knockout here and there; nothing real in these sprites is a
        # speck, so drop components smaller than the cat's smallest part.
        seen = set()
        for sy in range(64):
            for sx in range(64):
                if op[sx, sy][3] == 0 or (sx, sy) in seen:
                    continue
                comp, stack = [], [(sx, sy)]
                seen.add((sx, sy))
                while stack:
                    x, y = stack.pop(); comp.append((x, y))
                    for nx, ny in ((x+1,y),(x-1,y),(x,y+1),(x,y-1)):
                        if 0 <= nx < 64 and 0 <= ny < 64 and (nx,ny) not in seen and op[nx,ny][3]:
                            seen.add((nx,ny)); stack.append((nx,ny))
                if len(comp) < 6:
                    for x, y in comp:
                        op[x, y] = (0, 0, 0, 0)
        cats.append(out)
    bb = [c.getbbox() for c in cats[:6]]
    cl = min(b[0] for b in bb); cr = max(b[2] for b in bb)
    ct = min(b[1] for b in bb); cb = max(b[3] for b in bb)
    os.makedirs(d, exist_ok=True)
    tile.resize((tile.width * 4, tile.height * 4), Image.NEAREST).save(os.path.join(d, "rainbow.png"))
    for i, c in enumerate(cats[:6]):
        c.crop((cl, ct, cr, cb)).save(os.path.join(d, f"cat-{i+1}.png"))
    return {"catWidth": cr - cl, "catHeight": cb - ct, "catTop": ct - ry0,
            "tileWidth": P, "tileHeight": ry1 - ry0}


def as_sheet(data):
    """The image, back at 768x192, or None when it isn't a sheet."""
    try:
        im = Image.open(io.BytesIO(data))
        w, h = im.size
        if w % 768 or w != h * 4 or w > 768 * 10:
            return None
        im = im.convert("RGBA")
    except Exception:
        return None
    return im if w == 768 else im.resize((768, 192), Image.NEAREST)


def sheet_in(path):
    with open(path, "rb") as f:
        magic = f.read(8)
    if magic.startswith(b"\x89PNG"):
        with open(path, "rb") as f:
            return as_sheet(f.read(MAX_SHEET))
    if zipfile.is_zipfile(path):
        z = zipfile.ZipFile(path)
        names = [i.filename for i in z.infolist() if i.file_size <= MAX_SHEET]
        read = z.read
    else:
        # rar, 7z, tar: whatever libarchive opens. Its operands are globs, so
        # the name's own special characters have to be escaped.
        names = subprocess.run(["bsdtar", "-tf", path], capture_output=True, text=True).stdout.splitlines()
        read = lambda n: subprocess.run(["bsdtar", "-xOf", path, "--", re.sub(r"([\\*?\[\]])", r"\\\1", n)],
                                        capture_output=True).stdout[:MAX_SHEET]
    pngs = [n for n in names if n.lower().endswith(".png")]
    # the one called a sprite sheet first, the original size before its blow-ups
    pngs.sort(key=lambda n: ("sprite" not in n.lower(), "768x192" not in n, n))
    for n in pngs:
        im = as_sheet(read(n))
        if im:
            return im
    return None


def fetch(source, tmp):
    if source.startswith("file://"):
        source = urllib.parse.unquote(source[7:])
    if not re.match(r"https?://", source, re.I):
        path = os.path.expanduser(source)
        return path if os.path.isfile(path) else fail("missing")
    path = os.path.join(tmp, "pack")
    try:
        request = urllib.request.Request(source, headers={"User-Agent": "Mozilla/5.0"})
        with urllib.request.urlopen(request, timeout=30) as r, open(path, "wb") as f:
            size = 0
            while chunk := r.read(1 << 20):
                size += len(chunk)
                if size > MAX_DOWNLOAD:
                    fail("big")
                f.write(chunk)
    except (OSError, ValueError):
        fail("download")
    return path


def load():
    try:
        with open(os.path.join(ROOT, "packs.json")) as f:
            return json.load(f)
    except (OSError, ValueError):
        return []


def store(packs):
    os.makedirs(ROOT, exist_ok=True)
    tmp = os.path.join(ROOT, ".packs.json")
    with open(tmp, "w") as f:
        json.dump(packs, f, ensure_ascii=False, indent=2)
    os.replace(tmp, os.path.join(ROOT, "packs.json"))


BUNDLED = {"nyan cat", "apple nyan cat", "aurora nyan cat", "black & white nyan cat", "disco nyan cat", "lovely nyan cat"}


def import_all(folder):
    """The packs in a folder under the site's own names, skipping what's in already."""
    have = BUNDLED | {p["name"].lower() for p in load()}
    for path in sorted(glob.glob(os.path.join(glob.escape(folder), "* - All files*.*"))):
        name = re.split(r" - All files", os.path.basename(path))[0].strip()
        if name.lower() in have or "nyan" not in name.lower() or path.endswith((".part", ".crdownload")):
            continue
        try:
            main([path, name])
            have.add(name.lower())
        except (SystemExit, Exception) as error:  # one bad pack doesn't stop the rest
            print(f"{name}: {error}", file=sys.stderr)


def main(argv):
    if len(argv) == 2 and argv[0] == "--all":
        return import_all(argv[1])
    packs = load()
    if len(argv) == 2 and argv[0] == "--remove":
        # only a key packs.json knows about ever becomes a path
        if any(p["key"] == argv[1] for p in packs):
            shutil.rmtree(os.path.join(ROOT, argv[1]), ignore_errors=True)
            store([p for p in packs if p["key"] != argv[1]])
        return
    if len(argv) not in (2, 3) or not argv[1].strip():
        fail(__doc__)

    name = argv[1].strip()
    plain = unicodedata.normalize("NFKD", name).encode("ascii", "ignore").decode().lower()
    base = re.sub(r"[^a-z0-9]+", "-", plain).strip("-") or "pack"
    key, n = base, 2
    while any(p["key"] == key for p in packs):
        key, n = f"{base}-{n}", n + 1

    with tempfile.TemporaryDirectory() as tmp:
        sheet = sheet_in(fetch(argv[0].strip(), tmp))
    if sheet is None:
        fail("sheet")
    numbers = cut(sheet, os.path.join(ROOT, key))
    store(packs + [{"key": key, "name": name, "note": (argv[2] if len(argv) == 3 else "").strip(), **numbers}])
    print(key)


if __name__ == "__main__":
    main(sys.argv[1:])
