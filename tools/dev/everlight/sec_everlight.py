from make_sector import *
import buildings as B
import natural as NA                 # 4 Dec: natural detail and the terrain fixes (natural.py)
import village as V                  # 4 Dec: the village proper (village.py)
T = 24
BLD = [  # (id, name, x0, y0, x1, y1) in tiles, from the plan key
 (1, 'Shuttle apron', 14, 63, 24, 70), (2, 'Distress mast', 24, 62, 27, 67), (3, 'Ship-bow house', 48, 50, 53, 54),
 (4, 'Stream bar', 47, 60, 50, 62), (5, 'Market stall', 60, 61, 63, 63), (6, 'Fire and benches', 66, 66, 71, 69),
 (7, 'Hull house', 75, 30, 81, 33), (8, 'Boulder cottage', 85, 22, 89, 25), (9, 'Porch cottage', 90, 30, 94, 33),
 (10, 'Chimney cottage', 80, 45, 84, 48), (11, 'Saw shed', 109, 54, 114, 57)]
STAIRS = [(57, 48, 59, 51), (92, 38, 94, 41)]
BRIDGE = [(40, 55, 44, 57)]
clear = [(x0 - 3, y0 - 6, x1 + 3, y1 + 1) for _, _, x0, y0, x1, y1 in BLD] + [(a - 1, b, c + 1, d) for a, b, c, d in STAIRS + BRIDGE]
# 4 Dec, Zachary: "it just doesnt look quite like a villige yet just a couple of houses". The village's new buildings,
# gardens and pieces (village.py) keep the grass dressing off them too.
VBOX = [(cx - 4, fy - 9, cx + 4, fy + 1) for _, _, cx, fy, _ in V.BUILDINGS] + V.all_boxes() + [(58, 69, 74, 79)]
clear += VBOX
# 4 Dec: the hills keep off the buildings (a tile round each, three behind), the village's pieces, the square, the
# stairs and the bridge (ground_sd4.reshape_hills)
def _vbuild_boxes():
    out = []
    for _, make, cx, fy, dy in V.BUILDINGS:
        im = make(); w, h = im.width / T, im.height / T
        out.append((cx - w / 2 - 1, fy + dy / T - h - 1, cx + w / 2 + 1, fy + dy / T + 1))
    for e in V.solid_tiles():
        xs = [t[0] for t in e['tiles']]; ys = [t[1] for t in e['tiles']]
        out.append((min(xs) - 1, min(ys) - 2, max(xs) + 2, max(ys) + 2))
    return out
HILL_CLEAR = ([(x0 - 1, y0 - 3, x1 + 1, y1 + 1) for _, _, x0, y0, x1, y1 in BLD] + _vbuild_boxes() + [(58, 69, 74, 79)]
              + [(a - 1, b - 1, c + 1, d + 1) for a, b, c, d in STAIRS + BRIDGE])
def npath(cls):
    near = nd.binary_dilation(cls == 10, iterations=40)
    return (cls == 6) & near
