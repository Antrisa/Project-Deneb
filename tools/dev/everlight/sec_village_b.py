"""Everlight Falls, the village redrawn (11 Dec 2026): option B, "Where the Waters Meet".

    python3 tools/dev/everlight/sec_village_b.py      (then install.py)

Zachary (11 Dec): the old village "does not look natural", and there was no natural way to the Glare. He picked
option B of the mock-ups (tools/dev/everlight_redo/village_b.py): the falls come down a cliff in the north-west into a
pool, their stream meets a second stream out of the eastern forest just below the square, and the two run south as
one river (not west: the sun side would burn it up). The Sunward Road leaves west over scorched ground toward the
Glare. The plan is drawn by village_b.build(); this file paints it at 24 art px a tile, like sec_everlight.py did for
the old village, and writes the same outputs (out/everlight_falls*.png, _tiles.txt, _placed.json, _solid.json), so
install.py puts it in the game as floor_tidelight.
"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'everlight_redo'))
from make_sector import *
import make_sector as MS
import grid
import buildings as B
import buildings3 as B2
import natural as NA
import village as V
import village_b as PLAN
import sun_ground as SG
from plan_kit import CODE

T = 24
W_T, H_T = 150, 100

# ---------------------------------------------------------------- the plan, as the painter reads it
_plan = PLAN.build()
_img, CODEMAP = _plan.hires(10)
os.makedirs(grid.C, exist_ok=True)
_img.save(grid.C + 'Everlight_Village_B.png')
_L = PLAN.__dict__.get('LEGEND') or __import__('plan_kit').LEGEND
_rgb = lambda n: tuple(int(_L[n][i:i + 2], 16) for i in (1, 3, 5))
_CH = {'meadow': 'g', 'flowers': 't', 'forest': 'F', 'path': 'p', 'plaza': 'p', 'water': 'w', 'falls': '~',
       'bridge': 'b', 'stairs': '=', 'knoll': 'h', 'cliff': 'k', 'upland': 'r', 'soil': 'g', 'scorched': 'g',
       'glass': 'g', 'sunrock': 'r', 'exit': 'p'}
grid.SECT['everlight_b'] = dict(file='Everlight_Village_B.png', ox=0, oy=0, ts=10, w=W_T, h=H_T,
                                pal={_rgb(n): c for n, c in _CH.items()})
# the scorched ground and sun-rock toward the sunward edge, at art scale (24 px a tile)
_sc = np.isin(CODEMAP, (CODE['scorched'], CODE['sunrock']))
SCORCH = np.kron(_sc[5::10, 5::10], np.ones((T, T), bool))

# ---------------------------------------------------------------- where everything goes (tiles)
STAIRS = [(51, 6, 54, 14)]
BRIDGE = [(74, 43, 77, 49), (35, 28, 41, 31), (61, 81, 68, 83)]
# name, sprite, centre x, foot row (the door's walk tile), foot offset px
HOMES = [
    ('bow', B2.bow_house, 19.0, 46, 6),          # Moro & Tav'rin, on the sunward edge by the road
    ('corvin', B2.corvin_stall, 92.0, 40, 0),
    ('ilvessa', B2.ilvessa_hull, 96.5, 27, 8),
    ('garo', lambda: B2.garo_house()[0], 118.0, 27, -22),
    ('wren', lambda: B2.wren_house()[0], 107.0, 27, 8),
    ('okko', lambda: B2.okko_house()[0], 121.0, 40, 40),
    ('saw', B2.saw_shed, 136.0, 46, 4),
]
VILLAGE = [
    ('hall', V.meeting_hall, 75.0, 20, 0),
    ('store', V.storehouse, 105.5, 40, 0),
    ('hens', V.hen_house, 112.0, 40, 0),
    ('smoke', V.smokehouse, 71.0, 90, 0),
    ('cott_w', V.cottage_north, 83.5, 71, 0),
    ('cott_e', V.cottage_east, 93.5, 71, 0),
    ('cott_l', V.cottage_lane, 103.5, 71, 0),
    ('shed', V.garden_shed, 86.0, 54, 0),
]
TIKI, TIKI_W = (49, 46), 7                         # the tiki bar's back row, left tile; Moro stands a row below, the counter below him
PAD = (66, 60)                                     # the shuttle apron's top-left tile (10 x 7)
MAST = (63.0, 63)
FIRE = (75.5, 30.3)                                # the campfire's foot (tiles): the seats are round it
SQUARE = [(66, 22), (84, 22), (88, 26), (88, 32), (84, 36), (66, 36), (62, 32), (62, 26)]
GARDENS = [('The village garden', (100, 81, 109, 86), 'cabbage leek beans squash leek', 'top')]
ALLOTMENTS = [('The community gardens', (88, 52, 99, 57), [((89, 53, 92, 54), 'lettuce'), ((94, 53, 97, 54), 'cabbage'),
                                                          ((89, 56, 92, 56), 'carrot'), ((94, 56, 98, 56), 'squash')], 'top')]
PIECES = [
    ('well', 82, 30, {}, 'The village well'),
    ('sign', 18, 54, {'boards': 'lr'}, 'Signpost'),
    ('sign', 66, 39, {'boards': 'rl'}, 'Signpost'),
    ('sign', 78, 74, {'boards': 'r'}, 'Signpost'),
    ('sign', 140, 35, {'boards': 'lr'}, 'Signpost'),
    ('washing', 110, 24, {'tiles': 4}, None),
    ('cart', 101, 42, {}, None),
    ('woodpile', 129, 40, {}, None),
    ('woodpile', 76, 88, {}, None),
    ('stores', 114, 42, {}, None),
    ('stores', 59, 44, {}, None),
    ('bench', 68, 34, {}, None),
    ('bench', 81, 34, {}, None),
    ('planter', 66, 23, {}, None),
    ('planter', 83, 23, {}, None),
    ('stores', 112, 26, {}, None),           # 11 Dec, Zachary: "needs some details like pelican town has"
    ('planter', 101, 26, {}, None),
    ('stores', 97, 39, {}, None),
    ('stores', 11, 45, {}, None),
    ('bench', 88, 71, {}, None),
    ('bench', 98, 71, {}, None),
    ('planter', 78, 71, {}, None),
    ('bench', 60, 42, {}, None),
    ('planter', 64, 23, {}, None),
    ('planter', 86, 23, {}, None),
]
LAMPS = [(63, 27), (87, 27), (63, 33), (87, 33), (77, 37), (72, 42), (79, 51), (65, 59), (77, 59), (78, 70),
         (99, 72), (43, 31), (34, 26), (24, 35), (21, 49), (55, 14), (100, 31), (128, 28), (59, 80), (69, 80),
         (70, 23), (80, 23), (70, 35), (80, 35), (88, 76), (98, 76), (85, 42), (100, 42), (115, 42), (110, 31)]
SIZES = V.SIZES

# where people stand, look and gather: copses and hills keep off them
SPOTS = [(75, 30), (82, 31), (63, 61), (52, 50), (45, 35), (31, 23), (18, 55), (52, 2), (148, 37), (1, 56), (11, 1),
         (71, 66), (42, 66), (52, 86), (105, 78), (94, 59), (86, 46), (12, 49), (5, 53), (146, 35), (104, 79), (91, 51), (128, 42), (41, 35), (50, 20), (70, 33), (60, 66)]


def _boxes():
    """Tile boxes round every building, piece and garden, for keeping dressing off them."""
    out = []
    for _, make, cx, fy, dy in HOMES + VILLAGE:
        im = make(); w, h = im.width / T, im.height / T
        out.append((cx - w / 2 - 1, fy + dy / T - h - 1, cx + w / 2 + 1, fy + 2))
    for e in solid_tiles():
        xs = [t[0] for t in e['tiles']]; ys = [t[1] for t in e['tiles']]
        out.append((min(xs) - 1, min(ys) - 2, max(xs) + 2, max(ys) + 2))
    out += [(TIKI[0] - 1, TIKI[1] - 4, TIKI[0] + TIKI_W + 1, TIKI[1] + 3)]
    out += [(PAD[0] - 1, PAD[1] - 1, PAD[0] + 11, PAD[1] + 8), (61, 56, 66, 64), (70, 26, 81, 33)]
    out += [(a - 1, b - 1, c + 1, d + 1) for a, b, c, d in STAIRS + BRIDGE]
    return out


# 11 Dec, Zachary: "needs some details like pelican town has". Flower beds along the house fronts, either side of
# the door (two tiles each side kept clear for the porch steps): name -> rows of (x0, x1, y). Solid.
BED_HOMES = {'ilvessa', 'wren', 'garo', 'hall', 'cott_w', 'cott_e', 'cott_l', 'bow'}


def beds():
    out = []
    for name, make, cx, fy, dy in HOMES + VILLAGE:
        if name not in BED_HOMES:
            continue
        w = make().width / T
        x0, x1 = int(round(cx - w / 2)) + 1, int(round(cx + w / 2)) - 2
        door = int(cx)
        left = (x0, door - 3, fy)
        right = (door + 2, x1, fy)
        if name == 'bow':                        # the step to the road runs along the right side
            right = None
        for b in (left, right):
            if b and b[1] >= b[0]:
                out.append(b)
    return out


def solid_tiles():
    out = [dict(name='bar_shelf', tiles=[(TIKI[0] + i, TIKI[1]) for i in range(TIKI_W)], look=None)]
    for (x0, x1, y) in beds():
        out.append(dict(name='flowerbed', tiles=[(x, y) for x in range(x0, x1 + 1)], look=None))
    for kind, x, y, args, title in PIECES:
        if kind == 'washing':
            n = args.get('tiles', 4)
            tiles = [(x, y), (x + n - 1, y)]
        else:
            tiles = [(x + i, y) for i in range(SIZES[kind])]
        out.append(dict(name=kind, tiles=tiles, look=title))
    for title, (x0, y0, x1, y1), _, _ in GARDENS:
        out.append(dict(name='garden', tiles=[(x, y) for y in range(y0, y1 + 1) for x in range(x0, x1 + 1)], look=title))
    for title, (x0, y0, x1, y1), _, _ in ALLOTMENTS:
        out.append(dict(name='allotment', tiles=[(x, y) for y in range(y0, y1 + 1) for x in range(x0, x1 + 1)], look=title))
    for (x, y) in LAMPS:
        out.append(dict(name='lamp', tiles=[(x, y)], look=None))
    return out


CLEAR = _boxes()


def _edit(g, cls):
    # the village's streets: corners filled and cut at 45 degrees, as in the old village
    V.tidy_streets(g, cls, box=(30, 14, 140, 92), fill=12, keep_out=STAIRS + BRIDGE)
    cm = np.zeros(cls.shape, bool)
    for (x0, y0, x1, y1) in CLEAR:
        cm[max(0, int(y0 * T)):int(y1 * T), max(0, int(x0 * T)):int(x1 * T)] = True
    cm |= SCORCH
    NA.copses(g, cls, 11, avoid=SPOTS, n=24, clear=cm, spacing=9)


g, cls, canvas, clearm = base('everlight_b', 11, stair_boxes=STAIRS, bridge_boxes=BRIDGE, keep_clear=CLEAR,
                              edit=_edit, hills=True, hill_avoid=SPOTS, hill_region=(30, 56, 52, 74),
                              hill_clear=CLEAR)
canvas = NA.vary_ground(canvas, cls, 11, clear=clearm)
canvas = NA.crags(canvas, cls, 11)


# ---------------------------------------------------------------- the sunward edge: scorched, dry ground
canvas, DRY = SG.paint(canvas, cls, CODEMAP)
leafy_clear = clearm | SCORCH | DRY
ground_detail(canvas, cls, 11, clear=leafy_clear)
R.decals(canvas, cls, [1, 2, 3, 4, 5], 1 / 260, [S.tuft((226, 196, 120), (140, 104, 52)), S.tuft((200, 160, 90), (120, 84, 44))],
         17, ~DRY | clearm | SG.GLAZED)                                                           # dry tufts on the straw
V.cobble(canvas, cls, (56, 14, 116, 76), STAIRS + BRIDGE + [(PAD[0], PAD[1], PAD[0] + 10, PAD[1] + 7)])
canvas.alpha_composite(B.landing_pad(10, 7), (PAD[0] * T, PAD[1] * T))


def paint_square(canvas):
    old = V.GREEN
    V.GREEN = SQUARE
    V.paint_square(canvas)
    V.GREEN = old


# ---------------------------------------------------------------- the village's details (11 Dec, Zachary: "the
# layout is better just needs some details like pelican town has"). Our own pieces, not traced from anything:
# the square gets a stone kerb and a brick octagon round the fire, the cobbled streets get an edging of stones,
# the house fronts get flower beds, and flowering shrubs stand at the corners of the homes.
BRICK = [(70, 30, 28), (118, 52, 42), (150, 70, 52), (178, 94, 66), (204, 126, 90)]
KERB = [(58, 54, 58), (96, 90, 90), (140, 134, 128), (176, 170, 160)]


def _octagon(shape, cx, cy, r):
    yy, xx = np.mgrid[0:shape[0], 0:shape[1]]
    dx, dy = np.abs(xx - cx), np.abs(yy - cy)
    return (dx <= r) & (dy <= r) & (dx + dy <= r * 1.42)


def square_details(canvas):
    from PIL import ImageDraw
    a = np.array(canvas.convert('RGB')).astype(np.int16)
    H, W = a.shape[:2]
    m = Image.new('L', (W, H), 0)
    ImageDraw.Draw(m).polygon([(x * T, y * T) for x, y in SQUARE], fill=1)
    sq = np.array(m) > 0
    paths_in = nd.binary_dilation(cls == 6, iterations=2) & ~sq           # where the streets come in: no kerb
    edge = sq & ~nd.binary_erosion(sq, iterations=4)
    gap = nd.binary_dilation(paths_in, iterations=3)
    kerb = edge & ~gap
    a[kerb] = KERB[1]
    inner = kerb & ~nd.binary_erosion(sq, iterations=3)
    a[kerb & nd.binary_erosion(sq, iterations=3)] = KERB[3]
    joints = kerb & ((np.mgrid[0:H, 0:W][1] + np.mgrid[0:H, 0:W][0]) % 14 == 0)
    a[joints] = KERB[0]
    # the brick octagon round the fire, and a slate ring inside it
    cx, cy = FIRE[0] * T, (FIRE[1] - 0.8) * T
    sub = (slice(int(cy - 3.5 * T), int(cy + 3.5 * T)), slice(int(cx - 3.5 * T), int(cx + 3.5 * T)))
    shp = a[sub].shape[:2]
    lc, lr = cx - sub[1].start, cy - sub[0].start
    outer = _octagon(shp, lc, lr, 3.1 * T)
    rim = outer & ~_octagon(shp, lc, lr, 2.9 * T)
    ring = outer & ~_octagon(shp, lc, lr, 2.1 * T)
    slate = _octagon(shp, lc, lr, 2.1 * T) & ~_octagon(shp, lc, lr, 1.9 * T)
    yy, xx = np.mgrid[0:shp[0], 0:shp[1]]
    course = (yy // 6)
    brick = ((xx + (course % 2) * 6) // 12)
    rnd = np.random.default_rng(31)
    shade = rnd.integers(1, 4, size=(course.max() + 2, brick.max() + 2))[course, brick]
    view = a[sub]
    col = np.array(BRICK)[shade]
    col[(yy % 6) == 0] = BRICK[min(4, 3)]
    col[(yy % 6) == 5] = BRICK[0]
    col[((xx + (course % 2) * 6) % 12) == 0] = BRICK[0]
    view[ring] = col[ring]
    view[rim] = KERB[2]
    view[slate] = KERB[1]
    a[sub] = view
    canvas.paste(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).convert('RGBA'))


def street_edging(canvas, box=(56, 14, 140, 92)):
    """A dark earth line and small edging stones along the streets inside the village."""
    x0, y0, x1, y1 = (v * T for v in box)
    a = np.array(canvas.convert('RGB')).astype(np.int16)
    P = cls[y0:y1, x0:x1] == 6
    grass = np.isin(cls[y0:y1, x0:x1], (1, 2, 3, 4, 5))
    border = grass & nd.binary_dilation(P, iterations=2)
    view = a[y0:y1, x0:x1]
    view[border] = (view[border] * 0.62).astype(np.int16)
    yy, xx = np.nonzero(border)
    rnd = random.Random(44)
    for i in range(0, len(yy), 9):
        y, x = yy[i], xx[i]
        if rnd.random() < 0.6 and y + 2 < view.shape[0] and x + 3 < view.shape[1]:
            view[y:y + 2, x:x + 3] = KERB[2]
            view[y + 1, x:x + 3] = KERB[1]
            view[y, x] = KERB[3]
    a[y0:y1, x0:x1] = view
    canvas.paste(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).convert('RGBA'))


def flower_beds():
    import leafy as LF
    a = None
    for (bx0, bx1, by) in beds():
        V.paint_beds(canvas, bx0, by, bx1, by, seed=bx0 * 3 + by)
        rnd = random.Random(bx0 * 7 + by)
        col = rnd.choice(LF.FLOWER_COLS)
        for x in range(bx0, bx1 + 1):
            L.add(LF.flowers(x * 11 + by, colour=col), x * T + 12, by * T + 23)


def shrubs():
    import leafy as LF
    rnd = random.Random(52)
    for name, make, cx, fy, dy in HOMES + VILLAGE:
        if name in ('okko', 'saw', 'hens', 'shed', 'bar', 'corvin'):
            continue
        w = make().width / T
        for sx in (cx - w / 2 - 0.4, cx + w / 2 + 0.4):
            tx, ty = int(sx), fy - 1
            if g[ty][tx] in 'ghtf':
                L.add(LF.bush(rnd.randint(26, 34), rnd.randint(22, 28), LF.DUSK, rnd.randrange(999), 'blossom'),
                      sx * T, fy * T - 4)
            # a low hedge back along the side of the yard
            for k in range(1, 7):
                hy = fy - 0.2 - k * 0.65
                if g[int(hy)][tx] in 'ghtf' and g[int(hy)][int(sx + (0.8 if sx > cx else -0.8))] in 'ghtfF':
                    L.add(LF.bush(rnd.randint(20, 24), rnd.randint(16, 20), rnd.choice((LF.DUSK, LF.TEAL)), rnd.randrange(999)),
                          sx * T, hy * T)


def deck(canvas, box=(49, 46, 58, 53), piles=False):
    """The bar's deck where the streams meet: boards running across, a dark joint every few, edged in darker wood."""
    x0, y0, x1, y1 = (v * T for v in box)
    a = np.array(canvas.convert('RGB')).astype(np.int16)
    m = np.isin(cls[y0:y1, x0:x1], (6, 14))
    WOODS = [(70, 44, 32), (112, 74, 48), (146, 100, 64), (176, 128, 84), (204, 158, 108)]
    yy, xx = np.mgrid[0:y1 - y0, 0:x1 - x0]
    row = yy // 6
    seam = (xx + (row % 3) * 17) % 52 == 0
    rnd = np.random.default_rng(8)
    tone = rnd.integers(2, 4, size=row.max() + 1)[row]
    col = np.array(WOODS)[tone]
    col[yy % 6 == 0] = WOODS[4]
    col[yy % 6 == 5] = WOODS[0]
    col[seam] = WOODS[1]
    view = a[y0:y1, x0:x1]
    view[m] = col[m]
    edge = m & ~nd.binary_erosion(m, iterations=3)
    view[edge] = WOODS[1]
    a[y0:y1, x0:x1] = view
    if piles:
        # the dock stands on posts: their tops show in the water below its front edge, each with a dark wet line
        for px in range(x0 + 6, x1 - 4, 2 * T):
            if True:
                a[y1:y1 + 9, px:px + 7] = WOODS[1]
                a[y1:y1 + 9, px:px + 2] = WOODS[2]
                a[y1 + 7:y1 + 9, px:px + 7] = (40, 52, 70)
    canvas.paste(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).convert('RGBA'))


