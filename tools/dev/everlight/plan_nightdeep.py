"""OBSTACLES is the live placement list. trails.py now supplies the terrain,
stairs and bridges to sec_nightdeep.py. The diagrams and other constants
below describe the original plans, retained for comparison.

The deep Nightfall sectors (4 Dec): Zachary, "kind of like the caverns we should do like different map sectors you
have to fight through to get to the warden" (a fixed chain of four, ward lamp as the quick way back); then, of the
first try, "a little too simple, i want some variety in sizes and shapes, some natural roadblocks and other shapes".
Nightfall Forest is the first; these are the next three, drawn in code as flat-colour plans in Nightfall's palette
(grid.py SECT), at 10 plan pixels a tile. 45-degree edges only (Zachary's rule: no circles).

    nightfall2  The Hollow Ravines (80 x 40, wide): in from the south-west. A long chasm runs corner to corner and
                the only way over is a natural stone bridge. Broken clearings joined by narrow necks, bramble
                thickets and forest islands, fallen logs across the trail, a dead-end pocket in the north-west.
    nightfall3  The Crystal Seams (56 x 60, tall): in from the west across a basin. A dark stream comes down from
                the north, over a cliff in a waterfall, and across the basin; a log bridge crosses it. The cliff
                runs the width of the map, with one stair up; above it, seams of warden stone and crystal.
    nightfall4  The Warden's Approach (48 x 64, narrow): in from the south up a zig-zag gorge between forest
                fingers, logs and boulders; then a ring of standing stones where the gloamhound waits; then a
                causeway of warden stone over a great hollow, out north to the Warden's Hollow.

OBSTACLES: the natural roadblocks, drawn by sec_nightdeep.py and solid in the game (their tiles become rock). Many
sit across the trail, so you step off it and round them:
    ('log', x, y, w)            a fallen trunk lying east-west, w tiles long, on row y
    ('vlog', x, y, h)           one lying north-south, h tiles long, in column x
    ('boulders', x0, y0, x1, y1)  a pile of boulders filling tiles x0..x1-1, y0..y1-1
    ('bramble', x0, y0, x1, y1)   a thorn thicket filling them
    ('stone', x, y)             a standing stone (2 x 2, x, y its top-left)
STAIRS, BRIDGES: boxes (x0, y0, x1, y1), tiles, x1 and y1 exclusive, for base(stair_boxes=, bridge_boxes=).

    python3 tools/dev/everlight/plan_nightdeep.py      (writes plans/Nightfall_*.png), then sec_nightdeep.py
"""
import os
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
TS = 10
FOREST, NIGHT, STONE, PATH, HOLLOW = (51, 69, 63), (115, 126, 119), (150, 144, 141), (203, 181, 159), (65, 78, 80)
WATER, CLIFF, FALLS = (86, 143, 149), (97, 94, 84), (212, 233, 220)

SIZE = {'nightfall2': (80, 40), 'nightfall3': (56, 60), 'nightfall4': (48, 64)}
FILE = {'nightfall2': 'Nightfall_Ravines.png', 'nightfall3': 'Nightfall_Seams.png', 'nightfall4': 'Nightfall_Approach.png'}

OBSTACLES = {
    'nightfall2': [
        ('log', 11, 33, 4),                # across the first stretch of trail: step round it
        ('bramble', 15, 26, 19, 29),        # a thicket across the neck into the middle clearing
        ('bramble', 22, 20, 25, 23),
        ('boulders', 28, 26, 31, 29),
        ('vlog', 33, 19, 3),                # at the foot of the bridge
        ('boulders', 50, 14, 53, 16),
        ('vlog', 56, 12, 4),
        ('bramble', 62, 15, 66, 18),
        ('boulders', 70, 4, 73, 6),
        ('bramble', 6, 9, 9, 12),           # in the dead-end pocket
    ],
    'nightfall3': [
        ('boulders', 8, 46, 11, 49),
        ('log', 15, 52, 4),
        ('bramble', 34, 42, 37, 45),
        ('vlog', 41, 38, 4),
        ('boulders', 44, 52, 47, 55),
        ('boulders', 30, 21, 33, 23),       # above the cliff
        ('bramble', 25, 15, 28, 17),
        ('log', 13, 8, 4),
        ('bramble', 40, 10, 43, 13),
    ],
    'nightfall4': [
        ('log', 18, 55, 4),                 # the gorge
        ('boulders', 10, 47, 12, 49),
        ('vlog', 26, 44, 4),
        ('bramble', 31, 46, 34, 49),
        ('stone', 14, 25), ('stone', 32, 25), ('stone', 14, 33), ('stone', 32, 33), ('stone', 23, 23),   # the ring
        ('boulders', 17, 11, 19, 13),       # on the landing halfway over the hollow
        ('boulders', 29, 11, 31, 13),
    ],
}
STAIRS = {'nightfall3': [(38, 26, 40, 30)]}
BRIDGES = {'nightfall3': [(25, 49, 34, 51)]}


