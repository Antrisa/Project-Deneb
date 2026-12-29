"""Moonlit stonework, violet seams and blue fungus at the chasm lip."""
from random import Random

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

import ecology
import make_sector as ms
from meadow import ramp, wash
from settlers import relic, sprite

T = 24
SLATE = ramp('211f3e 312d4b 3b395d 494568 514c73 5b587e 65648c 78769b 958fb2')
INK = '#1b1b38'
GILT = ('#342942','#704447','#b06643','#ecac5c','#ffe390')
INLAY = ('#173552','#215168','#2d919a','#5ed7cc','#b2ffdf')


def slabs(canvas, cls, seed):
    """Patches of old flags where the paths cross a ruined courtyard."""
    worn(canvas, cls, seed)
    stone = cls == 12
    if not stone.any():
        return
    rng = Random(seed)
    yy,xx = np.nonzero(stone)
    x, y, x1, y1 = xx.min(), yy.min(), xx.max()+1, yy.max()+1
    mask = stone[y:y1,x:x1]
    h,w = mask.shape
    paving = Image.new('RGB', (w,h), tuple(SLATE[1]))
    d = ImageDraw.Draw(paving)
    for sy in range(-3,h,14):
        sx = -rng.randrange(12,31)
        while sx < w:
            ex = sx + rng.randint(16,29)
            k = rng.choice((3,4,4,5,5,6))
            d.rectangle((sx,sy,ex,sy+12),fill=tuple(SLATE[k]))
            d.line((sx+1,sy,ex-2,sy),fill=tuple(SLATE[k+1]))
            d.line((sx,sy+1,sx,sy+10),fill=tuple(SLATE[k+1]))
            d.line((sx,sy+12,ex,sy+12),fill=tuple(SLATE[k-2]))
            d.line((ex,sy,ex,sy+11),fill=tuple(SLATE[k-1]))
            if rng.randrange(3)==0:
                d.line((sx+3,sy,sx,sy+3),fill=tuple(SLATE[1]),width=2)
            for _ in range(rng.randrange(2,6)):
                px,py = rng.randint(sx+2,ex-5),rng.randint(sy+2,sy+10)
                d.line((px,py,px+rng.randrange(4),py),fill=tuple(SLATE[k+rng.choice((-1,1))]))
            sx = ex+2
    old = np.array(canvas.crop((x,y,x1,y1)).convert('RGB'))
    moss = wash(mask.shape,18,seed+162) + .5*wash(mask.shape,4,seed+216)
    use = mask & (moss < .31)
    old[use] = np.array(paving)[use]
    canvas.paste(Image.fromarray(old),(x,y))


def dais(canvas):
    """The settlers' flower offerings sit inside a brass compass rose."""
    from square import _oct
    x,y = 22*T+12, 12*T
    d = ImageDraw.Draw(canvas)
    def point(i, r, t):
        a,b = _oct(x,y,r)[i], _oct(x,y,r)[(i+1)%8]
        return tuple(round(l+(v-l)*t) for l,v in zip(a,b))
    for j in range(6,-1,-1):
        d.polygon(_oct(x,y+j,121), fill=('#70618b','#504768','#403b60','#343259','#272749','#262445',INK)[j])
    for r,c in [(119,'#9892b7'),(117,'#49476b'),(115,'#605581'),(109,INK),
                (107,GILT[2]),(105,GILT[3]),(104,GILT[0]),(102,INLAY[0]),
                (89,INK),(87,'#8888a9'),(84,'#3c3559'),(82,'#51496c')]:
        d.polygon(_oct(x,y,r),fill=c)
    for i in range(8):
        for t in (0,.25,.5,.75):
            d.line((point(i,118,t),point(i,108,t)),fill=INK)
            d.line((point(i,118,t+.012),point(i,108,t+.012)),fill='#a896a7')
        for t in (.14,.31,.69,.86):
            d.polygon([point(i,101,t),point(i,96,t-.043),point(i,90,t),point(i,96,t+.043)],
                      fill=INLAY[3],outline=INLAY[2])
        d.polygon([point(i,104,.5),point(i,95,.605),point(i,87,.5),point(i,95,.395)],
                  fill=GILT[4], outline=GILT[2])
        d.polygon([point(i,81,.5),point(i,43,.99),point(i,51,.5),point(i,43,.01)],
                  fill='#74628c',outline='#332e4f')
        d.line((point(i,81,.5),point(i,43,.99)),fill='#ad8b99')
    for r,color in ((58,INK),(56,GILT[3]),(54,INK),(52,'#352f51'),(46,INK),(45,'#5d5574')):
        d.polygon(_oct(x,y,r),fill=color)


