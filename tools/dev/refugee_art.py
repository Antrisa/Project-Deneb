#!/usr/bin/env python3
"""Refugee Night's people (29 Nov): the Halfway's captain and three groups of her passengers, for the West Terminal
scenes (scripts/story_scenes.gd "refugee_night", "refugee_morning"; shown with the cutscene's wsprite step).

Stand-ins in the master palette (tools/dev/prologue_art.py PAL) at the residents' scale: 24 art pixels to a tile,
an adult about 44 tall, shown at two-thirds. Front-facing and still; the scenes slide them. For the art pass, see
docs/ART_FIX_LIST.csv.

  python3 tools/dev/refugee_art.py

Writes art/story/refugee_captain.png (24x48), refugee_family.png (46x48), refugee_pair.png (42x48) and
refugee_elder.png (40x48).
"""
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from prologue_art import PAL  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "art", "story")


def C(name, i, a=255):
    h = PAL[name][i]
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


EDGE = C("ink", 1)


def px(im, x, y, c):
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((int(x), int(y)), c)


def fill(im, x0, y0, x1, y1, c):
    for y in range(int(y0), int(y1) + 1):
        for x in range(int(x0), int(x1) + 1):
            px(im, x, y, c)


def outline(im):
    src = im.copy()
    for y in range(im.height):
        for x in range(im.width):
            if src.getpixel((x, y))[3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < im.width and 0 <= ny < im.height and src.getpixel((nx, ny))[3]:
                    im.putpixel((x, y), EDGE)
                    break


def shade(ramp, x, left, right):
    """Light from the top left: the left third lit, the right third in shadow."""
    t = (x - left) / max(1, right - left)
    return C(ramp, 3 if t < 0.3 else (2 if t < 0.72 else 1))


def oval(im, cx, top, w, h, ramp, lo=None):
    for y in range(top, top + h):
        for x in range(int(cx - w / 2), int(cx + w / 2) + 1):
            dy = (y + 0.5 - top - h / 2) / (h / 2)
            dx = (x + 0.5 - cx) / (w / 2)
            if dx * dx + dy * dy <= 1.0:
                px(im, x, y, shade(ramp, x, cx - w / 2, cx + w / 2))


def eyes(im, cx, y, big=True):
    for ex in (cx - 4, cx + 2):
        fill(im, ex, y, ex + (1 if big else 0), y + 1, C("ink", 0))
        px(im, ex, y, C("cream", 4))


def head(im, cx, top, kind, fur, hair=None, w=14, h=15):
    """A big round head (the residents are drawn this way: head nearly as wide as the body)."""
    if kind == "frog":
        oval(im, cx, top + 3, w + 3, h - 3, fur)
        for ex in (cx - 4, cx + 4):                      # eye bumps on top
            oval(im, ex, top, 6, 6, fur)
            fill(im, ex - 1, top + 2, ex, top + 3, C("ink", 0))
            px(im, ex - 1, top + 2, C("cream", 4))
        for x in range(int(cx - 4), int(cx + 5)):        # the wide mouth
            px(im, x, top + h - 4, C(fur, 0))
        return
    oval(im, cx, top, w, h, fur)
    if kind == "fox":
        for side in (-1, 1):                             # tall pointed ears, pale inside
            for k in range(7):
                span = max(1, 4 - (k * 4) // 6)
                for j in range(span):
                    x = cx + side * (3 + j + (k // 3)) - (1 if side > 0 else 0)
                    px(im, x, top + 2 - k, C(fur, 2 if side < 0 else 1))
            for k in range(1, 4):
                px(im, cx + side * (4 + k // 2) - (1 if side > 0 else 0), top + 1 - k, C("cream", 3))
        oval(im, cx, top + h - 7, 8, 6, "cream")         # muzzle
        px(im, cx - 1, top + h - 6, C("ink", 0))
        px(im, cx, top + h - 6, C("ink", 0))
    if kind == "longear":
        for side in (-1, 1):
            for k in range(6):
                px(im, cx + side * (w // 2 + k) - (1 if side > 0 else 0), top + 6 - k // 2, C(fur, 2 if side < 0 else 1))
                px(im, cx + side * (w // 2 + k) - (1 if side > 0 else 0), top + 7 - k // 2, C(fur, 1))
    if hair:
        for y in range(top, top + 5):
            for x in range(int(cx - w / 2), int(cx + w / 2) + 1):
                if im.getpixel((x, y))[3] and (y < top + 4 or x < cx - 3 or x > cx + 3):
                    px(im, x, y, C(hair, 3 if x < cx - 2 else (2 if x < cx + 3 else 1)))
    eyes(im, cx, top + h // 2 + (1 if kind != "fox" else 0))


def body(im, cx, top, feet, coat, legs="rock", w=14, blanket=None, bundle=None):
    """Shoulders to feet: a coat (or a blanket round the shoulders), legs, boots."""
    hip = feet - 6
    for y in range(top, hip + 1):
        half = w // 2 - (1 if y == top else 0)
        for x in range(cx - half, cx + half):
            px(im, x, y, shade(coat, x, cx - half, cx + half))
    for y in range(top + 2, hip):                        # the arms, a shade darker at each side
        px(im, cx - w // 2 + 1, y, C(coat, 2))
        px(im, cx + w // 2 - 2, y, C(coat, 0))
    for y in range(top + 1, hip - 1):                    # a seam down the front
        px(im, cx, y, C(coat, 1))
    for x in (cx - 4, cx + 1):                           # legs and boots
        fill(im, x, hip + 1, x + 2, feet - 2, C(legs, 2 if x < cx else 1))
        fill(im, x, feet - 1, x + 2, feet, C("ink", 2))
    if blanket:
        for y in range(top - 1, top + (hip - top) * 2 // 3):
            half = w // 2 + 1
            for x in range(cx - half, cx + half):
                if y < top + 1 and abs(x + 0.5 - cx) < 4:
                    continue
                px(im, x, y, shade(blanket, x, cx - half, cx + half))
        for x in range(cx - w // 2, cx + w // 2, 3):      # a woven stripe
            px(im, x, top + 4, C(blanket, 4))
    if bundle:
        bx = cx + w // 2 - 1
        fill(im, bx, top + 4, bx + 5, top + 11, C(bundle, 2))
        fill(im, bx + 3, top + 4, bx + 5, top + 11, C(bundle, 1))
        fill(im, bx, top + 7, bx + 5, top + 7, C("soil", 1))


def person(im, cx, feet, kind, fur, coat, hair=None, child=False, **kw):
    """One person standing, feet on row `feet`. Adults are about 41 tall like the residents; children 30."""
    if child:
        top = feet - 29
        body(im, cx, top + 12, feet, coat, w=11, **kw)
        head(im, cx, top, kind, fur, hair, w=12, h=13)
    else:
        top = feet - 40
        body(im, cx, top + 15, feet, coat, w=14, **kw)
        head(im, cx, top, kind, fur, hair, w=14, h=16)


def captain():
    im = Image.new("RGBA", (24, 48), (0, 0, 0, 0))
    person(im, 12, 45, "fox", "soil", "leaf", legs="rock")
    # the patched flight jacket: a copper shoulder patch, a brass collar, the crew patch on the chest
    fill(im, 6, 23, 8, 25, C("copper", 2))
    fill(im, 9, 21, 15, 21, C("brass", 3))
    fill(im, 13, 25, 15, 27, C("rock", 3))
    px(im, 14, 26, C("leaf", 3))
    outline(im)
    return im


def family():
    im = Image.new("RGBA", (46, 48), (0, 0, 0, 0))
    person(im, 9, 45, "fox", "copper", "teal", blanket="berry")
    person(im, 37, 45, "fox", "copper", "rock")
    person(im, 23, 45, "fox", "copper", "brass", child=True)     # the little one between them
    outline(im)
    return im


def pair():
    im = Image.new("RGBA", (42, 48), (0, 0, 0, 0))
    person(im, 10, 45, "frog", "leaf", "wood", bundle="soil")    # a Moogli, like Bram
    person(im, 31, 45, "longear", "rock", "violet")              # grey and long-eared
    outline(im)
    return im


def elder():
    im = Image.new("RGBA", (40, 48), (0, 0, 0, 0))
    person(im, 11, 45, "human", "skin", "berry", hair="cream", blanket="cream")
    for y in range(26, 46):                                      # her cane
        px(im, 3, y, C("wood", 2))
    px(im, 4, 26, C("wood", 3))
    person(im, 29, 45, "human", "skin2", "teal", hair="soil")
    # the cage of something that chirps
    fill(im, 33, 30, 38, 36, C("brass", 1))
    fill(im, 34, 31, 37, 35, C("ink", 0))
    px(im, 35, 33, C("brass", 4))
    px(im, 36, 33, C("brass", 4))
    outline(im)
    return im


def main():
    os.makedirs(OUT, exist_ok=True)
    allowed = {h for r in PAL.values() for h in r}
    for name, fn in (("refugee_captain", captain), ("refugee_family", family), ("refugee_pair", pair),
                     ("refugee_elder", elder)):
        im = fn()
        odd = {"%02x%02x%02x" % p[:3] for p in list(im.getdata()) if p[3] and "%02x%02x%02x" % p[:3] not in allowed}
        assert not odd, (name, odd)
        im.save(os.path.join(OUT, name + ".png"))
    print("wrote art/story/refugee_captain.png, refugee_family.png, refugee_pair.png, refugee_elder.png")


if __name__ == "__main__":
    main()
