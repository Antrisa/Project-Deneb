"""Stand-in card faces for The Gloaming Table (9 Dec 2026; Zachary: "art needs some work": the playing cards).
One sheet, art/arcade/cards.png, of 30 x 42 cells, 13 across:
  rows 0-3   the four courts (Spring, Summer, Autumn, Winter), ace to king, on ivory
  rows 4-7   the same as shadow cards (they count minus): dark paper, pale ink, a minus before the rank
  row 8      0 the card back, 1 a blank ivory card, 2 a blank shadow card, 3 a gilt frame (laid over a gilded card)
Each face: the rank and a small court mark top left, the mark again bottom right, and in the middle the court's
mark (number cards), a larger one in a frame (the ace), or one of the Folk: a knave, a queen, a king.
Paper is lit from the top left. Straight edges only: no circles.
scripts/arcade_cards.gd draws from the sheet, and falls back to its plain drawn cards if the file is missing.
Finished art (the ChatGPT handoff, tools/dev/gloaming_handoff.py import) goes in art/arcade/card_parts/ and is used
in place of the drawn stand-ins: mark_<0-3>.png (a court's mark, transparent ground), folk_<11-13>_<0-3>.png (knave,
queen, king of each court, transparent ground), back.png (30 x 42). The ranks and the paper stay this script's.
Run: python3 -I tools/dev/gloaming_card_art.py art/arcade/cards.png [preview.png]"""
import os, sys
from PIL import Image, ImageDraw
PARTS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "art", "arcade", "card_parts")


def part(name):
    path = os.path.join(PARTS, name + ".png")
    return Image.open(path).convert("RGBA") if os.path.exists(path) else None


def fit(im, w, h, shadow=False):
    """A drawn part shrunk to fit w x h (kept in proportion, hard-edged); shadow cards get it paler."""
    box = im.getbbox()
    if box:
        im = im.crop(box)
    k = min(w / im.width, h / im.height)
    im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
    a = im.split()[3].point(lambda v: 255 if v > 120 else 0)
    if shadow:
        im = Image.blend(im.convert("RGB"), Image.new("RGB", im.size, (226, 216, 240)), 0.4).convert("RGBA")
    im.putalpha(a)
    return im


def stamp(card, im, cx, cy):
    card.alpha_composite(im, (round(cx - im.width / 2.0), round(cy - im.height / 2.0)))
CW, CH = 30, 42


def hexc(c):
    c = c.lstrip("#"); return (int(c[0:2], 16), int(c[2:4], 16), int(c[4:6], 16))


def mix(a, b, t):
    a, b = hexc(a) if isinstance(a, str) else a, hexc(b) if isinstance(b, str) else b
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


INKS = ["#3f8a4a", "#c7742a", "#a4472f", "#3f6fa8"]
GOLD, GOLD_LT, GOLD_DK = "#d8aa3f", "#fff3c0", "#9a7424"
FONT = {  # 5 x 7
    "A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
    "2": ["01110", "10001", "00001", "00110", "01000", "10000", "11111"],
    "3": ["11110", "00001", "00001", "01110", "00001", "00001", "11110"],
    "4": ["00010", "00110", "01010", "10010", "11111", "00010", "00010"],
    "5": ["11111", "10000", "11110", "00001", "00001", "10001", "01110"],
    "6": ["01110", "10000", "10000", "11110", "10001", "10001", "01110"],
    "7": ["11111", "00001", "00010", "00100", "00100", "01000", "01000"],
    "8": ["01110", "10001", "10001", "01110", "10001", "10001", "01110"],
    "9": ["01110", "10001", "10001", "01111", "00001", "00001", "01110"],
    "1": ["010", "110", "010", "010", "010", "010", "111"],
    "0": ["0110", "1001", "1001", "1001", "1001", "1001", "0110"],
    "J": ["00111", "00010", "00010", "00010", "00010", "10010", "01100"],
    "Q": ["01110", "10001", "10001", "10001", "10101", "10010", "01101"],
    "K": ["10001", "10010", "10100", "11000", "10100", "10010", "10001"],
    "-": ["000", "000", "000", "111", "000", "000", "000"],
}
RANKS = ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]


def text(d, x, y, s, col):
    for ch in s:
        g = FONT[ch]
        for r, row in enumerate(g):
            for c, bit in enumerate(row):
                if bit == "1":
                    d.point((x + c, y + r), fill=col)
        x += len(g[0]) + 1
    return x


