"""The villagers of Everlight Falls (29 Nov 2026): walk sheets and portraits in the game's own character style.

    python3 tools/dev/everlight/villager_art.py [--preview OUT.png]

Each villager starts from a resident of the same species, drawn by the game's artist (so they share the cast's
proportions, outlines and shading: the portraits are 192 x 192 frames like Jasper's, seven emotions across). The
colours are re-keyed region by region (fur, scales, skin, hair, clothes), then each gets their own details drawn on
top: Wren's map case and pencil, Tav'rin's oversized spear, Okko's flannel and axes, Moro's oilskin hat, Garo's
clouded eye, scars and staff, Ilvessa's beacon key, Corvin's rings.

    Wren      Ervani (grey fox)  from Saffi           Tav'rin   Zaa'sh            from Vzz'ket
    Okko      Arachnay           from Tikka           Moro      Scyldar           from Zaas
    Garo      Scyldar            from Zaas            Ilvessa   Vuultam           from Evarra
    Corvin    Vuultam            from Quill

Writes art/npc_<id>.png (96 x 240: down, up, left, right across; standing then four walk poses down), replacing
tools/build.py's placeholders (art/hand_edited.txt keeps the build from drawing over them).
The portraits are Zachary's pack "Everlight_Falls_128_Portraits" (29 Nov): art/portrait_<id>.png and art/summer/,
art/winter/, seven 128 x 128 frames each. With --portraits this script writes its own stand-in portraits instead.
"""
import os, sys, colorsys
import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..'))
ART = os.path.join(ROOT, 'art')


def hsv(c):
    return colorsys.rgb_to_hsv(c[0] / 255, c[1] / 255, c[2] / 255)


def rgb(h, s, v):
    r, g, b = colorsys.hsv_to_rgb(h % 1.0, max(0, min(1, s)), max(0, min(1, v)))
    return int(r * 255 + .5), int(g * 255 + .5), int(b * 255 + .5)


def remap(im, rules, cell=None):
    """rules: [(test(h_deg, s, v) -> bool, change(h_deg, s, v) -> (h_deg, s, v)), ...]; the first rule that fits a
    colour changes it. Every pixel of one colour changes the same way, so the artist's ramps stay ramps."""
    a = np.array(im.convert('RGBA'))
    flat = a.reshape(-1, 4)
    cols = {tuple(c) for c in flat[flat[:, 3] > 0][:, :3]}
    out = a.copy()
    # a rule may name a band of each frame it applies to: (top, bottom) as fractions of the frame's height (cell),
    # so a shirt and a face of the same colour can change differently
    Y = np.arange(a.shape[0])[:, None] % (cell or a.shape[0]) / float(cell or a.shape[0])
    done = np.zeros(a.shape[:2], bool)
    for c in cols:
        h, s, v = hsv(c)
        hd = h * 360
        same = (a[..., 0] == c[0]) & (a[..., 1] == c[1]) & (a[..., 2] == c[2]) & (a[..., 3] > 0)
        for rule in rules:
            test, change = rule[0], rule[1]
            if not test(hd, s, v):
                continue
            m = same & ~done
            if len(rule) > 2:
                m &= (Y >= rule[2][0]) & (Y < rule[2][1])
            nh, ns, nv = change(hd, s, v)
            out[m, :3] = rgb(nh / 360, ns, nv)
            done |= m
            if len(rule) == 2:
                break
    return Image.fromarray(out).copy()


def near(hd, lo, hi):
    """hue in [lo, hi] degrees, wrapping round 360."""
    return lo <= hd <= hi if lo <= hi else (hd >= lo or hd <= hi)


def put(im, pts, c):
    a = im.load()
    for x, y in pts:
        if 0 <= x < im.width and 0 <= y < im.height:
            a[x, y] = c + (255,) if len(c) == 3 else c


def rect(im, x0, y0, x1, y1, c):
    put(im, [(x, y) for y in range(y0, y1 + 1) for x in range(x0, x1 + 1)], c)


def cells(sheet):
    """Yield (column, row, x0, y0) for each 24 x 48 frame of a walk sheet."""
    for row in range(sheet.height // 48):
        for col in range(4):
            yield col, row, col * 24, row * 48


def opaque_bbox(im, x0, y0, w, h):
    a = np.array(im.crop((x0, y0, x0 + w, y0 + h)))[..., 3] > 0
    ys, xs = np.nonzero(a)
    return (xs.min() + x0, ys.min() + y0, xs.max() + x0, ys.max() + y0) if len(xs) else None


# ---------------------------------------------------------------- per villager
# Hue tests are in degrees; s and v are 0..1.

# ---------------------------------------------------------------- re-keying by material (30 Nov redo)
# Zachary, 29 Nov: "why do the NPC sprites not look anything like the ones we have in game already". The first pass
# swapped whole heads for hand-typed ones and pushed hues around until the artist's shading went flat. This pass keeps
# every base resident's drawing (head, outline, shading, every pixel's place) and only re-colours it: each material
# (fur, scales, cloth, leather...) is a group of the artist's colours, and each colour in a group takes the target
# ramp's step at the same brightness, so the artist's light and shadow land where they were.

def lum(c):
    return 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]


