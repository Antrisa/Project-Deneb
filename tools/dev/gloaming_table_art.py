"""Stand-in scene for The Gloaming Table (the Fae blackjack arcade game, 9 Dec 2026): your seat's view of a
half-octagon table in a twilight forest hall, the Fae dealer facing you. 466 x 319, straight edges only.
Run: python3 -I tools/dev/gloaming_table_art.py art/arcade/gloaming_table.png"""
import random, sys
from PIL import Image, ImageDraw
W, H = 466, 319
rnd = random.Random(21)
im = Image.new("RGBA", (W, H))
d = ImageDraw.Draw(im)
def lerp(a, b, t): return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))
def hexc(c): c = c.lstrip("#"); return (int(c[0:2], 16), int(c[2:4], 16), int(c[4:6], 16))
def glow(cx, cy, r, col, a):
    o = Image.new("RGBA", (W, H), (0, 0, 0, 0)); od = ImageDraw.Draw(o)
    for k in range(4, 0, -1):
        rr = r * k / 4
        od.polygon([(cx, cy - rr), (cx + rr, cy), (cx, cy + rr), (cx - rr, cy)], fill=hexc(col) + (a // k,))
    im.alpha_composite(o)
def poly(pts, col, a=255):
    if a == 255: d.polygon(pts, fill=hexc(col))
    else:
        o = Image.new("RGBA", (W, H), (0, 0, 0, 0)); ImageDraw.Draw(o).polygon(pts, fill=hexc(col) + (a,)); im.alpha_composite(o)

# the hall: dusk violet down to a teal haze
top, mid, low = hexc("#150f2e"), hexc("#2b2156"), hexc("#234a4f")
for y in range(H):
    t = y / 150
    d.line([(0, y), (W, y)], fill=lerp(top, mid, min(1, t * 1.4)) if t < 0.7 else lerp(mid, low, min(1, (t - 0.7) / 0.3)))
# far trunks, then nearer ones, each with a lit left edge and bark lines
for x, w, col, lit in [(38, 16, "#1c1640", "#2a2258"), (118, 12, "#1c1640", "#2a2258"), (330, 14, "#1c1640", "#2a2258"), (408, 18, "#1c1640", "#2a2258"),
                       (-6, 34, "#110c26", "#231a48"), (72, 24, "#110c26", "#231a48"), (366, 26, "#110c26", "#231a48"), (438, 34, "#110c26", "#231a48")]:
    d.rectangle([x, 0, x + w, 150], fill=hexc(col)); d.rectangle([x, 0, x + 2, 150], fill=hexc(lit))
    for k in range(6):
        yy = rnd.randint(4, 140); d.line([(x + rnd.randint(4, w - 3), yy), (x + rnd.randint(4, w - 3), yy + rnd.randint(8, 20))], fill=hexc(lit))
# a leafy canopy along the top: overlapping angular clumps
for k in range(34):
    x = rnd.randint(-10, W); y = rnd.randint(-6, 20); s = rnd.randint(10, 22)
    col = rnd.choice(["#1d3a3a", "#18302f", "#23463f", "#142726"])
    d.polygon([(x, y), (x + s, y - s // 3), (x + s * 2, y), (x + s * 2 - 3, y + s // 2), (x + s, y + s * 2 // 3), (x + 3, y + s // 2)], fill=hexc(col))
# hanging lanterns: diamonds on threads
for x, y, col in [(100, 46, "#f0cc60"), (160, 30, "#7fd6b4"), (300, 34, "#e889b8"), (352, 52, "#f0cc60"), (54, 70, "#7fd6b4"), (420, 78, "#e889b8")]:
    d.line([(x, 0), (x, y - 6)], fill=hexc("#3b3168"))
    glow(x, y, 22, col, 70)
    d.polygon([(x, y - 6), (x + 4, y), (x, y + 7), (x - 4, y)], fill=hexc(col))
    d.polygon([(x, y - 6), (x - 4, y), (x, y)], fill=lerp(hexc(col), (255, 255, 255), 0.5))
    d.line([(x - 2, y - 7), (x + 2, y - 7)], fill=hexc("#8c7a4a"))
# two big mushroom lamps at the back corners (stem, angular cap, underside glow)
for cx, flip in [(52, 1), (414, -1)]:
    glow(cx, 112, 46, "#7fd6b4", 60)
    d.polygon([(cx - 6, 150), (cx - 4, 112), (cx + 4, 112), (cx + 6, 150)], fill=hexc("#cfe9dc"))
    d.polygon([(cx + 1, 150), (cx + 2, 112), (cx + 4, 112), (cx + 6, 150)], fill=hexc("#8fb8ac"))
    d.polygon([(cx - 26, 112), (cx - 20, 98), (cx - 8, 90), (cx + 8, 90), (cx + 20, 98), (cx + 26, 112)], fill=hexc("#7a3f9a"))
    d.polygon([(cx - 26, 112), (cx - 20, 98), (cx - 8, 90), (cx + 2, 90), (cx - 6, 98), (cx - 12, 112)], fill=hexc("#9a5cc0"))
    d.polygon([(cx + 10, 112), (cx + 14, 98), (cx + 8, 90), (cx + 20, 98), (cx + 26, 112)], fill=hexc("#57297a"))
    d.rectangle([cx - 24, 112, cx + 24, 114], fill=hexc("#bff3dc"))
    for sx, sy in [(-14, 102), (-2, 95), (9, 101), (17, 107)]:
        d.polygon([(cx + sx, sy - 2), (cx + sx + 3, sy), (cx + sx, sy + 2), (cx + sx - 3, sy)], fill=hexc("#f3d9ff"))

# ---- the dealer
cx = 233
# wings: two pairs, pale and see-through, with veins
for s in (-1, 1):
    poly([(cx + s * 14, 84), (cx + s * 58, 30), (cx + s * 92, 22), (cx + s * 100, 44), (cx + s * 70, 80), (cx + s * 30, 96)], "#a7f0e0", 70)
    poly([(cx + s * 14, 96), (cx + s * 66, 92), (cx + s * 96, 104), (cx + s * 88, 122), (cx + s * 44, 120)], "#c9b5ff", 60)
    for tx, ty in [(92, 24), (98, 42), (74, 76)]:
        d.line([(cx + s * 16, 86), (cx + s * tx, ty)], fill=(215, 250, 240, 255))
    d.line([(cx + s * 16, 98), (cx + s * 92, 108)], fill=(225, 215, 255, 255))
    d.line([(cx + s * 58, 30), (cx + s * 92, 22), (cx + s * 100, 44)], fill=(230, 255, 248, 255))
# hair behind: long, silver-lilac, darker on the right
d.polygon([(cx - 20, 44), (cx - 14, 30), (cx + 14, 30), (cx + 20, 44), (cx + 26, 96), (cx + 18, 126), (cx - 18, 126), (cx - 26, 96)], fill=hexc("#d8cdf0"))
d.polygon([(cx + 6, 30), (cx + 14, 30), (cx + 20, 44), (cx + 26, 96), (cx + 18, 126), (cx + 8, 126), (cx + 14, 90)], fill=hexc("#a898cf"))
# shoulders and dress: moss green, gold collar, lit from the top left
d.polygon([(cx - 34, 126), (cx - 30, 84), (cx - 12, 72), (cx + 12, 72), (cx + 30, 84), (cx + 34, 126)], fill=hexc("#2f7a57"))
d.polygon([(cx + 4, 72), (cx + 12, 72), (cx + 30, 84), (cx + 34, 126), (cx + 16, 126), (cx + 18, 90)], fill=hexc("#1f5a40"))
d.polygon([(cx - 30, 84), (cx - 12, 72), (cx - 6, 72), (cx - 22, 86), (cx - 26, 110)], fill=hexc("#49a077"))
d.polygon([(cx - 12, 72), (cx, 92), (cx + 12, 72), (cx + 8, 70), (cx, 84), (cx - 8, 70)], fill=hexc("#f0cc60"))
d.polygon([(cx - 8, 70), (cx, 84), (cx + 8, 70)], fill=hexc("#ecd3c0"))
for k in range(5):
    d.rectangle([cx - 1, 96 + k * 6, cx + 1, 98 + k * 6], fill=hexc("#f0cc60"))
# neck and head (an octagon), pointed ears
d.rectangle([cx - 5, 62, cx + 5, 72], fill=hexc("#dcbfae"))
d.polygon([(cx - 16, 46), (cx - 30, 36), (cx - 15, 54)], fill=hexc("#ecd3c0"))
d.polygon([(cx + 16, 46), (cx + 30, 36), (cx + 15, 54)], fill=hexc("#cfb0a0"))
d.polygon([(cx - 9, 34), (cx + 9, 34), (cx + 15, 42), (cx + 15, 56), (cx + 8, 66), (cx - 8, 66), (cx - 15, 56), (cx - 15, 42)], fill=hexc("#f1dccb"))
d.polygon([(cx + 6, 34), (cx + 9, 34), (cx + 15, 42), (cx + 15, 56), (cx + 8, 66), (cx + 3, 66), (cx + 10, 54)], fill=hexc("#d9bca9"))
# fringe, eyes, mouth, cheek
d.polygon([(cx - 15, 44), (cx - 10, 32), (cx + 10, 32), (cx + 15, 44), (cx + 8, 40), (cx + 2, 44), (cx - 4, 39), (cx - 10, 45)], fill=hexc("#e6dcf7"))
for ex in (-8, 4):
    d.rectangle([cx + ex, 48, cx + ex + 4, 51], fill=hexc("#2a1c47")); d.rectangle([cx + ex + 1, 48, cx + ex + 2, 49], fill=hexc("#7fd6b4"))
    d.line([(cx + ex - 1, 46), (cx + ex + 5, 46)], fill=hexc("#8a6fb0"))
d.line([(cx - 3, 59), (cx + 3, 59)], fill=hexc("#b0566a")); d.point((cx + 4, 58), fill=hexc("#b0566a")); d.point((cx - 4, 58), fill=hexc("#b0566a"))
d.rectangle([cx - 11, 54, cx - 9, 55], fill=hexc("#f0b8b8")); d.rectangle([cx + 9, 54, cx + 11, 55], fill=hexc("#e0a8a8"))
# a crown of small flowers
for fx, col in [(-12, "#e889b8"), (-6, "#f0cc60"), (0, "#ffffff"), (6, "#e889b8"), (12, "#7fd6b4")]:
    d.polygon([(cx + fx, 29), (cx + fx + 3, 32), (cx + fx, 35), (cx + fx - 3, 32)], fill=hexc(col)); d.point((cx + fx, 32), fill=hexc("#8c5a2a"))

# ---- the table: a half octagon. Wood rim, gold line, mossy felt
rim = [(18, 152), (70, 124), (396, 124), (448, 152), (466, 204), (466, H), (0, H), (0, 204)]
d.polygon(rim, fill=hexc("#3a2416"))
d.polygon([(22, 154), (72, 128), (394, 128), (444, 154), (462, 206), (462, H), (4, H), (4, 206)], fill=hexc("#5b3a22"))
d.line([(22, 154), (72, 128), (394, 128), (444, 154)], fill=hexc("#8a5d38"))
d.polygon([(30, 158), (76, 134), (390, 134), (436, 158), (454, 208), (454, H), (12, H), (12, 208)], fill=hexc("#c9a544"))
felt = [(32, 160), (77, 136), (389, 136), (434, 160), (452, 209), (452, H), (14, H), (14, 209)]
d.polygon(felt, fill=hexc("#2b5a3e"))
# felt shading: lighter toward the middle top, darker at the near edge, then a nap of specks
o = Image.new("RGBA", (W, H), (0, 0, 0, 0)); od = ImageDraw.Draw(o)
od.polygon([(110, 140), (356, 140), (400, 190), (233, 236), (66, 190)], fill=(90, 160, 110, 40))
od.polygon([(14, 270), (452, 270), (452, H), (14, H)], fill=(10, 30, 20, 60))
mask = Image.new("L", (W, H), 0); ImageDraw.Draw(mask).polygon(felt, fill=255)
im.paste(Image.alpha_composite(im, o), (0, 0), mask)
d = ImageDraw.Draw(im)
for k in range(1400):
    x, y = rnd.randint(14, 452), rnd.randint(136, H - 1)
    if mask.getpixel((x, y)):
        d.point((x, y), fill=hexc(rnd.choice(["#316646", "#285438", "#2e6042", "#244d34"])))
# the betting line: a pale angled band, and vines stitched at the corners
band = [(96, 196), (140, 176), (326, 176), (370, 196)]
d.line(band, fill=hexc("#6fae82")); d.line([(x, y + 1) for x, y in band], fill=hexc("#3f7a54"))
for x0, s in [(40, 1), (426, -1)]:
    for k in range(6):
        x, y = x0 + s * k * 7, 176 + k * 5
        d.polygon([(x, y), (x + s * 4, y - 3), (x + s * 6, y + 1), (x + s * 2, y + 3)], fill=hexc("#5fa873"))
# her hands on the felt
for s in (-1, 1):
    d.polygon([(cx + s * 30, 104), (cx + s * 44, 128), (cx + s * 40, 142), (cx + s * 30, 142), (cx + s * 24, 124)], fill=hexc("#2f7a57" if s < 0 else "#1f5a40"))
    d.polygon([(cx + s * 30, 140), (cx + s * 41, 140), (cx + s * 43, 146), (cx + s * 36, 149), (cx + s * 29, 146)], fill=hexc("#f1dccb" if s < 0 else "#d9bca9"))
# the card shoe (right) and her stack of fairy gold (left), with depth
d.polygon([(338, 140), (372, 140), (378, 152), (344, 152)], fill=hexc("#6a4a8f")); d.polygon([(344, 152), (378, 152), (378, 160), (344, 160)], fill=hexc("#48306a"))
d.polygon([(338, 140), (344, 152), (344, 160), (338, 148)], fill=hexc("#7d5aa6")); d.rectangle([348, 153, 374, 157], fill=hexc("#f2efe7"))
for i, (x, n) in enumerate([(92, 5), (104, 7), (116, 4)]):
    for k in range(n):
        y = 156 - k * 3
        d.rectangle([x, y, x + 9, y + 2], fill=hexc("#f0cc60")); d.rectangle([x, y + 2, x + 9, y + 2], fill=hexc("#a8842c")); d.point((x + 1, y), fill=(255, 245, 200))
# the near rail: where your patrons sit
d.rectangle([0, H - 6, W, H], fill=hexc("#3a2416")); d.line([(0, H - 6), (W, H - 6)], fill=hexc("#8a5d38"))
im.save(sys.argv[1])
