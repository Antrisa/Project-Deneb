"""Put the sixteen concourse buildings together from their drawn parts.

Run python tools/dev/station_blocks.py from the project root after changing
artwork/station/roofs or PLANS in tools/station_layout.py. It writes
artwork/station/decks, which tools/bake_floor.py lays on the map.

The roofs folder holds the pictures exported from Aseprite. This takes their
roof plating, edge rail, equipment and annex faces, and fits them to the
rectangles of the plan. The front of each building (sign, windows and door)
is a separate picture that the game draws over the lower part of the body.
All measurements are native pixels, 24 to a tile.
"""

import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
from station_layout import BAYS, PLANS  # noqa: E402

SIZE = (768, 648)
FACE = 110  # an annex face, from the shadow under its cornice to the foot

# Equipment: (box in the roofs picture, where its top left corner goes).
# Later pieces cover earlier ones. Pipes run in under the front's parapet.
GEAR = {
    "common": [((430, 146, 530, 290), (430, 158)), ((360, 182, 426, 232), (346, 188)),
               ((290, 238, 440, 252), (290, 238))],
    "aptB": [((420, 192, 444, 276), (302, 214)), ((396, 110, 562, 194), (230, 134)),
             ((546, 196, 684, 256), (410, 160))],
    "aptA": [((394, 172, 414, 296), (372, 176)), ((300, 208, 384, 242), (345, 206)),
             ((104, 104, 208, 164), (222, 114)), ((240, 130, 396, 204), (384, 110)),
             ((113, 188, 236, 244), (222, 190)), ((434, 194, 546, 246), (430, 194))],
    "mess": [((252, 196, 274, 280), (262, 212)), ((250, 232, 462, 248), (260, 240)),
             ((220, 139, 318, 200), (230, 156)), ((334, 182, 394, 228), (372, 176))],
    "library": [((213, 204, 372, 240), (220, 208)), ((396, 196, 530, 242), (410, 202)),
                ((313, 134, 461, 212), (310, 180)), ((112, 248, 196, 296), (112, 250))],
    "weaver": [((250, 214, 270, 274), (258, 222)), ((268, 226, 496, 244), (276, 234)),
               ((208, 148, 308, 214), (218, 158)), ((352, 184, 480, 226), (360, 176)),
               ((498, 212, 540, 256), (504, 188))],
    "bram": [((510, 302, 604, 390), (478, 326)), ((444, 178, 624, 306), (414, 202))],
    "aptDoc": [((280, 144, 302, 276), (256, 178)), ((304, 164, 514, 232), (304, 184)),
               ((252, 72, 400, 146), (228, 108)), ((252, 2, 322, 58), (440, 114))],
    "aptSec": [((216, 230, 544, 248), (216, 234)), ((224, 202, 288, 246), (232, 226)),
               ((354, 206, 428, 254), (470, 226))],
    "bar": [((250, 340, 272, 422), (252, 344)), ((170, 248, 358, 343), (170, 252))],
    "furn": [((308, 188, 328, 306), (306, 212)), ((230, 228, 492, 248), (230, 236)),
             ((240, 130, 360, 190), (240, 158)), ((390, 180, 476, 232), (430, 172))],
    "armoury": [((392, 146, 412, 284), (392, 188)), ((234, 168, 548, 198), (228, 208)),
                ((236, 130, 290, 186), (230, 170)), ((494, 130, 546, 186), (488, 170)),
                ((290, 88, 430, 148), (314, 132))],
    "fab": [((174, 156, 392, 248), (222, 180)), ((390, 174, 489, 236), (438, 198))],
    "aptMoog": [((280, 236, 522, 244), (276, 220)), ((248, 226, 280, 254), (244, 208)),
                ((442, 196, 510, 246), (462, 186)), ((290, 154, 426, 224), (306, 180))],
    "aptEmpty": [((328, 174, 348, 316), (370, 214)), ((166, 230, 434, 250), (236, 236)),
                 ((262, 116, 360, 174), (304, 158)), ((190, 184, 258, 230), (222, 176)),
                 ((396, 166, 470, 230), (442, 164))],
    "medbay": [((380, 230, 474, 248), (330, 208)), ((298, 168, 396, 230), (232, 182)),
               ((468, 118, 596, 190), (420, 180))],
}
# Annex faces keep their place. The two side-door shops show a window
# to the south instead: pieces across the foot of the body, left to right,
# as (picture, left, right, foot).
ANNEX = {
    "common": (564, 612), "mess": (156, 204), "library": (108, 204), "aptSec": (132, 204),
    "armoury": (564, 612), "aptMoog": (564, 612), "aptEmpty": (156, 204),
}
WINDOWS = {
    "bram": [("bram", 396, 420, 576), ("bram", 420, 588, 600), ("bram", 588, 612, 576)],
    "bar": [("bar", 180, 204, 600), ("aptMoog", 564, 612, 408), ("bar", 204, 324, 648),
            ("bar", 324, 348, 600)],
}
# Where to lift the rail's corner bolt, when the first one drawn is a scrap.
CORNER = {"common": (420, 120), "mess": (204, 120)}


