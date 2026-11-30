"""Item icons for the hotel kitchen's ingredients (29 Nov 2026): the six new crops and their seeds, Moro's cave fish,
the plankton vat and the protein synthesizer, synth protein and cooking wine (scripts/item_data.gd icons 165-182).

The artist's own icons from art/items/ are copied into art/items.png. Two have no icon of their own yet, so this
draws Claude's stand-ins (both on the Art Fix List):
  - synth_protein: a sealed pink block with a cyan label;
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
    ["synth_protein", None],
    ["cooking_wine", None],
]


def synth_protein():
    """A sealed block of synth protein: pink, with a top face, a cyan label band and the shine of its wrap."""
    img = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    px = img.load()
    x0, x1, y0, y1 = 4, 19, 6, 18                             # the block, outline included
    top, body, shade = (246, 186, 176, 255), (222, 128, 128, 255), (176, 86, 96, 255)
    band, band_dark, shine = (120, 222, 230, 255), (58, 150, 170, 255), (255, 250, 240, 255)
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            corner = (x in (x0, x1)) and (y in (y0, y1))
            if corner:
                continue
            edge = x in (x0, x1) or y in (y0, y1) or ((x in (x0 + 1, x1 - 1)) and (y in (y0, y1)))
            if edge:
                px[x, y] = OUTLINE
            elif y <= y0 + 3:
                px[x, y] = top                                # the top face
            elif y == y0 + 4:
                px[x, y] = OUTLINE if x in (x0 + 1, x1 - 1) else shade   # the top edge's shadow
            elif y >= y1 - 2:
                px[x, y] = shade
            else:
                px[x, y] = body
    for x in range(x0 + 1, x1):                               # the label band round the middle
        px[x, 12] = band
        px[x, 13] = band_dark
    for (x, y) in [(6, 8), (7, 8), (8, 8), (6, 9), (16, 15), (17, 14)]:   # the wrap's shine
        px[x, y] = shine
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


STANDINS = {"synth_protein": synth_protein, "cooking_wine": cooking_wine}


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
