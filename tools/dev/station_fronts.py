"""Architectural bays and shared pressure walls, 24 painted pixels to a tile.

Run python tools/dev/station_fronts.py from the root for all the door
atlases. tools/bake_floor.py also calls pressure_walls() for the concourse.
All measurements are native pixels. The right hand strip of each atlas
holds a copy of its closed leaves for the animation in lunar_portal.gd.
"""

import itertools
from pathlib import Path

from PIL import Image

if __package__:
    from .everlight.rafters import Joiner, ramp
    from .gloaming_font import G
else:
    from everlight.rafters import Joiner, ramp
    from gloaming_font import G

ROOT = Path(__file__).resolve().parents[2]
LUNAR = ROOT / "art/lunar"
OUT = LUNAR / "entrances"
W, H, C, LEAF = 432, 228, 216, 436
BERRY = ramp(
    "28213a 41203e 5c3052 7e395e 9e4165 b75274 d16981 e38b96 ffadb0 ffd4be fff4d4"
)
CREAM = ramp(
    "2c263a 494052 685764 816f74 9a8581 b39b86 c8b196 e1caa1 efd9ae fcebbe fff9d9"
)
NAVY = ramp(
    "13182e 1e2138 2d304d 393e60 414f6b 4d607d 667e96 819bae 9ab5c1 c1d3d3 ebede0"
)
INKED = ramp(
    "12172d 1a2342 212f54 2f406c 365384 426b98 5286a6 70a6bb 87c7cd a5ebde e4fff1"
)
GREEN = ramp(
    "172035 192d43 1b4053 225368 206876 2a8184 389c94 5bb8a4 74dbb5 b9f6ce e9fff1"
)
RED = ramp(
    "292036 50273c 6d2d3d 8c393d a8493f c35c43 d7764e e38c56 fba567 ffc682 ffe7b1"
)
GOLD = ramp(
    "2c1f34 4d2834 763738 9b5134 bb6f38 d59040 efaa4f f8c668 ffde88 ffe7a9 fff4d4"
)
ICE = ramp(
    "111a31 192a4e 1c3d61 22517a 316b97 3985a6 46a9bf 60ccd5 8ee9e1 a8fff1 ecfffc"
)
GLASS = ramp(
    "141a35 212849 23395a 2c5275 3d6a8f 538da9 65a7be 86bcc4 add7d3 c4f3dc eeffea"
)
AMBER = ramp(
    "2d1f37 522c43 783949 a64e47 c86a47 e1864b f9af56 f6c866 fadc80 ffe9b2 fff6d1"
)
PC = CREAM


