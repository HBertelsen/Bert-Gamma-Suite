#!/usr/bin/env python3
"""Builds X-Ray font atlases (A8R8G8B8 .dds, white with the glyphs in alpha, + .ini) from a TrueType font.

The engine (xray-monolith GameFont.cpp) reads `[symbol_coords] height` and, for each of the 256
Windows-1251 characters, `NNN = x1, y1, x2, y2`; a character is drawn from (x1, y1) with the
width x2 - x1 and the font height, and the pen moves on by exactly that width (no kerning, no
extra spacing). So every cell is the character's advance width, with the glyph drawn at its
left side bearing and on a common baseline. Where ink reaches past the advance (the hook of
j, the arm of K) the cell grows to hold it, so nothing is cut off; that glyph then moves on a
pixel further.

Usage: python3 tools/fontgen/make_font.py [out_dir]
Writes <out_dir>/bpc_font_h<screen height>.dds/.ini for every screen height in RUNGS.
"""
import os
import struct
import sys

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
FONT = os.path.join(HERE, "fonts", "RobotoCondensed-VF.ttf")
WEIGHT = 500          # Medium: holds up better than Regular on a busy HUD
EM_PER_HEIGHT = 0.0139  # em size as a share of the screen height: 15 px at 1080
MIN_EM = 11
RUNGS = [720, 768, 900, 1080, 1200, 1440, 1600, 2160]
PAD = 2               # empty pixels around every cell (bilinear filtering)
GAMMA = 0.85          # coverage curve: < 1 makes thin strokes a little fuller on dark scenes
ATLAS_W = 1024
PREFIX = "bpc_font_h"


def em_for(height):
    return max(MIN_EM, int(round(height * EM_PER_HEIGHT)))


def charset():
    """(code, character or None) for the 256 single-byte codes the game uses (Windows-1251)."""
    out = []
    for code in range(256):
        if code < 32 or code == 127:
            out.append((code, None))
            continue
        try:
            ch = bytes([code]).decode("cp1251")
        except UnicodeDecodeError:
            ch = None  # 0x98 is unassigned
        out.append((code, ch))
    return out


def load_font(size):
    font = ImageFont.truetype(FONT, size)
    font.set_variation_by_axes([WEIGHT])
    return font


def build(height):
    em = em_for(height)
    font = load_font(em)
    ascent, descent = font.getmetrics()
    line = ascent + descent
    cells = []
    for code, ch in charset():
        if ch == "\xa0":
            ch = " "  # no-break space: a space
        if ch is None or (not ch.isprintable() and ch != " "):
            cells.append((code, ch, 0, 0))
            continue
        adv = int(round(font.getlength(ch)))
        if adv < 1:
            adv = 1
        left = 0
        if ch != " ":
            l, _, r, _ = font.getbbox(ch, anchor="ls")
            left = min(0, int(l))       # ink left of the pen
            adv = max(adv, int(r)) - left  # ink right of the advance
        cells.append((code, ch, adv, left))
    # lay the cells out in rows
    x, y = PAD, PAD
    place = {}
    for code, ch, adv, _ in cells:
        if adv == 0:
            continue
        if x + adv + PAD > ATLAS_W:
            x = PAD
            y += line + PAD
        place[code] = (x, y)
        x += adv + PAD
    used_h = y + line + PAD
    atlas_h = 16
    while atlas_h < used_h:
        atlas_h *= 2
    img = Image.new("L", (ATLAS_W, atlas_h), 0)
    draw = ImageDraw.Draw(img)
    for code, ch, adv, left in cells:
        if adv == 0 or ch == " ":
            continue
        cx, cy = place[code]
        draw.text((cx - left, cy + ascent), ch, font=font, fill=255, anchor="ls")
    if GAMMA != 1.0:
        lut = [min(255, int(round(255 * (v / 255.0) ** GAMMA))) for v in range(256)]
        img = img.point(lut)
    coords = {}
    for code, ch, adv, _ in cells:
        if adv == 0:
            coords[code] = (0, 0, 0, 0)
        else:
            cx, cy = place[code]
            coords[code] = (cx, cy, cx + adv, cy + line)
    return {"height": height, "em": em, "line": line, "image": img, "coords": coords}


def write_ini(path, font):
    lines = ["; Roboto Condensed (SIL Open Font License 1.1), weight %d, em %d px, for %d px high screens"
             % (WEIGHT, font["em"], font["height"]),
             "; made by tools/fontgen/make_font.py (Modern PDA Chat)",
             "[symbol_coords]",
             "height = %d" % font["line"]]
    for code in range(256):
        x1, y1, x2, y2 = font["coords"][code]
        lines.append("%03d = %d, %d, %d, %d" % (code, x1, y1, x2, y2))
    with open(path, "w", newline="\r\n") as f:
        f.write("\n".join(lines) + "\n")


def write_dds_argb(path, img):
    """Uncompressed 32-bit A8R8G8B8 DDS: white colour, the glyph shapes in alpha. Not alpha-only
    (A8): a font shader that uses the texture's colour (G.A.M.M.A.'s Tactical Fonts set one for
    the Arial 14 slot) would draw an A8 atlas black."""
    w, h = img.size
    alpha = img.tobytes()
    data = bytearray(w * h * 4)
    data[0::4] = b"\xff" * (w * h)  # B
    data[1::4] = b"\xff" * (w * h)  # G
    data[2::4] = b"\xff" * (w * h)  # R
    data[3::4] = alpha               # A
    flags = 0x1 | 0x2 | 0x4 | 0x8 | 0x1000  # caps, height, width, pitch, pixelformat
    header = struct.pack("<4s7I", b"DDS ", 124, flags, h, w, w * 4, 0, 0)
    header += b"\0" * 44  # reserved
    # pixel format: size, flags (DDPF_RGB | DDPF_ALPHAPIXELS), fourcc, bit count, r/g/b/a masks
    header += struct.pack("<2I4s5I", 32, 0x41, b"\0\0\0\0", 32, 0x00FF0000, 0x0000FF00, 0x000000FF, 0xFF000000)
    header += struct.pack("<5I", 0x1000, 0, 0, 0, 0)  # caps: texture
    assert len(header) == 128
    with open(path, "wb") as f:
        f.write(header)
        f.write(bytes(data))


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "mods", "pda_chat", "gamedata", "textures", "ui")
    os.makedirs(out, exist_ok=True)
    for h in RUNGS:
        font = build(h)
        base = os.path.join(out, PREFIX + str(h))
        write_dds_argb(base + ".dds", font["image"])
        write_ini(base + ".ini", font)
        print("%s  em %d px, line %d px, atlas %dx%d" % (os.path.relpath(base, ROOT), font["em"], font["line"],
                                                          font["image"].size[0], font["image"].size[1]))


if __name__ == "__main__":
    main()
