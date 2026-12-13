"""Build the holiday counters, prizes on display and lamps at 24 px per tile.

The same fittings and paint ramps as the station doors carry through to the
travelling stalls. Run python tools/dev/holiday_art.py from the project root.
"""

from PIL import Image

if __package__:
    from . import station_fronts as sf
else:
    import station_fronts as sf

from math import sin, cos, pi

Joiner, bev, strip, stars, ramp = sf.Joiner, sf.bev, sf.strip, sf.stars, sf.ramp
INK, STEEL, GLASS = sf.INKED, sf.NAVY, sf.GLASS
BRASS, HONEY, MILK = sf.GOLD, sf.AMBER, sf.CREAM
BLUE, PINE, RED, PLUM = sf.ICE, sf.GREEN, sf.RED, sf.BERRY
LEAF = ramp(
    "112337 18323b 254339 326047 427c51 61a759 8ac95a b6df71 eedc80 f6eb9f fff6d1"
)


def disc(a, x, y, rx, ry, colour, edge=None):
    a.d.ellipse((x - rx, y - ry, x + rx, y + ry), colour, edge)


def base(a):
    disc(a, a.w // 2, a.h - 4, a.w // 2 - 1, 3, (17, 20, 38, 106))


def rim(a, x, y, rx, ry, p, k=6):
    disc(a, x, y, rx, ry, p[2], p[0])
    disc(a, x, y - 1, rx - 1, ry - 1, p[k])
    a.line(x - rx // 2, y - ry + 1, x + 1, y - ry + 1, p[9])
    a.line(x - rx + 1, y - 1, x - rx + 2, y - 2, p[8])


def pin(a, x, y, p):
    a.box(x - 1, y - 1, x + 1, y + 1, p[3])
    a.dot(x, y, p[9])


def leaf(a, x, y, s, t, p=LEAF):
    a.poly(
        [
            (x, y),
            (x + s // 2 - 2, y + t // 2),
            (x + s, y + t),
            (x + s // 2 + 3, y + t // 2),
        ],
        p[5],
        p[1],
    )
    a.line(x, y, x + s, y + t, p[3])
    a.line(x + s // 2, y + t // 2 - 1, x + s - 1, y + t + 1, p[7])


def flower(a, x, y, p):
    for u, v in [(0, -2), (2, 0), (0, 2), (-2, 0)]:
        disc(a, x + u, y + v, 1, 1, p[6])
        a.dot(x + u, y + v - 1, p[8])
    pin(a, x, y, BRASS)


def fare(a, kind, x, y, frame):
    if kind == "seed":
        bev(a, x - 7, y - 7, x + 6, y, RED, 4, 1, 0)
        for u in [-4, 1, 4]:
            a.line(x + u, y - 5, x + u, y - 2, RED[6])
        bev(a, x - 8, y - 9, x + 7, y - 6, BRASS, 5, 1, 0)
        for u, v in [(-7, -7), (-9, -2), (6, -10), (8, -3), (-1, -11)]:
            leaf(a, x, y - 8, u, v)
        flower(a, x - 2, y - 18, HONEY)
        flower(a, x + 5, y - 14, PLUM)
    elif kind == "loom":
        for i, (u, v, p) in enumerate(
            [(-5, -5, PLUM), (1, -8, BLUE), (5, -2, BRASS), (-3, 0, PINE)]
        ):
            cy = y - 5 + v
            cx = x + u
            rim(a, cx, cy, 5, 5, p, 5)
            for h in range(-3, 2, 2):
                a.line(cx - 3, cy - h - 1, cx + 3, cy - h + 1, p[7 if h < 0 else 3])
        a.line(x - 7, y - 3, x - 8, y - 19, MILK[8])
        a.line(x - 6, y - 4, x + 8, y - 18, MILK[8])
    elif kind == "grain":
        for u, v in [(0, -8), (-6, 0), (5, -1)]:
            rim(a, x + u, y + v - 4, 6, 4, BRASS, 6)
            for j in range(-2, 4, 3):
                a.line(x + u + j - 1, y + v - 6, x + u + j + 1, y + v - 4, BRASS[3])
                a.dot(x + u + j + 1, y + v - 5, MILK[9])
        for u in [-9, -3, 5]:
            a.dot(x + u, y - 4, MILK[9])
    elif kind == "glass":
        for u, h, p in [(-6, 10, PINE), (0, 15, BLUE), (6, 9, INK)]:
            cx = x + u
            bev(a, cx - 2, y - h - 4, cx + 2, y - 2, p, 5, 2, 0)
            bev(a, cx - 3, y - h, cx + 3, y, p, 6, 2, 0)
            a.line(cx - 2, y - h - 3, cx + 2, y - h - 3, HONEY[8])
            a.box(cx - 2, y - 6, cx + 1, y - 3, MILK[8])
            a.dot(cx - 1, y - 4, p[3])
            a.dot(cx - 1, y - h + frame % 3 + 1, BLUE[10])
    elif kind == "reed":
        for i, h in enumerate((8, 11, 13, 17, 12, 9)):
            u = x - 9 + i * 3
            a.box(u, y - h, u + 2, y, BRASS[4], BRASS[1])
            a.line(u + 1, y - h + 1, u + 1, y - 2, BRASS[7])
            a.dot(u + 1, y - h + 2, HONEY[1])
        for v in [3, 5]:
            a.line(x - 9, y - v, x + 8, y - v, RED[2])
            a.line(x - 9, y - v + 1, x + 8, y - v + 1, RED[6])


def stall(kind, p, frame):
    a = Joiner(72, 67, 71)
    base(a)
    for x in (6, 59):
        bev(a, x, 10, x + 6, 62, BRASS, 4, 1)
        for y in (16, 33, 57):
            bev(a, x - 1, y, x + 7, y + 4, STEEL, 5, 1)
        rim(a, x + 3, 8, 4, 5, HONEY)
    bev(a, 10, 28, 61, 55, BRASS, 2, 3)
    for y in (30, 36, 42):
        bev(a, 10, y, 61, y + 6, BRASS, 4, 0)
    bev(a, 5, 43, 66, 60, p, 5, 2)
    for x in (10, 47):
        bev(a, x, 51, x + 14, 58, p, 4, 1)
    for x in (9, 64):
        pin(a, x, 51, BRASS)
        pin(a, x, 56, BRASS)
    bev(a, 2, 40, 69, 49, BRASS, 5, 2)
    a.line(4, 45, 66, 45, BRASS[3])
    a.line(4, 46, 66, 46, BRASS[7])
    for x in [16, 35, 55]:
        fare(a, kind, x, 44 if x != 35 else 46, frame)
    bev(a, 28, 48, 43, 61, STEEL, 4)
    strip(a, 30, 50, 41, 58, p)
    stars(a, 36, 54, 4, HONEY)
    # A tilted copper roof and seam caps, with a different pennant for
    # each trade. The rim has the same stepped corners as a shop window.
    for i in range(7):
        l = 9 + 8 * i
        dx = i * 2 - 7
        q = p if i % 2 == 0 else MILK
        a.poly([(l, 7), (l + 8, 7), (l + dx + 10, 21), (l + dx, 21)], q[5], q[1])
        a.line(l + 2, 9, l + dx + 2, 19, q[8])
        a.line(l + 3, 10, l + dx + 4, 19, q[6])
        bev(a, l + dx, 20, l + dx + 10, 25, q, 5, 1, 0)
        a.line(l + dx + 2, 23, l + dx + 8, 23, q[7])
    bev(a, 7, 4, 64, 9, p, 5, 1)
    for x in [10, 61]:
        pin(a, x, 6, HONEY)
    bev(a, 27, 1, 44, 15, BRASS, 5, 3)
    bev(a, 29, 2, 42, 13, p, 3, 3)
    if kind == "grain":
        for i in range(3):
            a.line(32 + i * 3, 11, 35 + i * 3, 4, HONEY[8], 2)
    elif kind == "seed":
        for u in [-4, 4]:
            leaf(a, 35, 11, u, -6)
    elif kind == "glass":
        a.poly([(35, 3), (39, 8), (35, 12), (31, 8)], BLUE[8], BLUE[2])
    elif kind == "loom":
        for j in [-3, 0, 3]:
            a.line(35 + j, 4, 35 + j, 10, MILK[8])
            a.line(31, 7 + j, 39, 7 + j, p[7])
    else:
        a.line(35, 4, 35, 10, HONEY[9])
        a.line(35, 4, 39, 6, HONEY[9])
        disc(a, 33, 10, 2, 1, HONEY[8])
    x = (13, 24, 46, 57)[frame]
    strip(a, 31, 51, 40, 57, p)
    stars(a, 36, 54, 3 + (frame % 2), HONEY)
    for u in (-2, -1, 0, 1, 2):
        a.dot(x + u, 21, MILK[10 if u == 0 else 8])
    return a.im


def trolley(kind, p, f):
    a = Joiner(48, 46, 20)
    base(a)
    for x in (8, 38):
        rim(a, x, 40, 4, 4, STEEL, 3)
        pin(a, x, 40, MILK)
        bev(a, x - 2, 17, x + 2, 39, BRASS, 4, 1)
    bev(a, 4, 24, 43, 37, p, 4, 2)
    for u in [6, 24]:
        bev(a, u, 28, u + 17, 35, p, 5, 1)
        strip(a, u + 5, 29, u + 11, 32, BRASS)
        a.line(u + 2, 34, u + 14, 34, p[3])
    bev(a, 1, 18, 46, 27, BRASS, 5, 1)
    a.line(3, 21, 43, 21, BRASS[7])
    if kind == "linen":
        for x, y, t in ((8, 22, PINE), (11, 17, MILK), (8, 12, PLUM), (10, 7, MILK)):
            bev(a, x, y - 5, x + 29, y, t, 7, 2, 0)
            for u in [17, 31]:
                a.line(u, y - 4, u, y - 2, RED[4])
            a.line(x + 1, y - 1, x + 27, y - 1, t[4])
        a.line(34, 9, 36, 21, MILK[7], 2)
    elif kind == "keys":
        bev(a, 5, 2, 42, 23, p, 5, 2)
        bev(a, 8, 5, 39, 19, BRASS, 2, 1)
        for u in [12, 20, 27, 35]:
            for i in (0, 1):
                a.line(u + i, 10, u + i, 18, BRASS[6 + i])
                a.line(u + i, 17, u + i + 2, 17, BRASS[6])
            pin(a, u, 16, BRASS)
            rim(a, u, 10, 3, 3, BRASS)
            a.dot(u, 10, p[1])
        a.dot(12 + f * 8, 8, BRASS[10])
    elif kind == "breakfast":
        rim(a, 29, 19, 14, 5, MILK, 8)
        fare(a, "grain", 29, 19, f)
        rim(a, 10, 21, 7, 3, BLUE)
        cup(a, 10, 19, f)
    elif kind == "judges":
        for x, y, t in [(13, 18, MILK), (33, 18, BLUE), (23, 22, BRASS)]:
            rim(a, x, y, 9, 4, t)
            disc(a, x, y - 3, 7, 3, t[6])
            disc(a, x, y - 5, 7, 3, t[8], t[2])
            disc(a, x, y - 5, 4, 2, RED[5], BRASS[4])
            for j in range(4):
                a.dot(x - 3 + j * 2, y - 5 + j % 2, HONEY[7] if j % 2 else LEAF[7])
        steam(a, 16, 8, f, 2)
        steam(a, 28, 9, (f + 1) % 4, 2)
    return a.im


def steam(a, x, y, f, n=3):
    for i in range(n):
        for h in range(7):
            phase = (f * 2 + i * 4 + h) % 12
            if phase > 8:
                continue
            u = x + i * 4 + round(1.6 * sin(pi * (h + f) / 4))
            a.dot(u, y - phase, (247, 240, 216, 204 - 18 * phase))
            a.dot(u + 1, y - phase, (212, 232, 244, 125 - 10 * phase))


def cup(a, x, y, f):
    rim(a, x + 4, y - 4, 3, 4, BRASS, 4)
    bev(a, x - 5, y - 8, x + 4, y, MILK, 7, 2, 0)
    rim(a, x, y - 8, 5, 2, MILK, 7)
    disc(a, x, y - 8, 3, 1, BRASS[2])
    steam(a, x - 1, y - 11, f, 2)


def forge(kind, p, f):
    a = Joiner(48, 50, 102)
    base(a)
    for u in [5, 34]:
        bev(a, u, 26, u + 8, 46, STEEL, 3, 1)
        bev(a, u - 2, 40, u + 10, 46, STEEL, 4, 2)
        pin(a, u + 4, 43, BRASS)
    bev(a, 4, 17, 43, 40, p, 5)
    bev(a, 10, 29, 36, 39, STEEL, 4, 1)
    for j in range(13, 36, 4):
        a.box(j, 31, j + 1, 36, p[1])
        a.dot(j, 36, p[6])
    bev(a, 1, 21, 46, 28, STEEL, 5, 2)
    for u in [4, 40]:
        strip(a, u, 23, u + 3, 26, BRASS)
    if kind == "flame":
        bev(a, 6, 3, 41, 25, RED, 4, 4)
        bev(a, 10, 8, 37, 24, STEEL, 2, 2)
        for i in range(19):
            x = 14 + i
            phase = (f - i // 3) % 4
            y = 21 - 2 * ((i * 7) % 5) - phase
            a.line(x, 22, x, y, RED[5])
            a.line(x, 22, x, y + 2, HONEY[7])
            a.line(x, 22, x, max(16, y + 4), BRASS[9])
        for j in range(5):
            a.dot(15 + 4 * j, 10 + ((f - j * 3) % 4), RED[8])
    elif kind == "press":
        for u in [8, 33]:
            bev(a, u, 7, u + 6, 20, STEEL, 6, 1)
            a.line(u + 2, 10, u + 2, 18, MILK[8])
        bev(a, 4, 1, 43, 10, BRASS, 5)
        bev(a, 10, 3, 37, 8, STEEL, 3)
        strip(a, 15, 4, 32, 7, BLUE)
        bev(a, 18, 10, 29, 14 + f // 2, STEEL, 5, 1)
        bev(a, 15, 12 + f // 2, 32, 16 + f // 2, INK, 4, 1)
        rim(a, 24, 21, 8, 3, BRASS)
        a.line(18, 20, 27, 20, BRASS[9])
    elif kind == "water":
        bev(a, 5, 12, 42, 26, PINE, 4)
        rim(a, 24, 13, 19, 10, MILK)
        disc(a, 24, 13, 16, 7, BLUE[3], INK[3])
        disc(a, 24, 14, 14, 5, BLUE[5])
        for x, y, n in [(13, 14, 5), (24, 12, 7), (28, 16, 4)]:
            a.line(x + f, y, x + f + n, y, BLUE[8])
        steam(a, 19, 9, f, 3)
    return a.im


def charm(a, x, y, p, f):
    h = [0, 1, 2, 1][f]
    bev(a, x - 6, y - 8, x + 6, y + 8, p, 4, 3)
    bev(a, x - 4, y - 6, x + 4, y + 6, p, 6 + h, 1, 0)
    a.line(x - 1, y - 4, x - 1, y + 4, p[10])
    a.dot(x + 1, y + 3, p[9])
    for u in (y - 10, y + 7):
        bev(a, x - 5, u, x + 5, u + 3, BRASS, 4, 1, 0)
    a.line(x, y + 11, x, y + 15, HONEY[4])
    a.dot(x, y + 16, HONEY[8])


def lantern(kind, p, f):
    a = Joiner(24, 59, 13)
    base(a)
    bev(a, 3, 48, 19, 55, STEEL, 4, 1)
    bev(a, 6, 43, 16, 50, p, 3, 1)
    bev(a, 9, 8, 13, 48, BRASS, 4, 1)
    for y in [9, 38, 44]:
        bev(a, 7, y, 15, y + 4, STEEL, 4, 1)
    rim(a, 11, 22, 11, 15, STEEL, 3)
    disc(a, 11, 22, 9, 13, p[2])
    charm(a, 11, 22, p, f)
    stars(a, 11, 6, 5, HONEY)
    return a.im


def parcels(kind, p, f):
    a = Joiner(48, 62, 837)
    base(a)
    bev(a, 12, 45, 35, 56, BRASS, 4)
    a.line(23, 12, 23, 44, BRASS[3], 6)
    j = 0
    for h, span in [(38, 22), (29, 17), (21, 13), (14, 8)]:
        a.poly(
            [
                (23, h - 19),
                (23 - span, h + 2),
                (23 - span // 2, h),
                (23, h + 6),
                (23 + span // 2, h),
                (23 + span, h + 3),
            ],
            PINE[4],
            PINE[1],
        )
        for x in range(-span, span + 1, 3):
            y = h - 11 + abs(x) * 10 // span
            a.poly(
                [
                    (23 + x, y),
                    (19 + x, y + 7),
                    (24 + x, y + 5),
                    (26 + x, y + 7),
                    (25 + x, y),
                ],
                PINE[4],
                PINE[1],
            )
            a.line(23 + x, y + 1, 22 + x, y + 4, PINE[6])
            if j % 3 == 1:
                bulb = (RED, BRASS, BLUE, PLUM)[(j // 2) % 4]
                disc(a, 23 + x, y + 5, 2, 2, bulb[6], bulb[1])
                a.dot(23 + x, y + 4, bulb[10 if (j // 2 + f) % 4 == 0 else 8])
            j += 1
    stars(a, 23, 7, 6, HONEY)
    for x, y, u, t in [
        (3, 46, 12, PLUM),
        (33, 42, 12, RED),
        (19, 49, 16, INK),
        (9, 50, 13, PINE),
    ]:
        bev(a, x, y, x + u, y + 9, t, 6, 1, 0)
        bev(a, x - 1, y - 3, x + u + 1, y + 1, t, 6, 1, 0)
        a.line(x + u // 2, y - 3, x + u // 2, y + 8, BRASS[8], 2)
        for v in [-2, 2]:
            rim(a, x + u // 2 + v, y - 4, 3, 2, HONEY)
    return a.im


def star_map(kind, p, f):
    a = Joiner(48, 58, 107)
    base(a)
    bev(a, 17, 22, 30, 51, BRASS, 5, 2)
    bev(a, 6, 42, 41, 53, p, 4)
    bev(a, 11, 38, 36, 47, BRASS, 4)
    strip(a, 14, 42, 33, 44, BLUE)
    for x in [10, 37]:
        pin(a, x, 49, MILK)
    rim(a, 23, 21, 20, 19, BRASS, 5)
    rim(a, 23, 21, 18, 17, INK, 2)
    for x, y in [(12, 15), (32, 12), (19, 32), (27, 8), (35, 23)]:
        a.dot(x, y, MILK[8])
        a.dot(x + 1, y + 1, GLASS[6])
    a.d.ellipse((7, 12, 39, 29), outline=BLUE[6])
    a.d.ellipse((16, 6, 29, 35), outline=STEEL[7])
    stars(a, 23, 20, 7, BRASS)
    for i in [0, 1, 2]:
        theta = i * 1.9 + f * pi / 16
        rim(
            a,
            23 + round(15 * cos(theta)),
            21 + round(8 * sin(theta)),
            3,
            3,
            [BLUE, PLUM, BRASS][i],
        )
    return a.im


def gumbo(kind, p, f):
    a = Joiner(48, 46, 138)
    base(a)
    bev(a, 6, 29, 41, 42, STEEL, 5, 3)
    strip(a, 13, 36, 34, 39, RED)
    rim(a, 23, 28, 18, 8, BRASS, 3)
    a.box(6, 18, 40, 28, p[4], p[1])
    for x in [8, 10, 11, 29]:
        a.line(x, 19, x, 29, p[6])
    for x in [5, 41]:
        rim(a, x, 20, 4, 3, STEEL, 5)
    rim(a, 23, 17, 18, 9, MILK, 7)
    disc(a, 23, 17, 15, 6, RED[6], BRASS[2])
    for i in range(15):
        x = a.r.randint(13, 33)
        y = a.r.randint(14, 20)
        a.line(x, y, x + 2, y, [LEAF, BRASS, MILK][i % 3][7])
    a.line(29, 17, 37, 3, BRASS[1], 4)
    a.line(29, 17, 37, 3, BRASS[6], 2)
    steam(a, 16, 13, f, 3)
    return a.im


def stitchwork():
    """Five embroidered panels and a plain one, in HolidayPlay.STALLS order."""
    panels = Image.new("RGBA", (46 * 6, 30))
    for frame, pigment in enumerate([MILK, PINE, BLUE, PLUM, RED, INK]):
        a = Joiner(46, 30, 191 + frame)
        p = pigment
        a.box(0, 1, 45, 27, p[2])
        a.box(0, 2, 45, 25, p[4])
        for x in range(46):
            h = 26 - min(x, 45 - x) // 9
            a.line(x, 4, x, h, p[5 + (x // 6) % 2])
            a.dot(x, h, p[7])
            a.dot(x, h + 1, p[2])
            a.dot(x, 2, BRASS[8 if x % 2 else 6])
            if x % 4 < 2:
                a.line(x, 28, x, 28 + x % 2, BRASS[5 + x % 3])
            if x % 2 == 0:
                a.dot(x, 5, p[8])
                a.dot(x, h - 2, p[8])
        for x in (4, 41):
            for y in (9, 14, 19):
                a.poly([(x - 1, y), (x, y - 2), (x + 1, y), (x, y + 2)], BRASS[8], BRASS[4])
        if frame:
            a.poly([(8, 14), (14, 7), (31, 7), (37, 14), (31, 21), (14, 21)], p[3], p[7])
        if frame == 1:
            a.poly([(17, 18), (17, 12), (21, 10), (29, 9), (27, 16), (23, 19)], LEAF[6], LEAF[4])
            a.line(16, 19, 28, 10, LEAF[9])
            a.line(21, 15, 21, 12, LEAF[8])
            a.line(22, 15, 25, 15, LEAF[8])
        elif frame == 2:
            a.poly([(22, 8), (27, 15), (24, 19), (20, 19), (17, 15)], BLUE[6], BLUE[9])
            a.line(20, 15, 22, 12, MILK[10], 2)
        elif frame == 3:
            for x, q in [(19, MILK[10]), (26, BRASS[9])]:
                a.d.line([(x - 5, 14), (x, 9), (x + 5, 14), (x, 19), (x - 5, 14)], q, 2)
            a.line(22, 12, 23, 13, MILK[10], 2)
        elif frame == 4:
            a.line(16, 19, 28, 9, BRASS[8])
            for j in range(3):
                u, v = 18 + j * 3, 16 - j * 3
                a.line(u, v - 1, u, v - 3, BRASS[9], 2)
                a.line(u + 2, v + 1, u + 4, v + 1, BRASS[7], 2)
        elif frame == 5:
            for x in (18, 26):
                disc(a, x, 17, 3, 2, BRASS[8])
                a.line(x + 2, 10, x + 2, 17, BRASS[9], 2)
            a.line(20, 11, 28, 9, BRASS[9], 2)
        panels.paste(a.im, (frame * 46, 0))
    return panels


def fixtures():
    for kind, p in zip(
        ("glass", "loom", "grain", "seed", "reed"), (BLUE, PLUM, RED, PINE, INK)
    ):
        yield kind, p, stall
    for kind, p in zip(
        ("keys", "breakfast", "linen", "judges"), (PINE, BRASS, PLUM, RED)
    ):
        yield kind, p, trolley
    for kind, p in zip(("flame", "press", "water"), (RED, BRASS, PINE)):
        yield kind, p, forge
    for kind, p in zip(("dawn", "dusk", "tide"), (BRASS, PLUM, BLUE)):
        yield kind, p, lantern
    yield "tree", PINE, parcels
    yield "sky", INK, star_map
    yield "gumbo", PINE, gumbo


if __name__ == "__main__":
    stitchwork().save(sf.LUNAR / "holiday_embroidery.png")
    for name, pigment, draw in fixtures():
        frames = [draw(name, pigment, i) for i in range(32 if name == "sky" else 4)]
        filename = f"holiday_{name}.png"
        width, height = frames[0].size
        frames[0].save(sf.LUNAR / filename)
        if len(set(frame.tobytes() for frame in frames)) > 1:
            reel = Image.new("RGBA", (len(frames) * width, height))
            for i, paint in enumerate(frames):
                reel.paste(paint, (i * width, 0))
            reel.save(sf.LUNAR / "anim" / filename)