# 4 Dec, Zachary: the trail to Upper Lake "just leads into the pond", the spur east of the falls made no sense, and
# then: "shorten the path on the left and make more trees so it looks like a path to the lake". The north-west trail
# now goes a few tiles into the forest and the way up is where it disappears into the trees (33-34, 43); the forest
# grows over the rest of it. The spur is grassed over.
def _trails(g, cls):
    top = np.zeros(cls.shape, bool)
    top[13 * T:43 * T, 28 * T:41 * T] = True
    cls[top & (cls == 6)] = 0
    for y in range(13, 43):
        for x in range(28, 41):
            if g[y][x] == 'p':
                g[y][x] = 'F'
    # 4 Dec, Zachary: "we shouldn't see the lake from that map sector ... push up the trees and remove the lake or
    # just give it a hint of getting bigger". The plunge pool, the falls and the cliff above them are forest now; the
    # stream runs on north through the trees and off the top edge, widening a little as it goes (towards the lake).
    T_ = T
    for y in range(0, 34):                 # forest over the rock band too, from the west edge to Cedar Rise
        for x in range(0, 110):
            if g[y][x] in 'rk~' or 22 <= x < 59:
                g[y][x] = 'F'
                cls[y * T_:(y + 1) * T_, x * T_:(x + 1) * T_] = 0
    for y in range(0, 34):
        w = 0 if y >= 8 else (3 if y >= 5 else 0)
        lo, hi = 42, 45
        if y < 8:
            lo, hi = 42 - (8 - y) // 2 - (1 if y < 5 else 0), 45 + (8 - y) // 2 + (1 if y < 5 else 0)
        cls[y * T_:(y + 1) * T_, lo * T_:(hi + 1) * T_] = 7
        for x in range(lo, hi + 1):
            g[y][x] = 'w'
    # 4 Dec, Zachary: the east side "needs work, why does it turn purple?? the path to the forest also is just in
    # the middle of an opening and goes up". The Deepwood clearing is grass like the rest of the valley (no night
    # ground; Timber Reach, next door, is daylight), and the trail to Timber Reach runs east out of it into the
    # trees to the map's east edge, instead of stopping in the open.
    cls[cls == 10] = 2
    for y in range(len(g)):
        for x in range(len(g[0])):
            if g[y][x] == 's':
                g[y][x] = 'h'
    stub = np.zeros(cls.shape, bool)
    stub[40 * T_:48 * T_, 176 * T_:184 * T_] = True
    cls[stub & (cls == 6)] = 2
    for y in range(40, 48):
        for x in range(176, 184):
            if g[y][x] == 'p':
                g[y][x] = 'h'
    carve(g, cls, 179, 48, 191, 49, 6, 'p')
    spur = np.zeros(cls.shape, bool)
    spur[33 * T:46 * T, 49 * T:57 * T] = True
    spur[46 * T:47 * T, 49 * T:56 * T] = True
    cls[spur & (cls == 6)] = 2
    for y in range(33, 47):
        for x in range(49, 57):
            if g[y][x] == 'p' and (y < 46 or x < 56):
                g[y][x] = 'h'
# 4 Dec, Zachary: "there was some glitchies in the terrain and not enough details on the map, just empty grass fields
# didnt look natural". The grass levels become one ground and the stone slivers go (natural.tidy_levels), and small
# copses of trees grow out in the open fields (natural.copses: solid, kept off paths and everyone's spots).
COPSE_CLEAR = clear + [(12, 60, 27, 72), (52, 64, 80, 82), (30, 62, 60, 84)]   # the apron, the green, the west commons
def _edit(g, cls):
    _trails(g, cls)
    NA.tidy_levels(g, cls)
    # the paths joining the village square (village.py) to the lanes and the hall: packed earth over the grass. The
    # square itself stays grass underneath; its flagstones are painted on (village.paint_square), with gaps.
    gm = V.green_mask(cls.shape, square=False) & np.isin(cls, (1, 2, 3, 4, 6))
    cls[gm] = 6
    tiles = gm.reshape(len(g), T, len(g[0]), T).mean(axis=(1, 3)) > 0.5
    for y, x in zip(*np.nonzero(tiles)):
        g[y][x] = 'p'
    V.tidy_streets(g, cls, keep_out=STAIRS + BRIDGE)   # the village's junctions and bends at 45 degrees (village.py)
    cm = np.zeros(cls.shape, bool)
    for (x0, y0, x1, y1) in COPSE_CLEAR:
        cm[max(0, int(y0 * T)):int(y1 * T), max(0, int(x0 * T)):int(x1 * T)] = True
    NA.copses(g, cls, 7, avoid=NA.avoid_points('tidelight'), n=16, clear=cm)
g, cls, canvas, clearm = base('everlight', 7, stair_boxes=STAIRS, bridge_boxes=BRIDGE, keep_clear=clear,
                              edit=_edit, hills=True,
                              hill_avoid=NA.avoid_points('tidelight'), hill_region=(36, 24, 110, 82),
                              hill_clear=HILL_CLEAR)
