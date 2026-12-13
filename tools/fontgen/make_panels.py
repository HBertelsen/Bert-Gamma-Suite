#!/usr/bin/env python3
"""Writes the small textures of Modern PDA Chat: the panel behind a message (white, with its
opacity baked in, because the message fade replaces the colour's alpha) and the accent bar.
A8R8G8B8 DDS, 8 x 8. Usage: python3 tools/fontgen/make_panels.py [out_dir]"""
import os
import struct
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
TEXTURES = {"bpc_panel_light": 120, "bpc_panel_dark": 185, "bpc_bar": 255}


def write_argb(path, w, h, alpha):
    flags = 0x1 | 0x2 | 0x4 | 0x8 | 0x1000  # caps, height, width, pitch, pixelformat
    header = struct.pack("<4s7I", b"DDS ", 124, flags, h, w, w * 4, 0, 0)
    header += b"\0" * 44
    # DDPF_RGB | DDPF_ALPHAPIXELS, 32 bit, masks
    header += struct.pack("<2I4s5I", 32, 0x41, b"\0\0\0\0", 32, 0x00FF0000, 0x0000FF00, 0x000000FF, 0xFF000000)
    header += struct.pack("<5I", 0x1000, 0, 0, 0, 0)
    assert len(header) == 128
    pixel = bytes([255, 255, 255, alpha])  # B, G, R, A
    with open(path, "wb") as f:
        f.write(header)
        f.write(pixel * (w * h))


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "mods", "pda_chat", "gamedata", "textures", "ui")
    os.makedirs(out, exist_ok=True)
    for name, alpha in TEXTURES.items():
        write_argb(os.path.join(out, name + ".dds"), 8, 8, alpha)
        print(name, alpha)


if __name__ == "__main__":
    main()
