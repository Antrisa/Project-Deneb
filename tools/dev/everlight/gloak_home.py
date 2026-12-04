"""Gloak wallpapers, floors and paths (4 Dec 2026). Zachary, after the gloak furniture: "and some themed wallpapers and
floors/paths for it too".

    python3 tools/dev/everlight/gloak_home.py

Writes:
    art/lunar/wallpapers.png          every wallpaper, 48 x 48 each, side by side in scripts/home_style_data.gd PAPERS
                                      order (warm-shifted like the baked walls). scripts/wallpaper.gdshader draws them over
                                      the walls of your quarters, one wallpaper per room.
    art/decor/<floor>.png             the floors and paths, 24 x 24 tiles (scripts/home_style_data.gd FLOORS)
    icons 349-356 in art/items.png    the four wallpapers, then the four floors (ids in scripts/item_data.gd)
    out/gloak_home.png                a preview: each wallpaper as a wall, each floor as a 4 x 3 patch
Drawn on the gloak ramps (gloak.py). The wallpapers are 48 wide and as tall as a wall face (rows 0-1 are the cornice
lip and row 47 the foot line, which the baked wall keeps), and they repeat every 48 pixels along a wall. Every edge
is straight or at 45 degrees, nothing round.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
import gloak as G

ROOT = G.ROOT
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import warm_shift

FIRST_ICON = 349
GLOAK, GLOAK_D, MOONQUILT, SILVER, LEAF, BARK = G.GLOAK, G.GLOAK_D, G.MOONQUILT, G.SILVER, G.LEAF, G.BARK
NIGHTSTONE = [(30, 28, 46), (52, 50, 74), (74, 72, 100), (98, 96, 128), (128, 126, 160)]
GLOW = [(96, 70, 170), (150, 118, 232), (214, 190, 255)]


def canvas(w, h, c):
    a = np.zeros((h, w, 3), np.uint8)
    a[:] = c
    return a


def img(a):
    return Image.fromarray(np.dstack([a, np.full(a.shape[:2], 255, np.uint8)]), 'RGBA')


# ---------------------------------------------------------------- shared wall parts
def rail(a, y, ramp=SILVER):
    """A silver rail three rows tall: lit top, mid, shadow under it."""
    a[y] = ramp[3]; a[y + 1] = ramp[2]; a[y + 2] = ramp[0]


def picture_rail(a):
    """A gloak moulding just under the cornice (rows 2-4), so the papers meet the ceiling the same way."""
    a[2] = GLOAK[3]; a[3] = GLOAK[2]; a[4] = GLOAK_D[1]
    a[2, ::8] = GLOAK[4]


def baseboard(a, y0):
    """A gloak skirting board from row y0 to the foot (row 46): a lit bead, the board, a dark shadow line."""
    a[y0] = GLOAK[4]; a[y0 + 1] = GLOAK[1]
    a[y0 + 2:47] = GLOAK[2]
    a[y0 + 2:47, ::16] = GLOAK[1]
    a[46] = GLOAK_D[0]


def wainscot(a, y0, y1):
    """Raised gloak panels between rows y0 and y1, two to every 48 pixels, mitred at 45 degrees."""
    a[y0:y1] = GLOAK_D[2]
    for px0 in (2, 26):
        x0, x1, t0, t1 = px0, px0 + 19, y0 + 2, y1 - 3
        a[t0:t1 + 1, x0:x1 + 1] = GLOAK[2]                 # the field
        a[t0 + 2:t1 - 1, x0 + 2:x1 - 1] = GLOAK[3]          # the raised face
        a[t0 + 3:t1 - 2, x0 + 3:x1 - 2] = GLOAK[2]
        for x in range(x0 + 4, x1 - 3, 5):                  # a little grain on the field
            a[t0 + 4:t1 - 3, x] = GLOAK_D[3]
        a[t0, x0:x1 + 1] = GLOAK[4]; a[t0:t1 + 1, x0] = GLOAK[4]               # lit from the top left
        a[t1, x0:x1 + 1] = GLOAK_D[0]; a[t0:t1 + 1, x1] = GLOAK_D[0]          # shadowed bottom right
        for k in range(2):                                  # mitres: 45-degree joins at the corners
            a[t0 + k, x0 + k] = GLOAK[4]; a[t1 - k, x1 - k] = GLOAK_D[1]
            a[t0 + k, x1 - k] = GLOAK[3]; a[t1 - k, x0 + k] = GLOAK_D[1]


def star(a, x, y, big=False):
    """A four-pointed silver star (no circles): a lit centre and four arms."""
    h, w = a.shape[:2]
    pts = [(0, 0, 4), (1, 0, 3), (-1, 0, 3), (0, 1, 3), (0, -1, 3)]
    if big:
        pts += [(2, 0, 2), (-2, 0, 2), (0, 2, 2), (0, -2, 2)]
    for dx, dy, t in pts:
        a[(y + dy) % h, (x + dx) % w] = SILVER[t]


# ---------------------------------------------------------------- the wallpapers (48 x 48)
def gloak_panelling():
    """Gloak boards from the picture rail to the chair rail, raised gloak panels below it."""
    a = canvas(48, 48, GLOAK[2])
    for x in range(48):                                     # tongue-and-groove boards, 6 wide
        b = x % 6
        a[5:27, x] = GLOAK[1] if b == 0 else GLOAK[4] if b == 1 else GLOAK[3] if (x // 6) % 2 else GLOAK[2]
    for x0 in range(0, 48, 6):                              # grain: short dark streaks, a few to a board
        for y in (8 + (x0 * 7) % 13, 17 + (x0 * 5) % 7):
            a[y:y + 3, x0 + 3] = GLOAK_D[3] if (x0 // 6) % 2 else GLOAK[1]
    picture_rail(a)
    a[27] = GLOAK[4]; a[28] = SILVER[2]; a[29] = GLOAK_D[0]         # the chair rail: gloak with a silver bead
    wainscot(a, 30, 44)
    baseboard(a, 44)
    return a


def moonquilt_paper():
    """Moon-blue quilting: a silver diamond lattice, each diamond puffed (lit top left, shaded bottom right), and a
    four-pointed star where the lines cross."""
    a = canvas(48, 48, MOONQUILT[2])
    for y in range(5, 41):
        for x in range(48):
            p, q = (x + y + 8) % 16, (x - y + 8) % 16
            c = MOONQUILT[2]
            if p in (1, 2) or q in (1, 2):
                c = MOONQUILT[3]                                     # the puffed edge catching the light
            if p in (13, 14, 15) or q in (13, 14, 15):
                c = MOONQUILT[1]                                     # the far edge in shadow
            if p == 0 or q == 0:
                c = SILVER[1] if (x + y) % 2 == 0 else MOONQUILT[0]  # the stitching, a dashed silver thread
            a[y, x] = c
    for y in (8, 24):
        for x in range(0, 48, 16):
            star(a, x, y, big=True)
    for x in range(8, 48, 16):
        star(a, x, 16)
        star(a, x, 32)
    picture_rail(a)
    a[41] = GLOAK[4]; a[42] = SILVER[2]; a[43] = GLOAK_D[0]
    baseboard(a, 44)
    return a


def leaf(a, x, y, flip):
    """A gloak leaf, oak-lobed in straight and 45-degree steps: a pointed tip, two pairs of lobes, lit on its upper
    left and shaded on its lower right, a silver midrib and a bark stem. About 9 wide and 12 tall."""
    rows = {-6: (0, 0), -5: (-1, 1), -4: (-2, 2), -3: (-3, 3), -2: (-2, 2), -1: (-3, 3), 0: (-4, 4), 1: (-3, 3),
            2: (-2, 2), 3: (-1, 1), 4: (0, 0)}
    h, w = a.shape[:2]
    for dy, (l, r) in rows.items():
        for dx in range(l, r + 1):
            edge = dx in (l, r) or dy in (-6, 4)
            side = -dx if flip else dx
            if edge:
                c = LEAF[5] if (side < 0 and dy <= 0) else LEAF[2]
            else:
                c = LEAF[5] if (side < -1 and dy < 0) else LEAF[3] if (side > 1 or dy > 1) else LEAF[4]
            a[(y + dy) % h, (x + dx) % w] = c
    for k in range(-5, 4):
        a[(y + k) % h, x % w] = SILVER[3] if k < -2 else SILVER[2] if k < 2 else LEAF[5]
    for k, d in ((-2, -1), (-2, 1), (0, -2), (0, 2)):           # veins to the lobes, at 45 degrees
        a[(y + k) % h, (x + d) % w] = SILVER[1]
        a[(y + k - 1) % h, (x + 2 * d) % w] = SILVER[1] if abs(d) == 1 else LEAF[4]
    a[(y + 5) % h, x % w] = BARK[4]; a[(y + 6) % h, (x + (1 if flip else -1)) % w] = BARK[3]


def gloak_leaf_paper():
    """Violet paper with gloak leaves in a half-drop, over gloak panelling."""
    a = canvas(48, 48, LEAF[3])
    a[5:30, 1::4] = (80, 54, 152)                           # faint pinstripes in the ground
    leaf(a, 12, 13, False)
    leaf(a, 36, 21, True)
    for x, y in ((24, 9), (0, 22), (24, 25), (0, 8)):           # little four-pointed lilac blossoms between them
        a[y, x] = LEAF[6]; a[y - 1, x] = LEAF[5]; a[y + 1, x] = LEAF[5]; a[y, x - 1] = LEAF[5]; a[y, (x + 1) % 48] = LEAF[5]
    picture_rail(a)
    rail(a, 30)
    a[33:44] = GLOAK_D[2]
    for x in range(48):                                     # boards below the rail
        b = x % 8
        a[33:44, x] = GLOAK_D[1] if b == 0 else GLOAK[3] if b == 1 else GLOAK[2]
    baseboard(a, 44)
    return a


def nightfall_stripe():
    """Indigo and violet stripes with a silver pinstripe, and a frieze of silver chevrons and stars under the rail."""
    a = canvas(48, 48, GLOAK[2])
    for x in range(48):
        s = (x // 8) % 2
        a[12:44, x] = (70, 62, 132) if s else (54, 60, 112)
        if x % 8 == 0:
            a[12:44, x] = GLOAK_D[1]
        if x % 16 == 12:
            a[12:44, x] = SILVER[1]
    a[5:12] = GLOAK_D[1]                                    # the frieze
    for x in range(48):
        y = 8 - abs((x % 8) - 4) // 1 + 2                   # a chevron zigzag at 45 degrees
        a[y, x] = SILVER[3]; a[min(11, y + 1), x] = SILVER[1]
    for x in range(4, 48, 8):
        a[6, x] = SILVER[4]
    a[11] = GLOAK[1]
    picture_rail(a)
    baseboard(a, 44)
    return a


PAPERS = [('gloak_panelling', gloak_panelling), ('moonquilt_paper', moonquilt_paper),
          ('gloak_leaf_paper', gloak_leaf_paper), ('nightfall_stripe', nightfall_stripe)]


# ---------------------------------------------------------------- the floors and paths (24 x 24, seamless)
def gloak_boards():
    """Blue-violet planks, 6 tall, seams staggered, silver nail heads at the ends."""
    a = canvas(24, 24, GLOAK[2])
    seams = (5, 17, 11, 23)
    for row in range(4):
        y0 = row * 6
        tone = GLOAK[2] if row % 2 else GLOAK[3]
        a[y0:y0 + 6] = tone
        a[y0] = GLOAK[4] if row % 2 == 0 else GLOAK[3]
        a[y0 + 5] = GLOAK_D[1]
        sx = seams[row]
        a[y0:y0 + 5, sx] = GLOAK_D[1]
        a[y0 + 1:y0 + 5, (sx + 1) % 24] = GLOAK[4] if row % 2 == 0 else GLOAK[3]
        a[y0 + 2, (sx - 2) % 24] = SILVER[3]; a[y0 + 2, (sx + 3) % 24] = SILVER[2]
        for gx in ((sx + 7) % 24, (sx + 14) % 24):          # grain streaks
            a[y0 + 2 + (gx % 2), gx:min(24, gx + 4)] = GLOAK_D[3] if row % 2 else GLOAK[2]
    return a


def gloak_herringbone():
    """Gloak blocks laid in a chevron, every join at 45 degrees."""
    a = canvas(24, 24, GLOAK[2])
    for y in range(24):
        for x in range(24):
            u = x % 12
            d = (y + u) if (x // 12) % 2 == 0 else (y + 11 - u)
            band = (d // 4) % 2
            c = GLOAK[3] if band else GLOAK[2]
            if d % 4 == 0:
                c = GLOAK[4] if band else GLOAK[3]          # the lit edge of each block
            if d % 4 == 3:
                c = GLOAK_D[1]                              # the join
            if u == 0 and (x // 12) % 2 == 0:
                c = GLOAK_D[0]                              # where the two rows of blocks meet
            if (d + (x // 12) * 6) % 12 == 6 and d % 4 in (1, 2):
                c = GLOAK_D[2]                              # the ends of the blocks
            a[y, x] = c
    return a


def nightstone_pavers():
    """Slabs of night-side slate, the joints grown over with glowing night moss."""
    a = canvas(24, 24, NIGHTSTONE[0])
    slabs = [(0, 0, 13, 9), (14, 0, 23, 9), (0, 10, 7, 23), (8, 10, 23, 16), (8, 17, 23, 23)]
    for i, (x0, y0, x1, y1) in enumerate(slabs):
        a[y0:y1, x0:x1] = NIGHTSTONE[2] if i % 2 == 0 else NIGHTSTONE[3]
        a[y0, x0:x1] = NIGHTSTONE[4]; a[y0:y1, x0] = NIGHTSTONE[4] if i % 2 else NIGHTSTONE[3]
        a[y1 - 1, x0 + 1:x1] = NIGHTSTONE[1]; a[y0 + 1:y1, x1 - 1] = NIGHTSTONE[1]
        r = np.random.RandomState(7 + i)                    # a few grains in the slate
        for _ in range((x1 - x0) * (y1 - y0) // 14):
            gx, gy = r.randint(x0 + 1, x1 - 1), r.randint(y0 + 1, y1 - 1)
            a[gy, gx] = NIGHTSTONE[3] if i % 2 == 0 else NIGHTSTONE[2]
    for x, y in ((13, 4), (7, 15), (23, 13), (3, 9), (18, 16), (11, 23)):   # moss in the joints
        a[y % 24, x % 24] = GLOW[1]; a[(y + 1) % 24, x % 24] = GLOW[0]
    a[9, 5] = GLOW[2]; a[16, 20] = GLOW[2]
    return a


def gloak_chip_path():
    """Crushed gloak bark, soft underfoot, with a few blue-violet leaves fallen on it."""
    a = canvas(24, 24, BARK[2])
    rnd = np.random.RandomState(41)
    dirs = ((1, 0), (0, 1), (1, 1), (1, -1))
    for _ in range(60):                                     # chips: slivers of bark lying every which way
        x, y = rnd.randint(24), rnd.randint(24)
        dx, dy = dirs[rnd.randint(4)]
        t = rnd.randint(3)
        lit, mid = ((BARK[4], BARK[3]), (BARK[5], BARK[4]), (BARK[3], BARK[2]))[t]
        a[y, x] = lit; a[(y + dy) % 24, (x + dx) % 24] = mid
        a[(y + 1) % 24, x] = BARK[1]                        # its shadow
    for _ in range(14):
        a[rnd.randint(24), rnd.randint(24)] = BARK[0]
    for (x, y, f) in ((6, 6, 0), (18, 17, 1)):              # two fallen gloak leaves
        rows = {-3: (0, 0), -2: (-1, 1), -1: (-2, 2), 0: (-1, 1), 1: (-2, 2), 2: (-1, 1), 3: (0, 0)}
        for dy, (l, r) in rows.items():
            for dx in range(l, r + 1):
                side = -dx if f else dx
                a[(y + dy) % 24, (x + dx) % 24] = LEAF[4] if side < 0 and dy < 1 else LEAF[2] if side > 0 or dy > 1 else LEAF[3]
            a[(y + dy) % 24, x % 24] = SILVER[1] if dy < 1 else LEAF[4]
        a[(y + 4) % 24, x % 24] = BARK[4]
    return a


FLOORS = [('gloak_boards', gloak_boards), ('gloak_herringbone', gloak_herringbone),
          ('nightstone_pavers', nightstone_pavers), ('gloak_chip_path', gloak_chip_path)]


# ---------------------------------------------------------------- icons
def paper_icon(a):
    """A roll of the paper: a hanging length (a 14 x 15 cut of the pattern, outlined) under its roll, which has
    45-degree ends."""
    s = np.zeros((24, 24, 4), np.uint8)
    cut = a[6:21, 2:16]
    s[7:22, 5:19, :3] = cut; s[7:22, 5:19, 3] = 255
    s[7:22, 4, :3] = GLOAK_D[0]; s[7:22, 19, :3] = GLOAK_D[0]; s[22, 4:20, :3] = GLOAK_D[0]
    s[7:23, 4, 3] = 255; s[7:23, 19, 3] = 255; s[22, 4:20, 3] = 255
    base = np.array(a[20, 8], float)
    for y, k in ((2, 1.25), (3, 1.4), (4, 1.1), (5, .8), (6, .55)):    # the roll
        x0 = 4 if y in (3, 4, 5) else 5
        x1 = 19 if y in (3, 4, 5) else 18
        s[y, x0:x1 + 1, :3] = np.clip(base * k + 10, 0, 255); s[y, x0:x1 + 1, 3] = 255
    s[2:7, 3, :3] = GLOAK_D[0]; s[2:7, 20, :3] = GLOAK_D[0]; s[1, 5:19, :3] = GLOAK_D[0]
    s[2:7, 3, 3] = 255; s[2:7, 20, 3] = 255; s[1, 5:19, 3] = 255
    s[2, 4, 3] = 0; s[6, 4, :3] = GLOAK_D[0]                       # its 45-degree corners
    s[3:6, 20 - 1, :3] = SILVER[2]
    return Image.fromarray(s, 'RGBA')


def floor_icon(a):
    """The tile itself, as the other floors' icons are (decor_godot.py)."""
    return img(a)