def load(key):
    with Image.open(ROOT / f"artwork/station/roofs/{key}.png") as im:
        assert im.size == SIZE, key
        return np.array(im.convert("RGBA"))


def plating(a):
    """The 48 x 24 roof plates with nothing standing on them, plain and light."""
    plates = {}
    for y in range(24, 624, 24):
        for x in range(12, 700, 48):
            b = a[y : y + 24, x : x + 48]
            if (b[..., 3] < 255).any():
                continue
            ink, count = np.unique(b.reshape(-1, 4), axis=0, return_counts=True)
            if count.max() > 850 and len(ink) <= 8:
                plates.setdefault(tuple(ink[count.argmax()]), []).append(b)
    order = sorted(plates, key=lambda c: -len(plates[c]))
    tone = {c: sum(map(int, c[:3])) for c in order}
    order = [c for c in order if tone[c] >= tone[order[0]]]
    return plates[order[0]], [b for c in order[1:] for b in plates[c]], order


def lift(a, box, roof, fill):
    """One piece of equipment, with the roof around it cleared."""
    from scipy import ndimage

    l, t, r, b = box
    cut = a[t:b, l:r].copy()

    def inked(colours):
        return np.any([(cut == np.array(ink)).all(-1) for ink in colours], axis=0)

    solid = (cut[..., 3] > 0) & ~inked(roof)
    label, n = ndimage.label(solid, np.ones((3, 3)))
    for i in range(1, n + 1):  # rivets and scratches of the old plates
        if (label == i).sum() < 40:
            solid[label == i] = False
    # The seams between plates share their ink with the outlines, so an
    # outline is any such line that touches the drawing.
    lines = (cut[..., 3] > 0) & ~inked(fill)
    solid |= ndimage.binary_dilation(solid, np.ones((3, 3)), 2) & lines
    solid |= ndimage.binary_closing(np.pad(solid, 4), np.ones((3, 3)), 2)[4:-4, 4:-4]
    solid = ndimage.binary_fill_holes(solid)
    cut[~solid, 3] = 0
    return cut


def lay(out, cut, x, y):
    h, w = cut.shape[:2]
    view = out[y : y + h, x : x + w]
    on = cut[..., 3] > 0
    view[on] = cut[on]


def rail(a, key):
    """Corner bolts, the straight rail, its lamps and the two side rails."""
    if key in CORNER:
        x, y = CORNER[key]
    else:
        y = int(np.nonzero(a[..., 3].any(1))[0][0])
        x = int(np.nonzero(a[y, :, 3])[0][0])
    r = x
    while a[y, r, 3]:
        r += 1
    top = a[y : y + 7, x:r]
    cols = [top[:, i].tobytes() for i in range(9, r - x - 9)]
    usual = max(set(cols), key=cols.count)
    at = 9 + cols.index(usual)
    lamp, i = None, 0
    while i < len(cols):
        j = i
        while j < len(cols) and cols[j] != usual:
            j += 1
        if 16 <= j - i <= 26:
            lamp = top[:, 9 + i : 9 + j].copy()
            break
        i = j + 1
    return {
        "left": a[y : y + 9, x : x + 9].copy(), "right": a[y : y + 9, r - 9 : r].copy(),
        "top": top[:, at].copy(), "lamp": lamp,
        "west": a[y + 12, x : x + 7].copy(), "east": a[y + 12, r - 7 : r].copy(),
    }


