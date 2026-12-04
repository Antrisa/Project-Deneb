"""The gloak (4 Dec 2026): Zachary, "add dark oak trees or some pun name with that nice blue-purple hue, would make
some nice furniture or decorations". The gloam oak, "gloak" to the villagers: a broad oak of the night side with
blue-violet leaves and dusky purple bark. It grows in Nightfall's deep sectors (tools/everlight.py TREES); its wood
is gloak wood, and Corvin's plans turn it into a furniture set.

    python3 tools/dev/everlight/gloak.py

Writes:
    art/lunar/tree_gloak.png        2 frames of 96 x 150: the tree, then its stump (as trees2.py does)
    art/lunar/gloak_<piece>.png     the furniture, on the 24-pixel prop grid, standing on its bottom edge
    icons 341-348 in art/items.png  gloak wood, then the pieces (ids in scripts/item_data.gd)
    out/gloak.png                   a preview
Drawn like Corvin's goods (corvin_goods.py): straight and 45-degree edges, lit from the west, each part outlined in
its own darkest colour.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image
from creatures3 import Spr, P, R
import interiors as I
import leafy as LF
from buildings2 import tex, pat_flat, pat_planks, pat_boards, GLASS
import corvin_goods as CG

ROOT = I.ROOT
HERE = os.path.dirname(os.path.abspath(__file__))
FIRST_ICON = 341
W, H = 96, 150

# the tree: indigo to lavender leaves with a lilac rim, dusky purple bark
LEAF = [(10, 6, 26), (24, 14, 54), (46, 28, 98), (72, 48, 142), (106, 80, 186), (158, 130, 228), (234, 188, 255)]
BARK = [(14, 10, 24), (32, 22, 46), (54, 38, 72), (78, 58, 100), (106, 86, 132), (142, 122, 170)]
# the wood: blue-violet planks
GLOAK = [(26, 18, 48), (48, 34, 86), (72, 54, 120), (104, 82, 158), (144, 120, 198)]
GLOAK_D = [(16, 10, 32), (32, 22, 58), (50, 36, 86), (72, 54, 114), (98, 78, 144)]
MOONQUILT = [(28, 32, 66), (56, 66, 116), (92, 106, 166), (138, 152, 208), (200, 210, 244)]
SILVER = [(60, 64, 84), (118, 124, 150), (168, 174, 198), (210, 214, 232), (246, 248, 255)]
VIOLET = CG.VIOLET
MOSS = CG.MOSS


def tree():
    full = LF.oak(W, H, LEAF, BARK, 11)
    st = LF.stump(W, H, BARK, 11, True)
    sheet = Image.new('RGBA', (W * 2, H), (0, 0, 0, 0))
    sheet.alpha_composite(full, (0, 0)); sheet.alpha_composite(st, (W, 0))
    return sheet


def wood_icon():
    """Three gloak logs, stacked, their cut ends showing violet rings."""
    s = Spr(24, 24)
    for (x, y) in ((2, 12), (12, 12), (7, 4)):
        tex(s, BARK, R(x, y, x + 9, y + 8), pat_flat(2), k=2)
        tex(s, GLOAK, P([(x + 3, y + 1), (x + 6, y + 1), (x + 8, y + 3), (x + 8, y + 5), (x + 6, y + 7),
                         (x + 3, y + 7), (x + 1, y + 5), (x + 1, y + 3)]), pat_flat(3), k=1)
        s.px([(x + 4, y + 4), (x + 5, y + 4)], GLOAK[0])
        s.px([(x + 3, y + 2)], GLOAK[4])
    return s.image()


def table():
    s = Spr(48, 36)
    tex(s, GLOAK, R(2, 4, 45, 20), pat_planks(4), k=2)
    tex(s, GLOAK, R(2, 21, 45, 25), pat_flat(1), k=1)
    for lx in (4, 40):
        tex(s, GLOAK_D, R(lx, 25, lx + 3, 35), pat_flat(2), k=1)
    tex(s, SILVER, R(17, 3, 30, 22), pat_flat(3), k=1)               # a silver runner
    tex(s, GLASS, R(21, 6, 26, 14), pat_flat(3), k=1)                # a vase of lilac sprigs on it
    s.px([(21, 4), (23, 3), (25, 4), (22, 5), (24, 5)], LEAF[5]); s.px([(23, 2)], LEAF[6])
    return s.image()


def chair():
    s = Spr(20, 36)
    tex(s, GLOAK, R(3, 2, 16, 15), pat_boards(4), k=1)              # back (faces down)
    tex(s, GLOAK_D, P([(9, 5), (10, 5), (13, 8), (10, 11), (9, 11), (6, 8)]), pat_flat(1), k=1)   # carved diamond
    tex(s, GLOAK, R(3, 16, 16, 22), pat_planks(3), k=1)              # seat
    for lx in (3, 14):
        tex(s, GLOAK_D, R(lx, 23, lx + 2, 35), pat_flat(2), k=1)
    return s.image()


def bed():
    """The cabin bed in gloak, with a moon-blue quilt (art 44 x 66, the head at the top)."""
    old = I.WOOD, I.DARKWOOD
    I.WOOD, I.DARKWOOD = GLOAK, GLOAK_D
    try:
        b, covers = I.bed_cabin(MOONQUILT)
    finally:
        I.WOOD, I.DARKWOOD = old
    out = b.copy()
    out.alpha_composite(covers)
    return out


def bookcase():
    old = I.WOOD, I.DARKWOOD
    I.WOOD, I.DARKWOOD = GLOAK, GLOAK_D
    try:
        s = I.shelf(48, 68, 'books', 7)
    finally:
        I.WOOD, I.DARKWOOD = old
    tex(s, GLOAK, R(0, 0, 47, 4), pat_flat(3), k=1)                  # a crown along the top
    return s.image()


def nightstand():
    s = Spr(22, 40)
    tex(s, GLOAK, R(2, 18, 19, 36), pat_boards(5), k=2)              # the cabinet
    tex(s, GLOAK, R(1, 16, 20, 19), pat_flat(3), k=1)               # its top
    s.rect(9, 22, 12, 23, SILVER[3])                                # drawer pull
    s.rect(3, 26, 18, 26, GLOAK[0])
    tex(s, GLOAK_D, R(3, 36, 5, 39), pat_flat(2), k=1); tex(s, GLOAK_D, R(16, 36, 18, 39), pat_flat(2), k=1)
    tex(s, GLOAK_D, R(9, 8, 12, 16), pat_flat(2), k=1)              # a little lamp on it
    tex(s, VIOLET, P([(5, 2), (16, 2), (18, 8), (3, 8)]), pat_flat(3), k=1)
    s.px([(8, 4), (9, 4), (10, 5)], VIOLET[4])
    return s.image()


def floor_lamp():
    s = Spr(20, 52)
    tex(s, GLOAK, R(4, 46, 15, 51), pat_flat(2), k=1)               # foot
    tex(s, GLOAK_D, R(8, 16, 11, 46), pat_flat(2), k=1)             # post
    tex(s, VIOLET, P([(3, 4), (16, 4), (19, 15), (0, 15)]), pat_flat(3), k=2)   # the violet shade
    tex(s, GLOAK, R(4, 1, 15, 4), pat_flat(3), k=1)
    for x in (5, 9, 13):
        s.rect(x, 6, x, 14, VIOLET[4] if x == 5 else VIOLET[3])
    return s.image()


def planter():
    """A planter box of gloak planks with a young gloak in it."""
    s = Spr(26, 44)
    tex(s, GLOAK, R(2, 30, 23, 43), pat_planks(4), k=2)
    tex(s, GLOAK, R(1, 28, 24, 31), pat_flat(3), k=1)
    tex(s, BARK, R(12, 18, 14, 29), pat_flat(2), k=1)
    sap = LF.bush(22, 20, LEAF, 5)
    out = s.image()
    out.alpha_composite(sap, (13 - sap.width // 2, 22 - sap.height + 2))
    return out


PIECES = [('gloak_table', table), ('gloak_chair', chair), ('gloak_bed', bed), ('gloak_bookcase', bookcase),
          ('gloak_nightstand', nightstand), ('gloak_lamp', floor_lamp), ('gloak_planter', planter)]


def main():
    out_art = os.path.join(ROOT, 'art', 'lunar')
    tree().save(os.path.join(out_art, 'tree_gloak.png'))
    imgs = []
    for art, fn in PIECES:
        im = fn()
        im.save(os.path.join(out_art, art + '.png'))
        imgs.append(im)
    icons = [wood_icon()] + [CG.icon_of(im) for im in imgs]
    path = os.path.join(ROOT, 'art', 'items.png')
    items = Image.open(path).convert('RGBA')
    need = FIRST_ICON + len(icons)
    if items.width // 24 < need:
        grown = Image.new('RGBA', (need * 24, 24), (0, 0, 0, 0))
        grown.alpha_composite(items, (0, 0))
        items = grown
    for i, ic in enumerate(icons):
        items.paste(Image.new('RGBA', (24, 24), (0, 0, 0, 0)), ((FIRST_ICON + i) * 24, 0))
        items.alpha_composite(ic, ((FIRST_ICON + i) * 24, 0))
    items.save(path)
    t = tree()
    pv = Image.new('RGBA', (t.width + 16 + sum(im.width + 8 for im in imgs), 190), (48, 44, 66, 255))
    pv.alpha_composite(t, (8, 8))
    x = t.width + 16
    for im in imgs:
        pv.alpha_composite(im, (x, 150 - im.height))
        x += im.width + 8
    for i, ic in enumerate(icons):
        pv.alpha_composite(ic, (8 + i * 28, 160))
    pv.resize((pv.width * 3, pv.height * 3), Image.NEAREST).save(os.path.join(HERE, 'out', 'gloak.png'))
    print('gloak: tree, %d pieces, icons %d-%d' % (len(imgs), FIRST_ICON, need - 1))


if __name__ == '__main__':
    main()
