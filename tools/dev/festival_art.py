#!/usr/bin/env python3
"""Landing Day's set dressing (29 Nov): Saffi's helmet pot on its camp burner (with steam) and the transport's bell
on its stand. Drawn in the master palette (tools/dev/prologue_art.py PAL) on the 24-pixel grid, like the other
props in art/lunar (shown at two-thirds in the game). Stand-ins for the art pass: see docs/ART_FIX_LIST.csv.

  python3 tools/dev/festival_art.py

Writes art/lunar/festival_pot.png (the still), art/lunar/anim/festival_pot.png (4 frames of steam, side by side:
main.gd _spawn_prop animates a strip it finds there) and art/lunar/festival_bell.png.
"""
import math
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from prologue_art import PAL  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))


def C(name, i, a=255):
    h = PAL[name][i]
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


OUT = C("ink", 1)


def px(im, x, y, c):
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), c)


def outline(im, col=OUT):
    """A one-pixel dark edge round everything drawn (the props' outline)."""
    src = im.copy()
    for y in range(im.height):
        for x in range(im.width):
            if src.getpixel((x, y))[3] != 0:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < im.width and 0 <= ny < im.height and src.getpixel((nx, ny))[3] == 255:
                    im.putpixel((x, y), col)
                    break


# ---------------------------------------------------------------- the helmet pot

PW, PH = 28, 34


def pot_body():
    im = Image.new("RGBA", (PW, PH), (0, 0, 0, 0))
    cx = 13.5
    # the camp burner: a ring on three splayed legs
    for x in range(6, 22):
        px(im, x, 25, C("rock", 2))
        px(im, x, 26, C("rock", 1))
    for x in range(7, 21, 3):
        px(im, x, 25, C("rock", 3))
    for (x0, x1) in ((8, 4), (19, 23), (14, 14)):
        for i, y in enumerate(range(27, 33)):
            x = round(x0 + (x1 - x0) * i / 5)
            px(im, x, y, C("rock", 1 if x0 == 14 else 2))
            if x0 != 14:
                px(im, x + (1 if x1 < x0 else -1), y, C("rock", 0))
    # the flame under the bowl
    for x, h in ((10, 2), (11, 3), (12, 2), (13, 3), (14, 4), (15, 3), (16, 2), (17, 3)):
        for k in range(h):
            px(im, x, 24 - k, C("glow", 3 if k == h - 1 else 2))
    px(im, 14, 22, C("glow", 4))
    # the helmet, upside down: a round bowl with a rolled brim
    for y in range(12, 23):
        t = (y - 12) / 10.0
        half = 11.0 * math.sqrt(max(0.0, 1.0 - t * t))
        for x in range(PW):
            d = x + 0.5 - cx
            if abs(d) <= half:
                shade = 2
                if d < -half * 0.45: shade = 3
                if d < -half * 0.75: shade = 4
                if d > half * 0.35: shade = 1
                if d > half * 0.75 or y >= 21: shade = 0
                px(im, x, y, C("teal", shade))
    # the brim: a lip just under the rim
    for x in range(2, 26):
        px(im, x, 12, C("teal", 3 if x < 12 else 2))
        px(im, x, 13, C("teal", 1))
    # the dent: a dark notch with a lit lower edge, and the stencilled number gone pale
    for x, y in ((18, 15), (19, 15), (19, 16), (20, 16), (18, 16)):
        px(im, x, y, C("teal", 0))
    for x in (17, 18, 19, 20):
        px(im, x, 17, C("teal", 3))
    for x, y in ((8, 16), (9, 16), (10, 16), (8, 17), (10, 17), (8, 18), (9, 18), (10, 18)):
        px(im, x, y, C("cream", 2))
    # the soup: its surface, seen from a little above
    for y in range(9, 12):
        for x in range(3, 25):
            d = (x + 0.5 - cx) / 11.0
            e = (y - 10.5) / 1.8
            if d * d + e * e <= 1.0:
                px(im, x, y, C("copper", 3 if y == 9 else 2))
    for x, y in ((6, 10), (7, 9), (12, 10), (16, 9), (21, 10)):
        px(im, x, y, C("brass", 3))
    for x, y in ((9, 10), (18, 10), (14, 9)):
        px(im, x, y, C("leaf", 3))
    px(im, 19, 9, C("berry", 3))
    # the ladle: its handle out over the rim
    for i in range(7):
        px(im, 17 + i, 9 - i, C("cream", 3))
        px(im, 18 + i, 9 - i, C("cream", 1))
    px(im, 24, 2, C("cream", 4))
    outline(im)
    return im


