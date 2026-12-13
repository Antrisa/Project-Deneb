"""Spring-fed pools, exposed banks and falls, painted on the navigable plan."""
import random

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

from meadow import ramp, wash
from render import marks, shift, stamp

WATER = ramp('22375b 25486d 285b80 27698e 2c7899 3284a1 3995ac 47abb5 6ebfb8 9dd6c2 e5f9dc')
DARK = ramp('11162f 182142 1b2b50 21355f 25416e 295177 32628a 347787 4494a2 72bfc5 c1fcf4')
EARTH = ramp('382c34 563837 7e4938 a46343 c88250 e6af6a f3ca7c')
SOD = ramp('293f37 3d6439 568142 83aa4b b8ca53 d8e367')


def water(img, cls, seed, night):
    wet = cls == 7
    if not wet.any():
        return
    pal = DARK if night else WATER
    ground = EARTH if not night else ramp('151632 24203b 352d52 433960 504876 686296 958fca')
    bank = SOD if not night else ramp('162139 22344f 2a4860 326076 508595 7fb2b8')
    channels = wet | (cls == 15)
    h, w = cls.shape
    depth = nd.distance_transform_edt(channels).astype(np.float32)
    # Warm reflected shallows nearest the bank. Wider, offset bands in
    # the river centre suggest eddies at bends instead of contour lines.
    glint = wash(cls.shape, 4, seed + 610, 3.7)
    flow = wash(cls.shape, 15, seed + 631, 2.2)
    depth += glint * 5 + flow * 10
    level = 2.45 + 6.7 * np.exp(-depth / 21) + flow * 2 + glint * 1.15
    shade = np.clip(level, 1, 9).astype(np.int8)
    img[wet] = pal[shade[wet]]
    # Low flat ribbons of reflected sky. Keep a fair amount of quiet water.
    ys, xs = marks(cls.shape, 14, seed + 623)
    keep = wet[ys, xs] & (depth[ys, xs] > 3)
    ys, xs = ys[keep], xs[keep]
    for i in range(1, 10):
        sel = shade[ys, xs] == i
        y, x = ys[sel], xs[sel]
        stamp(img, wet, y, x, [(0, -1),(0, 0),(0, 1),(0, 2),(-1, 3),(-1, 4)], pal[min(9, i + 1)])
        stamp(img, wet, y[1::3], x[1::3], [(1,-4),(1,-3),(1,-2),(2,-7),(2,-6),(2,-5)], pal[max(1, i - 1)])
        stamp(img, wet, y[2::4], x[2::4], [(1,0),(1,1),(-1,3),(-1,4),(0,6)], pal[min(9, i + 3)])
    stamp(img, wet, ys[::17], xs[::17], [(0,0),(0,1),(1,3)], pal[10])
    # Little stones showing through the water, in loose groups.
    rnd = random.Random(seed + 709)
    for y, x in zip(ys[::2], xs[::2]):
        x, y = int(x), int(y)
        if depth[y, x] > 16 or not (12 < x < w - 12 and 8 < y < h - 8):
            continue
        for _ in range(rnd.randint(1, 3)):
            ax, ay = x + rnd.randint(-7, 7), y + rnd.randint(-5, 4)
            size = rnd.randint(2, 5)
            if wet[ay - 1:ay + 3, ax:ax + size].all():
                img[ay + 1, ax:ax + size] = pal[5]
                img[ay, ax:ax + size] = pal[6]
                img[ay - 1, ax + 1:ax + size - 1] = pal[8]
    # Banks have a vertical drop on their south-facing sides and a thin
    # lip elsewhere. All this relief is on the water side of the walk line.
    land = ~channels & (cls != 14)
    near = nd.distance_transform_cdt(channels, 'chessboard')
    face = np.zeros_like(cls)
    for j in range(1, 14):
        touch = wet & shift(land, j, 0) & (face == 0)
        face[touch] = j
    ledge = wash(cls.shape, 8, seed + 1191, 1.5)
    drop = np.clip(6 + ledge * 5 + flow * 3, 4, 9).astype(np.int16)
    wall = (face > 0) & (face <= drop)
    low = wet & ~wall & ((near < 3) | ((face > 0) & (face <= drop + 2)))
    img[low] = pal[3]
    img[low & (glint > .09)] = pal[8]
    shadow = wet & (face > drop + 2) & (face <= drop + 4)
    img[shadow] = pal[np.maximum(2, shade[shadow] - 2)]
    rim = wet & (near <= 1)
    img[rim] = ground[2]
    # Individual chunks with an exposed clay top, a shadow below and
    # the occasional seedling hanging over the lip.
    texture = wash(cls.shape, 3, seed + 712) + glint * .35
    step = (3.7 + texture * 4 - face * .22).astype(int)
    img[wall] = ground[np.clip(step[wall], 1, 5)]
    img[wall & (face == drop)] = ground[0]
    img[wall & (face == 2)] = ground[4]
    img[wall & (face == 1)] = bank[1]
    edge = land & nd.binary_dilation(channels) & np.isin(cls, (1, 2, 3, 4, 5, 11))
    img[edge] = bank[0]
    img[shift(edge, -1, 0) & land] = bank[4]
    yy, xx = np.nonzero(edge)
    if len(xx):
        for i, (y, x) in enumerate(zip(yy[::5], xx[::5])):
            y, x = int(y), int(x)
            if not (8 < y < h-9 and 4 < x < w-5):
                continue
            if i % 4 and wet[y+1, x]:
                tail = rnd.randrange(1, 6)
                img[y:y+tail+1, x:x+2] = bank[0]
                img[y-1:y+tail, x] = bank[2]
                img[y-2:y+tail-1, x-1] = bank[3]
                img[y-2, x] = bank[4]
            if rnd.random() < .41:
                img[y-2:y, x:x+2] = bank[2]
                img[y-4:y-1, x-1] = bank[4]
                img[y-3:y-1, x+1] = bank[5]


