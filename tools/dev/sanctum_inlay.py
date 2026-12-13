"""Carved stone, brass filigree and the six personal seals in the Sanctum.

All coordinates are native pixels. The tiny inlays use the same marks as
the large shards on the story board so the speaker can be recognised by
shape as well as colour.
"""
from PIL import Image, ImageDraw

from prologue_art import C

SIGNS = {
    "chancellor": ("..#..", ".###.", "#.#.#", "#...#", ".###."),
    "forgemaster": ("#####", ".###.", "..#..", "..#..", ".###."),
    "harbinger": ("..#..", ".#...", ".###.", "...#.", "..#.."),
    "shepherd": ("..#..", ".#.#.", "#...#", ".#.#.", "..#.."),
    "sovereign": ("..#..", "#.#.#", ".###.", "..#..", "..#.."),
    "warden": ("#...#", ".#.#.", "..#..", ".#.#.", "#...#"),
}
STONE = [C("soil", 0), C("ink", 1), C("skin2", 3), C("cream", 2), C("cream", 3), C("cream", 4)]
GOLD = [C("wood", 0), C("wood", 1), C("wood", 2), C("brass", 2), C("brass", 3), C("brass", 4)]


def seal(draw, cid, x, y, colour, size=1):
    for j, row in enumerate(SIGNS[cid]):
        for i, dot in enumerate(row):
            if dot == "#":
                u, v = x + (i - 2) * size, y + (j - 2) * size
                draw.rectangle((u, v, u + size - 1, v + size - 1), colour)


def crystal_portrait(cid, ramp):
    """The large, double-ended crystal used in the vision and speaking scenes."""
    im = Image.new("RGBA", (34, 66))
    d = ImageDraw.Draw(im)
    edge, dark, mid, light, glint = ramp
    white = C("cream", 4)
    if cid in ("forgemaster", "shepherd"):
        white = C("glow", 4)
    # Upper face recedes. A shorter point and a second reflection on the
    # lower face keep it legible where a bright board meets a shadow.
    d.polygon([(17, 1), (31, 17), (31, 55), (17, 65), (3, 55), (3, 17)], dark, edge)
    d.polygon([(17, 3), (29, 17), (23, 21), (11, 20), (4, 17)], mid)
    d.polygon([(17, 3), (11, 20), (4, 17)], light)
    d.polygon([(17, 4), (22, 16), (12, 19)], glint)
    d.polygon([(17, 6), (15, 16), (13, 18)], light)
    d.polygon([(18, 5), (30, 18), (24, 20)], dark)
    d.polygon([(17, 5), (22, 18), (24, 20), (23, 14)], light)
    d.polygon([(4, 18), (11, 21), (12, 51), (4, 54)], light)
    d.polygon([(12, 21), (23, 21), (22, 52), (12, 51)], mid)
    d.polygon([(4, 54), (12, 51), (17, 63)], mid)
    d.polygon([(12, 51), (21, 52), (17, 63)], light)
    d.polygon([(17, 63), (22, 51), (30, 54)], dark)
    d.polygon([(24, 21), (30, 18), (30, 30), (24, 34)], mid)
    d.polygon([(24, 39), (30, 34), (30, 42), (22, 48)], mid)
    d.polygon([(4, 18), (11, 21), (11, 25), (4, 32)], glint)
    d.line([(5, 17), (12, 20), (22, 20), (29, 17)], glint)
    d.line([(4, 18), (4, 47)], glint)
    d.line([(5, 16), (15, 5)], glint, 2)
    d.line([(6, 16), (10, 12)], white)
    d.line([(11, 21), (11, 50)], glint)
    d.line([(23, 22), (23, 44)], light)
    d.line([(28, 46), (24, 50)], light, 2)
    d.line([(12, 51), (17, 61)], glint)
    d.line([(5, 54), (12, 51), (22, 52)], light)
    d.line([(7, 55), (15, 61)], light)
    # A bent sliver of light across the facet joints.
    d.line([(6, 38), (11, 33), (21, 25)], light, 2)
    d.line([(6, 39), (10, 35)], glint)
    d.line([(15, 46), (20, 42)], light, 2)
    d.line([(6, 43), (9, 40)], glint)
    d.line([(26, 28), (29, 25)], light)
    d.line([(8, 21), (8, 29)], white)
    d.line([(5, 25), (11, 25)], white)
    d.rectangle((7, 24, 9, 26), white)
    for r, col in ((10, dark), (9, light), (8, glint), (7, mid)):
        d.polygon([(17, 35-r), (17+r-1, 35), (17, 35+r), (18-r, 35)], col)
    seal(d, cid, 16, 35, dark, 2)
    seal(d, cid, 16, 34, white, 2)
    for x, y in ((26, 15), (7, 48), (26, 43), (19, 55), (16, 22)):
        d.point((x, y), glint)
    return im


