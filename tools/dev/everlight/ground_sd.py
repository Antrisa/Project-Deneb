# Stardew-style ground pass: hue-shifted ground, sunken paths with shaded pebbles, deep water with
# a shaded bank and sparkles, cliffs built from chunky lit rock blocks, drop shadows under sprites.
# Importing this patches render.py in place.
import numpy as np
from PIL import Image
from scipy import ndimage as nd
import render as R
from render import shift, rng_noise, marks, stamp

# hue-shifted ramps [dark, shade, base, light] (shadows cooler/bluer, lights warmer/yellower)
R.MAT.update({
    1: [(40, 104, 74), (72, 136, 64), (100, 160, 64), (146, 192, 78)],
    2: [(48, 112, 74), (84, 146, 66), (114, 170, 68), (160, 200, 84)],
    3: [(56, 118, 76), (96, 156, 68), (128, 178, 72), (176, 208, 92)],
    4: [(30, 88, 70), (56, 118, 62), (80, 140, 62), (122, 172, 74)],
    5: [(52, 112, 72), (88, 148, 64), (116, 168, 66), (164, 200, 84)],
    6: [(112, 64, 52), (156, 98, 62), (190, 128, 76), (222, 168, 104)],
    9: [(70, 66, 82), (100, 94, 104), (128, 120, 122), (166, 156, 146)],
    0: [(14, 34, 34), (20, 46, 40), (28, 58, 46), (40, 74, 54)],
})
NIGHT_GROUND = {11: [(26, 32, 52), (38, 46, 68), (50, 58, 82), (74, 84, 110)],
                12: [(46, 38, 72), (62, 54, 92), (80, 72, 112), (110, 104, 144)],
                10: [(30, 34, 58), (42, 48, 74), (56, 62, 90), (82, 90, 120)]}
R.MAT.update(NIGHT_GROUND)

CLIFF_D = [(28, 24, 40), (64, 56, 78), (98, 90, 104), (136, 126, 128), (178, 168, 156)]
CLIFF_N = [(12, 12, 26), (34, 34, 58), (54, 56, 84), (78, 82, 112), (110, 116, 146)]
WATER = dict(shadow=(30, 66, 116), deep=(42, 96, 158), mid=(56, 128, 184), shallow=(84, 166, 204),
             line=(150, 214, 234), spark=(214, 244, 255))
BANK = [(52, 34, 30), (96, 62, 44), (134, 92, 58), (172, 126, 80)]

_old_paint = R.paint_ground
_old_edges = R.edges

def paint_ground(cls, seed, night=False):
    img = _old_paint(cls, seed, night)
    H, W = cls.shape
    # shaded pebbles on paths and rock: light top-left, dark bottom-right, cast shadow
    for c in (6, 9, 10, 11, 12):
        m = cls == c
        if not m.any():
            continue
        p = R.MAT[c]
        ys, xs = marks((H, W), 11 if c == 6 else 14, seed + 300 + c)
        stamp(img, m, ys, xs, [(0, 0)], p[3]); stamp(img, m, ys, xs, [(0, 1), (1, 0)], p[2])
        stamp(img, m, ys, xs, [(1, 1)], p[1]); stamp(img, m, ys, xs, [(1, 2), (2, 1), (2, 2)], p[0])
    # leafy highlight clusters on grass (warm tips catching the light)
    for c in (1, 2, 3, 4, 5):
        m = cls == c
        if not m.any():
            continue
        p = R.MAT[c]
        ys, xs = marks((H, W), 10, seed + 400 + c)
        stamp(img, m, ys, xs, [(0, 0), (-1, 1), (0, 2)], p[3]); stamp(img, m, ys, xs, [(1, 1)], p[0])
    return img

CLIFF_D = [(44, 30, 36), (90, 66, 62), (126, 100, 86), (164, 136, 110), (200, 176, 142)]
CLIFF_N = [(12, 12, 26), (34, 34, 58), (54, 56, 84), (78, 82, 112), (110, 116, 146)]

