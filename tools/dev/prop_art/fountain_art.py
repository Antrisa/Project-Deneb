# The plaza fountain, redrawn in the warm painted style (29 Nov 2026): an eight-sided basin of pale stone coping
# (straight and 45-degree edges, like every other shape in the game: no circles) on a stone plinth carrying the
# community board and the calendar; in the middle a pedestal, an upper bowl spilling into the pool in three falls,
# and a brass lantern on top (Zachary, 29 Nov: the first, glass-column version looked low quality).
#
#   python3 tools/dev/prop_art/fountain_art.py <out dir>
#
# Writes fountain_rear.png (the coping's north half and the basin's back wall), fountain_front.png (the coping's
# south half and the plinth face), fountain_column.png, fountain_board.png, fountain_calendar.png, and two
# eight-frame strips: fountain_water.png (the pool's surface) and fountain_spray.png (the falling water).
# scripts/lunar_fountain.gd places the pieces and plays the strips; its offsets come from the geometry below
# (art pixels, relative to the fountain's centre).
import os, sys, math
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lit_props import Lit, R, FRAME, BRASS, RUB, DARKM, CREAM, CYAN, LEAF, TOM
from mess_props import _c, _px, GUN, HOLO, PLASTIC, body, panel

STONE = R("fffaf0", "f4e4c8", "dcc4a0", "b89a76", "8a6c56", "5a4440")
BASE = R("f4e0c4", "dcbc98", "bc9874", "94725a", "6a4e48", "443240")
WETSTONE = R("e8f4ec", "b8d0c4", "8aa89c", "647e78", "465a5c", "2e3c44")
TEALGLOW = R("ffffff", "c8fff4", "6ee8dc", "34b4b0", "22787e")

# Geometry, art pixels, origin the fountain's centre (world 1848,1528 = art 2772,2292)
CY = -20                       # the coping's top plane is centred this far above the fountain's centre
OUT = (84, 46, 108)            # outer octagon: |x| <= 84, |y-CY| <= 46, |x|+|y-CY| <= 108
INN = (72, 36, 93)             # the water opening
LIP = 6                        # the coping's own front edge, stone, under its outer edges
FACE = 30                      # lip + the steel plinth face below it
WALL = 14                      # the basin's back wall, visible inside above the water
CW, CH, OX, OY = 200, 144, 100, 80   # the rear/front/water canvas, and where the centre falls on it
BLOCKS = 28                    # stones round the coping
WATER = R("f0fffa", "a8f2e6", "5ad4cc", "35a8b4", "23788e", "1a5470", "143a56")


def inside(x, y, o):
    a, b, d = o
    return abs(x) <= a and abs(y - CY) <= b and abs(x) + abs(y - CY) <= d


def bottom_edge(x, o):
    """y of an octagon's lower edge at column x (None outside it)."""
    a, b, d = o
    if abs(x) > a: return None
    return CY + min(b, d - abs(x))


def top_edge(x, o):
    a, b, d = o
    if abs(x) > a: return None
    return CY - min(b, d - abs(x))


def oct_dist(x, y, o):
    """How far inside octagon o a point is (negative outside), and which side is nearest: 'x', 'y' or 'd'."""
    a, b, d = o
    c = [(a - abs(x), 'x'), (b - abs(y - CY), 'y'), ((d - abs(x) - abs(y - CY)) / 1.414, 'd')]
    return min(c)


def block_of(x, y):
    ang = math.atan2((y - CY) * 84 / 46, x)
    f = (ang / (2 * math.pi)) * BLOCKS % BLOCKS
    return int(f), f - int(f)


