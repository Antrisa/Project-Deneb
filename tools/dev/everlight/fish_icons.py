"""Fishing icons (30 Nov 2026, second pass): the rod, bait and the twelve fish.

    python3 tools/dev/everlight/fish_icons.py

Writes icons 183-194 into art/items.png (24 x 24 each; ids in scripts/item_data.gd):
    183 fishing rod   184 bait            185 moon carp      186 ghost koi      187 blind cavefish
    188 lantern-eel   189 abyssal king crab                  190 ancient coelacanth
    191 dusk trout    192 twilight perch  193 moonscale char 194 duskfin
(It also draws a cave trout and a crayfish, but the game already has those two: icons 177 and 178.)
Zachary, 29 Nov: the first icons were "not stardewy or high quality enough". Like the farm-game icons he means, each
fish now lies on the diagonal, head down-left, filling the cell; its body is shaded as a rounded solid lit from the
top left (dark back, lit flank, pale belly), with a scale pattern, fin rays, a gill line and a glinting eye, all
inside its own dark outline. Drawn from scratch (nothing traced).
"""
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..'))
FIRST = 183
SKIP = (2, 4)      # the cave trout and the thermal crayfish already have icons (177, 178), from the hotel kitchen work
N = 24
L = np.array([-0.55, -0.65, 0.52]); L = L / np.linalg.norm(L)       # light from the top left, in front


def ramp_pick(ramp, t):
    t = max(0.0, min(0.999, t))
    return ramp[int(t * len(ramp))]


class Icon:
    def __init__(self):
        self.c = np.zeros((N, N, 3), np.uint8)
        self.a = np.zeros((N, N), bool)
        self.layer = np.zeros((N, N), np.int16)    # what drew each pixel, for outlines between parts
        self.out = {}

    def put(self, x, y, col, part=1):
        if 0 <= x < N and 0 <= y < N:
            self.c[y, x] = col; self.a[y, x] = True; self.layer[y, x] = part

    def outline(self, col, part=None):
        """A 1-pixel dark ring round everything drawn (or round one part, where it meets anything else)."""
        a = self.a
        ring = np.zeros_like(a)
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            sh = np.zeros_like(a)
            ys = slice(max(0, dy), N + min(0, dy)); yd = slice(max(0, -dy), N + min(0, -dy))
            xs = slice(max(0, dx), N + min(0, dx)); xd = slice(max(0, -dx), N + min(0, -dx))
            sh[ys, xs] = a[yd, xd]
            ring |= sh & ~a
        self.c[ring] = col; self.a[ring] = True; self.layer[ring] = 99

    def image(self):
        rgba = np.zeros((N, N, 4), np.uint8)
        rgba[..., :3] = self.c; rgba[..., 3] = self.a * 255
        return Image.fromarray(rgba)


