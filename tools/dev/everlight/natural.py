"""Natural detail for Everlight's open ground (4 Dec 2026). Zachary, back on the twilight planet: "there was some
glitchies in the terrain and not enough details on the map, just empty grass fields didnt look natural".

Open grass was one even texture with things sprinkled evenly over it, so a big field read as empty. Real meadows
are patchy: lusher, darker grass where it's damp and shaded, dry yellowing grass in the open, flowers growing in
drifts of one kind, clover in patches, leaf litter under the trees, and thickets, boulders, stumps and young copses
here and there with open ground between. Three passes, called by the sector scripts:

    vary_ground(canvas, cls, seed, night, clear)    painted into the ground picture (no collision)
    natural_props(layer, cls, seed, night, clear)    sprites, clustered by a slow "fertility" noise; walk-through
    copses(g, cls, seed, avoid, n, night, clear)     small islands of forest on the plan itself: solid, like the forest

At night (Nightfall's sectors) the same passes give moss and glow specks instead of flowers, violet litter, and
night shrubs. Every shape is straight-edged or 45 degrees, nothing round.
"""
import os, re, random
import numpy as np
from scipy import ndimage as nd
from PIL import Image, ImageDraw
import render as R
import sprites as S
import leafy as LF
import ground_sd2 as G2

GRASS = (1, 2, 3, 4, 5)
NIGHT_GROUND = (11,)
T = 24
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..'))

FLOWER_DRIFTS = [((236, 96, 110), (255, 176, 184)), ((250, 214, 96), (255, 242, 176)), ((246, 246, 252), (255, 255, 255)),
                 ((176, 136, 236), (222, 200, 255)), ((250, 150, 70), (255, 204, 140)), ((118, 166, 240), (192, 220, 255))]
LITTER = [(150, 96, 48), (186, 124, 58), (122, 78, 44), (104, 112, 52), (168, 140, 64)]
LITTER_N = [(92, 70, 124), (70, 62, 104), (58, 84, 104), (110, 92, 140)]
DIRT = [(92, 58, 42), (132, 88, 58), (166, 118, 78), (196, 150, 104), (224, 186, 138)]


def _stamp(a, ys, xs, pts, col):
    H, W = a.shape[:2]
    for dy, dx in pts:
        yy, xx = ys + dy, xs + dx
        ok = (yy >= 0) & (yy < H) & (xx >= 0) & (xx < W)
        a[yy[ok], xx[ok]] = col


def _marks_in(mask, spacing, seed, keep=1.0):
    ys, xs = R.marks(mask.shape, spacing, seed)
    sel = mask[ys, xs]
    ys, xs = ys[sel], xs[sel]
    if keep < 1.0:
        r = np.random.default_rng(seed + 1).random(len(ys)) < keep
        ys, xs = ys[r], xs[r]
    return ys, xs


