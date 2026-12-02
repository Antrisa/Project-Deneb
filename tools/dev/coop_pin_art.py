"""The Albireo Pin (2 Dec 2026): the keepsake one co-op player gives the other to become partners
(claude/echo-landing-coop.md, section 4; scripts/item_data.gd "albireo_pin").

  art/items/albireo_pin.png      its icon, 24x24
  art/items.png slot 334         the same, on the strip the game reads

Two four-pointed stars on one bar, gold and blue, after Albireo, the double star in the Swan. Drawn by Claude
as a stand-in: the name and the look are Zachary's to change. Straight and 45-degree edges only.

Run from the repo root:  python3 -I tools/dev/coop_pin_art.py
Safe to run again: it rewrites the same file and slot.
"""
import os
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
CELL = 24
SLOT = 334
LINE = (34, 20, 30, 255)             # the Oath-Crest's outline
GOLD = [(130, 84, 20, 255), (196, 146, 40, 255), (240, 200, 80, 255), (255, 240, 170, 255)]
BLUE = [(44, 78, 132, 255), (80, 132, 196, 255), (142, 196, 240, 255), (226, 244, 255, 255)]
STEEL = [(120, 128, 140, 255), (198, 206, 216, 255)]


def star(px, cx, cy, arm, tones):
    """A four-pointed star: a diamond `arm` pixels out along each axis, pinched in on the diagonals."""
    dark, mid, light, glint = tones
    for dy in range(-arm, arm + 1):
        for dx in range(-arm, arm + 1):
            ax, ay = abs(dx), abs(dy)
            # along an arm the star is one pixel wide at its tip and widens towards the middle
            if min(ax, ay) > max(0, (arm - max(ax, ay)) // 2):
                continue
            tone = mid
            if dx + dy > 1:
                tone = dark                  # lit from the top left
            elif dx + dy < -1:
                tone = light
            px[cx + dx, cy + dy] = tone
    px[cx, cy] = glint
    px[cx - 1, cy - 1] = glint


def icon():
    im = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    px = im.load()
    # the bar of the pin, corner to corner behind the stars
    for i in range(3, 21):
        px[i, 23 - i] = STEEL[1]
        px[i + 1, 23 - i] = STEEL[0]
    star(px, 8, 15, 6, GOLD)
    star(px, 16, 7, 5, BLUE)
    # a dark line round everything
    solid = [[px[x, y][3] > 0 for x in range(CELL)] for y in range(CELL)]
    for y in range(CELL):
        for x in range(CELL):
            if solid[y][x]:
                continue
            near = any(0 <= x + ox < CELL and 0 <= y + oy < CELL and solid[y + oy][x + ox]
                       for ox, oy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
            if near:
                px[x, y] = LINE
    return im


def main():
    pic = icon()
    pic.save(os.path.join(ROOT, "art", "items", "albireo_pin.png"))
    atlas_path = os.path.join(ROOT, "art", "items.png")
    atlas = Image.open(atlas_path).convert("RGBA")
    need = (SLOT + 1) * CELL
    if atlas.width < need:
        grown = Image.new("RGBA", (need, CELL), (0, 0, 0, 0))
        grown.paste(atlas, (0, 0))
        atlas = grown
    atlas.paste(Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0)), (SLOT * CELL, 0))
    atlas.alpha_composite(pic, (SLOT * CELL, 0))
    atlas.save(atlas_path)
    print("Albireo Pin written; icon slot %d" % SLOT)


if __name__ == "__main__":
    main()
