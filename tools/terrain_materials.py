"""Original 24 px ground materials for Echo Landing, generated from the map plan.

The field is continuous across the whole area. All offsets, facets and small
clusters use a private, reproducible seed. Coordinates are native art pixels,
before warm_shift and the game's area tint. No art files are inputs.
"""
import numpy as np
from scipy import ndimage as nd


def _ramp(hexes):
    return np.array([list(bytes.fromhex(s)) for s in hexes.split()], dtype=np.uint8)


# Dark crevice, shade, three ground values, high edge, chip and glint.
EARTH = _ramp("5d3838 754639 7f4d3e 8b5542 965f4a a36e50 b5805d d99965")
BEDROCK = {
    "rock": _ramp("472e38 623d3b 7c5045 91604e a37054 b48360 cb996c edbf84"),
    "lush": _ramp("22333a 304c41 3b604b 4a7253 5d8356 76975c 93b26a bdd889"),
    "steam": _ramp("352f4b 524863 655c77 756d86 837d94 918da1 a6a6b2 d9d0cb"),
    "tunnels": _ramp("462f3b 613d44 774f51 865c56 986859 b07963 c99371 e4b880"),
    "lake": _ramp("20253c 263955 2c4763 32556c 40657c 54798b 6a99a2 9ac6bf"),
    "shore": _ramp("1c2637 33364d 40475b 4c5367 5e6174 747488 85949f b3c4c7"),
    "crash_site": _ramp("302336 443247 593d49 694c51 7a5859 936865 b48a76 e7b190"),
}


def _seed(key):
    return sum((i + 1) * ord(c) for i, c in enumerate(key)) * 271


