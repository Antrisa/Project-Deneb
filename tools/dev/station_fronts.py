"""Architectural bays and shared pressure walls, 24 painted pixels to a tile.

Run python tools/dev/station_fronts.py from the project root for the
routing medallions. The buildings and shutters are exported from
artwork/station with Aseprite. tools/bake_floor.py calls pressure_walls()
to fit those blocks to the concourse. All measurements are native pixels.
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


def fit_blocks(surface, zones, solid):
    """Register each drawing to the walk grid, including the overhanging back lip."""
    from PIL import ImageDraw
    from station_layout import BAYS

    for key, (x, y, _) in BAYS.items():
        origin = (24 * x + 12 - 384, 24 * y - 432)
        path = ROOT / "artwork" / "station" / "decks" / (key + ".png")
        with Image.open(path) as picture:
            block = picture.convert("RGBA")
        if block.size != (768, 648):
            raise ValueError(f"Unexpected size for {key} pressure block")
        # A rear cap may occupy the row above a block, just like the hull
        # wall. No other pixel can extend onto the walk or into another bay.
        mask = Image.new("L", block.size)
        pen = ImageDraw.Draw(mask)
        for (i, j), owner in zones.items():
            if owner != key:
                continue
            if not solid(i, j):
                raise ValueError(f"{key} occupies a path at {i},{j}")
            left, top = 24 * i - origin[0], 24 * j - origin[1]
            cap = top if solid(i, j - 1) else top - 24
            if left < 0 or cap < 0 or left + 24 > block.width or top + 24 > block.height:
                raise ValueError(f"{key} no longer fits the drawing")
            pen.rectangle((left, cap, left + 23, top + 23), fill=255)
        if block.getchannel("A").tobytes() != mask.tobytes():
            raise ValueError(f"Update the {key} deck outline to match station_layout.py")
        surface.paste(block, origin, mask)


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
    rim(a)
    pressure_glass(a)
    # The Aseprite decks and moving entrances use the same final palette.
    # Grade the underlying pressure shell once, before laying the decks.
    import warm_shift

    surface = warm_shift.warm(a.im)
    fit_blocks(surface, zones, solid)
    for l, t, r, b in cuts:
        top.rectangle((int(l * 24), int(t * 24), int(r * 24) - 1, int(b * 24) - 1), 0)
    upper = Image.new("RGBA", a.im.size)
    upper.paste(surface, mask=caps)
    return surface, upper


def stars(a, x, y, r, p):
    a.line(x - r, y, x + r, y, p[7])
    a.line(x, y - r - 1, x, y + r + 1, p[7])
    if r >= 3:
        a.box(x - 1, y - 1, x + 1, y + 1, p[9])
    a.dot(x, y, p[10])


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


# Only front elevations carry text. These symbols lie flat on the deck.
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


if __name__ == "__main__":
    build_inlays()
