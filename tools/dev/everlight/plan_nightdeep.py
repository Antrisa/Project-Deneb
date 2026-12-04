"""The deep Nightfall sectors (4 Dec): Zachary, "kind of like the caverns we should do like different map sectors you
have to fight through to get to the warden" (a fixed chain of four, ward lamp as the quick way back). Nightfall
Forest is the first; these are the next three, drawn in code as flat-colour plans in Nightfall's palette
(grid.py SECT), 64 x 44 tiles at 10 plan pixels a tile. 45-degree corners only (Zachary's rule: no circles).

    nightfall2  The Hollow Ravines: in from the south, a winding trail between three dark hollows, out east
    nightfall3  The Crystal Seams: in from the west, across seams of warden stone, out north
    nightfall4  The Warden's Approach: in from the south, up a stone causeway between hollows, out north to the
                Warden's Hollow

    python3 tools/dev/everlight/plan_nightdeep.py      (writes plans/Nightfall_*.png), then sec_nightdeep.py
"""
import os
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
TS, W, H = 10, 64, 44
FOREST, NIGHT, STONE, PATH, HOLLOW = (51, 69, 63), (115, 126, 119), (150, 144, 141), (203, 181, 159), (65, 78, 80)


def octagon(d, x0, y0, x1, y1, cut, col):
    a, b, c, e = x0 * TS, y0 * TS, (x1 + 1) * TS, (y1 + 1) * TS
    k = cut * TS
    d.polygon([(a + k, b), (c - k, b), (c, b + k), (c, e - k), (c - k, e), (a + k, e), (a, e - k), (a, b + k)], fill=col)


def trail(d, pts, col=PATH, width=2):
    """A trail `width` tiles wide through tile points (straight or 45-degree legs), drawn as squares per step."""
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        n = max(abs(x1 - x0), abs(y1 - y0))
        for i in range(n + 1):
            x = x0 + (x1 - x0) * i // max(n, 1)
            y = y0 + (y1 - y0) * i // max(n, 1)
            d.rectangle([x * TS, y * TS, (x + width) * TS - 1, (y + width) * TS - 1], fill=col)


def ravines():
    im = Image.new('RGB', (W * TS, H * TS), FOREST); d = ImageDraw.Draw(im)
    octagon(d, 3, 3, 60, 40, 8, NIGHT)
    octagon(d, 6, 10, 20, 26, 4, HOLLOW)          # the west hollow
    octagon(d, 17, 29, 25, 38, 3, HOLLOW)         # by the way in
    octagon(d, 44, 26, 56, 38, 4, HOLLOW)         # the east hollow
    octagon(d, 24, 4, 35, 11, 3, HOLLOW)          # the north hollow
    trail(d, [(30, 44), (30, 34), (40, 24), (40, 14), (42, 12), (64, 12)])
    trail(d, [(40, 20), (34, 20), (30, 16)])      # a dead-end spur to the north hollow's rim
    return im


def seams():
    im = Image.new('RGB', (W * TS, H * TS), FOREST); d = ImageDraw.Draw(im)
    octagon(d, 2, 3, 61, 40, 8, NIGHT)
    # the seams: bands of warden stone running 45 degrees across the floor
    for (x, y) in ((10, 32), (26, 34), (44, 30)):
        d.polygon([(x * TS, y * TS), ((x + 4) * TS, y * TS), ((x + 16) * TS, (y - 12) * TS), ((x + 12) * TS, (y - 12) * TS)],
                  fill=STONE)
    octagon(d, 46, 18, 56, 28, 3, HOLLOW)
    octagon(d, 8, 6, 18, 14, 3, HOLLOW)
    trail(d, [(0, 22), (14, 22), (24, 12), (34, 12), (40, 6), (40, 0)])
    trail(d, [(24, 12), (24, 24), (30, 30), (40, 30)])    # a loop south past the seams, back up to the way out
    trail(d, [(40, 30), (44, 26), (44, 14), (40, 10)])
    return im


def approach():
    im = Image.new('RGB', (W * TS, H * TS), FOREST); d = ImageDraw.Draw(im)
    octagon(d, 4, 2, 59, 41, 8, NIGHT)
    octagon(d, 26, 4, 37, 36, 3, STONE)           # the causeway
    for (x0, y0, x1, y1) in ((8, 8, 20, 18), (8, 24, 20, 34), (43, 8, 55, 18), (43, 24, 55, 34)):
        octagon(d, x0, y0, x1, y1, 3, HOLLOW)
    trail(d, [(31, 44), (31, 0)])
    trail(d, [(31, 21), (24, 21), (22, 19)])      # to the hollows' rims, west and east
    trail(d, [(32, 21), (39, 21), (41, 19)])
    return im


for name, fn in (('Nightfall_Ravines.png', ravines), ('Nightfall_Seams.png', seams), ('Nightfall_Approach.png', approach)):
    fn().save(os.path.join(HERE, 'plans', name))
    print('plans/' + name)
