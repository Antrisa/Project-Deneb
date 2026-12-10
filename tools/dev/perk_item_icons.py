"""Icons for the heart-event perks' things (10 Dec): the artist's own pictures from art/items/, copied into
art/items.png at the slots item_data.gd gives them (400 on), widening the strip when it needs to. Running it again
is safe. Run from the project folder:  python3 tools/dev/perk_item_icons.py"""
import sys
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
sheet.save(root + "/art/items.png")
print("items.png: %d slots" % (sheet.width // cell))