def _field(shape, rng, pitch):
    """Soft, slightly foreshortened clusters. The last layer breaks the curves."""
    h, w = shape
    a = rng.random((max(2, int(h * 1.3 / pitch)), max(2, w // pitch)), dtype=np.float32)
    return nd.zoom(a, (h / len(a), w / a.shape[1]), order=1)


def _scatter(field, rng, tones, count, shapes, mask=None):
    """Stamp small, hand-clustered marks. Dots in the pattern leave the ground alone."""
    h, w = field.shape[:2]
    for y, x in zip(rng.integers(6, h - 7, count), rng.integers(6, w - 11, count)):
        if mask is not None and not mask[y, x]:
            continue
        rows = shapes[rng.integers(len(shapes))]
        for j, row in enumerate(rows):
            for i, n in enumerate(row):
                if n != ".":
                    field[y + j, x + i] = tones[int(n)]


GRIT = [
    ("52..", "11.."), ("64", ".1"), ("5664", "3221", ".11."),
    ("..5.", "5345", "..12"), ("23",), ("235",), ("54", "...5"),
]
CHIPS = [
    (".6665.", "755543", ".3321.", "..11.."), ("..665.", ".65453", "643321", ".1111."),
    ("..66", ".554", "5432", ".111"), (".77..", "65552", ".3321", "..11."),
]


def loam(shape, key):
    """Loose earth. Keep all large clods and strong lines for the actual furrows."""
    rng = np.random.default_rng(_seed(key))
    damp = _field(shape, rng, 73) * .6 + _field(shape, rng, 23) * .26 + _field(shape, rng, 7) * .14
    grit = _field(shape, rng, 3)
    value = 2 + (damp > .34).astype(np.int8) + (damp > .66)
    value += (grit > .89) - (grit < .09).astype(np.int8)
    out = EARTH[value]
    area = shape[0] * shape[1]
    _scatter(out, rng, EARTH, area // 210, GRIT)
    _scatter(out, rng, EARTH, area // 1570, [
        (".54.", "4221", ".1..", "......53"),
        ("41...4", "....221", "..5...."),
        ("...41", "551....", "21...52"),
        ("..54", ".431", "31..", ".....4"),
    ])
    return out


def _plates(shape, rng):
    """Slightly tilted shale plates, fractured at different scales. Return a
    local id so joins stop at the exposed edge of the stone."""
    h, w = shape
    lattice = np.zeros((int(h * 1.40) + 16, w + 16), dtype=np.int32)
    n = h * w // 860
    ay, ax = (rng.integers(size, size=n) for size in lattice.shape)
    lattice[ay, ax] = np.arange(1, n + 1)
    nearest = nd.distance_transform_edt(lattice == 0, return_distances=False, return_indices=True)
    ids = lattice[nearest[0], nearest[1]]
    y = (np.arange(h) * 1.40).astype(int)[:, None] + 2
    x = np.arange(w)[None, :] + 2
    dy = _field(shape, rng, 17) * 8 + _field(shape, rng, 5) * 3
    dx = _field(shape, rng, 23) * 8 + _field(shape, rng, 7) * 3
    return ids[y + dy.astype(int), x + dx.astype(int)]


def _band(key):
    if key.startswith("cav_"):
        return "steam" if key == "cav_45" else key.split("_")[2]
    return "rock" if key == "mine" else key


def stone(shape, key, shore=False):
    """A continuous stone bed, including the narrow slivers beside pits.
    Keep the larger, high-contrast silhouettes for mineable nodes and actors."""
    band = "shore" if shore else _band(key)
    tones = BEDROCK[band]
    rng = np.random.default_rng(_seed(key) + (177 if shore else 0))
    area = shape[0] * shape[1]
    exposure = _field(shape, rng, 93) * .6 + _field(shape, rng, 37) * .28 + _field(shape, rng, 9) * .12
    fine = _field(shape, rng, 6)
    stain = _field(shape, rng, 38) * .72 + _field(shape, rng, 12) * .20 + fine * .08
    value = np.full(shape, 3, np.int8)
    value[stain < .31] = 2
    value[stain > .73] = 4
    if not shore:
        cells = _plates(shape, rng)
        plate = exposure > .49
        value[plate] = (2 + cells[plate] % 3)
        value[(exposure > .58) & (fine > .82)] += 1
        cut = ((cells != np.roll(cells, 1, axis=0)) | (cells != np.roll(cells, 1, axis=1))) & plate
        upper = np.roll(cut, 1, 0) | np.roll(cut, 1, 1)
        value[upper & plate] += 1
        value[cut] = np.where(exposure[cut] > .62, 1, 2)
        value[cut & (fine < .26)] = 0
    out = tones[value]
    _scatter(out, rng, tones, area // (70 if shore else 180), GRIT)
    _scatter(out, rng, tones, area // (164 if shore else 510), CHIPS, exposure > .57)
    if band == "lush":
        _moss(out, rng, exposure, stain, fine)
    elif band == "steam":
        _mineral(out, rng, stain, exposure, fine)
    elif band in ("rock", "tunnels", "crash_site"):
        _scree(out, rng, tones, exposure, stain, fine)
    elif band == "shore":
        _shore(out, rng, exposure, stain)
    return out


def _moss(out, rng, exposure, stain, fine):
    green = _ramp("193739 254832 446f39 629341 8db84d b5d770 75dec0 d7ffdd")
    moss = stain + fine * .14
    out[moss > .68] = green[2]
    out[moss > .76] = green[3]
    out[moss > .86] = green[4]
    edge = (moss > .70) & (np.roll(moss, 1, 0) < .70)
    out[edge] = green[4]
    count = moss.size
    _scatter(out, rng, green, count // 62, [
        ("5..4.", "24.3.", ".323.", "..1.."),
        ("..44.", ".43..", ".2.43", "121.."),
        ("43...5", ".2.43.", "..21.."),
        ("...5", "43.3", ".321", "..1."),
    ], moss > .61)
    _scatter(out, rng, green, count // 405, [
        (".76..", "666..", ".2..7", ".2.66", "10120"),
        ("..76.", ".6766", "....1", "..31.", ".010."),
    ], (exposure < .54) & (stain > .54))
    _scatter(out, rng, green, count // 460, FRONDS, moss > .72)


def _mineral(out, rng, stain, exposure, fine):
    cold = _ramp("454363 555375 566581 62809a 7e9bab 95bdc3 b9cccc fae4c4")
    damp = stain + .08 * fine - .11 * exposure
    out[damp < .29] = cold[2]
    out[damp < .22] = cold[3]
    lip = (damp < .26) & (np.roll(damp, -1, 0) >= .26)
    out[lip] = cold[5]
    out[(stain > .76) & (fine > .42)] = cold[5]
    _scatter(out, rng, cold, damp.size // 225, [
        ("4556665",), ("46..5",), ("5445", "...6"), ("67755",),
    ], damp < .27)


# Larger shapes stay in small groups at the damp or broken edges of a patch.
FRONDS = [
    ("....5....", "....44..5", "54..43.43", "432.32.32", ".4313232.", "..21221.4", "....0102."),
    ("......45..", ".5..443...", ".44332..45", "..4331443.", ".4.22112..", "..301000.."),
    ("...45....", "..433..54", "5432..432", ".431.332.", "..12322..", ".21010..."),
]


def _scree(out, rng, tones, exposure, stain, fine):
    broken = (stain > .59) & (exposure > .55)
    out[broken & (fine > .84)] = tones[5]
    _scatter(out, rng, tones, broken.size // 270, [
        ("..6654....", ".655542..5", "5443321.34", ".32211..11", "..1100...."),
        ("...655...", "..555444.", ".43333321", "3442111..", "11.....42"),
        (".65..5...", "542....63", ".1...3442", "...2..211"),
    ], broken)


def _shore(out, rng, exposure, stain):
    shore = _ramp("163444 1f5359 2d7272 398786 49a999 86c2ad 89d5e2 d6efde")
    _scatter(out, rng, shore, stain.size // 250, FRONDS, (exposure > .61) & (stain < .52))
    _scatter(out, rng, shore, stain.size // 280, [
        ("..5.", ".474..6", ".23..45", "110.21."),
        ("...65", ".365...6", "213..36.", "..1121."),
    ], (exposure > .63) & (stain < .54))


def weather(mask, amplitude):
    """Break the straight edge of a polygon by a few art pixels. Keep the
    centres of the game tiles and the intended side of each landing."""
    rng = np.random.default_rng(229)
    offsets = []
    y, x = np.ogrid[:mask.shape[0], :mask.shape[1]]
    # Leave the centre of each tile intact even where the original
    # diagonal passes exactly through a fishing spot.
    distance = np.maximum(abs(y % 24 - 12), abs(x % 24 - 12))
    feather = np.clip((distance - 3) * .2, 0, 1)
    for _ in range(2):
        ripple = .64 * _field(mask.shape, rng, 27) + .36 * _field(mask.shape, rng, 8)
        offsets.append(np.rint((ripple - .5) * (2 * amplitude) * feather).astype(np.int16))
    return mask[np.clip(y + offsets[0], 0, mask.shape[0] - 1),
                np.clip(x + offsets[1], 0, mask.shape[1] - 1)]


# The top of each shelf is darker than the path. The bands use the same
# upper-left light direction, with a different stone and weathering.
CROWN = {
    "rock": _ramp("271c27 382230 4b2b2e 633832 784335 945740 b16f4c d9975c"),
    "lush": _ramp("151b2c 202635 203a3b 2a5142 3b6b40 598744 82ac50 b0cc6a"),
    "steam": _ramp("171a31 252540 2d3654 364767 476583 5d8194 86a8b5 c1c3c6"),
    "lake": _ramp("13192c 1e203b 21324c 243e64 2b5575 407688 609ca3 b3d4cd"),
}


def ledge(shape, key):
    """A layer of chipped slabs. The artwork is independent of the foreground
    cut, so both halves of an overhang have exactly the same veins."""
    band = _band(key)
    rng = np.random.default_rng(_seed(key) + 101)
    palette = CROWN.get(band, CROWN["rock"])
    cells = _plates(shape, rng)
    broad = _field(shape, rng, 76)
    fine = _field(shape, rng, 7)
    top = cells != np.roll(cells, 1, 0)
    left = cells != np.roll(cells, 1, 1)
    seam = top | left
    # Stepped facets inside the cracks. The bright edge is deliberately
    # intermittent and shorter than the cooler south face.
    light = np.roll(top, 1, 0) | np.roll(left, 1, 1)
    low = np.roll(seam, -1, 0) | np.roll(seam, -1, 1) | np.roll(top, -2, 0)
    v = np.where(cells % 7 < 3, 3, 2).astype(np.int8)
    v += (broad > .67) & (fine > .28)
    v[(broad < .27) & (fine < .55)] = 1
    v[low] = 1
    v[light & (fine > .25)] += 1
    v[light & (broad > .48) & (fine > .60)] += 1
    v[seam] = 0
    result = palette[v]
    # Broken coloured deposits gather around a few cracks at a time.
    wet = _field(shape, rng, 16) * .40 + broad * .42 + .18 * fine
    if band == "lush":
        result[wet > .59] = palette[3]
        result[wet > .68] = palette[4]
        result[(wet > .72) & (fine > .50)] = palette[5]
        _scatter(result, rng, palette, cells.size // 140, FRONDS, wet > .64)
    else:
        result[(wet > .71) & light] = palette[5]
        _scatter(result, rng, palette, cells.size // 450, GRIT, wet > .47)
    return result.astype(np.float32) / 255.0


def court(img, ch, tile):
    """Inlaid markings in the recreation mat. The baskets are at x=47
    and x=66, standing half a tile south of the axis of the court.
    """
    y,x = np.nonzero(ch == ord("k"))
    if not len(y):
        return
    u = abs(x+.5-56.5*tile)
    v = abs(y+.5-77.5*tile)
    # Leave the clipped corners of the blue mat clear. Keep the weave
    # and the joints visible right through the bleached paint.
    end = 9.5*tile
    d = end-u
    radius = np.hypot(u,v)
    arc = np.hypot(d,v)
    lane = np.hypot(d-86,v)
    inside = (d>=0) & (v<=116)
    border = inside & ((d<2) | (v>=114))
    halfway = inside & ((u<1) | (abs(radius-38)<1.2))
    box = (v<43) & (d<=87)
    markings = box & ((v>=41) | (d>85))
    markings |= (abs(lane-32)<1.08) & ((d>=86) | ((v+2*d).astype(int)%12<6))
    markings |= (abs(arc-127)<1.12) & (d>=70)
    markings |= (abs(v-106)<1.0) & (d<71)
    marks = inside & (border | halfway | markings)
    weave = _field((13*tile,23*tile), np.random.default_rng(63), 5)
    wear = weave[(y-71*tile) % weave.shape[0], (x-45*tile) % weave.shape[1]]
    colour = img[y,x,:3].astype(np.float32)
    tint = inside & (box | (radius<37))
    colour[tint] = colour[tint]*[.81,.78,.85] + [5,0,11]
    strength = (.33+.32*wear[marks])[:,None]
    colour[marks] += (np.array([215,232,209])-colour[marks])*strength
    img[y,x,:3] = np.clip(colour, 0, 255).astype(np.uint8)
