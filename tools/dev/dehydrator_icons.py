"""Icons for the dehydrator (11 Dec): the artist's machine picture from art/items/, and the dried goods made from the
artist's fruit and pepper pictures, shrunk a little, darkened and warmed so they read as dried. Copied into
art/items.png at slots 426-430 (item_data.gd). Placeholders until the art batch draws real ones. Running it again
is safe.  Run from the project folder:  python3 tools/dev/dehydrator_icons.py"""
import colorsys, sys
from PIL import Image

root = sys.argv[1] if len(sys.argv) > 1 else "."
# slot -> (picture in art/items/, dried or not)
ICONS = {426: ("machine_dehydrator", False), 427: ("moon_peach", True), 428: ("star_apple", True),
         429: ("sun_fig", True), 430: ("ion_pepper", True)}


def dried(pic):
    cell = pic.width
    small = pic.resize((cell * 3 // 4, cell * 3 // 4), Image.NEAREST)
    px = small.load()
    for y in range(small.height):
        for x in range(small.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            h, l, s = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
            h = h + (0.06 - h) * 0.35 if h < 0.5 else h      # warm toward amber
            l = l * 0.78                                       # darker, as dried fruit is
            s = min(1.0, s * 0.85)
            if (x + 2 * y) % 5 == 0:                           # a few wrinkles
                l *= 0.82
            r2, g2, b2 = colorsys.hls_to_rgb(h, l, s)
            px[x, y] = (int(r2 * 255), int(g2 * 255), int(b2 * 255), a)
    out = Image.new("RGBA", pic.size, (0, 0, 0, 0))
    out.paste(small, ((cell - small.width) // 2, cell - small.height - 1), small)
    return out


sheet = Image.open(root + "/art/items.png").convert("RGBA")
cell = sheet.height
need = (max(ICONS) + 1) * cell
if sheet.width < need:
    wide = Image.new("RGBA", (need, cell), (0, 0, 0, 0))
    wide.paste(sheet, (0, 0))
    sheet = wide
for slot, (name, dry) in ICONS.items():
    pic = Image.open("%s/art/items/%s.png" % (root, name)).convert("RGBA")
    if pic.size != (cell, cell):
        pic = pic.resize((cell, cell), Image.NEAREST)
    if dry:
        pic = dried(pic)
    sheet.paste((0, 0, 0, 0), (slot * cell, 0, slot * cell + cell, cell))
    sheet.paste(pic, (slot * cell, 0))
sheet.save(root + "/art/items.png")
print("items.png:", sheet.width // cell, "slots")
