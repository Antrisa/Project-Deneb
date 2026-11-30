import os
# Everlight homes, pass 3: more depth and detail. Deep eave and porch shadows, roofs with visible
# thickness (fascia, shingle butt ends, underside), recessed windows and doors, bevelled posts and trim,
# a deck seen from above with a front face and steps (treads + risers), grain, knots and weathering.
import random
import numpy as np
from PIL import Image
from creatures3 import Spr, P, R, many, shift
import buildings2 as B2
from buildings2 import (tex, pat_flat, pat_stones, pat_metal, ROOF_RED, ROOF_SLATE, ROOF_MOSS, ROOF_TEAL, ROOF_TURF,
                        WALL_SAGE, WALL_BLUE, WALL_CREAM, WOOD, DARKWOOD, LOGS, STONE, METAL, HULL_CREAM, GLASS,
                        SHUT_GREEN, SHUT_RED, SHUT_BLUE, CLOTH_RED, CLOTH_TEAL, CLOTH_CREAM, LEAF, CRYS, FLOWERS, _hash)

# ------------------------------------------------------------------ light helpers
def darken(s, m, f=0.6, tint=(0.0, 0.0, 0.08)):
    a = s.a[m, :3].astype(float)
    a = a * f + np.array(tint) * 255 * (1 - f)
    s.a[m, :3] = np.clip(a, 0, 255).astype(np.uint8)

def shade_band(s, x0, x1, y, depth, strong=0.5):
    """Soft-edged shadow under an overhang: strongest at the top, banded (no dither)."""
    for i in range(depth):
        f = strong + (1 - strong) * (i / depth) ** 1.3
        f = round(f * 8) / 8
        m = np.zeros((s.h, s.w), bool)
        if 0 <= y + i < s.h:
            m[y + i, max(0, x0):min(s.w, x1 + 1)] = True
            m &= s.a[..., 3] > 0
            darken(s, m, f)

def bevel(s, x0, y0, x1, y1, ramp, raised=True):
    """A box with a lit top-left lip and shaded bottom-right lip (raised) or the reverse (recessed)."""
    s.rect(x0, y0, x1, y1, ramp[2])
    lit, dark = (ramp[3], ramp[1]) if raised else (ramp[1], ramp[3])
    s.rect(x0, y0, x1, y0, lit); s.rect(x0, y0, x0, y1, lit)
    s.rect(x0, y1, x1, y1, dark); s.rect(x1, y0, x1, y1, dark)
    if raised:
        s.px([(x0, y0)], ramp[4])

def outline_box(s, x0, y0, x1, y1, c):
    s.rect(x0 - 1, y0 - 1, x1 + 1, y0 - 1, c); s.rect(x0 - 1, y1 + 1, x1 + 1, y1 + 1, c)
    s.rect(x0 - 1, y0, x0 - 1, y1, c); s.rect(x1 + 1, y0, x1 + 1, y1, c)