def chasms(layer, canvas, cls, clear, seed, lights):
    """Indigo depth broken up by distant glowing mineral points and ledges."""
    mask = cls == 13
    if not mask.any():
        return
    rng = Random(seed + 781)
    depth = nd.distance_transform_cdt(mask, 'chessboard')
    yy,xx = np.nonzero(mask)
    pixels = np.array(canvas)
    field = wash(mask.shape,55,seed+23) + .35*wash(mask.shape,16,seed+19)
    tone = 3.7 + field*2.5 - np.minimum(depth/31,2.5)
    pal = ramp('0d1025 13162f 191a38 1d2145 27234a 2c285b')
    shade = np.clip(tone[yy,xx],0,5).astype(np.int8)
    # Retain the cliff face along the far side of every hollow.
    wall = np.zeros_like(mask)
    for i in range(1,37):
        wall[i:] |= mask[i:] & ~mask[:-i]
    void = ~wall[yy,xx]
    pixels[yy[void],xx[void],:3] = pal[shade[void]]
    for i in rng.sample(range(len(xx)), len(xx)//870):
        y,x = int(yy[i]), int(xx[i])
        if depth[y,x]<6 or wall[y,x]:
            continue
        c = rng.choice(((54,78,109),(78,71,135),(88,113,155),(52,60,109)))
        pixels[y,x,:3] = c
        if rng.random()<.24:
            pixels[y-1:y+2,x,:3] = c
            pixels[y,x-1:x+2,:3] = c
            pixels[y,x,:3] = (135,174,189)
    # Thin shelves of blue schist along the near side. The far bank is
    # already faced with masonry, and the bridge and causeway are intact.
    ripple = wash(mask.shape, 8, seed+31, 1.8) + .44*wash(mask.shape, 3, seed+52)
    rim = mask & ~wall
    width = (3.8 + 6*ripple).clip(1,7).astype(int)
    pixels[rim & (depth<=width+2),:3] = (14,19,43)
    pixels[rim & (depth<=width),:3] = (30,39,75)
    pixels[rim & (depth<=width-2),:3] = (42,60,100)
    pixels[rim & (depth==1),:3] = (57,77,121)
    pixels[rim & (depth==1) & (ripple>.12),:3] = (76,126,148)
    pixels[rim & (depth==2) & (ripple>.4),:3] = (93,163,172)
    canvas.paste(Image.fromarray(pixels))
    # Grow the little blue mushrooms in uneven groups on the rock lip.
    # Only the lower bank and the grass behind the cut stone support roots.
    # Allow a small canopy to overhang, never the base of a whole clump.
    footing = nd.binary_erosion((cls==11) & ~clear, structure=np.ones((5,11),bool))
    margin = footing & nd.binary_dilation(mask,iterations=14)
    ys,xs = np.nonzero(margin)
    pts = list(range(0,len(xs),6))
    rng.shuffle(pts)
    used = set()
    for i in pts:
        x,y = int(xs[i]), int(ys[i])
        a,b = x//20,y//18
        if (a,b) in used or rng.random()>.12:
            continue
        used.update((a+dx,b+dy) for dx in (-1,0,1) for dy in (-1,0,1))
        color = rng.choice(((61,190,183),(70,130,240),(132,71,217)))
        lights.append((x,y-5,36,color,.39))
        layer.add(ms.S.mushroom_glow(rng.random()),x,y,shadow=False)
        for _ in range(rng.randrange(1,4)):
            px,py = x+rng.choice((-1,1))*rng.randrange(6,17),y+rng.randrange(-5,6)
            if 0<=py<len(cls) and 0<=px<cls.shape[1] and footing[py,px]:
                layer.add(ms.S.mushroom_glow(rng.random()),px,py,shadow=False)
        if rng.random()<.38 and x>16 and footing[y,x-16]:
            layer.add(ecology.flip(sprite('chime'),rng),x-16,y,shadow=False)


def ward(layer, x, y, lights):
    # The post is solid in tools/everlight.py. Its lantern faces the route.
    art = relic('ward')
    layer.add(art,x*T+9,(y+1)*T)
    lights.append((x*T-1,(y+1)*T-47,50,(82,237,214),.56))


def stand(layer, cls, lights, tiles):
    """Landmarks whose roots occupy one or two tiles."""
    for name,x,y,width in tiles:
        if name in ('split','seam'):
            im = relic(name)
        else:
            im = sprite(name)
        fx,fy=x*T+width*12,y*T+22
        for dx in range(width):
            t = x+dx, y
            assert t not in ms.BLOCKS and cls[fy-4,(x+dx)*T+12] in (11,12), (name,t)
            ms.BLOCKS.add(t)
        layer.add(im,fx,fy)
        if name in ('seam','caps','split','shelf','pillar'):
            colour = (165,75,240) if name=='seam' else (66,205,224)
            lights.append((fx,fy-im.height//2,im.height,colour,.29))


def scatter(layer, canvas, cls, key, seed, clear, lights):
    ecology.forest(layer, cls, seed, night=True)
    verge = clear | nd.binary_dilation(cls==13, iterations=13)
    ms.props(layer, cls, seed, night=True, clear=verge)
    import natural
    natural.natural_props(layer, cls, seed, night=True, clear=verge)
    chasms(layer, canvas, cls, clear, seed, lights)
    ecology.grove(layer, cls, key, seed, clear, night=True)
    ecology.shore(layer, cls, seed, verge, night=True)
    banks(layer, cls, seed, verge)
    ms.G2.place_tall_grass(layer,cls,seed+41,verge,night=True,density=.42)


def worn(canvas, cls, seed):
    """Broken slate, crumbling path edges and little fans of moon grass."""
    from meadow import SHALE, MOSS
    from render import stamp, marks
    path = cls == 6
    grass = cls == 11
    a = np.array(canvas.convert('RGB'))
    noise = wash(cls.shape,7,seed+48) + .65*wash(cls.shape,3,seed+86)
    edge = nd.distance_transform_cdt(path,'chessboard')
    near = path & nd.binary_dilation(grass,iterations=12)
    margin = path & (edge<4)
    a[margin] = SHALE[3]
    fade = edge - noise*11
    a[near & (fade < 5)] = SHALE[2]
    a[near & (fade < 3)] = MOSS[1]
    a[near & (fade < 2)] = MOSS[5]
    tuft = near & (fade<2) & (fade>0)
    y,x = np.nonzero(tuft)
    stamp(a,near|grass,y[::8],x[::8],[(0,0),(-1,0),(-2,1),(0,-1),(-1,-2)],MOSS[7])
    stamp(a,near|grass,y[::8],x[::8],[(1,0),(1,-1),(0,1),(0,-2)],MOSS[2])
    stamp(a,near|grass,y[::16],x[::16],[(-3,1),(-2,-2)],MOSS[8])
    field = wash(cls.shape, 41, seed+460)
    # Irregular groups of flat stepping stones in the oldest stretches.
    ys,xs = marks(cls.shape,12,seed+222)
    take = path[ys,xs] & (edge[ys,xs]>7) & (field[ys,xs] > .16)
    rng = Random(seed+30)
    for x,y in zip(xs[take],ys[take]):
        x,y = int(x),int(y)
        r = rng.randint(3,7)
        if not (8<x<a.shape[1]-8 and 5<y<a.shape[0]-5):
            continue
        k = rng.choice([4,5,6])
        a[y+2,x-r+1:x+r-1] = SHALE[k-3]
        a[y-1:y+2,x-r:x+r] = SHALE[k]
        a[y-2,x-r+1:x+r-1] = SHALE[k+1]
        a[y-1,x-r:x-r+2] = SHALE[k+1]
        a[y,x+r-3:x+r] = SHALE[k-1]
    canvas.paste(Image.fromarray(a))


def banks(layer, cls, seed, clear):
    """Shelves of cyan flowers and fungi along the forest boundary."""
    rng = Random(seed)
    turf = (cls == 11) & ~clear
    edge = nd.distance_transform_cdt(cls != 0, 'chessboard')
    clumps = np.nonzero(turf & (edge>3) & (edge<39))
    n = len(clumps[0])
    for i in rng.sample(range(n),n//1800):
        x,y = int(clumps[1][i]),int(clumps[0][i])
        for j in range(rng.randint(2,5)):
            px,py = x+rng.randrange(-18,19),y+rng.randrange(-10,11)
            if 0<px<cls.shape[1] and 0<py<cls.shape[0] and turf[py,px]:
                art = sprite('chime') if j<2 else ms.S.mushroom_glow(rng.random())
                layer.add(ecology.flip(art, rng),px,py,shadow=False)


def broken_bridge(canvas, cls):
    """A spine of carved stone with heavy outside rails. The full three
    inner rows count as a crossing, with solid parapets on either side."""
    # Two tiles of landing between the bridge rails and the
    # upright log at x=33, even on a first visit before clearing it.
    left, right = 36*T, 46*T
    d = ImageDraw.Draw(canvas)
    for x in range(left, right, 16):
        for j,c in enumerate(('#17162c','#64678d','#5e597b','#4c4b6e','#383653','#211f40')):
            d.rectangle((x,21*T+18+j*3,x+15,21*T+20+j*3),fill=c)
            d.line((x,21*T+18+j*3,x,21*T+20+j*3),fill=INK)
    for y in (17,21):
        sy = y*T+12
        for x in range(left, right, 18):
            for i,k in enumerate((1,7,6,5,5,5,4,2,4,3,3,1)):
                d.line((x,sy-6+i,min(x+17,right-1),sy-6+i),fill=tuple(SLATE[k]))
                d.point((x,sy-6+i),fill=tuple(SLATE[k-1]))
            d.point((x+3,sy-4),fill=tuple(SLATE[8]))
        for x in np.linspace(left+5,right-6,6,dtype=int).tolist():
            d.rectangle((x-5,sy-11,x+5,sy+8), fill=tuple(SLATE[2]), outline=INK)
            d.rectangle((x-4,sy-10,x+4,sy-7),fill=tuple(SLATE[5]))
            d.line((x-4,sy-10,x+4,sy-10),fill=tuple(SLATE[8]))
            d.polygon([(x,sy-4),(x+3,sy),(x,sy+4),(x-3,sy)],fill=INLAY[3])
        for x in range(left//T,right//T):
            ms.BLOCKS.add((x,y))
    cls[18*T:21*T,left:right] = 14


def causeway(canvas):
    """Inlaid stones threaded over the great hollow."""
    d = ImageDraw.Draw(canvas)
    for y in list(range(0,8*T,20))+list(range(17*T,21*T,20)):
        for sx in (22*T,26*T):
            d.rectangle((sx-4,y,sx+4,y+19), fill=tuple(SLATE[2]),outline=INK)
            d.line((sx-3,y+1,sx-3,y+18),fill=tuple(SLATE[7]))
            d.line((sx-2,y+2,sx+2,y+2),fill=tuple(SLATE[6]))
            d.polygon([(sx,y+6),(sx+2,y+10),(sx,y+14),(sx-2,y+10)],fill=INLAY[3])


def seams(canvas, cls, seed):
    """Iridescent fault lines. These run under the wild crystals."""
    worn(canvas, cls, seed)
    seam = cls == 12
    rng = Random(seed)
    rock = ramp('191c3b 22274b 2a305b 35325e 40396d 4a4075 624f8e 715ca3')
    a = np.array(canvas.convert('RGB'))
    fade = wash(cls.shape,9,seed+111) + wash(cls.shape,3,seed+22)*.43
    band = nd.distance_transform_cdt(seam, 'chessboard')
    tone = np.minimum(band/8.5,3) + fade*3.5 + 2.3
    a[seam] = rock[np.clip(tone[seam],0,7).astype(int)]
    ys,xs = np.nonzero(seam)
    for i in rng.sample(range(len(xs)),max(1,len(xs)//75)):
        x,y = int(xs[i]),int(ys[i])
        if tone[y,x]<3:
            continue
        length = rng.randint(3,14)
        f = rng.randrange(4)
        for j in range(length):
            if not seam[y-j//2,x+j]:
                break
            a[y-j//2,x+j] = (99,76,149) if f else (174,130,214)
            a[y-j//2+1,x+j] = (46,40,77)
    canvas.paste(Image.fromarray(a))


def ring(canvas):
    """Faceted inlay below the old standing stones, worn at the edges."""
    d = ImageDraw.Draw(canvas)
    cx,cy = 24*T,30*T
    def diamond(x,y,w,h,c,edge):
        d.polygon(((x,y-h),(x+w,y),(x,y+h),(x-w,y)),fill=c,outline=edge)
    for n in (1,-1):
        for s in (1,-1):
            x,y = cx+n*71,cy+s*61
            d.line((x,y,x-15*n,y,x-46*n,y-31*s),fill=INK,width=4)
            d.line((x,y,x-15*n,y,x-46*n,y-31*s),fill=INLAY[2])
            diamond(x,y,8,9,INLAY[1],INK)
            diamond(x,y,4,5,INLAY[3],INLAY[2])
    for w,h,c in ((77,84,SLATE[2]), (71,78,SLATE[5]),(63,68,SLATE[3]),(52,57,SLATE[4])):
        diamond(cx,cy,w,h,tuple(c),INK)
    for vx,vy in ((-1,0),(1,0),(0,1),(0,-1)):
        tip = (cx+vx*70,cy+vy*77)
        for n in (-1,1):
            base = (cx+vx*22+n*vy*17,cy+vy*22+n*vx*17)
            d.polygon([(cx,cy),tip,base],fill=GILT[2] if n<0 else GILT[1],outline=GILT[0])
    diamond(cx,cy,28,29,INLAY[0],INK)
    diamond(cx,cy,20,22,INLAY[2],INLAY[1])
    diamond(cx,cy,15,17,INLAY[1],INK)
    diamond(cx,cy,9,11,INLAY[3],INLAY[2])
    diamond(cx,cy,4,6,INLAY[4],INLAY[3])
