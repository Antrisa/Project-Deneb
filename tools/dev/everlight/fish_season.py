"""Seasonal fish, fish dishes and the fish tank (30 Nov 2026).

    python3 tools/dev/everlight/fish_season.py        (after fish_icons.py)

Zachary, 30 Nov: "different fish for each season, maybe just 2 season varieties, spring-summer, fall-winter".
Each water gets one fish for the warm half of the year and one for the cold half (scripts/fishing.gd FISH).
Writes into art/items.png (24 x 24 each; ids in scripts/item_data.gd):
    215 lily sunfish (pond, warm)      216 frostfin dace (pond, cold)
    217 glow tetra (lake, warm)        218 rime sculpin (lake, cold)
    219 amber darter (stream, warm)    220 dusk salmon (stream, cold)
    221 sunscale pike (upper, warm)    222 rimefin cisco (upper, cold)
    223 smoked dusk trout              224 perch chowder          225 carp cakes
    226 plank-roast salmon             227 pike pie               228 fish tank
    229 treasure chest (fished up now and then; fishing.gd opens it for what's inside)
and art/lunar/fish_tank.png (2 x 2 tiles of hotel decor). Fish are drawn with fish_icons.fish(); the dishes match
the hotel's dish icons (a plate or bowl in three-quarter view). The tank is all straight edges.
"""
import os, sys, math
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import numpy as np
from PIL import Image, ImageDraw
from fish_icons import fish, Icon, R, spots, shaded, ellipse, ramp_pick

ROOT = os.path.abspath(os.path.join(HERE, '..', '..', '..'))
FIRST = 215


