"""Sandstone pavers, warm kerbs and the hearth mosaic in the square."""
from random import Random
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
from meadow import wash

T = 24
STONE = ('#75433f', '#905745', '#a97755', '#b88767', '#cb9e74',
         '#dcb77d', '#efc98e', '#f5dda5', '#ffe8b9')
LIME = ('#695047', '#8b664e', '#a57858', '#b78b6a', '#c4a27b',
        '#d6b68a', '#ebcd98', '#f7d994', '#ffebbf')


def flags(w, h, seed):
    """Interrupted courses of tumbled local stone, with the occasional chip."""
    rng = Random(seed)
    bed = Image.new('RGB',(w,h), STONE[2])
    d = ImageDraw.Draw(bed)
    y = -3
    course = 0
    while y < h:
        course += 1
        x = -rng.randrange(12, 34)
        tie = course%5==2
        height = 8 if tie else rng.choice([12,13,14,15,17])
        while x < w:
            width = rng.randint(23,37) if tie else rng.randint(15,29)
            stone = LIME if tie or rng.random()<.27 else STONE
            x1, y1 = x + width - 2, y + height - 2
            level = rng.choice((3,4,4,5)) if tie else rng.choice((3,4,4,4,5,5,5))
            cut = rng.randint(1, 2)
            d.polygon([(x+cut,y),(x1-1,y),(x1,y+1),(x1,y1-1),(x1-1,y1),
                       (x+1,y1),(x,y1-1),(x,y+cut)], fill=stone[level])
            d.line((x+cut, y, x1-1, y), fill=stone[level+1])
            d.line((x+1,y1,x1-1,y1), fill=stone[level-1])
            d.line((x, y+cut, x, y1-1), fill=stone[level+1])
            d.line((x+2,y+1,x+width//2,y+1), fill=stone[level+1])
            if rng.random() < .15:
                d.line((x1-4,y,x1,y+3),fill=stone[level-1])
                d.line((x1-5,y,x1-4,y),fill=stone[level-2])
            for _ in range(rng.randint(1,3)):
                px,py = rng.randint(x+2,x1-4),rng.randint(y+2,y1-2)
                d.line((px,py,px+rng.randint(0,2),py),fill=stone[level+rng.choice((-1,1))])
            x += width
        y += height
    return np.array(bed)


def entry_paths(canvas, cls):
    # Gravel gradually covers the flagstones as the road leaves the centre.
    margin = nd.distance_transform_cdt(cls == 6, 'chessboard')
    x, y, x1, y1 = 42*T, 15*T, 129*T, 82*T
    rows, cols = slice(y,y1),slice(x,x1)
    m = margin[rows,cols]
    shape = m.shape
    yy,xx = np.ogrid[15:82:1/T,42:129:1/T]
    c = np.maximum(np.abs(xx-75.5)*.9, np.abs(yy-30)*1.2)
    weight = np.clip(1.23 - (c-11)/14, .03, 1)
    for ax,ay,r in [(107,29,18),(95,42,18),(76,55,10),(92,71,19),(113,42,15)]:
        weight = np.maximum(weight, .78 - np.hypot(xx-ax,yy-ay) / (r*1.7))
    base = np.array(canvas.crop((x,y,x1,y1)).convert('RGB'))
    stone = flags(shape[1],shape[0],62)
    # Choose whole flags and lose the joints first. Small banks of sand
    # and bits of grass can thus run into the edge of the path.
    g = wash(shape, 14, 156) + wash(shape, 4, 180)*.35
    joints = stone[:,:,0] < 185
    chance = np.minimum(m / 9.0, 1) * weight + g
    accepted = (chance > np.where(joints,.39,.18)) & (m >= 3) & (weight > .12)
    for a,b,u,v in [(66,60,76,67),(49,42,59,53),(54,41,59,46)]:
        accepted[(b-15)*T:(v-15)*T,(a-42)*T:(u-42)*T] = False
    base[accepted] = stone[accepted]
    canvas.paste(Image.fromarray(base), (x,y))


def _oct(cx, cy, r):
    a = round(r*.416)
    return [(cx-a,cy-r),(cx+a,cy-r),(cx+r,cy-a),(cx+r,cy+a),
            (cx+a,cy+r),(cx-a,cy+r),(cx-r,cy+a),(cx-r,cy-a)]


def hearth(canvas, cx, cy):
    d = ImageDraw.Draw(canvas)
    for r, c in [(84,'#754641'),(82,'#f3c175'),(80,'#633b39'),(78,'#98503d'),
                 (70,'#69393a'),(68,'#daad64'),(65,'#4e3738'),(63,'#496468'),
                 (53,'#38333c'),(51,'#b28057'),(48,'#e3b576'),(46,'#9d654c')]:
        d.polygon(_oct(cx, cy, r),fill=c)
    # Paired red and gold wedges point towards the centre of the hearth.
    for i in range(8):
        def point(r, t):
            a, b = _oct(cx,cy,r)[i], _oct(cx,cy,r)[(i+1)%8]
            return tuple(round(x+(y-x)*t) for x,y in zip(a,b))
        for j in range(6):
            l,r = j/6,(j+1)/6
            d.polygon([point(79,l),point(79,r),point(70,r),point(70,l)],
                      fill=('#a6533b','#bd663d','#cd7848')[(i+j)%3],outline='#7b4140')
            d.line((point(78,l+.02), point(78,r-.02)),fill='#ee9e54')
        d.line((point(63,0),point(53,0)),fill='#293541',width=2)
        for t in (.2,.5,.8):
            d.polygon([point(62,t),point(58,t+.064),point(54,t),point(58,t-.064)], fill='#eabc6a')
            d.line((point(62,t),point(58,t-.06)),fill='#fce7a2')
        for t in (.13,.38,.63,.88):
            d.line((point(46,t),point(31,t)),fill='#734d48')
    d.polygon(_oct(cx,cy,32), fill='#664242', outline='#a17754')


def square(canvas, cls, polygon, centre):
    # The bordering slabs break at all the lanes entering the square.
    x,y,w,h = 61*T,21*T,28*T,16*T
    m = Image.new('L', (w,h))
    ImageDraw.Draw(m).polygon([(a*T-x,b*T-y) for a,b in polygon], fill=1)
    sq = np.array(m) > 0
    a = np.array(canvas.crop((x,y,x+w,y+h)).convert('RGB'))
    path = cls[y:y+h, x:x+w] == 6
    d = nd.distance_transform_cdt(sq,'taxicab')
    exits = nd.binary_dilation(path & ~sq, iterations=10)
    floor = flags(w,h,30)
    # Inlaid band around the public space, with a low mossy kerb.
    a[sq] = floor[sq]
    yy,xx = np.indices((h,w))
    for dist, color in ((1,(103,65,57)),(2,(132,88,67)),(3,(177,127,85)),(4,(255,218,144)),
                        (5,(230,176,102)),(6,(211,159,98)),(7,(127,81,63)),
                        (10,(186,126,74)),(11,(242,199,132))):
        band = (d==dist) & ~exits
        a[band] = color
        if 1 < dist < 7:
            a[band & (((xx + yy*2)//2 % 9)==0)] = (146,100,77)
    # Raised plots set into the north and south sides.
    canvas.paste(Image.fromarray(a),(x,y))
    cx, cy = centre
    hearth(canvas, round(cx*T), round((cy-.8)*T))
