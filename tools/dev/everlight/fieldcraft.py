"""Village fittings and trees. Drawn at 24 px to the tile with the same
materials, west light and small clusters of wear as the houses in rafters.
Bottom centres are fixed by settlers.sprite and the collision survey.
"""

from math import cos, sin, tau

from PIL import Image

import settlers
from rafters import (
    BRASS,
    CEDAR,
    CHALK,
    CLAY,
    FIR,
    HERE,
    INK,
    IRON,
    JUNIPER,
    OAK,
    PETROL,
    PINE,
    PITCH,
    PLUM,
    SAND,
    SEA,
    STONE,
    Joiner,
    awning,
    barrel,
    footgrass,
    notice,
    outcrop,
    pennant,
    ramp,
)

LEAF = ramp('1d2d2a 183f30 235632 336d34 4f8c3f 75a047 9ab44e b8c969 ddd978')
SAGE = ramp('1a2e32 1d3c38 2c5341 38694f 4a8258 649c60 84b96b acc36d cdd681')
NEEDLE = ramp('202739 213744 264842 285846 336c4c 437e56 569766 7cab68 a5bf74')
TWIG = ramp('3d2927 513427 684331 83543a 9a6442 b77945 ca8d4d d9aa64 e2c583')
BLOOM = ramp('572f3a 733344 934457 b85469 d47777 e99592 f2afa1 f8c3ab f9d1ad')
VIOLET = ramp('251c35 2b2748 333364 434d85 565d9e 6971b1 938cc6 b8a3d0 ccbbd6')
BLUE = ramp('152137 1a3041 22435c 2e5271 366c87 498f9b 69aab2 93c9cd caebd1')

ART = {}


def item(key, width, height):
    def bind(paint):
        def draw():
            a = Joiner(width, height, 13 + settlers_id(key))
            paint(a)
            return a.im

        ART[key] = draw
        return paint

    return bind


def settlers_id(key):
    return (settlers.GROVE + settlers.WAYSIDE).index(key)