def fish(spec):
    """A fish on the diagonal, head down-left, filling the cell. spec keys: back, side, belly (ramps dark->light),
    fin (ramp), line (outline colour), height (half-depth, px), hump (where it is deepest, 0..1), tail ('fork',
    'round', 'lobe'), dorsal (start, end, height), pattern (fn(u, w, q, x, y) -> colour or None), eye (colour)."""
    ic = Icon()
    SS = 4                                       # samples per pixel side: shapes are found at 4x, then shaded
    hx, hy = 2.2, 21.4                           # the snout
    ang = math.radians(-42)
    ax = np.array([math.cos(ang), math.sin(ang)])
    pr = np.array([-ax[1], ax[0]])              # +w: the belly side (down-right)
    Ln = spec.get('length', 18.0)
    H = spec.get('height', 5.2)
    hump = spec.get('hump', 0.36)

    def hw(u):
        if u <= 0 or u >= 1:
            return 0.0
        if u < hump:                             # a round head
            k = u / hump
            return H * (1 - (1 - k) ** 2.2) ** 0.5
        k = (u - hump) / (1 - hump)              # then a smooth taper to a slim wrist before the tail
        return H * (0.26 + 0.74 * (math.cos(k * math.pi) * 0.5 + 0.5) ** 0.8)

    def uv(px, py):
        d = np.array([px - hx, py - hy])
        return float(d @ ax) / Ln, float(d @ pr)

    tail = spec.get('tail', 'fork')
    d0, d1, dh = spec.get('dorsal', (0.3, 0.66, 3.0))
    p0 = spec.get('pelvic', 0.46)

    def label(px, py):
        u, w = uv(px, py)
        h = hw(u)
        if h > 0 and abs(w) <= h:
            return 'body'
        k = (u - 1.0) * Ln + 0.6                 # px past the wrist
        if k > 0:
            if tail == 'fork':
                spread = 1.4 + k * 0.95
                if abs(w) <= spread and k <= 6.0 and not (k > 3.2 and abs(w) < (k - 3.2) * 0.9):
                    return 'tail'
            elif tail == 'round':
                if (k / 5.2) ** 2 + (w / (1.6 + k * 0.7)) ** 2 <= 1 and k <= 5.4:
                    return 'tail'
            elif tail == 'lobe':
                if abs(w) <= 1.0 + k * 0.75 and k <= 5.6 and not (2.0 < k < 4.2 and 1.0 < abs(w) < 2.2):
                    return 'tail'
        if d0 <= u <= d1 and h > 0:
            rise = dh * math.sin(math.pi * (u - d0) / (d1 - d0)) ** 0.6 * (1.15 - 0.3 * (u - d0) / (d1 - d0))
            if -h - rise <= w < -h + 0.5:
                return 'dorsal'
        if p0 <= u <= p0 + 0.13 and h > 0:
            if h - 0.5 < w <= h + 2.4 * (1 - (u - p0) / 0.13):
                return 'fin'
        if 0.2 <= u <= 0.3 and h > 0:            # the pectoral fin, lying on the flank
            pass
        return None

    lab = {}
    for y in range(N):
        for x in range(N):
            votes = {}
            for sy in range(SS):
                for sx in range(SS):
                    l = label(x + (sx + .5) / SS, y + (sy + .5) / SS)
                    votes[l] = votes.get(l, 0) + 1
            best = max(votes, key=votes.get)
            if best is None and votes[None] < SS * SS * 0.6:
                best = max((k for k in votes if k is not None), key=votes.get)
            if best is not None:
                lab[(x, y)] = best
    fin = spec['fin']
    pattern = spec.get('pattern')
    for (x, y), l in lab.items():
        u, w = uv(x + .5, y + .5)
        if l == 'body':
            h = max(hw(u), 0.5)
            q = max(-1.0, min(1.0, w / h))
            nz = math.sqrt(max(0.0, 1 - q * q))
            n = np.array([pr[0] * q, pr[1] * q, nz])
            if u < 0.14:                         # the snout turns away too
                f = 1 - u / 0.14
                n = n * (1 - 0.45 * f) + np.array([-ax[0], -ax[1], 0]) * 0.45 * f
                n = n / (np.linalg.norm(n) or 1)
            t = 0.08 + 0.92 * max(0.0, float(n @ L))
            dz = 0.07 if (x + y) % 2 else -0.07  # a dithered seam between the bands, not a hard line
            ramp = spec['back'] if q + dz < -0.32 else (spec['belly'] if q + dz > 0.45 else spec['side'])
            col = ramp_pick(ramp, t)
            if pattern is not None:
                pc = pattern(u, w, q, x, y)
                if pc is not None:
                    col = pc
            ic.put(x, y, col, 1)
        else:
            # fins: rays running out from the body, alternate light and dark, lit side lighter
            if l == 'tail':
                ray = int(abs(w) * 1.25) % 2
                t = 0.62 - 0.22 * ray - 0.08 * max(0, (u - 1.0) * Ln - 3) * 0.3 + (0.15 if w < 0 else 0)
            elif l == 'dorsal':
                ray = int(u * Ln * 1.1) % 2
                t = 0.66 - 0.25 * ray
            else:
                t = 0.4
            ic.put(x, y, ramp_pick(fin, t), 2)
    for (x, y), l in lab.items():
        if l in ('tail', 'dorsal', 'fin'):
            if any(lab.get((x + dx, y + dy)) == 'body' for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                ic.put(x, y, ramp_pick(fin, 0.12), 2)
    # the pectoral fin, lying back along the flank behind the gill
    for (x, y), l in lab.items():
        if l != 'body':
            continue
        u, w = uv(x + .5, y + .5)
        h = max(hw(u), .5)
        k = (u - 0.27) * Ln                     # px behind its root
        if 0 <= k <= 3.6 and 0.05 * h <= w - k * 0.25 <= 0.05 * h + 1.6 - k * 0.3:
            ic.put(x, y, ramp_pick(fin, 0.55 - 0.15 * (int(k) % 2)), 3)
    # gill: a short arc behind the head, a shade darker than the flank
    for (x, y), l in lab.items():
        if l != 'body':
            continue
        u, w = uv(x + .5, y + .5)
        h = hw(u)
        uu = 0.23 + 0.04 * (w / max(h, .5)) ** 2
        if abs(u - uu) * Ln < 0.5 and abs(w) < h * 0.72:
            ic.put(x, y, ramp_pick(spec['side'], 0.18), 1)
    # rim shadow along the belly edge, a highlight along the lit back
    for (x, y), l in lab.items():
        if l != 'body':
            continue
        u, w = uv(x + .5, y + .5)
        h = hw(u)
        if w > 0 and (x + 1, y + 1) not in lab and (x + 1, y) not in lab or (w > 0 and (x, y + 1) not in lab):
            ic.put(x, y, ramp_pick(spec['belly'] if w > h * 0.4 else spec['side'], 0.1), 1)
        elif w < -h * 0.45 and 0.12 < u < 0.7 and ((x - 1, y - 1) not in lab or (x, y - 1) not in lab) and lab.get((x, y - 1)) != 'body':
            ic.put(x, y, ramp_pick(spec['back'], 0.99), 1)
    # the eye: 2 x 2 near the top of the head, a white glint
    ex = hx + ax[0] * Ln * 0.11 - pr[0] * H * 0.28
    ey = hy + ax[1] * Ln * 0.11 - pr[1] * H * 0.28
    ex, ey = int(ex), int(ey)
    eye = spec.get('eye', (24, 20, 28))
    if eye is not None:
        for (dx, dy) in ((0, 0), (1, 0), (0, 1), (1, 1)):
            ic.put(ex + dx, ey + dy, eye, 4)
        ic.put(ex, ey, (255, 255, 255), 4)
    ic.outline(spec['line'])
    return ic


def shaded(ic, pts_fn, ramp, part=1):
    """Fills the pixels pts_fn(x, y) -> (inside, nx, ny) says are inside, lit by their normal."""
    for y in range(N):
        for x in range(N):
            r = pts_fn(x + 0.5, y + 0.5)
            if r is None:
                continue
            nx, ny = r
            nz = math.sqrt(max(0.0, 1 - nx * nx - ny * ny))
            lit = float(np.array([nx, ny, nz]) @ L)
            ic.put(x, y, ramp_pick(ramp, 0.12 + 0.88 * max(0.0, lit)), part)


def ellipse(cx, cy, rx, ry):
    def f(x, y):
        dx, dy = (x - cx) / rx, (y - cy) / ry
        if dx * dx + dy * dy > 1:
            return None
        return dx * 0.85, dy * 0.85
    return f


# ---------------------------------------------------------------- palettes (dark -> light)
def R(*cs):
    return [tuple(c) for c in cs]


def spots(col, pts, col2=None):
    """Spots at (u, q) places on the body (u along it 0..1, q back -1 .. belly +1): a pixel, or a 2-pixel blob."""
    def f(u, w, q, x, y):
        for i, (pu, pq) in enumerate(pts):
            if abs(u - pu) * 18 < 0.62 and abs(q - pq) * 5.2 < 0.62:
                return col if col2 is None or i % 2 else col2
        return None
    return f


def icons():
    out = []

    # 165 fishing rod: duskwood blank on the diagonal, a cork grip bound with thread, a steel reel, a red float
    ic = Icon()
    wood = R((70, 40, 24), (112, 68, 38), (150, 98, 56), (186, 132, 80), (220, 172, 116))
    cork = R((96, 62, 38), (150, 106, 66), (190, 146, 98), (222, 186, 136), (244, 220, 178))
    steel = R((44, 48, 62), (86, 94, 112), (132, 142, 160), (182, 192, 206), (236, 242, 250))
    red = R((96, 18, 24), (160, 34, 38), (212, 60, 56), (240, 104, 88), (255, 190, 170))
    for i in range(18):                          # the blank, thick at the butt, thin at the tip
        x, y = 4 + i, 19 - i
        ic.put(x, y, ramp_pick(wood, 0.55), 1); ic.put(x - 1, y, ramp_pick(wood, 0.8), 1)
        if i < 9:
            ic.put(x, y + 1, ramp_pick(wood, 0.3), 1)
    for i in range(6):                           # cork grip
        x, y = 2 + i, 21 - i
        for (dx, dy, t) in ((0, 0, .55), (-1, 0, .85), (0, 1, .3), (1, 0, .45)):
            ic.put(x + dx, y + dy, ramp_pick(cork, t - (0.25 if i in (2, 5) else 0)), 2)
    shaded(ic, ellipse(10.5, 16.5, 2.6, 2.6), steel, 3)                  # the reel
    ic.put(10, 16, steel[0], 3); ic.put(11, 17, steel[1], 3); ic.put(9, 15, steel[4], 3)
    ic.put(12, 14, steel[3], 3)
    for y in range(4, 15):                       # the line, hanging from the tip
        if y % 2 == 0 or y > 11:
            ic.put(21, y, (214, 220, 232), 5)
    shaded(ic, ellipse(21.0, 17.0, 1.9, 2.2), red, 4)
    ic.put(21, 16, (250, 246, 240), 4); ic.put(20, 16, (255, 255, 255), 4)
    ic.outline((34, 20, 18))
    out.append(ic.image())

    # 166 bait: a tin of red worms, the lid peeled back
    ic = Icon()
    tin = R((54, 60, 74), (100, 110, 128), (146, 156, 172), (192, 200, 212), (238, 242, 248))
    soil = R((44, 28, 20), (76, 50, 34), (108, 74, 50), (138, 100, 70))
    worm = R((110, 34, 46), (168, 62, 72), (212, 100, 104), (240, 146, 140), (255, 206, 196))
    def can(x, y):
        if 4 <= x <= 20 and 12 <= y <= 21:
            return ((x - 12) / 9.0, 0.35 if y > 19 else -0.1)
        return None
    shaded(ic, can, tin, 1)
    for x in range(5, 20):
        ic.put(x, 12, tin[4] if x < 9 else tin[3], 1)
    for x in range(5, 20):
        for y in (13, 14):
            ic.put(x, y, ramp_pick(soil, 0.3 + 0.2 * ((x + y) % 3 == 0)), 2)
    # the lid, peeled up behind
    for i in range(12):
        for j in range(3):
            ic.put(7 + i, 9 - (i // 4) + j - 2, ramp_pick(tin, 0.85 - j * 0.25), 3)
    for (x0, y0, dx) in ((6, 12, 1), (11, 11, 1), (15, 12, -1)):         # the worms, curling out
        for k in range(6):
            x = x0 + k * dx; y = y0 - int(2.2 * math.sin(k / 5 * math.pi))
            ic.put(x, y, ramp_pick(worm, 0.55), 4); ic.put(x, y - 1, ramp_pick(worm, 0.85), 4)
    # a label band
    lab = R((120, 70, 26), (180, 118, 40), (224, 164, 60), (246, 206, 110))
    for x in range(5, 20):
        for y in (16, 17, 18):
            ic.put(x, y, ramp_pick(lab, 0.75 - (y - 16) * 0.22 - (0.15 if x > 15 else 0)), 5)
    for x in (8, 10, 12):
        ic.put(x, 17, lab[0], 5)
    ic.outline((30, 26, 36))
    out.append(ic.image())

    # 167 cave trout: pale grey-pink, dark speckles, a rosy stripe
    def speckles(col, dens=7, lo=-0.9, hi=0.3):
        def f(u, w, q, x, y):
            if 0.2 < u < 0.9 and lo < q < hi and (x * 7 + y * 13) % dens == 0:
                return col
            return None
        return f
    out.append(fish({
        'back': R((56, 54, 70), (84, 82, 100), (112, 110, 128), (140, 138, 154), (168, 166, 180)),
        'side': R((110, 96, 110), (150, 134, 148), (186, 170, 182), (214, 202, 210), (240, 232, 238)),
        'belly': R((170, 150, 150), (206, 190, 188), (230, 220, 216), (246, 240, 236), (255, 252, 248)),
        'fin': R((96, 70, 80), (146, 110, 120), (190, 150, 156), (222, 190, 192), (244, 222, 222)),
        'line': (40, 30, 42), 'pattern': spots((70, 62, 84), [(0.3, -0.5), (0.38, -0.2), (0.46, -0.6), (0.55, -0.3), (0.62, -0.62), (0.7, -0.28), (0.5, 0.05), (0.76, -0.5)]), 'height': 4.8}).image())

    # 168 moon carp: deep-bodied, gold scales
    out.append(fish({
        'back': R((92, 62, 20), (130, 92, 28), (164, 122, 40), (196, 152, 56), (222, 180, 80)),
        'side': R((150, 112, 40), (196, 156, 60), (228, 192, 90), (246, 220, 130), (255, 244, 190)),
        'belly': R((200, 170, 110), (232, 206, 150), (246, 228, 186), (252, 242, 214), (255, 252, 236)),
        'fin': R((120, 70, 24), (170, 110, 40), (210, 148, 60), (236, 186, 96), (252, 222, 150)),
        'line': (60, 34, 14), 'height': 5.6, 'hump': 0.42, 'tail': 'fork'}).image())

    # 169 crayfish, seen from above, head left: two big claws reaching forward, a smooth carapace, a jointed tail
    # and its fan (each part shaded and outlined on its own, like the farm icons)
    from creatures3 import Spr, P, R as RR, LN
    sh = R((70, 14, 14), (142, 36, 28), (190, 62, 42), (226, 100, 64), (250, 156, 110))
    dk = sh[0]
    s_ = Spr(24, 24)
    for (x0, y0, x1, y1) in ((7, 9, 4, 7), (7, 14, 4, 16), (9, 8, 7, 6), (9, 15, 7, 17), (11, 8, 10, 6), (11, 15, 10, 17)):
        s_.part(sh, LN([(x0, y0), (x1, y1)], 1), k=1, gloss=False)                # walking legs
    s_.part(sh, P([(18, 11), (23, 7), (23, 16), (18, 12)]), k=1)                    # the tail fan
    for (x0, x1, h) in ((16, 18, 2), (14, 16, 3), (12, 14, 3)):                     # tail segments
        s_.part(sh, P([(x0, 11 - h), (x1, 11 - h + 1), (x1, 12 + h - 1), (x0, 12 + h)]), k=1)
    s_.part(sh, P([(5, 9), (7, 7), (11, 7), (13, 9), (13, 14), (11, 16), (7, 16), (5, 14)]), k=2)   # carapace
    s_.part(sh, P([(6, 8), (4, 6), (5, 5), (8, 7)]), k=1)                           # arms
    s_.part(sh, P([(6, 15), (4, 17), (5, 18), (8, 16)]), k=1)
    s_.part(sh, P([(0, 3), (2, 1), (5, 2), (6, 5), (4, 7), (1, 6)]), k=2)            # claws
    s_.part(sh, P([(0, 20), (2, 22), (5, 21), (6, 18), (4, 16), (1, 17)]), k=2)
    s_.px([(1, 4), (2, 4), (0, 4)], dk); s_.px([(1, 19), (2, 19), (0, 19)], dk)     # the pincers' gaps
    s_.px([(6, 10), (6, 13)], (20, 8, 10)); s_.px([(6, 10)], (20, 8, 10))           # eyes
    s_.px([(8, 9), (9, 9), (10, 10)], sh[4])                                        # a glint on the shell
    for (x, y) in ((4, 10), (3, 9), (2, 9), (1, 8), (4, 13), (3, 14), (2, 14), (1, 15)):
        s_.px([(x, y)], sh[1])                                                       # antennae
    out.append(s_.image())

    # 170 ghost koi: pearl white with orange and black patches, long flowing fins
    def koi(u, w, q, x, y):
        if (0.25 < u < 0.45 and q < 0.2) or (0.6 < u < 0.78 and -0.3 < q < 0.6):
            return (236, 124, 54) if q > -0.6 else (200, 92, 40)
        if 0.5 < u < 0.56 and q < -0.2:
            return (40, 36, 44)
        return None
    out.append(fish({
        'back': R((140, 146, 168), (176, 182, 200), (206, 210, 224), (230, 232, 242), (248, 248, 252)),
        'side': R((160, 164, 184), (198, 202, 218), (226, 228, 238), (244, 244, 250), (255, 255, 255)),
        'belly': R((186, 188, 204), (216, 218, 230), (236, 238, 246), (250, 250, 254), (255, 255, 255)),
        'fin': R((150, 160, 186), (190, 200, 220), (218, 226, 240), (236, 242, 250), (252, 254, 255)),
        'line': (60, 58, 80), 'pattern': koi, 'tail': 'round', 'dorsal': (0.28, 0.8, 3.6), 'scales': False}).image())

    # 171 blind cavefish: translucent pink, no eye, a dark spine showing through
    def spine(u, w, q, x, y):
        if 0.2 < u < 0.9 and abs(q + 0.05) < 0.12:
            return (176, 110, 130)
        return None
    out.append(fish({
        'back': R((150, 96, 118), (186, 130, 150), (214, 162, 180), (234, 194, 206), (248, 222, 230)),
        'side': R((176, 120, 142), (210, 158, 176), (234, 192, 204), (248, 220, 228), (255, 242, 246)),
        'belly': R((196, 150, 166), (226, 188, 200), (244, 214, 222), (252, 234, 238), (255, 248, 250)),
        'fin': R((170, 120, 140), (208, 164, 182), (232, 200, 212), (246, 226, 234), (255, 246, 250)),
        'line': (96, 50, 70), 'pattern': spine, 'eye': None, 'height': 3.9, 'scales': False}).image())

    # 172 lantern-eel: a long dark-blue S on the diagonal, glowing spots, a lit lure over the head
    ic = Icon()
    eel = R((16, 22, 44), (30, 42, 78), (48, 66, 110), (72, 96, 142), (110, 140, 180))
    belly = R((40, 60, 90), (70, 96, 128), (104, 132, 160), (140, 168, 190))
    pts = [(3.5 + t * 17.5, 20.0 - t * 15.0 + 2.2 * math.sin(t * 2 * math.pi)) for t in [i / 60 for i in range(61)]]
    for y in range(N):
        for x in range(N):
            best, bi = 9e9, 0
            for i, (px, py) in enumerate(pts):
                d = (x + .5 - px) ** 2 + (y + .5 - py) ** 2
                if d < best:
                    best, bi = d, i
            t = bi / 60
            r = 2.6 * (1 - t * 0.55) if t > 0.04 else 2.0
            if best > r * r:
                continue
            px, py = pts[bi]; qx, qy = pts[min(60, bi + 1)]
            tx, ty = qx - px, qy - py; ln = math.hypot(tx, ty) or 1
            nx, ny = -ty / ln, tx / ln
            q = ((x + .5 - px) * nx + (y + .5 - py) * ny) / r
            nz = math.sqrt(max(0, 1 - q * q))
            lit = float(np.array([nx * q, ny * q, nz]) @ L)
            col = ramp_pick(belly if q > 0.5 else eel, 0.12 + 0.88 * max(0, lit))
            if bi % 9 == 4 and abs(q) < 0.4:
                col = (150, 236, 230)
            ic.put(x, y, col, 1)
    for k in range(4):                           # the lure's stalk and its light
        ic.put(5 + k // 2, 15 - k, eel[3], 2)
    shaded(ic, ellipse(7.5, 10.5, 1.7, 1.7), R((120, 110, 30), (200, 200, 70), (240, 244, 130), (255, 255, 200)), 3)
    ic.put(7, 10, (255, 255, 255), 3)
    ic.put(4, 17, (250, 240, 150), 4); ic.put(5, 17, (24, 20, 28), 4)
    ic.outline((10, 12, 26))
    out.append(ic.image())

    # 173 abyssal king crab: a wide spiny violet shell, legs splayed, big claws up front
    ic = Icon()
    sh = R((40, 16, 56), (78, 34, 100), (116, 58, 140), (154, 92, 178), (200, 140, 214), (236, 196, 246))
    leg = R((50, 22, 64), (92, 46, 110), (132, 76, 148), (170, 112, 184), (210, 160, 224))
    for (x0, y0, x1, y1) in ((5, 14, 1, 17), (5, 16, 2, 20), (7, 18, 5, 22), (18, 14, 22, 17), (18, 16, 21, 20), (16, 18, 18, 22)):
        for k in range(7):
            t = k / 6
            x = int(round(x0 + (x1 - x0) * t)); y = int(round(y0 + (y1 - y0) * t))
            ic.put(x, y, ramp_pick(leg, 0.6 - 0.3 * t), 1); ic.put(x, y + 1, ramp_pick(leg, 0.25), 1)
    shaded(ic, ellipse(4.0, 7.0, 3.0, 2.6), leg, 2)       # claws
    shaded(ic, ellipse(19.5, 7.0, 3.0, 2.6), leg, 2)
    for (x, y) in ((2, 5), (3, 5), (21, 5), (20, 5)):
        ic.put(x, y, leg[0], 2)
    for k in range(3):
        ic.put(6 + k, 10 + k, leg[2], 2); ic.put(17 - k, 10 + k, leg[2], 2)
    def carapace(x, y):
        dx, dy = (x - 11.8) / 7.4, (y - 13.0) / 5.0
        if dx * dx + dy * dy > 1 or y < 8.4 + abs(x - 11.8) * 0.1:
            return None
        return dx * 0.8, dy * 0.85
    shaded(ic, carapace, sh, 3)
    for (x, y) in ((8, 10), (11, 9), (14, 10), (16, 12), (7, 13), (10, 12), (13, 12)):   # pale spines
        ic.put(x, y, sh[5], 4)
    ic.put(10, 8, (250, 240, 140), 5); ic.put(13, 8, (250, 240, 140), 5)
    ic.put(10, 7, sh[0], 5); ic.put(13, 7, sh[0], 5)
    ic.outline((26, 10, 36))
    out.append(ic.image())

    # 174 ancient coelacanth: steel-blue with pale flecks, lobed fins
    flecks = spots((206, 222, 240), [(0.24, -0.4), (0.33, 0.1), (0.4, -0.55), (0.48, -0.1), (0.52, 0.4), (0.6, -0.5), (0.66, 0.05), (0.74, -0.3), (0.42, 0.55)])
    out.append(fish({
        'back': R((16, 28, 54), (28, 46, 82), (42, 66, 110), (60, 88, 136), (84, 114, 160)),
        'side': R((30, 48, 86), (46, 72, 118), (66, 98, 148), (94, 128, 176), (140, 172, 210)),
        'belly': R((60, 80, 110), (92, 116, 146), (126, 150, 176), (164, 186, 208), (204, 220, 236)),
        'fin': R((20, 34, 64), (40, 62, 104), (62, 92, 140), (96, 130, 176), (150, 180, 220)),
        'line': (8, 14, 30), 'pattern': flecks, 'tail': 'lobe', 'height': 5.0, 'scales': True,
        'dorsal': (0.3, 0.55, 3.2), 'pelvic': 0.4}).image())

    # 175 dusk trout: olive back, amber flank, a red lateral stripe, dark spots
    def dusk(u, w, q, x, y):
        if 0.18 < u < 0.9 and -0.12 < q < 0.18:
            return (200, 72, 56) if q < 0.05 else (168, 54, 46)
        if any(abs(u - pu) * 18 < 0.62 and abs(q - pq) * 5.2 < 0.62 for pu, pq in
               ((0.3, -0.55), (0.42, -0.62), (0.5, -0.4), (0.6, -0.6), (0.7, -0.45))):
            return (38, 44, 22)
        return None
    out.append(fish({
        'back': R((40, 50, 24), (64, 78, 34), (90, 104, 46), (116, 128, 60), (142, 150, 76)),
        'side': R((120, 104, 50), (164, 144, 70), (204, 178, 92), (230, 206, 124), (248, 232, 170)),
        'belly': R((190, 170, 120), (226, 206, 156), (242, 226, 186), (250, 240, 212), (255, 250, 234)),
        'fin': R((80, 64, 30), (128, 102, 50), (172, 140, 72), (210, 180, 106), (240, 216, 150)),
        'line': (36, 30, 14), 'pattern': dusk}).image())

    # 176 twilight perch: violet with dark vertical bars, red-orange fins, a spiny dorsal
    def bars(u, w, q, x, y):
        uu = u * 17
        if 0.25 < u < 0.86 and q < 0.55 and (int(uu - q * 0.8) % 4 == 0):
            return (66, 40, 92) if q < -0.2 else (92, 62, 124)
        return None
    out.append(fish({
        'back': R((50, 32, 72), (72, 48, 102), (96, 68, 132), (122, 92, 160), (150, 120, 186)),
        'side': R((92, 70, 130), (128, 102, 168), (164, 138, 200), (196, 176, 224), (228, 214, 244)),
        'belly': R((170, 150, 190), (204, 188, 220), (228, 216, 238), (244, 238, 250), (255, 252, 255)),
        'fin': R((120, 34, 30), (184, 66, 44), (226, 104, 60), (246, 150, 96), (255, 204, 160)),
        'line': (34, 18, 46), 'pattern': bars, 'height': 5.0, 'dorsal': (0.25, 0.7, 3.8)}).image())

    # 177 moonscale char: silver-blue back, pale moon spots, a coral belly
    moon = spots((248, 246, 226), [(0.27, -0.45), (0.36, -0.1), (0.44, -0.55), (0.53, -0.2), (0.6, -0.6), (0.68, -0.25), (0.76, -0.5)])
    out.append(fish({
        'back': R((30, 46, 70), (46, 68, 98), (66, 92, 126), (90, 118, 152), (120, 148, 178)),
        'side': R((86, 108, 136), (122, 146, 172), (160, 182, 204), (198, 214, 230), (236, 244, 252)),
        'belly': R((170, 92, 80), (210, 124, 104), (234, 156, 130), (246, 190, 166), (254, 222, 204)),
        'fin': R((120, 60, 60), (176, 96, 90), (216, 136, 120), (240, 176, 158), (252, 214, 200)),
        'line': (18, 26, 44), 'pattern': moon}).image())

    # 178 duskfin: near-black with an amber-lit sail of a dorsal fin and a glowing eye
    out.append(fish({
        'back': R((12, 10, 18), (22, 20, 32), (34, 32, 48), (48, 46, 66), (66, 64, 88)),
        'side': R((20, 18, 30), (34, 32, 50), (52, 50, 72), (74, 72, 100), (104, 102, 136)),
        'belly': R((40, 36, 52), (62, 58, 80), (88, 84, 110), (118, 114, 142), (150, 146, 176)),
        'fin': R((110, 40, 10), (180, 84, 20), (226, 130, 36), (248, 180, 70), (255, 226, 150)),
        'line': (6, 4, 10), 'eye': (252, 196, 80), 'dorsal': (0.18, 0.86, 7.0), 'height': 4.4,
        'tail': 'fork'}).image())
    return out


if __name__ == '__main__':
    path = os.path.join(ROOT, 'art', 'items.png')
    items = Image.open(path).convert('RGBA')
    icons_ = [ic for i, ic in enumerate(icons()) if i not in SKIP]
    need = FIRST + len(icons_)
    if items.width // 24 < need:
        grown = Image.new('RGBA', (need * 24, 24), (0, 0, 0, 0))
        grown.alpha_composite(items, (0, 0))
        items = grown
    for i, ic in enumerate(icons_):
        items.paste(Image.new('RGBA', (24, 24), (0, 0, 0, 0)), ((FIRST + i) * 24, 0))
        items.alpha_composite(ic, ((FIRST + i) * 24, 0))
    items.save(path)
    prev = Image.new('RGBA', (len(icons_) * 26 + 2, 26), (72, 60, 50, 255))
    for i, ic in enumerate(icons_):
        prev.alpha_composite(ic, (2 + i * 26, 1))
    prev.resize((prev.width * 4, prev.height * 4), Image.NEAREST).save(
        os.path.join(os.path.dirname(os.path.abspath(__file__)), 'out', 'fish_icons.png'))
    print('icons %d-%d written; items.png' % (FIRST, need - 1), items.size)
