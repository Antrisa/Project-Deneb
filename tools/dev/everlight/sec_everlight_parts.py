"""Pieces of the village shared by the old and new painters (11 Dec 2026): Corvin's ladder and the campfire."""
def ladder():
    from creatures3 import Spr, R as RR
    from buildings2 import tex, pat_flat, WOOD
    lad = Spr(18, 84)
    for x in (2, 12):
        tex(lad, WOOD, RR(x, 1, x + 3, 83), pat_flat(2), k=1)
    for y in range(8, 82, 9):
        tex(lad, WOOD, RR(5, y, 11, y + 2), pat_flat(3), k=1)
    return lad.image()

def campfire():
    from sprites import new as _new, poly as _poly, outline as _outline, grade as _grade, reshade as _reshade
    from PIL import ImageDraw as _D
    ST = [(62, 60, 66), (88, 86, 90), (114, 110, 112), (142, 138, 134), (170, 166, 160)]
    im = _new(64, 50); d = _D.Draw(im)
    cx, cy = 32, 30
    ring = lambda r, ry: [(cx - r + ry // 2, cy - ry), (cx + r - ry // 2, cy - ry), (cx + r, cy - ry // 2),
                          (cx + r, cy + ry // 2), (cx + r - ry // 2, cy + ry), (cx - r + ry // 2, cy + ry),
                          (cx - r, cy + ry // 2), (cx - r, cy - ry // 2)]
    _poly(d, ring(28, 16), ST[1])
    _poly(d, ring(26, 14), ST[2])
    # the ring's stones: notches every few pixels round the edge
    for x in range(cx - 22, cx + 23, 7):
        d.line([(x, cy - 15), (x, cy - 12)], fill=ST[0]); d.line([(x + 3, cy + 12), (x + 3, cy + 15)], fill=ST[0])
        d.point((x + 2, cy - 14), fill=ST[4]); d.point((x + 5, cy + 13), fill=ST[3])
    _poly(d, ring(19, 9), (44, 32, 28))
    _poly(d, ring(15, 6), (70, 40, 30))
    for x, col in ((cx - 9, (200, 80, 40)), (cx - 2, (230, 110, 40)), (cx + 6, (200, 80, 40))):
        d.line([(x - 3, cy + 3), (x + 3, cy - 1)], fill=(96, 60, 36))                  # burnt sticks
        d.point((x, cy + 2), fill=col)
    for fx, fh_, col in ((cx - 7, 18, (220, 90, 40)), (cx + 6, 16, (220, 90, 40)), (cx - 1, 22, (240, 130, 48)),
                         (cx - 3, 14, (250, 180, 60)), (cx + 3, 12, (250, 190, 70)), (cx, 8, (255, 240, 170))):
        _poly(d, [(fx - 4, cy + 3), (fx, cy + 3 - fh_), (fx + 4, cy + 3)], col)
    return _grade(_reshade(_outline(im)))