def preview(names, columns, scale, file):
    names = names.split()
    w = 99 * columns
    h = 100 * ((len(names) + columns - 1) // columns)
    page = Image.new('RGBA', (w, h), '#819058')
    for i, key in enumerate(names):
        im = ART[key]()
        page.alpha_composite(
            im, (99 * (i % columns) + (99 - im.width) // 2, (1 + i // columns) * 100 - im.height - 4)
        )
    page.resize((w * scale, h * scale), Image.Resampling.NEAREST).save(file)


def frond(a, x, y, s, dx, dy, p=LEAF):
    # Bent, tapering spray of leaves.
    for i in range(12):
        u = x + round(dx * i / 11)
        v = y + round(dy * i / 11 - 2 * sin(i * tau / 22))
        a.dot(u, v, p[s - 1])
        if i % 3 != 1:
            continue
        a.line(u, v, u + 1, v + 2, p[s - 1])
        a.line(u, v, u + 2, v + 1, p[s])
        a.line(u - 2, v, u, v - 1, p[s + 1])


def tuft(a, x, y, w, h, p=LEAF, k=0, flakes=False):
    # Small overlapping groups have their own ledges of light. There is
    # no symmetric outline around the tree as a whole.
    for j in range(-h, h + 1):
        m = abs(j) / h
        half = round(w * (1 - m * m) ** 0.53) + a.r.choice([-1, 0, 0, 1])
        v = 2 if j < 0 else 1
        a.line(x - half, y + j, x + half, y + j, p[max(0, min(5, v + k))])
    for j in range(h, -h - 1, -3):
        half = round(w * (1 - (j / h) ** 2) ** 0.5)
        if half < 1:
            continue
        for i in range(-half, half + 1, 4):
            u = x + i + a.r.randrange(-1, 2)
            v = y + j + a.r.randrange(-1, 2)
            t = round(3.5 - 2 * j / h - i / w) + k
            t = max(1, min(7, t + a.r.choice([-1, 0, 0, 0, 1])))
            side = a.r.choice([-1, 1])
            a.line(u - 1, v + 2, u + 1, v + 2, p[max(0, t - 2)])
            a.line(u - 2, v + 1, u + 2, v + 1, p[t - 1])
            a.line(u - 1, v, u + 1, v, p[t])
            a.dot(u + side, v - 1, p[t + 1])
            a.dot(u - side * 2, v, p[t - 1])
            if a.r.randrange(2):
                a.dot(u + 1, v + 1, p[max(1, t - 1)])
            if flakes and a.r.randrange(7) == 0:
                a.line(u - 1, v, u, v - 1, BLOOM[6])
                a.line(u, v, u + 1, v + 1, BLOOM[4])
                a.dot(u, v, CHALK[7])


def bough(a, points, w=3):
    for col, weight in ((0, 2 * w + 1), (2, 2 * w - 1), (3, w)):
        a.d.line(points, TWIG[col], weight, joint='curve')
    a.d.line([(x - w + 1, y) for x, y in points], TWIG[5], 1)


def trunk(a, x, y, top, p=TWIG, bend=-1):
    for sign in (-1, 1):
        bough(a, [(x + sign * 2, y - 10), (x + sign * 6, y - 5), (x + sign * 11, y - 2)], 2)
    for z in range(y - top):
        dx = x + bend * (z // 14)
        r = 4 + max(0, (8 - z) // 2) - int(z > 23)
        a.line(dx - r, y - z, dx + r, y - z, p[0])
        for i in range(-r + 1, r):
            k = 2 + int(i < 1) + int(i < -1)
            if (i + (z // 6)) % 4 == 0:
                k -= 1
            if i == -r + 1:
                k += 1
            if z > 14:
                k -= 1
            a.dot(dx + i, y - z, p[k])
    a.line(x - 5, y - 1, x - 1, y - 7, p[2])
    a.line(x + 1, y - 1, x, y - 6, p[4])
    for i in (-1, 1):
        for z in range(5):
            u = x + i * (z + 5)
            a.line(u, y - 1, u + a.r.randint(-2, 2), y - a.r.randint(3, 6), LEAF[a.r.randint(2, 4)])


def stonefruit(a, x, y):
    for j, v in enumerate([1, 2, 2, 2, 2, 1]):
        a.line(x - v, y + j, x + v, y + j, OAK[1])
        if j < 5:
            a.line(x + 1 - v, y + j, x + v, y + j, CEDAR[5 if j < 4 else 4])
    a.box(x - 1, y + 1, x + 1, y + 2, BRASS[5])
    a.dot(x - 1, y + 1, BRASS[7])
    a.line(x, y, x - 1, y - 2, TWIG[2])
    a.line(x, y - 1, x + 2, y - 2, LEAF[6])


def orchard(a, flower=False):
    trunk(a, 38, 80, 24, bend=0)
    bough(a, [(37, 71), (46, 61), (49, 47), (63, 37)])
    bough(a, [(37, 67), (29, 61), (23, 57), (21, 43)])
    bough(a, [(36, 62), (33, 49), (28, 39)], 2)
    parts = [
        (26, 44, 18, 14),
        (51, 44, 14, 10),
        (40, 31, 19, 18),
        (22, 33, 14, 12),
        (59, 33, 12, 11),
        (13, 48, 10, 10),
        (46, 53, 11, 9),
        (31, 54, 13, 8),
        (59, 46, 12, 9),
        (16, 39, 9, 8),
        (34, 39, 14, 11),
        (48, 34, 13, 11),
        (22, 26, 12, 12),
        (58, 25, 9, 9),
        (41, 22, 13, 11),
        (35, 13, 13, 10),
        (47, 16, 8, 7),
    ]
    for i, (x, y, r, h) in enumerate(parts):
        pal = LEAF if i % 4 else SAGE
        if flower and i > 3 and i % 3:
            pal = BLOOM
        tuft(a, x, y, r, h, pal, (-2 if i < 5 else (-1 if i < 10 else 0)), flower)
    if not flower:
        for x, y in [
            (9, 48),
            (20, 32),
            (31, 17),
            (25, 43),
            (42, 52),
            (53, 36),
            (54, 21),
            (64, 41),
            (37, 32),
            (34, 54),
            (16, 39),
        ]:
            stonefruit(a, x, y)


@item('citrus', 76, 84)
def citrus(a):
    orchard(a)


@item('blossom', 78, 82)
def blossom(a):
    orchard(a, True)


@item('willow', 83, 89)
def willow(a):
    trunk(a, 42, 86, 25, bend=1)
    bough(a, [(43, 70), (34, 64), (30, 54), (17, 34)])
    bough(a, [(43, 65), (53, 56), (54, 43), (68, 31)])
    for x, y, w, h in [
        (27, 37, 18, 16),
        (54, 34, 20, 16),
        (40, 22, 25, 16),
        (18, 31, 13, 10),
        (45, 13, 15, 10),
        (62, 24, 12, 10),
        (34, 23, 15, 12),
    ]:
        tuft(a, x, y, w, h, SAGE, -1)
    for x, y, n, s in [
        (14, 24, 35, 1),
        (56, 38, 33, 2),
        (69, 29, 36, 1),
        (34, 30, 23, 2),
        (19, 35, 36, 2),
        (29, 37, 30, 1),
        (42, 23, 31, 2),
        (57, 18, 31, 2),
        (29, 15, 32, 3),
        (47, 14, 32, 3),
        (17, 22, 31, 3),
        (66, 25, 29, 2),
    ]:
        for i in range(-6, 7, 2):
            lean = (3 if x > 40 else -4) + i // 2
            length = n + a.r.randrange(-6, 7) - abs(i) * 2
            k = max(1, s + 1 + a.r.randint(-1, 1))
            for j in range(length):
                xx = x + i + round(lean * (1 - (1 - j / length) ** 2))
                v = y + j + abs(i) // 2
                t = max(0, k - (j * 3 // length))
                if j < length - 4:
                    a.line(xx - 1, v, xx + 1, v, SAGE[t])
                a.dot(xx, v, SAGE[t + 1])
                if j % 4 in (0, 1) and j < length - 2:
                    a.dot(xx - 1, v, SAGE[t + 2])

    for x, y, w, h in [(39, 14, 11, 10), (27, 20, 12, 9), (61, 22, 10, 7), (49, 17, 11, 10), (18, 28, 10, 7)]:
        tuft(a, x, y, w, h, SAGE, 0)


@item('cedar', 54, 77)
def cedar(a):
    trunk(a, 27, 75, 15, bend=0)
    for level, (y, r) in enumerate(((47, 24), (39, 22), (30, 17), (22, 14), (15, 11), (10, 8), (6, 5))):
        for side in (-1, 1):
            d = a.r.randint(-2, 2)
            for size in range(r, -1, -1):
                frac = size / r
                x = 27 + side * size
                top = y - 8 + round(frac * 13) + d
                tip = round((frac**0.78) * 9 - max(0, frac - 0.67) * 29)
                bottom = y + 4 + tip + d - (size % 5) // 2
                bottom = max(top + 1, bottom)
                if x == 27:
                    bottom += 2
                k = (5 if side < 0 else 4) + a.r.choice([-1, 0, 0, 1])
                a.line(x, top, x, bottom, NEEDLE[1])
                if bottom - top > 2:
                    a.line(x, top + 1, x, bottom - 2, NEEDLE[k - 1])
                if size % 4 != 0 and bottom - top > 5:
                    a.line(x, top + 1, x, bottom - 5, NEEDLE[k])
                if 0 < size < r - 3 and (size + level) % 2 == 1:
                    a.line(x, top + 1, x + side * 2, top + 5, NEEDLE[k + 1])
                    a.dot(x, top + 1, NEEDLE[k + 2])
        for s in range(3):
            x = 25 + s * 2
            a.line(x, y - 4, x - 1 + s, y + 7 - s, NEEDLE[2 + s % 2], 2)
            a.line(x - 1, y + 1, x - 1 + s, y + 6, NEEDLE[4])
        if level > 0:
            for q in range(r // 2):
                x = a.r.randint(-r + 3, r - 3)
                dy = y + abs(x) // 2 + a.r.randint(-3, 3)
                a.line(27 + x, dy, 27 + x + (-2 if x < 0 else 2), dy + 3, NEEDLE[6 if x < 0 else 5])
    a.line(26, 0, 27, 8, NEEDLE[4], 3)
    a.line(25, 2, 24, 6, NEEDLE[5])


@item('lamp', 25, 55)
def lamp(a):
    a.beam(2, 1, 6, 53, OAK, 4, True)
    a.beam(0, 49, 8, 54, IRON, 4)
    a.line(5, 17, 15, 6, OAK[1], 4)
    a.line(5, 17, 15, 6, PINE[4], 2)
    a.beam(0, 4, 23, 8, OAK, 5, True)
    a.line(18, 7, 18, 15, IRON[1], 2)
    a.lamp(18, 16)


@item('bench', 45, 27)
def bench(a):
    for x in (3, 36):
        a.beam(x, 1, x + 4, 23, OAK, 3)
        a.beam(x + 1, 18, x + 6, 26, OAK, 3, True)
    for y in (1, 7, 13, 17):
        a.beam(1, y, 43, y + 4, OAK, 5, True)
    a.line(1, 20, 43, 20, PINE[5])
    a.line(3, 21, 41, 21, OAK[2])
    for x in (0, 40):
        a.beam(x, 9, x + 4, 18, OAK, 4)


@item('planter', 33, 21)
def planter(a):
    a.siding(2, 10, 30, 20, OAK, 5)
    a.beam(0, 10, 32, 13, OAK, 4, True)
    for x in (8, 16, 24):
        tuft(a, x, 7, 6, 4, LEAF, 0, True)
        a.box(x - 2, 3, x + 2, 5, CEDAR[4])
        a.line(x - 1, 3, x + 1, 3, BRASS[7])
        a.dot(x + 1, 5, BRASS[4])


@item('well', 50, 59)
def well(a):
    a.stonework(4, 35, 45, 56, STONE, 6, 9)
    a.beam(2, 43, 47, 47, STONE, 5)
    a.box(5, 34, 44, 42, IRON[2], STONE[5])
    a.box(6, 35, 43, 41, NEEDLE[1])
    a.line(10, 40, 22, 40, BLUE[4])
    for x in (6, 39):
        a.beam(x, 15, x + 4, 42, OAK, 5)
        a.beam(x - 2, 26, x + 6, 30, OAK, 3)
    a.beam(2, 27, 48, 30, OAK, 4, True)
    for i in range(17, 28):
        a.line(i, 26, i, 31, SAND[5 if i % 2 else 3])
    a.line(23, 31, 23, 40, SAND[6], 2)
    a.slope(2, 3, 47, 17, PETROL, course=6)
    a.beam(34, 40, 44, 52, OAK, 4)
    a.beam(33, 41, 45, 44, IRON, 4)
    a.beam(34, 49, 44, 52, IRON, 4)


@item('pots', 27, 23)
def pots(a):
    for x, y in ((17, 18), (7, 22)):
        a.poly([(x - 6, y - 10), (x + 6, y - 10), (x + 4, y), (x - 4, y)], CEDAR[4], CEDAR[2])
        a.line(x - 3, y - 7, x - 2, y - 2, CEDAR[6], 2)
        a.beam(x - 7, y - 11, x + 7, y - 8, CEDAR, 5)
        tuft(a, x, y - 12, 6, 4, LEAF, 0, True)


@item('tackle', 31, 33)
def tackle(a):
    barrel(a, 21, 30, 9)
    for x in (17, 21, 25):
        a.line(x, 5, x - 3, 17, SAND[6], 2)
        a.line(x - 2, 17, x - 3, 17, CEDAR[5])
    a.beam(0, 16, 16, 31, OAK, 4)
    a.beam(0, 17, 17, 20, OAK, 5)
    for i in range(3):
        a.d.ellipse((2 + i, 18 + i, 16 - i, 32 - i), outline=SAND[2 if i == 1 else 5])


@item('fruit', 37, 24)
def fruit(a):
    a.box(1, 7, 35, 20, OAK[2], OAK[1])
    for i in range(3):
        for j in range(5):
            x, y = 5 + j * 6 + a.r.randint(-1, 1), 2 + i * 4 + a.r.randint(-1, 1)
            if j < 3:
                stonefruit(a, x, y)
            else:
                tuft(a, x, y + 3, 3, 2, LEAF, 0)
    a.beam(0, 14, 36, 18, OAK, 5, True)
    a.beam(0, 19, 36, 23, OAK, 4, True)


@item('cart', 53, 38)
def cart(a):
    a.beam(8, 23, 12, 35, OAK, 3)
    a.beam(5, 19, 52, 23, OAK, 4, True)
    a.box(2, 14, 38, 22, OAK[3], OAK[1])
    a.sack(14, 24)
    for x in (26, 31, 36):
        tuft(a, x, 10, 5, 4, LEAF)
        stonefruit(a, x, 9)
    for y in (12, 17):
        a.beam(1, y, 40, y + 4, OAK, 5, True)
    for i in range(4):
        dx, dy = round(cos(tau * i / 8) * 9), round(sin(tau * i / 8) * 9)
        a.line(24 - dx, 27 - dy, 24 + dx, 27 + dy, OAK[1], 3)
        a.line(24 - dx, 27 - dy, 24 + dx, 27 + dy, OAK[5])
    for r, k in ((10, 0), (9, 4), (8, 5), (7, 1)):
        a.d.ellipse((24 - r, 27 - r, 24 + r, 27 + r), outline=OAK[k])
    a.box(22, 25, 26, 29, IRON[4], IRON[0])


@item('market', 81, 71)
def market(a):
    a.siding(6, 42, 74, 68, JUNIPER, 7)
    for x in (5, 70):
        a.beam(x, 15, x + 5, 68, OAK, 4, True)
        a.brace(x + 3, 36, x + (16 if x < 15 else -10), 22)
    a.beam(7, 20, 73, 25, OAK, 4)
    a.sack(20, 51)
    a.sack(31, 51)
    for x in (39, 45, 51):
        for y in (39, 44):
            stonefruit(a, x, y)
    a.herbpot(61, 51, CEDAR)
    a.beam(3, 49, 76, 54, PINE, 5, True)
    a.beam(5, 64, 75, 68, OAK, 4, True)
    awning(a, 1, 79, 5, (FIR, CHALK), 10)


@item('notice', 41, 46)
def board(a):
    for x in (4, 31):
        a.beam(x, 7, x + 5, 45, OAK, 4, True)
    a.slope(2, 3, 38, 9, CLAY, course=4)
    a.siding(3, 12, 37, 33, OAK, 6)
    a.beam(2, 29, 38, 33, OAK, 3)
    a.box(6, 14, 17, 26, CHALK[6], CHALK[2])
    a.line(8, 18, 15, 18, OAK[3])
    a.line(8, 21, 12, 21, OAK[3])
    a.dot(12, 15, IRON[2])
    notice(a, 19, 12, 14)


@item('bees', 41, 32)
def bees(a):
    for x, y in ((2, 3), (20, 7)):
        for t in range(y + 4, y + 21, 5):
            a.beam(x, t, x + 17, t + 4, PINE, 5, True)
        a.beam(x - 1, y, x + 18, y + 5, FIR, 5, True)
        a.line(x + 5, y + 20, x + 12, y + 20, OAK[0], 2)


@item('pennant', 35, 48)
def flag(a):
    a.beam(1, 2, 5, 47, OAK, 4)
    a.beam(0, 6, 32, 10, OAK, 4, True)
    pennant(a, 20, 10, 18, 27, CEDAR)
    a.beam(0, 42, 7, 47, IRON, 4)
    a.box(1, 0, 5, 4, BRASS[5], OAK[1])


@item('mossrock', 39, 26)
def mossrock(a):
    outcrop(a, 3, 0, 28, 22, 22)
    outcrop(a, 20, 10, 17, 14, 24)
    outcrop(a, 1, 13, 16, 11, 23)
    footgrass(a, 23, 24, 6)


@item('bole', 33, 25)
def bole(a):
    a.siding(6, 7, 26, 20, TWIG, 5)
    for i in (-1, 1):
        a.brace(16 + 6 * i, 13, 16 + 13 * i, 22, TWIG)
    for rad, c in ((11, 1), (9, 4), (8, 6), (6, 5), (4, 6), (2, 4)):
        a.d.ellipse((16 - rad, 8 - rad // 2, 16 + rad, 8 + rad // 2), fill=TWIG[c])
    footgrass(a, 12, 23, 8)
    frond(a, 17, 17, 3, -12, 4)


@item('roses', 33, 24)
def roses(a):
    for x, y in ((16, 10), (10, 13), (24, 14), (16, 16)):
        tuft(a, x, y, 7, 6, LEAF, -1, True)
    for x, y in ((9, 9), (22, 11), (12, 14), (16, 6)):
        a.box(x - 2, y - 1, x + 2, y + 1, BLOOM[3])
        a.box(x - 1, y - 2, x + 1, y + 2, BLOOM[4])
        a.line(x - 1, y - 1, x, y - 1, BLOOM[6])


def fieldflowers(a, col, h):
    for i in range(6):
        x = a.r.randint(3, a.w - 4)
        t = a.r.randint(2, 7)
        a.line(x, t, a.w // 2 + a.r.randint(-6, 6), h, LEAF[2], 2)
        a.line(x, t + 3, x, t + 5, LEAF[6])
        a.line(x - 2, t, x + 2, t, col[5])
        a.line(x, t - 2, x, t + 1, col[6])
        a.dot(x, t, BRASS[5])
    footgrass(a, a.w // 2, h, 6)


@item('bells', 20, 18)
def bells(a):
    fieldflowers(a, PLUM, 16)


@item('rushes', 20, 23)
def rushes(a):
    footgrass(a, 10, 21)
    for i in range(14):
        x = a.r.randint(2, 17)
        t = a.r.randint(2, 17)
        a.line(x, t, (x + 11) // 2, 21, LEAF[a.r.randint(1, 5)])
        if t < 8:
            a.line(x, t, x, t + 4, OAK[3], 2)
            a.dot(x, t, BRASS[5])


@item('lotus', 22, 14)
def lotus(a):
    for x, y in ((6, 8), (15, 10), (14, 5)):
        a.d.ellipse((x - 5, y - 2, x + 5, y + 2), SAGE[4], SAGE[1])
        a.line(x - 3, y - 1, x, y - 1, SAGE[6])
    a.box(7, 3, 11, 5, BLOOM[4])
    a.line(7, 3, 11, 3, BLOOM[7])
    a.dot(9, 4, BRASS[6])


@item('daisies', 18, 14)
def daisies(a):
    fieldflowers(a, CHALK, 12)


@item('fern', 22, 16)
def fern(a):
    for i in (-1, 1):
        for j in range(3):
            frond(a, 10, 13, 3 + j, (9 - 3 * j) * i, -3 - 4 * j)


@item('ochre', 42, 35)
def ochre(a):
    for x, y, r, h, seed in ((5, 1, 30, 25, 10), (0, 15, 23, 17, 12), (21, 19, 20, 14, 13)):
        outcrop(a, x, y, r, h, seed, False)
    for y in range(a.h):
        for x in range(a.w):
            a.glaze(x, y, 5, CLAY[4])
    footgrass(a, 26, 33, 6)


@item('cactus', 23, 24)
def cactus(a):
    for x, y, end in ((11, 1, 22), (4, 7, 16), (18, 4, 13)):
        a.box(x - 2, y + 1, x + 2, end, LEAF[3], LEAF[1])
        a.line(x - 1, y + 1, x - 1, end - 1, SAGE[6])
        a.dot(x, y, LEAF[4])
        if x != 11:
            a.line(x, end - 1, 11, end, LEAF[1], 4)
            a.line(x, end - 1, 11, end, LEAF[4], 2)
    a.line(16, 3, 20, 3, CEDAR[6], 2)
    a.dot(17, 1, BRASS[6])
    footgrass(a, 12, 22, 4)


def vein(a, x, y, h, w, p):
    a.poly([(x - w, y), (x - w, y - h + 3), (x, y - h), (x + w, y - h + 4), (x + w, y)], p[4], p[1])
    a.line(x - w + 1, y - 1, x - w + 1, y - h + 4, p[6])
    a.line(x, y - h + 1, x - w + 2, y - h + 5, p[8])
    a.line(x + 1, y - 1, x + 1, y - h + 6, p[2])
    a.line(x - 1, y - h // 2, x - 1, y - h // 2 + 2, p[7])


@item('glass', 27, 33)
def glass(a):
    for x, y, h, w in ((8, 26, 19, 3), (14, 28, 26, 4), (20, 27, 14, 3), (9, 29, 10, 3)):
        vein(a, x, y, h, w, BRASS)
    outcrop(a, 2, 24, 14, 7, 17, False)
    outcrop(a, 12, 27, 13, 5, 18, False)


@item('cairn', 27, 33)
def cairn(a):
    for i, (x, y, w) in enumerate(((0, 23, 25), (3, 16, 19), (4, 10, 17), (9, 4, 10))):
        outcrop(a, x, y, w, 8, i + 26, False)


@item('dreamtree', 95, 88)
def dreamtree(a):
    trunk(a, 48, 85, 29, PITCH, 1)
    for pts in [[(47, 69), (31, 59), (23, 37)], [(48, 56), (72, 46), (78, 31)], [(46, 47), (35, 27)]]:
        for width, k in ((8, 0), (6, 3), (3, 5)):
            a.d.line(pts, PITCH[k], width, joint='curve')
    for x, y, w, h in (
        (47, 22, 23, 14),
        (18, 44, 13, 12),
        (33, 32, 17, 11),
        (58, 35, 21, 13),
        (72, 30, 13, 13),
        (79, 42, 12, 11),
        (50, 27, 15, 12),
        (47, 14, 13, 10),
    ):
        tuft(a, x, y, w, h, VIOLET if x % 2 else BLUE, -1)
        for dx in (-6, 2, 9):
            length = a.r.randrange(0, 19)
            if length < 7:
                continue
            a.line(x + dx, y + h - 2, x + dx, y + h + length, VIOLET[3])
            a.dot(x + dx, y + h + length - 1, BLUE[7])
    for x in (34, 45, 56):
        tuft(a, x, 79, 6, 4, BLUE, 0)


@item('caps', 30, 29)
def caps(a):
    for x, y in ((11, 2), (21, 10), (6, 15)):
        a.line(x, y + 4, x - 1, 25, VIOLET[1], 4)
        a.line(x - 1, y + 5, x - 2, 23, VIOLET[6], 2)
        for i in range(6):
            z = min(7, i + 3)
            a.line(x - z, y + i, x + z, y + i, VIOLET[6 - i])
        a.line(x - 4, y + 4, x - 2, y + 2, BLUE[7])
        a.line(x - 5, y + 6, x + 4, y + 6, BLUE[5])
    for x in (9, 17):
        tuft(a, x, 24, 5, 3, BLUE, -1)


@item('chime', 22, 22)
def chime(a):
    for n in (4, 9, 16):
        frond(a, 11, 20, 2, n - 11, -10, BLUE)
        a.line(n, 8, n + 1, 19, BLUE[2], 2)
        a.d.ellipse((n - 3, 3, n + 2, 10), VIOLET[5], VIOLET[1])
        a.line(n - 2, 6, n - 1, 5, BLUE[7])


@item('geode', 44, 36)
def geode(a):
    outcrop(a, 4, 4, 36, 28, 13, False)
    for x, y, w, h in ((12, 26, 4, 13), (22, 25, 4, 20), (30, 28, 4, 13)):
        vein(a, x, y, h, w, VIOLET)
    outcrop(a, 2, 21, 19, 12, 23, False)
    outcrop(a, 24, 22, 17, 12, 24, False)
    tuft(a, 21, 31, 8, 4, BLUE, -1)


def column(a, x, b, h, w=17):
    a.stonework(x - w // 2, b - h, x + w // 2, b, PITCH, 12, w + 2)
    for y in (b - h, b - 11, b - 6):
        a.beam(x - w // 2 - 2, y, x + w // 2 + 2, y + 5, INK, 4)
    for i in (-1, 1):
        a.line(x + i * (w // 2 - 3), b - h + 5, x + i * (w // 2 - 3), b - 14, PITCH[5 if i < 0 else 1])


@item('arch', 96, 83)
def arch(a):
    for x in (15, 81):
        column(a, x, 80, 51, 17)
    for i in range(13):

        def pt(t, r):
            return (47 + round(cos(t * tau / 26) * r), 36 - round(sin(t * tau / 26) * (r - 7)))

        a.poly([pt(i, 42), pt(i + 1, 42), pt(i + 1, 24), pt(i, 24)], PITCH[3 + i % 2], PITCH[1])
        a.line(*pt(i, 40), *pt(i + 1, 40), PITCH[6])
        a.line(*pt(i, 28), *pt(i + 1, 28), PITCH[2])
    for x in (15, 81):
        a.beam(x - 11, 31, x + 11, 36, INK, 5)
    for x, y in ((11, 22), (18, 16), (86, 26), (76, 15), (90, 68), (11, 66)):
        tuft(a, x, y, 7, 4, BLUE)
        frond(a, x, y, 4, -3, 13, BLUE)
    a.poly([(47, 1), (55, 8), (47, 18), (39, 8)], BRASS[4], INK[0])
    a.poly([(47, 4), (51, 8), (47, 14), (43, 8)], BLUE[5], BRASS[2])
    a.line(46, 6, 44, 8, BLUE[8])


@item('pillar', 33, 68)
def pillar(a):
    column(a, 16, 66, 62, 21)
    for h in (1, 10):
        a.beam(2, h, 30, h + 5, INK, 5)
    tuft(a, 20, 9, 10, 6, BLUE)
    frond(a, 24, 12, 4, 1, 11, BLUE)
    tuft(a, 11, 61, 8, 4, BLUE)


@item('ruins', 44, 37)
def ruins(a):
    column(a, 14, 36, 31, 16)
    column(a, 32, 36, 19, 13)
    tuft(a, 10, 7, 9, 5, BLUE)
    tuft(a, 33, 28, 8, 6, VIOLET, -1)
    frond(a, 14, 9, 4, 3, 13, BLUE)


@item('shelf', 42, 38)
def shelf(a):
    a.siding(10, 1, 26, 33, TWIG, 6)
    for x in (5, 32):
        a.brace(17, 22, x, 34, TWIG)
    for x, y in ((11, 11), (27, 16), (15, 22)):
        a.d.ellipse((x - 8, y - 3, x + 8, y + 3), VIOLET[6], VIOLET[1])
        a.d.ellipse((x - 6, y - 3, x + 6, y + 1), VIOLET[3])
    tuft(a, 16, 31, 8, 4, BLUE)


@item('woodpile', 48, 39)
def woodpile(a):
    a.box(2, 8, 45, 36, OAK[1])
    a.rack(3, 10, 4, 3)
    a.beam(0, 2, 47, 9, OAK, 4, True)
    a.beam(1, 34, 46, 38, OAK, 3, True)


@item('stores', 44, 36)
def stores(a):
    barrel(a, 29, 33)
    a.sack(13, 24)
    a.siding(2, 17, 23, 34, PINE, 7)
    a.beam(1, 15, 24, 19, OAK, 4)
    a.brace(5, 30, 19, 21, OAK)


@item('sign', 32, 39)
def sign(a):
    a.beam(13, 3, 18, 37, OAK, 4, True)
    for i, y in enumerate((7, 18)):
        edge = 0 if i == 0 else 31
        x = 6 if not i else 25
        a.poly([(edge, y + 4), (x, y - 1), (x, y + 9)], OAK[5], OAK[1])
        a.beam(5, y - 1, 26, y + 9, OAK, 5, True)
        a.line(9, y + 4, 21, y + 4, OAK[2])


@item('washing', 94, 55)
def washing(a):
    for x in (3, 86):
        a.beam(x, 1, x + 4, 54, OAK, 4, True)
    for i in range(83):
        a.dot(6 + i, 7 + 5 * i * (82 - i) // 1681, TWIG[1])
    for x, k, w, d in ((12, JUNIPER, 14, 21), (31, CHALK, 22, 18), (59, SEA, 17, 26)):
        y = 8 + 5 * (x - 6) * (88 - x) // 1681
        a.box(x, y, x + w, y + d, k[5], k[2])
        a.grain(x + 1, y, x + w - 1, y + d, k)
        a.line(x + 1, y + d - 2, x + w - 1, y + d - 2, k[7])
        for i in (x + 2, x + w - 2):
            a.beam(i - 1, y - 3, i + 1, y + 2, PINE, 4)


@item('hedge', 48, 24)
def hedge(a):
    for x in (8, 18, 28, 37):
        tuft(a, x, 14, 9, 7, LEAF, -1)
    for x in (9, 22, 36):
        tuft(a, x, 10, 9, 7, LEAF)


@item('fence', 49, 32)
def fence(a):
    for x in (3, 12, 21, 30, 39):
        a.siding(x, 8, x + 6, 28, OAK)
        a.poly([(x, 8), (x + 3, 5), (x + 6, 8)], OAK[5], OAK[2])
    for y in (12, 21):
        a.beam(0, y, 48, y + 5, OAK, 4, True)
    for x in (0, 43):
        a.beam(x, 3, x + 5, 30, OAK, 4, True)


@item('scarecrow', 38, 48)
def scarecrow(a):
    a.beam(16, 10, 20, 47, OAK, 4, True)
    a.beam(1, 18, 36, 21, OAK, 4)
    a.siding(11, 15, 26, 32, PETROL, 4)
    a.box(4, 16, 32, 22, PETROL[5], PETROL[1])
    a.line(18, 18, 18, 30, PETROL[6], 2)
    a.box(12, 6, 25, 16, SAND[5], SAND[2])
    for x in (15, 22):
        a.line(x, 10, x, 11, INK[0], 2)
    a.line(16, 14, 21, 14, TWIG[3])
    a.beam(10, 1, 26, 7, PINE, 5)
    a.beam(4, 5, 32, 9, PINE, 6)
    a.beam(11, 16, 26, 19, CEDAR, 4)


@item('grain', 39, 31)
def grain(a):
    a.sack(12, 28)
    a.sack(25, 30)
    for i in range(9):
        a.line(24, 13, 19 + i, a.r.randint(1, 5), PINE[a.r.randrange(4, 8)])


@item('shrine', 66, 63)
def shrine(a):
    a.stonework(14, 43, 52, 58, SAND)
    a.beam(10, 38, 56, 45, OAK, 5, True)
    a.beam(15, 21, 19, 38, OAK, 4)
    a.beam(46, 21, 50, 38, OAK, 4)
    a.slope(9, 4, 56, 18, CLAY)
    a.lamp(33, 25)
    for x in (10, 55):
        tuft(a, x, 54, 7, 5, LEAF, 0, True)


@item('log', 52, 28)
def log(a):
    a.beam(9, 8, 47, 24, TWIG, 3)
    a.grain(13, 10, 43, 20, TWIG, True)
    for r, k in ((9, 1), (7, 6), (5, 4), (3, 5), (1, 3)):
        a.d.ellipse((11 - r, 16 - r, 11 + r, 16 + r), TWIG[k])
    a.brace(28, 13, 34, 4, TWIG)
    tuft(a, 39, 12, 8, 5, LEAF, -1)
    footgrass(a, 28, 26, 7)


@item('crag', 63, 46)
def crag(a):
    for x, y, w, h, k in (
        (10, 1, 39, 36, 36),
        (2, 14, 33, 26, 35),
        (29, 13, 26, 27, 34),
        (12, 24, 30, 20, 33),
        (39, 25, 22, 16, 32),
    ):
        outcrop(a, x, y, w, h, k)
    for x, y in ((31, 10), (47, 27), (14, 39)):
        frond(a, x, y, 4, -5, 7)
    footgrass(a, 23, 44)


@item('vine', 31, 30)
def vine(a):
    for x, y in ((16, 7), (9, 11), (22, 9)):
        tuft(a, x, y, 6, 5, SAGE)
        frond(a, x, y, 3, -3, a.r.randint(7, 17), SAGE)


def build():
    assert set(ART) == set(settlers.GROVE + settlers.WAYSIDE)
    for names, n, key in ((settlers.GROVE, 6, 'grove'), (settlers.WAYSIDE, 4, 'wayside')):
        sheet = Image.new('RGBA', (96 * n, 96 * ((len(names) + n - 1) // n)))
        for i, name in enumerate(names):
            art = ART[name]()
            assert art.width <= 96 and art.height <= 96 and art.getbbox()
            sheet.alpha_composite(art, ((i % n) * 96 + (96 - art.width) // 2, (i // n + 1) * 96 - art.height))
        sheet.save(HERE / (key + '.png'), optimize=True)


if __name__ == '__main__':
    build()