def basin():
    """The whole basin on one canvas (water left transparent)."""
    s = Lit(CW, CH)
    for py in range(CH):
        for px in range(CW):
            x, y = px - OX + 0.5, py - OY + 0.5
            if inside(x, y, OUT) and not inside(x, y, INN):
                # the coping: a rounded stone profile, highest along its middle, each stone bevelled at its joints
                d_out, side_o = oct_dist(x, y, OUT)
                d_in = -oct_dist(x, y, INN)[0]
                t = d_in / max(0.5, d_in + d_out)                # 0 at the water's edge, 1 at the outside
                bend = (t - 0.5) * 1.5                           # leans out on the outside, in on the inside
                ux, uy = (x / 84.0, (y - CY) / 46.0)
                L = math.hypot(ux, uy) or 1
                nx, ny = bend * ux / L, bend * uy / L * 0.8
                blk, f = block_of(x, y)
                tx, ty = -uy / L, ux / L                         # along the coping, anticlockwise
                if f < 0.12: nx, ny = nx - tx * 0.55, ny - ty * 0.55
                elif f > 0.88: nx, ny = nx + tx * 0.55, ny + ty * 0.55
                bias = ((blk * 37) % 7 - 3) * 0.012
                s.put(px, py, (nx, ny, 1), 12 + (1 - abs(t - 0.5) * 2) * 1.5, STONE, 0.35, False, bias)
            elif inside(x, y, INN):
                t = top_edge(x, INN)
                if y < t + WALL:                                 # the basin's inner wall, down to the water
                    u = (y - t) / WALL
                    side = oct_dist(x, y, INN)[1]
                    nx = 0.5 * math.copysign(1, x) * (-1) if side == 'd' else 0
                    s.put(px, py, (nx, 0.25 + 0.3 * u, 0.9), 10 - u * 6, WETSTONE, 0.05, False, -0.05 - 0.35 * u)
            else:
                yb = bottom_edge(x, OUT)
                if yb is not None and yb <= y < yb + FACE:
                    diag = abs(x) > 62
                    u = (y - yb)
                    if u < LIP:                                  # the coping's front edge, stone
                        s.put(px, py, (math.copysign(0.45, x) if diag else 0, 0.15 + 0.06 * u, 0.9), 11, STONE, 0.1,
                              False, (-0.06 if diag else 0.0) - 0.02 * u)
                    else:                                        # the plinth, darker stone set back under the lip
                        v = (u - LIP) / (FACE - LIP)
                        s.put(px, py, (math.copysign(0.45, x) if diag else 0, 0.15 + 0.35 * v, 0.9), 7, BASE, 0.05,
                              False, (-0.1 if diag else 0.02) - 0.1 * v)
    img = s.render(shadow=0.3)
    return s, img


