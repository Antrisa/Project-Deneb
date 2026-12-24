"""Neighbour joins for the station's baked 24 px floors.

A material occupies a whole tile. Only a few stepped pixels in its four
corners can give way to the surrounding material. No global smoothing:
junctions, narrow walkways, diagonal contacts and collision stay intact.
"""

from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

T = 24
PANEL = (6, 4, 3, 2, 1, 1)
GARDEN = (10, 7, 5, 4, 3, 2, 2, 1, 1, 1)
POOL = (9, 6, 5, 4, 3, 2, 1, 1, 1)


def bevel(cells, pixels, key, table=None):
    """Paint both the inside and outside corner of each continuous run."""
    if key == "main":
        eligible = (0, 1, 2, 4, 5)
    else:
        kinds = set({"east": "s.ajhOY", "agri": "asuOY", "west": "p.fhuY"}.get(key, ""))
        for symbol, (name, _) in (table or {}).items():
            if isinstance(name, str) and name.startswith("surfaces/"):
                kinds.add(symbol)
        eligible = tuple(map(ord, kinds))
    types = cells.copy()
    if key == "east":
        types[cells == ord("j")] = ord("s")
    h, w = cells.shape
    padded = np.pad(types, 1, mode="edge")
    use = np.isin(types, eligible)
    natural = tuple(map(ord, "sa")) if key == "east" else (ord("a"),) if key == "agri" else ()
    for dy in (-1, 1):
        for dx in (-1, 1):
            v = padded[1 + dy : h + 1 + dy, 1:-1]
            u = padded[1:-1, 1 + dx : w + 1 + dx]
            q = padded[1 + dy : h + 1 + dy, 1 + dx : w + 1 + dx]
            change = use & (v == u) & (v == q) & (v != types) & np.isin(v, eligible)
            for y, x in zip(*np.nonzero(change)):
                pair = (types[y, x], v[y, x])
                profile = (2, 1) if key == "main" else (3, 2, 1) if table else PANEL
                if any(m in natural for m in pair):
                    profile = GARDEN
                if key in ("west", "agri", "east", "bathhouse") and (ord("Y") in pair or ord("O") in pair):
                    profile = POOL
                x0, y0 = x * T, y * T
                for i, n in enumerate(profile):
                    j = y0 + (i if dy < 0 else T - i - 1)
                    l = x0 if dx < 0 else x0 + T - n
                    pixels[j, l : l + n] = v[y, x]


def colours(codes):
    return np.array([list(bytes.fromhex(c)) for c in codes.split()], np.uint8)


def expand(mask, px):
    return nd.maximum_filter(mask, size=px * 2 + 1)


