#!/usr/bin/env python3
"""Import Account User Picture frames and measure each one's photo window.

    import.py <folder-of-190px-frames>

The frames are 190x190 PNGs with the frame painted around a hole in the
middle. The hole is NOT in the same place in all of them — it ranges from
120x120 inset by 35 to 146x137 inset by 22 — which is the whole reason this
script exists: one hardcoded rect fits one frame and spills the photo out of
every other. Each frame's window is measured and written to frames.json, and
the widget reads it from there.

"Hole" means low alpha, not zero: several frames lay a glass veil over the
photo (alpha 18 to 57), which is the Aero look and has to count as part of
the window.
"""
import json
import re
import sys
from pathlib import Path

from PIL import Image

CANVAS = 190
# Above this the pixel is frame, not veiled photo. The veils top out around
# 57, the frame bodies are at 255.
OPAQUE = 200


def window(alpha):
    """The photo hole, as (x, y, w, h), or None if the frame has no hole."""
    w, h = alpha.size
    mid_x, mid_y = w // 2, h // 2
    if alpha.getpixel((mid_x, mid_y)) >= OPAQUE:
        return None  # a solid backplate, not a picture frame

    def span(values, mid):
        lo = hi = mid
        while lo > 0 and values[lo - 1] < OPAQUE:
            lo -= 1
        while hi < len(values) - 1 and values[hi + 1] < OPAQUE:
            hi += 1
        return lo, hi

    x0, x1 = span([alpha.getpixel((x, mid_y)) for x in range(w)], mid_x)
    y0, y1 = span([alpha.getpixel((mid_x, y)) for y in range(h)], mid_y)
    if x0 == 0 and y0 == 0 and x1 == w - 1 and y1 == h - 1:
        return None  # fully open: a background, not a frame
    return x0, y0, x1 - x0 + 1, y1 - y0 + 1


def slug(name):
    return re.sub(r"[^a-z0-9]+", "-", name.lower()).strip("-")


src = Path(sys.argv[1])
dst = Path(__file__).parent

# Ours (crackshell.svg) is always there, whatever gets imported.
frames = {"crackshell": {"x": 32, "y": 32, "w": 126, "h": 126}}
for f in sorted(src.glob("*.png")):
    img = Image.open(f).convert("RGBA")
    if img.size != (CANVAS, CANVAS):
        print(f"skip {f.name}: {img.size}, not {CANVAS}x{CANVAS}", file=sys.stderr)
        continue

    rect = window(img.split()[3])
    if rect is None:
        print(f"skip {f.name}: no photo window", file=sys.stderr)
        continue

    name = slug(f.stem)
    img.save(dst / f"{name}.png")
    x, y, w, h = rect
    frames[name] = {"x": x, "y": y, "w": w, "h": h}

(dst / "frames.json").write_text(
    json.dumps({"canvas": CANVAS, "frames": frames}, indent=2, sort_keys=True) + "\n"
)
print(f"{len(frames)} frames")
