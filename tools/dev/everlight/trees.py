"""Choppable trees, saplings and their icons for Everlight Falls (29 Nov 2026).

    python3 tools/dev/everlight/trees.py

Writes into the game:
    art/lunar/tree_duskwood.png      2 frames of 72 x 120 (3 x 5 tiles): the standing tree, then its stump
    art/lunar/tree_nightwood.png     the same for Nightfall: blue-black bark, violet-teal leaves
    art/farm/crops/duskwood_tree.png 5 frames of 48 x 72: a planted sapling growing on the farm; the last, ripe,
                                     shows amber resin beads to tap
    art/items.png                    icons 162 duskwood sapling, 163 axe, 164 steel axe (24 x 24 each)
Duskwood is a broad, low-crowned tree, not one of the forest's pines, so you can tell at a glance which trees an
axe will take. Lit from the west by the low sun: warm amber on the lit side of every leaf clump.
Straight and 45-degree edges only, every part outlined in its own darkest colour.
"""
import os, sys, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image
from creatures3 import Spr, P, R

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..'))

BARK = [(44, 22, 26), (84, 46, 38), (122, 74, 50), (162, 108, 66), (204, 150, 92)]
NBARK = [(18, 16, 30), (40, 34, 56), (62, 54, 80), (88, 78, 106), (124, 112, 140)]
# dusk leaves: deep teal-green in shadow, warming to amber where the low sun catches them
LEAF = [(18, 40, 36), (36, 78, 56), (62, 112, 62), (126, 150, 70), (224, 186, 96)]
NLEAF = [(16, 18, 44), (34, 44, 86), (52, 76, 118), (86, 116, 150), (176, 150, 220)]
WOODEND = [(70, 40, 26), (176, 128, 78), (214, 172, 110), (236, 204, 146), (252, 236, 190)]
NWOODEND = [(40, 30, 50), (120, 100, 130), (156, 140, 166), (190, 178, 196), (226, 220, 232)]
RESIN = [(80, 34, 10), (180, 92, 20), (232, 146, 40), (252, 196, 90), (255, 238, 180)]
STEEL = [(30, 34, 48), (74, 82, 102), (122, 132, 150), (172, 182, 196), (232, 238, 246)]


def octo(cx, cy, rx, ry):
    """An octagon: the 45-degree stand-in for a round clump."""
    cx2, cy2 = int(rx * 0.45), int(ry * 0.45)
    return P([(cx - cx2, cy - ry), (cx + cx2, cy - ry), (cx + rx, cy - cy2), (cx + rx, cy + cy2),
              (cx + cx2, cy + ry), (cx - cx2, cy + ry), (cx - rx, cy + cy2), (cx - rx, cy - cy2)])


