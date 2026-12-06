"""Bake one break-apart strip from the original Nightfall trunk at its native size."""
import math
import random

from PIL import Image, ImageDraw

CLEAR = (0, 0, 0, 0)
CUT = ((82, 54, 48), (149, 101, 72), (207, 153, 98))


def split_sheet(source, vertical, seed):
    # Work along the grain. Transposing back preserves the vertical log's original lighting.
    source = source.convert('RGBA')
    src = source.transpose(Image.Transpose.TRANSPOSE) if vertical else source
    w, h = src.size
    margin = 15
    fw, fh = source.width + margin * 2, source.height + margin * 2
    strip = Image.new('RGBA', (fw * 13, fh))
    mid = w // 2
    notch = [mid + (2 if y % 12 < 5 else 0) - (2 if y % 12 > 8 else 0) for y in range(h)]
    particle = random.Random(seed)
    chips = [(particle.choice((-1, 1)) * particle.uniform(3, 13),
              particle.uniform(5, 16), particle.randint(-5, 5), particle.choice(CUT))
             for _ in range(8)]
    for frame in range(12):
        im = Image.new('RGBA', (w + margin * 2, h + margin * 2))
        if frame < 3:
            piece = src.copy()
            d = ImageDraw.Draw(piece)
            notch_depth = (0, 9, 17)[frame]
            for y in range(min(h, notch_depth)):
                x = notch[y]
                if src.getpixel((x, y))[3]:
                    d.line((x - 1, y, x + 1, y), fill=CUT[0])
                    d.point((x - 2, y), fill=CUT[2] if y < 7 else CUT[1])
            im.alpha_composite(piece, (margin, margin))
        elif frame < 10:
            gap = (1, 3, 5, 7, 8, 9, 9)[frame - 3]
            lift = (1, 3, 4, 3, 1, 0, 0)[frame - 3]
            for y in range(h):
                x = notch[y]
                for left, x0, x1 in ((True, 0, x), (False, x, w)):
                    row = src.crop((x0, y, x1, y + 1))
                    edge = row.width - 1 if left else 0
                    if row.getpixel((edge, 0))[3]:
                        row.putpixel((edge, 0), CUT[2] if left and y < h // 2 else CUT[1])
                    yy = margin + y - lift + (0 if left else min(2, gap))
                    im.alpha_composite(row, (margin + x0 + (-gap if left else gap), yy))
        if vertical:
            im = im.transpose(Image.Transpose.TRANSPOSE)
        if 3 <= frame <= 11:
            t = (frame - 2) / 9
            d = ImageDraw.Draw(im)
            for n, (vx, vy, jitter, color) in enumerate(chips):
                if frame == 11 and n % 2:
                    continue
                px = round(fw / 2 + jitter + vx * t)
                py = round(fh / 2 - 2 - (vy * math.sin(math.pi * t)) + 4 * t)
                d.line((px, py, px + 1, py - int(n % 3 == 0 and frame < 9)), fill=color)
        strip.paste(im, (frame * fw, 0))
    return strip
