"""Preview sheets for art/decor: python3 tools/dev/decor/decor_previews.py art/decor previews/decor <categories,comma> <file.png>.
Pieces on a warm floor with game-strength ground shadows; fences as joined rows; floors tiled 2x2."""
import json, os, sys
from PIL import Image, ImageDraw, ImageFont
SRC, OUT, cats, name = sys.argv[1], sys.argv[2], set(sys.argv[3].split(",")), sys.argv[4]
man = json.load(open(os.path.join(SRC, "manifest.json")))
floor = Image.open(os.path.join(SRC, "parquet.png")) if os.path.exists(os.path.join(SRC, "parquet.png")) else None
font = ImageFont.load_default()
items = []
for m in man:
    if m["category"] not in cats: continue
    for f in m["files"]:
        if f.endswith("_glow.png"): continue
        im = Image.open(os.path.join(SRC, f)).convert("RGBA")
        if m["category"] == "flooring" and not f.endswith("_strip.png"):
            t = Image.new("RGBA", (48, 48)); [t.paste(im, (x, y)) for x in (0, 24) for y in (0, 24)]; items.append((f[:-4], t, 0)); continue
        if m.get("fence") and f.endswith("_strip.png"):
            fr = [im.crop((k * 24, 0, k * 24 + 24, 48)) for k in range(4)]
            row = Image.new("RGBA", (120, 48)); [row.alpha_composite(fr[k], (i * 24, 0)) for i, k in enumerate([1, 3, 3, 2])]
            row.alpha_composite(fr[0], (96, 0)); items.append((f[:-4] + " (row + alone)", row, 0)); continue
        foot = m["footprint"][0] * 24 if not (f.endswith(("_left.png", "_right.png")) and m["footprint"][0] > 1) else 24
        if f.endswith("_side.png"): foot = 48
        items.append((f[:-4], im, foot if not m.get("wall") and not m.get("floor") and not m.get("walkable") else 0))
rows, row, rw = [], [], 0
for it in items:
    w = max(it[1].width + 10, 64)
    if rw + w > 560 and row: rows.append(row); row, rw = [], 0
    row.append(it); rw += w
rows.append(row)
H = sum(max(i.height for _, i, _ in r) + 18 for r in rows); W = max(sum(max(i.width + 10, 64) for _, i, _ in r) for r in rows)
bg = Image.new("RGBA", (W, H))
if floor:
    for y in range(0, H, 24):
        for x in range(0, W, 24): bg.paste(floor, (x, y))
else: bg.paste((150, 100, 60, 255), (0, 0, W, H))
y = 0
for r in rows:
    rh = max(i.height for _, i, _ in r); x = 0
    for lab, im, foot in r:
        ox = x + 5; oy = y + rh - im.height
        if foot:
            sh = Image.new("RGBA", bg.size); d = ImageDraw.Draw(sh)
            fx = ox + (im.width - foot) // 2; fy = y + rh - 1
            d.polygon([(fx + 4, fy - 5), (fx + foot - 5, fy - 5), (fx + foot - 1, fy - 2), (fx + foot - 2, fy + 1), (fx + foot - 5, fy + 2), (fx + 4, fy + 2), (fx + 1, fy + 1), (fx, fy - 2)], fill=(34, 16, 26, 105))
            bg.alpha_composite(sh)
        bg.alpha_composite(im, (ox, oy)); x += max(im.width + 10, 64)
    y += rh + 18
big = bg.resize((W * 3, H * 3), Image.NEAREST); d = ImageDraw.Draw(big); y = 0
for r in rows:
    rh = max(i.height for _, i, _ in r); x = 0
    for lab, im, foot in r:
        tx, ty = x * 3 + 6, (y + rh) * 3 + 6
        d.rectangle([tx - 2, ty - 1, tx + len(lab) * 6 + 2, ty + 11], fill=(30, 20, 20, 225)); d.text((tx, ty), lab, fill=(255, 243, 214, 255), font=font)
        x += max(im.width + 10, 64)
    y += rh + 18
big.save(os.path.join(OUT, name))
