# Art for the space events that had no ship (30 Nov). First pass was flat; Zachary: "way to simple with no depth or
# shading they should look like ftl ships". So this draws them like FTL's hulls: full-resolution pixel art built
# from parts, each part lit from the top left with bevelled edges, a fall-off from top to bottom, metal grain,
# panel seams, rivets and vents, the parts casting shadows on what's under them, and lamps that glow.
# Writes art/ships/events/<name>.png at the battle hulls' size (no doubling).
#   python3 tools/dev/event_art.py [out_dir]
import math, os, random, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt, binary_dilation

OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "..", "art", "ships", "events")
LIGHT = np.array([-0.55, -0.83])            # from the top left


def hexc(h):
    if not isinstance(h, str):
        return np.asarray(h, dtype=float)
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], dtype=float)


class Art:
    def __init__(self, w, h, seed=1):
        self.w, self.h = w, h
        self.rgb = np.zeros((h, w, 3))
        self.a = np.zeros((h, w))
        self.glow = np.zeros((h, w, 3))
        self.rng = np.random.default_rng(seed)
        self.yy, self.xx = np.mgrid[0:h, 0:w]

    # ---- masks
    def poly(self, pts):
        im = Image.new("L", (self.w, self.h), 0)
        ImageDraw.Draw(im).polygon([(float(x), float(y)) for x, y in pts], fill=255)
        return np.array(im) > 0

    def rect(self, x, y, w, h):
        m = np.zeros((self.h, self.w), bool)
        m[max(0, int(y)):max(0, int(y + h)), max(0, int(x)):max(0, int(x + w))] = True
        return m

    def ellipse(self, cx, cy, rx, ry):
        return ((self.xx - cx) / rx) ** 2 + ((self.yy - cy) / ry) ** 2 <= 1.0

    # ---- a lit part
    def part(self, mask, base, bevel=4, grain=4.0, fall=0.22, shadow=True, curve=0.0, gloss=0.0):
        base = hexc(base)
        if not mask.any():
            return mask
        if shadow:                           # the part's shadow on what's already there, down and to the right
            sh = np.roll(np.roll(mask, 3, axis=0), 2, axis=1) & ~mask & (self.a > 0)
            self.rgb[sh] *= 0.58
        d = distance_transform_edt(mask)
        gy, gx = np.gradient(np.minimum(d, bevel))
        n = np.sqrt(gx * gx + gy * gy) + 1e-6
        lit = -(gx / n * LIGHT[0] + gy / n * LIGHT[1])               # +1 on edges facing the light
        edge = np.clip(1.0 - d / bevel, 0, 1)
        ys = np.where(mask.any(axis=1))[0]
        t = (self.yy - ys[0]) / max(1, ys[-1] - ys[0])                 # 0 at the part's top, 1 at its bottom
        shade = 1.0 + fall * 0.5 - fall * t
        if curve:                            # a rounded body: lit on its upper side, dark under
            shade = shade + curve * np.cos(np.clip(t, 0, 1) * math.pi)
        shade = shade + 0.38 * lit * edge
        if gloss:
            shade = shade + gloss * np.clip(1 - np.abs(t - 0.22) * 9, 0, 1)
        col = base[None, None, :] * shade[..., None] + self.rng.normal(0, grain, (self.h, self.w, 1))
        self.rgb[mask] = np.clip(col[mask], 0, 255)
        self.a[mask] = 1.0
        return mask

    # ---- details on top
    def seam(self, pts, dark=0.55, light=1.18):
        im = Image.new("L", (self.w, self.h), 0)
        ImageDraw.Draw(im).line([(float(x), float(y)) for x, y in pts], fill=255, width=1)
        m = (np.array(im) > 0) & (self.a > 0)
        under = np.roll(m, 1, axis=0) & ~m & (self.a > 0)
        self.rgb[under] = np.clip(self.rgb[under] * light, 0, 255)
        self.rgb[m] *= dark

    def hline(self, x0, x1, y):
        self.seam([(x0, y), (x1, y)])

    def vline(self, x, y0, y1):
        self.seam([(x, y0), (x, y1)])

    def rivet(self, x, y):
        x, y = int(x), int(y)
        if 0 <= x < self.w - 1 and 0 <= y < self.h - 1 and self.a[y, x] > 0:
            self.rgb[y, x] = np.clip(self.rgb[y, x] * 1.35, 0, 255)
            self.rgb[y + 1, x + 1] = self.rgb[y + 1, x + 1] * 0.5

    def vents(self, x, y, w, rows, gap=3):
        for i in range(rows):
            yy = int(y + i * gap)
            self.rgb[yy, int(x):int(x + w)] *= 0.35
            self.rgb[yy + 1, int(x):int(x + w)] = np.clip(self.rgb[yy + 1, int(x):int(x + w)] * 1.2, 0, 255)

    def paint(self, mask, col, alpha=1.0):
        c = hexc(col)
        m = mask & (self.a > 0)
        lum = (self.rgb[m].mean(axis=1, keepdims=True) / 170.0).clip(0.55, 1.2)
        self.rgb[m] = self.rgb[m] * (1 - alpha) + c * lum * alpha

    def grime(self, n, x0, y0, x1, y1, col="2a221c", size=(3, 9), alpha=0.45):
        for _ in range(n):
            cx, cy = self.rng.uniform(x0, x1), self.rng.uniform(y0, y1)
            r = self.rng.uniform(*size)
            ry = r * self.rng.uniform(0.5, 1.0)
            dd = np.sqrt(((self.xx - cx) / r) ** 2 + ((self.yy - cy) / ry) ** 2)
            wgt = (np.clip(1 - dd, 0, 1) ** 0.6 * alpha * self.rng.uniform(0.6, 1.0))[..., None] * (self.a > 0)[..., None]
            self.rgb = self.rgb * (1 - wgt) + hexc(col) * wgt

    def lamp(self, x, y, col, r=2, glow=10, power=1.0):
        c = hexc(col)
        m = self.ellipse(x, y, max(r, 0.6), max(r, 0.6))
        self.rgb[m] = c; self.a[m] = 1.0
        hy, hx = int(y - r * 0.4), int(x - r * 0.4)
        if 0 <= hy < self.h and 0 <= hx < self.w:
            self.rgb[hy, hx] = np.minimum(c + 90, 255)
        self.glow += np.exp(-(((self.xx - x) ** 2 + (self.yy - y) ** 2) / (2 * glow * glow)))[..., None] * c[None, None, :] * power

    def hazard(self, mask, a="e8b23a", b="2a2a2a", step=6):
        stripes = ((self.xx + self.yy) // step) % 2 == 0
        self.paint(mask & stripes, a, 0.9); self.paint(mask & ~stripes, b, 0.9)

    # ---- finish
    def save(self, name, outline="1c1f24"):
        m = self.a > 0
        ring = binary_dilation(m) & ~m
        rgb = self.rgb.copy(); a = self.a.copy()
        rgb[ring] = hexc(outline); a[ring] = 1.0
        inner = m & ~np.roll(np.roll(m, -1, axis=0), -1, axis=1)     # dark rim on the side away from the light
        rgb[inner] *= 0.6
        rgb = np.clip(rgb + self.glow * 0.35, 0, 255)
        ga = np.clip(self.glow.max(axis=2) / 255.0, 0, 1) * 0.85
        out_rgb = np.where(a[..., None] > 0, rgb, np.clip(self.glow * 1.2, 0, 255))
        out_a = np.maximum(a, ga)
        im = Image.fromarray(np.dstack([out_rgb, out_a[..., None] * 255]).astype(np.uint8), "RGBA")
        os.makedirs(OUT, exist_ok=True)
        im.save(os.path.join(OUT, name + ".png"))
        return im


WHITE, WHITE_D, STEEL, STEEL_D, GUN = "dfe2e6", "b4b9c1", "8d939d", "5e646e", "3e434b"
NAVY, ORANGE = "3566c4", "e8832a"


def cache():
    # A Terran supply crate the size of a cargo pod: white armour plates on a dark frame, the Navy's stripe, docking
    # clamps at the corners, a beacon on top, and a lock panel burnt open by somebody's cutter.
    A = Art(300, 176, seed=3)
    A.part(A.poly([(22, 40), (278, 40), (290, 54), (290, 140), (278, 154), (22, 154), (10, 140), (10, 54)]), GUN, bevel=5)
    for x in (24, 92, 160):                                   # three armour plates
        A.part(A.poly([(x, 46), (x + 64, 46), (x + 66, 50), (x + 66, 146), (x + 64, 150), (x, 150), (x - 2, 146), (x - 2, 50)]), WHITE, bevel=5, curve=0.06)
        A.hline(x + 2, x + 62, 70); A.hline(x + 2, x + 62, 126)
        for rx in (x + 4, x + 60):
            for ry in (52, 144):
                A.rivet(rx, ry)
    A.part(A.rect(22, 92, 206, 12), NAVY, bevel=2, fall=0.1)
    A.part(A.rect(22, 104, 206, 2), "23448a", bevel=1, shadow=False)
    for i in range(3):                                         # chevrons
        x = 112 + i * 13
        A.part(A.poly([(x, 56), (x + 7, 56), (x + 15, 72), (x + 7, 88), (x, 88), (x + 8, 72)]), ORANGE, bevel=2)
    A.part(A.rect(36, 112, 40, 16), WHITE_D, bevel=2)          # stencil plate
    for i, w in enumerate((30, 22, 26)):
        A.part(A.rect(40, 115 + i * 4, w, 2), STEEL_D, bevel=1, shadow=False)
    A.vents(170, 112, 42, 6)
    A.part(A.rect(232, 50, 52, 94), STEEL, bevel=4)            # the lock end
    A.part(A.rect(244, 66, 28, 40), STEEL_D, bevel=3)
    A.part(A.rect(248, 72, 20, 12), "1e2a2e", bevel=2)
    A.lamp(258, 78, "ff4a3a", r=2, glow=6, power=0.8)
    for i in range(3):
        for j in range(2):
            A.part(A.rect(249 + i * 7, 88 + j * 7, 5, 5), WHITE_D, bevel=1)
    A.part(A.rect(240, 116, 36, 18), GUN, bevel=2)
    A.vents(244, 120, 28, 4)
    A.grime(22, 230, 54, 286, 140, col="1a1410", size=(2, 8), alpha=0.75)   # scorch round the lock
    A.grime(10, 220, 60, 236, 140, col="3a2a1e", size=(3, 7), alpha=0.6)
    for (x, y) in ((262, 64), (270, 108), (250, 104), (276, 70)):           # cut marks, still hot
        A.lamp(x, y, "ff8a3a", r=1.2, glow=4, power=0.5)
    for (x, y) in ((6, 34), (262, 34), (6, 134), (262, 134)):               # clamps
        A.part(A.rect(x, y, 32, 26), STEEL_D, bevel=3)
        A.part(A.rect(x + 6, y + 6, 20, 14), GUN, bevel=2)
        A.hazard(A.rect(x + 7, y + 7, 18, 4))
    A.part(A.poly([(134, 40), (166, 40), (160, 26), (140, 26)]), STEEL_D, bevel=3)   # beacon on top
    A.part(A.rect(142, 14, 16, 12), GUN, bevel=2)
    A.lamp(150, 18, "ff3a2a", r=4, glow=14)
    A.grime(14, 14, 44, 228, 152, size=(2, 6), alpha=0.18)
    return A.save("cache")


def nav_beacon():
    # A pre-war Terran navigation beacon: a hexagonal drum on a mast, two solar wings (one cracked through), a dish,
    # Navy paint chipped down to rust, its little screen still on, and the lamp at the top.
    A = Art(300, 300, seed=5)
    A.part(A.rect(146, 30, 8, 236), STEEL, bevel=2)            # the mast
    for y in range(40, 262, 12):
        A.seam([(146, y), (153, y + 10)])
    for side in (-1, 1):                                       # solar wings on booms
        A.part(A.rect(92 if side < 0 else 154, 140, 56 if side < 0 else 54, 6), STEEL_D, bevel=2)
        x0 = 8 if side < 0 else 206
        A.part(A.rect(x0 - 4, 112, 94, 62), GUN, bevel=3)
        A.part(A.rect(x0, 116, 86, 54), "1e3466", bevel=2, gloss=0.18, fall=0.3)
        for gx in range(x0 + 2, x0 + 86, 11):
            A.vline(gx, 117, 168)
        for gy in (130, 143, 156):
            A.hline(x0 + 1, x0 + 85, gy)
    A.paint(A.poly([(236, 118), (250, 136), (244, 150), (264, 170), (272, 170), (252, 148), (258, 136), (244, 118)]), "0a1224", 0.8)   # the crack
    A.seam([(240, 118), (254, 136), (248, 150), (268, 170)], dark=1.0, light=1.0)
    drum = A.poly([(112, 104), (188, 104), (204, 122), (204, 190), (188, 208), (112, 208), (96, 190), (96, 122)])
    A.part(drum, WHITE, bevel=6, curve=0.08)
    A.part(A.poly([(96, 122), (112, 104), (112, 208), (96, 190)]), WHITE_D, bevel=3, shadow=False)
    A.part(A.poly([(188, 104), (204, 122), (204, 190), (188, 208)]), "9aa0a9", bevel=3, shadow=False)
    A.part(A.rect(96, 150, 108, 10), NAVY, bevel=2, fall=0.1, shadow=False)
    A.hline(112, 188, 128); A.hline(112, 188, 184)
    for x in (116, 184):
        for y in (110, 202):
            A.rivet(x, y)
    A.part(A.rect(128, 166, 44, 22), GUN, bevel=2)
    A.part(A.rect(132, 170, 36, 14), "123a34", bevel=1, gloss=0.25)
    for i in range(5):
        A.lamp(137 + i * 6, 177, "5affc8", r=1, glow=3, power=0.5)
    A.grime(16, 98, 106, 202, 206, col="7a4424", size=(2, 7), alpha=0.7)   # rust
    A.grime(10, 98, 106, 202, 206, col="3a2418", size=(1, 3), alpha=0.8)
    A.part(A.poly([(96, 70), (204, 70), (184, 92), (116, 92)]), WHITE_D, bevel=4, curve=0.12)   # the dish
    A.part(A.rect(140, 92, 20, 12), STEEL_D, bevel=2)
    A.part(A.rect(146, 50, 8, 22), STEEL, bevel=2)
    A.part(A.rect(141, 22, 18, 14), GUN, bevel=2)
    A.lamp(150, 26, "ffd04a", r=4, glow=16)
    A.part(A.poly([(124, 208), (176, 208), (168, 230), (132, 230)]), STEEL_D, bevel=3)   # the foot
    A.vents(136, 214, 28, 4)
    A.part(A.rect(144, 230, 12, 30), STEEL, bevel=2)
    A.part(A.poly([(148, 260), (153, 260), (163, 276), (156, 290), (160, 298), (154, 298), (150, 290), (156, 276)]), "4a4f58", bevel=1)   # torn cable
    return A.save("nav_beacon")


def prayer_buoy():
    # A Zaa'sh prayer buoy: a carved bone-white spire on a brass collar, a brass yoke hung with bells, coins on wire,
    # bright braided wire and a carved tooth, and a lamp in the spire's eye.
    A = Art(280, 320, seed=9)
    BONE, BONE_D, BRASS, BRASS_D = "e6d6b6", "c4ae88", "d4a03a", "9a6e22"
    A.part(A.poly([(140, 8), (156, 70), (164, 150), (160, 250), (120, 250), (116, 150), (124, 70)]), BONE, bevel=8, curve=0.1)
    A.paint(A.poly([(140, 8), (140, 250), (120, 250), (116, 150), (124, 70)]), BONE_D, 0.3)
    for y in (60, 96, 132, 178, 214):                         # carved bands with notches
        x0 = 122 if y < 100 else 117
        A.part(A.rect(x0, y, 280 - 2 * x0 - 0, 4), BONE_D, bevel=2, shadow=False)
        for x in range(x0 + 4, 280 - x0 - 2, 7):
            A.rivet(x, y + 1)
    A.part(A.poly([(134, 36), (146, 36), (144, 50), (136, 50)]), "2a1f18", bevel=2)   # the eye
    A.lamp(140, 43, "48d8f0", r=3, glow=12)
    A.part(A.poly([(108, 250), (172, 250), (186, 276), (94, 276)]), BRASS, bevel=4, gloss=0.25)    # collar
    A.part(A.rect(98, 276, 84, 10), BRASS_D, bevel=3)
    A.part(A.poly([(118, 286), (162, 286), (150, 312), (130, 312)]), BONE_D, bevel=4)
    A.lamp(140, 304, "48d8f0", r=2, glow=8, power=0.6)
    A.part(A.poly([(20, 108), (260, 108), (266, 116), (260, 124), (20, 124), (14, 116)]), BRASS, bevel=4, gloss=0.3)   # yoke
    A.part(A.rect(126, 100, 28, 32), BRASS_D, bevel=3)
    for x in range(30, 252, 18):
        A.rivet(x, 112)
    hang = [(28, 196, "bell"), (52, 162, "coins"), (76, 210, "wire"), (98, 168, "bell"), (204, 176, "tooth"), (230, 214, "bell"), (252, 160, "coins")]
    for x, y, what in hang:
        A.part(A.rect(x, 124, 2, y - 124), "6e7480", bevel=1, shadow=False)
        if what == "bell":
            A.part(A.poly([(x - 12, y + 30), (x - 9, y + 10), (x - 4, y + 2), (x + 6, y + 2), (x + 11, y + 10), (x + 14, y + 30)]), BRASS, bevel=4, gloss=0.4, curve=0.1)
            A.part(A.rect(x - 14, y + 28, 30, 5), BRASS_D, bevel=2)
            A.part(A.rect(x - 2, y + 33, 6, 6), "6a4a18", bevel=2)
        elif what == "coins":
            for k in range(3):
                A.part(A.poly([(x - 5, y + k * 16), (x + 7, y + k * 16), (x + 9, y + k * 16 + 6), (x + 7, y + k * 16 + 12), (x - 5, y + k * 16 + 12), (x - 7, y + k * 16 + 6)]), "f0c04a", bevel=3, gloss=0.3)
                A.part(A.rect(x - 1, y + k * 16 + 4, 4, 4), BRASS_D, bevel=1, shadow=False)
        elif what == "wire":
            for k in range(0, 60, 4):
                A.part(A.rect(x - 2 + (k // 4 % 2) * 2, y + k, 4, 4), "3ac0e0" if (k // 4) % 2 else "e0405a", bevel=1, shadow=False)
        else:
            A.part(A.poly([(x - 8, y), (x + 8, y), (x + 5, y + 26), (x - 1, y + 40), (x - 5, y + 22)]), "f4eee0", bevel=4, curve=0.1)
            A.seam([(x - 3, y + 6), (x + 2, y + 20)], dark=0.75)
    for x in (40, 64, 88, 192, 216, 242):                      # strings of beads
        for k in range(6):
            A.part(A.rect(x - 2, 128 + k * 7, 5, 5), "c8443a" if k % 2 else "3ab0d0", bevel=2, shadow=False)
    return A.save("prayer_buoy", outline="241a12")


def pirate_market():
    # A hollowed asteroid strung with lights: a lit hangar mouth with stalls, ships moored on gangways, lantern
    # strings between rock spurs, and the sign over the mouth.
    A = Art(520, 330, seed=11)
    rng = random.Random(4)
    pts = []
    for i in range(28):
        a = i / 28 * math.tau
        rr = 1 + rng.uniform(-0.09, 0.09)
        pts.append((260 + math.cos(a) * 236 * rr, 168 + math.sin(a) * 140 * rr))
    rock = A.poly(pts)
    A.part(rock, "6e5e52", bevel=18, grain=7, fall=0.45, curve=0.12)
    for _ in range(26):                                        # craters
        cx, cy, r = rng.uniform(60, 460), rng.uniform(60, 280), rng.uniform(6, 18)
        m = A.ellipse(cx, cy, r, r * 0.7) & rock
        A.paint(m, "3e332c", 0.6)
        A.paint(A.ellipse(cx + r * 0.25, cy + r * 0.2, r * 0.7, r * 0.45) & m, "8a786a", 0.5)
    for _ in range(4):                                         # boulders sitting on it
        x, y, r = rng.uniform(90, 430), rng.uniform(60, 110), rng.uniform(10, 18)
        bp = [(x + math.cos(k / 9 * math.tau) * r * (1 + rng.uniform(-0.2, 0.2)), y + math.sin(k / 9 * math.tau) * r * 0.75) for k in range(9)]
        A.part(A.poly(bp), "7a6a5c", bevel=6, grain=6, curve=0.15)
    A.part(A.poly([(176, 128), (344, 118), (378, 176), (344, 236), (182, 244), (150, 186)]), "241a14", bevel=6, fall=0)
    A.part(A.poly([(190, 140), (334, 132), (362, 178), (334, 226), (194, 232), (168, 186)]), "c8662e", bevel=8, fall=-0.3, shadow=False)
    A.part(A.poly([(208, 156), (322, 150), (344, 182), (320, 214), (210, 218), (188, 186)]), "f4a84a", bevel=10, fall=-0.2, shadow=False)
    for i, x in enumerate(range(214, 320, 22)):                # stalls with awnings
        A.part(A.rect(x, 186, 16, 18), "6a2c1a", bevel=2)
        A.part(A.poly([(x - 2, 182), (x + 18, 182), (x + 16, 188), (x, 188)]), ["d8443a", "3ab0d0", "e8b23a", "8ad04a", "c07aff"][i % 5], bevel=2)
        A.lamp(x + 8, 196, "ffe08a", r=1, glow=6, power=0.5)
    A.glow += np.exp(-(((A.xx - 266) / 70.0) ** 2 + ((A.yy - 182) / 40.0) ** 2))[..., None] * hexc("ff9a3a")[None, None, :] * 0.6
    A.part(A.rect(190, 92, 144, 26), "1e1a18", bevel=3)       # the sign, in lamp letters
    A.part(A.rect(194, 96, 136, 18), "3a1414", bevel=2, shadow=False)
    letters = {"N": ["10001", "11001", "10101", "10011", "10001"], "O": ["01110", "10001", "10001", "10001", "01110"],
               "S": ["01111", "10000", "01110", "00001", "11110"], "H": ["10001", "10001", "11111", "10001", "10001"],
               "T": ["11111", "00100", "00100", "00100", "00100"], "I": ["111", "010", "010", "010", "111"],
               "G": ["01111", "10000", "10011", "10001", "01111"], " ": ["00", "00", "00", "00", "00"]}
    x = 200
    for ch in "NO SHOOTING":
        g = letters[ch]
        for j, row in enumerate(g):
            for i, b in enumerate(row):
                if b == "1":
                    A.rgb[99 + j * 2:101 + j * 2, x + i * 2:x + i * 2 + 2] = hexc("ff5a44")
        x += len(g[0]) * 2 + 3
    A.glow += np.exp(-(((A.xx - 260) / 60.0) ** 2 + ((A.yy - 105) / 10.0) ** 2))[..., None] * hexc("ff3a2a")[None, None, :] * 0.5
    A.part(A.rect(256, 118, 6, 12), "1e1a18", bevel=1)
    A.part(A.rect(356, 168, 40, 4), STEEL_D, bevel=1)          # moored ships on gangways
    A.part(A.poly([(392, 156), (446, 150), (466, 166), (446, 182), (392, 178), (384, 166)]), "8a3226", bevel=4, curve=0.1)
    A.part(A.rect(404, 160, 22, 8), "cfc6b6", bevel=2); A.hazard(A.rect(436, 160, 14, 10), step=4)
    A.lamp(388, 166, "ff6a3a", r=2, glow=8)
    A.part(A.rect(110, 196, 46, 4), STEEL_D, bevel=1)
    A.part(A.poly([(46, 188), (104, 184), (118, 196), (104, 208), (46, 206), (38, 196)]), "d6b06a", bevel=4, curve=0.12)
    A.part(A.rect(60, 192, 20, 8), "4a8ac8", bevel=2, gloss=0.3)
    A.lamp(42, 196, "6ac8ff", r=2, glow=8)
    A.part(A.rect(340, 232, 30, 4), STEEL_D, bevel=1)
    A.part(A.poly([(366, 222), (428, 222), (436, 234), (428, 250), (366, 250)]), "6e8a52", bevel=4, curve=0.1)
    A.part(A.rect(376, 216, 30, 8), "8aa86a", bevel=2)
    A.lamp(432, 236, "e8d05a", r=2, glow=8)
    cols = ["ffd04a", "ff4a3a", "5affc8", "c07aff", "ff9a2a"]  # lantern strings
    for (x0, y0, x1, y1) in ((70, 120, 180, 96), (340, 92, 470, 124), (60, 250, 176, 268), (352, 266, 462, 236)):
        steps = int(abs(x1 - x0))
        for i in range(steps + 1):
            t = i / steps
            x = x0 + (x1 - x0) * t; y = y0 + (y1 - y0) * t + 16 * (1 - (2 * t - 1) ** 2)
            A.rgb[int(y), int(x)] = hexc("2a2420"); A.a[int(y), int(x)] = 1.0
            if i % 14 == 7:
                A.lamp(x, y + 3, cols[(i // 14) % len(cols)], r=2, glow=7, power=0.7)
    return A.save("pirate_market", outline="18120e")


def solar_flare():
    # The limb of a restless star coming in from the right: hot core to a red rim, granulation, a sunspot group,
    # and a ragged arch of flame lifting off it, all glowing.
    A = Art(400, 330, seed=13)
    cx, cy, R = 520, 165, 300
    d = np.sqrt((A.xx - cx) ** 2 + (A.yy - cy) ** 2)
    star = d <= R
    depth = np.clip((R - d) / R, 0, 1)
    ramp = [(0.0, "c8381a"), (0.02, "f0621e"), (0.06, "ff8a2a"), (0.14, "ffb648"), (0.3, "ffd27a"), (0.6, "fff0c8")]
    col = np.zeros((A.h, A.w, 3))
    for (a0, c0), (a1, c1) in zip(ramp, ramp[1:]):
        m = (depth >= a0) & (depth < a1)
        t = ((depth - a0) / (a1 - a0))[..., None]
        col[m] = (hexc(c0) * (1 - t) + hexc(c1) * t)[m]
    col[depth >= ramp[-1][0]] = hexc(ramp[-1][1])
    noise = np.array(Image.fromarray((A.rng.random((A.h // 6 + 1, A.w // 6 + 1)) * 255).astype(np.uint8)).resize((A.w, A.h), Image.BICUBIC)) / 255.0
    col = col * (0.9 + 0.2 * noise[..., None])
    A.rgb[star] = np.clip(col[star], 0, 255); A.a[star] = 1.0
    for (sx, sy, r) in ((300, 130, 10), (316, 148, 6), (290, 150, 5)):       # sunspots
        A.paint(A.ellipse(sx, sy, r * 1.6, r * 1.2) & star, "b0501e", 0.7)
        A.paint(A.ellipse(sx, sy, r, r * 0.8) & star, "4a1a0a", 0.85)
    rng = random.Random(7)
    base_l, base_r = (222, 92), (232, 238)
    for w, c in ((9, "e8401a"), (6, "ff7a24"), (3, "ffc84a")):
        for i in range(120):
            t = i / 119
            a = math.pi * t
            rad = 74 + 10 * math.sin(t * 5 + 1) + rng.uniform(-3, 3)
            x = (base_l[0] + base_r[0]) / 2 - rad * math.sin(a) * 1.35
            y = (base_l[1] + base_r[1]) / 2 - rad * math.cos(a)
            s = w * (0.7 + 0.5 * math.sin(a))
            m = A.ellipse(x, y, s, s)
            A.rgb[m] = hexc(c) * (0.92 + 0.16 * rng.random()); A.a[m] = 1.0
    A.glow += np.exp(-(((A.xx - 150) / 60.0) ** 2 + ((A.yy - 165) / 90.0) ** 2))[..., None] * hexc("ff7a2a")[None, None, :] * 0.8
    A.glow += (np.clip(1 - np.abs(d - R) / 40.0, 0, 1) * (d > R))[..., None] * hexc("ff8a2a")[None, None, :] * 0.9
    for _ in range(40):
        A.lamp(rng.uniform(40, 200), rng.uniform(60, 270), "ffd04a", r=1, glow=3, power=0.4)
    return A.save("solar_flare", outline="7a2a10")


if __name__ == "__main__":
    for f in (cache, nav_beacon, prayer_buoy, pirate_market, solar_flare):
        f()
    print("wrote", os.path.abspath(OUT))
