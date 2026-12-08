"""The player flat's furniture, Stardew-style (8 Dec 2026): chunky dark outlines, lit tops, darker fronts,
saturated colours. Same canvas sizes as the pieces they replace.

    python3 tools/dev/home_art/home_furniture.py OUT_DIR      (writes OUT_DIR/<name>.png)
"""
import os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from home_lib import S, R, INK, outline, grain, box, panel, raised, cushion, leaves, mirror

OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/home_art"
WD, CR, TL, BR, CU, LF, SO, RK, BE, GL = (R[k] for k in ("wood", "cream", "teal", "brass", "copper", "leaf", "soil", "rock", "berry", "glow"))


def knob(s, x, y):
    s.p(x, y, BR[3]); s.p(x + 1, y, BR[2]); s.p(x, y + 1, BR[1]); s.p(x + 1, y + 1, BR[1]); s.p(x, y - 1, BR[4])


def bed():
    s = S(44, 66)
    # posts and headboard
    for x0 in (1, 39):
        grain(s, x0, 4, x0 + 3, 61, WD, x0, vertical=True, base=2, dark=1, light=3)
        s.vl(x0, 4, 61, WD[3])
        s.r(x0, 1, x0 + 3, 4, WD[3]); s.hl(x0 + 1, x0 + 2, 1, WD[4]); s.p(x0, 4, WD[2])      # knob on top
    s.r(5, 3, 38, 17, WD[2])
    raised(s, 7, 5, 36, 15, WD, 2)
    panel(s, 10, 7, 33, 13, WD, 2)
    grain(s, 11, 8, 32, 12, WD, 5, base=2, dark=1, light=3, density=0.5)
    s.hl(5, 38, 3, WD[3]); s.hl(5, 38, 17, WD[1])
    # mattress edge, pillow and the sheet folded back
    s.r(5, 18, 38, 56, CR[3])
    cushion(s, 8, 18, 35, 26, CR, 3)
    s.hl(12, 31, 22, CR[2]); s.p(10, 20, CR[4]); s.p(11, 20, CR[4])
    # the quilt: berry patchwork, a cream fold at the top, draped over both sides
    s.r(4, 28, 39, 54, BE[2])
    s.r(4, 28, 39, 31, CR[4]); s.hl(4, 39, 31, CR[2]); s.hl(4, 39, 28, CR[3])
    for py in range(33, 53, 7):
        for px in range(5, 38, 7):
            k = ((px // 7) + (py // 7)) % 3
            c = BE[3] if k == 0 else BR[3] if k == 1 else BE[2]
            s.r(px + 1, py + 1, px + 5, py + 5, c)
            s.hl(px + 1, px + 5, py + 1, BE[4] if k == 0 else BR[4] if k == 1 else BE[3])
            s.p(px + 3, py + 3, CR[4] if k == 2 else BE[1] if k == 0 else BR[2])
    for y in range(33, 55, 7):
        s.hl(4, 39, y, BE[1])
    for x in range(5, 40, 7):
        s.vl(x, 33, 54, BE[1])
    s.vl(4, 28, 54, BE[3]); s.vl(39, 28, 54, BE[1]); s.hl(4, 39, 54, BE[0])
    # footboard
    s.r(4, 55, 39, 61, WD[2])
    s.hl(4, 39, 55, WD[4]); s.hl(4, 39, 56, WD[3])
    panel(s, 8, 57, 35, 60, WD, 1)
    s.hl(4, 39, 61, WD[1])
    # legs
    for x0 in (2, 39):
        s.r(x0, 62, x0 + 2, 64, WD[1]); s.p(x0, 62, WD[2])
    return outline(s).im


def wardrobe():
    s = S(42, 66)
    # cornice: a lit top face and a moulded lip
    grain(s, 1, 1, 40, 4, WD, 3, base=3, dark=2, light=4, density=0.3)
    s.hl(1, 40, 1, WD[2]); s.hl(1, 40, 4, WD[4]); s.hl(1, 40, 5, WD[3]); s.hl(1, 40, 6, WD[1])
    # carcass and two doors
    grain(s, 3, 7, 38, 58, WD, 4, vertical=True, base=2, dark=1, light=3, density=0.3)
    for x0 in (5, 21):
        raised(s, x0, 9, x0 + 14, 54, WD, 2)
        panel(s, x0 + 3, 12, x0 + 11, 28, WD, 2)
        panel(s, x0 + 3, 33, x0 + 11, 51, WD, 2)
        grain(s, x0 + 4, 13, x0 + 10, 27, WD, x0 + 1, vertical=True, base=2, dark=1, light=3, density=0.3)
        grain(s, x0 + 4, 34, x0 + 10, 50, WD, x0 + 2, vertical=True, base=2, dark=1, light=3, density=0.3)
        s.hl(x0 + 4, x0 + 10, 27, WD[3]); s.hl(x0 + 4, x0 + 10, 50, WD[3])
    s.vl(20, 9, 54, WD[0])
    knob(s, 18, 30); knob(s, 22, 30)
    # plinth with a drawer, feet
    s.r(3, 55, 38, 60, WD[2]); s.hl(3, 38, 55, WD[1])
    raised(s, 8, 56, 33, 59, WD, 3); s.r(19, 57, 22, 57, BR[2]); s.p(19, 57, BR[4])
    s.hl(3, 38, 60, WD[0])
    for x0 in (3, 35):
        s.r(x0, 61, x0 + 3, 63, WD[1]); s.p(x0, 61, WD[2])
    s.vl(38, 7, 60, WD[1])
    return outline(s).im


def footlocker():
    s = S(28, 28)
    # lid: lit top face with two brass bands
    grain(s, 2, 3, 25, 10, WD, 7, base=3, dark=2, light=4, density=0.35)
    s.hl(2, 25, 3, WD[2]); s.hl(3, 24, 2, WD[3]); s.hl(2, 25, 10, WD[4])
    # front: planks, a dark line under the lid
    grain(s, 2, 11, 25, 23, WD, 8, base=2, dark=1, light=3, density=0.4)
    s.hl(2, 25, 11, WD[0]); s.hl(2, 25, 17, WD[1]); s.hl(2, 25, 23, WD[1])
    for x0 in (5, 20):
        s.r(x0, 2, x0 + 2, 23, BR[2]); s.vl(x0, 2, 23, BR[3]); s.vl(x0 + 2, 2, 23, BR[1])
        s.p(x0 + 1, 6, BR[4]); s.p(x0 + 1, 14, BR[1]); s.p(x0 + 1, 20, BR[1])
    # lock plate
    s.r(12, 10, 15, 15, BR[3]); s.hl(12, 15, 10, BR[4]); s.vl(15, 10, 15, BR[1]); s.r(13, 12, 14, 13, WD[0])
    # corner caps and feet
    for x0 in (2, 24):
        s.vl(x0, 11, 23, BR[2]); s.vl(x0 + (1 if x0 == 2 else -1), 11, 12, BR[3])
    s.r(3, 24, 5, 25, WD[0]); s.r(22, 24, 24, 25, WD[0])
    return outline(s).im


def upholstered(w, h, rp, seats, pillow=False):
    """An armchair or sofa: a padded back, rolled arms (lit tops, shaded fronts), plump seat cushions in a dark
    well, a pleated skirt and little wooden feet."""
    s = S(w, h)
    x0, x1 = 1, w - 2
    # back: the padded panel, lit along its top roll
    s.r(x0 + 3, 1, x1 - 3, 13, rp[2])
    s.r(x0 + 4, 1, x1 - 4, 3, rp[3]); s.hl(x0 + 5, x1 - 5, 1, rp[4]); s.hl(x0 + 4, x1 - 4, 4, rp[2])
    for k in range(seats):                                            # one padded section per seat, buttoned
        a = x0 + 7 + k * (x1 - x0 - 14) // seats; b = x0 + 7 + (k + 1) * (x1 - x0 - 14) // seats - 1
        s.r(a, 5, b, 11, rp[2]); s.hl(a, b, 5, rp[3]); s.vl(b, 5, 11, rp[1])
        cx = (a + b) // 2
        s.p(cx, 8, rp[0]); s.p(cx, 7, rp[3])
    s.hl(x0 + 3, x1 - 3, 12, rp[1]); s.hl(x0 + 3, x1 - 3, 13, rp[0])  # the dark well behind the seat
    # seat cushions
    sx0, sx1 = x0 + 7, x1 - 7
    step = (sx1 - sx0 + 1) // seats
    for k in range(seats):
        a = sx0 + k * step; b = sx1 if k == seats - 1 else a + step - 1
        s.r(a, 13, b, 20, rp[3])
        s.hl(a + 1, b - 1, 13, rp[4]); s.r(a + 1, 14, a + 3, 14, rp[4])
        s.hl(a, b, 19, rp[2]); s.hl(a, b, 20, rp[1]); s.vl(b, 14, 20, rp[2])
        if k: s.vl(a, 13, 20, rp[1])
    # rolled arms: a round lit top, then a shaded front face
    for ax in (x0, x1 - 6):
        s.r(ax, 6, ax + 6, 12, rp[3]); s.hl(ax + 1, ax + 5, 6, rp[4]); s.r(ax + 1, 7, ax + 2, 8, rp[4])
        s.hl(ax, ax + 6, 12, rp[2]); s.p(ax, 6, rp[2]); s.p(ax + 6, 6, rp[2])
        s.r(ax, 13, ax + 6, h - 6, rp[2])
        s.vl(ax, 13, h - 6, rp[3]); s.vl(ax + 6, 13, h - 6, rp[1])
        s.r(ax + 2, 9, ax + 4, 10, rp[2]); s.p(ax + 3, 9, rp[1])      # the scroll of the arm
    # skirt with pleats
    s.r(x0 + 7, 21, x1 - 7, h - 6, rp[1])
    s.hl(x0 + 7, x1 - 7, 21, rp[0]); s.hl(x0 + 7, x1 - 7, 22, rp[2])
    for x in range(x0 + 9, x1 - 7, 4):
        s.vl(x, 23, h - 6, rp[0])
    s.hl(x0, x1, h - 6, rp[0])
    # feet
    for fx in (x0 + 1, x1 - 3):
        s.r(fx, h - 5, fx + 2, h - 3, WD[2]); s.p(fx, h - 5, WD[3]); s.p(fx + 2, h - 3, WD[1])
    if pillow:
        s.r(x0 + 8, 9, x0 + 15, 16, BE[2]); s.hl(x0 + 9, x0 + 14, 9, BE[4]); s.r(x0 + 9, 10, x0 + 11, 11, BE[3])
        s.hl(x0 + 9, x0 + 14, 16, BE[1]); s.vl(x0 + 15, 10, 15, BE[1]); s.p(x0 + 12, 13, BE[1])
    return outline(s).im


def armchair():
    return upholstered(32, 34, TL, 1)


def sofa():
    return upholstered(56, 34, TL, 2, pillow=True)


def plants():
    s = S(64, 40)
    # three bushy plants and a few flowers
    for cx, cy, rx, ry, seed in ((14, 14, 12, 11, 1), (32, 12, 13, 12, 2), (50, 14, 12, 11, 3)):
        leaves(s, cx, cy, rx, ry, LF, seed)
    rnd = random.Random(4)
    for _ in range(9):
        fx, fy = rnd.randrange(6, 58), rnd.randrange(4, 20)
        c = BE if rnd.random() < 0.6 else BR
        s.p(fx, fy, c[3]); s.p(fx + 1, fy, c[2]); s.p(fx, fy + 1, c[2]); s.p(fx - 1, fy, c[3]); s.p(fx, fy - 1, c[4])
    # the planter box: soil, a lit rim, a panelled front
    s.r(2, 21, 61, 24, SO[1]); s.hl(3, 60, 21, SO[0])
    for x in range(3, 60, 3):
        s.p(x, 22, SO[2])
    grain(s, 1, 24, 62, 26, WD, 9, base=3, dark=2, light=4, density=0.3)
    s.hl(1, 62, 24, WD[4]); s.hl(1, 62, 26, WD[1])
    grain(s, 2, 27, 61, 35, WD, 10, base=2, dark=1, light=3, density=0.5)
    for x0 in (4, 24, 44):
        panel(s, x0, 28, x0 + 15, 34, WD, 1)
    s.hl(2, 61, 35, WD[0])
    for fx in (3, 58):
        s.r(fx, 36, fx + 2, 37, WD[1])
    return outline(s).im


def shower():
    s = S(40, 72)
    # tiled back wall
    s.r(2, 2, 37, 60, CR[3])
    for y in range(2, 61, 6):
        s.hl(2, 37, y, CR[2])
    for y in range(2, 61, 6):
        off = 0 if (y // 6) % 2 == 0 else 4
        for x in range(2 + off, 38, 8):
            s.vl(x, y, min(60, y + 5), CR[2])
            s.p(x + 1, y + 1, CR[4])
    # frame, shower head and pipe
    s.r(1, 1, 38, 2, RK[3]); s.hl(1, 38, 1, RK[4])
    s.vl(9, 3, 12, BR[2]); s.vl(10, 3, 12, BR[3])
    s.r(6, 12, 14, 14, BR[3]); s.hl(6, 14, 12, BR[4]); s.hl(6, 14, 14, BR[1])
    for x in range(7, 14, 2):
        s.p(x, 16, GL[3]); s.p(x, 19, GL[3]); s.p(x + 1, 22, GL[2])                     # water drops
    # soap shelf
    s.r(4, 34, 12, 35, RK[3]); s.r(6, 31, 9, 33, BE[3]); s.p(6, 31, BE[4])
    # the curtain on its rail: teal with folds and a pale stripe
    s.hl(14, 37, 4, RK[2])
    for x in range(16, 37):
        k = (x - 16) % 5
        c = TL[3] if k in (0, 1) else TL[2] if k in (2, 3) else TL[1]
        s.vl(x, 5, 58, c)
    for x in range(16, 37, 5):
        s.p(x, 5, RK[4])
    s.hl(16, 36, 47, CR[3]); s.hl(16, 36, 48, CR[2])
    s.hl(16, 36, 58, TL[1])
    # tray
    s.r(1, 59, 38, 68, CR[3]); s.hl(1, 38, 59, CR[4]); s.hl(2, 37, 60, CR[2])
    s.r(3, 61, 36, 66, CR[2]); s.hl(3, 36, 61, CR[1])
    s.r(18, 63, 21, 64, RK[1]); s.p(19, 63, RK[3])
    s.hl(1, 38, 68, CR[1]); s.hl(2, 37, 69, CR[0])
    return outline(s).im


def toilet():
    s = S(22, 38)
    # cistern and lid
    s.r(3, 2, 18, 13, CR[3]); s.hl(3, 18, 2, CR[4]); s.hl(3, 18, 3, CR[4]); s.hl(3, 18, 13, CR[1])
    s.vl(18, 4, 12, CR[2]); s.hl(3, 18, 5, CR[2])
    s.r(15, 7, 17, 8, BR[3]); s.p(15, 7, BR[4])
    # seat and bowl from above
    s.r(4, 14, 17, 28, CR[3]); s.r(3, 16, 18, 26, CR[3]); s.r(5, 13, 16, 13, CR[2])
    s.hl(5, 16, 14, CR[4]); s.vl(3, 17, 25, CR[4]); s.vl(18, 17, 25, CR[2]); s.hl(5, 16, 28, CR[2])
    s.r(6, 17, 15, 25, TL[2]); s.r(7, 16, 14, 26, TL[2]); s.hl(7, 14, 16, TL[1]); s.vl(6, 17, 25, TL[1])
    s.p(9, 19, TL[4]); s.p(10, 19, TL[3])
    # base
    s.r(6, 29, 15, 34, CR[2]); s.vl(6, 29, 34, CR[3]); s.hl(6, 15, 34, CR[1]); s.hl(5, 16, 35, CR[1])
    return outline(s).im


def bath_sink():
    s = S(24, 46)
    # mirror: a faceted brass frame round teal glass
    s.r(5, 1, 18, 14, BR[2]); s.r(4, 3, 19, 12, BR[2])
    s.hl(6, 17, 1, BR[4]); s.vl(4, 3, 12, BR[3]); s.vl(19, 3, 12, BR[1]); s.hl(6, 17, 14, BR[1])
    s.r(6, 3, 17, 12, TL[2]); s.r(7, 3, 16, 12, TL[2])
    for k in range(5):
        s.p(8 + k, 10 - k, TL[4]); s.p(10 + k, 11 - k, TL[3])
    # basin from above, tap
    s.r(2, 17, 21, 25, CR[3]); s.r(3, 16, 20, 26, CR[3])
    s.hl(3, 20, 16, CR[4]); s.hl(3, 20, 26, CR[1]); s.vl(21, 18, 24, CR[2])
    s.r(6, 19, 17, 23, TL[1]); s.hl(6, 17, 19, TL[0]); s.p(8, 21, TL[3])
    s.r(11, 15, 12, 18, BR[3]); s.p(11, 15, BR[4])
    # pedestal and foot
    s.r(9, 27, 14, 40, CR[3]); s.vl(9, 27, 40, CR[4]); s.vl(13, 27, 40, CR[2]); s.vl(14, 27, 40, CR[1])
    s.hl(9, 14, 27, CR[1])
    s.r(6, 41, 17, 43, CR[3]); s.hl(6, 17, 41, CR[4]); s.hl(6, 17, 43, CR[1])
    return outline(s).im


def kitchenette():
    s = S(88, 64)
    # upper cupboards
    s.r(2, 1, 85, 14, CR[2])
    for x0 in range(3, 84, 21):
        raised(s, x0, 2, x0 + 19, 12, CR, 3)
        s.r(x0 + 9, 9, x0 + 10, 9, BR[3])
    s.hl(2, 85, 1, CR[3]); s.hl(2, 85, 13, CR[1]); s.hl(2, 85, 14, WD[0])
    # tiled splashback
    for y in range(15, 27):
        for x in range(2, 86):
            s.p(x, y, TL[3] if ((x - 2) // 6 + (y - 15) // 6) % 2 == 0 else CR[3])
    for y in range(15, 27, 6):
        s.hl(2, 85, y, CR[1])
    for x in range(2, 86, 6):
        s.vl(x, 15, 26, CR[1])
    # shelf things: a pot plant, jars, a red kettle
    s.r(31, 22, 35, 26, CU[2]); s.hl(31, 35, 22, CU[3]); leaves(s, 33, 18, 3.5, 3, LF, 5, n=8)
    s.r(39, 21, 41, 26, GL[3]); s.p(39, 21, GL[4]); s.r(43, 22, 45, 26, BR[3]); s.p(43, 22, BR[4])
    s.r(49, 21, 55, 26, BE[2]); s.hl(49, 55, 21, BE[3]); s.r(51, 19, 53, 20, BE[1]); s.p(56, 23, BE[1])
    # counter top, lit
    grain(s, 1, 27, 86, 31, WD, 3, base=3, dark=2, light=4, density=0.4)
    s.hl(1, 86, 27, WD[2]); s.hl(1, 86, 31, WD[4]); s.hl(1, 86, 32, WD[1])
    # sink with tap
    s.r(8, 28, 25, 31, RK[2]); s.hl(8, 25, 28, RK[1]); s.r(10, 29, 23, 30, RK[1]); s.p(12, 29, RK[3])
    s.vl(16, 23, 28, RK[3]); s.hl(16, 19, 23, RK[3]); s.p(19, 24, RK[2]); s.p(16, 23, RK[4])
    # hob on the right
    s.r(62, 28, 84, 31, RK[1])
    for bx in (65, 75):
        s.r(bx, 28, bx + 6, 30, RK[0]); s.hl(bx + 1, bx + 5, 29, CU[2]); s.p(bx + 3, 29, CU[3])
    # lower cupboards: teal doors and drawers; the oven under the hob
    s.r(2, 33, 85, 57, TL[2])
    for x0 in (3, 17):
        raised(s, x0, 34, x0 + 12, 56, TL, 3)
        panel(s, x0 + 3, 37, x0 + 9, 53, TL, 2)
        s.vl(x0 + 10, 43, 46, BR[3]); s.p(x0 + 10, 43, BR[4])
    for k, y0 in enumerate((34, 42, 50)):
        raised(s, 31, y0, 59, y0 + 6, TL, 3)
        s.hl(42, 48, y0 + 3, BR[3]); s.p(42, y0 + 3, BR[4])
    s.r(61, 34, 84, 56, RK[3]); s.hl(61, 84, 34, RK[4]); s.vl(84, 34, 56, RK[2])
    s.hl(64, 81, 36, RK[1]); s.p(64, 36, RK[4])
    s.r(64, 39, 81, 53, RK[0]); s.r(65, 40, 80, 52, CU[1]); s.r(66, 47, 79, 51, CU[2])
    s.hl(66, 79, 46, CU[3]); s.p(67, 41, RK[3]); s.p(68, 41, RK[3])
    # plinth
    s.r(2, 57, 85, 61, WD[1]); s.hl(2, 85, 57, WD[0]); s.hl(2, 85, 61, WD[0])
    return outline(s).im


def fridge():
    s = S(36, 70)
    # top face, rounded body in white enamel
    s.r(3, 1, 32, 5, CR[4]); s.hl(4, 31, 1, CR[3]); s.hl(3, 32, 5, CR[3])
    s.r(2, 6, 33, 65, CR[3])
    s.vl(2, 6, 65, CR[4]); s.vl(3, 6, 65, CR[4]); s.vl(32, 6, 65, CR[2]); s.vl(33, 6, 65, CR[1])
    # freezer and main doors, the seam between
    s.hl(2, 33, 23, CR[1]); s.hl(2, 33, 24, CR[2])
    for (y0, y1) in ((9, 20), (28, 56)):
        s.vl(28, y0, y1, RK[3]); s.vl(29, y0, y1, RK[2]); s.p(28, y0, RK[4])
    # little display, magnets and a drawing
    s.r(7, 10, 16, 15, TL[0]); s.r(8, 11, 15, 14, TL[1]); s.hl(9, 13, 12, GL[3]); s.p(14, 13, BE[3])
    s.r(7, 30, 15, 39, CR[4]); s.hl(7, 15, 30, CR[2]); s.vl(15, 30, 39, CR[2])
    s.r(8, 35, 10, 38, LF[3]); s.r(11, 33, 13, 38, BE[3]); s.p(9, 32, BR[3]); s.p(10, 32, BR[4])
    s.p(11, 29, BE[2]); s.r(19, 33, 21, 35, BR[3]); s.p(19, 33, BR[4]); s.r(18, 42, 20, 44, TL[3]); s.p(18, 42, TL[4])
    s.r(8, 46, 16, 50, CR[4]); s.hl(9, 15, 48, RK[2]); s.p(12, 45, BE[3])
    # kick plate and feet
    s.r(2, 60, 33, 65, RK[2]); s.hl(2, 33, 60, RK[3])
    for x in range(5, 31, 3):
        s.vl(x, 62, 64, RK[1])
    s.r(4, 66, 7, 67, RK[1]); s.r(28, 66, 31, 67, RK[1])
    return outline(s).im


def table():
    s = S(44, 42)
    # legs first (the back ones peep out under the top)
    for x0, top in ((4, 22), (37, 22)):
        s.r(x0, top, x0 + 2, 39, WD[2]); s.vl(x0, top, 39, WD[3]); s.vl(x0 + 2, top, 39, WD[1])
    # top: lit grain, rim
    grain(s, 1, 2, 42, 17, WD, 5, base=3, dark=2, light=4, density=0.4)
    s.hl(1, 42, 2, WD[2]); s.hl(1, 42, 17, WD[4]); s.vl(1, 2, 17, WD[3])
    for y in (6, 11):
        s.hl(2, 41, y, WD[2])
    # apron under the top
    s.r(1, 18, 42, 22, WD[2]); s.hl(1, 42, 18, WD[1]); s.hl(1, 42, 22, WD[1])
    # a cream runner, a jug of flowers, two plates
    s.r(16, 2, 27, 17, CR[3]); s.vl(16, 2, 17, CR[4]); s.vl(27, 2, 17, CR[2])
    for y in range(4, 17, 3):
        s.p(21, y, BE[3]); s.p(22, y, BE[3])
    s.r(19, 6, 24, 12, TL[3]); s.vl(19, 6, 12, TL[4]); s.vl(24, 6, 12, TL[1]); s.hl(19, 24, 12, TL[1])
    leaves(s, 21.5, 4, 4, 3, LF, 3, n=10)
    for fx, fy in ((19, 2), (23, 3), (21, 1)):
        s.p(fx, fy, BR[4]); s.p(fx + 1, fy, BR[3])
    for px in (6, 31):
        s.r(px, 8, px + 6, 12, CR[4]); s.hl(px, px + 6, 12, CR[2]); s.r(px + 2, 9, px + 4, 11, CR[3])
    return outline(s).im


def chair_e():
    """A dining chair with its back on the left, seen from the side, seat facing east."""
    s = S(18, 34)
    # back posts and slats
    s.r(2, 1, 4, 31, WD[2]); s.vl(2, 1, 31, WD[3]); s.vl(4, 1, 31, WD[1]); s.r(2, 1, 4, 1, WD[4])
    for y in (5, 9, 13):
        s.r(2, y, 4, y + 1, WD[3]); s.p(2, y, WD[4])
    # seat with a red cushion
    s.r(2, 17, 15, 20, WD[2]); s.hl(2, 15, 20, WD[1])
    cushion(s, 4, 14, 15, 18, BE, 3)
    # legs and a stretcher
    s.r(13, 21, 15, 31, WD[2]); s.vl(13, 21, 31, WD[3]); s.vl(15, 21, 31, WD[1])
    s.hl(5, 12, 26, WD[2]); s.hl(5, 12, 27, WD[1])
    return outline(s).im


def cafe_table():
    s = S(30, 36)
    # pedestal and foot
    s.r(12, 12, 17, 30, WD[2]); s.vl(12, 12, 30, WD[3]); s.vl(17, 12, 30, WD[1]); s.vl(13, 14, 28, WD[4])
    s.r(6, 30, 23, 33, WD[2]); s.hl(7, 22, 30, WD[3]); s.hl(6, 23, 33, WD[1])
    # round top from above (faceted), with its edge showing
    s.poly([(5, 2), (24, 2), (28, 6), (28, 9), (24, 12), (5, 12), (1, 9), (1, 6)], WD[3])
    s.r(2, 10, 27, 12, WD[2]); s.hl(5, 24, 13, WD[1]); s.hl(3, 26, 12, WD[1])
    grain(s, 4, 3, 25, 8, WD, 2, base=3, dark=2, light=4, density=0.3)
    s.hl(5, 24, 2, WD[4]); s.hl(3, 26, 9, WD[4])
    # a mug of something hot
    s.r(13, 4, 17, 8, CR[4]); s.vl(17, 4, 8, CR[2]); s.hl(13, 17, 8, CR[2]); s.r(14, 4, 16, 4, WD[1])
    s.p(18, 5, CR[3]); s.p(18, 6, CR[3]); s.p(15, 2, CR[3]); s.p(14, 1, CR[2])
    return outline(s).im


def books():
    s = S(42, 66)
    grain(s, 1, 1, 40, 62, WD, 6, vertical=True, base=2, dark=1, light=3, density=0.3)
    s.r(1, 1, 40, 4, WD[3]); s.hl(1, 40, 1, WD[4]); s.hl(1, 40, 4, WD[1])
    s.vl(1, 5, 62, WD[3]); s.vl(40, 5, 62, WD[1])
    rnd = random.Random(11)
    cols = [BE, TL, LF, BR, R["violet"], CU, GL]
    for top, bot in ((6, 20), (23, 38), (41, 56)):
        s.r(4, top, 37, bot, WD[0])                             # the shelf's dark back
        x = 5
        while x < 36:
            bw = rnd.choice((2, 3, 3, 4))
            if x + bw > 37: break
            bh = rnd.randrange(bot - top - 6, bot - top)
            rp = rnd.choice(cols)
            if rnd.random() < 0.12:                             # a book leaning over
                s.poly([(x, bot), (x + 3, bot), (x + 8, bot - bh + 3), (x + 5, bot - bh + 3)], rp[2])
                x += 8; continue
            s.r(x, bot - bh, x + bw - 1, bot, rp[2]); s.vl(x, bot - bh, bot, rp[3])
            s.hl(x, x + bw - 1, bot - bh, rp[4] if rp is not BR else rp[3])
            s.hl(x, x + bw - 1, bot - bh + 3, rp[1] if bw > 2 else rp[2])
            x += bw
        s.r(3, bot + 1, 38, bot + 2, WD[3]); s.hl(3, 38, bot + 1, WD[4])       # the shelf board, lit
    s.r(3, 57, 38, 62, WD[2]); raised(s, 6, 58, 35, 61, WD, 2)
    s.r(2, 63, 5, 64, WD[1]); s.r(36, 63, 39, 64, WD[1])
    return outline(s).im


def curator_desk():
    s = S(56, 46)
    # desk top
    grain(s, 1, 17, 54, 24, WD, 4, base=3, dark=2, light=4, density=0.4)
    s.hl(1, 54, 17, WD[2]); s.hl(1, 54, 24, WD[4]); s.vl(1, 17, 24, WD[3])
    # front: a knee hole on the left, drawers on the right
    s.r(1, 25, 54, 43, WD[2]); s.hl(1, 54, 25, WD[1])
    s.r(5, 27, 30, 43, WD[0]); s.hl(5, 30, 27, R["ink"][0])
    s.r(1, 26, 4, 43, WD[2]); s.vl(1, 26, 43, WD[3])
    for k, y0 in enumerate((27, 33, 39)):
        raised(s, 33, y0, 52, y0 + 4, WD, 2)
        s.r(41, y0 + 2, 44, y0 + 2, BR[3]); s.p(41, y0 + 2, BR[4])
    s.vl(54, 25, 43, WD[1])
    # the terminal: cream casing, glowing screen with lines of text
    s.r(6, 1, 27, 15, CR[3]); s.hl(6, 27, 1, CR[4]); s.vl(6, 1, 15, CR[4]); s.vl(27, 2, 15, CR[2])
    s.r(8, 3, 25, 12, TL[0]); s.r(9, 4, 24, 11, GL[1])
    for y, L in ((5, 12), (7, 9), (9, 13)):
        s.hl(10, 10 + L, y, GL[3])
    s.p(10, 5, GL[4]); s.hl(9, 24, 4, GL[2])
    s.r(14, 15, 19, 16, CR[2]); s.r(9, 16, 24, 17, CR[3]); s.hl(9, 24, 17, CR[2])
    s.r(11, 19, 22, 21, RK[3]); s.hl(11, 22, 19, RK[4])
    for x in range(12, 22, 2):
        s.p(x, 20, RK[1])
    # a brass lamp and a mug
    s.vl(46, 8, 18, BR[2]); s.r(43, 18, 49, 19, BR[2]); s.hl(43, 49, 18, BR[3])
    s.poly([(41, 4), (49, 4), (51, 9), (39, 9)], BR[3]); s.hl(41, 49, 4, BR[4]); s.hl(39, 51, 9, BR[1])
    s.hl(42, 48, 10, BR[4])
    s.r(32, 13, 36, 17, BE[2]); s.vl(32, 13, 17, BE[3]); s.p(37, 14, BE[2]); s.p(37, 15, BE[2]); s.hl(32, 36, 13, BE[1])
    return outline(s).im


def tree_tub():
    s = S(32, 62)
    # trunk
    s.r(14, 26, 17, 46, WD[2]); s.vl(14, 26, 46, WD[3]); s.vl(17, 26, 46, WD[1])
    s.p(15, 34, WD[1]); s.p(16, 40, WD[1]); s.p(13, 30, WD[2]); s.p(12, 29, WD[2])
    # canopy: two overlapping leaf balls
    leaves(s, 13, 15, 10, 10, LF, 1)
    leaves(s, 18, 12, 11, 10, LF, 2)
    leaves(s, 15, 22, 11, 6, LF, 3)
    # pot: terracotta, a lit rim, narrowing to the foot
    s.r(5, 45, 26, 48, CU[3]); s.hl(5, 26, 45, CU[4]); s.hl(5, 26, 48, CU[1])
    s.r(7, 46, 24, 46, SO[1])
    for y in range(49, 60):
        k = (y - 49) // 4
        s.r(7 + k, y, 24 - k, y, CU[2])
        s.p(7 + k, y, CU[3]); s.p(8 + k, y, CU[3]); s.p(24 - k, y, CU[1])
    s.hl(9, 22, 52, CU[1]); s.hl(9, 22, 53, CU[3])
    s.hl(9, 22, 60, CU[1])
    return outline(s).im


PIECES = {"bed": bed, "wardrobe": wardrobe, "footlocker": footlocker, "armchair": armchair, "plants": plants,
          "shower": shower, "toilet": toilet, "bath_sink": bath_sink, "kitchenette": kitchenette, "fridge": fridge,
          "table": table, "chair_e": chair_e, "sofa": sofa, "cafe_table": cafe_table, "books": books,
          "curator_desk": curator_desk, "tree_tub": tree_tub}


def main(out):
    os.makedirs(out, exist_ok=True)
    for name, fn in PIECES.items():
        fn().save(os.path.join(out, name + ".png"))
    mirror(chair_e()).save(os.path.join(out, "chair_w.png"))
    print("wrote", len(PIECES) + 1, "pieces to", out)


if __name__ == "__main__":
    main(OUT)