def steam(im, frame):
    """Three wisps rising from the pot; each frame moves them up a little and sways them."""
    for k, x0 in enumerate((8, 13, 19)):
        for y in range(0, 9):
            # a gap that climbs the wisp a little each frame, so the steam seems to rise
            if (y + frame * 2 + k * 3) % 7 >= 5:
                continue
            x = x0 + round(1.3 * math.sin((y + frame * 2 + k * 2) * 0.8))
            a = 90 + 16 * y                       # thinner the higher it gets
            if im.getpixel((x, y))[3] == 0:
                px(im, x, y, C("cream", 4 if y > 3 else 3, min(a, 220)))


def pot_frames():
    body = pot_body()
    frames = []
    for f in range(4):
        im = body.copy()
        steam(im, f)
        frames.append(im)
    return frames


# ---------------------------------------------------------------- the bell on its stand

BW, BH = 26, 46


def bell():
    im = Image.new("RGBA", (BW, BH), (0, 0, 0, 0))
    # the A-frame: two legs and a top beam, with a cross-bar
    for y in range(6, 45):
        t = (y - 6) / 38.0
        lx = round(5 - 3 * t)
        rx = round(20 + 3 * t)
        px(im, lx, y, C("wood", 3))
        px(im, lx + 1, y, C("wood", 2))
        px(im, rx, y, C("wood", 2))
        px(im, rx + 1, y, C("wood", 1))
    for x in range(3, 23):
        px(im, x, 4, C("wood", 4 if x < 12 else 3))
        px(im, x, 5, C("wood", 2))
        px(im, x, 6, C("wood", 1))
    for x in range(4, 23):
        px(im, x, 36, C("wood", 3))
        px(im, x, 37, C("wood", 1))
    # feet
    for x in range(0, 5):
        px(im, x, 45, C("wood", 1))
    for x in range(21, 26):
        px(im, x, 45, C("wood", 1))
    # the hanger and the bell
    px(im, 12, 7, C("rock", 2))
    px(im, 13, 7, C("rock", 1))
    px(im, 12, 8, C("rock", 2))
    px(im, 13, 8, C("rock", 1))
    cx = 12.5
    for y in range(9, 24):
        t = (y - 9) / 14.0
        half = 3.0 + 4.5 * t * t + (1.2 if y >= 22 else 0.0)
        for x in range(BW):
            d = x + 0.5 - cx
            if abs(d) <= half:
                shade = 2
                if d < -half * 0.2: shade = 3
                if d < -half * 0.6: shade = 4
                if d > half * 0.45: shade = 1
                if y >= 22: shade = 1 if d > 0 else 2
                px(im, x, y, C("brass", shade))
    # its band and a scorch mark from the landing
    for x in range(5, 21):
        if im.getpixel((x, 19))[3]:
            px(im, x, 19, C("brass", 1))
    for x, y in ((15, 14), (16, 15), (15, 16), (16, 13)):
        px(im, x, y, C("soil", 1))
    # the clapper and its rope
    px(im, 12, 24, C("rock", 1))
    px(im, 13, 24, C("rock", 0))
    for y in range(25, 34):
        px(im, 12 + (1 if y > 29 else 0), y, C("cream", 3))
    for x, y in ((12, 34), (13, 34), (14, 34), (13, 35)):
        px(im, x, y, C("cream", 2))
    outline(im)
    return im


def main():
    frames = pot_frames()
    frames[0].save(os.path.join(ROOT, "art", "lunar", "festival_pot.png"))
    strip = Image.new("RGBA", (PW * len(frames), PH), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        strip.alpha_composite(f, (i * PW, 0))
    strip.save(os.path.join(ROOT, "art", "lunar", "anim", "festival_pot.png"))
    bell().save(os.path.join(ROOT, "art", "lunar", "festival_bell.png"))
    # palette check: every opaque pixel is a palette colour (the steam is the cream ramp, partly see-through)
    allowed = {h for r in PAL.values() for h in r}
    for name in ("festival_pot.png", "festival_bell.png", os.path.join("anim", "festival_pot.png")):
        im = Image.open(os.path.join(ROOT, "art", "lunar", name)).convert("RGBA")
        odd = {"%02x%02x%02x" % p[:3] for p in im.getdata() if p[3] and "%02x%02x%02x" % p[:3] not in allowed}
        if odd:
            raise SystemExit("%s: colours outside the palette: %s" % (name, sorted(odd)))
    print("wrote art/lunar/festival_pot.png, anim/festival_pot.png (4 frames), festival_bell.png")


if __name__ == "__main__":
    main()
