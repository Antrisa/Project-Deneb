import os
# Everlight Falls buildings, Stardew 3/4 perspective: big roofs seen from above (top plane plus 45-degree
# hip slopes), a gable wall with upstairs windows, the ground floor behind a porch deck seen from above,
# thick framed windows with shutters and flower boxes, clutter. Straight and 45-degree edges only,
# lit from the west, hue-shifted ramps, every part outlined in its own darkest colour.
import random
import numpy as np
from PIL import Image
from creatures3 import Spr, P, R, LN, many, shift

# ---------------------------------------------------------------- ramps [outline, shadow, mid, light, highlight]
ROOF_RED = [(58, 22, 26), (116, 50, 38), (164, 84, 50), (206, 126, 70), (240, 178, 110)]
ROOF_SLATE = [(24, 24, 46), (50, 56, 90), (78, 88, 126), (112, 124, 158), (166, 178, 204)]
ROOF_MOSS = [(16, 38, 30), (36, 76, 44), (62, 112, 52), (98, 148, 64), (158, 196, 96)]
ROOF_TEAL = [(12, 38, 50), (26, 74, 84), (44, 110, 112), (76, 148, 138), (138, 194, 178)]
ROOF_TURF = [(20, 44, 26), (44, 92, 44), (76, 136, 54), (116, 172, 66), (176, 210, 98)]
WALL_SAGE = [(34, 48, 46), (72, 98, 88), (108, 138, 120), (144, 172, 148), (194, 212, 188)]
WALL_BLUE = [(28, 34, 56), (60, 74, 108), (94, 112, 148), (132, 150, 182), (184, 198, 220)]
WALL_CREAM = [(78, 58, 50), (148, 126, 102), (194, 176, 144), (224, 212, 182), (250, 244, 222)]
WOOD = [(62, 30, 22), (112, 60, 34), (158, 96, 52), (200, 138, 78), (238, 190, 122)]
DARKWOOD = [(36, 20, 20), (70, 40, 30), (102, 62, 42), (136, 90, 60), (176, 130, 92)]
LOGS = [(54, 26, 20), (102, 56, 34), (144, 90, 52), (184, 128, 74), (224, 178, 112)]
STONE = [(38, 34, 48), (78, 74, 90), (116, 110, 122), (154, 148, 154), (202, 196, 194)]
METAL = [(24, 28, 42), (56, 66, 88), (90, 104, 126), (130, 146, 164), (188, 202, 214)]
HULL_CREAM = [(70, 56, 52), (146, 130, 110), (196, 182, 152), (226, 216, 190), (252, 248, 230)]
GLASS = [(60, 34, 30), (196, 118, 50), (240, 176, 82), (255, 220, 136), (255, 250, 218)]
SHUT_GREEN = [(18, 44, 34), (38, 86, 58), (60, 122, 74), (92, 158, 92), (150, 200, 124)]
SHUT_RED = [(56, 16, 22), (110, 34, 40), (152, 54, 52), (192, 86, 70), (232, 140, 110)]
SHUT_BLUE = [(16, 26, 52), (34, 54, 100), (54, 86, 140), (86, 122, 176), (146, 176, 214)]
CLOTH_RED = [(70, 18, 24), (150, 40, 44), (196, 70, 60), (228, 112, 86), (250, 170, 140)]
CLOTH_TEAL = [(14, 44, 52), (30, 92, 100), (52, 134, 136), (94, 176, 166), (160, 214, 196)]
CLOTH_CREAM = [(90, 70, 56), (176, 158, 128), (220, 206, 174), (240, 232, 206), (255, 252, 236)]
LEAF = [(14, 40, 30), (32, 84, 46), (58, 124, 54), (98, 164, 66), (164, 206, 100)]
CRYS = [(58, 22, 104), (110, 52, 182), (168, 98, 238), (214, 166, 255), (255, 240, 255)]
FLOWERS = [(236, 96, 110), (250, 214, 96), (246, 246, 252), (190, 130, 240), (250, 150, 80)]

# ---------------------------------------------------------------- textured parts
def tex(s, ramp, draw, pat, k=2, bias=0, edge=True, line=True):
    """Fill a shape with a tone pattern (0..4 per pixel), shade its bottom/right edges, light its top."""
    m = s.mask(draw)
    if not m.any():
        return m
    ys, xs = np.nonzero(m)
    x0, y0 = xs.min(), ys.min()
    Y, X = np.mgrid[0:s.h, 0:s.w]
    tone = np.clip(pat(Y - y0, X - x0) + bias, 1, 4)
    if edge:
        bot = m & ~shift(m, -k, 0); right = m & ~shift(m, 0, -k)
        tone[bot | right] = np.maximum(1, tone[bot | right] - 1)
        top = m & ~shift(m, 1, 0)
        tone[top] = np.minimum(4, tone[top] + 1)
    Rm = np.stack([np.array(c, np.uint8) for c in ramp])
    col = Rm[tone]
    s.a[m, :3] = col[m]; s.a[m, 3] = 255
    if line:
        ring = (shift(m, 1, 0) | shift(m, -1, 0) | shift(m, 0, 1) | shift(m, 0, -1)) & ~m
        s.a[ring, :3] = ramp[0]; s.a[ring, 3] = 255
    return m

def _hash(a, b, seed=0):
    return ((a * 73856093) ^ (b * 19349663) ^ (seed * 83492791)) & 0xffff