def pedestal_base(cid, tones, pulse=0):
    """A limestone plinth with scalloped feet, inset brass rails and an enamel seal."""
    im = Image.new("RGBA", (40, 90))
    d = ImageDraw.Draw(im)
    s, g = STONE, GOLD
    dark, mid, light = tones

    def trim(x, y, r, b, pal):
        d.rounded_rectangle((x, y, r, b), 2, pal[2], pal[0])
        d.rectangle((x+2, y+1, r-2, b-2), pal[3])
        d.line((x+2, y+1, r-2, y+1), pal[5])
        d.line((x+1, y+2, x+1, b-2), pal[4])
        d.line((r-2, y+2, r-2, b-1), pal[2])
        d.line((x+2, b-1, r-1, b-1), pal[1])
        d.line((x+4, y+2, x+9, y+2), pal[4])

    for x in (7, 29):
        d.rectangle((x, 25, x+3, 41), g[2], g[0])
        d.line((x+1, 26, x+1, 40), g[4])
        d.rounded_rectangle((x-1, 25, x+4, 30), 1, g[3], g[1])
        d.line((x, 26, x+3, 26), g[5])
        d.rectangle((x, 27, x+3, 29), dark)
        d.line((x+1, 28, x+2, 28), light)
        d.line((x, 36, x+3, 36), g[1])
        d.line((x, 37, x+3, 37), g[4])
    d.rectangle((3, 45, 36, 85), s[3], s[0])
    d.rectangle((5, 48, 30, 78), s[4])
    d.rectangle((4, 48, 34, 50), s[2])
    d.rectangle((5, 51, 6, 79), s[5])
    d.rectangle((33, 49, 35, 83), s[2])
    d.line((31, 52, 31, 76), s[3])
    d.line((4, 80, 35, 80), s[2])
    d.line((4, 81, 35, 81), s[1])
    d.rounded_rectangle((7, 52, 32, 78), 4, s[2], s[1])
    d.rounded_rectangle((8, 53, 31, 77), 3, s[3], s[4])
    d.rounded_rectangle((10, 55, 29, 75), 3, s[4], s[2])
    for sx in (1, -1):
        def side(x):
            return x if sx == 1 else 39 - x
        for sy in (1, -1):
            y = 55 if sy == 1 else 75
            d.line([(side(11), y+4*sy), (side(11), y+sy), (side(14), y+sy)], g[3])
            d.point((side(13), y+3*sy), g[4])
            d.point((side(9), y), s[5])
            d.line((side(6), 65, side(16), 65), g[2])
            d.line((side(8), 64, side(16), 64), g[4])
        for y in (55, 74):
            d.rectangle((side(5), y, side(5), y+2), g[3])
    for r, col in ((10, s[1]), (9, g[4]), (8, g[2]), (7, dark), (6, mid)):
        d.polygon([(19, 65-r), (20, 65-r), (19+r, 65), (20, 65+r), (19, 65+r), (20-r, 65)], col)
    d.line([(15, 61), (19, 57), (20, 57)], g[5])
    d.line([(15, 64), (18, 61)], light)
    if cid:
        seal(d, cid, 19, 66, dark)
        seal(d, cid, 19, 65, s[5] if pulse >= 3 else light)
    else:
        d.polygon([(19, 61), (22, 65), (19, 69), (17, 65)], light)
    trim(0, 83, 39, 89, s)
    trim(1, 40, 38, 47, g)
    d.line((6, 43, 33, 43), g[4])
    d.line((7, 44, 32, 44), g[2])
    for x in (5, 34):
        for y in (43, 86):
            d.rectangle((x-1, y-1, x+1, y+1), g[1])
            d.line((x, y-1, x, y), g[5])
    d.line((12, 84, 27, 84), g[4])
    return im
