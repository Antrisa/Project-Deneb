"""Build the final terrain and its corner tiles before painting Everlight.

Work a whole cell at a time. The sheet is 24 pixels per tile. A bend has
a few inset steps confined to a corner, with the full straight in between.
The same cell centres drive collision, fishing, decoration and water masks.
"""
import numpy as np

import render as R

T = 24


def paint(terrain, *, blended=False):
    # Small pixel cut-outs for convex and re-entrant corner tiles. Never
    # carve a stair, wooden deck, waterfall or a diagonal kissing corner.
    if isinstance(terrain, np.ndarray):
        tiles = terrain
    else:
        tiles = np.array([[R.CODES[c] for c in row] for row in terrain], np.uint8)
    rows, cols = tiles.shape
    cls = tiles.repeat(T, axis=0).repeat(T, axis=1)
    family = tiles.copy()
    family[np.isin(tiles, [2,3,4,5])] = 1
    family[tiles == 12] = 11
    p = np.pad(family, 1, mode="edge")
    val = np.pad(tiles, 1, mode="edge")
    shapes = (
        (5,3,2,1,1),              # grass and paths keep 14 straight pixels
        (9,6,5,4,3,2,1,1,1),      # banks
        (5,3,2,1,1),      # rock
    )
    if not blended:
        # Stable footprint for the existing scenery sampler. Small
        # differences at a corner must not reshuffle an entire grove.
        shapes = ((8,6,4,3,2,2,1,1), (7,5,4,3,2,1,1), (3,2,1))
    fixed = (14, 15, 16)
    for dy in (-1, 1):
        for dx in (-1, 1):
            a = p[1+dy:rows+1+dy,1:-1]
            b = p[1:-1,1+dx:cols+1+dx]
            c = p[1+dy:rows+1+dy,1+dx:cols+1+dx]
            corners = (a == b) & (b == c) & (a != family)
            corners &= ~np.isin(a, fixed) & ~np.isin(family, fixed)
            size = np.where(np.isin(a, (8, 9, 13)) | np.isin(family, (8, 9, 13)), 2,
                            np.where((a == 7) | (family == 7), 1, 0))
            for i, profile in enumerate(shapes):
                ys, xs = np.where(corners & (size == i))
                fill = val[ys+1+dy, xs+1+dx]
                y = ys*T + (T-1 if dy == 1 else 0)
                x = xs*T + (T-1 if dx == 1 else 0)
                for v, length in enumerate(profile):
                    for u in range(length):
                        cls[y-dy*v, x-dx*u] = fill
    return cls


def ground(name, tiles):
    """Commit a plan to the tile grid. Leave all solid/walkable decisions
    intact unless the sector explicitly lays a new trail."""
    if name == 'everlight_b':
        village(tiles)
        # Feed the curtain from a level pool above the rock face.
        # Both markers are water, so the shore and movement stay put.
        for row in tiles[7:10]:
            for x in range(35,41):
                if row[x] == '~':
                    row[x] = 'w'
        # Carry the east cliff to the actual waterline.
        tiles[13][41] = 'k'
        tiles[14][41:43] = 'kk'
    elif name == 'timber':
        tiles[38][21:23] = 'gg'   # the sawyers' sign above the western fork
    return paint(tiles)


def village(tiles):
    # Index spans are half-open. First tend the shoulders by hand where
    # two lanes meet. A large intersection has space for carts, a narrow
    # track has small breaks and a soft end, never a stamped circle.
    def fill(x0,y0,x1,y1, kind='p', over='pghit'):
        for row in tiles[y0:y1]:
            for x in range(x0,x1):
                if row[x] in over:
                    row[x] = kind
    def lay(*rects):
        for box in rects:
            fill(*box)

    # North-west approach climbs left above the bridge. The bench and
    # the spur have a level patch of grass between them and the trees.
    fill(6,6,14,11,'g','F')
    fill(9,11,15,14,'g','F')
    fill(11,13,18,16,'g','F')
    fill(13,16,21,18,'g','F')
    fill(8,6,27,27,'g','p')
    # Through the orchard arch into Wellspring Farm.
    fill(7,3,11,5,'g','F')
    fill(8,0,10,10,'p','Fgp')
    lay((9,8,13,11), (10,10,13,14), (11,13,16,15),
        (14,14,19,16), (17,15,20,18), (18,17,22,19), (20,18,23,21),
        (21,20,23,25), (22,24,25,26), (24,25,29,27), (27,26,30,29),
        (28,28,32,31), (31,28,35,31))
    # Bridge ends, the upper jetty and the stair from the lake.
    lay((41,28,63,31), (48,27,52,30), (49,16,53,18), (51,14,54,18),
        (55,18,57,21), (58,23,62,26), (62,25,65,29), (74,19,77,24))
    fill(41,31,61,33,'g','p')
    fill(40,24,44,25,'w','gw')
    fill(29,15,35,16,'w','gw')
    # Keep the span regular without smoothing off the stepped banks.
    fill(36,25,40,28,'w','gw')
    fill(37,31,40,35,'w','gw')
    fill(74,36,77,43)
    fill(73,36,74,40,'g','p')
    fill(77,36,78,40,'g','p')
    fill(65,43,71,44,'g','w')
    fill(77,44,81,45,'w','gw')
    # North row and houses along the east bank. Keep the shoulders
    # clear of utility poles, doorsteps and planter boxes.
    fill(88,27,128,33,'g','p')
    lay((86,28,93,31), (90,29,102,32), (94,27,98,30), (99,28,105,31),
        (102,27,115,30), (106,23,108,28), (112,28,121,31), (119,23,121,29),
        (117,29,127,32), (126,30,129,33),
        (81,40,90,42), (85,41,100,43), (91,39,94,42), (97,42,109,44),
        (103,39,106,43), (107,41,115,43), (113,40,126,42), (122,38,125,41),
        (125,41,128,43), (131,46,138,48), (134,45,137,47))
    fill(94,40,97,41,'g','p')
    fill(99,43,102,44,'p')
    fill(90,44,97,45,'g','w')
    fill(91,45,96,46,'w','gw')
    fill(98,46,103,47,'w','gw')
    # Paths below the landing. Widen the places where farmers turn
    # into the gardens and square the little apron by each porch.
    fill(78,72,83,74)
    fill(82,69,85,74)
    fill(94,67,97,73)
    fill(107,72,110,78)
    fill(95,75,110,81,'g','p')
    lay((94,71,96,77), (95,76,98,78), (97,77,100,79),
        (99,78,106,80), (103,79,106,81), (105,77,111,79),
        (101,74,105,76), (103,75,110,77), (107,73,110,77),
        (69,81,74,84), (73,84,76,87), (74,86,76,91), (70,90,75,92),
        (56,82,61,84), (75,50,84,53), (80,50,98,52), (84,51,86,54))
    fill(69,92,77,93,'g','p')
    fill(99,80,103,81,'g','p')
    fill(75,52,77,56)
    # The garden lane carries on to the bench by the stream, and the
    # south lane stops at the last cottage instead of in the grass.
    fill(115,55,121,57)
    fill(115,72,120,76,'g','p')
