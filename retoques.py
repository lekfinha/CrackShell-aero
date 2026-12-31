"""Los retoques del arte que no se usa tal como viene, para assets.py.

Cada función recibe los originales ya comprobados y devuelve la imagen lista.
assets.json dice cuál le toca a cada archivo, y con qué originales.
"""
import io, subprocess
from PIL import Image, ImageDraw

CLEAR = (0, 0, 0, 0)


def read(data):
    return Image.open(io.BytesIO(data)).convert("RGBA")


def over(base, piece, at):
    """piece encima de base, aunque se salga por un borde."""
    layer = Image.new("RGBA", base.size)
    layer.paste(piece, at)
    return Image.alpha_composite(base, layer)


def center(im, w, h):
    out = Image.new("RGBA", (w, h))
    out.paste(im, ((w - im.width) // 2, (h - im.height) // 2))
    return out


def fit(im, w, h):
    k = min(w / im.width, h / im.height)
    return im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)


def png(im):
    """Lo mismo, en PNG: los medidores vienen en DDS."""
    return im


def crop(im, *box):
    return im.crop(box)


def canvas(im, w, h):
    """Las manecillas vienen en tiras; en el lienzo de la esfera giran por su centro."""
    return center(im, w, h)


def resize(im, w, h):
    return im.resize((w, h), Image.LANCZOS)


def largest(im, size):
    return im if im.size == (size, size) else im.resize((size, size), Image.LANCZOS)


def card(preview, page):
    """La muestra del gadget trae una fecha escrita: se tapa con su misma hoja."""
    return over(preview, page.crop((0, 12, 123, 127)), (3, 22))


def rounded(im, radius):
    big = Image.new("L", (im.width * 4, im.height * 4))
    ImageDraw.Draw(big).rounded_rectangle((0, 0, big.width - 1, big.height - 1), radius * 4, fill=255)
    im.putalpha(big.resize(im.size, Image.BOX))
    return im


def moon(im):
    return center(fit(im.crop(im.getbbox()), 42, 34), 42, 34)


def partly(cloud, light, is_moon):
    """El sol o la luna atrás, la nube adelante."""
    out = Image.new("RGBA", (42, 34))
    light = fit(moon(light), 22, 22) if is_moon else fit(light, 26, 26)
    cloud = fit(cloud, 34, 28)
    out = over(out, light, (1 if is_moon else 0, -1))
    return over(out, cloud, (42 - cloud.width, 34 - cloud.height))


def blank_plate(im, edge):
    """El conversor trae su nombre escrito: el interior se rellena desde sus esquinas."""
    (w, h), b = im.size, edge
    corners = [im.getpixel(p) for p in ((b, b), (w - b - 1, b), (b, h - b - 1), (w - b - 1, h - b - 1))]
    px = im.load()
    for y in range(b, h - b):
        for x in range(b, w - b):
            u, v = (x - b) / (w - 2 * b - 1), (y - b) / (h - 2 * b - 1)
            weights = ((1 - u) * (1 - v), u * (1 - v), (1 - u) * v, u * v)
            px[x, y] = tuple(round(sum(c[i] * k for c, k in zip(corners, weights))) for i in range(4))
    return im


def clipboard(im, piece):
    """La tabla y su pinza por separado, para estirar una sin deformar la otra."""
    wood = lambda p: p[0] - p[2] > 38
    clip = im.crop((40, 0, 260, 90))
    if piece == "clip":
        clip.putdata([CLEAR if wood(p) else p for p in (clip.getpixel((x, y)) for y in range(90) for x in range(220))])
        return clip
    top = min(y for y in range(100) if im.getpixel((40, y))[3] > 200)
    px = im.load()
    for y in range(top, 92):
        for x in range(40, 260):
            if not wood(px[x, y]) or 45 < x < 250:
                px[x, y] = px[x, 184 - y]
    return im.crop((0, top, 300, 400))


def svg(data, size):
    return read(subprocess.run(["rsvg-convert", "-w", str(size), "-h", str(size)], input=data, capture_output=True, check=True).stdout)


def make(recipe, originals, args):
    """El archivo listo, en bytes."""
    images = originals if recipe == "svg" else [read(o) for o in originals]
    out = io.BytesIO()
    globals()[recipe](*images, *args).save(out, "PNG")
    return out.getvalue()
