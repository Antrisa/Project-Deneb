"""Pixel keys shared by the crew's 24 by 48 walk and working poses.

The cells use colour indices until export. Each key yields BOTH the painted
pixel and its dye channel, so the same sleeve will tint identically in a
portrait, an action and a walk. A dot in a drawing leaves the underlay alone.
"""
from PIL import Image, ImageDraw

SIZE = (24, 48)
DOT = ord(".")
# Fixed inks. The honey trim and the leather soles tie the outfits together.
FIXED = {
    "0": "381f29", "X": "271923", "w": "fff2db", "o": "512734",
    "A": "54302c", "B": "81412e", "C": "ad6337", "D": "ec9952",
    "G": "edb652", "H": "ffe298", "v": "8b2d3e", "V": "e25950",
    "j": "865345", "k": "c88e61", "m": "efbf83", "n": "ffe3ad",
    "p": "5e4553", "q": "a68882", "r": "d4b9a2", "s": "f7e3c2",
    "t": "2d7a80", "u": "72e2d1", "i": "c4fff0",
}
# Raw source light under player_maker.gd's painted tint. Cooler shadows,
# warm highlights. 3 is the selected colour. 6 is a small specular glint.
HAIR = [(84, 66, 109), (111, 96, 138), (142, 134, 145),
        (180, 185, 191), (223, 233, 226), (251, 250, 237)]
CLOTH = [(68, 58, 91), (102, 95, 118), (140, 140, 140),
         (174, 179, 171), (216, 211, 184), (245, 242, 215)]
SKIN = [(104, 66, 83), (155, 116, 120), (180, 162, 158),
        (185, 190, 194), (196, 211, 221), (185, 145, 154)]
EYES = [95, 155, 226]


def palette(layer):
    """Painted masks use blue=64. Pure blue selects the iris."""
    clear = (0, 0, 0, 0)
    inks = [(clear, clear) for _ in range(256)]
    for k, rgb in FIXED.items():
        inks[ord(k)] = (*bytes.fromhex(rgb), 255), clear
    for i, rgb in enumerate(HAIR if layer == "hair" else CLOTH):
        inks[ord("1") + i] = (*rgb, 255), (255, 0, 64, 255)
    for i, rgb in enumerate(SKIN):
        if layer == "faces":
            rgb = tuple(round(c * 140 / 185) for c in rgb)
            mask = (255, 0, 64, 255)
        else:
            mask = (0, 255, 64, 255)
        inks[ord("a") + i] = (*rgb, 255), mask
    for i, light in enumerate(EYES):
        inks[ord("7") + i] = (light, light, light, 255), (0, 0, 255, 255)
    return inks


class Cell:
    def __init__(self, image=None):
        self.image = image if image is not None else Image.new("L", SIZE, DOT)
        self.draw = ImageDraw.Draw(self.image)

    def put(self, x, y, key):
        self.draw.point((x, y), ord(key))

    def bar(self, x, y, width, key):
        self.draw.line((x, y, x + width - 1, y), ord(key))

    def box(self, x1, y1, x2, y2, key, edge=None):
        self.draw.rectangle((x1, y1, x2, y2), ord(key), ord(edge) if edge else None)

    def line(self, key, *points, width=1):
        self.draw.line(points, fill=ord(key), width=width)

    def poly(self, key, *points, edge=None):
        self.draw.polygon(points, fill=ord(key), outline=ord(edge) if edge else None)

    def paint(self, x, y, rows, flip=False):
        for j, row in enumerate(rows):
            for i, key in enumerate(row[::-1] if flip else row):
                if key != ".":
                    self.put(x + i, y + j, key)

    def paste(self, other, x=0, y=0):
        self.image.paste(other.image, (x, y), other.opaque())

    def opaque(self):
        return self.image.point([255 if i != DOT else 0 for i in range(256)])

    def flip(self):
        return Cell(self.image.transpose(Image.Transpose.FLIP_LEFT_RIGHT))

    def pixels(self, layer):
        table = palette(layer)
        data = self.image.tobytes()
        assert all(i == DOT or table[i][0][-1] for i in data), set(map(chr, data))
        return [Image.frombytes("RGBA", SIZE, b"".join(bytes(table[i][n]) for i in data)) for n in (0, 1)]
