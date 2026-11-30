"""Leaf-by-leaf trees, bushes and flowers for Everlight Falls (29 Nov 2026, round three).

Zachary showed Stardew's oak as the bar: a tall crown built of hundreds of small leaves, each lit on top and dark
underneath, overlapping like shingles with dark gaps between them, branches showing low in the crown, and a thick
trunk on splayed roots. Used only as a guide to detail; nothing is traced. Everything here is drawn leaf by leaf:
  - the crown's outline is an egg made of straight and 45-degree runs (no circles);
  - leaves go down in offset rows, top to bottom, so each lower leaf covers the underside of the ones above;
  - every leaf's tone comes from where it sits on the crown, lit as a ball by the low sun (west, a little above),
    with a little random variation so it shimmers rather than banding;
  - the lowest part of the crown thins out and shows the limbs inside.
    oak(w, h, ramp, seed)                 a broadleaf, the choppable duskwood and the forest's round trees
    bush(w, h, ramp, seed, fruit=None)    a mound of leaves, optionally with berries or blossoms
    flowers(seed, colours)                a clump of flowers on stems with their leaves
"""
import random
import numpy as np
from PIL import Image

L3 = np.array([-0.62, -0.60, 0.50])
L3 = L3 / np.linalg.norm(L3)

# leaf ramps: [outline, gap, shadow, mid, lit, highlight, sunset rim]
DUSK = [(12, 26, 26), (18, 44, 40), (24, 78, 64), (36, 112, 78), (66, 148, 82), (138, 190, 92), (238, 200, 112)]
TEAL = [(10, 24, 30), (14, 44, 50), (20, 82, 86), (30, 118, 110), (58, 156, 128), (124, 204, 154), (236, 206, 130)]
NIGHT = [(8, 10, 28), (16, 22, 52), (28, 40, 86), (42, 64, 120), (70, 100, 158), (126, 150, 206), (196, 156, 244)]
BLOSSOM = [(60, 20, 40), (110, 40, 70), (168, 70, 104), (214, 110, 142), (240, 160, 182), (255, 214, 226), (255, 230, 200)]
AMBER = [(40, 16, 10), (86, 34, 16), (146, 62, 22), (198, 102, 30), (232, 150, 44), (252, 206, 90), (255, 232, 160)]
BARK = [(30, 16, 18), (62, 34, 28), (98, 58, 38), (136, 88, 50), (176, 124, 70), (214, 166, 104)]
NBARK = [(12, 10, 22), (30, 24, 44), (48, 40, 66), (70, 60, 90), (96, 86, 120), (132, 120, 156)]


def _egg(w, h, cx, cy, rx, ry, top_narrow=0.18):
    """An egg-shaped mask from straight runs: each row's half-width from an egg profile, stepped."""
    m = np.zeros((h, w), bool)
    for y in range(max(0, int(cy - ry)), min(h, int(cy + ry) + 1)):
        t = (y - cy) / ry                       # -1 top .. 1 bottom
        prof = max(0.0, 1 - t * t) ** 0.5
        prof *= 1 - top_narrow * max(0.0, -t)   # narrower toward the top: an egg, not a ball
        hw = int(rx * prof + 0.5)
        m[y, max(0, cx - hw):min(w, cx + hw + 1)] = True
    return m


def _leaf(img, x, y, ramp, t, flip=False, rnd=None):
    """One leaf, 7 x 5: a lit pointed tip, its body, a dark underside (mirrored on the east side of the crown)."""
    t = max(2, min(5, t))
    hi = min(5, t + 1)
    rows = [[(2, 3, hi)],
            [(1, 1, hi), (2, 4, t)],
            [(0, 0, hi if t >= 3 else t), (1, 5, t)],
            [(1, 5, t), (6, 6, max(2, t - 1))],
            [(2, 5, max(2, t - 1))]]
    H, W = img.shape[:2]
    for dy, segs in enumerate(rows):
        yy = y + dy
        if not 0 <= yy < H:
            continue
        for (a, b, tt) in segs:
            for k in range(a, b + 1):
                xx = x + (6 - k if flip else k)
                if 0 <= xx < W:
                    img[yy, xx] = (*ramp[tt], 255)
    if t == 5 and 0 <= y < H:                    # the brightest leaves catch a pin of highlight
        xx = x + (3 if flip else 3)
        if 0 <= xx < W:
            img[y, xx] = (*ramp[5], 255)


