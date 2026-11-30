"""Better rods and bait for Moro's stream bar (30 Nov 2026).

    python3 tools/dev/everlight/fish_gear.py        (after fish_icons.py and fish_season.py)

Zachary, 30 Nov: Zaas teaches fishing once the sea under the mine is open; "morro sells better poles and bait".
Writes into art/items.png (ids in scripts/item_data.gd), each made from the plain rod (183) or bait tin (184)
by swapping its colours:
    230 duskwood rod   (dark violet-brown duskwood, brass reel)
    231 crystal rod    (a pale blue crystal blank, a silver reel, a glow float)
    232 glow bait      (the tin with glowing teal worms)
"""
import os
import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..'))
FIRST = 230


def cell(items, i):
    return np.array(items.crop((i * 24, 0, i * 24 + 24, 24))).astype(int)


def remap(a, rules):
    """rules: (test(r, g, b) -> bool, (dr, dg, db) multipliers or a fn(r,g,b) -> (r,g,b))."""
    out = a.copy()
    for y in range(24):
        for x in range(24):
            r, g, b, al = a[y, x]
            if al == 0:
                continue
            for test, fn in rules:
                if test(r, g, b):
                    out[y, x, :3] = np.clip(fn(r, g, b), 0, 255)
                    break
    return out


woodish = lambda r, g, b: r > g > b and r - b > 30 and r < 235
cork = lambda r, g, b: r > 180 and g > 140 and b > 90 and r - b > 40
steel = lambda r, g, b: abs(r - g) < 14 and b >= g and b - r < 40 and r > 60
red = lambda r, g, b: r > 140 and g < 110 and b < 110


def ramp(cols):
    """Recolour by brightness onto a ramp (dark -> light)."""
    cols = np.array(cols, float)
    def f(r, g, b):
        t = min(0.999, max(0.0, (0.3 * r + 0.59 * g + 0.11 * b) / 230.0))
        return cols[int(t * len(cols))]
    return f


DUSKWOOD = [(40, 22, 40), (66, 38, 62), (96, 58, 86), (128, 82, 110), (164, 116, 140)]
CRYSTAL = [(40, 90, 130), (70, 140, 190), (120, 200, 230), (180, 236, 250), (240, 252, 255)]


def main():
    path = os.path.join(ROOT, 'art', 'items.png')
    items = Image.open(path).convert('RGBA')
    rod, tin = cell(items, 183), cell(items, 184)
    dusk = remap(rod, [(cork, lambda r, g, b: (r * 0.95, g * 0.8, b * 0.6)),
                       (woodish, ramp(DUSKWOOD)),
                       (steel, lambda r, g, b: (r * 1.05 + 30, g * 0.9 + 18, b * 0.45))])
    crystal = remap(rod, [(cork, lambda r, g, b: (r * 0.75, g * 0.8, b * 0.95)),
                          (woodish, ramp(CRYSTAL)),
                          (red, lambda r, g, b: (r * 0.3, g * 1.4 + 60, b * 1.2 + 70))])
    glow = remap(tin, [(red, lambda r, g, b: (r * 0.25 + 20, g * 1.5 + 70, b * 1.2 + 60))])
    out = [dusk, crystal, glow]
    need = FIRST + len(out)
    if items.width // 24 < need:
        grown = Image.new('RGBA', (need * 24, 24), (0, 0, 0, 0))
        grown.alpha_composite(items, (0, 0))
        items = grown
    for i, a in enumerate(out):
        items.paste(Image.fromarray(a.astype(np.uint8)), ((FIRST + i) * 24, 0))
    items.save(path)
    prev = Image.new('RGBA', (5 * 26, 26), (72, 60, 50, 255))
    for i, k in enumerate((183, 184, 230, 231, 232)):
        prev.alpha_composite(items.crop((k * 24, 0, k * 24 + 24, 24)), (1 + i * 26, 1))
    prev.resize((prev.width * 5, prev.height * 5), Image.NEAREST).save(
        os.path.join(os.path.dirname(os.path.abspath(__file__)), 'out', 'fish_gear.png'))
    print('icons %d-%d written' % (FIRST, need - 1), items.size)


if __name__ == '__main__':
    main()
