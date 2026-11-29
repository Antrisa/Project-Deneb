# Pixel-art sprites for the Everlight Falls maps. Straight and 45-degree edges only,
# lit from the west (the sunward side), dark outline like the storage chest.
from PIL import Image, ImageDraw
import numpy as np, random

def new(w, h):
    return Image.new('RGBA', (w, h), (0, 0, 0, 0))

def outline(img, col=None, darken=0.45):
    """Add a 1px outline outside the opaque shape. If col is None, use a darkened copy
    of the neighbouring pixel so the outline follows the local hue (chest-style)."""
    a = np.array(img)
    al = a[..., 3] > 0
    out = a.copy()
    H, W = al.shape
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        src = np.zeros_like(al)
        ys = slice(max(dy, 0), H + min(dy, 0)); yd = slice(max(-dy, 0), H + min(-dy, 0))
        xs = slice(max(dx, 0), W + min(dx, 0)); xd = slice(max(-dx, 0), W + min(-dx, 0))
        src[yd, xd] = al[ys, xs]
        m = src & ~al & (out[..., 3] == 0)
        if col is not None:
            out[m] = col
        else:
            nb = np.zeros_like(a); nb[yd, xd] = a[ys, xs]
            c = (nb[..., :3].astype(float) * darken).astype(np.uint8)
            out[m, :3] = c[m]; out[m, 3] = 255
    return Image.fromarray(out)

def poly(d, pts, col):
    d.polygon([tuple(p) for p in pts], fill=col)

def rect(d, x0, y0, x1, y1, col):
    d.rectangle([x0, y0, x1, y1], fill=col)

def shade(c, f):
    return tuple(max(0, min(255, int(v * f))) for v in c[:3]) + ((c[3],) if len(c) > 3 else (255,))

# ---------------------------------------------------------------- trees
PINE = dict(dark=(30, 62, 44), mid=(44, 92, 56), base=(62, 120, 64), light=(98, 156, 78), hi=(140, 188, 96),
            trunk=(112, 66, 40), trunk_d=(72, 40, 28), trunk_l=(150, 92, 54))
PINE_WARM = dict(PINE, mid=(40, 86, 54), base=(56, 112, 62), light=(88, 146, 74), hi=(126, 176, 90))
NIGHT_PINE = dict(dark=(20, 38, 52), mid=(30, 62, 76), base=(42, 86, 98), light=(66, 120, 126), hi=(104, 160, 160),
                  trunk=(70, 52, 60), trunk_d=(40, 30, 40), trunk_l=(98, 74, 84))

