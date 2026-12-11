"""The sun side of Everlight (11 Dec 2026): grass drying to straw, baked earth, red sun-rock and the glass flats.
Used by sec_village_b.py (the village's west edge) and sec_sunward.py (the Sunward Road). The plan's code map (from
tools/dev/everlight_redo/plan_kit.Plan.hires, 10 px a tile) says where the scorched ground, the sun-rock and the glass
are; the ground is first painted as grass by make_sector.base and recoloured here, keeping its light and shade."""
import numpy as np
from PIL import Image
from scipy import ndimage as nd
import render as R
from plan_kit import CODE

T = 24
GLAZED = None                 # the glass of the last paint(): no tufts on it
STRAW_D, STRAW_L = np.array((128, 100, 48)), np.array((224, 192, 112))
EARTH_D, EARTH_L = np.array((112, 70, 44)), np.array((200, 140, 88))
GLASS_D, GLASS_L = np.array((150, 172, 176)), np.array((244, 250, 244))


def _at_art(code, kinds, shape):
    m = np.isin(code, [CODE[k] for k in kinds]).astype(np.float32)
    big = nd.zoom(m, 2.4, order=1)
    out = np.zeros(shape, np.float32)
    h, w = min(shape[0], big.shape[0]), min(shape[1], big.shape[1])
    out[:h, :w] = big[:h, :w]
    return out


def paint(canvas, cls, code, seed=913):
    """Recolour the canvas in place of the grass; returns (canvas, dry mask) so grass dressing can keep off it."""
    a = np.array(canvas.convert('RGB')).astype(np.float32)
    H, W = cls.shape
    sun = _at_art(code, ('scorched', 'sunrock', 'glass'), (H, W))
    glass = _at_art(code, ('glass',), (H, W))
    soft = nd.uniform_filter(sun, 90)
    gsoft = nd.uniform_filter(glass, 48)
    noise = R.blocky((H, W), 3, seed).astype(np.float32)
    big = R.rng_noise((H, W), 40, seed + 1).astype(np.float32)
    k = soft * 1.4 + (big - 0.5) * 0.5
    straw = k > 0.25 + noise * 0.25
    baked = k > 1.3 + noise * 0.25
    glazed = gsoft + (big - 0.5) * 0.3 > 0.5 + noise * 0.2
    grassy = np.isin(cls, (1, 2, 3, 4, 5))
    lum = a.mean(axis=2)
    t = np.clip((lum - 50) / 110, 0, 1)[..., None]
    for m, (d, l) in ((grassy & straw & ~baked, (STRAW_D, STRAW_L)), (grassy & baked & ~glazed, (EARTH_D, EARTH_L)),
                      (grassy & glazed, (GLASS_D, GLASS_L))):
        col = d * (1 - t) + l * t
        a[m] = col[m]
    cracks = grassy & baked & ~glazed & (R.rng_noise((H, W), 6, seed + 2) > 0.78) & (noise > 0.6)
    a[cracks] *= 0.72
    # the glass: long straight fractures (0 and 45 degrees) and glints
    gm = grassy & glazed
    if gm.any():
        rnd = np.random.default_rng(seed + 3)
        ys, xs = np.nonzero(gm[::12, ::12])
        for i in rnd.choice(len(ys), size=min(len(ys), max(1, gm.sum() // 2600)), replace=False):
            y, x = ys[i] * 12, xs[i] * 12
            dy, dx = [(0, 1), (1, 1), (1, 0), (1, -1)][rnd.integers(4)]
            for s in range(int(rnd.integers(10, 40))):
                yy, xx = y + dy * s, x + dx * s
                if 0 <= yy < H and 0 <= xx < W and gm[yy, xx]:
                    a[yy, xx] *= 0.78
                    if yy + 1 < H:
                        a[yy + 1, xx] = np.minimum(a[yy + 1, xx] * 1.08, 255)
        yy, xx = np.mgrid[0:H, 0:W]
        sheen = gm & (((yy + xx) // 5) % 23 == 0) & (R.rng_noise((H, W), 30, seed + 4) > 0.55)
        a[sheen] = np.minimum(a[sheen] * 1.07 + 10, 255)                              # long 45-degree sheens
        glint = gm & (rnd.random((H, W)) > 0.9965)
        a[glint] = (255, 255, 248)
    rk = np.isin(code[5::10, 5::10], (CODE['sunrock'],))
    rk = np.kron(rk, np.ones((T, T), bool))[:H, :W] & (cls == 9)
    green = rk & (a[..., 1] > a[..., 0])                                             # no moss in the sun
    lum = a.mean(axis=2)
    a[green] = np.stack([lum[green] * 1.05, lum[green] * 0.9, lum[green] * 0.8], axis=1)
    a[rk] = a[rk] * np.array([1.25, 0.8, 0.62])                                      # red sun-rock
    canvas.paste(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).convert('RGBA'))
    global GLAZED
    GLAZED = grassy & glazed
    return canvas, grassy & straw