paint_square(canvas)
square_details(canvas)
deck(canvas, piles=True)
deck(canvas, box=(56, 42, 58, 46))
street_edging(canvas)
L = R.Layer()
R.forest(L, cls, 11)
props(L, cls, 11, clear=leafy_clear, grass=(1, 2, 3, 4))
NA.natural_props(L, cls, 11, clear=leafy_clear)
NA.crag_props(L, cls, 11)
R.scatter(L, cls, [9], 0.04, lambda r: S.rock(r.randint(8, 26), r.randint(6, 16), ROCK, r.random()), 74)
# dry scrub on the scorched ground: rocks and a few thorny dead bushes
R.scatter(L, cls * SCORCH + 255 * ~SCORCH, [1, 6], 0.02,
          lambda r: S.rock(r.randint(8, 18), r.randint(6, 12), ((92, 60, 48), (138, 92, 64), (180, 128, 84), (214, 168, 112)), r.random()), 76, clearm)

lights = []
PLACED = []


def put(spr, cx, fy, dy=0, name=None):
    fx, fyp = cx * T, fy * T + dy
    L.add(spr, fx, fyp)
    if name:
        PLACED.append(dict(name=name, foot=[fx, fyp], w=spr.width, h=spr.height))


put(B.mast(), MAST[0], MAST[1], name='mast')
lights.append((int(MAST[0] * T), int(MAST[1] * T - 146), 22, (255, 60, 40), 0.7))
for (lx, ly) in ((PAD[0] + 0.2, PAD[1] + 0.6), (PAD[0] + 9.8, PAD[1] + 0.6), (PAD[0] + 0.2, PAD[1] + 7.2), (PAD[0] + 9.8, PAD[1] + 7.2)):
    L.add(B.pad_lamp(), lx * T, ly * T)
    lights.append((int(lx * T), int(ly * T - 20), 34, (255, 200, 110), 0.35))