def pine(w, h, pal=PINE, seed=0):
    rnd = random.Random(seed)
    im = new(w + 2, h + 2); d = ImageDraw.Draw(im)
    cx = (w + 2) // 2
    trunk_h = max(6, h // 6); tw = max(4, w // 7)
    ty0 = h + 1 - trunk_h
    rect(d, cx - tw // 2, ty0 - 4, cx + tw // 2, h, pal['trunk'])
    rect(d, cx + tw // 2 - 1, ty0 - 4, cx + tw // 2, h, pal['trunk_d'])
    rect(d, cx - tw // 2, ty0 - 4, cx - tw // 2, h, pal['trunk_l'])
    # root flare (45-degree steps)
    d.point([(cx - tw // 2 - 1, h), (cx + tw // 2 + 1, h)], fill=pal['trunk_d'])
    tiers = 4 if h > 50 else 3
    top = 1; bottom = ty0
    span = (bottom - top)
    for i in range(tiers):  # bottom tier first
        k = tiers - 1 - i
        t0 = top + int(span * k / (tiers + 0.6))
        t1 = top + int(span * (k + 1.6) / (tiers + 0.6))
        t1 = min(t1, bottom)
        half = int((w / 2) * (0.45 + 0.55 * (k + 1) / tiers))
        # tier: apex, then 45-ish sides, sawtooth bottom
        pts = [(cx, t0), (cx + half, t1)]
        x = cx + half
        tooth = 0
        while x > cx - half:
            tooth ^= 1
            pts.append((x, t1 + (2 if tooth else 0)))
            x -= 3
        pts.append((cx - half, t1))
        poly(d, pts, pal['base'])
        # shadow side (east) and lit side (west)
        poly(d, [(cx + 1, t0 + 2), (cx + half, t1), (cx + half, t1 + 1), (cx + 2, t1 + 1)], pal['mid'])
        poly(d, [(cx - 1, t0 + 1), (cx - half + 2, t1 - 1), (cx - half // 2, t1 - 1)], pal['light'])
        d.line([(cx, t0), (cx - half + 1, t1 - 1)], fill=pal['hi'])
        # under-tier shade line
        d.line([(cx - half + 2, t1 + 1), (cx + half, t1 + 1)], fill=pal['dark'])
        # a few needle highlights
        for _ in range(max(1, half // 4)):
            px = rnd.randint(cx - half + 3, cx); py = rnd.randint(t0 + 3, max(t0 + 3, t1 - 2))
            if im.getpixel((px, py))[3]:
                d.point((px, py), fill=pal['hi'])
    return outline(im)

def deciduous(w, h, pal, seed=0):
    """Angular broadleaf (octagon crown, no circles)."""
    rnd = random.Random(seed)
    im = new(w + 2, h + 2); d = ImageDraw.Draw(im)
    cx = (w + 2) // 2; tw = max(4, w // 6)
    rect(d, cx - tw // 2, h - h // 3, cx + tw // 2, h, pal['trunk'])
    rect(d, cx + tw // 2 - 1, h - h // 3, cx + tw // 2, h, pal['trunk_d'])
    r = w // 2; c = r // 2; top = 1; bot = h - h // 4
    pts = [(cx - r + c, top), (cx + r - c, top), (cx + r, top + c), (cx + r, bot - c),
           (cx + r - c, bot), (cx - r + c, bot), (cx - r, bot - c), (cx - r, top + c)]
    poly(d, pts, pal['base'])
    poly(d, [(cx + 2, bot), (cx + r - c, bot), (cx + r, bot - c), (cx + r, top + c + 4)], pal['mid'])
    poly(d, [(cx - r + c + 1, top + 1), (cx - 2, top + 1), (cx - r + 2, top + c + 6)], pal['light'])
    for _ in range(w // 3):
        px = rnd.randint(cx - r + 3, cx + r - 3); py = rnd.randint(top + 3, bot - 3)
        d.point((px, py), fill=pal['light'] if px < cx else pal['dark'])
    return outline(im)

# ---------------------------------------------------------------- small props
def rock(w, h, pal, seed=0):
    im = new(w + 2, h + 2); d = ImageDraw.Draw(im)
    c = max(2, min(w, h) // 3)
    pts = [(1 + c, 1), (w - c, 1), (w, 1 + c), (w, h), (1, h), (1, 1 + c)]
    poly(d, pts, pal[1])
    poly(d, [(w // 2, h), (w, h), (w, 1 + c), (w - c, 1)], pal[0])
    poly(d, [(1 + c, 1), (w // 2, 1), (1 + 2, 1 + c + 1), (1, 1 + c)], pal[2])
    d.line([(1 + c, 2), (w // 2 - 1, 2)], fill=pal[3])
    return outline(im)

def bush(w, h, pal, berries=None, seed=0):
    rnd = random.Random(seed)
    im = new(w + 2, h + 2); d = ImageDraw.Draw(im)
    c = max(2, h // 3)
    poly(d, [(1 + c, 1), (w - c, 1), (w, 1 + c), (w, h), (1, h), (1, 1 + c)], pal['base'])
    poly(d, [(w // 2, h), (w, h), (w, 1 + c + 1)], pal['mid'])
    poly(d, [(1 + c, 1), (w // 2, 1), (2, 1 + c + 2)], pal['light'])
    for _ in range(w * h // 18):
        x = rnd.randint(2, w - 1); y = rnd.randint(2, h - 1)
        d.point((x, y), fill=pal['dark'] if x > w // 2 else pal['hi'])
    if berries:
        for _ in range(max(2, w // 4)):
            x = rnd.randint(3, w - 2); y = rnd.randint(3, h - 2)
            rect(d, x, y, x + 1, y + 1, berries); d.point((x, y), fill=(255, 220, 200))
    return outline(im)

def fern(pal, seed=0):
    rnd = random.Random(seed)
    im = new(16, 12); d = ImageDraw.Draw(im)
    for dx, dy, col in ((-6, -6, pal['light']), (6, -6, pal['mid']), (-7, -2, pal['base']), (7, -2, pal['mid']), (0, -9, pal['light'])):
        d.line([(8, 11), (8 + dx, 11 + dy)], fill=col, width=2)
    return outline(im)

def tuft(col_l, col_d):
    im = new(7, 5); d = ImageDraw.Draw(im)
    d.point([(1, 2), (2, 3), (3, 1), (3, 2), (3, 3), (4, 3), (5, 2)], fill=col_l)
    d.point([(2, 4), (3, 4), (4, 4)], fill=col_d)
    return im

def flower(col):
    im = new(5, 6); d = ImageDraw.Draw(im)
    d.point([(2, 3), (2, 4), (2, 5)], fill=(60, 110, 50))
    d.point([(1, 1), (3, 1), (2, 0), (2, 2)], fill=col)
    d.point((2, 1), fill=(255, 236, 150))
    return im

def stump(seed=0):
    im = new(20, 16); d = ImageDraw.Draw(im)
    poly(d, [(3, 5), (16, 5), (17, 14), (2, 14)], (112, 66, 40))
    rect(d, 12, 6, 16, 14, (80, 46, 30))
    poly(d, [(4, 2), (15, 2), (17, 5), (15, 7), (4, 7), (2, 5)], (214, 172, 110))
    poly(d, [(7, 4), (12, 4), (12, 5), (7, 5)], (180, 132, 80))
    return outline(im)

def log(length, seed=0, moss=True):
    im = new(length + 2, 16); d = ImageDraw.Draw(im)
    rect(d, 4, 3, length - 2, 13, (112, 66, 40))
    rect(d, 4, 3, length - 2, 5, (150, 92, 54))
    rect(d, 4, 11, length - 2, 13, (78, 44, 30))
    poly(d, [(length - 4, 3), (length, 5), (length, 11), (length - 4, 13)], (210, 168, 108))
    d.line([(length - 2, 6), (length - 2, 10)], fill=(176, 130, 80))
    poly(d, [(1, 5), (4, 3), (4, 13), (1, 11)], (90, 54, 34))
    if moss:
        rnd = random.Random(seed)
        for i in range(6, length - 8, 2):
            hh = rnd.randint(0, 2)
            d.line([(i, 3), (i, 3 + hh)], fill=(96, 140, 60))
    return outline(im)

def log_stack(n=3):
    im = new(34, 26); d = ImageDraw.Draw(im)
    for row, cnt in ((2, 3), (1, 2)):
        for i in range(cnt):
            x = 2 + i * 10 + (5 if row == 1 else 0); y = 14 - (2 - row) * 0 - (0 if row == 2 else 9)
            poly(d, [(x + 2, y), (x + 7, y), (x + 9, y + 2), (x + 9, y + 7), (x + 7, y + 9), (x + 2, y + 9), (x, y + 7), (x, y + 2)], (210, 168, 108))
            poly(d, [(x + 3, y + 3), (x + 6, y + 3), (x + 6, y + 6), (x + 3, y + 6)], (176, 128, 78))
    return outline(im)

def crystal(h, pal=((120, 70, 170), (168, 110, 230), (220, 180, 255), (255, 240, 255)), seed=0):
    rnd = random.Random(seed)
    w = max(8, h // 2 + 4)
    im = new(w + 2, h + 2); d = ImageDraw.Draw(im)
    shards = [(w // 2, h, 0)] + [(w // 2 + rnd.choice((-1, 1)) * rnd.randint(2, w // 3), int(h * rnd.uniform(0.45, 0.7)), 1) for _ in range(2)]
    for cx, sh, k in sorted(shards, key=lambda s: s[1]):
        hw = max(2, sh // 5)
        top = h + 1 - sh
        poly(d, [(cx, top), (cx + hw, top + hw), (cx + hw, h), (cx - hw, h), (cx - hw, top + hw)], pal[1])
        poly(d, [(cx, top), (cx + hw, top + hw), (cx + hw, h), (cx, h)], pal[0])
        d.line([(cx - hw + 1, top + hw), (cx - hw + 1, h - 1)], fill=pal[2])
        d.point((cx - 1, top + 2), fill=pal[3])
    return outline(im)

def mushroom_glow(seed=0):
    rnd = random.Random(seed)
    im = new(14, 12); d = ImageDraw.Draw(im)
    for _ in range(3):
        x = rnd.randint(2, 9); hh = rnd.randint(3, 6)
        rect(d, x + 1, 11 - hh, x + 2, 11, (200, 190, 210))
        poly(d, [(x - 1, 11 - hh), (x + 1, 9 - hh), (x + 3, 9 - hh), (x + 5, 11 - hh)], (90, 220, 200))
        d.point((x + 1, 10 - hh), fill=(200, 255, 240))
    return outline(im)

def glow(r, col, strength=0.6):
    """Square-ish (octagonal) soft light patch for crystals and lamps; returns RGBA."""
    s = r * 2 + 1
    yy, xx = np.mgrid[-r:r + 1, -r:r + 1]
    dist = np.maximum(np.abs(xx), np.abs(yy)) * 0.7 + (np.abs(xx) + np.abs(yy)) * 0.3
    a = np.clip(1 - dist / r, 0, 1) ** 2 * strength
    a = (np.round(a * 4) / 4)  # banded, pixel-art style
    arr = np.zeros((s, s, 4), np.uint8)
    arr[..., :3] = col; arr[..., 3] = (a * 255).astype(np.uint8)
    return Image.fromarray(arr)


# ====================================================================== pass 3: Stardew-style
# Same names as above, redrawn with creatures3.Spr: hue-shifted ramps, per-part outline,
# shadow bottom-right, lit band and gloss top-left. Old palette args only pick day/night.
import creatures3 as C3
from creatures3 import Spr, P as _P, R as _R, LN as _LN, many as _many

def _is_night(pal):
    try:
        b = pal['base']
    except (TypeError, KeyError):
        b = pal[1]
    return b[2] > b[1] + 4

PINE_R = [(14, 38, 38), (26, 74, 60), (44, 110, 66), (84, 150, 70), (150, 192, 92)]
PINE_R2 = [(14, 40, 36), (30, 80, 56), (52, 118, 62), (98, 158, 70), (166, 198, 96)]
NPINE_R = [(8, 22, 38), (18, 48, 68), (30, 78, 94), (54, 118, 122), (108, 170, 160)]
TRUNK_R = [(48, 24, 24), (88, 48, 34), (130, 78, 46), (172, 114, 64), (212, 158, 96)]
NTRUNK_R = [(26, 18, 30), (50, 36, 50), (74, 56, 70), (100, 80, 92), (136, 116, 124)]

def pine(w, h, pal=PINE, seed=0):
    rnd = random.Random(seed)
    night = _is_night(pal)
    ramp = NPINE_R if night else (PINE_R if pal is PINE else PINE_R2)
    tr = NTRUNK_R if night else TRUNK_R
    W, H = w + 4, h + 3
    s = Spr(W, H); cx = W // 2
    trunk_h = max(7, h // 6); tw = max(4, w // 7)
    s.part(tr, _R(cx - tw // 2, H - trunk_h - 6, cx + tw // 2, H - 2), k=1)
    s.px([(cx - tw // 2 - 1, H - 2), (cx + tw // 2 + 1, H - 2)], tr[1])
    tiers = 4 if h > 50 else 3
    top, bottom = 2, H - trunk_h - 2
    span = bottom - top
    for i in range(tiers):  # bottom tier first so upper tiers overlap
        k = tiers - 1 - i
        t0 = top + int(span * k / (tiers + 0.7))
        t1 = min(bottom, top + int(span * (k + 1.7) / (tiers + 0.7)))
        half = int((w / 2) * (0.42 + 0.58 * (k + 1) / tiers))
        pts = [(cx, t0), (cx + half, t1)]
        x = cx + half; tooth = 0
        while x > cx - half:
            tooth ^= 1
            pts.append((x, t1 + (2 if tooth else 0))); x -= 3
        pts.append((cx - half, t1))
        s.part(ramp, _P(pts), k=max(2, half // 3))
        # needle clumps: lit tufts on the west, dark tufts on the east
        for _ in range(max(2, half // 3)):
            yy = rnd.randint(t0 + 3, max(t0 + 3, t1 - 2))
            frac = (yy - t0) / max(1, t1 - t0)
            xl = cx - int(half * frac * rnd.uniform(0.3, 0.8))
            if s.a[yy, xl, 3] and s.a[yy, xl, 0] != ramp[0][0]:
                s.px([(xl, yy), (xl + 1, yy), (xl, yy - 1)], ramp[3])
                s.px([(xl - 1, yy + 1)], ramp[4])
            xr = cx + int(half * frac * rnd.uniform(0.3, 0.8))
            if s.a[yy, min(xr, W - 1), 3] and s.a[yy, min(xr, W - 1), 0] != ramp[0][0]:
                s.px([(xr, yy), (xr - 1, yy + 1)], ramp[1])
    return s.image()

ROCK_R = [(34, 32, 48), (70, 70, 92), (108, 106, 122), (150, 146, 154), (204, 198, 190)]
NROCK_R = [(18, 18, 34), (40, 42, 64), (64, 66, 92), (94, 96, 124), (140, 142, 172)]

def rock(w, h, pal, seed=0):
    ramp = NROCK_R if pal[0][2] > pal[0][1] + 8 else ROCK_R
    s = Spr(w + 3, h + 3)
    c = max(2, min(w, h) // 3)
    s.part(ramp, _P([(1 + c, 1), (w - c, 1), (w, 1 + c), (w, h), (1, h), (1, 1 + c)]), k=max(1, min(w, h) // 3))
    rnd = random.Random(seed)
    if w > 12:  # a crack and a moss cap
        x = rnd.randint(4, w - 4)
        s.px([(x, h - 2), (x + 1, h - 3), (x + 1, h - 4)], ramp[1])
    if not ramp is NROCK_R and rnd.random() < 0.5:
        s.px([(x0, 1) for x0 in range(2 + c, w - c)], (100, 150, 64)); s.px([(3 + c, 1)], (150, 196, 90))
    return s.image()

BUSH_R = [(16, 44, 34), (32, 86, 52), (58, 126, 60), (100, 164, 72), (168, 206, 104)]
NBUSH_R = [(8, 24, 36), (20, 52, 66), (34, 84, 92), (60, 124, 120), (112, 176, 160)]

def bush(w, h, pal, berries=None, seed=0):
    rnd = random.Random(seed)
    ramp = NBUSH_R if _is_night(pal) else BUSH_R
    s = Spr(w + 3, h + 3)
    c = max(2, h // 3)
    s.part(ramp, _P([(1 + c, 1), (w - c, 1), (w, 1 + c), (w, h), (1, h), (1, 1 + c)]), k=max(2, h // 3))
    for _ in range(w * h // 30):  # leaf clumps
        x = rnd.randint(3, w - 3); y = rnd.randint(3, h - 3)
        if x < w // 2:
            s.px([(x, y), (x + 1, y)], ramp[3]); s.px([(x, y - 1)], ramp[4])
        else:
            s.px([(x, y), (x, y + 1)], ramp[1])
    if berries:
        for _ in range(max(2, w // 5)):
            x = rnd.randint(3, w - 3); y = rnd.randint(3, h - 3)
            s.rect(x, y, x + 1, y + 1, (206, 40, 66)); s.px([(x + 1, y + 1)], (130, 20, 50)); s.px([(x, y)], (255, 200, 200))
    return s.image()

def fern(pal, seed=0):
    ramp = NBUSH_R if _is_night(pal) else BUSH_R
    s = Spr(17, 13)
    for dx, dy, t in ((-6, -6, 3), (6, -6, 2), (-7, -2, 2), (7, -2, 1), (0, -9, 3)):
        s.part(ramp, _LN([(8, 11), (8 + dx, 11 + dy)], 2), flat=t)
    s.px([(5, 6), (3, 8)], ramp[4])
    return s.image()

def crystal(h, pal=None, seed=0):
    rnd = random.Random(seed)
    CR = C3.CRYS
    w = max(9, h // 2 + 5)
    s = Spr(w + 2, h + 3)
    shards = [(w // 2, h)] + [(w // 2 + rnd.choice((-1, 1)) * rnd.randint(2, max(2, w // 3)), int(h * rnd.uniform(0.45, 0.7))) for _ in range(2)]
    for cx, sh in sorted(shards, key=lambda t: t[1]):
        hw = max(2, sh // 5); top = h + 1 - sh
        s.part(CR, _P([(cx - hw, h + 1), (cx - hw, top + hw), (cx, top), (cx + hw, top + hw), (cx + hw, h + 1)]), flat=2)
        s.part(CR, _P([(cx - hw, h + 1), (cx - hw, top + hw), (cx, top), (cx, h + 1)]), flat=3, line=False)
        s.px([(cx - hw + 1, y) for y in range(top + hw, top + hw + sh // 2)], CR[4])
        s.px([(cx + hw, y) for y in range(top + hw + 1, h + 1)], CR[1])
    return s.image()

def mushroom_glow(seed=0):
    rnd = random.Random(seed)
    s = Spr(15, 13)
    CAP = [(14, 70, 80), (40, 170, 160), (90, 230, 206), (170, 255, 236), (250, 255, 255)]
    STEM = [(70, 62, 90), (150, 142, 170), (200, 194, 214), (226, 222, 236), (250, 250, 255)]
    for _ in range(3):
        x = rnd.randint(2, 9); hh = rnd.randint(3, 6)
        s.part(STEM, _R(x + 1, 11 - hh, x + 2, 11), flat=2)
        s.part(CAP, _P([(x - 1, 11 - hh), (x + 1, 9 - hh), (x + 3, 9 - hh), (x + 5, 11 - hh)]), k=1)
        s.px([(x + 1, 9 - hh)], CAP[4])
    return s.image()

def stump(seed=0):
    s = Spr(21, 17)
    s.part(TRUNK_R, _P([(3, 5), (16, 5), (17, 14), (2, 14)]), k=3)
    s.part([(70, 40, 26), (176, 128, 78), (214, 172, 110), (236, 204, 146), (252, 236, 190)], _P([(4, 2), (15, 2), (17, 5), (15, 7), (4, 7), (2, 5)]), k=1)
    s.px([(7, 4), (8, 4), (9, 4), (10, 4), (11, 4), (12, 5)], (176, 128, 78))
    return s.image()

def log(length, seed=0, moss=True):
    s = Spr(length + 3, 17)
    s.part(TRUNK_R, _R(4, 3, length - 2, 13), k=4)
    s.part([(70, 40, 26), (176, 128, 78), (214, 172, 110), (236, 204, 146), (252, 236, 190)], _P([(length - 4, 3), (length, 5), (length, 11), (length - 4, 13)]), k=1)
    s.px([(length - 2, y) for y in range(6, 11)], (176, 128, 78))
    if moss:
        rnd = random.Random(seed)
        for i in range(6, length - 8, 2):
            hh = rnd.randint(0, 2)
            s.px([(i, y) for y in range(3, 4 + hh)], (88, 150, 64)); s.px([(i, 3)], (150, 200, 96))
    return s.image()

def log_stack(n=3):
    s = Spr(35, 27)
    END = [(70, 40, 26), (176, 128, 78), (214, 172, 110), (236, 204, 146), (252, 236, 190)]
    for row, cnt in ((2, 3), (1, 2)):
        for i in range(cnt):
            x = 2 + i * 10 + (5 if row == 1 else 0); y = 14 if row == 2 else 5
            s.part(END, _P([(x + 2, y), (x + 7, y), (x + 9, y + 2), (x + 9, y + 7), (x + 7, y + 9), (x + 2, y + 9), (x, y + 7), (x, y + 2)]), k=2)
            s.px([(x + 4, y + 4), (x + 5, y + 4), (x + 4, y + 5)], END[1])
    return s.image()

def grade(img):
    """Stardew-style colour grade for drawn buildings: cool shadows, warm lights, a bit more saturation."""
    a = np.array(img).astype(float)
    rgb = a[..., :3] / 255.0
    lum = rgb @ np.array([0.3, 0.59, 0.11])
    mean = rgb.mean(axis=2, keepdims=True)
    rgb = mean + (rgb - mean) * 1.25
    dark = np.clip((0.45 - lum) / 0.45, 0, 1)[..., None]
    lite = np.clip((lum - 0.55) / 0.45, 0, 1)[..., None]
    rgb = rgb + dark * np.array([-0.02, -0.03, 0.06]) * 1.0 + lite * np.array([0.06, 0.03, -0.04])
    a[..., :3] = np.clip(rgb, 0, 1) * 255
    return Image.fromarray(a.astype(np.uint8))

def _ramp_from(c):
    c = np.array(c, float)
    sh = np.clip(c * 0.74 + np.array([-4, -4, 14]), 0, 255)
    li = np.clip(c * 1.14 + np.array([12, 8, -6]), 0, 255)
    hi = np.clip(c * 1.30 + np.array([26, 20, 0]), 0, 255)
    return sh.astype(np.uint8), li.astype(np.uint8), hi.astype(np.uint8)

def reshade(img, min_side=3):
    """Give every flat-colour area of a drawn sprite Stardew volume: shadow along its
    bottom-right edge, a lit band top-left and a gloss pixel row on its top edge."""
    from scipy import ndimage as nd
    a = np.array(img)
    al = a[..., 3] > 0
    key = (a[..., 0].astype(np.int32) << 16) | (a[..., 1].astype(np.int32) << 8) | a[..., 2]
    out = a.copy()
    for col in np.unique(key[al]):
        lab, n = nd.label((key == col) & al)
        if n == 0:
            continue
        base = ((col >> 16) & 255, (col >> 8) & 255, col & 255)
        if sum(base) < 90:  # outlines and near-black stay as they are
            continue
        sh, li, hi = _ramp_from(base)
        for i, sl in enumerate(nd.find_objects(lab), 1):
            m = lab[sl] == i
            h, w = m.shape
            if min(h, w) < min_side or m.sum() < 8:
                continue
            k = max(1, min(h, w) // 4)
            def S(dy, dx):
                o = np.zeros_like(m)
                o[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = m[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
                return o
            shade = m & (~S(-k, -k) | ~S(-1, 0))
            lit = m & ~S(k, k) & ~shade
            top = m & ~S(1, 0) & ~shade
            sub = out[sl]
            sub[shade, :3] = sh; sub[lit, :3] = li; sub[top, :3] = hi
    return Image.fromarray(out)