def fishes():
    out = []
    # lily sunfish: deep round body, green-gold with turquoise cheek bars and an orange belly
    def sun(u, w, q, x, y):
        if 0.12 < u < 0.26 and -0.4 < q < 0.3 and (x + y) % 2 == 0:
            return (90, 200, 200)
        if 0.3 < u < 0.86 and q < 0.4 and int(u * 14) % 3 == 0:
            return (70, 110, 50)
        return None
    out.append(fish({
        'back': R((44, 70, 30), (66, 100, 40), (92, 128, 52), (120, 154, 66), (150, 178, 84)),
        'side': R((110, 120, 50), (150, 160, 70), (190, 194, 96), (220, 220, 130), (244, 240, 176)),
        'belly': R((176, 90, 40), (220, 130, 56), (240, 166, 80), (250, 198, 120), (255, 226, 170)),
        'fin': R((50, 80, 40), (80, 116, 56), (114, 150, 74), (150, 180, 100), (196, 214, 150)),
        'line': (26, 34, 14), 'pattern': sun, 'height': 6.0, 'hump': 0.42, 'length': 16.5,
        'tail': 'fork', 'dorsal': (0.25, 0.75, 3.2)}).image())
    # frostfin dace: slim, silver-white, ice-blue fins
    out.append(fish({
        'back': R((50, 66, 84), (76, 96, 118), (104, 126, 150), (136, 158, 180), (170, 190, 210)),
        'side': R((130, 146, 162), (168, 182, 198), (204, 216, 228), (230, 238, 246), (252, 254, 255)),
        'belly': R((186, 196, 206), (216, 224, 232), (236, 242, 248), (248, 252, 255), (255, 255, 255)),
        'fin': R((80, 140, 180), (120, 180, 214), (160, 212, 236), (200, 234, 248), (236, 250, 255)),
        'line': (24, 34, 50), 'height': 3.8, 'tail': 'fork'}).image())
    # glow tetra: small, dark blue with a bright cyan stripe and a red rear
    def tetra(u, w, q, x, y):
        if 0.15 < u < 0.92 and -0.25 < q < 0.05:
            return (110, 240, 240) if q < -0.1 else (60, 200, 220)
        if u > 0.62 and q > 0.05:
            return (210, 50, 60)
        return None
    out.append(fish({
        'back': R((14, 20, 44), (24, 34, 70), (38, 52, 98), (56, 74, 126), (80, 100, 154)),
        'side': R((30, 40, 80), (48, 62, 110), (72, 90, 140), (104, 124, 170), (150, 166, 200)),
        'belly': R((120, 120, 150), (160, 160, 186), (196, 196, 216), (224, 224, 240), (246, 246, 255)),
        'fin': R((40, 50, 90), (70, 84, 130), (110, 126, 170), (160, 176, 210), (210, 220, 240)),
        'line': (6, 10, 24), 'pattern': tetra, 'height': 4.4, 'length': 15.0, 'hump': 0.42}).image())
    # rime sculpin: big-headed, mottled grey-brown, frosty spots, fan fins
    frost = spots((224, 236, 244), [(0.2, -0.5), (0.3, 0.1), (0.38, -0.6), (0.48, -0.2), (0.58, -0.55), (0.66, 0.0), (0.74, -0.4)])
    out.append(fish({
        'back': R((40, 36, 34), (64, 58, 54), (90, 82, 74), (116, 108, 98), (144, 136, 124)),
        'side': R((84, 76, 68), (116, 106, 96), (148, 138, 126), (180, 172, 160), (212, 206, 196)),
        'belly': R((150, 146, 140), (186, 182, 176), (214, 212, 206), (236, 234, 230), (252, 250, 248)),
        'fin': R((60, 70, 86), (96, 110, 128), (136, 152, 170), (176, 192, 208), (220, 232, 242)),
        'line': (20, 18, 18), 'pattern': frost, 'height': 5.6, 'hump': 0.22, 'tail': 'round',
        'dorsal': (0.2, 0.8, 3.4)}).image())
    # amber darter: small and slim, amber with dark saddles
    def saddle(u, w, q, x, y):
        if 0.25 < u < 0.9 and q < 0.1 and int(u * 12) % 3 == 0:
            return (84, 48, 20)
        return None
    out.append(fish({
        'back': R((90, 52, 18), (126, 76, 26), (164, 104, 38), (200, 136, 54), (230, 170, 80)),
        'side': R((160, 100, 30), (204, 140, 46), (236, 176, 70), (250, 206, 110), (255, 232, 160)),
        'belly': R((210, 180, 120), (236, 212, 160), (248, 232, 196), (252, 244, 222), (255, 252, 240)),
        'fin': R((120, 70, 20), (170, 110, 36), (214, 152, 60), (240, 192, 100), (252, 226, 160)),
        'line': (44, 24, 8), 'pattern': saddle, 'height': 3.6, 'length': 16.0,
        'dorsal': (0.28, 0.72, 3.2)}).image())
    # dusk salmon: big, silver with a rose-violet flush and black spots on the back
    def salmon(u, w, q, x, y):
        if any(abs(u - pu) * 18 < 0.55 and abs(q - pq) * 5.2 < 0.55 for pu, pq in
               ((0.34, -0.6), (0.45, -0.7), (0.55, -0.55), (0.66, -0.68), (0.76, -0.5), (0.84, -0.3))):
            return (30, 26, 34)
        if 0.3 < u < 0.88 and -0.1 < q < 0.35:
            return (196, 110, 140) if (x + y) % 2 else (176, 92, 126)
        return None
    out.append(fish({
        'back': R((30, 40, 60), (50, 64, 90), (74, 90, 120), (100, 118, 150), (132, 150, 180)),
        'side': R((130, 120, 146), (168, 158, 182), (204, 196, 214), (230, 224, 238), (250, 248, 252)),
        'belly': R((180, 176, 186), (214, 210, 218), (236, 234, 240), (248, 246, 250), (255, 255, 255)),
        'fin': R((50, 56, 76), (84, 92, 116), (120, 130, 156), (160, 170, 196), (204, 212, 230)),
        'line': (14, 18, 30), 'pattern': salmon, 'height': 5.4, 'length': 19.0, 'tail': 'fork'}).image())
    # sunscale pike: long, green with gold bean-shaped spots, a duckbill snout
    gold = spots((236, 210, 90), [(0.25, -0.3), (0.33, 0.2), (0.41, -0.5), (0.49, 0.0), (0.57, -0.4), (0.65, 0.25),
                                  (0.73, -0.3), (0.8, 0.1)], (200, 170, 60))
    out.append(fish({
        'back': R((22, 44, 24), (36, 66, 34), (52, 90, 44), (72, 116, 56), (96, 142, 72)),
        'side': R((60, 96, 46), (88, 128, 60), (120, 160, 78), (156, 190, 104), (196, 220, 140)),
        'belly': R((170, 176, 130), (206, 210, 166), (230, 232, 196), (244, 246, 222), (254, 255, 240)),
        'fin': R((90, 60, 30), (140, 96, 44), (186, 136, 66), (220, 176, 100), (244, 214, 150)),
        'line': (12, 22, 12), 'pattern': gold, 'height': 3.9, 'length': 19.5, 'hump': 0.3,
        'dorsal': (0.62, 0.84, 3.0)}).image())
    # rimefin cisco: silver-blue herring-like fish with white-tipped fins
    out.append(fish({
        'back': R((26, 44, 70), (40, 66, 100), (58, 92, 130), (80, 120, 160), (110, 150, 188)),
        'side': R((110, 136, 164), (150, 174, 198), (190, 208, 226), (222, 234, 244), (248, 252, 255)),
        'belly': R((190, 200, 210), (220, 228, 236), (238, 242, 248), (250, 252, 255), (255, 255, 255)),
        'fin': R((90, 110, 130), (140, 160, 180), (190, 206, 222), (230, 240, 250), (255, 255, 255)),
        'line': (12, 20, 36), 'height': 4.4, 'tail': 'fork'}).image())
    return out


