"""Everlight Falls as a village (4 Dec 2026). Zachary: "better, it just doesnt look quite like a villige yet just a
couple of houses".

Seven settlers in six homes, spread over a big valley, read as a few houses in a field. A village has a middle and
things people share and make. This adds, drawn in the same style as the homes (buildings3.py):

    the meeting hall, on a packed-earth green round the campfire, with the village well
    the storehouse and the hen house beside the village garden (fenced, in rows, with a scarecrow)
    Moro's smokehouse by the stream
    three empty cottages, built for settlers the storm kept away (the west, east and lane cottages)
    kitchen gardens, fences, lamp posts along the lanes, signposts at the forks, a washing line, a cart, a woodpile,
    barrels and crates, benches and planters

Buildings go through sec_everlight.put (their footprints become solid in tools/everlight.py, like the homes). The
smaller things are listed in SOLID (written to tidelight_solid.json): each is solid on its tiles, and some can be
looked at. Everything is straight-edged or at 45 degrees, nothing round.
"""
import random
import numpy as np
from PIL import Image
from scipy import ndimage as nd
from creatures3 import Spr, P, R
import buildings3 as B3
from buildings2 import (tex, pat_flat, ROOF_RED, ROOF_SLATE, ROOF_TEAL, ROOF_TURF, WALL_SAGE, WALL_BLUE, WALL_CREAM,
                        WOOD, DARKWOOD, LOGS, STONE, METAL, GLASS, SHUT_GREEN, SHUT_RED, SHUT_BLUE, CLOTH_RED,
                        CLOTH_TEAL, CLOTH_CREAM, LEAF, FLOWERS)
from buildings3 import bevel, outline_box, darken, post, lantern, barrel, crate, pat_planks2, pat_stones2, pat_boards2

T = 24
STRAW = [(92, 64, 30), (150, 112, 50), (196, 158, 74), (226, 196, 110), (246, 230, 160)]
SOIL = [(46, 28, 24), (72, 46, 34), (98, 66, 44), (126, 88, 58)]


# ------------------------------------------------------------------ buildings
def meeting_hall():
    """The meeting hall: the longest house in the village, cream boards under slate, two dormers, a deep porch with
    the settlers' pennants strung along it and a carved board over the door."""
    def ex(g):
        s, cx = g['s'], g['cx']
        y = g['gy0'] + 3
        s.rect(g['Lo'] + 4, y, g['Ro'] - 4, y, DARKWOOD[1])
        cols = [CLOTH_RED, CLOTH_TEAL, CLOTH_CREAM, SHUT_GREEN, SHUT_BLUE]
        for i, x in enumerate(range(g['Lo'] + 8, g['Ro'] - 10, 10)):
            if abs(x + 3 - cx) < 18:
                continue
            c = cols[i % len(cols)]
            tex(s, c, P([(x, y + 1), (x + 7, y + 1), (x + 3, y + 5)]), pat_flat(3), k=1)
        bevel(s, cx - 22, g['gy1'] - 47, cx + 21, g['gy1'] - 40, WOOD, True)
        outline_box(s, cx - 22, g['gy1'] - 47, cx + 21, g['gy1'] - 40, DARKWOOD[0])
        for x in range(cx - 18, cx + 18, 5):                  # carved marks on the board
            s.rect(x, g['gy1'] - 45, x + 2, g['gy1'] - 44, DARKWOOD[1])
        for x in (g['Lo'] + 6, g['Ro'] - 30):
            B3.planter(s, x, g['base_y'] - 6, 22, g['rnd'])
    return B3.cottage(240, WALL_CREAM, 'cream', ROOF_SLATE, SHUT_BLUE, porch=True, chimney='left', big_chimney=True,
                      seed=31, extras=ex, dress_kw=dict(ivy_side='right', mail=False, side_bushes=False, seed=31),
                      dormers=2)[0]


def storehouse():
    """The storehouse: sage boards under a turf roof, no chimney, wide double doors, sacks and barrels outside."""
    def ex(g):
        s, cx, gy1 = g['s'], g['cx'], g['gy1']
        x0, x1, y0 = cx - 20, cx + 19, gy1 - 38
        outline_box(s, x0 - 3, y0 - 3, x1 + 3, gy1, DARKWOOD[0])
        bevel(s, x0 - 3, y0 - 3, x1 + 3, gy1, DARKWOOD, True)
        tex(s, WOOD, R(x0, y0, x1, gy1), pat_boards2(5, 3), k=2)
        s.rect(cx, y0, cx, gy1, DARKWOOD[0])
        for lx in (x0, cx + 1):                              # Z-braces at 45 degrees
            for yy in (y0 + 3, gy1 - 5):
                s.rect(lx + 1, yy, lx + 18, yy + 1, DARKWOOD[1])
            for k in range(0, 17):
                s.px([(lx + 1 + k, gy1 - 5 - k), (lx + 2 + k, gy1 - 5 - k)], DARKWOOD[1])
        for i, x in enumerate((g['Lo'] + 8, g['Lo'] + 22)):  # sacks
            yb = g['base_y'] - 4
            tex(s, CLOTH_CREAM, P([(x + 2, yb - 14), (x + 10, yb - 14), (x + 13, yb - 10), (x + 13, yb), (x, yb), (x, yb - 10)]),
                pat_flat(2), k=3)
            s.rect(x + 4, yb - 16, x + 8, yb - 14, CLOTH_CREAM[1])
        barrel(s, g['Ro'] - 22, g['base_y'] - 24)
        crate(s, g['Ro'] - 44, g['base_y'] - 16, 16)
    return B3.cottage(168, WALL_SAGE, 'boards', ROOF_TURF, SHUT_GREEN, porch=False, chimney=None, upper_windows=1,
                      seed=32, extras=ex, dress_kw=dict(ivy_side=None, side_bushes=False, mail=False, seed=32),
                      dormers=0)[0]


