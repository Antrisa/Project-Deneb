# Fields, winding trails and tufts at the grass edge.
import numpy as np
from scipy import ndimage as nd
import render as R
import ground_sd2 as G2
from render import shift, marks, stamp, rng_noise

from meadow import paint


def paint_ground(cls, seed, night=False):
    # The earlier pass still supplies the woods, bare stone and ravines.
    return paint(G2.paint_ground(cls, seed, night), cls, seed, night)


_prev_edges = G2.edges


def edges(img, cls, seed, night=False):
    img = _prev_edges(img, cls, seed, night)
    if night:
        return img
    path = cls == 6
    grass = np.isin(cls, R.GRASSY)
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
