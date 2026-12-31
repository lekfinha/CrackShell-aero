#!/usr/bin/env -S uv run --script
# /// script
# dependencies = ["numpy", "pillow"]
# ///
"""gloss.py <logo.png> <out.png>: Aero gloss for a logo that never had an old
version. Darker towards the bottom, bevelled edge, white sheen on the upper
half, soft shadow; the shape and the colours stay the logo's own."""
import sys
import numpy as np
from PIL import Image, ImageFilter

N, INNER = 256, 236
src = Image.open(sys.argv[1]).convert("RGBA")
src = src.crop(src.getchannel("A").getbbox())
k = INNER / max(src.size)
src = src.resize([max(1, round(s * k)) for s in src.size], Image.LANCZOS)
logo = Image.new("RGBA", (N, N))
logo.paste(src, ((N - src.width) // 2, (N - src.height) // 2 - 3))

blur = lambda a, r: np.asarray(Image.fromarray((np.clip(a, 0, 1) * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(r))) / 255
rgb = np.asarray(logo)[..., :3] / 255
a = np.asarray(logo)[..., 3] / 255
y, x = np.mgrid[0:N, 0:N] / (N - 1)

# Darker below, with some light coming back at the very bottom
rgb = rgb * (1.08 - 0.42 * y + 0.35 * np.clip(y - 0.7, 0, 1))[..., None]
# Bevel: the slope of the blurred outline, lit from above
slope = np.gradient(blur(a, 4), axis=0) * 9
rgb = rgb + (np.clip(slope, 0, 0.45) + np.clip(slope, -0.35, 0))[..., None]
# Sheen: an ellipse from above, kept a little inside the edge
inside = np.clip((blur(a, 4) - 0.8) * 6, 0, 1)
oval = np.clip((1 - ((x - 0.5) / 0.62) ** 2 - ((y - 0.12) / 0.36) ** 2) * 14, 0, 1)
sheen = (inside * oval * (0.62 - 0.85 * y))[..., None].clip(0, 1)
rgb = np.clip(rgb, 0, 1) * (1 - sheen) + sheen

shadow = np.roll(blur(a, 4), 5, axis=0) * 0.45
out = a + shadow * (1 - a)
rgb = rgb.clip(0, 1) * (a / np.maximum(out, 1e-6))[..., None]
Image.fromarray((np.dstack([rgb, out]) * 255).round().astype("uint8")).save(sys.argv[2], optimize=True)