def noise(shape, cell, rng):
    h, w = shape
    small = rng.random((h // cell + 1, w // cell + 1), dtype=np.float32)
    return nd.zoom(small, cell, order=1)[:h, :w]


def lawn(img, ch, rng):
    """A cooler verge under the grass, with blades crossing the seam."""
    grass = (ch == ord("s")) | (ch == ord("j"))
    # The garden's stone walk and the brick courts share a grass edge.
    paving = np.isin(ch, list(map(ord, ".hurv")))
    tiles = grass & expand(paving, 9)
    shade = grass & expand(paving, 3)
    # The stepping-stone path shares the ground course with the lawn.
    ground = grass.copy()
    ground[:4] = ground[-4:] = False
    ground[:, :4] = ground[:, -4:] = False
    cloud = noise(ch.shape, 61, rng) * 0.6 + noise(ch.shape, 14, rng) * 0.4
    j, u = np.nonzero(ground)
    level = np.digitize(cloud[j, u] + rng.random(len(j)) * 0.043, [0.18, 0.28, 0.36, 0.56, 0.74, 0.83])
    turf = colours("2e633e 3e793c 4b873c 548e3f 5c953f 639942 6da345 7aae4b 94be55 a5c965 bfda78")
    level = level + 1
    img[j, u, :3] = turf[level]
    # Pair short blades in clumps with quiet spaces between. Vary the
    # height and direction so the field doesn't show a repeating grid.
    for density, size in [(11, 1), (72, 2), (232, 4)]:
        choice = rng.integers(len(j), size=len(j) // density)
        yy, xx = j[choice], u[choice]
        k = level[choice]
        steps = [(0, 0, 1), (0, 1, -1)]
        if size > 1:
            steps.extend([(-1, -1, 2), (1, 0, -2), (-1, 1, 1)])
        if size > 2:
            steps.extend(
                [
                    (-3, -1, 3),
                    (-2, -1, 2),
                    (-1, 0, 1),
                    (1, 1, -2),
                    (-1, 2, 3),
                    (-2, 3, 2),
                    (0, 2, -1),
                    (0, -2, -1),
                    (-1, -3, 2),
                ]
            )
        for v, h, dz in steps:
            ok = ground[yy + v, xx + h]
            img[yy[ok] + v, xx[ok] + h, :3] = turf[(k[ok] + dz).clip(0, 10)]
    img[tiles, :3] = (img[tiles, :3] * [0.91, 0.95, 0.91]).astype(np.uint8)
    img[shade, :3] = (img[shade, :3] * [0.86, 0.88, 0.81]).astype(np.uint8)
    rim = paving & expand(grass, 1)
    skirt = paving & expand(grass, 3)
    img[skirt, :3] = (img[skirt, :3] * [0.93, 0.91, 0.85]).astype(np.uint8)
    img[rim, :3] = (121, 105, 77)
    y, x = np.nonzero(grass & expand(paving, 1))
    palette = colours("395d36 4e7137 609342 7ead46 9ec65d c6db79")
    for j, i in zip(y, x):
        length = int(rng.choice([0, 1, 1, 2, 2, 3, 4]))
        dy, dx = next(
            ((d, e) for d, e in ((1, 0), (-1, 0), (0, -1), (0, 1)) if paving[j + d, i + e]), (0, 0)
        )
        if not (dx or dy):
            continue
        ink = int(rng.integers(2, 5))
        for v in range(-1, length + 1):
            k = ink - (2 if v == length else 0)
            img[j + v * dy, i + v * dx, :3] = palette[k]
        if length >= 3:
            img[j + dy - 1, i + dx, :3] = palette[5]


def stepping_stones(img, cells):
    """Lay whole flags rather than clipping them at a texture boundary."""
    rng = np.random.default_rng(399)
    rock = colours("3a5f39 627448 766063 947e77 a89981 c3b399 d7c5a3 e8d6b2 f8ebc4")
    grass = colours("4b7638 5a953f 92b951")
    for j, i in zip(*np.nonzero(cells == ord("j"))):
        if not (0 < i < cells.shape[1] - 1 and 0 < j < cells.shape[0] - 1):
            continue
        # Bias each flag slightly toward the next one on a bend.
        offset = 2 * ((cells[j - 1 : j + 2, i - 1 : i + 2] == ord("j")).astype(int))
        cx = i * T + 12 + offset[1, 2] - offset[1, 0] + rng.integers(-2, 3)
        cy = j * T + 12 + offset[2, 1] - offset[0, 1] + rng.integers(-3, 4)
        w, h = int(rng.integers(6, 10)), int(rng.integers(4, 7))
        core = int(rng.choice([4, 5, 5, 6]))
        slope = rng.choice([-1, 0, 1])
        perimeter = []
        for dy in range(-h, h + 1):
            cut = max(0, abs(dy) - (h - 3))
            left = cx - w + (cut * cut + 1) // 2 + int(rng.integers(2))
            right = cx + w - (cut * cut + 1) // 2 - int(rng.integers(2))
            if left >= right:
                continue
            for x in range(left, right + 1):
                y = cy + dy + slope * ((x - cx) // 5)
                perimeter.append((x, y, dy, left, right))
                img[y + 2, x - 1 : x + 3, :3] = rock[0]
                img[y + 2, x, :3] = rock[1]
        for x, y, dy, left, right in perimeter:
            img[y + 1 : y + 3, x, :3] = rock[2 if x > cx else 3]
            k = core + int(dy < -h + 2) + int(x == left + 1)
            if x in (left, right) or dy == h:
                k = 3 if x > cx else 4
            elif rng.random() < 0.09:
                k -= 1
            img[y, x, :3] = rock[k]
        img[cy - h + 2, cx - 4 : cx, :3] = rock[7]
        if rng.random() < 0.45:
            img[cy + 1, cx + 1 : cx + 3, :3] = rock[3]
            img[cy + 2, cx + 1 : cx + 3, :3] = rock[6]
        x = cx + (w - 1) * rng.choice([-1, 1])
        img[cy + h : cy + h + 3, x : x + 2, :3] = grass[0]
        img[cy + h - 1 : cy + h + 2, x, :3] = grass[2]
        img[cy + h, x - 2 : x, :3] = grass[1]
        img[cy + h - 1, x - 2, :3] = grass[2]


def flagstones(marble, key):
    """Cut one seamless eight-tile field. Joint positions are in half tiles."""
    courses = (
        (0, 4, 8, 13), (2, 6, 10, 15), (0, 5, 9, 12), (2, 6, 10, 14),
        (0, 4, 8, 12), (2, 7, 11, 14), (0, 5, 9, 13), (2, 6, 10, 15),
    )
    base = {"hotel": (218, 202, 179), "west": (169, 179, 187)}.get(key, (201, 175, 145))
    rng = np.random.default_rng(71)
    y, x = np.indices(marble.shape[:2])
    joints = np.zeros_like(x, dtype=bool)
    for i, cuts in enumerate(courses):
        joints[i*T:(i+1)*T, np.array(cuts) * (T // 2)] = True
    # The last stone wraps around to the first column of the next repeat.
    block = (joints.cumsum(axis=1) % 4) + 4 * (y // T)
    tone = rng.integers(-7, 8, (32, 1)) + rng.integers(-1, 2, (32, 3))
    # Start each slab on its own grain so veins end at a mortar joint.
    offset = rng.integers(0, 8 * T, (2, 32))
    grain = marble[(y + offset[0, block]) % (8 * T), (x + offset[1, block]) % (8 * T), 0]
    shade = ((grain.astype(int) - int(np.median(grain))) * 0.4).round().astype(int)
    shade += rng.choice([-4, 0, 4], size=x.shape, p=[0.04, 0.92, 0.04])
    # The lit and shaded lips belong to the same joint as the grout.
    shade[(y % T == 1) | np.roll(joints, 1, axis=1)] = 12
    shade[(y % T == T - 1) | np.roll(joints, -1, axis=1)] = -8
    field = base + tone[block] + shade[..., None]
    field[joints | (y % T == 0)] = np.array(base) - (50, 47, 39)
    return field.clip(0, 255).astype(np.uint8)


def joins(img, ch, table):
    """Lay trim on a union of materials. Adjacent courses share a sill.
    Walls, water and planted ground have their own borders.
    """
    route, fabric, dark_fabric, floor, grille = range(1, 6)
    surfaces = {"walk": route, "crossing": route, "wine": fabric,
                "ocean": dark_fabric, "grate": grille}
    codes = np.zeros(256, dtype=np.uint8)
    for symbol, (name, _) in table.items():
        if isinstance(name, str) and name.startswith("surfaces/"):
            codes[ord(symbol)] = surfaces.get(name.split("/")[1], floor)
    kind = codes[ch]

    def trim(group, strokes, shadow):
        inside = kind == group
        if not inside.any():
            return
        adjacent = (kind != 0) & ~inside
        band = inside & expand(adjacent, len(strokes))
        if not band.any():
            return
        # Distance to the next material, in square native pixels. Paint
        # the actual turn so that the diagonal neighbours meet cleanly.
        for width, colour in enumerate(strokes[::-1]):
            r = len(strokes) - width
            img[band if width == 0 else inside & expand(adjacent, r), :3] = colour
        if shadow > 0:
            mask = (kind == floor) & expand(inside, shadow)
            img[mask, :3] = img[mask, :3] * 0.83

    # A cut stone edge takes its colour from the adjoining course. Stop
    # at open walls and thresholds, including where two walk codes meet.
    stone = kind == route
    if stone.any():
        neighbour = (kind != 0) & ~stone
        lip = stone & expand(neighbour, 2)
        img[lip, :3] = img[lip, :3] * 0.82
        img[stone & expand(neighbour, 1), :3] = (91, 76, 76)
    trim(grille, [(37, 42, 60), (89, 102, 117)], 1)
    trim(fabric, [(69, 38, 62), (153, 94, 87), (96, 55, 64)], 1)
    trim(dark_fabric, [(31, 32, 54), (89, 96, 117), (40, 45, 68)], 1)


def pools(img, ch, key, rng):
    """Coping with a visible return underneath it. Under grass the return
    is earth and little stones. Keep straight sections between corners.
    The mask excludes dry stones, the face of the bank and deck posts.
    """
    wet = (ch == ord("Y")) | (ch == ord("O"))
    hot = ch == ord("O")
    deck = ch == ord("p") if key == "east" else np.zeros_like(wet)
    lawn_edge = (ch == ord("s")) | (ch == ord("j")) if key == "east" else np.zeros_like(wet)
    stone = ~wet & ~lawn_edge & ~deck & (img[:, :, 3] != 0)
    verge = wet & expand(lawn_edge, 7)
    shallow = wet & expand(~wet & ~deck, 16)
    mid = wet & expand(~wet & ~deck, 31)
    y, x = np.nonzero(wet)
    # Different water on the two sides of the walk at the springs.
    deep = colours("254662 29506b 305c78 316880 377a8b 438799 5a9fa6 77b6b9 b0d5d4")
    spring = colours("265b71 2d6c83 337990 398ba1 449ca9 5bb2bb 76c6c2 94d3c7 c7e7d6")
    variation = noise(ch.shape, 19, rng)[y, x] * 0.7 + noise(ch.shape, 8, rng)[y, x] * 0.3
    tone = (
        (variation > 0.36).astype(int) + (variation > 0.68) + mid[y, x].astype(int) + shallow[y, x] * 2
    )
    img[y, x, :3] = np.where(hot[y, x, None], spring[tone], deep[tone])
    for i in rng.integers(len(y), size=len(y) // 210):
        j, u = y[i], x[i]
        tint = spring if hot[j, u] else deep
        level = min(7, tone[i] + rng.choice([1, 1, 2, 3]))
        for k in range(rng.integers(3, 10)):
            v = j - int(k > 4)
            if u + k < ch.shape[1] and wet[v, u + k]:
                img[v, u + k, :3] = tint[level]
        if level > 4:
            img[j, u, :3] = tint[8]
    # The stone curb is built just inside the non-walkable pixels. Split
    # slabs and one-pixel highlights follow the edge on all four sides.
    lip = wet & expand(stone, 5) & ~verge
    turf = verge & expand(lawn_edge, 2)
    rock = colours("403b48 564850 70605e 8d7970 af9981 cab090 dec6a0 f5deb5")
    earth = colours("453939 664a3b 8a5f43 9e754d 547439 6c973c 85ac47 9bbe5e")
    for edge, other, c, profile in [
        (lip, stone, rock, (1, 4, 5, 6, 3)),
        (turf, lawn_edge, earth, (1, 5)),
    ]:
        for k, level in enumerate(profile):
            j, u = np.nonzero(edge & expand(other, len(profile) - k))
            xx = (u // 12 + j // 15 + 6) % 7
            variant = (xx < 2).astype(int) - (xx == 5)
            if c is rock:
                groove = ((u % 12 < 1) & (other[j - 5, u] | other[j + 5, u])) | (
                    (j % 15 < 1) & (other[j, u + 5] | other[j, u - 5])
                )
                variant[groove] -= 2
            else:
                variant += rng.integers(-1, 2, len(u))
            img[j, u, :3] = c[(level + variant).clip(0, 7)]
    face = lip | turf
    bank = np.zeros_like(wet)
    for k in range(1, 6):
        part = wet & ~face & ~bank & np.roll(face, k, 0)
        j, u = np.nonzero(part)
        shade = 3 - (k >= 3) - (k >= 5) + ((u // 10) % 3 == 0).astype(int) - (u % 10 == 0)
        img[j, u, :3] = np.where(verge[j, u, None], earth[shade.clip(0, 3)], rock[shade.clip(0, 4)])
        bank |= part
    clear = wet & ~face & ~bank
    for k, tone in ((3, 5), (2, 6), (1, 7)):
        j, u = np.nonzero(clear & expand(face | bank, k))
        lev = tone - rng.integers(2, size=len(j))
        img[j, u, :3] = np.where(hot[j, u, None], spring[lev], deep[lev])
    # Low broken splashes at a wet wall, never on the paving.
    j, u = np.nonzero(clear & expand(bank, 1))
    sel = rng.random(len(j)) < 0.53
    img[j[sel], u[sel], :3] = (167, 208, 205)
    return clear


def decks(img, cells, mask):
    from dev.everlight import joinery

    # The forest jetty runs north/south. The three fishing decks and the
    # wide footbridge have east/west access regardless of aspect ratio.
    labels, _ = nd.label(cells == ord("p"))
    for sy, sx in nd.find_objects(labels):
        x, y = sx.start * T, sy.start * T
        w, h = (sx.stop - sx.start) * T, (sy.stop - sy.start) * T
        area = np.s_[y - 18 : y + h + 28, x - 14 : x + w + 14]
        canvas = Image.new("RGBA", (w + 28, h + 46))
        d = ImageDraw.Draw(canvas)
        if w < T * 3:
            for col in (14 + 6, 14 + w - 7):
                joinery.piling(d, col, h + 17, 14)
            canvas.paste(joinery.boards(w, h, x + y, width=8), (14, 18))
            for col in (14, 14 + w - 1):
                joinery.vertical(d, col, 18, h + 18)
            d.rectangle((14, h + 15, w + 13, h + 19), fill=joinery.WOOD[2], outline=joinery.WOOD[0])
        else:
            # Continue the posts into actual water, ending with a reflection.
            for col in joinery.rail_centres(17, w + 10):
                if mask[y + h + 18, x + col - 14]:
                    joinery.piling(d, int(col), h + 20, 15)
            canvas.paste(
                joinery.boards(h, w, x + y, width=8).transpose(Image.Transpose.ROTATE_90), (14, 18)
            )
            d.rectangle((14, h + 15, w + 13, h + 21), fill=joinery.WOOD[2], outline=joinery.WOOD[0])
            d.line((15, h + 16, w + 12, h + 16), fill=joinery.WOOD[5])
            joinery.horizontal(d, 17, w + 10, 22, True)
            joinery.horizontal(d, 17, w + 10, h + 22, False)
        pixels = np.asarray(canvas)
        selected = pixels[:, :, 3] > 0
        img[area][selected] = pixels[selected]
        mask[area][selected] = False


def finish(img, ch, cells, key, art_dir):
    rng = np.random.default_rng({"agri": 801, "east": 802, "west": 803}[key])
    if key == "east":
        lawn(img, ch, rng)
        stepping_stones(img, cells)
    mask = pools(img, ch, key, rng)
    if key == "east":
        decks(img, cells, mask)
    # The baker extends the dry floor underneath diagonal wall pieces.
    # Never extend the animated layer over the corresponding roof tiles.
    frame = np.isin(cells, list(map(ord, "#Wzw~")))
    mask[frame.repeat(T, axis=0).repeat(T, axis=1)] = False
    # Water shaders are driven by the same pixel grid as the finished ground.
    Image.fromarray(mask.astype("uint8") * 255).save(Path(art_dir) / f"watermask_{key}.png")