def _px(p):
    return (p[0] * TS, p[1] * TS)


def poly(d, pts, col):
    d.polygon([_px(p) for p in pts], fill=col)


def octagon(d, x0, y0, x1, y1, cut, col):
    a, b, c, e = x0 * TS, y0 * TS, (x1 + 1) * TS, (y1 + 1) * TS
    k = cut * TS
    d.polygon([(a + k, b), (c - k, b), (c, b + k), (c, e - k), (c - k, e), (a + k, e), (a, e - k), (a, b + k)], fill=col)


def trail(d, pts, col=PATH, width=2):
    """A trail `width` tiles wide through tile points (every leg straight or at exactly 45 degrees). Each leg is the square of the
    trail's width swept from one point to the next, so a 45-degree leg has straight 45-degree sides. (Until 4 Dec
    the squares were stamped a tile apart, so every diagonal came out as a staircase of tile steps: one of the
    terrain glitches Zachary saw.)"""
    k = width * TS
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        a, b = (x0 * TS, y0 * TS), (x1 * TS, y1 * TS)
        corners = [(a[0] + ox, a[1] + oy) for ox in (0, k) for oy in (0, k)] + \
                  [(b[0] + ox, b[1] + oy) for ox in (0, k) for oy in (0, k)]
        d.polygon(_hull(corners), fill=col)


def _hull(pts):
    """The convex hull of a few points (monotone chain), in order round the outside."""
    pts = sorted(set(pts))
    if len(pts) < 3:
        return pts
    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    lo, hi = [], []
    for p in pts:
        while len(lo) >= 2 and cross(lo[-2], lo[-1], p) <= 0:
            lo.pop()
        lo.append(p)
    for p in reversed(pts):
        while len(hi) >= 2 and cross(hi[-2], hi[-1], p) <= 0:
            hi.pop()
        hi.append(p)
    return lo[:-1] + hi[:-1]


def ravines():
    W, H = SIZE['nightfall2']
    im = Image.new('RGB', (W * TS, H * TS), FOREST); d = ImageDraw.Draw(im)
    # west of the chasm: a south-west basin, the middle clearing, and a pocket in the north-west, joined by necks
    octagon(d, 3, 27, 21, 38, 4, NIGHT)
    octagon(d, 9, 14, 33, 28, 5, NIGHT)
    octagon(d, 2, 3, 15, 15, 4, NIGHT)
    poly(d, [(10, 13), (14, 13), (16, 16), (12, 16)], NIGHT)          # the neck into the pocket
    # east of it: an upper clearing, a long north-east stretch, and a pocket south-east
    octagon(d, 38, 8, 58, 26, 5, NIGHT)
    octagon(d, 52, 2, 77, 19, 5, NIGHT)
    octagon(d, 58, 24, 76, 37, 4, NIGHT)
    poly(d, [(62, 18), (66, 18), (68, 25), (64, 25)], NIGHT)          # the neck down to it
    # forest islands
    for box in ((24, 16, 27, 18), (48, 20, 51, 23), (60, 4, 63, 6), (71, 31, 73, 34), (6, 30, 8, 32)):
        octagon(d, *box, 1, FOREST)
    # the chasm, corner to corner at 45 degrees, and small hollows off it
    poly(d, [(18, 0), (26, 0), (66, 40), (58, 40)], HOLLOW)
    octagon(d, 3, 4, 7, 8, 2, HOLLOW)
    octagon(d, 40, 10, 45, 14, 2, HOLLOW)
    # the natural bridge: a spine of warden stone over the chasm
    poly(d, [(33, 17), (45, 17), (45, 21), (33, 21)], STONE)
    trail(d, [(12, 40), (12, 31), (18, 25), (27, 25), (31, 21), (34, 18), (45, 18), (50, 13), (60, 13), (64, 9), (80, 9)])
    trail(d, [(12, 25), (12, 18), (12, 12), (9, 9)])                  # up to the pocket
    trail(d, [(60, 13), (64, 17), (64, 26), (68, 30)])                # down to the south-east pocket
    return im


