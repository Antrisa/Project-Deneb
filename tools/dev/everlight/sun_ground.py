"""The sun side of Everlight (11 Dec 2026): grass drying to straw, baked earth, red sun-rock and the glass flats.
Used by sec_village_b.py (the village's west edge) and sec_sunward.py (the Sunward Road). The plan's code map (from
tools/dev/everlight_redo/plan_kit.Plan.hires, 10 px a tile) says where the scorched ground, the sun-rock and the glass
are; the ground is first painted as grass by make_sector.base and recoloured here, keeping its light and shade."""
import numpy as np
from PIL import Image
from scipy import ndimage as nd
import render as R
from meadow import wash, ramp
from plan_kit import CODE

T = 24
GLAZED = None                 # the glass of the last paint(): no tufts on it
STRAW_D, STRAW_L = np.array((128, 100, 48)), np.array((224, 192, 112))
EARTH_D, EARTH_L = np.array((112, 70, 44)), np.array((200, 140, 88))
GLASS_D, GLASS_L = np.array((97, 149, 158)), np.array((228, 255, 249))


def _at_art(code, kinds, shape):
    m = np.isin(code, [CODE[k] for k in kinds]).astype(np.float32)
    big = nd.zoom(m, 2.4, order=1)
    out = np.zeros(shape, np.float32)
    h, w = min(shape[0], big.shape[0]), min(shape[1], big.shape[1])
    out[:h, :w] = big[:h, :w]
    return out


