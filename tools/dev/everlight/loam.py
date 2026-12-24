"""The edges of Wellspring's planting beds and their joining earth tiles."""

from random import Random

import numpy as np
from PIL import Image, ImageDraw

from meadow import GRASS, ramp, wash
from render import marks, stamp

T = 24


def field(canvas, box):
    """One tile of loose turf at each turn. Leave the middle of every
    cell bare, even on a corner. Hoed neighbours join over this ground."""
    x0, y0, x1, y1 = box
    seed = x0 * 73 + y0 * 3
    r = Random(seed)
    w, h = (x1 - x0) * T, (y1 - y0) * T
    pad = 16
    ox, oy = x0 * T - pad, y0 * T - pad
    img = np.array(canvas.crop((ox, oy, ox + w + pad * 2, oy + h + pad * 2)).convert('RGB'))
    shape = img.shape[:2]
    y, x = np.indices(shape)
    dx, dy = np.minimum(x - pad, w + pad - x - 1), np.minimum(y - pad, h + pad - y - 1)
    # A stepped corner on a 24-pixel tile. Continue a short skirt of
    # undug earth beyond the square inhabited by a watered furrow.
    profile = np.array([20, 16, 14, 12, 10, 9, 7, 6, 6, 5, 4, 4, 3, 3, 2, 2, 1, 1, 1, 1, 0])
    gap = np.minimum(dx + 5 - profile[(dy + 5).clip(0, 20)], dy + 5 - profile[(dx + 5).clip(0, 20)])
    gap = np.where((dx < -5) | (dy < -5), np.minimum(dx, dy) + 5, gap)
    edge = gap + wash(shape, 7, seed + 90) * 5 + wash(shape, 2, seed + 1) * 3
    soil = edge >= 0
    loam = ramp('6e4029 87522f 9d6737 ae783f bb8748 c69350 cf9d5a d8a867 e3ba7e f0d09c')
    # Warm, sun-dried soil. Sparse groups of grit and a few broken
    # patches of greenery leave room for seeds and a readable cursor.
    tone = 5.6 + wash(shape, 46, seed + 27, 1.5) * 1.40 + wash(shape, 15, seed + 12)
    tone += wash(shape, 4, seed + 20, 1.7) * 1.0 + wash(shape, 2, seed + 9) * 0.85
    tone -= np.clip((7 - edge) * 0.36, 0, 2.3)
    tone -= (edge < 1.5) * 1.0
    im = np.clip(tone, 1, 8).astype(np.uint8)
    img[soil] = loam[im[soil]]
    ys, xs = marks(shape, 12, seed + 87)
    sel = soil[ys, xs] & ((edge[ys, xs] < 14) | (np.arange(len(ys)) % 3 == 0))
    yy, xx = ys[sel], xs[sel]
    stamp(img, soil, yy, xx, [(0, 0), (0, 1)], loam[3])
    stamp(img, soil, yy, xx, [(-1, 0)], loam[7])
    # Grass, small white stones and a few scuffs fall in groups,
    # with quiet space in between. Keep the pebbles below crop size.
    for y, x in zip(*marks(shape, 37, seed + 62)):
        if edge[y, x] < 4 or r.random() < 0.31:
            continue
        for _ in range(r.randint(2, 5)):
            yy = np.array([y + r.randrange(-4, 5)])
            xx = np.array([x + r.randrange(-6, 7)])
            if r.random() < 0.34:
                stamp(img, soil, yy, xx, [(0, -1), (0, 0), (0, 1), (0, 2), (-1, 3)], loam[2])
                stamp(img, soil, yy, xx, [(-1, 0), (-1, 1), (-1, 2), (-2, 1)], loam[6])
                stamp(img, soil, yy, xx, [(-2, 0), (-2, 1)], loam[9])
            elif (int(x) + int(y)) % 3:
                stamp(img, soil, yy, xx, [(0, 0), (0, 1), (-1, 1)], loam[3])
                stamp(img, soil, yy, xx, [(-1, 0)], loam[7])
            else:
                stamp(img, soil, yy, xx, [(0, -1), (0, 0), (0, 1), (0, 2), (-1, -2), (-1, 2)], loam[3])
                stamp(img, soil, yy, xx, [(-1, -1), (-1, 1), (-2, 2)], GRASS[4])
                stamp(img, soil, yy, xx, [(-2, -2), (-2, 1)], GRASS[7])
    # Let the living grass cross the seam in short groups. No black
    # stroke and no smooth alpha gradient between one tile and the next.
    pic = Image.fromarray(img)
    pen = ImageDraw.Draw(pic)
    grass = [tuple(c) for c in GRASS.tolist()]
    for yy, xx in zip(*np.nonzero((edge > -2.7) & (edge < 0))):
        xx, yy = int(xx), int(yy)
        if r.random() < 0.42:
            pen.point((xx, yy), grass[r.randint(3, 6)])
        if r.random() > 0.044:
            continue
        for _ in range(r.randrange(3, 9)):
            u = xx + r.randrange(-4, 5)
            v = yy + r.randrange(-2, 4)
            p = u + r.randrange(-2, 3)
            q = v - r.randrange(2, 7)
            pen.line((u, v, p, q), grass[2])
            pen.line((u - 1, v - 1, p - 1, q), grass[r.randrange(4, 7)])
            pen.point((p - 1, q), grass[r.randrange(7, 10)])
    canvas.paste(pic, (ox, oy))