def _ring(m):
    out = np.zeros_like(m)
    out[1:, :] |= m[:-1, :]; out[:-1, :] |= m[1:, :]; out[:, 1:] |= m[:, :-1]; out[:, :-1] |= m[:, 1:]
    return out & ~m


def leaf_mass(img, mask, cx, cy, rx, ry, ramp, rnd, sparse_bottom=0.0, dx=6, dy=4, rim=True):
    """Cover `mask` with leaves, lit as a ball centred (cx, cy) with radii (rx, ry)."""
    H, W = img.shape[:2]
    Hm, Wm = mask.shape
    vv = (np.arange(Hm)[:, None] - cy) / ry
    gap = mask & ((vv < 1 - sparse_bottom) if sparse_bottom else True)
    img[gap] = (*ramp[1], 255)
    ys, xs = np.nonzero(mask)
    y0, y1 = ys.min() - 2, ys.max()
    for row, y in enumerate(range(y0, y1 + 1, dy)):
        off = (row % 2) * (dx // 2)
        for x in range(xs.min() - 3 + off, xs.max() + 1, dx):
            jx, jy = x + rnd.randint(-1, 1), y + rnd.randint(-1, 0)
            px, py = min(W - 1, max(0, jx + 3)), min(H - 1, max(0, jy + 2))
            if not mask[py, px]:
                continue
            u, v = (px - cx) / rx, (py - cy) / ry
            if sparse_bottom and v > 1 - sparse_bottom and rnd.random() < (v - (1 - sparse_bottom)) / sparse_bottom * 0.75:
                continue                         # the low crown thins, and the limbs show through
            r2 = min(1.0, u * u + v * v)
            n = np.array([u, v, (1 - r2) ** 0.5])
            lit = float(n @ L3)
            lit -= 0.25 * max(0.0, v - 0.45)      # the underside of the crown is in its own shade
            t = 5 if lit > 0.72 else 4 if lit > 0.45 else 3 if lit > 0.18 else 2
            if rnd.random() < 0.18:
                t += rnd.choice((-1, 1))
            _leaf(img, jx, jy, ramp, t, flip=(px > cx) ^ (rnd.random() < 0.2), rnd=rnd)
    # the silhouette: leaves out at the edge, then an outline; the low sun rims the west edge
    filled = img[..., 3] > 0
    edge = _ring(filled)
    img[edge] = (*ramp[0], 255)
    if rim:
        west = filled & ~np.roll(filled, 1, axis=1)
        Y, X = np.mgrid[0:H, 0:W]
        sel = west & (X < cx) & (Y < cy + ry * 0.3) & mask
        img[sel] = (*ramp[6], 255)


def _trunk(img, cx, top, base, half, bark, rnd, roots=True, limbs=True):
    """A thick trunk: lit west, shaded east, bark strokes, a flare and splayed roots, two limbs up into the crown."""
    H, W = img.shape[:2]
    def put(x, y, t):
        if 0 <= x < W and 0 <= y < H:
            img[y, x] = (*bark[t], 255)
    for y in range(top, base + 1):
        f = max(0.0, (y - (base - 12)) / 12.0)
        hw = half + int(5 * f * f) + (1 if (y // 9) % 3 == 0 else 0)
        for x in range(cx - hw, cx + hw + 1):
            u = (x - (cx - hw)) / max(1, 2 * hw)
            t = 5 if u < 0.14 else 4 if u < 0.36 else 3 if u < 0.62 else 2 if u < 0.84 else 1
            put(x, y, t)
        put(cx - hw - 1, y, 0); put(cx + hw + 1, y, 0)
    for gx in (-half + 2, -1, 2, half - 2):           # bark: long strokes, a lit lip west of each
        y = top + rnd.randint(0, 5)
        while y < base - 4:
            ln = rnd.randint(4, 9)
            for k in range(ln):
                xx = cx + gx + ((k // 3) % 2 if gx > 0 else 0)
                put(xx, y + k, 1); put(xx - 1, y + k, 4 if gx < 0 else 3)
            y += ln + rnd.randint(2, 4)
    if roots:
        for (sx, d, ln) in ((cx - half - 4, -1, 7), (cx + half + 4, 1, 7), (cx - 2, -1, 4), (cx + 3, 1, 4)):
            for k in range(ln):
                x, y = sx + d * k, base - 2 + k // 2
                for yy in (y - 1, y, y + 1):
                    put(x, yy, 4 if d < 0 else 2)
                put(x, y + 2, 0)
    if limbs:
        for (x0, d) in ((cx - 2, -1), (cx + 2, 1)):
            for k in range(max(4, int(half * 3.2))):          # limbs scale with the trunk, so they stay in the crown
                x, y = x0 + d * (k // 2 + k // 4), top + 6 - k
                for w in (-1, 0, 1):
                    put(x + w, y, 4 if w < 0 else 3 if w == 0 else 2)


def oak(w=96, h=150, ramp=DUSK, bark=BARK, seed=0, crown_frac=0.66):
    rnd = random.Random(seed)
    img = np.zeros((h, w, 4), np.uint8)
    base = h - 6
    cx = w // 2
    ry = int(h * crown_frac / 2)
    cy = ry + 2
    rx = int(w * 0.44)
    top_trunk = cy + int(ry * 0.35)
    _trunk(img, cx, top_trunk, base, max(3, w // 12), bark, rnd)
    crown = np.zeros((h, w, 4), np.uint8)
    m = _egg(w, h, cx, cy, int(rx * 0.86), int(ry * 0.9))
    for k in range(9):                              # lobes round the edge: a lumpy, leafy outline
        ang = -1.57 + k * 6.283 / 9 + rnd.uniform(-0.2, 0.2)
        lx, ly = cx + int(np.cos(ang) * rx * 0.62), cy + int(np.sin(ang) * ry * 0.66)
        m |= _egg(w, h, lx, ly, int(rx * rnd.uniform(0.36, 0.46)), int(ry * rnd.uniform(0.30, 0.38)), 0.0)
    leaf_mass(crown, m, cx, cy - ry * 0.1, rx, ry, ramp, rnd, sparse_bottom=0.34)
    a = crown[..., 3] > 0
    img[a] = crown[a]
    _shadow(img, cx, base, int(rx * 0.7))
    return Image.fromarray(img)


def _shadow(img, cx, base, rw):
    H, W = img.shape[:2]
    for dy in range(-3, 4):
        y = base + dy
        if not 0 <= y < H:
            continue
        hw = rw - abs(dy) * 2
        for x in range(cx - hw + 5, cx + hw + 6):
            if 0 <= x < W and img[y, x, 3] == 0:
                img[y, x] = (10, 12, 30, 80 if abs(dy) > 1 else 110)


def stump(w=96, h=150, bark=BARK, seed=0, night=False):
    rnd = random.Random(seed + 9)
    img = np.zeros((h, w, 4), np.uint8)
    base = h - 6
    cx = w // 2
    _trunk(img, cx, base - 13, base, 7, bark, rnd, limbs=False)
    end = [(70, 40, 26), (150, 104, 62), (190, 144, 92), (222, 182, 122), (242, 214, 158)] if not night else \
          [(36, 28, 48), (96, 82, 112), (130, 116, 146), (164, 152, 180), (200, 192, 216)]
    top_y = base - 15
    for y in range(top_y - 3, top_y + 4):          # the cut top, an octagon seen from above
        hw = 9 - max(0, abs(y - top_y) - 1) * 2
        for x in range(cx - hw, cx + hw + 1):
            d = max(abs(x - cx) / 9.0, abs(y - top_y) / 3.5)
            t = 1 if d > 0.92 else 3 if d > 0.7 else 2 if d > 0.45 else 3 if d > 0.2 else 2
            if x < cx - 3 and y < top_y:
                t = 4
            img[y, x] = (*end[t], 255)
    ring_ = _ring(img[..., 3] > 0)
    for y, x in zip(*np.nonzero(ring_)):
        if y <= top_y + 3:
            img[y, x] = (*end[0], 255)
    g = [(28, 60, 40), (50, 100, 54), (96, 150, 66)]
    for gx in (cx - 13, cx - 11, cx + 11, cx + 14, cx - 5, cx + 6):
        hh = rnd.randint(3, 6)
        for k in range(hh):
            x = gx + (k // 2) * (1 if gx > cx else -1)
            img[base + 1 - k, x] = (*g[2 if k == hh - 1 else 1], 255)
    _shadow(img, cx, base, 12)
    return Image.fromarray(img)


def bush(w=34, h=26, ramp=DUSK, seed=0, fruit=None, fruit_col=((214, 40, 66), (130, 20, 50), (255, 200, 200))):
    """A leafy mound, wider than tall; fruit: None, 'berries' or 'blossom'."""
    rnd = random.Random(seed)
    W, H = w + 4, h + 5
    img = np.zeros((H, W, 4), np.uint8)
    cx, cy = W // 2, int(H * 0.58)
    m = np.zeros((H, W), bool)
    for y in range(H):
        t = (y - cy) / (h * 0.55)
        if -1 <= t <= 0.75:
            prof = max(0.0, 1 - t * t) ** 0.5
            hw = int((w / 2) * prof + 0.5)
            m[y, max(0, cx - hw):min(W, cx + hw + 1)] = True
    m[H - 3:, :] = False
    leaf_mass(img, m, cx, cy - 2, w / 2, h * 0.55, ramp, rnd, dx=5, dy=4)
    if fruit:
        for _ in range(max(3, w // 5)):
            x, y = rnd.randint(4, W - 6), rnd.randint(3, H - 8)
            if m[y, x] and m[y + 2, x + 2]:
                if fruit == 'berries':
                    img[y:y + 2, x:x + 2, :3] = fruit_col[0]; img[y + 1, x + 1, :3] = fruit_col[1]; img[y, x, :3] = fruit_col[2]
                else:
                    c = fruit_col[0]
                    for (ddx, ddy) in ((1, 0), (0, 1), (2, 1), (1, 2)):
                        img[y + ddy, x + ddx, :3] = c
                    img[y + 1, x + 1, :3] = (255, 236, 150)
    # a soft shadow under it
    for x in range(3, W - 1):
        if img[H - 3, x, 3] == 0:
            img[H - 3, x] = (10, 12, 30, 90)
        if img[H - 2, x, 3] == 0 and 5 < x < W - 3:
            img[H - 2, x] = (10, 12, 30, 60)
    return Image.fromarray(img)


FLOWER_COLS = [((236, 96, 110), (160, 40, 70)), ((250, 214, 96), (200, 140, 40)), ((246, 246, 252), (170, 170, 200)),
               ((190, 130, 240), (110, 60, 170)), ((250, 150, 80), (190, 80, 40)), ((120, 190, 250), (60, 110, 190))]


def flowers(seed=0, colour=None, n=None):
    """A clump of flowers on stems with leaves: five-petal heads (lit petals up-left, shaded down-right)."""
    rnd = random.Random(seed)
    W, H = 24, 22
    img = np.zeros((H, W, 4), np.uint8)
    col = colour or rnd.choice(FLOWER_COLS)
    leaf = [(18, 44, 34), (36, 92, 52), (78, 142, 64), (130, 182, 86)]
    n = n or rnd.randint(3, 4)
    heads = []
    for i in range(n):
        x = 4 + int((W - 9) * (i + rnd.random() * 0.5) / max(1, n - 1 if n > 1 else 1)) if n > 1 else W // 2
        x = min(W - 4, x)
        top = rnd.randint(3, 9)
        for y in range(top + 2, H - 2):
            img[y, x] = (*leaf[1], 255)
        for (lx, ly, d) in ((x - 1, H - 6, -1), (x + 1, H - 8, 1)):      # a leaf on each stem
            for k in range(3):
                if 0 <= lx + d * k < W:
                    img[ly - k // 2, lx + d * k] = (*leaf[2 if d < 0 else 1], 255)
        heads.append((x, top))
    lite = tuple(min(255, int(c * 1.15) + 20) for c in col[0])
    for (x, y) in sorted(heads, key=lambda t: t[1]):
        petals = ((0, -2, lite), (-1, -1, lite), (0, -1, col[0]), (1, -1, col[0]), (-2, 0, lite), (-1, 0, col[0]),
                  (1, 0, col[0]), (2, 0, col[1]), (-1, 1, col[0]), (0, 1, col[1]), (1, 1, col[1]), (0, 2, col[1]))
        for (dx, dy, c) in petals:
            if 0 <= x + dx < W and 0 <= y + dy < H:
                img[y + dy, x + dx] = (*c, 255)
        img[y, x] = (255, 232, 130, 255)
    for x in range(3, W - 3, 2):                                        # a tuft of leaves at the foot
        hh = rnd.randint(1, 3)
        for k in range(hh):
            img[H - 2 - k, x] = (*leaf[1 + (k == hh - 1)], 255)
    alpha = img[..., 3] > 0
    ring_ = _ring(alpha)
    img[ring_ & (np.arange(H)[:, None] < H - 1)] = (*leaf[0], 255)
    return Image.fromarray(img)
