#!/usr/bin/env python3
"""Turn an unpacked Windows Media Player skin into what the media tab uses.

    python3 -I wmp-import.py <skin> <unpacked .wmz directory>

Writes assets/icons/<skin>/ and modules/infoPanel/tabs/media/skin/<skin>.js.
Bitmaps become PNGs with the skin's key colours cut out. Two things need more:

  * a button group is one picture of all its buttons and a second, the map,
    where each has a flat colour. Each state is cut into one PNG per button,
    and the map itself goes to the .js, as rows of digits, for hit testing;
  * a custom slider is every position it can be in, side by side, with a map
    whose grey says what value each pixel stands for. That goes to the .js as
    two hex digits a pixel.

The skins come from https://archive.org/details/windowsmediaplayerskinscollection.
Need for Speed's zip has the signature of its first file, nfs.wms, stamped
over; bsdtar gives up on it and python's zipfile extracts everything else,
which is all this needs. File names are expected in lower case.
"""

import json, os, sys
from PIL import Image, ImageSequence

MAGENTA, RED, WHITE = (255, 0, 255), (255, 0, 0), (255, 255, 255)
HERE = os.path.dirname(os.path.abspath(__file__))

SKINS = {
    "cerulean": {
        "images": {
            "face": "face.bmp", "forehead": "forehead.bmp", "screen-small": "screen_small.bmp",
            "screen-left": "screen_left.bmp", "screen-middle": "screen_middle.bmp", "screen-right": "screen_right.bmp",
            "seek": "seek.bmp", "seek-fill": "seek_fill.bmp", "seek-thumb": "seek_thumb.bmp",
        },
        "buttons": {
            "close": "close_{01df,02rv,03dwn}.bmp", "next": "vis_{01df,02rv,03dwn}.bmp", "full": "toggle_{01df,02rv,03dwn}.bmp",
        },
        "groups": {
            "panes": ("eq_pl_{01df,02rv,03dwn}.bmp", "eq_pl_map.bmp", ["FF0000", "00FF00"], None),
            "transport": ("transport_{01df,02rv,03dwn}.bmp", "transport_map.bmp", ["FF0000", "00FF00", "0000FF", "FFFF00", "FF00FF"], "transport_04dis.bmp"),
            "window": ("min_close_{01df,02rv,03dwn}.bmp", "min_close_map.bmp", ["FF0000", "00FF00"], None),
        },
        "strips": {"iris": "vis_area_animated.gif"},
        "dials": {},
        # red is only a key in the two pieces of the head
        "red": ["face", "forehead"],
    },
    "half-life-2": {
        "images": {
            "body": "main_back.png", "glass": "m_transparency.png", "meta": "m_meta.png", "equalizer": "eq_back.png",
            "slider-vertical": "eq_slider.png", "slider-vertical-thumb": "eq_thumb.png", "slider-horizontal": "eq_slider_2.png",
            "slider-low": "eq_slider_3.png", "slider-horizontal-thumb": "eq_thumb_2.png", "slider-low-thumb": "eq_thumb_2.png",
            **{f"frame-{n.replace('_', '-')}": f"f_{n}.png" for n in
               ("top_left", "top_s", "top_right", "left_s", "right_s", "bot_left", "bot_s", "bot_right")},
        },
        "buttons": {
            "shutter": "m_shutter_{no.png,hov.gif,do.png}", "mute": "m_{mute_no.png,Mute_hov.gif,mute_do.png}",
            "reset": "eq_reset_{no.png,hov.gif,do.png}", "fx": "eq_fx_{no.png,hov.gif,do.png}", "shuffle": "eq_xfade_{no.png,hov.gif,do.png}",
            "power": "eq_srs_{no.png,hov.gif,do.png}", "speaker": "eq_speaker_{no.png,hov.gif,do.png}",
        },
        "groups": {
            "transport": ("m_trans_{no.png,hov.gif,do.png}", "m_trans_map.png", ["0066FF", "0099FF", "0033FF", "0000FF"], None),
            "pause": ("m_pause_{no.png,hov.gif,do.png}", "m_pause_map.png", ["0000FF"], None),
            "logo": ("m_logo_{no.png,hov.gif,do.png}", "m_logo_map.png", ["0000FF"], None),
            "open": ("m_open_{no.png,hov.gif,do.png}", "m_open_map.png", ["0000FF"], None),
            "views": ("m_win_{no.png,hov.gif,do.png}", "m_win_map.png", ["0000FF", "0033FF", "0066FF"], None),
            "window": ("m_min_{no.png,hov.gif,do.png}", "m_min_map.png", ["0000FF", "0033FF", "0066FF"], None),
            "list-tools": ("pl_set_{no.png,hov.gif,do.png}", "pl_set_map.png", ["0000FF", "0033FF", "0066FF"], None),
            "step-tools": ("vis_set_{no.png,hov.gif,do.png}", "pl_set_map.png", ["0000FF", "0033FF", "0066FF"], None),
        },
        "strips": {"shutter-outer": "shutter_out_open.gif", "shutter-inner": "shutter_open.gif",
                   "shutter-top": [f"shutter_f0{i}.png" for i in range(1, 10)]},
        "dials": {"seek": ("seek.png", "seek_map.png"), "volume": ("volume.png", "volume_map.png")},
        "red": [],
    },
    "goo": {
        "images": {
            "body": "frame.bmp", "display": "metadata_win.bmp", "volume": "vol_slider.bmp", "volume-fill": "vol_fill.bmp",
            "seek": "seek.bmp", "seek-fill": "seek_fill.bmp", "seek-fill-thumb": "seek.bmp",
        },
        "buttons": {"previous": "rw_{default,rollover,down}.bmp", "next": "ffw_{default,rollover,down}.bmp"},
        "groups": {
            "transport": ("transport_{default,rollover,down}.bmp", "transport_colormap.bmp",
                          ["FF0000", "00FF00", "0000FF", "FFFF00", "FF00FF", "00FFFF", "000000"], None),
            "small": ("tiny_{up,hover,down}.bmp", "tiny_map.bmp",
                      ["FF0000", "00FF00", "0000FF", "FFFF00", "FF00FF", "00FFFF", "000000"], None),
        },
        "strips": {}, "dials": {},
        "red": ["body", "transport", "small"],
    },
    "optik": {
        "images": {"body": "multieyes.gif", "drawer": "drawer.gif", "volume": "volume.gif", "volume-thumb": "vol_thumb_01.gif",
                   "seek": "seek_progressbar.gif", "seek-thumb": "seek_thumb_01.gif"},
        "buttons": {
            "previous": "prev_{01,02,03}.bmp", "play": "play_{01,02,03}.bmp", "pause": "pause_{01,02,03}.bmp",
            "stop": "stop_{01,02,03}.bmp", "next": "next_{01,02,03}.bmp", "screen": "vis_{01,02,03}.gif",
            "full": "themetoggle_{01,02,03}.gif", "equalizer": "eq_{01,02,03}.gif", "playlist": "pl_{01,02,03}.gif",
            "close": "drawer_close_{01,02,03}.gif",
        },
        "groups": {"window": ("min_close_{01,02,03}.gif", "min_close_map.gif", ["0033FF", "CCFF66"], None)},
        "strips": {"iris": "j3_anim_black.gif"}, "dials": {}, "red": [],
        "small": ("eq_sliders.gif", "eq_bass_thumb.gif"),
    },
    "nature": {
        "images": {"base": "img_base.bmp", "body": "img_display_layer.bmp", "drawer": "img_drawer.bmp",
                   "volume-thumb": "btn_volume_slider_default.bmp", "seek-thumb": "btn_progress_slider_default.bmp"},
        "buttons": {
            "quit": "btn_quit_{default,rv,down}.bmp", "minimize": "btn_minimize_{default,rv,down}.bmp",
            "close": "btn_close_{default,rv,down}.bmp", "handle": "btn_drawer_{handle,handle,handle}.bmp",
        },
        "groups": {
            "transport": ("btn_play_controls_{default,rv,down}.bmp", "btn_play_controls_colormap.bmp",
                          ["FF9900", "CC0000", "FF6600", "FFCC00", "FF3300"], "btn_play_controls_disabled.bmp"),
            "options": ("btn_option_set_{default,rv,down}.bmp", "btn_option_set_colormap.bmp",
                        ["3366FF", "0033CC", "6699FF", "66CCFF"], None),
            "screen": ("btn_screen_controls_{default,rv,down}.bmp", "btn_screen_controls_colormap.bmp",
                       ["00FF00", "00CC00", "009900", "006600"], None),
        },
        "strips": {}, "dials": {}, "red": [],
        "small": ("img_eq_slider_bar_1.bmp", "btn_eq_slider.bmp"),
        "bare": ["volume", "seek"],
    },
    "nfs": {
        "images": {
            "mat": "vol_seek_mat.png", "equalizer": "eq_back.png", "colon": "time_sign.png", "dash": "time_dash.png",
            "digits": "time_1.png", "slider-vertical-thumb": "eq_thumb.png", "slider-horizontal-thumb": "eq_thumb2.png",
            **{f"body-{i}": f"main_back_{i}.png" for i in range(1, 8)},
            **{f"frame-{i}-{name}": f"{file}_{i}.png" for i in range(1, 8) for name, file in {
                "top-left": "f_top_left", "top-s": "f_top_s", "top-right-2": "eq_top_right", "top-right-3": "pl_top_right",
                "left-s": "f_left_s", "right-s": "f_right_s", "bot-left": "f_bot_left", "bot-s": "f_bot_s",
                "bot-right": "info_bot_right"}.items()},
        },
        "buttons": {
            **{n: f"m_{f}_{{no,hov,do}}.png" for n, f in {
                "minimize": "min", "full": "full", "close": "close", "open": "open", "screen": "vis", "playlist": "pl",
                "eq": "eq", "next": "next", "stop": "stop", "play": "play", "pause": "pause", "previous": "prev",
                "color": "color", "info": "info", "shutter": "shutter"}.items()},
            "logo": "m_logo_{no,hov,no}.png", "preset-previous": "eq_prev_{no,hov,do}.png", "preset-next": "eq_next_{no,hov,do}.png",
            "reset": "eq_reset_{no,hov,do}.png", "shuffle": "pl_shuffle_{no,hov,do}.png", "repeat": "pl_repeat_{no,hov,do}.png",
        },
        "groups": {"eq-set": ("eq_set_{no,hov,do}.png", "eq_set_map.png", ["0000FF", "0033FF", "0066FF", "0099FF"], None)},
        "strips": {"shutter-plates": [f"shutter_f0{i}.png" for i in range(1, 13)]},
        "dials": {"seek": ("seek.png", "seek_map.png"), "volume": ("volume.png", "volume_map.png")},
        "red": [], "bare": ["slider-vertical", "slider-horizontal"],
    },
    "headspace": {
        "images": {
            "head": "head.bmp", "screen": "vid_bkgd.bmp", "seek-back": "progressbar.bmp", "seek-fore": "progressbar_foreground.bmp",
            "thumb": "thumb_01_default.bmp", "viz-drop": "viz_drop.bmp",
            "left-drawer-edge": "left_drawer_right.bmp", "right-drawer-edge": "right_drawer_left.bmp",
            **{f"{s}-ear": f"{s}_ear.bmp" for s in ("left", "right")},
            **{f"{s}-drawer-{p}": f"{s}_drawer_{p}.bmp" for s in ("left", "right") for p in ("top", "bottom")},
            **{f"drawer-inner-{p}": f"drawer_bkgrnd_{p}.bmp" for p in ("top", "bottom", "left", "right")},
            **{f"slider-{o}": f"{o}_slider.bmp" for o in ("vertical", "horizontal")},
            **{f"slider-{o}-thumb": f"{o}_thumb.bmp" for o in ("vertical", "horizontal")},
        },
        "buttons": {
            "controls": "play_controls_{01_default,02_rollover,03_down}.bmp", "pause": "pause_{01_default,02_rollover,03_down}.bmp",
            "full": "themebutton_{01_default,02_rollover,03_down}.bmp",
            "eq": "eq_{01_df,02_rv,03_dwn}.bmp", "playlist": "pl_{01_df,02_rv,03_dwn}.bmp",
            **{f"{s}-close": f"{s}_x_{{01_default,02_rollover,02_rollover}}.bmp" for s in ("left", "right")},
            **{f"{s}-handle-{w}": f"{s[0]}_drwr_{w}_{{01_default,02_rollover,03_down}}.bmp" for s in ("left", "right") for w in ("open", "close")},
            **{f"viz-{n}": f"viz_drop_{f}_{{01_default,02_rollover,03_down}}.bmp" for n, f in {"previous": "l", "next": "r", "close": "x"}.items()},
        },
        # one bitmap for two buttons that are told apart only by where they are
        "halves": {("minimize", "close"): ("minimize_close_{01_default,02_rollover,03_down}.bmp", 15)},
        "groups": {}, "strips": {}, "dials": {}, "red": ["head"], "white": ["screen"],
    },
}


