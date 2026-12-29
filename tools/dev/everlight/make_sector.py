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
import river
import joinery
import tile_edges
import wildwood
import scree

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'out') + '/'

def base(name, seed, night=False, stair_boxes=(), bridge_boxes=(), keep_clear=(), night_path=None, edit=None,
         hills=False, hill_avoid=(), hill_region=None, hill_clear=None, layout=None):
    if layout is None:
        g = R.clean_grid(name)
        cls, tile = R.pixel_classes(name, g)
    else:
        g, cls = layout.terrain()
    if not night:
        cls = G2.bumpy_edges(cls, seed)
    if edit is not None:                       # changes to the plan made in code (3 Dec): edit(g, cls) in place
        edit(g, cls)
    for a,b,c,d in stair_boxes:
        cls[int(b*24):int(d*24), int(a*24):int(c*24)] = 16
    for (x0, y0, x1, y1) in bridge_boxes:
        sl = (slice(int(y0 * 24), int(y1 * 24)), slice(int(x0 * 24), int(x1 * 24)))
        cls[sl] = 14  # a full span across the banks, including its two ends
    # 4 Dec, Zachary: "there is dirt under the bridge". The water used to stop at a bridge, so the painter drew a
    # bank (earth and a shoreline) along its underside. Now the water is painted on under the bridge (the bridge
    # counts as water for the ground and its edges), the planks go over it, and the bridge casts a shadow on the water.
    for box in bridge_boxes:
        _wet_under(cls, box, g)
    # The draft marks where each surface goes. The final land is a grid
    # of whole, authored tiles with small interchangeable corner cuts.
    tiles = walk_grid(cls, g)
    cls = tile_edges.ground(name, tiles)
    # Keep the short corner profiles on the floor pass. Retain
    # the older footprint for pathfinding and standing scenery.
    blended = tile_edges.paint(tiles, blended=True)
    cut = np.nonzero(cls != blended)
    corner = blended[cut]
    del blended
    cls = G2.bumpy_edges(cls, seed)
    global HILL_WALK
    HILL_WALK = None
    ground_sd4.HILL_AREA = ground_sd4.HILL_FACE = ground_sd4.OUTCROPS = None
    if hills and not night:                    # 4 Dec: the banks in grass become separate hills (ground_sd4),
        cm = np.zeros(cls.shape, bool)         # walkable except where rock shows through their slopes
        for (x0, y0, x1, y1) in (keep_clear if hill_clear is None else hill_clear):
            cm[max(int(y0 * 24), 0):int(y1 * 24), max(int(x0 * 24), 0):int(x1 * 24)] = True
        HILL_WALK = ground_sd4.reshape_hills(cls, seed, clear=cm, avoid=hill_avoid, stairs=stair_boxes,
                                             region=hill_region)
    ground_sd4.HILLS = bool(hills)
    deck = _decks(cls, stair_boxes)
    wcls = cls.copy()
    wcls[cut] = corner
    wcls[deck] = 7
    if ground_sd4.HILL_AREA is not None:       # the hills are painted as meadow, then shaded (ground_sd4._hill)
        wcls[ground_sd4.HILL_AREA & ~ground_sd4.OUTCROPS] = 1
    if not night:
        import meadow
        meadow.trail_wear(wcls,seed)
    img = R.paint_ground(wcls, seed, night)
    if night_path is not None:
        nm = night_path(cls)
        img[nm] = (img[nm].astype(int) * np.array([0.72, 0.74, 0.86])).astype(np.uint8)
    img = R.edges(img, wcls, seed, night)
    if not night:
        wildwood.border(img, wcls, seed)
    img = river.falls(img, wcls, seed, night)
    under = np.zeros(cls.shape, bool)
    for k in range(1, 7):
        under |= np.roll(deck, k, axis=0)
    for k in range(1, 4):
        under |= np.roll(deck, k, axis=1)
    under &= (cls == 7)
    img[under] = (img[under].astype(np.float32) * np.array([0.6, 0.62, 0.7])).astype(np.uint8)
    ground_sd4.HILLS = False
    joinery.crossings(img, cls, stair_boxes, night)
    canvas = Image.fromarray(img).convert('RGBA')
    global LAST_CLS
    LAST_CLS = cls
    clear = np.zeros(cls.shape, bool)
    for (x0, y0, x1, y1) in keep_clear:
        clear[max(0, int(y0 * 24)):int(y1 * 24), max(0, int(x0 * 24)):int(x1 * 24)] = True
    # The tree keys persist in save files. Keep the few tiles at each
    # trunk clear of new shrubs, rocks and other baked scenery.
    TRUNKS.clear()
    anchors = os.path.join(os.path.dirname(__file__), '..', '..', 'everlight_data', 'harvest_trees.json')
    with open(anchors, encoding='utf-8') as f:
        for _kind, area, x, y in json.load(f):
            if area == ('tidelight' if name == 'everlight_b' else name):
                TRUNKS.add((x, y))
                clear[(y-1)*24:(y+2)*24, (x-1)*24:(x+2)*24] = True
    return g, cls, canvas, clear