def finish(s, img):
    """Joints between the stones, a brass inlay, corner lamps; the lip's shadow on the plinth, its glow strip,
    trim, pilasters, vents; and the fountain's soft shadow on the plaza floor."""
    # the stone joints: a dark crack with a lit edge on its far side
    for py in range(1, CH - 1):
        for px in range(1, CW - 1):
            if s.ramp[py, px] is not STONE or s.z[py, px] < 11.5: continue
            x, y = px - OX + 0.5, py - OY + 0.5
            blk, f = block_of(x, y)
            blk2, _ = block_of(x + 1, y)
            blk3, _ = block_of(x, y + 1)
            if blk2 != blk or blk3 != blk:
                img[py, px, :3] = _c(STONE, 4)
    # a few chips and speckles in the stone
    g = np.random.default_rng(14)
    for _ in range(160):
        px, py = int(g.integers(0, CW)), int(g.integers(0, CH))
        if s.ramp[py, px] is STONE and s.z[py, px] > 11.5:
            img[py, px, :3] = np.clip(img[py, px, :3].astype(int) + (14 if g.random() < 0.5 else -18), 0, 255)
    # glowing lamp studs at the eight corners of the coping
    for (x, y) in ((-63, CY - 41), (63, CY - 41), (-79, CY - 25), (79, CY - 25), (-79, CY + 24), (79, CY + 24),
                   (-63, CY + 41), (63, CY + 41)):
        px, py = int(x + OX), int(y + OY)
        _px(img, slice(py - 1, py + 2), slice(px - 1, px + 2), _c(TEALGLOW, 2))
        _px(img, py - 1, px - 1, _c(TEALGLOW, 0)); _px(img, py + 1, slice(px - 1, px + 2), _c(TEALGLOW, 4))
        _px(img, py, px + 2, _c(STONE, 4))
    # the plinth: the lip throws a shadow on it; two courses of stone blocks; a dark line where it meets the floor
    for px in range(CW):
        x = px - OX + 0.5
        yb = bottom_edge(x, OUT)
        if yb is None: continue
        y0 = int(round(yb + OY))
        _px(img, y0, px, _c(STONE, 0 if abs(x) <= 62 else 1))                 # the coping's lit front arris
        _px(img, y0 + LIP - 1, px, _c(STONE, 4))
        for k in range(3):                                                    # shadow under the lip
            img[y0 + LIP + k, px, :3] = (img[y0 + LIP + k, px, :3] * (0.62 + 0.12 * k)).astype(np.uint8)
        mid = y0 + LIP + (FACE - LIP) // 2
        _px(img, mid, px, _c(BASE, 5)); _px(img, mid + 1, px, _c(BASE, 1))   # the course joint
        _px(img, y0 + FACE - 1, px, _c(BASE, 5))
        # vertical joints, staggered course to course, following the facets
        u = (x + 200) if abs(x) <= 62 else (x * 1.41 + 200)
        for (ya, yz, off) in ((y0 + LIP + 3, mid, 0), (mid + 2, y0 + FACE - 1, 9)):
            if int(u + off) % 18 == 0:
                _px(img, slice(ya, yz), px, _c(BASE, 5))
                if px + 1 < CW: _px(img, slice(ya, yz), px + 1, _c(BASE, 1))
    # the shadow it throws on the plaza: soft, down and to the right, under everything else
    shadow = np.zeros((CH, CW), np.float32)
    for py in range(CH):
        for px in range(CW):
            x0, y0 = px - OX + 0.5, py - OY + 0.5
            if inside(x0, y0, OUT): continue                 # (not into the pool)
            x, y = x0 - 6, y0 - FACE - 2                 # the base's footprint on the ground, nudged down-right
            d = oct_dist(x, y, (OUT[0] + 2, OUT[1] + 2, OUT[2] + 3))[0]
            if d > -3:
                shadow[py, px] = min(1.0, (d + 3) / 4.0)
    empty = img[..., 3] == 0
    a = (shadow * 105).astype(np.uint8)
    img[empty & (a > 0), :3] = (54, 32, 44)
    img[empty, 3] = a[empty]
    return img


FRAMES = 8


def water(f=0):
    """One frame of the pool's surface (FRAMES of them loop): deep under the north wall and in the coping's shadow,
    brighter towards the front, swells rolling across, the column's shadow and its glowing reflection wobbling,
    eight-sided ripples spreading from its foot, glints drifting."""
    t = f / FRAMES
    out = np.zeros((CH, CW, 4), np.uint8)
    g = np.random.default_rng(21)
    for py in range(CH):
        for px in range(CW):
            x, y = px - OX + 0.5, py - OY + 0.5
            if not inside(x, y, INN): continue
            tp = top_edge(x, INN)
            if y < tp + WALL: continue
            d = oct_dist(x, y, INN)[0]
            depth = 2.7 - 0.9 * max(0, (y - CY + 10) / 46)
            if d < 6: depth += (6 - d) / 6 * 0.9
            if y < tp + WALL + 8: depth += 1.3 * (1 - (y - tp - WALL) / 8)
            if x < 0 and d < 8 and oct_dist(x, y, INN)[1] != 'y': depth += 0.9 * (1 - d / 8)
            depth += 0.4 * math.sin(y * 0.55 + math.sin(x * 0.08 + t * 2 * math.pi) * 2.2 - t * 2 * math.pi)
            u = (x - 14) - (y - (CY - 6)) * 0.9                     # the bowl and pedestal's shadow
            if abs(u) < 18 and y > CY - 8 and y < CY + 30: depth += 1.0
            i = int(round(min(6, max(1, depth))))
            out[py, px, :3] = _c(WATER, i); out[py, px, 3] = 255
    for y in range(CY + 14, CY + 34):                      # the lantern's glow, reflected, wobbling
        w = 3 + int(round(2 * math.sin(y * 0.9 - t * 2 * math.pi)))
        sx = int(round(math.sin(y * 0.5 + t * 2 * math.pi)))
        for x in range(-w, w + 1):
            px, py = int(x + OX + sx), int(y + OY)
            if out[py, px, 3] and (y + x + f) % 3:
                out[py, px, :3] = _c(TEALGLOW, 1 if abs(x) < 2 else 2)
    for i in range(3):                                     # ripples: eight-sided rings from the column's foot
        k = (t + i / 3) % 1
        sc = 0.36 + k * 0.56
        if k > 0.85: continue
        a_, b_, d_ = 74 * sc, 24 * sc, 78 * sc
        for py in range(CH):
            for px in range(CW):
                if not out[py, px, 3]: continue
                x, y = px - OX + 0.5, py - OY + 0.5 - (CY + 12)
                r = max(abs(x) / a_, abs(y) / b_, (abs(x) + abs(y) * 2) / (d_ + b_))
                if abs(r - 1) * min(a_, 30) < 0.6:
                    out[py, px, :3] = _c(WATER, 1 if k < 0.5 else 2)
    for j in range(30):                                    # glints drifting right and twinkling
        x0, y0 = g.uniform(-66, 66), g.uniform(CY - 18, CY + 32)
        ph = g.uniform(0, 1)
        if (t + ph) % 1 > 0.55: continue
        x = x0 + ((t + ph) % 1) * 6
        L = 2 + int(((t + ph) % 1) * 6) % 3
        for k in range(L):
            px, py = int(x + OX + k), int(y0 + OY)
            if 0 <= px < CW and out[py, px, 3] and out[py, px, 0] < 200:
                out[py, px, :3] = _c(WATER, 1 if k in (0, L - 1) else 0)
    for px in range(CW):                                   # the waterline along the front
        x = px - OX + 0.5
        yb = bottom_edge(x, INN)
        if yb is None: continue
        py = int(round(yb + OY)) - 1
        if 0 <= py < CH and out[py, px, 3]: out[py, px, :3] = _c(WATER, 1 if (px + f) % 6 else 0)
    return out


