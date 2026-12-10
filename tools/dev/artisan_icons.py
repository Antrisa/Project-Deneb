"""Icons for the fermenting barrel and the preserve jars (10 Dec): the artist's own pictures from art/items/, some
recoloured per fruit, copied into art/items.png at slots 415-425 (item_data.gd). Running it again is safe.
Run from the project folder:  python3 tools/dev/artisan_icons.py"""
import colorsys, sys
from PIL import Image

root = sys.argv[1] if len(sys.argv) > 1 else "."
# slot -> (picture in art/items/, hue to turn its coloured parts to (0-1) or None to keep it)
ICONS = {415: ("machine_fermenter", None), 416: ("machine_preserver", None),
         417: ("nebula_wine", 0.07),    # moon-peach wine: peach orange
         418: ("nebula_wine", 0.0),     # star-apple cider: apple red
         419: ("nebula_wine", 0.12),    # sun-fig wine: gold
         420: ("frost_berry_jam", 0.07),  # moon-peach jelly
         421: ("frost_berry_jam", 0.0),   # star-apple jelly
         422: ("frost_berry_jam", 0.12),  # sun-fig jelly
         423: ("stamina_tonic", 0.30),    # vegetable juice: green
         424: ("frost_berry_jam", 0.27),  # pickles: pickle green
         425: ("ginger_brew", None)}      # moon ale

def recolour(pic, hue):
    px = pic.load()
    for y in range(pic.height):
        for x in range(pic.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            h, l, s = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
            if s < 0.25:                # glass, labels, outlines and highlights stay as drawn
                continue
            r2, g2, b2 = colorsys.hls_to_rgb(hue, l, s)
            px[x, y] = (int(r2 * 255), int(g2 * 255), int(b2 * 255), a)
    return pic

sheet = Image.open(root + "/art/items.png").convert("RGBA")
cell = sheet.height
need = (max(ICONS) + 1) * cell
if sheet.width < need:
    wide = Image.new("RGBA", (need, cell), (0, 0, 0, 0))
    wide.paste(sheet, (0, 0))
    sheet = wide
for slot, (name, hue) in ICONS.items():
    pic = Image.open("%s/art/items/%s.png" % (root, name)).convert("RGBA")
    if pic.size != (cell, cell):
        pic = pic.resize((cell, cell), Image.NEAREST)
    if hue is not None:
        pic = recolour(pic, hue)
    sheet.paste((0, 0, 0, 0), (slot * cell, 0, slot * cell + cell, cell))
    sheet.paste(pic, (slot * cell, 0))
sheet.save(root + "/art/items.png")
print("items.png:", sheet.width // cell, "slots")
