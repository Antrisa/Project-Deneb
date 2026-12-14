"""Paper, binding and small relief prints for the Archivist's book.
Run python tools/dev/field_plates.py from the game root.
"""

from itertools import pairwise
from math import cos, pi, sin

if __package__:
    from . import field_art as fa
else:
    import field_art as fa

B, C, H, I, M, P, R, S = fa.B, fa.C, fa.H, fa.I, fa.M, fa.P, fa.R, fa.S
Q, T, L = fa.PAGE, fa.TEAL, fa.LEATHER
Joiner, disc, rim, star, bev, pin, glyph = (
    fa.Joiner,
    fa.disc,
    fa.rim,
    fa.star,
    fa.bev,
    fa.pin,
    fa.glyph,
)
E = fa.ramp(
    "35283a 46313a 543c41 71534c 956b56 b08463 c69e73 dabe88 e3c990 eedca8 fff2c5"
)
LEAF = fa.art.LEAF
INK = E[1]
W = 256
HEIGHT = 132


def grain(a, n, amount=2):
    r = a.wear
    for _ in range(n):
        x, y = r.randint(0, a.w - 1), r.randint(0, a.h - 1)
        color = r.choice((E[3], Q[10], E[2], E[9]))
        for i in range(r.choice([1, 1, 1, 2, 2, 4])):
            a.glaze(x + i, y, r.randint(1, amount), color)


def corner(a, x, y, s, t):
    def bevel(x1, y1, x2, y2, c):
        a.line(x + x1 * s, y + y1 * t, x + x2 * s, y + y2 * t, c)

    for k in [1, 5]:
        bevel(k, k, k + 12, k, B[2])
        bevel(k, k, k, k + 12, B[2])
        bevel(k, k - 1, k + 12, k - 1, B[8])
        bevel(k - 1, k, k - 1, k + 12, B[8])
    bevel(3, 12, 12, 3, B[3])
    bevel(4, 12, 12, 4, B[8])
    for dx, dy in [(3, 3), (3, 17), (17, 3)]:
        pin(a, x + dx * s, y + dy * t, B)