# ---------------------------------------------------------------- write everything
def main():
    papers = [fn() for _, fn in PAPERS]
    floors = [fn() for _, fn in FLOORS]
    atlas = np.concatenate(papers, axis=1)
    rgba = np.dstack([atlas, np.full(atlas.shape[:2], 255, np.uint8)])
    Image.fromarray(warm_shift.warm_array(rgba).astype(np.uint8), 'RGBA').save(os.path.join(ROOT, 'art', 'lunar', 'wallpapers.png'))
    for (name, _), a in zip(FLOORS, floors):
        img(a).save(os.path.join(ROOT, 'art', 'decor', name + '.png'))
    icons = [paper_icon(a) for a in papers] + [floor_icon(a) for a in floors]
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
    # preview: each paper as three repeats of a wall, each floor as a patch, then the icons
    pv = Image.new('RGBA', (4 * 152 + 8, 48 + 8 + 72 + 8 + 28), (40, 36, 56, 255))
    for i, a in enumerate(papers):
        wall = np.concatenate([a] * 3, axis=1)
        pv.alpha_composite(img(wall), (8 + i * 152, 4))
    for i, a in enumerate(floors):
        patch = np.tile(a, (3, 4, 1))
        pv.alpha_composite(img(patch), (8 + i * 152, 60))
    for i, ic in enumerate(icons):
        pv.alpha_composite(ic, (8 + i * 28, 136))
    os.makedirs(os.path.join(HERE, 'out'), exist_ok=True)
    pv.resize((pv.width * 2, pv.height * 2), Image.NEAREST).save(os.path.join(HERE, 'out', 'gloak_home.png'))
    print('gloak home: %d wallpapers, %d floors, icons %d-%d' % (len(papers), len(floors), FIRST_ICON, need - 1))


if __name__ == '__main__':
    main()
