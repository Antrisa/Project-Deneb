import os
# Nightfall creatures + ward post, pass 3: Stardew-style.
# Hue-shifted ramps, clean clusters (no dither), per-part coloured outlines, chunky forms,
# big glinting eyes, glossy top-left highlights. Straight and 45-degree shapes only.
from PIL import Image, ImageDraw
import numpy as np

def shift(m, dy, dx):
    H, W = m.shape
    out = np.zeros_like(m)
    out[max(dy, 0):H + min(dy, 0), max(dx, 0):W + min(dx, 0)] = m[max(-dy, 0):H + min(-dy, 0), max(-dx, 0):W + min(-dx, 0)]
    return out

class Spr:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.a = np.zeros((h, w, 4), np.uint8)
    def mask(self, draw):
        im = Image.new('L', (self.w, self.h), 0); draw(ImageDraw.Draw(im))
        return np.array(im) > 0
    def part(self, ramp, draw, k=None, line=True, gloss=True, flat=None):
        """ramp = [outline, shadow, mid, light, highlight]."""
        m = self.mask(draw)
        if not m.any():
            return m
        R = [np.array(c, np.uint8) for c in ramp]
        ys, xs = np.nonzero(m)
        bw, bh = xs.max() - xs.min() + 1, ys.max() - ys.min() + 1
        if k is None:
            k = max(1, int(min(bw, bh) * 0.28))
        tone = np.full(m.shape, 2)
        if flat is not None:
            tone[:] = flat
        else:
            shade = m & ~shift(m, -k, -k)            # pixel k down-right is outside -> shadow
            shade |= m & ~shift(m, -1, 0)            # bottom row always shadow
            lit = m & ~shift(m, k, k) & ~shade       # pixel k up-left is outside -> lit
            tone[shade] = 1; tone[lit] = 3
            if gloss:
                x0, y0 = xs.min(), ys.min()
                Y, X = np.mgrid[0:self.h, 0:self.w]
                corner = (X - x0) / bw + (Y - y0) / bh < 0.75
                hi = m & ~shift(m, 1, 1) & ~shade & corner
                tone[hi] = 4
        col = np.stack(R)[tone]
        self.a[m, :3] = col[m]; self.a[m, 3] = 255
        if line:  # this part's own dark outline, drawn over whatever is behind it
            ring = (shift(m, 1, 0) | shift(m, -1, 0) | shift(m, 0, 1) | shift(m, 0, -1)) & ~m
            self.a[ring, :3] = R[0]; self.a[ring, 3] = 255
        return m
    def px(self, pts, c):
        for x, y in pts:
            if 0 <= x < self.w and 0 <= y < self.h:
                self.a[y, x, :3] = c; self.a[y, x, 3] = 255
    def rect(self, x0, y0, x1, y1, c):
        self.a[y0:y1 + 1, x0:x1 + 1, :3] = c; self.a[y0:y1 + 1, x0:x1 + 1, 3] = 255
    def image(self):
        return Image.fromarray(self.a)

def P(pts):
    return lambda d: d.polygon(pts, fill=255)
def R(x0, y0, x1, y1):
    return lambda d: d.rectangle([x0, y0, x1, y1], fill=255)
def LN(pts, w):
    return lambda d: d.line(pts, fill=255, width=w)
def many(*fs):
    return lambda d: [f(d) for f in fs]

def eye(s, x, y, glow, glow_d, w=2, h=2):
    s.rect(x, y, x + w - 1, y + h - 1, glow)
    s.px([(x + w - 1, y + h - 1)], glow_d)
    s.px([(x, y)], (255, 255, 255))

