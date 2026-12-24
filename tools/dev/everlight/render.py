import os
# Renders an Everlight Falls sector plan as 24px-per-tile pixel art.
import sys, json, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
from scipy import ndimage as nd
from grid import SECT, read, near, C
import sprites as S

TS = 24
CODES = {'F': 0, 'g': 1, 'h': 2, 'i': 3, 't': 4, 'f': 5, 'p': 6, 'w': 7, 'k': 8, 'r': 9, 's': 10, 'n': 11, 'm': 12, 'd': 13, 'b': 14, '~': 15, '=': 16}
INV = {v: k for k, v in CODES.items()}
GRASSY = [1, 2, 3, 4, 5]
LEVEL = {1: 0, 4: 0, 2: 1, 5: 1, 3: 2, 11: 0, 12: 1, 10: 0}
WALK = {1, 2, 3, 4, 5, 6, 10, 11, 12, 14, 16}

def clean_grid(name):
    g = read(name)
    H, W = len(g), len(g[0])
    marks = {}
    for y in range(H):
        for x in range(W):
            if g[y][x] in ('B', 'M', 'V'):
                g[y][x] = '?'
    for _ in range(30):
        changed = False
        for y in range(H):
            for x in range(W):
                if g[y][x] != '?':
                    continue
                def first(dx, dy):
                    for k in range(1, 5):
                        xx, yy = x + dx * k, y + dy * k
                        if 0 <= xx < W and 0 <= yy < H and g[yy][xx] != '?':
                            return g[yy][xx]
                    return None
                L, R, U, D = first(-1, 0), first(1, 0), first(0, -1), first(0, 1)
                if (L == 'p' and R == 'p') or (U == 'p' and D == 'p'):
                    g[y][x] = 'p'; changed = True; continue
                from collections import Counter
                cnt = Counter()
                for dy in (-1, 0, 1):
                    for dx in (-1, 0, 1):
                        if 0 <= x + dx < W and 0 <= y + dy < H and g[y + dy][x + dx] not in ('?', 'p'):
                            cnt[g[y + dy][x + dx]] += 1
                if cnt:
                    g[y][x] = cnt.most_common(1)[0][0]; changed = True
        if not changed:
            break
    return g

def pixel_classes(name, g):
    s = SECT[name]
    W, H = s['w'] * TS, s['h'] * TS
    plan = np.array(Image.open(C + s['file']).convert('RGB'))
    ax = (s['ox'] + (np.arange(W) + 0.5) / TS * s['ts']).astype(int)
    ay = (s['oy'] + (np.arange(H) + 0.5) / TS * s['ts']).astype(int)
    sub = plan[ay][:, ax]
    flat = sub.reshape(-1, 3)
    uniq, inv = np.unique(flat, axis=0, return_inverse=True)
    lut = np.array([CODES.get(near(tuple(int(v) for v in c), s['pal']), 255) for c in uniq], np.uint8)
    cls = lut[inv.ravel()].reshape(H, W)
    tile = np.array([[CODES.get(c, 0) for c in row] for row in g], np.uint8)
    tcls = np.kron(tile, np.ones((TS, TS), np.uint8))
    # tiles that contained labels / markers / anything unknown: use the tile value
    raw = read(name)
    dirty = np.array([[c in ('?', 'B', 'M', 'V') for c in row] for row in raw])
    dirty = nd.binary_dilation(dirty, iterations=1)
    dpx = np.kron(dirty, np.ones((TS, TS), bool))
    bad = (cls == 255) | dpx
    cls[bad] = tcls[bad]
    # despeckle: majority filter removes antialias crumbs, keeps 45-degree edges
    out = cls.copy()
    for c in np.unique(cls):
        m = cls == c
        sm = nd.uniform_filter(m.astype(float), 3)
        out[(sm > 0.55) & ~m] = c
    return out, tile

