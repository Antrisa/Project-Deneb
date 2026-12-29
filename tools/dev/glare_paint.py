"""Paints the Glare, Everlight's sunward dungeon, on the same whole-tile grid as the Sunward Road (24 Dec 2026).

    python3 tools/dev/glare_paint.py [key ...]      repaint art/lunar/*sun_*.png from scripts/map_data.gd

tools/build.py calls render() for every sun_ map too, so a full build gives the same pictures. The legs used to be one
48-pixel swatch repeated over the whole map, with walls cut at 45 degrees: thin ridges came out as broken arrowheads
and the molten glass was hidden under blue water. Now each band has its own ground:

    flats     salt-glass in big cracked plates, clear teal panes, sand blown in along the rocks
    canyons   wind-rippled sand, hard-pan shelves and gravel, scorched rings round the cinder vents
    anchor    Precursor flagstones in mixed sizes, a dark border course, gold and crystal inlay, sand drifted in

Walls keep the station's rule (the picture stands a tile taller than its tiles) because collision reads their alpha:
main.gd _wall_open_at. Everything is hard-edged pixels at 24 to a tile. numpy, scipy and Pillow only.
"""
import os
import sys
import zlib

import numpy as np
from PIL import Image
from scipy import ndimage as nd
from scipy.spatial import cKDTree

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
T = 24
SOLID = '#W'
CORNER = (5, 3, 2, 1, 1)                       # the rock corner of everlight/tile_edges.py


def ramp(colours):
    return np.array([tuple(bytes.fromhex(c)) for c in colours.split()], np.uint8)


SALT = ramp('8f98a6 a9b1b8 c2c8c8 d5d9d2 e4e6da f0efe0 faf7e8 fffdf4')
PANE = ramp('5d95a0 74aeb2 8ec4c2 aad8d0 c9ebe0 ecfcf2')
DRIFT = ramp('a87b52 c39561 d9ae72 e8c386 f3d69c fbe7b8')
SAND = ramp('8c4a37 a65c3d c07246 d3894f e19d5a ecb069 f5c57d fcdb99')
PAN = ramp('6e3a38 87493c a05b43 b56d4c c88159 d9976a')
CAP = ramp('6a3036 903d33 a74a36 bc5634 d1683c de7b3e ed914a f3a456 ffbd62')
FACE = ramp('422332 5a2a35 752f38 8f3636 a7423c be4d38 d76136 e17540 f38d44 fba553 ffc35f ffd67a')
STONE = ramp('2e2147 3a2a58 48356b 56417d 644d8e 735b9d 846cad 9a83bf b7a3d4')
ROOF = ramp('17102a 1e1535 271c42 31244f 3c2d5e 493970')
GILT = ramp('4a2c3a 7f4a3c b87539 e3a545 ffd978')
CRYSTAL = ramp('1d3a5c 27668a 38a0b8 72d8dc c8fff2')
MOLTEN = ramp('3a1a22 5e2424 98301f d2501c f47a1e ffa62e ffd257 fff3a6')
BANDS = {'sun_1': 'flats', 'sun_2': 'flats', 'sun_3': 'flats', 'sun_4': 'canyons', 'sun_5': 'canyons', 'sun_6': 'canyons',
         'sun_7': 'anchor', 'sun_8': 'anchor', 'sun_9': 'anchor', 'sun_heart': 'anchor'}


def band_of(key):
    return BANDS[key[:-2] if key.endswith('_m') else key]


