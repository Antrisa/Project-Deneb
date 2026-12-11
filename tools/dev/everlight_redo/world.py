"""How the sectors of Tidelight's twilight strip fit together after the redo (11 Dec mock-up): west is the sun,
east is the night, and the maps run in that order, so walking anywhere tells you where you are."""
import os
from PIL import Image, ImageDraw, ImageFont

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'out')
B = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 15)
R = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 12)
H = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 20)
W_, H_ = 1400, 560
im = Image.new('RGB', (W_, H_))
d = ImageDraw.Draw(im)
# sky band: blinding west to night east
for x in range(W_):
    t = x / (W_ - 1)
    stops = [(0, (250, 236, 200)), (0.22, (232, 160, 90)), (0.45, (150, 120, 150)), (0.7, (60, 60, 100)), (1, (18, 20, 40))]
    for (a, ca), (b, cb) in zip(stops, stops[1:]):
        if a <= t <= b:
            f = (t - a) / (b - a); c = tuple(int(ca[i] + (cb[i] - ca[i]) * f) for i in range(3)); break
    d.line([(x, 0), (x, H_)], fill=c)
d.text((20, 14), 'Tidelight after the redo: sun in the west, night in the east', font=H, fill=(30, 24, 40))
boxes = {
    'glare': (30, 250, 190, 330, 'The Glare', 'the dungeon (25 legs)', (176, 86, 58)),
    'road': (230, 250, 400, 330, 'Sunward Road', 'NEW: scrub, scorched,\nglass flats, the waystone', (232, 160, 90)),
    'village': (450, 230, 650, 350, 'Everlight Falls', 'the village (option A or B)', (172, 175, 120)),
    'farm': (390, 80, 560, 160, 'Falls farm', 'NEW: farm on the river\nabove the falls', (122, 74, 46)),
    'lake': (600, 80, 770, 160, 'Upper Lake', 'the lake and Flower Hill', (86, 143, 149)),
    'timber': (700, 250, 860, 330, 'Timber Reach', 'logging, the spring', (80, 110, 80)),
    'night': (900, 250, 1060, 330, 'Nightfall Forest', 'the root gate, ward lamp', (55, 70, 90)),
    'deep': (1100, 250, 1270, 330, 'Deep Nightfall', 'Ravines, Seams, Approach', (45, 50, 80)),
    'hollow': (1100, 400, 1270, 480, "Warden's Hollow", 'the crystal, ward lamp', (90, 60, 140)),
}
def mid(k, side):
    x0, y0, x1, y1 = boxes[k][:4]
    return {'l': (x0, (y0 + y1) // 2), 'r': (x1, (y0 + y1) // 2), 't': ((x0 + x1) // 2, y0), 'b': ((x0 + x1) // 2, y1)}[side]
for a, sa, b, sb in [('road', 'l', 'glare', 'r'), ('village', 'l', 'road', 'r'), ('village', 'r', 'timber', 'l'),
                     ('timber', 'r', 'night', 'l'), ('night', 'r', 'deep', 'l'), ('deep', 'b', 'hollow', 't')]:
    d.line([mid(a, sa), mid(b, sb)], fill=(250, 245, 230), width=4)
d.line([((boxes['village'][0] + 40), boxes['village'][1]), (475, 160)], fill=(250, 245, 230), width=4)
d.line([((boxes['village'][2] - 40), boxes['village'][1]), (685, 160)], fill=(250, 245, 230), width=4)
d.line([(560, 120), (600, 120)], fill=(250, 245, 230), width=2)
d.line([(1060, 300), (1100, 440)], fill=(120, 230, 210), width=2)
d.text((1040, 360), 'ward lamp', font=R, fill=(140, 240, 220))
for k, (x0, y0, x1, y1, name, sub, col) in boxes.items():
    d.rounded_rectangle([x0, y0, x1, y1], 8, fill=col, outline=(250, 245, 230), width=2)
    light = sum(col) > 330
    fg = (30, 24, 30) if light else (250, 245, 235)
    d.text((x0 + 10, y0 + 8), name, font=B, fill=fg)
    d.multiline_text((x0 + 10, y0 + 32), sub, font=R, fill=fg, spacing=2)
d.text((455, 360), 'the falls: stairs up to Upper Lake;\nthe farm trail climbs round the cliff', font=R, fill=(30, 24, 40), spacing=2)
d.multiline_text((30, 420), 'What changes:\n- The Glare is reached on foot, down a road that gets brighter and hotter as you go,\n  instead of a waystone standing at the village edge.\n'
                 '- The village gets its falls back, with the river running through it.\n- The Falls farm sits on the river above the falls, next to Upper Lake.\n'
                 '- Timber Reach, Nightfall and the Hollow stay where they are.', font=R, fill=(30, 24, 40), spacing=3)
im.save(os.path.join(OUT, 'world.png'))