# hue-shifted ramps: [outline, shadow, mid, light, highlight]
SHELL = [(26, 16, 46), (52, 32, 88), (84, 54, 130), (122, 90, 172), (178, 152, 220)]
SHELL_FAR = [(20, 12, 36), (36, 22, 64), (52, 34, 88), (70, 48, 112), (92, 70, 140)]
TEAL, TEAL_D = (110, 255, 214), (40, 176, 170)
VIO, VIO_D = (236, 140, 255), (150, 70, 200)
HIDE = [(24, 16, 36), (46, 34, 66), (70, 56, 96), (98, 84, 128), (132, 120, 164)]
BONE = [(60, 46, 64), (126, 110, 128), (180, 168, 166), (222, 214, 196), (250, 246, 230)]
HOUND = [(20, 14, 40), (40, 30, 74), (64, 50, 112), (96, 82, 156), (142, 132, 200)]
HOUND_FAR = [(16, 10, 32), (30, 22, 58), (44, 34, 82), (60, 50, 106), (80, 70, 130)]
MANE = [(10, 22, 34), (22, 44, 62), (34, 70, 88), (54, 102, 116), (90, 146, 152)]
CRYS = [(58, 22, 104), (110, 52, 182), (168, 98, 238), (214, 166, 255), (255, 240, 255)]
WOOD = [(70, 34, 24), (112, 62, 36), (154, 94, 52), (196, 134, 74), (236, 186, 116)]
STONE = [(40, 38, 56), (72, 72, 96), (104, 104, 128), (138, 140, 160), (184, 188, 204)]
IRON = [(22, 20, 30), (46, 44, 60), (70, 70, 88), (100, 100, 120), (146, 146, 166)]
SILK = [(78, 72, 110), (150, 146, 190), (196, 196, 228), (226, 228, 246), (255, 255, 255)]

# ------------------------------------------------------------ shade crawler 24x24
def shade_crawler(f):
    s = Spr(24, 24); by = 10 + f
    o = 1 if f else -1
    # far legs (behind), near legs (front): chunky 2px stubs that step
    for i, lx in enumerate((8, 13, 18)):
        dx = o if i % 2 else -o
        s.part(SHELL_FAR, R(lx + dx, by + 6, lx + dx + 1, 20), flat=2)
    s.part(SHELL, P([(5, by), (8, by - 3), (17, by - 3), (20, by), (21, by + 3), (21, by + 7), (19, by + 8), (6, by + 8), (4, by + 6)]))  # dome shell
    # shell plates: two seams with a lit lip
    for sx in (11, 16):
        s.px([(sx, y) for y in range(by - 2, by + 7)], SHELL[1]); s.px([(sx + 1, by - 2), (sx + 1, by - 1)], SHELL[3])
    s.px([(9, by - 2), (10, by - 2), (8, by - 1)], SHELL[4])
    for i, lx in enumerate((6, 11, 16)):
        dx = -o if i % 2 else o
        s.part(SHELL, many(R(lx + dx, by + 8, lx + dx + 1, 20), R(lx + dx - 1, 20, lx + dx + 1, 21)), k=1, gloss=False)
    s.part(SHELL, P([(1, by + 3), (3, by + 1), (7, by + 1), (8, by + 3), (8, by + 8), (2, by + 8), (1, by + 6)]), k=2)   # head
    eye(s, 2, by + 3, TEAL, TEAL_D); eye(s, 5, by + 3, TEAL, TEAL_D)
    s.px([(1, by + 8), (3, by + 9)], SHELL[3])   # mandibles
    s.px([(2, by + 9)], SHELL[0])
    w = (0 if f else 1)
    s.px([(22, by + 1 - w), (23, by - w), (22, by - 2 - w)], (130, 100, 190))  # shadow wisp
    return s.image()

