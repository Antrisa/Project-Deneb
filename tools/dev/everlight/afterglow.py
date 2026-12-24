"""Fixed low sun from the west on the temperate side of Everlight.

Project the silhouette of each building, tree and lamp onto the ground
before the layer draws the small contact shadows and roof occlusion.
The result costs nothing per frame. Dusk modulation and fireflies remain
in the engine so they cover farmers, visitors and live objects as well.
"""

import numpy as np
from PIL import Image, ImageChops, ImageFilter


def _cast(art):
    w, h = art.size
    # The base of a tall wall is several courses deep. Trees cast through
    # gaps in their crowns. Keep the diagonal shadow edges pixel stepped.
    reach = round(h * 0.80)
    depth = max(4, round(h * 0.28))
    if w >= 120:
        reach = round(h * 0.56)
        depth = round(h * 0.18)
    silhouette = art.getchannel('A')
    alpha = silhouette.transpose(Image.Transpose.FLIP_TOP_BOTTOM)
    mat = (1, -reach / depth, 0, 0, h / depth, 0)
    size = (w + reach, depth)
    shadow = alpha.transform(size, Image.Transform.AFFINE, mat, Image.Resampling.NEAREST)
    return shadow


def floor(canvas, layer, wet=None):
    shade = Image.new('L', canvas.size)
    cache = {}
    for _, x, y, art, solid, fx, fy in layer.items:
        if not solid or art.height < 14:
            continue
        if id(art) not in cache:
            cache[id(art)] = _cast(art)
        cast = cache[id(art)]
        left, top = x, int(fy) - min(5, cast.height // 3)
        box = (left, top, left + cast.width, top + cast.height)
        shade.paste(ImageChops.lighter(shade.crop(box), cast), box)
    # Plum bounce and cooler skylight on the shaded ground. Cap the
    # darkness where two projections meet, e.g. in a dense forest.
    soft = shade.filter(ImageFilter.BoxBlur(2))
    alpha = Image.blend(shade, soft, 0.36).point(lambda v: round(v / 32) * 32 if v < 240 else 255)
    src = canvas.convert('RGB')
    r, g, b = src.split()
    cool = Image.merge(
        'RGB',
        (
            r.point(lambda v: round(v * 0.61) + 10),
            g.point(lambda v: round(v * 0.53) + 5),
            b.point(lambda v: min(255, round(v * 0.85) + 28)),
        ),
    )
    # On the river the plum bounce turned to patches of bright blue. Water only darkens.
    if wet is not None and wet.any():
        dim = src.point([round(v * 0.74) for v in range(256)] * 2 + [round(v * 0.8) for v in range(256)])
        cool.paste(dim, (0, 0), Image.fromarray(wet))
    canvas.paste(cool, (0, 0), alpha)


def rim(art):
    """A few red-gold pixels just inside a west-facing silhouette."""
    c = np.asarray(art).copy()
    visible = c[:, :, 3] > 172
    edge = visible & ~np.pad(visible[:, :-1], ((0, 0), (1, 0)))
    edge[art.height * 4 // 5 :] = False
    bright = (c[:, :, 0].astype(int) + c[:, :, 1] + c[:, :, 2]) > 76
    hit = edge & bright
    c[hit, :3] = (c[hit, :3] * 0.62 + np.array([96, 41, 20])).clip(0, 255)
    return Image.fromarray(c)


def draw(canvas, layer):
    import make_sector

    ground = make_sector.LAST_CLS
    wet = None
    if ground is not None and ground.shape == (canvas.height, canvas.width):
        wet = (ground == 7) | (ground == 15)
    floor(canvas, layer, wet)
    cache = {}
    keep = []
    for i, it in enumerate(layer.items):
        art = it[3]
        if it[4] and art.height >= 30:
            if id(art) not in cache:
                cache[id(art)] = rim(art)
                keep.append(art)
            layer.items[i] = (*it[:3], cache[id(art)], *it[4:])
    layer.draw(canvas)
