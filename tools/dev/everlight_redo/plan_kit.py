"""Plan-drawing kit for the Everlight map redo mock-ups (11 Dec 2026).

Draws flat-colour plans at 1 cell per tile in the legend of the map rules handoff
(echo-landing-everlight-map-rules-handoff.md), with 45-degree edges only, then writes:
  <name>_plan.png      the clean plan, 10 px per tile, legend colours only
  <name>_labelled.png  the same at 6 px per tile with numbers and a key
"""
import numpy as np
from PIL import Image, ImageDraw, ImageFont

LEGEND = {
    'meadow': '#ACAF78', 'flowers': '#C7BF85', 'forest': '#375346', 'path': '#EFCF93', 'plaza': '#D9D0C1',
    'water': '#568F95', 'falls': '#D4E9DC', 'bridge': '#905F42', 'stairs': '#C08040', 'knoll': '#6E8F3E',
    'cliff': '#746956', 'upland': '#8C8C96', 'soil': '#7A4A2E', 'scorched': '#E8A05A', 'glass': '#FAF6EC',
    'sunrock': '#B0563A', 'building': '#4B3F8F', 'door': '#F7E26B', 'spot': '#E0457B', 'exit': '#3FA7E0',
}
NAMES = list(LEGEND)
CODE = {n: i for i, n in enumerate(NAMES)}
RGB = np.array([tuple(int(LEGEND[n][i:i + 2], 16) for i in (1, 3, 5)) for n in NAMES], np.uint8)


class Plan:
    def __init__(self, w, h, ground='meadow'):
        self.w, self.h = w, h
        self.g = np.full((h, w), CODE[ground], np.uint8)
        self.labels = []          # (x, y, text)

    def poly(self, kind, pts):
        """Fill a polygon given in tile corners; keep its edges straight or 45 degrees."""
        for (x0, y0), (x1, y1) in zip(pts, pts[1:] + pts[:1]):
            dx, dy = abs(x1 - x0), abs(y1 - y0)
            assert dx == 0 or dy == 0 or dx == dy, ('not 0/45 degrees', (x0, y0), (x1, y1))
        im = Image.new('L', (self.w, self.h), 0)
        ImageDraw.Draw(im).polygon([(x - 0.5, y - 0.5) for x, y in pts], fill=1)
        m = np.array(im) > 0
        self.g[m] = CODE[kind]
        return m

    def rect(self, kind, x0, y0, x1, y1):
        """Tiles x0..x1-1, y0..y1-1."""
        self.g[max(0, y0):y1, max(0, x0):x1] = CODE[kind]

    def line(self, kind, pts, width=3, only=None):
        """A path or stream through the points (each leg straight or 45 degrees), width tiles wide."""
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            dx, dy = x1 - x0, y1 - y0
            assert dx == 0 or dy == 0 or abs(dx) == abs(dy), ('not 0/45 degrees', (x0, y0), (x1, y1))
            n = max(abs(dx), abs(dy))
            sx, sy = (dx > 0) - (dx < 0), (dy > 0) - (dy < 0)
            for i in range(n + 1):
                x, y = x0 + sx * i, y0 + sy * i
                for oy in range(width):
                    for ox in range(width):
                        tx, ty = x + ox - width // 2, y + oy - width // 2
                        if 0 <= tx < self.w and 0 <= ty < self.h and (only is None or NAMES[self.g[ty, tx]] in only):
                            self.g[ty, tx] = CODE[kind]

    def building(self, x, y, w, h, label, door=None):
        """A footprint with its door (2 tiles) in the middle of the south edge unless door= gives its x."""
        self.rect('building', x, y, x + w, y + h)
        dx = x + w // 2 - 1 if door is None else door
        self.rect('door', dx, y + h - 1, dx + 2, y + h)
        self.labels.append((x + w / 2, y + h / 2 - 0.5, label))

    def spot(self, x, y, label, w=2, h=2):
        self.rect('spot', x, y, x + w, y + h)
        self.labels.append((x + w / 2, y - 1.6, label))

    def exit(self, tiles, label):
        for (x, y) in tiles:
            self.g[y, x] = CODE['exit']
        xs = [t[0] for t in tiles]; ys = [t[1] for t in tiles]
        self.labels.append((sum(xs) / len(xs) + 0.5, sum(ys) / len(ys) + 0.5, label))

    def note(self, x, y, text):
        self.labels.append((x, y, text))

    def save(self, out, name, title, key_lines):
        img = Image.fromarray(RGB[self.g])
        img.resize((self.w * 10, self.h * 10), Image.NEAREST).save('%s/%s_plan.png' % (out, name))
        S = 7
        big = img.resize((self.w * S, self.h * S), Image.NEAREST).convert('RGBA')
        try:
            font = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 13)
            small = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 13)
            head = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 20)
        except OSError:
            font = small = head = ImageFont.load_default()
        d = ImageDraw.Draw(big)
        for x, y, t in self.labels:
            cx, cy = x * S, y * S
            bb = d.textbbox((0, 0), t, font=font)
            tw, th = bb[2] - bb[0], bb[3] - bb[1]
            d.rounded_rectangle([cx - tw / 2 - 3, cy - th / 2 - 3, cx + tw / 2 + 3, cy + th / 2 + 4], 3, fill=(20, 18, 30, 210))
            d.text((cx - tw / 2, cy - th / 2 - 1), t, font=font, fill=(255, 250, 235))
        pad = 330
        sheet = Image.new('RGBA', (big.width + pad, max(big.height + 40, 40 + 18 * (len(key_lines) + 2))), (28, 26, 36, 255))
        sheet.paste(big, (0, 40))
        d = ImageDraw.Draw(sheet)
        d.text((10, 8), title, font=head, fill=(255, 240, 210))
        y = 48
        for line in key_lines:
            d.text((big.width + 12, y), line, font=small, fill=(235, 232, 225)); y += 18
        sheet.convert('RGB').save('%s/%s_labelled.png' % (out, name))
        return sheet
