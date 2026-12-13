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
    loam = ramp('88502e a86933 bc813a d79a41 e7b042 edbc4b f2c452 f5c95d f9da79 ffdf9d')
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


def dug(wet, dome=False):
    """A surface for each watering state. Four variations per join.
    N/E/S/W contribute 1/2/4/8, as in agri_terrain.gd. The outside rim
    lets the real dirt or grass show through, including at corners."""
    dry = ramp('a96a2d b47231 bd7d35 c58639 c98b3b cc903f cf9542 d99c46 dfa74d ebb361')
    dark = ramp('78492b 88542d 925f31 9c6536 a26934 a86e37 b17339 b8793e c58345 ca8b4f')
    if dome:
        # The Agri greenhouse uses darker compost under the dome lights.
        dry = ramp('93582e 995f32 a96437 b16b39 b6723c be7741 c57e47 cd8951 d08f58 dc9e69')
        dark = ramp('542c23 592e24 61332a 67392d 6b3b2d 6f3e30 774433 804b3a 8f543e 975c40')
    palette = dark if wet else dry
    sheet = Image.new('RGBA', (4 * T, 16 * T))
    corner = [8, 5, 3, 2, 1, 1, 1, 0, 0]
    for index in range(64):
        neighbours = index % 16
        rng = Random(1521 + index)
        shape = (T, T)
        earth = wash(shape, 5, index + 211, 1.75) * 2.3 + wash(shape, 2, index + 1314) * 1.8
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
                # Only muted flecks interrupt the fine warmth of the
                # earth. Join edges have full coverage all the way out.
                light = 4.8 + earth[y, x] + rng.choice((-1, 0, 0, 0, 0, 0, 1))
                level = int(min(8, max(1, light)))
                if distance < 2.2:
                    level = min(9, level + rng.choice((0, 1, 2, 2)))
                tile[y, x, :3] = palette[level]
                tile[y, x, 3] = [64, 133, 203, 255][min(3, max(0, int(distance + 0.9)))]
        for i in range(rng.randrange(1, 5)):
            x, y = rng.randint(3, T - 4), rng.randint(3, T - 4)
            tile[y, x : x + rng.randint(1, 3), :3] = palette[rng.choice([1, 2, 3])]
            tile[y - 1, x - 1 : x + 1, :3] = palette[7]
        sheet.paste(Image.fromarray(tile), (index % 4 * T, index // 4 * T))
    return sheet
