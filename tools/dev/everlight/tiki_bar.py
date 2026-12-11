"""Moro's stream bar as an open tiki bar (11 Dec 2026).

Zachary: "moros bar needs some work as it like a building facade now, but like we need it to be a tiki bar or something
that he can actually stand behind, made a la Pierre's stands on the holidays in stardew but a little bigger". Our own
design, not traced: a thatched straw roof on four bamboo posts, a back shelf of bottles and coconut cups, and a
bamboo-fronted counter that Moro stands behind.

Three rows, 7 tiles wide:
    back row     the shelf (solid), painted into the map with the roof (sec_village_b.py); its foot is this row's bottom
    middle row   where Moro stands, between the shelf and the counter (open at both ends, so he can walk in)
    counter row  the counter and the two front posts: a prop, art/lunar/tiki_counter.png, drawn by the game in depth
                 order, so it covers Moro's legs when he stands behind it and you stand in front of it
Geometry (art px, 24 a tile): the roof's front eave ends 32 px above the back row's foot, above Moro's head (24 px above
it); the counter's top is 44 px above its own foot, at Moro's waist; the front posts reach up to the eave.

    python3 tools/dev/everlight/tiki_bar.py      (writes art/lunar/tiki_counter.png; the back is drawn by the painter)
"""
import os, sys, random
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import numpy as np
from creatures3 import Spr, P, R
from buildings2 import tex, pat_flat, WOOD, DARKWOOD, CLOTH_RED, CLOTH_TEAL, CLOTH_CREAM, METAL
from buildings3 import bevel, outline_box, lantern, pat_planks2
from village import STRAW

T = 24
W_TILES = 7
BAMBOO = [(70, 58, 26), (128, 112, 48), (176, 160, 76), (214, 200, 112), (240, 232, 160)]
COCO = [(48, 30, 20), (96, 62, 38), (132, 92, 56), (170, 128, 82), (206, 168, 112)]
BOTTLES = [(80, 150, 176), (214, 120, 60), (232, 210, 120), (150, 90, 150), (120, 176, 80), (230, 90, 90)]
LEAF = [(18, 44, 34), (36, 92, 52), (78, 142, 64), (130, 182, 86), (176, 214, 120)]


def bamboo(s, x, y0, y1, w=6):
    """An upright bamboo pole with its joints every 14 px."""
    tex(s, BAMBOO, R(x, y0, x + w - 1, y1), pat_flat(2), k=2)
    s.rect(x + 1, y0, x + 1, y1, BAMBOO[4])
    s.rect(x + w - 2, y0, x + w - 2, y1, BAMBOO[1])
    for y in range(y1 - 6, y0 + 2, -14):
        s.rect(x, y, x + w - 1, y, BAMBOO[0]); s.rect(x, y + 1, x + w - 1, y + 1, BAMBOO[3])


