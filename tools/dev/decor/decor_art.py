"""Echo Landing decorations: the full placeable set (30 Nov 2026), drawn by code to the art style guide v3.

    python3 tools/dev/decor/decor_art.py [out_dir]      (default art/decor)

Zachary on the first pass: "not stardewy, they look flat and too simple", "they still look flat with no depth",
"look at the perspective", then "redo other art so its not flat and low effort". So every piece has: big lit tops,
clearly darker fronts, near-black undersides and gaps, back parts darker, round forms shaded as volumes and seen
from above, textured surfaces and selective outlines (decor_lib.py). Nothing round (faceted edges), tables and
chairs separate, every seat in four facings, glows for lights, strips for animations.

Output: <id>.png (+ _up/_left/_right, _side, _strip, _glow, _b/_c) and manifest.json. See docs: decorations.
"""
import json, os, sys, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from decor_lib import *

OUT = sys.argv[1] if len(sys.argv) > 1 else "art/decor"
os.makedirs(OUT, exist_ok=True)
MANIFEST = []
W_ = R["wood"]; M_ = R["moon"]; T_ = R["teal"]; CR = R["cream"]; B_ = R["brass"]; CP = R["copper"]
L_ = R["leaf"]; SO = R["soil"]; BE = R["berry"]; V_ = R["violet"]; G_ = R["glow"]

def put(img, fname):
    (img.im if isinstance(img, S) else img).save(os.path.join(OUT, fname)); return fname

def save(pid, name, cat, foot, files, **flags):
    MANIFEST.append(dict(id=pid, name=name, category=cat, footprint=foot, files=files,
                         **{k: v for k, v in flags.items() if v is not None}))

def add_glow(pid, w, h, rad, centre=None):
    f = put(glow(w, h, w / 2, h / 2, rad), f"{pid}_glow.png")
    MANIFEST[-1]["files"].append(f); MANIFEST[-1]["light"] = True
    if centre: MANIFEST[-1]["glow_centre"] = list(centre)

