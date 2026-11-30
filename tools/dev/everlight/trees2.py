"""Everlight's trees, redrawn with real volume (29 Nov 2026, Zachary: "no depth or shading, not stardewy").

    python3 tools/dev/everlight/trees2.py

How a tree gets its depth, Stardew-style, without circles (straight and 45-degree edges only):
  - The crown is two dozen leaf clumps (octagons). Each is shaded as a ball AND as part of the whole crown, so it
    reads as one big lit mass made of smaller lit masses: light from the low sun in the west and a little above.
  - Every clump drops a shadow on the clumps behind it before it is drawn, so they stack in layers.
  - Leaf texture: little leaf marks, lighter on lit sides and darker in the shade; a notched silhouette.
  - A warm rim of sunset light along the west edge, deep shade under the crown and on the trunk below it.
  - The trunk is a lit cylinder with bark grooves, a root flare and roots; a soft shadow lies on the ground, east.
Writes art/lunar/tree_duskwood.png and tree_nightwood.png (2 frames of 96 x 150: the tree, then its stump) and
art/farm/crops/duskwood_tree.png (5 frames of 48 x 72). The icons stay from trees.py.
"""
import os, random
import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..'))
W, H = 96, 150
LIGHT = np.array([-0.82, -0.57])            # toward the light: west and up
LIGHT = LIGHT / np.linalg.norm(LIGHT)

# ramps: [outline, deepest, shadow, mid, light, highlight, rim]
DUSK_LEAF = [(22, 30, 34), (26, 52, 48), (38, 78, 58), (60, 112, 64), (102, 146, 70), (164, 184, 88), (246, 196, 110)]
NIGHT_LEAF = [(14, 14, 34), (24, 30, 64), (36, 50, 96), (52, 78, 126), (84, 116, 160), (136, 166, 200), (196, 150, 240)]
DUSK_BARK = [(34, 18, 22), (60, 34, 32), (90, 54, 42), (124, 80, 54), (160, 112, 72), (198, 150, 98), (240, 176, 110)]
NIGHT_BARK = [(14, 12, 24), (30, 26, 44), (46, 40, 64), (66, 58, 86), (90, 80, 112), (124, 112, 146), (176, 140, 220)]
WOOD_END = [(70, 40, 26), (140, 96, 58), (180, 134, 84), (214, 172, 110), (236, 204, 146), (252, 232, 186)]
NWOOD_END = [(36, 28, 48), (90, 76, 104), (124, 110, 140), (156, 144, 172), (190, 180, 204), (220, 214, 232)]


def octo_mask(shape, cx, cy, rx, ry):
    Y, X = np.mgrid[0:shape[0], 0:shape[1]]
    dx, dy = np.abs(X - cx) / max(rx, 1), np.abs(Y - cy) / max(ry, 1)
    return (dx <= 1) & (dy <= 1) & (dx + dy <= 1.45)


def ring(m):
    out = np.zeros_like(m)
    out[1:, :] |= m[:-1, :]; out[:-1, :] |= m[1:, :]; out[:, 1:] |= m[:, :-1]; out[:, :-1] |= m[:, 1:]
    return out & ~m