def thatch(s, x0, x1, y0, y1, seed=3):
    """A straw roof seen from the front and above: a sloped field of straw in rows of hanging tufts, its front edge
    ragged in short straight steps, with a ridge pole along the top."""
    rnd = random.Random(seed)
    tex(s, STRAW, P([(x0 + 10, y0), (x1 - 10, y0), (x1, y1 - 6), (x0, y1 - 6)]), pat_flat(2), k=2)
    for row, y in enumerate(range(y0 + 4, y1 - 4, 7)):
        off = (row % 2) * 4
        for x in range(x0 + 2 + off, x1 - 2, 8):
            ln = rnd.randint(5, 8)
            s.rect(x, y, x, y + ln, STRAW[1]); s.rect(x + 1, y, x + 1, y + ln - 2, STRAW[3])
            s.px([(x + 2, y + 1)], STRAW[4])
    # the eave: tufts hanging over the front edge in short steps
    x = x0
    while x < x1:
        w = rnd.randint(4, 7); h = rnd.choice((4, 6, 8))
        s.rect(x, y1 - 7, min(x1, x + w), y1 - 7 + h, STRAW[2])
        s.rect(x, y1 - 7, x, y1 - 7 + h, STRAW[3]); s.rect(min(x1, x + w), y1 - 7, min(x1, x + w), y1 - 7 + h, STRAW[1])
        s.rect(x, y1 - 7 + h, min(x1, x + w), y1 - 7 + h, STRAW[0])
        x += w + 1
    tex(s, BAMBOO, R(x0 + 12, y0 - 3, x1 - 12, y0 + 1), pat_flat(3), k=1)        # ridge pole
    ym = (y0 + y1) // 2                                                           # a lashing pole across the middle
    tex(s, BAMBOO, R(x0 + 6, ym, x1 - 6, ym + 3), pat_flat(2), k=1)
    for x in range(x0 + 14, x1 - 10, 22):
        s.rect(x, ym - 1, x + 2, ym + 4, COCO[1])
    # the far side of the roof is in shade (light from the upper left)
    sub = s.a[y0:y1, (x0 + x1) // 2 + 20:x1 + 1]
    m = sub[..., 3] > 0
    sub[m, :3] = (sub[m, :3] * 0.86).astype(np.uint8)
    # palm fronds laid over the roof's corners
    for fx, d in ((x0 + 14, 1), (x1 - 14, -1)):
        for i in range(26):
            yy = y0 + 2 + i // 2
            s.rect(fx + d * i, yy, fx + d * i, yy + 1, LEAF[2 if i % 4 else 1])
            if i % 3 == 0:
                s.rect(fx + d * i, yy + 2, fx + d * i, yy + 6, LEAF[1]); s.px([(fx + d * i + d, yy + 3)], LEAF[3])


def back():
    """The roof, the two back posts and the bottle shelf. Foot = the bottom of the image = the back row's foot."""
    w = W_TILES * T + 16
    H = 110
    s = Spr(w, H)
    foot = H
    eave = foot - 32
    rnd = random.Random(21)
    # back wall of woven matting between the back posts, and the shelf in front of it
    tex(s, BAMBOO, R(12, eave - 34, w - 13, foot - 2), lambda Y, X: 2 + ((Y // 3 + X // 3) % 2), k=2)
    for x in (8, w - 14):
        bamboo(s, x, eave - 40, foot - 1)
    for sy in (foot - 30, foot - 14):                                             # two shelves of bottles and cups
        bevel(s, 14, sy, w - 15, sy + 3, WOOD, True); outline_box(s, 14, sy, w - 15, sy + 3, DARKWOOD[0])
        x = 18
        while x < w - 22:
            if rnd.random() < 0.25:                                               # a coconut cup with a straw
                tex(s, COCO, P([(x, sy - 7), (x + 7, sy - 7), (x + 8, sy - 3), (x + 6, sy), (x + 1, sy), (x - 1, sy - 3)]), pat_flat(2), k=2)
                s.rect(x + 5, sy - 12, x + 5, sy - 7, CLOTH_RED[3])
                x += 11
            else:
                c = rnd.choice(BOTTLES); h = rnd.randint(8, 12)
                s.rect(x, sy - h, x + 3, sy - 1, c); s.rect(x + 3, sy - h, x + 3, sy - 1, tuple(int(v * 0.7) for v in c))
                s.rect(x + 1, sy - h - 3, x + 2, sy - h - 1, (90, 70, 60)); s.px([(x, sy - h)], (255, 255, 240))
                x += 6
    # a carved fish sign hanging from the eave, the bar's mark
    thatch(s, 0, w - 1, 4, eave + 4)
    sx = w // 2
    s.rect(sx - 10, eave - 2, sx - 10, eave + 2, DARKWOOD[1]); s.rect(sx + 10, eave - 2, sx + 10, eave + 2, DARKWOOD[1])
    bevel(s, sx - 16, eave + 2, sx + 16, eave + 12, WOOD, True); outline_box(s, sx - 16, eave + 2, sx + 16, eave + 12, DARKWOOD[0])
    tex(s, CLOTH_TEAL, P([(sx - 10, eave + 7), (sx - 3, eave + 4), (sx + 7, eave + 4), (sx + 10, eave + 7), (sx + 7, eave + 10), (sx - 3, eave + 10)]), pat_flat(3), k=1)
    tex(s, CLOTH_TEAL, P([(sx + 10, eave + 7), (sx + 14, eave + 4), (sx + 14, eave + 10)]), pat_flat(2), k=1)
    s.px([(sx - 7, eave + 6)], (255, 255, 255))
    # lanterns hanging under the eave at each end
    lantern(s, 18, eave + 6); lantern(s, w - 26, eave + 6)
    return s.image()


def counter():
    """The counter row: a bamboo-fronted counter with a plank top, the two front posts up to the eave, a tiki torch
    stand of cups and a pineapple on top. Foot = bottom of the image; 7 tiles wide."""
    w = W_TILES * T
    H = 84                                        # the posts reach from the counter's foot up to the roof's eave
    s = Spr(w, H)
    foot = H - 1
    top = foot - 30                               # waist-high, so Moro shows from the waist up behind it
    for x in (2, w - 9):
        bamboo(s, x, 0, foot, 7)
    # the counter front: upright bamboo canes
    for x in range(12, w - 14, 7):
        bamboo(s, x, top + 8, foot - 1, 6)
    s.rect(12, foot - 4, w - 14, foot - 1, BAMBOO[0])
    # a band of red cloth with a pattern of white diamonds along the top of the front
    tex(s, CLOTH_RED, R(10, top + 8, w - 12, top + 15), pat_flat(2), k=1)
    for x in range(14, w - 14, 10):
        s.px([(x + 2, top + 10), (x + 1, top + 11), (x + 3, top + 11), (x + 2, top + 12)], CLOTH_CREAM[4])
    # the plank top, seen from above
    tex(s, WOOD, R(8, top, w - 10, top + 7), pat_planks2(3, 7), k=2)
    s.rect(8, top, w - 10, top, WOOD[4])
    # on the counter: coconut cups, a pineapple, a bell
    rnd = random.Random(5)
    for x in (30, 62, 118):
        tex(s, COCO, P([(x, top - 6), (x + 7, top - 6), (x + 8, top - 2), (x + 6, top + 1), (x + 1, top + 1), (x - 1, top - 2)]), pat_flat(2), k=2)
        s.rect(x + 5, top - 11, x + 5, top - 6, rnd.choice((CLOTH_RED[3], CLOTH_TEAL[3])))
    px = 90
    tex(s, STRAW, P([(px, top - 9), (px + 8, top - 9), (px + 9, top - 2), (px + 7, top + 1), (px + 1, top + 1), (px - 1, top - 2)]), lambda Y, X: 2 + ((Y // 2 + X // 2) % 2), k=2)
    for i, (dx, h) in enumerate(((1, 6), (4, 9), (7, 6))):
        tex(s, LEAF, P([(px + dx - 1, top - 9), (px + dx + 1, top - 9 - h), (px + dx + 2, top - 9)]), pat_flat(3), k=1)
    s.rect(w - 34, top - 4, w - 26, top - 1, METAL[2]); s.rect(w - 31, top - 7, w - 29, top - 5, METAL[3])
    return s.image()


def save():
    root = os.path.abspath(os.path.join(HERE, '..', '..', '..'))
    counter().save(os.path.join(root, 'art', 'lunar', 'tiki_counter.png'))


if __name__ == '__main__':
    save()
    from PIL import Image
    b, c = back(), counter()
    # a preview: the back on its row, Moro's row, the counter row in front
    pv = Image.new('RGBA', (b.width + 20, 260), (80, 120, 70, 255))
    bf = 140
    pv.alpha_composite(b, (10, bf - b.height))
    pv.alpha_composite(c, (18, bf + 48 - c.height))
    pv.resize((pv.width * 3, pv.height * 3), Image.NEAREST).save('/tmp/tiki_preview.png')