# ------------------------------------------------------------ hollow stalker 24x24
def hollow_stalker(f):
    s = Spr(24, 24); b = f
    # legs (2px), far first
    if f == 0:
        s.part(HIDE, many(R(16, 15, 17, 18), R(17, 18, 18, 21), R(17, 21, 19, 21)), k=1, gloss=False)
        far_arm = many(R(17, 9 + b, 18, 13), R(18, 13, 19, 15))
    else:
        s.part(HIDE, many(R(15, 15, 16, 18), R(14, 18, 15, 21), R(13, 21, 15, 21)), k=1, gloss=False)
        far_arm = many(R(17, 9 + b, 18, 12), R(19, 12, 20, 14))
    s.part(HIDE, far_arm, k=1, gloss=False)
    s.part(HIDE, P([(8, 7 + b), (14, 5 + b), (18, 7 + b), (20, 11 + b), (18, 16), (11, 16), (8, 12 + b)]))   # hunched torso
    for x, y in ((11, 5), (15, 5), (18, 8)):                                                         # spine plates
        s.part(BONE, P([(x, y + b), (x + 2, y - 2 + b), (x + 3, y - 1 + b), (x + 2, y + 1 + b)]), k=1)
    s.px([(12, 11 + b), (13, 11 + b), (14, 11 + b), (12, 13), (13, 13), (14, 13)], BONE[1])          # ribs
    s.px([(12, 12 + b - (1 if b else 0))], HIDE[3])
    if f == 0:
        s.part(HIDE, many(R(10, 15, 11, 18), R(9, 18, 10, 21), R(8, 21, 10, 21)), k=1, gloss=False)
        s.part(BONE, many(R(8, 9 + b, 9, 13), R(6, 13, 7, 16)), k=1)
        s.px([(4, 17), (6, 17), (8, 17)], BONE[4]); s.px([(5, 17), (7, 17)], BONE[1])
    else:
        s.part(HIDE, many(R(11, 15, 12, 18), R(12, 18, 13, 21), R(12, 21, 14, 21)), k=1, gloss=False)
        s.part(BONE, many(R(8, 9 + b, 9, 12), R(5, 12, 7, 13), R(3, 13, 4, 15)), k=1)
        s.px([(1, 16), (3, 16), (5, 16)], BONE[4]); s.px([(2, 16), (4, 16)], BONE[1])
    hy = 1 + b
    s.part(BONE, P([(3, hy + 2), (5, hy), (10, hy), (12, hy + 2), (12, hy + 6), (10, hy + 8), (5, hy + 8), (3, hy + 6)]), k=2)   # big skull
    s.part(BONE, many(R(10, hy - 1, 12, hy), R(13, hy - 2, 14, hy - 1)), k=1)                         # horn
    for ex in (4, 8):                                                                                 # deep sockets + glow
        s.rect(ex, hy + 3, ex + 2, hy + 5, BONE[0]); eye(s, ex + 1, hy + 4, VIO, VIO_D, 1, 1)
    s.px([(5, hy + 7), (7, hy + 7), (9, hy + 7)], BONE[4]); s.px([(6, hy + 7), (8, hy + 7)], BONE[0])  # teeth
    return s.image()

