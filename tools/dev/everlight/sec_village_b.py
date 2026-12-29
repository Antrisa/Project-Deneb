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
from settlers import house, sprite, fixture
import square as paving
import joinery
import scree
import orchard_gate
import ecology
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
BRIDGE = [(74, 43, 77, 49), (35, 28, 41, 31), (61, 81, 68, 84)]
# name, sprite, centre x, foot row (the door's walk tile), foot offset px
HOMES = [
    ('bow', 19.0, 46, 6),          # Moro & Tav'rin, on the sunward edge by the road
    ('corvin', 92.0, 40, 0),
    ('ilvessa', 96.5, 28, 8),
    ('garo', 120.0, 24, 2),
    ('wren', 107.0, 24, 8),
    ('okko', 122.0, 39, 16),
    ('saw', 136.0, 46, 4),
]
VILLAGE = [
    ('hall', 75.0, 20, 0),
    ('store', 104.5, 40, 0),
    ('hens', 112.0, 39, 0),
    ('smoke', 71.0, 90, 0),
    ('cott_w', 83.5, 70, 0),
    ('cott_e', 95.5, 67, 0),
    ('cott_l', 108.5, 73, 0),
    ('shed', 86.0, 54, 0),
]
TIKI, TIKI_W = (49, 46), 7                         # the tiki bar's back row, left tile; Moro stands a row below, the counter below him
PAD = (66, 60)                                     # the shuttle apron's top-left tile (10 x 7)
MAST = (63.0, 63)
FIRE = (75.5, 30.3)                                # the campfire's foot (tiles): the seats are round it
SQUARE = [(66, 22), (84, 22), (88, 26), (88, 32), (84, 36), (66, 36), (62, 32), (62, 26)]
GARDENS = [('The village garden', (100, 81, 109, 86), 'cabbage leek beans squash leek', 'top')]
ALLOTMENTS = [('The community gardens', (88, 52, 99, 57), [((89, 53, 92, 54), 'lettuce'), ((94, 53, 97, 54), 'cabbage'),
                                                          ((89, 56, 92, 56), 'carrot'), ((94, 56, 98, 56), 'squash')], 'top')]
# The base tile is shared by painting, collision and the clear area for
# scenery. The canopy of an ornamental tree can overhang its neighbour.
PIECES = [
    ('well', 82, 30, {}, 'The village well'),
    ('sign', 17, 54, {'boards': 'lr'}, 'Signpost'),
    ('sign', 66, 39, {'boards': 'rl'}, 'Signpost'),
    ('sign', 78, 74, {'boards': 'r'}, 'Signpost'),
    ('sign', 140, 35, {'boards': 'lr'}, 'Signpost'),
    ('washing', 111, 23, {'tiles': 4}, None),
]
SIZES = dict(V.SIZES, bench=2, pots=1, tackle=1, fruit=2, market=3, cargo=4,
             notice=2, bees=2, pennant=1, citrus=1, blossom=1, willow=1, cedar=1,
             mossrock=2, roses=1, planter=1, hedge=2, fence=2, grain=2)
