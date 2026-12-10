"""Placeholder art for the museum's aquarium wall (10 Dec): art/lunar/aquarium_tank.png.

Zachary, 10 Dec: "an aquarium somewhere to donate fish and see em swimming like in a wall". Two long tanks are set
into the museum's north wall (tools/survey.py). This draws one tank, 18 tiles wide and 4 tall on the 24-pixel art
grid (432 x 96): as tall as the wall, up to the cornice that leans over it, so the glass replaces the wall (Zachary, 10 Dec: "it can be as tall as the wall like
it replaces the wall"): a copper-and-steel frame flush with the wall, dark water, a sand bed with stones and weed. Straight
and 45-degree edges only (no circles). The fish, bubbles and the glass glint are drawn over it by the game
(scripts/aquarium.gd), so this picture holds no fish. To be redrawn properly in the ChatGPT art pass.

Run: python3 tools/dev/aquarium/tank_art.py
"""
import os
import random
from PIL import Image, ImageDraw

W, H = 432, 96
FRAME = (110, 84, 64, 255)          # the copper housing
FRAME_LIT = (168, 112, 74, 255)
FRAME_DK = (58, 44, 38, 255)
STEEL = (88, 96, 104, 255)
WATER_TOP = (52, 110, 128)
WATER_BOT = (18, 44, 62)
SAND = (154, 136, 98, 255)
SAND_DK = (118, 102, 72, 255)
STONE = (92, 96, 98, 255)
STONE_LIT = (128, 132, 132, 255)
WEED = (58, 120, 82, 255)
WEED_DK = (36, 84, 60, 255)

random.seed(7)
im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
d = ImageDraw.Draw(im)

# housing
d.rectangle([0, 0, W - 1, H - 1], fill=FRAME_DK)
d.rectangle([1, 1, W - 2, H - 2], fill=FRAME)
d.line([1, 1, W - 2, 1], fill=FRAME_LIT)
d.rectangle([0, 0, W - 1, 6], fill=STEEL)                 # the top lip, with the light strip
d.line([0, 6, W - 1, 6], fill=FRAME_DK)
for x in range(8, W - 8, 24):
    d.rectangle([x, 2, x + 11, 4], fill=(214, 236, 230, 255))
d.rectangle([0, H - 8, W - 1, H - 1], fill=STEEL)          # the base plinth
d.line([0, H - 8, W - 1, H - 8], fill=FRAME_DK)
for x in range(6, W - 6, 48):
    d.rectangle([x, H - 5, x + 2, H - 4], fill=FRAME_LIT)  # rivets (square)

# water, darker toward the bottom
x0, y0, x1, y1 = 4, 8, W - 5, H - 10
for y in range(y0, y1 + 1):
    k = (y - y0) / (y1 - y0)
    c = tuple(int(a + (b - a) * k) for a, b in zip(WATER_TOP, WATER_BOT)) + (255,)
    d.line([x0, y, x1, y], fill=c)
# light shafts falling from the lamp strip, 45 degrees
for sx in range(20, W, 72):
    for i in range(0, y1 - y0):
        for w in range(6):
            x = sx + i // 2 + w
            if x0 <= x <= x1:
                r, g, b, a = im.getpixel((x, y0 + i))
                im.putpixel((x, y0 + i), (min(255, r + 10), min(255, g + 12), min(255, b + 12), 255))

# sand bed with a stepped (45-degree) top
sand_top = y1 - 6
for x in range(x0, x1 + 1):
    t = sand_top + (1 if (x // 30) % 2 else 0)
    d.line([x, t, x, y1], fill=SAND)
    if (x * 7) % 11 == 0:
        d.point([x, t + 2 + x % 3], fill=SAND_DK)
# stones: chamfered blocks
for sx in (40, 130, 214, 300, 380):
    w, h = random.choice([(10, 6), (14, 7), (8, 5)])
    top = sand_top - h + 2
    d.polygon([(sx + 2, top), (sx + w - 2, top), (sx + w, top + 2), (sx + w, sand_top + 3), (sx, sand_top + 3), (sx, top + 2)], fill=STONE)
    d.line([sx + 2, top, sx + w - 3, top], fill=STONE_LIT)
# weed: zigzag stalks
for sx in (14, 22, 70, 96, 118, 160, 188, 250, 276, 300, 330, 356, 392, 410):
    h = random.randint(14, 50)
    for i in range(h):
        x = sx + (1 if (i // 4) % 2 else 0)
        d.point([x, sand_top - i], fill=WEED if i % 3 else WEED_DK)
        if i % 6 == 2:
            d.point([x + 1, sand_top - i], fill=WEED)
            d.point([x - 1, sand_top - i - 1], fill=WEED_DK)

out = os.path.join(os.path.dirname(__file__), "..", "..", "..", "art", "lunar", "aquarium_tank.png")
im.save(os.path.normpath(out))
print("wrote", os.path.normpath(out))