def seams():
    W, H = SIZE['nightfall3']
    im = Image.new('RGB', (W * TS, H * TS), FOREST); d = ImageDraw.Draw(im)
    octagon(d, 2, 34, 53, 57, 6, NIGHT)       # the basin
    octagon(d, 5, 3, 51, 30, 7, NIGHT)        # the terrace above
    poly(d, [(0, 47), (4, 47), (4, 52), (0, 52)], NIGHT)                # the way in from the west
    # seams of warden stone across the terrace, 45 degrees
    for (x, y) in ((8, 22), (18, 26), (30, 24)):
        poly(d, [(x, y), (x + 3, y), (x + 13, y - 10), (x + 10, y - 10)], STONE)
    octagon(d, 6, 4, 12, 9, 2, HOLLOW)
    octagon(d, 44, 34, 51, 41, 2, HOLLOW)
    # the stream: down from the north, over the cliff, across the basin and away south
    poly(d, [(45, 0), (48, 0), (48, 26), (45, 26)], WATER)
    poly(d, [(45, 26), (48, 26), (48, 30), (45, 30)], FALLS)
    poly(d, [(45, 30), (48, 30), (48, 33), (31, 50), (31, 60), (27, 60), (27, 50), (45, 32)], WATER)
    # the cliff across the map, with a jog, one stair up (STAIRS) and the falls through it
    poly(d, [(3, 30), (24, 30), (28, 26), (53, 26), (53, 30), (29, 30), (25, 34), (3, 34)], CLIFF)
    poly(d, [(45, 26), (48, 26), (48, 30), (45, 30)], FALLS)
    trail(d, [(0, 49), (12, 49), (25, 49)])
    trail(d, [(33, 49), (38, 44), (38, 25), (34, 21), (25, 12), (20, 7), (20, 0)])
    trail(d, [(25, 12), (12, 12), (9, 15)])                           # to the hollow's rim
    return im


def approach():
    W, H = SIZE['nightfall4']
    im = Image.new('RGB', (W * TS, H * TS), FOREST); d = ImageDraw.Draw(im)
    # the gorge, zig-zagging up between fingers of forest
    octagon(d, 14, 52, 34, 62, 3, NIGHT)
    octagon(d, 5, 44, 25, 55, 3, NIGHT)
    octagon(d, 19, 38, 41, 49, 3, NIGHT)
    # the ring of standing stones, where the gloamhound waits
    octagon(d, 7, 20, 41, 39, 7, NIGHT)
    # the great hollow, and the causeway over it to the north edge
    octagon(d, 3, 3, 44, 21, 6, HOLLOW)
    poly(d, [(21, 0), (27, 0), (27, 22), (21, 22)], STONE)
    octagon(d, 17, 9, 30, 15, 2, STONE)       # a landing halfway over
    trail(d, [(22, 64), (22, 57), (15, 50), (19, 46), (30, 46), (30, 40), (26, 36), (24, 36), (24, 24), (23, 23), (23, 0)])
    return im


if __name__ == '__main__':
    for key, fn in (('nightfall2', ravines), ('nightfall3', seams), ('nightfall4', approach)):
        fn().save(os.path.join(HERE, 'plans', FILE[key]))
        print('plans/' + FILE[key], SIZE[key])
