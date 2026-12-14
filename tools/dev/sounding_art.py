"""Build the portable tide recorder, the mine console's indicator and the
four listening stations. The case uses the same enamel and brass as Echo's
concourses. Run python tools/dev/sounding_art.py in the project root.
"""

from math import cos, pi, sin

from PIL import Image

if __package__:
    from .holiday_art import BLUE as C
    from .holiday_art import BRASS as B
    from .holiday_art import HONEY as H
    from .holiday_art import INK as I
    from .holiday_art import MILK as M
    from .holiday_art import PINE as P
    from .holiday_art import RED as R
    from .holiday_art import STEEL as S
    from .holiday_art import (
        Joiner,
        base,
        bev,
        disc,
        pin,
        rim,
        sf,
        strip,
    )
else:
    from holiday_art import BLUE as C
    from holiday_art import BRASS as B
    from holiday_art import HONEY as H
    from holiday_art import INK as I
    from holiday_art import MILK as M
    from holiday_art import PINE as P
    from holiday_art import RED as R
    from holiday_art import STEEL as S
    from holiday_art import (
        Joiner,
        base,
        bev,
        disc,
        pin,
        rim,
        sf,
        strip,
    )


def screw(a, x, y, r=3):
    disc(a, x, y + 1, r + 1, r + 1, S[6])
    disc(a, x, y, r + 1, r + 1, S[0])
    disc(a, x, y, r, r, S[3])
    disc(a, x - 1, y - 1, r - 1, r - 1, S[7])
    a.line(x - 1, y + 1, x + 1, y - 1, S[1])