# ------------------------------------------------------------------ textures
def rng_noise(shape, scale, seed):
    r = np.random.default_rng(seed)
    small = r.random((shape[0] // scale + 2, shape[1] // scale + 2))
    sm = nd.zoom(small, scale, order=1)[:shape[0], :shape[1]]
    return sm

def blocky(shape, block, seed):
    r = np.random.default_rng(seed)
    small = r.random((shape[0] // block + 1, shape[1] // block + 1))
    return np.kron(small, np.ones((block, block)))[:shape[0], :shape[1]]

MAT = {
    1: [(64, 112, 52), (86, 136, 58), (104, 152, 64), (134, 176, 78)],     # grass L0 (commons)
    2: [(76, 120, 54), (98, 144, 60), (118, 160, 68), (148, 184, 84)],     # grass L1
    3: [(88, 128, 58), (112, 152, 64), (132, 168, 74), (162, 192, 90)],    # grass L2
    4: [(52, 98, 50), (70, 120, 56), (88, 138, 62), (116, 160, 72)],       # timber grass
    5: [(76, 122, 52), (98, 146, 60), (116, 160, 66), (148, 184, 82)],     # flower hill
    6: [(118, 80, 52), (150, 106, 66), (174, 128, 80), (198, 154, 102)],   # path
    7: [(34, 72, 98), (46, 96, 122), (60, 122, 144), (120, 184, 194)],     # water
    9: [(74, 72, 78), (96, 94, 96), (118, 114, 112), (146, 140, 132)],     # high rock
    10: [(44, 50, 64), (56, 62, 78), (66, 72, 90), (88, 96, 114)],        # ravine stone
    11: [(42, 46, 62), (54, 58, 76), (66, 70, 88), (88, 92, 112)],         # night ground
    12: [(58, 54, 74), (72, 68, 90), (86, 82, 104), (110, 106, 130)],     # warden stone
    13: [(14, 18, 28), (20, 26, 38), (28, 34, 48), (40, 48, 66)],          # hollow
    0: [(22, 40, 32), (28, 50, 38), (34, 60, 44), (44, 74, 52)],           # forest floor
}
CLIFF = [(36, 32, 40), (58, 54, 64), (80, 76, 86), (104, 100, 108), (132, 128, 132)]
NIGHT_CLIFF = [(22, 22, 34), (40, 40, 56), (58, 58, 76), (78, 78, 96), (100, 100, 118)]

def marks(shape, spacing, seed):
    """Jittered grid of mark positions (y, x) arrays."""
    H, W = shape
    r = np.random.default_rng(seed)
    gy, gx = np.mgrid[0:H:spacing, 0:W:spacing]
    gy = gy + r.integers(0, spacing, gy.shape); gx = gx + r.integers(0, spacing, gx.shape)
    gx = gx + ((gy // spacing) % 2) * (spacing // 2)
    ok = (gy < H - 3) & (gx < W - 3) & (gy > 1) & (gx > 1)
    return gy[ok], gx[ok]

def stamp(img, m, ys, xs, pts, col):
    col = np.array(col, np.uint8)
    for dy, dx in pts:
        yy, xx = ys + dy, xs + dx
        ok = (yy >= 0) & (yy < img.shape[0]) & (xx >= 0) & (xx < img.shape[1])
        yy, xx = yy[ok], xx[ok]
        sel = m[yy, xx]
        img[yy[sel], xx[sel]] = col

BLADE_D = [(0, 0), (1, 0), (-1, -1), (0, 1)]          # small dark V
BLADE_L = [(-1, 0), (-2, 0), (-2, -1)]                # its lit west side

def paint_ground(cls, seed, night=False):
    H, W = cls.shape
    img = np.zeros((H, W, 3), np.uint8)
    big = rng_noise((H, W), 28, seed + 2)
    mid = rng_noise((H, W), 9, seed + 4)
    for c, pal in MAT.items():
        m = cls == c
        if not m.any():
            continue
        p = np.array(pal, np.int16)
        layer = np.empty((H, W, 3), np.int16); layer[:] = p[2]
        if c == 7:
            # calm water: long horizontal swells
            sw = nd.zoom(np.random.default_rng(seed + 7).random((H // 10 + 2, W // 40 + 2)), (10, 40), order=1)[:H, :W]
            layer[sw < 0.38] = (p[1] + p[2]) // 2
            layer[sw < 0.22] = p[1]
        elif c == 13:
            layer[:] = p[1]; layer[mid > 0.62] = p[2]
        else:
            # gentle large-scale tone drift (two close tones, dithered border)
            yy, xx = np.mgrid[0:H, 0:W]
            dith = ((yy + xx) % 2 == 0)
            soft = (p[2] * 3 + p[1]) // 4
            layer[(big < 0.40) | ((big < 0.45) & dith)] = soft
            layer[(big > 0.68) | ((big > 0.63) & dith)] = (p[2] * 3 + p[3]) // 4
        layer = np.clip(layer, 0, 255).astype(np.uint8)
        img[m] = layer[m]
        if c in (1, 2, 3, 4, 5, 0, 11, 12):
            ys, xs = marks((H, W), 7 if c != 0 else 9, seed + c)
            stamp(img, m, ys, xs, BLADE_D, p[1] if c != 0 else p[0])
            stamp(img, m, ys, xs, BLADE_L, p[3] if c != 0 else p[2])
            ys, xs = marks((H, W), 13, seed + c + 50)
            stamp(img, m, ys, xs, [(0, 0), (0, 1), (1, 1)], p[0])
        elif c in (6, 9, 10):
            ys, xs = marks((H, W), 9, seed + c)
            stamp(img, m, ys, xs, [(0, 0), (0, 1)], p[3])
            stamp(img, m, ys, xs, [(1, 0), (1, 1), (0, 2), (1, 2)], p[1])
            ys, xs = marks((H, W), 15, seed + c + 50)
            stamp(img, m, ys, xs, [(0, 0), (0, 1), (1, 0)], p[0])
    return img

def shift(a, dy, dx, fill=0):
    out = np.full_like(a, fill)
    H, W = a.shape[:2]
    ys = slice(max(-dy, 0), H - max(dy, 0)); yd = slice(max(dy, 0), H - max(-dy, 0))
    xs = slice(max(-dx, 0), W - max(dx, 0)); xd = slice(max(dx, 0), W - max(-dx, 0))
    out[yd, xd] = a[ys, xs]
    return out

def edges(img, cls, seed, night=False):
    H, W = cls.shape
    r = np.random.default_rng(seed)
    path = cls == 6
    grass = np.isin(cls, GRASSY + [10, 11, 12])
    # path rim: darker 1px where path meets grass, with grass tufts poking in
    near_g = path & (shift(grass, 1, 0) | shift(grass, -1, 0) | shift(grass, 0, 1) | shift(grass, 0, -1))
    img[near_g] = np.array(MAT[6][0])
    jag = near_g & (r.random((H, W)) < 0.35)
    # grass overhang into the path (pick colour of adjacent grass)
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        src = shift(img, dy, dx)
        g2 = shift(grass, dy, dx)
        mm = jag & g2
        img[mm] = src[mm]
    # second rim inside path, lighter
    p2 = path & ~near_g & (shift(near_g, 1, 0) | shift(near_g, -1, 0) | shift(near_g, 0, 1) | shift(near_g, 0, -1))
    img[p2] = np.array(MAT[6][1])
    p3 = path & ~near_g & ~p2 & (shift(p2, 1, 0) | shift(p2, 0, 1))
    img[p3] = ((img[p3].astype(int) * 9) // 10).astype(np.uint8)

    # terrace level steps without a cliff face: dark line on the lower side, light on upper
    lv = np.full((H, W), -1, int)
    for c, l in LEVEL.items():
        lv[cls == c] = l
    meadow = np.isin(cls, GRASSY)                # the kinds of grass are one meadow: no seam between them
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        nb = shift(lv, dy, dx, -1)
        low = (lv >= 0) & (nb > lv) & ~meadow
        img[low] = (img[low] * 0.62).astype(np.uint8)

    # water edges
    water = (cls == 7) | (cls == 15)
    land = ~water & (cls != 14)
    # bank under land on the north side of water: earthy face 4px
    bank = np.zeros_like(water)
    for k in range(1, 5):
        bank |= water & shift(land, k, 0)
    img[bank] = np.array((70, 58, 48) if not night else (40, 40, 52))
    bank2 = water & shift(bank, 1, 0) & ~bank
    img[bank2] = np.array(MAT[7][0])
    foam = water & ~bank & (shift(land, 0, 1) | shift(land, 0, -1) | shift(land, -1, 0) | shift(bank, 1, 0))
    img[foam] = np.array((178, 222, 222))
    # ripple dashes
    rp = water & ~bank & ~foam
    yy, xx = np.mgrid[0:H, 0:W]
    dash = ((xx + (yy // 6) * 7) % 23 < 5) & (yy % 6 == 0)
    dashn = rng_noise((H, W), 12, seed + 9) > 0.55
    img[rp & dash & dashn] = np.array(MAT[7][3])
    deep = rp & (nd.distance_transform_cdt(~land, metric='chessboard') > 30)
    img[deep & ~(dash & dashn)] = (img[deep & ~(dash & dashn)] * 0.85).astype(np.uint8)

    # cliff faces
    pal = np.array(NIGHT_CLIFF if night else CLIFF)
    k = cls == 8
    if k.any():
        col = (xx // 6 + (r.integers(0, 3, size=(1, W)) * 0)) % 2
        jit = blocky((H, W), 6, seed + 3)
        face = np.where(col[..., None] == 0, pal[2], pal[3]).astype(np.uint8)
        face[(xx % 6 == 0)] = pal[1]
        face[(xx % 6 == 1)] = pal[4]
        crack = ((yy + (xx // 6) * 7) % 19 == 0)
        face[crack] = pal[1]
        face[jit < 0.12] = pal[1]
        img[k] = face[k]
        # top lip: grass overhang 3px with moss drips
        above_ok = ~k & (cls != 0)
        top = k & shift(above_ok, 1, 0)
        for d_ in range(1, 4):
            top |= k & shift(top, 1, 0) & (r.random((H, W)) < 0.9 if d_ < 3 else r.random((H, W)) < 0.4)
        src_above = img.copy()
        for d_ in range(1, 4):
            src_above = np.where(top[..., None] & ~shift(top, 1, 0)[..., None], shift(img, 1, 0), src_above)
        lipc = np.array((86, 128, 58) if not night else (60, 74, 92))
        img[top] = lipc
        lip_hi = k & shift(above_ok, 1, 0)
        img[lip_hi] = np.array((128, 170, 76) if not night else (88, 100, 120))
        under = k & shift(top, 1, 0) & ~top
        img[under] = pal[0]
        # moss drips under the lip
        dr = under & (r.random((H, W)) < 0.18)
        for d_ in range(0, 4):
            dd = shift(dr, d_, 0) & k & ~top
            img[dd] = np.array((70, 110, 52) if not night else (54, 70, 88))
        # darker toward the foot of the face
        dist = nd.distance_transform_cdt(k, metric='taxicab')
        lowband = k & ~top & (shift(~k, -1, 0) | shift(~k, -2, 0) | shift(~k, -3, 0) | shift(~k, -4, 0) | shift(~k, -5, 0) | shift(~k, -6, 0))
        img[lowband] = (img[lowband] * 0.8).astype(np.uint8)
        # bottom: shadow inside face
        bot = k & shift(~k, -1, 0)
        img[bot] = pal[0]
        # cast shadow on ground below cliffs
        sh = ~k & ~water & (shift(k, 1, 0) | shift(k, 2, 0) | shift(k, 3, 0))
        img[sh] = (img[sh] * 0.7).astype(np.uint8)
    # hollows: a rock face drops from the north rim, then depth fades to black with mist
    hol = cls == 13
    if hol.any():
        top_rim = hol & shift(~hol, 1, 0)
        depth = np.zeros((H, W), int); cur = top_rim.copy(); dd = 0
        face = np.zeros((H, W), bool)
        for dd in range(36):
            face |= cur
            cur = shift(cur, 1, 0) & hol
        fp = np.array(NIGHT_CLIFF)
        fc = np.where(((xx // 6) % 2 == 0)[..., None], fp[2], fp[3]).astype(np.uint8)
        fc[xx % 6 == 0] = fp[1]; fc[xx % 6 == 1] = fp[4]
        fc[((yy + (xx // 6) * 7) % 19 == 0)] = fp[1]
        img[face] = fc[face]
        # face darkens with depth
        dist = nd.distance_transform_cdt(~top_rim, metric='taxicab')
        dark = face & (dist > 14)
        img[dark] = (img[dark] * 0.7).astype(np.uint8)
        dark = face & (dist > 26)
        img[dark] = (img[dark] * 0.7).astype(np.uint8)
        img[hol & shift(~hol, 1, 0)] = np.array((90, 100, 124))
        # mist bands across the floor
        floor = hol & ~face
        mist = floor & ((yy // 3) % 5 == 0) & (rng_noise((H, W), 24, seed + 77) > 0.55)
        img[mist] = np.array((40, 52, 72))
        # side and south rims: thin lip
        lip = hol & (shift(~hol, 0, 1) | shift(~hol, 0, -1) | shift(~hol, -1, 0))
        img[lip & ~face] = np.array((24, 28, 40))
    # forest edge shadow on open ground (canopy shadow)
    f = cls == 0
    sh = ~f & ~water & (shift(f, 1, 0) | shift(f, 2, 0) | shift(f, 0, 1) | shift(f, 0, -1))
    img[sh] = (img[sh] * 0.78).astype(np.uint8)
    return img

def bridges(img, cls):
    b = cls == 14
    lab, n = nd.label(b)
    for sl in nd.find_objects(lab):
        ys, xs = sl
        h, w = ys.stop - ys.start, xs.stop - xs.start
        sub = img[sl]
        yy, xx = np.mgrid[0:h, 0:w]
        horiz = w >= h  # travel east-west -> boards run north-south
        base = np.array((160, 112, 70), np.uint8)
        b2 = np.array((134, 90, 56), np.uint8)
        b3 = np.array((188, 140, 92), np.uint8)
        seam = (xx % 6 == 0) if horiz else (yy % 6 == 0)
        hi = (xx % 6 == 1) if horiz else (yy % 6 == 1)
        sub[:] = base; sub[hi] = b3; sub[seam] = b2
        rail = np.array((96, 60, 38), np.uint8)
        if horiz:
            sub[:3] = rail; sub[1, :] = (130, 84, 50); sub[-3:] = rail; sub[-1:] = (60, 38, 26)
            for px in range(0, w, 12):
                sub[:5, px:px + 3] = (70, 44, 28)
        else:
            sub[:, :3] = rail; sub[:, -3:] = rail; sub[:, -1:] = (60, 38, 26)
            for py in range(0, h, 12):
                sub[py:py + 3, :5] = (70, 44, 28); sub[py:py + 3, -5:] = (70, 44, 28)
        img[sl][lab[sl] > 0] = sub[lab[sl] > 0]
    return img

def stairs(img, boxes):
    for (x0, y0, x1, y1) in boxes:
        X0, Y0, X1, Y1 = int(x0 * TS), int(y0 * TS), int(x1 * TS), int(y1 * TS)
        sub = img[Y0:Y1, X0:X1]
        h, w = sub.shape[:2]
        sub[:] = (150, 104, 64)
        for y in range(0, h, 6):
            sub[y:y + 1] = (196, 150, 100)
            sub[y + 4:y + 6] = (100, 66, 42)
        sub[:, :3] = (90, 86, 92); sub[:, -3:] = (70, 66, 74)
    return img

def falls(img, cls, seed):
    m = cls == 15
    if not m.any():
        return img
    H, W = cls.shape
    yy, xx = np.mgrid[0:H, 0:W]
    r = np.random.default_rng(seed)
    off = r.integers(0, 12, size=W)
    streak = ((yy + off[None, :]) % 12 < 6)
    col = np.where(streak[..., None], np.array((200, 236, 240)), np.array((120, 186, 204))).astype(np.uint8)
    col[(xx % 4 == 0)] = (90, 160, 186)
    img[m] = col[m]
    # foam where falls meet water
    foam = (cls == 7) & (shift(m, 1, 0) | shift(m, 2, 0) | shift(m, 4, 0) | shift(m, 3, 1) | shift(m, 3, -1))
    img[foam] = (232, 246, 246)
    return img

# ------------------------------------------------------------------ objects
class Layer:
    def __init__(self):
        self.items = []  # (sort_y, x, y, sprite)
    def add(self, spr, foot_x, foot_y, sort=None):
        """Place sprite so its bottom-centre sits at (foot_x, foot_y)."""
        x = int(foot_x - spr.width // 2); y = int(foot_y - spr.height)
        self.items.append((foot_y if sort is None else sort, x, y, spr))
    def draw(self, canvas):
        for _, x, y, s in sorted(self.items, key=lambda t: t[0]):
            canvas.alpha_composite(s, (max(x, 0), max(y, 0)), (max(-x, 0), max(-y, 0)))

def forest(layer, cls, seed, night=False, hide=None, night_mix=None):
    H, W = cls.shape
    r = random.Random(seed)
    pals = [S.NIGHT_PINE] if night else [S.PINE, S.PINE_WARM, S.NIGHT_PINE]
    cache = {}
    # depth in the forest (29 Nov): trees deeper in from the edge are darker, and each one a touch lighter or
    # darker than its neighbours, so the mass reads as layers of crowns rather than one flat pattern
    from scipy import ndimage as _nd
    deep = _nd.distance_transform_edt(cls == 0)
    def tree(v):
        if v not in cache:
            w, h, p, sd, dk = v
            base = tree((w, h, p, sd, 0)) if dk else None
            if base is not None:
                a = np.array(base).astype(np.float32)
                f = 1.0 - 0.07 * dk
                a[..., :3] *= np.array([f, f, f * 0.96 + 0.04])
                cache[v] = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
                return cache[v]
            # 29 Nov: volumetric trees (trees2.py); most are firs, some broadleaves near the forest's edge
            import trees2 as T2
            kind = 2 if pals[p] is S.NIGHT_PINE else (1 if pals[p] is S.PINE_WARM else 0)
            cache[v] = (T2.round_tree if sd >= 2 else T2.conifer)(w, h, kind, seed=sd)
        return cache[v]
    step = 18
    f = cls == 0
    # 3 Dec: no crown over a path, bridge or stair. Zachary found the trails out of the village "in weird spots and
    # glitched": they ran on under the trees, so you walked into the canopy and out of sight. A tree whose crown
    # would cover any path pixel isn't planted, so each trail reads as a gap through the forest.
    way = np.isin(cls, (6, 14, 16)).astype(np.int32)
    acc = np.pad(way.cumsum(0).cumsum(1), ((1, 0), (1, 0)))
    def covers_way(x, y, w, h):
        x0, x1 = max(0, x - w // 2 + 4), min(W, x + w // 2 - 4)
        y0, y1 = max(0, y - int(h * 0.9)), min(H, y + 6)
        if x1 <= x0 or y1 <= y0:
            return False
        return acc[y1, x1] - acc[y0, x1] - acc[y1, x0] + acc[y0, x0] > 0
    nfield = rng_noise((H, W), 96, seed + 31) if night_mix is not None else None
    for gy in range(0, H + 40, step):
        for gx in range(0, W + 24, step - 2):
            x = gx + r.randint(-6, 6) + (step // 2 if (gy // step) % 2 else 0)
            y = gy + r.randint(-5, 5)
            if not (0 <= x < W and 0 <= y < H) or not f[y, x]:
                continue
            # depth from the forest edge -> bigger trees deeper in
            size = r.choice([(50, 80), (46, 74), (40, 64), (52, 84), (36, 58)])
            if covers_way(x, y + 3, size[0], size[1]):
                continue
            if night_mix is not None:
                pi = 2 if nfield[min(y, H - 1), min(x, W - 1)] * 0.5 + 0.25 < night_mix(x) else r.randrange(2)
            else:
                pi = 0 if night else r.randrange(2)
            dk = int(min(4, deep[min(y, H - 1), min(x, W - 1)] / 30.0)) + r.choice((0, 0, 1))
            v = (size[0], size[1], pi, r.randrange(7), min(5, dk))
            layer.add(tree(v), x, y + 3)

def scatter(layer, cls, mask_classes, n_per_tile, make, seed, avoid=None):
    H, W = cls.shape
    r = random.Random(seed)
    m = np.isin(cls, mask_classes)
    if avoid is not None:
        m &= ~avoid
    ys, xs = np.nonzero(m[::TS // 2, ::TS // 2])
    count = int(len(ys) * n_per_tile / 4)
    for _ in range(count):
        i = r.randrange(len(ys))
        x = xs[i] * (TS // 2) + r.randint(0, TS // 2 - 1); y = ys[i] * (TS // 2) + r.randint(0, TS // 2 - 1)
        if 0 <= x < W and 0 <= y < H and m[y, x]:
            spr = make(r)
            # keep the whole footprint on allowed ground
            x0, x1 = max(0, x - spr.width // 2), min(W - 1, x + spr.width // 2)
            if m[y, x0] and m[y, x1]:
                layer.add(spr, x, y)

def decals(canvas, cls, mask_classes, density, stamps, seed, avoid=None):
    H, W = cls.shape
    r = random.Random(seed)
    m = np.isin(cls, mask_classes)
    if avoid is not None:
        m &= ~avoid
    n = int(m.sum() * density)
    ys, xs = np.nonzero(m)
    if len(ys) == 0:
        return
    for _ in range(n):
        i = r.randrange(len(ys))
        st = r.choice(stamps)
        canvas.alpha_composite(st, (max(0, int(xs[i]) - st.width // 2), max(0, int(ys[i]) - st.height)))


def add_lights(canvas, lights):
    """Additive pixel-art light pools: lights = [(x, y, radius, (r,g,b), strength)]."""
    arr = np.array(canvas).astype(np.int32)
    H, W = arr.shape[:2]
    for (x, y, rad, col, st) in lights:
        x0, x1 = max(0, x - rad), min(W, x + rad + 1); y0, y1 = max(0, y - rad), min(H, y + rad + 1)
        yy, xx = np.mgrid[y0:y1, x0:x1]
        dx, dy = np.abs(xx - x), np.abs(yy - y)
        dist = np.maximum(dx, dy) * 0.6 + (dx + dy) * 0.4 / 1.0
        a = np.clip(1 - dist / rad, 0, 1) ** 1.6
        a = np.floor(a * 4) / 4 * st  # banded rings
        arr[y0:y1, x0:x1, :3] += (a[..., None] * np.array(col)).astype(np.int32)
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
