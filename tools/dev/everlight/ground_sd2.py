# Ground pass 2, closer to Stardew: bumpy grass/dirt edges with a dark grass border, chunky leaf
# marks instead of speckle, brighter yellow-green grass and tan dirt, and tall-grass clumps.
# Bumps are square-stepped (chessboard distance + block noise), so edges stay straight/45-degree.
import numpy as np, random
from scipy import ndimage as nd
from PIL import Image
import render as R
import ground_sd as G
from render import shift, marks, stamp, rng_noise, blocky
from creatures3 import Spr, P as _P, LN as _LN

R.MAT.update({
    1: [(40, 100, 64), (82, 142, 50), (120, 172, 54), (172, 208, 72)],
    2: [(48, 108, 64), (94, 152, 52), (134, 182, 58), (184, 214, 80)],
    3: [(56, 114, 66), (106, 160, 56), (146, 190, 62), (196, 222, 90)],
    4: [(30, 86, 62), (62, 124, 52), (94, 150, 54), (140, 186, 66)],
    5: [(50, 108, 64), (92, 150, 52), (128, 178, 58), (180, 212, 78)],
    6: [(130, 80, 54), (180, 124, 76), (212, 160, 100), (238, 198, 136)],
})
GRASSY = [1, 2, 3, 4, 5]

def bumpy_edges(cls, seed):
    """Wobble the grass/path border by -2..+2 px in square steps, then tidy single pixels."""
    P = cls == 6
    Gm = np.isin(cls, GRASSY)
    if not P.any():
        return cls
    din = nd.distance_transform_cdt(P, metric='chessboard')
    dout = nd.distance_transform_cdt(~P, metric='chessboard')
    off = np.round((blocky(cls.shape, 3, seed + 21) - 0.5) * 5).astype(int)
    to_grass = P & (din <= off) & (off > 0)
    to_path = Gm & (dout <= -off) & (off < 0)
    # nearest grass class for pixels that become grass
    _, (iy, ix) = nd.distance_transform_edt(~Gm, return_indices=True)
    out = cls.copy()
    out[to_grass] = cls[iy[to_grass], ix[to_grass]]
    # only bump into grass where the grass side really borders this path (not across water etc.)
    out[to_path] = 6
    # tidy: remove 1-px spurs
    p2 = out == 6
    sm = nd.uniform_filter(p2.astype(float), 3)
    out[(sm < 0.34) & p2] = cls[(sm < 0.34) & p2] if False else out[(sm < 0.34) & p2]
    fix = (sm < 0.34) & p2
    out[fix] = cls[iy[fix], ix[fix]]
    fill = (sm > 0.67) & ~p2 & np.isin(out, GRASSY)
    out[fill] = 6
    return out

LEAF_D = [(0, 0), (1, 1), (2, 0), (2, 1), (3, 1), (4, 0)]       # little "w" of blades
LEAF_L = [(-1, 1), (-1, 3)]                                      # lit tips above two of them (dy, dx)

_prev_paint = R.paint_ground