# ---------------------------------------------------------------- the ground itself
def vary_ground(canvas, cls, seed, night=False, clear=None):
    """Patches in the ground picture: lush and dry grass, clover, flower drifts, leaf litter by the trees, a few
    worn spots (by day); moss, silvered grass, glow specks and violet litter (by night)."""
    H, W = cls.shape
    a = np.array(canvas.convert('RGB')).astype(np.int16)
    kinds = (11, 12) if night else GRASS                      # at night the warden stone gets moss too
    ground = np.isin(cls, kinds)
    # The soft tone carries on through the places kept clear. Only the
    # tufts and flowers stop there, or its box shows in the grass.
    tint = ground & ~nd.binary_dilation(~ground, iterations=3)
    if clear is not None:
        ground &= ~clear
    core = ground & ~nd.binary_dilation(~np.isin(cls, kinds), iterations=3)     # off the rims and banks
    yy, xx = np.mgrid[0:H, 0:W]
    dith = ((yy + xx) & 1) == 0
    del yy, xx
    forest = cls == 0
    fd = nd.distance_transform_cdt(~forest, metric='chessboard').astype(np.float32)
    big = R.rng_noise((H, W), 84, seed + 501).astype(np.float32)
    damp = big - 0.22 * np.exp(-fd / 70.0)                    # damp and shaded near the trees
    lush = tint & ((damp < 0.20) | ((damp < 0.21) & dith))
    dry = tint & ~lush & ((big > 0.70) | ((big > 0.66) & dith))
    if night:
        a[lush] = (a[lush] * 0.7 + np.array((40, 84, 82)) * 0.3).astype(np.int16)        # moss
        a[dry] = (a[dry] * 0.85 + np.array((108, 114, 146)) * 0.15).astype(np.int16)     # silvered grass
    else:
        a[lush] = (a[lush] * np.array((0.89, 0.94, 0.95))).astype(np.int16)
        a[dry] = (a[dry] * 0.82 + np.array((214, 204, 116)) * 0.18).astype(np.int16)
        # Light through gaps in the canopy. Keep it in broad, stepped
        # patches, with shade falling away from the edge of the wood.
        from meadow import wash
        lit = .64*wash(cls.shape,26,seed+124,1.6) + .38*wash(cls.shape,8,seed+153,1.2)
        skirt = tint & (fd<105)
        flecks = skirt & (lit > .15+fd*.0013)
        shadow = skirt & (lit < -.04-fd*.0024)
        a[shadow] = a[shadow]*[.86,.91,.96] + (1,1,7)
        a[flecks] += [15,12,1]
        a[flecks & (lit>.275)] += [11,9,0]
    lush &= core
    dry &= core
    # texture to match: dark tufts in the lush, straw in the dry
    ys, xs = _marks_in(lush, 10, seed + 510)
    _stamp(a, ys, xs, [(0, 0), (0, 2), (1, 1), (1, 0), (1, 2)], (24, 52, 58) if night else (34, 72, 48))
    _stamp(a, ys, xs, [(-1, 0), (-2, 1)], (44, 92, 86) if night else (60, 112, 56))
    ys, xs = _marks_in(dry, 10, seed + 511)
    _stamp(a, ys, xs, [(0, 0), (-1, 0)], (150, 156, 188) if night else (200, 188, 106))
    _stamp(a, ys, xs, [(1, 0)], (70, 74, 100) if night else (134, 124, 64))
    # clover patches
    clover = core & ~dry & (R.rng_noise((H, W), 16, seed + 503) > 0.78)
    ys, xs = _marks_in(clover, 6, seed + 512)
    if night:
        _stamp(a, ys, xs, [(0, 0), (0, 2), (-1, 1)], (64, 112, 104)); _stamp(a, ys, xs, [(1, 1)], (26, 50, 56))
    else:
        _stamp(a, ys, xs, [(0, 0), (0, 2), (-1, 1)], (128, 184, 84)); _stamp(a, ys, xs, [(1, 1)], (50, 100, 52))
        k = np.random.default_rng(seed + 513).random(len(ys)) < 0.12           # white clover flowers
        _stamp(a, ys[k], xs[k], [(-1, 1)], (244, 244, 236))
    # flower drifts: each drift one kind of flower, the way wildflowers grow
    drift = core & ~lush & (R.rng_noise((H, W), 30, seed + 504) > 0.74)
    small = drift[::8, ::8]
    lab, n = nd.label(small)
    if n:
        rnd = random.Random(seed + 514)
        pick = np.array([0] + [rnd.randrange(len(FLOWER_DRIFTS)) for _ in range(n)])
        ys, xs = _marks_in(drift, 5, seed + 515, keep=0.48)
        which = pick[lab[np.minimum(ys // 8, lab.shape[0] - 1), np.minimum(xs // 8, lab.shape[1] - 1)]]
        for i, (head, lit) in enumerate(FLOWER_DRIFTS):
            sel = which == i
            if night:                                         # glow specks instead: cyan and violet
                col = (110, 230, 210) if i % 2 == 0 else (196, 156, 255)
                k = sel & (np.arange(len(ys)) % 3 == 0)
                _stamp(a, ys[k], xs[k], [(0, 0)], col)
                continue
            _stamp(a, ys[sel], xs[sel], [(1, 0)], (52, 100, 50))                  # stem
            _stamp(a, ys[sel], xs[sel], [(0, 0)], head)
            half = sel & (np.arange(len(ys)) % 2 == 0)
            _stamp(a, ys[half], xs[half], [(0, 1)], head)
            _stamp(a, ys[half], xs[half], [(-1, 0)], lit)
    # leaf litter and twigs under the forest edge
    band = ground & (fd > 0) & (fd <= 34)
    rng = np.random.default_rng(seed + 516)
    p = np.where(band, 0.048 * (1.0 - fd / 34.0), 0.0)
    hit = rng.random((H, W), dtype=np.float32) < p
    ys, xs = np.nonzero(hit)
    pal = LITTER_N if night else LITTER
    which = rng.integers(0, len(pal), len(ys))
    for i, col in enumerate(pal):
        sel = which == i
        _stamp(a, ys[sel], xs[sel], [(0, 0)], col)
        _stamp(a, ys[sel], xs[sel], [(0, 1)], tuple(int(c * 0.72) for c in col))
    ys, xs = np.nonzero(hit & (rng.random((H, W), dtype=np.float32) < 0.08))
    _stamp(a, ys, xs, [(0, 0), (1, 1), (2, 2)], (60, 48, 70) if night else (90, 60, 40))
    del p, hit
    out = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).convert('RGBA')
    canvas.paste(out)
    return canvas


# ---------------------------------------------------------------- sprites
def mushrooms(seed=0, night=False):
    """Two to four little mushrooms: flat-topped caps with 45-degree shoulders (no round caps), pale stems."""
    rnd = random.Random(seed)
    im = Image.new('RGBA', (16, 12), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    if night:
        caps = [((60, 170, 160), (120, 230, 210), (30, 90, 100))]
    else:
        caps = [((190, 60, 50), (232, 110, 90), (110, 30, 30)), ((150, 104, 64), (196, 150, 98), (90, 60, 36)),
                ((222, 196, 150), (244, 230, 196), (150, 120, 86))]
    base, lit, dark = rnd.choice(caps)
    for i in range(rnd.randint(2, 4)):
        x = 2 + i * 3 + rnd.randint(0, 1); hgt = rnd.randint(3, 6); w = rnd.choice((2, 3))
        top = 11 - hgt
        d.line([(x + w // 2, 11), (x + w // 2, top + 1)], fill=(226, 216, 196) if not night else (150, 170, 190))
        d.polygon([(x - 1, top + 1), (x, top - 1), (x + w, top - 1), (x + w + 1, top + 1)], fill=base)
        d.line([(x, top - 1), (x + w - 1, top - 1)], fill=lit)
        d.line([(x - 1, top + 1), (x + w + 1, top + 1)], fill=dark)
        if not night and base[0] > 180 and rnd.random() < 0.7:
            d.point((x + 1, top), fill=(250, 240, 230))
    return im


def branch(seed=0, night=False):
    """A fallen branch: a grey-brown stick at 45 degrees or flat, with a fork and a couple of leaves."""
    rnd = random.Random(seed)
    im = Image.new('RGBA', (18, 8), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    wood, hi = ((54, 46, 70), (96, 86, 118)) if night else ((96, 66, 44), (150, 112, 74))
    if rnd.random() < 0.5:
        d.line([(1, 6), (16, 6)], fill=wood); d.line([(2, 5), (14, 5)], fill=hi)
        d.line([(10, 5), (13, 2)], fill=wood)
    else:
        d.line([(2, 7), (8, 1)], fill=wood); d.line([(3, 7), (9, 1)], fill=hi); d.line([(6, 3), (12, 3)], fill=wood)
    leaf = LITTER_N[1] if night else LITTER[rnd.randrange(len(LITTER))]
    d.point([(13, 1), (14, 1), (5, 4)], fill=leaf)
    return im


def boulder_group(seed=0, night=False):
    """Two to four boulders of different sizes lying together, as rocks do."""
    rnd = random.Random(seed)
    pal = ((40, 42, 58), (62, 64, 84), (88, 90, 110), (120, 122, 142)) if night else \
          ((70, 68, 74), (104, 100, 104), (140, 136, 134), (176, 170, 164))
    rocks = [S.rock(rnd.randint(22, 34), rnd.randint(14, 20), pal, rnd.random())]
    for _ in range(rnd.randint(1, 3)):
        rocks.append(S.rock(rnd.randint(10, 18), rnd.randint(7, 12), pal, rnd.random()))
    w = sum(r.width for r in rocks) // 2 + 30
    h = max(r.height for r in rocks) + 8
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    order = [(0, w // 2 - rocks[0].width // 2, h - rocks[0].height - 3)]
    x_l, x_r = w // 2 - rocks[0].width // 2, w // 2 + rocks[0].width // 2
    for i, r in enumerate(rocks[1:], 1):
        if i % 2:
            x = max(0, x_l - r.width + 6); x_l = x
        else:
            x = min(w - r.width, x_r - 6); x_r = x + r.width
        order.append((i, x, h - r.height - rnd.randint(0, 6)))
    for i, x, y in sorted(order, key=lambda t: t[2]):          # back to front
        im.alpha_composite(rocks[i], (x, y))
    return im


def _place(layer, mask, per_tile, make, rnd, shadow=True):
    """Put about per_tile sprites per 24 x 24 tile of mask, each standing on the mask at both ends of its base."""
    H, W = mask.shape
    ys, xs = np.nonzero(mask[::12, ::12])
    if not len(ys):
        return
    count = int(len(ys) * per_tile / 4)
    for _ in range(count):
        i = rnd.randrange(len(ys))
        x = xs[i] * 12 + rnd.randint(0, 11); y = ys[i] * 12 + rnd.randint(0, 11)
        if not (0 <= x < W and 0 <= y < H and mask[y, x]):
            continue
        spr = make(rnd)
        x0, x1 = max(0, x - spr.width // 2), min(W - 1, x + spr.width // 2)
        if mask[y, x0] and mask[y, x1]:
            layer.add(spr, x, y, shadow=shadow)


def _moonlit(im):
    """A daylight sprite as it looks on the night side: darker and bluer."""
    a = np.array(im.convert('RGBA')).astype(np.float32)
    a[..., :3] = a[..., :3] * np.array([0.42, 0.44, 0.66]) + np.array([6, 6, 18])
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def natural_props(layer, cls, seed, night=False, clear=None, grass=GRASS):
    """Walk-through flowers, ferns and mushrooms. Large scenery and
    its solid footprint are added together in ecology.py."""
    H, W = cls.shape
    rnd = random.Random(seed + 700)
    kinds = NIGHT_GROUND if night else tuple(grass)
    ground = np.isin(cls, kinds)
    way = nd.binary_dilation(np.isin(cls, (6, 14, 16)), iterations=10)
    if clear is not None:
        ground &= ~clear
    ground &= ~way
    inner = ground & ~nd.binary_dilation(~np.isin(cls, kinds), iterations=8)
    forest = cls == 0
    fd = nd.distance_transform_cdt(~forest, metric='chessboard').astype(np.float32)
    fert = R.rng_noise((H, W), 110, seed + 701).astype(np.float32) + 0.3 * np.exp(-fd / 50.0)
    thick = inner & (fert > 0.74)
    edge = ground & (fd > 2) & (fd <= 26)
    fern_pal = dict(base=(40, 80, 92), mid=(30, 62, 76), light=(64, 116, 122)) if night else \
        dict(S.PINE, base=(70, 124, 58), mid=(52, 98, 50), light=(108, 158, 72), hi=(150, 190, 96))

    from settlers import sprite
    fern = (lambda r: S.fern(fern_pal, r.random())) if night else (lambda r: sprite('fern'))
    tall = [G2.tall_grass(i + 40, night) for i in range(8)]
    # thickets: ferns and tall grass close together
    _place(layer, thick, 0.16, fern, rnd)
    _place(layer, thick, 0.30, lambda r: r.choice(tall), rnd, shadow=False)
    if not night:
        _place(layer, thick, 0.05, lambda r: LF.flowers(r.randrange(999)), rnd)
    # undergrowth along the forest edge, so the trees don't stop like a wall
    _place(layer, edge, 0.30, fern, rnd)
    _place(layer, edge, 0.20, lambda r: r.choice(tall), rnd, shadow=False)
    _place(layer, edge, 0.035, lambda r: mushrooms(r.randrange(999), night), rnd, shadow=False)
    # out in the open: small branches and mushrooms
    _place(layer, ground, 0.012, lambda r: branch(r.randrange(999), night), rnd, shadow=False)
    _place(layer, inner & (fd < 120), 0.006, lambda r: mushrooms(r.randrange(999), night), rnd, shadow=False)


# ---------------------------------------------------------------- copses
OPEN_DAY = 'ghitf'
OPEN_NIGHT = 'n'


def copses(g, cls, seed, avoid=(), n=8, night=False, clear=None, gap=3, spacing=11, open_chars=None):
    """Small islands of trees out in the open: the tiles become forest ('F', class 0), so the forest painter plants
    trees there and they're solid to walk into. Each keeps `gap` open tiles all round it (never closing a way
    between a path and the forest) and keeps clear of every spot in `avoid` (tiles where people stand, look or are
    staged in a scene) and of the keep-clear boxes. Returns the tiles."""
    rnd = random.Random(seed + 800)
    Ht, Wt = len(g), len(g[0])
    ok = open_chars or (OPEN_NIGHT if night else OPEN_DAY)
    openm = np.zeros((Ht + 2, Wt + 2), bool)
    openm[1:-1, 1:-1] = np.array([[c in ok for c in row] for row in g])
    dist = nd.distance_transform_cdt(openm, metric='chessboard')[1:-1, 1:-1]
    bad = np.zeros((Ht, Wt), bool)
    for (x, y) in avoid:
        x, y = int(round(x)), int(round(y))
        bad[max(0, y - 5):y + 6, max(0, x - 5):x + 6] = True
    if clear is not None:
        ct = clear.reshape(Ht, T, Wt, T).any(axis=(1, 3))
        bad |= nd.binary_dilation(ct, iterations=3)
    cand = list(zip(*np.nonzero((dist >= gap + 2) & ~bad)))
    rnd.shuffle(cand)
    picks, tiles = [], []
    for (cy, cx) in cand:
        if len(picks) >= n:
            break
        if any(max(abs(cx - px), abs(cy - py)) < spacing for px, py in picks):
            continue
        w, h = rnd.randint(2, 5), rnd.randint(2, 4)
        x0, y0 = cx - w // 2, cy - h // 2
        box = [(x, y) for y in range(y0, y0 + h) for x in range(x0, x0 + w)]
        if w >= 3 and h >= 3:                     # cut the corners: an octagon of trees, not a square
            box = [(x, y) for (x, y) in box if not ((x in (x0, x0 + w - 1)) and (y in (y0, y0 + h - 1)))]
        if not all(0 <= x < Wt and 0 <= y < Ht and dist[y, x] > gap and not bad[y, x] for x, y in box):
            continue
        picks.append((cx, cy))
        for (x, y) in box:
            g[y][x] = 'F'
            # Keep every blocked tile centre but tuck in exposed corners
            # and break the one-pixel contact shadow under the last tree.
            patch = cls[y*T:(y+1)*T,x*T:(x+1)*T]
            yy, xx = np.ogrid[:T,:T]
            mask = np.ones(patch.shape,bool)
            for dx,sx in ((-1,xx),(1,T-1-xx)):
                for dy,sy in ((-1,yy),(1,T-1-yy)):
                    if (x+dx,y) not in box and (x,y+dy) not in box:
                        mask &= sx+sy > 9
            if (x,y+1) not in box:
                mask &= yy < T-np.rint(2+2*np.sin(.28*xx+x)).astype(int)
            patch[mask] = 0
            tiles.append((x, y))
    return tiles


# ---------------------------------------------------------------- where people stand (keep copses away)
def avoid_points(area):
    """Tiles that must stay open in this area: the villagers' stops and the look spots (tools/everlight.py), and
    where heart events, story scenes, festivals and dates put people (scripts/*.gd)."""
    pts = []
    ev = open(os.path.join(ROOT, 'tools', 'everlight.py')).read()
    roomvar = {'tidelight': 'E', 'upperlake': 'U', 'timber': 'TR', 'nightfall': 'N', 'warden': 'WH',
               'nightfall2': 'N2', 'nightfall3': 'N3', 'nightfall4': 'N4'}
    v = roomvar.get(area)
    if area == 'tidelight':
        pts += [(int(x), int(y)) for x, y in re.findall(r'\bout\((\d+), (\d+)\)', ev)]
        pts += [(19, 69), (68, 71)]
    pts += [(int(x), int(y)) for x, y in re.findall(r"\('%s', \((\d+), (\d+)\)\)" % area, ev)]
    if v:
        pts += [(float(x), float(y)) for x, y in re.findall(r"look\(%s, r\w+, [^,]+, ([\d.]+), ([\d.]+)" % v, ev)]
    for f in ('heart_events.gd', 'story_scenes.gd', 'festival_data.gd', 'spouse_data.gd'):
        src = open(os.path.join(ROOT, 'scripts', f)).read()
        parts = re.split(r'"area": ', src)
        for part in parts[1:]:
            if not part.startswith('"%s"' % area):
                continue
            pts += [(int(x), int(y)) for x, y in re.findall(r'\[\s*(\d+),\s*(\d+)', part)]
            pts += [(int(x), int(y)) for x, y in re.findall(r'"[^"]+",\s*(\d+),\s*(\d+)', part)]
    return pts


# ---------------------------------------------------------------- the village's terraces
def tidy_levels(g, cls):
    """The village plan has four kinds of grass (three terrace levels and the timber ground), but only some of the
    level changes have a stone bank. Where there was none, the painter drew a dark seam and changed the grass
    colour along a dead straight line, and a few banks came out as thin stone slivers standing on end (a north-south
    run of bank, one tile wide). Zachary saw these as terrain glitches. Now the grass is one ground (its variety
    comes from vary_ground), and a bank that is a narrow north-south sliver becomes grass; the real banks along the
    terraces stay."""
    k = cls == 8
    # a bank only makes sense running across the view (or at 45 degrees): pixels in a narrow run (under 37 px across)
    # that carries straight on down the same column for two tiles or more are a north-south sliver
    runs, _ = nd.label(k, structure=[[0, 0, 0], [1, 1, 1], [0, 0, 0]])
    width = np.bincount(runs.ravel())[runs]
    narrow = k & (width < 37)
    sliver = nd.binary_opening(narrow, structure=np.ones((48, 1), bool))
    sliver = nd.binary_dilation(sliver, structure=np.ones((1, 3), bool)) & k
    cls[sliver] = 255
    removed = int(sliver.sum())
    k = cls == 8
    lab, n = nd.label(k)
    for i, s_ in enumerate(nd.find_objects(lab), 1):          # and crumbs: banks smaller than a tile and a half
        if s_ is not None and (lab[s_] == i).sum() < 1.5 * T * T:
            cls[s_][lab[s_] == i] = 255
    hole = cls == 255
    if hole.any():
        grassy = np.isin(cls, GRASS)
        _, (iy, ix) = nd.distance_transform_edt(~grassy, return_indices=True)
        cls[hole] = cls[iy[hole], ix[hole]]
    cls[np.isin(cls, (2, 3, 4))] = 1
    for y in range(len(g)):
        for x in range(len(g[0])):
            if g[y][x] in 'hit':
                g[y][x] = 'g'
            if g[y][x] == 'k' and not (cls[y * T + 4:y * T + 20, x * T + 4:x * T + 20] == 8).any():
                g[y][x] = 'g'
    return removed


# ---------------------------------------------------------------- the village's rock highlands
SLAB = [(50, 46, 54), (80, 76, 80), (110, 104, 102), (132, 126, 118), (154, 146, 134), (184, 176, 160)]


def _facets(h, w, seed, area=1500):
    """Irregular cells: seeds scattered at random, each pixel taken by the nearest, measured as an octagon (so the
    borders run straight or at 45 degrees) stretched by the seed's own size. Returns the cell of each pixel and a
    slow-noise value per cell (to choose which cells group into outcrops)."""
    rng = np.random.default_rng(seed)
    n = max(4, h * w // area)
    py, px = rng.integers(0, h, n), rng.integers(0, w, n)
    sw, sh = rng.uniform(30, 62, n), rng.uniform(18, 34, n)
    best = np.full((h, w), 1e9, np.float32)
    cid = np.zeros((h, w), np.int32)
    for i in range(n):
        y0, y1 = max(0, py[i] - 90), min(h, py[i] + 90)
        x0, x1 = max(0, px[i] - 140), min(w, px[i] + 140)
        ly = (np.arange(y0, y1) - py[i])[:, None] / (sh[i] / 2.0)
        lx = (np.arange(x0, x1) - px[i])[None, :] / (sw[i] / 2.0)
        ax, ay = np.abs(lx), np.abs(ly)
        d = np.maximum(np.maximum(ax, ay), (ax + ay) * 0.72).astype(np.float32)
        sub = best[y0:y1, x0:x1]
        m = d < sub
        sub[m] = d[m]
        cid[y0:y1, x0:x1][m] = i
    field = R.rng_noise((h, w), 70, seed + 1)
    return cid, field[py, px]


def crags(canvas, cls, seed):
    """The bare grey ground beyond the village's forest (the plan's mountain rock) read as a flat field with pebbles.
    Now it's stony upland: gravel in broad lighter and darker drifts, flat outcrops of bedrock breaking through it
    (each with a lit top edge and a short dark step at its foot, straight and 45-degree edges), pale scree, and
    pockets of grass where soil has gathered."""
    import ground_sd4 as G4
    rock = cls == 9
    if not rock.any():
        return canvas
    ys, xs = np.nonzero(rock)
    y0, y1, x0, x1 = max(0, ys.min() - 4), ys.max() + 5, max(0, xs.min() - 4), xs.max() + 5
    sub = rock[y0:y1, x0:x1]
    h, w = sub.shape
    pal = np.array(SLAB)
    yy, xx = np.mgrid[0:h, 0:w]
    dith = ((yy + xx) & 1) == 0
    del yy, xx
    drift = R.rng_noise((h, w), 60, seed + 908)
    out = np.empty((h, w, 3), np.int16); out[:] = pal[3]
    out[(drift < 0.38) | ((drift < 0.42) & dith)] = pal[2]
    out[(drift > 0.66) | ((drift > 0.62) & dith)] = pal[4]
    grit = R.rng_noise((h, w), 2, seed + 901)
    out[grit > 0.8] = pal[4]
    out[grit < 0.14] = pal[1]
    out[(grit > 0.93) & (drift > 0.5)] = pal[5]
    # outcrops of bedrock breaking through: irregular faceted cells (scattered at random, measured so their borders
    # run straight or at 45 degrees); where the slow noise is high a few neighbouring cells together make an outcrop,
    # cracked along the borders between them, lit along its top edge, with a dark step at its foot
    cid, val = _facets(h, w, seed + 900)
    slab = val[cid] > 0.56
    tone = ((cid.astype(np.int64) * 2654435761) % 3).astype(np.int32)
    out[slab] = pal[2 + tone][slab]
    lit = slab & (grit > 0.72)
    out[lit] = pal[np.minimum(3 + tone, 5)][lit]
    out[slab & (grit < 0.12)] = pal[1]
    border = (cid != np.roll(cid, 1, axis=1)) | (cid != np.roll(cid, 1, axis=0))
    inner_crack = slab & border & np.roll(slab, 1, axis=1) & np.roll(slab, 1, axis=0)
    out[inner_crack] = pal[1]
    under_crack = slab & np.roll(inner_crack, 1, axis=0) & ~inner_crack
    out[under_crack] = pal[np.minimum(4 + tone, 5)][under_crack]                   # light catching the crack's lip
    top = slab & ~np.roll(slab, 1, axis=0)
    out[top | (slab & ~np.roll(slab, 2, axis=0))] = pal[5]                          # the outcrop's lit top edge
    step = np.zeros_like(slab)
    for k in range(1, 5):                                                          # the step down at its foot
        step |= np.roll(slab, k, axis=0)
    step &= ~slab
    out[step] = pal[1]
    out[step & ~np.roll(step, -1, axis=0)] = pal[0]
    scree = (R.rng_noise((h, w), 44, seed + 902) > 0.74) & ~slab & ~step
    out[scree & (grit > 0.4)] = pal[4]
    out[scree & (grit > 0.82)] = pal[5]
    pocket = (R.rng_noise((h, w), 30, seed + 905) > 0.72) & ~slab & ~step & ~scree  # grass where soil gathers
    out[pocket] = (70, 106, 58)
    out[pocket & (grit > 0.6)] = (104, 146, 70)
    out[pocket & (grit < 0.2)] = (46, 78, 50)
    a = np.array(canvas.convert('RGB'))
    view = a[y0:y1, x0:x1]
    view[sub] = out[sub].astype(np.uint8)
    a[y0:y1, x0:x1] = view
    canvas.paste(Image.fromarray(a).convert('RGBA'))
    return canvas


def crag_props(layer, cls, seed):
    """Boulders, scrub and a few hardy firs on the rock."""
    import trees2 as T2
    rnd = random.Random(seed + 950)
    rock = cls == 9
    inner = rock & ~nd.binary_dilation(~rock, iterations=10)
    clump = R.rng_noise(cls.shape, 90, seed + 951) > 0.6                 # firs and scrub grow in clumps
    from scree import stonelet
    _place(layer, inner, 0.015, lambda r: stonelet(r.randrange(999), True), rnd)
    _place(layer, inner & clump, 0.05, lambda r: LF.bush(r.randint(20, 30), r.randint(14, 20), LF.DUSK, r.randrange(999)), rnd)
    firs = [T2.conifer(w_, h_, 0, seed=s_) for (w_, h_, s_) in ((30, 50, 1), (36, 58, 3), (40, 64, 5), (28, 46, 6))]
    _place(layer, inner & clump, 0.06, lambda r: r.choice(firs), rnd)
    _place(layer, inner & clump, 0.08, lambda r: G2.tall_grass(r.randrange(99)), rnd, shadow=False)


def stone_props(layer, cls, seed):
    """Warden stone (the violet ground of Nightfall's old clearing) was one flat colour: rubble, moss and a few
    small crystals on it."""
    rnd = random.Random(seed + 980)
    stone = cls == 12
    inner = stone & ~nd.binary_dilation(~stone | np.isin(cls, (6, 14, 16)), iterations=8)
    pal = ((40, 36, 58), (64, 58, 86), (92, 84, 116), (126, 118, 150))
    _place(layer, inner, 0.05, lambda r: S.rock(r.randint(10, 20), r.randint(7, 12), pal, r.random()), rnd)
    _place(layer, inner, 0.03, lambda r: S.crystal(r.randint(10, 16), seed=r.random()), rnd)
    _place(layer, inner, 0.05, lambda r: G2.tall_grass(r.randrange(99), True), rnd, shadow=False)
