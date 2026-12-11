"""Icon for the Lexicon Shard (11 Dec), the Precursor stand-in for Stardew's stardrops: a violet crystal shard with a
glowing core, drawn here with straight and 45-degree edges (no circles). Copied into art/items.png at slot 431
(item_data.gd "lexicon_shard"). A placeholder until the art batch draws a real one. Running it again is safe.
Run from the project folder:  python3 tools/dev/lexicon_icon.py"""
import sys
from PIL import Image, ImageDraw

root = sys.argv[1] if len(sys.argv) > 1 else "."
SLOT = 431

sheet = Image.open(root + "/art/items.png").convert("RGBA")
cell = sheet.height
need = (SLOT + 1) * cell
if sheet.width < need:
    wide = Image.new("RGBA", (need, cell), (0, 0, 0, 0))
    wide.paste(sheet, (0, 0))
    sheet = wide

pic = Image.new("RGBA", (cell, cell), (0, 0, 0, 0))
d = ImageDraw.Draw(pic)
c = cell // 2
# the shard: a tall lozenge, its outline dark violet, two faces (lit left, shaded right)
outline = [(c, 1), (c + 6, 8), (c + 5, cell - 6), (c, cell - 2), (c - 5, cell - 6), (c - 6, 8)]
d.polygon(outline, fill=(64, 30, 110, 255))
d.polygon([(c, 3), (c, cell - 4), (c - 4, cell - 7), (c - 5, 9)], fill=(170, 120, 240, 255))
d.polygon([(c, 3), (c + 5, 9), (c + 4, cell - 7), (c, cell - 4)], fill=(118, 70, 200, 255))
# the core: a small bright diamond, and a glint
d.polygon([(c, 9), (c + 2, 12), (c, 15), (c - 2, 12)], fill=(240, 220, 255, 255))
d.point([(c - 3, 6), (c - 3, 7), (c - 2, 6)], fill=(255, 255, 255, 255))
# a faint violet glow at the foot
d.line([(c - 3, cell - 1), (c + 3, cell - 1)], fill=(150, 100, 230, 140))

sheet.paste((0, 0, 0, 0), (SLOT * cell, 0, SLOT * cell + cell, cell))
sheet.paste(pic, (SLOT * cell, 0), pic)
sheet.save(root + "/art/items.png")
pic.resize((cell * 8, cell * 8), Image.NEAREST).save("/tmp/x/lexicon_icon_big.png")
print("items.png:", sheet.width // cell, "slots")