# ---------------------------------------------------------------- fields
def wash(shape, size, rng, stretch=1.0):
    """Smooth noise, -.5 to .5, with cells `size` pixels tall."""
    h, w = shape
    zw = max(2, int(size * stretch))
    cells = rng.random((h // size + 3, w // zw + 3), dtype=np.float32)
    return nd.zoom(cells, (size, zw), order=1)[:h, :w] - .5


def plates(shape, size, rng, squash=1.0):
    """Cracked plates: (a number for the plate, a random tone 0-1, distance to its edge, lit from the top left)."""
    h, w = shape
    gy, gx = np.mgrid[-1:int(h * squash) // size + 3, -1:w // size + 3]
    pts = np.stack([(gy + rng.uniform(.08, .92, gy.shape)).ravel() * size, (gx + rng.uniform(.08, .92, gx.shape)).ravel() * size], 1)
    yy, xx = np.mgrid[0:h, 0:w]
    warp = wash(shape, 11, rng) * 7
    d, i = cKDTree(pts).query(np.stack([(yy * squash + warp).ravel(), (xx + warp).ravel()], 1), k=2, workers=-1)
    edge = ((d[:, 1] - d[:, 0])).reshape(shape)
    who = i[:, 0].reshape(shape)
    crack = (who != np.roll(who, 1, 0)) | (who != np.roll(who, 1, 1))
    lit = (np.roll(crack, 1, 0) | np.roll(crack, 1, 1)) & ~crack
    return who, rng.random(len(pts))[who], edge, crack, lit


def pick(pal, level):
    return pal[np.clip(level, 0, len(pal) - 1).astype(np.int16)]


def scale(img, mask, k):
    img[mask] = np.clip(img[mask] * np.asarray(k, np.float32), 0, 255).astype(np.uint8)


def up(m, k):
    out = np.zeros_like(m)
    out[:-k] = m[k:]
    return out


def down(m, k):
    out = np.zeros_like(m)
    out[k:] = m[:-k]
    return out


def right(m, k):
    out = np.zeros_like(m)
    out[:, k:] = m[:, :-k]
    return out


def footprint(solid):
    """The wall tiles in pixels, with a few pixels stepped off each free corner."""
    m = solid.repeat(T, 0).repeat(T, 1)
    p = np.pad(solid, 1, mode='edge')
    for dy in (-1, 1):
        for dx in (-1, 1):
            free = solid & ~p[1 + dy:p.shape[0] - 1 + dy, 1:-1] & ~p[1:-1, 1 + dx:p.shape[1] - 1 + dx] \
                & ~p[1 + dy:p.shape[0] - 1 + dy, 1 + dx:p.shape[1] - 1 + dx]
            for y, x in zip(*np.nonzero(free)):
                py = y * T + (T - 1 if dy == 1 else 0)
                px = x * T + (T - 1 if dx == 1 else 0)
                for v, n in enumerate(CORNER):
                    xs = [px - dx * u for u in range(n)]
                    m[py - dy * v, xs] = False
    return m


# ---------------------------------------------------------------- the three grounds
def salt(shape, near, rng):
    big, mid, fine = wash(shape, 90, rng, 1.4), wash(shape, 26, rng), wash(shape, 4, rng, 1.6)
    who, tone, edge, crack, lit = plates(shape, 58, rng, 1.25)
    level = 4.26 + big * 2.7 + (tone - .5) * 1.32 + mid * 1.2 + fine * .61
    img = pick(SALT, level)
    # finer crazing inside some of the plates
    _, _, _, craze, craze_lit = plates(shape, 19, rng)
    crazed = (tone > .62) & (mid > -.12)
    img[craze & crazed] = pick(SALT, level - 1.6)[craze & crazed]
    img[craze_lit & crazed] = pick(SALT, level + 1)[craze_lit & crazed]
    # panes where the melt set clear: teal, with long slanting reflections
    pane = (tone < .095) & (edge > 3 + fine*3.5 + mid*2)
    yy, xx = np.mgrid[0:shape[0], 0:shape[1]]
    # Thin refraction bands are broken at each fracture. Deeper glass
    # goes turquoise towards the centre and milky towards the lip.
    ray = (xx + yy + who*7) % 61
    glass = 2.3 + big * 2 + mid + .7*fine + (ray < 8)*1.6 + (ray == 10)*1.35
    glass += np.select([edge<8,edge>29], [.85,-.7], 0)
    img[pane] = pick(PANE, glass)[pane]
    rim = pane & ~nd.binary_erosion(pane)
    img[rim] = PANE[0]
    img[rim & down(~pane, 1)] = PANE[4]
    # the plates' own seams: a dark line with a raised, sunlit lip on its far side
    seam = crack & (wash(shape, 15, rng) > -.27)
    img[seam] = pick(SALT, level - 2.4)[seam]
    img[lit & ~pane & (fine>-.21)] = SALT[7]
    img[rim & (mid>.09) & (fine>.10)] = PANE[5]
    # sand blown in along the foot of the rocks and lying in long tongues
    blown = near * .031 - mid * 1.15 - big * 1.01 + fine * .38
    sand = blown < .30
    img[sand] = pick(DRIFT, 3.2 + mid * 3 + fine * 1.6)[sand]
    img[(blown >= .30) & (blown < .35)] = DRIFT[2]
    img[(blown >= .35) & (blown < .39)] = SALT[6]
    glint = rng.random(shape) > .9984
    img[glint & ~sand] = SALT[7]
    shine = glint & pane & (mid > .07) & ~sand
    img[(up(shine,1) | down(shine,1) | right(shine,1)) & pane] = PANE[5]
    return img, sand


def dunes(shape, near, rng):
    big, mid, fine = wash(shape, 96, rng, 1.3), wash(shape, 30, rng, 1.5), wash(shape, 4, rng, 2)
    yy, xx = np.mgrid[0:shape[0], 0:shape[1]].astype(np.float32)
    level = 4.0 + big * 2.6 + mid * 1.3 + fine * .7
    # wind ripples: long, wandering crests that fade out over the flats between them
    phase = (yy + xx * .22 + big * 74 + mid * 26) / 10.5
    crest = phase - np.floor(phase)
    strong = wash(shape, 44, rng, 1.7) + .04
    broken = (wash(shape, 7, rng, 3.0) > -.205) & (near>9)
    # Broad sunward faces between the ripples instead of a field of
    # parallel furrows. More amber grit in the lee of the sandstone.
    level += np.clip((near-28)*.036,-.85,0) + .32*(crest>.52)
    lee = (crest < .15) & (strong > -.08) & broken
    top = (crest > .82) & (strong > .02) & broken
    level = level - lee * 1.06 + top * .92
    img = pick(SAND, level)
    # shelves of cracked hard-pan where the wind has swept the sand off
    shelf = (wash(shape, 60, rng, 1.5) + mid * .32 + fine * .06) > .285
    _, tone, _, crack, lit = plates(shape, 24, rng, 1.2)
    pan = 3.2 + (tone - .5) * 2.0 + mid + fine * .8
    hard = pick(PAN, pan)
    hard[crack] = pick(PAN, pan - 2)[crack]
    hard[lit] = pick(PAN, pan + 1.3)[lit]
    img[shelf] = hard[shelf]
    img[shelf & down(~shelf, 1)] = PAN[1]
    img[shelf & down(~shelf, 2) & ~down(~shelf, 1)] = PAN[1]
    img[~shelf & down(shelf, 1)] = SAND[6]
    return img, ~shelf


def glow(img, cx, cy, radius, colour, crop=True):
    x0,y0 = max(0,cx-radius),max(0,cy-radius)
    patch = img[y0:cy+radius,x0:cx+radius]
    y,x = np.ogrid[y0:y0+patch.shape[0], x0:x0+patch.shape[1]]
    v = np.hypot(x-cx, (y-cy)*1.25)/radius
    tint = np.round(np.maximum(0,1-v)**1.6*9)*crop/9
    patch[:] = np.clip(patch+tint[...,None]*colour,0,255)


def anchor(prop):
    px, py, pw, ph = (int(v) for v in prop[1:5])
    dx, dy = prop[6] if len(prop)>6 else (0,0)
    return px*T + pw*T//2 + dx, (py+ph)*T - 5 + dy


def flags(shape, near, rng, open_tiles, key, props=()):
    """Precursor paving: slabs of one to two tiles laid in courses, worn smooth down the middle of the halls."""
    th, tw = open_tiles.shape
    h, w = shape
    img = np.zeros((h, w, 3), np.uint8)
    big, mid, fine = wash(shape, 80, rng, 1.3), wash(shape, 22, rng), wash(shape, 3, rng, 1.5)
    slab = -np.ones((th, tw), np.int32)
    boxes = []
    for y in range(th):
        for x in range(tw):
            if slab[y, x] >= 0:
                continue
            for bw, bh in ((2, 2), (2, 1), (1, 2), (1, 1)) if rng.random() < .55 else ((2, 1), (1, 1)):
                if y + bh <= th and x + bw <= tw and (slab[y:y + bh, x:x + bw] < 0).all() and rng.random() < .72:
                    break
            else:
                bw = bh = 1
            slab[y:y + bh, x:x + bw] = len(boxes)
            boxes.append((x * T, y * T, bw * T, bh * T))
    tone = rng.normal(0, .5, len(boxes)).clip(-1, 1)
    who = slab.repeat(T, 0).repeat(T, 1)
    level = 3.6 + tone[who] + big * 1.5 + mid * .9 + fine * .7
    img[:] = pick(STONE, level)
    seam = (who != right(who, 1)) | (who != down(who, 1))
    seam[0] = seam[:, 0] = False
    lit = (right(seam, 1) | down(seam, 1)) & ~seam
    low = (up(seam, 1) | np.roll(seam, -1, 1)) & ~seam
    img[lit] = pick(STONE, level + 1.3)[lit]
    img[low] = pick(STONE, level - 1.1)[low]
    img[seam] = pick(STONE, level * .4)[seam]
    # chips knocked off corners and cracks running over a slab
    for x, y, bw, bh in boxes:
        r = rng.random()
        if r < .16:
            n = int(rng.integers(4, 9))
            for v in range(n):
                img[y + 1 + v, x + 1:x + 1 + n - v] = STONE[1 if v + 1 < n else 2]
        elif r < .27:
            cx, cy = x + int(rng.integers(5, bw - 4)), y + 1
            while cy < y + bh - 1 and x < cx < x + bw - 2:
                img[cy, cx] = STONE[1]
                img[cy, cx + 1] = pick(STONE, level[cy, cx] + 1)
                cy += 1
                cx += int(rng.integers(-1, 2))
    # a border course of darker stone along every wall, edged with a gold fillet
    grid = nd.distance_transform_cdt(np.pad(open_tiles, 1), 'chessboard')[1:-1, 1:-1]
    course = (grid == 1).repeat(T, 0).repeat(T, 1)
    scale(img, course, (.70, .70, .80))
    inner = (grid >= 2).repeat(T, 0).repeat(T, 1)
    ring = nd.distance_transform_cdt(inner, 'chessboard')
    img[ring == 2] = GILT[1]
    img[ring == 3] = GILT[3]
    img[ring == 4] = GILT[0]
    img[(ring == 3) & (wash(shape, 6, rng) > .22)] = GILT[1]            # worn through here and there
    # Leave room for the brass footings, including their art offsets.
    bases = [anchor(p) for p in props]
    # crystal studs set in the paving, in a wide diamond lattice
    for ty in range(2, th - 2):
        for tx in range(2, tw - 2):
            if (tx + ty) % 8 or (tx - ty) % 8 or grid[ty, tx] < 3 or grid[ty - 1, tx - 1] < 3:
                continue
            cx, cy = tx * T, ty * T
            dead = rng.random() < .45
            if any(abs(cx-u)<25 and abs(cy-v)<20 for u,v in bases):
                continue
            if not dead:
                glow(img, cx, cy, 27, (6,35,52))
            for r, c in ((7, STONE[0]), (6, GILT[1 if dead else 2]), (5, STONE[0]),
                         (4, CRYSTAL[0 if dead else 2]), (2, CRYSTAL[1 if dead else 3])):
                for v in range(-r, r + 1):
                    n = r - abs(v)
                    img[cy + v, cx - n:cx + n + 1] = c
            img[cy - 2, cx - 1:cx + 1] = CRYSTAL[2 if dead else 4]
    # the desert has got in: sand in the corners
    blown = near * .062 - mid * 1.3 - big * 1.5 + fine * .4
    sand = blown < -.12
    img[sand] = pick(DRIFT, 1.6 + mid * 2.4 + fine * 1.5)[sand]
    img[(blown >= -.12) & (blown < -.06)] = DRIFT[0]
    return img, sand


def dais(img, cx, cy, r, open_px, rng):
    """The sun inlay under the Kindler: eight sides and sixteen rays, half its crystal gone dark."""
    yy, xx = np.mgrid[0:img.shape[0], 0:img.shape[1]]
    dx, dy = np.abs(xx - cx), np.abs(yy - cy) * 1.25
    octo = np.maximum(np.maximum(dx, dy), (dx + dy) * .7071)
    turn = (np.arctan2((yy - cy) * 1.25, xx - cx) / (2 * np.pi) * 16 + .5) % 1
    wedge = np.abs(turn - .5)
    on = open_px & (octo < r)
    for lo, hi, c in ((0, r, GILT[1]), (0, r - 2, GILT[3]), (0, r - 5, STONE[0]), (0, r - 7, STONE[3]), (0, r - 26, GILT[2]),
                      (0, r - 28, STONE[1]), (0, r * .34, GILT[3]), (0, r * .34 - 3, STONE[2])):
        img[on & (octo < hi)] = c
    ray = on & (octo > r * .36) & (octo < r - 30) & (wedge < .46 * (1 - octo / r))
    img[ray] = GILT[3]
    img[ray & (yy > cy) & (wedge < .1)] = GILT[4]
    stud = on & (np.abs(octo - (r - 16)) < 5 - np.abs(wedge) * 46)
    img[stud] = CRYSTAL[2]
    img[stud & (np.abs(octo - (r - 16)) < 1.5)] = CRYSTAL[3]


# ---------------------------------------------------------------- molten glass, walls
def molten(img, pool, rng, sandy):
    """Crusted melt with the light showing between the plates. The rim is scorched and lit from below."""
    shape = pool.shape
    if not pool.any():
        return
    out = nd.distance_transform_cdt(~pool, 'chessboard')
    grain = wash(shape, 5, rng) * 5
    halo = (out > 0) & (out + grain < 22)
    scale(img, halo & (out + grain < 12), (.80, .62, .56))
    scale(img, halo & (out + grain >= 12), (.98, .84, .72))
    img[(out > 0) & (out <= 3)] = MOLTEN[0]
    img[(out == 4) & down(pool, 4)] = MOLTEN[3]
    deep = nd.distance_transform_cdt(pool, 'chessboard')
    _, tone, edge, crack, _ = plates(shape, 26, rng, 1.3)
    wide = wash(shape, 34, rng)
    heat = 6.6 - edge * .55 - np.clip(deep - 8, 0, 30) * .035 + wide * 2.2 + wash(shape, 4, rng, 2) * 1.2
    crust = (edge > 5 + wide * 5) & (tone > .22) & (deep > 5)
    level = np.where(crust, 1.0 + (tone - .5) * 1.6 + (edge < 8) * 1.0, np.clip(heat, 3, 7))
    img[pool] = pick(MOLTEN, level)[pool]
    img[pool & (deep <= 2)] = MOLTEN[6]
    img[pool & down(~pool, 1)] = MOLTEN[2]
    wall = np.zeros_like(pool)
    for k in range(1, 8):                                     # the far bank, seen from the south
        wall |= pool & down(~pool, k)
    img[wall] = pick(MOLTEN, 1 + deep * .45)[wall]


def cliffs(mask, foot, rng):
    """Sun-rock: a cap of broken slabs over a banded sandstone face, as on the Sunward Road (sun_ground.mesa)."""
    shape = mask.shape
    y, x = np.mgrid[0:shape[0], 0:shape[1]]
    big, flow, fine = wash(shape, 70, rng), wash(shape, 17, rng), rng.random(shape)
    _, tone, depth, crack, lit = plates(shape, 40, rng, 1.35)
    level = 3.8 + (tone - .5) * 2.4 + big * 2.4 + wash(shape, 5, rng) * 1.1
    # Hard strata jut out of the cap in weathered flakes.
    ledge = (depth < 6+flow*5) & (big>-.11)
    level += np.where(ledge, .75, -.09) + .38*(depth>19)
    img = pick(CAP, level)
    img[crack] = pick(CAP, level - 2.4)[crack]
    img[lit] = pick(CAP, level + 1.8)[lit]
    high = np.clip(45 + big * 6, 42, 47).astype(int)
    wall = mask & (foot <= high)
    v = (y * .48 + flow * 4 + big * 8).astype(int)
    u = x + (v // 6) * 2 + np.rint(flow * 2).astype(int)
    flute = (u + (v // 10) * 13) % 31
    val = np.take([4, 3, 4, 6, 5, 5, 4, 4, 3, 2, 5, 6, 7, 6, 6, 5, 4, 3, 3, 5, 4], v % 21)
    val = val + np.choose(flute // 8, [0, 1, 0, -1]) + (fine > .963) - (fine < .05).astype(int)
    val += np.where((flute == 0) & (flow < -.05), -2, 0) + np.where((flute == 1) & (flow < 0), 1, 0)
    val += np.where(foot < 7, -2, 0) + np.where(foot > high - 8, -1, 0)
    img[wall] = FACE[np.clip(val[wall], 1, 10)]
    for off, c in ((3, 3), (2, 7), (1, 9), (0, 10)):
        img[wall & (foot == high - off)] = FACE[c]
    rim(img, mask, wall, FACE[1], FACE[9], FACE[0], foot)
    return img


def masonry(mask, foot, rng, art):
    """The Anchor's walls: the painted bricks and roof slabs, shaded down to the floor and crowned with the gold band."""
    shape = mask.shape
    y, x = np.mgrid[0:shape[0], 0:shape[1]]
    face_art = np.asarray(Image.open(os.path.join(art, 'anchor', 'wall.png')).convert('RGB')).astype(np.float32)
    # The broken vault is one field of dark, faceted glass. Its fracture
    # lines cross the tile seams and stop at the painted brick cornice.
    who, tone, depth, crack, lit = plates(shape, 38, rng, 1.35)
    grain = wash(shape, 7, rng, 1.5)
    light = wash(shape, 54, rng)
    ray = (x+y+who*13) % 67
    plane = (ray<8) & (tone>.46) & (grain>-.16)
    value = 1.94 + 1.93*(tone-.5) + 1.88*light + .78*grain + plane*.68
    value += np.where(depth<6,-.43,0)
    a = pick(ROOF, value).astype(np.float32)
    a[crack] = ROOF[0]
    a[lit] = pick(ROOF, value[lit]+1.1)
    a[lit & (grain>.31) & (light>.12)] = STONE[4]
    wall = mask & (foot <= 48)
    v = np.clip(48 - foot, 0, 47)
    shade = np.select([v < 2, v < 12], [1.0, .98], 1.0 - (v - 12) / 36 * .42)
    tint = shade[..., None] * np.array([.80, .84, .90], np.float32)
    a[wall] = (face_art[v, x % 48] * tint)[wall]
    # crystal conduits let into the brick every six tiles, most of them dead
    lane = x // T
    slot = (lane % 6 == 2) & (np.abs(x % T - 11.5) < 3) & (v > 15) & (v < 41) & wall
    whole = nd.uniform_filter1d(wall.astype(np.float32), 13, axis=1) > .99
    slot &= whole
    live = ((lane // 6) * 7 + 3) % 5 < 2
    img = np.clip(a, 0, 255).astype(np.uint8)
    img[slot] = STONE[0]
    core = slot & (np.abs(x % T - 11.5) < 2) & (v > 16) & (v < 40)
    img[core] = np.where(live[core][:, None], CRYSTAL[3], CRYSTAL[1])
    img[core & (x % T == 11) & live] = CRYSTAL[4]
    cast = nd.distance_transform_cdt(~(core & live), 'chessboard')
    refl = wall & (cast>0) & (cast<13)
    img[refl] = np.clip(img[refl]+np.ceil((13-cast[refl,None])/3)*[1,6,7],0,255)
    rim(img, mask, wall, STONE[0], STONE[5], ROOF[0], foot)
    return img


def rim(img, mask, wall, dark, light, floor_line, foot):
    edge = nd.distance_transform_cdt(np.pad(mask, 1, constant_values=True), 'chessboard')[1:-1, 1:-1]
    img[(edge == 2) & ~wall] = light
    img[edge == 1] = dark
    img[mask & (foot == 1)] = floor_line


# ---------------------------------------------------------------- one map
def inside(shape, polys):
    """Pixels within the plan's outlines (tiles), so a pool keeps its eight straight sides."""
    yy, xx = np.mgrid[0:shape[0], 0:shape[1]]
    y, x = (yy + .5) / T, (xx + .5) / T
    out = np.zeros(shape, bool)
    for pts in polys:
        m = np.zeros(shape, bool)
        for (x1, y1), (x2, y2) in zip(pts, pts[1:] + pts[:1]):
            if y1 != y2:
                m ^= ((y1 > y) != (y2 > y)) & (x < x1 + (y - y1) * (x2 - x1) / (y2 - y1))
        out |= m
    return out


def grit(img, ok, rng, pal, every):
    """Loose stones: two to five pixels wide, lit on top, with a shadow to the south-east."""
    ys, xs = np.nonzero(ok[4:-6, 4:-10])
    for i in rng.choice(len(ys), len(ys) // every, replace=False):
        y, x = int(ys[i]) + 4, int(xs[i]) + 4
        w, h = int(rng.integers(2, 6)), int(rng.integers(2, 4))
        if not ok[y - 1:y + h + 2, x - 1:x + w + 3].all():
            continue
        scale(img, (slice(y + h, y + h + 1), slice(x + 1, x + w + 2)), .7)
        img[y:y + h, x:x + w] = pal[1]
        img[y, x:x + w - 1] = pal[2]
        img[y + h - 1, x + 1:x + w] = pal[0]


def render(key, rows, holes=(), art=None, props=()):
    """(floor, walls, walls_top, pool mask or None) for one leg."""
    art = art or os.path.join(ROOT, 'art', 'lunar')
    band = band_of(key)
    rng = np.random.default_rng(zlib.crc32(key.encode()))
    tiles = np.array([list(''.join(r)) for r in rows])
    solid = np.isin(tiles, list(SOLID))
    body = footprint(solid)
    mask = body | up(body, T)
    mask[-T:] |= body[-T:]                                   # (nothing below the map to lift up)
    shape = mask.shape
    y = np.arange(shape[0])[:, None]
    bottom = body & ~up(body, 1)
    bottom[-1] = False                                       # rock running off the map shows its cap, not a face
    last = np.where(bottom, y, shape[0] + 500)
    foot = np.minimum.accumulate(last[::-1], 0)[::-1] - y + 1
    ground = ~mask
    near = nd.distance_transform_cdt(ground, 'chessboard').astype(np.float32)
    if band == 'flats':
        img, loose = salt(shape, near, rng)
    elif band == 'canyons':
        img, loose = dunes(shape, near, rng)
    else:
        img, loose = flags(shape, near, rng, ~solid, key, props)
    if key == 'sun_heart':
        dais(img, 25.5 * T, 9.3 * T, 130, ground, rng)
    pool = inside(shape, [[tuple(p) for p in h] for h in holes]) & ground if holes else np.zeros(shape, bool)
    molten(img, pool, rng, band == 'canyons')
    dry = ground & ~nd.binary_dilation(pool, iterations=6)
    if band == 'anchor':
        grit(img, dry & (near < 30), rng, (STONE[0], STONE[4], STONE[7]), 900)
    else:
        grit(img, dry, rng, (FACE[1], CAP[2], CAP[6]), 5200)
        grit(img, dry & (near < 34), rng, (FACE[1], CAP[3], CAP[7]), 1000)
    # the walls' shade: hard under the foot and off the east side, softer beyond
    cast = np.zeros(shape, bool)
    for k in range(1, 9):
        cast |= down(right(mask, min(k, 6)), k)
    far = np.zeros(shape, bool)
    for k in range(9, 17):
        far |= down(right(mask, min(k, 10)), k)
    tint = (.62, .60, .74) if band == 'anchor' else (.72, .62, .72)
    scale(img, cast & ground & ~pool, tint)
    scale(img, far & ~cast & ground & ~pool & (wash(shape, 5, rng) < .16), [1 - (1 - c) * .5 for c in tint])
    # Local light on the floor, below the live silhouettes and their
    # in-game shadows. Never let it spill onto a pool or wall.
    for prop in props:
        colour = {'anchor_pillar': (6,38,58), 'sun_waystone': (53,31,12),
                  'glass_spire': (-19,12,27), 'kindler': (70,44,18)}.get(prop[0])
        if colour is None:
            continue
        cx, cy = anchor(prop)
        radius = 95 if prop[0]=='kindler' else 51
        box = np.s_[max(0,cy-radius):cy+radius, max(0,cx-radius):cx+radius]
        glow(img, cx, cy, radius, colour, dry[box])
    wall = masonry(mask, foot, rng, art) if band == 'anchor' else cliffs(mask, foot, rng)
    walls = np.dstack([wall, np.where(mask, 255, 0).astype(np.uint8)])
    walls[~mask] = 0
    over = mask & ~body & (foot > 48)
    top = np.where(over[..., None], walls, 0).astype(np.uint8)
    water = Image.fromarray(np.where(pool & nd.binary_erosion(pool, iterations=2), 255, 0).astype(np.uint8)) if pool.any() else None
    return Image.fromarray(img).convert('RGBA'), Image.fromarray(walls), Image.fromarray(top), water


def write(key, rows, holes=(), out=None, props=()):
    out = out or os.path.join(ROOT, 'art', 'lunar')
    floor, walls, top, water = render(key, rows, holes, out, props)
    floor.save(os.path.join(out, 'floor_%s.png' % key))
    walls.save(os.path.join(out, 'walls_%s.png' % key))
    top.save(os.path.join(out, 'walls_%s_top.png' % key))
    if water is not None:
        water.save(os.path.join(out, 'watermask_%s.png' % key))


def _job(args):
    write(*args)
    return args[0]


def main():
    from concurrent.futures import ProcessPoolExecutor
    sys.path[:0] = [HERE, os.path.join(ROOT, 'tools')]
    import gd_data
    import sunward
    areas = gd_data.const('scripts/map_data.gd', 'AREAS')
    props = gd_data.const('scripts/map_data.gd', 'AREA_PROPS')
    out = None
    jobs = []
    for n, (_, _, shapes, _, _) in enumerate(sunward.layouts(), 1):
        for mirror in ('', '_m'):
            key = 'sun_%d%s' % (n, mirror)
            holes = [[(sunward.W - x, y) if mirror else (x, y) for x, y in pts] for kind, pts in shapes if kind == 'hole']
            jobs.append((key, areas[key]['floor'], holes, out, props[key]))
    jobs.append(('sun_heart', areas['sun_heart']['floor'], [], out, props['sun_heart']))
    jobs = [j for j in jobs if len(sys.argv) < 2 or j[0] in sys.argv[1:]]
    with ProcessPoolExecutor(4) as pool:
        for key in pool.map(_job, jobs):
            print('painted', key)


if __name__ == '__main__':
    main()
