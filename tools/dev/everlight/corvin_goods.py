"""Corvin's goods (30 Nov 2026): the Everlight furniture, lights and decor he sells plans for or ready-made, his
seeds, and the weekly rare pieces from Nightfall.

    python3 tools/dev/everlight/corvin_goods.py

Writes, on the 24-pixel grid the props use (shown at two-thirds):
    art/lunar/<art>.png            each piece, standing on its bottom edge (ids in scripts/hotel.gd FURNITURE)
    icons 195-214 in art/items.png (ids in scripts/item_data.gd), and out/corvin_goods.png, a preview
Drawn in the village's style (tools/dev/everlight/interiors.py): straight and 45-degree edges, lit from the west,
each part outlined in its own darkest colour. Duskwood is the dark plum-brown of the trees.
"""
import os, sys, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image
from creatures3 import Spr, P, R
import interiors as I
from buildings2 import tex, pat_flat, pat_planks, pat_boards, GLASS, CRYS, CLOTH_CREAM, LEAF, FLOWERS

ROOT = I.ROOT
HERE = os.path.dirname(os.path.abspath(__file__))
FIRST_ICON = 195

DUSK = [(34, 18, 30), (62, 34, 50), (90, 52, 70), (120, 74, 92), (152, 104, 118)]      # duskwood, plum-brown
DUSK_D = [(22, 12, 20), (44, 24, 36), (64, 38, 52), (86, 54, 70), (110, 76, 92)]
MOSS = [(20, 60, 50), (40, 120, 96), (80, 190, 150), (150, 236, 200), (220, 255, 240)]  # glow-moss light
AMBER = [(100, 50, 10), (190, 110, 30), (240, 170, 60), (255, 214, 120), (255, 244, 210)]
SILK = [(20, 16, 40), (40, 34, 76), (64, 56, 112), (96, 88, 150), (140, 132, 192)]    # shade silk
VIOLET = [(40, 20, 70), (80, 44, 140), (130, 80, 200), (180, 140, 240), (232, 214, 255)]
PEARL = [(70, 60, 90), (130, 120, 160), (180, 172, 210), (220, 216, 240), (252, 250, 255)]
BRASS = [(70, 46, 14), (130, 92, 30), (180, 136, 52), (220, 180, 90), (250, 228, 160)]
CANVAS = [(96, 80, 60), (190, 176, 146), (226, 214, 184), (242, 234, 212), (255, 252, 240)]
NIGHTGLASS = [(24, 28, 44), (40, 50, 72), (58, 72, 100), (88, 110, 140), (150, 180, 210)]
SKY = [(30, 20, 50), (70, 40, 90), (150, 70, 100), (230, 130, 90), (250, 200, 130)]     # the dusk in the painting


