"""Art for the sunward dungeon (9 Dec 2026; docs: echo-landing-sunward-dungeon). Drawn in code, in the game's style:
hue-shifted ramps (cooler shadows, warmer lights), lit from the west / top left, each part outlined in its own darkest
colour, no dithering, straight and 45-degree edges.

    python3 tools/dev/sunward_art.py <repo>

Writes:
    art/lunar/sun_glass.png, sun_sand.png, anchor_floor.png            floors (48 x 48, seamless: 2 x 2 tiles)
    art/lunar/sunrock/{roof,roof_a,roof_b,wall,wall_a,wall_b}.png       red sun-rock (the flats and the canyons)
    art/lunar/anchor/{roof,roof_a,roof_b,wall,wall_a,wall_b}.png        the Anchor's violet stone and gold
    art/lunar/<prop>.png                                               the maps' props (SIZES in tools/sunward.py)
    art/stone_<band>_<n>.png, art/boulder_<band>.png                    rocks and boulders for each band
    art/precursor_ore.png, art/sun_cache.png                            the new veins (Precursor ore: the deep caverns too)
"""
import os
import random
import sys

import numpy as np
from PIL import Image, ImageDraw

ROOT = sys.argv[1] if len(sys.argv) > 1 else '.'
LUNAR = os.path.join(ROOT, 'art', 'lunar')
ART = os.path.join(ROOT, 'art')
T = 48

# ---------------------------------------------------------------- palettes (dark -> light, hue-shifted)
GLASS = [(150, 140, 150), (190, 182, 184), (222, 214, 206), (240, 233, 218), (252, 248, 236)]
SAND = [(150, 84, 62), (196, 124, 80), (222, 158, 102), (238, 186, 128), (250, 214, 160)]
ROCK = [(62, 26, 34), (104, 40, 40), (146, 62, 48), (182, 92, 60), (216, 132, 82), (240, 176, 118)]
CREAM = [(150, 104, 86), (196, 146, 108), (226, 186, 138), (246, 216, 168)]
VIOLET = [(34, 24, 54), (56, 42, 84), (84, 66, 118), (118, 100, 156), (156, 140, 192), (196, 184, 226)]
GOLD = [(110, 64, 24), (170, 110, 34), (222, 168, 58), (250, 214, 110), (255, 242, 190)]
CYAN = [(28, 70, 96), (44, 120, 150), (80, 186, 210), (150, 232, 244), (226, 252, 255)]


def rnd(seed):
    return random.Random(seed)


def save(img, path, rgb=False):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    (img.convert('RGB') if rgb else img).save(path)      # floors and wall materials are plain RGB, like the others


def wrap_put(a, x, y, c):
    a[y % a.shape[0], x % a.shape[1], :3] = c
    a[y % a.shape[0], x % a.shape[1], 3] = 255


def noise(w, h, cell, seed):
    """Smooth value noise that tiles (w, h divisible by cell)."""
    r = np.random.default_rng(seed)
    gw, gh = w // cell, h // cell
    g = r.random((gh, gw))
    ys, xs = np.mgrid[0:h, 0:w]
    fx, fy = xs / cell, ys / cell
    x0, y0 = np.floor(fx).astype(int), np.floor(fy).astype(int)
    tx, ty = fx - x0, fy - y0
    tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
    a = g[y0 % gh, x0 % gw]; b = g[y0 % gh, (x0 + 1) % gw]
    c = g[(y0 + 1) % gh, x0 % gw]; d = g[(y0 + 1) % gh, (x0 + 1) % gw]
    return (a * (1 - tx) + b * tx) * (1 - ty) + (c * (1 - tx) + d * tx) * ty


def ramp_fill(level, pal):
    """level: float array in 0..len(pal)-1 -> RGBA array."""
    idx = np.clip(np.round(level).astype(int), 0, len(pal) - 1)
    out = np.zeros(level.shape + (4,), np.uint8)
    out[..., :3] = np.array(pal, np.uint8)[idx]
    out[..., 3] = 255
    return out


def segs45(r, n, w, h, lmin=4, lmax=12):
    """n random crack paths made of straight and 45-degree steps, wrapping."""
    out = []
    for _ in range(n):
        x, y = r.randrange(w), r.randrange(h)
        d = r.choice([(1, 0), (0, 1), (1, 1), (1, -1)])
        path = []
        for _ in range(r.randint(2, 4)):
            for _ in range(r.randint(lmin, lmax)):
                path.append((x, y))
                x += d[0]; y += d[1]
            d = r.choice([(1, 0), (0, 1), (1, 1), (1, -1), (-1, 1)])
        out.append(path)
    return out


# ---------------------------------------------------------------- floors
def glass_floor(seed=11):
    """The Glass Flats: salt-glass crust, pale and blinding, split into plates by fine cracks, with glints."""
    r = rnd(seed)
    lvl = 2.6 + (noise(T, T, 12, seed) - .5) * 1.0 + (noise(T, T, 6, seed + 1) - .5) * .5
    a = ramp_fill(lvl, GLASS)
    for path in segs45(r, 7, T, T, 3, 9):
        for x, y in path:
            wrap_put(a, x, y, GLASS[0])
            wrap_put(a, x, y + 1, GLASS[4])          # the crack's sunlit lip below it
    for _ in range(14):                                # glints
        x, y = r.randrange(T), r.randrange(T)
        wrap_put(a, x, y, (255, 255, 250))
    for _ in range(10):                                # amber grains blown in
        x, y = r.randrange(T), r.randrange(T)
        wrap_put(a, x, y, (226, 176, 120))
    return Image.fromarray(a)