def crown(s, cx, cy, size, leaf, rnd):
    """A dome of overlapping leaf clumps, back and top ones first, then leaf texture: small chevrons of leaves,
    lit amber on the west (the low sun), teal-dark on the east and under the crown."""
    clumps = []
    n = max(5, size // 2)
    for i in range(n):
        dx = rnd.uniform(-1, 1); dy = rnd.uniform(-1, 1)
        if dx * dx + dy * dy > 1:
            dx, dy = dx * .7, dy * .7
        r = int(size * rnd.uniform(0.30, 0.42))
        clumps.append((cy + int(dy * size * 0.55), cx + int(dx * size * 0.78), r))
    clumps.append((cy + int(size * .15), cx, int(size * .55)))
    clumps.sort()
    m = None
    for (y, x, r) in clumps:
        mm = s.part(leaf, octo(x, y, r, int(r * 0.82)), k=max(2, r // 2))
        m = mm if m is None else (m | mm)
    if m is None:
        return
    import numpy as np
    ys, xs = np.nonzero(m)
    top, bot = ys.min(), ys.max()
    for y in range(top + 2, bot - 1, 3):
        for x in range(xs.min() + 1, xs.max() - 1, 4):
            xx = x + ((y // 3) % 2) * 2 + rnd.randint(-1, 1)
            if not (1 <= xx < s.w - 2 and m[y, xx] and m[y + 1, xx] and m[y - 1, xx]):
                continue
            if tuple(s.a[y, xx, :3]) == leaf[0]:
                continue
            f = (y - top) / max(1, bot - top)
            west = xx < cx + rnd.randint(-4, 4)
            if f > 0.72:
                c, c2 = leaf[1], leaf[0]
            elif west and f < 0.55:
                c, c2 = leaf[3], leaf[4]
            elif west:
                c, c2 = leaf[3], leaf[2]
            else:
                c, c2 = leaf[1], leaf[2]
            s.px([(xx, y), (xx - 1, y + 1), (xx + 1, y + 1)], c)
            if rnd.random() < .5:
                s.px([(xx, y - 1)], c2)
    # a band of shade under the crown, where it hangs over the trunk
    for x in range(xs.min(), xs.max() + 1):
        col = np.nonzero(m[:, x])[0]
        if len(col):
            yb = col.max()
            for y in range(max(top, yb - 3), yb):
                if tuple(s.a[y, x, :3]) != leaf[0]:
                    s.a[y, x, :3] = leaf[1]


def tree(night=False, seed=1):
    bark, leaf, end = (NBARK, NLEAF, NWOODEND) if night else (BARK, LEAF, WOODEND)
    rnd = random.Random(seed)
    W, H = 72, 120
    full = Spr(W, H)
    cx, gy = W // 2, H - 4
    # trunk with a root flare, then two limbs up into the crown
    full.part(bark, P([(cx - 6, gy - 46), (cx + 5, gy - 46), (cx + 6, gy - 6), (cx + 10, gy), (cx - 11, gy), (cx - 7, gy - 6)]), k=3)
    full.part(bark, P([(cx - 5, gy - 40), (cx - 1, gy - 44), (cx - 14, gy - 58), (cx - 18, gy - 56)]), k=2)
    full.part(bark, P([(cx + 1, gy - 42), (cx + 5, gy - 42), (cx + 16, gy - 56), (cx + 12, gy - 58)]), k=2)
    for y in range(gy - 30, gy - 4, 6):                                 # bark grooves
        full.px([(cx - 2, y), (cx - 2, y + 1), (cx + 2, y + 3), (cx + 3, y + 4)], bark[1])
    full.px([(cx - 5, gy - 26), (cx - 5, gy - 25), (cx - 4, gy - 18)], bark[3])
    full.px([(cx + 8, gy - 1), (cx - 9, gy - 1)], bark[1])
    crown(full, cx, 54, 34, leaf, rnd)
    # the stump: the same trunk cut low, rings on top
    stump = Spr(W, H)
    stump.part(bark, P([(cx - 7, gy - 12), (cx + 6, gy - 12), (cx + 7, gy - 4), (cx + 10, gy), (cx - 11, gy), (cx - 8, gy - 4)]), k=3)
    stump.part(end, P([(cx - 6, gy - 16), (cx + 5, gy - 16), (cx + 7, gy - 13), (cx + 5, gy - 10), (cx - 6, gy - 10), (cx - 8, gy - 13)]), k=1)
    stump.px([(cx - 3, gy - 13), (cx - 2, gy - 13), (cx - 1, gy - 13), (cx, gy - 13), (cx + 1, gy - 12)], end[1])
    stump.px([(cx - 1, gy - 14)], end[4])
    sheet = Image.new('RGBA', (W * 2, H), (0, 0, 0, 0))
    sheet.alpha_composite(full.image(), (0, 0)); sheet.alpha_composite(stump.image(), (W, 0))
    return sheet


def farm_stages():
    """Five 48 x 72 frames: sapling, young, half-grown, grown, grown with resin beads (ripe)."""
    out = Image.new('RGBA', (48 * 5, 72), (0, 0, 0, 0))
    for k in range(5):
        s = Spr(48, 72)
        cx, gy = 24, 70
        rnd = random.Random(40 + min(k, 3))
        if k == 0:
            s.part(BARK, R(cx - 1, gy - 12, cx, gy), k=1)
            s.part(LEAF, octo(cx - 4, gy - 13, 4, 3), k=1); s.part(LEAF, octo(cx + 3, gy - 15, 4, 3), k=1)
        else:
            th = [0, 18, 26, 30, 30][k]; cs = [0, 9, 14, 19, 19][k]
            s.part(BARK, P([(cx - 2, gy - th), (cx + 2, gy - th), (cx + 3, gy - 2), (cx + 5, gy), (cx - 5, gy), (cx - 3, gy - 2)]), k=2)
            crown(s, cx, gy - th - cs // 2, cs, LEAF, rnd)
            if k == 4:
                for (x, y) in [(cx - 1, gy - 22), (cx + 1, gy - 15), (cx - 2, gy - 9)]:
                    s.part(RESIN, R(x, y, x + 2, y + 3), k=1)
                    s.px([(x, y)], RESIN[4])
        out.alpha_composite(s.image(), (k * 48, 0))
    return out


def icons():
    """24 x 24: a sapling in a burlap root ball, an axe, a steel axe."""
    sap = Spr(24, 24)
    sap.part([(60, 44, 28), (132, 104, 66), (170, 140, 92), (200, 172, 120), (230, 208, 160)], P([(7, 15), (17, 15), (19, 18), (16, 22), (8, 22), (5, 18)]), k=2)
    sap.part(BARK, R(11, 6, 12, 15), k=1)
    sap.part(LEAF, octo(8, 8, 4, 3), k=1); sap.part(LEAF, octo(15, 6, 4, 3), k=1); sap.part(LEAF, octo(12, 3, 3, 2), k=1)
    steel_head = Spr(24, 24)
    steel_head.part(WOODEND, P([(4, 21), (6, 21), (17, 6), (15, 4)]), k=1)
    steel_head.part(STEEL, P([(11, 5), (14, 8), (17, 7), (22, 10), (22, 1), (17, 3), (14, 2)]), k=2)
    steel_head.px([(21, 3), (21, 4), (21, 5), (21, 6), (21, 7)], (255, 255, 255))
    plain = Spr(24, 24)
    plain.part(WOODEND, P([(4, 21), (6, 21), (17, 6), (15, 4)]), k=1)
    plain.part([(40, 38, 44), (88, 86, 92), (122, 120, 124), (152, 150, 152), (196, 194, 194)], P([(11, 5), (14, 8), (17, 7), (22, 10), (22, 1), (17, 3), (14, 2)]), k=2)
    return [sap.image(), plain.image(), steel_head.image()]


if __name__ == '__main__':
    tree(False, 3).save(os.path.join(ROOT, 'art', 'lunar', 'tree_duskwood.png'))
    tree(True, 5).save(os.path.join(ROOT, 'art', 'lunar', 'tree_nightwood.png'))
    farm_stages().save(os.path.join(ROOT, 'art', 'farm', 'crops', 'duskwood_tree.png'))
    path = os.path.join(ROOT, 'art', 'items.png')
    items = Image.open(path).convert('RGBA')
    n = items.width // 24
    need = 165
    if n < need:
        grown = Image.new('RGBA', (need * 24, 24), (0, 0, 0, 0))
        grown.alpha_composite(items, (0, 0))
        items = grown
    for i, ic in zip((162, 163, 164), icons()):
        items.paste(Image.new('RGBA', (24, 24), (0, 0, 0, 0)), (i * 24, 0))
        items.alpha_composite(ic, (i * 24, 0))
    items.save(path)
    print('trees, farm stages and icons 162-164 written; items.png', items.size)
