import os
import sys, json, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
from scipy import ndimage as nd
import render as R
import ground_sd
import ground_sd2 as G2
import ground_sd3                            # 29 Nov: dense grass tufts, mottled dirt, pebbles
import ground_sd4                            # 30 Nov: natural rock cliffs, readable water, banks and reeds
import sprites as S

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'out') + '/'

def base(name, seed, night=False, stair_boxes=(), bridge_boxes=(), keep_clear=(), night_path=None, edit=None):
    g = R.clean_grid(name)
    cls, tile = R.pixel_classes(name, g)
    cls = G2.bumpy_edges(cls, seed)
    if edit is not None:                       # changes to the plan made in code (3 Dec): edit(g, cls) in place
        edit(g, cls)
    for (x0, y0, x1, y1) in bridge_boxes:
        sl = (slice(int(y0 * 24), int(y1 * 24)), slice(int(x0 * 24), int(x1 * 24)))
        sub = cls[sl]; sub[sub == 7] = 14
        sub[(sub != 14)] = 6
    img = R.paint_ground(cls, seed, night)
    if night_path is not None:
        nm = night_path(cls)
        img[nm] = (img[nm].astype(int) * np.array([0.72, 0.74, 0.86])).astype(np.uint8)
    img = R.edges(img, cls, seed, night)
    img = R.falls(img, cls, seed)
    img = R.bridges(img, cls)
    img = R.stairs(img, stair_boxes)
    canvas = Image.fromarray(img).convert('RGBA')
    global LAST_CLS
    LAST_CLS = cls
    clear = np.zeros(cls.shape, bool)
    for (x0, y0, x1, y1) in keep_clear:
        clear[int(y0 * 24):int(y1 * 24), int(x0 * 24):int(x1 * 24)] = True
    return g, cls, canvas, clear

def carve(g, cls, x0, y0, x1, y1, code, ch):
    """Paint tiles x0..x1, y0..y1 (inclusive) of the plan as one class: cls pixels and the tile grid."""
    cls[y0 * 24:(y1 + 1) * 24, x0 * 24:(x1 + 1) * 24] = code
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            g[y][x] = ch


def ground_detail(canvas, cls, seed, night=False, clear=None):
    if night:
        tl, td = (96, 104, 128), (44, 48, 64)
        R.decals(canvas, cls, [11, 12], 1 / 220, [S.tuft(tl, td)], seed, clear)
        R.decals(canvas, cls, [11], 1 / 2600, [S.tuft((90, 200, 190), (40, 90, 100))], seed + 1, clear)
    else:
        stamps = [S.tuft((150, 190, 88), (70, 116, 52)), S.tuft((128, 172, 76), (64, 108, 48))]
        R.decals(canvas, cls, [1, 2, 3, 4, 5], 1 / 160, stamps, seed, clear)
        fl = [S.flower(c) for c in ((236, 120, 120), (250, 220, 120), (240, 240, 250), (190, 140, 230))]
        R.decals(canvas, cls, [1, 2, 3, 4], 1 / 3200, fl, seed + 1, clear)
    # pebbles on paths
    peb = S.new(4, 3)
    from PIL import ImageDraw
    d = ImageDraw.Draw(peb); d.rectangle([0, 0, 2, 1], fill=(206, 170, 120)); d.rectangle([1, 2, 3, 2], fill=(120, 84, 56))
    R.decals(canvas, cls, [6], 1 / 500, [peb], seed + 2, clear)

ROCK = ((70, 68, 74), (104, 100, 104), (140, 136, 134), (176, 170, 164))
NROCK = ((40, 42, 58), (62, 64, 84), (88, 90, 110), (120, 122, 142))
BUSH = dict(S.PINE, base=(70, 124, 58), mid=(52, 98, 50), light=(108, 158, 72), hi=(150, 190, 96))
NBUSH = dict(S.NIGHT_PINE)