def grille(a, x, y, w, n):
    for i in range(n):
        v = y + i * 4
        a.box(x, v, x + w, v + 1, I[0])
        a.line(x + 1, v + 2, x + w - 2, v + 2, S[6])
        a.line(x + 2, v, x + w // 2, v, S[2])


def dial(a, x, y, r, scale, angle):
    disc(a, x, y + 1, r + 2, r + 2, S[1], S[0])
    rim(a, x, y, r, r, B)
    disc(a, x, y, r - 3, r - 3, M[9], B[1])
    for i in range(scale + 1):
        c, s = cos(pi * (0.77 + 1.46 * i / scale)), sin(pi * (0.77 + 1.46 * i / scale))
        colour = R[5] if i > scale - 3 else S[3]
        a.line(
            round(x + c * (r - 4)),
            round(y + s * (r - 4)),
            round(x + c * (r - 5 - i % 2)),
            round(y + s * (r - 5 - i % 2)),
            colour,
        )
    a.line(x, y, round(x + cos(angle) * (r - 5)), round(y + sin(angle) * (r - 5)), R[4])
    disc(a, x, y, 2, 2, S[5], I[1])


def floor_drum(frame):
    a = Joiner(28, 47, 201)
    base(a)
    # U-shaped copper inductors, suspended writing arm and chart roll.
    for x in [5, 21]:
        bev(a, x - 2, 26, x + 2, 43, S, 5, 1)
        bev(a, x - 3, 39, x + 3, 43, S, 4, 1)
        bev(a, x - 2, 7, x + 2, 30, B, 5)
        for y in range(9, 26, 4):
            a.line(x - 1, y, x + 1, y, S[1])
            a.line(x - 1, y + 1, x, y + 1, B[8])
    bev(a, 2, 24, 24, 39, P, 4, 3)
    bev(a, 6, 6, 20, 32, S, 3, 2)
    # Recorder in the shape of a clock, with a lit pointer when armed.
    bev(a, 10, 1, 16, 7, B, 5, 1)
    lamp = [S, C, P][frame]
    strip(a, 11, 2, 15, 5, lamp)
    if frame == 0:
        a.box(12, 3, 14, 4, S[4])
    dial(a, 13, 14, 9, 8, [-2.4, -1.1, -0.44][frame])
    for x in [3, 20]:
        a.box(x, 27, x + 3, 34, I[2])
        for y in [28, 31, 34]:
            a.line(x, y, x + 2, y, B[7])
            a.dot(x + 2, y, B[4])
    bev(a, 6, 25, 20, 35, B, 6, 1, 0)
    a.box(8, 26, 18, 35, M[8])
    for y in range(28, 35, 2):
        a.line(8, y, 18, y, M[6])
    trace = [(8, 31), (10, 31), (11, 29), (13, 33), (15, 27), (16, 31), (18, 31)]
    a.d.line(trace, R[5] if frame != 2 else P[4])
    bev(a, 5, 35, 21, 38, S, 6, 1, 0)
    strip(a, 10, 35, 16, 38, lamp)
    if frame == 0:
        a.line(11, 36, 15, 36, S[4])
    return a.im


def console(frame):
    a = Joiner(32, 22, 316)
    for x in [4, 24]:
        bev(a, x, 6, x + 3, 21, S, 5, 1, 0)
    bev(a, 0, 2, 31, 17, S, 5, 2)
    bev(a, 2, 3, 29, 15, B, 6, 2, 0)
    a.box(4, 5, 27, 13, P[1])
    wave = [
        (5, 9),
        (8, 9),
        (10, 7),
        (12, 11),
        (14, 9),
        (16, 9),
        (17, 6),
        (20, 12),
        (22, 9),
        (26, 9),
    ]
    a.d.line(wave, P[7] if frame else H[8])
    for i in range(4):
        u = 7 + i * 5
        a.box(u, 15, u + 2, 16, P[8] if frame else S[2])
    return a.im


def case():
    w, h = 608, 352
    a = Joiner(w, h, 117)
    # Rubberised edges over navy steel and the split brass handle housings.
    bev(a, 0, 0, 607, 351, S, 3, 13)
    bev(a, 3, 3, 604, 346, S, 5, 11)
    bev(a, 7, 6, 600, 343, P, 3, 9)
    for x in [2, 571]:
        for y in [11, 304]:
            bev(a, x, y, x + 34, y + 32, B, 5, 5)
            bev(a, x + 3, y + 4, x + 31, y + 28, B, 6, 4)
            screw(a, x + 17, y + 16)
        for t in [61, 117, 183, 239]:
            xx = x if x == 2 else x + 25
            bev(a, xx, t, xx + 9, t + 38, B, 5, 2)
            for ty in [t + 3, t + 30]:
                a.box(xx + 1, ty, xx + 7, ty + 5, S[1])
                a.line(xx + 1, ty + 3, xx + 7, ty + 3, B[8])
    bev(a, 13, 12, 594, 333, P, 4, 8)
    bev(a, 16, 14, 591, 329, S, 3, 6)
    # Upper fascia and three imprinted depth and pressure scales.
    bev(a, 20, 17, 587, 67, I, 3, 5, 0)
    a.box(24, 21, 583, 64, I[1])
    a.line(25, 63, 582, 63, I[5])
    for y in [24, 59]:
        a.line(26, y, 215, y, I[3])
    for x in [24, 220, 581]:
        for y in [22, 61]:
            pin(a, x, y, B)
    dial(a, 51, 42, 18, 17, -0.835)
    grille(a, 25, 34, 9, 5)
    # The bank of readout lights is drawn in game.
    bev(a, 349, 24, 517, 60, S, 6, 3)
    a.box(353, 28, 513, 56, P[1])
    a.line(353, 29, 513, 29, P[2])
    for x in range(357, 513, 8):
        a.line(x, 30, x, 55, P[2])
    for y in [36, 42, 48]:
        a.line(354, y, 512, y, P[2])
    for u in [529, 558]:
        grille(a, u, 28, 17, 8)
    # Instruction strip behind glass.
    bev(a, 21, 70, 586, 96, S, 6, 2, 0)
    a.box(24, 73, 583, 92, M[8])
    a.line(25, 74, 582, 74, M[9])
    for x in [29, 578]:
        screw(a, x, 82, 2)
    # The tablet bed. A key slot is exactly 480 px across.
    bev(a, 18, 99, 589, 265, B, 5, 6)
    bev(a, 22, 102, 585, 261, B, 7, 4)
    bev(a, 25, 105, 582, 258, S, 4, 3)
    a.box(29, 109, 578, 254, I[0])
    for x in [31, 546]:
        bev(a, x, 110, x + 30, 252, S, 5, 3)
        for y in [116, 247]:
            screw(a, x + 15, y)
        for y in range(122, 244, 10):
            a.line(x + 5, y, x + (12 if y % 20 else 9), y, S[2])
            a.line(x + 6, y + 1, x + 9, y + 1, S[7])
            a.line(x + 21, y, x + 26, y, S[2])
        for y in [114, 241]:
            pin(a, x + 4, y, B)
            pin(a, x + 26, y, B)
    # Lower enamel strip and sliding metal latches.
    bev(a, 20, 269, 587, 326, S, 4, 4)
    bev(a, 25, 272, 582, 298, I, 3, 3, 0)
    a.box(29, 275, 578, 294, I[1])
    for x in [35, 572]:
        pin(a, x, 285, B)
    for x in [71, 445]:
        bev(a, x, 326, x + 91, 348, B, 5, 4)
        bev(a, x + 6, 329, x + 84, 343, S, 4, 3)
        for u in [x + 12, x + 78]:
            screw(a, u, 336, 2)
        grille(a, x + 28, 332, 33, 3)
    return a.im


def stair(bell):
    # Copper brackets on the stone either side of the old flooded stair.
    a = Joiner(128, 64, 312)
    for x in [12, 115]:
        sign = 1 if x < 64 else -1
        disc(a, x, 47, 11, 4, (18, 11, 30, 122))
        bev(a, x - 6, 41, x + 6, 48, S, 4, 2)
        bev(a, x - 4, 13, x + 4, 45, B, 4, 1)
        a.line(x - 2, 15, x - 2, 42, B[8])
        for y in [15, 35, 42]:
            bev(a, x - 5, y - 2, x + 5, y + 2, S, 4)
            pin(a, x, y, B)
        for y in range(18, 32, 4):
            a.line(x - 1, y, x + 2, y, B[2])
        if not bell:
            for y in [20, 24, 28]:
                a.line(x - 3, y, x + 3, y, C[5])
                a.line(x - 3, y + 1, x + 3, y + 1, C[8] if y == 24 else C[4])
            for i in range(13):
                u = x + sign * (4 + i // 3)
                v = 44 + i
                a.line(u - 1, v, u + 1, v, C[3])
                a.dot(u, v, C[8] if i % 5 else C[5])
            bev(a, x - 6, 8, x + 6, 13, S, 4, 2)
            disc(a, x, 9, 4, 3, C[6], C[1])
            a.line(x - 2, 8, x + 1, 8, C[10])
            continue
        if sign == 1:
            bev(a, x - 4, 10, x + 4, 13, S, 5)
            for y in [23, 28]:
                strip(a, x - 5, y, x + 5, y + 2, H)
            continue
        a.line(x, 18, x - 11, 8, B[0])
        a.line(x, 17, x - 10, 8, B[6])
        bev(a, x - 19, 5, x + 4, 10, B, 5, 1)
        for u in [x - 17, x]:
            pin(a, u, 8, S)
        u = x - 15
        a.line(u, 11, u, 30, I[0])
        rim(a, u, 30, 2, 3, H)
        disc(a, u, 18, 6, 6, H[5], B[1])
        a.poly(
            [
                (u - 6, 17),
                (u + 6, 17),
                (u + 8, 24),
                (u + 10, 26),
                (u - 10, 26),
                (u - 8, 24),
            ],
            H[5],
            B[1],
        )
        for i in range(4):
            a.line(u - 2 - i, 14 + i, u - 4 - i, 23, H[9 - i])
        a.line(u + 4, 17, u + 6, 24, B[2])
        bev(a, u - 10, 24, u + 10, 28, B, 6, 1)
        disc(a, u, 27, 9, 1, B[1])
        a.line(u - 10, 29, u - 10, 47, I[0])
        a.line(u - 9, 30, u - 9, 48, B[6])
        rim(a, u - 9, 49, 4, 6, R, 6)
        a.line(u - 12, 49, u - 6, 49, M[9])
    return a.im


def copy_sheet():
    a = Joiner(46, 32, 312)
    bev(a, 2, 5, 43, 30, B, 3, 1)
    a.box(4, 6, 41, 27, M[7])
    for x in range(6, 41, 6):
        a.line(x, 6, x, 27, M[6])
    for y in range(8, 27, 5):
        a.line(4, y, 41, y, M[6])
    for x in [4, 41]:
        bev(a, x - 2, 4, x + 2, 29, H, 6)
    a.line(7, 16, 39, 16, B[4])
    for x0, dx, dy, p in [(7, 4, 2, C), (23, 2, 1, R)]:
        for t, (j, k) in enumerate(zip([0, 1, -3, 3, 0], [1, -3, 3, 0, 0])):
            y0 = 16 if x0 == 7 else 21
            for v in [0, 1]:
                a.line(
                    x0 + dx * t,
                    y0 + j * dy + v,
                    x0 + dx * (t + 1),
                    y0 + k * dy + v,
                    p[3],
                )
    for x in [10, 35]:
        rim(a, x, 5, 3, 3, R)
    return a.im


def sheet(filename, frames):
    w, h = frames[0].size
    image = Image.new("RGBA", (w * len(frames), h))
    for i, frame in enumerate(frames):
        image.paste(frame, (w * i, 0))
    image.save(sf.LUNAR / filename)


if __name__ == "__main__":
    case().save(sf.ROOT / "art/story/soundings.png")
    sheet("tide_recorder.png", [floor_drum(i) for i in range(3)])
    sheet("sounding_receiver.png", [console(i) for i in range(2)])

    sheet("tide_mark.png", [stair(False), stair(True)])
    sheet("pen_copy.png", [copy_sheet()])
