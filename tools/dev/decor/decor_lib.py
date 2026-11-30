"""Echo Landing decoration drawing library (30 Nov 2026): palette, outlines and depth helpers.
Used by tools/dev/decor/decor_art.py. Style rules: docs art style guide v3, section 7."""

import os, random, sys
from PIL import Image, ImageDraw
import numpy as np


def C(h):
    h = h.lstrip("#"); return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)
RAMPS = {
    "ink":    ["3e2422", "5b332d", "6e4238", "8a5a48", "a8786a"],
    "cream":  ["a8957a", "c4b090", "dcc9a6", "efe2c4", "fff3d6"],
    "teal":   ["1f4a4e", "2a6b6a", "3a8f86", "5ab3a2", "8fd6c0"],
    "wood":   ["4e2a1e", "7d4a2e", "a0643a", "c4864e", "e0aa6e"],
    "brass":  ["6e4a1e", "9a6c24", "c4962e", "e2bf4a", "f6e08a"],
    "copper": ["6a2618", "a84a26", "d0702e", "ee9a44", "f8c278"],
    "leaf":   ["1c3428", "2f6038", "46863e", "70ac4a", "a8d066"],
    "soil":   ["4e3226", "6c4630", "8c5e3c", "ae7c52", "cc9e72"],
    "moon":   ["3c3846", "5e5a68", "8c8890", "b0aca8", "d2cec4"],
    "berry":  ["4e1828", "8a2a3a", "b43e48", "d86460", "f09a88"],
    "violet": ["2a1c48", "4a3478", "6e4ea0", "9474c4", "bca2e0"],
    "glow":   ["1e3a6a", "2a5a9a", "3a86c8", "64b4e8", "a6e0f8"],
}
R = {k: [C(x) for x in v] for k, v in RAMPS.items()}
CLEAR = (0, 0, 0, 0)
# selective outline colours: (shadow side, lit side) per ramp
OUTLINE = {"cream": (R["soil"][1], R["soil"][2]), "moon": (R["moon"][0], R["moon"][1]), "teal": (R["teal"][0], R["teal"][1]),
           "wood": (R["wood"][0], R["wood"][1]), "brass": (R["wood"][0], R["brass"][0]), "copper": (R["copper"][0], R["wood"][1]),
           "leaf": (R["leaf"][0], R["leaf"][1]), "soil": (R["soil"][0], R["soil"][1]), "berry": (R["berry"][0], R["berry"][1]),
           "violet": (R["violet"][0], R["violet"][1]), "glow": (R["glow"][0], R["glow"][1]), "ink": (R["ink"][0], R["ink"][0])}
LOOKUP = {}
for k, v in R.items():
    for i, c in enumerate(v): LOOKUP.setdefault(c[:3], (k, i))

class S:
    def __init__(s, w, h):
        s.w, s.h = w, h; s.im = Image.new("RGBA", (w, h), CLEAR); s.d = ImageDraw.Draw(s.im)
    def r(s, x0, y0, x1, y1, c):
        if x1 >= x0 and y1 >= y0: s.d.rectangle([x0, y0, x1, y1], fill=c)
    def p(s, x, y, c):
        if 0 <= x < s.w and 0 <= y < s.h: s.im.putpixel((int(x), int(y)), c)
    def g(s, x, y):
        if 0 <= x < s.w and 0 <= y < s.h: return s.im.getpixel((int(x), int(y)))
        return CLEAR
    def poly(s, pts, c): s.d.polygon(pts, fill=c)
    def ln(s, pts, c): s.d.line(pts, fill=c)

