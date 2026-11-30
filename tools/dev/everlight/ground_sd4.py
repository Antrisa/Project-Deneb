# Ground pass 4 (30 Nov, Zachary: rework the cliffs, banks and house outsides to the new quality). Imported after
# ground_sd3 by make_sector. Drawn from scratch to the same detail as the trees and grass (nothing traced):
#
#   cliffs  natural rock instead of brick courses: faceted boulders (cells with straight and 45-degree edges) stacked
#           unevenly, each lit from the top left with a bright lit edge, a dark crevice round it, speckle and the odd
#           crack; the face darker toward its foot and in the shadow under the grass lip; moss on ledges; vines and
#           grass hanging over the top; loose stones and a soft contact shadow where it meets the ground.
#   water   depth you can read: a pale shallow margin where the bottom shows (pebbles), easing (dithered) into mid and
#           deep water; a foam line on the shore; slow swell lines and clustered glints.
#   banks   where land stands above the water (its north shore), an earth-and-stone bank with roots and a dark wet line
#           where it meets the water; reeds and cattails along the grassy shores.
import numpy as np
from scipy import ndimage as nd
import render as R
import ground_sd as G1
import ground_sd3 as G3
from render import shift, marks, stamp, rng_noise

ROCK = [(40, 30, 38), (74, 60, 66), (106, 90, 92), (138, 122, 118), (172, 156, 144), (206, 194, 176)]
ROCK_N = [(12, 12, 26), (30, 32, 52), (46, 50, 76), (64, 70, 100), (86, 94, 126), (116, 124, 156)]
MOSS = [(44, 86, 50), (70, 120, 56), (104, 152, 66), (146, 186, 84)]
VINE = [(30, 70, 44), (52, 104, 52), (84, 140, 62), (124, 176, 78)]
DEEP = [(26, 60, 108), (34, 78, 134), (42, 96, 156), (54, 118, 176), (70, 142, 194), (96, 170, 208), (136, 200, 222)]
FOAM = (206, 236, 240)
SPARK = (240, 252, 255)
BANK = [(40, 26, 24), (70, 46, 36), (102, 70, 48), (136, 98, 66), (170, 132, 92)]
STONE_B = [(70, 66, 70), (108, 104, 104), (150, 146, 140), (190, 186, 176)]

_prev_edges = R.edges