# ---------------------------------------------------------------- dishes: a plate or a bowl in three-quarter view

PLATE = R((120, 110, 104), (180, 172, 164), (222, 216, 208), (244, 240, 234), (255, 254, 250))
BOARD = R((70, 40, 24), (110, 70, 40), (150, 102, 60), (186, 136, 84), (214, 170, 116))
BOWL = R((60, 26, 18), (110, 48, 30), (160, 76, 44), (200, 110, 62), (232, 150, 96))
CRUST = R((110, 60, 24), (162, 98, 40), (204, 140, 62), (232, 182, 98), (250, 222, 150))


def plate(ic, ramp=PLATE):
    shaded(ic, ellipse(12.0, 15.0, 10.6, 6.4), ramp, 1)
    shaded(ic, ellipse(12.0, 14.6, 8.2, 4.6), [ramp[1], ramp[2], ramp[3], ramp[3]], 1)


def steam(ic):
    for (x, y) in ((8, 3), (9, 2), (15, 4), (16, 3)):
        ic.put(x, y, (240, 240, 236), 9)


def dishes():
    out = []
    # smoked dusk trout: a whole golden-brown trout on a duskwood board, a sprig of herb
    ic = Icon()
    for y in range(11, 20):
        for x in range(1, 23):
            if abs(y - 15) + abs(x - 12) * 0.35 < 7:
                ic.put(x, y, ramp_pick(BOARD, 0.75 - 0.4 * (y - 11) / 8 + (0.1 if (x + y * 3) % 7 == 0 else 0)), 1)
    smoked = R((70, 34, 14), (120, 66, 24), (170, 104, 40), (210, 146, 66), (236, 188, 110))
    shaded(ic, ellipse(11.0, 13.4, 7.6, 2.8), smoked, 2)
    for (x, y) in ((18, 11), (19, 10), (19, 12), (20, 9), (20, 13), (18, 12), (18, 13)):
        ic.put(x, y, smoked[1], 2)                       # the tail
    for x in range(6, 16, 3):
        ic.put(x, 13, smoked[0], 2); ic.put(x + 1, 12, smoked[0], 2)   # grill marks
    ic.put(4, 13, (20, 16, 20), 3); ic.put(4, 12, (250, 250, 250), 3)
    for (x, y) in ((14, 16), (15, 15), (16, 16), (15, 17)):
        ic.put(x, y, (80, 150, 60), 4)
    ic.outline((40, 22, 14)); out.append(ic.image())
    # perch chowder: a creamy bowl with potato cubes and flakes of fish
    ic = Icon()
    shaded(ic, ellipse(12.0, 15.4, 9.6, 6.4), BOWL, 1)
    shaded(ic, ellipse(12.0, 11.8, 8.6, 3.4), R((200, 180, 140), (226, 210, 172), (240, 230, 200), (250, 244, 224)), 2)
    for (x, y, c) in ((8, 11, (230, 200, 120)), (11, 12, (240, 210, 140)), (14, 11, (230, 200, 120)),
                      (16, 12, (250, 236, 210)), (10, 10, (250, 236, 210)), (13, 13, (120, 170, 70))):
        ic.put(x, y, c, 3); ic.put(x + 1, y, c, 3)
    steam(ic); ic.outline((40, 18, 12)); out.append(ic.image())
    # carp cakes: three golden patties on a plate with a lemon wedge
    ic = Icon(); plate(ic)
    for (cx, cy) in ((8.0, 14.6), (13.0, 13.4), (15.4, 16.4)):
        shaded(ic, ellipse(cx, cy, 3.4, 2.4), CRUST, 2)
    for (x, y) in ((5, 16), (6, 17), (7, 17), (6, 16)):
        ic.put(x, y, (250, 220, 70), 3)
    ic.outline((60, 40, 30)); out.append(ic.image())
    # plank-roast salmon: a pink fillet on a cedar plank, char lines
    ic = Icon()
    for y in range(12, 20):
        for x in range(2, 22):
            if abs(x - 12) < 10 - (y - 12) * 0.1:
                ic.put(x, y, ramp_pick(BOARD, 0.8 - 0.45 * (y - 12) / 7), 1)
    pink = R((150, 60, 60), (200, 96, 86), (232, 136, 110), (246, 176, 146), (255, 214, 190))
    def fillet(x, y):
        if 4 <= x <= 19 and 11 <= y <= 16 and abs(y - 13.4) < 3.2 - abs(x - 11.5) * 0.12:
            return ((x - 11.5) / 10.0, (y - 13.4) / 4.0)
        return None
    shaded(ic, fillet, pink, 2)
    for x in range(6, 19, 3):
        ic.put(x, 12, (90, 40, 30), 2); ic.put(x + 1, 13, (90, 40, 30), 2)
    for x in range(5, 19, 2):
        ic.put(x, 15, pink[4], 2)
    ic.outline((40, 20, 14)); out.append(ic.image())
    # pike pie: a pie dish with a golden lattice crust and a fish tail poking out
    ic = Icon()
    shaded(ic, ellipse(12.0, 15.2, 10.4, 6.4), BOWL, 1)
    shaded(ic, ellipse(12.0, 13.4, 9.0, 4.6), CRUST, 2)
    for y in range(9, 18):
        for x in range(3, 22):
            if (x + y) % 4 == 0 and (x - 12) ** 2 / 81 + (y - 13.4) ** 2 / 21 < 1:
                ic.put(x, y, CRUST[1], 2)
    for (x, y) in ((19, 8), (20, 7), (20, 9), (21, 6), (21, 10)):
        ic.put(x, y, (90, 130, 60), 3)
    steam(ic); ic.outline((50, 24, 12)); out.append(ic.image())
    return out