def furrows(variant, wet, dome):
    """Two strokes of a hoe. The shadows and raised crumbs continue across
    east/west joins. Keep their position when a neighbour is watered."""
    dry = ramp('753c27 8e4826 a4562a b06430 c17133 c97c38 d4893c e19a46 edab55 f1bb6b')
    dark = ramp('402225 552a20 633220 753e23 834826 8f5129 9d5d2e b0713b c88a4a f8c980')
    if dome:
        dry = ramp('693224 7d3e27 91472a a25330 b36236 c16e3c cb7a43 d68a50 e19d5b ecb56e')
        dark = ramp('382024 462425 502927 5c2f29 6a392c 754230 844d37 96573a ac7346 d49b5a')
    palette = dark if wet else dry
    rng = Random(57931 + variant)
    # A light-facing shoulder, a dark cut and the crumbling lip below it.
    # The shoulder fades in and out where packed earth hasn't turned over.
    depth = (0, .5, 1, 1, 2.6, 1.9, -.6, -3.3, -2.3, -.8, -.5, 0)
    shade = wash((T, T), 4, 234 + variant, 1.5) * 2.7 + wash((T, T), 2, 511 + variant) * 1.7
    strength = wash((T, T), 3, 281 + variant, 1.5) * 1.12 + .94
    surface = np.zeros((T, T), dtype=np.int32)
    for row in (0, 12):
        bump = 0
        for x in range(T):
            if x < 2 or x >= T - 2:
                bump = 0
            elif rng.random() < .36:
                bump = rng.choice((-1, 0, 0, 1))
            for dy in range(12):
                y = row + dy
                grain = rng.choice((-1, 0, 0, 0, 0, 0, 0, 1))
                relief = depth[(dy + bump) % 12] * strength[y, x]
                light = 4.8 + shade[y, x] + grain + relief
                surface[y, x] = np.clip(int(light), 0, 8)
        for _ in range(6):
            x, y = rng.randint(1, 20), row + rng.choice((2, 5, 6, 6, 9))
            size = rng.choice((1, 2, 2, 3, 3))
            surface[y - 1, x:x + size] = rng.choice((6, 7, 8))
            surface[y, x + 1:x + size + 1] = rng.choice((1, 2, 3))
        if wet:
            # A couple of small reflections where water pools in the trench.
            x = 2 + (row + variant * 5) % 17
            y = row + 6 + np.argmin(surface[row + 6:row + 9, x])
            surface[y, x:x + 2] = 8
            surface[y, x + 3] = 6
            if variant == row // 12:
                surface[y, x] = 9
    return palette[surface], palette


def dug(wet, dome=False):
    """A surface for each watering state. Four variations per join.
    N/E/S/W contribute 1/2/4/8, as in agri_terrain.gd. The outside rim
    lets the real dirt or grass show through, including at corners."""
    variants = [furrows(i, wet, dome) for i in range(4)]
    sheet = Image.new('RGBA', (4 * T, 16 * T))
    corner = [8, 5, 3, 2, 1, 1, 1, 0, 0]
    for index in range(64):
        neighbours = index % 16
        rng = Random(1521 + index)
        shape = (T, T)
        surface, palette = variants[index // 16]
        ripple = wash(shape, 4, index + 712) * 5.6 + wash(shape, 2, index + 61) * 2.9
        tile = np.zeros((T, T, 4), dtype=np.uint8)
        for y in range(T):
            for x in range(T):
                u = min(T if neighbours & 8 else x, T if neighbours & 2 else T - 1 - x)
                v = min(T if neighbours & 1 else y, T if neighbours & 4 else T - 1 - y)
                z = min(u - corner[min(8, v)], v - corner[min(8, u)])
                distance = z + ripple[y, x] - .4 + rng.choice((-0.5, 0, 0, 0, 0.5))
                if distance < -0.9:
                    continue
                # Let the end of a row crumble into the surrounding dirt.
                tone = surface[y, x]
                if distance < 2.6:
                    weight = max(0, distance) / 2.6
                    tone = np.rint(tone * weight + palette[rng.choice((3, 4, 5, 6))] * (1 - weight))
                tile[y, x, :3] = tone
                tile[y, x, 3] = [64, 133, 203, 255][min(3, max(0, int(distance + 0.9)))]
        sheet.paste(Image.fromarray(tile), (index % 4 * T, index // 4 * T))
    return sheet
