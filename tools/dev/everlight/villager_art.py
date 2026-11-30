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

def wren():
    # Saffi's warm brown fur -> grey with a cool cast; her olive dress -> teal; the cream chest and muzzle stay pale
    rules = [
        (lambda h, s, v: v < 0.30 and (near(h, 330, 30)), lambda h, s, v: (250, s * 0.35, v * 1.05)),     # outlines and darks
        (lambda h, s, v: near(h, 345, 22) and s > 0.28, lambda h, s, v: (220, 0.07 + s * 0.08, min(1, v * 1.08))),  # fur
        (lambda h, s, v: near(h, 35, 100) and s < 0.3 and v < 0.6, lambda h, s, v: (60, 0.48, v * 1.0)),  # dress -> olive jacket
        (lambda h, s, v: near(h, 18, 40) and v > 0.7, lambda h, s, v: (40, s * 0.45, min(1, v * 1.02))),    # chest, muzzle
    ]
    sheet = remap(Image.open(os.path.join(ART, 'npc_saffi.png')), rules)
    case, strap, pencil = (150, 104, 60), (96, 66, 40), (232, 196, 92)
    for col, row, x0, y0 in cells(sheet):
        bb = opaque_bbox(sheet, x0, y0, 24, 48)
        if not bb:
            continue
        bx0, by0, bx1, by1 = bb
        hip = by0 + 30
        if col in (0, 3):                         # the map case on her right hip (left of the picture facing down)
            hx = bx1 - 4 if col == 0 else bx1 - 6
            rect(sheet, hx, hip, hx + 3, hip + 4, case); put(sheet, [(hx, hip), (hx + 3, hip + 4)], strap)
        if col in (0, 1):                         # the harness strap across the chest
            for i in range(6):
                put(sheet, [(bx0 + 7 + i, by0 + 22 + i // 2)], strap)
        if col == 2:
            put(sheet, [(bx0 + 10, by0 + 4), (bx0 + 11, by0 + 3), (bx0 + 12, by0 + 2)], pencil)
        if col != 1:                              # the blue streak in her headfur
            put(sheet, [(bx0 + 8, by0 + 6), (bx0 + 9, by0 + 6), (bx0 + 10, by0 + 5), (bx0 + 9, by0 + 7)], (70, 120, 200))
            put(sheet, [(bx0 + 10, by0 + 6)], (120, 170, 230))
    import villager_heads as VH                   # her olive hood, bunched round her neck
    hood = {'O': (40, 42, 20), 'h': (72, 82, 32), 'i': (102, 114, 46), 'j': (132, 144, 62)}
    sheet = VH.apply(sheet, {'down': VH.WREN_HOOD_DOWN, 'up': VH.WREN_HOOD_UP, 'left': VH.WREN_HOOD_LEFT}, hood,
                     {'down': 19, 'up': 18, 'left': 19})
    port = remap(Image.open(os.path.join(ART, 'portrait_saffi.png')), rules)
    for k in range(port.width // 192):
        ox = k * 192
        for i in range(14):                       # the pencil tucked behind her ear
            put(port, [(ox + 126 + i, 40 + i // 2), (ox + 126 + i, 41 + i // 2)], pencil)
        put(port, [(ox + 140, 47), (ox + 141, 47)], (60, 50, 50))
        for i in range(40):                       # the harness strap
            put(port, [(ox + 52 + i, 160 + i // 3), (ox + 52 + i, 161 + i // 3), (ox + 52 + i, 162 + i // 3)], strap)
    return sheet, port


def tavrin():
    # Vzz'ket's gold scales -> a young olive green; the red cloth -> the blue tarp of his cape; leather a bronze tone
    rules = [
        (lambda h, s, v: v < 0.22, lambda h, s, v: (h, s, v)),
        (lambda h, s, v: near(h, 30, 52) and s > 0.45, lambda h, s, v: (150 - (v > 0.8) * 60, 0.22 + (v < 0.6) * 0.06, min(1, v * 0.92))),     # scales -> sage, crest paler
        (lambda h, s, v: near(h, 335, 10) and s > 0.45, lambda h, s, v: (30, min(1, s * 1.15), min(1, v * 1.35))),       # red cloth -> his orange jacket
        (lambda h, s, v: near(h, 0, 30) and s <= 0.45, lambda h, s, v: (28, min(1, s * 1.25), v * 1.05)),  # leather -> bronze
    ]
    sheet = remap(Image.open(os.path.join(ART, 'npc_vzzket.png')), rules)
    import villager_heads as VH                   # his own head: a young lizard's face, the pale crest swept back
    pal = {'O': (28, 40, 34), 'a': (52, 92, 72), 'b': (80, 128, 96), 'c': (112, 160, 122), 'd': (148, 190, 148),
           'e': (186, 216, 176), 'h': (150, 170, 140), 'i': (190, 204, 170), 'j': (222, 230, 202), 'k': (246, 248, 228),
           'W': (236, 246, 236), 'P': (24, 30, 30), 'r': (226, 140, 118), 'm': (44, 66, 52)}
    sheet = VH.apply(sheet, {'down': VH.TAV_DOWN, 'up': VH.TAV_UP, 'left': VH.TAV_LEFT}, pal, 1, below=True)
    shaft, tip = (146, 104, 64), (206, 212, 224)
    for col, row, x0, y0 in cells(sheet):
        bb = opaque_bbox(sheet, x0, y0, 24, 48)
        if not bb:
            continue
        bx0, by0, bx1, by1 = bb
        sx = {0: bx1 + 1, 1: bx0 - 2, 2: bx0 + 2, 3: bx1 - 2}[col]   # his too-big spear, taller than he is
        sx = max(x0, min(x0 + 23, sx))
        for y in range(y0 + 1, by1 - 1):
            put(sheet, [(sx, y)], shaft)
        put(sheet, [(sx, y0), (sx, y0 + 1), (sx, y0 + 2)], tip)
    port = remap(Image.open(os.path.join(ART, 'portrait_vzzket.png')), rules)
    for k in range(port.width // 192):
        ox = k * 192
        for y in range(4, 192):
            put(port, [(ox + 170, y), (ox + 171, y)], shaft); put(port, [(ox + 172, y)], (96, 66, 40))
        rect(port, ox + 166, 0, ox + 175, 12, tip); rect(port, ox + 168, 0, ox + 173, 3, (250, 252, 255))
    return sheet, port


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


def scyldar(skin_h, skin_s, skin_v, hat_h, hat_s, hat_v, cloth_h, cloth_s=0.8, cloth_v=1.0):
    """Zaas re-keyed: her teal skin, her straw hat and her brown overalls each get a new colour."""
    return [
        (lambda h, s, v: v < 0.24, lambda h, s, v: (h, s, v)),
        (lambda h, s, v: near(h, 150, 200) and s > 0.12, lambda h, s, v: (skin_h, s * skin_s, v * skin_v)),   # skin
        (lambda h, s, v: near(h, 14, 34) and s > 0.5 and v > 0.68, lambda h, s, v: (hat_h, s * hat_s, v * hat_v)),  # hat
        (lambda h, s, v: near(h, 355, 20), lambda h, s, v: (cloth_h, s * cloth_s, v * cloth_v)),        # overalls
        (lambda h, s, v: near(h, 190, 240), lambda h, s, v: (h, s, v)),
    ]


def moro():
    # slate-blue skin, a yellow oilskin hat, navy overalls
    rules = scyldar(4, 1.45, 1.18, 38, 1.1, 1.0, 200, 0.35, 0.62)
    sheet = remap(Image.open(os.path.join(ART, 'npc_zaas.png')), rules)
    import villager_heads as VH                   # his own head: a red Scyldar in a knit beanie
    pal = {'O': (40, 14, 20), 'a': (90, 24, 30), 'b': (150, 44, 44), 'c': (200, 72, 62), 'd': (228, 108, 90),
           'e': (246, 150, 128), 'h': (150, 90, 20), 'i': (220, 148, 40), 'j': (244, 184, 70), 'k': (252, 220, 130),
           'W': (240, 236, 224), 'P': (30, 20, 30), 'w': (196, 120, 110), 'K': (170, 90, 20), 'L': (240, 170, 60)}
    sheet = VH.apply(sheet, {'down': VH.MORO_DOWN, 'up': VH.MORO_UP, 'left': VH.MORO_LEFT}, pal, 3)
    port = remap(Image.open(os.path.join(ART, 'portrait_zaas.png')), rules)
    rod = (150, 112, 70)
    for col, row, x0, y0 in cells(sheet):
        bb = opaque_bbox(sheet, x0, y0, 24, 48)
        if bb and col == 0:                       # never without a rod
            for i in range(30):
                put(sheet, [(min(x0 + 23, bb[2] + 1), bb[3] - 4 - i)], rod)
    return sheet, port


def garo():
    # pale, greyed old skin, a battered dark leather explorer's hat, dun clothes
    rules = scyldar(282, 0.62, 1.28, 282, 0.35, 0.78, 345)
    sheet = remap(Image.open(os.path.join(ART, 'npc_zaas.png')), rules)
    import villager_heads as VH                   # no hat: his tall lilac mantle, one eye clouded
    pal = {'O': (40, 24, 56), 'a': (70, 46, 96), 'b': (120, 86, 150), 'c': (162, 124, 190), 'd': (196, 164, 218),
           'e': (224, 200, 236), 'W': (240, 236, 224), 'P': (30, 20, 30), 'w': (140, 104, 170), 'C': (200, 206, 220),
           'K': (200, 150, 90), 'L': (240, 206, 140), 'h': (0, 0, 0), 'i': (0, 0, 0), 'j': (0, 0, 0), 'k': (0, 0, 0)}
    sheet = VH.apply(sheet, {'down': VH.GARO_DOWN, 'up': VH.GARO_UP, 'left': VH.GARO_LEFT}, pal, 3)
    port = remap(Image.open(os.path.join(ART, 'portrait_zaas.png')), rules)
    staff, shard = (104, 76, 62), (190, 150, 250)
    for col, row, x0, y0 in cells(sheet):
        bb = opaque_bbox(sheet, x0, y0, 24, 48)
        if not bb:
            continue
        sx = {0: bb[2] + 1, 1: bb[0] - 1, 2: bb[0] + 1, 3: bb[2] - 1}[col]
        sx = max(x0, min(x0 + 23, sx))
        for y in range(bb[1] + 8, bb[3] + 1):     # the duskwood staff hung with crystal shards
            put(sheet, [(sx, y)], staff)
        put(sheet, [(sx, bb[1] + 6), (sx, bb[1] + 7), (sx - 1, bb[1] + 7), (sx + 1, bb[1] + 7)], shard)
    for k in range(port.width // 192):
        ox = k * 192
        a = np.array(port.crop((ox, 0, ox + 192, 192)))
        # his nearer eye clouded: inside its white, the dark pupil goes milky (not the outline round it)
        y0, y1, x0, x1 = 68, 98, 82, 114
        sub = a[y0:y1, x0:x1]
        tot = sub[..., :3].astype(int).sum(axis=2)
        white = (tot > 640) & (sub[..., 3] > 0)
        ys, xs = np.nonzero(white)
        if len(xs) > 20:
            box = np.zeros_like(white); box[ys.min() + 2:ys.max() - 1, xs.min() + 2:xs.max() - 1] = True
            pupil = box & (tot < 260) & (sub[..., 3] > 0)
            sub[pupil, :3] = (176, 188, 204)
            sub[box & pupil & (np.arange(sub.shape[1])[None, :] % 3 == 0)] = (212, 220, 230, 255)
            a[y0:y1, x0:x1] = sub
        port.paste(Image.fromarray(a).copy(), (ox, 0))
        for i in range(4):                        # old claw scars across the shoulder
            for j in range(26):
                put(port, [(ox + 120 + i * 7 + j // 2, 150 + j), (ox + 121 + i * 7 + j // 2, 150 + j)], (70, 84, 80))
        for y in range(40, 192):
            put(port, [(ox + 176, y), (ox + 177, y), (ox + 178, y)], staff)
        rect(port, ox + 172, 30, ox + 182, 42, shard); rect(port, ox + 174, 28, ox + 180, 30, (240, 220, 255))
    return sheet, port


def ilvessa():
    # Evarra's lilac skin -> a deep elder's teal; the white hair stays; her clothes -> a long patched coat
    rules = [
        (lambda h, s, v: v < 0.24, lambda h, s, v: (h, s, v)),
        (lambda h, s, v: (near(h, 290, 350)) and s >= 0.18 and v > 0.5, lambda h, s, v: (334, min(1, s * 1.5), v * 0.78)),   # skin -> mauve
        (lambda h, s, v: near(h, 30, 60) and s < 0.3, lambda h, s, v: (232, 0.45, v * 0.58)),           # dress -> navy coat
        (lambda h, s, v: near(h, 320, 350) and v <= 0.5, lambda h, s, v: (232, 0.45, v * 0.75)),              # its shadows
    ]
    sheet = remap(Image.open(os.path.join(ART, 'npc_evarra.png')), rules)
    # her hair a clean cream (the portrait), not Evarra's lilac with its blue lights: only in the head band of a frame
    cream = [(150, 120, 96), (196, 170, 140), (226, 208, 180), (246, 236, 214)]
    def creamy(h, s_, v):
        c = cream[min(3, int(v * 4.2) - 1 if v > 0.3 else 0)]
        return tuple(x * 360 if i == 0 else x for i, x in enumerate(hsv(c)))
    sheet = remap(sheet, [
        (lambda h, s_, v: near(h, 200, 265) and v > 0.25, lambda h, s_, v: creamy(h, s_, max(0.55, v)), (0.0, 0.46)),
        (lambda h, s_, v: s_ < 0.32 and v > 0.5, lambda h, s_, v: creamy(h, s_, v), (0.0, 0.46)),
    ], 48)
    import villager_heads as VH                   # and up in a bun
    a_ = np.array(sheet)
    tops = {}
    for view, col in (('down', 0), ('up', 1), ('left', 2)):
        ys = np.nonzero(a_[:48, col * 24:(col + 1) * 24, 3].any(axis=1))[0]
        tops[view] = max(0, ys.min() - 4)
    pal = {'O': (90, 66, 56), 'h': (176, 148, 116), 'i': (214, 192, 160), 'j': (238, 224, 198), 'k': (252, 244, 226)}
    sheet = VH.apply(sheet, {'down': VH.ILV_BUN_DOWN, 'up': VH.ILV_BUN_DOWN, 'left': VH.ILV_BUN_LEFT}, pal, tops)
    key, cord = (230, 196, 90), (70, 52, 40)
    for col, row, x0, y0 in cells(sheet):
        bb = opaque_bbox(sheet, x0, y0, 24, 48)
        if bb and col == 0:                       # the beacon key on its cord
            cx = (bb[0] + bb[2]) // 2
            put(sheet, [(cx, bb[1] + 22), (cx, bb[1] + 23)], cord); put(sheet, [(cx, bb[1] + 24), (cx, bb[1] + 25)], key)
    port = remap(Image.open(os.path.join(ART, 'portrait_evarra.png')), rules)
    for k in range(port.width // 192):
        ox = k * 192
        for i in range(24):
            put(port, [(ox + 82 + i // 2, 150 + i), (ox + 110 - i // 2, 150 + i)], cord)
        rect(port, ox + 90, 172, ox + 101, 186, key); rect(port, ox + 94, 186, ox + 97, 191, key)
        rect(port, ox + 91, 173, ox + 93, 175, (255, 240, 180))
    return sheet, port


def corvin():
    # Quill re-keyed: jade skin, a plum coat with gold rings and a watch chain, his dark hair kept
    sheet_rules = [
        (lambda h, s, v: v < 0.22, lambda h, s, v: (h, s, v)),
        (lambda h, s, v: near(h, 140, 170), lambda h, s, v: (176, min(1, s * 1.8), min(1, v * 1.15))),   # skin -> teal-grey
        (lambda h, s, v: near(h, 15, 50) and v > 0.5, lambda h, s, v: (346, 0.5, v * 0.5), (0.40, 1.0)),  # shirt -> maroon coat
    ]
    sheet = remap(Image.open(os.path.join(ART, 'npc_quill.png')), sheet_rules, 48)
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
