"""Smooth banks and footpaths in tile coordinates for the painted sectors.

Each knot of a ribbon is (x, y, full width) in tile units. Widths are
independent of the angle of the trail. The two banks are traced together,
which keeps the number of pixels at a crossing predictable.
"""
import numpy as np
from PIL import Image, ImageDraw
from scipy.interpolate import CubicHermiteSpline


def curve(knots, loop=False):
    a = np.asarray(knots, float)
    if loop:
        a = np.vstack([a, a[0]])
    d = np.linalg.norm(np.diff(a[:, :2], axis=0), axis=1)
    t = np.r_[0, d.cumsum()]
    slopes = np.diff(a, axis=0) / d[:, None]
    m = np.vstack([slopes[0], (slopes[1:] + slopes[:-1]) / 2, slopes[-1]])
    if loop:
        m[0] = m[-1] = (slopes[0] + slopes[-1]) / 2
    spline = CubicHermiteSpline(t, a, m)
    return spline(np.linspace(0, t[-1], max(10, int(t[-1] * 6))))


def outline(plan, kind, xy):
    points = xy.tolist()
    plan.ops.append(('poly', kind, points))
    from plan_kit import CODE
    im = Image.new('L', (plan.w, plan.h))
    ImageDraw.Draw(im).polygon([(x - .5, y - .5) for x, y in points], fill=1)
    plan.g[np.asarray(im) != 0] = CODE[kind]


def cove(plan, kind, *knots):
    outline(plan, kind, curve(knots, loop=True))


def banks(knots):
    a = curve(knots)
    dx, dy = np.gradient(a[:, :2], axis=0).T
    normals = np.column_stack([-dy, dx]) * (a[:, 2] / (2 * np.hypot(dx, dy)))[:, None]
    return np.vstack([a[:, :2] + normals, (a[:, :2] - normals)[::-1]])


def ribbon(plan, kind, *knots):
    outline(plan, kind, banks(knots))
