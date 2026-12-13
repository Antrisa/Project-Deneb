"""Distant landscape through the pressure glass, on the 24 px station grid.

The sky is an unlit inset in the roof atlas. One blink on the survey mast
is drawn live at the same native resolution in lunar_observatory.gd.
"""

from math import isqrt

from .everlight.rafters import Joiner, ramp


def landscape():
    a = Joiner(288, 86, 407)
    sky = ramp("090f27 0e1530 141b3e 1a2347 243059 3a4470 596084 77799a")
    rock = ramp("212439 313451 424562 545472 65647c 82798e 968fa0 b6a6aa e0c1ab ffdfb7")
    blue = ramp("101d42 172c55 234171 295981 307699 469aa4 6cb5b6 98d2c0 cbe9d4 edf5d1")
    sand = ramp("292844 5c506c 907d8f c39296 f6b98c f7deae")
    # Dry, cold air. A thin band of reflected light sits over the far range.
    for y, k in [(0, 0), (18, 1), (28, 2), (35, 3), (41, 4), (44, 5), (46, 6)]:
        a.box(0, y, a.w - 1, 85, sky[k])
    for _ in range(72):
        x, y = a.r.randint(0, 287), a.r.randint(11, 43)
        a.line(x, y, x + a.r.randint(3, 19), y, sky[max(0, y // 8 - 2)])
    for _ in range(102):
        x, y = a.r.randint(7, 280), a.r.randint(6, 39)
        a.dot(x, y, blue[a.r.choice([3, 3, 4, 5, 6, 8])])
    for x, y in [(42, 25), (131, 33), (198, 20), (261, 29)]:
        a.line(x - 1, y, x + 1, y, blue[5])
        a.line(x, y - 1, x, y + 1, blue[6])
        a.dot(x, y, sand[5])

    # A striped, half-lit world rotated a few steps against the horizon.
    # Interrupted bands and a fine gap in the rings keep the side in
    # shadow legible at a distance.
    u, v, radius = 105, 29, 17

    def ring(front):
        for x in range(-30, 31):
            y = (-x * 3 // 10) + ((1 if front else -1) * isqrt(900 - x * x) // 5)
            k = (3 if x < 10 else 1) if front else 0
            for j, offset in [(-1, 0), (0, 1), (1, 0), (3, 1)]:
                a.dot(x + u, v + y + j, sand[min(5, k + offset + int(x < -10))])

    ring(False)
    for y in range(-radius, radius + 1):
        side = isqrt(radius**2 - y * y)
        for x in range(-side, side + 1):
            d = x * x + y * y
            t = y + x * 3 // 10 + d // 98
            band = {0: 1, 2: -1, 4: 1, 5: 2, 9: -1, 10: -1}.get(t % 12, 0)
            k = (11 - x - y // 2 - d // 45) // 3 + band
            if x + y // 2 > 4:
                k = 1 + int(band > 0)
            if d > (radius - 1) ** 2:
                k = 8 if (x + y // 2 < 0) else 3
            a.dot(x + u, y + v, blue[min(9, max(1, k))])
    ring(True)

    # Long shadows come from the left. Paint the scarp as shelves, with a
    # few brilliant facets on the near ridges and no outline on the far ones.
    def hills(profile, tint):
        for i, (x, h) in enumerate(profile[:-1]):
            end, height = profile[i + 1]
            for j in range(x, end):
                y = h + (height - h) * (j - x) // (end - x)
                if a.r.randrange(4) == 0:
                    y += 1
                sun = height < h
                k = tint + int(sun)
                a.line(j, y, j, 85, rock[k])
                a.line(j, y, j, y + a.r.randrange(2), rock[k + 2])
                if sun:
                    a.line(j, y + 1, j - 2, y + a.r.randint(2, 6), rock[k + a.r.randrange(1, 3)])

    hills(
        [
            (0, 44),
            (19, 35),
            (34, 41),
            (40, 39),
            (68, 46),
            (97, 42),
            (120, 47),
            (148, 42),
            (173, 49),
            (210, 44),
            (223, 39),
            (233, 42),
            (254, 34),
            (265, 37),
            (274, 31),
            (288, 37),
        ],
        4,
    )
    hills(
        [
            (0, 51),
            (8, 41),
            (22, 48),
            (43, 43),
            (59, 49),
            (82, 47),
            (100, 53),
            (131, 45),
            (153, 53),
            (183, 49),
            (196, 51),
            (207, 48),
            (225, 54),
            (250, 44),
            (259, 47),
            (276, 38),
            (288, 42),
        ],
        2,
    )
    a.box(0, 54, 287, 85, rock[5])
    for _ in range(264):
        x, y = a.r.randint(0, 287), a.r.randint(54, 83)
        a.line(x, y, x + a.r.randrange(1, 12), y, rock[a.r.choice((3, 4, 5, 6, 7))])
    for u, v, r in [(52, 58, 13), (93, 69, 30), (142, 58, 8), (161, 74, 18), (201, 63, 23), (266, 65, 14)]:
        for x in range(-r, r + 1):
            h = isqrt(r * r - x * x) // 5
            a.line(u + x, v - h - 1, u + x, v + h, rock[2])
            a.dot(u + x, v - h - 1, rock[8])
            a.line(u + x, v + h // 3, u + x, v + h, rock[3 + int(x > 0)])
            a.dot(u + x, v + h, rock[6])
            a.dot(u + x, v + h + 1, rock[1])
    for x, y, r in [
        (12, 58, 8),
        (27, 73, 4),
        (112, 57, 3),
        (128, 64, 4),
        (154, 61, 3),
        (247, 59, 6),
        (226, 69, 4),
        (234, 73, 6),
        (274, 73, 10),
    ]:
        a.poly([(x - r, y), (x + r, y - 1), (x + r * 3, y + 2), (x, y + 1)], rock[1])
        a.poly([(x - r, y), (x - r // 2, y - r), (x + 2, y - r), (x + r, y - 1)], rock[4])
        a.line(x - r, y, x - r // 2, y - r, rock[8])
        a.line(x - r // 2, y - r, x + 2, y - r, rock[7])

    # Relay mast, corresponding to the object in the telescope's text.
    a.line(182, 37, 182, 50, rock[0])
    a.line(181, 40, 181, 50, rock[8])
    a.line(181, 44, 178, 50, rock[2])
    a.line(182, 44, 185, 50, rock[1])
    a.line(179, 41, 184, 41, rock[2])
    a.line(180, 40, 182, 40, sand[4])
    a.line(180, 37, 183, 37, sand[1])
    a.dot(182, 36, sand[3])
    # Pane reflection is faint and broken. Preserve the stars and ridges.
    for u in (11, 83, 155, 227):
        for j in [0, 1, 6, 7, 8, 9, 10]:
            for t in range(20):
                a.glaze(u + j + t, 10 + t, 2 if j in (0, 1) else 1, (149, 207, 240))
    return a.im


def parquet(deck, surface):
    """Teal enamel tiles around a set of small brass compass marks.

    This repairable inlay uses one cut of tile across the whole platform.
    Runners stop at the observatory sill and the passage threshold.
    """
    azure = ramp("142643 1d3349 27425c 28506a 33647b 377989 51949b 70b2ad 9bd2bd")
    brass = ramp("493e48 6e5758 99705b c18760 d7a568 f8d691 fff6c0")
    a = Joiner(16 * 24, 14 * 24, 68)

    def tile(u, v, k):
        a.box(u, v, u + 23, v + 23, azure[1])
        a.box(u + 1, v + 1, u + 22, v + 22, azure[k])
        a.line(u + 1, v + 1, u + 22, v + 1, azure[k + 1])
        a.line(u + 1, v + 2, u + 1, v + 21, azure[k + 1])
        a.line(u + 22, v + 3, u + 22, v + 22, azure[k - 1])
        a.line(u + 1, v + 22, u + 21, v + 22, azure[k - 1])
        for i in range(a.r.randrange(3, 7)):
            x, y = u + a.r.randint(3, 18), v + a.r.randint(4, 20)
            a.line(x, y, x + a.r.randrange(3), y, azure[k - 1 if i % 2 else k + 1])

    def star(x, y, r, p):
        for i in range(-r, r + 1):
            h = (r - abs(i)) ** 3 // (r * r)
            a.line(x - h - 1, y + i, x + h + 1, y + i, azure[1])
            a.line(x - h, y + i, x, y + i, p[4] if i <= 0 else p[3])
            a.line(x, y + i, x + h, y + i, p[3] if i <= 0 else p[5])
        a.line(x, y - r + 2, x, y + r - 2, p[5])
        a.line(x - r + 1, y, x + r - 1, y, p[5])
        a.box(x - 1, y - 1, x + 1, y + 1, p[6])

    for j in range(14):
        for i in range(16):
            x, y = 24 * i, 24 * j
            border = j in (0, 13) or i in (0, 15)
            tile(x, y, 3 if border else 4 + int(a.r.randrange(5) == 0))
            if (i + j) % 3 == 2 and border:
                a.dot(x + 10, y + 13, brass[4])
                a.line(x + 11, y + 12, x + 13, y + 12, brass[5])
                a.line(x + 12, y + 11, x + 12, y + 13, brass[5])
    # Stepped perimeter with small metal tiles keyed into each return.
    way = [
        (48, 24),
        (336, 24),
        (336, 72),
        (360, 72),
        (360, 240),
        (312, 240),
        (312, 288),
        (264, 288),
        (264, 312),
        (120, 312),
        (120, 288),
        (72, 288),
        (72, 240),
        (24, 240),
        (24, 72),
        (48, 72),
    ]
    for (x, y), (u, v) in zip(way, way[1:] + way[:1]):
        if x == u == 360:
            a.line(x, y, x, 143, brass[4], 2)
            a.line(x, 217, x, v, brass[4], 2)
            continue
        a.line(x, y, u, v, azure[1], 5)
        a.line(x, y, u, v, brass[2], 3)
        a.line(x, y, u, v, brass[5])
    for x, y in way:
        a.box(x - 3, y - 3, x + 3, y + 3, brass[3], azure[1])
        a.line(x - 2, y - 2, x + 2, y - 2, brass[5])
        a.dot(x, y, brass[5])

    # One eight-point inlay between the instruments and the seats.
    for x, y in ((8, 6), (8, 7), (7, 6), (7, 7), (6, 6), (9, 6), (6, 7), (9, 7)):
        tile(x * 24, y * 24, 3)
    for dx in (-1, 1):
        for dy in (-1, 1):
            a.line(192, 168, 192 + dx * 17, 168 + dy * 17, azure[1], 5)
            a.line(192, 168, 192 + dx * 17, 168 + dy * 17, azure[7], 2)
            star(192 + dx * 36, 168 + dy * 12, 4, azure)
    star(192, 168, 28, brass)

    for j in range(14):
        for i in range(16):
            if surface[j + 73, i + 24] != 5:
                continue
            x, y = (i + 24) * 24, (j + 73) * 24
            deck[y : y + 24, x : x + 24] = a.im.crop((i * 24, j * 24, i * 24 + 24, j * 24 + 24))
    # Brass expansion strips span the three-tile pressurised passage.
    for x in (38 * 24 + 1, 42 * 24, 48 * 24):
        for y in range(79 * 24, 82 * 24):
            for i, c in enumerate((azure[2], brass[3], brass[5], brass[4], azure[2])):
                deck[y, x + i, :3] = c
            if y % 24 in (4, 19):
                deck[y, x + 2, :3] = brass[0]