for name, make, cx, fy, dy in HOMES + VILLAGE:
    put(make(), cx, fy, dy, name=name)
# the ladder up to Corvin's loft, against the stall's right wall (its foot is the way in: tools/everlight.py)
L.add(__import__('sec_everlight_parts').ladder(), (92.0 + 3.5) * T, 40 * T - 2)
fp = __import__('sec_everlight_parts').campfire()
L.add(fp, FIRE[0] * T, FIRE[1] * T)
lights.append((int(FIRE[0] * T), int((FIRE[1] - 1.1) * T), 72, (255, 150, 60), 0.5))
# Moro's stream bar (11 Dec, Zachary): an open tiki bar he stands behind (tiki_bar.py). The back shelf and the
# thatch are painted here, their foot on the back row; the counter in front is a game prop (tools/everlight.py).
import tiki_bar
L.add(tiki_bar.back(), (TIKI[0] + TIKI_W / 2) * T, (TIKI[1] + 1) * T)
for lx in (TIKI[0] + 0.2, TIKI[0] + TIKI_W - 0.2):
    lights.append((int(lx * T), int((TIKI[1] - 0.6) * T), 32, (255, 190, 100), 0.35))


def gardens():
    for _, (x0, y0, x1, y1), crops, _ in GARDENS:
        V.paint_beds(canvas, x0 + 1, y0 + 1, x1 - 1, y1 - 1, seed=x0 * 7 + y0)
    for title, (x0, y0, x1, y1), crops, side in GARDENS:
        kinds = crops.split()
        for i, y in enumerate(range(y0 + 1, y1)):
            k = kinds[i % len(kinds)]
            for x in range(x0 + 1, x1):
                L.add(V.crop(k, x * 31 + y), x * T + 12, y * T + 20)
        L.add(V.scarecrow(), ((x0 + x1) // 2 + 2) * T + 12, (y0 + 2) * T + 22)
        V.fence_box(L, x0, y0, x1, y1, side)
    for title, (x0, y0, x1, y1), beds, side in ALLOTMENTS:
        for (bx0, by0, bx1, by1), kind in beds:
            V.paint_beds(canvas, bx0, by0, bx1, by1, seed=bx0 * 5 + by0)
            for y in range(by0, by1 + 1):
                for x in range(bx0, bx1 + 1):
                    L.add(V.crop(kind, x * 13 + y * 7), x * T + 12, y * T + 20)
        V.fence_box(L, x0, y0, x1, y1, side)


def pieces():
    for kind, x, y, args, title in PIECES:
        fx = x * T + (SIZES.get(kind, 1) or 1) * T / 2
        fy = y * T + 22
        if kind == 'well':
            L.add(V.well(), fx, fy + 1)
        elif kind == 'sign':
            L.add(V.signpost(args['boards']), x * T + 12, fy)
        elif kind == 'washing':
            n = args.get('tiles', 4)
            L.add(V.washing_line(n, x + y), x * T + n * T / 2, fy)
        elif kind == 'cart':
            L.add(V.cart(), fx, fy)
        elif kind == 'woodpile':
            L.add(V.woodpile(), fx, fy)
        elif kind == 'stores':
            L.add(V.stores(x + y), fx, fy)
        elif kind == 'bench':
            L.add(V.bench_sprite(), x * T + 12, fy)
        elif kind == 'planter':
            L.add(V.planter_box(x + y), x * T + 12, fy)
    for (x, y) in LAMPS:
        img, (lx, ly) = V.lamp_post()
        L.add(img, x * T + 12, y * T + 22)
        lights.append((int(x * T + 12 + lx), int(y * T + 22 + ly), 34, (255, 200, 110), 0.32))


gardens()
pieces()
flower_beds()
shrubs()
G2.place_tall_grass(L, cls, 91, leafy_clear)
L.draw(canvas)
canvas = R.add_lights(canvas, lights)
save(canvas, 'everlight_falls', g, L)
json.dump(PLACED, open(OUT + 'everlight_falls_placed.json', 'w'), indent=1)
json.dump(solid_tiles(), open(OUT + 'everlight_falls_solid.json', 'w'), indent=1)
json.dump(dict(stairs=STAIRS, bridges=BRIDGE, pad=PAD, fire=FIRE), open(OUT + 'everlight_falls_layout.json', 'w'), indent=1)
print('village painted', canvas.size)
