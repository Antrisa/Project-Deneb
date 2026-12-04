"""The Warden's Hollow (3 Dec): Zachary, "the warden crystal should be its own map sector". A flat-colour plan in
the same palette as Nightfall's (grid.py SECT 'warden'), drawn in code: 44 x 32 tiles at 10 plan pixels a tile.

    forest all round; a night-ground clearing; the Warden's stone dais in the middle with the crystal on it; a trail
    from the south edge (the way back to Nightfall's clearing) up to the dais; two dark hollows either side.

    python3 tools/dev/everlight/plan_warden.py      (writes plans/Warden_Hollow.png), then sec_warden.py
"""
import os
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
TS, W, H = 10, 44, 32
FOREST, NIGHT, STONE, PATH, HOLLOW = (51, 69, 63), (115, 126, 119), (150, 144, 141), (203, 181, 159), (65, 78, 80)


def octagon(d, x0, y0, x1, y1, cut, col):
    """Tiles x0..x1, y0..y1 with 45-degree corners cut `cut` tiles in (no circles: Zachary's rule)."""
    a, b, c, e = x0 * TS, y0 * TS, (x1 + 1) * TS, (y1 + 1) * TS
    k = cut * TS
    d.polygon([(a + k, b), (c - k, b), (c, b + k), (c, e - k), (c - k, e), (a + k, e), (a, e - k), (a, b + k)], fill=col)


im = Image.new('RGB', (W * TS, H * TS), FOREST)
d = ImageDraw.Draw(im)
octagon(d, 5, 3, 38, 27, 6, NIGHT)               # the clearing
octagon(d, 7, 14, 12, 21, 2, HOLLOW)             # the west hollow
octagon(d, 31, 13, 36, 20, 2, HOLLOW)            # the east hollow
octagon(d, 15, 5, 29, 17, 4, STONE)              # the Warden's dais
d.rectangle([21 * TS, 17 * TS, 23 * TS - 1, H * TS - 1], fill=PATH)       # the trail in from the south edge
d.polygon([(21 * TS, 22 * TS), (21 * TS, 24 * TS), (14 * TS, 24 * TS), (12 * TS, 22 * TS)], fill=PATH)   # to the west hollow's rim
d.polygon([(23 * TS, 21 * TS), (23 * TS, 23 * TS), (30 * TS, 23 * TS), (32 * TS, 21 * TS)], fill=PATH)   # and the east's
im.save(os.path.join(HERE, 'plans', 'Warden_Hollow.png'))
print('plans/Warden_Hollow.png', im.size)