# The square, from the hall steps past the two stalls to the bar walk.
# Grouped planters mark its corners. Leave the centre free for supper.
FURNISHINGS = {
    'pennant': [(72,21),(78,21),(65,35),(85,35),(61,23),(89,27)],
    'market': [(66,25)],
    'fruit': [(69,25),(88,40),(97,40),(110,40),(86,54)],
    'cart': [(84,25),(99,39),(86,56),(114,78)],
    'notice': [(81,25)],
    'bench': [(67,34),(82,34),(89,69),(100,68),(61,41),(11,6),(42,63),
              (72,70),(50,18),(119,54)],
    'planter': [(65,25),(83,25),(86,25),(66,34),(69,34),(81,34),(84,34),
                (71,21),(79,21),(101,27),(78,69),(85,54),(91,69),(139,47)],
    'pots': [(70,26),(80,25),(84,30),(64,34),(79,34),(60,41),
             (127,40),(105,73),(92,67),(74,88),(24,46),(83,54),(110,86),(121,54)],
    'woodpile': [(129,40),(77,88),(128,47),(130,48),(114,38)],
    'stores': [(115,39),(115,25),(11,45),(68,90),(127,35),(131,49)],
    'tackle': [(49,47),(48,42),(14,46),(74,89),(60,42)],
    'cargo': [(65,69)],
    'hedge': [(81,23),(83,23),(70,34),(77,34),
              (78,67),(87,68),(99,67),(113,73),(121,26)],
    'fence': [(66,20),(81,20),(88,26),(102,25),(128,41),(114,72),
              (99,69),(125,24),(24,34)],
    'grain': [(101,40),(106,40),(110,80),(87,58),(113,39)],
    'bees': [(113,83),(116,82),(46,77)],
    # Hand-placed groves frame the buildings at the sides of each frame.
    'blossom': [(68,19),(84,21),(63,23),(86,20),(101,24),(128,26),(79,65),
                (102,64),(121,74),(45,75),(38,68),(59,37),(87,39),(112,81)],
    'citrus': [(65,19),(91,24),(114,17),(127,20),(100,35),
               (83,57),(80,55),(101,58),(113,71),(97,84),(95,88),
               (98,90),(109,91),(112,88),(116,87),(110,81)],
    'willow': [(26,19),(45,27),(34,39),(43,43),(67,43),(71,50),(81,44),
               (100,51),(110,53),(52,69),(51,61),(68,78),(58,87),(67,94),
               (125,59),(135,54),(32,87),(41,74),(60,58)],
    'cedar': [(6,7),(24,17),(28,23),(58,17),(61,20),(70,12),(80,13),
              (93,15),(112,21),(131,29),(24,43),(14,38),(109,37),(88,65),
              (102,61),(116,72),(80,87),(35,67),(46,63)],
    'mossrock': [(26,23),(56,15),(48,73),(59,62),
                 (31,38)],
    'roses': [(82,21),(86,21),(64,25),(86,34),(91,27),
              (129,27),(24,45),(83,56),(79,70),(90,70),(92,68),(104,72),
              (111,75),(43,65),(70,70),(68,58),(56,34)],
}
for kind, points in FURNISHINGS.items():
    PIECES.extend((kind, x, y, {}, None) for x, y in points)
LAMPS = [(63,27),(87,27),(63,33),(87,33),(77,37),(72,42),(78,54),(65,59),(77,59),
         (79,71),(99,75),(43,32),(34,26),(24,37),(21,49),(55,15),(101,32),
         (128,28),(59,80),(69,80),(70,23),(80,23),(70,35),(80,35),(88,76),
         (85,43),(100,40),(116,43),(110,31),(56,39),(39,65),(30,73),
         (46,31),(86,60),(113,75),(74,83),(130,35),(48,23)]

# where people stand, look and gather: copses and hills keep off them
SPOTS = [(75, 30), (82, 31), (63, 61), (52, 50), (45, 35), (31, 23), (18, 55), (52, 2), (148, 37), (1, 56), (11, 9),
         (71, 66), (42, 66), (52, 86), (105, 78), (94, 59), (86, 46), (12, 49), (5, 53), (146, 35), (104, 79), (91, 51), (128, 42), (41, 35), (50, 20), (70, 33), (60, 66)]


def _boxes():
    """Tile boxes round every building, piece and garden, for keeping dressing off them."""
    out = []
    for name, cx, fy, dy in HOMES + VILLAGE:
        im = house(name); w, h = im.width / T, im.height / T
        out.append((cx - w / 2 - 1, fy + dy / T - h - 1, cx + w / 2 + 1, fy + 2))
    for e in solid_tiles():
        xs = [t[0] for t in e['tiles']]; ys = [t[1] for t in e['tiles']]
        out.append((min(xs) - 1, min(ys) - 2, max(xs) + 2, max(ys) + 2))
    out.append((41, 15, 51, 19))
    out += [(TIKI[0] - 1, TIKI[1] - 4, TIKI[0] + TIKI_W + 1, TIKI[1] + 3)]
    out += [(PAD[0] - 1, PAD[1] - 1, PAD[0] + 11, PAD[1] + 8), (61, 56, 66, 64), (70, 26, 81, 33)]
    out += [(a - 1, b - 1, c + 1, d + 1) for a, b, c, d in STAIRS + BRIDGE]
    return out


