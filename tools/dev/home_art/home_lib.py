"""Drawing kit for the Stardew-style player flat (8 Dec 2026). Zachary: "its just not the same. try to redo the
player house" (after a Stardew farmhouse screenshot).

Master palette ramps (tools/dev/art_handoff/all_art.py PAL), chunky dark outlines, lit tops and darker fronts.
"""
import random
from PIL import Image, ImageDraw
import numpy as np

PAL = {
    "ink": ["4a2a28", "5b332d", "6e4238"],
    "cream": ["6e6178", "9c8a8f", "c9b8a6", "e8d9bd", "fff3d6"],
    "teal": ["263a52", "2f5a6e", "3f7f88", "66a7a0", "9fd1bf"],
    "wood": ["3d2426", "6b3a2c", "9a5b36", "c9844a", "e8b46a"],
    "brass": ["5a3a22", "8f5f24", "c99231", "edc65a", "fff0a0"],
    "copper": ["4c2224", "8a3a2a", "c8602f", "ee8f3e", "ffc070"],
    "leaf": ["1f3a32", "2f6a3a", "4f9a3c", "8cc94a", "d2ea7a"],
    "soil": ["33242a", "5a3a33", "86593f", "b08158", "d8b07c"],
    "rock": ["2f2c3d", "4b4659", "6f6878", "9c94a0", "c9c1c4"],
    "berry": ["4a1c2e", "8a2a3a", "c94a4a", "ee7a62", "ffb39a"],
    "violet": ["2c1f4a", "4f3384", "7d55c0", "b085e6", "e0c6ff"],
    "glow": ["1f2f5a", "2f5cab", "4a9be0", "8fd3ff", "e6fbff"],
}


def C(h):
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)


R = {k: [C(h) for h in v] for k, v in PAL.items()}
INK = R["ink"][0]
CLEAR = (0, 0, 0, 0)


class S:
    """A canvas with pixel helpers. wrap=True makes every write wrap round the edges (seamless textures)."""
    def __init__(s, w, h, wrap=False, fill=CLEAR):
        s.w, s.h, s.wrap = w, h, wrap
        s.im = Image.new("RGBA", (w, h), fill)
        s.px = s.im.load()

    def p(s, x, y, c):
        x, y = int(x), int(y)
        if s.wrap:
            s.px[x % s.w, y % s.h] = c
        elif 0 <= x < s.w and 0 <= y < s.h:
            s.px[x, y] = c

    def g(s, x, y):
        x, y = int(x), int(y)
        if s.wrap:
            return s.px[x % s.w, y % s.h]
        return s.px[x, y] if 0 <= x < s.w and 0 <= y < s.h else CLEAR

    def r(s, x0, y0, x1, y1, c):
        for y in range(int(y0), int(y1) + 1):
            for x in range(int(x0), int(x1) + 1):
                s.p(x, y, c)

    def hl(s, x0, x1, y, c):
        s.r(x0, y, x1, y, c)

    def vl(s, x, y0, y1, c):
        s.r(x, y0, x, y1, c)

    def poly(s, pts, c):
        m = Image.new("L", (s.w, s.h), 0)
        ImageDraw.Draw(m).polygon(pts, fill=255)
        a = np.array(m)
        for y, x in zip(*np.nonzero(a)):
            s.p(x, y, c)

    def save(s, path):
        s.im.save(path)


def outline(s, col=INK, inner=None):
    """Stardew's chunky outline: every clear pixel touching the shape (4 ways) becomes col."""
    a = np.array(s.im)
    m = a[:, :, 3] > 0
    ring = np.zeros_like(m)
    ring[1:, :] |= m[:-1, :]
    ring[:-1, :] |= m[1:, :]
    ring[:, 1:] |= m[:, :-1]
    ring[:, :-1] |= m[:, 1:]
    ring &= ~m
    a[ring] = col
    s.im = Image.fromarray(a)
    s.px = s.im.load()
    return s


def shade_step(c, ramp, k=-1):
    """c moved k steps along its ramp (clamped)."""
    rp = R[ramp]
    for i, cc in enumerate(rp):
        if cc[:3] == c[:3]:
            return rp[max(0, min(len(rp) - 1, i + k))]
    return c


def darken_region(s, x0, y0, x1, y1, ramps=("wood", "cream", "teal", "copper", "berry", "leaf", "soil", "rock", "brass", "glow", "violet")):
    """Contact shadow: every pixel one step darker in its own ramp."""
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            c = s.g(x, y)
            if c[3] == 0:
                continue
            for rn in ramps:
                if c[:3] in [q[:3] for q in R[rn]]:
                    s.p(x, y, shade_step(c, rn, -1))
                    break


