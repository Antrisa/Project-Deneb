"""Paint a single low woodland canopy behind the playable meadow.

The dark interiors have a few small sprays where light gets through. On the
outside only, paint leaf by leaf, in little fans facing into the clearing.
"""

import numpy as np
from scipy import ndimage as nd

from meadow import ramp, wash

LEAVES = ramp('0e3328 10372a 133b2b 154330 1c5435 21673d 298045 3d954b 5dad51 83bf5a aad664 d3eb90')
# One leaf. Its tip points left, with a two-pixel flash on the midrib.
LEAF = ('..21...', '.5421..', '.45321.', '..34221', '...122.')


def border(img, cls, seed):
    wood = cls == 0
    if not wood.any():
        return
    h, w = cls.shape
    rng = np.random.default_rng(seed + 710)
    inside = nd.distance_transform_cdt(wood, 'chessboard')
    outside = nd.distance_transform_cdt(~wood, 'chessboard')
    d = (inside - outside).astype(np.float32)
    grass = np.isin(cls, (1, 2, 3, 4, 5))
    big = wash(cls.shape, 63, seed + 711)
    clump = wash(cls.shape, 16, seed + 712)
    grain = wash(cls.shape, 5, seed + 713)
    # Small notches and points, all confined to the outside of a border
    # tile. Paths, cliff faces, the water and the deck stay clear.
    dist = d + 2 + clump * 10 + grain * 6
    shade = grass & (dist >= -17) & (dist < 0)
    level = np.clip((dist[shade] + 17) / 17, 0, 1)[:, None]
    img[shade] = np.clip(img[shade] * (1 - level * [0.6, 0.47, 0.25]) + level * [0, 5, 8], 0, 255)
    covered = wood | (grass & (dist >= 0))
    rim = 10 + 10 * clump + 5 * grain
    band = np.clip(1 - np.abs(dist - rim) / (19 + big * 10), 0, 1)
    tone = 1.5 + big * 1.65 + clump * 0.28
    tone += band * 2.5
    tone[dist < 0] = 0
    levels = np.clip(tone, 0, 4).astype(np.int8)
    # Offset every other row. Cover the base in dark leaf pairs, then
    # pick out the sprays nearest the edge and a few in the interior.
    ys, xs = np.mgrid[4 : h - 4 : 4, 4 : w - 4 : 5]
    ys, xs = ys.ravel(), xs.ravel()
    xs += (ys // 4 % 2) * 3 + rng.integers(-1, 2, len(xs))
    ys += rng.integers(-1, 2, len(ys))
    xs = xs.clip(3, w - 4)
    ys = ys.clip(3, h - 4)
    v = band[ys, xs]
    sun = np.clip(1.0 - (dist[ys, xs] - rim[ys, xs]) * 0.025, 0.0, 1.0)
    keep = (dist[ys, xs] >= 0) & (rng.random(len(xs)) < np.maximum(0.007, v + sun * 0.50))
    x, y = xs[keep], ys[keep]
    k = band[y, x]
    # A small cluster, then a darker space between clusters.
    lift = np.floor((2.0 + 5.7 * k + clump[y, x] * 3.6 + rng.uniform(-1.7, 1.7, len(x)))).astype(np.int8)
    lift = np.clip(lift, 1, 9)
    direction = np.where((x // 5 + y // 8) % 2, 1, -1)
    lean = np.where(d[(y + 3).clip(0, h - 1), x] > d[y - 3, x], 1, -1)
    paint = wood | grass
    for row, pattern in enumerate(LEAF):
        for col, token in enumerate(pattern):
            if token == '.':
                continue
            yy = y + (row - 2) * lean
            xx = x + (col - 3) * direction
            ok = paint[yy, xx]
            light = int(token) - 3
            if light < 0:
                light *= 2
            levels[yy[ok], xx[ok]] = np.clip(lift[ok] + light, 0, 11)
            covered[yy[ok], xx[ok]] = True
    # The rim falls away in pockets of shade. Small sprays of lit
    # leaves here and there suggest boughs under that one canopy.
    from random import Random

    r = Random(seed + 1951)
    for yy in range(13, h - 13, 17):
        for xx in range(14, w - 14, 19):
            bx, by = xx + r.randint(-6, 6), yy + r.randint(-5, 5)
            depth = dist[by, bx] - rim[by, bx]
            if depth < 5 or r.random() > 0.034 + 0.55 * max(0, 1 - depth / 39):
                continue
            value = r.choice((3, 4, 4, 5)) if depth > 25 else r.choice((5, 6, 7))
            for side, up in ((-1, 1), (1, 1), (-1, -1), (1, -1)):
                if r.random() < 0.24:
                    continue
                ax, ay = r.randint(5, 7), r.randint(3, 6)
                for i, row in enumerate(LEAF):
                    for j, c in enumerate(row):
                        if c == '.':
                            continue
                        u, v = bx + (ax - j) * side, by + (ay - i) * up
                        if covered[v, u]:
                            levels[v, u] = max(0, min(11, value + int(c) - 3))
    img[covered] = LEAVES[levels[covered]]


def bushes(layer, cls, seed):
    """Small clumps tucked under the leaves, rooted on the forest side."""
    from random import Random

    from fieldcraft import NEEDLE, SAGE, Joiner, tuft

    r = Random(seed + 132)
    wood = cls == 0
    meadow = np.isin(cls, (1, 2, 3, 4, 5))
    safe = ~nd.maximum_filter(np.isin(cls, (6, 7, 14, 15, 16)), size=34)
    edge = wood & nd.maximum_filter(meadow, size=12) & safe
    h, w = cls.shape
    sy, sx = np.nonzero(edge)
    if not len(sy):
        return
    done = set()
    for i in r.sample(range(len(sy)), len(sy) // 340):
        x, y = int(sx[i]), int(sy[i])
        bucket = (x // 38, y // 38)
        if bucket in done or x < 12 or y < 20 or x >= w - 12 or y >= h - 4:
            continue
        done.add(bucket)
        for offset in r.choice([(0,), (0,), (-11, 6), (-17, 0, 14)]):
            xx = x + offset
            if xx < 0 or xx >= w or not edge[y, xx]:
                continue
            pal = r.choice((SAGE, NEEDLE, NEEDLE))
            art = Joiner(34, 26, r.randrange(9999))
            for a, b in [(-6, 14), (5, 13), (0, 11)]:
                tuft(art, 16 + a, b + r.randint(-2, 2), r.randint(6, 9), r.randint(5, 8), pal)
            layer.add(art.im, xx, y + 3, shadow=False)


def hazel(width, height, seed, flowers):
    from fieldcraft import BLOOM, NEEDLE, SAGE, Joiner, tuft

    a = Joiner(width, height, seed)
    x, y = width // 2, height - 5
    pal = a.r.choice((SAGE, NEEDLE))
    for i in (-1, 1, 0):
        u = x + i * (width // 4)
        v = y - (6 if i else 10) + a.r.randint(-1, 1)
        tuft(a, u, v, 7 if i else 9, 7 if i else 8, pal)
    for i in range(3):
        tuft(a, x + i * 6 - 7, y - a.r.randint(2, 4), 5, 5, pal)
    if flowers:
        for i in range(4):
            u = a.r.randint(6, width - 6)
            v = a.r.randint(6, height - 9)
            a.line(u - 1, v, u + 1, v, BLOOM[4])
            a.dot(u, v - 1, BLOOM[7])
            a.dot(u + 1, v + 1, BLOOM[2])
    return a.im