def smokehouse():
    """Moro's smokehouse: a low log house with a big stone chimney, and a rack of fish drying beside it."""
    def ex(g):
        s = g['s']
        rx, yb = g['Ro'] - 30, g['base_y'] - 4
        for x in (rx, rx + 24):
            s.rect(x, yb - 34, x + 2, yb, DARKWOOD[2]); s.rect(x, yb - 34, x, yb, DARKWOOD[3])
        s.rect(rx - 2, yb - 36, rx + 28, yb - 34, DARKWOOD[1]); s.rect(rx - 2, yb - 36, rx + 28, yb - 36, DARKWOOD[3])
        for i, x in enumerate(range(rx + 4, rx + 24, 5)):    # fish hung by the tail: diamonds and a forked tail
            c = [(176, 186, 196), (214, 140, 80), (150, 160, 176)][i % 3]
            y = yb - 32
            s.px([(x + 1, y), (x, y + 1), (x + 2, y + 1)], DARKWOOD[1])
            tex(s, [tuple(min(255, int(v * f)) for v in c) for f in (0.35, 0.6, 1.0, 1.15, 1.3)],
                P([(x + 1, y + 2), (x + 3, y + 5), (x + 1, y + 11), (x - 1, y + 5)]), pat_flat(2), k=1)
    return B3.cottage(144, LOGS, 'logs', ROOF_SLATE, SHUT_RED, porch=False, chimney='right', big_chimney=True,
                      upper_windows=0, seed=33, extras=ex,
                      dress_kw=dict(ivy_side=None, side_bushes=False, mail=False, seed=33), dormers=0)[0]


def cottage_north():
    return B3.cottage(168, WALL_CREAM, 'cream', ROOF_TEAL, SHUT_BLUE, porch=True, chimney='left', seed=21,
                      dress_kw=dict(ivy_side='left', mail=True, seed=21), dormers=1)[0]


def cottage_east():
    return B3.cottage(168, WALL_SAGE, 'boards', ROOF_RED, SHUT_GREEN, porch=False, chimney='right', seed=22,
                      dress_kw=dict(ivy_side='right', mail=True, seed=22), dormers=1)[0]


def cottage_lane():
    return B3.cottage(168, WALL_BLUE, 'boards', ROOF_SLATE, SHUT_RED, porch=True, chimney='right', seed=23,
                      dress_kw=dict(ivy_side=None, mail=True, seed=23), dormers=0, upper_windows=1)[0]