def sand_floor(seed=12):
    """The Sunscar Canyons: packed red sand in 45-degree wind ripples, pebbles, baked hardpan."""
    r = rnd(seed)
    ys, xs = np.mgrid[0:T, 0:T]
    ripple = ((xs + ys) % 8)
    lvl = 2.4 + (noise(T, T, 12, seed) - .5) * .9
    lvl = np.where(ripple == 0, lvl + .9, lvl)
    lvl = np.where(ripple == 1, lvl - .7, lvl)
    a = ramp_fill(lvl, SAND)
    for _ in range(9):
        x, y = r.randrange(T), r.randrange(T)
        wrap_put(a, x, y, SAND[0]); wrap_put(a, x + 1, y, SAND[1]); wrap_put(a, x, y - 1, SAND[3])
    for _ in range(5):
        x, y = r.randrange(T), r.randrange(T)
        wrap_put(a, x, y, (246, 198, 140))
    return Image.fromarray(a)


def anchor_floor(seed=13):
    """The Anchor: violet stone slabs a tile square, bevelled, with a gold inlay where four meet."""
    r = rnd(seed)
    a = ramp_fill(3.0 + (noise(T, T, 12, seed) - .5) * .6, VIOLET)
    for sy in (0, 24):
        for sx in (0, 24):
            for i in range(24):
                wrap_put(a, sx + i, sy, VIOLET[4])         # lit top edge
                wrap_put(a, sx, sy + i, VIOLET[4])         # lit west edge
                wrap_put(a, sx + i, sy + 23, VIOLET[1])    # shadowed bottom
                wrap_put(a, sx + 23, sy + i, VIOLET[1])    # shadowed east edge
            for _ in range(6):
                x, y = sx + r.randrange(3, 21), sy + r.randrange(3, 21)
                wrap_put(a, x, y, VIOLET[2])
    for dx, dy in ((-1, -1), (0, -1), (-1, 0), (0, 0)):   # a gold stud where four slabs meet
        wrap_put(a, 24 + dx, 24 + dy, GOLD[3])
        wrap_put(a, dx, dy, GOLD[3])
    wrap_put(a, 23, 23, GOLD[4]); wrap_put(a, -1, -1, GOLD[4])
    return Image.fromarray(a)


# ---------------------------------------------------------------- walls (roof = the top, wall = the face, 2 tiles)
def rock_roof(seed, crystal=False, drift=False):
    """The top of a sun-rock mass: baked plates split by 45-degree cracks, sand in the hollows."""
    r = rnd(seed)
    lvl = 1.9 + (noise(T, T, 12, seed) - .5) * 1.1 + (noise(T, T, 6, seed + 3) - .5) * .5
    a = ramp_fill(lvl, ROCK)
    for path in segs45(r, 6, T, T, 4, 10):
        for x, y in path:
            wrap_put(a, x, y, ROCK[0]); wrap_put(a, x, y + 1, ROCK[3])
    if drift:
        n = noise(T, T, 12, seed + 7)
        m = n > .66
        a[m, :3] = np.array(ROCK[3], np.uint8)
    if crystal:
        x, y = r.randrange(8, 40), r.randrange(8, 40)
        for dx, dy, c in ((0, 0, CYAN[3]), (1, 0, CYAN[2]), (0, 1, CYAN[2]), (1, 1, CYAN[1]), (-1, 1, CYAN[4]), (1, -1, CYAN[2])):
            wrap_put(a, x + dx, y + dy, c)
    return Image.fromarray(a)


