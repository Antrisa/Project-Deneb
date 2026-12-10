"""Icons for the heart-event perks' things (10 Dec): the artist's own pictures from art/items/, copied into
art/items.png at the slots item_data.gd gives them (400 on), widening the strip when it needs to. Running it again
is safe. Run from the project folder:  python3 tools/dev/perk_item_icons.py"""
import colorsys, sys
from PIL import Image

root = sys.argv[1] if len(sys.argv) > 1 else "."
# slot -> the picture in art/items/ (the item's id in brackets where it differs)
ICONS = {400: "healing_tonic",          # xeno_salve
         401: "helmet_titanium",        # aegis_helm
         402: "body_armour_titanium",   # aegis_plate
         403: "boots_titanium",         # aegis_greaves
         404: "baguette", 405: "pain_au_chocolat", 406: "madeleines", 407: "salade_nicoise",
         408: "vichyssoise", 409: "tarte_tatin",
         410: "honey", 411: "honey_nectar_brioche",   # honey_lavender_brioche
         412: "starlight_souffle", 413: "machine_bee_hive"}   # bee_hive

sheet = Image.open(root + "/art/items.png").convert("RGBA")
cell = sheet.height
need = (max(ICONS) + 1) * cell
if sheet.width < need:
    wide = Image.new("RGBA", (need, cell), (0, 0, 0, 0))
    wide.paste(sheet, (0, 0))
    sheet = wide
for slot, name in ICONS.items():
    pic = Image.open("%s/art/items/%s.png" % (root, name)).convert("RGBA")
    if pic.size != (cell, cell):
        pic = pic.resize((cell, cell), Image.NEAREST)
    sheet.paste((0, 0, 0, 0), (slot * cell, 0, slot * cell + cell, cell))
    sheet.paste(pic, (slot * cell, 0))
# 414: the lore codex (scripts/codex_data.gd), the pirate captain's log (slot 48) turned a deep teal, gold kept
CODEX_SLOT, LOG_SLOT = 414, 48
if sheet.width < (CODEX_SLOT + 1) * cell:
    wide = Image.new("RGBA", ((CODEX_SLOT + 1) * cell, cell), (0, 0, 0, 0))
    wide.paste(sheet, (0, 0))
    sheet = wide
book = sheet.crop((LOG_SLOT * cell, 0, LOG_SLOT * cell + cell, cell))
px = book.load()
for y in range(cell):
    for x in range(cell):
        r, g, b, a = px[x, y]
        if a == 0:
            continue
        h, l, sat = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
        if h < 0.06 or h > 0.9:            # the red leather, not the gold
            r2, g2, b2 = colorsys.hls_to_rgb(0.5, l, sat * 0.8)
            px[x, y] = (int(r2 * 255), int(g2 * 255), int(b2 * 255), a)
sheet.paste((0, 0, 0, 0), (CODEX_SLOT * cell, 0, CODEX_SLOT * cell + cell, cell))
sheet.paste(book, (CODEX_SLOT * cell, 0))
sheet.save(root + "/art/items.png")
print("items.png: %d slots" % (sheet.width // cell))