def shell(out, box, plates, edge, rng, sides="WE"):
    l, t, r, b = box
    plain, light, _ = plates
    for y in range(t, b, 24):
        for x in range(l, r, 48):
            stock = light if light and rng.random() < 0.09 else plain
            w = min(48, r - x)
            out[y : y + 24, x : x + w] = rng.choice(stock)[:, :w]
    out[t : t + 7, l:r] = edge["top"][:, None]
    if edge["lamp"] is not None:
        w = edge["lamp"].shape[1]
        for x in range(l + 38, r - w - 20, 144):
            out[t : t + 7, x : x + w] = edge["lamp"]
    if "W" in sides:
        out[t : b, l : l + 7] = edge["west"]
        out[t : t + 9, l : l + 9] = edge["left"]
    if "E" in sides:
        out[t : b, r - 7 : r] = edge["east"]
        out[t : t + 9, r - 9 : r] = edge["right"]


def build(key):
    a = load(key)
    rng = random.Random(key)
    plates = plating(a)
    if key == "bar":  # its board leaves few bare plates; the Moogli house has the same roof
        plates = plating(load("aptMoog"))
    roof = {tuple(c) for b in plates[0] + plates[1] for c in np.unique(b.reshape(-1, 4), axis=0)}
    edge = rail(a, key)
    out = np.zeros((SIZE[1], SIZE[0], 4), np.uint8)
    bx, by, _ = BAYS[key]

    def pixels(box):
        l, t, r, b = box
        # the cap leans over one more tile at the back
        return ((l - bx) * 24 + 372, (t - by - 1) * 24 + 432, (r + 1 - bx) * 24 + 372, (b + 1 - by) * 24 + 432)

    body = pixels(PLANS[key][0])
    shell(out, body, plates, edge, rng)
    if key in ANNEX:
        l, t, r, b = pixels(PLANS[key][1])
        assert (l, r, b) == (*ANNEX[key], 408), key
        shell(out, (l, t, r, b), plates, edge, rng, "W" if l < body[0] else "E")
        out[b - FACE : b, l:r] = a[b - FACE : b, l:r]
    x = body[0]
    for name, l, r, foot in WINDOWS.get(key, []):
        src = a if name == key else load(name)
        out[body[3] - FACE : body[3], x : x + r - l] = src[foot - FACE : foot, l:r]
        x += r - l
    assert not WINDOWS.get(key) or x == body[2], key
    shape = out[..., 3].copy()
    for box, (x, y) in GEAR[key]:
        lay(out, lift(a, box, roof, plates[2]), x, y)
    assert (out[..., 3] == shape).all(), f"equipment hangs over the edge of {key}"
    return Image.fromarray(out)


# The two Agri homes: narrower fronts, with a roof cut from the flats' plates.
COTTAGE = {
    "aptB": [((396, 110, 562, 194), (13, 16)), ((546, 196, 684, 256), (27, 110))],
    "aptA": [((240, 130, 396, 204), (18, 18)), ((113, 188, 236, 244), (34, 106))],
}


def cottage(key, width, height):
    a = load(key)
    plates = plating(a)
    roof = {tuple(c) for b in plates[0] + plates[1] for c in np.unique(b.reshape(-1, 4), axis=0)}
    out = np.zeros((height, width, 4), np.uint8)
    shell(out, (0, 0, width, height), plates, rail(a, key), random.Random(key))
    for box, (x, y) in COTTAGE[key]:
        lay(out, lift(a, box, roof, plates[2]), x, y)
    return Image.fromarray(out)


if __name__ == "__main__":
    for name in BAYS:
        build(name).save(ROOT / f"artwork/station/decks/{name}.png")
    print(len(BAYS), "buildings")