def rock_wall(seed, variant=0):
    """A sun-rock face: strata in reds and cream, cracks straight down, darker toward the foot."""
    r = rnd(seed)
    ys, xs = np.mgrid[0:T, 0:T]
    band = (ys + (noise(T, T, 12, seed) * 4).astype(int)) // 6
    pal_cycle = [3, 2, 4, 2, 3, 1, 3, 2]
    lvl = np.array([pal_cycle[b % len(pal_cycle)] for b in band.ravel()], float).reshape(T, T)
    lvl += (noise(T, T, 6, seed + 1) - .5) * .6
    lvl -= np.clip((ys - 30) / 18.0, 0, 1) * 1.2           # darker toward the foot
    a = ramp_fill(lvl, ROCK)
    cream = (band % 5 == 2)
    a[cream, :3] = np.array(CREAM[1], np.uint8)
    a[cream & (ys % 6 == 0), :3] = np.array(CREAM[2], np.uint8)
    for _ in range(4 + variant * 2):
        x = r.randrange(T)
        y0 = r.randrange(T)
        for y in range(y0, y0 + r.randint(6, 16)):
            wrap_put(a, x, y, ROCK[0]); wrap_put(a, x - 1, y, ROCK[4] if y % 3 else ROCK[3])
    if variant == 2:                                       # a seam of sun-crystal
        x, y = r.randrange(10, 38), r.randrange(10, 30)
        for i in range(6):
            wrap_put(a, x + i, y + i // 2, CYAN[2 + (i % 2)])
            wrap_put(a, x + i, y + i // 2 + 1, CYAN[1])
    return Image.fromarray(a)


def anchor_roof(seed, variant=0):
    r = rnd(seed)
    a = ramp_fill(1.5 + (noise(T, T, 12, seed) - .5) * .5, VIOLET)
    for y in (0, 24):                                      # big panels, quiet joints, a gold stud where they meet
        for x in range(T):
            wrap_put(a, x, y, VIOLET[0]); wrap_put(a, x, y + 1, VIOLET[2])
    for x in (0, 24):
        for y in range(T):
            wrap_put(a, x, y, VIOLET[0]); wrap_put(a, x + 1, y, VIOLET[2])
    for x, y in ((0, 0), (24, 0), (0, 24), (24, 24)):
        wrap_put(a, x, y, GOLD[3]); wrap_put(a, x + 1, y, GOLD[2]); wrap_put(a, x, y + 1, GOLD[1])
    if variant:
        cx, cy = 12 + 24 * (variant - 1), 12
        for dx, dy, c in ((0, -2, CYAN[4]), (-1, -1, CYAN[3]), (0, -1, CYAN[3]), (1, -1, CYAN[2]), (-1, 0, CYAN[2]),
                          (0, 0, CYAN[3]), (1, 0, CYAN[1]), (0, 1, CYAN[1])):
            wrap_put(a, cx + dx, cy + dy, c)
    return Image.fromarray(a)


def anchor_wall(seed, variant=0):
    """The Anchor's walls: dressed violet blocks, a gold band, and glowing crystal set in the stone."""
    r = rnd(seed)
    ys, xs = np.mgrid[0:T, 0:T]
    lvl = 3.0 + (noise(T, T, 12, seed) - .5) * .5 - np.clip((ys - 30) / 18.0, 0, 1) * 1.0
    a = ramp_fill(lvl, VIOLET)
    for row in range(0, T, 12):                            # courses of blocks, joints staggered
        off = 0 if (row // 12) % 2 == 0 else 12
        for x in range(T):
            wrap_put(a, x, row, VIOLET[1]); wrap_put(a, x, row + 1, VIOLET[4])
        for x in range(off, T + off, 24):
            for y in range(row, row + 12):
                wrap_put(a, x, y, VIOLET[1]); wrap_put(a, x + 1, y, VIOLET[4])
    for x in range(T):                                     # the gold band
        for y, c in ((8, GOLD[3]), (9, GOLD[2]), (10, GOLD[1])):
            wrap_put(a, x, y, c)
    if variant:
        cx, cy = r.randrange(8, 40), r.randrange(18, 34)
        for dx, dy, c in ((0, -2, CYAN[4]), (0, -1, CYAN[3]), (-1, 0, CYAN[3]), (0, 0, CYAN[4]), (1, 0, CYAN[2]),
                          (0, 1, CYAN[2]), (0, 2, CYAN[1])):
            wrap_put(a, cx + dx, cy + dy, c)
    return Image.fromarray(a)


# ---------------------------------------------------------------- sprites
def outline(img, darken=0.45):
    a = np.array(img)
    al = a[..., 3] > 0
    out = a.copy()
    H, W = al.shape
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        src = np.zeros_like(al)
        nb = np.zeros_like(a)
        ys = slice(max(dy, 0), H + min(dy, 0)); yd = slice(max(-dy, 0), H + min(-dy, 0))
        xs = slice(max(dx, 0), W + min(dx, 0)); xd = slice(max(-dx, 0), W + min(-dx, 0))
        src[yd, xd] = al[ys, xs]
        nb[yd, xd] = a[ys, xs]
        m = src & ~al & (out[..., 3] == 0)
        out[m, :3] = (nb[m, :3].astype(float) * darken).astype(np.uint8)
        out[m, 3] = 255
    return Image.fromarray(out)


def lump(w, h, pal, seed, flat=False):
    """A rock lump with 45-degree shoulders, lit from the top left: pal is a 5+ step ramp."""
    r = rnd(seed)
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    top = h // 3 if not flat else h // 2
    c = min(w, h - top) // 3
    pts = [(1 + c, top), (w - 2 - c, top + r.randint(0, 2)), (w - 2, top + c), (w - 2, h - 2), (1, h - 2), (1, top + c)]
    d.polygon(pts, fill=pal[2])
    d.polygon([(w // 2, top + 1), (w - 2 - c, top + 1), (w - 2, top + c), (w - 2, h - 2), (w // 2 + 2, h - 2)], fill=pal[1])
    d.polygon([(1 + c, top), (w // 2, top), (w // 2 - 3, top + c), (2, top + c + 1)], fill=pal[3])
    d.line([(1 + c, top), (w // 2 - 1, top)], fill=pal[4])
    d.line([(2, top + c), (1 + c, top + 1)], fill=pal[4])
    d.line([(2, h - 3), (w - 3, h - 3)], fill=pal[0])
    for _ in range(3 if h - top > 9 else 0):
        x = r.randrange(4, w - 4); y = r.randrange(top + 3, h - 4)
        d.line([(x, y), (x + 2, y + 2)], fill=pal[0])
    return outline(im)


def node_sheet(whole, rubble):
    """art/<node>.png: 48 x 24, the whole rock and its rubble."""
    im = Image.new('RGBA', (48, 24), (0, 0, 0, 0))
    im.alpha_composite(whole, ((24 - whole.width) // 2, 24 - whole.height))
    im.alpha_composite(rubble, (24 + (24 - rubble.width) // 2, 24 - rubble.height))
    return im


def rubble(pal, seed):
    r = rnd(seed)
    im = Image.new('RGBA', (20, 8), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for _ in range(5):
        x = r.randrange(1, 15); y = r.randrange(3, 6)
        d.rectangle([x, y, x + 2, y + 1], fill=pal[2]); d.point((x, y), fill=pal[3]); d.point((x + 2, y + 1), fill=pal[0])
    return outline(im)


def crystals_on(im, pts, pal=CYAN, glow=True):
    """Little 45-degree crystal prisms on a sprite: pts = [(x_base, y_base, height)]."""
    d = ImageDraw.Draw(im)
    for x, y, h in pts:
        d.polygon([(x, y), (x + 2, y - 2), (x + 2, y - h), (x, y - h - 2), (x - 2, y - h), (x - 2, y - 2)], fill=pal[2])
        d.line([(x - 2, y - h), (x - 2, y - 2)], fill=pal[3])
        d.line([(x, y - h - 2), (x - 2, y - h)], fill=pal[4])
        d.line([(x + 2, y - h), (x + 2, y - 2)], fill=pal[1])
        d.point((x - 1, y - h), fill=pal[4])
    return im


GREY = [(40, 36, 50), (70, 64, 84), (104, 98, 120), (140, 134, 158), (178, 172, 196)]      # plain cavern rock
VIOLET_GLOW = [(70, 50, 120), (118, 92, 186), (166, 140, 230), (210, 196, 250), (246, 240, 255)]


def precursor_vein(seed=31):
    """Precursor ore (10 Dec): grey rock with violet Precursor crystal pushing out of it and threads of gold. One
    picture for both places it's found (the deep caverns and the Glare), so the rock is a plain grey-violet."""
    w = lump(22, 18, GREY, seed)
    d = ImageDraw.Draw(w)
    r = rnd(seed)
    for _ in range(3):
        x, y = r.randrange(4, 17), r.randrange(10, 15)
        d.line([(x, y), (x + 3, y - 3)], fill=GOLD[2]); d.point((x + 3, y - 3), fill=GOLD[4])
    crystals_on(w, [(7, 9, 4), (12, 8, 6), (16, 10, 3)], VIOLET_GLOW)
    return node_sheet(outline(w), rubble(GREY, seed))


def cache_node(seed=33):
    """A crystal cache: a cluster of sun-crystal grown out of the rock, glowing."""
    base = lump(22, 10, ROCK[1:], seed, flat=True)
    im = Image.new('RGBA', (22, 24), (0, 0, 0, 0))
    im.alpha_composite(base, (0, 14))
    crystals_on(im, [(6, 17, 7), (11, 16, 12), (16, 17, 8), (9, 19, 4), (14, 19, 5)])
    im = outline(im)
    sheet = node_sheet(im, rubble(CYAN, seed))
    return sheet


def band_stones(pal, seed):
    out = []
    for i in range(3):
        w, h = (16, 12) if i == 0 else ((18, 14) if i == 1 else (14, 11))
        out.append(node_sheet(lump(w, h, pal, seed + i), rubble(pal, seed + 10 + i)))
    return out


def boulder(pal, seed, crystal=False):
    im = lump(44, 36, pal, seed)
    if crystal:
        crystals_on(im, [(30, 22, 6), (34, 24, 4)])
    canvas = Image.new('RGBA', (48, 40), (0, 0, 0, 0))
    canvas.alpha_composite(im, (2, 4))
    return canvas


# props ---------------------------------------------------------
def glass_spire(seed=41):
    """A spire of sun-glass, 1 x 2 tiles: a tall clear prism that catches the light."""
    im = Image.new('RGBA', (24, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    pal = [(150, 170, 190), (196, 214, 226), (232, 240, 244), (250, 252, 255)]
    d.polygon([(12, 4), (17, 9), (17, 44), (7, 44), (7, 9)], fill=pal[1])
    d.polygon([(12, 4), (12, 44), (7, 44), (7, 9)], fill=pal[2])
    d.line([(7, 9), (7, 44)], fill=pal[3]); d.line([(8, 8), (12, 4)], fill=pal[3])
    d.line([(16, 10), (16, 43)], fill=pal[0])
    d.polygon([(4, 30), (6, 28), (6, 44), (2, 44), (2, 32)], fill=pal[1])
    d.polygon([(19, 34), (21, 36), (21, 44), (17, 44), (17, 36)], fill=pal[0])
    d.line([(3, 45), (21, 45)], fill=ROCK[2])
    return outline(im)


def dead_tree(seed=42):
    """A bleached dead tree, 2 x 3 tiles: bare branches at 45 degrees."""
    im = Image.new('RGBA', (48, 72), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    bone = [(120, 100, 96), (176, 156, 140), (220, 204, 184), (244, 234, 214)]
    d.rectangle([21, 34, 26, 70], fill=bone[1]); d.line([(21, 34), (21, 70)], fill=bone[2]); d.line([(26, 34), (26, 70)], fill=bone[0])
    for (x0, y0, dx, n) in ((21, 40, -1, 12), (26, 30, 1, 14), (22, 24, -1, 10), (25, 20, 1, 8), (23, 34, 0, 16)):
        x, y = x0, y0
        for i in range(n):
            d.rectangle([x, y, x + 2, y + 1], fill=bone[2] if dx <= 0 else bone[1])
            x += dx; y -= 1
    d.polygon([(16, 70), (21, 66), (26, 66), (31, 70)], fill=bone[1])
    return outline(im)


def anchor_pillar(seed=43):
    """A Precursor crystal pillar, 1 x 3 tiles: gold foot and cap, a glowing crystal shaft."""
    im = Image.new('RGBA', (24, 72), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.polygon([(4, 62), (20, 62), (22, 66), (22, 70), (2, 70), (2, 66)], fill=GOLD[2])
    d.line([(3, 66), (21, 66)], fill=GOLD[3]); d.line([(2, 70), (22, 70)], fill=GOLD[0])
    d.rectangle([7, 14, 17, 61], fill=CYAN[2])
    d.rectangle([7, 14, 10, 61], fill=CYAN[3]); d.line([(7, 14), (7, 61)], fill=CYAN[4]); d.rectangle([15, 14, 17, 61], fill=CYAN[1])
    for y in range(20, 60, 9):
        d.line([(8, y), (16, y + 4)], fill=CYAN[4])
    d.polygon([(4, 6), (20, 6), (22, 10), (22, 14), (2, 14), (2, 10)], fill=GOLD[2])
    d.line([(3, 10), (21, 10)], fill=GOLD[4]); d.line([(2, 14), (22, 14)], fill=GOLD[0])
    d.polygon([(10, 1), (14, 1), (16, 6), (8, 6)], fill=GOLD[3])
    return outline(im)


def dead_lens(seed=44):
    """A dead Precursor lens on a stand, 2 x 2 tiles: a cracked dark crystal disc in a gold frame (octagonal)."""
    im = Image.new('RGBA', (48, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    oc = lambda x0, y0, x1, y1, c: [(x0 + c, y0), (x1 - c, y0), (x1, y0 + c), (x1, y1 - c), (x1 - c, y1), (x0 + c, y1), (x0, y1 - c), (x0, y0 + c)]
    d.polygon(oc(8, 2, 40, 34, 9), fill=GOLD[2])
    d.polygon(oc(11, 5, 37, 31, 7), fill=VIOLET[1])
    d.polygon(oc(13, 7, 35, 29, 6), fill=(60, 72, 104))
    d.line([(16, 10), (22, 16), (22, 24), (30, 28)], fill=VIOLET[4])
    d.line([(14, 8), (18, 8)], fill=(120, 136, 170))
    d.rectangle([21, 34, 27, 42], fill=GOLD[1]); d.line([(21, 34), (21, 42)], fill=GOLD[3])
    d.polygon([(12, 42), (36, 42), (38, 46), (10, 46)], fill=GOLD[2]); d.line([(10, 46), (38, 46)], fill=GOLD[0])
    return outline(im)


def waystone(seed=45):
    """The way back: a Precursor waystone, 1 x 2 tiles, a gold-ringed crystal that glows warm."""
    im = Image.new('RGBA', (24, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.polygon([(5, 40), (19, 40), (21, 44), (21, 46), (3, 46), (3, 44)], fill=ROCK[3])
    d.line([(3, 44), (21, 44)], fill=ROCK[4]); d.line([(3, 46), (21, 46)], fill=ROCK[1])
    d.polygon([(8, 12), (16, 12), (18, 16), (18, 40), (6, 40), (6, 16)], fill=ROCK[2])
    d.polygon([(8, 12), (12, 12), (11, 40), (6, 40), (6, 16)], fill=ROCK[3])
    d.line([(6, 16), (6, 40)], fill=ROCK[4]); d.line([(17, 16), (17, 40)], fill=ROCK[1])
    d.rectangle([6, 24, 18, 26], fill=GOLD[2]); d.line([(6, 24), (18, 24)], fill=GOLD[4])
    d.polygon([(12, 2), (16, 6), (16, 12), (12, 14), (8, 12), (8, 6)], fill=GOLD[3])
    d.polygon([(12, 2), (12, 14), (8, 12), (8, 6)], fill=GOLD[4])
    d.point((10, 7), fill=(255, 255, 240))
    return outline(im)


def kindler():
    """The Kindler: a cracked crystal Custodian, 3 x 4 tiles, dim gold-white light in its heart, in a gold cradle."""
    im = Image.new('RGBA', (72, 96), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    pal = [(110, 80, 70), (170, 120, 86), (226, 176, 110), (250, 220, 160), (255, 246, 220)]
    d.polygon([(10, 82), (62, 82), (66, 88), (66, 92), (6, 92), (6, 88)], fill=GOLD[2])
    d.line([(7, 88), (65, 88)], fill=GOLD[3]); d.line([(6, 92), (66, 92)], fill=GOLD[0])
    d.polygon([(36, 4), (52, 20), (54, 60), (44, 80), (28, 80), (18, 60), (20, 20)], fill=pal[2])
    d.polygon([(36, 4), (36, 80), (28, 80), (18, 60), (20, 20)], fill=pal[3])
    d.polygon([(36, 4), (52, 20), (54, 60), (44, 80), (40, 80), (42, 40)], fill=pal[1])
    d.line([(20, 20), (36, 4)], fill=pal[4]); d.line([(18, 60), (20, 20)], fill=pal[4])
    for pts in (((30, 18), (34, 30), (30, 42), (34, 56)), ((44, 26), (40, 36), (44, 50))):   # cracks
        d.line(pts, fill=pal[0], width=1)
    d.polygon([(36, 40), (42, 46), (36, 56), (30, 46)], fill=(255, 250, 230))
    d.polygon([(36, 43), (39, 46), (36, 52), (33, 46)], fill=(255, 214, 120))
    for x, y in ((12, 70), (58, 66), (10, 50), (62, 40)):        # shards fallen from it
        d.polygon([(x, y), (x + 3, y + 3), (x, y + 8), (x - 3, y + 3)], fill=pal[2])
    return outline(im)


# ---------------------------------------------------------------- item icons (24 x 24) and two decor pieces
FIRST_ICON = 357          # art/items.png: the Glare's icons follow the gloak's (scripts/item_data.gd "icon")
ICONS = ['precursor_ore', 'sun_crystal', 'precursor_shard', 'precursor_alloy', 'sun_garnet', 'dawn_opal',
         'glass_carapace', 'cinder_hide', 'ember_dust', 'sentinel_core', 'glare_visor', 'sunstride_boots', 'sunfire_ring',
         'precursor_plate', 'kindler_spark', 'precursor_sword', 'precursor_spear', 'sun_lamp', 'sunstone']


def _ic():
    im = Image.new('RGBA', (24, 24), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def gem(d, cx, cy, r, pal):
    d.polygon([(cx, cy - r), (cx + r, cy), (cx, cy + r), (cx - r, cy)], fill=pal[1])
    d.polygon([(cx, cy - r), (cx, cy + r), (cx - r, cy)], fill=pal[2])
    d.line([(cx - r + 1, cy), (cx, cy - r + 1)], fill=pal[3])
    d.point((cx - 1, cy - r // 2), fill=pal[-1])


def bar(d, pal):
    d.polygon([(4, 12), (16, 8), (21, 11), (9, 16)], fill=pal[2])
    d.polygon([(4, 12), (9, 16), (9, 19), (4, 15)], fill=pal[1])
    d.polygon([(9, 16), (21, 11), (21, 14), (9, 19)], fill=pal[0])
    d.line([(5, 12), (15, 8)], fill=pal[3])


def icon(name):
    im, d = _ic()
    if name == 'precursor_ore':
        im.alpha_composite(lump(20, 14, GREY, 81), (2, 9))
        crystals_on(im, [(7, 14, 5), (12, 13, 8), (16, 15, 4)], VIOLET_GLOW)
        d = ImageDraw.Draw(im)
        d.line([(5, 19), (8, 16)], fill=GOLD[3]); d.line([(14, 20), (17, 17)], fill=GOLD[3])
    elif name == 'sun_crystal':
        crystals_on(im, [(9, 20, 8), (14, 21, 11), (18, 21, 6)])
    elif name == 'precursor_shard':
        d.polygon([(12, 2), (17, 9), (15, 21), (9, 21), (7, 9)], fill=(150, 120, 220))
        d.polygon([(12, 2), (12, 21), (9, 21), (7, 9)], fill=(196, 176, 246))
        d.line([(8, 9), (12, 3)], fill=(240, 232, 255)); d.point((11, 8), fill=(255, 255, 255))
        d.line([(15, 10), (14, 20)], fill=(100, 70, 170))
    elif name == 'precursor_alloy':
        bar(d, [(70, 50, 110), (130, 100, 190), (190, 170, 236), (236, 228, 255)])
        d.line([(8, 13), (17, 10)], fill=GOLD[3])
    elif name == 'sun_garnet':
        gem(d, 12, 12, 8, [(90, 20, 20), (170, 40, 40), (230, 90, 70), (255, 180, 150), (255, 240, 230)])
    elif name == 'sunstone':                                       # (10 Dec) the Flats' gem: gold, glittering
        d.polygon(oct_pts(5, 5, 19, 19, 4), fill=GOLD[1])
        d.polygon([(9, 5), (15, 5), (19, 9), (12, 12), (5, 9)], fill=GOLD[3])
        d.polygon([(5, 9), (12, 12), (9, 19), (5, 15)], fill=GOLD[2])
        d.line([(9, 5), (5, 9)], fill=GOLD[4])
        for x, y in ((11, 8), (14, 14), (9, 15)):
            d.point((x, y), fill=(255, 255, 240))
        d.point((15, 10), fill=(214, 110, 50))
    elif name == 'dawn_opal':
        gem(d, 12, 12, 8, [(160, 120, 110), (236, 180, 150), (250, 214, 200), (255, 240, 236), (255, 255, 255)])
        d.point([(10, 11), (13, 14)], fill=(150, 220, 236))
    elif name == 'glass_carapace':
        d.polygon(oct_pts(4, 6, 20, 18, 4), fill=(128, 168, 190)); d.polygon(oct_pts(4, 6, 15, 14, 4), fill=(190, 222, 232))
        d.line([(12, 6), (12, 18)], fill=(70, 96, 120)); d.line([(8, 6), (5, 9)], fill=(236, 248, 250))
    elif name == 'cinder_hide':
        d.polygon([(4, 7), (19, 5), (21, 17), (6, 19)], fill=(54, 44, 50)); d.polygon([(4, 7), (14, 6), (8, 14)], fill=(82, 68, 72))
        for p in ((8, 12), (13, 9), (15, 15)):
            d.line([p, (p[0] + 3, p[1] - 3)], fill=(255, 150, 60))
    elif name == 'ember_dust':
        for x, y, c in ((8, 14, (230, 96, 30)), (13, 10, (255, 170, 60)), (15, 16, (230, 96, 30)), (10, 18, (255, 200, 90)),
                        (16, 12, (255, 236, 160)), (11, 13, (255, 236, 160))):
            d.rectangle([x, y, x + 1, y + 1], fill=c)
        d.polygon([(5, 20), (19, 20), (17, 22), (7, 22)], fill=(110, 60, 40))
    elif name == 'sentinel_core':
        d.polygon(oct_pts(4, 4, 20, 20, 5), fill=GOLD[2]); d.polygon(oct_pts(7, 7, 17, 17, 3), fill=CYAN[1])
        d.polygon(oct_pts(8, 8, 14, 14, 2), fill=CYAN[2]); d.point((10, 10), fill=CYAN[4])
    elif name == 'glare_visor':
        d.polygon([(3, 10), (21, 10), (20, 15), (4, 15)], fill=GOLD[2]); d.polygon([(5, 11), (19, 11), (18, 14), (6, 14)], fill=(60, 50, 90))
        d.line([(6, 12), (11, 12)], fill=(160, 140, 220)); d.line([(3, 10), (21, 10)], fill=GOLD[3])
    elif name == 'sunstride_boots':
        for x in (3, 12):
            d.polygon([(x, 6), (x + 6, 6), (x + 6, 16), (x + 9, 18), (x + 9, 20), (x, 20)], fill=(150, 66, 52))
            d.line([(x, 6), (x, 20)], fill=(214, 128, 78)); d.rectangle([x, 11, x + 6, 12], fill=GOLD[2])
    elif name == 'sunfire_ring':
        d.polygon(oct_pts(5, 8, 19, 22, 4), fill=GOLD[2]); d.polygon(oct_pts(8, 11, 16, 19, 2), fill=(0, 0, 0, 0))
        d.line([(7, 9), (11, 9)], fill=GOLD[4])
        gem(d, 12, 6, 4, [(150, 40, 20), (230, 96, 30), (255, 170, 60), (255, 236, 160), (255, 255, 230)])
    elif name == 'precursor_plate':
        d.polygon([(5, 4), (19, 4), (21, 9), (19, 21), (5, 21), (3, 9)], fill=(84, 66, 118))
        d.polygon([(5, 4), (12, 4), (12, 21), (5, 21), (3, 9)], fill=(118, 100, 156))
        d.line([(12, 5), (12, 20)], fill=GOLD[2]); d.line([(4, 9), (20, 9)], fill=GOLD[2])
        gem(d, 12, 14, 3, CYAN + [(255, 255, 255)])
    elif name == 'kindler_spark':
        d.polygon([(12, 3), (17, 10), (15, 20), (9, 20), (7, 10)], fill=(226, 176, 110))
        d.polygon([(12, 3), (12, 20), (9, 20), (7, 10)], fill=(250, 220, 160))
        d.polygon([(12, 9), (14, 12), (12, 16), (10, 12)], fill=(255, 250, 230))
    elif name in ('precursor_sword', 'precursor_spear'):
        if name == 'precursor_sword':
            d.polygon([(17, 3), (20, 4), (9, 15), (7, 13)], fill=(196, 176, 246)); d.line([(18, 3), (8, 13)], fill=(240, 232, 255))
            d.line([(5, 12), (11, 18)], fill=GOLD[2], width=2); d.line([(4, 19), (7, 16)], fill=(84, 66, 118), width=2)
        else:
            d.line([(3, 21), (17, 7)], fill=(84, 66, 118), width=2)
            d.polygon([(16, 4), (21, 3), (20, 8), (17, 9)], fill=(196, 176, 246)); d.point((19, 4), fill=(255, 255, 255))
            d.line([(15, 9), (18, 12)], fill=GOLD[2])
    elif name == 'sun_lamp':
        im.alpha_composite(sun_lamp().resize((12, 24), Image.NEAREST), (6, 0))
    return outline(im)


def oct_pts(x0, y0, x1, y1, c):
    return [(x0 + c, y0), (x1 - c, y0), (x1, y0 + c), (x1, y1 - c), (x1 - c, y1), (x0 + c, y1), (x0, y1 - c), (x0, y0 + c)]


def sun_lamp():
    """A sun-crystal lamp (1 x 2 tiles): a cluster of sun-crystal on a gold stand, warm from inside."""
    im = Image.new('RGBA', (20, 44), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.polygon([(4, 38), (16, 38), (18, 42), (2, 42)], fill=(214, 190, 120)); d.line([(2, 42), (18, 42)], fill=(150, 120, 70))
    d.rectangle([8, 18, 11, 38], fill=(214, 190, 120)); d.line([(8, 18), (8, 38)], fill=(248, 236, 190))
    crystals_on(im, [(6, 20, 8), (10, 19, 13), (14, 20, 7)], [(150, 110, 40), (210, 160, 60), (250, 214, 120), (255, 240, 190), (255, 252, 236)])
    return outline(im)


def kindler_spark_decor():
    im = Image.new('RGBA', (20, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.polygon([(4, 18), (16, 18), (18, 22), (2, 22)], fill=GOLD[2]); d.line([(2, 22), (18, 22)], fill=GOLD[0])
    d.polygon([(10, 2), (15, 9), (13, 18), (7, 18), (5, 9)], fill=(226, 176, 110))
    d.polygon([(10, 2), (10, 18), (7, 18), (5, 9)], fill=(250, 220, 160))
    d.polygon([(10, 8), (12, 11), (10, 15), (8, 11)], fill=(255, 250, 230))
    return outline(im)


def way_on():
    """The way on to the next leg (where a sun-rock stood): a cleft in the ground, light pouring up out of it."""
    im = Image.new('RGBA', (24, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.polygon(oct_pts(2, 6, 22, 20, 5), fill=(70, 30, 30))
    d.polygon(oct_pts(5, 9, 19, 17, 3), fill=(230, 140, 60))
    d.polygon(oct_pts(8, 11, 16, 15, 2), fill=(255, 226, 150))
    d.line([(7, 6), (17, 6)], fill=(160, 80, 60))
    return outline(im)


def precursor_cache():
    """The Glare's treasure legs: a Precursor cache, two frames (shut, open), 24 x 24 each."""
    sheet = Image.new('RGBA', (48, 24), (0, 0, 0, 0))
    for f in range(2):
        im = Image.new('RGBA', (24, 24), (0, 0, 0, 0))
        d = ImageDraw.Draw(im)
        d.polygon(oct_pts(2, 10, 21, 22, 2), fill=VIOLET[2])          # the casket
        d.polygon(oct_pts(2, 10, 11, 22, 2), fill=VIOLET[3])
        d.line([(3, 16), (20, 16)], fill=GOLD[2]); d.line([(11, 11), (11, 21)], fill=GOLD[1])
        if f == 0:
            d.polygon([(1, 10), (5, 5), (18, 5), (22, 10)], fill=VIOLET[3])   # the lid, shut, a crystal set in it
            d.polygon([(1, 10), (5, 5), (11, 5), (11, 10)], fill=VIOLET[4])
            d.line([(5, 5), (18, 5)], fill=GOLD[3])
            gem(d, 11, 8, 3, CYAN + [(255, 255, 255)])
        else:
            d.polygon([(4, 10), (19, 10), (17, 13), (6, 13)], fill=VIOLET[0])  # open: dark inside, light rising
            d.polygon([(3, 2), (20, 2), (19, 6), (4, 6)], fill=VIOLET[3]); d.line([(3, 2), (20, 2)], fill=GOLD[3])
            for x in (8, 12, 15):
                d.point((x, 9), fill=CYAN[3])
        sheet.alpha_composite(outline(im), (f * 24, 0))
    return sheet


def precursor_weapon(src):
    """A Zaa'sh blade redone in Precursor alloy: the steel turns violet, the cyan fittings gold, the grip dark violet."""
    im = Image.open(src).convert('RGBA')
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            lum = (r * 3 + g * 6 + b) / 10.0
            if g > 90 and b > 90 and r < 60:                    # cyan fittings -> gold
                px[x, y] = GOLD[min(4, int(lum / 46))] + (a,)
            elif r > b + 6:                                     # the leather grip -> dark violet
                px[x, y] = VIOLET[min(2, int(lum / 30))] + (a,)
            else:                                               # steel -> Precursor violet, keeping its light
                k = min(5, int(lum / 40) + 1)
                px[x, y] = VIOLET[k] + (a,)
    return im


def main():
    save(glass_floor(), os.path.join(LUNAR, 'sun_glass.png'), True)
    save(sand_floor(), os.path.join(LUNAR, 'sun_sand.png'), True)
    save(anchor_floor(), os.path.join(LUNAR, 'anchor_floor.png'), True)
    for name, fn in (('roof', lambda: rock_roof(21)), ('roof_a', lambda: rock_roof(22, drift=True)),
                     ('roof_b', lambda: rock_roof(23, crystal=True)), ('wall', lambda: rock_wall(24)),
                     ('wall_a', lambda: rock_wall(25, 1)), ('wall_b', lambda: rock_wall(26, 2))):
        save(fn(), os.path.join(LUNAR, 'sunrock', name + '.png'), True)
    for name, fn in (('roof', lambda: anchor_roof(27)), ('roof_a', lambda: anchor_roof(28, 1)),
                     ('roof_b', lambda: anchor_roof(29, 2)), ('wall', lambda: anchor_wall(30)),
                     ('wall_a', lambda: anchor_wall(31, 1)), ('wall_b', lambda: anchor_wall(32, 1))):
        save(fn(), os.path.join(LUNAR, 'anchor', name + '.png'), True)
    for band, pal, seed in (('flats', ROCK[1:], 50), ('canyons', [(70, 26, 30)] + ROCK[1:5], 60), ('anchor', VIOLET[1:], 70)):
        for i, im in enumerate(band_stones(pal, seed)):
            save(im, os.path.join(ART, 'stone_%s_%d.png' % (band, i)))
        save(boulder(pal, seed + 5, crystal=band != 'canyons'), os.path.join(ART, 'boulder_%s.png' % band))
    save(precursor_vein(), os.path.join(ART, 'precursor_ore.png'))
    save(cache_node(), os.path.join(ART, 'sun_cache.png'))
    for name, fn in (('glass_spire', glass_spire), ('dead_tree_sun', dead_tree), ('anchor_pillar', anchor_pillar),
                     ('dead_lens', dead_lens), ('sun_waystone', waystone), ('kindler', kindler)):
        save(fn(), os.path.join(LUNAR, name + '.png'))
    save(sun_lamp(), os.path.join(LUNAR, 'sun_lamp.png'))
    save(kindler_spark_decor(), os.path.join(LUNAR, 'kindler_spark.png'))
    save(way_on(), os.path.join(LUNAR, 'sun_way.png'))
    save(precursor_cache(), os.path.join(LUNAR, 'precursor_cache.png'))
    for kind in ('sword', 'spear'):
        precursor_weapon(os.path.join(ART, 'weapon_%s.png' % kind)).save(os.path.join(ART, 'weapon_precursor_%s.png' % kind))
    items = Image.open(os.path.join(ART, 'items.png')).convert('RGBA')
    need = FIRST_ICON + len(ICONS)
    # (10 Dec: solarite went, then the sunstone came; a strip from one shorter to one longer than this list is ours.
    # Anything else means another tool has added icons after ours: move FIRST_ICON past them.)
    assert items.width // 24 in (FIRST_ICON, need - 1, need, need + 1), ('items.png has grown: move FIRST_ICON', items.width // 24)
    if items.width // 24 > need:
        items = items.crop((0, 0, need * 24, 24))
    if items.width // 24 < need:
        grown = Image.new('RGBA', (need * 24, 24), (0, 0, 0, 0))
        grown.alpha_composite(items, (0, 0))
        items = grown
    for i, name in enumerate(ICONS):
        items.paste(Image.new('RGBA', (24, 24), (0, 0, 0, 0)), ((FIRST_ICON + i) * 24, 0))
        items.alpha_composite(icon(name), ((FIRST_ICON + i) * 24, 0))
    items.save(os.path.join(ART, 'items.png'))
    print('sunward art written; icons %d-%d' % (FIRST_ICON, need - 1))


if __name__ == '__main__':
    main()