def _decks(cls, stair_boxes=()):
    """The bridge and boardwalk pixels that stand over water: class 14 that touches the water (the plan also has stray
    lines of 14 inside its stairs, which stay as they are). Gaps of a few pixels between a deck's planks in the plan
    (Upper Lake's stream bridge was four strips with grass between) are filled in as deck. Changes cls in place."""
    import math
    b = cls == 14
    for (x0, y0, x1, y1) in stair_boxes:
        b[int(y0 * 24):int(math.ceil(y1 * 24)), int(x0 * 24):int(math.ceil(x1 * 24))] = False
    lab, n = nd.label(b)
    if not n:
        return b
    near = nd.binary_dilation(cls == 7, iterations=2)
    wet = np.isin(lab, np.unique(lab[near & b]))
    wet &= b
    fill = nd.binary_closing(wet, np.ones((1, 9), bool)) | nd.binary_closing(wet, np.ones((9, 1), bool))
    fill &= ~wet & (cls != 7)
    cls[fill] = 14
    return wet | fill


def _wet_under(cls, box, g, reach=30):
    """Close the water up to the bridge deck: the plan's paths run a few pixels past the bridge box, which left a
    strip of bank between the deck and the river on each side. Column by column (row by row for a bridge running
    north-south), whatever lies between the deck and the nearest water within reach becomes water, on water and
    bridge tiles only (a path tile beside the river stays dry)."""
    def wet_tile(x, y):
        return g[y // 24][x // 24] in 'wb'
    x0, y0, x1, y1 = (int(v * 24) for v in box)
    H, W = cls.shape
    horiz = (x1 - x0) >= (y1 - y0)
    if horiz:
        for x in range(max(x0, 0), min(x1, W)):
            col = cls[:, x]
            for a, b, step in ((y0 - 1, max(y0 - reach, 0) - 1, -1), (y1, min(y1 + reach, H), 1)):
                ys = list(range(a, b, step))
                hit = next((i for i, y in enumerate(ys) if col[y] == 7), None)
                if hit:
                    for y in ys[:hit]:
                        if col[y] != 14 and wet_tile(x, y):
                            col[y] = 7
    else:
        for y in range(max(y0, 0), min(y1, H)):
            row = cls[y]
            for a, b, step in ((x0 - 1, max(x0 - reach, 0) - 1, -1), (x1, min(x1 + reach, W), 1)):
                xs = list(range(a, b, step))
                hit = next((i for i, x in enumerate(xs) if row[x] == 7), None)
                if hit:
                    for x in xs[:hit]:
                        if row[x] != 14 and wet_tile(x, y):
                            row[x] = 7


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
        R.decals(canvas, cls, [1, 2, 3, 4, 5], 1 / 390, stamps, seed, clear)
        fl = [S.flower(c) for c in ((236, 120, 120), (250, 220, 120), (240, 240, 250), (190, 140, 230))]
        R.decals(canvas, cls, [1, 2, 3, 4], 1 / 3200, fl, seed + 1, clear)
    # pebbles on paths
    peb = S.new(4, 3)
    from PIL import ImageDraw
    d = ImageDraw.Draw(peb)
    d.rectangle([0, 0, 2, 1], fill=(135, 130, 164) if night else (206, 170, 120))
    d.rectangle([1, 2, 3, 2], fill=(53, 46, 80) if night else (120, 84, 56))
    R.decals(canvas, cls, [6], 1 / 1050, [peb], seed + 2, clear)

ROCK = ((70, 68, 74), (104, 100, 104), (140, 136, 134), (176, 170, 164))
NROCK = ((40, 42, 58), (62, 64, 84), (88, 90, 110), (120, 122, 142))
BUSH = dict(S.PINE, base=(70, 124, 58), mid=(52, 98, 50), light=(108, 158, 72), hi=(150, 190, 96))
NBUSH = dict(S.NIGHT_PINE)

def props(layer, cls, seed, night=False, clear=None, grass=(1, 2, 3, 4)):
    if night:
        R.scatter(layer, cls, [11, 12], 0.05, lambda r: S.rock(r.randint(10, 18), r.randint(7, 12), NROCK), seed, clear)
        R.scatter(layer, cls, [11], 0.05, lambda r: S.fern(dict(base=(40, 80, 92), mid=(30, 62, 76), light=(64, 116, 122)), r.random()), seed + 1, clear)
        R.scatter(layer, cls, [11], 0.025, lambda r: S.mushroom_glow(r.random()), seed + 2, clear)
        R.scatter(layer, cls, [11, 12], 0.012, lambda r: S.crystal(r.randint(12, 22), seed=r.random()), seed + 3, clear)
    else:
        R.scatter(layer, cls, list(grass), 0.02, lambda r: scree.stonelet(r.random()), seed, clear)
        from settlers import sprite
        R.scatter(layer, cls, list(grass), 0.025, lambda r: sprite(r.choice(('daisies','bells'))), seed + 7, clear)
        R.scatter(layer, cls, list(grass), 0.024, lambda r: sprite("fern"), seed + 2, clear)
        R.scatter(layer, cls, [9], 0.045, lambda r: scree.stonelet(r.random(), True), seed + 5)

LAST_CLS = None
HILL_WALK = None                               # the grassy rises of the last base(hills=True): walkable
TRUNKS = set()                              # saved tree locations for this sector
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
            # Godot's _feet is at (8, 12) world px, i.e. (12, 18)
            # in the painting. A curved bank can leave the tile centre
            # dry but put both boots in the river or over the chasm.
            foot = cls[ty * 24 + 18, tx * 24 + 12]
            if int(pick) in R.WALK and int(foot) in (7, 8, 13, 15):
                pick = foot
            row.append(R.INV.get(int(pick), plan_grid[ty][tx]))
        out.append(row)
    return out


def save(canvas, name, tile_grid, layer=None):
    import os
    os.makedirs(OUT, exist_ok=True)
    canvas.convert('RGB').save(OUT + name + '.png', optimize=True)
    if name in ('everlight_falls', 'upper_lake', 'timber_reach', 'nightfall_seams'):
        mask = river.current_mask(canvas, LAST_CLS, village=name=='everlight_falls')
        mask.save(OUT + name + '_water.png', optimize=True)
    if layer is not None and getattr(layer, 'top', None) is not None:
        layer.top.save(OUT + name + '_top.png', optimize=True)
    if LAST_CLS is not None:
        with open(OUT + name + '_plan_tiles.txt', 'w') as f:            # the plan's own tiles, for comparison
            f.write('\n'.join(''.join(r) for r in tile_grid) + '\n')
        wc = LAST_CLS
        if HILL_WALK is not None and HILL_WALK.shape == LAST_CLS.shape:
            wc = LAST_CLS.copy()
            wc[HILL_WALK] = 1
        tile_grid = walk_grid(wc, tile_grid)
    for (bx, by) in BLOCKS:                    # props painted in that stand in the way (logs, boulders): solid
        tile_grid[by][bx] = 'r'
    BLOCKS.clear()
    with open(OUT + name + '_tiles.txt', 'w') as f:
        f.write('\n'.join(''.join(r) for r in tile_grid) + '\n')
