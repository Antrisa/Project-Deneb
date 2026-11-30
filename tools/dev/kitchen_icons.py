"""Item icons for the hotel kitchen's ingredients (29 Nov 2026): the six new crops and their seeds, Moro's cave fish,
the plankton vat and the protein synthesizer, synth-steak and cooking wine (scripts/item_data.gd icons 165-182).

The artist's own icons from art/items/ are copied into art/items.png. Two have no icon of their own yet, so this
draws Claude's stand-ins (both on the Art Fix List):
  - synth_steak: a marbled steak with a cyan sheen;
  - cooking_wine: the Nebula wine bottle, recoloured red.

Run from the repo root:  python3 -I tools/dev/kitchen_icons.py   (safe to repeat: it rewrites the same slots)
"""
import colorsys
import os
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
ATLAS = os.path.join(ROOT, "art", "items.png")
ITEMS = os.path.join(ROOT, "art", "items")
FIRST_SLOT = 165
CELL = 24
OUTLINE = (91, 51, 45, 255)

# In icon order: [item id, art/items name, or None for a stand-in drawn here]
ICONS = [
    ["void_onion_seeds", "void_onion_seeds"],
    ["moon_leek_seeds", "moon_leek_seeds"],
    ["dust_carrot_seeds", "dust_carrot_seeds"],
    ["sky_bean_seeds", "sky_bean_seeds"],
    ["star_aubergine_seeds", "star_aubergine_seeds"],
    ["ion_pepper_seeds", "ion_pepper_seeds"],
    ["void_onion", "void_onion"],
    ["moon_leek", "moon_leek"],
    ["dust_carrot", "dust_carrot"],
    ["sky_bean", "sky_bean"],
    ["star_aubergine", "star_aubergine"],
    ["ion_pepper", "ion_pepper"],
    ["cave_trout", "cave_trout"],
    ["thermal_crayfish", "thermal_crayfish"],
    ["plankton_vat", "machine_plankton_vat"],
    ["protein_synthesizer", "machine_protein_synthesizer"],
    ["synth_steak", None],
    ["cooking_wine", None],
]


def synth_steak():
    """A rounded slab of steak, marbled, with a fat rim along the top and a cyan sheen (it's grown, not farmed)."""
    img = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    px = img.load()
    cx, cy, rx, ry = 11.5, 12.5, 8.6, 6.4
    inside = {}
    for y in range(CELL):
        for x in range(CELL):
            # a slightly lopsided oval: fuller on the left, like a cut of steak
            sx = (x - cx) / (rx + (0.8 if x < cx else 0.0))
            sy = (y - cy) / ry
            if sx * sx + sy * sy <= 1.0:
                inside[(x, y)] = True
    meat, dark, fat, marble, sheen = (176, 58, 66, 255), (128, 38, 48, 255), (236, 196, 176, 255), \
        (214, 120, 122, 255), (150, 236, 240, 255)
    for (x, y) in inside:
        edge = any((x + dx, y + dy) not in inside for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        if edge:
            px[x, y] = OUTLINE
        elif (x, y - 1) not in inside or (x, y - 2) not in inside:
            px[x, y] = fat                                    # the fat rim along the top
        elif y >= cy + ry - 3.5:
            px[x, y] = dark                                   # shade along the bottom
        else:
            px[x, y] = meat
    for (x, y) in [(7, 11), (8, 12), (9, 12), (10, 13), (13, 11), (14, 12), (15, 12), (11, 15), (12, 15), (13, 16)]:
        if inside.get((x, y)) and px[x, y] == meat:
            px[x, y] = marble
    for (x, y) in [(6, 10), (7, 10), (16, 14)]:              # the synth sheen
        if inside.get((x, y)) and px[x, y] in (meat, fat):
            px[x, y] = sheen
    return img


def cooking_wine():
    """The Nebula wine bottle with its purple turned to a deep cooking red."""
    src = Image.open(os.path.join(ITEMS, "nebula_wine.png")).convert("RGBA")
    out = src.copy()
    px = out.load()
    for y in range(src.height):
        for x in range(src.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255.0, g / 255.0, b / 255.0)
            if s > 0.25 and 0.62 <= h <= 0.97:
                nr, ng, nb = colorsys.hsv_to_rgb(0.985, min(1.0, s * 1.05), v * 0.92)
                px[x, y] = (int(nr * 255), int(ng * 255), int(nb * 255), a)
    return out


STANDINS = {"synth_steak": synth_steak, "cooking_wine": cooking_wine}


def main():
    atlas = Image.open(ATLAS).convert("RGBA")
    need = FIRST_SLOT + len(ICONS)
    if atlas.width < need * CELL:
        grown = Image.new("RGBA", (need * CELL, CELL), (0, 0, 0, 0))
        grown.paste(atlas, (0, 0))
        atlas = grown
    for i, (item, art) in enumerate(ICONS):
        x = (FIRST_SLOT + i) * CELL
        pic = STANDINS[item]() if art is None else Image.open(os.path.join(ITEMS, art + ".png")).convert("RGBA")
        atlas.paste(Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0)), (x, 0))
        atlas.paste(pic, (x, 0), pic)
    atlas.save(ATLAS)
    print("icons %d-%d written" % (FIRST_SLOT, need - 1))
    print("stand-ins: " + ", ".join(k for k, a in ICONS if a is None))


if __name__ == "__main__":
    main()