def hen_house():
    """A little hen house on a stone footing: a shingle roof, a board wall, a pop-hole with its ramp."""
    s = Spr(84, 72)
    tex(s, ROOF_RED, P([(7, 10), (76, 10), (81, 34), (2, 34)]), B3.pat_shingles2(9, 6, 4), k=3)
    B3.eave(s, 1, 82, 34, ROOF_RED, thick=3, under=4)
    tex(s, WOOD, R(6, 39, 77, 60), pat_boards2(6, 5), k=3)
    B3.shade_band(s, 6, 77, 39, 6, 0.45)
    outline_box(s, 27, 49, 37, 60, DARKWOOD[0]); s.rect(27, 49, 37, 60, (30, 20, 22))
    for k in range(9):                                      # the ramp, at 45 degrees, with cleats
        s.rect(34 + k, 61 + k // 2, 36 + k, 61 + k // 2, WOOD[2 if k % 3 else 3])
    B3.window(s, 50, 43, 16, 11, None, box=False)
    tex(s, STONE, R(4, 61, 79, 66), pat_stones2(5), k=2)
    for x, y in ((12, 54), (66, 56)):                       # straw poking out
        s.px([(x, y), (x + 1, y - 1), (x + 2, y)], STRAW[3])
    return s.image()


def garden_shed():
    """The community gardens' shed: teal boards under a mossy roof, tools by the door, a water barrel."""
    s = Spr(84, 72)
    tex(s, ROOF_TURF, P([(7, 10), (76, 10), (81, 34), (2, 34)]), B3.pat_shingles2(9, 6, 7), k=3)
    B3.eave(s, 1, 82, 34, ROOF_TURF, thick=3, under=4)
    tex(s, WALL_SAGE, R(6, 39, 77, 60), pat_boards2(6, 8), k=3)
    B3.shade_band(s, 6, 77, 39, 6, 0.45)
    outline_box(s, 32, 43, 47, 60, DARKWOOD[0])                      # the door: boards and a Z-brace
    tex(s, WOOD, R(32, 43, 47, 60), pat_boards2(4), k=2)
    for k in range(13):
        s.px([(33 + k, 58 - k)], DARKWOOD[1])
    s.rect(33, 46, 46, 46, DARKWOOD[1]); s.rect(33, 57, 46, 57, DARKWOOD[1]); s.px([(44, 52)], (230, 200, 120))
    for i, x in enumerate((14, 19, 24)):                    # a rake, a hoe and a spade against the wall
        s.rect(x, 41, x, 59, DARKWOOD[3])
        s.rect(x - 2, 41, x + 2, 42, METAL[2 + i % 2])
    barrel(s, 58, 46)
    tex(s, STONE, R(4, 61, 79, 66), pat_stones2(8), k=2)
    return s.image()


def well():
    """The village well: a square stone well with a lit rim and dark water, two posts, a winch and a bucket, under a
    small gable roof with 45-degree slopes."""
    s = Spr(48, 76)
    tex(s, STONE, R(4, 60, 43, 73), pat_stones2(9), k=3)               # the front face
    tex(s, STONE, R(4, 47, 43, 59), pat_flat(3), k=2)                  # the rim, seen from above
    s.rect(4, 47, 43, 47, STONE[4])
    s.rect(9, 50, 38, 56, (18, 26, 40)); s.rect(10, 51, 37, 55, (28, 44, 66)); s.px([(14, 52), (15, 52), (30, 54)], (120, 160, 200))
    post(s, 6, 20, 52, 4); post(s, 38, 20, 52, 4)
    bevel(s, 9, 26, 38, 28, DARKWOOD, True); outline_box(s, 9, 26, 38, 28, DARKWOOD[0])     # the winch
    s.rect(22, 29, 22, 42, (200, 176, 130))
    tex(s, WOOD, P([(18, 42), (27, 42), (26, 49), (19, 49)]), pat_boards2(3), k=2)
    s.rect(18, 44, 27, 44, METAL[2])
    tex(s, ROOF_SLATE, P([(24, 2), (46, 22), (40, 22), (24, 7), (8, 22), (2, 22)]), B3.pat_shingles2(6, 5, 2), k=2)
    tex(s, WOOD, P([(24, 8), (38, 21), (10, 21)]), pat_boards2(4), k=2)
    s.rect(2, 22, 46, 23, ROOF_SLATE[0])
    return s.image()


# ------------------------------------------------------------------ small pieces (each one tile or two)
def lamp_post():
    """A duskwood post with an arm and a hanging lantern. Returns the image and where its light is (from the foot)."""
    s = Spr(28, 60)
    tex(s, STONE, R(5, 52, 14, 58), pat_flat(3), k=2)
    post(s, 8, 10, 52, 4)
    bevel(s, 8, 8, 21, 10, DARKWOOD, True); outline_box(s, 8, 8, 21, 10, DARKWOOD[0])
    lantern(s, 16, 15)
    return s.image(), (6, -40)


def signpost(boards):
    """A signpost: boards pointing 'l' or 'r', arrow-ended at 45 degrees, with carved writing."""
    s = Spr(44, 54)
    post(s, 20, 6, 51, 4)
    for i, d in enumerate(boards):
        y = 9 + i * 11
        if d == 'r':
            shp = P([(14, y), (35, y), (39, y + 4), (35, y + 8), (14, y + 8)])
            xs = range(17, 33, 3)
        else:
            shp = P([(8, y), (29, y), (29, y + 8), (8, y + 8), (4, y + 4)])
            xs = range(11, 27, 3)
        tex(s, WOOD, shp, pat_flat(3), k=2)
        for x in xs:
            s.rect(x, y + 3, x + 1, y + 4, DARKWOOD[1])
    return s.image()


def fence_h(end=False):
    """One tile of rail fence running across the view: a post at its left (and its right, at the end of a run)."""
    s = Spr(26, 26)
    for yy in (9, 16):
        s.rect(1, yy, 25, yy, WOOD[3]); s.rect(1, yy + 1, 25, yy + 1, WOOD[2]); s.rect(1, yy + 2, 25, yy + 2, DARKWOOD[1])
    post(s, 1, 4, 22, 4)
    if end:
        post(s, 21, 4, 22, 4)
    return s.image()


def fence_v():
    """One tile of a fence running up the view: its post, and the two rails going back to the post behind it."""
    s = Spr(12, 34)
    for x in (3, 7):
        s.rect(x, 0, x, 16, WOOD[3]); s.rect(x + 1, 0, x + 1, 16, DARKWOOD[1])
    post(s, 3, 12, 31, 4)
    return s.image()


def gate():
    """A closed gate: two posts and a braced board door between them, across the view."""
    s = Spr(26, 26)
    tex(s, WOOD, R(5, 7, 21, 20), pat_boards2(3), k=2)
    for k in range(13):
        s.px([(6 + k, 19 - k)], DARKWOOD[1])
    post(s, 1, 4, 22, 4); post(s, 21, 4, 22, 4)
    return s.image()


def washing_line(tiles=4, seed=0):
    """Two T-posts and a sagging line of washing (the sag in straight steps)."""
    rnd = random.Random(seed)
    W = tiles * T
    s = Spr(W, 52)
    for x in (3, W - 7):
        post(s, x, 10, 49, 4)
        bevel(s, x - 4, 8, x + 7, 10, DARKWOOD, True)
    def line_y(x):
        t = (x - 6) / max(1, (W - 12))
        return 12 + int(6 * (1 - abs(2 * t - 1)))
    for x in range(6, W - 6):
        s.px([(x, line_y(x))], (210, 200, 180))
    x = 12
    cols = [CLOTH_RED, CLOTH_CREAM, CLOTH_TEAL, SHUT_BLUE, CLOTH_CREAM]
    while x < W - 22:
        c = rnd.choice(cols); w = rnd.choice((10, 12, 14)); y = line_y(x + w // 2) + 1
        if rnd.random() < 0.5:     # a shirt: body and short sleeves at 45 degrees
            tex(s, c, P([(x, y), (x + w, y), (x + w + 3, y + 3), (x + w, y + 5), (x + w, y + 16), (x, y + 16), (x, y + 5), (x - 3, y + 3)]),
                pat_flat(2), k=2)
        else:                      # a sheet or towel
            tex(s, c, R(x, y, x + w, y + 14), pat_flat(2), k=2)
            s.rect(x, y + 11, x + w, y + 11, c[1])
        s.px([(x + 1, y - 1), (x + w - 1, y - 1)], DARKWOOD[1])
        x += w + rnd.randint(4, 7)
    return s.image()


def cart():
    """A hand cart loaded with logs, on octagonal wheels, handles to the left."""
    s = Spr(58, 38)
    tex(s, WOOD, R(14, 12, 54, 26), pat_planks2(4), k=3)
    for i in range(4):
        x = 18 + i * 9
        tex(s, LOGS, P([(x + 2, 4), (x + 6, 4), (x + 8, 6), (x + 8, 10), (x + 6, 12), (x + 2, 12), (x, 10), (x, 6)]), pat_flat(3), k=2)
        s.px([(x + 4, 8)], LOGS[1])
    s.rect(1, 20, 14, 21, DARKWOOD[2]); s.rect(1, 22, 14, 22, DARKWOOD[0])
    for wx in (18, 40):
        tex(s, DARKWOOD, P([(wx + 3, 23), (wx + 9, 23), (wx + 12, 26), (wx + 12, 32), (wx + 9, 35), (wx + 3, 35), (wx, 32), (wx, 26)]),
            pat_flat(2), k=2)
        s.rect(wx + 5, 28, wx + 7, 30, METAL[2])
    return s.image()


def woodpile():
    """Split duskwood stacked end-on in three courses, under a scrap of roof."""
    s = Spr(54, 40)
    tex(s, ROOF_SLATE, P([(2, 4), (52, 4), (52, 9), (2, 9)]), pat_flat(3), k=1)
    for row, n in ((0, 4), (1, 4), (2, 4)):
        for i in range(n):
            x = 4 + i * 12 + (row % 2) * 4; y = 30 - row * 10
            tex(s, LOGS, P([(x + 3, y), (x + 8, y), (x + 11, y + 3), (x + 11, y + 8), (x + 8, y + 11), (x + 3, y + 11), (x, y + 8), (x, y + 3)]),
                pat_flat(3), k=3)
            s.px([(x + 5, y + 5), (x + 6, y + 5), (x + 5, y + 6)], LOGS[1]); s.px([(x + 3, y + 2)], LOGS[4])
    for x in (2, 51):
        s.rect(x, 4, x + 1, 39, DARKWOOD[2])
    return s.image()


def stores(seed=0):
    """A barrel and a crate or two."""
    rnd = random.Random(seed)
    s = Spr(46, 38)
    barrel(s, 3, 14)
    crate(s, 22, 20, 16)
    if rnd.random() < 0.6:
        crate(s, 25, 6, 12)
    return s.image()


def bench_sprite():
    s = Spr(34, 22)
    B3.bench(s, 3, 12, 27)
    return s.image()


def planter_box(seed=0):
    s = Spr(28, 22)
    B3.planter(s, 3, 12, 22, random.Random(seed))
    return s.image()


def scarecrow():
    """A scarecrow: a straw hat, a sack head, a red shirt on a cross of poles."""
    s = Spr(34, 58)
    s.rect(16, 18, 17, 55, DARKWOOD[2]); s.rect(16, 18, 16, 55, DARKWOOD[3])
    s.rect(4, 24, 29, 25, DARKWOOD[2])
    tex(s, CLOTH_RED, P([(8, 23), (26, 23), (24, 40), (10, 40)]), pat_flat(2), k=2)
    for x in (4, 27):
        s.px([(x, 26), (x + 1, 27), (x, 28)], STRAW[3])
    tex(s, CLOTH_CREAM, P([(12, 8), (21, 8), (23, 10), (23, 18), (21, 20), (12, 20), (10, 18), (10, 10)]), pat_flat(2), k=2)
    s.px([(14, 13), (19, 13)], (40, 30, 30)); s.rect(14, 16, 19, 16, (90, 60, 40))
    tex(s, STRAW, P([(4, 9), (29, 9), (25, 6), (21, 1), (12, 1), (8, 6)]), pat_flat(3), k=2)
    return s.image()


def crop(kind, seed=0):
    """One plant of the garden: cabbage, leeks, beans on a pole, squash, carrots, lettuce, a sunflower or cut
    flowers."""
    rnd = random.Random(seed)
    s = Spr(22, 30)
    if kind == 'cabbage':
        tex(s, LEAF, P([(4, 20), (8, 15), (14, 15), (18, 20), (16, 25), (6, 25)]), pat_flat(3), k=3)
        tex(s, [(30, 70, 40), (80, 140, 80), (130, 190, 110), (170, 220, 140), (210, 240, 180)],
            P([(8, 18), (14, 18), (15, 21), (13, 23), (9, 23), (7, 21)]), pat_flat(2), k=2)
    elif kind == 'leek':
        for dx in (-4, 0, 4):
            x = 10 + dx
            s.rect(x, 18, x + 1, 26, (210, 220, 190))
            for k in range(6):
                s.px([(x - k // 2, 17 - k), (x + 1 + k // 2, 17 - k)], LEAF[3 if k < 3 else 2])
    elif kind == 'beans':                      # a pale cane with the vine wound up it, leaves both sides, a few pods
        s.rect(10, 0, 11, 27, (196, 170, 120)); s.rect(11, 0, 11, 27, (150, 124, 84))
        for y in range(1, 25, 3):
            side = 1 if (y // 3) % 2 else -1
            lx = 10 + side * 3 if side > 0 else 10 + side * 3 - 1
            s.rect(lx, y, lx + 2, y + 2, LEAF[2]); s.px([(lx + 1, y), (lx + (2 if side > 0 else 0), y + 1)], LEAF[4])
            s.px([(10 + (2 if side > 0 else -1), y + 1)], LEAF[3])
            if rnd.random() < 0.45:
                px = 10 + side * 6 if side > 0 else 10 + side * 5
                s.rect(px, y + 1, px, y + 4, (130, 180, 80))
    elif kind == 'carrot':
        for dx in (-5, 0, 5):
            x = 10 + dx
            s.px([(x, 24), (x + 1, 24)], (236, 130, 50))
            for k in range(7):
                s.px([(x - k // 2, 23 - k), (x + 1 + (k + 1) // 2, 23 - k)], LEAF[4] if k > 4 else LEAF[3])
    elif kind == 'lettuce':
        tex(s, [(30, 80, 40), (90, 160, 70), (140, 206, 96), (180, 230, 130), (220, 250, 180)],
            P([(5, 19), (9, 15), (13, 15), (17, 19), (17, 23), (14, 26), (8, 26), (5, 23)]), pat_flat(2), k=3)
        s.px([(10, 19), (11, 20), (12, 19)], (220, 250, 180))
    elif kind == 'sunflower':
        s.rect(10, 8, 11, 27, (70, 120, 50)); s.px([(8, 18), (7, 17), (13, 15), (14, 14)], LEAF[3])
        tex(s, [(120, 80, 10), (220, 160, 30), (250, 206, 60), (255, 230, 120), (255, 246, 190)],
            P([(7, 1), (14, 1), (18, 5), (18, 9), (14, 13), (7, 13), (3, 9), (3, 5)]), pat_flat(3), k=2)
        s.rect(8, 5, 13, 9, (96, 60, 30)); s.px([(9, 6), (11, 7)], (140, 90, 40))
    elif kind == 'flowers':                    # a clump of leaves with blooms held up on stems above it
        tex(s, LEAF, P([(3, 23), (7, 19), (15, 19), (19, 23), (17, 27), (5, 27)]), pat_flat(3), k=3)
        for (x, y) in ((5, 12), (10, 9), (15, 12), (7, 16), (13, 15), (17, 17), (3, 18)):
            c = FLOWERS[rnd.randrange(len(FLOWERS))]
            s.rect(x, y + 2, x, 21, (70, 120, 50))
            s.px([(x, y - 1), (x - 1, y), (x + 1, y), (x, y + 1)], c)
            s.px([(x - 1, y - 1), (x + 1, y + 1)], tuple(int(v * 0.75) for v in c))
            s.px([(x, y)], (255, 236, 150))
    else:  # squash
        tex(s, LEAF, P([(2, 20), (7, 15), (12, 17), (16, 14), (20, 19), (18, 24), (4, 24)]), pat_flat(3), k=3)
        tex(s, [(110, 50, 20), (196, 100, 40), (236, 150, 60), (250, 196, 110), (255, 230, 170)],
            P([(9, 21), (14, 21), (16, 23), (16, 26), (14, 28), (9, 28), (7, 26), (7, 23)]), pat_flat(2), k=2)
    return s.image()


# ------------------------------------------------------------------ ground: the garden beds, painted
def paint_beds(canvas, x0, y0, x1, y1, seed=0):
    """Tilled soil in rows across tiles x0..x1, y0..y1: dark furrows between lit ridges."""
    a = np.array(canvas.convert('RGB')).astype(np.int16)
    px0, py0, px1, py1 = x0 * T, y0 * T, (x1 + 1) * T, (y1 + 1) * T
    a[py0:py1, px0:px1] = SOIL[2]
    for y in range(py0, py1):
        k = (y - py0) % 8
        if k in (0, 1):
            a[y, px0:px1] = SOIL[1]
        elif k == 2:
            a[y, px0:px1] = SOIL[0]
        elif k == 4:
            a[y, px0:px1] = SOIL[3]
    rng = np.random.default_rng(seed)
    n = (px1 - px0) * (py1 - py0) // 40
    ys, xs = rng.integers(py0, py1, n), rng.integers(px0, px1, n)
    a[ys, xs] = SOIL[1]
    a[py0:py1, px0] = SOIL[0]; a[py0:py1, px1 - 1] = SOIL[0]; a[py0, px0:px1] = SOIL[0]; a[py1 - 1, px0:px1] = SOIL[3]
    canvas.paste(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).convert('RGBA'))


# ------------------------------------------------------------------ the plan (tiles)
# Buildings: name -> (sprite maker, centre x, foot y, foot offset px). Their footprints (solid) and looks are made
# by tools/everlight.py from sec_everlight's PLACED, as for the homes; their titles are in tools/everlight.py HOUSES.
BUILDINGS = [
    ('hall', meeting_hall, 52.0, 78, 0),
    ('store', storehouse, 89.5, 78, 0),
    ('hens', hen_house, 97.5, 77, 0),
    ('smoke', smokehouse, 42.0, 80, 0),
    ('cott_w', cottage_north, 56.0, 43, 0),
    ('cott_e', cottage_east, 101.0, 31, 0),
    ('cott_l', cottage_lane, 80.0, 61, 0),
    ('shed', garden_shed, 95.0, 64, 0),
]
# Fenced gardens: (x0, y0, x1, y1) tiles inclusive, the fence on the edge; the beds inside. All solid.
GARDENS = [
    ('The village garden', (75, 71, 83, 77), 'cabbage leek beans squash leek', True),
    ('A kitchen garden', (60, 35, 63, 39), 'beans leek cabbage', False),
    ('A kitchen garden', (84, 56, 88, 60), 'cabbage squash beans', False),
]
# The community gardens (allotments): (title, (x0, y0, x1, y1) tiles inclusive, beds, gate side). The fence runs
# round the edge; inside, beds of soil (each its own crop) between grass walkways. All solid.
#   beds: list of ((bx0, by0, bx1, by1), crop)
ALLOTMENTS = [
    ('The community gardens', (76, 37, 89, 40), [((77, 38, 78, 39), 'beans'), ((80, 38, 81, 39), 'sunflower'),
                                                 ((83, 38, 84, 39), 'carrot'), ((86, 38, 88, 39), 'flowers')], 'top'),
    ('The community gardens', (97, 58, 107, 64), [((98, 59, 101, 60), 'lettuce'), ((103, 59, 106, 60), 'cabbage'),
                                                  ((98, 62, 101, 63), 'carrot'), ((103, 62, 106, 63), 'squash')], 'bottom'),
]

# The village square: flagstones round the campfire and the well (tile polygon, cut at 45 degrees), the hall's
# forecourt, and paths joining it to the lane above (through the gap in the bank) and to the storehouse.
GREEN = [(60, 69), (72, 69), (74, 71), (74, 77), (72, 79), (60, 79), (58, 77), (58, 71)]
GREEN_PATHS = [(47, 78, 59, 80),           # the hall's forecourt
               (67, 64, 70, 69),           # up through the gap in the bank to the lane
               (58, 64, 59, 69),           # and to the lane's west end
               (74, 78, 91, 80),           # along to the storehouse door and the hen house
               (92, 78, 96, 80),
               (79, 61, 80, 62),           # the lane cottage's step down to the lane
               (40, 80, 46, 80)]           # the smokehouse to the hall
# Solid pieces: (kind, x, y, args, look title or None). x, y = the tile the piece stands on (its first tile for the
# wider ones); 'tiles' wide.
PIECES = [
    ('well', 60, 75, {}, 'The village well'),
    ('sign', 58, 58, {'boards': 'lr'}, 'Signpost'),
    ('sign', 73, 65, {'boards': 'rl'}, 'Signpost'),
    ('sign', 96, 70, {'boards': 'r'}, 'Signpost'),
    ('sign', 37, 57, {'boards': 'lr'}, 'Signpost'),
    ('washing', 83, 29, {'tiles': 4}, None),
    ('cart', 84, 79, {}, None),
    ('woodpile', 45, 78, {}, None),
    ('woodpile', 104, 57, {}, None),
    ('stores', 93, 77, {}, None),
    ('stores', 49, 66, {}, None),
    ('bench', 63, 79, {}, None),
    ('bench', 61, 71, {}, None),
    ('planter', 57, 77, {}, None),
    ('planter', 74, 70, {}, None),
]
LAMPS = [(57, 69), (73, 69), (56, 79), (74, 79), (62, 62), (76, 62), (60, 53), (70, 48), (82, 63), (88, 66),
         (100, 66), (73, 34), (91, 37), (87, 27), (52, 57), (37, 54)]
SIZES = {'well': 2, 'cart': 2, 'woodpile': 2, 'stores': 2, 'bench': 1, 'planter': 1, 'sign': 1, 'washing': 0}


def green_mask(shape, square=True):
    """The square's pixels from the tile polygon (if square), plus the joining paths."""
    from PIL import ImageDraw
    m = Image.new('L', (shape[1], shape[0]), 0)
    d = ImageDraw.Draw(m)
    if square:
        d.polygon([(x * T, y * T) for x, y in GREEN], fill=1)
    for x0, y0, x1, y1 in GREEN_PATHS:
        d.rectangle([x0 * T, y0 * T, (x1 + 1) * T - 1, (y1 + 1) * T - 1], fill=1)
    return np.array(m) > 0


def solid_tiles():
    """Every piece's solid tiles and looks: [{'name', 'tiles', 'look'}] (for tidelight_solid.json)."""
    out = []
    for kind, x, y, args, title in PIECES:
        if kind == 'washing':
            n = args.get('tiles', 4)
            tiles = [(x, y), (x + n - 1, y)]
        else:
            tiles = [(x + i, y) for i in range(SIZES[kind])]
        out.append(dict(name=kind, tiles=tiles, look=title))
    for title, (x0, y0, x1, y1), _, _ in GARDENS:
        out.append(dict(name='garden', tiles=[(x, y) for y in range(y0, y1 + 1) for x in range(x0, x1 + 1)], look=title))
    for title, (x0, y0, x1, y1), _, _ in ALLOTMENTS:
        out.append(dict(name='allotment', tiles=[(x, y) for y in range(y0, y1 + 1) for x in range(x0, x1 + 1)], look=title))
    for (x, y) in LAMPS:
        out.append(dict(name='lamp', tiles=[(x, y)], look=None))
    return out


def all_boxes():
    """Everything the village adds, as tile boxes (x0, y0, x1, y1), for keeping other dressing out of the way."""
    boxes = []
    for e in solid_tiles():
        xs = [t[0] for t in e['tiles']]; ys = [t[1] for t in e['tiles']]
        boxes.append((min(xs) - 1, min(ys) - 2, max(xs) + 2, max(ys) + 2))
    return boxes


# ------------------------------------------------------------------ the streets: smoothed and cobbled
# 4 Dec, Zachary (circling the junctions by the market stall and the gap down to the square): "fix some of the
# highlighted sharp pathing, add some more of that cobblestone pathing". The plan's lanes meet at square corners, and
# the paths added to reach the square were plain rectangles. Inside the village core the paths are now smoothed (every
# inside corner filled and every outside corner cut, at 45 degrees) and cobbled; the trails out of the village stay
# dirt, the cobbles thinning out as they leave.
CORE = (36, 24, 100, 82)                  # tiles x0, y0, x1, y1
COBBLE = [(66, 54, 50), (100, 86, 76), (128, 112, 96), (154, 138, 118), (182, 166, 142)]


def _oct_grow(m, r):
    """m grown by an octagon of radius r px (r across, 1.4 r along the diagonals): straight and 45-degree edges."""
    cheb = nd.distance_transform_cdt(~m, metric='chessboard')
    taxi = nd.distance_transform_cdt(~m, metric='taxicab')
    return (cheb <= r) & (taxi <= int(1.4 * r))


def tidy_streets(g, cls, box=CORE, fill=22, cut=10, keep_out=()):
    """Smooth the paths inside box: a closing fills the inside corners of every junction and bend (only over grass),
    then an opening cuts the outside corners."""
    x0, y0, x1, y1 = box
    sl = (slice(y0 * T, (y1 + 1) * T), slice(x0 * T, (x1 + 1) * T))
    sub = cls[sl]
    grass = np.isin(sub, (1, 2, 3, 4))
    for (a, b, c, d) in keep_out:                 # not round the stairs and the bridge
        grass[max(0, int((b - y0) * T) - 12):max(0, int((d - y0) * T) + 12), max(0, int((a - x0) * T) - 12):max(0, int((c - x0) * T) + 12)] = False
    P = sub == 6
    closed = ~_oct_grow(~_oct_grow(P, fill), fill)
    sub[closed & ~P & grass] = 6
    P = sub == 6
    opened = _oct_grow(~_oct_grow(~P, cut), cut)
    sub[P & ~opened] = 1
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            share = (cls[y * T:(y + 1) * T, x * T:(x + 1) * T] == 6).mean()
            if g[y][x] in 'ghit' and share > 0.5:
                g[y][x] = 'p'
            elif g[y][x] == 'p' and share < 0.3:
                g[y][x] = 'g'


def cobble(canvas, cls, box=CORE, keep_out=(), seed=5):
    """Cobbles over the paths inside box: courses of small stones, each lit on its top and left and shaded on its
    bottom and right, set in dark earth, the path's own edge left as it is. Towards the edge of box more and more
    stones are missing, so the cobbles give way to the dirt trails."""
    x0, y0, x1, y1 = box
    X0, Y0, X1, Y1 = x0 * T, y0 * T, (x1 + 1) * T, (y1 + 1) * T
    P = cls[Y0:Y1, X0:X1] == 6
    inner = P & (nd.distance_transform_cdt(P, metric='chessboard') >= 3)
    for (a, b, c, d) in keep_out:
        inner[max(0, int(b * T) - Y0 - 4):max(0, int(d * T) - Y0 + 4), max(0, int(a * T) - X0 - 4):max(0, int(c * T) - X0 + 4)] = False
    a_ = np.array(canvas.convert('RGB')).astype(np.int16)
    view = a_[Y0:Y1, X0:X1]
    hh, ww = P.shape
    rnd = random.Random(seed)
    joint = (78, 58, 44)
    cy = 0
    while cy < hh:
        ch = rnd.randint(7, 9)
        x = -rnd.randint(0, 10)
        while x < ww:
            w = rnd.randint(7, 13)
            ya, yb, xa, xb = cy, min(cy + ch, hh), max(0, x), min(x + w, ww)
            x += w
            if xb - xa < 3 or yb - ya < 3:
                continue
            m = inner[ya:yb, xa:xb]
            if not m.any():
                continue
            ex = min((xa + xb) / 2, ww - (xa + xb) / 2, (ya + yb) / 2, hh - (ya + yb) / 2) / T    # tiles from the edge
            if rnd.random() < (0.04 + max(0.0, (3.0 - ex) / 3.0) * 0.9):
                continue
            t = rnd.choice((1, 2, 2, 3))
            st = np.empty((yb - ya, xb - xa, 3), np.int16); st[:] = COBBLE[t]
            st[0, :] = COBBLE[min(4, t + 1)]; st[:, 0] = COBBLE[min(4, t + 1)]
            st[-2, :] = COBBLE[t - 1]; st[:, -2] = COBBLE[t - 1]
            st[-1, :] = joint; st[:, -1] = joint
            if rnd.random() < 0.3:
                st[1 + rnd.randrange(max(1, yb - ya - 3)), 1 + rnd.randrange(max(1, xb - xa - 3))] = COBBLE[min(4, t + 1)]
            if rnd.random() < 0.12:                       # moss in a joint
                st[-1, :min(4, xb - xa)] = (70, 100, 52)
            region = view[ya:yb, xa:xb]
            region[m] = st[m]
        cy += ch
    a_[Y0:Y1, X0:X1] = view
    canvas.paste(Image.fromarray(np.clip(a_, 0, 255).astype(np.uint8)).convert('RGBA'))


FLAG = [(64, 58, 60), (100, 90, 84), (130, 120, 108), (156, 146, 130), (184, 174, 156)]       # warm sandstone
FLAG_C = [(56, 58, 68), (86, 90, 100), (112, 116, 124), (138, 142, 148), (168, 172, 176)]     # cool slate


def paint_square(canvas):
    """Flagstones over the square, laid by hand: courses of different heights, stones of different widths, some
    warm sandstone and some cool slate, each lit along its top and left and shaded along its bottom and right, with
    dark joints, moss and grass in many of them, and stones missing here and there round the edge so the grass
    comes in. Edges straight or at 45 degrees."""
    from PIL import ImageDraw
    W, H = canvas.size
    m = Image.new('L', (W, H), 0)
    ImageDraw.Draw(m).polygon([(x * T, y * T) for x, y in GREEN], fill=1)
    m = np.array(m) > 0
    ys, xs = np.nonzero(m)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    a = np.array(canvas.convert('RGB')).astype(np.int16)
    rnd = random.Random(77)
    hh, ww = y1 - y0, x1 - x0
    sub = np.zeros((hh, ww, 3), np.int16)
    keep = np.zeros((hh, ww), bool)                       # stones left out: the ground shows
    mm = m[y0:y1, x0:x1]
    from scipy import ndimage as nd
    dist = nd.distance_transform_cdt(mm, metric='chessboard')
    cy = 0
    while cy < hh:
        ch = rnd.randint(10, 15)
        x = -rnd.randint(0, 18)
        while x < ww:
            w = rnd.randint(12, 30)
            ya, yb, xa, xb = cy, min(cy + ch, hh), max(0, x), min(x + w, ww)
            x += w
            if xb - xa < 4 or yb - ya < 4:
                continue
            d_ = dist[(ya + yb) // 2, (xa + xb) // 2]
            if d_ < 16 and rnd.random() < 0.45 or rnd.random() < 0.03:
                keep[ya:yb, xa:xb] = True
                continue
            pal = FLAG_C if rnd.random() < 0.3 else FLAG
            t = rnd.choice((1, 2, 2, 2, 3))
            sub[ya:yb, xa:xb] = pal[t]
            sub[ya, xa:xb] = pal[min(4, t + 1)]; sub[ya:yb, xa] = pal[min(4, t + 1)]
            sub[yb - 2, xa:xb] = pal[max(0, t - 1)]; sub[ya:yb, xb - 2] = pal[max(0, t - 1)]
            joint = (40, 36, 40) if rnd.random() < 0.6 else (64, 100, 54)
            sub[yb - 1, xa:xb] = joint; sub[ya:yb, xb - 1] = joint
            if rnd.random() < 0.3:                          # a tuft of grass in the joint
                mx = rnd.randint(xa, max(xa, xb - 5))
                sub[yb - 2:yb, mx:mx + 4] = (78, 128, 62); sub[yb - 3, mx + 1] = (108, 160, 70)
            for _ in range((xb - xa) * (yb - ya) // 40):   # grain and chips
                gx, gy = rnd.randint(xa + 1, max(xa + 1, xb - 3)), rnd.randint(ya + 1, max(ya + 1, yb - 3))
                sub[gy, gx] = pal[max(0, t - 1)] if rnd.random() < 0.5 else pal[min(4, t + 1)]
        cy += ch
    view = a[y0:y1, x0:x1]
    lay = mm & ~keep
    view[lay] = sub[lay]
    a[y0:y1, x0:x1] = view
    canvas.paste(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).convert('RGBA'))


def fence_box(L, x0, y0, x1, y1, gate_side='bottom'):
    """A rail fence round the edge of tiles x0..x1, y0..y1, with a closed gate in the middle of the top or bottom."""
    gx = (x0 + x1) // 2
    gy = y1 if gate_side == 'bottom' else y0
    for x in range(x0, x1 + 1):
        for y in (y0, y1):
            if y == gy and x == gx:
                L.add(gate(), x * T + 12, y * T + 23)
            else:
                L.add(fence_h(end=(x == x1)), x * T + 12, y * T + 23)
    for y in range(y0 + 1, y1):
        for x in (x0, x1):
            L.add(fence_v(), x * T + 3 + (0 if x == x0 else 18), y * T + 23)


def place(L, canvas, lights, put, cls=None, keep_out=()):
    """Draw it all: the cobbled streets, the square's flagstones and the garden beds onto the ground, then buildings
    and pieces into the layer L."""
    if cls is not None:
        cobble(canvas, cls, CORE, keep_out)
    paint_square(canvas)
    for _, (x0, y0, x1, y1), crops, _ in GARDENS:
        paint_beds(canvas, x0 + 1, y0 + 1, x1 - 1, y1 - 1, seed=x0 * 7 + y0)
    for name, make, cx, fy, dy in BUILDINGS:
        img = make()
        w_t = img.width / T
        put(img, cx - w_t / 2, cx + w_t / 2, fy, dy, name=name)
    # gardens: fence round the edge (a closed gate in the middle of the bottom row), crops in rows inside
    for title, (x0, y0, x1, y1), crops, scare in GARDENS:
        kinds = crops.split()
        for i, y in enumerate(range(y0 + 1, y1)):
            k = kinds[i % len(kinds)]
            for x in range(x0 + 1, x1):
                L.add(crop(k, x * 31 + y), x * T + 12, y * T + 20)
        if scare:
            L.add(scarecrow(), ((x0 + x1) // 2) * T + 12, (y0 + 2) * T + 22)
        gx = (x0 + x1) // 2
        for x in range(x0, x1 + 1):
            for y in (y0, y1):
                if y == y1 and x == gx:
                    L.add(gate(), x * T + 12, y * T + 23)
                else:
                    L.add(fence_h(end=(x == x1)), x * T + 12, y * T + 23)
        for y in range(y0 + 1, y1):
            for x in (x0, x1):
                L.add(fence_v(), x * T + 3 + (0 if x == x0 else 18), y * T + 23)
    for title, (x0, y0, x1, y1), beds, gate_side in ALLOTMENTS:
        for (bx0, by0, bx1, by1), kind in beds:
            paint_beds(canvas, bx0, by0, bx1, by1, seed=bx0 * 5 + by0)
            for y in range(by0, by1 + 1):
                for x in range(bx0, bx1 + 1):
                    L.add(crop(kind, x * 13 + y * 7), x * T + 12, y * T + 20)
        fence_box(L, x0, y0, x1, y1, gate_side)
    for kind, x, y, args, title in PIECES:
        fx = x * T + (SIZES.get(kind, 1) or 1) * T / 2
        fy = y * T + 22
        if kind == 'well':
            L.add(well(), fx, fy + 1)
        elif kind == 'sign':
            L.add(signpost(args['boards']), x * T + 12, fy)
        elif kind == 'washing':
            n = args.get('tiles', 4)
            L.add(washing_line(n, x + y), x * T + n * T / 2, fy)
        elif kind == 'cart':
            L.add(cart(), fx, fy)
        elif kind == 'woodpile':
            L.add(woodpile(), fx, fy)
        elif kind == 'stores':
            L.add(stores(x + y), fx, fy)
        elif kind == 'bench':
            L.add(bench_sprite(), x * T + 12, fy)
        elif kind == 'planter':
            L.add(planter_box(x + y), x * T + 12, fy)
    for (x, y) in LAMPS:
        img, (lx, ly) = lamp_post()
        L.add(img, x * T + 12, y * T + 22)
        lights.append((int(x * T + 12 + lx), int(y * T + 22 + ly), 34, (255, 200, 110), 0.32))
