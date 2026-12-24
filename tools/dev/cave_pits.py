"""The caverns' pits, hot pools and plank bridges (24 Dec 2026), painted into the floors by bake_floor.bake_area.

They were flat dark shapes with a thin lip, and the bridges a brick swatch. Now the far side of a pit is a rock face
going down into the dark, a hot pool has a mineral shelf and a bright shallow rim, and bridges are planks on ropes.

    python3 tools/dev/cave_pits.py      rebake the cavern maps that have a pit (from scripts/map_data.gd)
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

T = 24
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))


def _ramp(colours):
    return np.array([tuple(bytes.fromhex(c)) for c in colours.split()], np.uint8)


ROCK = {'rock': _ramp('0b0809 140e10 21161a 342127 4c2f30 66403a 805345 9c6a54'),
        'lush': _ramp('070c0b 0c1613 13231b 1d3526 2a4a31 3b613b 527c46 729a55')}
POOL = _ramp('17415c 1d5673 266f8a 368ba0 56aab4 86c9c6 bfe6da ecfaee')
CRUST = _ramp('57566c 77738a 9b94a2 c0b5b3 e0d3c4')
WOOD = _ramp('2c1a1c 4a2b26 6b4030 8a573a a87148 c48f5c')


def _shift(m, k, axis=0):
    out = np.roll(m, k, axis)
    if axis == 0:
        out[:k] = False
    else:
        out[:, :k] = False
    return out


def paint(img, hole, bridge, key, noise):
    """img: the floor (h, w, 4) in place. hole, bridge: masks in art pixels. noise(h, w, cell, seed) -> 0..1."""
    h, w = hole.shape
    seed = sum(ord(c) * (i + 1) for i, c in enumerate(key))
    n1, n2, n3 = noise(h, w, 22, seed), noise(h, w, 7, seed + 1), noise(h, w, 3, seed + 2)
    whole = hole | bridge
    yy, xx = np.mgrid[0:h, 0:w]
    top = np.where(whole & ~_shift(whole, 1), yy, -1)
    top = np.maximum.accumulate(np.where(whole, top, -1), 0)
    drop = np.where(whole, yy - top, 0)                       # how far below its far bank each pixel is
    deep = nd.distance_transform_cdt(whole, 'chessboard')
    if 'steam' in key:
        level = 4.6 - np.minimum(deep / 9.0, 3.4) + (n1 - .5) * 2.2 + (n2 - .5) * .9
        img[hole, :3] = POOL[np.clip(level, 0, 6).astype(int)][hole]
        img[hole & (deep <= 2), :3] = POOL[7]
        img[hole & (drop < 7), :3] = CRUST[0]
        img[hole & (drop == 7), :3] = POOL[7]
        out = nd.distance_transform_cdt(~whole, 'chessboard') + (n2 - .5) * 9
        shelf = (img[..., 3] > 0) & ~whole & (out < 11)
        img[shelf, :3] = CRUST[np.clip(4.6 - out / 3.4 + (n3 - .5) * 1.6, 0, 4).astype(int)][shelf]
        img[shelf & (out > 9.6), :3] = CRUST[0]
    else:
        pal = ROCK['lush' if 'lush' in key else 'rock']
        face = 58 + (n1 - .5) * 20
        ledge = ((drop + (n1 * 9).astype(int) + (xx + (n2 * 9).astype(int)) // 17 * 5) % 13) < 2
        flute = ((xx + (n2 * 11).astype(int)) % 19) < 2
        level = 7.4 - drop / face * 6.6 + (n2 - .5) * 2.4 + ledge * 1.0 - flute * 1.5
        level = np.where(drop > face, np.clip(.4 + (n1 - .5) * 2.2, 0, 1.4), level)
        img[hole, :3] = pal[np.clip(level, 0, 7).astype(int)][hole]
        img[hole & (drop < 2), :3] = pal[1]
        near = hole & (deep <= 5) & (drop > 5)                  # the near and side banks, falling away from you
        img[near, :3] = pal[np.clip(3.4 - deep * .55 + (n3 - .5) * 2, 0, 4).astype(int)][near]
        out = nd.distance_transform_cdt(~whole, 'chessboard')
        lip = (img[..., 3] > 0) & (out > 0) & (out <= 3)
        img[lip, :3] = pal[np.where(out <= 1, 7, 6)][lip]
        img[(out == 4) & (img[..., 3] > 0), :3] = pal[2]
    if bridge.any():
        _bridges(img, bridge, hole, n3)


def _bridges(img, bridge, hole, grain):
    lab, n = nd.label(bridge)
    for i, (sy, sx) in enumerate(nd.find_objects(lab), 1):
        y0, y1, x0, x1 = sy.start, sy.stop, sx.start, sx.stop
        under = np.zeros(hole.shape, bool)
        under[y1:y1 + 9, x0 + 4:x1 + 4] = True
        img[under & hole, :3] = (img[under & hole, :3] * .55).astype(np.uint8)
        x = x0
        k = i * 7
        while x < x1:                                         # boards laid across the way over (they all run east-west)
            k = (k * 13 + 5) % 97
            e = min(x + 7 + k % 3, x1)
            tone = 3 + (k % 5 > 2) - (k % 11 == 0)
            a, b = y0 + 3 - k % 2, y1 - 2 + k % 3
            b = min(b, img.shape[0])
            board = np.clip(tone + (grain[a:b, x:e] > .72) - (grain[a:b, x:e] < .2).astype(int), 1, 5)
            img[a:b, x:e, :3] = WOOD[board]
            img[a:b, x:e, 3] = 255
            img[a:b, e - 1, :3] = WOOD[0]
            img[a:b, x, :3] = WOOD[min(tone + 1, 5)]
            img[b - 2:b, x:e, :3] = WOOD[1]
            for ny in (a + 4, b - 7):
                img[ny, (x + e) // 2, :3] = WOOD[0]
            x = e
        for yy in (y0 + 4, y1 - 6):                           # ropes, sagging between their posts
            posts = np.linspace(x0 + 3, x1 - 4, max(2, (x1 - x0) // 60 + 1)).astype(int)
            for p, q in zip(posts[:-1], posts[1:]):
                for xx in range(p, q):
                    s = 4 * (xx - p) * (q - xx) / max(1, (q - p) ** 2)
                    v = yy - 9 + int(round(4 * s))
                    img[v, xx, :3], img[v, xx, 3] = WOOD[5 if xx % 4 else 3], 255
                    img[v + 1, xx, :3], img[v + 1, xx, 3] = WOOD[1], 255
            for p in posts:
                img[yy - 12:yy + 3, p - 2:p + 3, :3] = WOOD[1]
                img[yy - 12:yy + 3, p - 1:p + 1, :3] = WOOD[4]
                img[yy - 12, p - 1:p + 2, :3] = WOOD[5]
                img[yy - 12:yy + 3, p - 2:p + 3, 3] = 255


def _job(args):
    key, rows, holes, props = args
    import bake_floor
    import caverns
    import warm_shift
    art = os.path.join(ROOT, 'art', 'lunar')
    b = caverns.BANDS[key.split('_')[2]]
    bake_floor.AREA_FLOORS[key] = {'m': b['floor'], 'p': (3, ('5a4030', .3)), 'O': b['hole']}
    warm_shift.warm(bake_floor.bake_area(key, rows, art, {'holes': holes}, props)).save(os.path.join(art, 'floor_%s.png' % key))
    if bake_floor.LAST_POOL is not None:
        bake_floor.LAST_POOL.save(os.path.join(art, 'watermask_%s.png' % key))
    return key


def main():
    from concurrent.futures import ProcessPoolExecutor
    sys.path[:0] = [HERE, os.path.join(ROOT, 'tools')]
    import caverns
    import gd_data
    areas, props = gd_data.const('scripts/map_data.gd', 'AREAS'), gd_data.const('scripts/map_data.gd', 'AREA_PROPS')
    jobs = []
    for n, (_, shapes, _) in enumerate(caverns.layouts(), 1):
        pits = [pts for kind, pts in shapes if kind == 'hole']
        if not pits:
            continue
        for mirror in ('', '_m'):
            holes = [[(caverns.M + (30 - x if mirror else x) * caverns.S, caverns.M + y * caverns.S) for x, y in p] for p in pits]
            for band in caverns.BANDS:
                key = 'cav_%d_%s%s' % (n, band, mirror)
                jobs.append((key, areas[key]['floor'], holes, props[key]))
    with ProcessPoolExecutor(4) as pool:
        for key in pool.map(_job, jobs):
            print('baked', key)


if __name__ == '__main__':
    main()
