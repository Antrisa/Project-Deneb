# The deep Nightfall sectors (4 Dec; plans and roadblocks: plan_nightdeep.py): painted like Nightfall Forest. Zachary:
# "different map sectors you have to fight through to get to the warden", then "variety in sizes and shapes, some
# natural roadblocks". Run with no argument for all three, or name one.
import sys
from make_sector import *
import make_sector as MS
import trails
import twilight
import settlers
from PIL import Image as _I
from log_motion import split_sheet
import plan_nightdeep as PL
import natural as NA                 # 4 Dec: natural detail (natural.py)
T = 24
R.MAT[6] = [(62, 54, 60), (88, 76, 80), (110, 96, 96), (134, 118, 114)]  # moonlit path
SECTORS = {
    'nightfall2': ('nightfall_ravines', 51),
    'nightfall3': ('nightfall_seams', 52),
    'nightfall4': ('nightfall_approach', 53),
}
LANDMARKS = {
    'nightfall2': [('pillar',35,17,1),('pillar',46,17,1),('caps',31,17,1),
                   ('seam',41,15,2),('shelf',30,18,2),('geode',67,31,2)],
    'nightfall3': [('seam',9,21,2),('geode',13,18,2),('seam',16,15,2),
                   ('seam',21,23,2),('geode',24,21,2),('seam',28,18,2),
                   ('geode',35,11,2),('seam',37,14,2), ('caps',28,20,1),
                   ('seam',50,20,2),('dreamtree',51,17,1),('caps',50,18,1)],
    'nightfall4': [('caps',20,13,1),('caps',27,12,1),('ruins',27,14,2),
                   ('shelf',14,29,2),('geode',32,29,2),('pillar',21,6,1),('pillar',26,6,1)],
}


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
            if os.path.isfile(os.path.join(MS.OUT, '..', '..', '..', '..', 'art', 'woodcutting',
                                           'log_%s_%d_%d.png' % (key, x0, y0))):
                continue  # preserve the approved, animated art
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
            # Same footprint and pivot as the original removable obstacle.
            # Choose by coordinate, independent of the number of path marks.
            col = (x0*5 + y0 + int(key[-1])) % 3
            item = settlers.barrier(k, x1-x0, y1-y0, col)
            if (x0+y0)%2:
                item = item.transpose(_I.Transpose.FLIP_LEFT_RIGHT)
            pic = _I.new('RGBA', ((x1-x0+2)*T,(y1-y0+2)*T+8), (0,0,0,0))
            pic.paste(item, ((pic.width-item.width)//2,pic.height-6-item.height))
            root = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
            out = os.path.join(root, 'art', 'roadblocks')
            os.makedirs(out, exist_ok=True)
            pic.save(os.path.join(out, '%s_%s_%d_%d.png' % (k, key, x0, y0)), optimize=True)
            continue
        elif k == 'stone':
            L.add(settlers.sprite("pillar"), (x0 + 1) * T, y1 * T - 2)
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
    out, seed = SECTORS[key]
    plan = {'nightfall2': trails.ravines, 'nightfall3': trails.seams, 'nightfall4': trails.approach}[key]()
    clear = [(x0-1, y0-1, x1+1, y1+1) for (_, x0, y0, x1, y1) in boxes(key)]
    clear.extend({'nightfall2': [(30,14,47,24)], 'nightfall3': [(37,24,43,42)],
                  'nightfall4': [(13,22,37,38),(20,0,28,23)]}[key])
    g, cls, canvas, clearm = base(key, seed, night=True, keep_clear=clear, layout=plan,
                                  stair_boxes=plan.stairs, bridge_boxes=plan.bridges)
    for kind,x0,y0,x1,y1 in boxes(key):
        assert np.isin(cls[y0*T+18:y1*T:T,x0*T+12:x1*T:T],(6,11,12)).all(), (key,kind,x0,y0)
    canvas = NA.vary_ground(canvas, cls, seed, night=True, clear=clearm)
    ground_detail(canvas, cls, seed, night=True, clear=clearm)
    if key == 'nightfall3':
        twilight.seams(canvas, cls, seed)
    else:
        twilight.slabs(canvas, cls, seed)
    under_roadblocks(canvas, cls, key)
    L = R.Layer()
    lights = []
    if key == 'nightfall2':
        twilight.broken_bridge(canvas, cls)
    elif key == 'nightfall4':
        twilight.causeway(canvas)
        twilight.ring(canvas)
    elif key == 'nightfall3':
        # The lower branches of the seam are exposed in the cliff face.
        for x,y in [(12,32),(23.2,31.6),(25.4,31),(33,28.7),(42.3,29)]:
            L.add(settlers.sprite('geode'),int(x*T),int(y*T),shadow=False)
            lights.append((int(x*T),int(y*T-18),42,(156,74,236),.37))
    twilight.stand(L, cls, lights, LANDMARKS[key])
    twilight.scatter(L, canvas, cls, key, seed, clearm, lights)
    # Preserve the original split animation of logs, including their order.
    roadblocks(L, key, random.Random(seed + 1), lights)
    L.draw(canvas)
    canvas = R.add_lights(canvas, lights)
    save(canvas, out, g, L)


for key in (sys.argv[1:] or SECTORS):
    paint(key)
    print(key, 'painted')