def sel_outline(s):
    a = np.array(s.im); h, w = a.shape[:2]; m = a[:, :, 3] > 0
    out = a.copy()
    for y in range(h):
        for x in range(w):
            if m[y, x]: continue
            # neighbours: prefer below/right (we're on the lit side if the shape is below/right of us)
            best = None
            for dx, dy, lit in ((0, 1, True), (1, 0, True), (0, -1, False), (-1, 0, False)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and m[ny, nx]:
                    best = (tuple(a[ny, nx][:3]), lit); break
            if best is None: continue
            ramp = LOOKUP.get(best[0], ("ink", 2))[0]
            dark, light = OUTLINE.get(ramp, (R["ink"][1], R["ink"][2]))
            out[y, x] = dark if best[1] else R["ink"][0]
    s.im = Image.fromarray(out); s.d = ImageDraw.Draw(s.im); return s

def ao(s, x0, y0, x1, y1):
    """Darken existing pixels one step in their ramp (contact shadow / ambient occlusion)."""
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            c = s.g(x, y)
            if c[3] == 0: continue
            k = LOOKUP.get(c[:3])
            if k and k[1] > 0: s.p(x, y, R[k[0]][k[1] - 1])

def octo(s, x0, y0, x1, y1, c, k=2):
    s.poly([(x0 + k, y0), (x1 - k, y0), (x1, y0 + k), (x1, y1 - k), (x1 - k, y1), (x0 + k, y1), (x0, y1 - k), (x0, y0 + k)], c)

def cyl(s, x0, y0, x1, y1, rp, hi=True):
    """Vertical cylinder / post: bands dark-left rim, highlight at a third, shade to the right."""
    w = x1 - x0 + 1
    for i in range(w):
        t = i / max(1, w - 1)
        if t < 0.12: c = rp[2]
        elif t < 0.42: c = rp[4] if (hi and 0.2 <= t < 0.34) else rp[3]
        elif t < 0.75: c = rp[2]
        else: c = rp[1]
        s.r(x0 + i, y0, x0 + i, y1, c)

def plank(s, x0, y0, x1, y1, rp, seed, horiz=True, knots=True):
    """Wood surface with grain streaks, a lit top edge and a dark seam at the bottom."""
    rnd = random.Random(seed)
    s.r(x0, y0, x1, y1, rp[3])
    if horiz:
        s.r(x0, y0, x1, y0, rp[4]); s.r(x0, y1, x1, y1, rp[1])
        for y in range(y0 + 1, y1):
            x = x0 + rnd.randrange(0, 4)
            while x < x1 - 1:
                L = rnd.randrange(3, 8)
                if rnd.random() < 0.55: s.r(x, y, min(x1 - 1, x + L), y, rp[2])
                x += L + rnd.randrange(2, 6)
        if knots and x1 - x0 > 8 and y1 - y0 >= 3:
            kx = rnd.randrange(x0 + 2, x1 - 3); ky = rnd.randrange(y0 + 1, max(y0 + 2, y1 - 1))
            s.r(kx, ky, kx + 1, ky, rp[1]); s.p(kx - 1, ky, rp[2]); s.p(kx + 2, ky, rp[2])
    else:
        s.r(x0, y0, x0, y1, rp[4]); s.r(x1, y0, x1, y1, rp[1])
        for x in range(x0 + 1, x1):
            y = y0 + rnd.randrange(0, 4)
            while y < y1 - 1:
                L = rnd.randrange(3, 8)
                if rnd.random() < 0.55: s.r(x, y, x, min(y1 - 1, y + L), rp[2])
                y += L + rnd.randrange(2, 6)

LEAF = [(1, 0), (2, 0), (0, 1), (1, 1), (2, 1), (3, 1), (1, 2), (2, 2)]
def foliage(s, x0, y0, x1, y1, rp, seed, n=None, k=4, tint=None):
    """Lush mass of small leaves, dark at the back and bottom right, lit at the top left."""
    rnd = random.Random(seed)
    octo(s, x0, y0, x1, y1, rp[0], k)
    octo(s, x0 + 1, y0 + 1, x1 - 1, y1 - 1, rp[1], max(1, k - 1))
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2; rx, ry = (x1 - x0) / 2, (y1 - y0) / 2
    n = n or int((x1 - x0) * (y1 - y0) / 5)
    pts = []
    for _ in range(n * 3):
        x = rnd.uniform(x0 + 1, x1 - 3); y = rnd.uniform(y0 + 1, y1 - 3)
        dx, dy = abs(x + 1.5 - cx) / rx, abs(y + 1.5 - cy) / ry
        if max(dx, dy, (dx + dy) * 0.72) < 0.92: pts.append((x, y))
        if len(pts) >= n: break
    pts.sort(key=lambda p: (p[1], p[0]))
    for x, y in pts:
        light = (-(x - cx) / rx - (y - cy) / ry) * 0.5 + rnd.uniform(-0.35, 0.35)
        sh = 3 if light > 0.45 else 2 if light > -0.25 else 1
        if tint and rnd.random() < 0.18: base = tint
        else: base = rp
        for (px, py) in LEAF: s.p(int(x) + px, int(y) + py, base[sh])
        s.p(int(x) + 1, int(y) + 2, base[max(0, sh - 1)]); s.p(int(x) + 2, int(y) + 2, base[max(0, sh - 1)])
        if sh == 3: s.p(int(x) + 1, int(y), base[4])

def save(s, name):
    s.im.save(os.path.join(OUT, name)); return s

# ===================================================================== FLOORS (24 x 24)
def wp(s, x, y, c): s.p(x % 24, y % 24, c)
def f_brick():
    """Calm terracotta brick: two close tones, light mortar, a lit top row per brick, few chips."""
    s = S(24, 24); cp, so, cr = R["copper"], R["soil"], R["cream"]
    s.r(0, 0, 23, 23, cr[2]); rnd = random.Random(3)
    for row in range(6):
        off = 4 if row % 2 else 0
        for col in range(3):
            fam = cp if rnd.random() < 0.7 else so
            mid = fam[2] if fam is cp else fam[3]; lo = fam[1] if fam is cp else fam[2]; hi = fam[3] if fam is cp else fam[4]
            x0, y0 = col * 8 + off, row * 4
            for y in range(3):
                for x in range(7):
                    c = mid
                    if y == 0 and x < 6: c = hi
                    if y == 2 and x >= 4: c = lo
                    wp(s, x0 + x, y0 + y, c)
            if rnd.random() < 0.3: wp(s, x0 + rnd.randrange(1, 5), y0 + 1, lo)
            for x in range(8): wp(s, x0 + x, y0 + 3, cr[1] if x >= 3 else cr[2])
            for y in range(3): wp(s, x0 + 7, y0 + y, cr[1])
    return s

def f_cobbles():
    """Moon-rock cobbles: big stones with soft tops, gaps only one step darker."""
    s = S(24, 24); m, so, l = R["moon"], R["soil"], R["leaf"]
    s.r(0, 0, 23, 23, m[1]); rnd = random.Random(8)
    stones = [(0, 0, 9, 7), (9, 0, 8, 8), (17, 0, 7, 7), (0, 7, 7, 9), (7, 8, 9, 8), (16, 7, 8, 9),
              (0, 16, 9, 8), (9, 16, 7, 8), (16, 16, 8, 8)]
    for (x0, y0, w, h) in stones:
        fam = m if rnd.random() < 0.75 else so
        b = 3 if fam is m else 4
        for y in range(h - 1):
            for x in range(w - 1):
                if (x in (0, w - 2)) and (y in (0, h - 2)): continue
                c = fam[b - 1]
                if y <= 1 or x == 0: c = fam[b]
                if y >= h - 3 and x >= 2: c = fam[b - 2] if fam is m else fam[b - 2]
                wp(s, x0 + x, y0 + y, c)
        wp(s, x0 + 2, y0 + 1, fam[min(4, b + 1)] if b < 4 else R["cream"][3]); wp(s, x0 + 3, y0 + 1, fam[min(4, b + 1)] if b < 4 else R["cream"][3])
        if rnd.random() < 0.3: wp(s, x0 + w - 1, y0 + h - 1, l[2])
    return s


INK = R["ink"]

def slab(s, x0, x1, yt, depth, front, rp, k=2, top=None, frontrp=None):
    """Top face (depth rows, lit) over a front face (front rows, darker). 45-degree cut back corners."""
    top = top or rp; fr = frontrp or rp
    yf = yt + depth
    s.poly([(x0 + k, yt), (x1 - k, yt), (x1, yt + k), (x1, yf - 1), (x0, yf - 1), (x0, yt + k)], top[3])
    s.r(x0 + k, yt, x1 - k, yt, top[4]); s.poly([(x0, yt + k), (x0 + k, yt), (x0 + k + 1, yt), (x0 + 1, yt + k + 1), (x0 + 1, yf - 2), (x0, yf - 2)], top[4])
    s.r(x1 - 1, yt + k, x1, yf - 1, top[2])
    if front > 0:
        s.r(x0, yf, x1, yf + front - 1, fr[1]); s.r(x0, yf, x1, yf, fr[2]); s.r(x0, yf + front - 1, x1, yf + front - 1, fr[0])
        s.r(x0, yf, x0, yf + front - 2, fr[2])

def leg(s, x, y0, y1, rp, back=False, w=2):
    if back: s.r(x, y0, x + w - 1, y1, rp[0]); s.r(x, y0, x, y1, rp[1])
    else:
        s.r(x, y0, x + w - 1, y1, rp[2]); s.r(x, y0, x, y1, rp[3])
        if w > 2: s.r(x + w - 1, y0, x + w - 1, y1, rp[1])
        s.r(x, y0, x + w - 1, y0 + 1, rp[1])  # shaded under the top

def cylinder(s, x0, y0, x1, y1, rp, top=True):
    cyl(s, x0, y0, x1, y1, rp)
    w = x1 - x0 + 1
    s.r(x0 + w * 3 // 4, y0, x1, y1, rp[1]); s.r(x1, y0, x1, y1, rp[0])
    if top: s.r(x0 + 1, y0, x1 - 1, y0, rp[4])

# ---------------------------------------------------------------- pieces
def p_patio_table():
    s = S(24, 48); c, t, m = R["cream"], R["teal"], R["moon"]
    # pedestal first (behind the top's shadow)
    cylinder(s, 10, 30, 13, 42, m, top=False); s.r(10, 30, 13, 33, m[0])
    slab(s, 4, 19, 40, 3, 3, m, k=1)
    # octagonal top: big lit face, inset teal inlay, darker front rim
    slab(s, 1, 22, 14, 13, 4, c, k=4)
    s.poly([(7, 17), (16, 17), (19, 20), (19, 24), (4, 24), (4, 20)], c[3]); s.ln([(7, 17), (16, 17), (19, 20), (19, 24)], c[2]); s.ln([(4, 24), (4, 20), (7, 17)], c[4])
    s.r(1, 28, 22, 28, t[2]); s.r(1, 27, 22, 27, c[2])
    s.r(14, 21, 16, 22, c[2]); s.r(14, 21, 15, 21, c[1])  # cup ring
    return sel_outline(s)

def p_patio_chair():
    s = S(24, 48); m, t = R["moon"], R["teal"]
    # back legs (dark, behind), back posts
    leg(s, 7, 34, 41, m, back=True); leg(s, 15, 34, 41, m, back=True)
    for x in (4, 18): s.r(x, 6, x + 1, 26, m[2]); s.r(x, 6, x, 26, m[3]); s.r(x + 1, 6, x + 1, 26, m[1])
    # back rest: lit top cap, padded front face, tufts
    s.r(4, 4, 19, 6, m[3]); s.r(4, 4, 19, 4, m[4]); s.r(4, 6, 19, 6, m[1])
    s.r(6, 7, 17, 20, t[2]); s.r(6, 7, 17, 8, t[3]); s.r(6, 9, 7, 19, t[3]); s.r(16, 9, 17, 20, t[1]); s.r(6, 19, 17, 20, t[1])
    for x, y in ((9, 12), (14, 12), (11, 16)): s.p(x, y, t[0]); s.p(x - 1, y - 1, t[3])
    # seat: deep, puffy top face, dark front edge, dark shadow band under the back rest
    slab(s, 3, 20, 21, 10, 3, t, k=2)
    s.r(4, 21, 19, 22, t[1])  # shadow of the back rest on the seat
    s.r(5, 24, 9, 25, t[4])
    # front legs
    leg(s, 3, 34, 45, m, w=3); leg(s, 18, 34, 45, m, w=3)
    return sel_outline(s)

def p_park_bench():
    s = S(48, 48); t, w = R["teal"], R["wood"]
    vert = [w[0], w[1], w[1], w[2], w[3]]          # upright boards face you: one step darker than the seat
    for x in (9, 37): leg(s, x, 37, 43, t, back=True)
    for x in (4, 42): s.r(x, 6, x + 1, 24, t[2]); s.r(x, 6, x, 24, t[3]); s.r(x + 1, 6, x + 1, 24, t[1])
    s.r(4, 5, 43, 6, t[3]); s.r(4, 5, 43, 5, t[4])            # top rail
    for i, y in enumerate((8, 15)):
        plank(s, 6, y, 41, y + 4, vert, 10 + i); s.r(6, y + 5, 41, y + 6, INK[0])
    s.r(6, 22, 41, 24, INK[0])                                 # deep gap where back meets seat
    for i, y in enumerate((25, 29, 33)):
        plank(s, 3, y, 44, y + 2, w, 20 + i, knots=(i == 1)); s.r(3, y + 3, 44, y + 3, w[1])
    s.r(3, 25, 44, 25, w[2])                                    # seat shadowed under the backrest
    s.r(3, 37, 44, 38, w[1]); s.r(3, 37, 44, 37, w[2]); s.r(3, 39, 44, 39, INK[0])
    for x0 in (1, 43):
        s.r(x0, 20, x0 + 3, 22, t[4]); s.r(x0, 23, x0 + 3, 39, t[1]); s.r(x0, 23, x0, 39, t[2])
        leg(s, x0, 40, 45, t, w=4)
    return sel_outline(s)

def p_crates():
    s = S(24, 48); w, m = R["wood"], R["moon"]
    dark = [w[0], w[0], w[1], w[2], w[2]]
    def crate(x0, x1, yt, depth, front, seed):
        # lid: lit boards running left to right
        for i, y in enumerate(range(yt, yt + depth, 3)):
            plank(s, x0, y, x1, min(yt + depth - 1, y + 2), w, seed + i, knots=False)
        s.r(x0, yt, x1, yt, w[4])
        # front: darker boards, frame, brace
        yf = yt + depth
        for i, y in enumerate(range(yf, yf + front, 4)):
            plank(s, x0, y, x1, min(yf + front - 1, y + 3), dark, seed + 10 + i, knots=False)
        s.r(x0, yf, x1, yf, w[1]); s.r(x0, yf, x0 + 1, yf + front - 1, w[2]); s.r(x1 - 1, yf, x1, yf + front - 1, w[0])
        s.ln([(x0 + 2, yf + front - 2), (x1 - 2, yf + 1)], w[2])
        for bx, by in ((x0, yf), (x1 - 2, yf), (x0, yf + front - 3), (x1 - 2, yf + front - 3)):
            s.r(bx, by, bx + 2, by + 2, m[2]); s.p(bx, by, m[4]); s.p(bx + 2, by + 2, m[0])
        s.r(x0, yf + front - 1, x1, yf + front - 1, INK[0])
    crate(1, 22, 25, 8, 12, 40)
    # the top crate sits back-left; its shadow falls on the lower lid
    for y in range(25, 30):
        for x in range(4, 22):
            if x > 6 + (y - 25): ao(s, x, y, x, y)
    crate(3, 17, 7, 7, 10, 50)
    s.r(6, 18, 13, 19, R["teal"][2]); s.r(6, 18, 7, 19, R["teal"][3])
    return sel_outline(s)

def p_floor_lamp():
    s = S(24, 48); b, c = R["brass"], R["cream"]
    cylinder(s, 10, 17, 13, 40, b, top=False); s.r(10, 17, 13, 19, b[0])  # under the shade
    s.r(9, 29, 14, 30, b[3]); s.r(9, 31, 14, 31, b[1])                    # collar
    slab(s, 5, 18, 39, 4, 3, b, k=2)                                      # base: lit top
    # shade: you see into its top (dark inside, lit back rim), pleated body, glowing underside
    s.poly([(3, 15), (20, 15), (17, 4), (6, 4)], c[3])
    s.poly([(3, 15), (8, 15), (9, 4), (6, 4)], c[4]); s.poly([(15, 15), (20, 15), (17, 4), (14, 4)], c[2]); s.poly([(18, 15), (20, 15), (17, 6)], c[1])
    for x in (9, 12): s.ln([(x - 1, 14), (x, 6)], c[2])
    s.r(6, 2, 17, 4, c[4]); s.r(7, 3, 16, 4, c[1]); s.r(8, 4, 15, 4, c[0])
    s.r(3, 15, 20, 17, b[4]); s.r(5, 17, 18, 17, b[3]); s.r(3, 15, 20, 15, c[2])
    return sel_outline(s)

def p_glow_lantern():
    s = S(24, 48); m, b, cp, cr = R["moon"], R["brass"], R["copper"], R["cream"]
    s.r(10, 9, 13, 9, m[3]); s.r(9, 10, 9, 12, m[2]); s.r(14, 10, 14, 12, m[1])     # squared handle
    slab(s, 6, 17, 13, 4, 2, m, k=2)                                             # cap: lit top
    s.r(7, 19, 16, 36, b[3]); s.r(8, 20, 11, 33, b[4]); s.r(12, 27, 15, 36, cp[3]); s.r(8, 33, 15, 36, cp[3])
    s.r(10, 23, 13, 31, cr[4]); s.r(14, 20, 15, 36, cp[2])
    for x in (7, 11): s.r(x, 19, x, 36, m[2])
    s.r(16, 19, 16, 36, m[0]); s.ln([(8, 22), (10, 20)], cr[4])
    s.r(7, 19, 16, 19, INK[1])                                                   # shadow under the cap
    slab(s, 5, 18, 37, 3, 2, m, k=1)
    s.r(7, 42, 16, 45, m[1]); s.r(7, 42, 8, 45, m[2]); s.r(15, 42, 16, 45, m[0])
    return sel_outline(s)

def p_duskwood_fence():
    frames = []
    w = R["wood"]
    for west, east in ((0, 0), (0, 1), (1, 0), (1, 1)):
        s = S(24, 48)
        for a, b, on in ((0, 9, west), (14, 23, east)):
            if on:
                for i, y in enumerate((26, 35)):
                    s.r(a, y, b, y + 1, w[3]); s.r(a, y, b, y, w[4])          # rail top face
                    plank(s, a, y + 2, b, y + 4, [w[0], w[1], w[1], w[2], w[2]], i + 3, knots=False)
                    s.r(a, y + 5, b, y + 5, INK[1])
        # square post: lit top face, lit left, dark right, darker where rails cross
        s.r(9, 18, 14, 20, w[3]); s.r(9, 18, 14, 18, w[4]); s.r(9, 18, 9, 20, w[4])
        s.r(9, 21, 14, 45, w[2]); s.r(9, 21, 10, 45, w[3]); s.r(13, 21, 14, 45, w[1]); s.r(14, 21, 14, 45, w[0])
        for y in (24, 33, 41): s.r(11, y, 12, y + 1, w[1])
        for y in (28, 37): s.p(11, y, R["moon"][3]); s.p(12, y, R["moon"][1])
        s.r(9, 21, 14, 21, w[1])
        frames.append(sel_outline(s))
    return frames

def pot3(s, x0, x1, yt, yb, rp, soil=True):
    """Clay pot seen from above-front: rim ring with soil inside, body shaded lit-left to dark-right."""
    w = x1 - x0
    for i in range(w + 1):
        t = i / w
        c = rp[3] if t < 0.3 else rp[2] if t < 0.65 else rp[1]
        if t < 0.12: c = rp[2]
        top = yt + 1; bot = yb
        inset = int(2 * (yb - top) / (yb - top)) if False else 0
        xx = x0 + i
        if xx < x0 + 2 + 0 or xx > x1 - 2: continue
        s.r(xx, top, xx, bot, c)
    s.poly([(x0 + 1, yt + 1), (x0 + 3, yt + 1), (x0 + 4, yb), (x0 + 2, yb)], rp[2])
    s.poly([(x1 - 3, yt + 1), (x1 - 1, yt + 1), (x1 - 2, yb), (x1 - 4, yb)], rp[1])
    s.r(x0 + 4, yt + 4, x0 + 5, yt + 7, rp[4])
    # rim: lit back, darker front band, soil seen inside
    s.r(x0 - 1, yt - 4, x1 + 1, yt, rp[3]); s.r(x0, yt - 4, x1, yt - 4, rp[4])
    if soil: s.r(x0 + 1, yt - 3, x1 - 1, yt - 2, R["soil"][0]); s.r(x0 + 1, yt - 3, x1 - 1, yt - 3, INK[0])
    s.r(x0 - 1, yt - 1, x1 + 1, yt, rp[2]); s.r(x0 - 1, yt + 1, x1 + 1, yt + 1, rp[0])
    s.r(x1, yt - 3, x1 + 1, yt, rp[1])
    s.r(x0 + 2, yb, x1 - 2, yb, rp[0])

def p_fern():
    s = S(24, 48); l = R["leaf"]
    pot3(s, 5, 18, 34, 45, R["soil"])
    # back fronds dark, front fronds lit, arching out over the rim
    fronds = [(-0.55, -1.0, 15, 0), (0.6, -1.0, 15, 0), (-0.1, -1.0, 16, 0), (0.25, -1.0, 15, 0),
              (-1.0, -0.5, 13, 1), (1.0, -0.45, 13, 1), (-1.0, 0.05, 10, 2), (1.0, 0.1, 10, 2)]
    for dx, dy, n, layer in fronds:
        x, y = 11.5, 31.0
        base = 1 if layer == 0 else 2 if layer == 1 else 3
        for i in range(n):
            x += dx * 0.9; y += dy * 0.9 + (0.08 * i if layer else 0)
            sh = min(4, base + (1 if dx < 0 else 0))
            if i % 2 == 0:
                s.p(x - 1, y + 1, l[sh]); s.p(x + 1, y + 1, l[max(0, sh - 1)]); s.p(x - 2, y + 2, l[max(0, sh - 1)]); s.p(x + 2, y + 2, l[0])
            s.p(x, y, l[sh]); s.p(x, y + 1, l[max(0, sh - 1)])
        s.p(x, y, l[4] if layer else l[2])
    return sel_outline(s)

def p_sunflower():
    s = S(24, 48); l, b, w = R["leaf"], R["brass"], R["wood"]
    pot3(s, 5, 18, 36, 45, R["soil"])
    s.r(11, 18, 12, 33, l[2]); s.r(11, 18, 11, 33, l[3]); s.r(12, 18, 12, 33, l[1])
    s.poly([(12, 27), (20, 22), (21, 24), (14, 29)], l[1]); s.poly([(12, 27), (20, 22), (17, 25)], l[2])
    s.poly([(11, 30), (3, 25), (2, 27), (9, 32)], l[3]); s.poly([(11, 30), (3, 25), (5, 28)], l[4])
    cx, cy = 11.5, 11.0
    # back petals dark, front petals lit: depth in the flower head
    for (px, py) in ((3, -8), (8, -3), (8, 3), (3, 8), (-3, 8), (-8, 3), (-8, -3), (-3, -8)):
        s.poly([(cx, cy), (cx + px * 0.95, cy + py * 0.95), (cx + px * 0.55, cy + py * 0.6)], b[1] if px + py > 0 else b[2])
    for (px, py) in ((0, -9), (6, -6), (9, 0), (6, 6), (0, 9), (-6, 6), (-9, 0), (-6, -6)):
        lit = px + py
        col = b[4] if lit < -2 else b[3] if lit < 3 else b[2]
        nx, ny = (-py / 9.0) * 2.2, (px / 9.0) * 2.2
        s.poly([(cx + nx, cy + ny), (cx + px, cy + py), (cx - nx, cy - ny)], col)
    octo(s, 7, 7, 16, 15, w[0], 2); octo(s, 7, 7, 15, 14, w[1], 2); octo(s, 8, 8, 13, 12, w[2], 2)
    s.r(9, 8, 11, 8, w[3]); s.r(9, 9, 9, 9, w[4])
    for (x, y) in ((10, 11), (12, 10), (14, 12), (12, 13), (10, 13)): s.p(x, y, w[0])
    return sel_outline(s)

def p_tree_tub():
    s = S(24, 72); w, l, b = R["wood"], R["leaf"], R["brass"]
    cylinder(s, 10, 36, 13, 56, w, top=False); s.r(10, 36, 13, 41, w[0])
    foliage(s, 0, 2, 23, 42, l, 7, k=6, tint=R["teal"])
    # canopy underside in shadow: darken the bottom third twice
    for y in range(30, 43):
        f = 2 if y > 36 else 1
        for _ in range(f): ao(s, 0, y, 23, y)
    # tub: lit rim, soil inside, darker staves
    s.r(3, 53, 20, 57, w[3]); s.r(3, 53, 20, 53, w[4]); s.r(5, 54, 18, 56, R["soil"][0]); s.r(5, 54, 18, 54, INK[0])
    for i, x in enumerate(range(3, 21, 3)):
        plank(s, x, 58, min(20, x + 2), 68, [w[0], w[1], w[1], w[2], w[2]], 30 + i, horiz=False)
    s.r(3, 58, 20, 58, w[0])
    for y in (60, 65): s.r(3, y, 20, y, b[2]); s.r(3, y, 7, y, b[3]); s.r(18, y, 20, y, b[1])
    s.r(3, 68, 20, 68, INK[0])
    return sel_outline(s)

def p_lumen_fungus():
    s = S(48, 72); c, v, t, g = R["cream"], R["violet"], R["teal"], R["glow"]
    cylinder(s, 20, 30, 27, 66, c, top=False)
    for y in range(36, 44): ao(s, 20, y, 27, y)          # deep shadow under the cap
    for y in range(36, 40): ao(s, 20, y, 27, y)
    s.poly([(16, 46), (31, 46), (33, 50), (14, 50)], c[2]); s.poly([(16, 46), (21, 46), (19, 50), (14, 50)], c[4]); s.r(14, 50, 33, 51, c[0])
    s.poly([(15, 69), (19, 63), (28, 63), (32, 69)], c[2]); s.r(15, 69, 32, 70, c[0]); s.r(19, 63, 23, 66, c[3])
    # cap: lit crown, mid shoulders, dark lip, near-black gills underneath
    s.poly([(1, 31), (7, 15), (15, 7), (32, 7), (40, 15), (46, 31)], v[2])
    s.poly([(7, 15), (15, 7), (32, 7), (40, 15), (34, 17), (14, 17)], v[3])
    s.poly([(15, 7), (27, 7), (22, 11), (14, 11)], v[4])
    s.poly([(1, 31), (7, 15), (14, 17), (8, 31)], v[3])
    s.poly([(36, 17), (40, 15), (46, 31), (39, 31)], v[1])
    s.r(1, 29, 46, 31, v[1]); s.r(1, 32, 46, 37, v[0])
    for x in range(4, 44, 3): s.r(x, 33, x, 37, INK[0])
    s.r(18, 35, 29, 37, INK[0])
    for (x, y, sz) in ((11, 19, 4), (25, 11, 3), (33, 20, 4), (19, 24, 3), (6, 26, 2), (40, 26, 2)):
        octo(s, x, y, x + sz, y + sz - 1, t[2], 1); s.r(x + 1, y, x + sz - 1, y, t[4]); s.p(x + 1, y + 1, g[4])
    return sel_outline(s)

def p_custodian_harbinger():
    s = S(24, 48); m, cp, b = R["moon"], R["copper"], R["brass"]
    slab(s, 1, 22, 38, 3, 5, m, k=1)              # lower step
    slab(s, 3, 20, 30, 5, 4, m, k=2)              # upper step: big lit top
    s.r(8, 36, 15, 37, cp[1]); s.r(9, 36, 14, 36, cp[2])
    s.p(17, 41, R["leaf"][2]); s.p(18, 41, R["leaf"][1])
    # crystal: lit left face, dark right face, sharp ridge; its shadow falls on the plinth top to the right
    s.poly([(12, 34), (20, 34), (18, 31), (14, 31)], m[2])
    s.poly([(7, 32), (16, 32), (17, 14), (12, 3), (11, 3), (6, 14)], cp[2])
    s.poly([(7, 32), (11, 32), (11, 4), (6, 14)], cp[3]); s.poly([(8, 28), (10, 28), (10, 8), (7, 15)], cp[4])
    s.poly([(12, 32), (16, 32), (17, 14), (12, 5)], cp[1]); s.poly([(15, 32), (16, 32), (17, 14), (16, 13)], cp[0])
    s.ln([(11, 6), (11, 31)], b[4]); s.r(9, 18, 9, 21, R["cream"][4])
    s.poly([(3, 32), (6, 32), (6, 25), (4, 23)], cp[3]); s.poly([(17, 32), (20, 32), (20, 27), (18, 25)], cp[0])
    return sel_outline(s)

def p_aquarium():
    s = S(48, 48); w, g, l, m, so = R["wood"], R["glow"], R["leaf"], R["moon"], R["soil"]
    # cabinet: lit top ledge in front of the tank, dark panelled front
    s.r(1, 29, 46, 32, w[3]); s.r(1, 29, 46, 29, w[4]); s.r(1, 29, 1, 32, w[4])
    s.r(1, 33, 46, 45, w[1]); s.r(1, 33, 46, 33, w[2]); s.r(1, 45, 46, 45, w[0])
    for x0 in (3, 25):
        s.r(x0, 35, x0 + 19, 43, w[0]); s.r(x0 + 1, 36, x0 + 18, 42, w[1]); s.r(x0 + 1, 36, x0 + 18, 36, w[2]); s.r(x0 + 1, 36, x0 + 1, 42, w[2])
        s.r(x0 + 16, 39, x0 + 17, 39, R["brass"][4]); s.p(x0 + 17, 40, R["brass"][1])
    # tank: lid seen from above, then glass front with water, sand, rock, plants, fish
    s.r(3, 2, 44, 5, m[3]); s.r(3, 2, 44, 2, m[4]); s.r(3, 5, 44, 5, m[1])
    s.r(4, 6, 43, 28, g[2]); s.r(4, 6, 43, 10, g[3])
    for y in range(17, 22):
        for x in range(4, 44):
            if (x + y) % 2 == 0: s.p(x, y, g[1])
    s.r(4, 22, 43, 28, g[1]); s.r(4, 6, 43, 6, g[0])
    s.r(4, 24, 43, 28, so[3]); s.r(4, 24, 43, 24, so[4])
    for x in range(6, 43, 4): s.p(x, 26, so[2])
    octo(s, 30, 18, 39, 26, m[2], 2); s.r(31, 19, 34, 20, m[4]); s.r(36, 21, 39, 25, m[0]); octo(s, 37, 21, 42, 26, m[1], 1)
    for x0, h in ((6, 15), (9, 11), (12, 17)):
        for i in range(h):
            xx = x0 + (1 if (i // 3) % 2 else 0); s.r(xx, 24 - i, xx + 1, 24 - i, l[3] if i % 4 < 2 else l[1])
    fx, fy = 19, 12
    s.poly([(fx, fy), (fx + 6, fy), (fx + 8, fy + 2), (fx + 6, fy + 4), (fx, fy + 4)], R["copper"][3])
    s.r(fx + 1, fy, fx + 5, fy, R["copper"][4]); s.r(fx + 1, fy + 3, fx + 6, fy + 4, R["copper"][1])
    s.poly([(fx - 3, fy - 1), (fx, fy + 2), (fx - 3, fy + 5)], R["copper"][2]); s.p(fx + 6, fy + 1, INK[0])
    for (x, y) in ((40, 8), (41, 12), (39, 15)): s.r(x, y, x + 1, y + 1, g[4])
    s.ln([(6, 14), (12, 8)], g[4]); s.ln([(7, 17), (14, 10)], g[3])
    s.r(3, 6, 3, 28, m[3]); s.r(44, 6, 44, 28, m[0])
    return sel_outline(s)

# floors from pass 2 (kept)

# ---------------------------------------------------------------- pass 3b: volume shading (30 Nov)
import math
LIGHT = (-0.55, -0.65, 0.52)
_n = math.sqrt(sum(v * v for v in LIGHT)); LIGHT = tuple(v / _n for v in LIGHT)
BAYER = [[0, 2], [3, 1]]

def lum(nx, ny):
    nz2 = 1 - nx * nx - ny * ny
    if nz2 <= 0: return -1
    nz = math.sqrt(nz2)
    return nx * LIGHT[0] + ny * LIGHT[1] + nz * LIGHT[2]

def band(v, x, y, cuts=(-0.05, 0.25, 0.52, 0.78)):
    """Light value -> ramp index 0..4, with a 2x2 dither at each band edge."""
    t = BAYER[y % 2][x % 2] / 4.0 - 0.375
    v = v + t * 0.09
    i = 0
    for c in cuts:
        if v > c: i += 1
    return i

def p_lumen_fungus():
    s = S(48, 72); c, v, t, g = R["cream"], R["violet"], R["teal"], R["glow"]
    # stem: round, shaded as a cylinder, dark at the top where the cap shades it
    for y in range(30, 67):
        for x in range(19, 29):
            nx = (x + 0.5 - 24) / 5.0
            val = lum(max(-0.99, min(0.99, nx)), 0.0)
            if y < 44: val -= (44 - y) * 0.06
            s.p(x, y, c[max(0, band(val, x, y))])
    # skirt (a ring partway down) and root flare, both shaded the same way
    for y in range(45, 51):
        for x in range(15, 33):
            if abs(x + 0.5 - 24) > 8.5 - (y - 45) * -0.2: continue
            nx = (x + 0.5 - 24) / 9.5; ny = (y - 47) / 6.0
            s.p(x, y, c[max(0, band(lum(nx, ny * 0.6) - (0.15 if y >= 49 else 0), x, y))])
    for y in range(63, 70):
        for x in range(14, 34):
            if abs(x + 0.5 - 24) > 5 + (y - 63) * 1.4: continue
            nx = (x + 0.5 - 24) / 10.0
            s.p(x, y, c[max(0, band(lum(nx, -0.3), x, y))])
    # cap: a dome. Silhouette is a faceted octagon-ish dome; shading is spherical.
    cx, cy, rx, ry = 23.5, 31.0, 22.5, 28.0
    def inside(x, y):
        dx, dy = abs(x + 0.5 - cx) / rx, (cy - (y + 0.5)) / ry
        if dy < -0.02: return False
        return max(dx, dy, (dx + dy) * 0.78, (dx * 0.6 + dy) * 0.92, (dx + dy * 0.6) * 0.92) <= 1.0
    for y in range(2, 31):
        for x in range(0, 48):
            if not inside(x, y): continue
            nx = (x + 0.5 - cx) / (rx + 1); ny = (y + 0.5 - (cy - 4)) / (ry + 1)
            val = lum(nx, ny) if lum(nx, ny) > -1 else -0.3
            val = val * 1.35 - 0.12
            if y > 24: val -= (y - 24) * 0.11       # the dome curls under at the rim
            s.p(x, y, v[max(0, band(val, x, y))])
    # rim lip and gills seen underneath: dark, with the lip catching a thin light line on the left
    for x in range(1, 47):
        s.p(x, 31, v[1] if x < 24 else v[0])
    s.r(3, 32, 44, 36, v[0])
    for x in range(5, 43, 2): s.r(x, 33, x, 36, INK[0])
    s.r(17, 34, 30, 37, INK[0]); s.r(2, 31, 12, 31, v[2])
    # spots: shaded with the dome, smaller toward the edges
    for (sx, sy, sz) in ((14, 13, 5), (27, 9, 4), (34, 18, 5), (21, 21, 4), (8, 23, 3), (40, 26, 2), (30, 26, 3)):
        nx = (sx + sz / 2 - cx) / rx; ny = (sy + sz / 2 - cy) / ry
        val = lum(nx * 0.95, ny * 0.95)
        shade = t[4] if val > 0.6 else t[3] if val > 0.3 else t[2]
        octo(s, sx, sy, sx + sz, sy + sz - 1, shade, 1 if sz > 2 else 0)
        s.r(sx + 1, sy + sz - 1, sx + sz - 1, sy + sz - 1, t[1] if val < 0.6 else t[2])
        if val > 0.45: s.p(sx + 1, sy + 1, g[4])
    return sel_outline(s)

def puff_foliage(s, puffs, rp, seed, tint=None):
    """Canopy built from leafy puffs, each shaded as a ball; drawn back (top) to front (bottom)."""
    rnd = random.Random(seed)
    stamps = []
    for (cx, cy, r, depth) in puffs:
        for _ in range(int(r * r * 1.1)):
            ang = rnd.uniform(0, 6.283); d = math.sqrt(rnd.uniform(0, 1)) * r
            x = cx + math.cos(ang) * d; y = cy + math.sin(ang) * d * 0.9
            nx = (x - cx) / (r + 0.8); ny = (y - cy) / (r + 0.8)
            val = lum(nx, ny)
            if val < -0.9: val = -0.3
            val -= depth * 0.18 + rnd.uniform(-0.08, 0.08)
            stamps.append((y + depth * 0.01, x, val))
        # a dark core so gaps between leaves read as depth, not holes
        for yy in range(int(cy - r * 0.8), int(cy + r * 0.8)):
            for xx in range(int(cx - r * 0.8), int(cx + r * 0.8)):
                dx, dy = abs(xx + 0.5 - cx) / r, abs(yy + 0.5 - cy) / r
                if max(dx, dy, (dx + dy) * 0.74) < 0.8: s.p(xx, yy, rp[0] if depth else rp[1])
    stamps.sort()
    for y, x, val in stamps:
        i = max(0, band(val, int(x), int(y), cuts=(-0.1, 0.22, 0.5, 0.76)))
        base = tint if (tint and i <= 1 and rnd.random() < 0.3) else rp
        for (px, py) in LEAF: s.p(int(x) + px - 1, int(y) + py - 1, base[i])
        s.p(int(x), int(y) + 1, base[max(0, i - 1)]); s.p(int(x) + 1, int(y) + 1, base[max(0, i - 1)])
        if i >= 3: s.p(int(x), int(y) - 1, base[min(4, i + 1)])

def p_tree_tub():
    W = 36; o = 6
    s = S(W, 72); w, l, b = R["wood"], R["leaf"], R["brass"]
    for y in range(30, 57):
        for x in range(9 + o, 15 + o):
            val = lum((x + 0.5 - 12 - o) / 3.2, 0.0) - (0.5 if y < 40 else 0.25 if y < 44 else 0)
            s.p(x, y, w[max(0, band(val, x, y))])
    s.ln([(13 + o, 36), (18 + o, 29)], w[1]); s.ln([(10 + o, 36), (5 + o, 30)], w[1])
    puffs = [(10, 11, 8, 1), (25, 10, 8, 1), (18, 5, 7, 1),
             (6, 22, 7, 0), (29, 21, 7, 0), (18, 17, 9, 0),
             (10, 31, 7, 0), (26, 31, 7, 0), (18, 28, 8, 0)]
    puff_foliage(s, puffs, l, 7, tint=R["teal"])
    for y in range(37, 42): ao(s, 9 + o, y, 14 + o, y)
    # tub rim and soil, then the trunk goes INTO the soil with a little root flare and a mound
    so = R["soil"]
    s.r(3 + o, 53, 20 + o, 57, w[3]); s.r(3 + o, 53, 20 + o, 53, w[4])
    s.r(5 + o, 54, 18 + o, 56, so[1]); s.r(5 + o, 54, 18 + o, 54, so[0])
    s.r(7 + o, 55, 16 + o, 56, so[2]); s.r(8 + o, 55, 10 + o, 55, so[3])          # soil mounded round the base
    for y in range(44, 57):
        for x in range(9 + o, 15 + o):
            val = lum((x + 0.5 - 12 - o) / 3.2, 0.0)
            s.p(x, y, w[max(0, band(val, x, y))])
    s.r(8 + o, 55, 8 + o, 56, w[2]); s.r(15 + o, 55, 15 + o, 56, w[0])           # root flare
    s.r(9 + o, 56, 14 + o, 56, w[1])
    s.r(3 + o, 57, 20 + o, 57, w[2])                                               # front rim over the base
    for i, x in enumerate(range(3, 21, 3)):
        plank(s, x + o, 58, min(20, x + 2) + o, 68, [w[0], w[1], w[1], w[2], w[2]], 30 + i, horiz=False)
    s.r(3 + o, 58, 20 + o, 58, w[0])
    for y in (60, 65): s.r(3 + o, y, 20 + o, y, b[2]); s.r(3 + o, y, 7 + o, y, b[3]); s.r(18 + o, y, 20 + o, y, b[1])
    s.r(3 + o, 68, 20 + o, 68, INK[0])
    return sel_outline(s)


# ---------------------------------------------------------------- pass 3c: top-down 3/4 perspective for round things
def p_lumen_fungus():
    """Seen from above at the game's 3/4 angle: the cap's top fills the view, the underside is a thin dark lip."""
    s = S(48, 72); c, v, t, g = R["cream"], R["violet"], R["teal"], R["glow"]
    # slim stem, round shading, darkest under the cap; a small flare at the foot
    for y in range(28, 68):
        flare = max(0, y - 63)
        for x in range(20 - flare, 28 + flare):
            nx = (x + 0.5 - 24) / (4.4 + flare)
            val = lum(max(-0.99, min(0.99, nx)), 0.0)
            if y < 40: val -= (40 - y) * 0.05
            s.p(x, y, c[max(0, band(val, x, y))])
    # cap: a wide, squashed dome (faceted outline, no circle), shaded as a dome seen from above
    cx, cy, rx, ry = 23.5, 21.0, 22.5, 14.0
    def inside(x, y):
        dx, dy = abs(x + 0.5 - cx) / rx, abs(y + 0.5 - cy) / ry
        return max(dx, dy, (dx + dy) * 0.78, (dx * 0.6 + dy) * 0.92, (dx + dy * 0.6) * 0.92) <= 1.0
    for y in range(0, 40):
        for x in range(0, 48):
            if not inside(x, y): continue
            nx = (x + 0.5 - cx) / (rx + 0.5); ny = (y + 0.5 - cy) / (ry + 0.5)
            val = lum(nx * 0.8, ny * 0.85)
            val = val * 0.95 + 0.12
            # the front edge turns under: the last rows of each column darken to the lip
            below = 0
            while inside(x, y + below + 1) and below < 4: below += 1
            if below < 3: val -= (3 - below) * 0.22
            s.p(x, y, v[max(0, band(val, x, y))])
    # thin underside lip at the front, with the stem's top in deep shadow just beneath
    for x in range(0, 48):
        ys = [y for y in range(0, 40) if inside(x, y)]
        if ys:
            yb = max(ys)
            s.p(x, yb, v[0])
            if 8 <= x <= 39: s.p(x, yb + 1, INK[0])
    # spots: foreshortened (wider than tall), shaded with the dome, a glint on the lit ones
    for (sx, sy, sw, sh) in ((11, 10, 6, 4), (23, 8, 5, 3), (32, 11, 6, 4), (18, 16, 6, 4), (6, 18, 5, 4),
                             (28, 19, 6, 4), (38, 19, 4, 3), (13, 25, 5, 3), (23, 26, 6, 3), (34, 26, 4, 3), (3, 24, 3, 3), (42, 25, 2, 2)):
        nx = (sx + sw / 2 - cx) / rx; ny = (sy + sh / 2 - cy) / ry
        val = lum(nx * 0.8, ny * 0.85) * 0.95 + 0.12
        top = t[4] if val > 0.7 else t[3] if val > 0.35 else t[2]
        bot = t[3] if val > 0.7 else t[2] if val > 0.35 else t[1]
        s.r(sx + 1, sy, sx + sw - 2, sy, top); s.r(sx, sy + 1, sx + sw - 1, sy + sh - 2, top)
        s.r(sx + 1, sy + sh - 1, sx + sw - 2, sy + sh - 1, bot)
        if sh == 2: s.r(sx, sy + 1, sx + sw - 1, sy + 1, bot)
        if val > 0.55: s.p(sx + 1, sy, g[4])
    return sel_outline(s)


# ======================================================================== more helpers (full pack)
def fac(dx, dy):
    """Faceted 'roundness' (no circles): 16-sided distance."""
    return max(dx, dy, (dx + dy) * 0.78, (dx * 0.6 + dy) * 0.92, (dx + dy * 0.6) * 0.92)

def dome(s, cx, cy, rx, ry, rp, lift=0.12, gain=1.0, lip=True, under=None):
    """A dome / cushion / cap seen from the game's top-down angle: bright crown top-left, dark front-right rim,
    a dark lip along the front edge. Returns the inside test."""
    def inside(x, y):
        return fac(abs(x + 0.5 - cx) / rx, abs(y + 0.5 - cy) / ry) <= 1.0
    for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
        for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
            if not inside(x, y): continue
            v = lum((x + 0.5 - cx) / (rx + 0.5) * 0.85, (y + 0.5 - cy) / (ry + 0.5) * 0.85) * gain + lift
            if lip:
                below = 0
                while inside(x, y + below + 1) and below < 3: below += 1
                if below < 2: v -= (2 - below) * 0.25
            s.p(x, y, rp[max(0, band(v, x, y))])
    if under:
        for x in range(int(cx - rx), int(cx + rx) + 1):
            ys = [y for y in range(int(cy - ry) - 1, int(cy + ry) + 2) if inside(x, y)]
            if ys: s.p(x, max(ys) + 1, under)
    return inside

def ball(s, cx, cy, rx, ry, rp, lift=0.1):
    """A solid round form (pot belly, barrel side, boulder) lit top-left."""
    return dome(s, cx, cy, rx, ry, rp, lift=lift, lip=False)

def crystal(s, x0, x1, ybase, ytop, rp, tip=None):
    """A faceted crystal: lit left face, dark right face, bright ridge, sharp 45-degree tip."""
    mid = (x0 + x1) // 2; tip = tip if tip is not None else mid
    k = min(4, (x1 - x0) // 2 + 1)
    s.poly([(x0, ybase), (x1, ybase), (x1, ytop + k), (tip, ytop), (x0, ytop + k)], rp[2])
    s.poly([(x0, ybase), (mid, ybase), (mid, ytop + 1), (tip, ytop), (x0, ytop + k)], rp[3])
    s.poly([(x0 + 1, ybase - 2), (x0 + max(1, (mid - x0) // 2), ybase - 2), (x0 + max(1, (mid - x0) // 2), ytop + k + 1), (x0 + 1, ytop + k + 2)], rp[4])
    s.poly([(x1 - max(1, (x1 - mid) // 2), ybase), (x1, ybase), (x1, ytop + k), (x1 - max(1, (x1 - mid) // 2), ytop + k - 1)], rp[1])
    s.ln([(mid, ytop + 2), (mid, ybase - 1)], rp[4])

def glass(s, x0, y0, x1, y1, tint=None, glint=True):
    g = tint or R["glow"]
    s.r(x0, y0, x1, y1, g[3]); s.r(x0, y0, x1, y0 + 1, g[4]); s.r(x1, y0, x1, y1, g[2])
    if glint:
        for i in range(min(x1 - x0, y1 - y0) // 2):
            s.p(x0 + 2 + i, y1 - 3 - i, R["cream"][4])
            if i % 3 != 2: s.p(x0 + 4 + i, y1 - 3 - i, R["cream"][4])

def soil_box(s, x0, x1, yt, depth, front, rp, soil=True, frontrp=None):
    """A planter / tub / trough: lit rim round a dark soil top, darker front."""
    slab(s, x0, x1, yt, depth, front, rp, k=1, frontrp=frontrp)
    if soil and depth >= 4:
        s.r(x0 + 2, yt + 1, x1 - 2, yt + depth - 2, R["soil"][1]); s.r(x0 + 2, yt + 1, x1 - 2, yt + 1, R["soil"][0])
        for x in range(x0 + 4, x1 - 2, 5): s.p(x, yt + depth - 2, R["soil"][2])

def post(s, x0, x1, yt, yb, rp, cap=2):
    """Square post: lit top face, lit left, dark right."""
    s.r(x0, yt, x1, yt + cap - 1, rp[3]); s.r(x0, yt, x1, yt, rp[4])
    s.r(x0, yt + cap, x1, yb, rp[2]); s.r(x0, yt + cap, x0, yb, rp[3]); s.r(x1, yt + cap, x1, yb, rp[0])
    if x1 - x0 >= 3: s.r(x1 - 1, yt + cap, x1 - 1, yb, rp[1])
    s.r(x0, yt + cap, x1, yt + cap, rp[1])

def lit_screen(s, x0, y0, x1, y1, rp=None):
    g = rp or R["glow"]
    s.r(x0, y0, x1, y1, g[1]); s.r(x0 + 1, y0 + 1, x1 - 1, y1 - 1, g[2])
    s.r(x0 + 1, y0 + 1, x1 - 1, y0 + 1, g[3]); s.p(x0 + 1, y0 + 1, g[4])

def glow(w, h, cx, cy, rad):
    im = Image.new("RGBA", (w, h), CLEAR); px = im.load()
    for y in range(h):
        for x in range(w):
            dx, dy = abs(x + 0.5 - cx), abs(y + 0.5 - cy)
            d = max(dx, dy, (dx + dy) * 0.72) / rad
            for lim, a in ((0.35, 190), (0.6, 120), (0.82, 65), (1.0, 30)):
                if d <= lim: px[x, y] = (255, 246, 214, a); break
    return im

def strip(frames):
    w, h = frames[0].w, frames[0].h
    im = Image.new("RGBA", (w * len(frames), h), CLEAR)
    for i, f in enumerate(frames): im.paste(f.im, (i * w, 0))
    return im

def mirror(s):
    t = S(s.w, s.h); t.im = s.im.transpose(Image.FLIP_LEFT_RIGHT); t.d = ImageDraw.Draw(t.im); return t

def leaves_ball(s, cx, cy, r, rp, seed, depth=0, tint=None):
    puff_foliage(s, [(cx, cy, r, depth)], rp, seed, tint=tint)
