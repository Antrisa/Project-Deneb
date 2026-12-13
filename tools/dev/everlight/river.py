"""Spring-fed pools, exposed banks and falls, painted on the navigable plan."""
import random

import numpy as np
from PIL import Image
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
    if not night:
        # Rock goes straight into the plunge pool. A few damp stones
        # and a broken reflection replace the strip of exposed clay.
        for j in range(1,10):
            hit = wall & (face == j) & shift(cls == 8,j,0)
            if not hit.any():
                continue
            y,x = np.nonzero(hit)
            rock = img[y-j,x].astype(np.float32)
            blue = pal[2].astype(np.float32)
            waterline = np.clip((j-1+glint[hit]*4)*.09,.05,.91)[:,None]
            img[hit] = (rock*(1-waterline)+blue*waterline).astype(np.uint8)
            rim = hit & (face == drop) & (glint > .13)
            img[rim] = pal[7]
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


def falls(img, cls, seed, night=False):
    """A sheet of water over one level sill. Pick out the lip, narrow
    bands of falling water and a foamy eddy just below the waterline.
    The current shader moves only the fine highlights inside this face.
    """
    if not (cls == 15).any():
        return img
    colour = ramp('1e547a 236a90 2b7da1 378cae 459fbb 63b1c5 86cad2 a2dbd9 b5e6e5 d6efea')
    if night:
        colour = ramp('192d55 20385f 285079 355e88 41769a 498baf 5aa2bd 77b8c8 98c7d6 b6dee8')
    rng = random.Random(seed+705)
    out = img.copy()
    height, width = cls.shape
    for ys,xs in nd.find_objects(nd.label(cls==15)[0]):
        left,top = xs.start,ys.start
        w,h = xs.stop-left,ys.stop-top
        if min(w,h)<6:
            continue
        bottom = ys.stop-1
        lip = []
        # The low drop stays glassy until the water reaches the edge.
        for u in range(w):
            edge = min(u,w-u-1)
            shift = 0 if edge<2 else 1 if edge<5 else 2 if edge<10 else 3
            y = top+shift
            lip.append(y)
            x = left+u
            out[top:y,x] = colour[3+int(u%8<2)]
            if y>1 and cls[y-1,x] in (7,15):
                out[y-1,x] = colour[rng.choice((4,5,6))]
            out[y:y+3,x] = colour[rng.choice((6,7,7,8))]
            out[y,x] = colour[rng.choice((6,7,8,9))]
            if rng.random()<.21 and y>=5 and cls[y-4,x] == 7:
                out[y-rng.randint(2,5),x] = colour[7]
        # Streaks run parallel, breaking up where air enters the water.
        # Close tones make the falling face a part of the river.
        u=0
        while u<w:
            run = min(w-u,rng.randint(6,12))
            jet = rng.choice((5,5,6,6,7))
            tail = rng.uniform(.48,.85)
            for i in range(run):
                x=left+u+i
                tone = rng.choice((2,2,2,3))
                if i==0: tone=1
                for y in range(lip[u+i]+3,bottom+1):
                    v=(y-top)/h
                    k=tone
                    if i==1:
                        k=jet - int(v>.13) - int(v>.31) - int(v>tail)
                        if v>tail and rng.random()<.4:k=3
                    if i==2:
                        k=4 if v<.37 else 3
                    if i>=3 and v<.12:
                        k+=1
                    if (y+(u+i)//6)%17==0 and i>3:k+=1
                    if rng.random()<.043:k+=rng.choice((-1,1,1,2))
                    # Scattered mist at impact. The streaks disappear at
                    # different depths, never at a single horizontal seam.
                    air=max(0.0,(v-.55)/.45)
                    glow=air*air
                    if glow>0:
                        k=round(k*(1-glow*.60)+glow*3.1+rng.uniform(-.35,.35))
                        if rng.random()<glow*.28:k+=1
                    out[y,x]=colour[max(0,min(8,k))]
            u+=run
        if bottom==height-1:
            continue  # the overflow at the lower edge of Upper Lake
        # A narrow sill of foam. Split it into a few overlapping ruffles
        # a pixel or two high, and fade it back into the pool in short rows.
        for u in range(w):
            x=left+u
            wave=abs((u+3)%15-7)
            b=bottom-2+wave//3+rng.randint(-1,1)
            for y in range(max(top,b-5),min(height,b+14)):
                if cls[y,x] not in (7,15):
                    continue
                d=y-b
                if d<-2:
                    if rng.random()<.11:out[y,x]=colour[7]
                elif d<=0:out[y,x]=colour[rng.choice((5,6,7))]
                elif d<=3:out[y,x]=colour[rng.choice((6,7,8,8,8,9))]
                elif d<=5:out[y,x]=colour[rng.choice((5,6,6,7))]
                elif d<=7:out[y,x]=colour[4]
                elif rng.random()<.4:out[y,x]=colour[3]
            if h>8 and rng.random()<.20:
                out[bottom-rng.randint(7,min(16,h-1)),x]=colour[7]
        for _ in range(w//4):
            y=bottom+rng.randint(6,25)
            if y>=height:continue
            x=left+rng.randrange(-4,w+4)
            length=rng.randint(3,10)
            if 0<x<width-length and (cls[y,x:x+length]==7).all():
                out[y,x:x+length]=colour[rng.choice((3,4,4,5))]
    return out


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
        face = glint[top:bottom,left:right] & (g[top:bottom,left:right] > 73)
        face |= (g[top:bottom,left:right] >= 208) & (b[top:bottom,left:right] >= 201)
        mask[top:bottom,left:right][face] = [0,255,0]
        if bottom == cls.shape[0]:
            continue
        lip = slice(max(0,bottom-6),bottom+10)
        spray = glint[lip,xs] & (g[lip,xs] > 114)
        mask[lip,xs][spray] = [0,0,255]
    if village:
        # Embers come from the existing fire. No glow on the seats.
        hearth = np.s_[28*24:30*24,74*24+13:77*24-13]
        flame = (r[hearth] > 218) & (g[hearth] > 82) & (b[hearth] < 181)
        mask[hearth][flame] = [255,255,0]
    return Image.fromarray(mask)