canvas = NA.vary_ground(canvas, cls, 7, clear=clearm)
canvas = NA.crags(canvas, cls, 7)
# landing pad is ground-level
pad = B.landing_pad(10, 7)
canvas.alpha_composite(pad, (14 * T, 63 * T))
ground_detail(canvas, cls, 7, clear=clearm)
L = R.Layer()
R.forest(L, cls, 7)            # 4 Dec: green all the way east (it used to turn to night pines past x 118)
props(L, cls, 7, clear=clearm, grass=(1, 2, 3, 4))
NA.natural_props(L, cls, 7, clear=clearm)
NA.crag_props(L, cls, 7)
R.scatter(L, cls, [9], 0.03, lambda r: S.rock(r.randint(8, 30), r.randint(6, 18), ROCK, r.random()), 74)   # fewer since 4 Dec (natural.crag_props)
R.scatter(L, cls, [9], 0.05, lambda r: __import__("leafy").bush(r.randint(16, 24), r.randint(12, 16), __import__("leafy").DUSK, r.randrange(999)), 75)
# ravine and warden clearing: night dressing
R.scatter(L, cls, [10], 0.05, lambda r: S.rock(r.randint(10, 18), r.randint(7, 12), NROCK, r.random()), 71, clearm)
R.scatter(L, cls, [10], 0.03, lambda r: S.mushroom_glow(r.random()), 72, clearm)
R.scatter(L, cls, [10], 0.015, lambda r: S.crystal(r.randint(12, 20), seed=r.random()), 73, clearm)
lights = []
PLACED = []
def put(spr, x0, x1, y1, dy=0, name=None):
    fx, fy = (x0 + x1) / 2 * T, y1 * T + dy
    L.add(spr, fx, fy)
    if name:
        PLACED.append(dict(name=name, foot=[fx, fy], w=spr.width, h=spr.height))
put(B.mast(), 24, 27, 67, name='mast')
lights.append((int(25.5 * T), int(67 * T - 146), 22, (255, 60, 40), 0.7))
for (lx, ly) in ((14.2, 63.6), (23.8, 63.6), (14.2, 70.2), (23.8, 70.2)):
    L.add(B.pad_lamp(), lx * T, ly * T)
    lights.append((int(lx * T), int(ly * T - 20), 34, (255, 200, 110), 0.35))
import buildings3 as B2
put(B2.bow_house(), 48, 53, 54, 6, name='bow')
put(B2.stream_bar(), 45, 48, 64, 30, name='bar')
lights.append((int(48.5 * T), int(62 * T - 50), 30, (255, 200, 110), 0.3))
put(B2.corvin_stall(), 65, 69, 62, 0, name='corvin')
# the ladder up to Corvin's loft, against the stall's right wall (its foot is the way in: tools/everlight.py)
def _ladder():
    from creatures3 import Spr, R as RR
    from buildings2 import tex, pat_flat, WOOD
    lad = Spr(18, 84)
    for x in (2, 12):
        tex(lad, WOOD, RR(x, 1, x + 3, 83), pat_flat(2), k=1)
    for y in range(8, 82, 9):
        tex(lad, WOOD, RR(5, y, 11, y + 2), pat_flat(3), k=1)
    return lad.image()