# ------------------------------------------------------------------ richer patterns
def pat_shingles2(tw=10, th=7, seed=0):
    def f(Y, X):
        row = Y // th
        off = (row % 2) * (tw // 2)
        col = (X + off) // tw
        lx = (X + off) % tw; ly = Y % th
        var = _hash(row, col, seed) % 9
        t = np.full(Y.shape, 2)
        t[(ly <= 2) & (lx <= 3)] = 3                       # lit upper-left of each tile
        t[ly == 0] = 3
        t[(ly == 1) & (lx >= 1) & (lx <= 2)] = 4           # glint
        t[ly >= th - 2] = 1                                # shadow cast by the row above
        t[lx == 0] = 1                                     # gap between tiles
        t[(var == 0) & (ly > 0) & (ly < th - 2)] = 1        # the odd weathered tile
        t[(var == 1) & (ly > 0) & (ly < th - 2) & (lx > 0)] = 3
        t[(var == 2) & (ly == 3) & (lx == tw - 3)] = 1      # a crack
        return t
    return f

def pat_boards2(bw=7, seed=0):
    def f(Y, X):
        col = X // bw; lx = X % bw
        t = np.full(Y.shape, 2)
        t[lx == 1] = 3; t[lx == 0] = 1; t[lx == bw - 1] = 1
        grain = (lx == 3 + (col % 2)) & (((Y + col * 11) // 5) % 3 == 0)
        t[grain] = 1
        knot = ((Y + col * 29) % 41 == 7) & ((lx == 3) | (lx == 4))
        t[knot] = 1
        t[(lx == bw - 2) & ((Y + col * 7) % 19 == 2)] = 4   # nail head catching light
        return t
    return f

def pat_logs2(lh=7):
    def f(Y, X):
        ly = Y % lh; row = Y // lh
        t = np.full(Y.shape, 2)
        t[ly <= 1] = 3; t[(ly == 0) & ((X // 3 + row) % 4 != 0)] = 4
        t[ly >= lh - 2] = 1; t[ly == lh - 1] = 0 + 1
        grain = (ly == 3) & (((X + row * 13) // 7) % 3 == 0)
        t[grain] = 1
        return t
    return f

def pat_planks2(ph=5, seed=0):
    def f(Y, X):
        ly = Y % ph; row = Y // ph
        t = np.full(Y.shape, 2)
        t[ly == 0] = 3; t[ly >= ph - 1] = 1
        seam = (X + (row * 17) % 29) % 30 == 0
        t[seam] = 1
        t[(ly == 2) & (((X + row * 7) // 6) % 4 == 0)] = 1   # grain
        return t
    return f

def pat_stones2(seed=0):
    def f(Y, X):
        bh = 7; row = Y // bh
        w = 9 + (row % 3) * 2
        off = (row * 5) % w
        lx = (X + off) % w; ly = Y % bh
        col = (X + off) // w
        var = _hash(row, col, seed) % 6
        t = np.full(Y.shape, 2)
        t[(ly <= 1) | (lx <= 1)] = 3
        t[(ly == 0) & (lx > 1) & (lx < w - 2)] = 4
        t[(ly >= bh - 2) | (lx >= w - 2)] = 1
        t[(ly == bh - 1) | (lx == 0)] = 1
        t[(var == 0) & (ly > 1) & (ly < bh - 2) & (lx > 1) & (lx < w - 2)] = 3
        return t
    return f

# ------------------------------------------------------------------ details with depth
def window(s, x, y, w=22, h=18, shut=None, box=True, rnd=None, curtain=CLOTH_CREAM):
    rnd = rnd or random.Random(x * 31 + y)
    if shut:
        for sx in (x - 9, x + w + 3):
            tex(s, shut, R(sx, y - 1, sx + 5, y + h), B2.pat_boards(3), k=1)
            s.rect(sx + 1, y + h // 2, sx + 4, y + h // 2, shut[1])
            darken(s, s.mask(R(sx + 6, y, sx + 6, y + h + 1)) & (s.a[..., 3] > 0), 0.6)  # shutter casts shadow
    # protruding frame
    outline_box(s, x - 3, y - 3, x + w + 2, y + h + 2, DARKWOOD[0])
    bevel(s, x - 3, y - 3, x + w + 2, y + h + 2, WOOD, raised=True)
    # recessed glass: inner shadow on top and left
    tex(s, GLASS, R(x, y, x + w - 1, y + h - 1), pat_flat(2), k=2, line=False)
    s.rect(x, y, x + w - 1, y + 1, GLASS[0]); s.rect(x, y, x + 1, y + h - 1, GLASS[1])
    s.rect(x + 3, y + 3, x + w // 2 - 3, y + 4, GLASS[4]); s.px([(x + 3, y + 5), (x + 3, y + 6)], GLASS[4])
    s.px([(x + w // 2 + 3, y + h // 2 + 3), (x + w // 2 + 4, y + h // 2 + 3)], GLASS[3])
    # curtains drawn back at the sides
    if curtain:
        for cx0, d in ((x + 2, 1), (x + w - 5, -1)):
            tex(s, curtain, P([(cx0, y + 2), (cx0 + 3, y + 2), (cx0 + 3 - d * 0, y + h - 3), (cx0 + 1 + (d < 0) * 2, y + h - 3)]), pat_flat(2), k=1, line=False)
    # muntins with a lit edge
    s.rect(x + w // 2 - 1, y, x + w // 2, y + h - 1, WOOD[1]); s.px([(x + w // 2 - 1, y + 2)], WOOD[3])
    s.rect(x, y + h // 2 - 1, x + w - 1, y + h // 2, WOOD[1]); s.rect(x, y + h // 2 - 1, x + w - 1, y + h // 2 - 1, WOOD[2])
    # sill sticks out, shadow beneath it
    bevel(s, x - 5, y + h + 3, x + w + 4, y + h + 5, WOOD, raised=True)
    outline_box(s, x - 5, y + h + 3, x + w + 4, y + h + 5, DARKWOOD[0])
    shade_band(s, x - 5, x + w + 4, y + h + 7, 3, 0.55)
    if box:
        tex(s, WOOD, R(x - 3, y + h + 8, x + w + 2, y + h + 14), pat_planks2(3), k=2)
        for i in range(x - 2, x + w + 2, 3):
            c = rnd.choice(FLOWERS)
            s.px([(i, y + h + 7), (i + 1, y + h + 6), (i + 1, y + h + 7)], LEAF[2 + (i % 2)])
            s.px([(i + 1, y + h + 4), (i + 2, y + h + 5), (i + 1, y + h + 5)], c)
            s.px([(i + 1, y + h + 4)], (255, 255, 240))

def door(s, x, y_bottom, w=20, h=34, ramp=WOOD, glass=True):
    # frame stands proud of the wall, door sits back in it
    outline_box(s, x - 4, y_bottom - h - 4, x + w + 3, y_bottom, DARKWOOD[0])
    bevel(s, x - 4, y_bottom - h - 4, x + w + 3, y_bottom, DARKWOOD, raised=True)
    tex(s, ramp, R(x, y_bottom - h, x + w - 1, y_bottom), B2.pat_boards(5), k=2, line=False)
    s.rect(x, y_bottom - h, x + w - 1, y_bottom - h + 2, ramp[0])            # recess shadow at the top
    s.rect(x, y_bottom - h, x + 1, y_bottom, ramp[1])
    # two bevelled panels
    for py0, py1 in ((y_bottom - h + 15, y_bottom - h + 23), (y_bottom - h + 25, y_bottom - 3)):
        bevel(s, x + 3, py0, x + w - 4, py1, ramp, raised=False)
    if glass:
        bevel(s, x + 3, y_bottom - h + 4, x + w - 4, y_bottom - h + 12, DARKWOOD, raised=False)
        tex(s, GLASS, R(x + 4, y_bottom - h + 5, x + w - 5, y_bottom - h + 11), pat_flat(2), k=1, line=False)
        s.px([(x + 5, y_bottom - h + 6), (x + 6, y_bottom - h + 6), (x + 5, y_bottom - h + 7)], GLASS[4])
    s.rect(x + w - 5, y_bottom - h // 2 + 1, x + w - 4, y_bottom - h // 2 + 2, (255, 222, 120))
    s.px([(x + w - 4, y_bottom - h // 2 + 2)], (150, 110, 40))
    tex(s, CLOTH_RED, R(x - 2, y_bottom + 1, x + w + 1, y_bottom + 4), B2.pat_boards(2), k=1)  # mat

def post(s, x, y0, y1, w=5):
    outline_box(s, x, y0, x + w - 1, y1, DARKWOOD[0])
    s.rect(x, y0, x + w - 1, y1, DARKWOOD[2]); s.rect(x, y0, x, y1, DARKWOOD[4]); s.rect(x + 1, y0, x + 1, y1, DARKWOOD[3])
    s.rect(x + w - 1, y0, x + w - 1, y1, DARKWOOD[1])
    bevel(s, x - 1, y0, x + w, y0 + 3, DARKWOOD, True); bevel(s, x - 1, y1 - 3, x + w, y1, DARKWOOD, True)

def lantern(s, x, y):
    s.rect(x + 3, y - 3, x + 4, y, METAL[1])
    outline_box(s, x, y, x + 7, y + 10, METAL[0])
    bevel(s, x, y, x + 7, y + 10, METAL, True)
    s.rect(x + 2, y + 2, x + 5, y + 8, GLASS[3]); s.rect(x + 2, y + 2, x + 3, y + 4, GLASS[4]); s.rect(x + 5, y + 5, x + 5, y + 8, GLASS[2])
    s.rect(x - 1, y - 1, x + 8, y, METAL[3])

def barrel(s, x, y):
    tex(s, WOOD, P([(x + 3, y), (x + 13, y), (x + 15, y + 3), (x + 15, y + 17), (x + 13, y + 20), (x + 3, y + 20), (x, y + 17), (x, y + 3)]), pat_boards2(4), k=4)
    for yy in (y + 5, y + 15):
        s.rect(x + 1, yy, x + 14, yy, METAL[1]); s.rect(x + 1, yy - 1, x + 14, yy - 1, METAL[3])
    tex(s, WOOD, P([(x + 3, y - 4), (x + 13, y - 4), (x + 15, y), (x + 1, y)]), pat_flat(3), k=1)
    s.rect(x + 4, y - 3, x + 12, y - 3, WOOD[4])

def crate(s, x, y, w=16):
    tex(s, WOOD, R(x, y, x + w, y + w - 3), pat_planks2(4), k=3)
    tex(s, WOOD, R(x, y - 6, x + w, y - 1), pat_flat(3), k=1)
    s.rect(x + 1, y - 6, x + w - 1, y - 6, WOOD[4])
    for i in range(1, w):
        s.px([(x + i, y + (i * (w - 4)) // w)], WOOD[1])

def planter(s, x, y, w=20, rnd=None):
    rnd = rnd or random.Random(x)
    tex(s, WOOD, R(x, y, x + w, y + 8), pat_planks2(4), k=2)
    s.rect(x, y, x + w, y, WOOD[4])
    tex(s, LEAF, P([(x + 1, y), (x + 3, y - 7), (x + w // 2, y - 9), (x + w - 3, y - 7), (x + w - 1, y)]), pat_flat(2), k=3)
    for i in range(x + 3, x + w - 2, 3):
        c = rnd.choice(FLOWERS); yy = y - 7 + rnd.randint(0, 4)
        s.px([(i, yy), (i + 1, yy), (i, yy + 1)], c); s.px([(i, yy)], (255, 255, 240))

def smoke(s, x, y):
    B2.smoke(s, x, y)

# ------------------------------------------------------------------ roof with thickness
def roof(s, Lo, Ro, Lc, Rc, y0, RT, yE, ramp, tile=(10, 7), seed=0):
    ps = lambda sd: pat_shingles2(tile[0] + 2, tile[1] + 1, sd)
    # west hip (lit), east hip (shade), top plane (seen from above, brightest)
    tex(s, ramp, P([(Lc, y0), (Lc, yE), (Lo, yE), (Lo, y0 + (Lc - Lo))]), ps(seed + 2), bias=1, k=3)
    tex(s, ramp, P([(Rc, y0), (Rc, yE), (Ro, yE), (Ro, y0 + (Ro - Rc))]), ps(seed + 3), bias=-1, k=3)
    tex(s, ramp, R(Lc, y0, Rc, y0 + RT), ps(seed), k=3)
    # overall light falloff: brighter at the ridge, darker toward the eaves
    roofm = s.mask(P([(Lo, y0 + (Lc - Lo)), (Lc, y0), (Rc, y0), (Ro, y0 + (Ro - Rc)), (Ro, yE), (Lo, yE)])) & (s.a[..., 3] > 0)
    for yy in range(y0, yE + 1):
        t = (yy - y0) / max(1, yE - y0)
        f = round((1.06 - 0.24 * t) * 10) / 10
        row = roofm.copy(); row[:yy] = False; row[yy + 1:] = False
        if f != 1.0:
            a = s.a[row, :3].astype(float) * f
            s.a[row, :3] = np.clip(a, 0, 255).astype(np.uint8)
    # hip ridges: raised caps (lit on the west hip, shaded on the east)
    for i in range(Lc - Lo):
        s.px([(Lc - i, y0 + i), (Lc - i - 1, y0 + i)], ramp[4]); s.px([(Lc - i, y0 + i + 1)], ramp[2])
    for i in range(Ro - Rc):
        s.px([(Rc + i, y0 + i), (Rc + i + 1, y0 + i)], ramp[2]); s.px([(Rc + i, y0 + i + 1)], ramp[0])
    # ridge cap along the top
    bevel(s, Lc - 1, y0 - 2, Rc + 1, y0 + 1, ramp, True)
    for x in range(Lc + 2, Rc - 1, 6):
        s.px([(x, y0 - 1)], ramp[1])
    # moss in the shadowed tile gaps
    rnd = random.Random(seed)
    for _ in range((Rc - Lc) // 6):
        x = rnd.randint(Lo + 4, Ro - 4); y = rnd.randint(y0 + 6, yE - 4)
        if s.a[y, x, 3] and tuple(s.a[y, x, :3]) == tuple(ramp[1]):
            s.px([(x, y), (x + 1, y), (x, y + 1)], (92, 140, 60)); s.px([(x + 1, y - 1)], (140, 184, 84))

def eave(s, x0, x1, y, ramp, thick=4, under=6):
    """Fascia board with visible thickness, shingle butt-ends above it, shadow below."""
    for x in range(x0, x1 + 1, 5):                                     # shingle ends poking over the edge
        s.rect(x, y - 2, x + 3, y - 1, ramp[3]); s.rect(x + 4, y - 2, x + 4, y - 1, ramp[0])
    outline_box(s, x0, y, x1, y + thick, DARKWOOD[0])
    bevel(s, x0, y, x1, y + thick, DARKWOOD, True)
    shade_band(s, x0 + 1, x1 - 1, y + thick + 2, under, 0.42)

# ------------------------------------------------------------------ the cottage
def cottage(w=192, wall=WALL_SAGE, wall_pat='boards', roof_ramp=ROOF_RED, shut=SHUT_GREEN, porch=True,
            chimney='right', big_chimney=False, upper_windows=2, seed=0, extras=None, tile=(10, 7), dress_kw=None):
    rnd = random.Random(seed)
    top_pad = 30
    RT, UH, F, FD = 36, 30, 46, 6
    PD = 22 if porch else 6
    H = top_pad + RT + UH + 5 + F + FD + PD + 12
    s = Spr(w, H)
    cx = w // 2; cw = int(w * 0.54)
    Lc, Rc = cx - cw // 2, cx + cw // 2
    y0 = top_pad; yE = y0 + RT + UH
    Lo, Ro = 3, w - 4
    wp = {'boards': pat_boards2(7, seed), 'logs': pat_logs2(7), 'stone': pat_stones2(seed), 'cream': pat_boards2(8, seed)}[wall_pat]

    # chimney (behind the roof), with a cap that has a top face
    if chimney:
        chx = Rc - 30 if chimney == 'right' else Lc + 10
        cw_ = 18 if big_chimney else 13
        tex(s, STONE, R(chx, y0 - 18, chx + cw_, y0 + 16), pat_stones2(seed + 1), k=3)
        darken(s, s.mask(R(chx + cw_ - 3, y0 - 18, chx + cw_, y0 + 16)) & (s.a[..., 3] > 0), 0.75)
        bevel(s, chx - 2, y0 - 23, chx + cw_ + 2, y0 - 18, STONE, True)
        outline_box(s, chx - 2, y0 - 23, chx + cw_ + 2, y0 - 18, STONE[0])
        s.rect(chx + 2, y0 - 22, chx + cw_ - 2, y0 - 20, (30, 24, 30))
        smoke(s, chx + cw_ // 2, y0 - 28)

    roof(s, Lo, Ro, Lc, Rc, y0, RT, yE, roof_ramp, tile, seed)
    # the gable wall under the roof top, set back: the roof top's front edge has thickness and shade
    _m = tex(s, wall, R(Lc + 4, y0 + RT + 1, Rc - 4, yE), wp, k=2)
    jitter(s, _m, {'boards': cell_cols(7), 'logs': cell_rows(7), 'stone': cell_shingle(10, 7), 'cream': cell_cols(8)}[wall_pat], 8, seed + 1)
    eave(s, Lc, Rc, y0 + RT - 3, roof_ramp, thick=3, under=5)
    if upper_windows == 1:
        window(s, cx - 10, y0 + RT + 10, 20, 13, None, box=False, rnd=rnd)
    elif upper_windows >= 2:
        for wx in (cx - 28, cx + 8):
            window(s, wx, y0 + RT + 10, 20, 13, None, box=False, rnd=rnd)
    # main eave across the full width
    eave(s, Lo - 2, Ro + 2, yE, roof_ramp, thick=4, under=0)
    # ground floor wall
    gy0 = yE + 5; gy1 = gy0 + F
    _m = tex(s, wall, R(Lo + 2, gy0, Ro - 2, gy1), wp, k=3)
    jitter(s, _m, {'boards': cell_cols(7), 'logs': cell_rows(7), 'stone': cell_shingle(10, 7), 'cream': cell_cols(8)}[wall_pat], 8, seed)
    # corner boards
    for x in (Lo + 1, Ro - 6):
        bevel(s, x, gy0, x + 5, gy1, DARKWOOD, True); outline_box(s, x, gy0, x + 5, gy1, DARKWOOD[0])
    # foundation with a top ledge
    tex(s, STONE, R(Lo, gy1 + 1, Ro, gy1 + FD), pat_stones2(seed + 4), k=2)
    s.rect(Lo, gy1 + 1, Ro, gy1 + 1, STONE[4])
    # wall darkens toward the ground (ambient occlusion), and is in porch-roof shade at the top
    shade_band(s, Lo + 2, Ro - 2, gy0, 10 if porch else 7, 0.45)
    for i in range(5):
        m = np.zeros((s.h, s.w), bool); m[gy1 - i, Lo + 7:Ro - 6] = True
        darken(s, m & (s.a[..., 3] > 0), 0.8 + i * 0.04)
    dw = 20
    door(s, cx - dw // 2, gy1, dw, 34)
    for wx in (Lo + 22, Ro - 22 - 24):
        window(s, wx, gy0 + 12, 24, 18, shut, box=True, rnd=rnd)

    if porch:
        py0 = gy1 + FD + 1
        # deck seen from above
        tex(s, WOOD, R(Lo - 2, py0, Ro + 2, py0 + PD - 7), pat_planks2(5, seed), k=2)
        s.rect(Lo - 2, py0, Ro + 2, py0 + 1, WOOD[1])                                     # shade where deck meets wall
        # deck front face (its thickness) and joists
        bevel(s, Lo - 2, py0 + PD - 6, Ro + 2, py0 + PD - 1, DARKWOOD, True)
        outline_box(s, Lo - 2, py0 + PD - 6, Ro + 2, py0 + PD - 1, DARKWOOD[0])
        for x in range(Lo + 4, Ro, 14):
            s.rect(x, py0 + PD - 5, x, py0 + PD - 2, DARKWOOD[1])
        # steps: tread (lit top) + riser (dark front), two of them
        for i, (dx, dy) in enumerate(((14, 0), (17, 5))):
            bevel(s, cx - dx, py0 + PD - 6 + dy, cx + dx, py0 + PD - 4 + dy, WOOD, True)
            s.rect(cx - dx, py0 + PD - 3 + dy, cx + dx, py0 + PD - 1 + dy, WOOD[1])
            outline_box(s, cx - dx, py0 + PD - 6 + dy, cx + dx, py0 + PD - 1 + dy, DARKWOOD[0])
        # posts up to the eave, with a shadow each casts on the wall
        for px in (Lo + 2, cx - dw // 2 - 12, cx + dw // 2 + 8, Ro - 7):
            darken(s, s.mask(R(px + 5, gy0 + 2, px + 7, gy1)) & (s.a[..., 3] > 0), 0.72)
            post(s, px, gy0 - 1, py0 + PD - 7)
        # railings with balusters
        for x0_, x1_ in ((Lo + 7, cx - dw // 2 - 13), (cx + dw // 2 + 13, Ro - 8)):
            bevel(s, x0_, py0 - 9, x1_, py0 - 7, WOOD, True); outline_box(s, x0_, py0 - 9, x1_, py0 - 7, DARKWOOD[0])
            for xx in range(x0_ + 3, x1_ - 1, 5):
                s.rect(xx, py0 - 6, xx + 1, py0 + 3, WOOD[2]); s.rect(xx + 1, py0 - 6, xx + 1, py0 + 3, WOOD[1])
                s.rect(xx - 1, py0 - 6, xx + 2, py0 - 6, DARKWOOD[0])
        lantern(s, cx - dw // 2 - 22, gy1 - 30); lantern(s, cx + dw // 2 + 15, gy1 - 30)
        base_y = py0 + PD + 4
    else:
        for i, (dx, dy) in enumerate(((13, 0), (16, 4))):
            bevel(s, cx - dx, gy1 + FD + 1 + dy, cx + dx, gy1 + FD + 3 + dy, STONE, True)
            outline_box(s, cx - dx, gy1 + FD + 1 + dy, cx + dx, gy1 + FD + 3 + dy, STONE[0])
        base_y = gy1 + FD + 8
    geom = dict(s=s, w=w, H=H, cx=cx, Lc=Lc, Rc=Rc, Lo=Lo, Ro=Ro, y0=y0, yE=yE, gy0=gy0, gy1=gy1, base_y=base_y, rnd=rnd, dw=dw)
    if extras:
        extras(geom)
    if dress_kw is not None:
        dress(geom, **dress_kw)
    return s.image(), geom

# ------------------------------------------------------------------ owners
def wren_house():
    def ex(g):
        s = g['s']; cx = g['cx']
        for x, y in ((cx - 42, g['gy0'] + 8), (cx + 30, g['gy0'] + 6), (cx + 30, g['gy0'] + 20)):   # pinned maps
            bevel(s, x, y, x + 10, y + 8, CLOTH_CREAM, True)
            s.px([(x + 2, y + 3), (x + 3, y + 4), (x + 5, y + 3), (x + 6, y + 5), (x + 8, y + 4)], (130, 96, 60))
            s.px([(x + 5, y)], (220, 60, 60))
        # coiled rope and boots on the porch, a spyglass on a tripod
        rx, ry = g['Ro'] - 28, g['base_y'] - 26
        for k in range(4):
            s.rect(rx + k, ry + k * 2, rx + 14 - k, ry + k * 2 + 1, (206, 176, 120) if k % 2 == 0 else (170, 136, 88))
        for bx in (g['Lo'] + 14, g['Lo'] + 20):
            bevel(s, bx, g['base_y'] - 24, bx + 4, g['base_y'] - 18, DARKWOOD, True)
        tx = g['Ro'] - 8
        for d in (-4, 0, 4):
            s.px([(tx + d * j // 8, g['base_y'] - 2 - j) for j in range(10)], DARKWOOD[2])
        bevel(s, tx - 6, g['base_y'] - 16, tx + 6, g['base_y'] - 13, METAL, True)
        planter(s, g['Lo'] + 2, g['base_y'] - 4, 22, g['rnd'])
        for hx in (g['Lo'] + 10, g['Ro'] - 20):
            hanging_basket(s, hx, g['gy0'] + 1, int(hx))
        bench(s, g['Lo'] + 30, g['gy1'] + 14)
    return cottage(192, WALL_BLUE, 'boards', ROOF_RED, SHUT_RED, porch=True, chimney='left', seed=11, extras=ex, dress_kw=dict(ivy_side='right', seed=11), dormers=2)

def okko_house():
    def ex(g):
        s = g['s']
        for row, n in ((0, 5), (1, 4), (2, 3)):
            for i in range(n):
                x = g['Ro'] - 58 + i * 11 + row * 5; y = g['base_y'] - 16 - row * 10
                tex(s, LOGS, P([(x + 3, y), (x + 8, y), (x + 11, y + 3), (x + 11, y + 8), (x + 8, y + 11), (x + 3, y + 11), (x, y + 8), (x, y + 3)]), pat_flat(3), k=3)
                s.px([(x + 4, y + 4), (x + 6, y + 4), (x + 4, y + 6), (x + 6, y + 6), (x + 5, y + 5)], LOGS[1]); s.px([(x + 3, y + 2)], LOGS[4])
        x, y = g['Lo'] + 10, g['base_y'] - 18
        tex(s, LOGS, R(x, y, x + 18, y + 12), pat_logs2(6), k=3)
        bevel(s, x, y - 4, x + 18, y, (LOGS[0], (176, 128, 78), (214, 172, 110), (236, 204, 146), (252, 236, 190)), True)
        for j in (3, 7, 11):
            s.px([(x + j, y - 3), (x + j + 1, y - 2)], (176, 128, 78))
        s.rect(x + 9, y - 18, x + 10, y - 3, DARKWOOD[3]); s.rect(x + 10, y - 18, x + 10, y - 3, DARKWOOD[1])
        tex(s, METAL, P([(x + 3, y - 19), (x + 11, y - 19), (x + 11, y - 12), (x + 3, y - 15)]), pat_flat(3), k=2)
        for i in range(2):                                     # axe rack beside the door
            ax = g['cx'] + 26 + i * 12
            bevel(s, ax, g['gy0'] + 6, ax + 2, g['gy0'] + 28, DARKWOOD, True)
            tex(s, METAL, P([(ax - 6, g['gy0'] + 6), (ax, g['gy0'] + 6), (ax, g['gy0'] + 14), (ax - 6, g['gy0'] + 11)]), pat_flat(3), k=2)
        bevel(s, g['cx'] + 20, g['gy0'] + 4, g['cx'] + 44, g['gy0'] + 6, DARKWOOD, True)
    return cottage(192, LOGS, 'logs', ROOF_MOSS, SHUT_GREEN, porch=False, chimney='right', big_chimney=True, seed=12, extras=ex, dress_kw=dict(ivy_side=None, side_bushes=False, mail=True, seed=12), wing='left')

def faceted_rock(s, shape, ramp, seed=0, cw=16, ch=11):
    """A boulder of facets (30 Nov): the shape split into stones with straight and 45-degree edges, each lit from the
    top left, a dark crevice round each, a lit rim on the next one, and the whole outlined in the darkest colour."""
    m = s.mask(shape)
    ys, xs = np.nonzero(m)
    if not len(ys):
        return
    rng = np.random.default_rng(seed)
    y0, y1, x0, x1 = ys.min(), ys.max(), xs.min(), xs.max()
    pts = [(y + rng.integers(-3, 4), x + (i % 2) * cw // 2 + rng.integers(-4, 5), rng.integers(cw - 3, cw + 5), rng.integers(ch - 2, ch + 3))
           for i, y in enumerate(range(y0 - ch, y1 + ch, ch)) for x in range(x0 - cw, x1 + cw, cw)]
    best = np.full(m.shape, 1e9); cid = np.zeros(m.shape, int); lit = np.zeros(m.shape)
    yy, xx = np.mgrid[0:m.shape[0], 0:m.shape[1]]
    for i, (py, px, w, h) in enumerate(pts):
        ax = np.abs(xx - px) / (w / 2.0); ay = np.abs(yy - py) / (h / 2.0)
        d = np.maximum(np.maximum(ax, ay), (ax + ay) * 0.72)
        sel = (d < best) & m
        best[sel] = d[sel]; cid[sel] = i
        lit[sel] = (-(xx[sel] - px) / (w / 2.0) * 0.45 - (yy[sel] - py) / (h / 2.0) * 0.75)
    # the whole boulder is lit from the top left too
    glob = -((xx - x0) / max(1, x1 - x0) - 0.5) * 0.8 - ((yy - y0) / max(1, y1 - y0) - 0.5) * 1.2
    tone = 2.6 + lit * 1.2 + glob + rng.uniform(-0.5, 0.5, size=len(pts) + 1)[cid]
    t = np.clip(np.round(tone), 1, len(ramp) - 1).astype(int)
    crev = m & ((cid != np.roll(cid, -1, 1)) | (cid != np.roll(cid, -1, 0)))
    rim = m & ~crev & (np.roll(crev, 1, 0) | np.roll(crev, 1, 1))
    t[rim] = np.minimum(t[rim] + 1, len(ramp) - 1)
    t[crev] = 0
    col = np.array(ramp)[t]
    s.a[m, :3] = col[m]; s.a[m, 3] = 255
    ring = m & ~(np.roll(m, 1, 0) & np.roll(m, -1, 0) & np.roll(m, 1, 1) & np.roll(m, -1, 1))
    s.a[ring, :3] = ramp[0]


def garo_house():
    def ex(g):
        s = g['s']
        for x in (g['Lo'] + 24, g['Ro'] - 40):
            for j, hh in enumerate((9, 13, 8)):
                xx = x + j * 4; base = g['gy0'] + 30
                tex(s, CRYS, P([(xx, base), (xx, base - hh + 2), (xx + 1, base - hh), (xx + 3, base - hh + 2), (xx + 3, base)]), pat_flat(2), k=1)
                s.px([(xx + 1, base - hh + 2 + y) for y in range(hh // 2)], CRYS[4])
        cx, ty = g['cx'], g['gy0'] + 3
        for d in (-1, 1):                                     # horns over the door
            s.px([(cx + d * k, ty + 3 - k // 3) for k in range(4, 15)], (240, 230, 206))
            s.px([(cx + d * k, ty + 4 - k // 3) for k in range(4, 15)], (176, 160, 136))
            s.px([(cx + d * 10, ty - 1), (cx + d * 12, ty - 2), (cx + d * 13, ty - 3)], (240, 230, 206))
        sx = g['cx'] + 18
        bevel(s, sx, g['gy1'] - 40, sx + 2, g['gy1'], DARKWOOD, True)
        tex(s, CRYS, P([(sx - 2, g['gy1'] - 40), (sx + 1, g['gy1'] - 47), (sx + 4, g['gy1'] - 40)]), pat_flat(3), k=1)
        by = g['gy1'] + 6
        BOULDER = [(32, 28, 44), (62, 56, 70), (92, 86, 98), (124, 118, 126), (160, 154, 156), (200, 194, 188)]
        faceted_rock(s, P([(0, by), (0, by - 40), (12, by - 58), (38, by - 64), (52, by - 50), (56, by)]), BOULDER, seed=5)
        tex(s, ROOF_TURF, P([(12, by - 58), (18, by - 64), (36, by - 66), (46, by - 60), (40, by - 57)]), pat_flat(2), k=2)
        for i in range(8):                                    # a few blades over the turf's edge
            s.px([(14 + i * 4, by - 57), (14 + i * 4, by - 56 + (i % 2))], ROOF_TURF[1])
    return cottage(186, STONE, 'stone', ROOF_TURF, SHUT_BLUE, porch=False, chimney='right', upper_windows=1, seed=13, extras=ex, tile=(8, 6), dress_kw=dict(ivy_side='right', side_bushes=False, mail=False, seed=13))

def bow_house():
    cab, g = cottage(150, WALL_SAGE, 'boards', ROOF_TEAL, SHUT_BLUE, porch=True, chimney='right', upper_windows=1, seed=15, dress_kw=dict(ivy_side=None, side_bushes=True, mail=True, seed=15))
    w = 250; s = Spr(w, cab.height)
    a = np.array(cab); ox = w - cab.width
    s.a[:, ox:][a[..., 3] > 0] = a[a[..., 3] > 0]
    gy1 = g['gy1']
    # the bow, nose west: deck plane from above, south hull face, keel shadow, 45-degree nose
    tex(s, HULL_CREAM, P([(6, gy1 - 18), (34, gy1 - 60), (ox + 6, gy1 - 68), (ox + 6, gy1 + 6), (30, gy1 + 6)]), pat_metal(18, 10), k=5)
    tex(s, HULL_CREAM, P([(34, gy1 - 60), (ox + 6, gy1 - 68), (ox + 6, gy1 - 52), (44, gy1 - 44), (20, gy1 - 40)]), pat_metal(18, 7), bias=1, k=2)
    tex(s, (GLASS[0], (34, 50, 80), (54, 78, 118), (92, 126, 168), (196, 220, 244)), P([(24, gy1 - 40), (40, gy1 - 52), (ox - 6, gy1 - 58), (ox - 6, gy1 - 48), (42, gy1 - 40)]), pat_flat(2), k=2)
    s.px([(44 + i, gy1 - 50 - i // 9) for i in range(0, ox - 54, 2)], (196, 220, 244))
    for xx in range(48, ox - 6, 16):
        s.rect(xx, gy1 - 51 - (xx - 48) // 9, xx + 1, gy1 - 41, HULL_CREAM[1])
    shade_band(s, 8, ox + 4, gy1 - 6, 10, 0.55)
    for x in range(38, ox, 15):
        s.rect(x, gy1 - 32, x, gy1 - 22, (176, 100, 58)); s.px([(x, gy1 - 21)], (140, 80, 50))
    bevel(s, 50, gy1 - 30, 66, gy1 - 20, HULL_CREAM, False)
    for yy in range(gy1 - 28, gy1 - 21, 2):
        s.rect(52, yy, 64, yy, HULL_CREAM[0])
    # drying nets, rods, training dummy
    rx = 8
    post(s, rx, gy1 + 6, gy1 + 32, 3); post(s, rx + 44, gy1 + 6, gy1 + 32, 3)
    bevel(s, rx, gy1 + 5, rx + 47, gy1 + 7, DARKWOOD, True)
    for yy in range(gy1 + 9, gy1 + 28, 3):
        for xx in range(rx + 4, rx + 44, 3):
            s.px([(xx + (yy // 3) % 2, yy)], (210, 196, 150)); s.px([(xx + 1 + (yy // 3) % 2, yy + 1)], (150, 136, 100))
    for i in range(3):
        s.px([(ox - 10 + i * 4 + j // 9, gy1 - 6 - j) for j in range(0, 34)], DARKWOOD[3 if i == 0 else 2])
    STRAW = (CLOTH_CREAM[0], (170, 140, 64), (208, 178, 92), (232, 206, 130), (250, 236, 180))
    dx, dy = 74, gy1 + 12
    bevel(s, dx + 8, dy + 4, dx + 10, dy + 28, DARKWOOD, True)
    tex(s, STRAW, R(dx + 1, dy + 8, dx + 17, dy + 21), B2.pat_boards(3), k=3)
    tex(s, STRAW, P([(dx + 4, dy - 4), (dx + 14, dy - 4), (dx + 15, dy + 6), (dx + 3, dy + 6)]), pat_flat(3), k=2)
    bevel(s, dx - 3, dy + 11, dx + 21, dy + 13, DARKWOOD, True)
    s.px([(dx + 6, dy), (dx + 11, dy)], DARKWOOD[0])
    return s.image()

def ilvessa_hull():
    w = 220; s = Spr(w, 190)
    rnd = random.Random(14)
    x0, x1 = 8, w - 9
    top0, top1, ch1, f1, c = 34, 76, 92, 146, 18
    tex(s, METAL, P([(x0 + c, top0), (x1 - c, top0), (x1, top0 + c), (x1, f1 - c), (x1 - c, f1), (x0 + c, f1), (x0, f1 - c), (x0, top0 + c)]), pat_flat(1), k=3)
    tex(s, METAL, R(x0 + c, top0, x1 - c, top1), pat_metal(22, 9), bias=1, k=3)
    tex(s, METAL, P([(x0 + c, top1), (x1 - c, top1), (x1 - c + 8, ch1), (x0 + c - 8, ch1)]), pat_metal(22, 6), bias=0, k=2)
    tex(s, METAL, R(x0 + c - 8, ch1, x1 - c + 8, f1), pat_metal(22, 11), bias=0, k=4)
    tex(s, METAL, P([(x1 - c, top0), (x1, top0 + c), (x1, f1 - c), (x1 - c, f1), (x1 - c + 8, f1), (x1 - c + 8, ch1), (x1 - c, top1)]), pat_metal(10, 9), bias=-1, k=3)
    tex(s, METAL, P([(x0 + c, top0), (x0, top0 + c), (x0, f1 - c), (x0 + c, f1), (x0 + c - 8, f1), (x0 + c - 8, ch1), (x0 + c, top1)]), pat_metal(10, 9), bias=1, k=3)
    s.rect(x0 + c, top0, x1 - c, top0, METAL[4])
    shade_band(s, x0 + c - 8, x1 - c + 8, ch1 + 1, 6, 0.6)
    for x in range(x0 + c + 4, x1 - c - 4, 5):
        if rnd.random() < 0.45:
            s.px([(x, top0 + 1), (x + 1, top0 + 1), (x + 1, top0 + 2), (x, top0 + 2)], LEAF[2]); s.px([(x, top0 + 1)], LEAF[4])
    bevel(s, x1 - c - 56, top0 + 8, x1 - c - 14, top1 - 8, SHUT_BLUE, True)
    for xx in range(x1 - c - 54, x1 - c - 15, 7):
        s.rect(xx, top0 + 9, xx, top1 - 9, SHUT_BLUE[0])
    s.rect(x0 + c - 8, ch1 + 6, x1 - c + 8, ch1 + 8, (200, 154, 72)); s.rect(x0 + c - 8, ch1 + 6, x1 - c + 8, ch1 + 6, (236, 196, 110))
    bevel(s, x0 + c + 16, top0 - 18, x0 + c + 24, top0 + 4, METAL, True)
    smoke(s, x0 + c + 20, top0 - 24)
    for wx in (x0 + c + 2, x1 - c - 30):
        window(s, wx, ch1 + 16, 24, 18, SHUT_BLUE, box=True, rnd=rnd)
    door(s, w // 2 - 10, f1, 20, 34, METAL, glass=True)
    py0 = f1 + 2
    tex(s, WOOD, R(w // 2 - 58, py0, w // 2 + 58, py0 + 14), pat_planks2(5, 14), k=2)
    bevel(s, w // 2 - 58, py0 + 15, w // 2 + 58, py0 + 19, DARKWOOD, True)
    for dxs, dy in ((14, 20), (17, 25)):
        bevel(s, w // 2 - dxs, py0 + dy, w // 2 + dxs, py0 + dy + 2, WOOD, True); s.rect(w // 2 - dxs, py0 + dy + 3, w // 2 + dxs, py0 + dy + 4, WOOD[1])
    tex(s, CLOTH_TEAL, R(w // 2 - 64, ch1 + 10, w // 2 + 64, ch1 + 17), B2.pat_boards(8), k=2)
    for x in range(w // 2 - 64, w // 2 + 64, 8):
        s.px([(x + 4, ch1 + 18), (x + 3, ch1 + 18), (x + 5, ch1 + 18)], CLOTH_TEAL[1])
    shade_band(s, w // 2 - 62, w // 2 + 62, ch1 + 19, 8, 0.5)
    for px in (w // 2 - 58, w // 2 + 53):
        post(s, px, ch1 + 10, py0 + 14)
    for i, fx in enumerate(range(w // 2 - 54, w // 2 + 54, 12)):
        col = (CLOTH_RED, CLOTH_TEAL, CLOTH_CREAM)[i % 3]
        tex(s, col, P([(fx, ch1 + 21), (fx + 8, ch1 + 21), (fx + 4, ch1 + 28)]), pat_flat(3), k=2)
    lantern(s, w // 2 - 36, f1 - 30); lantern(s, w // 2 + 28, f1 - 30)
    planter(s, x0 + 8, py0 + 14, 26, rnd); planter(s, x1 - 34, py0 + 14, 26, rnd)
    barrel(s, x0 + 38, py0 + 2)
    return s.image()

def stream_bar():
    w = 128; s = Spr(w, 138)
    rnd = random.Random(16)
    tex(s, WALL_SAGE, R(10, 52, w - 11, 112), pat_boards2(7, 16), k=3)
    shade_band(s, 10, w - 11, 52, 14, 0.4)
    for yy in (70, 86):
        bevel(s, 14, yy, w - 15, yy + 2, WOOD, True)
        for xx in range(16, w - 18, 6):
            c = rnd.choice([(80, 150, 176), (214, 120, 60), (232, 210, 120), (150, 90, 150), (120, 176, 80)])
            s.rect(xx, yy - 8, xx + 3, yy - 1, c); s.rect(xx + 3, yy - 8, xx + 3, yy - 1, tuple(int(v * 0.7) for v in c)); s.px([(xx, yy - 8)], (255, 255, 240))
            s.rect(xx + 1, yy - 10, xx + 2, yy - 9, (90, 70, 60))
    roof(s, 2, w - 3, 20, w - 21, 18, 18, 52, ROOF_TEAL, (10, 7), 16)
    tex(s, WALL_SAGE, R(24, 37, w - 25, 52), pat_boards2(7, 6), k=2)
    eave(s, 20, w - 21, 34, ROOF_TEAL, 3, 5)
    eave(s, 0, w - 1, 52, ROOF_TEAL, 4, 0)
    for px in (5, w - 10):
        post(s, px, 57, 122)
    tex(s, WOOD, R(8, 104, w - 9, 122), pat_planks2(5, 3), k=3)
    bevel(s, 5, 99, w - 6, 104, WOOD, True); outline_box(s, 5, 99, w - 6, 104, DARKWOOD[0])
    for i, mx in enumerate((30, 62, 92)):
        bevel(s, mx, 95, mx + 6, 98, CLOTH_CREAM if i != 1 else METAL, True)
    for sx in range(18, w - 18, 24):
        bevel(s, sx, 126, sx + 11, 129, WOOD, True); s.rect(sx + 4, 130, sx + 7, 137, DARKWOOD[2]); s.rect(sx + 7, 130, sx + 7, 137, DARKWOOD[1])
    bevel(s, w // 2 - 22, 2, w // 2 + 22, 18, WOOD, True); outline_box(s, w // 2 - 22, 2, w // 2 + 22, 18, DARKWOOD[0])
    tex(s, CLOTH_TEAL, P([(w // 2 - 14, 10), (w // 2 - 6, 6), (w // 2 + 8, 6), (w // 2 + 13, 10), (w // 2 + 8, 14), (w // 2 - 6, 14)]), pat_flat(3), k=2)
    tex(s, CLOTH_TEAL, P([(w // 2 + 13, 10), (w // 2 + 18, 6), (w // 2 + 18, 14)]), pat_flat(2), k=1)
    s.px([(w // 2 - 9, 9)], (255, 255, 255))
    lantern(s, 14, 60); lantern(s, w - 22, 60)
    barrel(s, w - 30, 78)
    return s.image()

def corvin_stall():
    loft, g = cottage(130, WALL_CREAM, 'cream', ROOF_SLATE, SHUT_RED, porch=False, chimney='left', upper_windows=1, seed=17, dress_kw=dict(ivy_side='left', side_bushes=False, mail=False, path=False, seed=17))
    w = 150; H = loft.height + 14
    s = Spr(w, H)
    a = np.array(loft); ox = 10
    s.a[:loft.height, ox:ox + loft.width][a[..., 3] > 0] = a[a[..., 3] > 0]
    rnd = random.Random(17)
    cy0 = g['gy1'] - 22
    tex(s, WOOD, R(5, cy0 + 22, w - 6, H - 2), pat_planks2(5, 5), k=3)
    bevel(s, 2, cy0 + 16, w - 3, cy0 + 21, WOOD, True); outline_box(s, 2, cy0 + 16, w - 3, cy0 + 21, DARKWOOD[0])
    for i, x in enumerate(range(10, w - 16, 15)):
        k = i % 4
        if k == 0:
            tex(s, CRYS, P([(x, cy0 + 16), (x, cy0 + 8), (x + 3, cy0 + 4), (x + 6, cy0 + 8), (x + 6, cy0 + 16)]), pat_flat(2), k=2)
            s.px([(x + 2, cy0 + 7), (x + 2, cy0 + 8), (x + 2, cy0 + 9)], CRYS[4])
        elif k == 1:
            planter(s, x - 2, cy0 + 15, 12, rnd)
        elif k == 2:
            bevel(s, x, cy0 + 6, x + 10, cy0 + 15, CLOTH_CREAM, True); s.px([(x + 3, cy0 + 9), (x + 6, cy0 + 10), (x + 4, cy0 + 12)], FLOWERS[rnd.randrange(5)])
        else:
            lantern(s, x, cy0 + 4)
    for px in (3, w - 8):
        post(s, px, cy0 - 40, H - 2)
    stripes = (CLOTH_RED, CLOTH_CREAM)
    aw = Spr(w, H)
    for i, x in enumerate(range(0, w, 10)):
        tex(aw, stripes[i % 2], R(x, cy0 - 46, x + 9, cy0 - 26), pat_flat(3 if i % 2 else 2), k=3, line=False)
    m = aw.mask(P([(0, cy0 - 26), (8, cy0 - 46), (w - 9, cy0 - 46), (w - 1, cy0 - 26)]))
    s.a[m] = aw.a[m]
    s.rect(8, cy0 - 46, w - 9, cy0 - 46, CLOTH_CREAM[4])
    for i, x in enumerate(range(0, w - 6, 10)):
        tex(s, stripes[i % 2], P([(x, cy0 - 26), (x + 10, cy0 - 26), (x + 5, cy0 - 20)]), pat_flat(2), k=2)
    shade_band(s, 6, w - 7, cy0 - 19, 12, 0.5)
    return s.image()

def saw_shed():
    w = 186; s = Spr(w, 140)
    rnd = random.Random(18)
    FLOOR = (DARKWOOD[0], (120, 96, 70), (150, 122, 92), (176, 148, 112), (206, 180, 140))
    tex(s, FLOOR, R(8, 96, w - 9, 132), pat_flat(2), k=3)
    shade_band(s, 8, w - 9, 96, 16, 0.45)
    for base_x in (14, w - 68):
        for row, n in ((0, 5), (1, 4), (2, 3)):
            for i in range(n):
                x = base_x + i * 11 + row * 5; y = 108 - row * 10
                tex(s, LOGS, P([(x + 3, y), (x + 8, y), (x + 11, y + 3), (x + 11, y + 8), (x + 8, y + 11), (x + 3, y + 11), (x, y + 8), (x, y + 3)]), pat_flat(3), k=3)
                s.px([(x + 4, y + 4), (x + 6, y + 4), (x + 5, y + 5), (x + 4, y + 6), (x + 6, y + 6)], LOGS[1]); s.px([(x + 3, y + 2)], LOGS[4])
    cx = w // 2
    for x in (cx - 22, cx + 16):
        s.px([(x - j // 3, 112 + j) for j in range(14)], DARKWOOD[2]); s.px([(x + 4 + j // 3, 112 + j) for j in range(14)], DARKWOOD[1])
    tex(s, LOGS, R(cx - 30, 102, cx + 28, 112), pat_logs2(5), k=3)
    tex(s, (LOGS[0], (176, 128, 78), (214, 172, 110), (236, 204, 146), (252, 236, 190)), P([(cx + 28, 102), (cx + 32, 105), (cx + 32, 109), (cx + 28, 112)]), pat_flat(3), k=1)
    bevel(s, cx - 46, 70, cx - 41, 122, METAL, True); bevel(s, cx - 46, 70, cx - 28, 75, METAL, True)
    s.rect(cx - 31, 75, cx - 31, 118, (226, 232, 238))
    for px in (5, cx - 3, w - 11):
        post(s, px, 56, 130, 6)
    roof(s, 1, w - 2, 12, w - 13, 12, 34, 60, ROOF_MOSS, (10, 7), 18)
    tex(s, LOGS, R(16, 47, w - 17, 60), pat_logs2(6), k=2)
    eave(s, 12, w - 13, 43, ROOF_MOSS, 3, 5)
    eave(s, 0, w - 1, 60, ROOF_MOSS, 4, 0)
    bevel(s, cx - 20, 0, cx + 20, 14, WOOD, True); outline_box(s, cx - 20, 0, cx + 20, 14, DARKWOOD[0])
    for d in (-1, 1):
        s.px([(cx + d * j, 3 + j) for j in range(-1, 9)], DARKWOOD[3]); s.px([(cx + d * 8, 10), (cx + d * 7, 10)], METAL[3])
    return s.image()

# ====================================================================== pass 4: richness
# Per-tile / per-board colour variation, shaped shingle ends, leafy foliage, ivy, grime, garden dressing.
_tex_plain = tex

def jitter(s, m, cell, amp=9, seed=0):
    """Shift each tile/board a little warmer or cooler so no two read the same."""
    ys, xs = np.nonzero(m)
    if len(ys) == 0:
        return
    ids = cell(ys - ys.min(), xs - xs.min())
    h = (ids * 2654435761 + seed * 97) & 0xffff
    o = ((h % 7) - 3) * amp / 3.0
    warm = ((h >> 4) % 3) - 1
    rgb = s.a[ys, xs, :3].astype(float)
    rgb[:, 0] += o + warm * 4; rgb[:, 1] += o * 0.7; rgb[:, 2] += o * 0.4 - warm * 4
    keep = (s.a[ys, xs, 0] != 0) | True
    s.a[ys, xs, :3] = np.clip(rgb, 0, 255).astype(np.uint8)

def cell_shingle(tw, th):
    return lambda Y, X: (Y // th) * 1000 + (X + ((Y // th) % 2) * (tw // 2)) // tw
def cell_cols(bw):
    return lambda Y, X: X // bw
def cell_rows(lh):
    return lambda Y, X: Y // lh

def pat_shingles3(tw=12, th=8, seed=0):
    base = pat_shingles2(tw, th, seed)
    def f(Y, X):
        t = base(Y, X)
        row = Y // th; off = (row % 2) * (tw // 2)
        lx = (X + off) % tw; ly = Y % th
        # shaped tile ends: the bottom corners are cut, so each tile reads as a rounded slate
        t[(ly == th - 3) & ((lx == 1) | (lx == tw - 1))] = 1
        t[(ly == th - 4) & (lx == 1)] = 1
        t[(ly == th - 2) & ((lx <= 2) | (lx >= tw - 2))] = 0 + 1
        # a soft lit band one row under the top of each tile
        t[(ly == 2) & (lx > 2) & (lx < tw - 3)] = np.maximum(t[(ly == 2) & (lx > 2) & (lx < tw - 3)], 3)
        return t
    return f

_roof_plain = roof
def roof(s, Lo, Ro, Lc, Rc, y0, RT, yE, ramp, tile=(10, 7), seed=0):
    tw, th = tile[0] + 2, tile[1] + 1
    shapes = [P([(Lc, y0), (Lc, yE), (Lo, yE), (Lo, y0 + (Lc - Lo))]), P([(Rc, y0), (Rc, yE), (Ro, yE), (Ro, y0 + (Ro - Rc))]), R(Lc, y0, Rc, y0 + RT)]
    biases = [1, -1, 0]
    for i, (shp, b) in enumerate(zip(shapes, biases)):
        m = _tex_plain(s, ramp, shp, pat_shingles3(tw, th, seed + i), bias=b, k=3)
        jitter(s, m, cell_shingle(tw, th), 10, seed + i)
    roofm = s.mask(P([(Lo, y0 + (Lc - Lo)), (Lc, y0), (Rc, y0), (Ro, y0 + (Ro - Rc)), (Ro, yE), (Lo, yE)])) & (s.a[..., 3] > 0)
    for yy in range(y0, yE + 1):
        t = (yy - y0) / max(1, yE - y0)
        f = round((1.08 - 0.26 * t) * 12) / 12
        row = np.zeros_like(roofm); row[yy] = roofm[yy]
        a = s.a[row, :3].astype(float) * f
        s.a[row, :3] = np.clip(a, 0, 255).astype(np.uint8)
    for i in range(Lc - Lo):
        s.px([(Lc - i, y0 + i), (Lc - i - 1, y0 + i)], ramp[4]); s.px([(Lc - i, y0 + i + 1)], ramp[2])
    for i in range(Ro - Rc):
        s.px([(Rc + i, y0 + i), (Rc + i + 1, y0 + i)], ramp[2]); s.px([(Rc + i, y0 + i + 1)], ramp[0])
    bevel(s, Lc - 1, y0 - 3, Rc + 1, y0 + 1, ramp, True); outline_box(s, Lc - 1, y0 - 3, Rc + 1, y0 + 1, ramp[0])
    for x in range(Lc + 3, Rc - 1, 7):
        s.px([(x, y0 - 2), (x, y0 - 1)], ramp[1]); s.px([(x + 1, y0 - 2)], ramp[4])
    # (30 Nov) the hips read as roof, not a glass box: the west hip catches the low sun, the east hip is in shade,
    # and the corners where they meet the front slope are ridges (a lit line on the west, a dark one on the east)
    westm = s.mask(P([(Lc, y0), (Lc, yE), (Lo, yE), (Lo, y0 + (Lc - Lo))])) & (s.a[..., 3] > 0)
    eastm = s.mask(P([(Rc, y0), (Rc, yE), (Ro, yE), (Ro, y0 + (Ro - Rc))])) & (s.a[..., 3] > 0)
    westm[:, Lc:] = False; eastm[:, :Rc + 1] = False
    s.a[westm, :3] = np.clip(s.a[westm, :3].astype(float) * 1.12 + 6, 0, 255).astype(np.uint8)
    s.a[eastm, :3] = np.clip(s.a[eastm, :3].astype(float) * 0.74, 0, 255).astype(np.uint8)
    s.rect(Lc, y0 + 1, Lc, yE - 1, ramp[4]); s.rect(Lc + 1, y0 + 1, Lc + 1, yE - 1, ramp[2])
    s.rect(Rc, y0 + 1, Rc, yE - 1, ramp[0]); s.rect(Rc - 1, y0 + 1, Rc - 1, yE - 1, ramp[2])
    rnd = random.Random(seed)
    for _ in range((Ro - Lo) // 5):                     # moss clumps settle in the lower, shaded rows
        x = rnd.randint(Lo + 6, Ro - 6); y = rnd.randint(y0 + (yE - y0) // 2, yE - 3)
        if s.a[y, x, 3]:
            s.px([(x, y), (x + 1, y), (x + 2, y), (x + 1, y - 1)], (78, 126, 56)); s.px([(x, y - 1)], (136, 180, 82)); s.px([(x + 2, y + 1)], (52, 92, 46))

_cottage_plain = cottage

# --- foliage built from little leaf clusters, back (dark) to front (lit), lit from the top-left
LEAF_R = [(14, 40, 30), (28, 80, 46), (50, 120, 56), (88, 160, 66), (156, 204, 98)]
LEAF_COOL = [(12, 34, 38), (24, 70, 60), (42, 108, 74), (76, 148, 90), (140, 196, 132)]

def leaf_cluster(s, x, y, tone, ramp=LEAF_R):
    pts = [(x, y - 1), (x - 1, y), (x, y), (x + 1, y), (x, y + 1), (x + 1, y + 1)]
    s.px(pts, ramp[tone]); s.px([(x - 1, y - 1)] if tone >= 3 else [], ramp[min(4, tone + 1)])
    s.px([(x + 1, y + 2)], ramp[max(0, tone - 2)])

def bush(s, x, y, w=24, h=16, seed=0, ramp=LEAF_R, flowers=None):
    rnd = random.Random(seed)
    # silhouette first (outline + dark mass), then clusters getting lighter toward the top-left
    m = s.mask(P([(x + 3, y), (x + w - 4, y), (x + w, y + 4), (x + w, y + h - 2), (x + w - 2, y + h), (x + 2, y + h), (x, y + h - 2), (x, y + 4)]))
    ring = (shift(m, 1, 0) | shift(m, -1, 0) | shift(m, 0, 1) | shift(m, 0, -1)) & ~m
    s.a[ring, :3] = ramp[0]; s.a[ring, 3] = 255
    s.a[m, :3] = ramp[1]; s.a[m, 3] = 255
    for _ in range(w * h // 5):
        cx = rnd.randint(x + 1, x + w - 1); cy = rnd.randint(y + 1, y + h - 1)
        t = (cx - x) / w * 0.5 + (cy - y) / h * 0.5
        tone = 4 if t < 0.18 else 3 if t < 0.42 else 2 if t < 0.72 else 1
        if m[min(cy, s.h - 1), min(cx, s.w - 1)]:
            leaf_cluster(s, cx, cy, tone, ramp)
    s.a[ring, :3] = ramp[0]
    if flowers:
        for _ in range(w // 4):
            fx = rnd.randint(x + 3, x + w - 3); fy = rnd.randint(y + 2, y + h - 4)
            s.px([(fx, fy), (fx + 1, fy), (fx, fy + 1)], flowers); s.px([(fx, fy)], (255, 250, 236))

def ivy(s, x, y0, y1, seed=0, spread=8):
    rnd = random.Random(seed)
    xx = x
    for y in range(y1, y0, -2):
        xx += rnd.choice((-1, 0, 0, 1))
        s.px([(xx, y), (xx, y + 1)], (52, 84, 40))
        if rnd.random() < 0.8:
            for _ in range(2):
                leaf_cluster(s, xx + rnd.randint(-spread // 2, spread // 2), y + rnd.randint(-1, 1), rnd.choice((2, 3, 3, 4)) if y < (y0 + y1) / 2 else rnd.choice((1, 2, 3)))

def grime(s, x0, x1, y0, y1, seed=0):
    rnd = random.Random(seed)
    for _ in range((x1 - x0) // 6):
        x = rnd.randint(x0, x1); top = rnd.randint(y0, y1 - 4)
        m = np.zeros((s.h, s.w), bool); m[top:min(y1, top + rnd.randint(4, 10)), x] = True
        darken(s, m & (s.a[..., 3] > 0), 0.85, (0.05, 0.04, 0.06))

def flag_path(s, cx, y, n=4, seed=0):
    rnd = random.Random(seed)
    for i in range(n):
        yy = y + i * 7; x = cx - 6 + rnd.randint(-3, 3) + (i % 2) * 4
        w = rnd.randint(8, 11)
        _tex_plain(s, STONE, P([(x + 2, yy), (x + w - 2, yy), (x + w, yy + 2), (x + w, yy + 4), (x + w - 2, yy + 5), (x + 2, yy + 5), (x, yy + 3), (x, yy + 1)]), pat_flat(2), k=2)
        s.px([(x + 2, yy + 1), (x + 3, yy + 1)], STONE[4])

def mailbox(s, x, y):
    bevel(s, x + 4, y + 8, x + 6, y + 22, DARKWOOD, True)
    _tex_plain(s, (SHUT_BLUE[0], (40, 70, 120), (64, 100, 160), (100, 140, 196), (170, 200, 236)), P([(x, y + 2), (x + 2, y), (x + 9, y), (x + 11, y + 2), (x + 11, y + 9), (x, y + 9)]), pat_flat(2), k=2)
    s.rect(x + 12, y + 1, x + 12, y + 5, (220, 60, 60)); s.rect(x + 12, y + 1, x + 14, y + 2, (220, 60, 60))

def hanging_basket(s, x, y, seed=0):
    s.px([(x + 4 + i // 3, y + i) for i in range(6)], DARKWOOD[2])
    bush(s, x - 2, y + 5, 14, 8, seed, LEAF_R, FLOWERS[seed % len(FLOWERS)])
    bevel(s, x, y + 11, x + 10, y + 14, WOOD, True)

def bench(s, x, y, w=26):
    bevel(s, x, y, x + w, y + 3, WOOD, True); outline_box(s, x, y, x + w, y + 3, DARKWOOD[0])
    bevel(s, x, y - 8, x + w, y - 5, WOOD, True); outline_box(s, x, y - 8, x + w, y - 5, DARKWOOD[0])
    for lx in (x + 2, x + w - 4):
        s.rect(lx, y + 4, lx + 1, y + 9, DARKWOOD[2]); s.rect(lx, y - 4, lx + 1, y - 1, DARKWOOD[2])

def dress(g, side_bushes=True, ivy_side='left', path=True, mail=True, seed=0):
    """Garden dressing shared by the homes."""
    s = g['s']
    if ivy_side:
        x = g['Lo'] + 4 if ivy_side == 'left' else g['Ro'] - 6
        ivy(s, x, g['yE'] - 6, g['gy1'] + 4, seed + 1)
    for wx in (g['Lo'] + 22, g['Ro'] - 46):
        grime(s, wx - 2, wx + 26, g['gy0'] + 40, g['gy1'], seed + wx)
    if side_bushes:
        bush(s, g['Lo'] - 2, g['base_y'] - 18, 28, 18, seed + 3, LEAF_R, FLOWERS[0])
        bush(s, g['Ro'] - 26, g['base_y'] - 16, 26, 16, seed + 4, LEAF_COOL)
    if mail:
        mailbox(s, g['Ro'] - 40, g['base_y'] - 26)
    if path:
        flag_path(s, g['cx'], g['base_y'] - 2, 2, seed)



# ====================================================================== pass 5: depth (long roofs, dormers, cast shadows)
def dormer(s, cx, yb, w, h, wall, roof_ramp, wall_pat, seed=0, back=18):
    """A gable dormer standing out of the roof: pentagon face, its own two roof slopes running back
    up the screen, thick bargeboards, and a shadow it throws across the main roof to the east."""
    hw = w // 2; peak = yb - h - hw
    # shadow on the main roof (light from the west/top-left -> shadow falls east and slightly down)
    sh = s.mask(P([(cx + hw + 2, yb - h - back + 4), (cx + hw + 2 + back // 2 + 6, yb - h - back + 10), (cx + hw + 14, yb), (cx + hw + 2, yb)])) & (s.a[..., 3] > 0)
    darken(s, sh, 0.62)
    # dormer roof slopes going back
    _tex_plain(s, roof_ramp, P([(cx - hw - 4, yb - h + 1), (cx, peak - 1), (cx, peak - back), (cx - hw - 4, yb - h - back + 2)]), pat_shingles3(10, 7, seed), bias=1, k=2)
    _tex_plain(s, roof_ramp, P([(cx + hw + 4, yb - h + 1), (cx, peak - 1), (cx, peak - back), (cx + hw + 4, yb - h - back + 2)]), pat_shingles3(10, 7, seed + 1), bias=-1, k=2)
    s.rect(cx - 1, peak - back, cx, peak - 1, roof_ramp[4]); s.rect(cx + 1, peak - back, cx + 1, peak - 1, roof_ramp[1])
    # face
    m = _tex_plain(s, wall, P([(cx - hw, yb), (cx - hw, yb - h), (cx, peak), (cx + hw, yb - h), (cx + hw, yb)]), wall_pat, k=2)
    darken(s, m & s.mask(R(cx - hw, yb - h - hw, cx + hw, yb - h + 4)), 0.78)          # under the bargeboards
    # bargeboards: thick, lit on the west edge, dark on the east
    for i in range(hw + 4):
        s.px([(cx - i, peak - 1 + i), (cx - i, peak + i), (cx - i - 1, peak + i)], DARKWOOD[3])
        s.px([(cx - i, peak - 2 + i)], DARKWOOD[0])
        s.px([(cx + i, peak - 1 + i), (cx + i, peak + i), (cx + i + 1, peak + i)], DARKWOOD[1])
        s.px([(cx + i, peak - 2 + i)], DARKWOOD[0])
    window(s, cx - 7, yb - h + 2, 14, 12, None, box=False, curtain=None)
    s.rect(cx - hw - 1, yb, cx + hw + 1, yb + 1, DARKWOOD[0])

def chimney_shadow(s, x, y0, y1, w=12):
    sh = s.mask(P([(x, y0), (x + w, y0 + 6), (x + w, y1), (x, y1)])) & (s.a[..., 3] > 0)
    darken(s, sh, 0.7)

_cottage_p4 = cottage
def cottage(w=192, wall=WALL_SAGE, wall_pat='boards', roof_ramp=ROOF_RED, shut=SHUT_GREEN, porch=True,
            chimney='right', big_chimney=False, upper_windows=2, seed=0, extras=None, tile=(10, 7), dress_kw=None,
            dormers=1, wing=None):
    """Same house, but the roof runs twice as far back and carries dormers; optional lower side wing."""
    rnd = random.Random(seed)
    top_pad = 34
    RT, UH, F, FD = 72, 26, 46, 6
    PD = 22 if porch else 6
    H = top_pad + RT + UH + 5 + F + FD + PD + 12
    wing_w = 0 if not wing else int(w * 0.36)
    W = w + wing_w
    s = Spr(W, H)
    ox = wing_w if wing == 'left' else 0
    cx = ox + w // 2; cw = int(w * 0.54)
    Lc, Rc = cx - cw // 2, cx + cw // 2
    y0 = top_pad; yE = y0 + RT + UH
    Lo, Ro = ox + 3, ox + w - 4
    wp = {'boards': pat_boards2(7, seed), 'logs': pat_logs2(7), 'stone': pat_stones2(seed), 'cream': pat_boards2(8, seed)}[wall_pat]
    wcell = {'boards': cell_cols(7), 'logs': cell_rows(7), 'stone': cell_shingle(10, 7), 'cream': cell_cols(8)}[wall_pat]

    # side wing first (it sits lower and further back, so the main house overlaps it)
    if wing:
        wx0, wx1 = (0, wing_w + 8) if wing == 'left' else (w - 8, W - 1)
        wy0 = yE - 26
        roof(s, wx0, wx1, wx0 + 10, wx1 - 10, wy0, 20, wy0 + 26, roof_ramp, tile, seed + 7)
        eave(s, wx0 - 1, wx1 + 1, wy0 + 26, roof_ramp, thick=3, under=0)
        m = _tex_plain(s, wall, R(wx0 + 2, wy0 + 30, wx1 - 2, yE + 5 + F), wp, k=3); jitter(s, m, wcell, 8, seed + 9)
        shade_band(s, wx0 + 2, wx1 - 2, wy0 + 30, 8, 0.45)
        _tex_plain(s, STONE, R(wx0, yE + 6 + F, wx1, yE + 5 + F + FD), pat_stones2(seed + 6), k=2)
        window(s, (wx0 + wx1) // 2 - 10, wy0 + 42, 20, 16, shut, box=True, rnd=rnd)

    if chimney:
        chx = Rc - 30 if chimney == 'right' else Lc + 10
        cw_ = 18 if big_chimney else 13
        _tex_plain(s, STONE, R(chx, y0 - 20, chx + cw_, y0 + 30), pat_stones2(seed + 1), k=3)
        darken(s, s.mask(R(chx + cw_ - 3, y0 - 20, chx + cw_, y0 + 30)) & (s.a[..., 3] > 0), 0.75)
        bevel(s, chx - 2, y0 - 25, chx + cw_ + 2, y0 - 20, STONE, True)
        outline_box(s, chx - 2, y0 - 25, chx + cw_ + 2, y0 - 20, STONE[0])
        s.rect(chx + 2, y0 - 24, chx + cw_ - 2, y0 - 22, (30, 24, 30))
        smoke(s, chx + cw_ // 2, y0 - 30)

    roof(s, Lo, Ro, Lc, Rc, y0, RT, yE, roof_ramp, tile, seed)
    if chimney:
        # the chimney drawn whole again over the roof (only its lower part used to be, so it read as two with a gap),
        # its cap on top, then its shadow on the roof
        _tex_plain(s, STONE, R(chx, y0 - 20, chx + cw_, y0 + 30), pat_stones2(seed + 1), k=3)
        darken(s, s.mask(R(chx + cw_ - 3, y0 - 20, chx + cw_, y0 + 30)) & (s.a[..., 3] > 0), 0.75)
        bevel(s, chx - 2, y0 - 25, chx + cw_ + 2, y0 - 20, STONE, True)
        outline_box(s, chx - 2, y0 - 25, chx + cw_ + 2, y0 - 20, STONE[0])
        s.rect(chx + 2, y0 - 24, chx + cw_ - 2, y0 - 22, (30, 24, 30))
        s.rect(chx - 1, y0 + 31, chx + cw_ + 1, y0 + 32, roof_ramp[0])
        chimney_shadow(s, chx + cw_ + 2, y0 + 2, y0 + 34, 12)
    # dormers on the long roof top
    if dormers:
        spots = [cx] if dormers == 1 else [cx - cw // 4, cx + cw // 4]
        for i, dx in enumerate(spots):
            dormer(s, dx, y0 + RT - 4, 26, 16, wall, roof_ramp, wp, seed + 20 + i)
    # the gable wall (set back under the roof) and the eaves
    m = _tex_plain(s, wall, R(Lc + 4, y0 + RT + 1, Rc - 4, yE), wp, k=2); jitter(s, m, wcell, 8, seed + 1)
    eave(s, Lc, Rc, y0 + RT - 3, roof_ramp, thick=3, under=6)
    if upper_windows >= 1:
        for wx in ((cx - 10,) if upper_windows == 1 else (cx - 30, cx + 10)):
            window(s, wx, y0 + RT + 7, 20, 12, None, box=False, rnd=rnd)
    eave(s, Lo - 2, Ro + 2, yE, roof_ramp, thick=5, under=0)
    gy0 = yE + 6; gy1 = gy0 + F
    m = _tex_plain(s, wall, R(Lo + 2, gy0, Ro - 2, gy1), wp, k=3); jitter(s, m, wcell, 8, seed)
    for x in (Lo + 1, Ro - 6):
        bevel(s, x, gy0, x + 5, gy1, DARKWOOD, True); outline_box(s, x, gy0, x + 5, gy1, DARKWOOD[0])
    _tex_plain(s, STONE, R(Lo, gy1 + 1, Ro, gy1 + FD), pat_stones2(seed + 4), k=2)
    s.rect(Lo, gy1 + 1, Ro, gy1 + 1, STONE[4])
    shade_band(s, Lo + 2, Ro - 2, gy0, 14 if porch else 9, 0.38)
    for i in range(6):
        mm = np.zeros((s.h, s.w), bool); mm[gy1 - i, Lo + 7:Ro - 6] = True
        darken(s, mm & (s.a[..., 3] > 0), 0.78 + i * 0.04)
    dw = 20
    door(s, cx - dw // 2, gy1, dw, 34)
    for wx in (Lo + 22, Ro - 22 - 24):
        window(s, wx, gy0 + 12, 24, 18, shut, box=True, rnd=rnd)
    if porch:
        py0 = gy1 + FD + 1
        _tex_plain(s, WOOD, R(Lo - 2, py0, Ro + 2, py0 + PD - 7), pat_planks2(5, seed), k=2)
        s.rect(Lo - 2, py0, Ro + 2, py0 + 2, WOOD[1])
        bevel(s, Lo - 2, py0 + PD - 6, Ro + 2, py0 + PD - 1, DARKWOOD, True)
        outline_box(s, Lo - 2, py0 + PD - 6, Ro + 2, py0 + PD - 1, DARKWOOD[0])
        for x in range(Lo + 4, Ro, 14):
            s.rect(x, py0 + PD - 5, x, py0 + PD - 2, DARKWOOD[1])
        for dx, dy in ((14, 0), (17, 5)):
            bevel(s, cx - dx, py0 + PD - 6 + dy, cx + dx, py0 + PD - 4 + dy, WOOD, True)
            s.rect(cx - dx, py0 + PD - 3 + dy, cx + dx, py0 + PD - 1 + dy, WOOD[1])
            outline_box(s, cx - dx, py0 + PD - 6 + dy, cx + dx, py0 + PD - 1 + dy, DARKWOOD[0])
        for px in (Lo + 2, cx - dw // 2 - 12, cx + dw // 2 + 8, Ro - 7):
            darken(s, s.mask(R(px + 5, gy0 + 2, px + 8, gy1)) & (s.a[..., 3] > 0), 0.7)
            post(s, px, gy0 - 1, py0 + PD - 7)
        # deck in the shade of the porch roof near the wall
        darken(s, s.mask(R(Lo, py0, Ro, py0 + 5)) & (s.a[..., 3] > 0), 0.82)
        for x0_, x1_ in ((Lo + 7, cx - dw // 2 - 13), (cx + dw // 2 + 13, Ro - 8)):
            bevel(s, x0_, py0 - 9, x1_, py0 - 7, WOOD, True); outline_box(s, x0_, py0 - 9, x1_, py0 - 7, DARKWOOD[0])
            for xx in range(x0_ + 3, x1_ - 1, 5):
                s.rect(xx, py0 - 6, xx + 1, py0 + 3, WOOD[2]); s.rect(xx + 1, py0 - 6, xx + 1, py0 + 3, WOOD[1])
                s.rect(xx - 1, py0 - 6, xx + 2, py0 - 6, DARKWOOD[0])
        lantern(s, cx - dw // 2 - 22, gy1 - 30); lantern(s, cx + dw // 2 + 15, gy1 - 30)
        base_y = py0 + PD + 4
    else:
        for dx, dy in ((13, 0), (16, 4)):
            bevel(s, cx - dx, gy1 + FD + 1 + dy, cx + dx, gy1 + FD + 3 + dy, STONE, True)
            outline_box(s, cx - dx, gy1 + FD + 1 + dy, cx + dx, gy1 + FD + 3 + dy, STONE[0])
        base_y = gy1 + FD + 8
    geom = dict(s=s, w=W, H=H, cx=cx, Lc=Lc, Rc=Rc, Lo=Lo, Ro=Ro, y0=y0, yE=yE, gy0=gy0, gy1=gy1, base_y=base_y, rnd=rnd, dw=dw)
    if extras:
        extras(geom)
    if dress_kw is not None:
        dress(geom, **dress_kw)
    return s.image(), geom


if __name__ == '__main__':
    from PIL import ImageDraw, ImageFont
    items = [wren_house()[0], okko_house()[0], garo_house()[0], ilvessa_hull(), bow_house(), stream_bar(), corvin_stall(), saw_shed()]
    rows = [items[:4], items[4:]]
    W = max(sum(i.width for i in r) + 12 * len(r) for r in rows)
    Hs = [max(i.height for i in r) for r in rows]
    sheet = Image.new('RGBA', (W, sum(Hs) + 30), (112, 166, 62, 255))
    y = 10
    for r, h in zip(rows, Hs):
        x = 8
        for im in r:
            sheet.alpha_composite(im, (x, y + h - im.height)); x += im.width + 12
        y += h + 10
    sheet.resize((sheet.width * 2, sheet.height * 2), Image.NEAREST).save(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'out', 'houses_preview3.png'))
    print(sheet.size)




