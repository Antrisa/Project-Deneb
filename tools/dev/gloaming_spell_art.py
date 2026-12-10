"""Backgrounds for The Gloaming Table's spell buttons (10 Dec 2026; Zachary: "we also need background art for the
spells like the patrons to be more exiting and themed to each spell but sdtill being able to read the words").
One 132 x 19 strip per spell, art/arcade/spells/<id>.png, an abstract picture of what the spell does in its own
colour: Flip a card split light and dark, Redraw cards sliding back, Peek an eye's rays, Echo rings fading out,
Nudge chevrons pushing right, Ward a hex shield, Trim slashes, Tithe scattered coins, Glimpse a starburst.
Kept dark (and darkest behind the name, left of the middle) so the white name and the gold count stay easy to read.
Straight edges only. Run from the repo root: python3 -I tools/dev/gloaming_spell_art.py
"""
import os, random
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
W, H = 132, 19
COL = {"flip": "#b995e8", "redraw": "#7fd6b4", "peek": "#8fd0ff", "echo": "#e889b8", "nudge": "#f0a050",
       "ward": "#f0cc60", "trim": "#e0607a", "tithe": "#d8aa3f", "glimpse": "#c0ffb8"}
BASE = (34, 27, 56)


def hexc(c): c = c.lstrip("#"); return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))
def mix(a, b, t): return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


def strip(sid):
    col = hexc(COL[sid])
    im = Image.new("RGB", (W, H), BASE); d = ImageDraw.Draw(im)
    for x in range(W):                                   # a wash of the spell's colour, strongest on the right
        d.line([(x, 0), (x, H)], fill=mix(BASE, col, 0.06 + 0.16 * (x / W) ** 1.5))
    c1, c2, c3 = mix(BASE, col, 0.35), mix(BASE, col, 0.55), mix(BASE, col, 0.8)
    rnd = random.Random(sum(map(ord, sid)))
    if sid == "flip":
        d.polygon([(70, 0), (W, 0), (W, H), (52, H)], fill=mix(BASE, col, 0.28))
        for k in range(5):
            x = 64 + k * 14
            d.polygon([(x, 9), (x + 5, 4), (x + 10, 9), (x + 5, 14)], outline=c2 if k % 2 else c1)
        d.line([(70, 0), (52, H)], fill=c3)
    elif sid == "redraw":
        for k in range(5):
            x = 60 + k * 15
            d.rectangle([x, 3 + (k % 2), x + 9, 16 + (k % 2)], outline=mix(BASE, col, 0.25 + 0.1 * k))
            d.line([(x - 6, 9), (x - 2, 9)], fill=c1); d.line([(x - 4, 7), (x - 2, 9), (x - 4, 11)], fill=c1)
    elif sid == "peek":
        cx, cy = 104, 9
        for k in range(10):
            ang = [(-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, 1), (-1, 1), (1, -1), (-2, -1), (2, 1)][k]
            d.line([(cx, cy), (cx + ang[0] * 40, cy + ang[1] * 12)], fill=c1)
        d.polygon([(cx - 12, cy), (cx, cy - 6), (cx + 12, cy), (cx, cy + 6)], outline=c3, fill=mix(BASE, col, 0.2))
        d.rectangle([cx - 2, cy - 2, cx + 2, cy + 2], fill=c3)
    elif sid == "echo":
        cx, cy = 110, 9
        for k in range(6):
            r = 4 + k * 7
            d.polygon([(cx - r, cy), (cx, cy - r), (cx + r, cy), (cx, cy + r)], outline=mix(BASE, col, 0.75 - 0.11 * k))
    elif sid == "nudge":
        for k in range(7):
            x = 56 + k * 11
            t = 0.2 + 0.09 * k
            d.line([(x, 3), (x + 6, 9), (x, 15)], fill=mix(BASE, col, t), width=2)
    elif sid == "ward":
        for row in range(3):
            for k in range(8):
                x = 58 + k * 10 + (5 if row % 2 else 0); y = row * 7 - 1
                d.polygon([(x, y + 3), (x + 3, y), (x + 7, y), (x + 10, y + 3), (x + 7, y + 6), (x + 3, y + 6)], outline=c1)
        d.polygon([(110, 2), (122, 2), (122, 10), (116, 16), (110, 10)], outline=c3, fill=mix(BASE, col, 0.25))
    elif sid == "trim":
        for k in range(6):
            x = 60 + k * 12
            d.line([(x, H), (x + 12, 0)], fill=c2 if k % 2 else c1)
        d.line([(98, H), (112, 0)], fill=c3, width=2)
    elif sid == "tithe":
        for k in range(14):
            x, y = rnd.randint(56, W - 6), rnd.randint(1, H - 5)
            d.polygon([(x, y + 2), (x + 2, y), (x + 4, y + 2), (x + 2, y + 4)], fill=c3 if k % 3 == 0 else c1)
        for k in range(4):
            d.rectangle([112, 14 - k * 3, 122, 15 - k * 3], fill=c2); d.line([(112, 14 - k * 3), (122, 14 - k * 3)], fill=c3)
    elif sid == "glimpse":
        cx, cy = 108, 9
        for k in range(16):
            dx, dy = [(1, 0), (2, 1), (1, 1), (1, 2), (0, 1), (-1, 2), (-1, 1), (-2, 1), (-1, 0), (-2, -1), (-1, -1), (-1, -2), (0, -1), (1, -2), (1, -1), (2, -1)][k]
            d.line([(cx, cy), (cx + dx * 14, cy + dy * 7)], fill=c2 if k % 2 == 0 else c1)
        d.polygon([(cx, cy - 5), (cx + 2, cy - 2), (cx + 5, cy), (cx + 2, cy + 2), (cx, cy + 5), (cx - 2, cy + 2), (cx - 5, cy), (cx - 2, cy - 2)], fill=c3)
    # a few motes, and keep the left (under the name) darkest
    for k in range(6):
        x, y = rnd.randint(50, W - 2), rnd.randint(1, H - 2)
        d.point((x, y), fill=mix(BASE, (255, 255, 255), 0.5))
    px = im.load()
    for x in range(W):
        f = 0.45 + 0.55 * min(1.0, max(0.0, (x - 18) / 60.0)) if x < 78 else (0.6 if x >= W - 14 else 1.0)   # (and under the count)
        for y in range(H):
            px[x, y] = mix(BASE, px[x, y], f)
    return im


if __name__ == "__main__":
    for sid in COL:
        strip(sid).save(os.path.join(ROOT, "art", "arcade", "spells", sid + ".png"))
    print(len(COL), "spell strips")
