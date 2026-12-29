"""The colour fields and small marks of the walkable ground.

Keep the brightest tips together. A clear strip through the middle of a
trail and larger, quieter fields behind the tiny sprites help movement read.
"""
import numpy as np
from scipy import ndimage as nd
from render import marks, stamp


def ramp(colours):
    return np.array([tuple(bytes.fromhex(c)) for c in colours.split()], dtype=np.uint8)


GRASS = ramp('274b43 365f43 467742 598c46 6d9f47 7dad4a 8fb951 a7c957 c6dc68 e7e67a')
PATH = ramp('79463a a65d3d bb7747 c98b51 d99e5a e8b76b f0c578 f9d693 ffe3aa')
MOSS = ramp('191e40 1c2949 223253 273a59 284763 305269 366276 427581 549291 7ac7b5')
SHALE = ramp('332f4c 454366 534e71 5d5676 665e80 716987 7d7491 8f86a2 a49eb0')


def wash(shape, size, seed, stretch=1.0):
    """Low-frequency shapes with a hard pixel edge after palette lookup."""
    h, w = shape
    rng = np.random.default_rng(seed)
    zw = int(size * stretch)
    cells = rng.random((h // size + 2, w // zw + 2), dtype=np.float32)
    return nd.zoom(cells, (size, zw), order=1)[:h, :w] - .5


def trail_wear(paint, seed):
    """Ease the bends in the draft trail before painting turf and gravel.

    This array is only used for pigment. Even here, the middle ten pixels
    of each tile and all bridge ends, steps, cliffs and streams stay put.
    """
    road = paint == 6
    turf = (paint >= 1) & (paint <= 5)
    if not road.any() or not turf.any():
        return
    reach = nd.distance_transform_cdt(~road,'chessboard')
    bank = nd.distance_transform_cdt(~turf,'chessboard')
    y,x = np.nonzero((turf & (reach<=7)) | (road & (bank<=7)))
    edge = (abs(y % 24 - 11.5)>4.5) | (abs(x % 24 - 11.5)>4.5)
    y,x = y[edge],x[edge]
    # Smooth only the wide bends. The width of a narrow footpath at a
    # stair or a bridge end shouldn't depend on what lies beyond it.
    soft = nd.uniform_filter(road.astype(np.float32),21)
    curve = nd.uniform_filter(soft,13)[y,x]
    dry = wash(road.shape,27,seed+812)[y,x]
    gravel = wash(road.shape,8,seed+813)[y,x]
    mix = .55*(curve-.5) + .024*(bank[y,x]-reach[y,x]) + .32*dry + .12*gravel
    mix += .065*(road[y,x] & (curve<.32))
    paint[y,x] = np.where(mix>0,6,np.where(road[y,x],1,paint[y,x]))


def paint(img, cls, seed, night):
    grass = cls == 11 if night else np.isin(cls, (1, 2, 3, 4, 5))
    path = cls == 6
    foliage, trail = (MOSS, SHALE) if night else (GRASS, PATH)
    # A broad undulating shadow near the forest and the banks.
    # It wavers, so that it doesn't repeat the stepped outline in straight bands.
    distance = nd.distance_transform_cdt((cls != 0) & (cls != 7) & (cls != 13), 'chessboard').astype(np.float32)
    distance += (wash(cls.shape, 34, seed + 641) * 46 + wash(cls.shape, 11, seed + 642) * 14) * np.clip(distance / 14, 0, 1)
    colour = wash(cls.shape, 94, seed + 33, 1.35) * 2.7
    colour += wash(cls.shape, 27, seed + 755) * 1.55
    colour += wash(cls.shape, 6, seed + 27, 1.5) * .66
    colour -= np.clip(1.9 - distance * .047, 0, 1.9)
    # The plan's kinds of grass shift the tone, blurred so that no straight line shows where two kinds meet.
    kind = (cls == 5) * np.float32(.4) - (cls == 4) * np.float32(.7)
    colour += nd.uniform_filter(nd.uniform_filter(kind, 61), 41)
    # Forest is solid, but its floor should still show between roots.
    # Continue the grass under each crown. A dark fill underneath small
    # groups would show as a rectangle beyond the last row of trunks.
    depth = nd.distance_transform_cdt(cls == 0, 'taxicab')
    colour -= np.clip(depth * .083, 0, 3.0)
    grass |= cls == 0
    level = np.clip(colour + (4.55 if night else 5.92), 1, 7).astype(np.int8)
    img[grass] = foliage[level[grass]]
    # Small groups of leaves breaking up the patches, sparer in bright areas.
    ys, xs = marks(cls.shape, 8, seed + 7)
    dense = wash(cls.shape, 23, seed + 13)[ys, xs] > -.11
    sel = grass[ys, xs] & (dense | (np.arange(len(ys)) % 3 == 0))
    ys, xs = ys[sel], xs[sel]
    for ix in range(1, 8):
        pick = level[ys, xs] == ix
        y, x = ys[pick], xs[pick]
        stamp(img, grass, y, x, [(0, 0), (1, 1), (1, 2), (0, 3)], foliage[ix - 1])
        stamp(img, grass, y, x, [(-1, 0), (0, 2)], foliage[ix + 1])
        stamp(img, grass, y[::3], x[::3], [(-2, -1), (-1, 2), (-1, 4)], foliage[ix + 2])
    # Sunlit clover in denser patches. Groups of tips instead of white noise.
    ys, xs = marks(cls.shape, 16, seed + 138)
    sel = grass[ys, xs] & (colour[ys, xs] > -.45)
    y, x = ys[sel], xs[sel]
    stamp(img, grass, y, x, [(1, 0), (1, 1), (1, 2), (0, 3)], foliage[3])
    stamp(img, grass, y, x, [(0, 0), (0, 1), (-1, 2), (-1, 3)], foliage[7])
    stamp(img, grass, y[::4], x[::4], [(-1, 0), (-2, 2)], foliage[9])
    if not path.any():
        return img
    # Hard-packed centre, soft earth at the edges and patches of exposed gravel.
    dist = nd.distance_transform_cdt(~grass, 'chessboard')
    band = wash(cls.shape, 41, seed + 6, 1.2) * 1.6 + wash(cls.shape, 9, seed + 10) * 1.22
    band += wash(cls.shape, 3, seed + 221) * .55
    band += np.clip(dist * .27, 0, 2.8)
    band += 2.66
    img[path] = trail[np.clip(band[path], 1, 7).astype(np.uint8)]
    ys, xs = marks(cls.shape, 9, seed + 5)
    use = path[ys, xs] & ((dist[ys, xs] < 12) | (np.arange(len(ys)) % 3 == 0))
    y, x = ys[use], xs[use]
    stamp(img, path, y, x, [(0, 0), (0, 1)], trail[3])
    stamp(img, path, y, x, [(-1, 0)], trail[7])
    for i in (3, 11):
        yy, xx = y[i::i], x[i::i]
        stamp(img, path, yy, xx, [(0, -2), (1, -1), (1, 0), (1, 1), (0, 2), (0, 3)], trail[2])
        stamp(img, path, yy, xx, [(0, -1), (0, 0), (0, 1)], trail[5])
        stamp(img, path, yy, xx, [(-1, -1), (-1, 0), (-1, 1), (0, -1)], trail[7])
    return img


def trail_edges(img, cls, seed, night):
    """Break up an otherwise continuous line where the turf meets a trail.
    Keep the foot of the step in shade and tuck tiny tongues of grass into
    the gravel. No change to the centres of tiles, decks or cliff tops.
    """
    path = cls == 6
    grass = np.isin(cls, (11, 12) if night else (1, 2, 3, 4, 5))
    if not grass.any() or not path.any():
        return
    vegetation, road = (MOSS, SHALE) if night else (GRASS, PATH)
    earth = ramp('302644 403354 504467 5c5571 6c6980 7a7890') if night else ramp(
        '785131 8e612e a87238 c08d4b d9a858 e7b870')
    around = nd.distance_transform_cdt(~grass, 'chessboard')
    inside = nd.distance_transform_cdt(~path, 'chessboard')
    y, x = np.nonzero((grass & (inside < 6)) | (path & (around < 6)))
    if not len(y):
        return
    rng = np.random.default_rng(seed + 771)
    swell = wash(cls.shape, 7, seed + 389)[y, x]
    grain = wash(cls.shape, 2, seed + 877)[y, x]
    width = (around[y, x] - inside[y, x]) + swell * 5 + grain * 3
    # Small groups of grit leave a quieter silhouette than single-pixel noise.
    level = np.clip(1.52 + grain*2.2 + swell + rng.uniform(-.42,.42,len(x)),0,2).astype(int)
    rough = (width >= -0.4) & (width < 3.3)
    turf = (width < -0.4) & (width >= -3.7)
    img[y[turf], x[turf]] = vegetation[(3 + level[turf] - (width[turf] * .36).astype(int)).clip(1, 7)]
    img[y[rough], x[rough]] = earth[(level[rough] + (width[rough]*.8).astype(int)).clip(0, 5)]
    # Clear the old seam in the few pockets the new edge skips.
    exposed = (width >= 3.3) & (around[y, x] < 3)
    img[y[exposed], x[exposed]] = road[(3 + level[exposed]).clip(1,7)]
    exposed = (width < -3.7) & (inside[y, x] < 3)
    img[y[exposed], x[exposed]] = vegetation[4 + level[exposed]]
    # A few small tufts travel over the edge, with loose pebbles below.
    keep = (np.abs(width) < 1.4) & (rng.random(len(x)) < .068)
    y, x = y[keep], x[keep]
    both = grass | path
    stamp(img, both, y, x, [(0,-1),(0,0),(0,1),(0,2),(-1,0),(-1,1),(-2,2)], vegetation[2])
    stamp(img, both, y, x, [(-1,-1),(-2,-1),(-1,0),(-2,1),(-3,2)], vegetation[5])
    stamp(img, both, y, x, [(-3,-2),(-3,1)], vegetation[7])
    stamp(img, both, y[1::3], x[1::3], [(-4,-2),(-4,2),(-2,0)], vegetation[8])
    stamp(img, path, y[::2], x[::2], [(3,2),(3,3),(4,5)], earth[1])
    stamp(img, path, y[::2], x[::2], [(2,2),(3,5)], road[6])


def flower_hill(canvas, cls, clear, seed):
    """Sloping ribbons of buttercups, campion and asters on Flower Hill.

    The canopy casts its shadows later. Keep the petals in tight groups,
    with a handful of smaller buds just outside the band of open flowers.
    """
    from PIL import Image
    flowers = [
        ('...h.h.', '..hlhl.', '..mmmc.', '...cs..', '.v.s.v.', '..rsv..', '...rr..'),
        ('...hl..', '.lhhlh.', '.lhchl.', '..mml..', '...s..v', '.v.svr.', '..vrx..', '..xx...'),
        ('..hl...', '.lccm..', '..ms...', '.v.sv..', '..rx...'),
    ]
    colours = [
        ('fff7af', 'ffdc64', 'e4843e', 'b34f40'),
        ('fff5c0', 'ffac8c', 'e86470', 'b93e61'),
        ('fffbeb', 'fff0cf', 'dbb9aa', 'f2a53e'),
        ('ffe4ef', 'e0aeec', 'aa69ce', 'ffd374'),
    ]
    buds = []
    for ramp4 in colours:
        ink = dict(zip('hlmcsrvx', ramp(' '.join(ramp4)+' 3e7644 4a823b a8cd57 396539')))
        buds.append([np.array([(y-len(f)+1, x-3, *ink[c]) for y,row in enumerate(f)
                               for x,c in enumerate(row) if c != '.']) for f in flowers])

    # Feather into the open scene on the hill. Only knee-high plants
    # need the full rectangular clearance around Wren and the companions.
    centre = nd.distance_transform_cdt(clear,'taxicab')
    margin = wash(cls.shape, 22, seed+28, 1.6)
    meadow = (cls == 5) & (centre < 25+margin*32)
    safe = nd.binary_erosion(meadow, structure=np.ones((9, 9), bool))
    y, x = marks(cls.shape, 8, seed)
    take = safe[y,x] & safe[y-3,x]
    y, x = y[take], x[take]
    field = wash(cls.shape, 38, seed+1, 1.7) + .55*wash(cls.shape, 13, seed+2, 1.4)
    patches = wash(cls.shape, 71, seed+3, 1.5)
    art = np.array(canvas)
    rng = np.random.default_rng(seed+4)
    last = np.zeros(cls.shape, bool)
    for py,px in zip(y,x):
        a = field[py,px]
        if last[py,px] or rng.random() > np.clip(.43+a*1.75, .024, .94):
            continue
        dry = patches[py,px] + rng.uniform(-.032,.032)
        kind = int(dry>-.14) + int(dry>0) + int(dry>.15)
        idx = rng.integers(0,2) if a>0 and rng.random()<.68 else 2
        dy,dx,r,g,b = buds[kind][idx].T
        art[py+dy,px+dx,:3] = np.stack((r,g,b),axis=-1)
        last[py-5:py+6,px-5:px+6] = True
    canvas.paste(Image.fromarray(art))
