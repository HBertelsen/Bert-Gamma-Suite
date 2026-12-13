#!/usr/bin/env python3
"""Images for the Modern PDA Chat page, drawn with the mod's own font atlases and layout
numbers (bpc_style.script) at the pixel size of a 1920 x 1080 screen. The icons and the scene
behind are stand-ins; the text, its size, the spacing and the colours are the mod's.
Usage: python3 tools/modpages/pda_chat_images.py"""
import os
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, "tools", "fontgen"))
from check_font import draw_text, read_ini  # noqa: E402

ATLAS = os.path.join(ROOT, "mods", "pda_chat", "gamedata", "textures", "ui", "bpc_font_h1080")
OUT = os.path.join(ROOT, "modpages", "pda_chat", "img")
TTF = os.path.join(ROOT, "tools", "fontgen", "fonts", "RobotoCondensed-VF.ttf")

UX, UY = 1920 / 1024, 1080 / 768   # px per UI unit at 1920 x 1080
SX = 0.75                          # widescreen x scale
ICON_ASPECT = 49 / 29
ACCENTS = {"amber": (232, 188, 112), "teal": (112, 204, 198), "white": (236, 236, 230), "green": (152, 214, 140)}
TEXT = (218, 218, 210)
MUTED = (138, 140, 134)
PANEL = (12, 14, 12)
PANEL_ALPHA = {"light": 120, "dark": 185}

MESSAGES = [
    ("Sidorovich", "08:14", "Got a job for you, kid. Come down to the bunker when you're done playing hero."),
    ("Stalker gossip", "08:21", "Bandits set up a checkpoint by the car park in Cordon. Whoever goes that way, go armed."),
    ("Task updated", "08:30", "Find the scientist's PDA in the Agroprom underground. Lab notes, sealed case, red stripe."),
    ("Wolf", "08:42", "Emission's coming. Find a roof, now!"),
]


def r(x):
    return int(round(x))


def layout(width="normal", icons="normal"):
    """The numbers of bpc_style.layout for a 16:9 screen, in UI units."""
    widths = {"compact": 340, "normal": 420, "wide": 520}
    ih = {"normal": 22, "small": 16, "off": 0}[icons]
    iw = r(ih * ICON_ASPECT * SX) if ih else 0
    left = r((5 + 2) * SX)
    text_x = left + iw + r(6 * SX) if iw else left
    text_w = r(widths[width] * SX)
    return {"icon": (left, 5, iw, ih), "text_x": text_x, "text_w": text_w, "msg_y": 5 + 13 + 1,
            "pad": 5, "pad_x": r(5 * SX), "bar": max(1, r(2 * SX)), "gap": r(6 * SX), "spacing": 4,
            "panel_w": text_x + text_w + r(5 * SX)}


def text_width(s, coords):
    return sum(max(0, coords[c][2] - coords[c][0]) for c in s.encode("cp1251", errors="replace"))


def wrap(s, width_px, coords):
    words, lines, cur = s.split(" "), [], ""
    for w in words:
        t = (cur + " " + w) if cur else w
        if text_width(t, coords) <= width_px or not cur:
            cur = t
        else:
            lines.append(cur)
            cur = w
    if cur:
        lines.append(cur)
    return lines


def stand_in_icon(w, h):
    """A grey portrait frame: the game shows the sender's face or a task icon here."""
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((0, 0, w - 1, h - 1), radius=3, fill=(58, 62, 58, 255), outline=(92, 96, 90, 255))
    cx = w // 2
    d.ellipse((cx - h * 0.18, h * 0.16, cx + h * 0.18, h * 0.52), fill=(120, 124, 116, 255))
    d.rounded_rectangle((cx - h * 0.36, h * 0.56, cx + h * 0.36, h + 4), radius=6, fill=(120, 124, 116, 255))
    return im


def message(caption, time, body, L, accent="amber", panel="light", show_time=True):
    height, coords = read_ini(ATLAS + ".ini")
    acc = ACCENTS[accent]
    text_w = r(L["text_w"] * UX)
    lines = wrap(body, text_w, coords)
    line_px = int(height)
    msg_y = r(L["msg_y"] * UY)
    msg_h = line_px * len(lines)
    ix, iy, iw, ih = L["icon"]
    bottom_u = max(L["msg_y"] + msg_h / UY, (iy + ih) if iw else 0)
    h = r((bottom_u + L["pad"]) * UY)
    w = r(L["panel_w"] * UX)
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    if panel in PANEL_ALPHA:
        im.paste(Image.new("RGBA", (w, h), PANEL + (PANEL_ALPHA[panel],)), (0, 0))
        im.paste(Image.new("RGBA", (max(1, r(L["bar"] * UX)), h), acc + (255,)), (0, 0))
    if iw:
        icon = stand_in_icon(r(iw * UX), r(ih * UY))
        im.alpha_composite(icon, (r(ix * UX), r(iy * UY)))
    x0 = r(L["text_x"] * UX)
    right = x0 + text_w
    head_y = r(5 * UY)
    cap_room = text_w
    if show_time:
        t = draw_text(ATLAS, time, MUTED)
        im.alpha_composite(t, (right - t.size[0], head_y))
        cap_room = text_w - t.size[0] - r(L["gap"] * UX)
    c = draw_text(ATLAS, caption, acc)
    if c.size[0] > cap_room:
        c = c.crop((0, 0, cap_room, c.size[1]))
    im.alpha_composite(c, (x0, head_y))
    for i, line in enumerate(lines):
        im.alpha_composite(draw_text(ATLAS, line, TEXT), (x0, msg_y + i * line_px))
    return im


