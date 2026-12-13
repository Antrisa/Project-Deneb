"""Draw the six 48-frame Shuttle Bay loops on their native 24 px grid.

    python tools/dev/bay_panoramas.py OUT_DIR

The two banks share one view. A short hidden interval behind the launch
doors lets the rover and moon traverse both windows in a single 8 s loop.
The game selects the event and atlas row in scripts/bay_window.gd.
"""
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

BANKS = ((192, 0, 240), (720, 264, 312))  # atlas x, view x, width
W, H, FRAMES = 576, 48, 48
VIEWS = ("quiet", "eclipse", "sunrise", "impacts", "moonrise", "rover")
# The far rim, crater wall and regolith from cool shadow to dusty rose.
NIGHT = "231f3d 372e56 4f486b 696583 817e99 a596ae d7b7bd ffdbb9"
GOLD = "342441 58344f 844760 a05e5a c5795d e99761 fbc577 fff0b3"
DARK = "13152d 1b1d38 252643 2d3052 3b3b61 4c5071 5b6586 8185a0"
Y, X = np.mgrid[:H, :W]


def colors(s):
    return np.array([list(bytes.fromhex(v)) for v in s.split()], np.uint8)


def hills():
    """Palette indices. Keep the facets, talus, shadows and stones fixed across all events."""
    rng = random.Random(3041)
    im = Image.new("L", (W, H), 255)
    draw = ImageDraw.Draw(im)
    for off, count, level, amp in ((-26, 18, 27, 9), (-19, 15, 30, 8)):
        x = off
        for j in range(count):
            width = rng.randint(34, 61)
            peak = x + rng.randrange(10, width - 10)
            y = level - rng.randint(3, amp)
            if 10 < peak < 73 or 432 < peak < 488:
                y -= 5
            lo = 2 if level == 27 else 0
            draw.polygon([(x, level), (peak - 6, y + 2), (peak, y), (peak + 6, y + 1),
                          (x + width, level), (x + width, 35), (x, 35)], lo)
            draw.polygon([(x, level), (peak - 6, y + 2), (peak, y), (peak + 2, y + 2),
                          (peak - 2, y + 2), (peak - 7, level - 3), (peak - 3, level - 5),
                          (peak, level), (x, level + 1)], lo + 2)
            draw.line([(x + 2, level - 1), (peak - 6, y + 2), (peak, y), (peak + 2, y)], lo + 4)
            draw.line([(peak + 3, y + 2), (peak + 8, y + 3), (peak + 14, y + 6)], lo + 1)
            x += width - 9
    draw.rectangle((0, 29, W, H), 4)
    draw.rectangle((0, 30, W, 31), 5)
    for _ in range(190):
        x, y = rng.randrange(W), rng.randint(27, 44)
        draw.line((x, y, x + rng.randint(1, 9), y), rng.choice((3, 3, 4, 5, 5, 6)))
    for x, y, r in ((15, 40, 16), (69, 32, 6), (103, 42, 14), (179, 40, 10),
                    (225, 39, 6), (287, 40, 13), (340, 32, 5), (412, 42, 17),
                    (461, 32, 8), (521, 39, 11), (565, 32, 6)):
        h = (r + 3) // 6
        draw.ellipse((x-r-2, y-h, x+r+1, y+h+1), 6)
        draw.ellipse((x-r, y-h, x+r, y+h), 1)
        draw.ellipse((x-r+2, y, x+r-1, y+h), 3)
        draw.line((x-r//2, y+h, x+r//2, y+h), 5)
    for _ in range(40):
        x, y = rng.randrange(W), rng.randint(32, 45)
        h = 1 if y < 38 else rng.randrange(1, 4)
        draw.line((x, y, x+h*3, y), 2)
        draw.polygon([(x-2, y), (x, y-h), (x+h, y-h+1), (x+h, y)], 1)
        draw.line((x-1, y, x, y-h), 6)
    return np.asarray(im)


def sky():
    a = Image.new("RGB", (W, H), "#0b1029")
    d = ImageDraw.Draw(a)
    for y, c in [(10, "#10132f"), (15, "#191a41"), (19, "#24224e"), (23, "#393063")]:
        d.rectangle((0, y, W, H), c)
    rng = random.Random(108)
    for _ in range(114):
        x, y = rng.randrange(W), rng.randrange(2, 24)
        d.point((x, y), rng.choice(("#515584", "#818bc3", "#ffdfb3", "#b3ebf5")))
    for x, y in ((27, 8), (135, 16), (189, 10), (348, 9), (396, 16), (517, 8)):
        d.line((x, y-1, x, y+1), "#9c8bcc")
        d.line((x-1, y, x+1, y), "#7375b2")
        d.point((x, y), "#fff5d8")
    return a


def glazing():
    out = Image.new("RGBA", (W, H))
    d = ImageDraw.Draw(out)
    for _, left, width in BANKS:
        right = left + width - 1
        for y, c in ((0, "#242337"), (1, "#48445c"), (2, "#282438"),
                     (44, "#221f34"), (45, "#d4a576"), (46, "#716076"), (47, "#352c46")):
            d.line((left, y, right, y), c)
        for x in list(range(left, right, 48)) + [right - 2]:
            d.rectangle((x, 2, x+2, 44), "#241f35")
            d.line((x+1, 2, x+1, 43), "#685a72")
            for y in (3, 41):
                d.rectangle((x, y, x+2, y+2), "#49435a")
                d.point((x+1, y+1), "#cca58b")
            if x < right - 10:
                # Hard, very faint reflected panes. No filtering between rows.
                d.polygon([(x+7, 3), (x+15, 3), (x+3, 18), (x+3, 9)], (149, 187, 234, 27))
                d.line((x+19, 3, x+3, 23), (163, 190, 244, 22), 2)
    return out


def amber(d, f):
    for row in ((33, 112, 211), (294, 425, 534)):
        for i, x in enumerate(row):
            k = (f - i*8) % 24
            d.line((x-2, 39, x+3, 39), "#33243e")
            d.rectangle((x-1, 36, x+1, 38), "#412d49")
            d.point((x-1, 37), "#f2b873")
            d.rectangle((x-1, 34, x+1, 35), "#c35c38")
            if k < 7:
                d.rectangle((x-1, 34, x+1, 35), "#ffb240")
                d.line((x-1, 34, x+1, 34), "#fff5ad")
                if 1 <= k <= 4:
                    d.line((x-2, 35, x+2, 35), "#ffd46b")
                    d.line((x, 33, x, 36), "#fff6c9")
                    d.line((x-3, 40, x+2, 40), "#f6b576")


def moon(a, f):
    x = round(-12 + f * 600/47)
    y = round(29 - 18*math.sin(math.pi*f/47))
    d = ImageDraw.Draw(a)
    d.ellipse((x-6, y-6, x+6, y+6), "#a193ce")
    d.ellipse((x-6, y-6, x+4, y+5), "#f2b880")
    d.ellipse((x-6, y-6, x+3, y+3), "#fff0bc")
    d.ellipse((x-4, y-3, x-2, y-1), "#f3b984")
    d.line((x, y+2, x+1, y+2), "#efb079")


def rover(d, f):
    # The camera is still. Let the vehicle cross the viewport before looping.
    x, y = round(-15 + f*610/47), 35
    d.line((x-9, y+1, x+13, y+1), "#473252")
    for wheel in (-6, 0, 6):
        d.ellipse((x+wheel-2, y-2, x+wheel+2, y+1), "#221f36")
        d.point((x+wheel, y), "#b0958b")
    y -= (f % 4 == 1)
    d.line((x-6, y-5, x-7, y-11), "#342847")
    d.point((x-7, y-11), "#ff9552")
    d.rectangle((x-8, y-5, x+8, y-2), "#2a223c")
    d.rectangle((x-7, y-5, x+7, y-4), "#ec8a38")
    d.rectangle((x-6, y-7, x-2, y-5), "#756779")
    d.line((x-6, y-7, x-2, y-7), "#ede0c1")
    d.rectangle((x, y-9, x+6, y-4), "#342541")
    d.rectangle((x+1, y-8, x+5, y-5), "#e2c69a")
    d.rectangle((x+3, y-7, x+5, y-6), "#318ba0")
    d.point((x+3, y-7), "#bcfffa")
    d.line((x+7, y-4, x+9, y-4), "#fff8be")
    for i in range(4):
        d.point((x-10-2*i, y-(f+i)%3), "#eed3bb")


def meteors(d, f):
    for x, y, when in ((61, 35, 4), (172, 31, 16), (282, 33, 38), (368, 30, 12),
                       (440, 37, 26), (488, 32, 31), (505, 36, 34)):
        k = (f - when) % FRAMES
        if k >= 45:
            j = k - 48
            d.line((x-j*4+3, y+j*8-5, x-j*4, y+j*8), "#efa481")
            d.point((x-j*4, y+j*8), "#fff6c9")
        if k < 2:
            r = 3 - k*2
            d.line((x-r, y, x+r, y), "#fff3ac")
            d.line((x, y-r-1, x, y+1), "#fffbde")
        elif k < 9:
            for u in (-1, 1):
                for dx, h in ((.6, .41), (.9, .23), (1.5, .12)):
                    d.point((x+round(u*k*dx), y-round(h*k*(9-k))), "#ffd7a5" if k < 5 else "#bf9caa")


def atlas(event, plane, stars, frame):
    out = Image.new("RGB", (1200, H*FRAMES))
    regolith = plane != 255
    base = colors(NIGHT)[plane.clip(0, 7)]
    alternate = colors(GOLD if event == "sunrise" else DARK)[plane.clip(0, 7)]
    for f in range(FRAMES):
        sky_frame = stars.copy()
        if event == "moonrise":
            moon(sky_frame, f)
        a = np.array(sky_frame)
        light = base
        if event in ("eclipse", "sunrise"):
            # Both edges of the band leave the windows, so frame 47 joins frame 0.
            center = -465 + f * (W + 930) / 47
            progress = X + (Y-28) * (5 if event == "sunrise" else -2)
            amount = np.clip((365 - np.abs(progress-center)) / 36, 0, 1)
            amount = (np.rint(amount*4)/4)[..., None]
            light = base * (1-amount) + alternate*amount
        a[regolith] = light[regolith]
        im = Image.fromarray(a)
        draw = ImageDraw.Draw(im)
        if event == "impacts":
            meteors(draw, f)
        if event == "rover":
            rover(draw, f)
        amber(draw, f)
        im.paste(frame, mask=frame)
        for dst, left, width in BANKS:
            out.paste(im.crop((left, 0, left + width, H)), (dst, H * f))
    return out


if __name__ == "__main__":
    directory = Path(sys.argv[1])
    directory.mkdir(parents=True, exist_ok=True)
    background = hills(), sky(), glazing()
    for name in VIEWS:
        atlas(name, *background).save(directory / (name + ".png"), optimize=True)