def pat_shingles(tw=9, th=6, seed=0):
    def f(Y, X):
        row = Y // th
        off = (row % 2) * (tw // 2)
        lx = (X + off) % tw; ly = Y % th
        t = np.full(Y.shape, 2)
        t[ly <= 1] = 3
        t[(ly == 0) & (lx > 1) & (lx < tw - 2)] = 4
        t[ly >= th - 1] = 1
        t[lx == 0] = 1
        var = _hash(row, (X + off) // tw, seed) % 7
        t[(var == 0) & (ly > 1) & (ly < th - 1)] = 1     # the odd darker tile
        t[(var == 1) & (ly > 1) & (ly < th - 1)] = 3     # the odd lighter tile
        return t
    return f

def pat_boards(bw=6):
    def f(Y, X):
        lx = X % bw
        t = np.full(Y.shape, 2)
        t[lx == 1] = 3; t[lx == 0] = 1
        t[(lx == bw - 2) & (Y % 13 == 4)] = 1            # nail heads
        return t
    return f

def pat_planks(ph=4, seed=0):
    def f(Y, X):
        ly = Y % ph; row = Y // ph
        t = np.full(Y.shape, 2)
        t[ly == 0] = 3; t[ly == ph - 1] = 1
        seam = (X + (row * 17) % 23) % 24 == 0
        t[seam & (ly < ph - 1)] = 1
        return t
    return f

def pat_logs(lh=6):
    def f(Y, X):
        ly = Y % lh
        t = np.full(Y.shape, 2)
        t[ly <= 1] = 3; t[ly == 0] = 4; t[ly >= lh - 2] = 1
        t[(ly == 2) & ((X * 7 + Y) % 19 == 0)] = 1
        return t
    return f

def pat_stones(seed=0):
    def f(Y, X):
        bh = 5; row = Y // bh
        w = 7 + (row % 3)
        off = (row * 5) % w
        lx = (X + off) % w; ly = Y % bh
        t = np.full(Y.shape, 2)
        t[(ly == 0) | (lx == 1)] = 3
        t[ly == bh - 1] = 1; t[lx == 0] = 1
        var = _hash(row, (X + off) // w, seed) % 5
        t[(var == 0) & (ly > 0) & (ly < bh - 1) & (lx > 1)] = 3
        return t
    return f

def pat_flat(v=2):
    return lambda Y, X: np.full(Y.shape, v)

def pat_metal(pw=18, ph=10):
    def f(Y, X):
        lx = X % pw; ly = Y % ph
        t = np.full(Y.shape, 2)
        t[ly == 0] = 3; t[lx == 0] = 1; t[ly == ph - 1] = 1
        t[((lx == 2) | (lx == pw - 3)) & ((ly == 2) | (ly == ph - 3))] = 4   # rivets
        return t
    return f

# ---------------------------------------------------------------- details
def window(s, x, y, w=16, h=14, shut=None, box=True, rnd=None):
    rnd = rnd or random.Random(x * 31 + y)
    if shut:
        tex(s, shut, R(x - 7, y - 1, x - 2, y + h), pat_boards(3), k=1)
        tex(s, shut, R(x + w + 1, y - 1, x + w + 6, y + h), pat_boards(3), k=1)
    tex(s, WOOD, R(x - 2, y - 2, x + w + 1, y + h + 1), pat_flat(3), k=1)          # thick frame
    tex(s, GLASS, R(x, y, x + w - 1, y + h - 1), pat_flat(2), k=2, line=False)
    s.rect(x + 1, y + 1, x + w // 2 - 2, y + 2, GLASS[4])                          # glint top-left pane
    s.px([(x + 1, y + 3)], GLASS[3])
    s.rect(x + w // 2 - 1, y, x + w // 2, y + h - 1, WOOD[1])                       # mullions
    s.rect(x, y + h // 2 - 1, x + w - 1, y + h // 2, WOOD[1])
    s.rect(x - 3, y + h + 1, x + w + 2, y + h + 2, WOOD[4])                         # sill
    if box:
        tex(s, WOOD, R(x - 2, y + h + 3, x + w + 1, y + h + 7), pat_planks(3), k=1)
        for i in range(x - 1, x + w + 1, 3):
            c = rnd.choice(FLOWERS)
            s.px([(i, y + h + 2), (i + 1, y + h + 1)], LEAF[2]); s.px([(i + 1, y + h)], c); s.px([(i + 1, y + h + 1)], c)

def door(s, x, y_bottom, w=16, h=26, ramp=WOOD, glass=True):
    tex(s, DARKWOOD, R(x - 3, y_bottom - h - 3, x + w + 2, y_bottom), pat_flat(3), k=1)   # frame, flush in the wall
    tex(s, ramp, R(x, y_bottom - h, x + w - 1, y_bottom), pat_boards(4), k=2)
    tex(s, ramp, R(x + 2, y_bottom - h + 12, x + w - 3, y_bottom - h + 19), pat_flat(1), k=1)  # lower panel
    if glass:
        tex(s, GLASS, R(x + 3, y_bottom - h + 3, x + w - 4, y_bottom - h + 9), pat_flat(2), k=1)
        s.px([(x + 4, y_bottom - h + 4), (x + 5, y_bottom - h + 4)], GLASS[4])
    s.rect(x + w - 4, y_bottom - h // 2, x + w - 3, y_bottom - h // 2 + 1, (250, 220, 120))
    tex(s, CLOTH_RED, R(x - 1, y_bottom + 1, x + w, y_bottom + 3), pat_flat(2), k=1)       # doormat

def lantern(s, x, y):
    tex(s, DARKWOOD, R(x + 2, y + 8, x + 3, y + 22), pat_flat(2), k=1)
    tex(s, METAL, R(x, y, x + 5, y + 8), pat_flat(1), k=1)
    s.rect(x + 1, y + 2, x + 4, y + 6, GLASS[3]); s.px([(x + 1, y + 2)], GLASS[4])

def barrel(s, x, y):
    tex(s, WOOD, P([(x + 2, y), (x + 10, y), (x + 12, y + 2), (x + 12, y + 13), (x + 10, y + 15), (x + 2, y + 15), (x, y + 13), (x, y + 2)]), pat_boards(3), k=3)
    s.rect(x + 1, y + 4, x + 11, y + 4, METAL[1]); s.rect(x + 1, y + 11, x + 11, y + 11, METAL[1])
    tex(s, WOOD, P([(x + 2, y - 3), (x + 10, y - 3), (x + 11, y), (x + 1, y)]), pat_flat(3), k=1)

def crate(s, x, y, w=14):
    tex(s, WOOD, R(x, y, x + w, y + w - 2), pat_planks(4), k=2)
    tex(s, WOOD, R(x, y - 5, x + w, y - 1), pat_flat(3), k=1)        # top seen from above
    s.px([(x + i, y + i * (w - 3) // w) for i in range(1, w)], WOOD[1])

def planter(s, x, y, w=18, rnd=None):
    rnd = rnd or random.Random(x)
    tex(s, WOOD, R(x, y, x + w, y + 7), pat_planks(4), k=1)
    tex(s, LEAF, P([(x + 1, y), (x + 3, y - 6), (x + w - 3, y - 7), (x + w - 1, y)]), pat_flat(2), k=2)
    for i in range(x + 3, x + w - 2, 3):
        c = rnd.choice(FLOWERS); s.px([(i, y - 6 + rnd.randint(0, 3)), (i + 1, y - 5 + rnd.randint(0, 2))], c)

def smoke(s, x, y):
    for i, (dx, dy, r) in enumerate(((0, 0, 3), (3, -6, 4), (7, -13, 4), (12, -19, 3))):
        a = 210 - i * 35
        for yy in range(y + dy - r, y + dy + r + 1):
            for xx in range(x + dx - r, x + dx + r + 1):
                if abs(xx - x - dx) + abs(yy - y - dy) <= r + 1 and 0 <= xx < s.w and 0 <= yy < s.h and s.a[yy, xx, 3] == 0:
                    edge = abs(xx - x - dx) + abs(yy - y - dy) > r - 1
                    s.a[yy, xx] = (150, 146, 160, a) if (edge and yy > y + dy) else (226, 222, 230, a)

# ---------------------------------------------------------------- the cottage builder
def cottage(w=144, wall=WALL_SAGE, wall_pat='boards', roof=ROOF_RED, shut=SHUT_GREEN, porch=True,
            chimney='right', big_chimney=False, upper_windows=2, seed=0, extras=None, roof_tile=(9, 6)):
    rnd = random.Random(seed)
    top_pad = 22
    RT, UH, F, FD, PD = 26, 22, 36, 4, (16 if porch else 4)
    H = top_pad + RT + UH + 3 + F + FD + PD + 8
    s = Spr(w, H)
    cx = w // 2; cw = int(w * 0.56)
    Lc, Rc = cx - cw // 2, cx + cw // 2
    y0 = top_pad; yE = y0 + RT + UH
    Lo, Ro = 2, w - 3
    wp = {'boards': pat_boards(6), 'logs': pat_logs(6), 'stone': pat_stones(seed), 'cream': pat_boards(7)}[wall_pat]

    # chimney behind the roof top
    if chimney:
        chx = Rc - 22 if chimney == 'right' else Lc + 8
        cw_ = 14 if big_chimney else 10
        tex(s, STONE, R(chx, y0 - 14, chx + cw_, y0 + 14), pat_stones(seed + 1), k=2)
        tex(s, STONE, R(chx - 1, y0 - 17, chx + cw_ + 1, y0 - 14), pat_flat(3), k=1)
        s.rect(chx + 2, y0 - 16, chx + cw_ - 2, y0 - 15, STONE[0])
        smoke(s, chx + cw_ // 2, y0 - 22)

    # hip slopes (45-degree top edges), west one lit, east one shaded
    tex(s, roof, P([(Lc, y0), (Lc, yE), (Lo, yE), (Lo, y0 + (Lc - Lo))]), pat_shingles(*roof_tile, seed=seed + 2), bias=1, k=3)
    tex(s, roof, P([(Rc, y0), (Rc, yE), (Ro, yE), (Ro, y0 + (Ro - Rc))]), pat_shingles(*roof_tile, seed=seed + 3), bias=-1, k=3)
    # roof top plane, seen from above
    tex(s, roof, R(Lc, y0, Rc, y0 + RT), pat_shingles(*roof_tile, seed=seed), k=3)
    s.rect(Lc + 1, y0, Rc - 1, y0 + 1, roof[4])                                   # ridge cap catching light
    # hip ridge lines
    for i in range(Lc - Lo):
        s.px([(Lc - i, y0 + i)], roof[4])
        s.px([(Rc + i, y0 + i)], roof[1])
    # gable wall under the roof top, with upstairs windows
    tex(s, wall, R(Lc + 3, y0 + RT + 1, Rc - 3, yE), wp, k=2)
    s.rect(Lc + 3, y0 + RT + 1, Rc - 3, y0 + RT + 2, wall[0])                     # shadow under the eave
    tex(s, DARKWOOD, R(Lc + 1, y0 + RT - 1, Rc - 1, y0 + RT + 1), pat_flat(3), k=1)  # fascia board
    uw = 14
    if upper_windows == 1:
        window(s, cx - uw // 2, y0 + RT + 5, uw, 11, None, box=False, rnd=rnd)
    elif upper_windows >= 2:
        for wx in (cx - uw - 6, cx + 6):
            window(s, wx, y0 + RT + 5, uw, 11, None, box=False, rnd=rnd)
    # eave beam across the full width
    tex(s, DARKWOOD, R(Lo - 1, yE, Ro + 1, yE + 3), pat_flat(3), k=1)
    # ground floor
    gy0 = yE + 4; gy1 = gy0 + F
    tex(s, wall, R(Lo + 2, gy0, Ro - 2, gy1), wp, k=3)
    s.rect(Lo + 2, gy0, Ro - 2, gy0 + 1, wall[0])                                  # eave shadow
    tex(s, DARKWOOD, R(Lo + 1, gy0, Lo + 4, gy1), pat_flat(2), k=1)                # corner posts
    tex(s, DARKWOOD, R(Ro - 4, gy0, Ro - 1, gy1), pat_flat(1), k=1)
    tex(s, STONE, R(Lo, gy1 + 1, Ro, gy1 + FD), pat_stones(seed + 4), k=1)         # foundation
    dw = 16
    door(s, cx - dw // 2, gy1, dw, 26)
    for wx in (Lo + 16, Ro - 16 - 18):
        window(s, wx, gy0 + 8, 18, 14, shut, box=True, rnd=rnd)
    # porch deck seen from above, posts, steps, lanterns
    if porch:
        py0 = gy1 + FD + 1
        tex(s, WOOD, R(Lo - 1, py0, Ro + 1, py0 + PD - 3), pat_planks(4, seed), k=2)
        tex(s, DARKWOOD, R(Lo - 1, py0 + PD - 2, Ro + 1, py0 + PD), pat_flat(2), k=1)   # deck edge
        for px in (Lo + 1, cx - dw // 2 - 8, cx + dw // 2 + 5, Ro - 4):
            tex(s, DARKWOOD, R(px, gy0 + 2, px + 3, py0 + 2), pat_flat(2), k=1)
        tex(s, WOOD, R(cx - 12, py0 + PD - 1, cx + 12, py0 + PD + 3), pat_flat(3), k=1)   # steps
        tex(s, WOOD, R(cx - 14, py0 + PD + 4, cx + 14, py0 + PD + 7), pat_flat(2), k=1)
        # railings on the deck ends
        for x0_, x1_ in ((Lo, cx - dw // 2 - 10), (cx + dw // 2 + 9, Ro)):
            s.rect(x0_, py0 - 4, x1_, py0 - 3, WOOD[3])
            for xx in range(x0_ + 2, x1_, 5):
                s.rect(xx, py0 - 2, xx, py0 + 2, WOOD[1])
        lantern(s, cx - dw // 2 - 14, gy1 - 18); lantern(s, cx + dw // 2 + 9, gy1 - 18)
        base_y = py0 + PD + 7
    else:
        tex(s, STONE, R(cx - 11, gy1 + FD + 1, cx + 11, gy1 + FD + 4), pat_flat(3), k=1)
        base_y = gy1 + FD + 4
    geom = dict(s=s, w=w, H=H, cx=cx, Lc=Lc, Rc=Rc, Lo=Lo, Ro=Ro, y0=y0, yE=yE, gy0=gy0, gy1=gy1, base_y=base_y, rnd=rnd)
    if extras:
        extras(geom)
    return s.image(), geom

# ---------------------------------------------------------------- the seven homes and shops
def wren_house():
    def ex(g):
        s = g['s']
        # maps pinned beside the door, a coiled rope, a spyglass on a tripod
        for i, (x, y) in enumerate(((g['cx'] - 30, g['gy0'] + 6), (g['cx'] + 18, g['gy0'] + 4))):
            tex(s, CLOTH_CREAM, R(x, y, x + 9, y + 7), pat_flat(3), k=1)
            s.px([(x + 2, y + 2), (x + 3, y + 3), (x + 5, y + 2), (x + 6, y + 4)], (120, 90, 60))
            s.px([(x + 4, y)], (220, 60, 60))
        tex(s, WOOD, P([(g['Ro'] - 14, g['gy1'] - 2), (g['Ro'] - 6, g['gy1'] - 2), (g['Ro'] - 4, g['gy1'] + 2), (g['Ro'] - 16, g['gy1'] + 2)]), pat_flat(3), k=1)
        for k_ in range(3):
            s.rect(g['Ro'] - 15 + k_ * 3, g['gy1'] - 6 + k_, g['Ro'] - 6 - k_ * 2, g['gy1'] - 6 + k_, (196, 170, 120))
        planter(s, g['Lo'] + 2, g['base_y'] - 2, rnd=g['rnd'])
    return cottage(144, WALL_BLUE, 'boards', ROOF_RED, SHUT_RED, porch=True, chimney='left', seed=11, extras=ex)

def okko_house():
    def ex(g):
        s = g['s']
        # log pile and chopping block with an axe
        for row, n in ((0, 4), (1, 3)):
            for i in range(n):
                x = g['Ro'] - 46 + i * 9 + row * 4; y = g['base_y'] - 12 - row * 8
                tex(s, LOGS, P([(x + 2, y), (x + 7, y), (x + 9, y + 2), (x + 9, y + 7), (x + 7, y + 9), (x + 2, y + 9), (x, y + 7), (x, y + 2)]), pat_flat(3), k=2)
                s.px([(x + 4, y + 4), (x + 5, y + 4), (x + 4, y + 5)], LOGS[1])
        x, y = g['Lo'] + 8, g['base_y'] - 14
        tex(s, LOGS, R(x, y, x + 14, y + 10), pat_logs(5), k=2)
        tex(s, CLOTH_CREAM, R(x, y - 3, x + 14, y), pat_flat(3), k=1)
        s.rect(x + 7, y - 14, x + 8, y - 2, DARKWOOD[3]); tex(s, METAL, P([(x + 3, y - 15), (x + 9, y - 15), (x + 9, y - 10), (x + 3, y - 12)]), pat_flat(3), k=1)
        # axe rack on the wall
        for i in range(2):
            ax = g['cx'] + 22 + i * 10
            s.rect(ax, g['gy0'] + 4, ax + 1, g['gy0'] + 20, DARKWOOD[3])
            tex(s, METAL, P([(ax - 4, g['gy0'] + 4), (ax, g['gy0'] + 4), (ax, g['gy0'] + 10), (ax - 4, g['gy0'] + 8)]), pat_flat(3), k=1)
    return cottage(144, LOGS, 'logs', ROOF_MOSS, SHUT_GREEN, porch=False, chimney='right', big_chimney=True, seed=12, extras=ex)

def garo_house():
    def ex(g):
        s = g['s']
        # crystals on the sills, antlers over the door, a staff by the door
        for x in (g['Lo'] + 18, g['Ro'] - 30):
            for j, hh in enumerate((7, 10, 6)):
                xx = x + j * 3
                tex(s, CRYS, P([(xx, g['gy0'] + 22), (xx, g['gy0'] + 22 - hh + 1), (xx + 1, g['gy0'] + 22 - hh), (xx + 2, g['gy0'] + 22 - hh + 1), (xx + 2, g['gy0'] + 22)]), pat_flat(3), k=1)
        cx, ty = g['cx'], g['gy0'] + 2
        for d in (-1, 1):
            s.px([(cx + d * k_, ty + 2 - (k_ // 2)) for k_ in range(3, 11)], (236, 226, 200))
            s.px([(cx + d * 7, ty - 2), (cx + d * 9, ty - 3)], (236, 226, 200))
        sx = g['cx'] + 14
        s.rect(sx, g['gy1'] - 30, sx + 1, g['gy1'], DARKWOOD[3]); tex(s, CRYS, R(sx - 1, g['gy1'] - 34, sx + 2, g['gy1'] - 29), pat_flat(3), k=1)
        # the boulder he built against (west side)
        by = g['gy1'] + 4
        BOULDER = [(34, 30, 46), (82, 76, 92), (122, 114, 122), (162, 154, 154), (210, 202, 194)]
        tex(s, BOULDER, P([(0, by), (0, by - 30), (10, by - 44), (30, by - 48), (40, by - 38), (42, by)]), pat_flat(2), k=9)
        tex(s, BOULDER, P([(4, by - 30), (12, by - 42), (28, by - 46), (20, by - 36)]), pat_flat(4), k=1, line=False)
        s.px([(16 + j, by - 26 + j) for j in range(10)], BOULDER[1]); s.px([(26, by - 20), (27, by - 21)], BOULDER[1])
        tex(s, ROOF_TURF, P([(10, by - 44), (14, by - 48), (28, by - 50), (34, by - 46), (30, by - 44)]), pat_flat(2), k=1)
    return cottage(140, STONE, 'stone', ROOF_TURF, SHUT_BLUE, porch=False, chimney='right', upper_windows=1, seed=13, extras=ex, roof_tile=(7, 5))

def ilvessa_hull():
    """The colony ship's hull, an octagonal prism lying east-west: top plane, chamfer, front wall, porch."""
    w = 168
    rnd = random.Random(14)
    s = Spr(w, 150)
    x0, x1 = 6, w - 7
    top0, top1 = 26, 58          # top plane (seen from above)
    ch1 = 70                     # upper chamfer down to here
    f1 = 112                     # front wall
    c = 14                       # end-cap chamfer
    tex(s, METAL, P([(x0 + c, top0), (x1 - c, top0), (x1, top0 + c), (x1, f1 - c), (x1 - c, f1), (x0 + c, f1), (x0, f1 - c), (x0, top0 + c)]), pat_flat(1), k=2)
    tex(s, METAL, R(x0 + c, top0, x1 - c, top1), pat_metal(20, 8), bias=1, k=2)
    tex(s, METAL, P([(x0 + c, top1), (x1 - c, top1), (x1 - c + 6, ch1), (x0 + c - 6, ch1)]), pat_metal(20, 6), bias=0, k=2)
    tex(s, METAL, R(x0 + c - 6, ch1, x1 - c + 6, f1), pat_metal(20, 10), bias=0, k=3)
    tex(s, METAL, P([(x1 - c, top0), (x1, top0 + c), (x1, f1 - c), (x1 - c, f1), (x1 - c + 6, f1), (x1 - c + 6, ch1), (x1 - c, top1)]), pat_metal(10, 8), bias=-1, k=2)
    tex(s, METAL, P([(x0 + c, top0), (x0, top0 + c), (x0, f1 - c), (x0 + c, f1), (x0 + c - 6, f1), (x0 + c - 6, ch1), (x0 + c, top1)]), pat_metal(10, 8), bias=1, k=2)
    # moss and a solar panel on top, the old registry stripe
    for x in range(x0 + c + 4, x1 - c - 4, 6):
        if rnd.random() < 0.5:
            s.px([(x, top0 + 1), (x + 1, top0 + 1), (x + 1, top0 + 2)], LEAF[2])
    tex(s, SHUT_BLUE, R(x1 - c - 40, top0 + 6, x1 - c - 12, top1 - 6), pat_metal(7, 6), k=1)
    s.rect(x0 + c - 6, ch1 + 3, x1 - c + 6, ch1 + 5, (196, 150, 70))
    # chimney pipe
    tex(s, METAL, R(x0 + c + 12, top0 - 14, x0 + c + 18, top0 + 4), pat_flat(2), k=1)
    smoke(s, x0 + c + 15, top0 - 20)
    # squared portholes and a door
    for wx in (x0 + c + 2, x1 - c - 26):
        window(s, wx, ch1 + 12, 20, 14, SHUT_BLUE, box=True, rnd=rnd)
    door(s, w // 2 - 9, f1, 18, 28, METAL, glass=True)
    # porch: deck, posts, a lean-to awning, settler flags
    py0 = f1 + 2
    tex(s, WOOD, R(w // 2 - 44, py0, w // 2 + 44, py0 + 13), pat_planks(4, 14), k=2)
    tex(s, WOOD, R(w // 2 - 12, py0 + 14, w // 2 + 12, py0 + 18), pat_flat(3), k=1)
    for px in (w // 2 - 44, w // 2 + 41):
        tex(s, DARKWOOD, R(px, ch1 + 6, px + 3, py0 + 2), pat_flat(2), k=1)
    tex(s, CLOTH_TEAL, P([(w // 2 - 48, ch1 + 8), (w // 2 + 48, ch1 + 8), (w // 2 + 48, ch1 + 14), (w // 2 - 48, ch1 + 14)]), pat_boards(8), k=2)
    for i, fx in enumerate(range(w // 2 - 40, w // 2 + 40, 10)):
        col = (CLOTH_RED, CLOTH_TEAL, CLOTH_CREAM)[i % 3]
        tex(s, col, P([(fx, ch1 + 15), (fx + 6, ch1 + 15), (fx + 3, ch1 + 20)]), pat_flat(3), k=1, line=False)
    lantern(s, w // 2 - 30, f1 - 20); lantern(s, w // 2 + 24, f1 - 20)
    planter(s, x0 + 6, py0 + 12, 22, rnd); planter(s, x1 - 28, py0 + 12, 22, rnd)
    return s.image()

def bow_house():
    """Moro and Tav'rin: a ship's bow (nose west) joined to a teal cabin; nets, rods, a training dummy."""
    cab, g = cottage(110, WALL_SAGE, 'boards', ROOF_TEAL, SHUT_BLUE, porch=True, chimney='right', upper_windows=1, seed=15)
    w = 200; s = Spr(w, cab.height)
    a = np.array(cab)
    ox = w - cab.width
    s.a[:, ox:][a[..., 3] > 0] = a[a[..., 3] > 0]
    gy1 = g['gy1']; yE = g['yE']
    # bow in 3/4: deck plane on top (lit), hull side facing south, 45-degree nose
    tex(s, HULL_CREAM, P([(4, gy1 - 14), (26, gy1 - 46), (ox + 4, gy1 - 52), (ox + 4, gy1 + 4), (24, gy1 + 4)]), pat_metal(16, 9), k=3)
    tex(s, HULL_CREAM, P([(26, gy1 - 46), (ox + 4, gy1 - 52), (ox + 4, gy1 - 40), (34, gy1 - 34), (14, gy1 - 30)]), pat_metal(16, 6), bias=1, k=2)   # deck
    tex(s, (GLASS[0], (40, 56, 84), (58, 82, 120), (96, 130, 170), (190, 214, 240)), P([(18, gy1 - 30), (30, gy1 - 40), (ox - 4, gy1 - 44), (ox - 4, gy1 - 36), (32, gy1 - 30)]), pat_flat(2), k=1)
    s.px([(32 + i, gy1 - 38 - i // 8) for i in range(0, ox - 40, 2)], (190, 214, 240))
    for x in range(30, ox, 14):                                                                 # rust streaks
        s.rect(x, gy1 - 24, x, gy1 - 18, (170, 96, 56))
    tex(s, HULL_CREAM, R(36, gy1 - 20, 48, gy1 - 12), pat_flat(1), k=1)                       # vent
    for yy in range(gy1 - 19, gy1 - 12, 2):
        s.rect(37, yy, 47, yy, HULL_CREAM[0])
    # drying nets on a rack, fishing rods, a straw training dummy for Tav'rin
    rx = 6
    tex(s, DARKWOOD, R(rx, gy1 + 6, rx + 2, gy1 + 26), pat_flat(2), k=1); tex(s, DARKWOOD, R(rx + 34, gy1 + 6, rx + 36, gy1 + 26), pat_flat(2), k=1)
    s.rect(rx, gy1 + 6, rx + 36, gy1 + 7, DARKWOOD[3])
    for yy in range(gy1 + 9, gy1 + 22, 3):
        for xx in range(rx + 3, rx + 34, 3):
            s.px([(xx + (yy // 3) % 2, yy)], (196, 182, 140))
    for i in range(3):
        s.px([(ox - 8 + i * 3, gy1 - 6 - j) for j in range(0, 26)], DARKWOOD[3 if i == 0 else 2])
    dx, dy = 60, gy1 + 10
    s.rect(dx + 6, dy + 4, dx + 7, dy + 22, DARKWOOD[2])
    tex(s, (CLOTH_CREAM[0], (176, 146, 70), (210, 180, 96), (232, 208, 132), (250, 236, 180)), R(dx + 1, dy + 6, dx + 12, dy + 16), pat_boards(3), k=2)
    tex(s, (CLOTH_CREAM[0], (176, 146, 70), (210, 180, 96), (232, 208, 132), (250, 236, 180)), R(dx + 3, dy - 2, dx + 10, dy + 5), pat_flat(3), k=1)
    s.rect(dx - 2, dy + 9, dx + 15, dy + 10, DARKWOOD[2])
    return s.image()

def stream_bar():
    """Moro's bait-and-tea bar by the stream: open front, plank counter, fish sign, stools."""
    w = 96; s = Spr(w, 104)
    rnd = random.Random(16)
    tex(s, WALL_SAGE, R(8, 40, w - 9, 84), pat_boards(6), k=3)                                   # back wall
    for yy in (52, 64):
        tex(s, WOOD, R(12, yy, w - 13, yy + 2), pat_flat(3), k=1)
        for xx in range(14, w - 16, 5):
            c = rnd.choice([(90, 160, 180), (210, 120, 60), (230, 210, 120), (150, 90, 150), (120, 170, 80)])
            s.rect(xx, yy - 6, xx + 2, yy - 1, c); s.px([(xx, yy - 6)], (250, 250, 240))
    tex(s, ROOF_TEAL, P([(2, 40), (10, 14), (w - 11, 14), (w - 3, 40)]), pat_shingles(9, 6, 16), k=3)
    tex(s, DARKWOOD, R(0, 40, w - 1, 43), pat_flat(3), k=1)
    for px in (4, w - 8):
        tex(s, DARKWOOD, R(px, 43, px + 3, 92), pat_flat(2), k=1)
    tex(s, WOOD, R(6, 78, w - 7, 92), pat_planks(4, 3), k=3)                                    # counter
    tex(s, WOOD, R(4, 74, w - 5, 78), pat_flat(3), k=1)
    for sx in range(14, w - 14, 18):                                                             # stools
        tex(s, WOOD, R(sx, 95, sx + 8, 97), pat_flat(3), k=1); s.rect(sx + 3, 98, sx + 5, 103, DARKWOOD[2])
    # fish sign on the roof
    tex(s, WOOD, R(w // 2 - 16, 2, w // 2 + 16, 14), pat_planks(4, 2), k=1)
    tex(s, CLOTH_TEAL, P([(w // 2 - 10, 8), (w // 2 - 4, 5), (w // 2 + 6, 5), (w // 2 + 10, 8), (w // 2 + 6, 11), (w // 2 - 4, 11)]), pat_flat(3), k=1)
    tex(s, CLOTH_TEAL, P([(w // 2 + 10, 8), (w // 2 + 14, 5), (w // 2 + 14, 11)]), pat_flat(2), k=1)
    s.px([(w // 2 - 6, 7)], (255, 255, 255))
    lantern(s, 12, 48); lantern(s, w - 18, 48)
    barrel(s, w - 22, 60)
    return s.image()

def corvin_stall():
    """Market stall with Corvin's loft house rising behind it."""
    loft, g = cottage(96, WALL_CREAM, 'cream', ROOF_SLATE, SHUT_RED, porch=False, chimney='left', upper_windows=1, seed=17)
    w = 112; H = loft.height + 8
    s = Spr(w, H)
    a = np.array(loft); ox = 8
    s.a[:loft.height, ox:ox + loft.width][a[..., 3] > 0] = a[a[..., 3] > 0]
    rnd = random.Random(17)
    gy1 = g['gy1']
    cy0 = gy1 - 18
    tex(s, WOOD, R(4, cy0 + 18, w - 5, H - 2), pat_planks(4, 5), k=3)                           # counter front
    tex(s, WOOD, R(2, cy0 + 14, w - 3, cy0 + 18), pat_flat(3), k=1)                              # counter top
    for i, x in enumerate(range(8, w - 12, 12)):                                                 # wares on the counter
        kind = i % 4
        if kind == 0:
            tex(s, CRYS, P([(x, cy0 + 14), (x, cy0 + 8), (x + 2, cy0 + 6), (x + 4, cy0 + 8), (x + 4, cy0 + 14)]), pat_flat(3), k=1)
        elif kind == 1:
            planter(s, x - 2, cy0 + 13, 10, rnd)
        elif kind == 2:
            tex(s, CLOTH_CREAM, R(x, cy0 + 7, x + 8, cy0 + 13), pat_flat(3), k=1); s.px([(x + 2, cy0 + 9), (x + 5, cy0 + 10)], FLOWERS[0])
        else:
            lantern(s, x, cy0 - 8)
    for px in (2, w - 6):
        tex(s, DARKWOOD, R(px, cy0 - 30, px + 3, H - 2), pat_flat(2), k=1)
    stripes = (CLOTH_RED, CLOTH_CREAM)
    aw = Spr(w, H)
    for i, x in enumerate(range(0, w, 8)):
        tex(aw, stripes[i % 2], R(x, cy0 - 34, x + 7, cy0 - 20), pat_flat(3 if i % 2 else 2), k=2, line=False)
    m = aw.mask(P([(0, cy0 - 20), (6, cy0 - 34), (w - 7, cy0 - 34), (w - 1, cy0 - 20)]))
    s.a[m] = aw.a[m]
    for i, x in enumerate(range(0, w - 4, 8)):
        tex(s, stripes[i % 2], P([(x, cy0 - 20), (x + 8, cy0 - 20), (x + 4, cy0 - 16)]), pat_flat(2), k=1)
    s.rect(6, cy0 - 34, w - 7, cy0 - 34, CLOTH_CREAM[4])
    return s.image()

def saw_shed():
    w = 140; s = Spr(w, 108)
    rnd = random.Random(18)
    tex(s, (DARKWOOD[0], (120, 96, 70), (150, 122, 92), (176, 148, 112), (206, 180, 140)), R(6, 74, w - 7, 100), pat_flat(2), k=2)  # packed floor
    # log stacks
    for base_x in (12, w - 52):
        for row, n in ((0, 4), (1, 3), (2, 2)):
            for i in range(n):
                x = base_x + i * 10 + row * 5; y = 82 - row * 9
                tex(s, LOGS, P([(x + 2, y), (x + 8, y), (x + 10, y + 2), (x + 10, y + 8), (x + 8, y + 10), (x + 2, y + 10), (x, y + 8), (x, y + 2)]), pat_flat(3), k=2)
                s.px([(x + 4, y + 4), (x + 5, y + 4), (x + 5, y + 5)], LOGS[1])
    # sawhorse and a log, a bandsaw frame (straight lines, no round blade)
    cx = w // 2
    for x in (cx - 16, cx + 12):
        s.px([(x - j // 3, 86 + j) for j in range(10)], DARKWOOD[2]); s.px([(x + 3 + j // 3, 86 + j) for j in range(10)], DARKWOOD[2])
    tex(s, LOGS, R(cx - 22, 78, cx + 22, 86), pat_logs(4), k=2)
    tex(s, LOGS, P([(cx + 22, 78), (cx + 25, 80), (cx + 25, 84), (cx + 22, 86)]), pat_flat(3), k=1)
    tex(s, METAL, R(cx - 34, 54, cx - 30, 92), pat_flat(2), k=1); tex(s, METAL, R(cx - 34, 54, cx - 20, 58), pat_flat(3), k=1)
    s.rect(cx - 24, 58, cx - 24, 90, (220, 226, 232))
    # posts and the big roof plane seen from above
    for px in (4, cx - 2, w - 8):
        tex(s, DARKWOOD, R(px, 44, px + 4, 100), pat_flat(2), k=1)
    tex(s, ROOF_MOSS, P([(0, 46), (8, 10), (w - 9, 10), (w - 1, 46)]), pat_shingles(9, 6, 18), k=3)
    tex(s, DARKWOOD, R(0, 46, w - 1, 49), pat_flat(3), k=1)
    s.rect(9, 10, w - 10, 11, ROOF_MOSS[4])
    # sign: crossed axes
    tex(s, WOOD, R(cx - 14, 0, cx + 14, 12), pat_planks(4, 4), k=1)
    for d in (-1, 1):
        s.px([(cx + d * j, 2 + j) for j in range(-6, 7) if 0 <= 2 + j + 2 < 12], DARKWOOD[3])
    return s.image()

def preview():
    items = [('Wren', wren_house()[0]), ('Okko', okko_house()[0]), ('Garo', garo_house()[0]),
             ('Ilvessa', ilvessa_hull()), ('Moro & Tav\'rin', bow_house()), ('Stream bar', stream_bar()),
             ('Corvin', corvin_stall()), ('Saw shed', saw_shed())]
    return items

if __name__ == '__main__':
    from PIL import ImageDraw, ImageFont
    items = preview()
    W = sum(i[1].width for i in items[:4]) + 50
    sheet = Image.new('RGBA', (max(W, sum(i[1].width for i in items[4:]) + 50), 380), (112, 166, 62, 255))
    ft = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 10)
    x = 8
    for name, im in items[:4]:
        sheet.alpha_composite(im, (x, 182 - im.height)); x += im.width + 10
    x = 8
    for name, im in items[4:]:
        sheet.alpha_composite(im, (x, 372 - im.height)); x += im.width + 10
    sheet.resize((sheet.width * 3, sheet.height * 3), Image.NEAREST).save(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'out', 'houses_preview.png'))
    print(sheet.size)
