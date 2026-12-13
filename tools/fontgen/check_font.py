#!/usr/bin/env python3
"""Checks the font atlases of Modern PDA Chat the way the engine reads them, and can draw a
line of text with an atlas exactly as GameFont does (cell after cell, no kerning).
Usage: python3 tools/fontgen/check_font.py [atlas_dir]"""
import os
import re
import struct
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
DEFAULT = os.path.join(ROOT, "mods", "pda_chat", "gamedata", "textures", "ui")


def read_ini(path):
    height, coords = None, {}
    section = None
    for raw in open(path, encoding="ascii"):
        line = raw.split(";")[0].strip()
        if not line:
            continue
        if line.startswith("["):
            section = line.strip("[]")
            continue
        k, v = [x.strip() for x in line.split("=", 1)]
        if section != "symbol_coords":
            continue
        if k == "height":
            height = float(v)
        else:
            coords[int(k)] = tuple(int(float(x)) for x in v.split(","))
    return height, coords


def read_dds_alpha(path):
    """The glyph shapes (alpha) of a font atlas. The atlas must be 32-bit ARGB with white colour:
    some fonts mods (G.A.M.M.A.'s Tactical Fonts) draw the Arial 14 slot with a shader that uses
    the texture's colour, and an alpha-only (A8) atlas then gives black text."""
    b = open(path, "rb").read()
    assert b[:4] == b"DDS ", "not a DDS"
    size, flags, h, w, pitch = struct.unpack("<5I", b[4:24])
    assert size == 124
    pf_size, pf_flags, fourcc, bits, rm, gm, bm, am = struct.unpack("<2I4s5I", b[76:108])
    assert pf_size == 32 and pf_flags == 0x41 and bits == 32, "not 32-bit ARGB (an A8 atlas draws black text)"
    assert (rm, gm, bm, am) == (0x00FF0000, 0x0000FF00, 0x000000FF, 0xFF000000), "not A8R8G8B8"
    assert len(b) == 128 + w * h * 4, "size mismatch"
    assert w & (w - 1) == 0 and h & (h - 1) == 0, "not a power of two"
    img = Image.frombytes("RGBA", (w, h), b[128:], "raw", "BGRA")
    r, g, bl, a = img.split()
    assert r.getextrema() == (255, 255) and g.getextrema() == (255, 255) and bl.getextrema() == (255, 255), "colour is not white"
    return a


def check(base):
    errors = []
    height, coords = read_ini(base + ".ini")
    img = read_dds_alpha(base + ".dds")
    w, h = img.size
    if height is None:
        errors.append("no height")
    if sorted(coords) != list(range(256)):
        errors.append("missing codes: %s" % sorted(set(range(256)) - set(coords))[:10])
    for code, (x1, y1, x2, y2) in coords.items():
        if (x1, y1, x2, y2) == (0, 0, 0, 0):
            continue
        if not (0 <= x1 < x2 <= w and 0 <= y1 < y2 <= h):
            errors.append("code %d outside the atlas" % code)
        elif y2 - y1 != height:
            errors.append("code %d cell height %d != %d" % (code, y2 - y1, height))
    # every visible character has ink: ASCII and the Cyrillic letters
    for code in list(range(33, 127)) + list(range(192, 256)):
        x1, y1, x2, y2 = coords.get(code, (0, 0, 0, 0))
        if x2 <= x1 or img.crop((x1, y1, x2, y2)).getbbox() is None:
            errors.append("visible code %d has no ink" % code)
    # no ink outside the cells: the engine never draws it, so a glyph would be cut off
    mask = Image.new("L", img.size, 0)
    from PIL import ImageDraw
    d = ImageDraw.Draw(mask)
    for x1, y1, x2, y2 in coords.values():
        if x2 > x1:
            d.rectangle((x1, y1, x2 - 1, y2 - 1), fill=255)
    outside = Image.composite(Image.new("L", img.size, 0), img, mask)
    if outside.getbbox() is not None:
        errors.append("ink outside the cells near %s" % (outside.getbbox(),))
    for code in (32, 160):
        x1, y1, x2, y2 = coords.get(code, (0, 0, 0, 0))
        if x2 - x1 < 1:
            errors.append("code %d has no width" % code)
    return errors, height, img.size


def draw_text(base, text, color=(230, 230, 225)):
    """A line of text drawn with the atlas as the engine does: RGBA image, pen += cell width."""
    height, coords = read_ini(base + ".ini")
    atlas = read_dds_alpha(base + ".dds")
    data = text.encode("cp1251", errors="replace")
    width = sum(max(0, coords[c][2] - coords[c][0]) for c in data)
    out = Image.new("RGBA", (max(1, width), int(height)), color + (0,))
    x = 0
    for c in data:
        x1, y1, x2, y2 = coords[c]
        if x2 > x1:
            glyph = atlas.crop((x1, y1, x2, y2))
            tile = Image.new("RGBA", glyph.size, color + (255,))
            tile.putalpha(glyph)
            out.alpha_composite(tile, (x, 0))
            x += x2 - x1
    return out


def main():
    d = sys.argv[1] if len(sys.argv) > 1 else DEFAULT
    bases = sorted(os.path.join(d, f[:-4]) for f in os.listdir(d) if re.match(r"bpc_font_h\d+\.ini$", f))
    if not bases:
        print("no atlases in %s" % d)
        sys.exit(1)
    bad = 0
    for b in bases:
        errors, height, size = check(b)
        print("%-24s height %2d  atlas %dx%d  %s" % (os.path.basename(b), height, size[0], size[1],
                                                       "ok" if not errors else "; ".join(errors[:5])))
        bad += len(errors)
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
