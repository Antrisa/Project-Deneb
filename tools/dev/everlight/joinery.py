"""Cedar bridges, steps and the fishing deck, at 24 art pixels per tile."""
from random import Random

from PIL import Image, ImageDraw
import numpy as np
from scipy import ndimage as nd

T = 24
WOOD = ('#402732', '#633639', '#894538', '#ad5b3c', '#cc7947', '#e29857', '#efb86a', '#fbd68b')
BRASS = ('#633e33', '#935931', '#d89641', '#ffcf60', '#fff3ab')


def boards(w, h, seed, joins=False, width=9):
    rnd = Random(seed)
    canvas = Image.new('RGB', (w, h), WOOD[1])
    d = ImageDraw.Draw(canvas)
    for y in range(0, h, width):
        start = 0 if not joins else -rnd.randrange(32, 76)
        while start < w:
            x = start
            start += rnd.randrange(54, 85) if joins else w
            end = start - 1
            tone = rnd.choice([3, 4, 4, 4, 5])
            d.rectangle((x, y, end, y + width - 2), fill=WOOD[tone])
            d.line((x, y, end, y), fill=WOOD[tone+1])
            d.line((x, y+width-2, end, y+width-2), fill=WOOD[tone-1])
            for _ in range((end-x)//9):
                px = rnd.randint(x, end-6)
                py = y + rnd.randint(2, width-4)
                length = min(end-px, rnd.randint(4, 15))
                d.line((px,py,px+length,py), fill=WOOD[tone + rnd.choice((-1,1))])
            if rnd.random() < .5:
                px = rnd.randint(x+5,end-8)
                d.line((px-1,y+4,px+4,y+4), fill=WOOD[2])
                d.line((px,y+3,px+2,y+3), fill=WOOD[tone+1])
                d.point((px,y+5), fill=WOOD[3])
            if joins:
                d.line((x,y,x,y+width-1), fill=WOOD[1])
            for px in (x+3, end-3):
                d.rectangle((px,y+3,px+1,y+4), fill=WOOD[1])
                d.point((px,y+3), fill=WOOD[6])
    return canvas


def post(d, x, y, h=14):
    d.rectangle((x-5,y-h,x+5,y), fill=WOOD[3], outline=WOOD[0])
    d.line((x-3,y-h+1,x-3,y-2), fill=WOOD[5], width=2)
    d.line((x+3,y-h+1,x+3,y-1), fill=WOOD[1], width=2)
    d.rectangle((x-5,y-h+5,x+5,y-h+8),fill=BRASS[1],outline=WOOD[0])
    d.line((x-3,y-h+6,x+2,y-h+6),fill=BRASS[3])
    d.point((x-2,y-h+6),fill=BRASS[4])
    d.rectangle((x-6,y-h-3,x+6,y-h+3), fill=WOOD[2],outline=WOOD[0])
    d.rectangle((x-5,y-h-3,x+5,y-h),fill=WOOD[6])
    d.line((x-3,y-h-1,x+2,y-h-1),fill=WOOD[4])
    d.point((x-4,y-h-3),fill=WOOD[7])


def piling(d, x, y, length=17):
    """Continue a supporting post below its deck to the water.
    Sun on split cedar gives way to wet bark and a broken reflection."""
    end = y+length
    for dx,k in enumerate((0,1,3,4,3,2,2,1,0),-4):
        d.line((x+dx,y,x+dx,end-1), fill=WOOD[k])
        d.line((x+dx,y,x+dx,y+4), fill=WOOD[max(0,k-2)])
        d.line((x+dx,end-4,x+dx,end), fill=WOOD[max(0,k-1)])
    d.line((x-1,y+6,x-1,y+10),fill=WOOD[2])
    d.line((x-4,end,x+4,end),fill='#3b3140')
    d.line((x-6,end+1,x+7,end+1),fill='#204666')
    d.line((x-4,end+2,x+4,end+2),fill='#285274')
    d.line((x-3,end+4,x+1,end+4),fill='#244962')
    d.line((x-8,end,x-4,end),fill='#73b3be')
    d.line((x-5,end+2,x-1,end+2),fill='#539cb3')
    d.line((x+3,end+1,x+6,end+1),fill='#6badb6')


def rail_centres(x0,x1):
    return np.linspace(x0+2,x1-2,max(3,round((x1-x0)/44)+1),dtype=int)


def side_centres(y0,y1):
    return np.linspace(y0+11,y1-2,max(3,round((y1-y0)/43)+1),dtype=int)


def horizontal(d, x0, x1, y, high):
    h = 14 if high else 9
    for off, tone in enumerate((0, 6, 5, 3, 2, 0)):
        d.line((x0, y-h+off+1, x1, y-h+off+1), fill=WOOD[tone])
    for x in rail_centres(x0,x1):
        post(d, int(x), y, h)


def vertical(d, x, y0, y1, steps=False):
    for j, tone in enumerate((0, 6, 5, 4, 2, 1, 0)):
        d.line((x+j-3, y0+1, x+j-3, y1-3), fill=WOOD[tone])
    for y in side_centres(y0,y1):
        post(d, x, int(y), 11 if steps else 13)


def crossings(img, cls, stairs, night):
    """Run the rails at the outside of a crossing, never down a walking lane."""
    canvas = Image.fromarray(img)
    d = ImageDraw.Draw(canvas)
    lab, _ = nd.label(cls == 14)
    for sl in nd.find_objects(lab):
        rows, cols = sl
        x, y, x1, y1 = cols.start, rows.start, cols.stop, rows.stop
        w, h = x1-x, y1-y
        if min(w, h) < 8:
            continue
        ew = w >= h
        # All load-bearing posts continue through the rail. Only show a
        # timber below the deck when the foot would be over open water.
        if ew:
            for px in rail_centres(x+3,x1-4):
                if y1+21 < cls.shape[0] and cls[y1+17,px]==7:
                    piling(d,int(px),y1+2)
        else:
            for px,side in ((x,-1),(x1-1,1)):
                for py in side_centres(y,y1):
                    if 5<=px<cls.shape[1]-5 and py+21<cls.shape[0] and cls[py+15,px+side*5]==7:
                        piling(d,px+side*4,int(py)-1,16)
        tile = boards(h if ew else w, w if ew else h, x+y, width=8)
        canvas.paste(tile.transpose(Image.Transpose.ROTATE_90) if ew else tile, (x, y))
        if ew:
            d.rectangle((x, y1-3, x1-1, y1+3), fill=WOOD[2], outline=WOOD[0])
            d.line((x+1,y1-2,x1-2,y1-2), fill=WOOD[5])
            horizontal(d, x+3, x1-4, y+4, True)
            horizontal(d, x+3, x1-4, y1+4, False)
        else:
            for sx in (x, x1-1):
                vertical(d, sx, y, y1)
    for a,b,c,e in stairs:
        x,y,x1,y1 = (int(v*T) for v in (a,b,c,e))
        w,h = x1-x,y1-y
        canvas.paste(boards(w, h, x+y, width=10),(x,y))
        for sy in range(y+6,y1-2,10):
            d.rectangle((x,sy,x1-1,sy+2),fill=WOOD[2])
            d.line((x,sy+3,x1-1,sy+3),fill=WOOD[0])
        for sx in (x+1,x1-2):
            vertical(d,sx,y,y1,True)
    result = np.array(canvas)
    if night:
        changed = (result != img).any(axis=2)
        result[changed] = (result[changed] * np.array([.53,.63,.92]) + [6,5,23]).astype(np.uint8)
    img[:] = result


def jetty(canvas):
    # A single surface at the top of the deck. The end is kept open for
    # the derby, including the spots on the very last row.
    x, y, w, h = 49*T, 46*T, 10*T, 7*T
    canvas.paste(boards(w, h, 429, joins=True, width=8), (x,y))
    canvas.paste(boards(3*T,4*T,44, width=8), (56*T,42*T))
    d = ImageDraw.Draw(canvas)
    for dy, tone in enumerate((0, 6, 5, 3, 2, 1, 0)):
        d.line((x,y+h-4+dy,x+w-1,y+h-4+dy),fill=WOOD[tone])
    for i in range(6):
        sx = x+6+round((w-13)*i/5)
        piling(d,sx,y+h+2,18)
        post(d, sx, y+h+4, 8)
    for sx in (x+1, x+w-2):
        vertical(d, sx, y+4, y+h-8)
    for sx in (56*T,59*T-2):
        vertical(d, sx, 42*T, 46*T, True)
    # Brass ends on two mooring ropes.
    for sx in (x+1, x+w-2):
        for s in range(3):
            d.line((sx-4, y+36+s*2, sx+5, y+33+s*2),fill=BRASS[s+1])


def apron():
    """Salvaged deck plates set into a low, brass-edged landing apron."""
    pal = ('#2b263a','#393446','#424055','#515468','#62687c','#747f90',
           '#8497a3','#a7b6b8','#d5d4bd')
    rng = Random(54)
    w, h = 10*T, 7*T
    plate = Image.new('RGBA', (w,h))
    d = ImageDraw.Draw(plate)
    def edge(i, cut, color):
        a,b = w-i-1,h-i-1
        d.polygon(((cut+i,i),(a-cut,i),(a,i+cut),(a,b-cut),
                   (a-cut,b),(i+cut,b),(i,b-cut),(i,cut+i)),fill=color)
    for i, col in enumerate((pal[0],pal[1],pal[6],pal[5],pal[3],pal[2],pal[1])):
        edge(i,15-i//2,col)
    for y in range(8,148,22):
        for x in range(8,222,32):
            x1,y1 = x+30,y+20
            if x in (8,200) and y in (8,140):
                continue
            k = rng.choice([3,4,4,4,4,5])
            d.rectangle((x,y,x1,y1), fill=pal[k])
            d.line((x,y,x1,y),fill=pal[k+1])
            d.line((x,y,x,y1-1),fill=pal[k+1])
            d.line((x,y1,x1,y1),fill=pal[2])
            d.line((x1,y,x1,y1),fill=pal[3])
            for sx,sy in [(x+2,y+3),(x1-3,y1-3)]:
                d.line((sx,sy,sx+1,sy),fill=pal[1])
                d.line((sx,sy+1,sx+1,sy+1),fill=pal[k+2])
            for _ in range(rng.randrange(5)):
                sx,sy = x+rng.randint(5,17),y+rng.randint(4,15)
                d.line((sx,sy,sx+rng.randrange(3,9),sy-1),fill=pal[k+rng.choice([-1,1])])
    for x in [7,w-39]:
        for y in [7,h-28]:
            if y < 20:
                shape = [(x+10,y),(x+31,y),(x+31,y+20),(x,y+20),(x,y+10)]
            else:
                shape = [(x,y),(x+31,y),(x+31,y+20),(x+10,y+20),(x,y+10)]
            if x > 12:
                shape = [(2*x+31-sx,sy) for sx,sy in shape]
            for color,dy in [(pal[0],1),(pal[5],0)]:
                d.polygon([(sx,sy+dy) for sx,sy in shape], fill=color, outline=pal[2])
            for j in range(4):
                d.line((x+9,y+6+j*3,x+23,y+6+j*3),fill=pal[1])
                d.line((x+10,y+7+j*3,x+23,y+7+j*3),fill=pal[6])
    # Recessed centre, corner markings and stripes leading to the ramp.
    for x in (28,w-29):
        for y in (30,h-31):
            u = 1 if x < 80 else -1
            v = 1 if y < 80 else -1
            for j, color in enumerate((pal[1],BRASS[1],BRASS[3],BRASS[3],BRASS[2])):
                d.line((x+j*u,y+v*27,x+j*u,y+j*v,x+u*26,y+j*v),fill=color)
    for x in [13,w-20]:
        d.rectangle((x-1,35,x+6,h-35),fill=pal[2],outline=pal[1])
        for y in range(37,h-38,12):
            d.polygon([(x,y),(x+5,y+5),(x+5,y+10),(x,y+5)],fill=BRASS[2])
            d.line((x,y,x+5,y+5),fill=BRASS[3])
    for y in (11,h-16):
        for x in (55,76,146,167):
            d.rectangle((x-1,y-1,x+17,y+5),fill=pal[0])
            d.rectangle((x,y,x+16,y+3),fill='#408189')
            d.line((x+1,y+1,x+15,y+1),fill='#86d6bb')
            d.line((x+4,y+1,x+11,y+1),fill='#dbf3cd')
    for j in range(3):
        y = 137 + 7*j
        for offset,col in enumerate((BRASS[3],BRASS[2],BRASS[1])):
            d.line((108,y+offset,119,y-5+offset,130,y+offset),fill=col)
    for j,k in enumerate((1,6,5,4,2,1)):
        d.line((91,h-6+j,148,h-6+j), fill=pal[k])
    return plate


def lookout(canvas, cls):
    """A low fishing pier below the falls. The end stays open to cast."""
    x, y = 42*T, 16*T
    w,h = 8*T,2*T
    # Sit just above the pool with a shadow visible between the piles.
    under = np.array(canvas.crop((x-1,y+h,x+w,y+h+9)))
    wet = cls[y+h:y+h+9,x-1:x+w] == 7
    under[wet,:3] = (under[wet,:3]*[.54,.60,.71]).astype(np.uint8)
    canvas.paste(Image.fromarray(under),(x-1,y+h))
    planks = boards(h,w,38,width=8).transpose(Image.Transpose.ROTATE_90)
    canvas.paste(planks,(x,y))
    d = ImageDraw.Draw(canvas)
    d.rectangle((x,y+h-4,x+w-6,y+h+3),fill=WOOD[2],outline=WOOD[0])
    d.line((x+1,y+h-3,x+w-7,y+h-3),fill=WOOD[5])
    d.line((x,y,x,y+h-2),fill=WOOD[0])
    # Brass-capped posts bound the upper edge. The short end and
    # near side are open for fishing in the plunge pool.
    horizontal(d,x+4,x+w-10,y+5,True)
    for i in (5,53,101,149):
        if cls[y+h+18,x+i] == 7:
            piling(d,x+i,y+h+3)
        post(d,x+i,y+h+6,12)
    cls[y:y+h,x:x+w] = 6