SPRAY = R("ffffff", "e8fffb", "b4f4ec", "7adcd6", "4ab0b8", "2e7e92")
SH, SOY = 184, 124                 # the spray's own canvas is taller (CW wide), the centre SOY from its top
BOWL_Y, LIP_Y, FALL_Y = -66, -53, -6   # the upper bowl's centre, its front lip, where the falls land


def spray(f=0):
    """One frame of the falling water (FRAMES loop): three sheets spilling over the upper bowl's front lip and
    down into the pool, streaks of light running down them, foam and drops where they land, and water welling up
    round the lantern into the bowl."""
    t = f / FRAMES
    out = np.zeros((SH, CW, 4), np.uint8)
    def put(x, y, i, a=255):
        px, py = int(round(x)), int(round(y))
        px, py = px + OX, py + SOY
        if 0 <= px < CW and 0 <= py < SH:
            out[py, px, :3] = _c(SPRAY, i); out[py, px, 3] = max(out[py, px, 3], a)
    g = np.random.default_rng(3)
    streaks = [(g.integers(0, 30), g.uniform(0, 1)) for _ in range(40)]
    for (x0, x1, bulge) in ((-27, -13, -1), (-7, 6, 0), (12, 26, 1)):
        for y in range(LIP_Y, FALL_Y + 1):
            v = (y - LIP_Y) / (FALL_Y - LIP_Y)               # 0 at the lip, 1 at the pool
            sx = bulge * 5 * math.sin(v * math.pi * 0.6)       # the outer sheets bow out a little
            w0, w1 = x0 + sx - v * 1.5 * (bulge != 1), x1 + sx + v * 1.5 * (bulge != -1)
            for x in range(int(math.floor(w0)), int(math.ceil(w1)) + 1):
                edge = min(x - w0, w1 - x)
                i = 3 if edge < 1.2 else 2
                if y < LIP_Y + 2: i = 1                        # the bright roll over the lip
                put(x, y, i, 205 if edge >= 1.2 else 225)
            for (k, ph) in streaks:                            # light running down the sheet
                xs = x0 + 1 + k % max(1, int(x1 - x0 - 1))
                tt = (v - t - ph) % 1
                if tt < 0.18: put(xs + sx, y, 0 if tt < 0.08 else 1, 240)
        # where it lands: a band of churning foam and drops jumping up
        for x in range(x0 - 3, x1 + 4):
            ph = (t * 2 + x * 0.37) % 1
            put(x + bulge * 3, FALL_Y + 1, 0 if (x + f) % 3 else 1)
            put(x + bulge * 3, FALL_Y + 2, 1 if (x + f) % 2 else 2, 220)
            if ph < 0.5 and (x * 7 + f) % 5 == 0:
                put(x + bulge * 3, FALL_Y - math.sin(ph * 2 * math.pi) * 4, 0)
    # water welling up round the lantern's foot into the bowl
    for k in range(18):
        ang = k / 18 * 2 * math.pi + t * 2 * math.pi / 3
        x, y = 8 * math.cos(ang), BOWL_Y - 4 + 2.6 * math.sin(ang)
        if math.sin(ang) > -0.2 and (k + f) % 3: put(x, y, 0 if (k + f) % 4 == 0 else 1)
    # ripples spreading across the bowl's water
    for i in range(2):
        kk = (t + i / 2) % 1
        a_, b_ = 10 + kk * 15, 3 + kk * 4.5
        for k in range(36):
            ang = k / 36 * 2 * math.pi
            x, y = a_ * math.cos(ang), BOWL_Y - 2 + b_ * math.sin(ang)
            if kk < 0.8 and abs(x) < 25: put(x, y, 1 if kk < 0.4 else 2, 200)
    return out


