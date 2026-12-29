"""Regional planting on the final, full-resolution Everlight terrain.

A low clump or a few stems can be walked through. The feet of a standing
tree, waist-high bush, log or boulder take up actual tiles. Find space for
those first, well off the roads and the tiles used to stage scenes.
"""
import random

import numpy as np
from PIL import Image
from scipy import ndimage as nd

import leafy
import make_sector as sector
import natural
from settlers import sprite

T = 24
GROUND = (1, 2, 3, 4, 5)
BROAD = {'mossrock', 'geode', 'ochre', 'ruins', 'shelf', 'log'}


def tile_mask(mask):
    h, w = mask.shape
    return mask.reshape(h//T,T,w//T,T).any(axis=(1,3))


def flip(art, rng):
    return art if rng.randrange(2) else art.transpose(Image.Transpose.FLIP_LEFT_RIGHT)


def grove(layer, cls, key, seed, clear, *, dry=None, glass=None, avoid=(), night=False):
    h, w = cls.shape
    rng = random.Random(345 + seed)
    # Include the full extent of a path, even when it only clips part
    # of a tile. Leave an unbroken belt of open ground around each clump.
    meadow = np.isin(cls, (11,) if night else GROUND)
    good = ~tile_mask(~meadow | clear)
    edge = tile_mask(cls == 0)
    distance = nd.distance_transform_cdt(~edge, 'chessboard')
    for x,y in list(natural.avoid_points(key)) + list(avoid):
        x,y = int(x), int(y)
        good[max(0,y-1):y+2,max(0,x-1):x+2] = False
    for x,y in sector.BLOCKS:
        good[y,x] = False
    room = nd.binary_erosion(good, np.ones((3,3),bool))
    free = room.copy()
    cand = list(zip(*np.nonzero(room)))
    rng.shuffle(cand)
    # Broad drifts of undergrowth near the forest, larger clear lawns
    # where the game places its harvestable duskwood, nightwood and gloak.
    ridges = sector.R.rng_noise(room.shape,5,seed+39) if key == 'sunward' else None
    planted = 0
    for ty,tx in cand:
        x, y = int(tx), int(ty)
        if not free[y,x] or rng.random() > (.36 if distance[y,x] < 7 else .15):
            continue
        arid = dry is not None and dry[y*T+12,x*T+12]
        if arid:
            saline = glass is not None and glass[y*T+12,x*T+12]
            if ridges is not None and rng.random() > min(1, .07 + ridges[y,x]**2 * 1.7):
                continue
            name = rng.choice(('glass','glass','ochre') if saline else ('ochre','ochre','cactus','cactus','cairn'))
        elif night:
            name = rng.choice(('bush','geode','bush','dreamtree','shelf','caps','caps','ruins'))
        else:
            name = rng.choice(('bush','bush','mossrock','bole','roses','bush','log',
                               'cedar' if key != 'upperlake' else 'blossom'))
        if name == 'bush':
            shades = leafy.NIGHT if night else rng.choice((leafy.DUSK,leafy.TEAL))
            flower = ((200,150,255),(120,70,200),(240,220,255)) if night else None
            args = [rng.randint(26,34),rng.randint(20,25),shades,rng.randrange(500),rng.choice((None,'blossom'))]
            if night:
                art = leafy.bush(*args, flower)
            else:
                from wildwood import hazel
                art = hazel(args[0], args[1], args[3], args[4])
        else:
            art = flip(sprite(name), rng)
        width = 2 if name in BROAD else 1
        if not free[y, x:x+width].all():
            continue
        if art.height > 48 and (y < 4 or not good[y-3:y+1,max(0,x-1):x+2].all()):
            continue
        fx, fy = x*T+width*T//2, y*T+22
        layer.add(art, fx, fy)
        for i in range(width):
            sector.BLOCKS.add((x+i,y))
        free[y-1:y+2,x-1:x+width+1] = False
        planted += width
        if arid:
            continue
        # A small patch of flowers flanking the base, well below a knee.
        flower = 'chime' if night else rng.choice(('bells','fern','daisies'))
        for _ in range(rng.randint(0,2)):
            dx = rng.choice([-1,1])*(width*12+rng.randrange(2,11))
            # Always consume both rolls so a rejected sprig cannot move the
            # next solid tree or change the sector's collision plan.
            spr = flip(sprite(flower), rng)
            px,py = fx+dx, fy+rng.randint(-7,4)
            if (5 <= px < cls.shape[1]-5 and 2 <= py < cls.shape[0] and
                    np.isin(cls[py-2:py+1,px-5:px+6], (11,) if night else GROUND).all()):
                layer.add(spr, px, py, shadow=False)
    print(key, planted, 'tiles of standing scenery')


def shore(layer, cls, seed, clear, *, night=False):
    """Offset patches of flowering sedge, rushes and floating lilies."""
    h,w = cls.shape
    wet = cls == 7
    if not wet.any():
        return
    rng = random.Random(seed + 164)
    depth = nd.distance_transform_cdt(wet, 'chessboard')
    grass = np.isin(cls, (11,) if night else GROUND) & ~clear
    margin = grass & nd.binary_dilation(wet, iterations=4)
    spaced = np.zeros((h//12+1,w//12+1), bool)
    ys,xs = np.nonzero(margin)
    picks = list(range(0,len(xs),5))
    rng.shuffle(picks)
    for i in picks:
        x,y = int(xs[i]),int(ys[i])
        a,b = x//12,y//12
        if spaced[b,a] or min(x,y,w-x,h-y)<25:
            continue
        if np.isin(cls[y-14:y+14, x-25:x+25], (6, 8, 14, 15, 16)).any():
            continue
        radius = rng.randint(3,8)
        spaced[max(0,b-radius):b+radius+1,max(0,a-radius):a+radius+1] = True
        kind = 'chime' if night else rng.choice(('rushes','rushes','daisies','fern','bells'))
        for j in range(rng.randint(3,9)):
            dx,dy = rng.randrange(-30,31),rng.randrange(-12,13)
            px,py = (x+dx,y+dy) if j else (x,y)
            if not (16<px<w-16 and 22<py<h-13):
                continue
            if grass[py,px] and not clear[py,px]:
                bud = kind if j%3 or night else rng.choice(('daisies','rushes','fern'))
                layer.add(flip(sprite(bud),rng),px,py+3,shadow=False)
        if night or rng.random() < .46:
            continue
        for _ in range(14):
            px,py = x+rng.randint(-46,46),y+rng.randint(-38,38)
            if 15<px<w-15 and 15<py<h-15 and 14 <= depth[py,px] <= 32 and not clear[py,px]:
                layer.add(flip(sprite('lotus'),rng),px,py+7,shadow=False)
                if rng.random() < .62:
                    break


def ledge(layer, cls, seed):
    """Broken headwall and trailing vines above the waterfall pool."""
    rng = random.Random(seed + 220)
    def rock(name,x,y):
        layer.add(flip(sprite(name),rng), x*T, y*T, shadow=(name != 'vine'))
    # The bank has its own stone relief. Root conifers on the upper shelf.
    for x in (24,26,30,34,42,48,54,58):
        col = np.flatnonzero(cls[4*T:16*T,x*T]==8)
        if len(col):
            rock('cedar',x,4+col[0]/T-rng.choice([.25,.6,1.2]))
    for x in range(22*T,58*T,13):
        column = np.flatnonzero(cls[7*T:16*T,x]==8)
        if not len(column) or 34.5*T < x < 42*T or rng.random() < .57:
            continue
        top = int(column[0]+7*T)
        h = min(29,len(column)+5)
        layer.add(flip(sprite('vine'),rng),x,top+h-rng.randrange(4,13),shadow=False)


def stand(layer, cls, seed):
    """Whole trees behind the leafy rim of a daylight forest, so the wood is
    not a dark void. They darken with depth. A crown only goes where the wood
    behind it is deep enough to hold it, so no tree hangs over the meadow.
    """
    from settlers import tree

    rng = random.Random(seed + 57)
    h, w = cls.shape
    wood = cls == 0
    # Past the edge of the map is more forest.
    deep = nd.distance_transform_cdt(np.pad(wood, 1, constant_values=True), 'chessboard')[1:-1, 1:-1]
    held = wood.copy()
    for x, y in sector.TRUNKS:
        held[max(0, (y-3)*T):(y+1)*T, max(0, (x-1)*T):(x+2)*T] = False
    glades = sector.R.rng_noise(cls.shape, 163, seed + 250)
    cache = {}

    def crown(kind, stage, mirror):
        key = kind, stage, mirror
        if key not in cache:
            a = np.array(tree(kind))
            # Light falls on the tops; each step back is dimmer and bluer.
            k = np.linspace(.02, .2, a.shape[0])[:, None, None] + stage * .085
            a[:, :, :3] = np.clip(a[:, :, :3] * (1 - k * np.array([1.18, .98, .8])) + k * [2, 10, 16], 0, 255)
            art = Image.fromarray(a)
            cache[key] = art.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if mirror else art
        return cache[key]

    planted = 0
    stood = np.zeros_like(wood)
    for row in range(0, h + 60, 27):
        for col in range(-12, w + 24, 38):
            x = col + rng.randrange(-8, 9) + (19 if row // 27 % 2 else 0)
            y = row + rng.randrange(-7, 8)
            pick, dim, mirror = rng.random(), rng.randrange(2), rng.randrange(2)
            at = deep[min(y, h-1), min(max(x, 0), w-1)]
            if at < 13 or y < 4:
                continue
            pool = (0, 0, 1, 1, 6, 6, 2, 4) if glades[min(y, h-1), min(max(x, 0), w-1)] < .53 else (0, 1, 2, 2, 3, 3, 4, 5, 6, 7)
            art = crown(pool[int(pick * len(pool))], min(6, int(at) // 34 + dim), mirror)
            half = art.width // 2 - 9
            box = held[max(0, y - art.height + 10):y + 1, max(0, x - half):x + half]
            if box.size and not box.all():
                continue
            layer.add(art, x, y + 2, shadow=bool(at < 40))
            stood[max(0, y-20):y+1, max(0, x-half):x+half] = True
            planted += 1
    # A thicket too small for that still gets a tree or two of its own.
    # These may rise over the grass, never over a road, water or a trunk
    # the player can cut.
    keep = np.isin(cls, (6, 7, 8, 13, 14, 15, 16))
    for x, y in sector.TRUNKS:
        keep[max(0, (y-3)*T):(y+1)*T, max(0, (x-1)*T):(x+2)*T] = True
    patches, _ = nd.label(wood)
    for i, box in enumerate(nd.find_objects(patches), 1):
        here = patches[box] == i
        if here.sum() < 1200 or here.sum() > 60*T*T:
            continue
        ys, xs = np.nonzero(here & (deep[box] > 9))
        left = max(1, int(here.sum()) // 4200)
        for j in rng.sample(range(len(ys)), min(90, len(ys))):
            x, y = int(xs[j]) + box[1].start, int(ys[j]) + box[0].start
            art = crown(rng.choice((0, 1, 2, 6)), 0, rng.randrange(2))
            half = art.width // 2
            if y < art.height or keep[y-art.height:y+8, max(0, x-half):x+half].any() or stood[y-20:y+1, max(0, x-half):x+half].any():
                continue
            layer.add(art, x, y + 2)
            stood[y-20:y+1, max(0, x-half):x+half] = True
            planted += 1
            left -= 1
            if not left:
                break
    print('trees in the wood', planted)


def forest(layer, cls, seed, *, night=False, boundary=None):
    """A mix of mature trees, mossy on the river and blue in the shade.
    Keep the entire visible road clear at its narrowest points.
    """
    if not night and not boundary:
        import wildwood
        wildwood.bushes(layer, cls, seed)
        stand(layer, cls, seed)
        return
    from settlers import tree

    rng = random.Random(seed)
    h,w = cls.shape
    deep = nd.distance_transform_cdt(cls == 0, 'chessboard')
    ways = np.isin(cls, (6,14,16))
    for x,y in sector.TRUNKS:
        ways[y*T:(y+1)*T,(x-1)*T:(x+2)*T] = True
    glades = sector.R.rng_noise(cls.shape, 163, seed+250)
    cache = {}
    def shade(kind, stage, mirror):
        key = kind,stage,mirror
        if key not in cache:
            art = tree(kind)
            a = np.array(art)
            # Darken the interior and cool the lower half of the trees.
            k = np.linspace(0, .135, art.height)[:,None,None] + stage * .072
            scale = (1 - k * np.array([1.12,.87,.66]))
            a[:,:,:3] = np.clip(a[:,:,:3]*scale + k*[6,11,19], 0, 255)
            art = Image.fromarray(a)
            cache[key] = art.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if mirror else art
        return cache[key]
    for row in range(0,h+26,24):
        for col in range(0,w+24,24):
            x = col + rng.randrange(-5,6) + (11 if row%48 else 0)
            y = row + rng.randrange(-6,7)
            if not (0<=x<w and 0<=y<h and deep[y,x]>0):
                continue
            field = glades[y,x]
            shade_mix = night or (boundary and rng.random() < boundary(x)+.3*(field-.5))
            if shade_mix:
                pool = (8,8,10,10,9,11) if field < .65 else (9,9,10,11,11)
            elif field < .53:
                pool = (0,0,1,1,6,6,6,2,4)
            else:
                pool = (0,1,2,2,2,3,3,4,5,6,7)
            kind = rng.choice(pool)
            level = min(6,int(deep[y,x])//22 + rng.randrange(0,3)+(1 if shade_mix else 0))
            crown = shade(kind, level, rng.randrange(2))
            r = crown.width//2 - 4
            if ways[max(0,y-crown.height+5):y+5, max(0,x-r):x+r].any():
                continue
            layer.add(crown, x, y+2)


def landmarks(layer, cls, placements, seed=0, ground=GROUND):
    """Fixed landmarks, checked against the same ground as the walker.
    A width of zero is for surface detail such as flowers or water plants.
    """
    rng = random.Random(seed)
    h, w = cls.shape
    for name,x,y,width in placements:
        art = flip(sprite(name), rng) if name not in ('bench','sign','notice','cairn') else sprite(name)
        fx, fy = x*T+max(1,width)*T//2, y*T+22
        for dx in range(width):
            t = x+dx, y
            assert t not in sector.BLOCKS and cls[fy-4,(x+dx)*T+12] in ground, (name,t)
            sector.BLOCKS.add(t)
        layer.add(art,fx,fy,shadow=width>0)