def cover():
    # 704 x 348 book at (32, 56) on the native 768 x 432 canvas.
    a = Joiner(704, 348, 303)
    for l, r in [(2, 368), (335, 701)]:
        bev(a, l, 9, r, 347, T, 2, 10)
        bev(a, l, 6, r, 341, T, 4, 9)
        bev(a, l + 3, 7, r - 3, 338, T, 3, 7)
        for x in range(l + 12, r - 10, 6):
            for y in [11, 334]:
                a.line(x, y, x + 3, y, T[7])
        for y in range(17, 334, 6):
            for x in [l + 6, r - 6]:
                a.line(x, y, x, y + 3, T[7])
    bev(a, 319, 3, 385, 346, L, 4, 9)
    for y in [20, 75, 262, 320]:
        bev(a, 317, y, 386, y + 9, B, 6, 3)
        for x in [322, 380]:
            pin(a, x, y, T)
    for s in [-1, 1]:

        def xy(x, y, s=s):
            return (352 + s * x, y)

        def layer(offset, hue):
            a.poly(
                [
                    xy(x, y + offset)
                    for x, y in [
                        (0, 14),
                        (11, 9),
                        (31, 5),
                        (73, 3),
                        (185, 4),
                        (302, 5),
                        (332, 7),
                        (333, 18),
                        (333, 310),
                        (332, 315),
                        (185, 312),
                        (71, 311),
                        (28, 314),
                        (9, 318),
                        (0, 323),
                    ]
                ],
                hue,
                E[3],
            )

        for i in range(5, -1, -1):
            layer(i * 2, [Q[8], Q[4], Q[7], Q[5], Q[7], Q[4]][i])
        a.line(*xy(29, 6), *xy(80, 4), Q[10])
        a.line(*xy(80, 4), *xy(330, 8), Q[9])
        for x in range(1, 25):
            n = [
                11,
                10,
                10,
                9,
                7,
                7,
                6,
                5,
                5,
                5,
                4,
                4,
                4,
                3,
                3,
                3,
                2,
                2,
                2,
                2,
                1,
                1,
                1,
                1,
            ][x - 1]
            for y in range(max(9, 14 - x // 2), min(323 - x // 3, 321)):
                a.glaze(*xy(x, y), n, Q[2])
        for x in [321, 323]:
            a.line(*xy(x, 17), *xy(x, 304), Q[6 if x == 321 else 9])
        for y in [17, 302]:
            a.line(*xy(35, y), *xy(323, y), Q[6])
            a.line(*xy(48, y + 1), *xy(321, y + 1), Q[9])
            star(a, *xy(321, y), 4, Q[3], Q[10])
        # Scuffed fore edge and sewn headbands
        for _ in range(130):
            y = a.r.randint(10, 306)
            a.line(
                *xy(332, y),
                *xy(332 - a.r.randint(1, 4), y),
                a.r.choice([Q[5], Q[6], Q[7], Q[9]]),
            )
        for y in [60, 127, 203, 269]:
            rim(a, *xy(16, y), 5, 6, B)
            disc(a, *xy(16, y), 3, 4, T[1])
        for j in range(5):
            x = 5 + 2 * j
            a.line(*xy(x, 317), *xy(x, 327), B[3])
        # A quiet sunburst inside the cover.
        for y in [8, 313]:
            for x in [25, 29, 35, 42, 60]:
                a.dot(*xy(x, y), E[5])
    for y in [60, 127, 203, 269]:
        for i, c in [(2, T[1]), (1, B[4]), (0, B[9]), (-1, B[6]), (-2, B[2])]:
            a.line(336, y + i, 344, y - 3 + i, c)
            a.line(344, y - 3 + i, 360, y - 3 + i, c)
            a.line(360, y - 3 + i, 368, y + i, c)
        a.line(347, y - 4, 351, y - 4, B[10])
    for x, s in [(7, 1), (696, -1)]:
        for y, t in [(9, 1), (339, -1)]:
            corner(a, x, y, s, t)
    grain(a, 20110, 1)
    return a.im


def study(i):
    a = Joiner(W, HEIGHT, 587 + i)
    # Fine key line, registration corners and a brushed gold sky.
    a.box(0, 0, 255, 131, Q[6], E[2])
    a.box(2, 2, 253, 129, Q[9], Q[4])
    a.box(5, 5, 250, 126, Q[8], Q[5])
    for z in range(116):
        x = a.r.randint(10, 201)
        y = a.r.randint(10, 117)
        a.line(x, y, x + a.r.randint(2, 35), y, a.r.choice([Q[6], Q[7], Q[7], Q[9]]))
    for x in [5, 250]:
        for y in [5, 126]:
            star(a, x, y, 4, B[3], E[9])
    return a


def shadow(a, x, y, w, h):
    for i in range(-h, h + 1, 2):
        l = round(w * (1 - (i / h) ** 2) ** 0.5)
        a.line(x - l, y + i, x + l, y + i, E[5])
        a.line(x - l // 2, y + i + 1, x + l // 2, y + i + 1, E[6])


def leaf(a, x, y, dx, dy, p=LEAF):
    u, v = x + dx, y + dy
    a.poly(
        [
            (x, y),
            (x + dx // 3 + dy // 5, y + dy // 3 - dx // 5),
            (x + dx * 2 // 3 + dy // 5, y + dy * 2 // 3 - dx // 5),
            (u, v),
            (x + dx * 2 // 3 - dy // 5, y + dy * 2 // 3 + dx // 5),
            (x + dx // 3 - dy // 5, y + dy // 3 + dx // 5),
        ],
        p[5],
        p[1],
    )
    a.line(x, y, u, v, p[2])
    a.line(x + dx // 4, y + dy // 4 - 1, u - 1, v, p[7])
    for j in [1, 2, 3]:
        q, r = x + dx * j // 5, y + dy * j // 5
        a.line(q, r, q + dy // 6 + dx // 7, r - dx // 6 + dy // 7, p[2])


def flower(a, x, y):
    for i in range(5):
        disc(
            a,
            x + round(cos(i * 1.257) * 4),
            y + round(sin(i * 1.257) * 4),
            3,
            3,
            E[10],
            E[3],
        )
    disc(a, x, y, 3, 3, B[7], B[2])
    disc(a, x - 1, y - 1, 1, 1, B[10])


def sprout(a, k):
    shadow(a, 127, 106, 103, 9)
    # Folded seed envelope with a cut corner and a hand numbered label.
    a.poly([(37, 40), (84, 30), (93, 37), (110, 35), (126, 92), (55, 109)], E[9], E[1])
    a.poly([(37, 40), (77, 52), (110, 35), (85, 30)], Q[6], E[3])
    a.line(55, 108, 75, 72, E[3])
    a.line(126, 92, 97, 75, E[3])
    for j in range(8):
        a.line(49 + j * 5, 48 - j, 51 + j * 5, 48 - j, E[4])
    disc(a, 80, 73, 24, 18, T[3], E[1])
    disc(a, 80, 73, 21, 15, E[8], E[5])
    for dx, dy in [(9, -13), (-11, -9), (13, 3), (-4, 9)]:
        leaf(a, 79, 76, dx, dy)
    a.line(73, 78, 82, 81, LEAF[2])
    a.line(82, 81, 101, 74, LEAF[1])
    for y in range(98, 105, 2):
        a.line(60, y, 95, y - 8, Q[5])
    a.poly([(98, 67), (147, 56), (151, 75), (102, 86)], Q[10], E[2])
    disc(a, 119, 69, 4, 3, Q[10], E[1])
    disc(a, 120, 75, 4, 3, Q[10], E[1])
    if k == 0:
        a.poly(
            [
                (105, 36),
                (117, 44),
                (109, 47),
                (125, 53),
                (113, 56),
                (108, 65),
                (102, 51),
            ],
            E[3],
            E[1],
        )
        a.poly([(116, 43), (135, 32), (120, 44), (130, 50), (122, 50)], Q[10], E[2])
    # Root curls on the paper.
    for x, y, r, t in [
        (117, 54, 129, 42),
        (129, 42, 158, 51),
        (158, 51, 155, 82),
        (155, 82, 182, 98),
        (182, 98, 197, 92),
        (197, 92, 192, 86),
        (173, 92, 180, 105),
        (172, 93, 158, 96),
        (158, 96, 152, 101),
        (158, 51, 177, 33),
    ]:
        a.line(x, y, r, t, E[2], 4)
        a.line(x, y, r, t, Q[10], 2)
    leaf(a, 174, 36, 39 if k == 0 else 28, -15)
    leaf(a, 174, 36, -25, -18)
    leaf(a, 177, 40, 28, 17 if k == 0 else 11)
    for x, y in [(134, 101), (211, 83), (202, 105), (143, 89), (63, 36)]:
        disc(a, x, y, 4, 2, E[5], E[2])
        a.dot(x - 1, y - 1, Q[10])
    if k == 1:
        a.line(136, 48, 157, 60, E[5])


def sky(a, b=91):
    # Dark indigo dry-brush wash. Three layers of ink over buff paper.
    for y in range(7, b):
        a.line(7, y, 248, y, T[max(0, min(4, y * 5 // b - 1))])
    for _ in range(126):
        x = a.r.randint(9, 245)
        y = a.r.randint(9, b - 3)
        if a.r.random() < 0.6:
            a.dot(x, y, E[9])
        else:
            a.line(
                x,
                y,
                min(x + a.r.randint(1, 15), 247),
                y,
                T[max(0, min(5, y * 5 // b - 2))],
            )
    for x, y in [(21, 26), (83, 17), (140, 39), (203, 33), (229, 41)]:
        star(a, x, y, 2, T[6], E[10])


def clock(a, x, y):
    rim(a, x, y, 24, 24, L)
    rim(a, x, y, 21, 21, B)
    disc(a, x, y, 18, 18, Q[9], E[1])
    for i in range(12):
        t = i * pi / 6
        a.line(
            x + round(cos(t) * 14),
            y + round(sin(t) * 14),
            x + round(cos(t) * 16),
            y + round(sin(t) * 16),
            E[2],
            2 if i % 3 == 0 else 1,
        )
    a.line(x, y, x + 9, y - 10, E[2], 2)
    a.line(x, y, x - 6, y - 4, T[1], 2)
    a.line(x + 2, y - 1, x - 13, y + 6, R[4])
    disc(a, x, y, 2, 2, B[7], E[1])


def print_sole(a, x, y, dx, dy, p):
    a.poly(
        [
            (x - 2, y + 2),
            (x - 3, y - 2),
            (x + dx, y - 6 + dy),
            (x + dx + 3, y - 7 + dy),
            (x + dx + 6, y - 5 + dy),
            (x + 4, y),
            (x + 2, y + 1),
        ],
        p,
    )
    a.line(x - 2, y + 4, x + 2, y + 3, p, 2)
    a.line(x - 1, y - 3, x + 4, y - 4, Q[6])


def last_seat(a, k):
    sky(a, 59)
    shadow(a, 97, 92, 74, 6)
    for x in [49, 146]:
        bev(a, x, 55, x + 8, 90, L, 3, 1)
        bev(a, x - 4, 85, x + 11, 91, B, 5, 2)
    bev(a, 28, 18, 178, 82, T, 5, 7)
    bev(a, 36, 25, 170, 76, B, 5, 4)
    a.box(39, 29, 167, 72, I[1], E[1])
    for x in range(39, 168, 10):
        for y in range(30, 69, 14):
            a.box(x + 1, y, x + 9, y + 5, T[2], T[1])
            a.box(x + 1, y + 7, x + 9, y + 12, T[3], T[1])
            if x > 102 and y == 58:
                continue
            h = a.r.randrange(2, 6)
            for j in range(h):
                u = x + a.r.randint(3, 7)
                a.line(u, y + 2, u, y + 9, B[8] if j % 2 else T[6])
            a.line(x + 1, y + 6, x + 8, y + 6, T[0])
    for i in range(3):
        x = 115 + i * 18
        a.line(x, 67, x + 5, 62, T[9], 2)
        a.line(x + 5, 62, x + 10, 67, T[9], 2)
    clock(a, 190, 43)
    for x in [56, 69, 81]:
        pin(a, x, 22, E)
    # The small departure bench and an extra place.
    for x in [160, 211]:
        bev(a, x, 96, x + 6, 111, T, 3, 1)
        bev(a, x - 3, 109, x + 9, 113, B, 5, 1)
    for y in [74, 83, 92]:
        bev(a, 148, y, 227, y + 9, L, 6, 2)
        for x in (153, 221):
            pin(a, x, y + 4, B)
        a.line(160, y + 6, 199, y + 6, L[4])
    bev(a, 143, 97, 231, 103, L, 5, 2)
    bev(a, 145, 94, 231, 98, L, 7, 1)
    for j, x in enumerate(range(37, 143, 15)):
        print_sole(a, x, 111 - j * 2 + (-3 if j % 2 else 2), 0, 2, E[3])
        if k:
            print_sole(a, x + 6, 100 - j * 2 + (-2 if j % 2 else 2), 1, 1, E[5])
    if k == 0:
        a.line(172, 102, 172, 108, I[2], 2)
        a.line(183, 102, 183, 108, I[2], 2)
        for x in (172, 183):
            rim(a, x, 109, 4, 3, L)


def joint(a, k):
    shadow(a, 122, 102, 99, 11)
    # Ship rib sample. Copper seam and a toothed feeler gauge.
    for x, right in [(30, 120), (128, 218)]:
        bev(a, x, 58, right, 96, T, 4, 3)
        a.poly([(x, 58), (x + 19, 37), (right + 14, 37), (right, 58)], T[6], T[1])
        a.line(x + 1, 58, right, 58, T[9])
        for u in range(x + 10, right - 4, 21):
            rim(a, u, 68, 3, 3, B)
            rim(a, u, 88, 3, 3, B)
            a.line(u + 3, 47, u + 10, 39, T[7])
            a.line(u + 1, 47, u + 8, 39, T[3])
        a.line(x + 2, 78, right - 2, 78, T[2])
        a.line(x + 2, 79, right - 2, 79, T[6])
    a.poly([(218, 58), (232, 37), (232, 75), (218, 96)], T[2], T[0])
    for j in range(8):
        y = 60 + j * 4
        a.line(117, y, 122, y + 2, H[8])
        a.line(127, y + 1, 131, y - 1, H[6])
    if k:
        for x in [105, 129]:
            bev(a, x, 52, x + 13, 99, B, 6, 2)
            for y in [59, 89]:
                rim(a, x + 7, y, 3, 3, S)
    # The gap in the comb lines up with the gap in the plate.
    for x in range(67, 187, 8):
        if x == 123:
            continue
        bev(a, x, 23, x + 3, 38, B, 6, 1)
    bev(a, 56, 13, 196, 28, B, 7, 3)
    bev(a, 65, 17, 178, 24, L, 4, 2)
    for x in range(74, 175, 10):
        a.line(x, 18, x, 21 if x % 20 == 4 else 23, Q[8])
    rim(a, 187, 20, 5, 5, T)
    a.line(124, 28, 124, 40, R[4])
    for i in range(7):
        a.line(124, 42 + i * 3, 124, 43 + i * 3, R[4])
    for x, y in [(86, 109), (72, 104), (153, 110), (172, 101), (191, 109)]:
        rim(a, x, y, 5, 4, B)
        a.line(x - 2, y + 1, x + 2, y - 1, E[2], 2)


def water(a, high):
    a.box(7, high, 248, 124, T[5])
    for i in range(186):
        x = a.r.randint(8, 242)
        y = a.r.randint(high + 1, 123)
        a.line(x, y, min(247, x + a.r.randint(1, 16)), y, T[a.r.choice([3, 4, 6, 8])])


def kettle(a, k):
    sky(a, 92)
    water(a, 81)
    for x, y in [
        (10, 79),
        (21, 59),
        (33, 68),
        (93, 72),
        (181, 63),
        (201, 38),
        (221, 36),
        (233, 52),
        (239, 59),
    ]:
        a.poly(
            [
                (x, 83),
                (x + 2, y + 11),
                (x + 5, y),
                (min(248, x + 14), y + 15),
                (min(248, x + 21), 83),
            ],
            T[1],
            T[3],
        )
        a.line(x + 5, y, x + 4, y + 14, T[7])
    a.poly(
        [
            (33, 90),
            (58, 74),
            (170, 74),
            (185, 83),
            (185, 110),
            (152, 114),
            (65, 114),
            (33, 109),
        ],
        E[3],
        E[1],
    )
    for y in [90, 96, 102]:
        a.line(35, y, 182, y, E[5])
        a.line(35, y + 1, 182, y + 1, E[2])
    disc(a, 119, 88, 37, 5, E[2])
    for j in range(3):
        a.d.arc((65 - j, 20 - j, 137 + j, 77 + j), 188, 358, [E[9], L[3], E[2]][j], 2)
    bev(a, 88, 17, 112, 23, L, 6, 2)
    a.poly(
        [(75, 68), (49, 65), (37, 39), (25, 33), (47, 31), (58, 46), (78, 51)],
        B[5],
        E[1],
    )
    a.line(31, 34, 41, 36, Q[9])
    a.line(41, 36, 54, 60, B[8], 2)
    disc(a, 101, 62, 37, 25, B[4], E[1])
    for j in range(14):
        a.d.arc((66 + j, 38 + j, 136 - j, 83 - j), 147, 241, B[8 if j < 6 else 6])
    disc(a, 100, 39, 24, 6, B[6], E[1])
    disc(a, 100, 37, 18, 4, B[8], E[3])
    rim(a, 100, 32, 5, 4, L)
    bev(a, 64, 74, 137, 79, B, 5, 2)
    bev(a, 71, 79, 130, 85, L, 4)
    for y in [70, 73]:
        a.line(68, y, 135, y, L[2])
    rim(a, 85, 57, 6, 10, B, 8)
    disc(a, 83, 54, 2, 5, Q[10])
    if k:
        disc(a, 155, 87, 14, 3, E[8], E[4])
        disc(a, 154, 86, 9, 1, E[4])
        a.line(161, 90, 173, 96, Q[10])
    else:
        rim(a, 164, 77, 7, 6, T)
        bev(a, 145, 68, 161, 86, T, 6, 3)
        disc(a, 153, 68, 8, 2, E[2], Q[8])
    for y in [93, 98, 107]:
        a.line(189, y, 207, y, T[8])
        a.line(212, y + 1, 223, y + 1, T[7])


def chart(a, k):
    sky(a, 124)
    disc(a, 64, 54, 36, 36, T[2], T[6])
    for i in range(-27, 28):
        width = int((28**2 - i**2) ** 0.5)
        a.line(
            64 - width,
            54 + i,
            64 + width,
            54 + i,
            T[3 if i % 11 in (0, 1, 2) else 4 if i % 7 else 6],
        )
        a.line(64 - width, 54 + i, 63 - width // 2, 54 + i, T[6 if i % 9 < 2 else 5])
    a.line(28, 57, 51, 76, T[2])
    for r in (41, 43, 44, 49, 51):
        for x in range(-r, r + 1):
            h = ((r * r - x * x) ** 0.5) * 0.21
            for s in (-1, 1):
                y = round(h * s - x * 0.31)
                if s > 0 or x * x + y * y > 28**2:
                    a.dot(64 + x, 54 + y, E[8 if r % 2 else 6])
    a.d.arc((124, 13, 225, 113), 235, 160, T[6])
    for i in range(15):
        ang = pi * (2 * i / 15)
        u, v = round(174 + 45 * cos(ang)), round(63 + 45 * sin(ang))
        a.line(u, v, u + round(cos(ang) * 4), v + round(sin(ang) * 4), T[7])
    points = [
        (112, 28),
        (143, 59),
        (166, 34),
        (189, 53),
        (216, 35),
        (227, 69),
        (185, 91),
    ]
    for (x, y), (u, v) in pairwise(points):
        if k or u != 189:
            a.line(x, y, u, v, B[6])
    for j, (x, y) in enumerate(points):
        star(a, x, y, [3, 4, 5][j % 3], T[7], B[10])
    for j in (-1, 1):
        a.d.arc((164 + j, 45, 189 + j, 72), 125, 99, E[7])
    for i in range(3):
        a.line(26, 99 + i * 6, 104, 99 + i * 6, T[6])
    for j, x in enumerate([35, 52, 68, 84, 98]):
        if j > 1 and not k:
            break
        y = 108 if j % 2 == 0 else 102
        disc(a, x, y, 3, 2, B[9])
        a.line(x + 3, y, x + 3, y - 10, B[9])
    if not k:
        for x in range(75, 106, 8):
            a.line(x, 101, x, 105, B[7], 2)


def pail(a, x, y, u, p, waterline):
    # Slats follow the slight taper, bound at both ends.
    a.d.arc((x - u, y - u - 13, x + u, y + 27), 179, 359, E[2], 3)
    a.d.arc((x - u, y - u - 13, x + u, y + 27), 205, 312, E[6])
    bev(a, x - 10, y - u - 13, x + 10, y - u - 7, L, 5, 2)
    a.poly(
        [(x - u, y), (x + u, y), (x + u - 6, y + 42), (x - u + 6, y + 42)], p[6], E[1]
    )
    for i in range(-3, 4):
        v = x + i * (u // 4)
        a.line(v, y, v - i * 2, y + 41, p[2])
        a.line(v + 1, y, v + 1 - i * 2, y + 41, p[8])
        a.line(v + 4, y + 11, v + 3 - i, y + 19, p[5])
    bev(a, x - u + 2, y + 6, x + u - 2, y + 10, S, 5, 1)
    bev(a, x - u + 4, y + 34, x + u - 4, y + 39, S, 4, 1)
    for i in (-1, 1):
        rim(a, x + i * (u - 4), y + 9, 3, 3, B)
    disc(a, x, y, u, 6, p[4], E[1])
    disc(a, x, y - 1, u, 6, p[7], E[2])
    disc(a, x, y - 1, u - 3, 4, T[5] if waterline else E[2])
    if waterline:
        a.line(x + 2, y - 1, x + 11, y - 1, T[9])
        a.line(x - 8, y - 3, x + 1, y - 3, Q[9])
        disc(a, x - 12, y - 1, 5, 2, H[8])


def pails(a, k):
    # Twilight wall and the tiny flower garden.
    for y in range(60, 110, 12):
        for x in range(10, 224, 32):
            u = x - 3 * ((y // 12) % 2)
            bev(a, u, y, min(u + 31, 248), y + 11, E, 6 + a.r.randint(0, 1), 3)
            a.line(u + 7, y + 3, u + 14, y + 3, E[8])
    for x in (66, 179):
        for j in range(3):
            a.line(x + j, 10, x + j, 71, L[4 + 2 * j])
    for x in range(12, 220, 36):
        bev(a, x, 54, x + 34, 66, E, 7, 3)
    shadow(a, 131, 104, 104, 13)
    pail(a, 87, 55, 32, L, True)
    pail(a, 163, 64, 28, T, k == 1)
    for x, y in [(26, 62), (41, 76), (205, 63), (221, 73), (229, 52), (197, 75)]:
        a.line(x, y, x, 105, LEAF[2], 2)
        for j in (0, 1):
            leaf(a, x, 102 - j * 10, -13 if j else 15, -13)
        flower(a, x, y)
    if k:
        flower(a, 156, 63)
    else:
        for x, y in [(50, 98), (59, 110), (116, 106), (191, 106), (181, 111)]:
            disc(a, x, y, 4, 2, T[6])
            a.dot(x - 1, y, T[10])


def lamp(a, k):
    sky(a, 124)
    for x in range(7, 249):
        h = round(52 + sin(x * 0.04) * 8 + cos(x * 0.125) * 4)
        for i in range(22):
            tone = (i / 22) ** 0.84
            a.glaze(
                x,
                h + i,
                round((0.5 + 0.35 * sin(x * 0.42) + 0.13 * cos(x * 0.06)) * tone * 13),
                P[9],
            )
        y0 = 98 - round(6 * cos(0.08 * x) + 11 * sin(x * 0.04) + 2 * sin(x * 0.21))
        a.line(x, y0, x, 124, T[1])
        a.line(x, y0, x, y0 + 1, T[6])
    for x in (46, 100, 155, 209):
        a.box(x - 3, 7, x + 3, 124, T[1])
        a.line(x - 1, 8, x - 1, 123, T[6])
        for y in [8, 119]:
            bev(a, x - 5, y, x + 5, y + 6, B, 4, 1)
    a.line(132, 75, 132, 93, T[0], 2)
    a.line(132, 82, 128, 95, T[1])
    a.line(132, 83, 137, 95, T[1])
    star(a, 132, 73, 6, B[7], B[10])
    if k == 0:
        for x in (173, 182):
            for y in (41, 50):
                a.box(x, y, x + 6, y + 6, H[9], B[7])
    else:
        for i, x in enumerate((26, 68, 117, 145, 185, 227)):
            star(a, x, 40 + round(10 * sin(i)), 5, T[8], E[10])


def paper(a, k):
    shadow(a, 131, 107, 112, 8)
    for x, y in [(53, 22), (202, 30)]:
        a.poly(
            [(x - 7, y), (x + 6, y - 1), (x + 12, y + 69), (x - 23, y + 71)], T[4], E[2]
        )
    a.poly([(19, 32), (222, 14), (236, 90), (39, 112)], Q[9], E[3])
    for i in range(7):
        x = 39 + i * 27
        a.line(x, 32 - round(i * 2.3), x + 12, 105 - round(i * 2.8), Q[7])
    for j in range(13):
        a.line(30 + j, 39 + j * 5, 218 + j, 23 + j * 5, Q[7])
    for i, h in enumerate([14, 7]):
        x = 47 + 109 * i
        y = 69 - i * 9
        last = (x, y)
        for j, s in enumerate([-1, 1, 0, -1, 1, -1, 0]):
            u = x + 13 * (j + 1) - 3 * i * j
            v = y + s * h - j
            a.line(*last, u, v, T[3] if i == 0 else L[3], 2)
            last = (u, v)
    for x, y in [(43, 23), (199, 12)]:
        bev(a, x, y, x + 15, y + 8, E, 5, 2)
        rim(a, x + 7, y + 4, 3, 3, B)
    if k:
        for x, y in [(66, 91), (142, 86), (118, 95)]:
            bev(a, x, y, x + 34, y + 18, T, 7, 2)
            for i in range(7):
                u = x + 3 + 4 * i
                a.line(u, y + 12, u + 3, y + 3 + i, T[2], 1)


if __name__ == "__main__":
    cover().save(fa.OUT / "field_book.png")
    frames = []
    for k in range(2):
        for i, func in enumerate(
            (sprout, last_seat, joint, kettle, chart, pails, lamp, paper)
        ):
            a = study(i)
            func(a, k)
            grain(a, 2926, 2)
            frames.append(a.im)
    fa.grid("field_plates.png", frames, 4)