# Hand-set beds leave the full width of the entrance steps clear.
def beds():
    return [
        (15, 18, 46), (22, 23, 46),          # ship's bow
        (92, 94, 28), (98, 99, 28),         # bunting either side of the hull
        (103, 104, 24), (109, 110, 24),      # Wren
        (116, 117, 24), (122, 123, 24),      # Garo
        (70, 72, 20), (77, 79, 20),          # hall
        (80, 81, 70), (85, 86, 70),          # south lane
        (93, 93, 67), (97, 98, 67),
        (106, 106, 73), (110, 111, 73),
    ]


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


CLEAR = _boxes() + [(6,0,12,9)]


def _edit(g, cls):
    cm = np.zeros(cls.shape, bool)
    for (x0, y0, x1, y1) in CLEAR:
        cm[max(0, int(y0 * T)):int(y1 * T), max(0, int(x0 * T)):int(x1 * T)] = True
    cm |= SCORCH
    NA.copses(g, cls, 11, avoid=SPOTS, n=24, clear=cm, spacing=9)


g, cls, canvas, clearm = base('everlight_b', 11, stair_boxes=STAIRS, bridge_boxes=BRIDGE, keep_clear=CLEAR,
                              edit=_edit, hills=True, hill_avoid=SPOTS, hill_region=(30, 56, 52, 74),
                              hill_clear=CLEAR)
canvas = NA.vary_ground(canvas, cls, 11, clear=clearm)
scree.upland(canvas, cls, 11)


# ---------------------------------------------------------------- the sunward edge: scorched, dry ground
canvas, DRY = SG.paint(canvas, cls, CODEMAP)
leafy_clear = clearm | SCORCH | DRY
ground_detail(canvas, cls, 11, clear=leafy_clear)
R.decals(canvas, cls, [1, 2, 3, 4, 5], 1 / 260, [S.tuft((226, 196, 120), (140, 104, 52)), S.tuft((200, 160, 90), (120, 84, 44))],
         17, ~DRY | clearm | SG.GLAZED)                                                           # dry tufts on the straw
paving.entry_paths(canvas, cls)
paving.square(canvas, cls, SQUARE, FIRE)
joinery.jetty(canvas)
joinery.lookout(canvas, cls)
canvas.alpha_composite(joinery.apron(), (PAD[0] * T, PAD[1] * T))


def flower_beds():
    import leafy as LF
    for (bx0, bx1, by) in beds():
        V.paint_beds(canvas, bx0, by, bx1, by, seed=bx0 * 3 + by)
        rnd = random.Random(bx0 * 7 + by)
        col = rnd.choice(LF.FLOWER_COLS)
        for x in range(bx0, bx1 + 1):
            flowers = LF.flowers(x * 11 + by, colour=col)
            L.add(sprite('roses') if (x+by)%3 == 0 else sprite('daisies'), x*T+12, by*T+15)
            L.add(flowers, x*T+18, by*T+22)
            L.add(LF.flowers(x*17, colour=col), x*T+6, by*T+23)


L = R.Layer()
ecology.forest(L, cls, 11)
props(L, cls, 11, clear=leafy_clear, grass=(1, 2, 3, 4))
NA.natural_props(L, cls, 11, clear=leafy_clear)
ecology.grove(L, cls, 'tidelight', 11, clearm, dry=DRY, avoid=SPOTS)
ecology.shore(L, cls, 11, clearm)
NA.crag_props(L, np.where(SCORCH, 255, cls), 11)
ecology.ledge(L, cls, 11)
SG.outcrops(L,cls,74)
# dry scrub on the scorched ground: rocks and a few thorny dead bushes
R.scatter(L, cls * SCORCH + 255 * ~SCORCH, [1, 6], 0.02,
          lambda r: SG.chip(r.randint(8, 16), r.randint(5, 9), r), 76, clearm)

# The latch is rendered in game until the player repairs the gate.
L.add(orchard_gate.arch(), 9*T, 5*T)
MS.BLOCKS.update(((7,4),(10,4)))
lights = [(7*T+dx,5*T-55,34,(255,172,97),.48) for dx in (11,84)]
PLACED = []


def put(spr, cx, fy, dy=0, name=None):
    fx, fyp = cx * T, fy * T + dy
    L.add(spr, fx, fyp)
    if name:
        PLACED.append(dict(name=name, foot=[fx, fyp], w=spr.width, h=spr.height))