def scene(w, h, seed=0):
    """A dusky stand-in for the game behind the HUD."""
    im = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(im)
    for y in range(h):
        t = y / h
        col = (int(70 - 40 * t), int(78 - 44 * t), int(72 - 42 * t), 255)
        d.line([(0, y), (w, y)], fill=col)
    d.polygon([(0, h), (0, h * 0.62), (w * 0.18, h * 0.55), (w * 0.3, h * 0.64), (w * 0.52, h * 0.5),
               (w * 0.74, h * 0.6), (w, h * 0.52), (w, h)], fill=(30, 33, 28, 255))
    d.rectangle((w * 0.62, h * 0.3, w * 0.7, h * 0.56), fill=(36, 39, 34, 255))
    d.rectangle((w * 0.655, h * 0.18, w * 0.665, h * 0.3), fill=(36, 39, 34, 255))
    return im.filter(ImageFilter.GaussianBlur(1.2))


def feed(variant):
    L = layout(icons=variant.get("icons", "normal"), width=variant.get("width", "normal"))
    items = [message(c, t, b, L, accent=variant.get("accent", "amber"), panel=variant.get("panel", "light"),
                     show_time=variant.get("time", True)) for c, t, b in MESSAGES]
    gap = r(L["spacing"] * UY)
    total = sum(i.size[1] for i in items) + gap * (len(items) - 1)
    w = max(i.size[0] for i in items)
    out = Image.new("RGBA", (w, total), (0, 0, 0, 0))
    y = 0
    for i in items:
        out.alpha_composite(i, (0, y))
        y += i.size[1] + gap
    return out


def label(im, xy, text, size=22, fill=(214, 202, 172)):
    d = ImageDraw.Draw(im)
    f = ImageFont.truetype(TTF, size)
    f.set_variation_by_axes([600])
    d.text(xy, text, font=f, fill=fill)


def preview():
    a = feed({})
    b = feed({"accent": "teal", "panel": "dark", "icons": "small", "time": False})
    pad = 40
    w = a.size[0] + b.size[0] + pad * 3
    h = max(a.size[1], b.size[1]) + 120
    im = scene(w, h)
    label(im, (pad, 22), "Default: amber, light panel")
    label(im, (pad * 2 + a.size[0], 22), "Teal, dark panel, small pictures, no time")
    im.alpha_composite(a, (pad, 70))
    im.alpha_composite(b, (pad * 2 + a.size[0], 70))
    note = "Drawn with the mod's own font atlas and layout at 1920 x 1080, 1:1 pixels. Pictures and scene are stand-ins."
    label(im, (pad, h - 36), note, size=16, fill=(170, 170, 160))
    return im


def banner():
    w, h = 1280, 360
    im = scene(w, h)
    shade = Image.new("RGBA", (w, h), (10, 12, 10, 120))
    im.alpha_composite(shade)
    f = ImageFont.truetype(TTF, 52)
    f.set_variation_by_axes([700])
    d = ImageDraw.Draw(im)
    d.text((56, 104), "MODERN PDA CHAT", font=f, fill=(236, 230, 214))
    f2 = ImageFont.truetype(TTF, 26)
    f2.set_variation_by_axes([400])
    d.text((58, 170), "A cleaner message feed for G.A.M.M.A.", font=f2, fill=(214, 202, 172))
    d.rectangle((58, 216, 118, 220), fill=ACCENTS["amber"])
    L = layout()
    m = message(*MESSAGES[1], L)
    x = w - m.size[0] - 28
    im.alpha_composite(m, (x, 112))
    m2 = message(*MESSAGES[3], L)
    im.alpha_composite(m2, (x, 112 + m.size[1] + r(4 * UY)))
    return im


def main():
    os.makedirs(OUT, exist_ok=True)
    preview().convert("RGB").save(os.path.join(OUT, "preview.png"))
    banner().convert("RGB").save(os.path.join(OUT, "banner.png"))
    print("modpages/pda_chat/img/preview.png, banner.png")


if __name__ == "__main__":
    main()
