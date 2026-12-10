# The deep Nightfall sectors (4 Dec; plans and roadblocks: plan_nightdeep.py): painted like Nightfall Forest. Zachary:
# "different map sectors you have to fight through to get to the warden", then "variety in sizes and shapes, some
# natural roadblocks". Run with no argument for all three, or name one.
import sys
from make_sector import *
import make_sector as MS
import buildings as B
import leafy as LF
from PIL import Image as _I
from log_motion import split_sheet
import plan_nightdeep as PL
import natural as NA                 # 4 Dec: natural detail (natural.py)
T = 24
R.MAT[6] = [(62, 54, 60), (88, 76, 80), (110, 96, 96), (134, 118, 114)]  # moonlit path
SECTORS = {          # key: (out name, seed, crystals on the stone, extra scattered crystals)
    'nightfall2': ('nightfall_ravines', 51, 10, 10),
    'nightfall3': ('nightfall_seams', 52, 46, 14),
    'nightfall4': ('nightfall_approach', 53, 24, 6),
}
THORN = ((200, 150, 255), (120, 70, 200), (240, 220, 255))


BARK = [(22, 16, 20), (40, 30, 34), (62, 46, 46), (88, 66, 60), (116, 92, 78)]
WOOD = [(70, 50, 44), (112, 84, 64), (150, 116, 86), (182, 148, 108)]


