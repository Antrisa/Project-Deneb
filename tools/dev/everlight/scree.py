"""The warm side of Everlight. Broken banks of ochre earth and stone.

Draw only inside the existing tile masks. The relief comes from overlapping
stone ledges of different sizes emerging from soil, lit along their west
shoulder. Only the top and foot carry a fringe past the collision seam.
"""

from functools import lru_cache
from random import Random

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

from meadow import GRASS, ramp, wash
from render import shift

EARTH = ramp('372430 452b2a 583528 693f28 80502d 925f30 a77436 bb8840 d69f4c ebb761')
IVY = ramp('293831 344126 425822 526d29 63802f 779434 93b13d aec54b c0d259 dce576')


@lru_cache(maxsize=192)
def stone(n):
    """Small relief in indexed colour. Never draw an outline around a stone."""
    r = Random(31259 + n)
    w = r.choice([8, 10, 11, 12, 13, 14, 15, 16, 18, 20, 22, 24, 28])
    h = int(w * r.uniform(0.57, 0.97))
    if n % 5 == 0:
        h += 4
    # A low, crooked cap, a sunlit shoulder and two or three lower steps.
    a = Image.new('L', (w, h))
    d = ImageDraw.Draw(a)
    c = w // 2 + r.randrange(-w // 5, w // 6 + 1)
    t = r.randrange(1, max(2, w // 5))
    slope = r.randrange(-1, 2)
    for x in range(w):
        z = max(0, abs(x - c) - t)
        edge = min(x, w - 1 - x)
        y0 = min(h // 2, int(0.74 * z) + int(x * slope / w + 0.5) + (1 if edge == 0 else 0))
        low = h - 1 - int(max(0, abs(x - w // 2) - w * 0.25) * 0.72)
        steps = max(1, low - y0)
        if y0 > low:
            continue
        light = max(-2, 1 - 3 * x // w)
        d.line((x, y0, x, low), fill=2)
        if edge == 0:
            continue
        cap = min(low, y0 + max(1, min(h // 4, 2 + edge // 3)))
        lip = max(cap, min(low - 1, y0 + steps * 2 // 3 + (c - x) // 4))
        d.line((x, y0, x, low - 1), fill=3)
        if y0 < lip:
            d.line((x, y0, x, lip), fill=max(3, 5 + light))
        if edge > 1:
            d.line((x, y0, x, cap), fill=7 + light)
        if x > c and x > w * 2 // 3 and edge > 1:
            d.line((x, cap + 1, x, low - 1), fill=4)
    mat = np.array(a).astype(np.int8)
    # A chipped edge does not catch the same light as a rounded ridge.
    if w > 15:
        tip = r.randrange(w // 4, w * 3 // 4)
        for v in range(r.randrange(2, h // 2 + 2)):
            u = tip + v // 2
            if u >= w - 1:
                break
            mat[v, u] -= 2
            mat[v, u + 1] += 1
    noise = np.random.default_rng(519 + n).random((h, w))
    face = mat > 0
    mat[face & (noise > 0.89)] += 1
    mat[face & (noise < 0.14)] -= 1
    return np.where(face, np.maximum(1, mat), 0).astype(np.int8)


def face(rock, seed):
    h, w = rock.shape
    rng = Random(seed + 777)
    broad = wash((h, w), 39, seed + 913)
    tone = np.floor(3.4 + 3 * broad + 3 * wash((h, w), 6, seed + 124)).astype(np.int16)
    # Leave connected seams of earth. Scatter little chips into the gaps
    # between larger shoulders. Lower stones cover the shadows above.
    surface = np.zeros((h, w), np.int16)
    moss = np.zeros((h, w), bool)
    covered = nd.maximum_filter(rock, size=26)
    for y in range(-22, h, 4):
        x = rng.randrange(-24, 0)
        while x < w:
            m = stone(rng.randrange(192))
            yy = y + rng.randrange(5)
            mh, mw = m.shape
            if (
                covered[min(h - 1, max(0, yy + mh // 2)), min(w - 1, max(0, x + mw // 2))]
                and rng.random() < 0.69
            ):
                top, bottom = max(0, yy), min(h, yy + mh)
                left, right = max(0, x), min(w, x + mw)
                if right > left and bottom > top:
                    v = m[top - yy : bottom - yy, left - x : right - x]
                    sub = surface[top:bottom, left:right]
                    hit = v > 0
                    sub[hit] = v[hit] + rng.choice([-1, 0, 0, 0, 1])
                    moss_sub = moss[top:bottom, left:right]
                    moss_sub[hit] = (v[hit] >= rng.choice([6, 7, 8])) & (rng.random() < 0.22)
            x += rng.randrange(10, 23)
    grit = wash((h, w), 3, seed + 916)
    gravel = np.where(surface > 0, surface, tone)
    light = gravel * 0.78 + 0.22 * tone + 1.7 * broad + grit * 0.99
    # The ledge shelters the upper face, dampness darkens the foot.
    above = np.zeros_like(rock)
    below = np.zeros_like(rock)
    for d in range(1, 15):
        if d < 10:
            above |= shift(~rock, d, 0)
        below |= shift(~rock, -d, 0)
    light -= below * 1.15 + above * 0.8
    light -= (nd.distance_transform_cdt(rock) < 3) * 0.55
    index = np.clip(np.floor(light), 0, 9).astype(np.int8)
    return np.where(moss[..., None], IVY[np.maximum(2, index - 1)], EARTH[index])


def fringe(pic, cls, rock, seed):
    h, w = rock.shape
    r = Random(seed + 9150)
    img = Image.fromarray(pic)
    d = ImageDraw.Draw(img)
    grass = np.isin(cls, (0, 1, 2, 3, 4, 5))
    ground = grass | (cls == 6)
    lip = rock & shift((ground | (cls == 9)), 1, 0)
    foot = rock & shift(ground, -1, 0)
    # The lower meadow grows close round the rock. Draw an earthy shelf
    # behind it, then overlapping clumps with a few sticks of grass.
    tones = [tuple(row) for row in EARTH.tolist()]
    greens = [tuple(row) for row in GRASS.tolist()]
    fern = [tuple(row) for row in IVY.tolist()]
    loose = []
    for y, x in zip(*np.nonzero(foot)):
        x, y = int(x), int(y)
        n = 4 + int(6 * wash1(seed, x, 7)) + r.randrange(-1, 3)
        if cls[y + 1, x] == 6:
            n = 1
        for v in range(-2, n + 4):
            z = y + v
            if z < 0 or z >= h or (v <= 0 and not rock[z, x]) or (v > 0 and not ground[z, x]):
                break
            if v <= 0:
                col = tones[r.choice([1, 1, 2, 2, 3])]
            elif v < 3:
                col = tones[r.choice([2, 2, 3])]
            elif v < n:
                col = tones[r.choice([3, 4, 4, 5, 6])]
            else:
                k = 0.46 + 0.12 * (v - n)
                col = tuple(int(a * k + b * (1 - k)) for a, b in zip(pic[z, x], greens[0]))
            d.point((x, z), col)
        if n > 1:
            loose.append((x, y, n))
    for x, y, n in loose:
        if r.random() < 0.23:
            v = r.randrange(1, max(2, n // 2 + 1))
            b = min(w - x, r.randrange(3, 10))
            d.line((x, y + v + 1, x + b, y + v + 1), tones[1])
            d.line((x, y + v, x + b - 1, y + v), tones[3])
            d.line((x + 1, y + v - 1, x + max(1, b - 3), y + v - 1), tones[6])
        if r.random() < 0.24:
            blades(d, x, y + n, r, greens)
    # The mossy top follows the plateau. Exposed soil and fine roots
    # show through the lip at different heights, down over the bank.
    vines = []
    for y, x in zip(*np.nonzero(lip)):
        x, y = int(x), int(y)
        depth = 3 + int(4 * wash1(seed + 42, x, 6)) + r.randrange(0, 2)
        for v in range(depth + 4):
            if y + v >= h or not rock[y + v, x]:
                break
            if v == 0:
                col = greens[r.choice([7, 7, 8, 9])]
            elif v < depth - 1:
                col = greens[r.choice([4, 5, 5, 6, 7])]
            elif v < depth:
                col = fern[r.choice([4, 5, 6])]
            elif v < depth + 2:
                col = tones[r.choice([4, 5, 7])]
            else:
                col = tones[r.choice([1, 2, 3])]
            d.point((x, y + v), col)
        if r.random() < 0.09:
            vines.append((x, y, depth))
    for x, y, n in vines:
        if r.random() < 0.7:
            blades(d, x, y + 2, r, greens)
        length = r.randint(3, 23)
        for v in range(n - 1, n + length):
            if y + v >= h or x < 1 or x >= w - 2 or not rock[y + v, x]:
                break
            d.point((x, y + v), fern[3])
            if v % 3 == 1:
                q = r.choice([-1, 1])
                d.line((x, y + v, x + q * 2, y + v + 1), fern[2])
                d.line((x, y + v - 1, x + q * 2, y + v), fern[r.randrange(5, 9)])
                d.point((x + q, y + v), fern[6])
            x += r.choice([-1, 0, 0, 0, 1])
    # Tiny north-facing and side chips break up sheer vertical seams.
    for dx in (-1, 1):
        side = rock & shift(grass, 0, dx)
        for y, x in zip(*np.nonzero(side)):
            x, y = int(x), int(y)
            if r.random() < 0.76:
                d.point((x, y), tones[r.choice([2, 3, 4, 5])])
            if r.random() < 0.09:
                blades(d, x - dx, y, r, greens)
    return np.asarray(img)


def wash1(seed, x, n):
    """Stable little runs along an edge."""
    return ((x // n * 371 + seed * 211) % 127) / 127.0


def blades(d, x, y, r, col):
    for i in range(r.randrange(3, 8)):
        xx = x + r.randint(-3, 3)
        top = y - r.randrange(2, 7)
        lean = r.choice([-2, -1, 0, 1, 2])
        d.line((xx, y, xx + lean, top), col[1])
        d.line((xx - 1, y, xx + lean - 1, top), col[r.randrange(3, 6)])
        d.point((xx + lean - 1, top), col[r.randrange(6, 9)])


def draw(img, cls, seed):
    rock = cls == 8
    if not rock.any():
        return
    # Small, disjoint cliffs in the same sector share one palette.
    ids, _ = nd.label(rock)
    for i, (a, b) in enumerate(nd.find_objects(ids)):
        y = slice(max(0, a.start - 22), min(a.stop + 22, cls.shape[0]))
        x = slice(max(0, b.start - 22), min(b.stop + 22, cls.shape[1]))
        local = ids[y, x] == i + 1
        area = img[y, x]
        area[local] = face(local, seed + 57 * i)[local]
        area[:] = fringe(area, cls[y, x], local, seed + 57 * i)


def upland(canvas, cls, seed):
    """Moss and broken shale on the unreachable shelf above the falls."""
    rock = cls == 9
    if not rock.any():
        return
    sy, sx = np.nonzero(rock)
    a, b = slice(sy.min(), sy.max() + 1), slice(sx.min(), sx.max() + 1)
    patch = rock[a, b]
    light = wash(patch.shape, 19, seed + 300)
    grove = wash(patch.shape, 45, seed + 680)
    bed = wash(patch.shape, 6, seed + 79)
    grain = wash(patch.shape, 2, seed + 912)
    shale = face(patch, seed + 87)
    # The trees are rooted in dark patches of soil. Their shadows sit
    # over leaves and moss on the shelf and trailing plants at the rim.
    palette = ramp('273833 344c32 446037 567735 6e8b3d 8a9e45 9fb34c b7c358')
    idx = np.clip(3 + light * 3 + grove * 2 + bed * 2 + grain * 2.6, 0, 7).astype(np.uint8)
    turf = palette[idx]
    slab = light + grove + bed * 0.48 > 0.27
    lip = nd.maximum_filter((cls == 8).astype(np.uint8), size=14)[a, b] > 0
    slab &= ~lip
    pic = np.asarray(canvas).copy()
    sub = pic[a, b, :3]
    sub[patch] = turf[patch]
    sub[slab & patch] = shale[slab & patch]
    canvas.paste(Image.fromarray(pic))


def stonelet(seed, large=False):
    """Loose stones embedded in softer ground. Use the same broken
    relief as the crags, a cooler surface and a grassy foot."""
    r = Random(seed)
    palette = ramp('403434 523f36 614837 755842 856949 948056 a09169 b6a579 c5b685 d5c399')
    art = Image.new('RGBA', (34 if large else 22, 24 if large else 15))
    pen = ImageDraw.Draw(art)
    half = art.width // 2
    base = art.height - 3
    d = 8 if large else 5
    for y in range(3):
        pen.line((half - d + y - 1, base + y, half + d - y + 1, base + y), (54, 57, 34, 200 - 50 * y))
    for i in range(3 if large else 2):
        m = stone(r.randrange(192))
        width = r.randint(15, 20) if large and not i else r.randint(8, 13) if not i else r.randint(4, 8)
        height = max(4, int(width * r.uniform(0.55, 0.8)))
        # A chipped corner and the base remain in shade.
        z = np.asarray(Image.fromarray(m.astype(np.uint8)).resize((width, height), Image.Resampling.NEAREST))
        rock = np.zeros((height, width, 4), np.uint8)
        rock[:, :, :3] = palette[z.clip(0, 9)]
        rock[:, :, 3] = (z > 0).astype(np.uint8) * 255
        art.alpha_composite(
            Image.fromarray(rock), (half - width // 2 + (0, -d, d)[i], base - height + min(i, 1))
        )
    blades(pen, half + r.choice([-1, 1]) * d, base + 1, r, [tuple(c) for c in IVY.tolist()])
    return art
