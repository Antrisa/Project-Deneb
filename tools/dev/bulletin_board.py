#!/usr/bin/env python3
"""Draws the notice-board screen's art (scripts/board_view.gd) into art/board/. Run from the project folder.
Pixel art at half the page's size: the screen shows it at 2x. Deterministic, so re-running changes nothing."""
import random
from pathlib import Path
from PIL import Image, ImageDraw

OUT = Path("art/board")
OUT.mkdir(parents=True, exist_ok=True)
rng = random.Random(24)


def mix(a, b, t):
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


def board(name, w, h, wood, cork):
    """A cork board in a wooden frame, lit from the top left like the rest of the interface."""
    img = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(img)
    dark, lit = mix(wood, (40, 22, 34), .55), mix(wood, (255, 232, 190), .35)
    d.rectangle((0, 0, w - 1, h - 1), fill=dark)
    d.rectangle((1, 1, w - 2, h - 2), fill=wood)
    d.line((1, 1, w - 2, 1), fill=lit)
    d.line((1, 1, 1, h - 2), fill=lit)
    f = 8
    for _ in range(170):                       # grain, along each rail
        c = mix(wood, dark if rng.random() < .6 else lit, .3)
        n = rng.randint(5, 22)
        if rng.random() < .65:
            x, y = rng.randint(3, w - 26), rng.choice([rng.randint(3, f - 2), rng.randint(h - f + 1, h - 4)])
            d.line((x, y, x + n, y), fill=c)
        else:
            x, y = rng.choice([rng.randint(3, f - 2), rng.randint(w - f + 1, w - 4)]), rng.randint(f, h - f - 22)
            d.line((x, y, x, y + n), fill=c)
    d.rectangle((f - 1, f - 1, w - f, h - f), fill=dark)
    d.rectangle((f, f, w - f - 1, h - f - 1), fill=cork)
    px = img.load()
    for y in range(f, h - f):
        for x in range(f, w - f):
            r = rng.random()
            if r < .10:
                px[x, y] = mix(cork, (70, 38, 30), .28) + (255,)
            elif r < .19:
                px[x, y] = mix(cork, (255, 226, 170), .28) + (255,)
            elif r < .205:
                px[x, y] = mix(cork, (60, 30, 28), .5) + (255,)
    shadow = mix(cork, (52, 26, 40), .45)
    for i, t in enumerate((1, .6, .3)):        # the frame's shadow on the cork
        d.line((f + i, f + i, w - f - 1, f + i), fill=mix(cork, shadow, t))
        d.line((f + i, f + i, f + i, h - f - 1), fill=mix(cork, shadow, t))
    for x, y in ((3, 3), (w - 6, 3), (3, h - 6), (w - 6, h - 6)):
        d.rectangle((x, y, x + 2, y + 2), fill=(206, 160, 86))
        d.point((x, y), fill=(250, 222, 150))
        d.point((x + 2, y + 2), fill=(120, 80, 48))
    img.save(OUT / f"{name}.png")


def paper(name, w, h, col, lines=False, torn=False):
    """A sheet with its own soft shadow (2 pixels right and down), an uneven foot and a turned corner."""
    img = Image.new("RGBA", (w + 3, h + 3))
    d = ImageDraw.Draw(img)
    foot, dip = [], 1
    for _ in range(w):                         # a torn foot wanders up and down a pixel or two
        if torn and rng.random() < .3:
            dip = max(0, min(3, dip + rng.choice([-1, 1])))
        foot.append(h - 1 - (dip if torn else 0))
    for x in range(w):
        d.line((x + 2, 3, x + 2, foot[x] + 3), fill=(52, 26, 40, 90))
    edge, hi, lo = mix(col, (96, 58, 50), .5), mix(col, (255, 255, 255), .5), mix(col, (150, 104, 80), .25)
    for x in range(w):
        d.line((x, 0, x, foot[x]), fill=col)
        d.point((x, foot[x]), fill=edge)
        d.point((x, foot[x] - 1), fill=lo)
    d.line((0, 0, w - 1, 0), fill=hi)
    d.line((0, 0, 0, foot[0]), fill=hi)
    d.line((w - 1, 0, w - 1, foot[-1]), fill=edge)
    if lines:
        for y in range(16, h - 4, 7):
            d.line((4, y, w - 5, y), fill=mix(col, (120, 150, 170), .22))
    if not torn:
        c = 7
        for i in range(c):                     # the corner, folded up
            d.line((w - c + i, h - 1 - i, w - 1, h - 1 - i), fill=(0, 0, 0, 0))
            d.line((w - c, h - c + i, w - c + (c - 1 - i), h - c + i), fill=lo)
            d.point((w - 1 - i, h - c + i), fill=edge)
    img.save(OUT / f"{name}.png")


def pins():
    img = Image.new("RGBA", (9 * 5, 11))
    d = ImageDraw.Draw(img)
    for i, c in enumerate([(196, 70, 58), (74, 138, 142), (222, 164, 62), (110, 150, 92), (142, 96, 158)]):
        x = i * 9
        d.rectangle((x + 4, 7, x + 7, 8), fill=(52, 26, 40, 90))
        d.rectangle((x + 1, 1, x + 6, 6), fill=mix(c, (40, 20, 34), .5))
        d.rectangle((x + 2, 1, x + 5, 6), fill=c)
        d.rectangle((x + 1, 2, x + 6, 5), fill=c)
        d.rectangle((x + 2, 2, x + 3, 3), fill=mix(c, (255, 255, 255), .65))
        d.line((x + 2, 6, x + 5, 6), fill=mix(c, (40, 20, 34), .4))
    img.save(OUT / "pins.png")


board("town", 372, 208, (150, 88, 58), (202, 152, 104))
board("village", 372, 208, (98, 78, 104), (178, 146, 122))
for i, tint in enumerate([(252, 244, 220), (250, 230, 176), (222, 236, 224), (246, 216, 200)]):
    paper(f"note_{i}", 76, 78, tint, lines=i % 2 == 0, torn=i % 2 == 1)
paper("order", 90, 160, (253, 246, 226))
paper("sheet", 226, 152, (253, 247, 230))
pins()