def rekey(im, groups):
    """groups: [(test(rgb, h_deg, s, v) -> bool, ramp: dark -> light colours), ...]; first match wins.
    A colour's place on its ramp is its brightness between the darkest and lightest colours of its group."""
    a = np.array(im.convert('RGBA'))
    flat = a.reshape(-1, 4)
    cols = sorted({tuple(int(x) for x in c) for c in flat[flat[:, 3] > 0][:, :3]})
    members = [[] for _ in groups]
    for c in cols:
        h, s, v = hsv(c)
        for i, (test, ramp) in enumerate(groups):
            if test(c, h * 360, s, v):
                members[i].append(c)
                break
    out = a.copy()
    for (test, ramp), cs in zip(groups, members):
        if not cs or ramp is None:
            continue
        ls = [lum(c) for c in cs]
        lo, hi = min(ls), max(ls)
        for c, l in zip(cs, ls):
            t = 0.5 if hi - lo < 1 else (l - lo) / (hi - lo)
            new = ramp[min(len(ramp) - 1, int(t * (len(ramp) - 1) + 0.5))]
            m = (a[..., 0] == c[0]) & (a[..., 1] == c[1]) & (a[..., 2] == c[2]) & (a[..., 3] > 0)
            out[m, :3] = new
    return Image.fromarray(out).copy()


def outline_edges(im, col):
    """Gives every opaque edge pixel that borders transparency the outline colour (after something was cut away)."""
    a = np.array(im)
    op = a[..., 3] > 0
    edge = op & ~(np.roll(op, 1, 0) & np.roll(op, -1, 0) & np.roll(op, 1, 1) & np.roll(op, -1, 1))
    return edge


