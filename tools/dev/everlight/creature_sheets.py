"""Nightfall's creatures as game sheets, and the two new item icons (29 Nov 2026).

    python3 tools/dev/everlight/creature_sheets.py

The creatures are drawn by creatures3.py (two frames each, facing left, Stardew-style shading). The game's enemy sheets
(scripts/enemy.gd) are four columns (down, up, left, right) by five rows (standing, then the walk poses 1-4), so each
creature's frames are laid out like this: left uses the frames as drawn, right mirrors them, down and up reuse the
side view (there is no front view yet); the walk rows alternate the two frames. The gloamhound's frames are 48 pixels,
so its sheet is drawn two tiles wide ("w": 32 in enemy.gd).

Icons 160 (shade silk) and 161 (ward post) are written into art/items.png (hand-made, so the build never redraws them).
"""
import os
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..', '..'))
sys.path.insert(0, HERE)
import creatures3 as C  # noqa: E402
from creatures3 import Spr, P, R, LN, many  # noqa: E402

ART = os.path.join(ROOT, 'art')


def sheet(fn):
    f0, f1 = fn(0), fn(1)
    w, h = f0.size
    out = Image.new('RGBA', (w * 4, h * 5), (0, 0, 0, 0))
    m0, m1 = f0.transpose(Image.FLIP_LEFT_RIGHT), f1.transpose(Image.FLIP_LEFT_RIGHT)
    cols = {0: (f0, f1), 1: (m0, m1), 2: (f0, f1), 3: (m0, m1)}       # down, up, left, right
    for c, (a, b) in cols.items():
        for r, fr in enumerate((a, b, b, a, a)):                       # standing, then poses 1 2 3 4
            out.paste(fr, (c * w, r * h))
    return out


def icon_shade_silk():
    s = Spr(24, 24)
    SILK = C.SILK
    s.part(SILK, P([(5, 9), (8, 6), (16, 6), (19, 9), (19, 16), (16, 19), (8, 19), (5, 16)]), k=3)        # the skein
    for y in (9, 12, 15):                                                                                  # wound threads
        s.px([(x, y + (x - 6) // 7) for x in range(6, 19)], SILK[1])
    s.px([(x, 10) for x in range(7, 13)], SILK[4])
    s.part([(30, 40, 60), (70, 200, 190), (110, 250, 220), (180, 255, 240), (240, 255, 252)], P([(10, 4), (14, 4), (13, 7), (11, 7)]), flat=3)   # a glint of light caught in it
    s.px([(18, 17), (19, 18), (20, 19), (20, 20)], SILK[2]); s.px([(21, 21)], SILK[3])                                    # a loose end
    return s.image()


def icon_ward_post():
    s = Spr(24, 24)
    s.part(C.WOOD, R(10, 7, 13, 21), k=1)
    s.part(C.WOOD, R(7, 6, 16, 7), flat=3)
    s.part(C.IRON, R(5, 9, 10, 15), k=2)
    s.part([(30, 120, 110), (70, 200, 180), (130, 245, 222), (196, 255, 240), (255, 255, 255)], R(6, 10, 9, 14), k=1, line=False)
    s.px([(6, 10)], (255, 255, 255))
    s.part(C.SILK, R(10, 16, 13, 17), flat=3, line=False)
    s.part(C.STONE, P([(7, 21), (16, 21), (17, 22), (6, 22)]), flat=2)
    return s.image()


if __name__ == '__main__':
    for name, fn in (('shade_crawler', C.shade_crawler), ('hollow_stalker', C.hollow_stalker), ('gloamhound', C.gloamhound)):
        out = sheet(fn)
        out.save(os.path.join(ART, 'enemy_%s.png' % name))
        print('enemy_%s.png' % name, out.size)
    items = Image.open(os.path.join(ART, 'items.png')).convert('RGBA')
    cell = items.height
    need = 162
    if items.width < need * cell:
        grown = Image.new('RGBA', (need * cell, cell), (0, 0, 0, 0))
        grown.paste(items, (0, 0))
        items = grown
    for slot, ic in ((160, icon_shade_silk()), (161, icon_ward_post())):
        items.paste(Image.new('RGBA', (cell, cell), (0, 0, 0, 0)), (slot * cell, 0))
        items.paste(ic.resize((cell, cell), Image.NEAREST) if ic.size[0] != cell else ic, (slot * cell, 0))
    items.save(os.path.join(ART, 'items.png'))
    print('items.png', items.size)
