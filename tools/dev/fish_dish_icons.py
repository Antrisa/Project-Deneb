"""Icons for the fish dishes added on 10 Dec 2026 (scripts/item_data.gd icons 376-380): the artist's own from
art/items/, copied into art/items.png. Grows the atlas if it is too short.

Run from the repo root:  python3 -I tools/dev/fish_dish_icons.py   (safe to repeat: it rewrites the same slots)
"""
import os
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
ATLAS = os.path.join(ROOT, "art", "items.png")
ITEMS = os.path.join(ROOT, "art", "items")
FIRST_SLOT = 376
CELL = 24

# In icon order: [item id, art/items name]
ICONS = [
    ["grilled_fish", "grilled_cave_trout"],
    ["fish_meuniere", "cave_trout_meuniere"],
    ["lantern_eel_sushi", "lantern_eel_sushi"],
    ["king_crab_feast", "king_crab_feast"],
    ["crayfish_boil", "crayfish_boil"],
]


def main():
    atlas = Image.open(ATLAS).convert("RGBA")
    need = (FIRST_SLOT + len(ICONS)) * CELL
    if atlas.width < need:
        grown = Image.new("RGBA", (need, CELL), (0, 0, 0, 0))
        grown.paste(atlas, (0, 0))
        atlas = grown
    for i, (item, art) in enumerate(ICONS):
        icon = Image.open(os.path.join(ITEMS, art + ".png")).convert("RGBA")
        assert icon.size == (CELL, CELL), (art, icon.size)
        x = (FIRST_SLOT + i) * CELL
        atlas.paste((0, 0, 0, 0), (x, 0, x + CELL, CELL))
        atlas.paste(icon, (x, 0))
        print("slot %d: %s (%s)" % (FIRST_SLOT + i, item, art))
    atlas.save(ATLAS)


if __name__ == "__main__":
    main()