def _cliff_blocks(img, k, night, seed, H, W):
    """Irregular boulder courses: variable row heights, wide blocks, each shaded top-left lit /
    bottom-right shade with a dark crevice and a chamfered corner; a few mossy tops."""
    pal = np.array(CLIFF_N if night else CLIFF_D)
    rng = np.random.default_rng(seed + 11)
    heights = rng.integers(9, 15, size=H // 9 + 4)
    starts = np.concatenate([[0], np.cumsum(heights)])
    yy, xx = np.mgrid[0:H, 0:W]
    rr = np.searchsorted(starts, yy, side='right') - 1
    ly = yy - starts[rr]; bh = heights[rr]
    nrow = len(heights)
    # each row: random block widths laid out along x
    bid = np.zeros((H, W), np.int32); lx = np.zeros((H, W), np.int32); bw = np.zeros((H, W), np.int32)
    xs = np.arange(W)
    for r in range(nrow):
        rows = (rr == r)
        if not rows.any():
            continue
        ws = rng.integers(14, 30, size=W // 14 + 3)
        edges_ = np.concatenate([[-rng.integers(0, 14)], np.cumsum(ws) - rng.integers(0, 14)])
        idx = np.searchsorted(edges_, xs, side='right') - 1
        lxr = xs - edges_[idx]; bwr = ws[np.clip(idx, 0, len(ws) - 1)]
        ys_ = np.nonzero(rows.any(1))[0]
        bid[ys_] = idx[None, :] + r * 1000; lx[ys_] = lxr[None, :]; bw[ys_] = bwr[None, :]
    tone = np.full((H, W), 2)
    tone[(ly <= 1)] = 3
    tone[(ly == 0) & (lx > 2) & (lx < bw - 3)] = 4
    tone[(lx <= 2) & (ly > 1)] = 3
    tone[(ly >= bh - 3)] = 1
    tone[(lx >= bw - 3) & (ly > 0)] = 1
    tone[(lx == 0) | (ly == bh - 1)] = 0
    tone[(lx <= 1) & (ly <= 1)] = 0
    tone[(lx >= bw - 2) & (ly >= bh - 2)] = 0
    face = pal[tone].astype(np.int16)
    tint = rng.integers(-12, 13, size=nrow * 1000 + 1000)
    t = tint[np.clip(bid, 0, len(tint) - 1)]
    face += (t[..., None] * np.array([1.0, 0.7, 0.2])).astype(np.int16)
    # cracks inside some blocks
    crack = ((lx - ly * 2) % 23 == 0) & (ly > 2) & (ly < bh - 3) & ((bid % 3) == 0)
    face[crack] = pal[1]
    if not night:  # moss caps on some blocks
        moss = (ly == 0) & ((bid % 4) == 1) & (lx > 2) & (lx < bw - 4)
        face[moss] = (96, 150, 64)
        face[(ly == 1) & ((bid % 4) == 1) & (lx > 4) & (lx < bw - 6) & (lx % 3 == 0)] = (70, 120, 56)
    below = np.zeros_like(k)
    for d in range(1, 10):
        below |= k & shift(~k, -d, 0)
    face[below] = (face[below] * np.array([0.72, 0.72, 0.84])).astype(np.int16)
    face = np.clip(face, 0, 255).astype(np.uint8)
    img[k] = face[k]

def edges(img, cls, seed, night=False):
    img = _old_edges(img, cls, seed, night)
    H, W = cls.shape
    rnd = np.random.default_rng(seed + 5)
    water = (cls == 7) | (cls == 15)
    land = ~water & (cls != 14)
    grass = np.isin(cls, [1, 2, 3, 4, 5, 10, 11, 12])
    path = cls == 6

    # ---- paths sit below the grass: shadow under the lip on the north/west, lit rim south/east
    gu = shift(grass, 1, 0) | shift(grass, 2, 0) | shift(grass, 0, 1)
    gd = shift(grass, -1, 0) | shift(grass, 0, -1)
    p = np.array(R.MAT[6])
    sh = path & gu
    img[sh] = (img[sh] * np.array([0.72, 0.68, 0.78])).astype(np.uint8)
    lit = path & gd & ~sh
    img[lit] = p[3]
    # grass lip over the path: a bright top-edge row on the grass side
    lip = grass & (shift(path, -1, 0))
    img[lip] = np.clip(img[lip].astype(int) + np.array([30, 26, 6]), 0, 255).astype(np.uint8)

    # ---- water: depth bands, bank face on the north shore, light line elsewhere, sparkles
    k = cls == 8
    if water.any():
        dist = nd.distance_transform_cdt(water & (cls != 15), metric='chessboard')
        wm = (cls == 7)
        col = np.zeros((H, W, 3), np.uint8)
        col[:] = WATER['deep']
        col[dist < 22] = WATER['mid']
        col[dist < 7] = WATER['shallow']
        # long swells
        sw = nd.zoom(rnd.random((H // 8 + 2, W // 36 + 2)), (8, 36), order=1)[:H, :W]
        yy, xx = np.mgrid[0:H, 0:W]
        swell = (sw < 0.3) & (dist >= 7)
        col[swell] = (col[swell] * 0.88).astype(np.uint8)
        img[wm] = col[wm]
        # bank face where land is just north of water: 5px of shaded earth, then cast shadow
        bank = np.zeros_like(water)
        for d in range(1, 6):
            bank |= wm & shift(land & ~k, d, 0)
        bd = nd.distance_transform_cdt(~shift(land & ~k, 1, 0) | ~wm, metric='taxicab')
        bankc = np.zeros((H, W, 3), np.uint8)
        bankc[:] = BANK[2]
        top = bank & shift(land, 1, 0)
        img[bank] = BANK[1]
        img[bank & (shift(land, 1, 0) | shift(land, 2, 0))] = BANK[2]
        img[top] = BANK[3]
        bmid = bank & ((xx % 9) == 0) & ~top
        img[bmid] = BANK[0]
        under = wm & ~bank & (shift(bank, 1, 0) | shift(bank, 2, 0) | shift(bank, 3, 0))
        img[under] = WATER['shadow']
        # cliffs straight into water also cast shadow
        uc = wm & ~bank & (shift(k, 1, 0) | shift(k, 2, 0) | shift(k, 3, 0) | shift(k, 4, 0))
        img[uc] = WATER['shadow']
        # light line along the other shores
        ln = wm & ~bank & ~under & (shift(land, 0, 1) | shift(land, 0, -1) | shift(land, -1, 0))
        img[ln] = WATER['line']
        # sparkles: short bright dashes with a white core
        ys, xs = marks((H, W), 26, seed + 600)
        ok = wm[ys, xs] & (dist[ys, xs] > 4)
        ys, xs = ys[ok], xs[ok]
        for dx in (-2, -1, 0, 1, 2):
            xx2 = np.clip(xs + dx, 0, W - 1)
            img[ys, xx2] = WATER['line']
        img[ys, xs] = WATER['spark']
        img[np.clip(ys - 1, 0, H - 1), xs] = WATER['line']

    # ---- cliffs: chunky lit blocks, grass lip with hanging tufts, contact shadow at the foot
    if k.any():
        _cliff_blocks(img, k, night, seed, H, W)
        above = ~k & (cls != 0) & ~water
        top = k & shift(above, 1, 0)
        lipm = top.copy()
        drip = rnd.random((H, W))
        for d in range(1, 4):
            lipm |= k & shift(lipm, 1, 0) & ((drip < 0.92) if d < 3 else (drip < 0.35))
        g = np.array(R.MAT[1] if not night else R.MAT[11])
        img[lipm] = g[1]
        img[lipm & shift(top, 1, 0)] = g[2]
        img[top] = g[3]
        # bright rim on the plateau just above the drop
        rim = above & shift(top, -1, 0)
        img[rim] = np.clip(img[rim].astype(int) + np.array([34, 28, 8]), 0, 255).astype(np.uint8)
        hang = k & shift(lipm, 1, 0) & ~lipm
        img[hang] = (np.array(CLIFF_N if night else CLIFF_D)[0])
        tuft = hang & (drip < 0.3)
        for d in range(0, 4):
            t = shift(tuft, d, 0) & k & ~lipm
            img[t] = g[1] if d < 3 else g[0]
        foot = ~k & ~water & (shift(k, 1, 0) | shift(k, 2, 0) | shift(k, 3, 0) | shift(k, 4, 0))
        img[foot] = (img[foot] * np.array([0.62, 0.62, 0.74])).astype(np.uint8)

    # ---- ravine walls: the same boulder courses, fading into the dark
    hol = cls == 13
    if hol.any():
        top_rim = hol & shift(~hol, 1, 0)
        face = np.zeros_like(hol); cur = top_rim.copy()
        for _ in range(36):
            face |= cur; cur = shift(cur, 1, 0) & hol
        tmp = img.copy()
        _cliff_blocks(tmp, face, True, seed + 3, H, W)
        dd = np.zeros((H, W), int); cur = top_rim.copy()
        for d in range(36):
            dd[cur] = d; cur = shift(cur, 1, 0) & hol
        fac = np.clip(1.0 - dd / 40.0, 0.25, 1.0)[..., None]
        img[face] = (tmp[face] * fac[face]).astype(np.uint8)
        img[top_rim] = (96, 108, 136)
    # ---- soft contact shade along forest edges (canopy over the grass)
    f = cls == 0
    for d, fac in ((1, 0.7), (2, 0.8), (3, 0.88)):
        m = ~f & ~water & shift(f, d, 0) & ~shift(f, d - 1, 0) if d > 1 else ~f & ~water & shift(f, 1, 0)
        img[m] = (img[m] * np.array([fac, fac, fac + 0.06])).clip(0, 255).astype(np.uint8)
    return img

R.paint_ground = paint_ground
R.edges = edges

# ---- drop shadows: every sprite gets an octagonal shadow at its foot, pushed east (light from the west)
PLAYER_H = 48           # a character is 48 art pixels tall (24 x 48)

class Layer(R.Layer):
    def add(self, spr, foot_x, foot_y, sort=None, shadow=True):
        super().add(spr, foot_x, foot_y, sort)
        self.items[-1] = self.items[-1] + (shadow, foot_x, foot_y)
    def draw(self, canvas):
        arr = np.array(canvas)
        H, W = arr.shape[:2]
        m = np.zeros((H, W), bool)
        for it in self.items:
            if len(it) < 7 or not it[4]:
                continue
            spr = it[3]; fy = int(it[6])
            alpha = np.array(spr)[..., 3] > 0
            # Only what touches the ground: a trunk or a post, not the full width of the crown or the lantern above it.
            rows = np.nonzero(alpha.any(1))[0]
            base = alpha[max(0, rows.max() - 5):rows.max() + 1] if len(rows) else alpha
            cols = np.nonzero(base.any(0))[0]
            # Posts that stand well apart (a washing line) each get their own.
            for feet in np.split(cols, np.nonzero(np.diff(cols) > 24)[0] + 1) if len(cols) else ():
                sw = int(feet[-1] - feet[0]) + 1
                hw = max(3, int(sw * 0.52)); hh = max(2, min(hw // 2, 9))
                cx = int(it[1]) + int(feet[0] + feet[-1]) // 2 + max(1, min(hw // 4, 6))
                for dy in range(-hh, hh + 1):
                    inset = max(0, abs(dy) - hh // 2)      # 45-degree corners: an octagon, not an ellipse
                    y = fy + dy - hh // 2
                    if 0 <= y < H:
                        m[y, max(0, cx - hw + inset):max(0, min(W, cx + hw - inset + 1))] = True
        arr[m, :3] = (arr[m, :3] * np.array([0.64, 0.64, 0.76])).astype(np.uint8)
        canvas.paste(Image.fromarray(arr))
        # Everything is drawn on the floor picture. The parts of each sprite more than PLAYER_H above its base also go
        # on the top layer (drawn in front of characters), so you walk behind trees and roofs but in front of their
        # bases; a nearer sprite's lower part clears the top layer of anything it covers.
        H_, W_ = arr.shape[:2]
        top = np.zeros((H_, W_, 4), np.uint8)
        for it in sorted(self.items, key=lambda t: t[0]):
            _, x, y, spr = it[0], it[1], it[2], it[3]
            canvas.alpha_composite(spr, (max(x, 0), max(y, 0)), (max(-x, 0), max(-y, 0)))
            foot = int(it[6]) if len(it) >= 7 else y + spr.height
            sa = np.array(spr)
            cut = max(0, min(spr.height, foot - PLAYER_H - y))
            y0c, x0c = max(0, y), max(0, x)
            y1c, x1c = min(H_, y + spr.height), min(W_, x + spr.width)
            if y1c <= y0c or x1c <= x0c:
                continue
            sub = sa[y0c - y:y1c - y, x0c - x:x1c - x]
            rows = np.arange(y0c, y1c)[:, None] - y
            upper = (rows < cut) & (sub[..., 3] > 0)
            lower = (rows >= cut) & (sub[..., 3] > 0)
            tv = top[y0c:y1c, x0c:x1c]
            tv[lower] = 0
            a = sub[..., 3:4].astype(np.float32) / 255.0
            blend = (sub[..., :3] * a + tv[..., :3] * (1 - a)).astype(np.uint8)
            tv[upper, :3] = blend[upper]
            tv[upper, 3] = np.maximum(tv[upper, 3], sub[..., 3][upper])
        self.top = Image.fromarray(top)
R.Layer = Layer