# ---------------------------------------------------------------- the fish tank

WOOD = [(60, 34, 22), (96, 58, 34), (132, 84, 50), (168, 116, 70), (200, 150, 96)]
GLASS = [(40, 80, 110), (56, 110, 140), (76, 140, 170), (120, 186, 210), (200, 236, 246)]


def tank(W=46, H=56):
    im = Image.new('RGBA', (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    out_ = (24, 16, 18)
    # the stand: a duskwood cabinet with two doors
    d.rectangle([2, 34, W - 3, H - 1], fill=out_)
    d.rectangle([3, 35, W - 4, H - 2], fill=WOOD[2])
    d.rectangle([3, 35, W - 4, 36], fill=WOOD[4])
    d.rectangle([W - 6, 37, W - 4, H - 2], fill=WOOD[1])
    d.line([(W // 2, 38), (W // 2, H - 4)], fill=WOOD[0])
    d.rectangle([6, 39, W // 2 - 3, H - 5], outline=WOOD[1])
    d.rectangle([W // 2 + 3, 39, W - 8, H - 5], outline=WOOD[1])
    d.point((W // 2 - 2, 46), fill=WOOD[4]); d.point((W // 2 + 2, 46), fill=WOOD[4])
    # the tank: dark frame, water in bands, sand, plants, a few fish, a glint on the glass
    d.rectangle([1, 4, W - 2, 34], fill=out_)
    d.rectangle([2, 5, W - 3, 33], fill=(60, 66, 80))
    d.rectangle([3, 8, W - 4, 32], fill=GLASS[2])
    d.rectangle([3, 8, W - 4, 13], fill=GLASS[3])
    d.rectangle([3, 26, W - 4, 32], fill=GLASS[1])
    d.rectangle([3, 30, W - 4, 32], fill=(214, 190, 140))
    for x in range(4, W - 4, 3):
        d.point((x, 31), fill=(170, 146, 100))
    for (x0, h, col) in ((6, 16, (60, 140, 70)), (9, 11, (90, 170, 80)), (W - 9, 18, (60, 140, 70)), (W - 12, 10, (110, 180, 90))):
        for k in range(h):
            d.point((x0 + (1 if (k // 3) % 2 else 0), 29 - k), fill=col)
    d.rectangle([W // 2 - 4, 26, W // 2 + 3, 29], fill=(120, 116, 120))     # a rock
    d.line([(W // 2 - 3, 26), (W // 2 + 2, 26)], fill=(160, 156, 160))
    for (fx, fy, c1, c2) in ((14, 16, (240, 160, 60), (200, 110, 40)), (28, 21, (110, 230, 240), (40, 60, 120)),
                             (20, 24, (230, 200, 90), (150, 110, 40))):
        d.rectangle([fx, fy, fx + 4, fy + 2], fill=c1)
        d.line([(fx, fy + 2), (fx + 4, fy + 2)], fill=c2)
        d.point((fx + 5, fy), fill=c1); d.point((fx + 5, fy + 2), fill=c1)   # the tail
        d.point((fx + 1, fy), fill=(20, 20, 24))
    for (bx, by) in ((34, 12), (35, 16), (33, 20)):
        d.point((bx, by), fill=GLASS[4])
    d.line([(5, 9), (9, 9)], fill=GLASS[4]); d.line([(5, 10), (7, 10)], fill=GLASS[4])
    d.rectangle([1, 3, W - 2, 6], fill=out_)                                # the lid
    d.rectangle([2, 4, W - 3, 5], fill=(80, 86, 100))
    d.line([(2, 4), (W - 3, 4)], fill=(130, 136, 150))
    return im


def chest():
    """A small sea chest, duskwood with copper bands and a brass lock, a little weed on it. Straight edges only."""
    im = Image.new('RGBA', (24, 24), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    out_ = (34, 20, 16)
    copper = [(110, 54, 30), (170, 92, 52), (214, 136, 84), (240, 182, 126)]
    brass = [(140, 100, 30), (210, 170, 60), (250, 224, 120)]
    d.rectangle([2, 10, 21, 21], fill=out_)                       # body
    d.rectangle([3, 11, 20, 20], fill=WOOD[2])
    for y in (13, 16, 19):
        d.line([(3, y), (20, y)], fill=WOOD[1])
    d.rectangle([3, 11, 20, 11], fill=WOOD[3])
    d.rectangle([18, 11, 20, 20], fill=WOOD[1])
    d.polygon([(3, 9), (5, 4), (18, 4), (20, 9)], fill=out_)      # the lid, its top cut at 45 degrees
    d.polygon([(4, 9), (6, 5), (17, 5), (19, 9)], fill=WOOD[3])
    d.line([(6, 5), (17, 5)], fill=WOOD[4])
    d.line([(4, 8), (19, 8)], fill=WOOD[2])
    d.rectangle([2, 9, 21, 10], fill=out_)
    d.rectangle([3, 9, 20, 9], fill=copper[2])
    for x in (5, 17):                                             # copper bands over lid and body
        d.rectangle([x, 5, x + 1, 20], fill=copper[1])
        d.line([(x, 5), (x, 20)], fill=copper[2])
    d.rectangle([10, 8, 13, 13], fill=out_)                       # the lock
    d.rectangle([11, 9, 12, 12], fill=brass[1])
    d.point((11, 9), fill=brass[2]); d.point((12, 11), fill=brass[0])
    d.line([(3, 21), (6, 21)], fill=(70, 130, 70)); d.point((4, 20), fill=(110, 170, 90))   # a strand of weed
    d.point((8, 6), fill=(255, 250, 230)); d.point((9, 6), fill=WOOD[4])
    return im


def tank_icon(big):
    ic = big.resize((20, 24), Image.NEAREST)
    out_ = Image.new('RGBA', (24, 24), (0, 0, 0, 0))
    out_.alpha_composite(ic, (2, 0))
    return out_


if __name__ == '__main__':
    path = os.path.join(ROOT, 'art', 'items.png')
    items = Image.open(path).convert('RGBA')
    big = tank()
    big.save(os.path.join(ROOT, 'art', 'lunar', 'fish_tank.png'))
    icons_ = fishes() + dishes() + [tank_icon(big), chest()]
    need = FIRST + len(icons_)
    if items.width // 24 < need:
        grown = Image.new('RGBA', (need * 24, 24), (0, 0, 0, 0))
        grown.alpha_composite(items, (0, 0))
        items = grown
    for i, ic in enumerate(icons_):
        items.paste(Image.new('RGBA', (24, 24), (0, 0, 0, 0)), ((FIRST + i) * 24, 0))
        items.alpha_composite(ic, ((FIRST + i) * 24, 0))
    items.save(path)
    prev = Image.new('RGBA', (len(icons_) * 26 + 2 + 52, 60), (72, 60, 50, 255))
    for i, ic in enumerate(icons_):
        prev.alpha_composite(ic, (2 + i * 26, 18))
    prev.alpha_composite(big, (len(icons_) * 26 + 4, 2))
    prev.resize((prev.width * 4, prev.height * 4), Image.NEAREST).save(os.path.join(HERE, 'out', 'fish_season.png'))
    hand = os.path.join(ROOT, 'art', 'hand_edited.txt')
    lines = open(hand).read().splitlines()
    if 'fish_tank.png' not in lines:
        lines.append('fish_tank.png')
        open(hand, 'w').write('\n'.join(lines) + '\n')
    print('icons %d-%d written' % (FIRST, need - 1), items.size)
