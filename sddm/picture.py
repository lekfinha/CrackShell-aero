# La foto y el marco elegidos en Preferencias, en una sola imagen.
#   python3 -I picture.py <config.json> <carpeta de marcos> <salida.png>
import json, os, sys
from PIL import Image, ImageOps

config, frames, out = sys.argv[1:]
general = json.load(open(config, encoding="utf8")).get("general", {})
photo = os.path.expanduser(general.get("profilePicture") or "")
if not os.path.isfile(photo):
    sys.exit("sin foto")
data = json.load(open(f"{frames}/frames.json", encoding="utf8"))
name = general.get("profileFrame") or "none"
if name != "none" and not os.path.isfile(f"{frames}/{name}.png"):
    name = "crackshell"
size, hole = data["canvas"], data["frames"].get(name)
box = hole or dict(x=20, y=20, w=size - 40, h=size - 40)
x, y, w, h = (round(box[k]) for k in "xywh")
image = Image.new("RGBA", (size, size))
image.paste(ImageOps.fit(ImageOps.exif_transpose(Image.open(photo)).convert("RGBA"), (w, h), Image.LANCZOS), (x, y))
if hole:
    image.alpha_composite(Image.open(f"{frames}/{name}.png").convert("RGBA").resize((size, size)))
image.save(out)