L.add(_ladder(), 70.5 * T, 62 * T - 2)
# The campfire (30 Nov): a stone ring with the fire in it. Its log benches and stumps are props now, so the
# villagers can sit on them at supper (tools/dev/everlight/fire_seats.py, tools/everlight.py FIRE_SEATS).
def campfire():
    from sprites import new as _new, poly as _poly, outline as _outline, grade as _grade, reshade as _reshade
    from PIL import ImageDraw as _D
    ST = [(62, 60, 66), (88, 86, 90), (114, 110, 112), (142, 138, 134), (170, 166, 160)]
    im = _new(64, 50); d = _D.Draw(im)
    cx, cy = 32, 30
    ring = lambda r, ry: [(cx - r + ry // 2, cy - ry), (cx + r - ry // 2, cy - ry), (cx + r, cy - ry // 2),
                          (cx + r, cy + ry // 2), (cx + r - ry // 2, cy + ry), (cx - r + ry // 2, cy + ry),
                          (cx - r, cy + ry // 2), (cx - r, cy - ry // 2)]
    _poly(d, ring(28, 16), ST[1])
    _poly(d, ring(26, 14), ST[2])
    # the ring's stones: notches every few pixels round the edge
    for x in range(cx - 22, cx + 23, 7):
        d.line([(x, cy - 15), (x, cy - 12)], fill=ST[0]); d.line([(x + 3, cy + 12), (x + 3, cy + 15)], fill=ST[0])
        d.point((x + 2, cy - 14), fill=ST[4]); d.point((x + 5, cy + 13), fill=ST[3])
    _poly(d, ring(19, 9), (44, 32, 28))
    _poly(d, ring(15, 6), (70, 40, 30))
    for x, col in ((cx - 9, (200, 80, 40)), (cx - 2, (230, 110, 40)), (cx + 6, (200, 80, 40))):
        d.line([(x - 3, cy + 3), (x + 3, cy - 1)], fill=(96, 60, 36))                  # burnt sticks
        d.point((x, cy + 2), fill=col)
    for fx, fh_, col in ((cx - 7, 18, (220, 90, 40)), (cx + 6, 16, (220, 90, 40)), (cx - 1, 22, (240, 130, 48)),
                         (cx - 3, 14, (250, 180, 60)), (cx + 3, 12, (250, 190, 70)), (cx, 8, (255, 240, 170))):
        _poly(d, [(fx - 4, cy + 3), (fx, cy + 3 - fh_), (fx + 4, cy + 3)], col)
    return _grade(_reshade(_outline(im)))
fp = campfire(); L.add(fp, 68.5 * T, 72.3 * T)
lights.append((int(68.5 * T), int(71.2 * T), 72, (255, 150, 60), 0.5))
V.place(L, canvas, lights, put, cls, STAIRS + BRIDGE)      # 4 Dec: the meeting hall, storehouse, hen house, smokehouse, three cottages, gardens
put(B2.ilvessa_hull(), 75, 81, 33, 8, name='ilvessa')
put(B2.garo_house()[0], 84, 88, 25, -22, name='garo')
put(B2.wren_house()[0], 90, 94, 33, 8, name='wren')
put(B2.okko_house()[0], 80, 84, 48, 40, name='okko')
put(B2.saw_shed(), 109, 114, 57, 4, name='saw')
# lamps at the bridge ends and the stair heads
for (lx, ly) in ((39.6, 55.2), (44.6, 55.2), (56.6, 48.2), (91.6, 38.2)):
    L.add(B.pad_lamp(), lx * T, ly * T)
    lights.append((int(lx * T), int(ly * T - 20), 30, (255, 200, 110), 0.3))
# a couple of fallen logs in Timber Reach
for (lx, ly) in ((118, 66), (131, 58)):
    L.add(S.log(46, seed=lx), lx * T, ly * T)
G2.place_tall_grass(L, cls, 91, clearm if 'clearm' in dir() else None)
L.draw(canvas)
# glowing ravine bits
H, W = cls.shape
rr = random.Random(5)
ys, xs = np.nonzero(cls[::12, ::12] == 10)
PATHNIGHT = None
for _ in range(60 if len(ys) else 0):    # (none since 4 Dec: the ravine's night ground is grass)
    i = rr.randrange(len(ys)); lights.append((int(xs[i] * 12), int(ys[i] * 12), 18, (80, 200, 190), 0.18))
canvas = R.add_lights(canvas, lights)
save(canvas, 'everlight_falls', g, L)
json.dump(PLACED, open(OUT + 'everlight_falls_placed.json', 'w'), indent=1)
json.dump(V.solid_tiles(), open(OUT + 'everlight_falls_solid.json', 'w'), indent=1)
json.dump([dict(id=i, name=n, x0=a, y0=b, x1=c, y1=d) for i, n, a, b, c, d in BLD], open(OUT + 'everlight_falls_buildings.json', 'w'), indent=1)