def fallen_log(length, vertical=False, seed=0):
    """A fallen trunk, night-shaded, length art pixels long and 22 thick: bark with grooves, a sawn-looking end cap
    (an octagon of rings, no circles) at the east end or, lying north-south, at the south end facing you, a
    splintered end at the other, and glow fungus along the top."""
    from PIL import ImageDraw as _D
    rnd = random.Random(seed)
    if vertical:
        im = _I.new('RGBA', (24, length), (0, 0, 0, 0)); d = _D.Draw(im)
        d.rectangle([3, 4, 20, length - 9], fill=BARK[2])
        d.rectangle([3, 4, 6, length - 9], fill=BARK[3]); d.rectangle([4, 4, 5, length - 9], fill=BARK[4])
        d.rectangle([16, 4, 20, length - 9], fill=BARK[1])
        for _ in range(length // 5):
            y = rnd.randint(6, length - 12); x = rnd.randint(7, 15)
            d.line([(x, y), (x, y + rnd.randint(3, 6))], fill=BARK[1])
        for x in range(3, 21, 3):                     # splintered top end
            d.polygon([(x, 4), (x + 2, 4), (x + 1, rnd.randint(0, 3))], fill=BARK[3])
        c = length - 15                               # the end cap
        d.polygon([(7, c), (16, c), (20, c + 4), (20, c + 10), (16, c + 14), (7, c + 14), (3, c + 10), (3, c + 4)], fill=WOOD[1])
        d.polygon([(9, c + 3), (14, c + 3), (17, c + 6), (17, c + 8), (14, c + 11), (9, c + 11), (6, c + 8), (6, c + 6)], fill=WOOD[2])
        d.polygon([(10, c + 6), (13, c + 6), (13, c + 8), (10, c + 8)], fill=WOOD[0])
        d.line([(7, c), (16, c)], fill=WOOD[3])
        tops = [(rnd.randint(4, 8), rnd.randint(8, length - 20)) for _ in range(length // 30 + 1)]
    else:
        im = _I.new('RGBA', (length, 24), (0, 0, 0, 0)); d = _D.Draw(im)
        d.rectangle([4, 3, length - 9, 20], fill=BARK[2])
        d.rectangle([4, 3, length - 9, 6], fill=BARK[3]); d.line([(4, 4), (length - 9, 4)], fill=BARK[4])
        d.rectangle([4, 16, length - 9, 20], fill=BARK[1])
        for _ in range(length // 5):
            x = rnd.randint(6, length - 14); y = rnd.randint(8, 14)
            d.line([(x, y), (x + rnd.randint(3, 7), y)], fill=BARK[1])
        for y in range(3, 21, 3):                     # splintered west end
            d.polygon([(4, y), (4, y + 2), (rnd.randint(0, 3), y + 1)], fill=BARK[3])
        c = length - 15
        d.polygon([(c + 4, 2), (c + 10, 2), (c + 14, 6), (c + 14, 17), (c + 10, 21), (c + 4, 21), (c, 17), (c, 6)], fill=WOOD[1])
        d.polygon([(c + 5, 5), (c + 9, 5), (c + 11, 8), (c + 11, 15), (c + 9, 18), (c + 5, 18), (c + 3, 15), (c + 3, 8)], fill=WOOD[2])
        d.polygon([(c + 6, 10), (c + 8, 10), (c + 8, 13), (c + 6, 13)], fill=WOOD[0])
        d.line([(c + 4, 2), (c + 10, 2)], fill=WOOD[3])
        tops = [(rnd.randint(8, length - 24), rnd.randint(1, 4)) for _ in range(length // 30 + 1)]
    out = S.outline(im) if hasattr(S, 'outline') else im
    for (x, y) in tops:                               # glow fungus
        out.alpha_composite(S.mushroom_glow(rnd.random()).crop((0, 0, 8, 8)), (x, y))
    return out


def boxes(key):
    """Each roadblock as (kind, x0, y0, x1, y1, args): its tiles x0..x1-1, y0..y1-1."""
    out = []
    for o in PL.OBSTACLES.get(key, []):
        k = o[0]
        if k == 'log':
            out.append((k, o[1], o[2], o[1] + o[3], o[2] + 1))
        elif k == 'vlog':
            out.append((k, o[1], o[2], o[1] + 1, o[2] + o[3]))
        elif k == 'stone':
            out.append((k, o[1], o[2], o[1] + 2, o[2] + 2))
        else:
            out.append((k, o[1], o[2], o[3], o[4]))
    return out


def roadblocks(L, key, rr, lights):
    for (k, x0, y0, x1, y1) in boxes(key):
        if k in ('log', 'vlog'):
            # Godot owns these obstacles so a cleared trunk reveals the original ground.
            vertical = k == 'vlog'
            length = (y1 - y0) * T + 10 if vertical else (x1 - x0) * T + 6
            source = fallen_log(length, vertical=vertical, seed=rr.random())
            sheet = split_sheet(source, vertical, x0 * 100 + y0)
            root = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
            out = os.path.join(root, 'art', 'woodcutting')
            os.makedirs(out, exist_ok=True)
            sheet.save(os.path.join(out, 'log_%s_%d_%d.png' % (key, x0, y0)), optimize=True)
            continue
        if k in ('boulders', 'bramble'):
            # 10 Dec: Godot owns these too (scripts/roadblock.gd), so a pile broken up with a steel laser or a
            # thicket cut back with an axe reveals the ground under it. Drawn on their own picture, one tile out on
            # each side and two above (art/roadblocks/<kind>_<key>_<x0>_<y0>.png), with the same random draws as
            # before, so the rest of the sector paints exactly as it did.
            own = R.Layer()
            ox, oy = (x0 - 1) * T, (y0 - 2) * T
            for ty in range(y0, y1):
                for tx in range(x0, x1):
                    if k == 'boulders':
                        w = rr.randint(20, 30); h = rr.randint(14, 22)
                        own.add(S.rock(w, h, NROCK, rr.random()), (tx + 0.5) * T + rr.randint(-4, 4) - ox,
                                (ty + 1) * T - rr.randint(0, 4) - oy)
                        continue
                    for _ in range(2):
                        own.add(LF.bush(rr.randint(24, 34), rr.randint(20, 28), LF.NIGHT, rr.randrange(999),
                                        rr.choice(('blossom', None)), THORN),
                                (tx + rr.random()) * T - ox, (ty + 1) * T - rr.randint(0, 6) - oy)
            pic = _I.new('RGBA', ((x1 - x0 + 2) * T, (y1 - y0 + 2) * T + 8), (0, 0, 0, 0))
            own.draw(pic)
            root = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
            out = os.path.join(root, 'art', 'roadblocks')
            os.makedirs(out, exist_ok=True)
            pic.save(os.path.join(out, '%s_%s_%d_%d.png' % (k, key, x0, y0)), optimize=True)
            continue
        elif k == 'stone':
            L.add(S.rock(42, 70, NROCK, rr.random()), (x0 + 1) * T, y1 * T - 2)
            L.add(S.crystal(16, seed=rr.random()), (x0 + 1) * T, y1 * T - 68)
            lights.append((int((x0 + 1) * T), int(y1 * T - 74), 40, (150, 90, 240), 0.4))
        for ty in range(y0, y1):
            for tx in range(x0, x1):
                MS.BLOCKS.add((tx, ty))


def under_roadblocks(canvas, cls, key):
    """10 Dec: the ground left when a boulder pile or a thicket is cleared. keep_clear kept the sector's own ground
    marks off these boxes, so give each its own, with a seed of its own, so nothing else on the map moves."""
    for n, (k, x0, y0, x1, y1) in enumerate(boxes(key)):
        if k not in ('boulders', 'bramble'):
            continue
        box = np.zeros(cls.shape, bool)
        box[y0 * T:y1 * T, x0 * T:x1 * T] = True
        a = np.array(canvas.convert('RGB')).astype(np.int16)
        rnd = np.random.default_rng(900 + n * 31 + x0 * 7 + y0)
        ground = box & np.isin(cls, (11, 12))
        ys, xs = np.nonzero(ground & (rnd.random(cls.shape) < 0.010))
        for dy, dx, col in ((0, 0, (24, 52, 58)), (0, 2, (24, 52, 58)), (1, 1, (24, 52, 58)), (-1, 0, (44, 92, 86))):
            yy, xx = np.clip(ys + dy, 0, cls.shape[0] - 1), np.clip(xs + dx, 0, cls.shape[1] - 1)
            a[yy, xx] = col                                   # moss marks
        ys, xs = np.nonzero(ground & (rnd.random(cls.shape) < 0.0012))
        a[ys, xs] = np.where(rnd.random(len(ys))[:, None] < 0.5, (110, 230, 210), (196, 156, 255))   # glow specks
        if k == 'bramble':                                    # a few fallen thorn leaves
            ys, xs = np.nonzero(ground & (rnd.random(cls.shape) < 0.004))
            a[ys, xs] = (76, 60, 120)
        else:                                                 # grit where the boulders sat
            ys, xs = np.nonzero(ground & (rnd.random(cls.shape) < 0.006))
            a[ys, xs] = (88, 90, 110)
        canvas.paste(Image.fromarray(a.astype(np.uint8)).convert('RGBA'), (0, 0))
        R.decals(canvas, cls, [11, 12], 1 / 220, [S.tuft((96, 104, 128), (44, 48, 64))], 700 + n, ~box)


def paint(key):
    out, seed, stone_crystals, loose = SECTORS[key]
    clear = [(x0, y0, x1, y1) for (_, x0, y0, x1, y1) in boxes(key)]
    g, cls, canvas, clearm = base(key, seed, night=True, keep_clear=clear,
                                  stair_boxes=PL.STAIRS.get(key, ()), bridge_boxes=PL.BRIDGES.get(key, ()))
    canvas = NA.vary_ground(canvas, cls, seed, night=True, clear=clearm)
    ground_detail(canvas, cls, seed, night=True, clear=clearm)
    under_roadblocks(canvas, cls, key)
    L = R.Layer()
    R.forest(L, cls, seed, night=True)
    props(L, cls, seed, night=True, clear=clearm)
    NA.natural_props(L, cls, seed, night=True, clear=clearm)
    lights = []
    rr = random.Random(seed + 1)
    rim = (cls == 11) & nd.binary_dilation(cls == 13, iterations=3)
    ys, xs = np.nonzero(rim & ~clearm)
    for _ in range(80 if len(ys) else 0):           # glow fungus on the hollows' rims
        i = rr.randrange(len(ys)); L.add(S.mushroom_glow(rr.random()), xs[i], ys[i])
        if rr.random() < 0.5:
            lights.append((int(xs[i]), int(ys[i] - 5), 16, (60, 200, 180), 0.25))
    way = nd.binary_dilation(np.isin(cls, (6, 14)), iterations=14)
    for want, where in ((stone_crystals, (cls == 12) & ~way & ~clearm), (loose, (cls == 11) & ~way & ~rim & ~clearm)):
        ys, xs = np.nonzero(where[::6, ::6])
        for _ in range(want if len(ys) else 0):     # crystals on the warden stone, and a few on the night ground
            i = rr.randrange(len(ys)); x, y = int(xs[i] * 6), int(ys[i] * 6)
            L.add(S.crystal(rr.randint(12, 22), seed=rr.random()), x, y)
            lights.append((x, y - 10, 24, (150, 90, 240), 0.28))
    roadblocks(L, key, rr, lights)
    G2.place_tall_grass(L, cls, seed + 40, clearm, night=True, density=0.6)
    L.draw(canvas)
    for _ in range(50):                             # floating motes over the night ground
        ys, xs = np.nonzero(cls[::10, ::10] == 11); i = rr.randrange(len(ys))
        lights.append((int(xs[i] * 10), int(ys[i] * 10), 12, (90, 180, 200), 0.15))
    canvas = R.add_lights(canvas, lights)
    save(canvas, out, g, L)


for key in (sys.argv[1:] or SECTORS):
    paint(key)
    print(key, 'painted')