def sheet(fn):
    return np.concatenate([fn(f) for f in range(FRAMES)], axis=1)


CPW, CPH, CPX, CPY = 104, 154, 52, 160     # the centrepiece's canvas; the fountain's centre is CPX, CPY on it
LANTERN = R("ffffff", "fff6d0", "ffd884", "f0a850", "c0703c")


def column():
    """The centrepiece: an eight-sided stone pedestal rising from the pool, an upper bowl brimming with water,
    and on a short stem a brass lantern with a warm light in it."""
    s = Lit(CPW, CPH)
    P = lambda x, y: (int(x + CPX), int(y + CPY))
    # the pedestal: three faces of an eight-sided column, banded near the top and foot
    for y in range(-52, -9):
        for x in range(-13, 14):
            px, py = P(x, y)
            diag = abs(x) > 7
            band = y > -16 or (-50 < y < -46)
            s.put(px, py, (math.copysign(0.55, x) if diag else 0, 0.2, 0.9), 8 + (1 if band else 0), STONE, 0.1,
                  False, (-0.08 if diag else 0.05) + (0.06 if band else 0))
    # the upper bowl: its rim (eight-sided, like the basin), the water inside, its front face and underside
    oa, ob, od = 34, 13, 40
    ia, ib, idd = 28, 8, 33
    for y in range(BOWL_Y - 16, BOWL_Y + 24):
        for x in range(-36, 37):
            px, py = P(x, y)
            dy = y - BOWL_Y
            out_ = abs(x) <= oa and abs(dy) <= ob and abs(x) + abs(dy) <= od
            in_ = abs(x) <= ia and abs(dy) <= ib and abs(x) + abs(dy) <= idd
            if out_ and not in_:
                d_out = min(oa - abs(x), ob - abs(dy), (od - abs(x) - abs(dy)) / 1.414)
                d_in = max(abs(x) - ia, abs(dy) - ib, (abs(x) + abs(dy) - idd) / 1.414)
                tt = (-d_in) / max(0.5, -d_in + d_out)
                bend = (tt - 0.5) * 0.7
                L = math.hypot(x / 34, dy / 13) or 1
                s.put(px, py, (bend * x / 34 / L, bend * dy / 13 / L * 0.6, 1), 14, STONE, 0.35, False, 0.08)
            elif in_:
                top = BOWL_Y - min(ib, idd - abs(x))
                if y < top + 3:
                    s.put(px, py, (0, 0.5, 0.9), 12, WETSTONE, 0.05, False, -0.2)       # the bowl's back wall
                else:
                    s.put(px, py, (0, 0, 1), 11, WATER, 0.6, False, 0.05 + 0.25 * max(0, (dy + 4) / 12))
            else:
                yb = BOWL_Y + min(ob, od - abs(x)) if abs(x) <= oa else None
                if yb is not None and yb <= y < yb + 8:                                 # the bowl's front face
                    diag = abs(x) > oa - 6
                    s.put(px, py, (math.copysign(0.5, x) if diag else 0, 0.2 + 0.04 * (y - yb), 0.9), 12, STONE,
                          0.1, False, -0.05 if diag else 0)
                elif yb is not None and yb + 8 <= y < yb + 14 and abs(x) <= 13 + (yb + 14 - y) * 3:   # underside
                    s.put(px, py, (0, 0.8, 0.5), 10, STONE, 0.0, False, -0.25)
    # the lantern's stem, the lantern (brass frame, glass, a warm light), its cap and finial
    for y in range(BOWL_Y - 22, BOWL_Y - 1):
        for x in range(-4, 5):
            px, py = P(x, y)
            s.put(px, py, (x / 6, 0.15, 0.9), 15, STONE, 0.2)
    for y in range(-104, -87):
        for x in range(-8, 9):
            px, py = P(x, y)
            u = x / 8.5
            s.put(px, py, (u, 0.05, math.sqrt(max(0.1, 1 - u * u))), 17, LANTERN, 0.6, False, 0.15)
    s.slab(*P(-10, -88), *P(10, -85), 16, BRASS, 1, 0.8)  # the lantern's foot
    s.slab(*P(-10, -108), *P(10, -104), 18, BRASS, 1, 0.9) # its cap
    s.dome(CPX, CPY - 110, 5, 3, 19, 2, BRASS, 0.9)
    s.dome(CPX, CPY - 114, 1.6, 1.6, 21, 1.2, BRASS, 0.9)
    for x in (-8, 0, 8):                                   # the cage's ribs
        s.slab(*P(x - 1 if x else 0, -104), *P(x if x else 0, -88), 17.5, BRASS, 0, 0.9)
    img = s.render(shadow=0.3)
    # the light: a bright heart in the lantern, a soft halo on the stone round it
    cx, cy = P(0, -96)
    for y in range(cy - 6, cy + 7):
        for x in range(cx - 6, cx + 7):
            d = math.hypot(x - cx, (y - cy) * 1.2)
            if d < 3: img[y, x, :3] = (255, 255, 240)
            elif d < 5.5 and img[y, x, 3] and s.ramp[y, x] is LANTERN: img[y, x, :3] = _c(LANTERN, 1)
    # glints on the bowl's water, the bowl rim's lit front arris, joints round the bowl and in the pedestal
    for (x, y) in ((-16, -68), (-6, -64), (10, -67), (18, -63)):
        px, py = P(x, y)
        _px(img, py, slice(px, px + 3), _c(WATER, 0))
    for x in range(-34, 35):
        yb = BOWL_Y + min(13, 40 - abs(x))
        px, py = P(x, yb)
        if img[py, px, 3]: _px(img, py, px, _c(STONE, 0 if abs(x) < 28 else 1))
    for k in range(-30, 31, 10):
        yb = BOWL_Y + min(13, 40 - abs(k))
        px, py = P(k, yb)
        _px(img, slice(py + 1, py + 8), px, _c(STONE, 4))
    for y in (-30, -47):
        px, py = P(-13, y)
        _px(img, py, slice(px, px + 27), _c(STONE, 4)); _px(img, py + 1, slice(px, px + 27), _c(STONE, 1))
    for x in (-7, 7):
        px, py = P(x, -52)
        _px(img, slice(py, py + 42), px, _c(STONE, 4))
    for y in range(-14, -9):                                # wet and dark where it stands in the pool
        px, py = P(-13, y)
        img[py, px:px + 27, :3] = (img[py, px:px + 27, :3] * 0.75).astype(np.uint8)
    return img


