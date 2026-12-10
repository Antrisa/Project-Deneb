"""Placeholder icons for the crafted rings (10 Dec): the Leech ring's steel band or the Sunfire ring's gold band,
tinted for its metal, with the stone recoloured to its gem's own colour (taken from the gem's item icon).
Writes them into art/items.png from slot START on (the slots item_data.gd gives the rings), replacing what is
there, so running it again is safe. Run from the project folder:  python3 tools/dev/ring_icons.py
Until the art handoff's ring pictures come back."""
import colorsys, re, sys
from PIL import Image

START = 376
root = sys.argv[1] if len(sys.argv) > 1 else "."
src = open(root + "/scripts/item_data.gd").read()
icons = dict((k, int(v)) for k, v in re.findall(r'^\t"([a-z0-9_]+)": \{"name": "[^"]+", "icon": (\d+)', src, re.M))
# ring id -> (its gem, its band). Must match the rings in item_data.gd, in icon order.
RINGS = [("agate_ring", "lunar_agate", "copper"), ("olivine_ring", "moon_olivine", "copper"),
         ("jasper_ring", "regolith_jasper", "copper"), ("anorthosite_ring", "anorthosite", "iron"),
         ("ilmenite_ring", "ilmenite", "iron"), ("bead_ring", "orange_glass", "copper"),
         ("basalt_ring", "basalt_glass", "steel"), ("selenite_ring", "selenite_rose", "gold"),
         ("moon_opal_ring", "moon_opal", "gold"), ("spinel_ring", "spinel", "gold"),
         ("garnet_ring", "crater_garnet", "gold"), ("fire_opal_ring", "fire_opal", "gold"),
         ("tranquil_ring", "tranquillityite", "gold"), ("void_sapphire_ring", "void_sapphire", "titanium"),
         ("armalcolite_ring", "armalcolite", "titanium"), ("pearl_ring", "gloam_pearl", "gold"),
         ("sunstone_ring", "sunstone", "precursor"), ("sun_garnet_ring", "sun_garnet", "precursor"),
         ("dawn_ring", "dawn_opal", "precursor")]
# band hue shift and saturation for each metal, from the steel (leech) or gold (sunfire) band
BANDS = {"iron": ("steel", None), "steel": ("steel", None), "titanium": ("steel", (0.55, 0.12)),
         "copper": ("gold", (0.05, 0.75)), "gold": ("gold", None), "precursor": ("gold", (0.78, 0.45))}

sheet = Image.open(root + "/art/items.png").convert("RGBA")
cell = sheet.height


def icon(i):
    return sheet.crop((i * cell, 0, i * cell + cell, cell))


def gem_colour(gem):
    """The gem icon's average colour (outline and highlights left out), as hue, lightness and saturation."""
    n, rs, gs_, bs = 0, 0.0, 0.0, 0.0
    for r, g, b, a in icon(icons[gem]).get_flattened_data() if hasattr(Image.Image, "get_flattened_data") else icon(icons[gem]).getdata():
        if a < 200:
            continue
        h, l, s = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
        if 0.18 < l < 0.93:
            n += 1; rs += r; gs_ += g; bs += b
    return colorsys.rgb_to_hls(rs / n / 255, gs_ / n / 255, bs / n / 255)


def _stone(c, base, y):
    """Is this pixel of the source ring part of its stone? (The leech ring's violet chip; the sunfire's orange coal.)"""
    h, l, s = colorsys.rgb_to_hls(c[0] / 255, c[1] / 255, c[2] / 255)
    if base == "steel":
        return 0.68 < h < 0.9 and s > 0.25
    return y < 11 and s > 0.5 and (h < 0.12 or h > 0.95)


def make(ring, gem, metal):
    base, tint = BANDS[metal]
    src_i = icons["leech_ring" if base == "steel" else "sunfire_ring"]
    im = icon(src_i)
    gh, gl, gs = gem_colour(gem)
    px = im.load()
    stone_l = [colorsys.rgb_to_hls(*(c / 255 for c in px[x, y][:3]))[1] for y in range(cell) for x in range(cell)
               if px[x, y][3] and _stone(px[x, y], base, y)]
    mid = sum(stone_l) / len(stone_l)
    for y in range(cell):
        for x in range(cell):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            h, l, s = colorsys.rgb_to_hls(r / 255, g / 255, b / 255)
            if _stone((r, g, b, a), base, y):
                nr, ng, nb = colorsys.hls_to_rgb(gh, max(0.08, min(0.95, gl + (l - mid) * 0.9)), min(1.0, max(0.12, gs * 1.2)))
                px[x, y] = (int(nr * 255), int(ng * 255), int(nb * 255), a)
            elif tint and s > 0.08:
                nr, ng, nb = colorsys.hls_to_rgb(tint[0], l, s * tint[1] if tint[1] < 0.5 else min(1.0, s * tint[1] + 0.1))
                px[x, y] = (int(nr * 255), int(ng * 255), int(nb * 255), a)
            elif tint and base == "steel":
                nr, ng, nb = colorsys.hls_to_rgb(tint[0], l, tint[1])
                px[x, y] = (int(nr * 255), int(ng * 255), int(nb * 255), a)
    return im


need = START + len(RINGS)
if sheet.width < need * cell:
    wider = Image.new("RGBA", (need * cell, cell))
    wider.paste(sheet, (0, 0))
    sheet = wider
for k, (ring, gem, metal) in enumerate(RINGS):
    assert icons[ring] == START + k, (ring, icons[ring])
    sheet.paste(make(ring, gem, metal), ((START + k) * cell, 0))
sheet.save(root + "/art/items.png")
print(len(RINGS), "ring icons written from slot", START)