def paint(canvas, cls, code, seed=913):
    """Recolour the canvas in place of the grass; returns (canvas, dry mask) so grass dressing can keep off it."""
    a = np.array(canvas.convert('RGB')).astype(np.float32)
    H, W = cls.shape
    sun = _at_art(code, ('scorched', 'sunrock', 'glass'), (H, W))
    glass = _at_art(code, ('glass',), (H, W))
    # A path overwrites the plan underneath. Don't let its cut through
    # the salt pan create little islands of green between wheel tracks.
    if W == 110*T:
        sun[:, :69*T] = 1
        road = _at_art(code, ('path',), (H,W)) > .3
        glass[road & (np.arange(W)[None,:]<39*T) & (np.arange(W)[None,:]>19*T)] = 1
    soft = nd.uniform_filter(sun, 90)
    gsoft = nd.uniform_filter(glass, 48)
    noise = R.blocky((H, W), 3, seed).astype(np.float32)
    big = R.rng_noise((H, W), 40, seed + 1).astype(np.float32)
    k = soft * 1.4 + (big - 0.5) * 0.5
    straw = k > 0.25 + noise * 0.25
    # Use the same planting mask, but let streaks of sun-baked pigment
    # run with the wind. The old 3x3 stipple covered the whole desert.
    wind = wash((H,W), 14, seed+78, 2.1)
    grit = wash((H,W), 3, seed+90, 1.7)
    baked = k + .33*wind + .08*grit > 1.36
    glazed = gsoft + (big - 0.5) * 0.3 > 0.5 + noise * 0.2
    grassy = np.isin(cls, (1, 2, 3, 4, 5))
    lum = a.mean(axis=2)
    t = np.clip((lum - 50) / 110, 0, 1)[..., None]
    for m, (d, l) in ((grassy & straw & ~baked, (STRAW_D, STRAW_L)), (grassy & baked & ~glazed, (EARTH_D, EARTH_L)),
                      (grassy & glazed, (GLASS_D, GLASS_L))):
        col = d * (1 - t) + l * t
        a[m] = col[m]
    # The turf along the road's edge dries out with the rest.
    fringe = (cls == 6) & straw & (a[..., 1] > a[..., 0])
    col = STRAW_D * (1 - t) + STRAW_L * t
    a[fringe] = col[fringe]
    sand = grassy & baked & ~glazed
    if sand.any():
        sandstones = ramp('794234 8f5037 a35e40 b27245 c2834b d69652 e4ac64 f0bc70')
        height = 3.9 + 2.85*wind + grit*1.12 + 2.1*(big-.5)
        height -= np.maximum(0,1.2-nd.distance_transform_cdt(sand,'chessboard')*.14)
        y,x = np.nonzero(sand)
        colours = sandstones[height[y,x].clip(0,7).astype(int)]
        a[y,x] = colours*.8 + a[y,x]*.2
        # A broken highlight on the high edge of a ripple. Keep the
        # sheltered flats quiet and leave the road its own yellow ochre.
        wave = wash((H,W),44,seed+92,1.6)[y,x]
        bend = (y + (x//12) + (wave*24).astype(int)) % 13
        ridge = (wave>.06) & (wind[y,x]>.04) & (grit[y,x]>-.27)
        for line,delta in ((0, (19,17,12)), (1, (-12,-11,-8))):
            i = ridge & (bend==line)
            a[y[i],x[i]] += delta
        y,x = R.marks(sand.shape,21,seed+45)
        R.stamp(a,sand,y,x,[(0,0),(0,1),(0,2),(-1,1)],sandstones[2])
        R.stamp(a,sand,y,x,[(-1,0),(-1,1)],sandstones[6])
    # the glass: long straight fractures (0 and 45 degrees) and glints
    gm = grassy & glazed
    if gm.any():
        rnd = np.random.default_rng(seed + 3)
        ys, xs = np.nonzero(gm[::12, ::12])
        for i in rnd.choice(len(ys), size=min(len(ys), max(1, gm.sum() // 2600)), replace=False):
            y, x = ys[i] * 12, xs[i] * 12
            dy, dx = [(0, 1), (1, 1), (1, 0), (1, -1)][rnd.integers(4)]
            for s in range(int(rnd.integers(10, 40))):
                yy, xx = y + dy * s, x + dx * s
                if 0 <= yy < H and 0 <= xx < W and gm[yy, xx]:
                    a[yy, xx] *= 0.78
                    if yy + 1 < H:
                        a[yy + 1, xx] = np.minimum(a[yy + 1, xx] * 1.08, 255)
        yy, xx = np.mgrid[0:H, 0:W]
        sheen = gm & (((yy + xx) // 5) % 23 == 0) & (R.rng_noise((H, W), 30, seed + 4) > 0.55)
        a[sheen] = np.minimum(a[sheen] * 1.07 + 10, 255)                              # long 45-degree sheens
        glint = gm & (rnd.random((H, W)) > 0.9992)
        gy,gx = np.nonzero(glint)
        R.stamp(a,gm,gy,gx,[(0,0),(0,1)],(250,255,250))
        R.stamp(a,gm,gy[::7],gx[::7],[(-2,0),(-1,0),(1,0),(2,0),(0,-1)],(245,255,255))
    # The plan's rock edges move during the ground pass. Dye the
    # actual outcrops, including the thin tongues between tile centres.
    plateau = _at_art(code, ('sunrock',), (H, W))
    rk = (cls == 9) & (nd.maximum_filter(plateau, 39) > .3)
    mesa(a, rk, noise, big, grassy, seed)
    canvas.paste(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).convert('RGBA'))
    global GLAZED
    GLAZED = grassy & glazed
    return canvas, grassy & straw


def mesa(a, rk, noise, big, grassy, seed):
    """Sunlit cap, layers of iron-rich sandstone, and a contact shadow."""
    if not rk.any():
        return
    h,w = rk.shape
    y,x = np.ogrid[:h,:w]
    y = y.astype(np.int32)
    foot = np.minimum.accumulate(np.where(rk,h+70,y)[::-1],axis=0)[::-1] - y
    edge = nd.distance_transform_cdt(rk,'chessboard')
    # Two kinds of relief: bright rims on the upper, broken paving
    # stones, and short vertical fissures across the striped face.
    lum = a.mean(axis=2)
    sun = np.array([(106,48,54),(144,61,51),(167,74,54),(188,86,52),
                    (209,104,60),(222,123,62),(237,145,74),(243,164,86),(255,189,98)])
    top = np.clip(((lum - 32)/20 + (big-.5)*1.5).astype(int),0,len(sun)-1)
    a[rk] = sun[top[rk]]
    face = np.array([(66,35,50),(90,42,53),(117,47,56),(143,54,54),
                     (167,66,60),(190,77,56),(215,97,54),(225,117,64),
                     (243,141,68),(251,165,83),(255,195,95),(255,214,122)])
    high = np.clip(38 + (big-.5)*12,34,43).round().astype(int)
    wall = rk & (foot <= high)
    # Little drifts of colour, stepped rather than airbrushed.
    flow = R.rng_noise(rk.shape,17,seed+37)
    v = (y*.48 + (flow - .5)*4 + (big - .5)*8).astype(int)
    u = x + (v//6) * 2 + np.rint((flow-.5)*2).astype(int)
    flute = (u + (v//10)*13) % 31
    val = np.take([4,3,4,6,5,5,4,4,3,2,5,6,7,6,6,5,4,3,3,5,4],v%21)
    val += np.choose((flute//8),[0,1,0,-1])
    val += (noise>.87).astype(int) - (noise<.15).astype(int)
    val += np.where((flute==0) & (flow<.45),-2,0)
    val += np.where((flute==1) & (flow<.5),1,0)
    val += np.where(foot<6,-2,0)
    val += np.where(foot>high-7,-2,0)
    a[wall] = face[np.clip(val[wall],1,10)]
    a[rk & (foot==high-3)] = face[3]
    a[rk & (foot==high-2)] = face[7]
    a[rk & (foot==high-1)] = face[9]
    a[rk & (foot==high)] = face[10]
    a[(edge==2) & ~wall] = face[8]
    a[edge==1] = face[1]
    a[foot==1] = face[0]
    shadow = nd.maximum_filter(rk,(10,5),origin=(4,1)) & grassy
    a[shadow] *= [.81,.73,.78]


def sundial(canvas):
    """A gold-inlaid rising sun, level with the sand under the waystone."""
    import math
    from PIL import ImageDraw
    from square import _oct
    d = ImageDraw.Draw(canvas)
    x,y = 9*T+12,28*T-3
    def rim(r):
        return [(px, y+round((py-y)*.71)) for px,py in _oct(x,y,r)]
    for r,c in [(43,'#87483a'),(42,'#ad643f'),(39,'#ffd683'),(37,'#7f4133'),
                (35,'#ac4e34'), (24,'#774237'),(20,'#eb9047'),(18,'#fbb957')]:
        d.polygon(rim(r),fill=c)
    for i in range(16):
        def point(r,a=0):
            phi=(i+a)*math.pi/8
            return (x+round(math.sin(phi)*r), y+round(math.cos(phi)*r*.71))
        d.line([point(43,-.5),point(37,-.5)],fill='#794336')
        d.polygon([point(35 if i%2==0 else 30),point(21,-.44),point(20,.44)],fill='#ffc763')
        d.line([point(34 if i%2==0 else 29),point(21,-.4)],fill='#ffe6a0')
    d.polygon(rim(14),fill='#cb6e3d',outline='#99412f')


def camp(canvas):
    """An ochre woven runner, with a desaturated blue selvedge."""
    from PIL import ImageDraw
    d = ImageDraw.Draw(canvas)
    x,y = 30*T+12,26*T-5
    w,h = 144,61
    for side in [0,w]:
        dx = -5 if side==0 else 5
        for dy in range(0,h+1,3):
            d.line((x+side,y+dy,x+side+dx,y+dy),fill='#a65b45',width=2)
            d.line((x+side,y+dy,x+side+dx,y+dy),fill='#f7c983')
    for k,c in [(0,'#69373b'),(1,'#e5985d'),(3,'#9c4439'),(5,'#5a4442'),
                (6,'#406369'),(11,'#6e423c'),(12,'#f9bd6e'),(14,'#ba543c')]:
        d.rectangle((x+k,y+k,x+w-k,y+h-k),fill=c)
    for yy in [y+8,y+h-8]:
        for xx in range(x+10,x+w-7,8):
            d.polygon([(xx-3,yy),(xx,yy-2),(xx+3,yy),(xx,yy+2)],fill='#f1ba74')
    for xx in range(x+29,x+w-15,22):
        for k,c in [(10,'#8e413e'),(8,'#e99056'),(5,'#c7563c'),(3,'#f4b764')]:
            yy = y+30
            d.polygon([(xx-k,yy),(xx,yy-k),(xx+k,yy),(xx,yy+k)],fill=c)


def outcrops(layer, cls, seed=0):
    """Warm, chipped slabs and little crystal spines up on the mesas."""
    import random
    from settlers import sprite
    rng = random.Random(seed)
    rock = (cls == 9)
    if cls.shape[1] > 110*T:
        rock[:, 16*T:] = False
    safe = nd.distance_transform_cdt(rock, 'chessboard')
    for y,x in zip(*np.nonzero(safe[::34,::39] > 24)):
        if rng.random() > .17:
            continue
        x, y = int(x*39), int(y*34)
        if min(x,y) < 23:
            continue
        if rng.random()<.22:
            layer.add(sprite('ochre'), x, y)
        for i in range(rng.randint(2,5)):
            dx,dy = rng.randrange(-19,20),rng.randrange(-10,11)
            w = rng.randrange(4,16)
            layer.add(chip(w, max(4,w*2//3), rng), x+dx,y+dy)


def chip(width, height, rnd):
    from PIL import ImageDraw
    stone = Image.new('RGBA',(width+1,height+1))
    d = ImageDraw.Draw(stone)
    light = rnd.choice(['#fbb073','#f99d5e','#ffb46a'])
    a,b = max(2,width//3),max(2,height//3)
    d.polygon([(0,b+1),(a,1),(width-b,0),(width,b),(width-1,height),
               (1,height)],fill='#bd593b',outline='#7d3435')
    d.line([(1,b+1),(a,2),(width-b,1)],fill=light)
    if width>7:
        d.polygon([(width-b,2),(width-1,b),(width-2,height-1),
                   (width//2,height-1)],fill='#923836')
        d.line([(1,b+2),(a,b),(width-b-1,b)],fill='#dc713e')
    return stone