def crown(tone, cx, cy, rx, ry, rnd, n=24, rmin=8, rmax=15):
    """Fill `tone` (an int array, -1 = empty) with a layered, shaded leaf crown. Returns the crown mask."""
    Hh, Ww = tone.shape
    Y, X = np.mgrid[0:Hh, 0:Ww]
    clumps = []
    # clumps on rings round the middle, so the crown is a full, even dome (no lopsided gaps)
    rings = [(0.0, 1), (0.45, 5), (0.82, 9)] if n >= 12 else [(0.0, 1), (0.6, max(3, n - 1))]
    for frac, k in rings:
        a0 = rnd.uniform(0, 6.283)
        for i in range(k):
            ang = a0 + i * 6.283 / k + rnd.uniform(-0.25, 0.25)
            r = rnd.randint(rmin, rmax)
            ox, oy = np.cos(ang) * frac, np.sin(ang) * frac
            clumps.append((cy + oy * (ry - r * 0.55), cx + ox * (rx - r * 0.6), r))
    clumps.append((cy + ry * 0.12, cx, rmax + 3))                 # a solid heart so the crown has no holes
    clumps.sort()                                                  # back (higher) clumps first
    allm = np.zeros((Hh, Ww), bool)
    for (y, x, r) in clumps:
        m = octo_mask((Hh, Ww), x, y, r, r * 0.86)
        # this clump's shadow falls on what is behind it: down and to the east (away from the light)
        sh = octo_mask((Hh, Ww), x + 2, y + 3, r, r * 0.86) & allm & ~m
        tone[sh] = np.maximum(1, tone[sh] - 2)
        # shading: the clump as a ball, and the whole crown as a ball
        nx, ny = (X - x) / r, (Y - y) / (r * 0.86)
        rr = np.clip(nx * nx + ny * ny, 0, 1)
        nz = np.sqrt(1 - rr)                                       # a ball: facing you in the middle
        local = 0.62 * (nx * LIGHT[0] + ny * LIGHT[1]) * np.sqrt(rr + 0.05) + 0.38 * nz
        gx, gy = (X - cx) / rx, (Y - cy) / ry
        whole = gx * LIGHT[0] + gy * LIGHT[1]
        v = 1.0 * local + 0.42 * whole - 0.18 * np.clip(gy, 0, 1)
        t = np.select([v > 0.62, v > 0.36, v > 0.1, v > -0.18], [5, 4, 3, 2], 1)
        # the clump's own lower-right edge, a darker seam that separates it from its neighbours
        edge = m & ~octo_mask((Hh, Ww), x - 1, y - 1, r - 1, (r - 1) * 0.86)
        t = np.where(edge & (nx * LIGHT[0] + ny * LIGHT[1] < -0.1), np.maximum(1, t - 1), t)
        tone[m] = t[m]
        allm |= m
    # leaf texture: small chevron leaves, lighter on lit ground, darker in the shade
    for _ in range(int(allm.sum() / 9)):
        x, y = rnd.randrange(Ww), rnd.randrange(Hh)
        if not (2 <= x < Ww - 2 and 2 <= y < Hh - 2) or not allm[y, x] or not allm[y + 1, x]:
            continue
        t0 = tone[y, x]
        if t0 >= 4:
            nt = 5 if rnd.random() < 0.6 else 3
        elif t0 <= 2:
            nt = max(1, t0 - 1) if rnd.random() < 0.6 else t0 + 1
        else:
            nt = t0 + (1 if rnd.random() < 0.5 else -1)
        for (dx, dy) in ((0, 0), (-1, 1), (1, 1)):
            if allm[y + dy, x + dx]:
                tone[y + dy, x + dx] = nt
    # notched silhouette: little 45-degree leaf tips sticking out, and bites taken in
    edge = ring(allm)
    ys, xs = np.nonzero(edge)
    for i in range(0, len(xs), 3):
        x, y = xs[i], ys[i]
        if rnd.random() < 0.45 and 1 <= x < Ww - 1 and 1 <= y < Hh - 1:
            gx, gy = (x - cx) / rx, (y - cy) / ry
            tone[y, x] = 4 if (gx * LIGHT[0] + gy * LIGHT[1]) > 0.3 else 2
            allm[y, x] = True
    # deep shade under the crown, where it hangs over the trunk
    for x in range(Ww):
        col = np.nonzero(allm[:, x])[0]
        if len(col):
            yb = col.max()
            for y in range(max(0, yb - 4), yb + 1):
                if allm[y, x]:
                    tone[y, x] = min(tone[y, x], 2 if y > yb - 2 else 3)
    # sunset rim: the outermost lit pixels on the west side catch the low sun
    rim = allm & ~np.roll(allm, 1, axis=1) & ~np.roll(allm, 1, axis=0)
    gx, gy = (X - cx) / rx, (Y - cy) / ry
    tone[rim & (gx < 0.1) & (gy < 0.5)] = 6
    return allm


def paint(tone, ramp, extra_alpha=None):
    img = np.zeros(tone.shape + (4,), np.uint8)
    m = tone >= 0
    R = np.array(ramp, np.uint8)
    img[m, :3] = R[np.clip(tone[m], 0, len(ramp) - 1)]
    img[m, 3] = 255
    return img


def outline(img, col):
    m = img[..., 3] > 0
    r = ring(m)
    img[r, :3] = col; img[r, 3] = 255
    return img


