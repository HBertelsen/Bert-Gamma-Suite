#!/usr/bin/env python3
"""Makes the picture and the sound of Minimal Chat's "task done" row (needs numpy, Pillow, ffmpeg):

    textures/ui/bmc_tick.dds   64 x 64, 32 bits, white: the script gives it its colour
    sounds/bmc/task_done.ogg   ticks while the bar fills, a note when it is full (0.86 s, FULL in
                               ui_bmc_rep.script)

Usage: python3 tools/make_bmc_assets.py
"""
import os
import struct
import subprocess
import tempfile
import wave

import numpy as np
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "mods", "minimal_chat", "gamedata")
RATE = 44100


def tick(path, size=64, over=8):
    img = Image.new("L", (size * over, size * over), 0)
    points = [(6.5, 34), (24, 50), (57.5, 14)]
    ImageDraw.Draw(img).line([(x * over, y * over) for x, y in points], fill=255, width=8 * over, joint="curve")
    a = np.asarray(img.resize((size, size), Image.LANCZOS))
    px = np.full((size, size, 4), 255, np.uint8)
    px[..., 3] = a
    head = struct.pack("<31I", 124, 0x100F, size, size, size * 4, 0, 0, *[0] * 11,
                       32, 0x41, 0, 32, 0xFF, 0xFF00, 0xFF0000, 0xFF000000, 0x1000, 0, 0, 0, 0)
    with open(path, "wb") as f:
        f.write(b"DDS " + head + px.tobytes())


def times(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def bell(freq, seconds, decay):
    t = times(seconds)
    s = sum(g * np.sin(2 * np.pi * freq * m * t) * np.exp(-t * decay * q)
            for m, g, q in ((1, 1, 1), (2, .28, 1.7), (3.01, .10, 2.6), (4.2, .05, 4)))
    return s * np.minimum(1, t / 0.006)


def thud(high, low, seconds, decay):
    t = times(seconds)
    f = low + (high - low) * np.exp(-t * 28)
    return np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-t * decay) * np.minimum(1, t / 0.003)


def low_pass(x, freq):
    a, y, s = 1 - np.exp(-2 * np.pi * freq / RATE), np.empty_like(x), 0.0
    for i, v in enumerate(x):
        s += a * (v - s)
        y[i] = s
    return y


def task_done(seconds=1.9, peak=0.5):
    out = np.zeros(int(RATE * seconds))

    def put(s, at, gain):
        i = int(at * RATE)
        n = min(len(s), len(out) - i)
        out[i:i + n] += s[:n] * gain

    for i in range(8):
        put(bell(520 * 2 ** (i / 12), .06, 60), .25 + .6 * (1 - (1 - i / 8) ** .6), .10 + .02 * i)
    put(thud(110, 70, .3, 14), .86, .4)
    put(bell(659.3, 1.0, 3.2), .86, .42)
    # a small room
    n = int(RATE * .9)
    noise = np.random.default_rng(3)
    noise.normal(size=2 * n + int(RATE * .12) + int(RATE * .08))  # the draft's other two sounds
    room = low_pass(noise.normal(size=n) * np.exp(-np.arange(n) / RATE * 6.5), 2600)
    room /= np.sqrt((room ** 2).sum())
    size = 1 << int(np.ceil(np.log2(len(out) + n)))
    out += .22 * np.fft.irfft(np.fft.rfft(out, size) * np.fft.rfft(room, size), size)[:len(out)]
    out *= peak / np.abs(out).max()
    fade = int(RATE * .15)
    out[-fade:] *= np.linspace(1, 0, fade)
    return (out * 32767).astype("<i2")


def crc(data):
    c = 0
    for b in data:
        c ^= b << 24
        for _ in range(8):
            c = (c << 1 ^ 0x04C11DB7 if c & 0x80000000 else c << 1) & 0xFFFFFFFF
    return c


def with_engine_comment(ogg):
    """The engine reads the first comment as: version 3, nearest and farthest distance, volume,
    what the NPCs take it for (0: nothing), how far they hear it."""
    comment = struct.pack("<IfffIf", 3, 1.0, 50.0, 1.0, 0, 50.0)
    pages, at = [], 0
    while at < len(ogg):
        n = ogg[at + 26]
        lacing = ogg[at + 27:at + 27 + n]
        body = at + 27 + n
        pages.append((ogg[at:at + 27], lacing, ogg[body:body + sum(lacing)]))
        at = body + sum(lacing)
    head, lacing, body = pages[1]  # the comments and the codebooks
    first = next(i for i, v in enumerate(lacing) if v < 255) + 1
    size = sum(lacing[:first])
    assert body[:7] == b"\x03vorbis" and lacing[-1] < 255, "not the page layout of ffmpeg"
    packet = b"\x03vorbis" + struct.pack("<I", 4) + b"Bert" + struct.pack("<II", 1, len(comment)) + comment + b"\x01"
    lacing = bytes([255] * (len(packet) // 255) + [len(packet) % 255]) + lacing[first:]
    head = head[:22] + b"\0\0\0\0" + bytes([len(lacing)])
    page = head + lacing + packet + body[size:]
    page = page[:22] + struct.pack("<I", crc(page)) + page[26:]
    return b"".join([b"".join(pages[0]), page] + [b"".join(p) for p in pages[2:]])


def main():
    tick(os.path.join(OUT, "textures", "ui", "bmc_tick.dds"))
    folder = os.path.join(OUT, "sounds", "bmc")
    os.makedirs(folder, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        wav, ogg = os.path.join(tmp, "a.wav"), os.path.join(tmp, "a.ogg")
        with wave.open(wav, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes(task_done().tobytes())
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", wav, "-map_metadata", "-1", "-c:a", "libvorbis",
                        "-q:a", "5", "-fflags", "+bitexact", "-flags:a", "+bitexact", "-serial_offset", "1", ogg], check=True)
        with open(ogg, "rb") as f:
            data = with_engine_comment(f.read())
    with open(os.path.join(folder, "task_done.ogg"), "wb") as f:
        f.write(data)


if __name__ == "__main__":
    main()