def grain(s, x0, y0, x1, y1, rp, seed, vertical=False, base=3, dark=2, light=4, density=0.5):
    """Wood: a base shade with grain streaks a shade darker and a few light flecks."""
    rnd = random.Random(seed)
    s.r(x0, y0, x1, y1, rp[base])
    if not vertical:
        for y in range(y0, y1 + 1):
            x = x0 + rnd.randrange(0, 5)
            while x <= x1:
                L = rnd.randrange(3, 9)
                if rnd.random() < density:
                    s.r(x, y, min(x1, x + L), y, rp[dark])
                elif rnd.random() < 0.12:
                    s.r(x, y, min(x1, x + 2), y, rp[light])
                x += L + rnd.randrange(2, 7)
    else:
        for x in range(x0, x1 + 1):
            y = y0 + rnd.randrange(0, 5)
            while y <= y1:
                L = rnd.randrange(3, 9)
                if rnd.random() < density:
                    s.r(x, y, x, min(y1, y + L), rp[dark])
                elif rnd.random() < 0.12:
                    s.r(x, y, x, min(y1, y + 2), rp[light])
                y += L + rnd.randrange(2, 7)


def box(s, x0, x1, ytop, top_h, front_h, rp, seed=1, grain_top=True, grain_front=True, front_shade=2, rim=True):
    """A 3/4-view box: a lit top face (top_h rows), a darker front face (front_h rows), shadowed underside."""
    yt1 = ytop + top_h - 1
    if grain_top:
        grain(s, x0, ytop, x1, yt1, rp, seed, base=3, dark=2, light=4, density=0.35)
    else:
        s.r(x0, ytop, x1, yt1, rp[3])
    if rim:
        s.hl(x0, x1, yt1, rp[4])                       # the lit front edge of the top
        s.hl(x0, x1, ytop, rp[2])                      # the back edge falls away
    yf0, yf1 = yt1 + 1, yt1 + front_h
    if grain_front:
        grain(s, x0, yf0, x1, yf1, rp, seed + 7, base=front_shade, dark=front_shade - 1, light=front_shade + 1, density=0.3)
    else:
        s.r(x0, yf0, x1, yf1, rp[front_shade])
    s.hl(x0, x1, yf0, rp[front_shade - 1])             # shadow under the top's lip
    s.hl(x0, x1, yf1, rp[max(0, front_shade - 2)])
    s.vl(x1, yf0, yf1, rp[max(0, front_shade - 1)])    # the right edge turns from the light


def panel(s, x0, y0, x1, y1, rp, lvl=2):
    """A recessed panel: shadow along its top and left, light along its bottom and right."""
    s.r(x0, y0, x1, y1, rp[lvl])
    s.hl(x0, x1, y0, rp[lvl - 1]); s.vl(x0, y0, y1, rp[lvl - 1])
    s.hl(x0 + 1, x1, y1, rp[lvl + 1]); s.vl(x1, y0 + 1, y1, rp[lvl + 1])


def raised(s, x0, y0, x1, y1, rp, lvl=3):
    """A raised panel or cushion block: light along its top and left, dark along its bottom and right."""
    s.r(x0, y0, x1, y1, rp[lvl])
    s.hl(x0, x1, y0, rp[min(4, lvl + 1)]); s.vl(x0, y0, y1, rp[min(4, lvl + 1)])
    s.hl(x0 + 1, x1, y1, rp[lvl - 1]); s.vl(x1, y0 + 1, y1, rp[lvl - 1])


def cushion(s, x0, y0, x1, y1, rp, lvl=3):
    """A puffy cushion: rounded corners, a highlight blob up and left, shade down and right."""
    s.r(x0 + 1, y0, x1 - 1, y1, rp[lvl]); s.r(x0, y0 + 1, x1, y1 - 1, rp[lvl])
    s.hl(x0 + 1, x1 - 1, y1, rp[lvl - 1]); s.vl(x1, y0 + 1, y1 - 1, rp[lvl - 1])
    s.hl(x0 + 2, x1 - 2, y0, rp[min(4, lvl + 1)])
    s.r(x0 + 2, y0 + 1, x0 + max(3, (x1 - x0) // 3), y0 + 1, rp[min(4, lvl + 1)])
    s.p(x0 + 1, y0 + 1, rp[min(4, lvl + 1)])


def leaves(s, cx, cy, rx, ry, rp, seed, n=None):
    """A bushy leaf mass: dark core, clusters lit up and to the left, a few bright tips."""
    rnd = random.Random(seed)
    for y in range(int(cy - ry), int(cy + ry) + 1):
        for x in range(int(cx - rx), int(cx + rx) + 1):
            if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1.0:
                s.p(x, y, rp[1])
    n = n or int(rx * ry * 1.1)
    pts = []
    while len(pts) < n:
        x = rnd.uniform(cx - rx, cx + rx); y = rnd.uniform(cy - ry, cy + ry)
        if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 0.85:
            pts.append((x, y))
    pts.sort(key=lambda p: p[1])
    for x, y in pts:
        lit = (-(x - cx) / rx * 0.6 - (y - cy) / ry) + rnd.uniform(-0.4, 0.4)
        k = 3 if lit > 0.5 else 2 if lit > -0.35 else 1
        for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, -1), (0, 1)):
            s.p(x + dx, y + dy, rp[k])
        if k == 3 and rnd.random() < 0.5:
            s.p(x, y - 1, rp[4])
        s.p(x + 1, y + 1, rp[max(0, k - 1)])


def mirror(im):
    return im.transpose(Image.FLIP_LEFT_RIGHT)


def shift_half(im):
    a = np.array(im)
    return Image.fromarray(np.roll(a, im.width // 2, axis=1))