def _cells(H, W, seed, cw=21, ch=12):
    """Faceted boulders: each pixel belongs to the nearest of a jittered set of centres, measured so that the borders
    run straight or at 45 degrees. Returns the cell id, each pixel's offset from its centre, and the cell's size."""
    rng = np.random.default_rng(seed)
    gy = np.arange(-ch, H + ch, ch)
    pts = []
    for i, y in enumerate(gy):
        off = (i % 2) * cw // 2
        for x in range(-cw + off, W + cw, cw):
            pts.append((y + rng.integers(-ch // 3, ch // 3 + 1), x + rng.integers(-cw // 3, cw // 3 + 1),
                        rng.integers(cw - 4, cw + 6), rng.integers(ch - 2, ch + 3)))
    pts = np.array(pts)
    yy, xx = np.mgrid[0:H, 0:W]
    best = np.full((H, W), 1e9)
    cid = np.zeros((H, W), np.int32)
    dx_b = np.zeros((H, W)); dy_b = np.zeros((H, W)); sx = np.ones((H, W)); sy = np.ones((H, W))
    for i, (py, px, w, h) in enumerate(pts):
        y0, y1 = max(0, py - 2 * h), min(H, py + 2 * h)
        x0, x1 = max(0, px - 2 * w), min(W, px + 2 * w)
        if y0 >= y1 or x0 >= x1:
            continue
        ly = yy[y0:y1, x0:x1] - py; lx = xx[y0:y1, x0:x1] - px
        ax, ay = np.abs(lx) / (w / 2.0), np.abs(ly) / (h / 2.0)
        d = np.maximum(np.maximum(ax, ay), (ax + ay) * 0.72)    # an octagon: straight and 45-degree sides
        sub = best[y0:y1, x0:x1]
        m = d < sub
        sub[m] = d[m]
        cid[y0:y1, x0:x1][m] = i
        dx_b[y0:y1, x0:x1][m] = lx[m]; dy_b[y0:y1, x0:x1][m] = ly[m]
        sx[y0:y1, x0:x1][m] = w / 2.0; sy[y0:y1, x0:x1][m] = h / 2.0
    return cid, dx_b, dy_b, sx, sy


def _cliff(img, cls, k, seed, night):
    H, W = cls.shape
    pal = np.array(ROCK_N if night else ROCK, np.int16)
    rng = np.random.default_rng(seed + 31)
    cid, dx, dy, sx, sy = _cells(H, W, seed + 32)
    # light on each facet: brighter to the top left of its centre
    lit = -(dx / sx) * 0.45 - (dy / sy) * 0.75
    tone = 2.6 + lit * 1.3
    tint = rng.uniform(-0.6, 0.6, size=cid.max() + 2)
    tone += tint[cid]
    # crevices: a pixel whose right or lower neighbour is another boulder
    edge_r = cid != shift(cid, 0, -1, -1)
    edge_d = cid != shift(cid, -1, 0, -1)
    crev = edge_r | edge_d
    # the lit rim just below and right of a crevice (the top-left edge of the next boulder)
    rim = (shift(crev, 1, 0) | shift(crev, 0, 1)) & ~crev
    # depth on the face: rows from the top of the drop and from its foot
    above_open = ~k
    from_top = np.zeros((H, W), int)
    cur = k & shift(above_open, 1, 0)
    acc = cur.copy()
    for d in range(1, 80):
        cur = shift(cur, 1, 0) & k & ~acc
        if not cur.any():
            break
        from_top[cur] = d
        acc |= cur
    from_bot = nd.distance_transform_cdt(k, metric='taxicab')
    below = np.zeros_like(k)
    for d in range(1, 12):
        below |= k & shift(~k, -d, 0)
    tone = np.where(below, tone - 0.9, tone)                       # darker toward the foot
    tone = np.where(k & (from_top <= 4) & (from_top >= 2), tone - 1.0, tone)   # in the lip's shadow
    # speckle: tiny dark and light grains
    gr = rng.random((H, W))
    tone = np.where(gr < 0.06, tone - 0.8, tone)
    tone = np.where(gr > 0.96, tone + 0.7, tone)
    t = np.clip(np.round(tone), 1, 5).astype(int)
    face = pal[t]
    face[rim] = pal[np.clip(t[rim] + 1, 0, 5)]
    face[crev] = pal[0]
    # a few cracks across bigger boulders, at 45 degrees
    yy, xx = np.mgrid[0:H, 0:W]
    crack = ((cid % 5) == 2) & (np.abs((dx - dy * 1.0) % 9) < 0.6) & (np.abs(dx) < sx * 0.6) & (np.abs(dy) < sy * 0.6)
    face[crack] = pal[1]
    if not night:
        # moss on ledges: the tops of some boulders
        mtop = k & ((cid % 4) == 1) & (dy < -sy * 0.45) & ~crev & (from_top > 5)
        mm = np.array(MOSS, np.int16)
        face[mtop] = mm[np.clip(((xx[mtop] + yy[mtop]) % 3) + 1, 0, 3)]
    img[k] = np.clip(face[k], 0, 255).astype(np.uint8)
    return from_top


def _lip_and_vines(img, cls, k, from_top, seed, night):
    H, W = cls.shape
    rng = np.random.default_rng(seed + 41)
    water = (cls == 7) | (cls == 15)
    above = ~k & (cls != 0) & ~water
    top = k & shift(above, 1, 0)
    # grass hangs over the drop: 2-5 rows, ragged
    hang = np.zeros((H, W), int)
    xs = np.arange(W)
    depth_by_x = (2 + (rng_noise((1, W), 5, seed + 42)[0] * 4).astype(int))
    lip = np.zeros_like(k)
    for d in range(0, 6):
        rows = k & (from_top == d)
        lip |= rows & (d < depth_by_x[None, :])
    g = np.array(G3.GR[1] if not night else R.MAT[11] + [R.MAT[11][-1]])
    img[lip] = g[1] if not night else np.array(R.MAT[11][1])
    img[lip & (from_top <= 1)] = g[2] if not night else np.array(R.MAT[11][2])
    img[top] = g[3] if not night else np.array(R.MAT[11][3])
    # blade tips along the bottom of the lip
    tip = k & ~lip & shift(lip, 1, 0)
    pick = tip & (rng.random((H, W)) < 0.55)
    img[pick] = g[1] if not night else np.array(R.MAT[11][1])
    img[tip & ~pick] = np.array((ROCK_N if night else ROCK)[0])     # the dark shadow line under the lip
    # bright rim on the plateau's edge above the drop
    rim = above & shift(top, -1, 0)
    img[rim] = np.clip(img[rim].astype(int) + np.array([30, 26, 8]), 0, 255).astype(np.uint8)
    if night:
        return
    # vines: some columns get a strand down the face with leaves
    v = np.array(VINE)
    ys, xs_ = np.nonzero(tip)
    for y, x in zip(ys, xs_):
        if rng.random() > 0.05:
            continue
        L = rng.integers(8, 26)
        cx = x
        for d in range(L):
            yy = y + d
            if yy >= H or not k[yy, cx]:
                break
            img[yy, cx] = v[1]
            if d % 4 == 1:
                for (ox, c) in ((-1, v[2]), (1, v[0])):
                    if 0 <= cx + ox < W and k[yy, cx + ox]:
                        img[yy, cx + ox] = c
                if 0 <= cx - 1 < W and k[yy - 1, cx - 1]:
                    img[yy - 1, cx - 1] = v[3]
            if rng.random() < 0.15:
                cx = int(np.clip(cx + rng.choice((-1, 1)), 0, W - 1))


def _foot(img, cls, k, seed, night):
    H, W = cls.shape
    rng = np.random.default_rng(seed + 51)
    water = (cls == 7) | (cls == 15)
    ground = ~k & ~water
    for d, f in ((1, 0.58), (2, 0.66), (3, 0.76), (4, 0.86)):
        m = ground & shift(k, d, 0)
        for dd in range(1, d):
            m &= ~shift(k, dd, 0)
        img[m] = (img[m] * np.array([f, f, f + 0.06])).clip(0, 255).astype(np.uint8)
    # loose stones along the foot
    pal = np.array(STONE_B if not night else ROCK_N[1:5])
    foot = ground & shift(k, 1, 0)
    ys, xs = np.nonzero(foot)
    for y, x in zip(ys, xs):
        if rng.random() > 0.07:
            continue
        w = rng.integers(2, 5)
        oy = y + rng.integers(1, 4)
        for i in range(w):
            for j in range(2):
                yy, xx = oy + j, x + i
                if 0 <= yy < H and 0 <= xx < W and ground[yy, xx]:
                    img[yy, xx] = pal[2 if j == 0 and i < w - 1 else 1]
        if 0 <= oy < H and 0 <= x < W:
            img[oy, x] = pal[3]
        if 0 <= oy + 2 < H:
            for i in range(w):
                if 0 <= x + i + 1 < W and ground[oy + 2, x + i + 1]:
                    img[oy + 2, x + i + 1] = (img[oy + 2, x + i + 1] * 0.7).astype(np.uint8)


def _water(img, cls, seed, night):
    H, W = cls.shape
    wm = cls == 7
    if not wm.any():
        return
    rng = np.random.default_rng(seed + 61)
    k = cls == 8
    land = ~((cls == 7) | (cls == 15)) & (cls != 14)
    dist = nd.distance_transform_edt(wm)
    yy, xx = np.mgrid[0:H, 0:W]
    dith = ((yy + xx) % 2 == 0)
    pal = np.array(DEEP)
    if night:
        pal = (pal * np.array([0.55, 0.6, 0.8])).astype(int)
    # depth: 6 bands, each boundary dithered so the change is soft
    level = np.zeros((H, W), float)
    level += 6
    for th, lv in ((26, 1), (16, 2), (9, 3), (5, 4), (2.5, 5)):
        level = np.where(dist > th, np.minimum(level, lv), level)
    level = np.where(dist > 40, 0, level)
    jitter = np.where(dith, 0.35, -0.35) + rng_noise((H, W), 14, seed + 62) * 0.8 - 0.4
    lv = np.clip(np.round(level - 0.5 + jitter), 0, 6).astype(int)
    lv = np.where(dist <= 1.5, 6, lv)
    col = pal[lv]
    # slow swells: long darker lines across mid and deep water
    sw = nd.zoom(rng.random((H // 7 + 2, W // 30 + 2)), (7, 30), order=1)[:H, :W]
    swell = (np.abs(sw - 0.5) < 0.025) & (dist > 6)
    col[swell] = pal[np.clip(lv[swell] - 1, 0, 6)]
    crest = shift(swell, 1, 0) & ~swell & (dist > 6)
    col[crest] = pal[np.clip(lv[crest] + 1, 0, 6)]
    # the bottom showing through the shallows: pebbles
    ys, xs = marks((H, W), 7, seed + 63)
    sel = wm[ys, xs] & (dist[ys, xs] > 2) & (dist[ys, xs] < 6)
    for oy, ox, c in ((0, 0, pal[3]), (0, 1, pal[3]), (1, 0, pal[2]), (1, 1, pal[2])):
        y2, x2 = np.clip(ys[sel] + oy, 0, H - 1), np.clip(xs[sel] + ox, 0, W - 1)
        col[y2, x2] = c
    img[wm] = col[wm].astype(np.uint8)
    # glints: little clusters of bright dashes
    ys, xs = marks((H, W), 30, seed + 64)
    sel = wm[ys, xs] & (dist[ys, xs] > 5)
    for ox, oy, L in ((0, 0, 4), (3, 2, 3), (-2, 4, 2)):
        for i in range(L):
            y2, x2 = np.clip(ys[sel] + oy, 0, H - 1), np.clip(xs[sel] + ox + i, 0, W - 1)
            ok = wm[y2, x2]
            img[y2[ok], x2[ok]] = pal[6]
    y2, x2 = ys[sel], np.clip(xs[sel] + 1, 0, W - 1)
    img[y2, x2] = SPARK if not night else pal[6]
    # side and south shores: an earth-and-stone edge on the land, 4 pixels wide, so the water sits in a bed
    near_w = np.zeros_like(wm)
    dist_w = np.full((H, W), 99)
    for d in (4, 3, 2, 1):
        hit = shift(wm, 0, d) | shift(wm, 0, -d) | shift(wm, -d, 0)
        near_w |= hit
        dist_w[hit] = d
    edge = land & ~k & near_w & (cls != 6) & (cls != 14) & ~shift(wm, 1, 0) & ~shift(wm, 2, 0) & ~shift(wm, 3, 0)
    if edge.any():
        epal = np.array(BANK if not night else ROCK_N[:5])
        ecol = np.empty((H, W, 3), np.int16)
        ecol[:] = epal[3]
        ecol[dist_w == 1] = epal[1]                       # dark and damp at the water
        ecol[dist_w == 2] = epal[2]
        ecol[dist_w == 4] = epal[4]                       # the dry top, lit
        # stones set in the bank: little blocks with a lit top and a dark foot
        spal = np.array(STONE_B if not night else ROCK_N[1:5])
        sy, sx = marks((H, W), 5, seed + 66)
        for oy, ox, ci in ((0, 0, 3), (0, 1, 2), (0, 2, 2), (1, 0, 1), (1, 1, 1), (1, 2, 0)):
            y2, x2 = np.clip(sy + oy, 0, H - 1), np.clip(sx + ox, 0, W - 1)
            ok = edge[y2, x2] & (dist_w[y2, x2] <= 3)
            ecol[y2[ok], x2[ok]] = spal[ci]
        img[edge] = ecol[edge].astype(np.uint8)
        # grass hangs over the top of the bank here and there
        top_e = edge & (dist_w == 4)
        tuft = top_e & (rng.random((H, W)) < 0.45)
        img[tuft] = np.array(G3.GR[1][2]) if not night else np.array(R.MAT[11][1])
    # foam along every shore
    shore = wm & (shift(land, 0, 1) | shift(land, 0, -1) | shift(land, -1, 0) | shift(land, 1, 0))
    img[shore & (rng.random((H, W)) < 0.85)] = FOAM if not night else pal[6]
    # banks: earth and stone where land stands just north of the water, a wet dark line at the waterline
    bank = np.zeros_like(wm)
    for d in range(1, 6):
        bank |= wm & shift(land & ~k, d, 0)
    if bank.any():
        bpal = np.array(BANK if not night else ROCK_N[:5])
        from_land = np.zeros((H, W), int)
        cur = bank & shift(land, 1, 0); acc = cur.copy()
        for d in range(1, 6):
            cur = shift(cur, 1, 0) & bank & ~acc
            from_land[cur] = d; acc |= cur
        b = np.clip(3 - from_land // 2, 1, 4)
        bcol = bpal[b].copy()
        stones = (rng_noise((H, W), 4, seed + 65) > 0.62)
        spal = np.array(STONE_B if not night else ROCK_N[1:5])
        bcol[stones] = spal[np.clip(3 - from_land[stones] // 2, 0, 3)]
        bcol[(from_land == 0)] = bpal[4]
        roots = ((xx + yy * 3) % 11 == 0) & (from_land >= 1) & (from_land <= 3)
        bcol[roots] = bpal[1]
        img[bank] = bcol[bank]
        wet = wm & ~bank & shift(bank, 1, 0)
        img[wet] = bpal[0]
        shade = wm & ~bank & ~wet & (shift(bank, 2, 0) | shift(bank, 3, 0))
        img[shade] = (img[shade] * 0.8).astype(np.uint8)


def _reeds(img, cls, seed, night):
    if night:
        return
    H, W = cls.shape
    rng = np.random.default_rng(seed + 71)
    wm = cls == 7
    grass = np.isin(cls, [1, 2, 3, 4, 5])
    edge = grass & (shift(wm, 0, 1) | shift(wm, 0, -1) | shift(wm, -1, 0))
    ys, xs = np.nonzero(edge)
    stem = [(40, 92, 48), (70, 128, 56), (112, 164, 70)]
    head = [(70, 40, 24), (112, 70, 40), (150, 104, 62)]
    for y, x in zip(ys, xs):
        if rng.random() > 0.035:
            continue
        for j in range(rng.integers(2, 4)):                          # a clump of 2-3 stems
            sx = x + j * 2 - 2
            L = rng.integers(6, 11)
            for d in range(L):
                yy = y - d
                if 0 <= yy < H and 0 <= sx < W:
                    img[yy, sx] = stem[1] if d < L - 1 else stem[2]
                    if d == 0 and sx + 1 < W:
                        img[yy, sx + 1] = stem[0]
            if j % 2 == 0:                                            # a cattail head
                for d in range(3):
                    yy = y - L - d + 1
                    if 0 <= yy < H and 0 <= sx < W:
                        img[yy, sx] = head[1] if d else head[0]
                        if sx - 1 >= 0:
                            img[yy, sx - 1] = head[2] if d == 2 else head[1]


def edges(img, cls, seed, night=False):
    img = _prev_edges(img, cls, seed, night)
    k = cls == 8
    if k.any():
        ft = _cliff(img, cls, k, seed, night)
        _lip_and_vines(img, cls, k, ft, seed, night)
        _foot(img, cls, k, seed, night)
    _water(img, cls, seed, night)
    _reeds(img, cls, seed, night)
    return img


R.edges = edges