def props(layer, cls, seed, night=False, clear=None, grass=(1, 2, 3, 4)):
    if night:
        R.scatter(layer, cls, [11, 12], 0.05, lambda r: S.rock(r.randint(10, 18), r.randint(7, 12), NROCK), seed, clear)
        R.scatter(layer, cls, [11], 0.05, lambda r: S.fern(dict(base=(40, 80, 92), mid=(30, 62, 76), light=(64, 116, 122)), r.random()), seed + 1, clear)
        R.scatter(layer, cls, [11], 0.025, lambda r: S.mushroom_glow(r.random()), seed + 2, clear)
        import leafy as LF
        R.scatter(layer, cls, [11], 0.03, lambda r: LF.bush(r.randint(24, 36), r.randint(18, 26), LF.NIGHT, r.randrange(999), r.choice((None, 'blossom')), ((200, 150, 255), (120, 70, 200), (240, 220, 255))), seed + 8, clear)
        R.scatter(layer, cls, [11, 12], 0.012, lambda r: S.crystal(r.randint(12, 22), seed=r.random()), seed + 3, clear)
    else:
        R.scatter(layer, cls, list(grass), 0.02, lambda r: S.rock(r.randint(10, 18), r.randint(7, 12), ROCK, r.random()), seed, clear)
        import leafy as LF                         # 29 Nov: leaf-by-leaf bushes and flower clumps
        R.scatter(layer, cls, list(grass), 0.03, lambda r: LF.bush(r.randint(26, 40), r.randint(20, 28), r.choice((LF.DUSK, LF.DUSK, LF.TEAL)), r.randrange(999), r.choice((None, None, 'berries', 'blossom'))), seed + 1, clear)
        R.scatter(layer, cls, list(grass), 0.05, lambda r: LF.flowers(r.randrange(999)), seed + 7, clear)
        R.scatter(layer, cls, list(grass), 0.04, lambda r: S.fern(BUSH, r.random()), seed + 2, clear)
    R.scatter(layer, cls, [9], 0.05, lambda r: S.rock(r.randint(12, 26), r.randint(8, 16), ROCK, r.random()), seed + 5)

LAST_CLS = None
BLOCKS = set()                                 # tiles made solid by what's painted on them (sec_nightdeep.py)


def walk_grid(cls, plan_grid):
    """The tile grid as painted (3 Dec): Zachary found bridges you couldn't cross, an islet you couldn't reach and
    shores that didn't match the water, because the plan's tiles (sampled from the flat plan) and the painted
    picture (drawn pixel by pixel from the same plan, with bumpy edges) disagree by up to a tile. Each tile now
    takes its class from the painted pixels under a character's feet (the middle 16 x 16): walkable if at least
    half of them are, as the most common walkable class; otherwise the most common solid one. A terrace face (the
    stone banks round Flower Hill and the village terraces) blocks from 35%, so you can't walk through a thin one."""
    H, W = len(plan_grid), len(plan_grid[0])
    out = []
    for ty in range(H):
        row = []
        for tx in range(W):
            sub = cls[ty * 24 + 4:ty * 24 + 20, tx * 24 + 4:tx * 24 + 20].ravel()
            vals, counts = np.unique(sub, return_counts=True)
            walk = [(c, v) for v, c in zip(vals, counts) if int(v) in R.WALK]
            solid = [(c, v) for v, c in zip(vals, counts) if int(v) not in R.WALK]
            nwalk = sum(c for c, _ in walk)
            ncliff = sum(c for c, v in solid if int(v) == 8)
            if ncliff * 100 >= sub.size * 35:      # a terrace face blocks even where it's a thin diagonal band
                pick = 8
            else:
                pick = max(walk)[1] if nwalk * 2 >= sub.size else max(solid)[1]
            row.append(R.INV.get(int(pick), plan_grid[ty][tx]))
        out.append(row)
    return out


def save(canvas, name, tile_grid, layer=None):
    import os
    os.makedirs(OUT, exist_ok=True)
    canvas.convert('RGB').save(OUT + name + '.png', optimize=True)
    if layer is not None and getattr(layer, 'top', None) is not None:
        layer.top.save(OUT + name + '_top.png', optimize=True)
    if LAST_CLS is not None:
        with open(OUT + name + '_plan_tiles.txt', 'w') as f:            # the plan's own tiles, for comparison
            f.write('\n'.join(''.join(r) for r in tile_grid) + '\n')
        tile_grid = walk_grid(LAST_CLS, tile_grid)
    for (bx, by) in BLOCKS:                    # props painted in that stand in the way (logs, boulders): solid
        tile_grid[by][bx] = 'r'
    BLOCKS.clear()
    with open(OUT + name + '_tiles.txt', 'w') as f:
        f.write('\n'.join(''.join(r) for r in tile_grid) + '\n')