def paper(shadow):
    """The blank card: cut corners, a lit top and left edge, a shaded bottom and right, a faint grain."""
    im = Image.new("RGBA", (CW, CH), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    base, hi, lo = ("#2a2238", "#3d3354", "#1b1528") if shadow else ("#f2efe7", "#fffdf7", "#d6cfbd")
    shape = [(3, 0), (CW - 4, 0), (CW - 1, 3), (CW - 1, CH - 4), (CW - 4, CH - 1), (3, CH - 1), (0, CH - 4), (0, 3)]
    d.polygon(shape, fill=hexc(base))
    d.line([(3, 0), (CW - 4, 0)], fill=hexc(hi)); d.line([(0, 3), (0, CH - 4)], fill=hexc(hi)); d.line([(0, 3), (3, 0)], fill=hexc(hi))
    d.line([(3, CH - 1), (CW - 4, CH - 1)], fill=hexc(lo)); d.line([(CW - 1, 3), (CW - 1, CH - 4)], fill=hexc(lo)); d.line([(CW - 4, CH - 1), (CW - 1, CH - 4)], fill=hexc(lo))
    for x, y in [(7, 30), (22, 9), (12, 37), (25, 22), (5, 22)]:            # grain
        d.point((x, y), fill=mix(base, lo, 0.5))
    return im


def mark(d, s, cx, cy, k, ink, shadow):
    """A court's mark, k pixels from its middle to its tip: lit on its left half, shaded on its right."""
    lt, dk = mix(ink, "#ffffff", 0.3), mix(ink, "#150f24", 0.3)
    ink = hexc(ink)
    def P(pts, col): d.polygon([(cx + x * k / 6.0, cy + y * k / 6.0) for x, y in pts], fill=col)
    if s == 0:        # Spring: a new leaf on its stem
        P([(0, -6), (4, -2), (4, 2), (0, 6), (-4, 2), (-4, -2)], ink)
        P([(0, -6), (0, 6), (-4, 2), (-4, -2)], lt)
        if k >= 5:
            d.line([(cx, cy - k + 2), (cx, cy + k)], fill=dk)
            d.line([(cx, cy + 1), (cx + k // 3, cy - 1)], fill=dk); d.line([(cx, cy + 1), (cx - k // 3, cy - 1)], fill=mix(ink, "#150f24", 0.15))
    elif s == 1:      # Summer: a sun, two squares crossed
        P([(0, -6), (1.6, -1.6), (6, 0), (1.6, 1.6), (0, 6), (-1.6, 1.6), (-6, 0), (-1.6, -1.6)], ink)
        P([(-4, -4), (0, -2.4), (4, -4), (2.4, 0), (4, 4), (0, 2.4), (-4, 4), (-2.4, 0)], ink)
        P([(0, -6), (0, 0), (-6, 0), (-1.6, -1.6)], lt); P([(-4, -4), (0, -2.4), (-2.4, 0)], lt)
        if k >= 5:
            P([(0, -2.2), (2.2, 0), (0, 2.2), (-2.2, 0)], hexc(GOLD_LT) if not shadow else lt)
    elif s == 2:      # Autumn: a three-pointed leaf, turning
        P([(0, -6), (2, -2), (6, -3), (3, 1), (5, 5), (0, 3), (-5, 5), (-3, 1), (-6, -3), (-2, -2)], ink)
        P([(0, -6), (0, 3), (-5, 5), (-3, 1), (-6, -3), (-2, -2)], lt)
        if k >= 5:
            d.line([(cx, cy - k + 2), (cx, cy + k)], fill=dk)
    else:             # Winter: an ice crystal
        P([(-3, -6), (3, -6), (6, 0), (3, 6), (-3, 6), (-6, 0)], ink)
        P([(-3, -6), (0, -6), (0, 6), (-3, 6), (-6, 0)], lt)
        if k >= 5:
            P([(-1.5, -3), (1.5, -3), (3, 0), (1.5, 3), (-1.5, 3), (-3, 0)], mix(ink, "#ffffff", 0.6))
            d.line([(cx, cy - k + 1), (cx, cy + k - 1)], fill=dk)


def folk(d, rank, cx, cy, ink, shadow):
    """A knave (11), a queen (12) or a king (13) of the Folk: head and shoulders, in the court's colour."""
    lt, dk = mix(ink, "#ffffff", 0.3), mix(ink, "#150f24", 0.35)
    skin, skin_dk = ("#cdbfe0", "#a898c4") if shadow else ("#f1dccb", "#d9bca9")
    hair = {11: "#6a4a2a", 12: "#d8cdf0", 13: "#eef4ff"}[rank]
    ink = hexc(ink)
    def P(pts, col): d.polygon([(cx + x, cy + y) for x, y in pts], fill=hexc(col) if isinstance(col, str) else col)
    def R(x0, y0, x1, y1, col): d.rectangle([cx + x0, cy + y0, cx + x1, cy + y1], fill=hexc(col) if isinstance(col, str) else col)
    P([(-8, 11), (-6, 5), (-2, 3), (2, 3), (6, 5), (8, 11)], ink)                # shoulders (inside the frame: 8 either side)
    P([(-8, 11), (-6, 5), (-2, 3), (0, 3), (-3, 11)], lt)
    P([(4, 4), (6, 5), (8, 11), (4, 11)], dk)
    P([(-2, 3), (0, 6), (2, 3)], GOLD)                                            # a collar
    if rank == 12:                                                                # the queen's hair falls past her shoulders
        P([(-5, -6), (5, -6), (6, 6), (3, 8), (-3, 8), (-6, 6)], hair)
        P([(3, -6), (5, -6), (6, 6), (3, 8)], mix(hair, "#150f24", 0.25))
    P([(-5, -2), (-8, -4), (-4, 1)], skin); P([(5, -2), (8, -4), (4, 1)], skin_dk)      # long ears
    P([(-4, -5), (4, -5), (5, -1), (3, 3), (0, 5), (-3, 3), (-5, -1)], skin)              # the face
    P([(3, -1), (5, -1), (3, 3), (0, 5), (1, 2)], skin_dk)
    R(-3, -2, -2, -1, "#150f24"); R(2, -2, 3, -1, "#150f24")
    if rank == 11:      # a cap and a feather
        P([(-5, -5), (-4, -8), (3, -9), (5, -5)], ink); P([(-5, -5), (-4, -8), (0, -8), (-1, -5)], lt)
        P([(3, -8), (7, -12), (8, -10), (5, -6)], GOLD_LT); d.line([(cx + 4, cy - 7), (cx + 7, cy - 11)], fill=hexc(GOLD))
        P([(-5, -5), (-4, -3), (-3, -5)], hair); P([(5, -5), (4, -3), (3, -5)], hair)
    elif rank == 12:    # a tiara
        P([(-5, -4), (-4, -7), (4, -7), (5, -4)], hair)
        P([(-4, -6), (-4, -9), (-2, -7), (0, -11), (2, -7), (4, -9), (4, -6)], GOLD)
        d.point((cx, cy - 8), fill=ink); d.point((cx - 3, cy - 7), fill=hexc(GOLD_LT))
    else:               # a tall crown and a beard
        P([(-5, -4), (-4, -7), (4, -7), (5, -4)], hair)
        P([(-5, -6), (-5, -11), (-3, -8), (-1, -12), (1, -12), (3, -8), (5, -11), (5, -6)], GOLD)
        P([(-5, -6), (-5, -11), (-3, -8), (-1, -12), (-1, -6)], GOLD_LT)
        R(-1, -9, 0, -8, ink)
        P([(-4, 1), (4, 1), (3, 5), (0, 8), (-3, 5)], hair); P([(1, 1), (4, 1), (3, 5), (0, 8)], mix(hair, "#150f24", 0.2))
        R(-1, 2, 1, 2, skin_dk)


def face(rank, suit, shadow):
    im = paper(shadow); d = ImageDraw.Draw(im)
    ink = mix(INKS[suit], "#ffffff", 0.45) if shadow else hexc(INKS[suit])
    ink_hex = "#%02x%02x%02x" % ink
    label = ("-" if shadow else "") + RANKS[rank - 1]
    text(d, 3, 3, label, ink)
    drawn = part("mark_%d" % suit)
    if drawn is not None:                                # finished marks: the same layout, the drawn mark shrunk in
        stamp(im, fit(drawn, 5, 7, shadow), 5, 15)
        cx, cy = 16, 24
        person = part("folk_%d_%d" % (rank, suit)) if rank >= 11 else None
        if person is not None:
            stamp(im, fit(person, 19, 27, shadow), 18, 24)
        elif rank >= 11:
            folk(d, rank, 18, cy, ink_hex, shadow)
        else:
            stamp(im, fit(drawn, 5, 7, shadow), CW - 6, CH - 6)
            stamp(im, fit(drawn, 17 if rank == 1 else 15, 19 if rank == 1 else 17, shadow), cx, cy + (0 if rank == 1 else 1))
        return im
    mark(d, suit, 5, 15, 3, ink_hex, shadow)
    cx, cy = 16, 24
    if rank >= 11:
        cx = 18                                          # (clear of the rank and the small mark on the left)
        frame = mix(ink, hexc("#2a2238") if shadow else hexc("#f2efe7"), 0.55)
        d.rectangle([cx - 9, cy - 14, cx + 9, cy + 12], outline=frame)
        d.rectangle([cx - 8, cy - 13, cx + 8, cy + 11], fill=mix(ink, hexc("#2a2238") if shadow else hexc("#f2efe7"), 0.86))
        person = part("folk_%d_%d" % (rank, suit))
        if person is not None:
            stamp(im, fit(person, 17, 25, shadow), cx, cy - 1)
        else:
            folk(d, rank, cx, cy, ink_hex, shadow)
        return im
    mark(d, suit, CW - 6, CH - 6, 3, ink_hex, shadow)
    if False:
        pass
    elif rank == 1:
        frame = mix(ink, hexc("#2a2238") if shadow else hexc("#f2efe7"), 0.5)
        d.polygon([(cx, cy - 13), (cx + 11, cy), (cx, cy + 13), (cx - 11, cy)], outline=frame)
        mark(d, suit, cx, cy, 8, ink_hex, shadow)
    else:
        mark(d, suit, cx, cy + 1, 7, ink_hex, shadow)
    return im


def back():
    drawn = part("back")
    if drawn is not None:
        return drawn.resize((CW, CH), Image.NEAREST) if drawn.size != (CW, CH) else drawn
    im = Image.new("RGBA", (CW, CH), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    shape = [(3, 0), (CW - 4, 0), (CW - 1, 3), (CW - 1, CH - 4), (CW - 4, CH - 1), (3, CH - 1), (0, CH - 4), (0, 3)]
    d.polygon(shape, fill=hexc("#4a2f7a"))
    d.line([(3, 0), (CW - 4, 0)], fill=hexc("#6a48a8")); d.line([(0, 3), (0, CH - 4)], fill=hexc("#6a48a8"))
    d.line([(3, CH - 1), (CW - 4, CH - 1)], fill=hexc("#2f1c52")); d.line([(CW - 1, 3), (CW - 1, CH - 4)], fill=hexc("#2f1c52"))
    d.rectangle([3, 3, CW - 4, CH - 4], fill=hexc("#3a2466"), outline=hexc("#8f6fd0"))
    for gy in range(-1, 6):                              # a lattice of small diamonds
        for gx in range(-1, 5):
            x, y = 6 + gx * 6 + (3 if gy % 2 else 0), 7 + gy * 6
            if 5 <= x <= CW - 6 and 5 <= y <= CH - 6:
                d.polygon([(x, y - 2), (x + 2, y), (x, y + 2), (x - 2, y)], fill=hexc("#4f3488"))
                d.point((x, y - 1), fill=hexc("#6a48a8"))
    cx, cy = 15, 21
    d.polygon([(cx, cy - 11), (cx + 8, cy), (cx, cy + 11), (cx - 8, cy)], fill=hexc("#2f1c52"), outline=hexc("#8f6fd0"))
    star = [(0, -8), (2, -2), (6, 0), (2, 2), (0, 8), (-2, 2), (-6, 0), (-2, -2)]
    d.polygon([(cx + x, cy + y) for x, y in star], fill=hexc(GOLD))
    d.polygon([(cx + x, cy + y) for x, y in [(0, -8), (0, 0), (-6, 0), (-2, -2)]], fill=hexc(GOLD_LT))
    d.polygon([(cx + x, cy + y) for x, y in [(0, 8), (0, 0), (6, 0), (2, 2)]], fill=hexc(GOLD_DK))
    for x, y in [(5, 5), (CW - 6, 5), (5, CH - 6), (CW - 6, CH - 6)]:
        d.point((x, y), fill=hexc(GOLD))
    return im


def gilt():
    im = Image.new("RGBA", (CW, CH), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    shape = [(4, 1), (CW - 5, 1), (CW - 2, 4), (CW - 2, CH - 5), (CW - 5, CH - 2), (4, CH - 2), (1, CH - 5), (1, 4)]
    d.line(shape + [shape[0]], fill=hexc(GOLD))
    d.line([(4, 1), (CW - 5, 1)], fill=hexc(GOLD_LT)); d.line([(1, 4), (1, CH - 5)], fill=hexc(GOLD_LT))
    d.line([(4, CH - 2), (CW - 5, CH - 2)], fill=hexc(GOLD_DK)); d.line([(CW - 2, 4), (CW - 2, CH - 5)], fill=hexc(GOLD_DK))
    for x, y in [(CW - 5, 3), (CW - 4, 4)]:              # a glint at the top right
        d.point((x, y), fill=(255, 255, 255))
    return im


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "art/arcade/cards.png"
    sheet = Image.new("RGBA", (CW * 13, CH * 9), (0, 0, 0, 0))
    for shadow in (0, 1):
        for suit in range(4):
            for rank in range(1, 14):
                sheet.paste(face(rank, suit, bool(shadow)), ((rank - 1) * CW, (suit + 4 * shadow) * CH))
    for i, im in enumerate([back(), paper(False), paper(True), gilt()]):
        sheet.paste(im, (i * CW, 8 * CH))
    sheet.save(out)
    if len(sys.argv) > 2:
        k = 4
        pre = Image.new("RGBA", (sheet.width * k, sheet.height * k), (43, 90, 62, 255))
        pre.alpha_composite(sheet.resize((sheet.width * k, sheet.height * k), Image.NEAREST))
        pre.save(sys.argv[2])
    print("card sheet", sheet.size, "->", out)