def trim_hat(sheet, is_hat, outline, keep=1):
    """Cuts a wide brim back to the crown: in each frame, the hat's pixels (and the outline round them) wider than
    the face under it are cleared, and the new edge outlined. What is left is the crown with a turned-up band."""
    a = np.array(sheet)
    H, W = a.shape[:2]
    for row in range(H // 48):
        for col in range(4):
            y0, x0 = row * 48, col * 24
            f = a[y0:y0 + 48, x0:x0 + 24]
            hat = np.zeros(f.shape[:2], bool)
            for y in range(20):                   # a hat is on the head: its colours lower down are clothes
                for x in range(24):
                    if f[y, x, 3] and is_hat(tuple(int(v) for v in f[y, x, :3])):
                        hat[y, x] = True
            ys, xs = np.nonzero(hat)
            if not len(ys):
                continue
            hb = ys.max()
            # the face just under the hat: its left and right ends over the next three rows
            below = f[hb + 1:hb + 4, :, 3] > 0
            cs = np.nonzero(below.any(axis=0))[0]
            if not len(cs):
                continue
            fx0, fx1 = cs.min() + keep, cs.max() - keep
            for y in range(0, hb + 1):
                for x in range(24):
                    if (x < fx0 or x > fx1) and f[y, x, 3]:
                        f[y, x] = 0
            # re-outline the cut sides and top of what is left
            op = f[..., 3] > 0
            for y in range(0, hb + 1):
                for x in range(24):
                    if op[y, x] and (x == 0 or x == 23 or not op[y, x - 1] or not op[y, x + 1] or y == 0 or not op[y - 1, x]):
                        f[y, x, :3] = outline
            a[y0:y0 + 48, x0:x0 + 24] = f
    return Image.fromarray(a).copy()


def wren():
    # Saffi re-keyed to the portrait: grey fur with a white muzzle and chest, an olive jacket, a blue streak in her
    # head-fur, a map case on her hip
    OUT = (36, 22, 30)
    fur = [(52, 50, 64), (78, 78, 94), (104, 106, 122), (132, 136, 150), (160, 164, 178), (186, 190, 202)]
    pale = [(196, 198, 208), (222, 224, 230), (244, 244, 248)]
    olive = [(44, 46, 20), (66, 70, 28), (90, 94, 38), (114, 118, 50), (140, 142, 66)]
    groups = [
        (lambda c, h, s, v: v < 0.24, None),                                            # outlines stay
        (lambda c, h, s, v: near(h, 85, 110) and s > 0.3, None),                        # her green eyes stay
        (lambda c, h, s, v: near(h, 30, 80) and s < 0.22 and v < 0.55, olive),          # the dress -> olive jacket
        (lambda c, h, s, v: near(h, 0, 15) and s > 0.4 and v > 0.85, None),             # blush stays
        (lambda c, h, s, v: near(h, 15, 40) and v > 0.75, pale),                        # cream chest, muzzle, ears
        (lambda c, h, s, v: near(h, 340, 30) and v < 0.45 and s > 0.4, fur[:3]),        # fur shadows
        (lambda c, h, s, v: near(h, 340, 30), fur),                                     # fur
    ]
    sheet = rekey(Image.open(os.path.join(ART, 'npc_saffi.png')), groups)
    case, strap, pencil = (150, 104, 60), (96, 66, 40), (232, 196, 92)
    blue, blue_l = (58, 100, 180), (110, 160, 226)
    for col, row, x0, y0 in cells(sheet):
        bb = opaque_bbox(sheet, x0, y0, 24, 48)
        if not bb:
            continue
        bx0, by0, bx1, by1 = bb
        cx = (bx0 + bx1) // 2
        if col != 1:                              # the blue streak swept over her brow
            put(sheet, [(cx - 1, by0 + 8), (cx, by0 + 8), (cx, by0 + 9)], blue); put(sheet, [(cx + 1, by0 + 9)], blue_l)
        else:
            put(sheet, [(cx, by0 + 8), (cx, by0 + 9), (cx, by0 + 10), (cx + 1, by0 + 11)], blue)
        hip = by0 + 30
        if col == 0:                              # the map case on her hip, on its strap across the chest
            rect(sheet, bx1 - 5, hip, bx1 - 3, hip + 3, case); put(sheet, [(bx1 - 5, hip + 3), (bx1 - 3, hip + 3)], strap)
            for i in range(7):
                put(sheet, [(bx0 + 7 + i, by0 + 21 + i // 2)], strap)
        elif col == 3:
            rect(sheet, cx - 1, hip, cx + 1, hip + 3, case); put(sheet, [(cx - 1, hip + 3)], strap)
        elif col == 2:
            rect(sheet, cx - 1, hip, cx + 1, hip + 3, case)
        elif col == 1:
            for i in range(7):
                put(sheet, [(bx0 + 7 + i, by0 + 21 + i // 2)], strap)
    return sheet, Image.open(os.path.join(ART, 'portrait_wren.png'))


def tavrin():
    # Vzz'ket re-keyed to the portrait: sage-green scales whose lit strands go pale mint (his crest), an orange
    # jacket over a cream shirt, and the too-big spear
    sage = [(58, 86, 66), (90, 124, 92), (124, 160, 120), (164, 194, 150), (208, 226, 186), (236, 244, 218)]
    orange = [(104, 40, 22), (150, 62, 28), (196, 92, 34), (230, 128, 46), (248, 166, 76)]
    cream = [(96, 78, 66), (146, 126, 104), (196, 180, 150), (230, 220, 194)]
    groups = [
        (lambda c, h, s, v: v < 0.24, None),
        (lambda c, h, s, v: near(h, 0, 20) and s > 0.45 and v > 0.85, None),            # blush
        (lambda c, h, s, v: near(h, 33, 46) and s > 0.45 and v > 0.5, sage),            # scales and crest
        (lambda c, h, s, v: near(h, 340, 360) or (near(h, 0, 4) and s > 0.55), orange), # the red cloth -> jacket
        (lambda c, h, s, v: near(h, 0, 16) and s < 0.45, cream),                        # pink leather -> cream shirt
    ]
    sheet = rekey(Image.open(os.path.join(ART, 'npc_vzzket.png')), groups)
    shaft, tip = (146, 104, 64), (206, 212, 224)
    for col, row, x0, y0 in cells(sheet):
        bb = opaque_bbox(sheet, x0, y0, 24, 48)
        if not bb:
            continue
        bx0, by0, bx1, by1 = bb
        sx = {0: bx1 + 1, 1: bx0 - 2, 2: bx0 + 2, 3: bx1 - 2}[col]   # his spear, taller than he is
        sx = max(x0, min(x0 + 23, sx))
        if col in (0, 1):
            for y in range(y0 + 3, by1 - 1):
                put(sheet, [(sx, y)], shaft)
            put(sheet, [(sx, y0), (sx, y0 + 1), (sx, y0 + 2)], tip)
    return sheet, Image.open(os.path.join(ART, 'portrait_tavrin.png'))


def zaas_groups(skin, hat, cloth, cloth_dark=None):
    return [
        (lambda c, h, s, v: v < 0.22, None),
        (lambda c, h, s, v: near(h, 5, 15) and s < 0.5 and v > 0.85, None),            # blush
        (lambda c, h, s, v: near(h, 155, 200) and s > 0.3, skin),                       # teal skin
        (lambda c, h, s, v: near(h, 14, 32) and s > 0.5 and v > 0.66, hat),             # straw hat
        (lambda c, h, s, v: near(h, 355, 22) and s > 0.45, cloth),                      # brown overalls
    ]


def moro():
    # Zaas re-keyed: red skin, her floppy hat in fisherman's yellow (every tone of it on the head), the overalls a
    # dark vest, a cream sweater collar, and his rod
    red = [(92, 26, 30), (140, 40, 40), (186, 62, 54), (218, 92, 74), (240, 128, 104)]
    yellow = [(122, 70, 16), (172, 110, 24), (214, 150, 36), (240, 186, 60), (252, 214, 110), (255, 236, 170)]
    vest = [(30, 30, 42), (44, 46, 62), (60, 64, 84), (80, 86, 108), (104, 110, 132)]
    def which(c, h, s_, v, fx, fy, col):
        if v < 0.22:
            return None
        if near(h, 5, 15) and s_ < 0.5 and v > 0.85:
            return None                           # blush
        if near(h, 150, 200) and s_ > 0.3:
            return 'skin'
        if near(h, 355, 40) and s_ > 0.4:
            return 'hat' if fy < 22 and (near(h, 3, 40)) else 'vest'
        return None
    sheet = rekey_px(Image.open(os.path.join(ART, 'npc_zaas.png')), {'skin': red, 'hat': yellow, 'vest': vest}, which)
    # (a knit cap to match the portrait was tried on 30 Nov, _knit_cap below; Zachary preferred the floppy hat, so
    # it isn't used: a proper cap needs drawing by hand)
    sweater, rod = (226, 214, 190), (150, 112, 70)
    for col, row, x0, y0 in cells(sheet):
        bb = opaque_bbox(sheet, x0, y0, 24, 48)
        if not bb:
            continue
        if col == 0:
            for i in range(26):
                put(sheet, [(min(x0 + 23, bb[2] + 1), bb[3] - 3 - i)], rod)
    return sheet, Image.open(os.path.join(ART, 'portrait_moro.png'))


# Moro's knit cap (30 Nov, Zachary: match the portrait's mustard watch cap, not Zaas's floppy hat). The hat's crown
# sits on top of his head and its brim droops down past his eyes at the sides, so in every frame: the whole hat
# comes off (every yellow pixel), and so does the outline that only bordered it; the cap goes on where the crown
# was, its folded band at the crown's lower edge in the middle of his head (above his eyes), as wide as his head,
# a rounded crown with knitted ribs, corners cut at 45 degrees. Nothing below the band is touched.
CAP = [(110, 52, 16), (160, 84, 22), (204, 116, 32), (232, 150, 48), (246, 182, 80), (252, 212, 130)]


def _knit_cap(sheet, yellow):
    a = np.array(sheet).copy()
    ys = {tuple(c) for c in yellow}
    out_c = (70, 32, 12)
    for col, row, x0, y0 in cells(sheet):
        f = a[y0:y0 + 48, x0:x0 + 24]
        hat = np.array([[f[y, x, 3] > 0 and tuple(f[y, x, :3]) in ys for x in range(24)] for y in range(48)])
        if not hat.any():
            continue
        lit = lambda y, x: 0 <= y < 48 and 0 <= x < 24 and f[y, x, 3] > 0 and not hat[y, x] and f[y, x, :3].max() >= 90
        # the head's middle columns: where the face is, just under the crown
        body_cols = [x for x in range(24) if any(lit(y, x) for y in range(48))]
        hat_cols = [x for x in range(24) if hat[:, x].any()]
        mid = (min(hat_cols) + max(hat_cols)) // 2
        # the crown's lower edge in the middle of the head: the lowest hat row over the middle five columns
        bottom = max(int(np.nonzero(hat[:, x])[0].max()) for x in range(mid - 2, mid + 3) if hat[:, x].any())
        # the head's width a little under the crown's edge (its widest row there, the tentacles not yet spread)
        spans = [[x for x in range(24) if lit(y, x)] for y in range(bottom + 1, bottom + 5)]
        spans = [sp for sp in spans if sp]
        if not spans:
            continue
        lo = min(min(sp) for sp in spans) - 1
        hi = max(max(sp) for sp in spans) + 1
        if hi - lo > 13:
            lo, hi = mid - 6, mid + 6
        if hi - lo < 11:
            lo, hi = mid - 5, mid + 5
        # the hat off, and the outline that only bordered it (a dark pixel with nothing lit beside it)
        dark_by_hat = []
        for y in range(48):
            for x in range(24):
                if f[y, x, 3] > 0 and not hat[y, x] and f[y, x, :3].max() < 90:
                    near_hat = any(0 <= y + dy < 48 and 0 <= x + dx < 24 and hat[y + dy, x + dx]
                                   for dx in (-1, 0, 1) for dy in (-1, 0, 1))
                    near_lit = any(lit(y + dy, x + dx) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
                    if near_hat and not near_lit:
                        dark_by_hat.append((y, x))
        f[hat] = 0
        for y, x in dark_by_hat:
            f[y, x] = 0
        # the brim's shading left in lines beside his face: dark pixels outside the head with nothing lit above or below
        for y in range(bottom + 1, min(48, bottom + 8)):
            for x in range(24):
                if (x < lo or x > hi) and f[y, x, 3] > 0 and f[y, x, :3].max() < 90 and not lit(y - 1, x) and not lit(y + 1, x):
                    f[y, x] = 0
        f[:bottom - 8] = 0                              # nothing of the old hat above the cap
        # and no specks of it left floating: any little piece not joined to the rest of him
        from scipy import ndimage as _nd
        lab, n = _nd.label(f[:, :, 3] > 0, structure=np.ones((3, 3)))
        if n > 1:
            sizes = _nd.sum(np.ones_like(lab), lab, range(1, n + 1))
            keep = 1 + int(np.argmax(sizes))
            for k in range(1, n + 1):
                if k != keep and sizes[k - 1] <= 8:
                    f[lab == k] = 0
        # the cap: band = the two rows at the crown's lower edge; crown above, eight rows in all with the band
        band = bottom - 1
        top = band - 6
        for y in range(top, band + 2):
            inset = {0: 3, 1: 2, 2: 1}.get(y - top, 0)
            xa, xb = lo + inset, hi - inset
            if y >= band:
                xa, xb = lo - (1 if y == band else 0), hi + (1 if y == band else 0)
            for x in range(max(0, xa), min(23, xb) + 1):
                edge = x in (xa, xb) or y == top or y == band + 1
                if edge:
                    c = out_c
                elif y == band:
                    c = CAP[2] if x % 2 else CAP[3]
                else:
                    l = 1 if x < (lo + hi) / 2 else 0
                    c = CAP[3 + l] if x % 2 else CAP[2 + l]
                    if y == top + 1:
                        c = CAP[5] if x < (lo + hi) / 2 else CAP[4]
                f[y, x, :3] = c
                f[y, x, 3] = 255
        a[y0:y0 + 48, x0:x0 + 24] = f
    return Image.fromarray(a).copy()


# Ilvessa's bun (30 Nov, Zachary: match the portrait, where her waves are pinned up in a low bun at the back). From
# behind, a round knot of her cream hair low on the back of her head; from the side, the same knot standing out
# behind it; from the front it's hidden. Straight and 45-degree edges, as the game's other small shapes.
def _bun(sheet, hair, outline):
    a0 = np.array(sheet)
    for col, row, x0, y0 in cells(sheet):
        if col == 0:
            continue
        bb = opaque_bbox(sheet, x0, y0, 24, 48)
        if not bb:
            continue
        top = bb[1]
        yb = top + 7                                   # the knot's top row: low on the back of her head
        xs = [x for x in range(x0, x0 + 24) if a0[yb + 2, x, 3] > 0]
        if not xs:
            continue
        if col == 1:
            bx0 = (min(xs) + max(xs)) // 2 - 3
        elif col == 2:                                 # facing left: the back of her head is on the right
            bx0 = max(xs) - 4
        else:
            bx0 = min(xs) - 2
        # a rounded knot: 7 x 6, the corners cut two pixels deep, outlined in her darkest hair so it sits in her waves
        shape = {0: (2, 4), 1: (1, 5), 2: (0, 6), 3: (0, 6), 4: (1, 5), 5: (2, 4)}
        for dy, (xa, xb) in shape.items():
            for dx in range(xa, xb + 1):
                edge = dx in (xa, xb) or dy in (0, 5)
                if edge:
                    c = hair[0]
                elif dy <= 2 and dx <= 3:
                    c = hair[4]
                elif dy <= 3:
                    c = hair[3]
                else:
                    c = hair[2]
                put(sheet, [(bx0 + dx, yb + dy)], c)
        put(sheet, [(bx0 + 2, yb + 1)], hair[5])
        for (dx, dy) in ((2, 3), (3, 3), (4, 2)):    # the coil
            put(sheet, [(bx0 + dx, yb + dy)], hair[1])
    return sheet


def rekey_px(im, ramps, which):
    """Like rekey, but each pixel picks its group by place as well as colour: which(c, h_deg, s, v, fx, fy, col) gives a
    key of ramps (or None to keep it). fx, fy are its place in its 24 x 48 frame; col the frame's direction."""
    a = np.array(im.convert('RGBA'))
    H, W = a.shape[:2]
    key = np.full((H, W), None, object)
    seen = {}
    for y in range(H):
        for x in range(W):
            if not a[y, x, 3]:
                continue
            c = tuple(int(v) for v in a[y, x, :3])
            h, s_, v = hsv(c)
            k = which(c, h * 360, s_, v, x % 24, y % 48, x // 24)
            if k is not None:
                key[y, x] = k
                seen.setdefault(k, set()).add(c)
    out = a.copy()
    for k, cs in seen.items():
        ramp = ramps[k]
        ls = {c: lum(c) for c in cs}
        lo, hi = min(ls.values()), max(ls.values())
        for y in range(H):
            for x in range(W):
                if key[y, x] == k:
                    c = tuple(int(v) for v in a[y, x, :3])
                    t = 0.5 if hi - lo < 1 else (ls[c] - lo) / (hi - lo)
                    out[y, x, :3] = ramp[min(len(ramp) - 1, int(t * (len(ramp) - 1) + 0.5))]
    return Image.fromarray(out).copy()


def garo():
    # Ooma (the station's other hooded Scyldar) re-keyed: her hood becomes his tall bald lilac mantle, her face lilac
    # too, the robe his maroon coat with dull brass trim, and the duskwood staff hung with a crystal shard
    lilac = [(56, 38, 80), (84, 60, 116), (116, 88, 152), (148, 118, 184), (182, 154, 210), (214, 194, 232)]
    maroon = [(46, 16, 26), (72, 26, 36), (100, 38, 48), (128, 54, 62), (156, 76, 82)]
    brass = [(96, 70, 36), (150, 116, 60), (190, 156, 92), (220, 196, 130)]
    HEAD = 17                                     # rows of the frame the hood covers
    def which(c, h, s_, v, fx, fy, col):
        if v < 0.2:
            return None
        if near(h, 340, 360) or near(h, 0, 5):
            return 'skin'                         # her pink face and tentacles
        if near(h, 280, 335):
            return 'mantle' if fy < HEAD else 'coat'
        if near(h, 25, 55):
            return 'mantle' if fy < HEAD - 2 else 'brass'
        return None
    sheet = rekey_px(Image.open(os.path.join(ART, 'npc_ooma.png')), {'skin': lilac, 'mantle': lilac[1:], 'coat': maroon, 'brass': brass}, which)
    staff, shard, shard_l = (104, 76, 62), (170, 130, 240), (226, 210, 255)
    for col, row, x0, y0 in cells(sheet):
        bb = opaque_bbox(sheet, x0, y0, 24, 48)
        if not bb or col == 1:
            continue
        sx = {0: bb[2] + 1, 2: bb[0] + 1, 3: bb[2] - 1}[col]
        sx = max(x0, min(x0 + 23, sx))
        for y in range(bb[1] + 14, bb[3] + 1):
            put(sheet, [(sx, y)], staff)
        put(sheet, [(sx, bb[1] + 12), (sx, bb[1] + 13)], shard); put(sheet, [(sx, bb[1] + 12)], shard_l)
    return sheet, Image.open(os.path.join(ART, 'portrait_garo.png'))


def ilvessa():
    # Evarra re-keyed by place: the lilac and white of her hair turn cream (her own shading kept), her face and hands
    # mauve, the khaki dress a long navy coat; a small bun on the crown; the beacon key on its cord
    mauve = [(96, 52, 72), (134, 80, 102), (170, 110, 134), (198, 140, 160), (222, 172, 186)]
    cream = [(122, 98, 78), (170, 148, 118), (206, 188, 156), (232, 220, 194), (248, 242, 224)]
    navy = [(26, 28, 46), (38, 42, 66), (52, 58, 88), (70, 78, 112), (92, 100, 136)]
    FACE = {0: (7, 17, 12, 21), 2: (2, 10, 11, 20), 3: (13, 21, 11, 20)}       # x0, x1, y0, y1 of the face
    def which(c, h, s_, v, fx, fy, col):
        if v < 0.25 or near(h, 200, 270):
            return None                           # outlines, her blue eyes
        hairy = (s_ < 0.13 and v > 0.7) or (near(h, 280, 345) and s_ >= 0.15)
        if hairy:
            if fy >= 25:
                return 'skin' if s_ >= 0.13 else None
            if fy >= 22:
                # the bob's ends lie on her shoulders: with her new head they are part of her coat, but her neck stays
                neck = {0: (9, 14), 1: (9, 14), 2: (8, 12), 3: (11, 15)}[col]
                if neck[0] <= fx <= neck[1] and fy <= 24:
                    return 'skin' if s_ >= 0.13 else None
                return 'coat'
            box = FACE.get(col)
            if box and box[0] <= fx <= box[1] and box[2] <= fy <= box[3]:
                return 'skin' if s_ >= 0.13 else None
            return 'hair'
        if near(h, 20, 60) and s_ < 0.3 and v < 0.62:
            return 'coat'
        return None
    sheet = rekey_px(Image.open(os.path.join(ART, 'npc_evarra.png')), {'skin': mauve, 'hair': cream, 'coat': navy}, which)
    # her own head (30 Nov): Owen's, drawn by the game's artist, its soft waves cream, the skin mauve
    # (villager_heads2.py), so she can't be mistaken for Evarra
    import villager_heads2 as VH2
    hair = [(96, 70, 60), (150, 128, 102), (190, 170, 138), (220, 206, 176), (240, 232, 208), (252, 248, 234)]
    don = np.array(Image.open(os.path.join(ART, 'npc_owen.png')).convert('RGBA'))
    quill = np.array(Image.open(os.path.join(ART, 'npc_quill.png')).convert('RGBA'))
    sheet = Image.fromarray(VH2.transplant(
        np.array(sheet), don,
        lambda c: (320 <= VH2.hsv(c)[0] or VH2.hsv(c)[0] <= 10) and VH2.hsv(c)[1] > 0.2 and VH2.hsv(c)[2] > 0.55,
        lambda c: 12 <= VH2.hsv(c)[0] <= 35 and VH2.hsv(c)[2] > 0.75,
        {c: 9 for c in range(4)}, {c: 10 for c in range(4)}, hair, mauve, neck_rows=0,
        outline_col=(56, 31, 42), dark_lines_to_skin=True)).copy()     # (her hair covers her ears)
    sheet = _bun(sheet, hair, (56, 31, 42))
    key, cord = (230, 196, 90), (70, 52, 40)
    for col, row, x0, y0 in cells(sheet):
        bb = opaque_bbox(sheet, x0, y0, 24, 48)
        if bb and col == 0:                       # the beacon key on its cord
            cx = (bb[0] + bb[2]) // 2
            put(sheet, [(cx, bb[1] + 24), (cx, bb[1] + 25)], cord); put(sheet, [(cx, bb[1] + 26), (cx, bb[1] + 27)], key)
    return sheet, Image.open(os.path.join(ART, 'portrait_ilvessa.png'))


def okko():
    # Tikka's plum body -> a warm chestnut brown; the orange straps -> red flannel
    rules = [
        (lambda h, s, v: near(h, 300, 345) and v < 0.2, lambda h, s, v: (20, s * 0.8, v)),
        (lambda h, s, v: near(h, 300, 345), lambda h, s, v: (354, s * 1.05, v * 0.82)),                   # body -> maroon
        (lambda h, s, v: near(h, 10, 45) and s > 0.4, lambda h, s, v: (30, 0.8, min(1, v * 1.05))),             # straps -> orange overalls
        (lambda h, s, v: near(h, 345, 360) or near(h, 0, 9), lambda h, s, v: (6, s, v * 0.9)),
    ]
    sheet = remap(Image.open(os.path.join(ART, 'npc_tikka.png')), rules)
    handle, head = (166, 120, 72), (196, 202, 214)
    for col, row, x0, y0 in cells(sheet):
        bb = opaque_bbox(sheet, x0, y0, 24, 48)
        if not bb:
            continue
        bx0, by0, bx1, by1 = bb
        if col in (1, 0):                         # two axe handles over his back (seen over the shoulders)
            for i in range(7):
                put(sheet, [(bx0 + 2 + i // 2, by0 + 12 - i), (bx1 - 2 - i // 2, by0 + 12 - i)], handle)
            put(sheet, [(bx0, by0 + 5), (bx0 + 1, by0 + 5), (bx0 + 1, by0 + 4), (bx1, by0 + 5), (bx1 - 1, by0 + 5), (bx1 - 1, by0 + 4)], head)
        put(sheet, [(bx0 + 8, by0 + 2), (bx0 + 12, by0 + 1)], (226, 196, 140))       # sawdust
    port = remap(Image.open(os.path.join(ART, 'portrait_tikka.png')), rules)
    for k in range(port.width // 192):
        ox = k * 192
        for i in range(30):                       # an axe handle over the shoulder
            put(port, [(ox + 150 + i // 3, 150 - i * 2), (ox + 151 + i // 3, 150 - i * 2), (ox + 150 + i // 3, 151 - i * 2)], handle)
        rect(port, ox + 156, 82, ox + 170, 92, head); rect(port, ox + 156, 82, ox + 170, 83, (240, 244, 250))
        for (x, y) in ((70, 30), (96, 22), (118, 34)):
            rect(port, ox + x, y, ox + x + 2, y + 1, (226, 196, 140))
    return sheet, port


def corvin():
    # Quill re-keyed: jade skin, a plum coat with gold rings and a watch chain, his dark hair kept
    sheet_rules = [
        (lambda h, s, v: v < 0.22, lambda h, s, v: (h, s, v)),
        (lambda h, s, v: near(h, 140, 170), lambda h, s, v: (176, min(1, s * 1.8), min(1, v * 1.15))),   # skin -> teal-grey
        (lambda h, s, v: near(h, 15, 50) and v > 0.5, lambda h, s, v: (346, 0.5, v * 0.5), (0.40, 1.0)),  # shirt -> maroon coat
    ]
    sheet = remap(Image.open(os.path.join(ART, 'npc_quill.png')), sheet_rules, 48)
    # his own head (30 Nov): Artie's, drawn by the game's artist, his tousled waves burgundy, his skin teal, with
    # Quill's pointed ears (villager_heads2.py), so he can't be mistaken for Quill
    import villager_heads2 as VH2
    burgundy = [(40, 14, 26), (64, 24, 40), (90, 36, 54), (118, 52, 70), (148, 74, 90), (176, 100, 112)]
    teal = [(64, 137, 132), (97, 153, 149), (98, 191, 185), (158, 220, 216), (196, 238, 234)]
    don = np.array(Image.open(os.path.join(ART, 'npc_artie.png')).convert('RGBA'))
    quill = np.array(Image.open(os.path.join(ART, 'npc_quill.png')).convert('RGBA'))
    sheet = Image.fromarray(VH2.transplant(
        np.array(sheet), don,
        lambda c: 150 <= VH2.hsv(c)[0] <= 200 and VH2.hsv(c)[2] > 0.55, None,
        {c: 9 for c in range(4)}, {c: 10 for c in range(4)}, burgundy, teal, neck_rows=0, ears=quill,
        ear_skin=lambda c: 140 <= VH2.hsv(c)[0] <= 200 and VH2.hsv(c)[1] > 0.1 and VH2.hsv(c)[2] > 0.3,
        outline_col=(30, 14, 24), don_faces=VH2.ARTIE_FACES, face_hue=lambda h: 10 <= h <= 35,
        dark_lines_to_skin=True, dark_to=(30, 34, 44))).copy()
    gold = (236, 200, 90)
    for col, row, x0, y0 in cells(sheet):
        bb = opaque_bbox(sheet, x0, y0, 24, 48)
        if bb and col == 0:
            put(sheet, [(bb[0] + 1, bb[1] + 30), (bb[2] - 1, bb[1] + 30), ((bb[0] + bb[2]) // 2, bb[1] + 24)], gold)
    port_rules = [
        (lambda h, s, v: v < 0.2, lambda h, s, v: (h, s, v)),
        (lambda h, s, v: near(h, 40, 60) and s < 0.3, lambda h, s, v: (150, 0.32 + s, v * 0.86)),         # pale skin -> jade
        (lambda h, s, v: near(h, 0, 40) and v > 0.55, lambda h, s, v: (300, 0.40, v * 0.62), (0.72, 1.0)),  # shirt -> coat
        (lambda h, s, v: near(h, 15, 35) and v > 0.55, lambda h, s, v: (150, 0.40, v * 0.80), (0.0, 0.72)),  # skin shadows
    ]
    port = remap(Image.open(os.path.join(ART, 'portrait_quill.png')), port_rules, 192)
    for k in range(port.width // 192):
        ox = k * 192
        for (x, y) in ((70, 168), (78, 170), (116, 168)):
            rect(port, ox + x, y, ox + x + 5, y + 3, gold)
        rect(port, ox + 94, 150, ox + 96, 191, gold)                    # a gold watch chain down the coat
    return sheet, port


MAKERS = {'wren': wren, 'tavrin': tavrin, 'okko': okko, 'moro': moro, 'garo': garo, 'ilvessa': ilvessa, 'corvin': corvin}


if __name__ == '__main__':
    made = {}
    for key, make in MAKERS.items():
        sheet, port = make()
        sheet.save(os.path.join(ART, 'npc_%s.png' % key))
        if '--portraits' in sys.argv:            # Zachary's pack (29 Nov) supplies the real ones: see the docstring
            port.save(os.path.join(ART, 'portrait_%s.png' % key))
        made[key] = (sheet, port)
    hand = os.path.join(ART, 'hand_edited.txt')
    lines = open(hand).read().splitlines()
    for key in MAKERS:
        for f in ('npc_%s.png' % key, 'portrait_%s.png' % key):
            if f not in lines:
                lines.append(f)
    open(hand, 'w').write('\n'.join(lines) + '\n')
    if '--preview' in sys.argv:
        out = sys.argv[sys.argv.index('--preview') + 1]
        W = Image.new('RGBA', (7 * 200, 250 + 192 * 2), (60, 66, 80, 255))
        for i, (key, (sheet, port)) in enumerate(made.items()):
            W.alpha_composite(sheet, (i * 200, 0))
            W.alpha_composite(port.crop((0, 0, 192, 192)), (i * 200, 250))
            W.alpha_composite(port.crop((192 * 3, 0, 192 * 4, 192)), (i * 200, 250 + 192))
        W.save(out)
    print('villagers:', ', '.join(MAKERS))