def _foam(d, rng, x, y, width, colour):
    """Billows at a ledge and a torn fringe of smaller drops."""
    for dy, size, step, fill in [(4, 8, 7, colour[2]), (1, 10, 8, colour[4]), (-3, 9, 6, colour[6])]:
        for px in range(x, x + width, step):
            r = rng.randint(3, size)
            yy = y + dy + rng.randint(-3, 4)
            d.ellipse((px-r, yy-r*3//4, px+r, yy+r//2), fill=fill)
            d.line((px-r//2, yy-r+2, px+r//2, yy-r+2), fill=colour[6])
    for _ in range(width // 2):
        px = rng.randint(x - 7, x + width + 4)
        yy = y + rng.randrange(6, 23)
        d.line((px, yy, px + rng.randint(1, 6), yy), fill=colour[rng.randint(3, 6)])
        if rng.random() < .33:
            py = y - rng.randint(12, 27)
            d.rectangle((px, py, px+1, py+1), fill=colour[6])


def falls(img, cls, seed, night=False):
    """Paint variable-width ribbons, some reaching the pool in two drops."""
    if not (cls == 15).any():
        return img
    pal = ('233c67','286288','358bad','5cb6c8','91dae0','bbf0e7','effff2')
    if night:
        pal = ('171e41','254268','2c608c','3684ad','5ab4c7','80d5df','b5ecf3')
    c = ['#' + h for h in pal]
    rng = random.Random(1000 + seed)
    canvas = Image.fromarray(img)
    d = ImageDraw.Draw(canvas)
    for ys, xs in nd.find_objects(nd.label(cls == 15)[0]):
        x, y, w, h = xs.start, ys.start, xs.stop - xs.start, ys.stop - ys.start
        if w < 5 or h < 6:
            continue
        # Restrict spray to where the falls enter the pool. Thin streams
        # rounded to a single tile still get a readable crest.
        y1 = y + h - 1
        for r in (42, 34, 20, 13):
            for _ in range(max(4, w // 12)):
                px = x + rng.randrange(w)
                py = y1 + rng.randint(r // 2, r)
                if py >= img.shape[0] or cls[py, px] != 7:
                    continue
                dx = rng.randint(3, 14)
                d.line((px-dx,py,px,py), fill=c[rng.randint(2,4)])
                d.line((px+1,py-1,px+4,py-1), fill=c[4])
        if w >= 90 and h >= 105:
            # The main cascade occupies a ledge set back into the crags.
            from pathlib import Path
            face = Image.open(Path(__file__).with_name('cascade.png')).convert('RGBA')
            if h < 160 or w < 125:
                face = face.resize((int(w*1.48), int(h*1.17)), Image.Resampling.NEAREST)
            if night:
                stones = np.array(face)
                stones[:,:,:3] = np.clip(stones[:,:,:3]*[.54,.84,.90]+[3,7,24],0,255)
                face = Image.fromarray(stones)
            canvas.paste(face, (x + (w - face.width) // 2, y - round(h*.135)), face)
            continue
        # A handful of ledges peek out of the spray down either edge.
        d.rectangle((x, y, x+w-1, y1), fill=c[1])
        for start, sign in ((x, 1), (x+w-1, -1)):
            for py in range(y, y1-6, 9):
                inset = rng.randint(2, 9)
                rock = '#514960' if night else '#76605a'
                d.polygon([(start,py-2),(start+sign*inset,py),(start+sign*(inset-2),py+5),(start,py+10)], fill=rock, outline='#33334a')
                d.line((start,py-2,start+sign*(inset-1),py), fill='#878aaa' if night else '#bf9a73')
        # Wide curtains broken into alternating tongues of shadow and light.
        px = x + 4
        while px < x+w-5:
            width = min(rng.randrange(5, 16), x+w-4-px)
            bright = rng.choice((2, 3, 3, 4, 4, 5))
            offset = rng.randint(-3, 3)
            d.polygon([(px, y+2),(px+width-1,y+2),(px+width+offset,y1),(px-1+offset,y1)], fill=c[bright])
            d.line((px,y+5,px+offset-1,y1), fill=c[max(1, bright-1)], width=2)
            if width >= 5:
                for _ in range(h // 15):
                    sy = y + rng.randint(3, h-4)
                    length = rng.randint(8, max(12, h//3))
                    sx = px + rng.randrange(1, width)
                    d.line((sx,sy,sx,min(sy+length,y1)), fill=c[min(6, bright+rng.randint(0, 2))],
                           width=rng.choice((1, 1, 2, 3)))
            px += width
        for px in range(x+2, x+w-1, 2):
            r = rng.randint(3, 8)
            y0 = y + int(1.6 * np.sin((px - x) * .19))
            d.line((px,y0-r,px,y0), fill=c[4], width=3)
            d.line((px,y0-2,px,y0+4), fill=c[5], width=3)
            d.line((px,y0+1,px,y0+r), fill=c[6], width=2)
        if w > 85:
            _foam(d, rng, x+6, y + h*6//11, w//3, c)
            _foam(d, rng, x+w*2//3+8, y + h*7//12, w//3-10, c)
        _foam(d, rng, x, y1-1, w+4, c)
    return np.array(canvas)


def current_mask(canvas, cls, village=False):
    """Mark only visible water after the bridges, reeds and piers are in.
    Red = pool, green = falling stream, blue = surf, gold = hot fire.
    The binary channels also work when imported with sRGB conversion.
    """
    a = np.array(canvas.convert('RGB'))
    r,g,b = a.transpose(2,0,1)
    glint = (b > r) & (g > r) & (b > 75)
    mask = np.zeros_like(a)
    # Wavelets keep clear of plant shadows and the edges of planks.
    water = nd.binary_erosion((cls == 7) & glint, iterations=3)
    mask[water,0] = 255
    for ys,xs in nd.find_objects(nd.label(cls == 15)[0]):
        top, bottom = ys.start, ys.stop
        left, right = xs.start, xs.stop
        face = glint[top:bottom,left:right] & (g[top:bottom,left:right] > 87)
        face |= (g[top:bottom,left:right] >= 208) & (b[top:bottom,left:right] >= 201)
        mask[top:bottom,left:right][face] = [0,255,0]
        lip = slice(max(0,bottom-9),bottom+15)
        spray = glint[lip,xs] & (g[lip,xs] > 114)
        mask[lip,xs][spray] = [0,0,255]
    if village:
        # Embers come from the existing fire. No glow on the seats.
        hearth = np.s_[28*24:30*24,74*24+13:77*24-13]
        flame = (r[hearth] > 218) & (g[hearth] > 82) & (b[hearth] < 181)
        mask[hearth][flame] = [255,255,0]
    return Image.fromarray(mask)
