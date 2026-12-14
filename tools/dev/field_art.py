"""The Archivist's field book and the answer over the west rail.
Run python tools/dev/field_art.py to build these original game sprites.
"""

from math import cos, pi, sin
from random import Random

from PIL import Image

if __package__:
    from . import holiday_art as art
else:
    import holiday_art as art

Joiner, ramp, bev, strip, disc, rim, pin = (
    art.Joiner,
    art.ramp,
    art.bev,
    art.strip,
    art.disc,
    art.rim,
    art.pin,
)
B, C, H, I, M, P, R, S = (
    art.BRASS,
    art.BLUE,
    art.HONEY,
    art.INK,
    art.MILK,
    art.PINE,
    art.RED,
    art.STEEL,
)
LILAC = ramp(
    "211c38 2d254e 483468 674282 8359ac 9768bf b683da c796ec dbb1fa fdd5ea ffeeda"
)
PAGE = ramp(
    "482f36 653d38 945e44 b17c50 ca9661 dfb375 ecc98c f4d8a1 f6e2b0 fceed0 fff4d7"
)
TEAL = ramp(
    "172134 1b2b40 243c53 295266 2c6b74 3d868b 62a5a0 80c2b2 a4d9c0 c8eace e2f6cb"
)
LEATHER = ramp(
    "291e30 423040 724137 8b5236 a35c37 ba7442 d28747 ea9d58 fbb869 ffc986 fce5ac"
)
COLORS = [art.LEAF, R, H, C, LILAC, P, B, I]
OUT = art.sf.ROOT / "art/story"
GLYPHS = [
    [
        "......###",
        ".....####",
        "###..##.#",
        "####.#...",
        "#.###....",
        "...##....",
        "....#....",
        "...###...",
        "..##.##..",
    ],
    [
        "....#....",
        "...###...",
        "..##.##..",
        ".##...##.",
        "##..#..##",
        ".#.###.#.",
        ".#.#.#.#.",
        ".#.#.#.#.",
        ".###.###.",
    ],
    [
        "....#....",
        "...###...",
        "..#.#.#..",
        ".#..#..#.",
        "#...#...#",
        "#...#...#",
        ".##.#.##.",
        "..#####..",
        "....#....",
    ],
    [
        "....#....",
        "...##....",
        "...###...",
        "..##.##..",
        ".##...##.",
        ".#.#...#.",
        ".#..#..#.",
        "..##..#..",
        "....##...",
    ],
    [
        "..####...",
        ".##..###.",
        "##.#...##",
        "#..###..#",
        "#.#####.#",
        "#..###..#",
        "##...#.##",
        ".###..##.",
        "...####..",
    ],
    [
        "....#....",
        "...#.#...",
        "..#...#..",
        ".#.###.#.",
        ".#.#.#.#.",
        ".#.#.#.#.",
        "..#.#.#..",
        "...###...",
        "....#....",
    ],
    [
        "....#....",
        ".#..#..#.",
        "...###...",
        "..#...#..",
        "##..#..##",
        "..#...#..",
        "...###...",
        ".#..#..#.",
        "....#....",
    ],
    [
        "....#....",
        "....#....",
        "....#....",
        ".#..#..#.",
        "#.#.#.#.#",
        "...#.#...",
        "....#....",
        ".........",
        "..#####..",
    ],
]


def glyph(a, idx, x, y, color, scale=1):
    for j, row in enumerate(GLYPHS[idx]):
        for k, cell in enumerate(row):
            if cell == "#":
                l, t = x + (k - 4) * scale, y + (j - 4) * scale
                a.box(l, t, l + scale - 1, t + scale - 1, color)


def marker(idx, shine):
    a = Joiner(20, 26, 1)
    p = COLORS[idx]
    # Small hanging pin. Its two folds curl under the bottom edge.
    a.poly([(5, 9), (14, 9), (14, 24), (10, 21), (5, 24)], p[5], B[0])
    a.line(7, 11, 7, 21, p[8])
    a.line(13, 10, 13, 21, p[2])
    bev(a, 5, 3, 14, 8, B, 6, 1)
    pin(a, 9, 5, S)
    bev(a, 1, 5, 18, 20, B, 5 + int(shine == 2), 3)
    bev(a, 3, 7, 16, 18, p, 2 + int(shine == 2), 2)
    glyph(a, idx, 10, 13, p[0])
    glyph(a, idx, 10, 12, p[8 + min(shine, 2)])
    if shine:
        star(a, 3, 6, shine + 1, p[8], p[10])
        if shine > 1:
            star(a, 17, 18, 2, B[8], B[10])
    return a.im