def paint_ground(cls, seed, night=False):
    img = _prev_paint(cls, seed, night)
    H, W = cls.shape
    for c in GRASSY:
        m = cls == c
        if not m.any():
            continue
        p = R.MAT[c]
        # reset the speckle to a calm base with broad light/dark drifts, then chunky leaf marks
        big = rng_noise((H, W), 30, seed + 70 + c)
        base = np.empty((H, W, 3), np.uint8); base[:] = p[2]
        base[big < 0.36] = ((np.array(p[2], int) * 6 + np.array(p[1])) // 7)
        base[big > 0.68] = ((np.array(p[2], int) * 6 + np.array(p[3])) // 7)
        img[m] = base[m]
        ys, xs = marks((H, W), 8, seed + 500 + c)
        stamp(img, m, ys, xs, [(dy, dx) for dx, dy in LEAF_D], p[1])
        stamp(img, m, ys, xs, LEAF_L, p[3])
        ys, xs = marks((H, W), 17, seed + 520 + c)
        stamp(img, m, ys, xs, [(0, 0), (0, 1), (1, 0), (1, 1), (2, 1)], p[0])     # small dark clump
        stamp(img, m, ys, xs, [(-1, 0), (-1, 1)], p[1])
    m = cls == 6
    if m.any():
        p = R.MAT[6]
        big = rng_noise((H, W), 26, seed + 80)
        base = np.empty((H, W, 3), np.uint8); base[:] = p[2]
        base[big < 0.33] = ((np.array(p[2], int) * 5 + np.array(p[1])) // 6)
        img[m] = base[m]
        ys, xs = marks((H, W), 9, seed + 540)      # dirt clods: lit top-left, dark bottom-right
        stamp(img, m, ys, xs, [(0, 0), (0, 1)], p[3]); stamp(img, m, ys, xs, [(1, 0), (1, 1), (1, 2), (0, 2)], p[1])
        stamp(img, m, ys, xs, [(2, 1), (2, 2)], p[0])
        ys, xs = marks((H, W), 6, seed + 560)
        stamp(img, m, ys, xs, [(0, 0)], p[1])
    return img

_prev_edges = R.edges

def edges(img, cls, seed, night=False):
    img = _prev_edges(img, cls, seed, night)
    path = cls == 6
    for c in GRASSY:
        g = cls == c
        border = g & (shift(path, 1, 0) | shift(path, -1, 0) | shift(path, 0, 1) | shift(path, 0, -1))
        img[border] = R.MAT[c][0]
        # one lighter row on the grass just inside its border, where it faces the light
        inner = g & ~border & (shift(border, 1, 0) | shift(border, 0, 1))
        img[inner] = R.MAT[c][3]
    # dirt under the grass border on north/west sides: 2px of shade
    nb = np.zeros_like(path)
    for d in (1, 2):
        nb |= path & (shift(np.isin(cls, GRASSY), d, 0) | shift(np.isin(cls, GRASSY), 0, d))
    img[nb] = (img[nb] * np.array([0.78, 0.72, 0.80])).astype(np.uint8)
    return img

R.paint_ground = paint_ground
R.edges = edges

# ---------------------------------------------------------------- tall grass clumps
TALL = [(30, 86, 48), (62, 132, 50), (100, 168, 54), (148, 202, 66), (206, 232, 110)]
TALL_N = [(10, 26, 40), (22, 56, 66), (34, 88, 92), (60, 128, 120), (120, 184, 168)]

def tall_grass(seed=0, night=False):
    """Uneven, leaning sprays. No outline around individual blades."""
    from PIL import ImageDraw
    rnd = random.Random(seed)
    ramp = TALL_N if night else TALL
    art = Image.new('RGBA', (18, 18))
    draw = ImageDraw.Draw(art)
    for i in range(20):
        x = rnd.randint(3, 14)
        foot = 13 + i // 6
        height = rnd.randint(7, 12) - i // 4
        reach = int((x-8) / 2) + rnd.randint(-2, 2)
        tip = x + reach
        middle = x + int(reach / 3)
        blade = [(x, foot), (middle, foot-height//2), (tip, foot-height)]
        k = rnd.choice((1, 2, 2, 3))
        draw.line(blade, fill=ramp[max(0,k-2)], width=2)
        draw.line(blade[1:], fill=ramp[k])
        if i % 3 == 0:
            draw.point((tip,foot-height), fill=ramp[k+1])
    return art


def place_tall_grass(layer, cls, seed, clear=None, night=False, density=1.0):
    H, W = cls.shape
    rnd = random.Random(seed)
    ok = np.isin(cls, [11] if night else [1, 2, 3, 4])
    away = ~nd.binary_dilation(~ok, iterations=10)
    if clear is not None:
        away &= ~clear
    patch = rng_noise((H, W), 44, seed + 90) > 0.72
    m = away & patch
    ys, xs = np.nonzero(m[::9, ::9])
    variants = [tall_grass(i, night) for i in range(6)]
    for i in range(int(len(ys) * 0.3 * density)):
        j = rnd.randrange(len(ys))
        x = xs[j] * 9 + rnd.randint(0, 8); y = ys[j] * 9 + rnd.randint(0, 8)
        if y < H and x < W and m[y, x]:
            layer.add(rnd.choice(variants), x, y, shadow=False)