def simple(pid, name, cat, draw, w=24, h=48, frames=1, foot=None, **kw):
    fr = [sel_outline(draw(i)) for i in range(frames)]
    files = [put(fr[0], f"{pid}.png")]
    if frames > 1:
        files.append(put(strip(fr), f"{pid}_strip.png")); kw["anim_frames"] = frames
    save(pid, name, cat, foot or [max(1, w // 24), 1], files, **kw)
    return fr

# ======================================================================== FLOORS (24 x 24, seamless, no outline)
def wp(s, x, y, c): s.p(x % 24, y % 24, c)

def el(s, x0, y0, w, h, rp, b, rnd=None, chips=0, cut=False):
    """One brick / tile / plate / stone: lit top and left, darker bottom and right, a joint below and right."""
    for y in range(h - 1):
        for x in range(w - 1):
            if cut and x in (0, w - 2) and y in (0, h - 2): continue
            c = rp[b]
            if y == 0 or x == 0: c = rp[min(4, b + 1)]
            if y == h - 2 or x == w - 2: c = rp[max(0, b - 1)]
            wp(s, x0 + x, y0 + y, c)
    if rnd:
        for _ in range(chips):
            cx, cy = x0 + rnd.randrange(1, max(2, w - 3)), y0 + rnd.randrange(1, max(2, h - 2))
            wp(s, cx, cy, rp[max(0, b - 1)]); wp(s, cx + 1, cy, rp[max(0, b - 1)])

def fl_deck(v):
    s = S(24, 24); s.r(0, 0, 23, 23, M_[1]); rnd = random.Random(10 + v)
    for py in (0, 12):
        for px in (0, 12):
            b = 3 if (px + py + v * 12) % 24 == 0 else 2
            el(s, px, py, 12, 12, M_, b)
            for rx, ry in ((px + 2, py + 2), (px + 8, py + 8)):
                wp(s, rx, ry, CP[3]); wp(s, rx + 1, ry, CP[2]); wp(s, rx, ry + 1, CP[2]); wp(s, rx + 1, ry + 1, CP[1])
            for i in range(3):                                   # raised tread bars
                wp(s, px + 4 + i * 2, py + 4, M_[min(4, b + 1)]); wp(s, px + 4 + i * 2, py + 5, M_[b - 1])
    if v: wp(s, 15, 19, M_[1]); wp(s, 16, 19, M_[1]); wp(s, 17, 18, M_[1])
    return s

def fl_grate(v):
    s = S(24, 24); s.r(0, 0, 23, 23, M_[2])
    for y in range(0, 24, 4):
        for x in range(0, 24, 6):
            wp(s, x, y, M_[3]); [wp(s, x + i, y, M_[3]) for i in range(6)]
            for i in range(1, 5):                                    # slot: dark depth, lit far lip
                wp(s, x + i, y + 1, M_[0]); wp(s, x + i, y + 2, INK[0] if not (v and (x + y) % 12 == 0) else CP[1])
            wp(s, x + 5, y + 1, M_[1]); wp(s, x + 5, y + 2, M_[1]); wp(s, x, y + 3, M_[2])
            for i in range(6): wp(s, x + i, y + 3, M_[2])
    return s

def fl_pavers(v):
    s = S(24, 24); s.r(0, 0, 23, 23, CR[1]); rnd = random.Random(20 + v)
    for row in range(3):
        off = 6 if row % 2 else 0
        for col in range(2):
            el(s, col * 12 + off, row * 8, 12, 8, CR, rnd.choice([2, 2, 3]), rnd, chips=rnd.randrange(0, 2))
    return s

def fl_cobbles(v):
    s = S(24, 24); s.r(0, 0, 23, 23, M_[1]); rnd = random.Random(8 + v * 31)
    stones = [(0, 0, 9, 7), (9, 0, 8, 8), (17, 0, 7, 7), (0, 7, 7, 9), (7, 8, 9, 8), (16, 7, 8, 9),
              (0, 16, 9, 8), (9, 16, 7, 8), (16, 16, 8, 8)]
    for (x0, y0, w, h) in stones:
        fam = M_ if rnd.random() < 0.75 else SO
        b = 3 if fam is M_ else 3
        for y in range(h - 1):
            for x in range(w - 1):
                if (x in (0, w - 2)) and (y in (0, h - 2)): continue
                c = fam[b - 1]
                if y <= 1 or x == 0: c = fam[b]
                if y == 0 and 1 <= x <= w // 2: c = fam[b + 1]
                if y >= h - 3 and x >= 2: c = fam[b - 2]
                wp(s, x0 + x, y0 + y, c)
        if rnd.random() < 0.3: wp(s, x0 + w - 1, y0 + h - 1, L_[2])
    return s

def fl_brick(v):
    s = S(24, 24); s.r(0, 0, 23, 23, CR[2]); rnd = random.Random(3 + v * 17)
    for row in range(6):
        off = 4 if row % 2 else 0
        for col in range(3):
            fam = CP if rnd.random() < 0.7 else SO
            mid = fam[2] if fam is CP else fam[3]; lo = fam[1] if fam is CP else fam[2]; hi = fam[3] if fam is CP else fam[4]
            x0, y0 = col * 8 + off, row * 4
            for y in range(3):
                for x in range(7):
                    c = mid
                    if y == 0 and x < 6: c = hi
                    if y == 2 and x >= 4: c = lo
                    wp(s, x0 + x, y0 + y, c)
            if rnd.random() < 0.3: wp(s, x0 + rnd.randrange(1, 5), y0 + 1, lo)
            for x in range(8): wp(s, x0 + x, y0 + 3, CR[1] if x >= 3 else CR[2])
            for y in range(3): wp(s, x0 + 7, y0 + y, CR[1])
    return s

def fl_basket(v):
    s = S(24, 24); s.r(0, 0, 23, 23, CP[1])
    for by in range(2):
        for bx in range(2):
            horiz = (bx + by + v) % 2 == 0
            for i in range(2):
                if horiz: el(s, bx * 12, by * 12 + i * 6, 12, 6, CP, 2)
                else: el(s, bx * 12 + i * 6, by * 12, 6, 12, CP, 2)
    return s

def fl_parquet(v):
    s = S(24, 24); s.r(0, 0, 23, 23, W_[1]); rnd = random.Random(40 + v)
    for by in range(2):
        for bx in range(2):
            horiz = (bx + by) % 2 == 0
            for i in range(3):
                b = 3 if (i + bx + v) % 3 else 2
                if horiz: x0, y0, w, h = bx * 12, by * 12 + i * 4, 12, 4
                else: x0, y0, w, h = bx * 12 + i * 4, by * 12, 4, 12
                el(s, x0, y0, w, h, W_, b)
                for _ in range(2):                                    # grain
                    if horiz: gx, gy = x0 + rnd.randrange(2, 8), y0 + 1; [wp(s, gx + k, gy, W_[b - 1]) for k in range(3)]
                    else: gx, gy = x0 + 1, y0 + rnd.randrange(2, 8); [wp(s, gx, gy + k, W_[b - 1]) for k in range(3)]
    return s

def fl_dusk(v):
    s = S(24, 24); rnd = random.Random(50 + v)
    dk = [INK[0], W_[0], W_[1], W_[2], W_[3]]
    seams = [(3, 15), (9, 21), (0, 12), (6, 18)]
    for row in range(4):
        y0 = row * 6; a = seams[(row + v) % 4]
        bounds = [a[0], a[1], a[0] + 24]
        for i in range(2):
            x0 = bounds[i]; w = bounds[i + 1] - x0
            el(s, x0, y0, w, 6, dk, 3 if (row + i) % 2 else 2)
            gx = x0 + rnd.randrange(2, max(3, w - 6)); [wp(s, gx + k, y0 + 2, dk[2] if (row + i) % 2 else dk[1]) for k in range(5)]
    kx = 7 + v * 9; wp(s, kx, 14, V_[1]); wp(s, kx + 1, 14, V_[1])
    return s

def fl_moss(v):
    s = S(24, 24); s.r(0, 0, 23, 23, M_[1]); rnd = random.Random(60 + v)
    for ty in (0, 12):
        for tx in (0, 12):
            el(s, tx, ty, 12, 12, M_, 3 if (tx + ty) % 24 == 0 else 2)
    for _ in range(5):                                               # moss tufts in the joints and on the stone
        x, y = rnd.choice([11, 23, rnd.randrange(24)]), rnd.randrange(24)
        wp(s, x, y, L_[2]); wp(s, x + 1, y, L_[3]); wp(s, x, y + 1, L_[1]); wp(s, x + 1, y - 1, L_[4] if rnd.random() < 0.5 else L_[3])
    return s

def fl_glowstrip(f):
    s = S(24, 24); s.r(0, 0, 23, 23, CR[1])
    for tx in (0, 12):
        el(s, tx, 0, 12, 10, CR, 3); el(s, tx, 14, 12, 10, CR, 3)
    s.r(0, 10, 23, 10, INK[1]); s.r(0, 11, 23, 12, T_[1]); s.r(0, 13, 23, 13, CR[3])     # recessed channel
    s.r(0, 11, 23, 11, T_[2])
    for x in range(24):
        d = (x - f * 6) % 24
        if d < 6: s.p(x, 12, G_[4]); s.p(x, 11, G_[3] if d not in (0, 5) else T_[3])
    return s

def fl_marble(v):
    s = S(24, 24); s.r(0, 0, 23, 23, CR[2])
    for ty in (0, 12):
        for tx in (0, 12): el(s, tx, ty, 12, 12, CR, 3)
    for i in range(8):
        wp(s, 2 + i + v * 5, 3 + i, CR[1]); wp(s, 3 + i + v * 5, 3 + i, CR[2])
        wp(s, 14 + i, 13 + i - v * 6, CR[1])
    for i in range(3): wp(s, 9 + i + v * 5, 9 - i, V_[4])
    return s

def fl_checker(v):
    s = S(24, 24)
    for ty in (0, 12):
        for tx in (0, 12):
            el(s, tx, ty, 12, 12, CR if ((tx + ty) // 12) % 2 == 0 else T_, 3)
    if v: wp(s, 15, 4, T_[2]); wp(s, 16, 4, T_[2])
    return s

def fl_diamond(v):
    s = S(24, 24)
    for ty in (0, 12):
        for tx in (0, 12): el(s, tx, ty, 12, 12, CR, 3)
    for (cx, cy) in ((0, 0), (12, 0), (0, 12), (12, 12)):
        for dy in range(-3, 4):
            k = 3 - abs(dy)
            for dx in range(-k, k + 1):
                c = B_[4] if (dx <= 0 and dy <= 0) else B_[3] if (dx <= 0 or dy <= 0) else B_[1]
                if abs(dx) + abs(dy) == 3: c = B_[2] if (dx < 0 or dy < 0) else B_[0]
                wp(s, cx + dx, cy + dy, c)
    if v: wp(s, 6, 5, CR[2]); wp(s, 7, 5, CR[2])
    return s

def fl_gravel(v):
    s = S(24, 24); s.r(0, 0, 23, 23, SO[1]); rnd = random.Random(70 + v)
    for _ in range(40):
        x, y = rnd.randrange(24), rnd.randrange(24)
        fam = rnd.choice([M_, M_, SO])
        b = 3
        w = rnd.choice([2, 3, 3])
        for i in range(w):
            wp(s, x + i, y, fam[b + 1] if i == 0 else fam[b]); wp(s, x + i, y + 1, fam[b - 1])
        wp(s, x + w - 1, y + 1, fam[b - 2])
    return s

for pid, name, fn in [("deck_plating", "Deck plating", fl_deck), ("grated_deck", "Grated deck", fl_grate),
                      ("regolith_pavers", "Regolith pavers", fl_pavers), ("crater_cobbles", "Crater cobbles", fl_cobbles),
                      ("brick_path", "Brick path", fl_brick), ("basketweave_brick", "Basketweave brick", fl_basket),
                      ("parquet", "Parquet", fl_parquet), ("duskwood_boards", "Duskwood boards", fl_dusk),
                      ("moss_tiles", "Moss tiles", fl_moss), ("marble", "Marble", fl_marble),
                      ("checker_tile", "Checker tile", fl_checker), ("diamond_tile", "Diamond tile", fl_diamond),
                      ("gravel_bed", "Gravel bed", fl_gravel)]:
    save(pid, name, "flooring", [1, 1], [put(fn(0), f"{pid}.png"), put(fn(1), f"{pid}_b.png")], floor=True)
fr = [fl_glowstrip(i) for i in range(4)]
save("glow_strip_path", "Glow-strip path", "flooring", [1, 1],
     [put(fr[0], "glow_strip_path.png"), put(strip(fr), "glow_strip_path_strip.png")], floor=True, anim_frames=4)

# ======================================================================== FENCES (24 x 48: alone, east, west, both)
JOINS = ((0, 0), (0, 1), (1, 0), (1, 1))

def seamless(s, west, east, y0=0, y1=47):
    """Joined sides carry the interior to the tile edge, so a row has no seams."""
    for y in range(y0, y1 + 1):
        if east:
            c = s.g(18, y)
            for x in range(19, 24):
                if s.g(x, y)[3] or c[3]: s.p(x, y, c)
        if west:
            c = s.g(5, y)
            for x in range(0, 5):
                if s.g(x, y)[3] or c[3]: s.p(x, y, c)

def rails(s, west, east, ys, rp, h=4):
    for a, b, on in ((0, 9, west), (14, 23, east)):
        if not on: continue
        for y in ys:
            s.r(a, y, b, y, rp[4]); s.r(a, y + 1, b, y + 1, rp[3])           # lit top face
            s.r(a, y + 2, b, y + h - 1, rp[2]); s.r(a, y + h - 1, b, y + h - 1, rp[1])
            s.r(a, y + h, b, y + h, INK[0])                                  # shadow under the rail

def fence_frames(kind):
    out = []
    for west, east in JOINS:
        s = S(24, 48); joined = west or east
        x0 = 0 if west else 2; x1 = 23 if east else 21
        if kind == "guard_rail":
            rails(s, west, east, (27, 36), M_, 3)
            post(s, 9, 14, 22, 45, M_); s.r(9, 26, 14, 26, T_[3]); s.r(9, 27, 14, 27, T_[1])
            s.r(10, 22, 13, 22, M_[4])
        elif kind == "glass_panel":
            for a, b, on in ((0, 9, west), (14, 23, east)):
                if on:
                    glass(s, a, 21, b, 41)
                    s.r(a, 19, b, 19, M_[4]); s.r(a, 20, b, 20, M_[2]); s.r(a, 42, b, 43, M_[1]); s.r(a, 44, b, 44, INK[0])
            post(s, 9, 14, 17, 45, M_, cap=3)
        elif kind == "steel_fence":
            rails(s, west, east, (24, 38), M_, 3)
            for a, on in ((2, west), (17, east)):
                if on:
                    for x in (a, a + 4): post(s, x, x + 1, 22, 44, M_, cap=1)
            post(s, 9, 14, 20, 45, M_, cap=3)
            s.poly([(9, 20), (11, 17), (12, 17), (14, 20)], M_[3]); s.poly([(12, 17), (14, 20), (12, 20)], M_[1])
        elif kind == "duskwood_fence":
            rails(s, west, east, (26, 35), W_, 4)
            s.r(9, 18, 14, 20, W_[3]); s.r(9, 18, 14, 18, W_[4]); s.r(9, 18, 9, 20, W_[4])
            s.r(9, 21, 14, 45, W_[2]); s.r(9, 21, 10, 45, W_[3]); s.r(13, 21, 14, 45, W_[1]); s.r(14, 21, 14, 45, W_[0])
            s.r(9, 21, 14, 21, W_[1])
            for y in (24, 33, 41): s.r(11, y, 12, y + 1, W_[1])
            for y in (28, 37): s.p(11, y, M_[3]); s.p(12, y, M_[1])
        elif kind == "low_planter_wall":
            soil_box(s, x0, x1, 30, 6, 10, CR, soil=False, frontrp=[CR[0], CR[1], CR[2], CR[2], CR[3]])
            for x in range(x0 + 1, x1, 5): s.r(x, 37, x, 44, CR[1])
            puff_foliage(s, [(x0 + 5, 29, 5, 1), (x1 - 5, 29, 5, 1), (12, 31, 6, 0)], L_, 5 + west * 3 + east * 7)
            if joined: seamless(s, west, east, 34, 47)
        elif kind == "hedge":
            # one continuous mass: joined sides get puffs centred on the tile edge so neighbours overlap
            back = [(12, 20, 7, 1)] + ([(0, 21, 7, 1)] if west else [(6, 22, 6, 1)]) + ([(24, 21, 7, 1)] if east else [(18, 22, 6, 1)])
            front = [(12, 32, 8, 0)] + ([(0, 32, 8, 0)] if west else [(6, 32, 6, 0)]) + ([(24, 32, 8, 0)] if east else [(18, 32, 6, 0)])
            puff_foliage(s, back + front, L_, 11, tint=T_)
            for x in range(24):
                for y in range(48):
                    if (x < x0 or x > x1) and s.g(x, y)[3]: s.p(x, y, CLEAR)
            for y in range(37, 45): ao(s, x0, y, x1, y)
            s.r(x0 + (0 if west else 2), 43, x1 - (0 if east else 2), 45, SO[1]); s.r(x0 + (0 if west else 2), 43, x1 - (0 if east else 2), 43, SO[2])
        elif kind == "hazard_barrier":
            s.r(x0, 28, x1, 29, B_[4]); s.r(x0, 30, x1, 35, B_[3])
            for x in range(x0, x1 + 1):
                for y in range(30, 36):
                    if ((x + y) // 3) % 2: s.p(x, y, INK[1] if y < 35 else INK[0])
            s.r(x0, 35, x1, 35, B_[1]); s.r(x0, 36, x1, 36, INK[0])
            for lx in ((5, 16) if not joined else (10,)):
                post(s, lx, lx + 2, 36, 42, M_, cap=1); slab(s, lx - 2, lx + 4, 42, 2, 2, M_, k=1)
        out.append(sel_outline(s))
    return out

def gate_frames(kind):
    rp = M_ if kind == "steel_gate" else W_
    out = []
    for opened in (0, 1):
        s = S(24, 48)
        if not opened:
            s.r(0, 24, 23, 24, rp[4]); s.r(0, 25, 23, 27, rp[2]); s.r(0, 27, 23, 27, rp[1]); s.r(0, 28, 23, 28, INK[0])
            s.r(0, 38, 23, 38, rp[3]); s.r(0, 39, 23, 40, rp[2]); s.r(0, 41, 23, 41, INK[0])
            for x in (2, 7, 12, 17):
                post(s, x, x + 2, 20, 44, rp, cap=2)
                if kind == "duskwood_gate": s.poly([(x, 20), (x + 1, 18), (x + 2, 20)], rp[3])
            for i in range(9): s.r(3 + i * 2, 37 - i, 4 + i * 2, 38 - i, rp[1])      # brace
            s.r(20, 31, 21, 33, B_[3]); s.p(20, 31, B_[4])                            # latch
        else:
            post(s, 0, 3, 20, 44, rp, cap=2)                                         # swung open, edge-on
            for y in (25, 39): s.r(0, y, 3, y, rp[4])
            s.r(4, 26, 5, 42, rp[0])
        out.append(sel_outline(s))
    return out

for pid, name in [("guard_rail", "Guard rail"), ("glass_panel", "Glass panel"), ("steel_fence", "Steel fence"),
                  ("duskwood_fence", "Duskwood fence"), ("low_planter_wall", "Low planter wall"), ("hedge", "Hedge"),
                  ("hazard_barrier", "Hazard barrier")]:
    fr = fence_frames(pid)
    save(pid, name, "fences", [1, 1], [put(fr[0], f"{pid}.png"), put(strip(fr), f"{pid}_strip.png")], fence=True,
         note="strip: alone, joined east, joined west, joined both ways (rows; north-south runs are posts stacked)")
for pid, name in [("steel_gate", "Steel gate"), ("duskwood_gate", "Duskwood gate")]:
    fr = gate_frames(pid)
    save(pid, name, "fences", [1, 1], [put(fr[0], f"{pid}.png"), put(strip(fr), f"{pid}_strip.png")], gate=True,
         note="strip: closed, open")

# ======================================================================== LIGHTING
def d_lumen_post(f):
    s = S(24, 48)
    post(s, 9, 14, 12, 44, CR, cap=1); s.r(9, 20, 14, 21, T_[2]); s.r(9, 20, 14, 20, T_[3]); s.r(9, 34, 14, 35, T_[2])
    slab(s, 6, 17, 41, 3, 2, M_, k=1)
    slab(s, 6, 17, 2, 3, 2, M_, k=1)                                   # lamp head: lit cap, glowing lens below
    s.r(7, 7, 16, 11, G_[3]); s.r(8, 8, 15, 10, G_[4]); s.r(7, 11, 16, 11, G_[2]); s.r(7, 12, 16, 12, INK[0])
    return s

def d_firefly(f):
    s = S(24, 48)
    s.r(7, 26, 16, 44, T_[4]); s.r(13, 26, 16, 44, T_[3]); s.r(16, 27, 16, 44, T_[2])     # glass: lit left, tinted right
    s.r(7, 43, 16, 44, T_[2]); s.r(8, 27, 8, 41, CR[4])
    s.r(8, 39, 15, 42, L_[2]); s.r(9, 39, 12, 39, L_[3])                                  # moss in the bottom
    slab(s, 6, 17, 21, 3, 3, W_, k=1)                                                     # cork lid
    s.r(9, 19, 14, 20, SO[2]); s.r(10, 19, 13, 19, SO[3])
    pts = [[(10, 31), (13, 35), (11, 38)], [(11, 30), (12, 36), (9, 37)], [(12, 32), (10, 34), (13, 38)], [(11, 33), (13, 35), (10, 39)]][f]
    for x, y in pts: s.r(x, y, x + 1, y, B_[4]); s.p(x, y - 1, B_[3]); s.p(x + 1, y + 1, B_[2])
    return s

def d_wall_lamp(f):
    s = S(24, 24)
    s.r(10, 15, 13, 21, B_[1]); s.r(10, 15, 11, 21, B_[2]); slab(s, 8, 15, 19, 2, 2, B_, k=1)   # bracket and plate
    s.poly([(5, 4), (18, 4), (16, 14), (7, 14)], CR[3]); s.poly([(5, 4), (9, 4), (10, 14), (7, 14)], CR[4])
    s.poly([(14, 4), (18, 4), (16, 14), (13, 14)], CR[2])
    s.r(6, 2, 17, 4, CR[4]); s.r(7, 3, 16, 4, CR[1])                                      # into the shade from above
    s.r(7, 13, 16, 15, B_[4]); s.r(9, 15, 14, 15, B_[3])
    return s

def d_string_lights(f):
    s = S(48, 24)
    pts = [(1, 4), (12, 9), (24, 4), (36, 9), (46, 4)]
    for a, b in zip(pts, pts[1:]): s.ln([a, b], INK[2])
    cols = [BE, B_, T_, G_]
    for i, x in enumerate(range(4, 46, 6)):
        seg = x % 24; y = 4 + (5 * (seg if seg <= 12 else 24 - seg)) // 12 + 1
        rp = cols[(i + f) % 4]; on = (i + f) % 2 == 0
        s.r(x - 1, y, x + 1, y, M_[2])
        s.r(x - 1, y + 1, x + 1, y + 4, rp[3] if on else rp[2]); s.r(x + 1, y + 1, x + 1, y + 4, rp[2] if on else rp[1])
        s.p(x - 1, y + 1, CR[4] if on else rp[3]); s.r(x - 1, y + 5, x + 1, y + 5, rp[1])
    return s

def d_beacon(f):
    s = S(24, 48)
    slab(s, 5, 18, 34, 4, 6, M_, k=2)
    for x in range(6, 18):
        for y in range(39, 43):
            if ((x + y) // 2) % 2: s.p(x, y, INK[1])
            else: s.p(x, y, B_[3])
    lit = f == 0; rp = CP if lit else SO
    s.poly([(7, 35), (16, 35), (15, 24), (8, 24)], rp[2]); s.poly([(7, 35), (11, 35), (11, 24), (8, 24)], rp[3])
    s.r(8, 23, 15, 24, B_[4] if lit else rp[3]); s.r(9, 26, 10, 31, B_[4] if lit else rp[4])
    s.r(14, 25, 15, 34, rp[1])
    return s

def d_quartz_lamp(f):
    s = S(24, 48)
    slab(s, 5, 18, 37, 4, 4, W_, k=2)
    crystal(s, 9, 15, 38, 12, [V_[2], G_[2], G_[3], CR[4], CR[4]])
    crystal(s, 5, 9, 38, 25, V_); crystal(s, 15, 19, 38, 28, [G_[0], G_[1], G_[2], G_[3], G_[4]])
    return s

def d_moss_sconce(f):
    s = S(24, 24)
    s.r(4, 17, 19, 17, W_[4]); s.r(4, 18, 19, 19, W_[2]); s.r(4, 20, 19, 20, W_[0])        # shelf: lit top
    s.r(6, 21, 7, 23, W_[1]); s.r(16, 21, 17, 23, W_[1])
    dome(s, 12, 12, 7, 5.5, T_, lift=0.2)
    for x, y in ((9, 9), (14, 11), (11, 14)): s.p(x, y, G_[4]); s.p(x + 1, y, T_[4])
    s.r(5, 16, 7, 20, L_[2]); s.r(17, 16, 18, 19, L_[1])                                   # trailing moss
    return s

def d_desk_lamp(f):
    s = S(24, 48)
    slab(s, 4, 13, 40, 3, 2, B_, k=1)
    for i in range(10): s.r(8 + i, 39 - i, 9 + i, 39 - i, B_[2]); s.p(8 + i, 39 - i, B_[3])
    s.r(17, 23, 18, 30, B_[2]); s.r(17, 23, 17, 30, B_[3])
    s.poly([(12, 23), (21, 23), (20, 18), (14, 18)], T_[3]); s.poly([(12, 23), (15, 23), (16, 18), (14, 18)], T_[4])
    s.poly([(18, 23), (21, 23), (20, 18), (18, 18)], T_[1])
    s.r(13, 23, 20, 24, B_[4]); s.r(15, 25, 18, 25, B_[3])
    return s

def d_paper_lantern(f):
    s = S(24, 48)
    post(s, 11, 12, 30, 43, W_, cap=1); slab(s, 7, 16, 42, 2, 2, W_, k=1)
    # square paper box seen from above: lit top with the frame, glowing sides, darker right side
    s.r(5, 10, 18, 12, BE[4]); s.r(6, 10, 17, 10, CR[4]); s.r(5, 13, 18, 28, BE[3])
    s.r(5, 13, 9, 28, BE[4]); s.r(15, 13, 18, 28, BE[2]); s.r(18, 13, 18, 28, BE[1])
    for y in (18, 23): s.r(5, y, 18, y, BE[1])
    s.r(11, 13, 12, 28, BE[2]); s.r(7, 15, 8, 20, CR[4])
    s.r(6, 8, 17, 9, W_[3]); s.r(6, 8, 17, 8, W_[4]); s.r(6, 29, 17, 30, W_[1])
    return s

def d_neon(f):
    s = S(48, 24)
    s.r(1, 1, 46, 21, V_[0]); s.r(1, 1, 46, 2, V_[2]); s.r(1, 3, 2, 21, V_[1]); s.r(45, 3, 46, 21, INK[0])
    s.r(3, 4, 44, 19, V_[1])
    for x in range(4, 44, 6): s.p(x, 5, V_[0]); s.p(x, 18, V_[0])                        # mounting bolts
    c1 = (BE[4], BE[3]); c2 = (G_[4], G_[3]) if f == 0 else (V_[2], V_[2])
    def tube(pts, c):
        s.ln(pts, c[1]); s.ln([(x - 0, y - 1) for x, y in pts], c[0])
    tube([(10, 17), (10, 9), (14, 5), (18, 9), (18, 17), (10, 17)], c1)
    tube([(10, 14), (7, 17)], c1); tube([(18, 14), (21, 17)], c1)
    for x in range(26, 44, 6): tube([(x, 16), (x + 3, 7), (x + 6, 16)], c2)
    return s

simple("floor_lamp", "Floor lamp", "lighting", lambda f: p_floor_lamp()); add_glow("floor_lamp", 72, 72, 22, (12, 11))
simple("lumen_post", "Lumen post", "lighting", d_lumen_post); add_glow("lumen_post", 72, 72, 24, (12, 9))
simple("glow_lantern", "Glow-lantern", "lighting", lambda f: p_glow_lantern()); add_glow("glow_lantern", 72, 72, 18, (12, 28))
simple("everlight_firefly_jar", "Everlight firefly jar", "lighting", d_firefly, frames=4); add_glow("everlight_firefly_jar", 48, 48, 14, (12, 34))
simple("wall_lamp", "Wall lamp", "lighting", d_wall_lamp, h=24, wall=True); add_glow("wall_lamp", 72, 72, 18, (12, 12))
simple("string_lights", "String lights", "lighting", d_string_lights, w=48, h=24, frames=2, wall=True); add_glow("string_lights", 96, 48, 26, (24, 10))
simple("hazard_beacon", "Hazard beacon", "lighting", d_beacon, frames=2); add_glow("hazard_beacon", 48, 48, 16, (12, 29))
simple("quartz_crystal_lamp", "Quartz crystal lamp", "lighting", d_quartz_lamp); add_glow("quartz_crystal_lamp", 72, 72, 18, (12, 26))
simple("glow_moss_sconce", "Glow-moss sconce", "lighting", d_moss_sconce, h=24, wall=True); add_glow("glow_moss_sconce", 48, 48, 14, (12, 12))
simple("desk_lamp", "Desk lamp", "lighting", d_desk_lamp); add_glow("desk_lamp", 48, 48, 14, (17, 25))
simple("moogli_paper_lantern", "Moogli paper lantern", "lighting", d_paper_lantern); add_glow("moogli_paper_lantern", 72, 72, 18, (12, 20))
simple("neon_sign", "Neon sign", "lighting", d_neon, w=48, h=24, frames=2, wall=True); add_glow("neon_sign", 96, 48, 26, (24, 12))

# ======================================================================== SEATING AND TABLES
def chair(facing, fr, st, padded=True):
    """A chair in the depth style. fr: frame ramp, st: seat ramp. 24 x 48, facing down/up/left."""
    s = S(24, 48)
    if facing == "down":
        leg(s, 7, 34, 41, fr, back=True); leg(s, 15, 34, 41, fr, back=True)
        for x in (4, 18): s.r(x, 6, x + 1, 26, fr[2]); s.r(x, 6, x, 26, fr[3]); s.r(x + 1, 6, x + 1, 26, fr[1])
        s.r(4, 4, 19, 6, fr[3]); s.r(4, 4, 19, 4, fr[4]); s.r(4, 6, 19, 6, fr[1])
        if padded:
            s.r(6, 7, 17, 20, st[2]); s.r(6, 7, 17, 8, st[3]); s.r(6, 9, 7, 19, st[3]); s.r(16, 9, 17, 20, st[1]); s.r(6, 19, 17, 20, st[1])
            for x, y in ((9, 12), (14, 12), (11, 16)): s.p(x, y, st[0]); s.p(x - 1, y - 1, st[3])
        else:
            for y in (8, 13): s.r(6, y, 17, y + 2, fr[2]); s.r(6, y, 17, y, fr[3]); s.r(6, y + 3, 17, y + 3, INK[0])
        slab(s, 3, 20, 21, 10, 3, st, k=2); s.r(4, 21, 19, 22, st[1]); s.r(5, 24, 9, 25, st[4])
        leg(s, 3, 34, 45, fr, w=3); leg(s, 18, 34, 45, fr, w=3)
    elif facing == "up":
        leg(s, 4, 34, 42, fr, back=True); leg(s, 17, 34, 42, fr, back=True)               # far (front) legs, dark
        slab(s, 3, 20, 20, 9, 3, st, k=2)                                                  # seat seen past the back
        for x in (4, 18): s.r(x, 6, x + 1, 33, fr[2]); s.r(x, 6, x, 33, fr[3]); s.r(x + 1, 6, x + 1, 33, fr[1])
        s.r(4, 4, 19, 6, fr[3]); s.r(4, 4, 19, 4, fr[4])
        s.r(6, 7, 17, 22, fr[1]); s.r(6, 7, 17, 7, fr[2]); s.r(6, 22, 17, 22, fr[0])         # back of the backrest
        for y in (11, 16): s.r(7, y, 16, y, fr[0])
        leg(s, 4, 34, 45, fr, w=2); leg(s, 17, 34, 45, fr, w=2)
    else:  # left: the sitter faces left, the back is on the right
        leg(s, 14, 34, 42, fr, back=True); leg(s, 6, 34, 42, fr, back=True)
        slab(s, 3, 18, 22, 10, 3, st, k=2); s.r(5, 25, 9, 26, st[4])
        s.r(15, 6, 18, 33, fr[1]); s.r(15, 6, 15, 33, fr[2]); s.r(15, 4, 18, 6, fr[3]); s.r(15, 4, 18, 4, fr[4])   # back edge-on
        if padded: s.r(14, 8, 14, 22, st[1])
        leg(s, 3, 34, 45, fr, w=2); leg(s, 16, 34, 45, fr, w=2)
    return sel_outline(s)

def bench(facing, W, fr, st, back=True):
    if facing in ("down", "up"):
        s = S(W, 48)
        if facing == "down":
            for x in (8, W - 11): leg(s, x, 37, 43, fr, back=True)
            if back:
                for x in (4, W - 6): s.r(x, 6, x + 1, 24, fr[2]); s.r(x, 6, x, 24, fr[3]); s.r(x + 1, 6, x + 1, 24, fr[1])
                s.r(4, 5, W - 5, 6, fr[3]); s.r(4, 5, W - 5, 5, fr[4])
                for i, y in enumerate((8, 15)):
                    plank(s, 6, y, W - 7, y + 4, [st[0], st[1], st[1], st[2], st[3]], 10 + i); s.r(6, y + 5, W - 7, y + 6, INK[0])
                s.r(6, 22, W - 7, 24, INK[0])
            ys = (25, 29, 33) if back else (21, 25, 29, 33)
            for i, y in enumerate(ys):
                plank(s, 3, y, W - 4, y + 2, st, 20 + i, knots=(i == 1)); s.r(3, y + 3, W - 4, y + 3, st[1])
            if back: s.r(3, 25, W - 4, 25, st[2])
            s.r(3, 37, W - 4, 38, st[1]); s.r(3, 37, W - 4, 37, st[2]); s.r(3, 39, W - 4, 39, INK[0])
            for x0 in (1, W - 5):
                if back:
                    s.r(x0, 20, x0 + 3, 22, fr[4]); s.r(x0, 23, x0 + 3, 39, fr[1]); s.r(x0, 23, x0, 39, fr[2])
                leg(s, x0, 40, 45, fr, w=4)
        else:
            for x in (1, W - 5): leg(s, x, 37, 43, fr, back=True)
            ys = (21, 25, 29, 33)
            for i, y in enumerate(ys):
                plank(s, 3, y, W - 4, y + 2, st, 30 + i); s.r(3, y + 3, W - 4, y + 3, st[1])
            if back:
                for x in (4, W - 6): s.r(x, 10, x + 1, 38, fr[2]); s.r(x, 10, x, 38, fr[3])
                s.r(4, 9, W - 5, 10, fr[4])
                s.r(6, 11, W - 7, 30, fr[1]); s.r(6, 11, W - 7, 11, fr[2])
                for y in (16, 23): s.r(6, y, W - 7, y, fr[0])
            s.r(3, 37, W - 4, 38, st[1]); s.r(3, 39, W - 4, 39, INK[0])
            for x0 in (1, W - 5): leg(s, x0, 40, 45, fr, w=4)
        return sel_outline(s)
    s = S(24, 72)                                       # turned: runs up and down, sitter faces left
    for y in (24, 60): leg(s, 14, y + 2, y + 9, fr, back=True)
    for i, y in enumerate(range(16, 58, 4)):
        s.r(4, y, 15, y + 2, st[3]); s.r(4, y, 15, y, st[4]); s.r(4, y + 3, 15, y + 3, st[1])
    s.r(4, 58, 15, 60, st[1]); s.r(4, 61, 15, 61, INK[0])
    if back:
        s.r(16, 8, 19, 60, fr[1]); s.r(16, 8, 16, 60, fr[2]); s.r(16, 6, 19, 8, fr[3]); s.r(16, 6, 19, 6, fr[4])
    for y in (18, 54): s.r(3, y, 5, y + 1, fr[3])
    leg(s, 4, 62, 69, fr, w=3); leg(s, 13, 62, 69, fr, w=3)
    return sel_outline(s)

def facings(pid, name, cat, foot, fs, **kw):
    files = [put(fs["down"], f"{pid}.png"), put(fs["up"], f"{pid}_up.png"), put(fs["left"], f"{pid}_left.png"),
             put(fs["right"], f"{pid}_right.png")]
    save(pid, name, cat, foot, files, seat=True, facings=["down", "up", "left", "right"], **kw)

fs = {"down": p_patio_chair(), "up": chair("up", M_, T_), "left": chair("left", M_, T_)}; fs["right"] = mirror(fs["left"])
facings("patio_chair", "Patio chair", "seating", [1, 1], fs)
fs = {k: chair(k, B_, BE) for k in ("down", "up", "left")}; fs["right"] = mirror(fs["left"])
facings("bistro_chair", "Bistro chair", "seating", [1, 1], fs)
for pid, name, fr, st, back in [("park_bench", "Park bench", T_, W_, True), ("duskwood_bench", "Duskwood bench", W_, V_, True),
                                 ("picnic_bench", "Picnic bench", W_, W_, False)]:
    fs = {"down": p_park_bench() if pid == "park_bench" else bench("down", 48, fr, st, back),
          "up": bench("up", 48, fr, st, back), "left": bench("left", 48, fr, st, back)}
    fs["right"] = mirror(fs["left"])
    facings(pid, name, "seating", [2, 1], fs, note="left/right are 24x72 (the bench turned, 1x2)")

def d_stool(f):
    s = S(24, 48)
    for x in (7, 15): leg(s, x, 34, 42, M_, back=True)
    dome(s, 12, 29, 8, 4.5, CP, lift=0.15, under=CP[0])
    s.r(5, 33, 19, 34, CP[1]); s.r(5, 35, 19, 35, INK[0])
    leg(s, 5, 35, 45, M_, w=2); leg(s, 17, 35, 45, M_, w=2); s.r(7, 41, 16, 41, M_[2]); s.r(7, 41, 16, 41, M_[3])
    return s
def d_crate_seat(f):
    s = S(24, 48)
    slab(s, 2, 21, 25, 9, 11, W_, k=1, frontrp=[W_[0], W_[0], W_[1], W_[2], W_[2]])
    for i, y in enumerate((25, 28, 31)): plank(s, 2, y, 21, y + 2, W_, 70 + i, knots=False)
    s.r(2, 25, 21, 25, W_[4])
    for y in (38, 42): s.r(3, y, 20, y, W_[0])
    s.r(3, 35, 4, 44, W_[2]); s.r(19, 35, 20, 44, W_[0]); s.r(8, 37, 15, 38, T_[2])
    dome(s, 11.5, 28.5, 7, 3.2, V_, lift=0.2)                                   # a cushion on top
    return s
def d_cushion(f):
    s = S(24, 48)
    dome(s, 11.5, 37, 10, 7, V_, lift=0.15, under=V_[0])
    for x, y in ((8, 35), (15, 35), (11, 39)): s.p(x, y, V_[0]); s.p(x - 1, y - 1, V_[4])
    s.r(2, 37, 3, 38, B_[3]); s.r(20, 37, 21, 38, B_[2])                         # tassels
    return s
def d_bistro_table(f):
    s = S(24, 48)
    cylinder(s, 10, 30, 13, 41, B_, top=False); s.r(10, 30, 13, 32, B_[0])
    slab(s, 6, 17, 42, 2, 2, B_, k=1)
    dome(s, 11.5, 23, 9, 6, W_, lift=0.35, gain=0.6, lip=False)                  # round-ish top seen from above
    for x in range(3, 21): 
        ys = [y for y in range(15, 31) if s.g(x, y)[3] and y > 20]
        if ys: yb = max(ys); s.p(x, yb, W_[1]); s.p(x, yb + 1, W_[0]); s.p(x, yb + 2, INK[0])
    s.r(13, 20, 15, 21, CR[4]); s.r(13, 22, 15, 22, CR[1])                        # a cup
    return s
def d_picnic_table(f):
    s = S(48, 48)
    for x in (8, 37): leg(s, x, 34, 42, W_, back=True)
    for i, y in enumerate((14, 18, 22, 26)):
        plank(s, 2, y, 45, y + 2, W_, 80 + i, knots=(i == 2)); s.r(2, y + 3, 45, y + 3, W_[1])
    s.r(2, 14, 45, 14, W_[4]); s.r(2, 30, 45, 32, W_[1]); s.r(2, 30, 45, 30, W_[2]); s.r(2, 33, 45, 33, INK[0])
    for lx in (5, 39): leg(s, lx, 34, 45, W_, w=4)
    s.r(8, 39, 39, 40, W_[1]); s.r(8, 39, 39, 39, W_[2])
    return s
def d_coffee_table(f):
    s = S(48, 48)
    for x in (7, 38): leg(s, x, 38, 43, W_, back=True)
    slab(s, 2, 45, 24, 12, 4, W_, k=2)
    for i, y in enumerate((25, 29, 33)): plank(s, 3, y, 44, y + 2, W_, 90 + i, knots=(i == 0))
    s.r(3, 24, 44, 24, W_[4])
    s.r(2, 36, 45, 39, W_[1]); s.r(2, 36, 45, 36, W_[2]); s.r(2, 39, 45, 39, INK[0])
    for lx in (3, 41): leg(s, lx, 40, 45, W_, w=4)
    # a teapot and a book on top
    dome(s, 33, 28, 4, 3, T_, lift=0.2); s.r(29, 28, 29, 29, T_[3]); s.r(37, 27, 38, 27, T_[2]); s.r(32, 24, 33, 24, B_[3])
    slab(s, 9, 18, 27, 3, 2, BE, k=1); s.r(10, 30, 17, 30, CR[4])
    return s
def d_work_table(f):
    s = S(48, 48)
    for x in (7, 38): leg(s, x, 36, 43, W_, back=True)
    for i, y in enumerate((18, 22, 26)): plank(s, 2, y, 45, y + 3, W_, 100 + i, knots=True); s.r(2, y + 3, 45, y + 3, W_[1])
    s.r(2, 18, 45, 18, W_[4]); s.r(2, 30, 45, 33, W_[1]); s.r(2, 30, 45, 30, W_[2]); s.r(2, 34, 45, 34, INK[0])
    for lx in (3, 41): leg(s, lx, 35, 45, W_, w=4)
    s.r(7, 40, 40, 41, W_[1]); s.r(7, 40, 40, 40, W_[2])
    slab(s, 32, 41, 12, 4, 4, M_, k=1); s.r(35, 10, 38, 11, M_[3]); s.r(33, 20, 40, 21, M_[1])       # vice
    s.r(8, 21, 16, 22, CP[2]); s.r(8, 21, 16, 21, CP[3]); s.r(8, 21, 10, 23, M_[3]); s.r(8, 23, 16, 23, INK[0])   # wrench
    for x, y in ((20, 25), (24, 26), (22, 28)): s.r(x, y, x + 1, y, M_[4]); s.r(x, y + 1, x + 1, y + 1, M_[1])     # bolts
    return s
def lounger(side):
    if not side:
        s = S(24, 72)
        for y in (22, 58): leg(s, 4, y + 6, y + 10, M_, back=True); leg(s, 17, y + 6, y + 10, M_, back=True)
        slab(s, 3, 20, 12, 8, 4, T_, k=2)                                       # raised head end (top)
        s.r(5, 13, 18, 16, T_[4]); s.r(5, 19, 18, 21, T_[2])
        for i, y in enumerate(range(24, 60, 6)):
            s.r(3, y, 20, y + 4, T_[3]); s.r(3, y, 20, y, T_[4]); s.r(3, y + 5, 20, y + 5, T_[1])
            s.r(4, y + 1, 6, y + 3, T_[4])
        s.r(3, 60, 20, 61, T_[1]); s.r(3, 62, 20, 62, INK[0])
        leg(s, 3, 63, 69, M_, w=2); leg(s, 19, 63, 69, M_, w=2)
    else:
        s = S(48, 48)
        for x in (8, 40): leg(s, x, 37, 42, M_, back=True)
        for i, x in enumerate(range(12, 44, 6)):
            s.r(x, 28, x + 4, 34, T_[3]); s.r(x, 28, x + 4, 28, T_[4]); s.r(x + 5, 28, x + 5, 34, T_[1])
        s.poly([(2, 34), (10, 20), (14, 20), (11, 34)], T_[3]); s.poly([(2, 34), (10, 20), (11, 20), (5, 34)], T_[4])
        s.r(2, 35, 44, 36, T_[1]); s.r(2, 37, 44, 37, INK[0])
        leg(s, 3, 38, 45, M_, w=2); leg(s, 42, 38, 45, M_, w=2)
    return sel_outline(s)

simple("stool", "Stool", "seating", d_stool, seat=True)
simple("crate_seat", "Crate seat", "seating", d_crate_seat, seat=True)
simple("floor_cushion", "Floor cushion", "seating", d_cushion, seat=True)
simple("patio_table", "Patio table", "tables", lambda f: p_patio_table())
simple("bistro_table", "Bistro table", "tables", d_bistro_table)
simple("picnic_table", "Picnic table", "tables", d_picnic_table, w=48)
simple("coffee_table", "Coffee table", "tables", d_coffee_table, w=48)
simple("work_table", "Work table", "tables", d_work_table, w=48)
save("deck_lounger", "Deck lounger", "seating", [1, 2],
     [put(lounger(False), "deck_lounger.png"), put(lounger(True), "deck_lounger_side.png")], seat=True,
     note="main sprite runs up and down (head at the top); _side is the turned 2x1 version")

# ======================================================================== PLANTS
def flower(s, x, y, rp, centre=None):
    """A small five-petal bloom seen from above: lit petals top-left, a dark petal bottom-right."""
    s.p(x, y - 1, rp[4]); s.p(x - 1, y, rp[4]); s.p(x + 1, y, rp[2]); s.p(x, y + 1, rp[2]); s.p(x + 1, y + 1, rp[1])
    s.p(x - 1, y - 1, rp[3]); s.p(x + 1, y - 1, rp[3]); s.p(x - 1, y + 1, rp[3])
    s.p(x, y, centre or B_[4])

def stems(s, xs, ytop, ybot, rnd):
    for x in xs:
        for y in range(ytop, ybot):
            s.p(x + (1 if (y // 4) % 2 and rnd.random() < 0.5 else 0), y, L_[1] if (y + x) % 3 else L_[2])

def d_glowmoss_pot(f):
    s = S(24, 48)
    pot3(s, 5, 18, 36, 45, M_, soil=False)
    dome(s, 11.5, 30, 9, 6.5, T_, lift=0.2)
    for x, y in ((8, 27), (14, 29), (11, 33), (16, 32)): s.p(x, y, G_[4]); s.p(x + 1, y, T_[4]); s.p(x, y + 1, T_[2])
    s.r(3, 34, 5, 38, L_[2]); s.r(18, 34, 19, 39, L_[1])
    return s

def d_star_apple(f):
    s = S(36, 72); o = 6
    for y in range(34, 57):
        for x in range(10 + o, 14 + o):
            v = lum((x + 0.5 - 12 - o) / 2.6, 0.0) - (0.5 if y < 40 else 0)
            s.p(x, y, W_[max(0, band(v, x, y))])
    puff_foliage(s, [(10, 12, 7, 1), (25, 12, 7, 1), (18, 7, 6, 1), (7, 23, 7, 0), (29, 23, 7, 0),
                     (18, 19, 8, 0), (12, 32, 6, 0), (24, 32, 6, 0), (18, 29, 7, 0)], L_, 21)
    for y in range(36, 41): ao(s, 10 + o, y, 13 + o, y)
    rnd = random.Random(4)
    for x, y in ((9, 18), (24, 14), (15, 27), (28, 26), (20, 34), (6, 28), (19, 10)):
        s.r(x, y, x + 2, y + 2, B_[3]); s.p(x, y, B_[4]); s.p(x + 2, y + 2, B_[1]); s.p(x + 1, y + 2, B_[2]); s.p(x + 1, y - 1, W_[1])
    soil_box(s, 3 + o, 20 + o, 53, 5, 11, W_, frontrp=[W_[0], W_[1], W_[1], W_[2], W_[2]])
    for y in (60, 65): s.r(3 + o, y, 20 + o, y, T_[2]); s.r(3 + o, y, 6 + o, y, T_[3])
    s.r(11 + o, 54, 13 + o, 56, W_[1])
    return s

def long_planter(s, rp, front=None):
    soil_box(s, 1, 46, 33, 6, 8, rp, frontrp=front)
    for x in range(4, 45, 9): s.r(x, 40, x, 45, rp[1] if front is None else front[1])

def d_sunlily(f):
    s = S(48, 48); rnd = random.Random(31)
    long_planter(s, W_, [W_[0], W_[1], W_[1], W_[2], W_[3]])
    for i, x in enumerate((6, 14, 22, 30, 38, 43)):
        top = 14 + (i % 2) * 4
        for y in range(top + 5, 37): s.p(x, y, L_[2] if y % 3 else L_[1]); s.p(x + 1, y, L_[1])
        s.poly([(x - 3, top + 6), (x - 1, top + 9), (x, top + 12)], L_[3])
        # lily trumpet seen from above: open mouth (dark inside), lit rim, petals
        s.r(x - 2, top, x + 3, top + 4, B_[4]); s.r(x - 2, top, x + 3, top, CR[4]); s.r(x - 1, top + 1, x + 2, top + 2, B_[2])
        s.r(x, top + 1, x + 1, top + 2, B_[0]); s.r(x + 3, top + 1, x + 3, top + 4, B_[2]); s.r(x - 1, top + 5, x + 2, top + 5, B_[1])
    return s

def d_aster(f):
    s = S(48, 48); rnd = random.Random(32)
    long_planter(s, CR, [CR[0], CR[1], CR[1], CR[2], CR[3]])
    puff_foliage(s, [(8, 31, 6, 0), (20, 30, 6, 0), (32, 31, 6, 0), (42, 30, 5, 0)], L_, 33)
    for i, (x, y) in enumerate(((5, 24), (11, 20), (17, 26), (23, 21), (29, 25), (35, 20), (41, 24), (14, 30), (32, 30))):
        flower(s, x, y, CP if i % 2 else BE)
    return s

def d_herbs(f):
    s = S(48, 48)
    soil_box(s, 1, 46, 32, 6, 9, M_, frontrp=[M_[0], M_[1], M_[1], M_[2], M_[3]])
    for x in (2, 23, 45): s.r(x, 39, x, 46, M_[0])
    puff_foliage(s, [(8, 28, 6, 0)], L_, 41)
    puff_foliage(s, [(23, 27, 6, 0)], [L_[0], L_[1], L_[3], L_[4], L_[4]], 42)        # pale sage
    puff_foliage(s, [(38, 28, 6, 0)], [T_[0], L_[0], L_[1], L_[2], L_[3]], 43)         # dark basil
    for x, y in ((6, 24), (22, 22), (37, 24)): s.p(x, y, CR[4])
    return s

def d_hanging(f):
    s = S(24, 48)
    s.r(2, 2, 14, 3, M_[3]); s.r(2, 2, 14, 2, M_[4]); s.r(2, 4, 3, 9, M_[1]); s.r(2, 3, 14, 3, M_[2])   # wall bracket
    s.ln([(12, 4), (6, 15)], M_[2]); s.ln([(12, 4), (17, 15)], M_[3])
    soil_box(s, 4, 19, 15, 4, 5, W_)
    puff_foliage(s, [(11, 14, 6, 0)], L_, 51)
    for x, n in ((5, 14), (10, 18), (16, 12)):
        for i in range(n):
            xx = x + (1 if (i // 4) % 2 else 0); c = L_[3] if i % 3 == 0 else L_[2]
            s.p(xx, 24 + i, c); s.p(xx + 1, 24 + i, L_[1])
        s.p(x, 24 + n, BE[3])
    return s

def d_cactus(f):
    s = S(24, 48)
    pot3(s, 5, 18, 37, 45, CR)
    def seg(x0, x1, yt, yb):
        for y in range(yt, yb + 1):
            for x in range(x0, x1 + 1):
                v = lum((x + 0.5 - (x0 + x1 + 1) / 2) / ((x1 - x0 + 1) / 2 + 0.3), -0.2 if y < yt + 2 else 0.0)
                if y == yt or y == yb: v -= 0.15
                s.p(x, y, L_[max(0, band(v, x, y))])
        for x in range(x0 + 1, x1, 2): s.p(x, yt + 2, L_[4]); s.p(x, yt + 5, L_[0])
    seg(9, 14, 14, 35); seg(4, 7, 23, 31); s.r(8, 28, 8, 30, L_[1]); seg(16, 19, 19, 29); s.r(15, 25, 15, 27, L_[1])
    s.r(10, 11, 13, 13, BE[3]); s.r(10, 11, 11, 11, BE[4]); s.r(13, 13, 13, 13, BE[1])
    return s

def d_bonsai(f):
    s = S(24, 48)
    slab(s, 2, 21, 38, 4, 4, T_, k=1); s.r(4, 39, 19, 40, SO[1]); s.r(4, 39, 19, 39, SO[0])
    s.r(12, 37, 14, 39, W_[1])
    for i in range(7): s.r(11 - i // 2, 37 - i, 13 - i // 2, 37 - i, W_[2] if i % 2 else W_[1])
    for i in range(7): s.r(8 + i, 31 - i, 9 + i, 31 - i, W_[1]); s.p(8 + i, 31 - i, W_[2])
    puff_foliage(s, [(7, 21, 5, 0), (16, 17, 5, 0)], V_, 61)
    return s

def d_trellis(f):
    s = S(24, 48)
    post(s, 2, 4, 6, 45, W_, cap=1); post(s, 19, 21, 6, 45, W_, cap=1)
    for k in range(-20, 44, 8):
        for i in range(15):
            y = 7 + i + k
            if 7 <= y <= 44: s.p(5 + i, y, W_[3]); s.p(5 + i, y + 1, W_[1])
            y2 = 7 + k + 15 - i
            if 7 <= y2 <= 44: s.p(5 + i, y2, W_[2])
    puff_foliage(s, [(8, 12, 4, 0), (15, 19, 4, 0), (9, 27, 4, 0), (16, 34, 4, 0), (8, 40, 4, 0)], L_, 71)
    flower(s, 14, 17, BE); flower(s, 8, 31, B_); flower(s, 17, 38, V_)
    return s

def d_flowerbox(f):
    s = S(24, 24)
    soil_box(s, 2, 21, 12, 4, 7, W_, frontrp=[W_[0], W_[1], W_[1], W_[2], W_[3]])
    s.r(3, 21, 6, 22, W_[0]); s.r(17, 21, 20, 22, W_[0])
    puff_foliage(s, [(7, 11, 4, 0), (16, 11, 4, 0)], L_, 81)
    for i, (x, y) in enumerate(((5, 7), (10, 5), (15, 8), (19, 6), (12, 10))): flower(s, x, y, [BE, B_, V_, CP, BE][i])
    return s

def d_hydro(f):
    s = S(24, 72)
    slab(s, 6, 17, 4, 3, 2, T_, k=1)
    for y in range(9, 66):
        for x in range(7, 17):
            v = lum((x + 0.5 - 12) / 5.5, 0.0) + 0.1
            s.p(x, y, CR[max(0, band(v, x, y))])
    for y in range(14, 64, 12):
        s.r(7, y, 16, y, T_[2]); s.r(7, y + 1, 16, y + 1, T_[1])
        puff_foliage(s, [(5, y - 3, 3.5, 0)], L_, 90 + y); puff_foliage(s, [(18, y + 3, 3.5, 0)], L_, 91 + y)
    slab(s, 4, 19, 64, 3, 3, T_, k=1)
    for k in range(3):
        y = 16 + ((f * 4 + k * 13) % 44); s.p(12, y, G_[4]); s.p(12, y + 1, G_[3])
    return s

simple("potted_fern", "Potted fern", "plants", lambda f: p_fern())
simple("potted_sunflower", "Potted sunflower", "plants", lambda f: p_sunflower())
simple("glow_moss_pot", "Glow-moss pot", "plants", d_glowmoss_pot); add_glow("glow_moss_pot", 48, 48, 16, (12, 30))
simple("dwarf_star_apple_tub", "Dwarf Star-apple tub", "plants", d_star_apple, w=36, h=72, foot=[1, 1], tall=True, overhang=True)
simple("sun_lily_planter", "Sun-lily planter", "plants", d_sunlily, w=48)
simple("ember_aster_planter", "Ember aster planter", "plants", d_aster, w=48)
simple("herb_trough", "Herb trough", "plants", d_herbs, w=48)
simple("hanging_basket", "Hanging basket", "plants", d_hanging, wall=True)
simple("moon_cactus_pot", "Moon cactus pot", "plants", d_cactus)
simple("duskwood_bonsai", "Duskwood bonsai", "plants", d_bonsai)
simple("vine_trellis", "Vine trellis", "plants", d_trellis)
simple("flower_box", "Flower box", "plants", d_flowerbox, h=24, wall=True)
simple("hydro_tower", "Hydro tower", "plants", d_hydro, h=72, frames=3, tall=True)
simple("tree_in_tub", "Tree in a tub", "plants", lambda f: p_tree_tub(), w=36, h=72, foot=[1, 1], tall=True, overhang=True)

# ======================================================================== BIG DECOR
def d_spire(f):
    s = S(32, 72)
    dome(s, 16, 64, 13, 4.5, M_, lift=0.1)                                       # rocky base seen from above
    crystal(s, 11, 20, 64, 4, V_)
    crystal(s, 4, 10, 66, 34, [V_[1], V_[2], V_[3], G_[3], G_[4]])
    crystal(s, 20, 26, 66, 40, [V_[0], V_[1], V_[1], V_[2], V_[3]])
    crystal(s, 15, 18, 67, 52, [G_[1], G_[2], G_[3], G_[4], CR[4]])
    return s

def d_dusk_tree(f):
    s = S(64, 96); o = 8
    for y in range(46, 90):
        for x in range(20 + o, 28 + o):
            v = lum((x + 0.5 - 24 - o) / 4.6, 0.0) - (0.55 if y < 56 else 0.25 if y < 62 else 0)
            s.p(x, y, W_[max(0, band(v, x, y))])
    for dx in (-1, 1):                                                          # roots
        for i in range(6): s.r(24 + o + dx * (4 + i), 86 + i // 2, 25 + o + dx * (4 + i), 87 + i // 2, W_[1 if dx > 0 else 2])
    s.ln([(26 + o, 58), (36 + o, 46)], W_[1]); s.ln([(22 + o, 60), (12 + o, 50)], W_[1])
    puff_foliage(s, [(16, 18, 11, 1), (46, 18, 11, 1), (31, 10, 10, 1),
                     (10, 34, 10, 0), (52, 34, 10, 0), (31, 30, 13, 0),
                     (19, 48, 10, 0), (43, 48, 10, 0), (31, 46, 11, 0)], V_, 101, tint=[T_[0], T_[1], T_[2], T_[3], T_[4]])
    for y in range(54, 62): ao(s, 20 + o, y, 27 + o, y)
    for x, y in ((14, 22), (40, 18), (28, 38), (48, 40), (20, 44)): s.p(x, y, T_[4]); s.p(x + 1, y, G_[4])
    return s

def d_geode(f):
    s = S(24, 48)
    dome(s, 12, 37, 10, 8, M_, lift=0.0)
    dome(s, 12, 36, 7, 5, V_, lift=-0.4, gain=0.6, lip=False)                   # the hollow, dark inside
    for x0, x1, top, rp in ((6, 9, 30, V_), (9, 13, 27, [V_[1], V_[2], V_[3], V_[4], CR[4]]), (13, 16, 29, T_), (16, 18, 32, V_)):
        crystal(s, x0, x1, 39, top, rp)
    s.r(3, 39, 21, 40, M_[1])
    return s

def d_meteor(f):
    s = S(24, 48)
    dome(s, 12, 36, 10, 8, [INK[0], M_[0], M_[1], M_[2], M_[3]], lift=-0.05)
    for x, y in ((7, 32), (13, 30), (16, 36), (9, 38), (12, 35)):              # pitted
        s.r(x, y, x + 1, y, M_[0]); s.p(x, y - 1, M_[2])
    s.ln([(8, 40), (12, 35), (17, 37)], CP[2]); s.ln([(8, 39), (12, 34)], CP[3])
    s.r(6, 31, 7, 31, B_[4]); s.p(15, 33, B_[3]); s.p(14, 41, CP[1])
    return s

def d_kelp(f):
    s = S(24, 72)
    slab(s, 2, 21, 4, 4, 3, M_, k=1); s.r(4, 5, 19, 6, G_[2])                    # lid with water seen inside
    for y in range(11, 60):
        for x in range(3, 21):
            s.p(x, y, G_[2] if y < 20 else G_[1] if y < 48 else G_[0])
    for y in range(18, 23):
        for x in range(3, 21):
            if (x + y) % 2 == 0: s.p(x, y, G_[1])
    s.r(3, 52, 20, 59, SO[3]); s.r(3, 52, 20, 52, SO[4]); s.r(13, 53, 17, 56, M_[2])
    for x0, ph in ((7, 0), (14, 2)):
        for y in range(20, 54):
            dx = [0, 1, 1, 0, -1, -1][((y // 3) + f + ph) % 6]
            c = L_[3] if (y // 4) % 2 else T_[3]
            s.p(x0 + dx, y, c); s.p(x0 + dx + 1, y, L_[1] if (y // 4) % 2 else T_[1])
    for k in range(3):
        y = 50 - ((f * 6 + k * 14) % 36); s.p(10 + k * 3, y, G_[4]); s.p(10 + k * 3, y + 1, G_[3])
    for y in range(12, 56): s.p(4, y + 0, CR[4] if (y // 6) % 3 == 0 else G_[3])
    s.r(2, 10, 2, 60, M_[3]); s.r(21, 10, 21, 60, M_[0])
    slab(s, 1, 22, 60, 4, 5, M_, k=1)
    return s

simple("lumen_fungus", "Lumen fungus", "big", lambda f: p_lumen_fungus(), w=48, h=72, foot=[1, 1], tall=True, overhang=True)
add_glow("lumen_fungus", 72, 72, 26, (24, 20))
simple("crystal_spire", "Crystal spire", "big", d_spire, w=32, h=72, foot=[1, 1], tall=True, overhang=True)
add_glow("crystal_spire", 72, 96, 30, (16, 34))
simple("duskwood_tree", "Grown Duskwood tree", "big", d_dusk_tree, w=64, h=96, foot=[2, 2], tall=True, overhang=True)
simple("geode_cluster", "Geode cluster", "big", d_geode)
simple("meteorite_chunk", "Meteorite chunk", "big", d_meteor)
simple("kelp_column", "Kelp column", "big", d_kelp, h=72, frames=4, tall=True); add_glow("kelp_column", 72, 96, 28, (12, 34))

# ======================================================================== STATUES AND DISPLAYS
def plinth(s):
    slab(s, 1, 22, 38, 3, 5, M_, k=1)
    slab(s, 3, 20, 30, 5, 4, M_, k=2)

def custodian(rp, shape):
    def d(f):
        s = S(24, 48); plinth(s)
        s.r(8, 36, 15, 37, rp[1]); s.r(9, 36, 14, 36, rp[2])                 # glyph in its colour
        s.poly([(12, 34), (20, 34), (18, 31), (14, 31)], M_[2])               # its shadow on the plinth
        if shape == "crown":
            crystal(s, 3, 8, 33, 18, rp); crystal(s, 15, 20, 33, 15, rp); crystal(s, 8, 15, 33, 4, rp)
        elif shape == "block":
            crystal(s, 5, 18, 33, 9, rp)
        elif shape == "twin":
            crystal(s, 4, 11, 33, 8, rp); crystal(s, 12, 19, 33, 12, rp)
        elif shape == "spire":
            crystal(s, 7, 16, 33, 3, rp); crystal(s, 3, 7, 33, 23, rp); crystal(s, 16, 20, 33, 25, rp)
        elif shape == "lean":
            crystal(s, 6, 15, 33, 5, rp, tip=14); crystal(s, 15, 19, 33, 20, rp, tip=19)
        else:                                                                 # diamond on its point
            s.poly([(12, 4), (19, 17), (12, 32), (5, 17)], rp[2]); s.poly([(12, 4), (12, 32), (5, 17)], rp[3])
            s.poly([(12, 4), (8, 11), (10, 11)], rp[4]); s.poly([(12, 32), (19, 17), (15, 17)], rp[1])
            s.ln([(12, 6), (12, 30)], rp[4]); s.r(10, 33, 14, 34, M_[1])
        ao(s, 4, 33, 19, 33)
        return s
    return d

for pid, name, rp, shp in [("custodian_sovereign", "Statue: Sovereign of Hydro-Flora", L_, "crown"),
                           ("custodian_chancellor", "Statue: Chancellor of Hearths", BE, "block"),
                           ("custodian_forgemaster", "Statue: Forgemaster of Keels", B_, "twin"),
                           ("custodian_harbinger", "Statue: the Harbinger", CP, "harbinger"),
                           ("custodian_shepherd", "Statue: Shepherd of Storms", V_, "lean"),
                           ("custodian_warden", "Statue: the Warden", T_, "diamond")]:
    draw = (lambda f: p_custodian_harbinger()) if shp == "harbinger" else custodian(rp, shp)
    simple(pid, name, "statues", draw, unique=True); add_glow(pid, 48, 48, 16, (12, 20))

def d_ship_model(f):
    s = S(24, 48)
    slab(s, 4, 19, 38, 4, 4, W_, k=1); s.r(7, 42, 16, 42, B_[3])
    cylinder(s, 11, 26, 12, 37, B_, top=False)
    # little Terran fighter, seen from above-front, nose to the right
    s.poly([(2, 22), (15, 20), (21, 23), (15, 26), (2, 25)], CR[3]); s.poly([(2, 22), (15, 20), (16, 22), (2, 23)], CR[4])
    s.poly([(2, 25), (15, 26), (21, 23), (20, 25), (14, 28), (2, 27)], CR[1])
    s.poly([(6, 20), (11, 14), (13, 14), (11, 21)], CR[3]); s.poly([(6, 26), (11, 31), (13, 31), (11, 26)], CR[1])
    s.r(14, 22, 16, 23, G_[4]); s.r(14, 24, 16, 24, G_[2]); s.r(0, 22, 1, 25, CP[3]); s.p(0, 23, B_[4])
    s.r(6, 23, 12, 23, T_[2])
    return s

def d_relic_case(f):
    s = S(24, 48)
    slab(s, 2, 21, 32, 4, 11, W_, k=1, frontrp=[W_[0], W_[1], W_[1], W_[2], W_[3]])
    s.r(5, 38, 18, 39, W_[0]); s.r(15, 40, 16, 41, B_[4])
    # glass case: lit top glass, front glass with the relic behind it
    s.r(3, 8, 20, 10, G_[4]); s.r(3, 8, 20, 8, CR[4])
    s.r(3, 11, 20, 31, G_[3]); s.r(4, 22, 19, 31, CR[2]); s.r(4, 22, 19, 22, CR[3])
    dome(s, 11.5, 23, 4, 5, B_, lift=0.2)
    s.r(2, 7, 2, 31, W_[3]); s.r(21, 7, 21, 31, W_[1]); s.r(2, 7, 21, 7, W_[4])
    for i in range(6): s.p(5 + i, 18 - i, CR[4])
    return s

def d_trophy(f):
    s = S(24, 48); plinth(s)
    s.poly([(4, 8), (19, 8), (19, 21), (12, 31), (4, 21)], T_[2]); s.poly([(4, 8), (11, 8), (11, 30), (4, 21)], T_[3])
    s.poly([(14, 8), (19, 8), (19, 21), (14, 27)], T_[1])
    for y in (12, 17, 22): s.ln([(6, y), (17, y)], T_[1]); s.ln([(6, y - 1), (11, y - 1)], T_[4])
    s.ln([(12, 9), (12, 29)], G_[4]); s.r(5, 9, 10, 9, T_[4])
    return s

def d_spear_rack(f):
    s = S(24, 48)
    slab(s, 1, 22, 36, 4, 5, W_, k=1)
    s.r(2, 20, 21, 20, W_[4]); s.r(2, 21, 21, 22, W_[2]); s.r(2, 23, 21, 23, INK[0])
    for i, x in enumerate((5, 11, 17)):
        s.r(x, 8, x + 1, 38, W_[2]); s.r(x, 8, x, 38, W_[3])
        s.poly([(x - 1, 9), (x + 2, 9), (x + 1, 2), (x, 2)], M_[3]); s.poly([(x + 1, 9), (x + 2, 9), (x + 1, 2)], M_[1])
        s.r(x - 1, 10, x + 2, 11, [BE, T_, B_][i][2]); s.r(x - 1, 10, x + 2, 10, [BE, T_, B_][i][3])
    s.r(2, 24, 21, 24, INK[1])
    return s

def d_armour_stand(f):
    s = S(24, 48)
    slab(s, 4, 19, 40, 3, 3, W_, k=1)
    cylinder(s, 11, 30, 12, 40, W_, top=False)
    # padded vest on a form: rounded torso, lit left, stitched panels, shoulder pads
    for y in range(12, 31):
        for x in range(5, 19):
            if (y > 28 and x in (5, 18)): continue
            v = lum((x + 0.5 - 12) / 7.5, (y - 18) / 30.0) + 0.05
            s.p(x, y, SO[max(0, band(v, x, y))])
    for y in (18, 24): s.r(6, y, 17, y, SO[0])
    s.r(11, 12, 12, 30, SO[1]); s.r(7, 20, 8, 22, B_[3])
    dome(s, 5, 13, 3, 2, CP, lift=0.1); dome(s, 18, 13, 3, 2, CP, lift=0.1)
    dome(s, 12, 8, 5, 3.5, B_, lift=0.15, under=B_[0])                            # hard hat on top
    s.r(6, 10, 17, 10, B_[1])
    return s

simple("ship_model", "Ship model", "statues", d_ship_model)
simple("relic_case", "Relic case", "statues", d_relic_case)
simple("trophy_plinth", "Trophy plinth (Leviathan scale)", "statues", d_trophy, unique=True)
simple("spear_rack", "Spear rack", "statues", d_spear_rack)
simple("armour_stand", "Armour stand", "statues", d_armour_stand)

# ======================================================================== WATER AND ANIMATED
def d_fountain(f):
    s = S(48, 72)
    # basin seen from above: a wide faceted rim, water inside, darker front wall
    outer = dome(s, 24, 52, 22, 13, CR, lift=0.35, gain=0.5, lip=False)
    inner = lambda x, y: fac(abs(x + 0.5 - 24) / 18, abs(y + 0.5 - 51) / 9.5) <= 1.0
    for y in range(36, 66):
        for x in range(2, 46):
            if inner(x, y):
                c = G_[2] if y > 46 else G_[3]
                if y < 44: c = G_[1]                                         # far water shadowed by the rim
                s.p(x, y, c)
    for x in range(2, 46):                                                    # front wall below the rim
        ys = [y for y in range(36, 70) if outer(x, y)]
        if ys:
            yb = max(ys); s.r(x, yb + 1, x, yb + 5, CR[1] if x > 24 else CR[2]); s.p(x, yb + 5, INK[0])
    s.r(6, 62, 41, 62, T_[2])
    for i, (rx, ry) in enumerate(((12, 50), (33, 53), (18, 56), (29, 47))):  # ripples
        dx = (f + i) % 3
        s.r(rx - 2 + dx, ry, rx + 1 + dx, ry, G_[4]); s.p(rx - 3 + dx, ry + 1, G_[3])
    cylinder(s, 21, 30, 26, 50, CR, top=False)                               # pillar and upper bowl
    dome(s, 23.5, 30, 8, 3.5, CR, lift=0.25, under=CR[0])
    s.r(18, 29, 29, 30, G_[3])
    jet = [6, 4, 2][f]
    s.r(22, jet + 4, 25, 29, G_[3]); s.r(23, jet, 24, 29, G_[4]); s.r(21, jet + 6, 21, 26, G_[2])
    for x, y in ((19 - f, 31), (28 + f, 31), (20, 34 + f), (27, 34 + f)): s.p(x, y, G_[4])
    return s

def d_water_wall(f):
    s = S(48, 48)
    slab(s, 1, 46, 1, 3, 2, CR, k=1)
    s.r(1, 6, 46, 40, CR[2]); s.r(1, 6, 2, 40, CR[3]); s.r(45, 6, 46, 40, CR[1])
    s.r(5, 7, 42, 36, G_[2]); s.r(5, 7, 42, 8, G_[0])                         # water sheet, shadowed under the lip
    for x in range(7, 41, 4):
        for k in range(3):
            y = 9 + ((f * 4 + k * 10 + x) % 26)
            s.r(x, y, x, y + 3, G_[4] if k == 0 else G_[3])
    s.r(42, 9, 42, 36, G_[1])
    slab(s, 2, 45, 35, 5, 6, CR, k=1); s.r(5, 36, 42, 38, G_[3]); s.r(5, 36, 42, 36, G_[4])     # catch basin
    for i in range(3): s.p(10 + i * 12 + f * 3, 37, CR[4])
    return s

def d_aquarium(f):
    s = S(48, 48)
    s.r(1, 29, 46, 32, W_[3]); s.r(1, 29, 46, 29, W_[4]); s.r(1, 29, 1, 32, W_[4])
    s.r(1, 33, 46, 45, W_[1]); s.r(1, 33, 46, 33, W_[2]); s.r(1, 45, 46, 45, W_[0])
    for x0 in (3, 25):
        s.r(x0, 35, x0 + 19, 43, W_[0]); s.r(x0 + 1, 36, x0 + 18, 42, W_[1]); s.r(x0 + 1, 36, x0 + 18, 36, W_[2]); s.r(x0 + 1, 36, x0 + 1, 42, W_[2])
        s.r(x0 + 16, 39, x0 + 17, 39, B_[4])
    s.r(3, 2, 44, 5, M_[3]); s.r(3, 2, 44, 2, M_[4]); s.r(3, 5, 44, 5, M_[1])
    s.r(4, 6, 43, 28, G_[2]); s.r(4, 6, 43, 10, G_[3])
    for y in range(17, 22):
        for x in range(4, 44):
            if (x + y) % 2 == 0: s.p(x, y, G_[1])
    s.r(4, 22, 43, 28, G_[1]); s.r(4, 6, 43, 6, G_[0])
    s.r(4, 24, 43, 28, SO[3]); s.r(4, 24, 43, 24, SO[4])
    dome(s, 34, 22, 5, 3.5, M_, lift=0.05)
    for x0, h in ((6, 15), (9, 11), (12, 17)):
        for i in range(h):
            xx = x0 + ([0, 1, 1, 0][(i // 3 + f) % 4]); s.r(xx, 24 - i, xx + 1, 24 - i, L_[3] if i % 4 < 2 else L_[1])
    fx = [17, 20, 23, 20][f]; fy = 12
    s.poly([(fx, fy), (fx + 6, fy), (fx + 8, fy + 2), (fx + 6, fy + 4), (fx, fy + 4)], CP[3])
    s.r(fx + 1, fy, fx + 5, fy, CP[4]); s.r(fx + 1, fy + 3, fx + 6, fy + 4, CP[1])
    s.poly([(fx - 3, fy - 1), (fx, fy + 2), (fx - 3, fy + 5)], CP[2]); s.p(fx + 6, fy + 1, INK[0])
    gx = [30, 27, 25, 28][f]; s.r(gx, 18, gx + 3, 19, B_[4]); s.r(gx + 4, 17, gx + 5, 20, B_[3]); s.r(gx, 19, gx + 3, 19, B_[2])
    for k in range(3):
        y = 20 - ((f * 4 + k * 5) % 14); s.r(40, y, 41, y + 1, G_[4])
    s.ln([(6, 14), (12, 8)], G_[4]); s.ln([(7, 17), (14, 10)], G_[3])
    s.r(3, 6, 3, 28, M_[3]); s.r(44, 6, 44, 28, M_[0])
    return s

def d_terrarium(f):
    s = S(24, 48)
    slab(s, 2, 21, 38, 3, 4, W_, k=1)
    s.r(3, 17, 20, 19, G_[4]); s.r(3, 17, 20, 17, CR[4])                    # glass lid from above
    s.r(3, 20, 20, 37, G_[3]); s.r(4, 30, 19, 37, SO[1]); s.r(4, 30, 19, 30, SO[2])
    dome(s, 9, 29, 5, 3.5, T_, lift=0.2); dome(s, 16, 31, 3.5, 2.5, L_, lift=0.1)
    s.r(13, 24, 13, 29, L_[2]); s.r(12, 24, 14, 24, L_[3])
    s.r(2, 17, 2, 37, W_[3]); s.r(21, 17, 21, 37, W_[1])
    if f: s.p(7, 27, G_[4]); s.p(11, 28, T_[4])
    else: s.p(9, 27, T_[4]); s.p(15, 30, G_[4])
    for i in range(5): s.p(5 + i, 27 - i, CR[4])
    return s

def d_holo(f):
    s = S(24, 48)
    slab(s, 4, 19, 37, 5, 4, M_, k=2)
    s.r(7, 38, 16, 40, T_[2]); s.r(8, 38, 15, 39, T_[4]); s.r(10, 39, 13, 39, G_[4])        # emitter lens on top
    for y in range(18, 37, 2): s.p(11 + (y // 2) % 2, y, G_[2])                          # light column
    shapes = [[(12, 6), (19, 14), (12, 22), (5, 14)], [(9, 6), (18, 10), (15, 22), (6, 18)],
              [(6, 8), (17, 8), (17, 20), (6, 20)], [(15, 6), (18, 18), (9, 22), (6, 10)]]
    p = shapes[f]
    s.ln(p + [p[0]], G_[4]); s.ln([p[0], p[2]], G_[3]); s.ln([p[1], p[3]], G_[2])
    for x, y in p: s.p(x, y, CR[4])
    return s

def d_chime(f):
    s = S(24, 48)
    slab(s, 2, 11, 42, 2, 2, W_, k=1)
    post(s, 5, 7, 5, 42, W_, cap=1)
    s.r(5, 4, 21, 5, W_[3]); s.r(5, 4, 21, 4, W_[4]); s.r(5, 6, 21, 6, W_[0])
    off = [-1, 0, 1][f]
    for x, n in ((11, 13), (15, 19), (19, 10)):
        s.p(x, 7, M_[3]); s.p(x, 8, M_[2])
        for y in range(9, 9 + n):
            s.p(x + off - 1, y, B_[4]); s.p(x + off, y, B_[2]); s.p(x + off + 1, y, B_[1])
        s.r(x + off - 1, 9 + n, x + off + 1, 9 + n, B_[0])
    return s

def d_arcade(f):
    s = S(24, 48)
    s.r(3, 2, 20, 4, V_[4]); s.r(3, 5, 20, 44, V_[2]); s.r(3, 5, 5, 44, V_[3]); s.r(18, 5, 20, 44, V_[1]); s.r(3, 44, 20, 44, V_[0])
    s.r(5, 6, 18, 9, BE[3]); s.r(5, 6, 18, 6, BE[4]); s.r(5, 9, 18, 9, BE[1])                 # marquee
    s.r(5, 11, 18, 23, INK[0]); s.r(6, 12, 17, 22, G_[0])                                     # screen, set back
    pat = [((7, 19), (11, 14)), ((9, 18), (14, 13)), ((12, 16), (8, 14)), ((14, 19), (10, 15))][f]
    s.r(pat[0][0], pat[0][1], pat[0][0] + 2, pat[0][1] + 1, G_[4]); s.r(pat[1][0], pat[1][1], pat[1][0] + 1, pat[1][1] + 1, BE[4])
    s.r(6, 21, 17, 21, G_[2]); s.r(6, 12, 17, 12, G_[1])
    # control deck: lit top face sticking out, dark under it
    s.r(2, 25, 21, 29, V_[3]); s.r(2, 25, 21, 25, V_[4]); s.r(2, 30, 21, 31, V_[1]); s.r(2, 32, 21, 32, INK[0])
    s.r(5, 26, 6, 27, BE[4]); s.p(6, 27, BE[2]); s.r(11, 27, 12, 28, B_[4]); s.r(15, 27, 16, 28, G_[4]); s.r(14, 26, 14, 26, M_[3])
    s.r(8, 36, 15, 38, V_[1]); s.r(10, 37, 13, 37, INK[0])                                    # coin slot
    return s

def d_jukebox(f):
    s = S(24, 48)
    s.poly([(3, 12), (7, 5), (16, 5), (20, 12), (20, 44), (3, 44)], W_[2])
    s.poly([(3, 12), (7, 5), (11, 5), (9, 12), (9, 44), (3, 44)], W_[3]); s.poly([(17, 12), (20, 12), (20, 44), (17, 44)], W_[1])
    s.poly([(7, 5), (16, 5), (15, 6), (8, 6)], W_[4]); s.r(3, 44, 20, 44, W_[0])
    cols = [BE[4], B_[4], T_[4]]
    for i, y in enumerate((9, 13, 17)): s.r(6, y, 17, y + 1, cols[(i + f) % 3]); s.r(6, y + 2, 17, y + 2, W_[1])
    s.r(6, 22, 17, 31, CR[1]); s.r(7, 23, 16, 30, CR[3]); s.r(7, 23, 16, 23, CR[4])
    for y in range(25, 30, 2): s.r(8, y, 15, y, INK[2])
    s.r(6, 34, 17, 40, W_[0]); s.r(7, 35, 16, 39, W_[1]); s.r(7, 35, 16, 35, W_[2])
    for x in range(8, 16, 2): s.r(x, 36, x, 39, INK[0])                                       # speaker grille
    return s

simple("fountain_kit", "Fountain kit", "animated", d_fountain, w=48, h=72, frames=3, foot=[2, 2])
simple("water_wall", "Water wall", "animated", d_water_wall, w=48, frames=3, wall=True)
simple("floor_aquarium", "Floor aquarium", "animated", d_aquarium, w=48, frames=4); add_glow("floor_aquarium", 96, 72, 30, (24, 16))
simple("glow_moss_terrarium", "Glow-moss terrarium", "animated", d_terrarium, frames=2); add_glow("glow_moss_terrarium", 48, 48, 16, (12, 28))
simple("holo_projector", "Holo-projector", "animated", d_holo, frames=4); add_glow("holo_projector", 48, 48, 18, (12, 16))
simple("chime_mobile", "Chime mobile", "animated", d_chime, frames=3)
simple("arcade_cabinet", "Arcade cabinet", "animated", d_arcade, frames=4); add_glow("arcade_cabinet", 48, 48, 18, (12, 16))
simple("jukebox", "Jukebox", "animated", d_jukebox, frames=3); add_glow("jukebox", 48, 48, 18, (12, 16))

# ======================================================================== CLUTTER
def d_barrel(f):
    s = S(24, 48)
    for y in range(24, 45):                                                     # drum body: round, lit left
        for x in range(3, 21):
            v = lum((x + 0.5 - 12) / 9.4, 0.0) + 0.05
            s.p(x, y, T_[max(0, band(v, x, y))])
    for y in (29, 38):
        for x in range(3, 21):
            v = lum((x + 0.5 - 12) / 9.4, 0.0)
            s.p(x, y, M_[max(0, band(v, x, y))]); s.p(x, y + 1, M_[max(0, band(v, x, y) - 1)])
    s.r(3, 44, 20, 44, T_[0])
    dome(s, 11.5, 22, 9, 4, T_, lift=0.35, gain=0.4, lip=False)                 # lid seen from above
    s.r(13, 20, 15, 21, M_[2]); s.r(13, 20, 14, 20, M_[3])
    s.r(8, 32, 15, 35, B_[3]); s.r(8, 32, 15, 32, B_[4])
    for x in range(8, 16, 2): s.p(x, 34, INK[1])
    return s

def d_tool_rack(f):
    s = S(24, 48)
    leg(s, 3, 30, 45, W_, w=2); leg(s, 19, 30, 45, W_, w=2)
    s.r(2, 6, 21, 7, W_[4]); s.r(2, 8, 21, 31, W_[2]); s.r(2, 8, 3, 31, W_[3]); s.r(20, 8, 21, 31, W_[0])
    for y in (14, 22): s.r(3, y, 20, y, W_[1])
    s.r(2, 32, 21, 32, INK[0])
    s.r(6, 12, 7, 28, W_[1]); s.r(6, 12, 6, 28, W_[3]); s.r(4, 11, 9, 14, M_[3]); s.r(4, 11, 9, 11, M_[4]); s.r(4, 14, 9, 14, M_[1])
    s.r(12, 13, 13, 28, M_[2]); s.r(12, 13, 12, 28, M_[3]); s.r(11, 11, 14, 13, M_[3]); s.p(12, 11, CLEAR); s.p(11, 11, M_[4])
    s.r(17, 12, 18, 22, M_[3]); s.r(17, 12, 17, 22, M_[4]); s.r(16, 23, 19, 28, CP[2]); s.r(16, 23, 17, 28, CP[3])
    for x in (6, 12, 17): s.p(x + 1, 10, B_[3])
    return s

def d_notice(f):
    s = S(24, 48)
    leg(s, 3, 30, 45, W_, w=2); leg(s, 19, 30, 45, W_, w=2)
    s.r(1, 6, 22, 7, W_[4]); s.r(1, 8, 22, 31, W_[2]); s.r(1, 8, 2, 31, W_[3]); s.r(21, 8, 22, 31, W_[0])
    s.r(3, 9, 20, 29, SO[3]); s.r(3, 9, 20, 9, SO[1])
    for x, y in ((6, 13), (14, 17), (8, 23), (17, 25)): s.p(x, y, SO[2]); s.p(x + 1, y, SO[2])
    for x0, y0, c in ((4, 11, CR), (12, 10, B_), (6, 20, CR), (14, 19, CR)):
        s.r(x0, y0, x0 + 5, y0 + 6, c[4] if c is CR else c[4]); s.r(x0 + 5, y0 + 1, x0 + 5, y0 + 6, c[2]); s.r(x0, y0 + 6, x0 + 5, y0 + 6, c[1])
        s.r(x0 + 1, y0 + 2, x0 + 4, y0 + 2, M_[2]); s.r(x0 + 1, y0 + 4, x0 + 3, y0 + 4, M_[2])
        s.r(x0 + 2, y0, x0 + 3, y0, BE[3]); s.p(x0 + 2, y0, BE[4])
    s.r(1, 32, 22, 32, INK[0])
    return s

def rug(main, acc, kind):
    def d(f):
        s = S(72, 48)
        s.r(2, 3, 69, 44, acc[2]); s.r(4, 5, 67, 42, main[2]); s.r(4, 5, 67, 6, main[3])
        s.r(2, 3, 69, 3, acc[3]); s.r(2, 45, 69, 46, acc[0])                         # thickness at the front edge
        if kind == 0:
            for cx in (18, 36, 54):
                for dy in range(-13, 14):
                    k = 9 - abs(dy) * 9 // 13
                    for dx in range(-k, k + 1):
                        c = acc[3] if (abs(dx) + abs(dy) * 9 // 13) > 5 else main[3]
                        if dx > 0 and dy > 0: c = acc[2] if c == acc[3] else main[2]
                        s.p(cx + dx, 24 + dy, c)
        elif kind == 1:
            for y in range(9, 42, 8): s.r(4, y, 67, y + 2, acc[3]); s.r(4, y + 2, 67, y + 2, acc[2])
        else:
            for x in range(8, 66, 12):
                for i in range(6):
                    for y0 in (8, 20, 32):
                        s.p(x + i, y0 + i, acc[4]); s.p(x + i, y0 + 12 - i - 1, acc[3])
        for y in range(5, 43):                                                       # soft fold shading on the right
            s.p(67, y, main[1])
        for x in range(2, 70, 3): s.p(x, 1, acc[2]); s.p(x, 2, acc[1]); s.p(x, 47, acc[1])
        return s
    return d

def d_banner(f):
    s = S(24, 48)
    s.r(1, 2, 22, 3, B_[3]); s.r(1, 2, 22, 2, B_[4]); s.r(1, 4, 22, 4, B_[0]); s.r(0, 2, 1, 4, B_[2]); s.r(22, 2, 23, 4, B_[1])
    s.poly([(3, 5), (20, 5), (20, 40), (12, 33), (3, 40)], T_[2])
    s.poly([(3, 5), (8, 5), (8, 36), (3, 40)], T_[3]); s.poly([(16, 5), (20, 5), (20, 40), (16, 37)], T_[1])
    s.r(3, 5, 20, 6, T_[0])                                                           # shadow under the rod
    s.poly([(12, 12), (17, 19), (12, 26), (7, 19)], CR[3]); s.poly([(12, 12), (12, 26), (7, 19)], CR[4])
    s.poly([(12, 16), (14, 19), (12, 22), (10, 19)], B_[3])
    s.r(4, 30, 19, 30, B_[3])
    return s

def poster(kind):
    def d(f):
        s = S(24, 24)
        s.r(2, 1, 21, 22, W_[2]); s.r(2, 1, 21, 1, W_[4]); s.r(2, 1, 2, 22, W_[3]); s.r(21, 1, 21, 22, W_[0]); s.r(2, 22, 21, 22, W_[0])
        bgc = [V_, G_, T_][kind]
        s.r(4, 3, 19, 20, bgc[1]); s.r(4, 3, 19, 4, bgc[0])
        if kind == 0:
            s.poly([(11, 5), (14, 9), (14, 15), (9, 15), (9, 9)], CR[3]); s.poly([(11, 5), (11, 15), (9, 15), (9, 9)], CR[4])
            s.r(10, 9, 13, 10, G_[3]); s.poly([(9, 13), (6, 17), (9, 16)], BE[3]); s.poly([(14, 13), (17, 17), (14, 16)], BE[2])
            s.r(10, 16, 13, 18, CP[3]); s.r(11, 18, 12, 19, B_[4])
        elif kind == 1:
            s.poly([(4, 20), (10, 11), (14, 16), (17, 12), (19, 15), (19, 20)], M_[2]); s.poly([(4, 20), (10, 11), (11, 13), (7, 20)], M_[3])
            dome(s, 15, 7, 3, 2.5, CR, lift=0.3, lip=False); s.p(6, 6, CR[4]); s.p(8, 9, CR[4])
        else:
            dome(s, 11.5, 11, 5, 4.5, CP, lift=0.1, lip=False); s.r(4, 11, 19, 11, B_[4]); s.r(4, 12, 19, 12, B_[1])
        for i in range(4): s.p(15 + i, 4 + i, CR[4])                                  # glare on the glass
        return s
    return d

def d_recycle(f):
    s = S(24, 48)
    slab(s, 3, 20, 18, 4, 2, T_, k=1)                                                # lid: lit top
    s.r(6, 19, 17, 20, T_[1])
    for y in range(24, 45):
        for x in range(4, 20):
            v = lum((x + 0.5 - 12) / 8.4, 0.0) + 0.05
            s.p(x, y, T_[max(0, band(v, x, y))])
    s.r(4, 24, 19, 24, T_[0]); s.r(4, 44, 19, 44, T_[0])
    for i in range(4): s.r(11 - i, 29 + i * 2, 12 + i, 30 + i * 2, L_[4] if i < 2 else L_[3])
    s.r(10, 32, 13, 33, T_[2])
    return s

simple("crate_stack", "Crate stack", "clutter", lambda f: p_crates())
simple("barrel", "Barrel", "clutter", d_barrel)
simple("tool_rack", "Tool rack", "clutter", d_tool_rack)
simple("notice_board", "Notice board", "clutter", d_notice, note="right-click to write on it")
r0, r1, r2 = [sel_outline(rug(m, a, k)(0)) for m, a, k in ((BE, CR, 0), (T_, CR, 1), (V_, V_, 2))]
save("rug", "Rug", "clutter", [3, 2], [put(r0, "rug.png"), put(r1, "rug_b.png"), put(r2, "rug_c.png")], walkable=True,
     note="three patterns: berry diamonds, teal stripes, moon-opal violet")
simple("banner", "Banner", "clutter", d_banner, wall=True)
p0, p1, p2 = [sel_outline(poster(k)(0)) for k in range(3)]
save("poster", "Poster", "clutter", [1, 1], [put(p0, "poster.png"), put(p1, "poster_b.png"), put(p2, "poster_c.png")], wall=True)
simple("recycling_bin", "Recycling bin", "clutter", d_recycle)

# ======================================================================== FESTIVAL
def d_moon_banner(f):
    s = S(24, 48)
    cylinder(s, 3, 3, 4, 45, B_, top=True); slab(s, 1, 7, 43, 2, 2, B_, k=1)
    s.r(2, 1, 5, 2, B_[4])
    s.poly([(5, 4), (21, 4), (21, 26), (13, 22), (5, 26)], V_[1])
    s.poly([(5, 4), (10, 4), (10, 24), (5, 26)], V_[2]); s.poly([(17, 4), (21, 4), (21, 26), (17, 24)], V_[0])
    s.r(5, 4, 21, 4, V_[3])
    s.poly([(10, 8), (15, 8), (17, 10), (17, 16), (15, 18), (10, 18), (13, 15), (13, 11)], CR[4])
    s.poly([(15, 8), (17, 10), (17, 16), (15, 18), (14, 17), (15, 15), (15, 11)], CR[2])
    s.p(16, 9, B_[4]); s.r(8, 19, 9, 20, B_[4]); s.r(18, 20, 18, 20, B_[3])
    return s

def d_refugee_lantern(f):
    s = S(24, 48)
    s.r(10, 3, 13, 3, B_[3]); s.r(9, 4, 9, 7, B_[2]); s.r(14, 4, 14, 7, B_[1])
    slab(s, 5, 18, 8, 3, 2, CP, k=1)
    s.r(6, 14, 17, 33, B_[4]); s.r(6, 14, 8, 33, CP[3]); s.r(15, 14, 17, 33, CP[2]); s.r(17, 14, 17, 33, CP[1])
    s.r(11, 14, 12, 33, CP[2]); s.r(9, 18, 10, 28, CR[4]); s.r(6, 14, 17, 14, CP[1])
    slab(s, 5, 18, 33, 3, 2, CP, k=1)
    slab(s, 8, 15, 39, 3, 3, W_, k=1)
    s.poly([(17, 20), (21, 24), (20, 29), (18, 25)], BE[3]); s.poly([(17, 20), (18, 25), (19, 22)], BE[4])
    return s

simple("landing_day_moon_banner", "Landing Day moon banner", "festival", d_moon_banner)
simple("refugee_night_lantern", "Refugee Night lantern", "festival", d_refugee_lantern); add_glow("refugee_night_lantern", 48, 48, 18, (12, 22))

# ---- (more categories follow)

with open(os.path.join(OUT, "manifest.json"), "w") as fh:
    json.dump(MANIFEST, fh, indent=1)
print(len(MANIFEST), "pieces,", len(os.listdir(OUT)), "files")