GLASSC = R("f4ffff", "c4f4f4", "86d6dc", "52a4b8", "35708e", "254a66")


def board():
    """The community board: a framed cork panel with notes pinned on it, one with a little sketch of a ship."""
    W, Hh = 48, 30
    s = Lit(W, Hh)
    s.slab(0, 0, 47, 29, 4, R("ffe4b8", "e0b47e", "b88454", "8a5a3e", "5e3a30"), 2, 0.4)   # the frame
    cork = R("f8d8a0", "e4b878", "c8945c", "9a6a46", "6e4834")
    for py in range(3, 27):
        for px in range(3, 45):
            s.put(px, py, (0, 0, 1), 2, cork, 0.0, True, float(np.sin(px * 5.3 + py * 9.1) * 0.08))
    notes = [(5, 5, 14, 15, CREAM), (17, 4, 26, 13, R("fff6c0", "ffe680", "e8c050", "a88438")),
             (29, 6, 41, 16, R("e8f8ff", "b0e0ff", "78b8e8", "5080b0")), (8, 16, 18, 25, R("ffe8f0", "ffc0d8", "e890b0", "a85a80")),
             (22, 15, 33, 25, CREAM), (35, 18, 43, 25, R("e8ffe0", "b8f0a0", "80c868", "4e8a46"))]
    for (x0, y0, x1, y1, col) in notes:
        s.slab(x0, y0, x1, y1, 3, col, 0, 0.1)
    img = s.render(shadow=0.35)
    for (x0, y0, x1, y1, col) in notes:                  # writing, and a pin on each
        for y in range(y0 + 3, y1 - 1, 2):
            _px(img, y, slice(x0 + 2, x1 - 1 - (y % 3)), _c(col, 3))
        _px(img, y0, (x0 + x1) // 2, _c(TOM, 1)); _px(img, y0 + 1, (x0 + x1) // 2, _c(TOM, 3))
    _px(img, slice(19, 22), slice(24, 31), _c(RUB, 2)); _px(img, 18, slice(26, 29), _c(RUB, 2))   # the ship sketch
    return img


def calendar():
    """The calendar: a small screen in a brass bezel, a month grid with today lit and a festival day starred."""
    W, Hh = 48, 30
    s = Lit(W, Hh)
    s.slab(0, 0, 47, 29, 4, BRASS, 2, 0.8)
    for py in range(3, 27):
        for px in range(3, 45):
            s.put(px, py, (0, 0, 1), 2, R("3a4a6a", "2c3858", "222a44", "181e34"), 0.6, True)
    img = s.render(shadow=0.3)
    _px(img, slice(4, 9), slice(4, 44), _c(HOLO, 3))      # the month bar
    _px(img, 6, slice(7, 20), _c(HOLO, 0)); _px(img, 6, slice(36, 41), _c(HOLO, 1))
    for row in range(4):
        for col in range(7):
            x, y = 5 + col * 5 + col // 2, 11 + row * 4
            c = _c(HOLO, 2) if (row + col) % 5 else _c(HOLO, 1)
            _px(img, slice(y, y + 2), slice(x, x + 3), c)
    _px(img, slice(15, 17), slice(16, 19), _c(TEALGLOW, 0))   # today
    _px(img, slice(19, 21), slice(32, 35), _c(TOM, 1))        # a festival
    _px(img, 4, 4, (255, 255, 255))
    return img


def main(out):
    s, img = basin()
    img = finish(s, img)
    Image.fromarray(sheet(water), 'RGBA').save(os.path.join(out, 'fountain_water.png'))
    Image.fromarray(sheet(spray), 'RGBA').save(os.path.join(out, 'fountain_spray.png'))
    back = np.zeros(img.shape[:2], bool); back[:OY + CY] = True   # split by height: the outline goes with its side
    r = img.copy(); r[~back] = 0
    f = img.copy(); f[back] = 0
    Image.fromarray(r, 'RGBA').save(os.path.join(out, 'fountain_rear.png'))
    Image.fromarray(f, 'RGBA').save(os.path.join(out, 'fountain_front.png'))
    Image.fromarray(column(), 'RGBA').save(os.path.join(out, 'fountain_column.png'))
    Image.fromarray(board(), 'RGBA').save(os.path.join(out, 'fountain_board.png'))
    Image.fromarray(calendar(), 'RGBA').save(os.path.join(out, 'fountain_calendar.png'))


if __name__ == '__main__':
    main(sys.argv[1] if len(sys.argv) > 1 else '.')