put(house('mast'), MAST[0], MAST[1], name='mast')
lights.append((int(MAST[0] * T), int(MAST[1] * T - 146), 22, (255, 60, 40), 0.7))
for (lx, ly) in ((PAD[0] + 0.2, PAD[1] + 0.6), (PAD[0] + 9.8, PAD[1] + 0.6), (PAD[0] + 0.2, PAD[1] + 7.2), (PAD[0] + 9.8, PAD[1] + 7.2)):
    L.add(B.pad_lamp(), lx * T, ly * T)
    lights.append((int(lx * T), int(ly * T - 20), 34, (255, 200, 110), 0.35))
for name, cx, fy, dy in HOMES + VILLAGE:
    art = house(name)
    put(art, cx, fy, dy, name=name)
    # Pool of last light at the actual sill, including offset doorways.
    from settlers import MATS
    if name in MATS and name != "corvin":
        dx, off = MATS[name]
        lights.append((int(cx*T+dx), int(fy*T+dy+off)-18, 53, (255,153,75), .18))
# the ladder up to Corvin's loft, against the stall's right wall (its foot is the way in: tools/everlight.py)
L.add(__import__('sec_everlight_parts').ladder(), (92.0 + 3.5) * T, 40 * T - 2)
fp = fixture('fire')
L.add(fp, FIRE[0] * T, FIRE[1] * T)
lights.append((int(FIRE[0] * T), int((FIRE[1] - 1.1) * T), 72, (255, 150, 60), 0.5))
# Moro's stream bar (11 Dec, Zachary): an open tiki bar he stands behind (tiki_bar.py). The back shelf and the
# thatch are painted here, their foot on the back row; the counter in front is a game prop (tools/everlight.py).
L.add(fixture('bar'), (TIKI[0] + TIKI_W / 2) * T, (TIKI[1] + 1) * T)
for lx in (TIKI[0] + 1, TIKI[0] + TIKI_W - 1):
    lights.append((int(lx * T), int((TIKI[1] - 0.9) * T), 32, (255, 190, 100), 0.35))


def gardens():
    for _, (x0, y0, x1, y1), crops, _ in GARDENS:
        V.paint_beds(canvas, x0 + 1, y0 + 1, x1 - 1, y1 - 1, seed=x0 * 7 + y0)
    for title, (x0, y0, x1, y1), crops, side in GARDENS:
        kinds = crops.split()
        for i, y in enumerate(range(y0 + 1, y1)):
            k = kinds[i % len(kinds)]
            for x in range(x0 + 1, x1):
                L.add(V.crop(k, x * 31 + y), x * T + 12, y * T + 20)
        L.add(sprite('scarecrow'), ((x0 + x1) // 2 + 2) * T + 12, (y0 + 2) * T + 22)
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
        if kind == 'washing':
            L.add(sprite('washing'), x * T + args['tiles'] * T / 2, fy)
        elif kind == 'cargo':
            L.add(fixture('cargo'), fx, fy)
        else:
            art = sprite(kind)
            if kind in ('cedar', 'blossom', 'willow', 'citrus', 'roses', 'pots', 'fence', 'hedge') and (x + y) % 2:
                art = art.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            L.add(art, fx, fy)
    for (x, y) in LAMPS:
        sx, sy = x*T + 12, y*T + 22
        lamp = sprite('lamp')
        away = (x < 75 or x in (77, 87, 101))
        if away:
            lamp = lamp.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        px = sx + (5 if away else -5)
        L.add(lamp, px, sy)
        # Match the lantern centre on the timber bracket, not its post.
        flame_x = px + (-6 if away else 6)
        lights.append((flame_x, sy-34, 30, (255,180,82), .38))
        lights.append((flame_x, sy-1, 44, (255,152,60), .15))


gardens()
pieces()
flower_beds()
G2.place_tall_grass(L, cls, 91, leafy_clear)
import afterglow
afterglow.draw(canvas, L)
canvas = R.add_lights(canvas, lights)
save(canvas, 'everlight_falls', g, L)
json.dump(PLACED, open(OUT + 'everlight_falls_placed.json', 'w'), indent=1)
json.dump(solid_tiles(), open(OUT + 'everlight_falls_solid.json', 'w'), indent=1)
json.dump(dict(stairs=STAIRS, bridges=BRIDGE, pad=PAD, fire=FIRE), open(OUT + 'everlight_falls_layout.json', 'w'), indent=1)
print('village painted', canvas.size)