def star(a, x, y, r, edge, centre):
    a.line(x - r, y, x + r, y, edge)
    a.line(x, y - r, x, y + r, edge)
    if r >= 3:
        disc(a, x, y, 1, 1, centre)
    a.dot(x, y, centre)


def sky(frame):
    """Leave the frames, star globe, mountains and mast in the existing art."""
    a = Joiner(288, 38, 13)
    rng = Random(14)
    hue = ramp("205475 286e80 398988 4aa593 66c895 90db9b bff4ae eafbc2")
    phase = 2 * pi * frame / 24
    for x in range(6, 282):
        if x % 72 not in range(6, 67) or 75 <= x <= 138:
            continue
        t = x * 0.07
        n = sin(t + 0.32 * cos(phase)) * 0.52 + sin(t * 1.6 - 0.5 * sin(phase)) * 0.26
        strength = 0.58 + 0.33 * sin(x * 0.034 + sin(phase))
        strength *= min(1, abs((x - 103) / 47) ** 2)
        base = round(23 + 8 * n + 2 * sin(x * 0.13 + phase))
        top = max(8, base - 10 - round(4 * cos(t * 2 + phase)) - rng.randint(0, 4))
        for y in range(top, base + 6):
            level = (y - top) / (base - top)
            k = min(1.0, level) if y <= base else max(0, 1.0 - (y - base) / 6.0)
            k *= 0.78 + 0.22 * sin(x * 1.29 + phase)
            lum = int(7 * k * strength)
            opacity = round(235 * k * strength)
            if y == base:
                opacity = min(240, opacity + 30)
            if opacity > 14:
                a.dot(x, y, (*hue[lum], opacity))
    for x, y in [
        (22, 19),
        (36, 17),
        (63, 24),
        (155, 11),
        (167, 24),
        (182, 18),
        (205, 23),
        (235, 14),
        (253, 20),
        (270, 25),
    ]:
        c = hue[round(5 + 1.6 * sin(tau(x) + phase))]
        star(a, x, y, 1 if frame // 4 == x % 6 else 0, c, hue[7])
    return a.im


def tau(value):
    return (value % 13) * 2 * pi / 13


def grid(path, frames, cols):
    w, h = frames[0].size
    dest = Image.new("RGBA", (w * cols, h * ((len(frames) + cols - 1) // cols)))
    for i, im in enumerate(frames):
        dest.paste(im, (w * (i % cols), h * (i // cols)))
    dest.save(OUT / path)


# Marks in the night sky. Positions are connected in pen order and left open
# at a lift. The same designs are cut in enamel on the six physical bookmarks.
NIGHT = {
    "sovereign": [
        [
            (0, 6),
            (0, 1),
            (-2, -2),
            (-7, -4),
            (-5, 0),
            (0, 1),
            (2, -4),
            (6, -6),
            (5, -1),
            (0, 1),
        ],
        [(-3, 7), (0, 5), (3, 7)],
    ],
    "chancellor": [
        [(-7, 0), (0, -7), (7, 0)],
        [(-5, -2), (-5, 6), (-2, 6), (-2, 1), (0, -1), (2, 1), (2, 6), (5, 6), (5, -2)],
    ],
    "forgemaster": [
        [(0, -7), (-6, 0), (-4, 4), (0, 6), (4, 4), (6, 0), (0, -7), (0, 6)]
    ],
    "harbinger": [
        [(0, -7), (5, 0), (6, 3), (3, 6), (0, 7), (-4, 6), (-6, 2), (-5, -1), (0, -7)],
        [(-3, 2), (-1, 4)],
    ],
    "shepherd": [
        [
            (-5, 6),
            (-7, 2),
            (-6, -3),
            (-3, -6),
            (2, -7),
            (6, -4),
            (7, 0),
            (5, 5),
            (0, 7),
            (-3, 5),
        ],
        [(-3, 0), (0, -2), (3, 0), (1, 2), (-3, 0)],
        [(0, -4), (0, 4)],
    ],
    "warden": [
        [(0, -7), (-5, -2), (-4, 3), (0, 7), (4, 3), (5, -2), (0, -7)],
        [(-2, 2), (-2, -1), (0, -3), (2, -1), (2, 2), (0, 4), (-2, 2)],
        [(0, 1)],
    ],
}


def bloom(a, x, y, r, c, strength):
    for j in range(-r, r + 1):
        for i in range(-r, r + 1):
            u, v = x + i, y + j
            d = (i * i + j * j) ** 0.5
            if d < r and 0 <= u < a.w and 0 <= v < a.h:
                alpha = int(strength * ((1 - d / r) ** 2))
                if a.im.getpixel((u, v))[3] < alpha:
                    a.dot(u, v, (*c, alpha))


def constellation(idx, strokes, frame):
    a = Joiner(56, 56, 138 + idx)
    p = COLORS[idx]
    points = {}
    base = tau(idx) * 1.27 + frame * pi / 6
    bump = sin(base)
    bloom(a, 28, 28, 27, p[6], round(104 + 24 * bump))
    for path in strokes:
        prev = None
        for x, y in path:
            pos = 28 + 2 * x, 28 + 2 * y
            if prev is not None:
                a.line(*prev, *pos, (*p[8], 174))
            points[pos] = 1
            prev = pos
    for i, (u, v) in enumerate(points):
        light = cos(base + i * 1.46)
        bloom(a, u, v, 4, p[7], round(185 + 38 * light))
        if i % 4 == 0 or light > 0.85:
            star(a, u, v, 2 if light > 0.64 else 1, (*p[9], 223), M[10])
        else:
            a.dot(u, v, p[10])
    for i in range(30):
        angle = a.r.random() * 2 * pi
        r = a.r.randrange(15, 23)
        x, y = round(28 + r * cos(angle)), round(28 + r * sin(angle))
        a.dot(x, y, (*p[8], round(91 + 80 * sin(base + angle * i))))
    return a.im


def answer(frame):
    a = Joiner(98, 82, 33)
    t = frame * pi / 8
    e = (sin(t) + 1) * 0.5
    bloom(a, 49, 41, round(31 + 6 * e), art.LEAF[5], round(180 + 58 * e))
    for i in range(80):
        ang = a.r.uniform(0, 6.28)
        r = a.r.random() * 32 + 6
        x = round(49 + 1.25 * r * cos(ang))
        y = round(41 + 0.75 * r * sin(ang) - 0.22 * r * cos(ang))
        a.dot(x, y, (*P[7 + i % 3], round(120 + 91 * sin(i * 0.4 + t))))
    for i in range(4):
        x, y = 49, 41
        for j in range(41):
            u = (j + 5) / 52
            r = round(u * u * 41)
            theta = 1.55 * i + u * 4 + 0.2 * e
            v = round(49 + 1.25 * r * cos(theta))
            w = round(41 + 0.66 * r * sin(theta) - 0.19 * r * cos(theta))
            a.line(x, y, v, w, (*P[7], int(125 * (1 - u))))
            x, y = v, w
    for k in range(6):
        h = round(10 + e * 5) - k
        a.line(49 - k, 41 - h, 49 - k, 41 + h, (*P[8], 211 - 30 * k))
        a.line(49 + k, 41 - h, 49 + k, 41 + h, (*P[8], 211 - 30 * k))
    star(a, 49, 41, round(9 + e * 6), P[9], M[10])
    star(a, 49, 41, round(4 + e * 3), M[10], M[10])
    disc(a, 49, 41, 2, 2, M[10])
    return a.im


if __name__ == "__main__":
    grid("field_clips.png", [marker(i, t) for t in range(3) for i in range(8)], 8)
    grid("relay_sky.png", [sky(t) for t in range(24)], 4)

    for i, key in enumerate(NIGHT):
        grid(
            "sign_" + key + ".png",
            [constellation(i, NIGHT[key], n) for n in range(12)],
            12,
        )
    grid("seventh_light.png", [answer(n) for n in range(16)], 16)
