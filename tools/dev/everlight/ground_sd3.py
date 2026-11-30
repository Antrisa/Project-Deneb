# Ground pass 3 (29 Nov, "still looks low quality"): the grass becomes a dense hand-made-looking texture instead of a
# flat field with a few marks. Every few pixels a tuft of blades (dark base, mid body, lit tip toward the low western
# sun), broad lighter and darker drifts, clover and tiny flowers here and there; the dusk shifts the greens a little
# toward teal so they're less acid. Dirt gets mottling, pebbles with a lit top and a shadow, and grass overhanging
# its edge. Imported after ground_sd2 by make_sector.
import numpy as np
from scipy import ndimage as nd
import render as R
import ground_sd2 as G2
from render import shift, marks, stamp, rng_noise

# grass ramps per plan class: [deep, dark, mid, light, highlight]
GR = {
    1: [(34, 74, 52), (58, 108, 58), (86, 140, 62), (120, 168, 70), (164, 196, 92)],
    2: [(38, 80, 54), (64, 114, 58), (94, 146, 64), (128, 174, 72), (172, 202, 96)],
    3: [(42, 86, 56), (70, 120, 60), (102, 152, 66), (138, 180, 76), (182, 208, 102)],
    4: [(28, 64, 50), (48, 96, 56), (72, 126, 60), (104, 156, 66), (146, 186, 86)],
    5: [(38, 80, 54), (62, 112, 58), (92, 144, 64), (126, 172, 72), (170, 200, 94)],
}
DIRT = [(92, 58, 42), (132, 88, 58), (166, 118, 78), (196, 150, 104), (224, 186, 138)]
TUFT_DARK = [(0, 0), (0, 2), (1, 1), (1, 0), (1, 2)]       # the base of a tuft of three blades
TUFT_MID = [(-1, 0), (-1, 2), (-2, 1)]
TUFT_LIT = [(-2, 0), (-3, 1)]                               # lit tips on the west blades

_prev = G2.paint_ground


def paint_ground(cls, seed, night=False):
    img = _prev(cls, seed, night)
    if night:
        return img
    H, W = cls.shape
    for c, p in GR.items():
        m = cls == c
        if not m.any():
            continue
        big = rng_noise((H, W), 34, seed + 900 + c)
        mid = rng_noise((H, W), 11, seed + 930 + c)
        base = np.empty((H, W, 3), np.uint8); base[:] = p[2]
        base[(big < 0.38) | (mid < 0.22)] = p[1]
        base[(big > 0.66) & (mid > 0.5)] = p[3]
        img[m] = base[m]
        # dense tufts everywhere, darker ones where the drift is dark, lighter where it is light
        ys, xs = marks((H, W), 5, seed + 960 + c)
        dark = big[ys, xs] < 0.5
        for sel, d, mi, li in ((dark, p[0], p[1], p[2]), (~dark, p[1], p[2], p[3])):
            stamp(img, m, ys[sel], xs[sel], TUFT_DARK, d)
            stamp(img, m, ys[sel], xs[sel], TUFT_MID, mi)
            stamp(img, m, ys[sel], xs[sel], TUFT_LIT, li)
        ys, xs = marks((H, W), 9, seed + 990 + c)               # bright blade tips catching the sun
        stamp(img, m, ys, xs, [(0, 0), (-1, 1)], p[4])
        ys, xs = marks((H, W), 23, seed + 1010 + c)            # clover
        stamp(img, m, ys, xs, [(0, 0), (0, 2), (1, 1), (-1, 1)], p[3]); stamp(img, m, ys, xs, [(0, 1)], p[1])
        ys, xs = marks((H, W), 41, seed + 1030 + c)            # tiny flowers
        cols = [(246, 240, 220), (250, 214, 110), (232, 150, 190)]
        for k, col in enumerate(cols):
            stamp(img, m, ys[k::3], xs[k::3], [(0, 0)], col)
            stamp(img, m, ys[k::3], xs[k::3], [(1, 0)], p[0])
    m = cls == 6
    if m.any():
        p = DIRT
        big = rng_noise((H, W), 22, seed + 1100)
        mid = rng_noise((H, W), 7, seed + 1110)
        base = np.empty((H, W, 3), np.uint8); base[:] = p[2]
        base[(big < 0.35) | (mid < 0.2)] = p[1]
        base[(big > 0.7) & (mid > 0.55)] = p[3]
        img[m] = base[m]
        ys, xs = marks((H, W), 6, seed + 1120)                 # grit
        stamp(img, m, ys, xs, [(0, 0)], p[1]); stamp(img, m, ys, xs, [(-1, 0)], p[3])
        ys, xs = marks((H, W), 13, seed + 1130)                # pebbles: lit top, dark base, a shadow east
        stamp(img, m, ys, xs, [(0, 0), (0, 1), (1, 0), (1, 1), (1, 2), (0, 2)], (150, 140, 136))
        stamp(img, m, ys, xs, [(0, 0), (0, 1)], (206, 198, 188))
        stamp(img, m, ys, xs, [(2, 0), (2, 1), (2, 2), (1, 3)], p[0])
    return img


_prev_edges = G2.edges


def edges(img, cls, seed, night=False):
    img = _prev_edges(img, cls, seed, night)
    if night:
        return img
    path = cls == 6
    grass = np.isin(cls, list(GR))
    # grass blades hang over the path's edge: little tufts poking out onto the dirt
    H, W = cls.shape
    ys, xs = marks((H, W), 4, seed + 1200)
    over = path[ys, xs] & (shift(grass, 1, 0)[ys, xs] | shift(grass, -1, 0)[ys, xs] | shift(grass, 0, 1)[ys, xs] | shift(grass, 0, -1)[ys, xs])
    ys, xs = ys[over], xs[over]
    stamp(img, np.ones_like(path), ys, xs, [(0, 0), (-1, 0)], (52, 100, 56))
    stamp(img, np.ones_like(path), ys, xs, [(-2, 0)], (110, 160, 70))
    return img


R.paint_ground = paint_ground
R.edges = edges
