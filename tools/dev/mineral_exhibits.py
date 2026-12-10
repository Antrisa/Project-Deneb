"""Pictures for the museum's Mineralogy cases (10 Dec): each gem or mineral's item icon, cut from art/items.png,
saved as art/museum/mineral_<id>.png (24 x 24, the size of the relic pictures). Run from the project folder after
the icons change:  python3 tools/dev/mineral_exhibits.py
Placeholders until the art handoff's museum pictures come back; the list is ItemData.MINERALS."""
import re, sys
from PIL import Image

root = sys.argv[1] if len(sys.argv) > 1 else "."
src = open(root + "/scripts/item_data.gd").read()
minerals = re.findall(r'"([a-z0-9_]+)"', re.search(r"const MINERALS := \[(.*?)\]", src, re.S).group(1))
icons = dict(re.findall(r'^\t"([a-z0-9_]+)": \{"name": "[^"]+", "icon": (\d+)', src, re.M))
sheet = Image.open(root + "/art/items.png").convert("RGBA")
cell = sheet.height
for m in minerals:
    i = int(icons[m])
    sheet.crop((i * cell, 0, i * cell + cell, cell)).save("%s/art/museum/mineral_%s.png" % (root, m))
print(len(minerals), "mineral pictures written")
