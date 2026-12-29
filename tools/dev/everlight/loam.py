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
    """Two shovel-width ridges, lit from the upper left. All four banks
    meet at the same height on the seam. Water changes colour, not relief."""
    if dome:
        dry = '522432 692831 80342d 97432d a9512d be6033 ce743e dd8946 ec9f56 f8bd76'
        damp = '281b2a 35202b 44242e 502932 603335 713e36 81483e 955641 a7674c c8825a'
    else:
        dry = '552632 692d27 853922 9d4824 ad5727 bf692e d47f33 e69540 efab56 f8c675'
        damp = '2d1c2c 3d1f2a 4b2627 592f29 68372a 79432e 8a5032 9d603d ac7148 c58a59'
    palette = ramp((damp if wet else dry) + ' 454258 65738a a8c0bb')
    # Ledges come in small clusters. The last and first two columns
    # are shared so neither clods nor highlights stop at a tile join.
    profile = (4, 5, 6, 7, 8, 6, 3, 1, 2, 3, 4, 4)
    banks = (
        (0, -1, -1, 0, 1, 0), (0, 1, 0, 0, -1, 0),
        (0, 0, -1, 0, 1, 0), (0, -1, 0, 1, 1, 0),
        (0, 1, 1, 0, -1, 0), (0, 0, 1, 0, -1, 0),
        (0, -1, 0, 0, 1, 0), (0, 1, 0, -1, 0, 0),
    )
    rng = Random(57931 + variant)
    surface = np.zeros((T, T), dtype=np.uint8)
    for row in (0, 12):
        bank = banks[variant + (4 if row else 0)]
        offset = [band for band in bank for _ in range(4)]
        for x in range(T):
            for dy in range(12):
                shift = offset[x] if 2 <= dy <= 10 else 0
                tone = profile[dy - shift]
                if 2 <= x <= 21 and 2 <= dy <= 9:
                    # Break the lip into planes instead of noisy scan lines.
                    if (x // 3 + variant + row // 12) % 4 == 0:
                        tone -= 1
                    if dy - shift == 4 and (x + variant * 2 + row) % 9 < 3:
                        tone -= 2
                surface[row + dy, x] = tone
        for x in (rng.randint(3, 5), rng.randint(10, 12), rng.randint(16, 18)):
            y = row + min(9, offset[x] + rng.choice((3, 4, 5, 9)))
            size = rng.choice((2, 2, 3))
            surface[y, x:x + size] = 9 if y - row < 6 else 6
            surface[y + 1, x + 1:x + size + 1] = 3 if y - row < 6 else 2
        if wet:
            # Short, cool sky reflections sit in the cut, below the bank.
            x = 4 * (1 + (variant * 3 + row // 6) % 4)
            y = row + 7 + offset[x]
            surface[y, x:x + 4] = 10
            surface[y, x:x + 2] = 11
            if (variant + row // 12) % 3 == 0:
                surface[y, x] = 12
            surface[y + 1, x + 2:x + 3] = 10
    return palette[surface], palette


def dug(wet, dome=False):
    """N/E/S/W use bits 1/2/4/8. Only exposed banks get a broken rim.
    A variant never changes the contact pixels of a connected edge."""
    variants = [furrows(i, wet, dome) for i in range(4)]
    sheet = Image.new('RGBA', (4 * T, 16 * T))
    corner = (5, 3, 2, 1, 1, 0)
    for index in range(64):
        neighbours = index % 16
        variant = index // 16
        surface, palette = variants[variant]
        tile = np.zeros((T, T, 4), dtype=np.uint8)
        # Same little bites in the bank before and after watering.
        rng = Random(971 + variant)
        bites = [0] * T
        for start in (rng.randrange(4, 8), rng.randrange(13, 17)):
            bites[start:start + 3] = [1, 1, 1]
        for y in range(T):
            for x in range(T):
                u = min(T if neighbours & 8 else x, T if neighbours & 2 else T - 1 - x)
                v = min(T if neighbours & 1 else y, T if neighbours & 4 else T - 1 - y)
                dx = u - corner[min(5, v)] - bites[y]
                dy = v - corner[min(5, u)] - bites[T - 1 - x]
                edge = min(dx, dy)
                if edge < -1:
                    continue
                tone = surface[y, x]
                if edge <= 0:
                    tone = palette[1 if dy < dx and y < T // 2 else 0]
                elif edge == 1:
                    if dy < dx:
                        tone = palette[6 if y < T // 2 else 3]
                    elif x < T // 2 and y % 12 not in (7, 8):
                        tone = palette[6]
                    else:
                        tone = palette[2]
                # Wet soil overlays the already joined bed. A second dark
                # rim would draw a wall between damp and dry sections.
                if wet:
                    tile[y, x, :3] = surface[y, x]
                    tile[y, x, 3] = (38, 104, 188, 232, 255)[min(4, edge + 1)]
                else:
                    tile[y, x, :3] = tone
                    tile[y, x, 3] = 72 if edge == -1 else (215 if edge == 0 else 255)
        sheet.paste(Image.fromarray(tile), (index % 4 * T, index // 4 * T))
    return sheet