def bev(a, l, t, r, b, p=PC, k=7, cut=2, detail=1):
    cut = max(0, min(cut, (r - l) // 2, (b - t) // 2))

    def corners(l, t, r, b, c):
        return [
            (l + c, t),
            (r - c, t),
            (r, t + c),
            (r, b - c),
            (r - c, b),
            (l + c, b),
            (l, b - c),
            (l, t + c),
        ]

    a.poly(corners(l, t, r, b, cut), p[max(0, k - 3)], p[0])
    if r - l > 3 and b - t > 3:
        c = max(0, cut - 1)
        a.poly(corners(l + 1, t + 1, r - 2, b - 2, c), p[k])
        a.line(l + 1 + cut, t + 1, r - cut - 2, t + 1, p[min(k + 2, 10)])
        a.line(l + 1, t + cut, l + 1, b - cut - 2, p[min(k + 1, 10)])
        a.line(l + cut + 1, b - 2, r - cut - 2, b - 2, p[max(1, k - 1)])
        a.line(r - 2, t + cut + 1, r - 2, b - cut - 2, p[max(1, k - 1)])
        if detail and r - l > 12 and b - t > 9:
            for x in [l + 3, r - 4]:
                for y in [t + 3, b - 4]:
                    a.dot(x, y, p[max(k - 4, 1)])
                    a.dot(x, y + 1, p[min(10, k + 1)])
            for i in range((r - l) * (b - t) // 90):
                x = a.r.randint(l + 3, r - 5)
                y = a.r.randint(t + 3, b - 4)
                a.line(
                    x,
                    y,
                    min(x + a.r.randint(0, 3), r - 4),
                    y,
                    p[k + a.r.choice((-1, 1))],
                )


def strip(a, l, t, r, b, c=ICE):
    a.box(l, t, r, b, c[1])
    a.box(l + 1, t + 1, r - 1, b - 1, c[6])
    a.box(l + 2, t + 1, r - 2, b - 2, c[9])


def slit(a, l, t, r, b, tint=INKED):
    bev(a, l, t, r, b, NAVY, 4)
    for y in range(t + 3, b - 2, 3):
        a.line(l + 3, y, r - 3, y, tint[0])
        a.line(l + 3, y + 1, r - 3, y + 1, tint[5])


def tag(a, x, y, text, k=1, p=ICE):
    w = sum(len(G[c][0]) + 1 for c in text) - 1
    x -= w * k // 2
    for c in text:
        for j, line in enumerate(G[c]):
            for i, ink in enumerate(line):
                if ink != "#":
                    continue
                col = x + i * k
                row = y + j * k
                a.box(col, row + 1, col + k - 1, row + k, p[2])
                a.box(col, row, col + k - 1, row + k - 1, p[10 if j < 4 else 8])
        x += k * (len(line) + 1)


def lettering(a, x, y, text, accent, tint=ICE, k=2):
    w = max((sum(len(G[c][0]) + 1 for c in text)) * k // 2 + 13, 41)
    bev(a, x - w - 3, y - 14, x + w + 3, y + 13, accent, 5, 6)
    bev(a, x - w, y - 12, x + w, y + 11, NAVY, 2, 4, 0)
    tag(a, x, y - 7 * k // 2 - 1, text, k, tint)
    for s in [-1, 1]:
        a.box(x + s * (w - 7) - 1, y - 3, x + s * (w - 7) + 1, y + 1, tint[6])
        a.dot(x + s * (w - 7), y - 2, tint[10])


def port(a, x, b, p=CREAM, trim=INKED, tint=ICE):
    # Two pressure leaves in a deep steel rebate.
    bev(a, x - 32, b - 67, x + 31, b, p, 7, 9)
    bev(a, x - 27, b - 62, x + 26, b + 1, trim, 6, 6)
    bev(a, x - 22, b - 56, x + 21, b + 1, NAVY, 2, 4, 0)
    a.box(x - 18, b - 51, x + 17, b - 1, NAVY[0])
    for s in [-1, 1]:
        u = x + (0 if s > 0 else -18)
        bev(a, u, b - 50, u + 17, b - 1, NAVY, 5, 1, 0)
        bev(a, u + 2, b - 47, u + 15, b - 24, trim, 7, 3, 0)
        bev(a, u + 3, b - 46, u + 14, b - 26, GLASS, 4, 2, 0)
        a.line(u + 5, b - 34, u + 11, b - 40, GLASS[8])
        a.line(u + 5, b - 31, u + 11, b - 37, GLASS[6])
        a.box(u + 2, b - 19, u + 15, b - 6, NAVY[4], NAVY[2])
        a.line(u + 4, b - 8, u + 13, b - 8, NAVY[6])
        a.line(u + 4, b - 10, u + 13, b - 10, NAVY[3])
        v = x + s * 2
        a.box(v - 1, b - 26, v + 1, b - 13, NAVY[1])
        a.line(v, b - 25, v, b - 16, GOLD[8])
        v = x + s * 24
        strip(a, v - 2, b - 45, v + 2, b - 18, tint)
        bev(a, v - 4, b - 14, v + 4, b - 2, trim, 4, 1)
        a.box(v - 2, b - 12, v + 2, b - 9, p[7])
        bev(a, v - 4, b - 55, v + 4, b - 48, trim, 4, 1)
    strip(a, x - 14, b - 60, x + 13, b - 56, tint)
    for j in range(3):
        w = 20 + j * 2
        yy = b + j * 4
        bev(a, x - w, yy, x + w - 1, yy + 4, NAVY, 6, 1, 0)
        for z in range(4):
            a.line(x + z * 4 - 7, yy + 1, x + z * 4 - 6, yy + 1, NAVY[4])
    strip(a, x - 14, b + 3, x + 13, b + 6, GOLD)


def emblem(a, x, y, p=ICE):
    # Open book with an orbiting four-point star.
    for s in (-1, 1):
        a.poly(
            [
                (x + s, y - 4),
                (x + s * 7, y - 7),
                (x + s * 12, y - 7),
                (x + s * 12, y + 5),
                (x + s * 6, y + 5),
                (x + s, y + 8),
            ],
            p[7],
            NAVY[0],
        )
        a.line(x + s * 2, y - 3, x + s * 8, y - 5, p[10], 2)
        a.line(x + s * 2, y + 4, x + s * 9, y + 1, p[5])
        a.line(x + s * 2, y + 1, x + s * 9, y - 2, p[5])
        a.line(x + s * 2, y + 9, x + s * 10, y + 7, p[8])
    a.line(x, y - 16, x, y - 8, GOLD[9])
    a.line(x - 3, y - 12, x + 3, y - 12, GOLD[9])
    a.box(x - 1, y - 13, x + 1, y - 11, GOLD[8])


def display(a, x, t, w, h, frame=PC, tint=AMBER, show=True):
    l = x - w // 2
    r = x + w // 2
    b = t + h
    bev(a, l - 2, t - 3, r + 2, b + 3, frame, 5, 5)
    bev(a, l, t, r, b, NAVY, 2, 4, 0)
    a.box(l + 4, t + 4, r - 4, b - 5, tint[4])
    for j in range(t + 5, b - 4):
        a.line(l + 4, j, r - 4, j, tint[max(2, min(7, 7 - (j - t) // 9))])
    for q in range(l + 6, r - 5, 12):
        a.line(q, t + 4, q, b - 5, tint[4])
    strip(a, l + 6, t + 4, r - 6, t + 8, tint)
    if show:
        for yy in range(b - 7, t + 16, -13):
            a.line(l + 4, yy, r - 4, yy, INKED[0], 2)
            a.line(l + 4, yy + 1, r - 4, yy + 1, frame[6])
            left = l + 6
            while left < r - 8:
                width = a.r.randint(2, 4)
                height = a.r.randint(6, 10)
                p = a.r.choice([INKED, RED, GREEN, GOLD, AMBER, PC])
                a.box(left, yy - height, left + width - 1, yy - 1, p[3])
                a.box(left, yy - height, left + width - 2, yy - 2, p[5])
                a.line(left, yy - height + 1, left + width - 2, yy - height + 1, p[8])
                left += width
    for offset in [9, 13, 16]:
        for k in range(min(16, h - 13)):
            if k + offset < w - 6:
                a.glaze(l + offset + k, t + 25 - k, 3, (193, 223, 234))
    for u in range(l + (w // 2 if w < 68 else w // 3), r - 12, max(15, w // 3)):
        a.box(u - 1, t + 3, u + 1, b - 3, frame[4], NAVY[0])
        a.line(u - 1, t + 4, u - 1, b - 4, frame[7])
    bev(a, l - 2, b, r + 2, b + 5, frame, 5, 1)


def conduit(a, l, r, t, p, bands=26):
    a.box(l, t, r, t + 6, NAVY[1])
    for j, k in enumerate((4, 7, 6, 5, 3), 1):
        a.line(l + 1, t + j, r - 1, t + j, p[k])
    for x in range(l + 6, r - 3, bands):
        bev(a, x - 2, t - 2, x + 3, t + 7, NAVY, 5, 1)


def pier(a, x, t, b, p=PC, trim=NAVY):
    bev(a, x - 11, t, x + 11, b, trim, 4, 4)
    bev(a, x - 9, t + 3, x + 8, b - 12, p, 7, 4)
    bev(a, x - 12, b - 16, x + 11, b, trim, 4, 2)
    a.box(x - 8, b - 11, x + 7, b - 9, p[6])
    strip(a, x - 4, t + 11, x + 4, t + 17, GOLD)
    slit(a, x - 6, b - 33, x + 5, b - 20)


def panels(a, l, t, r, b, p=CREAM, sz=24, dpt=22):
    a.box(l, t, r, b, NAVY[1])
    for y in range(t, b, dpt):
        for x in range(l, r, sz):
            xx = min(r, x + sz - 1)
            yy = min(b, y + dpt - 1)
            if min(xx - x, yy - y) < 3:
                continue
            bev(a, x, y, xx, yy, p, a.r.choice([5, 6, 6, 6, 7]), 2)


def canopy(a, l, t, r, b, p, trim, glazing=False):
    # A service cap receding across the complete length of a pressure bay.
    a.poly(
        [(l, t + 14), (l + 14, t), (r - 14, t), (r, t + 14), (r, b), (l, b)],
        NAVY[2],
        NAVY[0],
    )
    panels(a, l + 12, t + 4, r - 12, b - 4, p, 32, 24)
    for s in (l, r - 12):
        bev(a, s, t + 14, s + 12, b, trim, 6, 3)
    bev(a, l - 2, b - 5, r + 2, b + 6, trim, 5, 5)
    a.line(l + 2, b + 4, r - 3, b + 4, p[7])
    if glazing:
        for x in range(l + 30, r - 55, 33):
            bev(a, x, t + 9, x + 29, b - 10, INKED, 4, 3, 0)
            for i in (1, 6):
                for k in range(min(14, b - t - 25)):
                    a.line(
                        x + 5 + i + k, b - 15 - k, x + 5 + i + k, b - 14 - k, INKED[6]
                    )
            a.line(x + 4, t + 13, x + 24, t + 13, GLASS[7])


# Different enamels for the hull and for each occupied part of a hall.
PLUM = ramp(
    "181932 251f44 362851 44315f 594076 79518b 986299 b379a3 da99ac f7c5c6 ffefcd"
)
SAGE = ramp(
    "112b37 1f3540 274557 315c66 417575 599488 73aa8a 91c198 b6dba2 dcecb8 fbffd8"
)
TILE = ramp(
    "251f35 35334c 47465c 545873 66728b 798e9f 8ea9b4 aac3c6 cad7d3 e1e5dc ffedd7"
)
COPPER = ramp(
    "251932 3b2736 572f34 773b3b 994f39 b9613b cf783e e4944c f4b366 ffd68e fff4c4"
)
ROOFS = {
    "library": INKED,
    "weaver": BERRY,
    "common": GREEN,
    "mess": RED,
    "aptA": SAGE,
    "aptB": COPPER,
    "aptDoc": GLASS,
    "aptSec": INKED,
    "aptEmpty": GREEN,
    "aptMoog": PLUM,
    "armoury": TILE,
    "furn": COPPER,
    "bram": GOLD,
    "bar": PLUM,
    "fab": COPPER,
    "medbay": GREEN,
}


def mixed(base, colour, tint):
    return [
        tuple(round((100 - tint) * v / 100 + tint * z / 100) for v, z in zip(a, b))
        for a, b in zip(base, colour)
    ]


# Blue shadows remain in all the local enamels. The shop fronts get
# the full pigment. Service decks are further from the concourse lights.
HULL = mixed(NAVY, TILE, 15)
DECK = {
    name: mixed(HULL, p, 53 if name in ("bram", "fab", "furn", "mess", "aptB") else 69)
    for name, p in ROOFS.items()
}


def plate(a, x, y, w, tone, k, public):
    # A split maintenance hatch every other course. Pair adjacent short
    # rows into broad flush plates, leaving a single dark expansion seam.
    bottom = y + 23
    end = x + w - 1
    a.box(x, y, end, bottom, tone[k])
    if (y // 24) % 2 == 0:
        a.line(x, y, end, y, tone[k - 2])
        a.line(x + 1, y + 1, end - 1, y + 1, tone[k + 1])
        a.line(x + 3, y + 1, x + min(w - 4, 16), y + 1, tone[k + 2])
    else:
        a.line(x + 1, bottom, end, bottom, tone[k - 1])
    a.line(x, y, x, bottom, tone[k - 2])
    a.line(x + 1, y + 2, x + 1, bottom - 1, tone[k + 1])
    a.line(end, y + 1, end, bottom - 1, tone[k - 1])
    for u in (x + 4, end - 4):
        t = y + (4 if (y // 24) % 2 == 0 else 18)
        a.line(u, t, u + 1, t, tone[2])
        a.dot(u, t + 1, tone[k + 1])
    if a.r.random() < (0.095 if public else 0.065):
        slit(a, x + 6, y + 6, end - 6, y + 17)
    elif w > 29 and a.r.random() < 0.13:
        x0 = x + 7
        a.line(x0, y + 12, x0 + 10, y + 12, tone[k - 1], 2)
        a.line(x0, y + 10, x0 + 7, y + 10, tone[k + 1])
        a.line(x0 + 5, y + 15, x0 + 14, y + 15, tone[k + 1])
        a.line(x0 + 16, y + 15, x0 + 18, y + 15, tone[k + 1])
    for _ in range(a.r.randrange(2, 6)):
        v = a.r.randint(y + 3, y + 20)
        u = a.r.randint(x + 3, end - 6)
        a.line(u, v, u + a.r.randrange(1, 4), v, tone[k + a.r.choice((-1, 1))])


def seam(a, zones):
    # A continuous folded metal rail tracks the tile steps around each
    # pressure block. All four sides are inset into their owner's roof.
    for (x, y), name in zones.items():
        l = x * 24
        t = y * 24 - 24
        r = l + 23
        b = t + 23
        for dx, dy in [(0, -1), (1, 0), (0, 1), (-1, 0)]:
            if zones.get((x + dx, y + dy)) == name:
                continue
            if dx == -1 or dy == -1:
                p = [
                    NAVY[1],
                    NAVY[3],
                    DECK[name][8],
                    DECK[name][6],
                    DECK[name][5],
                    NAVY[2],
                ]
            else:
                p = [
                    NAVY[1],
                    NAVY[2],
                    DECK[name][4],
                    DECK[name][5],
                    DECK[name][7],
                    NAVY[2],
                ]
            for i, c in enumerate(p):
                if dx:
                    u = l + i if dx < 0 else r - i
                    a.line(u, t, u, b, c)
                else:
                    v = t + i if dy < 0 else b - i
                    a.line(l, v, r, v, c)
            if (x + y) % 4 == 1:
                if dx:
                    u = l if dx < 0 else r - 5
                    bev(a, u, t + 8, u + 5, t + 15, NAVY, 5, 1, 0)
                else:
                    v = t if dy < 0 else b - 5
                    bev(a, l + 8, v, l + 15, v + 5, NAVY, 5, 1, 0)


def rim(a):
    # Form the horizon from the same whole tile runs as the deck. The
    # steel angle, lamp slots and glass seals all turn on a square joint.
    from station_layout import CX, CY, PROFILE

    cx = CX * 24 + 12
    cy = CY * 24
    segments = []
    joints = []

    def run(x, y, u, v):
        left, right = sorted((x, u))
        top, bottom = sorted((y, v))
        if top == bottom and abs(top - cy) > 1500:
            if left == cx:
                left += 118
            if right == cx:
                right -= 118
        if left == right and abs(left - cx) > 1490:
            if top == cy:
                top += 174
            if bottom == cy:
                bottom -= 174
            if left < cx:
                gap = 76 * 24
                if top < cy and bottom > gap:
                    bottom = gap
        if top > bottom or left > right or (top == bottom and left == right):
            return
        segments.append((left, top, right, bottom))

    for sx in (-1, 1):
        for sy in (-1, 1):
            y = cy
            for i, (n, reach) in enumerate(PROFILE):
                x = cx + sx * (reach * 24 + 12)
                y2 = cy + sy * (n + 1) * 24
                u = (
                    cx + sx * (PROFILE[i + 1][1] * 24 + 12)
                    if i < len(PROFILE) - 1
                    else cx
                )
                run(x, y, x, y2)
                if x < cx and 76 * 24 < y2 < cy:
                    continue
                run(x, y2, u, y2)
                joints.append((x, y2))
                if u != cx:
                    joints.append((u, y2))
                y = y2
    # The skywalk leaves the hull above the west tram. Terminate both
    # ends against the pressure ring and wrap the pod on the exposed sides.
    edge = [
        (48, 76),
        (42, 76),
        (42, 73),
        (41, 73),
        (41, 70),
        (39, 70),
        (39, 68),
        (25, 68),
        (25, 70),
        (23, 70),
        (23, 73),
        (22, 73),
        (22, 86),
        (24, 86),
        (24, 88),
        (27, 88),
        (27, 90),
        (37, 90),
        (37, 88),
        (40, 88),
        (40, 86),
        (42, 86),
        (42, 85),
        (46, 85),
    ]
    for (x, y), (u, v) in itertools.pairwise(edge):
        segments.append(
            (min(x, u) * 24, min(y, v) * 24, max(x, u) * 24, max(y, v) * 24)
        )
    # Omit caps on the one-tile returns, where they would overlap.
    joints.extend(
        (edge[i][0] * 24, edge[i][1] * 24)
        for i in (0, 1, 4, 6, 7, 9, 12, 14, 16, 17, 19, 22, 23)
    )
    segments.append((46 * 24, 85 * 24, 46 * 24, cy - 174))
    joints.append((46 * 24, cy - 174))
    # Nest the courses in order, so even the inside steps are continuous.
    for d, c in [
        (31, HULL[0]),
        (28, HULL[4]),
        (26, HULL[2]),
        (22, HULL[1]),
        (20, TILE[6]),
        (18, HULL[4]),
        (14, HULL[5]),
        (11, TILE[7]),
        (9, HULL[2]),
    ]:
        for x, y, u, v in segments:
            a.box(x - d, y - d, u + d, v + d, c)
    for x, y, u, v in segments:
        length = max(u - x, v - y)

        def rect(lo, hi, half, ink, x=x, y=y, u=u, v=v):
            if x == u:
                a.box(x - half, y + lo, u + half, y + hi, ink)
            else:
                a.box(x + lo, y - half, x + hi, v + half, ink)

        # Leave the stepped joints clear of the long-edge glints.
        if x == u and v - y >= 54:
            a.line(x - 19, y + 19, x - 19, v - 19, TILE[8])
            a.line(x + 18, y + 19, x + 18, v - 19, HULL[3])
        elif y == v and u - x >= 54:
            a.line(x + 19, y - 19, u - 19, y - 19, TILE[8])
            a.line(x + 19, y + 18, u - 19, y + 18, HULL[3])
        if length < 68:
            continue
        n = max(1, (length - 28) // 45)
        for i in range(n):
            l = 18 + (length - 36) * i // n
            r = 18 + (length - 36) * (i + 1) // n
            if i % 4 == 3:
                rect(l + 1, r - 1, 13, NAVY[0])
                rect(l + 3, r - 3, 10, PC[6])
                rect(l + 5, r - 5, 7, PC[8])
                rect(l + 8, r - 8, 4, HULL[4])
            else:
                rect(l + 1, r - 1, 7, INKED[1])
                rect(l + 4, r - 4, 5, ICE[4])
                rect(l + 6, r - 6, 2, ICE[7])
                rect(l + 8, r - 8, 0, ICE[9])
    for j, (x, y) in enumerate(joints):
        # Forged caps alternate with the larger four-bolt couplers.
        wide = j % 2 == 0
        d = 20 if wide else 12
        mat = GOLD if wide else TILE
        bev(a, x - d, y - d, x + d, y + d, HULL, 5, 1)
        bev(a, x - d + 4, y - d + 4, x + d - 4, y + d - 4, mat, 6, 1)
        if wide:
            bev(a, x - 11, y - 10, x + 11, y + 10, INKED, 3, 1)
            strip(a, x - 7, y - 4, x + 7, y + 4, ICE)
        else:
            a.box(x - 4, y - 4, x + 4, y + 4, HULL[2])
            a.box(x - 2, y - 2, x + 2, y + 2, ICE[6])
    # Capped transit tube ends. The narrow band sits on structural tiles
    # beyond the transfer pad. The five-tile central aisle is entirely clear.
    for tx, side in [(49, -1), (185, 1)]:
        xx = tx * 24 + 12
        for y in [91 * 24 - 4, 98 * 24 + 10]:
            l, r = sorted([xx - 5 * side, xx + 157 * side])
            bev(a, l, y, r, y + 32, HULL, 5, 6)
            strip(a, l + 9, y + 11, r - 8, y + 20, ICE)
        u = xx + 101 * side
        bev(a, u - 64, 90 * 24, u + 64, 101 * 24, TILE, 5, 13)
        for y in range(91, 100, 2):
            v = y * 24
            bev(a, u - 56, v, u + 56, v + 29, INKED, 4, 5)
            slit(a, u - 44, v + 3, u + 44, v + 25)
        for x in [u - 51, u + 51]:
            strip(a, x - 3, 94 * 24, x + 3, 97 * 24, GOLD)


def wall_returns(a, zones, solid):
    """Fit the side wings to the last occupied tile in each column.

    Follow the actual load bearing wall, including the occasional single
    tile reveal. The same fascia connects the lift, apartments, shops and
    chamfered ends. Never extend a lintel into the walking lane.
    """
    from station_layout import BAYS

    # On columns with several decks use only the uninterrupted part of
    # the wall. This keeps the canopy clear of the alley behind the shop.
    courses = {}
    for (x, y), name in zones.items():
        if solid(x, y + 1):
            continue
        cx, cy, facing = BAYS[name]
        if facing == "S" and abs(cx - x) < 7:
            continue
        depth = 1
        while depth < 6 and zones.get((x, y - depth)) == name:
            depth += 1
        courses.setdefault((name, y, min(5, depth)), []).append(x)
    for (name, y, depth), cells in sorted(courses.items()):
        cells.sort()
        start = cells[0]
        for u, v in zip(cells, cells[1:] + [cells[-1] + 2]):
            if v == u + 1:
                continue
            left, right = start * 24, u * 24 + 23
            start = v
            b = (y + 1) * 24 - 1
            cx, cy, facing = BAYS[name]
            if facing == "S" and y == cy - 1:
                # Return the shared apron behind the outer door rib.
                if left < cx * 24:
                    right += 13
                else:
                    left -= 13
            wing(a, left, right, b, depth, name)


def wing(a, l, r, b, depth, name):
    width = r - l + 1
    p = ROOFS[name]
    cold = name in ("medbay", "aptDoc", "aptSec", "armoury", "aptEmpty")
    t = b - min(99, depth * 24 - 2)
    cap = max(b - depth * 24 - 11, t - 44)
    base = DECK[name]
    # Stepped service deck. Even the narrow tips have a folded lip
    # connected to the load-bearing jamb, not a square of flat wall.
    a.box(l, cap, r, b, HULL[1])
    if t - cap >= 20:
        panels(a, l + 2, cap + 2, r - 2, t, base, 24, 32)
        conduit(a, l + 1, r - 1, cap + 5, p, 36)
        for u in (l + 2, r - 6):
            bev(a, u, cap + 4, u + 4, t + 6, HULL, 5, 1, 0)
        if t - cap > 32 and width > 36:
            a.line(l + 10, t - 15, r - 10, t - 15, base[3])
            a.line(l + 10, t - 14, r - 10, t - 14, base[6])
    else:
        bev(a, l, cap, r, t + 8, base, 6, 3)
    tint = mixed(CREAM, p, 24 if cold else 14)
    if width < 32 or depth < 2:
        bev(a, l, t + 3, r, b - 2, base, 6, 2)
        bev(a, l + 3, t + 7, r - 3, b - 12, tint, 7, 3)
        if b - t > 41:
            strip(a, l + 7, t + 15, r - 7, t + 21, AMBER if not cold else ICE)
        if b - t > 72:
            slit(a, l + 5, b - 38, r - 5, b - 21)
            a.line(l + 8, t + 26, l + 8, b - 43, tint[9])
    else:
        # Cream enamel interlocks with the shared ivory hull along a
        # stepped side. A recessed light shelf repeats the front windows.
        panels(a, l + 3, t + 4, r - 3, b - 9, tint, 30, 38)
        rail = t + 18
        if width >= 40 and b - t >= 49:
            if width >= 60 and name in (
                "library",
                "bar",
                "bram",
                "common",
                "mess",
                "aptEmpty",
                "armoury",
            ):
                win = min(b - t - 38, 41)
                mid = (l + r) // 2
                if win > 17:
                    display(
                        a,
                        mid,
                        rail,
                        width - 30,
                        win,
                        p,
                        GLASS if cold else AMBER,
                        name == "library",
                    )
            else:
                slit(a, l + 11, rail, r - 11, rail + 13)
                strip(a, l + 12, rail + 16, r - 12, rail + 20, ICE if cold else AMBER)
        if b - t > 82:
            bev(a, l + 4, b - 30, r - 4, b - 17, base, 4, 3)
            a.line(l + 8, b - 26, r - 8, b - 26, base[7])
        for u in (l, r - 8):
            bev(a, u, t + 4, u + 8, b - 5, HULL, 4, 2)
            bev(a, u + 2, t + 7, u + 6, b - 16, base, 6, 1, 0)
    # Two lines that continue through the width of the storefront.
    bev(a, l, t - 6, r, t + 6, p, 5, 2)
    a.line(l + 2, t + 2, r - 2, t + 2, base[7])
    a.line(l + 2, t + 4, r - 2, t + 4, PC[7])
    bev(a, l, b - 13, r, b, base, 4, 2)
    a.line(l + 3, b - 10, r - 3, b - 10, p[8])
    if width > 50:
        for x in (l + 6, r - 6):
            a.line(x, b - 9, x, b - 4, base[2])
            a.dot(x + 1, b - 7, base[8])


def umbilicals(a):
    """Tie the front assemblies into roof services, inside the decks."""

    # Short vertical fixtures are shared across both pipes of a riser.
    def riser(x, first, end, p):
        if first + 12 >= end:
            return
        bev(a, x - 10, first, x + 10, end, HULL, 3, 3)
        for u, m in ((x - 5, NAVY), (x + 2, p)):
            for j, k in enumerate([2, 4, 6, 5, 3]):
                a.line(u + j, first + 1, u + j, end - 2, m[k])
        for y in range(first + 4, end - 3, 31):
            bev(a, x - 9, y - 2, x + 9, y + 2, HULL, 6, 1, 0)
            a.line(x - 5, y, x + 5, y, HULL[4])

    for x, y, bottom, name in (
        (81, 44, 48, "common"),
        (149, 44, 48, "mess"),
        (96, 38, 42, "aptB"),
        (126, 35, 43, "aptA"),
        (132, 37, 42, "aptA"),
        (159, 71, 78, "aptDoc"),
        (164, 73, 78, "aptDoc"),
        (150, 104, 108, "armoury"),
        (101, 57, 61, "library"),
        (122, 57, 61, "weaver"),
        (75, 124, 131, "fab"),
        (80, 126, 131, "fab"),
        (150, 125, 131, "medbay"),
        (158, 122, 129, "medbay"),
        (94, 132, 137, "aptMoog"),
        (130, 131, 136, "aptEmpty"),
        (98, 112, 115, "furn"),
    ):
        riser(x * 24 + 12, y * 24, bottom * 24, DECK[name])

    # The corner crescents join their neighbour along an angled spine.
    # The exposed piping stops at a union behind the equipment cabinet.
    for x, y, u, v, name in (
        (72, 51, 76, 49, "common"),
        (82, 43, 91, 40, "common"),
        (145, 42, 149, 45, "mess"),
        (155, 49, 158, 51, "mess"),
        (96, 36, 102, 39, "aptB"),
        (122, 42, 130, 40, "aptA"),
        (71, 125, 77, 129, "fab"),
        (147, 126, 155, 129, "medbay"),
        (130, 133, 137, 136, "aptEmpty"),
        (94, 133, 98, 136, "aptMoog"),
        (153, 108, 157, 111, "armoury"),
        (93, 61, 97, 63, "library"),
        (150, 81, 153, 78, "bram"),
        (81, 111, 84, 111, "bar"),
    ):
        left, right = x * 24 + 8, u * 24 + 8
        yy = y * 24 + 2
        if v > y:
            riser(right, yy, v * 24 + 8, DECK[name])
        elif v < y:
            riser(right, v * 24, yy + 13, DECK[name])
        for j, p in ((0, NAVY), (8, DECK[name])):
            conduit(a, left, right, yy + j, p, 44)
        for i in (left, right):
            bev(a, i - 10, yy - 5, i + 10, yy + 18, HULL, 4, 4)
            bev(a, i - 6, yy - 2, i + 6, yy + 14, DECK[name], 6, 2)
            a.line(i - 3, yy + 5, i + 3, yy + 5, INKED[2])
            a.line(i - 3, yy + 7, i + 3, yy + 7, ICE[6])


def pressure_glass(a):
    from .lunar_view import landscape

    # The header rests on the outer coupling. Fit the sill against the
    # wall face, flush with the first row of paving.
    x, y = 26 * 24, 73 * 24 - 86
    r, b = x + 287, y + 85
    bev(a, x - 16, y - 8, r + 16, b, HULL, 5, 5)
    bev(a, x - 11, y - 4, r + 11, b, NAVY, 6, 6)
    a.im.paste(landscape(), (x, y))
    for j in range(4):
        l = x + j * 72
        a.box(l, y, l + 71, y + 7, NAVY[1])
        bev(a, l, y - 4, l + 71, y + 4, HULL, 5, 2)
        a.line(l + 5, y + 5, l + 67, y + 5, GOLD[6])
        strip(a, l + 13, y - 1, l + 59, y + 2, ICE)
        a.box(l, b - 9, l + 71, b, HULL[1])
        a.line(l + 3, b - 8, l + 69, b - 8, ICE[4])
        bev(a, l, b - 6, l + 71, b, CREAM, 7, 1)
        a.line(l + 14, b - 5, l + 39, b - 5, CREAM[10])
    for j in range(5):
        u = x + j * 72
        a.box(u - 4, y + 4, u + 4, b - 5, HULL[0])
        bev(a, u - 2, y + 1, u + 2, b - 6, NAVY, 5, 1)
        a.line(u - 3, y + 5, u - 3, b - 9, INKED[8])
        for v in (y + 1, b - 9):
            bev(a, u - 6, v - 4, u + 6, v + 7, INKED, 4, 2)
            strip(a, u - 2, v, u + 2, v + 3, AMBER)
    # Two instrument rails panel the shoulders of the viewport.
    for u in (x - 28, r + 28):
        bev(a, u - 14, y - 1, u + 14, b, NAVY, 4, 3)
        bev(a, u - 10, y + 2, u + 10, b - 10, PC, 7, 3)
        slit(a, u - 7, y + 7, u + 7, y + 25)
        strip(a, u - 3, y + 32, u + 3, b - 18, AMBER)


def pressure_walls(rows, cuts):
    """Work from the actual edge runs. The back lip alone can cover a
    traveller on a tile north of the roof. Never cover the door approach."""
    from station_layout import PLANS, cells

    zones = {cell: name for name in PLANS for cell in cells(name)}
    tw, th = len(rows[0]), len(rows)
    a = Joiner(tw * 24, th * 24, 1308)
    caps = Image.new("L", a.im.size)
    from PIL import ImageDraw

    top = ImageDraw.Draw(caps)

    def solid(x, y):
        return 0 <= x < tw and 0 <= y < th and rows[y][x] in "#Wwz"

    def spans(y, predicate):
        start = None
        for x in range(tw + 1):
            if x < tw and predicate(x, y):
                if start is None:
                    start = x
            elif start is not None:
                yield start * 24, x * 24 - 1
                start = None

    # A single continuous deck behind the fronts. Vary the widths of
    # inspection plates but keep all the expansion joints on a grid.
    for y in range(1, th):
        t = y * 24 - 24
        for l, r in spans(y, solid):
            a.box(l, t, r, t + 47, NAVY[1])
            x = l
            while x <= r:
                w = min(r - x + 1, 48 if x % 48 == 0 else 24)
                name = zones.get((x // 24, y), "")
                if w == 48 and zones.get((x // 24 + 1, y), "") != name:
                    w = 24
                tone = DECK.get(name, HULL)
                k = 4 if name else 3
                # Keep the two halves of large plates at the same light level.
                if (19 * (x // 48) + 31 * (t // 48)) % 13 < 2:
                    k += 1
                plate(a, x, t, w, tone, k, bool(name))
                x += w
            for x in (l, r - 5):
                a.box(x, t, x + 5, t + 23, NAVY[1])
                a.line(x + 1, t, x + 1, t + 23, NAVY[6])
                a.line(x + 2, t, x + 3, t + 22, NAVY[4], 2)
        for l, r in spans(y, lambda x, y: solid(x, y) and not solid(x, y - 1)):
            top.rectangle((l, t, r, t + 23), 255)
            bev(a, l, t, r, t + 9, NAVY, 5, 2)
            for x in range(l + 10, r - 30, 96):
                strip(a, x, t + 3, x + 20, t + 6, ICE)
    seam(a, zones)
    # Continuous three-course faces along the hull. The line can step
    # without gaps, including where a long wall turns into a short wing.
    for y in range(1, th - 1):
        b = (y + 1) * 24 - 1
        for l, r in spans(y, lambda x, y: solid(x, y) and not solid(x, y + 1)):
            run = (r - l + 1) // 24
            dz = min(
                3,
                min(
                    1 + int(solid(x, y - 1)) + int(solid(x, y - 1) and solid(x, y - 2))
                    for x in range(l // 24, r // 24 + 1)
                ),
            )
            t = b - dz * 24 + 1
            a.box(l, t, r, b, NAVY[1])
            if rows[y + 1][l // 24] == "~":
                for x in range(l, r + 1, 24):
                    for v in range(t, b, 24):
                        plate(a, x, v, 24, HULL, 3, False)
                continue
            if dz == 1:
                bev(a, l, t, r, b, NAVY, 5, 3)
                continue
            x = l
            while x <= r:
                w = min(r - x + 1, 48)
                tone = DECK.get(zones.get((x // 24, y), ""), PC)
                bev(a, x, t + 8, x + w - 1, b - 7, tone, a.r.choice([6, 7, 7, 7]), 3)
                if w >= 40:
                    if (x // 48 + y) % 4 == 0:
                        slit(a, x + 8, t + 20, x + w - 8, t + 33)
                        strip(a, x + 9, t + 38, x + w - 9, t + 42, ICE)
                    else:
                        a.line(x + 6, b - 17, x + 14, b - 17, PC[5])
                        a.line(x + 6, b - 16, x + 14, b - 16, PC[8])
                        a.line(x + 9, b - 20, x + 14, b - 20, PC[5])
                x += w
            bev(a, l, t, r, t + 10, NAVY, 5, 2)
            a.line(l + 2, t + 9, r - 2, t + 9, GOLD[7])
            bev(a, l, b - 10, r, b, INKED, 4, 2)
            a.line(l + 2, b - 8, r - 3, b - 8, NAVY[6])
            if run >= 4:
                for x in range(l + 11, r - 9, 144):
                    bev(a, x - 9, t - 8, x + 9, b, INKED, 4, 4)
                    bev(a, x - 7, t - 3, x + 7, b - 13, PC, 7, 3)
                    strip(a, x - 3, t + 7, x + 3, t + 14, AMBER)
                    slit(a, x - 5, b - 26, x + 5, b - 14)
                    if x + 134 < r:
                        conduit(a, x + 22, x + 111, t - 16, NAVY, 37)
            for x in [l, r - 4]:
                a.box(x, t, x + 4, b, NAVY[2])
                a.line(x + 1, t + 3, x + 1, b - 4, NAVY[6])
    umbilicals(a)
    wall_returns(a, zones, solid)
    # A recessed services spine runs into the raised header from the back
    # of each room. Intake boxes, visible couplings and broken highlights
    # continue across the eave. Kept inside the reserved nine tile depth.
    for x, y in [
        (102, 68),
        (128, 68),
        (80, 54),
        (150, 54),
        (97, 48),
        (133, 48),
        (80, 136),
        (150, 136),
        (102, 122),
        (133, 142),
        (97, 142),
        (149, 116),
    ]:
        if not all(
            solid(xx, yy) for xx in range(x - 7, x + 8) for yy in range(y - 9, y)
        ):
            continue
        cx = x * 24 + 12
        t = (y - 9) * 24 - 4
        bev(a, cx - 169, t + 4, cx + 169, t + 61, NAVY, 3, 10)
        for j in (13, 29):
            conduit(a, cx - 154, cx + 154, t + j, NAVY if j == 13 else GOLD, 44)
        for side in (-1, 1):
            v = cx + side * 123
            bev(a, v - 29, t + 1, v + 29, t + 55, NAVY, 5, 6)
            slit(a, v - 21, t + 9, v + 21, t + 36)
            strip(a, v - 16, t + 40, v + 15, t + 44, ICE)
            for v in [cx + side * 47, cx + side * 72]:
                bev(a, v - 10, t, v + 10, t + 56, NAVY, 4, 5)
                bev(a, v - 7, t + 5, v + 7, t + 27, NAVY, 6, 2)
                a.line(v - 5, t + 8, v - 5, t + 24, PC[8])
        bev(a, cx - 33, t + 2, cx + 33, t + 48, INKED, 3, 3)
        for j in range(3):
            v = cx - 27 + j * 19
            bev(a, v, t + 7, v + 16, t + 38, GLASS, 4, 3)
            for k in (0, 6):
                a.line(v + 3, t + 21 + k, v + 12, t + 12 + k, GLASS[6], 2)
            strip(a, v + 2, t + 33, v + 14, t + 36, ICE)
    installations(a)
    rim(a)
    pressure_glass(a)
    for l, t, r, b in cuts:
        top.rectangle((int(l * 24), int(t * 24), int(r * 24) - 1, int(b * 24) - 1), 0)
    upper = Image.new("RGBA", a.im.size)
    upper.paste(a.im, mask=caps)
    return a.im, upper


def parcel(a, x, y, material, wide=44, height=35):
    # Insulated freight box. A broad lid and a narrower vertical lip.
    r = x + wide
    b = y + height
    bev(a, x + 1, y + 5, r + 2, b + 4, NAVY, 1, 4, 0)
    bev(a, x, y + 5, r, b, material, 4, 5)
    bev(a, x, y, r, b - 9, material, 6, 4)
    a.line(x + 4, b - 8, r - 4, b - 8, material[7])
    for u in (x + 5, r - 9):
        bev(a, u, y + 1, u + 4, b - 1, NAVY, 4, 1, 0)
        a.line(u + 1, y + 4, u + 1, b - 11, TILE[8])
        a.box(u + 1, b - 6, u + 3, b - 5, PC[8])
    if wide > 28:
        a.box(x + 13, y + 5, x + 23, y + 12, PC[9], material[2])
        for j in (0, 2, 3, 6):
            a.line(x + 15 + j, y + 6, x + 15 + j, y + 10, NAVY[3])
        a.line(x + 13, b - 16, r - 14, b - 16, material[5])
        strip(a, x + wide // 2 - 5, b - 7, x + wide // 2 + 5, b - 3, GREEN)
    else:
        a.line(x + 9, y + 5, r - 8, y + 5, PC[8])


def freight(a, l, t):
    # The dock sits on top of Bram's delivery lock. A small shuttle slides
    # along the yellow rails. A service trunk links it to the side entrance.
    x = l + 81
    for j in [0, 24]:
        bev(a, x + 26 + j, t + 145, x + 42 + j, t + 273, NAVY, 4, 3)
        a.line(x + 30 + j, t + 151, x + 30 + j, t + 270, GOLD[7], 2)
        for y in range(t + 168, t + 265, 21):
            bev(a, x + 24 + j, y, x + 43 + j, y + 7, GLASS, 5, 1)
    bev(a, x + 3, t + 234, x + 68, t + 284, NAVY, 5, 6)
    slit(a, x + 11, t + 241, x + 60, t + 269)
    strip(a, x + 21, t + 274, x + 49, t + 278, AMBER)
    bev(a, l + 4, t + 7, l + 167, t + 177, NAVY, 2, 14)
    bev(a, l, t, l + 163, t + 170, TILE, 5, 12)
    bev(a, l + 8, t + 10, l + 155, t + 162, NAVY, 2, 9, 0)
    for u in [l + 4, l + 144]:
        bev(a, u, t + 9, u + 15, t + 163, DECK["bram"], 6, 3)
        a.box(u + 4, t + 13, u + 11, t + 154, NAVY[2])
        for y in range(t + 16, t + 155, 5):
            a.line(u + 5, y, u + 10, y, NAVY[5])
        for y in [t + 18, t + 109]:
            bev(a, u - 2, y, u + 17, y + 31, GOLD, 6, 4)
            slit(a, u + 2, y + 4, u + 13, y + 19)
            strip(a, u + 2, y + 22, u + 13, y + 26, ICE)
    for v in [t + 5, t + 148]:
        bev(a, l + 21, v, l + 142, v + 17, NAVY, 2, 4)
        for i in range(10):
            u = l + 23 + i * 11
            a.poly(
                [(u, v + 13), (u + 6, v + 4), (u + 11, v + 4), (u + 5, v + 13)],
                GOLD[7 if i % 3 else 6],
            )
    for y in range(t + 27, t + 141, 10):
        conduit(a, l + 22, l + 141, y, NAVY, 30)
    for u, v, m in [
        (27, 51, GLASS),
        (77, 33, COPPER),
        (85, 84, GREEN),
        (35, 103, GOLD),
    ]:
        parcel(a, l + u, t + v, m)
    for v in (t + 7, t + 164):
        strip(a, x - 15, v, x + 15, v + 4, AMBER)


def stars(a, x, y, r, p):
    a.line(x - r, y, x + r, y, p[7])
    a.line(x, y - r - 1, x, y + r + 1, p[7])
    if r >= 3:
        a.box(x - 1, y - 1, x + 1, y + 1, p[9])
    a.dot(x, y, p[10])


def chart(a, l, t):
    # Horizontal constellation glass over the tavern, tucked between the
    # promenade coping and the upper casing of the recessed shutter.
    r = l + 182
    b = t + 90
    bev(a, l + 3, t + 4, r + 4, b + 6, NAVY, 2, 13)
    bev(a, l, t, r, b, PLUM, 6, 12)
    bev(a, l + 4, t + 4, r - 5, b - 6, GOLD, 6, 10)
    bev(a, l + 8, t + 8, r - 10, b - 11, INKED, 1, 8, 0)
    for _ in range(95):
        u = l + a.r.randint(16, 166)
        v = t + a.r.randint(14, 73)
        a.dot(u, v, a.r.choice([PLUM[6], INKED[5], ICE[7], PLUM[8]]))
    pts = [(76, 60), (91, 34), (111, 52), (144, 46), (159, 62), (154, 31), (132, 24)]
    for (x, y), (u, v) in itertools.pairwise(pts):
        a.line(l + x, t + y, l + u, t + v, INKED[6])
    for i, (x, y) in enumerate(pts):
        stars(a, l + x, t + y, 2 + i % 3, GOLD if i == 4 else ICE)
    for radius, c in [(24, PLUM[3]), (21, GOLD[5]), (20, GOLD[8]), (17, GOLD[9])]:
        a.d.ellipse(
            (l + 45 - radius, t + 43 - radius, l + 45 + radius, t + 43 + radius), fill=c
        )
    a.d.ellipse((l + 36, t + 17, l + 72, t + 53), fill=INKED[1])
    for x, y, radius in [(59, 37, 5), (66, 56, 2), (23, 23, 2), (84, 18, 1)]:
        stars(a, l + x, t + y, radius, AMBER)
    for x in (l + 5, r - 6):
        bev(a, x - 5, t + 27, x + 5, t + 58, NAVY, 5, 2)
        strip(a, x - 2, t + 33, x + 2, t + 52, PLUM)
    conduit(a, l + 28, r - 28, t + 81, GOLD, 27)


def air_unit(a, l, t, w, p, n=2):
    # Recessed equipment sits on the same inset plinth on both sides.
    r = l + w
    b = t + 61
    bev(a, l + 2, t + 5, r + 3, b + 4, NAVY, 2, 7, 0)
    bev(a, l, t, r, b, p, 5, 9)
    conduit(a, l + 6, r - 6, t + 7, NAVY, 33)
    for i in range(n):
        x = l + (i * 2 + 1) * w // (n * 2)
        if i % 2 == 0:
            y = t + 35
            for radius, k in [(19, 1), (18, 6), (15, 3), (13, 1)]:
                a.d.ellipse(
                    (x - radius, y - radius, x + radius, y + radius), fill=NAVY[k]
                )
            for off in range(0, 360, 72):
                a.d.pieslice((x - 12, y - 12, x + 12, y + 12), off, off + 43, NAVY[5])
            a.d.ellipse((x - 4, y - 4, x + 4, y + 4), fill=PC[6], outline=NAVY[1])
        else:
            slit(a, x - 17, t + 20, x + 17, t + 47)
            strip(a, x - 9, t + 49, x + 9, t + 53, ICE)


def sunlight(a, l, t, n, tint=GLASS):
    r = l + n * 34 + 11
    bev(a, l + 2, t + 7, r + 3, t + 52, NAVY, 2, 4)
    bev(a, l, t, r, t + 48, NAVY, 5, 5)
    for k in range(n):
        v = l + 6 + k * 34
        bev(a, v, t + 5, v + 31, t + 41, tint, 4, 3, 0)
        a.line(v + 3, t + 38, v + 28, t + 13, tint[5], 4)
        a.line(v + 4, t + 33, v + 25, t + 12, tint[7])
        for u in (10, 20):
            a.line(v + u, t + 7, v + u, t + 39, tint[3])
        for y in (t + 17, t + 28):
            a.line(v + 3, y, v + 29, y, tint[3])
        strip(a, v + 5, t + 41, v + 25, t + 45, tint)


def installations(a):
    # Desk lamps in the apartments and mechanical plant over the workshops
    # each have their own footprint. Preserve the shallow lip on the west.
    freight(a, 147 * 24, 70 * 24)
    chart(a, 78 * 24 + 8, 99 * 24 + 5)
    for x, y, w, k in [
        (71, 123, 98, "fab"),
        (148, 124, 90, "medbay"),
        (94, 36, 105, "aptB"),
        (158, 70, 112, "aptDoc"),
        (149, 103, 108, "armoury"),
    ]:
        air_unit(a, x * 24 + 3, y * 24 + 7, w, DECK[k])
    for x, y, n, k in [
        (80, 43, 3, GREEN),
        (146, 43, 3, GOLD),
        (122, 34, 4, GREEN),
        (132, 37, 2, GREEN),
        (100, 34, 4, COPPER),
        (92, 131, 3, PLUM),
        (128, 130, 3, GREEN),
        (100, 56, 3, GLASS),
        (121, 56, 3, PLUM),
        (79, 125, 3, COPPER),
        (157, 121, 2, GREEN),
        (60, 98, 3, GLASS),
        (160, 72, 4, ICE),
        (97, 111, 2, GOLD),
    ]:
        sunlight(a, x * 24 + 7, y * 24 + 2, n, k)


# A shared wall system. Local trim and warm display cases distinguish
# workshops, amenities and living quarters without changing the hull.
SOUTH = {
    "main_fab": ("FABRICATION", COPPER, GOLD),
    "main_medbay": ("MEDBAY", GREEN, ICE),
    "main_furn": ("TOBBIN'S", GOLD, AMBER),
    "main_armoury": ("ARMOURY", TILE, ICE),
    "main_aptEmpty": ("FLATS C", GREEN, ICE),
    "main_aptMoog": ("MOOGLI", PLUM, AMBER),
    "main_aptDoc": ("FAMILY", GLASS, ICE),
    "main_aptSec": ("SECURITY", INKED, ICE),
    "main_library": ("LIBRARY", INKED, ICE),
    "main_weaver": ("SESSKA'S", BERRY, AMBER),
    "main_aptA": ("FLATS A", GREEN, ICE),
    "main_aptB": ("FLATS B", RED, GOLD),
    "main_common": ("COMMON ROOM", GREEN, ICE),
    "main_mess": ("MESS HALL", RED, GOLD),
    "main_top": ("SURVEY", INKED, ICE),
    "top_lounge": ("LOUNGE", BERRY, ICE),
    "west_agri": ("AGRI", GREEN, ICE),
    "hotel_west": ("SPACEPORT", BERRY, AMBER),
    "eng_main": ("CONCOURSE", INKED, ICE),
    "agri_aptPlayer": ("HOME 1", GREEN, ICE),
    "agri_aptCoop": ("HOME 2", RED, GOLD),
}
NORTH = {
    "main_eng": ("ENGINEERING", RED, GOLD),
    "west_hotel": ("HOTEL", BERRY, AMBER),
    "top_main": ("CONCOURSE", INKED, ICE),
    "agri_west": ("", GREEN, ICE),
    "common_main": ("", COPPER, ICE),
    "mess_main": ("", RED, AMBER),
    "lounge_top": ("", GLASS, ICE),
    "bathhouse_east": ("", GREEN, ICE),
}
SIDE = {
    "main_bram": ("BRAM'S", GOLD, 1),
    "main_bar": ("RUSK'S", BERRY, -1),
    "top_museum": ("MUSEUM", GREEN, -1),
    "east_bathhouse": ("BATHS", GREEN, 1),
    "eng_bay": ("BAY", GOLD, 1),
    "museum_sanctum": ("SEAL", BERRY, -1),
    "museum_top": ("", GLASS, 1),
    "sanctum_museum": ("", PLUM, 1),
    "bay_eng": ("", RED, -1),
}
# Door tiles double as route targets. Their number determines the home on the other side.
TERRACES = (
    (28, 32, BERRY),
    (39, 32, COPPER),
    (75, 60, GLASS),
    (39, 60, INKED),
    (74, 32, ICE),
    (85, 32, GLASS),
    (28, 60, GOLD),
    (17, 60, GREEN),
)
for number, (_, _, palette) in enumerate(TERRACES, 1):
    SOUTH[f"east_home{number}"] = (
        f"FLAT {number:02d}",
        palette,
        ICE if number in (2, 3, 5, 8) else GOLD,
    )


def logo(a, x, y, key, light):
    if key == "library":
        return emblem(a, x, y, light)
    col = light[8]
    if key == "weaver":
        for j, c in enumerate((BERRY, GREEN, GOLD)):
            xx = x - 12 + j * 9
            a.box(xx - 2, y - 10, xx + 7, y + 9, c[5], NAVY[0])
            for i in range(4):
                a.line(xx - 1, y + i * 4 - 9, xx + 6, y + i * 4 - 7, c[8])
            for i in [-9, 9]:
                bev(a, xx - 3, y + i - 1, xx + 8, y + i + 1, c, 7)
    elif key in ("common", "mess"):
        # The common room's interlocking rings and the galley's steaming bowl.
        if key == "common":
            for s in (-1, 1):
                a.d.ellipse(
                    (x + s * 6 - 9, y - 9, x + s * 6 + 9, y + 9),
                    outline=light[7 if s < 0 else 10],
                    width=3,
                )
        else:
            a.d.pieslice((x - 14, y - 7, x + 14, y + 11), 0, 180, light[8])
            a.line(x - 13, y + 1, x + 13, y + 1, light[10], 2)
            a.line(x - 7, y + 12, x + 7, y + 12, light[6], 2)
            for u in (-6, 0, 6):
                for i in range(7):
                    a.line(
                        x + u + (i // 2) % 2,
                        y - 8 + i,
                        x + u + 1 + (i // 2) % 2,
                        y - 8 + i,
                        col,
                    )
    elif key == "medbay":
        # Caduceus colours translated into the doctor’s teal and white.
        for w, h in ((4, 14), (14, 4)):
            a.box(x - w, y - h, x + w, y + h, light[9])
        a.line(x - 3, y - 10, x - 3, y + 10, light[6])
    elif key == "armoury" or key == "aptSec":
        a.poly(
            [
                (x - 11, y - 10),
                (x, y - 13),
                (x + 11, y - 10),
                (x + 10, y + 3),
                (x, y + 13),
                (x - 10, y + 3),
            ],
            light[4],
            light[9],
        )
        a.line(x, y - 10, x, y + 9, light[9], 2)
        for j in range(2):
            a.line(x - 7, y - 6 + j * 5, x + 7, y - 6 + j * 5, light[7], 2)
    elif key == "fab":
        a.d.ellipse((x - 10, y - 10, x + 10, y + 10), fill=light[7], outline=GOLD[2])
        for u, v in (
            (0, 12),
            (0, -12),
            (12, 0),
            (-12, 0),
            (8, -8),
            (8, 8),
            (-8, 8),
            (-8, -8),
        ):
            a.box(x + u - 2, y + v - 2, x + u + 2, y + v + 2, light[8])
        a.d.ellipse((x - 6, y - 6, x + 6, y + 6), fill=NAVY[2], outline=light[10])
    elif key == "furn":
        for j in range(3):
            bev(
                a,
                x - 12 + j * 2,
                y - 12 + j * 8,
                x + 9 + j * 2,
                y - 5 + j * 8,
                AMBER,
                7,
                1,
                0,
            )
            a.line(x - 8 + j * 2, y - 9 + j * 8, x + 2 + j, y - 9 + j * 8, COPPER[5])
    elif key.startswith("apt"):
        tag(
            a,
            x,
            y - 7,
            {
                "aptCoop": "02",
                "aptPlayer": "01",
                "aptMoog": "M",
                "aptDoc": "F",
                "aptEmpty": "C",
            }.get(key, key[-1]),
            2,
            light,
        )
    elif key == "agri":
        for s in (-1, 1):
            a.poly(
                [(x, y + 7), (x + s * 12, y), (x + s * 14, y - 11), (x + s * 3, y - 6)],
                light[7],
            )
            a.line(x, y + 6, x + s * 8, y - 4, light[10])
        a.line(x, y + 2, x, y + 12, col, 2)
    else:
        a.d.ellipse((x - 10, y - 10, x + 10, y + 10), fill=light[6], outline=light[9])
        a.line(x - 16, y + 8, x + 16, y - 8, NAVY[1], 4)
        a.line(x - 16, y + 7, x + 16, y - 9, GOLD[7], 2)


def case(a, x, b, key, w, trim, side):
    display(
        a,
        x,
        b - 79,
        w,
        46,
        PC,
        ICE if key in ("lounge", "medbay", "aptSec", "armoury") else AMBER,
        key == "library",
    )
    if key == "medbay":
        for u in (-18, 18):
            bev(a, x + u - 12, b - 69, x + u + 11, b - 41, NAVY, 3, 2)
            for width, height in ((2, 7), (7, 2)):
                a.box(
                    x + u - width,
                    b - 56 - height,
                    x + u + width,
                    b - 56 + height,
                    GREEN[10],
                )
            strip(a, x + u - 6, b - 46, x + u + 5, b - 43, ICE)
    elif key in ("armoury", "fab", "aptSec"):
        for j in range(3):
            u = x + (j - 1) * 18
            bev(a, u - 8, b - 71, u + 8, b - 38, NAVY, 3, 3)
            slit(a, u - 6, b - 64, u + 6, b - 47)
            strip(a, u - 5, b - 45, u + 5, b - 42, ICE if key != "fab" else AMBER)
    elif key == "furn":
        for j in range(5):
            v = b - 42 - j * 5
            bev(
                a,
                x - 27 + (j % 2) * 7,
                v,
                x + 28 - (1 - j % 2) * 6,
                v + 5,
                COPPER,
                6 + j % 3,
                1,
            )
            a.line(x - 9 + j, v + 2, x + 9 - j, v + 2, GOLD[4])
    elif key == "weaver":
        for i in range(6):
            u = x - 22 + i * 8
            p = (BERRY, RED, GOLD, GREEN, GLASS, INKED)[i if side < 0 else 5 - i]
            a.box(u, b - 67, u + 6, b - 39, p[5], p[2])
            a.line(u + 1, b - 65, u + 1, b - 41, p[7])
            for v in (-59, -57, -45):
                a.line(u + 1, b + v, u + 5, b + v, p[8])
    elif key == "mess":
        for v in [-41, -56]:
            a.line(x - 26, b + v, x + 26, b + v, PC[1], 2)
            for u in range(x - 20, x + 21, 14):
                p = a.r.choice((GREEN, GLASS, GOLD, RED))
                a.d.pieslice((u - 6, b + v - 10, u + 6, b + v - 2), 0, 180, p[4])
                a.line(u - 6, b + v - 7, u + 6, b + v - 7, p[8], 2)
                a.line(u - 3, b + v - 8, u + 4, b + v - 8, GOLD[9])
    elif key.startswith("apt") or key in ("agri", "common"):
        for u in range(x - w // 2 + 12, x + w // 2 - 7, 12):
            for v in range(3):
                xx = u + a.r.randint(-5, 5)
                a.line(xx, b - 40, u + v - 2, b - a.r.randint(46, 63), GREEN[4], 2)
                a.d.ellipse(
                    (xx - 3, b - 54, xx + 4, b - 47),
                    fill=GREEN[a.r.randint(5, 8)],
                    outline=GREEN[2],
                )
            a.box(u - 4, b - 44, u + 4, b - 39, RED[4], RED[1])
            a.line(u - 5, b - 44, u + 5, b - 44, GOLD[8], 2)
    strip(a, x - w // 3, b - 22, x + w // 3, b - 18, ICE)
    slit(a, x - w // 2 + 3, b - 15, x + w // 2 - 3, b - 3)


def terrace(a, key, caption, trim, light):
    # A three-tile central passage separates the two Agri apartments.
    # Each half has a single window and a return on the OUTSIDE only.
    s = 1 if key == "aptPlayer" else -1
    x = C
    b = 180
    l, r = sorted((x - 58 * s, x + 143 * s))
    panels(a, l + 6, b - 94, r - 6, b - 3, PC, 36, 30)
    bev(a, l, b - 16, r, b, trim, 4, 3)
    canopy(a, l + 2, b - 144, r - 2, b - 95, trim, PC)
    u = x + s * 87
    case(a, u, b, key, 59, trim, s)
    slit(a, u - 22, b - 134, u + 22, b - 106)
    for xx in [x - s * 44, x + s * 43, x + s * 130]:
        pier(a, xx, b - 111, b, PC, trim)
    bev(a, x - 22, b - 137, x + 22, b - 87, trim, 3, 4)
    logo(a, x, b - 114, key, light)
    port(a, x, b, PC, trim, light)
    lettering(a, x, b - 81, caption, trim, light)
    leaves(a)


def gatehouse(a, caption, trim, light):
    # The Agri connector has just three wall courses above the threshold.
    # Its right and left return are recessed into the pressure bulkhead.
    x = C
    b = 180
    bev(a, x - 130, b - 91, x + 130, b, PC, 6, 5)
    for side in [-1, 1]:
        u = x + side * 82
        bev(a, u - 33, b - 86, u + 33, b - 5, trim, 6, 5)
        slit(a, u - 26, b - 40, u + 26, b - 11)
        for j in (-16, 0, 16):
            bev(a, u + j - 6, b - 79, u + j + 6, b - 45, GLASS, 4, 3)
            a.line(u + j - 3, b - 65, u + j + 3, b - 71, ICE[7])
        strip(a, u - 21, b - 43, u + 21, b - 39, light)
    port(a, x, b, PC, trim, light)
    lettering(a, x, b - 80, caption, trim, light)
    leaves(a)


def leaves(a):
    a.im.paste(a.im.crop((C - 18, 130, C + 18, 180)), (LEAF, 0))
    a.box(C - 18, 130, C + 17, 179, NAVY[0])


def balcony(a, x, t, w, p, light, living=False):
    # Projecting insulated windows with receding glass hoods.
    l = x - w // 2
    r = x + w // 2
    b = t + 32
    a.poly([(l, t + 8), (l + 6, t), (r - 6, t), (r, t + 8), (r, b), (l, b)], p[3], p[1])
    bev(a, l + 2, t + 2, r - 2, b - 3, p, 6, 4)
    for side in range(3):
        u = l + 6 + side * ((w - 10) // 3)
        q = u + (w - 13) // 3 - 1
        bev(a, u, t + 5, q, b - 7, GLASS, 3, 3, 0)
        a.line(u + 2, t + 7, q - 3, t + 7, light[6])
        for k in (0, 4):
            a.line(u + 4, t + 18 + k, u + 11, t + 11 + k, GLASS[6 if not k else 5], 2)
    bev(a, l - 3, b - 6, r + 3, b + 2, PC, 6, 2)
    strip(a, l + 11, b - 3, r - 10, b + 1, light)
    if living:
        for u in (l + 1, r - 1):
            bev(a, u - 3, t + 9, u + 3, b + 5, p, 4, 2)
            strip(a, u - 2, b - 3, u + 2, b + 1, light)


def valance(a, x, t, w, trim, key):
    # Narrow, stitched roll-out shades under the pressure seal.
    l = x - w // 2
    r = x + w // 2
    for i, u in enumerate(range(l, r, 8)):
        p = (
            trim
            if i % 2 == 0
            else PC
            if key == "mess"
            else GOLD
            if key == "weaver"
            else SAGE
        )
        k = min(8, r - u)
        a.box(u, t, u + k, t + 9, p[6], p[2])
        a.box(u + 1, t + 3, u + k - 1, t + 8, p[7])
        a.line(u + 1, t + 1, u + k - 1, t + 1, p[9])
        a.box(u + 1, t + 10, u + k - 1, t + 11, p[4])
        a.line(u + 2, t + 10, u + k - 2, t + 10, p[7])
    conduit(a, l - 3, r + 3, t - 4, NAVY, 22)


def lightbox(a, x, t, p, light):
    bev(a, x - 12, t + 3, x + 12, t + 45, NAVY, 4, 5)
    bev(a, x - 9, t + 5, x + 9, t + 43, p, 6, 4)
    bev(a, x - 7, t + 10, x + 7, t + 32, light, 8, 2, 0)
    a.box(x - 3, t + 13, x + 2, t + 28, light[10])
    a.line(x - 7, t + 24, x + 7, t + 24, NAVY[4])
    a.line(x - 4, t + 38, x + 4, t + 38, p[3])


def hood(a, x, b, s, key, trim, light):
    u = x + s * 111
    v = x + s * 51
    if key in ("mess", "common", "weaver"):
        # The kitchen has exhaust fans. A glass run feeds the weaving hall.
        if key == "mess":
            air_unit(a, u - 41, b - 168, 82, RED, 2)
        else:
            balcony(a, u, b - 151, 70, trim, light)
        lightbox(a, v, b - 158, trim, light)
    elif key in ("fab", "armoury", "aptSec"):
        # Heavy units sit lower in reinforced cradles.
        for i in range(3):
            bev(a, u - 39 + i * 28, b - 163, u - 16 + i * 28, b - 118, NAVY, 4, 5)
            slit(a, u - 36 + i * 28, b - 157, u - 20 + i * 28, b - 130)
            strip(a, u - 34 + i * 28, b - 127, u - 22 + i * 28, b - 123, light)
        for y in [b - 159, b - 145, b - 131]:
            bev(a, v - 13, y, v + 14, y + 11, trim, 6, 2)
            a.line(v - 8, y + 5, v + 9, y + 5, PC[8], 2)
    elif key.startswith("apt"):
        balcony(a, u, b - 154, 68, trim, light, True)
        # Glazed upper landing, with a light shining down from the hood.
        bev(a, v - 14, b - 159, v + 13, b - 105, trim, 4, 5)
        slit(a, v - 10, b - 152, v + 9, b - 130)
        strip(a, v - 7, b - 121, v + 6, b - 114, light)
    elif key in ("library", "medbay"):
        balcony(a, u, b - 164, 70, trim, light)
        conduit(a, u - 34, u + 34, b - 121, NAVY)
        lightbox(a, v, b - 165, trim, GOLD if key == "library" else ICE)
    else:
        slit(a, u - 36, b - 155, u + 36, b - 135)
        conduit(a, u - 39, u + 39, b - 124, GOLD)
        bev(a, v - 16, b - 163, v + 16, b - 111, NAVY, 4, 3)
        for i in range(3):
            strip(a, v - 8, b - 154 + i * 13, v + 8, b - 149 + i * 13, light)


def fins(a, x, t, trim, light, key):
    # Upper hoops on the stacks and infirmary. The sign remains flush.
    if key in ("library", "common", "medbay", "aptDoc"):
        for y, w in [(0, 26), (5, 37), (14, 43)]:
            bev(a, x - w, t + y, x + w, t + y + 10, trim, 5, 4)
            a.line(x - w + 6, t + y + 2, x + w - 6, t + y + 2, trim[7])
        strip(a, x - 10, t + 8, x + 10, t + 12, light)
    elif key in ("fab", "furn", "aptSec"):
        for s in [-1, 1]:
            u = x + s * 132
            bev(a, u - 17, t, u + 17, t + 25, NAVY, 4, 4)
            slit(a, u - 14, t + 4, u + 13, t + 20)
            strip(a, u - 10, t + 1, u + 9, t + 5, light)


def south(a, key, caption, trim, light):
    if key.startswith("home"):
        key = "apt" + key[4:]
    if key in ("aptCoop", "aptPlayer"):
        return terrace(a, key, caption, trim, light)
    if key == "agri":
        return gatehouse(a, caption, trim, light)
    x = C
    b = 180
    full = "main_" + key in SOUTH and key != "top"
    cabin = key in ("top", "main")
    h = 168 if full else 78 if cabin else 119
    # Each block has a visible, receding top and a pair of returns. The
    # outside ribs land on the raised plinth, just behind the door plane.
    panels(a, x - h + 8, b - 96, x + h - 8, b - 8, PC, 36, 34)
    bev(a, x - h + 1, b - 18, x + h - 1, b, trim, 4, 6)
    canopy(a, x - h, b - (171 if full else 140), x + h, b - 100, trim, PC)
    for side in [-1, 1]:
        v = x + side * (h - 17)
        pier(a, v, b - 110, b, PC, trim)
        if full:
            hood(a, x, b, side, key, trim, light)
            case(a, x + side * 91, b, key, 70, trim, side)
            if key in ("weaver", "common", "mess"):
                valance(a, x + side * 94, b - 85, 78, trim, key)
        elif h >= 90:
            u = x + side * (h // 2 + 9)
            case(a, u, b, key, 48, trim, side)
            slit(a, u - 19, b - 132, u + 19, b - 111)
        else:
            slit(a, x + side * 48 - 11, b - 85, x + side * 48 + 11, b - 46)
            bev(a, x + side * 46 - 11, b - 44, x + side * 46 + 11, b - 10, trim, 5, 2)
        if full:
            pier(a, x + side * 43, b - 93, b, PC, trim)
    if full:
        fins(a, x, b - 178, trim, light, key)
    ly = b - (127 if full else 112)
    bev(a, x - 31, ly - 29, x + 31, b - 76, trim, 3, 7)
    logo(a, x, ly, key, light)
    port(a, x, b, PC, trim, light)
    lettering(a, x, b - 83, caption, trim, light)
    leaves(a)


def north(a, key, caption, trim, light):
    # Viewed from the public side of a north-facing pressure hatch.
    # The jambs stand either side of a clear throat. No shop window faces
    # away from a visitor. The floor inlay carries the destination.
    x = C
    b = 48
    h = 105 if key == "hotel" else 77
    d = 96
    l = x - h
    r = x + h
    bev(a, l, b, r, d, trim, 4, 12)
    panels(a, l + 10, b + 5, r - 10, d - 10, NAVY, 36, 28)
    for side in [-1, 1]:
        u = x + side * (h - 10)
        bev(a, u - 8, b - 2, u + 8, d - 4, PC, 7, 6)
        slit(a, u - 6, b + 14, u + 6, b + 49)
        strip(a, u - 4, d - 33, u + 4, d - 13, light)
        u = x + side * 41
        bev(a, u - 13, b - 23, u + 13, b + 48, trim, 6, 5)
        bev(a, u - 10, b - 17, u + 10, b + 24, PC, 6, 4)
        strip(a, u - 6, b - 13, u + 6, b - 5, light)
        slit(a, u - 8, b + 4, u + 8, b + 21)
    bev(a, x - 30, b - 20, x + 30, b + 48, NAVY, 3, 6)
    for j in [-16, -10, -4, 17, 23]:
        bev(a, x - 22, b + j, x + 22, b + j + 5, PC, 7, 1, 0)
    for u in [x - 26, x + 25]:
        strip(a, u - 2, b - 11, u + 2, b + 25, light)
    a.box(x - 19, b, x + 18, b + 11, NAVY[0])
    a.box(LEAF, 0, LEAF + 37, 11, NAVY[1])
    for j in [0, 19]:
        bev(a, LEAF + j, 0, LEAF + j + 18, 11, trim, 6, 1, 0)
        a.line(LEAF + j + 3, 4, LEAF + j + 15, 4, light[8])
        a.line(LEAF + j + 4, 7, LEAF + j + 14, 7, NAVY[3])
    # Folded metal sill on the far side. The hatch has no front elevation.
    bev(a, x - 24, b + 34, x + 24, b + 47, trim, 4, 3, 0)
    for u in range(x - 18, x + 20, 6):
        a.line(u - 2, b + 37, u + 1, b + 44, NAVY[1], 3)
        a.line(u, b + 37, u + 3, b + 44, trim[7])


def side(a, key, caption, trim, s):
    # The service strip lies on the solid side of the doorway. Side-by-side
    # flats share a narrow spine, so individual cassettes stay in their bay.
    x = C
    b = 120
    home = key.startswith("home")
    big = key in ("bram", "bar")
    thin = key in ("bay", "sanctum", "eng", "top") or (key == "museum" and s == 1)
    width = (
        151 if big else 82 if home else 29 if thin else 69 if key == "bathhouse" else 77
    )
    light = AMBER if trim in (BERRY, GOLD, RED) else ICE

    def span(dist, w):
        return (x + dist, x + dist + w - 1) if s > 0 else (x - dist - w + 1, x - dist)

    u = x + s * (21 if thin else width // 2 + 11)
    l, r = span(14, width - 14)
    t = b - (91 if big else 64 if not home else 60)
    bot = b + (68 if big else 36 if not home else 30)
    bev(a, l, t, r, bot, trim, 4, 9)
    panels(a, l + 4, t + 5, r - 4, bot - 5, trim if home else NAVY, 31, 26)
    if big:
        bev(a, l + 10, t + 8, r - 10, t + 51, PC, 7, 5)
        for z in [-37, 37]:
            slit(a, u + z - 12, t + 15, u + z + 12, t + 42)
        if key == "bar":
            a.d.ellipse((u - 13, t + 15, u + 12, t + 40), fill=PLUM[5], outline=NAVY[0])
            a.d.ellipse((u - 7, t + 13, u + 14, t + 34), fill=INKED[3])
            stars(a, u + 5, t + 23, 3, GOLD)
            stars(a, u - 16, t + 19, 1, PLUM)
        else:
            parcel(a, u - 12, t + 14, trim, 23, 22)
        conduit(a, l + 12, r - 12, t + 57, trim)
        for j in (-32, 0, 32):
            bev(a, u + j - 13, bot - 44, u + j + 13, bot - 9, GLASS, 4, 2)
            a.line(u + j - 10, bot - 23, u + j + 8, bot - 23, GLASS[2])
            a.line(u + j - 6, bot - 25, u + j + 1, bot - 33, GLASS[7], 2)
    elif home:
        # Two small, deep windows and a warm sill on the resident's side.
        for dx in (-13, 10):
            v = u + dx
            bev(a, v - 10, t + 7, v + 9, t + 34, PC, 6, 3)
            bev(
                a,
                v - 8,
                t + 9,
                v + 7,
                t + 31,
                AMBER if int(key[-1]) % 2 else GLASS,
                5,
                2,
            )
            a.line(v - 7, t + 20, v + 5, t + 20, NAVY[3])
            a.line(v - 4, t + 17, v + 1, t + 12, PC[9])
        strip(a, u - 15, bot - 13, u + 14, bot - 9, light)
    elif thin:
        strip(a, l + 6, t + 9, r - 6, t + 30, light)
        strip(a, l + 6, bot - 21, r - 6, bot - 8, light)
    else:
        slit(a, l + 8, t + 6, r - 8, t + 21)
        strip(a, l + 16, bot - 13, r - 16, bot - 9, light)
    if thin:
        slit(a, u - 6, b - 26, u + 6, b + 8)
    elif big:
        # A service conduit in the shop's colour ties the hatch to its roof.
        for j in range(2):
            conduit(a, l + 8, r - 8, b - 24 + j * 11, trim, 20)
        for v in [-20, 20]:
            bev(a, u + v - 4, b - 26, u + v + 4, b - 4, trim, 6, 2)
    else:
        bev(a, l + 5, t + 28, r - 5, bot - 21, trim, 4, 2)
        for j in range(3):
            slit(a, l + 9, t + 32 + j * 12, r - 9, t + 39 + j * 12)
    # Landing and recessed vertical pocket.
    l, r = span(-16, 35)
    bev(a, l, b - 40, r, b + 22, NAVY, 3, 5)
    for j in [-1, 1]:
        v = b - 12 + j * 30
        bev(a, x - 17, v - 9, x + 18, v + 9, trim, 6, 4)
        bev(a, x - 15, v - 7, x + 10, v + 6, PC, 6, 2)
        strip(a, x - 12, v - 4, x - 6, v + 2, light)
    a.box(x - 10, b - 33, x + 9, b + 8, NAVY[0])
    for z in [-13, 12]:
        strip(a, x + z - 1, b - 32, x + z + 1, b + 8, light)
    a.box(LEAF, 0, LEAF + 17, 39, NAVY[1])
    bev(a, LEAF, 0, LEAF + 17, 39, NAVY, 5, 2)
    bev(a, LEAF + 2, 2, LEAF + 15, 18, GLASS, 4, 1, 0)
    a.line(LEAF + 4, 14, LEAF + 11, 7, GLASS[6], 2)
    slit(a, LEAF + 3, 23, LEAF + 14, 35)
    strip(a, LEAF + 2, 18, LEAF + 15, 22, light)


# The public corridors inherit the colour and emblem of their destination.
# These are flush inlays seen from above. Only front elevations carry text.
MARKS = (
    ("main", GREEN, ICE),
    ("bram", COPPER, GOLD),
    ("bar", BERRY, AMBER),
    ("museum", GREEN, GOLD),
    ("bathhouse", GREEN, ICE),
    ("bay", COPPER, GOLD),
    ("sanctum", PLUM, ICE),
    ("eng", RED, AMBER),
    ("hotel", BERRY, GOLD),
    ("top", INKED, ICE),
    ("east", GREEN, ICE),
    ("west", TILE, GOLD),
)


def inlay(a, x, y, key, trim, light):
    # Individual ceramic pieces and a shadow on the lower bevel. A slim
    # rim and the same footprint let the eye recognise them down a hall.
    for width, depth, corner, colour in [
        (19, 15, 5, NAVY[1]),
        (18, 14, 5, trim[8]),
        (17, 13, 5, trim[3]),
        (15, 12, 4, trim[6]),
        (14, 11, 4, INKED[1]),
        (13, 10, 4, NAVY[2]),
    ]:
        for j in range(-depth, depth + 1):
            half = width - max(0, abs(j) + corner - depth)
            a.line(x - half, y + j, x + half, y + j, colour)
    for side in (-1, 1):
        a.line(x + side * 16, y - 3, x + side * 16, y + 3, light[8])
        a.line(x + side * 16, y - 1, x + side * 16, y + 1, light[10])
    lit, mid, lo = light[10], light[8], light[5]
    if key == "main":
        for dx, dy in ((0, -8), (-8, 0), (0, 8), (8, 0)):
            a.poly(
                [(x, y), (x + dx, y + dy), (x + (dx - dy) // 3, y + (dy + dx) // 3)],
                lit,
            )
            a.poly(
                [(x, y), (x + dx, y + dy), (x + (dx + dy) // 3, y + (dy - dx) // 3)], lo
            )
        a.box(x - 1, y - 1, x + 1, y + 1, GOLD[8])
    elif key == "bram":
        a.box(x - 9, y, x + 9, y + 6, COPPER[6], mid)
        for i in (-6, -3, 3, 6):
            a.line(x + i, y + 1, x + i, y + 5, COPPER[3])
        a.line(x, y - 1, x, y + 5, lit)
        for s in [-1, 1]:
            a.poly(
                [
                    (x, y - 1),
                    (x + 2 * s, y - 5),
                    (x + 7 * s, y - 6),
                    (x + 5 * s, y - 2),
                ],
                GREEN[7],
            )
            a.line(x + 2 * s, y - 3, x + 6 * s, y - 5, GREEN[9])
    elif key == "bar":
        a.d.ellipse((x - 9, y - 7, x + 4, y + 6), fill=mid)
        a.d.ellipse((x - 4, y - 8, x + 7, y + 3), fill=NAVY[2])
        a.line(x - 7, y + 3, x - 4, y + 5, lit)
        stars(a, x + 6, y - 2, 3, ICE)
    elif key == "museum":
        a.poly([(x - 10, y - 3), (x, y - 8), (x + 10, y - 3)], mid)
        a.line(x - 8, y - 2, x + 8, y - 2, lit)
        for dx in (-6, 0, 6):
            a.box(x + dx - 1, y, x + dx + 1, y + 4, mid)
            a.line(x + dx - 1, y, x + dx - 1, y + 4, lit)
        a.box(x - 9, y + 6, x + 9, y + 7, mid)
        a.dot(x, y - 5, COPPER[2])
    elif key == "bathhouse":
        for s in (-1, 1):
            for j in range(5):
                a.line(
                    x - 8 + 4 * j,
                    y + 4 + s * 2,
                    x - 5 + 4 * j,
                    y + 4 + s * 2 - j % 2,
                    mid,
                    2,
                )
        for dx in (-6, 0, 6):
            u = x + dx
            a.line(u, y, u + 2, y - 2, mid, 2)
            a.line(u + 2, y - 2, u, y - 5, lit, 2)
            a.dot(u + 1, y - 6, lo)
    elif key in ("bay", "west"):
        a.poly(
            [
                (x, y - 8),
                (x + 3, y - 3),
                (x + 10, y + 4),
                (x + 3, y + 3),
                (x + 2, y + 6),
                (x - 2, y + 6),
                (x - 3, y + 3),
                (x - 10, y + 4),
                (x - 3, y - 3),
            ],
            mid,
        )
        a.line(x, y - 6, x, y + 3, lit, 2)
        a.box(x - 2, y - 1, x + 2, y + 1, INKED[5])
        a.line(x - 2, y + 7, x + 2, y + 7, ICE[7])
    elif key == "sanctum":
        for pts, colour in [
            ([(0, -9), (6, -2), (0, 9)], mid),
            ([(0, -9), (-6, -2), (0, 9)], PLUM[7]),
            ([(0, -9), (3, -2), (-3, -2)], lit),
        ]:
            a.poly([(x + u, y + v) for u, v in pts], colour)
        for side in (-1, 1):
            stars(a, x + side * 9, y, 1, GOLD)
    elif key == "eng":
        a.d.ellipse((x - 6, y - 6, x + 6, y + 6), fill=mid)
        for u, v in (
            (0, 7),
            (0, -7),
            (7, 0),
            (-7, 0),
            (5, 5),
            (5, -5),
            (-5, 5),
            (-5, -5),
        ):
            a.box(x + u - 1, y + v - 1, x + u + 1, y + v + 1, mid)
        a.d.ellipse((x - 3, y - 3, x + 3, y + 3), fill=INKED[1], outline=lit)
    elif key == "hotel":
        a.d.ellipse((x - 10, y - 5, x, y + 5), outline=mid, width=3)
        a.box(x - 2, y - 1, x + 9, y + 1, lit)
        a.box(x + 7, y + 1, x + 9, y + 5, mid)
        a.box(x + 3, y + 1, x + 4, y + 3, mid)
    elif key == "top":
        a.d.ellipse((x - 6, y - 6, x + 6, y + 6), fill=ICE[5], outline=mid)
        a.line(x - 10, y + 4, x + 10, y - 4, GOLD[6], 2)
        a.line(x - 6, y + 2, x + 3, y - 2, GOLD[10])
        stars(a, x + 8, y + 4, 1, ICE)
    elif key == "east":
        for s in [-1, 1]:
            a.poly(
                [
                    (x, y + 5),
                    (x + s * 7, y + 2),
                    (x + s * 9, y - 5),
                    (x + s * 2, y - 3),
                ],
                GREEN[7],
            )
            a.line(x, y + 5, x + s * 6, y - 2, lit)
        a.line(x, y + 2, x, y + 7, mid)
        stars(a, x, y - 6, 1, GOLD)


def build_inlays():
    a = Joiner(48 * len(MARKS), 36, 305)
    for i, (name, pigment, glow) in enumerate(MARKS):
        inlay(a, 24 + 48 * i, 18, name, pigment, glow)
    a.im.save(LUNAR / "course_inlays.png")


def build():
    OUT.mkdir(exist_ok=True, parents=True)
    build_inlays()
    for faces, fn in [(SOUTH, south), (SIDE, side), (NORTH, north)]:
        for name, spec in faces.items():
            a = Joiner(480, H, sum((i + 1) * ord(c) for i, c in enumerate(name)))
            fn(a, name.split("_")[1], *spec)
            assert not a.im.crop((W, 0, LEAF, H)).getbbox()
            assert not a.im.crop((0, 0, W, 1)).getbbox()
            a.im.save(OUT / (name + ".png"))


if __name__ == "__main__":
    build()