def main(skin, source):
    spec = SKINS[skin]
    out = os.path.join(HERE, skin)
    os.makedirs(out, exist_ok=True)
    data = {"groups": {}, "strips": {}, "dials": {}}

    def key(im, colours=(MAGENTA,)):
        im = im.convert("RGBA")
        im.putdata([(0, 0, 0, 0) if p[:3] in colours or p[3] == 0 else p for p in im.getdata()])
        return im

    def load(name, colours=(MAGENTA,)):
        im = Image.open(os.path.join(source, name))
        if getattr(im, "n_frames", 1) > 1:  # a hover that glows: its last frame
            return frames(name)[-1]
        return key(im, colours)

    def frames(name):
        im = Image.open(os.path.join(source, name))
        return [key(f.convert("RGBA")) for f in ImageSequence.Iterator(im)]

    def save(im, name):
        im.save(os.path.join(out, name + ".png"), optimize=True)

    def states(pattern):
        head, rest = pattern.split("{")
        middle, tail = rest.split("}")
        return zip(("default", "hover", "down"), (head + m + tail for m in middle.split(",")))

    for name, file in spec["images"].items():
        im = Image.open(os.path.join(source, file))
        save(key(im, (MAGENTA, RED) if name in spec["red"] else (WHITE,) if name in spec.get("white", ()) else (MAGENTA,)), name)

    for name, pattern in spec["buttons"].items():
        for state, file in states(pattern):
            save(load(file), f"{name}-{state}")

    for names, (pattern, middle) in spec.get("halves", {}).items():
        for state, file in states(pattern):
            im = load(file)
            save(im.crop((0, 0, middle, im.height)), f"{names[0]}-{state}")
            save(im.crop((middle, 0, im.width, im.height)), f"{names[1]}-{state}")

    for name, (pattern, map_file, colours, disabled) in spec["groups"].items():
        colours = [tuple(bytes.fromhex(c)) for c in colours]
        area = Image.open(os.path.join(source, map_file)).convert("RGB")
        cut = (MAGENTA, RED) if name in spec["red"] else (MAGENTA,)
        w, h = area.size
        where = [[colours.index(area.getpixel((x, y))) if area.getpixel((x, y)) in colours else -1
                  for x in range(w)] for y in range(h)]
        data["groups"][name] = ["".join("." if i < 0 else str(i) for i in row) for row in where]
        for state, file in list(states(pattern)) + ([("disabled", disabled)] if disabled else []):
            im = load(file, cut)
            if state == "default":
                save(im, f"{name}-default")
                continue
            for i in range(len(colours)):
                one = Image.new("RGBA", im.size)
                for y in range(min(h, im.height)):
                    for x in range(min(w, im.width)):
                        if where[y][x] == i:
                            one.putpixel((x, y), im.getpixel((x, y)))
                save(one, f"{name}-{i}-{state}")

    def strip(name, pictures):
        w, h = pictures[0].size
        im = Image.new("RGBA", (w * len(pictures), h))
        for i, p in enumerate(pictures):
            im.paste(p, (i * w, 0))
        save(im, name)
        data["strips"][name] = len(pictures)

    for name, file in spec["strips"].items():
        strip(name, frames(file) if isinstance(file, str) else [load(f) for f in file])

    for name, (file, map_file) in spec["dials"].items():
        im, area = load(file), Image.open(os.path.join(source, map_file)).convert("RGB")
        w, h = area.size
        if im.height > h:  # stacked instead of side by side, the top one full
            strip(name, [im.crop((0, y, w, y + h)) for y in range(0, im.height, h)][::-1])
        else:
            save(im, name)
            data["strips"][name] = im.width // w
        # Anything that isn't grey is off the dial.
        data["dials"][name] = ["".join(".." if len(set(area.getpixel((x, y)))) > 1 else "%02x" % area.getpixel((x, y))[0]
                                       for x in range(w)) for y in range(h)]

    # Sliders with nothing under the thumb: their groove is in the body.
    for name in spec.get("bare", ()):
        save(Image.new("RGBA", (16, 16)), name)

    if "small" in spec:
        # As Cerulean's below, for the others whose sliders are too big.
        groove, thumb = (Image.open(os.path.join(source, f)).convert("RGB") for f in spec["small"])
        flat = groove.getpixel((0, 0))
        g = Image.new("RGB", (15, 11), flat)
        x = next(x for x in range(groove.width) if any(groove.getpixel((x, y)) != flat for y in range(groove.height)))
        end = next(x for x in range(groove.width - 1, 0, -1) if any(groove.getpixel((x, y)) != flat for y in range(groove.height)))
        g.paste(groove.crop((x, 4, x + 8, 15)), (0, 0)); g.paste(groove.crop((end - 6, 4, end + 1, 15)), (8, 0))
        g = key(g, (MAGENTA, flat))
        save(g, "slider-horizontal"); save(g.rotate(90, expand=True), "slider-vertical")
        t = key(thumb).resize((13, 13), Image.LANCZOS)
        save(t, "slider-horizontal-thumb"); save(t, "slider-vertical-thumb")

    if skin == "cerulean":
        # Its sliders are 118x19 with a ball to match; ten of them have to fit
        # in the space it had for four. Keep the ends and one bit of line, as
        # SkinSlider wants it, and shrink the ball.
        s = Image.open(os.path.join(source, "eq_slider.bmp")).convert("RGB")
        g = Image.new("RGB", (15, 11))
        g.paste(s.crop((0, 4, 8, 15)), (0, 0)); g.paste(s.crop((111, 4, 118, 15)), (8, 0))
        flat = s.getpixel((20, 5))
        g = g.convert("RGBA"); g.putdata([(0, 0, 0, 0) if sum(abs(a - b) for a, b in zip(p, flat)) < 24 else p for p in g.getdata()])
        save(g, "slider-horizontal"); save(g.rotate(90, expand=True), "slider-vertical")
        t = key(Image.open(os.path.join(source, "eq_thumb_01.bmp"))).resize((11, 13), Image.LANCZOS)
        t.putdata([(0, 0, 0, 0) if sum(abs(a - b) for a, b in zip(p, flat)) < 40 else p for p in t.getdata()])
        save(t, "slider-horizontal-thumb"); save(t, "slider-vertical-thumb")

    if not any(data.values()):
        return  # nothing irregular to hit-test
    js = os.path.join(HERE, f"../../modules/infoPanel/tabs/media/skin/{skin}.js")
    with open(js, "w") as f:
        f.write("// Written by assets/icons/wmp-import.py.\n.pragma library\n\n")
        for k, v in data.items():
            f.write(f"var {k} = {json.dumps(v, indent=1)};\n")


main(*sys.argv[1:])