def glow(s, cx, cy, r, ramp):
    """A soft-edged light: stepped squares, brightest in the middle (no circles)."""
    for k, c in enumerate((ramp[1], ramp[2], ramp[3], ramp[4])):
        d = r - k * max(1, r // 4)
        if d <= 0:
            break
        s.rect(cx - d, cy - d // 2, cx + d, cy + d // 2, c)
        s.rect(cx - d // 2, cy - d, cx + d // 2, cy + d, c)


# ---------------------------------------------------------------- furniture
def dusk_table():
    s = Spr(48, 36)
    tex(s, DUSK, R(2, 4, 45, 20), pat_planks(4), k=2)
    tex(s, DUSK, R(2, 21, 45, 25), pat_flat(1), k=1)
    for lx in (4, 40):
        tex(s, DUSK_D, R(lx, 25, lx + 3, 35), pat_flat(2), k=1)
    tex(s, I.CLOTH_PLUM, R(19, 3, 28, 22), pat_flat(3), k=1)      # a runner
    tex(s, MOSS, R(21, 8, 26, 13), pat_flat(3), k=1)               # a moss lamp on it
    return s.image()


def dusk_chair():
    s = Spr(20, 36)
    tex(s, DUSK, R(3, 2, 16, 15), pat_boards(4), k=1)               # back (faces down)
    for x in (6, 9, 12):
        s.rect(x, 4, x, 13, DUSK[1])
    tex(s, DUSK, R(3, 16, 16, 22), pat_planks(3), k=1)              # seat
    for lx in (3, 14):
        tex(s, DUSK_D, R(lx, 23, lx + 2, 35), pat_flat(2), k=1)
    return s.image()


def dusk_bed():
    """The cabin bed (the villagers sleep in the same one), its covers drawn on: art 44 x 66, the head at the top."""
    bed, covers = I.bed_cabin(I.CLOTH_PLUM)
    out = bed.copy()
    out.alpha_composite(covers)
    return out


def dusk_wardrobe():
    s = Spr(48, 68)
    tex(s, DUSK, R(2, 4, 45, 64), pat_boards(6), k=2)
    tex(s, DUSK_D, R(0, 0, 47, 6), pat_flat(3), k=1)                # crown
    s.rect(23, 8, 24, 60, DUSK[0])                                  # the doors' seam
    for y in (14, 50):                                              # carved panels
        tex(s, DUSK_D, R(6, y, 20, y + 8), pat_flat(2), k=1)
        tex(s, DUSK_D, R(27, y, 41, y + 8), pat_flat(2), k=1)
    s.rect(20, 32, 21, 35, BRASS[3]); s.rect(26, 32, 27, 35, BRASS[3])
    tex(s, DUSK_D, R(3, 64, 6, 67), pat_flat(2), k=1); tex(s, DUSK_D, R(41, 64, 44, 67), pat_flat(2), k=1)
    return s.image()


def dusk_bench():
    s = Spr(48, 28)
    tex(s, DUSK, R(2, 8, 45, 15), pat_planks(4), k=2)               # seat
    tex(s, DUSK, R(2, 16, 45, 18), pat_flat(1), k=1)
    for lx in (5, 39):
        tex(s, DUSK_D, R(lx, 18, lx + 3, 27), pat_flat(2), k=1)
    tex(s, I.CLOTH_GREEN, R(8, 4, 20, 10), pat_flat(3), k=1)        # a cushion
    return s.image()


def lantern_post():
    s = Spr(20, 50)
    tex(s, DUSK_D, R(8, 12, 11, 49), pat_flat(2), k=1)              # post
    tex(s, DUSK, R(5, 44, 14, 49), pat_flat(2), k=1)                # foot
    tex(s, DUSK, R(3, 10, 16, 12), pat_flat(3), k=1)                # arm
    tex(s, I.IRON, R(4, 0, 15, 2), pat_flat(2), k=1)                # cap
    tex(s, MOSS, R(5, 3, 14, 10), pat_flat(3), k=1)                 # the moss glass
    s.rect(9, 4, 10, 9, MOSS[4])
    return s.image()


def moss_lamp():
    s = Spr(20, 40)
    tex(s, DUSK, R(4, 34, 15, 39), pat_flat(2), k=1)                # base
    tex(s, DUSK_D, R(8, 18, 11, 34), pat_flat(2), k=1)
    tex(s, GLASS, P([(3, 4), (16, 4), (16, 18), (3, 18)]), pat_flat(3), k=1)   # the jar
    tex(s, MOSS, R(5, 9, 14, 17), pat_flat(3), k=1)
    s.px([(7, 11), (10, 13), (12, 10)], MOSS[4])
    tex(s, DUSK, R(2, 1, 17, 4), pat_flat(3), k=1)                  # lid
    return s.image()


def crystal_lamp():
    s = Spr(22, 44)
    tex(s, I.STONE, R(4, 36, 17, 43), pat_flat(2), k=2)             # a stone foot
    for (x, h, ramp) in ((6, 22, CRYS), (10, 30, VIOLET), (14, 20, CRYS)):
        tex(s, ramp, P([(x - 3, 36), (x, 36 - h), (x + 3, 36)]), pat_flat(3), k=1)
    s.px([(10, 10), (10, 11), (9, 14)], VIOLET[4])
    return s.image()


def ward_lamp():
    """A small copy of the ward posts the Warden asked for: duskwood, shade silk, a lamp of night moss."""
    s = Spr(20, 48)
    tex(s, DUSK_D, R(8, 14, 11, 47), pat_flat(2), k=1)
    tex(s, SILK, R(6, 20, 13, 30), pat_boards(3), k=1)              # the silk binding
    tex(s, DUSK, R(4, 42, 15, 47), pat_flat(2), k=1)
    tex(s, DUSK, P([(3, 4), (10, 0), (16, 4), (16, 14), (3, 14)]), pat_flat(2), k=1)   # the lamp house
    tex(s, MOSS, R(6, 6, 13, 12), pat_flat(3), k=1)
    s.px([(9, 7), (10, 8)], MOSS[4])
    return s.image()


def flower_frame():
    s = Spr(24, 26)
    tex(s, DUSK, R(1, 1, 22, 21), pat_flat(2), k=2)                 # frame
    tex(s, CANVAS, R(4, 4, 19, 18), pat_flat(3), k=1)
    for (x, y, c) in ((8, 8, FLOWERS[0] if isinstance(FLOWERS[0], tuple) else (240, 200, 60)), (14, 10, (232, 110, 60)),
                      (10, 13, (250, 210, 90))):
        s.rect(x - 1, y - 1, x + 1, y + 1, c)
        s.px([(x, y)], (255, 240, 200))
    s.rect(9, 9, 9, 17, LEAF[2]); s.rect(14, 11, 14, 17, LEAF[2])
    tex(s, DUSK_D, R(8, 22, 15, 25), pat_flat(2), k=1)              # a little stand
    return s.image()


def silk_curtains():
    s = Spr(48, 50)
    tex(s, DUSK_D, R(0, 0, 47, 3), pat_flat(2), k=1)                # rail
    for (x0, x1) in ((2, 21), (26, 45)):
        tex(s, SILK, R(x0, 4, x1, 44), pat_boards(4), k=2)
        for x in range(x0 + 3, x1, 4):
            s.rect(x, 6, x, 42, SILK[3])
    s.rect(1, 4, 1, 49, DUSK_D[2]); s.rect(46, 4, 46, 49, DUSK_D[2])   # the stand's legs
    tex(s, DUSK, R(0, 46, 6, 49), pat_flat(2), k=1); tex(s, DUSK, R(41, 46, 47, 49), pat_flat(2), k=1)
    return s.image()


def everlight_painting():
    s = Spr(44, 50)
    for (x0, x1, y1) in ((4, 7, 49), (36, 39, 49), (20, 23, 46)):     # easel legs
        tex(s, DUSK_D, R(x0, 22, x1, y1), pat_flat(2), k=1)
    tex(s, DUSK, R(1, 1, 42, 30), pat_flat(2), k=2)                  # frame
    for i, c in enumerate(SKY):                                       # the dusk sky in bands
        s.rect(4, 4 + i * 3, 39, 6 + i * 3, c)
    tex(s, I.LOGS if hasattr(I, 'LOGS') else DUSK, P([(4, 27), (14, 16), (22, 22), (30, 14), (39, 24), (39, 27)]), pat_flat(2), k=1)
    s.rect(28, 7, 31, 10, AMBER[3])                                   # the low sun
    s.rect(4, 24, 39, 27, (40, 60, 90))                               # the lake
    tex(s, DUSK, R(16, 30, 27, 33), pat_flat(3), k=1)                # the easel's ledge
    return s.image()


def firefly_jar():
    s = Spr(20, 26)
    tex(s, NIGHTGLASS, R(3, 6, 16, 25), pat_flat(2), k=1)          # dark glass, so the fireflies show
    s.rect(4, 8, 4, 22, NIGHTGLASS[4])
    tex(s, DUSK, R(2, 2, 17, 6), pat_flat(3), k=1)                   # lid
    s.rect(9, 0, 10, 2, I.STRAW[2])                                    # the string
    for (x, y) in ((6, 12), (11, 9), (13, 17), (7, 20), (10, 15)):
        s.px([(x, y)], AMBER[4]); s.px([(x + 1, y)], AMBER[2])
    return s.image()


def wind_chime():
    s = Spr(22, 48)
    tex(s, DUSK_D, R(2, 2, 4, 47), pat_flat(2), k=1)                 # a stand with an arm
    tex(s, DUSK, R(0, 43, 8, 47), pat_flat(2), k=1)
    tex(s, DUSK_D, R(2, 2, 20, 4), pat_flat(2), k=1)
    tex(s, DUSK, R(9, 8, 20, 10), pat_flat(3), k=1)                  # the hoop
    s.rect(14, 4, 14, 8, I.STRAW[1])
    for i, x in enumerate((10, 13, 16, 19)):
        L = 10 + (i % 2) * 6
        s.rect(x, 10, x, 12, I.STRAW[1])
        tex(s, CRYS if i % 2 else VIOLET, P([(x - 1, 13), (x, 12), (x + 1, 13), (x + 1, 13 + L), (x, 15 + L), (x - 1, 13 + L)]), pat_flat(3), k=1)
    return s.image()


def nightwood_carving():
    """Rare: a gloamhound carved from black nightwood, its eyes set with moss."""
    s = Spr(24, 44)
    NIGHT = [(10, 8, 14), (24, 20, 32), (40, 34, 52), (60, 54, 76), (90, 84, 110)]
    tex(s, DUSK, R(2, 36, 21, 43), pat_planks(3), k=2)               # plinth
    tex(s, NIGHT, P([(5, 36), (5, 20), (8, 14), (6, 8), (10, 4), (16, 8), (18, 14), (18, 36)]), pat_flat(2), k=2)
    tex(s, NIGHT, P([(10, 4), (12, 0), (13, 5)]), pat_flat(3), k=1)  # ears
    s.px([(11, 10), (15, 10)], MOSS[4])
    return s.image()


def glowmoth_case():
    """Rare: a glowmoth from Nightfall's clearing, pinned in a duskwood case."""
    s = Spr(44, 40)
    tex(s, DUSK, R(1, 1, 42, 30), pat_flat(2), k=2)
    tex(s, (CANVAS[0], (40, 34, 52), (54, 46, 70), (70, 62, 90), (90, 84, 110)), R(4, 4, 39, 27), pat_flat(2), k=1)
    for (dx, ramp) in ((-1, VIOLET), (1, VIOLET)):
        x0 = 21 + dx * 2
        tex(s, ramp, P([(x0, 15), (x0 + dx * 12, 7), (x0 + dx * 14, 14), (x0 + dx * 8, 22)]), pat_flat(3), k=1)
    tex(s, MOSS, R(20, 9, 23, 22), pat_flat(3), k=1)                 # the glowing body
    tex(s, GLASS, R(4, 4, 39, 6), pat_flat(4), k=1, line=False)
    tex(s, DUSK_D, R(6, 30, 9, 39), pat_flat(2), k=1); tex(s, DUSK_D, R(34, 30, 37, 39), pat_flat(2), k=1)
    return s.image()


def singing_crystal():
    """Rare: a Nightfall crystal that hums when anyone walks by."""
    s = Spr(24, 46)
    tex(s, I.STONE, R(3, 38, 20, 45), pat_flat(2), k=2)
    tex(s, VIOLET, P([(6, 38), (8, 14), (12, 2), (16, 14), (18, 38)]), pat_flat(3), k=2)
    tex(s, CRYS, P([(13, 38), (15, 24), (19, 20), (20, 38)]), pat_flat(3), k=1)
    s.px([(11, 10), (11, 11), (10, 16)], VIOLET[4])
    return s.image()


PIECES = [  # art id, draw, w, h (tiles), item icon order
    ('dusk_table', dusk_table), ('dusk_chair', dusk_chair), ('dusk_bed', dusk_bed), ('dusk_wardrobe', dusk_wardrobe),
    ('dusk_bench', dusk_bench), ('lantern_post', lantern_post), ('moss_lamp', moss_lamp), ('crystal_lamp', crystal_lamp),
    ('ward_lamp', ward_lamp), ('flower_frame', flower_frame), ('silk_curtains', silk_curtains),
    ('everlight_painting', everlight_painting), ('firefly_jar', firefly_jar), ('wind_chime', wind_chime),
    ('nightwood_carving', nightwood_carving), ('glowmoth_case', glowmoth_case), ('singing_crystal', singing_crystal),
]


# ---------------------------------------------------------------- icons
def icon_of(img):
    """A piece's icon: the piece scaled to fit 22 x 22 (whole pixels when it can), centred in 24 x 24."""
    w, h = img.size
    k = min(22 / w, 22 / h)
    if k >= 1:
        k = int(k)
    nw, nh = max(1, int(w * k)), max(1, int(h * k))
    small = img.resize((nw, nh), Image.NEAREST if k >= 1 else Image.BOX)
    # tidy the box-filtered edges: alpha either on or off
    px = small.load()
    for y in range(nh):
        for x in range(nw):
            r, g, b, a = px[x, y]
            px[x, y] = (r, g, b, 255 if a > 110 else 0)
    out = Image.new('RGBA', (24, 24), (0, 0, 0, 0))
    out.alpha_composite(small, ((24 - nw) // 2, 24 - nh - 1))
    return out


def seed_packet(flower, stem=LEAF):
    s = Spr(24, 24)
    tex(s, CANVAS, R(4, 2, 19, 22), pat_flat(3), k=2)
    tex(s, CANVAS, R(4, 2, 19, 5), pat_flat(4), k=1)
    s.rect(11, 11, 12, 18, stem[2])
    tex(s, flower, P([(8, 10), (11, 6), (12, 6), (15, 10), (12, 13), (11, 13)]), pat_flat(3), k=1)
    s.px([(11, 9), (12, 9)], (255, 240, 200))
    return s.image()


def gloam_pearl():
    s = Spr(24, 24)
    tex(s, PEARL, P([(8, 5), (15, 5), (19, 9), (19, 15), (15, 19), (8, 19), (4, 15), (4, 9)]), pat_flat(2), k=3)
    s.rect(8, 8, 9, 9, PEARL[4]); s.px([(10, 8)], PEARL[4])
    s.px([(14, 15), (15, 14)], VIOLET[3])
    return s.image()


SUN = [(120, 70, 10), (200, 130, 20), (240, 190, 50), (255, 226, 110), (255, 246, 200)]
EMBER = [(110, 30, 10), (190, 64, 24), (232, 110, 50), (250, 160, 90), (255, 214, 170)]


def main():
    out_art = os.path.join(ROOT, 'art', 'lunar')
    imgs = []
    for art, fn in PIECES:
        im = fn()
        im.save(os.path.join(out_art, art + '.png'))
        imgs.append(im)
    icons = [icon_of(im) for im in imgs] + [seed_packet(SUN), seed_packet(EMBER), gloam_pearl()]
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
    # preview: the pieces at 2x on a dusk floor, then the icons
    W = sum(im.width + 8 for im in imgs) + 8
    pv = Image.new('RGBA', (W, 80 + 40), (58, 48, 62, 255))
    x = 8
    for im in imgs:
        pv.alpha_composite(im, (x, 72 - im.height))
        x += im.width + 8
    for i, ic in enumerate(icons):
        pv.alpha_composite(ic, (8 + i * 28, 86))
    pv.resize((pv.width * 3, pv.height * 3), Image.NEAREST).save(os.path.join(HERE, 'out', 'corvin_goods.png'))
    print('pieces', len(imgs), 'icons %d-%d' % (FIRST_ICON, need - 1))


if __name__ == '__main__':
    main()