# ------------------------------------------------------------ gloamhound 48x48
def gloamhound(f):
    s = Spr(48, 48); by = 21 + f; gy = 45
    def leg(x, ramp, step, front):
        # thick upper, 3px lower, chunky paw; step shifts the foot
        fx = x + step
        s.part(ramp, many(R(x, by + 10, x + 3, by + 15), P([(x, by + 15), (x + 3, by + 15), (fx + 3, gy - 2), (fx, gy - 2)]),
                          R(fx - (1 if front else 0), gy - 2, fx + 3 + (0 if front else 1), gy)), k=1)
    st = 3 if f == 0 else -3
    leg(31, HOUND_FAR, -st, False); leg(13, HOUND_FAR, st, True)
    t = 2 * f
    s.part(HOUND, P([(38, by + 4), (42, by - 1 + t), (46, by - 6 + t), (47, by - 3 + t), (45, by + 3 + t), (41, by + 9)]), k=2)   # tail
    s.part(HOUND, P([(13, by), (35, by), (40, by + 3), (42, by + 8), (40, by + 13), (35, by + 15), (15, by + 15), (10, by + 11), (10, by + 4)]), k=4)  # body
    leg(35, HOUND, st, False); leg(16, HOUND, -st, True)
    s.part(MANE, P([(7, by - 6), (13, by - 7), (17, by - 3), (18, by + 6), (14, by + 11), (9, by + 10), (6, by + 4)]), k=2)      # mane
    for mx, my in ((9, by - 7), (12, by - 8), (15, by - 6)):
        s.px([(mx, my), (mx + 1, my - 1)], MANE[2])
    hy = by - 10
    s.part(HOUND, P([(11, hy - 5), (14, hy - 1), (10, hy + 1)]), k=1)                               # ear
    s.part(HOUND, P([(2, hy + 3), (6, hy), (13, hy), (16, hy + 3), (16, hy + 9), (12, hy + 12), (2, hy + 12), (0, hy + 10), (0, hy + 6)]), k=3)   # head
    s.part(HOUND, P([(0, hy + 10), (8, hy + 10), (9, hy + 13), (2, hy + 13)]), flat=1)             # jaw
    s.px([(2, hy + 10), (5, hy + 10)], (250, 248, 240)); s.px([(2, hy + 11), (5, hy + 11)], (190, 186, 200))   # fangs
    s.px([(0, hy + 6), (1, hy + 6)], HOUND[0])                                                       # nose
    eye(s, 5, hy + 4, TEAL, TEAL_D, 3, 2); s.px([(4, hy + 3), (5, hy + 3), (6, hy + 3), (7, hy + 3)], HOUND[0])   # brow
    for sx, sh in ((17, 8), (22, 12), (28, 10), (33, 6)):                                          # crystals
        top = by + 1 - sh
        s.part(CRYS, P([(sx, by + 2), (sx, top + 2), (sx + 2, top), (sx + 4, top + 2), (sx + 4, by + 2)]), line=True, gloss=False, flat=2)
        s.part(CRYS, P([(sx, by + 2), (sx, top + 2), (sx + 2, top), (sx + 2, by + 2)]), line=False, flat=3)
        s.px([(sx + 1, y) for y in range(top + 2, top + 2 + sh // 2)], CRYS[4])
        s.px([(sx + 4, y) for y in range(top + 3, by + 2)], CRYS[1])
    s.px([(x, by + 1) for x in range(13, 37) if x % 3], HOUND[4])     # glow rim on the back
    return s.image()

# ------------------------------------------------------------ ward post 24x48
def ward_post(lit):
    s = Spr(24, 48)
    s.part(STONE, P([(5, 42), (19, 42), (20, 44), (20, 46), (4, 46), (4, 44)]), k=2)
    s.part(WOOD, R(10, 9, 14, 42), k=2)
    for y in (17, 26, 34):
        s.px([(11, y), (12, y), (13, y + 1)], WOOD[1]); s.px([(11, y + 1)], WOOD[3])
    s.part(WOOD, P([(10, 9), (12, 5), (14, 9)]), k=1)
    s.part(WOOD, R(6, 9, 18, 11), k=1)
    s.part(IRON, R(8, 12, 8, 13), flat=2, line=False)
    s.part(IRON, R(4, 14, 12, 24), k=2)
    if lit:
        s.part([(30, 120, 110), (70, 200, 180), (130, 245, 222), (196, 255, 240), (255, 255, 255)], R(5, 15, 11, 23), k=2, line=False)
    else:
        s.part([(14, 14, 22), (26, 28, 40), (36, 38, 54), (52, 56, 74), (80, 86, 108)], R(5, 15, 11, 23), k=2, line=False)
    s.px([(8, y) for y in range(15, 24)], IRON[1])
    s.part(SILK, many(R(10, 27, 14, 29), P([(15, 29), (17, 29), (19, 33), (17, 33)])), k=1)
    rune = TEAL if lit else WOOD[1]
    s.px([(12, 35), (11, 36), (13, 36), (12, 37)], rune)
    return s.image()

def sheet(fn, n=2):
    fr = [fn(i) for i in range(n)]
    w, h = fr[0].size
    out = Image.new('RGBA', (w * n, h), (0, 0, 0, 0))
    for i, x in enumerate(fr):
        out.paste(x, (i * w, 0))
    return out

if __name__ == '__main__':
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'out') + '/'
    sh = {'enemy_shade_crawler': sheet(shade_crawler), 'enemy_hollow_stalker': sheet(hollow_stalker),
          'enemy_gloamhound': sheet(gloamhound), 'ward_post': sheet(lambda i: ward_post(i == 1))}
    for k, v in sh.items():
        v.save(out + k + '.png'); print(k, v.size)
    pv = Image.new('RGBA', (300, 60), (54, 58, 76, 255)); x = 4
    for k in ('enemy_shade_crawler', 'enemy_hollow_stalker', 'enemy_gloamhound', 'ward_post'):
        v = sh[k]; pv.alpha_composite(v, (x, 54 - v.height)); x += v.width + 8
    pv.resize((pv.width * 6, pv.height * 6), Image.NEAREST).save(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'out', 'preview3.png'))