def trunk(tone, cx, top, base, half, rnd, flare=6):
    """A lit cylinder: tone by position across the trunk, grooves, a root flare."""
    Hh, Ww = tone.shape
    m = np.zeros((Hh, Ww), bool)
    for y in range(top, base + 1):
        f = max(0, (y - (base - 10))) / 10.0            # the flare in the last 10 rows
        w = half + int(flare * f * f)
        for x in range(cx - w, cx + w + 1):
            if 0 <= x < Ww:
                m[y, x] = True
                u = (x - (cx - w)) / max(1, 2 * w)       # 0 west .. 1 east
                t = 5 if u < 0.18 else 4 if u < 0.38 else 3 if u < 0.62 else 2 if u < 0.85 else 1
                tone[y, x] = t
    # bark grooves: long dark lines with a lit lip on their west side
    for gxo in (-half + 3, -1, half - 3):
        x = cx + gxo
        y = top + rnd.randint(0, 6)
        while y < base - 3:
            ln = rnd.randint(5, 11)
            for k in range(ln):
                yy = y + k
                xx = x + (1 if (k // 4) % 2 else 0)
                if yy < base and m[yy, xx]:
                    tone[yy, xx] = max(1, tone[yy, xx] - 2)
                    if m[yy, xx - 1]:
                        tone[yy, xx - 1] = min(5, tone[yy, xx - 1] + 1)
            y += ln + rnd.randint(2, 5)
    # roots: short 45-degree runs out from the flare
    for sx, dirx in ((cx - half - flare + 1, -1), (cx + half + flare - 1, 1), (cx - 3, -1), (cx + 4, 1)):
        for k in range(rnd.randint(3, 6)):
            x, y = sx + dirx * k, base - 1 + (k // 2)
            if 0 <= x < Ww and y < Hh:
                for yy in (y, y - 1):
                    m[yy, x] = True
                    tone[yy, x] = 4 if dirx < 0 else 2
    return m


def ground_shadow(img, cx, base, w):
    """A soft octagonal shadow on the ground, pushed east, under everything else."""
    Hh, Ww = img.shape[:2]
    sh = np.zeros_like(img)
    m = octo_mask((Hh, Ww), cx + 6, base - 1, w, 4)
    sh[m] = (10, 10, 30, 90)
    m2 = octo_mask((Hh, Ww), cx + 4, base - 1, w * 0.6, 3)
    sh[m2] = (10, 10, 30, 120)
    a = img[..., 3:4].astype(float) / 255
    out = (img[..., :3] * a + sh[..., :3] * (1 - a)).astype(np.uint8)
    alpha = np.maximum(img[..., 3], sh[..., 3])
    return np.dstack([out, alpha])


def tree(night=False, seed=3):
    rnd = random.Random(seed)
    leaf, bark = (NIGHT_LEAF, NIGHT_BARK) if night else (DUSK_LEAF, DUSK_BARK)
    cx, base = W // 2, H - 5
    tb = -np.ones((H, W), int)
    tm = trunk(tb, cx, 96, base, 7, rnd)
    for (x0, y0, dx) in ((cx - 3, 104, -1), (cx + 3, 100, 1)):          # two limbs forking up into the crown
        for k in range(18):
            x, y = x0 + dx * (k // 2 + k // 4), y0 - k
            for w in range(-2, 3):
                if 0 <= x + w < W:
                    tb[y, x + w] = 4 if w < 0 else (3 if w == 0 else 2)
                    tm[y, x + w] = True
    bark_img = outline(paint(tb, bark), bark[0])
    # the crown's shade on the upper trunk
    tl = -np.ones((H, W), int)
    cm = crown(tl, cx, 68, 45, 42, rnd, n=15, rmin=12, rmax=17)
    shade_rows = (np.arange(H)[:, None] >= 0) & (np.arange(H)[:, None] < 124)
    tb2 = np.where(tm & shade_rows & ~cm, np.maximum(1, tb - 1), tb)
    bark_img = outline(paint(tb2, bark), bark[0])
    leaf_img = outline(paint(tl, leaf), leaf[0])
    if night:                                      # a few glowing violet fruits in the dark leaves
        for _ in range(7):
            x, y = rnd.randint(16, 80), rnd.randint(24, 80)
            if cm[y, x] and cm[y + 2, x + 2]:
                leaf_img[y:y + 2, x:x + 2, :3] = (230, 190, 255); leaf_img[y + 1, x + 1, :3] = (170, 110, 230)
    img = bark_img.copy()
    lm = leaf_img[..., 3] > 0
    img[lm] = leaf_img[lm]
    full = ground_shadow(img, cx, base, 22)
    # the stump: the trunk cut low, a ringed top seen from above, roots, a few grass blades round it
    st = -np.ones((H, W), int)
    sm = trunk(st, cx, base - 14, base, 7, random.Random(seed + 1))
    simg = outline(paint(st, bark), bark[0])
    end = WOOD_END if not night else NWOOD_END
    top = octo_mask((H, W), cx, base - 15, 8, 4)
    simg[top, :3] = end[2]; simg[top, 3] = 255
    for r, t in ((6, 3), (4, 2), (2, 3)):
        rm = octo_mask((H, W), cx, base - 15, r, max(1, r // 2)) & ~octo_mask((H, W), cx, base - 15, r - 1, max(1, (r - 1) // 2))
        simg[rm, :3] = end[t]
    hl = top & (np.mgrid[0:H, 0:W][1] < cx - 2) & (np.mgrid[0:H, 0:W][0] < base - 15)
    simg[hl, :3] = end[4]
    r_ = ring(top)
    simg[r_, :3] = end[0]; simg[r_, 3] = 255
    grass = [(28, 54, 40), (58, 104, 56), (98, 146, 64)]
    for gx in (cx - 12, cx - 9, cx + 9, cx + 12, cx - 4):
        h = rnd.randint(3, 5)
        for k in range(h):
            simg[base - k, gx + (k // 2) * (1 if gx > cx else -1), :3] = grass[1 if k < h - 1 else 2]
            simg[base - k, gx + (k // 2) * (1 if gx > cx else -1), 3] = 255
    stump = ground_shadow(simg, cx, base, 14)
    sheet = np.zeros((H, W * 2, 4), np.uint8)
    sheet[:, :W] = full; sheet[:, W:] = stump
    return Image.fromarray(sheet)


def farm_stages():
    """Five 48 x 72 frames: a sapling, young, half-grown, grown, and grown with resin beads (ripe)."""
    out = np.zeros((72, 48 * 5, 4), np.uint8)
    for k in range(5):
        rnd = random.Random(60 + min(k, 3))
        tone_b = -np.ones((72, 48), int); tone_l = -np.ones((72, 48), int)
        cx, base = 24, 69
        if k == 0:
            for y in range(base - 12, base + 1):
                tone_b[y, cx] = 3; tone_b[y, cx + 1] = 2
            crown(tone_l, cx, base - 14, 7, 5, rnd, n=4, rmin=3, rmax=4)
        else:
            top = base - [0, 20, 28, 32, 32][k]
            trunk(tone_b, cx, top, base, [0, 1, 2, 3, 3][k], rnd, flare=[0, 1, 2, 3, 3][k])
            rx = [0, 10, 15, 20, 20][k]
            crown(tone_l, cx, top - rx * 0.6, rx, rx * 0.95, rnd, n=[0, 6, 10, 14, 14][k], rmin=3 + k, rmax=5 + k * 2)
        img = outline(paint(tone_b, DUSK_BARK), DUSK_BARK[0])
        li = outline(paint(tone_l, DUSK_LEAF), DUSK_LEAF[0])
        m = li[..., 3] > 0
        img[m] = li[m]
        if k == 4:
            for (x, y) in ((cx - 2, base - 22), (cx + 1, base - 14), (cx - 2, base - 8)):
                img[y:y + 3, x:x + 2, :3] = (232, 146, 40); img[y, x, :3] = (255, 232, 170); img[y + 2, x + 1, :3] = (160, 80, 16)
                img[y:y + 3, x:x + 2, 3] = 255
        out[:, k * 48:(k + 1) * 48] = img
    return Image.fromarray(out)


def tree_leafy(night=False, seed=3):
    """Round three (29 Nov): the leaf-by-leaf oak (leafy.py), then its stump."""
    import leafy as LF
    full = LF.oak(W, H, LF.NIGHT if night else LF.TEAL, LF.NBARK if night else LF.BARK, seed)
    st = LF.stump(W, H, LF.NBARK if night else LF.BARK, seed, night)
    sheet = Image.new('RGBA', (W * 2, H), (0, 0, 0, 0))
    sheet.alpha_composite(full, (0, 0)); sheet.alpha_composite(st, (W, 0))
    return sheet


def farm_leafy():
    import leafy as LF
    out = Image.new('RGBA', (48 * 5, 72), (0, 0, 0, 0))
    for k in range(5):
        if k == 0:
            im = LF.bush(14, 12, LF.TEAL, 40)
            fr = Image.new('RGBA', (48, 72), (0, 0, 0, 0))
            st = np.zeros((72, 48, 4), np.uint8)
            st[58:70, 23:25] = (*LF.BARK[3], 255); st[58:70, 25] = (*LF.BARK[1], 255)
            fr.alpha_composite(Image.fromarray(st)); fr.alpha_composite(im, (24 - im.width // 2, 60 - im.height + 2))
        else:
            size = [0, (30, 46), (38, 58), (46, 72), (46, 72)][k]
            im = LF.oak(size[0], size[1], LF.TEAL, LF.BARK, 50 + min(k, 3), crown_frac=0.62)
            fr = Image.new('RGBA', (48, 72), (0, 0, 0, 0))
            fr.alpha_composite(im, (24 - im.width // 2, 72 - im.height))
            if k == 4:
                a = np.array(fr)
                for (x, y) in ((22, 50), (25, 56), (21, 61)):
                    a[y:y + 3, x:x + 2, :3] = (232, 146, 40); a[y, x, :3] = (255, 232, 170); a[y + 2, x + 1, :3] = (160, 80, 16)
                    a[y:y + 3, x:x + 2, 3] = 255
                fr = Image.fromarray(a)
        out.alpha_composite(fr, (k * 48, 0))
    return out


if __name__ == '__main__':
    tree_leafy(False, 3).save(os.path.join(ROOT, 'art', 'lunar', 'tree_duskwood.png'))
    tree_leafy(True, 5).save(os.path.join(ROOT, 'art', 'lunar', 'tree_nightwood.png'))
    farm_leafy().save(os.path.join(ROOT, 'art', 'farm', 'crops', 'duskwood_tree.png'))
    print('leafy trees written')
    raise SystemExit
    tree(False, 3).save(os.path.join(ROOT, 'art', 'lunar', 'tree_duskwood.png'))
    tree(True, 5).save(os.path.join(ROOT, 'art', 'lunar', 'tree_nightwood.png'))
    farm_stages().save(os.path.join(ROOT, 'art', 'farm', 'crops', 'duskwood_tree.png'))
    print('trees: 96 x 150 frames; farm stages 48 x 72')


# ---------------------------------------------------------------- the forest's own trees (render.forest uses these)
PINE_LEAF = [(14, 30, 30), (20, 50, 42), (30, 74, 52), (46, 104, 60), (80, 140, 70), (134, 176, 88), (236, 190, 110)]
PINE_LEAF2 = [(14, 32, 30), (22, 56, 44), (34, 82, 54), (54, 114, 62), (92, 150, 72), (148, 186, 92), (240, 196, 116)]
PINE_NIGHT = [(8, 14, 28), (14, 30, 50), (22, 46, 72), (34, 70, 96), (56, 104, 124), (100, 150, 160), (170, 140, 230)]


def conifer(w, h, pal=0, seed=0):
    """A fir in tiers. Each tier is lit across its width (west bright, east dark), bright along its upper slopes,
    dark underneath, and throws a shadow band on the tier below; needle strokes and a sunset rim on the west."""
    rnd = random.Random(seed * 7 + w * 3 + h)
    ramp = [PINE_LEAF, PINE_LEAF2, PINE_NIGHT][pal]
    bark = NIGHT_BARK if pal == 2 else DUSK_BARK
    Ww, Hh = w + 6, h + 6
    cx = Ww // 2
    tone = -np.ones((Hh, Ww), int)
    base = Hh - 3
    th = max(6, h // 6)
    tb = -np.ones((Hh, Ww), int)
    trunk(tb, cx, base - th - 4, base, max(2, w // 12), rnd, flare=2)
    tiers = 4 if h > 46 else 3
    top, bottom = 2, base - th
    span = bottom - top
    Y, X = np.mgrid[0:Hh, 0:Ww]
    allm = np.zeros((Hh, Ww), bool)
    for i in range(tiers):                     # top tier last, so each tier overlaps the one below it
        k = i
        t0 = top + int(span * k / (tiers + 0.6)) - (2 if k else 0)
        t1 = min(bottom, top + int(span * (k + 1.75) / (tiers + 0.6)))
        half = int((w / 2) * (0.40 + 0.60 * (k + 1) / tiers))
        # the tier's outline: a cone with a ragged hem
        m = np.zeros((Hh, Ww), bool)
        for y in range(t0, t1 + 1):
            f = (y - t0) / max(1, t1 - t0)
            hw = int(half * f) + (1 if f > 0.15 else 0)
            m[y, max(0, cx - hw):min(Ww, cx + hw + 1)] = True
        for x in range(cx - half, cx + half + 1, 3):       # the hem's needle tips
            if 0 <= x < Ww and t1 + 1 < Hh and rnd.random() < 0.7:
                m[t1 + 1, x] = True
                if t1 + 2 < Hh and rnd.random() < 0.4:
                    m[t1 + 2, x] = True
        if allm.any():                                   # the shadow this tier throws on the one below
            sh = np.zeros_like(m)
            sh[4:, 2:] = m[:-4, :-2] | np.pad(m, ((0, 0), (0, 0)))[:-4, :-2]
            sh &= allm & ~m
            tone[sh] = np.maximum(1, tone[sh] - 2)
        u = (X - cx) / max(1, half)                      # -1 west .. 1 east
        f = (Y - t0) / max(1, t1 - t0)                   # 0 tip .. 1 hem
        v = 0.8 * (u * LIGHT[0]) + 0.55 * (1 - f) - 0.25
        t = np.select([v > 0.55, v > 0.25, v > -0.05, v > -0.4], [5, 4, 3, 2], 1)
        t = np.where(m & (f > 0.80), np.maximum(1, t - 1), t)          # the hem is in its own shade
        t = np.where(m & (f > 0.92), 1, t)
        tone[m] = t[m]
        allm |= m
    # needle strokes: short diagonals, lighter on the lit side and darker in the shade
    for _ in range(int(allm.sum() / 7)):
        x, y = rnd.randrange(1, Ww - 2), rnd.randrange(1, Hh - 2)
        if not (allm[y, x] and allm[y + 1, x - 1] and allm[y + 1, x + 1]):
            continue
        t0_ = tone[y, x]
        nt = min(5, t0_ + 1) if x < cx else max(1, t0_ - 1)
        if rnd.random() < 0.3:
            nt = t0_ - 1 if x < cx else t0_ + 1
        dx = -1 if x < cx else 1
        tone[y, x] = nt; tone[y + 1, x + dx] = nt
    # the low sun catches the west edge
    rim = allm & ~np.roll(allm, 1, axis=1)
    tone[rim & (X < cx) & (Y < bottom - 2)] = 6
    img = outline(paint(tb, bark), bark[0])
    li = outline(paint(tone, ramp), ramp[0])
    mm = li[..., 3] > 0
    img[mm] = li[mm]
    return Image.fromarray(img)


def round_tree(w, h, pal=0, seed=0):
    """A broadleaf for the forest: the leaf-by-leaf oak (leafy.py), forest-sized."""
    import leafy as LF
    return LF.oak(w + 8, h + 8, [LF.DUSK, LF.TEAL, LF.NIGHT][pal], LF.NBARK if pal == 2 else LF.BARK, seed, crown_frac=0.7)


def round_tree_old(w, h, pal=0, seed=0):
    """A broadleaf for the forest edges: the choppable tree's crown, smaller."""
    rnd = random.Random(seed * 11 + w)
    leaf = [DUSK_LEAF, DUSK_LEAF, NIGHT_LEAF][pal]
    bark = NIGHT_BARK if pal == 2 else DUSK_BARK
    Ww, Hh = w + 6, h + 6
    cx, base = Ww // 2, Hh - 3
    tb = -np.ones((Hh, Ww), int)
    trunk(tb, cx, base - h // 3, base, max(2, w // 11), rnd, flare=2)
    tl = -np.ones((Hh, Ww), int)
    rx = w // 2 - 1
    crown(tl, cx, base - h // 3 - int(rx * 0.75), rx, int(rx * 0.92), rnd, n=12, rmin=max(4, rx // 3), rmax=max(6, rx // 2))
    img = outline(paint(tb, bark), bark[0])
    li = outline(paint(tl, leaf), leaf[0])
    mm = li[..., 3] > 0
    img[mm] = li[mm]
    return Image.fromarray(img)
