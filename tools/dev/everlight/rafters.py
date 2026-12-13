"""Woodwork for Everlight. Coordinates in game art pixels, 24 to a tile.

Roof ridges run *into* the map. Each pitch is tiled in its own two axes.
The front gable, boards of the porch and its risers are separate planes.
No perspective scaling. A door is about two tiles high and its foot
stays centred on the walkable mat from settlers.MATS.
"""

from pathlib import Path
from random import Random

from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent


def ramp(hexes):
    return [tuple(bytes.fromhex(h)) for h in hexes.split()]


# Each material has a dark contour and a short, shared ladder of tones.
PINE = ramp('703124 8a4327 a45833 b9743f d08b49 e4a357 f3ba69 ffce85 ffdd96')
OAK = ramp('602920 78341f 8d4427 9e542c ad602e c27738 cf8844 e69e4e f4b35c')
CEDAR = ramp('66222a 86252b 99322d a83e32 c25636 d56b3c e58245 f69d59 f9bb74')
CHALK = ramp('73392c 8b4736 a96646 bf805b d59a72 ecb78a f2cc99 f7dbaa fff0c2')
FIR = ramp('45462e 54532b 5e6634 617441 78924c 98ac58 b4c969 cfe28b e5f7ad')
JUNIPER = ramp('293637 324841 395853 41605a 507969 619789 78aca0 90c6af afddb9')
SAND = ramp('523438 644039 755043 8e6452 aa7f5e bf9c6c d6b585 e5cc9e f4dfb7')
STONE = ramp('423443 4f4048 645059 635765 786d73 91868a a69f9a bfb6a8 d7d0b9')
IRON = ramp('39313a 443b47 514451 52596c 667185 7d8992 99a5a6 b5c0b4 d8dbcc')
SEA = ramp('343550 41415a 545578 69709a 8391bd 96afd3 acc8e6 c8dbea e0f7e7')
BRASS = ramp('3c222c 6c3725 944820 b66927 d58e30 e9ae42 f2ce65 f9e294 fff0af')

# Roof colours run from a deep underside to the sunlit lip of a tile.
CLAY = ramp('682321 7e2a21 923024 a43724 b53e25 c94b29 d4582b dc6a34 e87b3f f78b51')
MOSS = ramp('252635 2a382a 354b29 476126 586f2a 678134 80963f 93ad4b b8c866 d2d979')
PETROL = ramp('2a3542 29404b 2c5161 2a5764 32696c 3b7b79 4f9286 72aaa0 91c2a3 b5d8ad')
LAPIS = ramp('282338 2d3249 32405a 364269 405380 4d6392 5a769e 7490b2 91acc9 b3cbdc')
PLUM = ramp('2d2039 3d274d 4d3260 5d3b70 724879 875a84 996d8e b4819a cb9ba6 e2b5ac')
HONEY = ramp('442329 643129 883f27 a15228 b56828 c9842f d59c40 e9ba57 e9cc78 f8de9b')


class Joiner:
    def __init__(self, w, h, seed):
        self.im = Image.new('RGBA', (w, h))
        self.w, self.h = w, h
        self.r = Random(seed)
        self.wear = Random(seed * 341)
        self.d = ImageDraw.Draw(self.im)
        self.p = self.im.load()

    def dot(self, x, y, ink):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.p[x, y] = ink

    def box(self, x, y, x1, y1, ink, edge=None):
        if x <= x1 and y <= y1:
            self.d.rectangle((x, y, x1, y1), fill=ink, outline=edge)

    def line(self, x, y, x1, y1, ink, width=1):
        self.d.line((x, y, x1, y1), fill=ink, width=width)

    def poly(self, points, ink, edge=None):
        self.d.polygon(points, fill=ink, outline=edge)

    def glaze(self, x, y, amount, pigment=(53, 35, 46)):
        if x < 0 or y < 0 or x >= self.w or y >= self.h:
            return
        old = self.p[x, y]
        if old[3]:
            self.dot(
                x, y, tuple((a * (16 - amount) + b * amount) // 16 for a, b in zip(old, pigment)) + (old[3],)
            )

    def penumbra(self, l, t, r, b, depth=5, reach=3):
        # Sun from the upper left. A projecting sill throws a short shadow
        # to the east and a longer one down the face of the building.
        for i in range(1, depth + 1):
            dx = round(reach * i / depth)
            strength = max(1, 7 - 6 * i // depth)
            for x in range(l + dx, r + dx + 1):
                self.glaze(x, b + i, strength)
            if dx > round(reach * (i - 1) / depth):
                for y in range(t + i, b + i):
                    self.glaze(r + dx, y, strength)

    def grain(self, l, t, r, b, wood, horizontal=False, old=False):
        # Short, broken, parallel lengths of latewood, and occasionally
        # two growth rings turning around a knot. Keep the core readable.
        rng = self.wear
        cross, length = (b - t + 1, r - l + 1) if horizontal else (r - l + 1, b - t + 1)
        if cross < 2 or length < 4:
            return

        def mark(i, j, k):
            if 0 <= i < cross and 0 <= j < length:
                x, y = (l + j, t + i) if horizontal else (l + i, t + j)
                self.glaze(x, y, abs(k), wood[1 if k > 0 else 8])

        for _ in range(max(1, length * cross // 17)):
            i = rng.randrange(cross)
            j = rng.randrange(length)
            k = rng.choice([-2, -2, -3, 2, 2, 3])
            span = rng.choice([1, 2, 2, 3, 4, 7])
            for z in range(span):
                mark(i, j + z, k)
            if rng.randrange(4) == 0:
                mark(i + 1, j + span, k // 2)
                mark(i + 1, j + span + 1, k)
        if cross >= 4 and length >= 25 and rng.randrange(3) == 0:
            i = rng.randint(1, cross - 2)
            j = rng.randint(6, length - 6)
            for z in range(-3, 4):
                mark(i + 1, j + z, -3)
                mark(i - 1, j + z, 2)
            for z in (-5, -4, -2, 2, 3, 4):
                mark(i, j + z, 3)
            for z in (-1, 0):
                mark(i, j + z, 7)
            mark(i - 1, j, 5)
            mark(i, j + 1, -3)
        if old:
            for i in range(cross):
                stop = length - rng.randrange(4, 11)
                for j in range(stop, length):
                    mark(i, j, 2 + (j >= length - 3))
                    if rng.randrange(5) == 0:
                        mark(i, j, 5)
                        mark(i, j - 1, -2)

    def beam(self, l, t, r, b, wood=OAK, tone=4, nails=False):
        self.box(l, t, r, b, wood[tone], wood[max(1, tone - 3)])
        if min(r - l, b - t) < 3:
            return
        self.line(l + 1, t + 1, r - 1, t + 1, wood[tone + 1])
        self.line(l + 1, t + 1, l + 1, b - 1, wood[tone + 1])
        self.line(l + 1, b - 1, r - 1, b - 1, wood[tone - 2])
        self.line(r - 1, t + 1, r - 1, b - 1, wood[tone - 1])
        if r - l > 24:
            for _ in range((r - l) // 12):
                x = self.r.randint(l + 3, r - 9)
                self.line(x, t + 2, x + self.r.randint(2, 7), t + 2, wood[tone + 1])
        elif b - t > 20:
            for _ in range((b - t) // 10):
                y = self.r.randint(t + 3, b - 6)
                self.line(l + 2, y, l + 2, y + 3, wood[tone - 1])
        if wood not in (IRON, STONE, BRASS):
            self.grain(l + 1, t + 1, r - 1, b - 2, wood, r - l > b - t)
        if nails:
            for x, y in (
                [(l + 3, (t + b) // 2), (r - 3, (t + b) // 2)]
                if r - l > b - t
                else [((l + r) // 2, t + 3), ((l + r) // 2, b - 3)]
            ):
                self.dot(x, y, wood[0])
                self.dot(x, y + 1, wood[6])

    def stonework(self, l, t, r, b, stone=STONE, tall=6, length=13):
        self.box(l, t, r, b, stone[0])
        for i, y in enumerate(range(t + 1, b, tall)):
            x = l + 1
            while x < r:
                ex = min(
                    r - 1, x + (length // 2 if i % 2 and x == l + 1 else length + self.r.randint(-2, 2)) - 1
                )
                bot = min(b - 1, y + tall - 2)
                k = self.r.choice([3, 4, 4, 5])
                self.box(x, y, ex, bot, stone[k])
                self.line(x, y, ex, y, stone[k + 2])
                self.line(x, bot, ex, bot, stone[k - 2])
                if ex - x > 4:
                    self.line(x + 1, y + 1, x + 2, y + 1, stone[k + 1])
                    self.line(ex, y, ex, bot, stone[k - 1])
                    self.dot(ex - 1, bot - 1, stone[k - 1])
                x = ex + 2

    def stack(self, x, y, width, sill, stone=STONE):
        """The hole the stack emerges from lies *on* the tiled pitch.
        The front joint follows it across the foot of each brick column."""
        # The opening is as deep as the stack. Keep shingles on both sides.
        r = x + width
        for xx in range(x - 2, r + 4):
            base = sill(xx)
            for yy in range(base - 11, base + 3):
                if xx < x or xx > r or yy >= base - 1:
                    c = self.p[xx, yy]
                    if c[3]:
                        self.p[xx, yy] = (c[0] * 7 // 10, c[1] * 6 // 10, c[2] * 7 // 10, 255)
        # The individual bricks end at the roof, with a narrow flashing
        # against the shingles. A vertical face and a small open flue.
        for xx in range(x, r + 1):
            bottom = sill(xx)
            for yy in range(y + 7, bottom + 1):
                row, dy = divmod(yy - y - 7, 7)
                joint = x + width // 2 + (4 if row % 2 else -3)
                lo, hi = (x, joint) if xx <= joint else (joint, r)
                shade = (row * 3 + lo) % 5
                k = 4 + int(shade in (0, 3))
                if dy == 1:
                    k = 6
                if dy == 2 and lo + 2 <= xx < lo + 5:
                    k = 7
                if dy == 6:
                    k = 3
                if xx == lo + 1:
                    k += 1
                if xx == hi - 1:
                    k -= 1
                if xx > r - 5:
                    k -= 1
                if xx in (x, r, joint) or dy == 0:
                    k = 1
                if (xx, yy) == (x + 5, y + 10) or (dy == 4 and xx == hi - 3):
                    k -= 1
                if yy >= bottom - 1 or xx in (x, r):
                    k = 0
                self.dot(xx, yy, stone[max(0, k)])
        self.box(x - 1, y + 4, r + 1, y + 9, stone[5], stone[1])
        self.line(x, y + 7, r, y + 7, stone[4])
        self.line(x - 1, y + 9, r + 1, y + 9, stone[0])
        self.box(x - 1, y, r + 1, y + 5, stone[6], stone[1])
        self.line(x, y, r - 1, y, stone[7])
        self.box(x + 2, y + 1, r - 2, y + 4, stone[3], stone[5])
        self.line(x + 3, y + 2, r - 3, y + 2, IRON[0], 2)
        self.line(x + 1, y + 5, r - 2, y + 5, stone[7])

    def siding(self, l, t, r, b, boards=PINE, pitch=8):
        self.box(l, t, r, b, boards[3], boards[1])
        for x in range(l + 1, r, pitch):
            end = min(x + pitch - 2, r - 1)
            tone = self.r.choice([5, 5, 6, 6, 6, 6])
            self.box(x, t + 1, end, b - 1, boards[tone])
            self.line(x, t + 1, x, b - 1, boards[tone + 1])
            if end > x + 1:
                self.line(end, t + 1, end, b - 1, boards[tone - 1])
                self.grain(x, t + 1, end, b - 1, boards, old=b - t > 28)
            if b - t > 30:
                self.dot(x + 1, b - 3, boards[3])
                self.dot(x + 1, b - 2, boards[6])
                for i in range(x, end + 2):
                    for n in range(1, self.wear.randrange(4, 8)):
                        self.glaze(i, t + n, 6 - n)
                    for n in range(1, 5):
                        self.glaze(i, b - n, 5 - n)

    def deck(self, l, r, y, door, depth=24, rail=True, wood=OAK):
        # y is the sill. The 5px treads are visible from above.
        b = y + depth
        self.siding(l + 2, b - 2, r - 2, b + 11, wood, 8)
        self.line(l + 2, b + 11, r - 2, b + 11, wood[0])
        self.box(l, y, r, b + 2, wood[1])
        # Sun on worn planks. Long joins are wood-coloured. Only the
        # return under the front edge drops into the deepest shadow.
        for i, t in enumerate(range(y, b, 6)):
            k = 3 if i == 0 else self.r.choice([4, 5, 5])
            self.box(l + 1, t, r - 1, min(t + 5, b), wood[k])
            self.line(l + 1, t, r - 1, t, wood[k - 1])
            self.line(l + 1, t + 1, r - 1, t + 1, wood[k + 1])
            self.grain(l + 2, t + 2, r - 2, min(t + 5, b), wood, True)
            for j in range((r - l) // 20):
                x = self.r.randint(l + 1, r - 14)
                self.line(x, t + 3, x + self.r.randint(3, 13), t + 3, wood[k + 1 if j % 2 else k - 1])
            for x in range(l + 46 * (i % 2) + 6, r - 3, 92):
                self.line(x, t, x, t + 5, wood[k - 2])
                for i in (x - 2, x + 2):
                    self.dot(i, t + 2, wood[max(1, k - 2)])
                    self.dot(i, t + 3, wood[k + 1])
        self.line(l, b, r, b, wood[6])
        self.line(l, b + 1, r, b + 1, wood[2])
        self.line(l, b + 2, r, b + 2, wood[1])
        for n in range(3):
            t = b - 6 + n * 7
            a, c = door - 19 - n, door + 19 + n
            self.box(a, t, c, t + 6, wood[3], wood[1])
            self.box(a + 1, t, c - 1, t + 3, wood[5])
            self.line(a + 1, t, c - 1, t, wood[6])
            self.line(a + 1, t + 4, c - 1, t + 4, wood[2])
            self.line(a + 7, t + 2, a + 15, t + 2, wood[6])
            self.grain(a + 1, t + 1, c - 1, t + 3, wood, True)
        if rail:
            for a, c in ((l + 1, door - 24), (door + 24, r - 1)):
                if c - a < 15:
                    continue
                for x in range(a + 5, c, 7):
                    self.box(x, b - 13, x + 3, b - 2, wood[4], wood[1])
                    self.line(x + 1, b - 12, x + 1, b - 4, wood[6])
                self.beam(a, b - 17, c, b - 12, wood, 5)
                for x in (a, c - 6):
                    self.beam(x, b - 19, x + 6, b + 1, wood, 4, True)
                    self.box(x - 1, b - 20, x + 7, b - 16, wood[6], wood[0])
                    self.line(x, b - 19, x + 6, b - 19, wood[7])

    def gable(
        self,
        l,
        r,
        back,
        depth,
        rise,
        base,
        roof=CLAY,
        wall=PINE,
        trim=OAK,
        board=8,
        frame=True,
        cap=0,
        stack=None,
    ):
        """A roof viewed from above the near end of its ridge. The ridge
        extends depth pixels north. Tile seams recede along each pitch."""
        center = (l + r) // 2
        peak = back + depth
        eave = peak + rise
        self.siding(l + 7, max(peak, back + rise), r - 7, base, wall, board)
        # Gable boards extend to the peak behind the bargeboard.
        for x in range(l + 7, r - 6):
            low = max(peak, back + rise)
            high = peak + round(rise * abs(x - center) / (r - center))
            if high < low:
                self.line(x, high, x, low, self.p[x, low + 1])
        if frame:
            for x in (l + 6, r - 12):
                self.beam(x, eave, x + 6, base + 1, trim, 4, True)
            self.penumbra(l + 7, eave - 1, r - 7, eave + 3, 10, 0)
            self.beam(l + 5, eave - 2, r - 5, eave + 3, trim, 4, True)
        for sign, edge in [(-1, l), (1, r)]:
            ridge = center + sign * cap
            width = abs(edge - ridge)
            lighter = 3 if sign < 0 else 0
            # Stagger half-shingles from one course to the next.
            course = max(4, round(width / 8))
            sizes = [round(i * width / course) for i in range(course + 1)]
            shakes = [self.r.choice([0, 0, 0, 0, 1, -1]) for _ in range(150)]
            for n in range(width + 1):
                x = ridge + sign * n
                t = back + round(rise * n / width)
                front = t + depth
                course_id = max(i for i, k in enumerate(sizes) if k <= n)
                dist = n - sizes[course_id]
                offset = 6 * (course_id % 2)
                # Each sunward chamfer is a pair of contiguous pixels.
                for z in range(depth + 1):
                    along = (z + offset) % 13
                    variation = shakes[(z + offset) // 13 + course_id * 11]
                    level = 3 + lighter + variation
                    if dist == 0:
                        level = 1 + lighter // 2
                    elif dist == 1:
                        level = 3 + lighter // 2
                    elif course_id + 1 < len(sizes) and n == sizes[course_id + 1] - 1 and 1 < along < 12:
                        level = 5 + lighter
                    elif dist in (2, 3) and 2 <= along <= 6:
                        level += 1
                    elif dist >= 4 and along in (9, 10):
                        level -= 1
                    if dist in (2, 3, 4) and 3 <= along + dist <= 5:
                        level += 1
                    if dist == 1 and along == 12:
                        level -= 2
                    if along == 0:
                        level -= 3
                    if along == 12 and dist > 1:
                        level += 1
                    if along in (0, 12) and dist < 2:
                        level = 1
                    if dist > 2 and 1 < along < 11 and self.wear.randrange(31) == 0:
                        level -= self.wear.randint(1, 2)
                    if along == 1 and dist < 5:
                        level += 1
                    if z == 0 or n == width:
                        level = 0
                    elif z == 1:
                        level = 5 + lighter
                    elif z > depth - 3:
                        level = 1
                    self.dot(x, t + z, roof[max(0, min(level, 9))])
                # Reflected light and the shadow cast onto the gable.
                if 4 < n < width - 6:
                    for dy in range(6, 16 + (x % 5 == 0)):
                        self.glaze(x, front + dy, 10 - (dy - 6))
                    self.line(x, front + 5, x, front + 7, trim[1])
                    if (x - l) % board == 6:
                        self.dot(x, front + 10, trim[2])
                self.line(x, front - 2, x, front + 5, roof[1])
                self.line(x, front - 1, x, front + 2, roof[4 + lighter])
                self.dot(x, front - 2, roof[2 + lighter])
                self.dot(x, front + 3, trim[2])
                if frame and front + 14 > eave:
                    for dy in range(eave + 4, eave + 13):
                        self.glaze(x, dy, 13 - dy + eave)
                if n % 13 == 2:
                    self.line(x, front, x, front + 2, roof[2])
            self.box(edge - 1, back + rise, edge + 1, eave + 4, roof[2], roof[0])
            self.beam(edge - 2, eave, edge + 2, eave + 6, trim, 3)
        if cap:
            l0, r0 = center - cap, center + cap
            self.box(l0 - 1, back, r0 + 1, peak + 4, roof[1], roof[0])
            for col in range(l0 - 5, r0 + 6):
                for d in range(5, 16):
                    self.glaze(col, peak + d, 14 - d if d < 14 else 1)
            for i, y in enumerate(range(back + 1, peak - 4, 9)):
                for x in range(l0 - (9 if i % 2 else 0), r0, 18):
                    a, c = max(x, l0), min(x + 16, r0)
                    if a > c:
                        continue
                    k = self.r.choice([4, 5, 5, 5, 6])
                    self.box(a, y, c, min(y + 7, peak - 2), roof[k])
                    self.line(a, y, c, y, roof[k + 1])
                    self.line(a, y + 7, c, y + 7, roof[3])
                    self.dot(a + 2, y + 2, roof[3])
                    if c - a > 8:
                        self.line(a + 2, y + 1, a + 5, y + 1, roof[7])
                        self.dot(c - 3, y + 5, roof[3])
            self.line(l0, peak, r0, peak, roof[3])
            self.line(l0, peak + 1, r0, peak + 1, roof[2])
        else:
            self.box(center - 3, back - 1, center + 3, peak + 1, roof[4], roof[0])
            self.line(center - 2, back, center - 2, peak, roof[8])
            self.line(center - 1, back, center - 1, peak, roof[7])
            self.line(center + 2, back, center + 2, peak, roof[2])
            for y in range(peak - 7, back, -10):
                self.line(center - 3, y, center + 3, y, roof[1])
                self.line(center - 2, y + 1, center, y + 1, roof[8])
            self.poly(
                [
                    (center - 4, peak),
                    (center - 1, peak - 4),
                    (center + 1, peak - 4),
                    (center + 4, peak),
                    (center, peak + 6),
                ],
                trim[4],
                trim[0],
            )
            self.box(center - 1, peak - 1, center + 1, peak + 1, BRASS[6], trim[2])
        if stack:
            x, y, w, offset = stack
            sign = -1 if x < center else 1
            length = (center - l if sign < 0 else r - center) - cap

            def at(col):
                return back + offset + round(rise * (abs(col - center) - cap) / length)

            assert l + 2 < x and x + w < r - 2 and max(at(x), at(x + w)) < eave
            self.stack(x, y, w, at)
        return eave

    def slope(self, l, t, r, b, roof=CLAY, trim=OAK, metal=False, course=8):
        # Lean-to or a broad side-return. Short staggered boards follow
        # the eave, so this reads as a different plane from the gable.
        self.box(l, t, r, b, roof[1], roof[0])
        for i, y in enumerate(range(t + 1, b - 1, course)):
            offset = 6 * (i % 2)
            for x in range(l - 12 + offset, r, 13):
                a, c = max(l + 1, x), min(r - 1, x + 12)
                v = min(b - 1, y + course - 1)
                if c - a < 1:
                    continue
                k = self.r.choice([4, 5, 5, 5, 5, 6])
                self.box(a, y, c, v, roof[k])
                self.line(a, y, c, y, roof[k + 1])
                self.line(c, y, c, v, roof[k - 2])
                self.line(a, v, c, v, roof[1])
                if c - a > 4:
                    for _ in range(2):
                        xx = self.wear.randint(a + 1, c - 1)
                        yy = self.wear.randint(y + 1, max(y + 1, v - 1))
                        if yy < v:
                            self.glaze(xx, yy, 3)
                    self.line(a + 1, v - 1, c - 1, v - 1, roof[k + 1])
                if not metal and c - a > 4:
                    self.line(a + 1, y + 1, a + 3, y + 1, roof[k + 2])
                    self.line(c - 2, v - 1, c, v - 1, roof[3])
                    self.dot(a, v - 1, roof[2])
        if metal:
            for x in range(l + 6, r - 1, 14):
                self.line(x, t, x, b, roof[2])
                self.line(x - 1, t + 1, x - 1, b, roof[7])
                for y in range(t + 3, b - 3, 18):
                    self.dot(x - 1, y, roof[0])
        # The same sunlight catches the ends of the top course.
        for x in range(l + 1, r - 1):
            for y in range(b + 4, b + 13):
                if x >= 0 and x < self.w and y < self.h and self.p[x, y][3]:
                    self.dot(x, y, trim[2 if y < b + 9 else 3 + (x % 7 != 2)])
        self.beam(l - 1, t - 2, r + 1, t + 3, roof, 5)
        self.beam(l - 1, b - 2, r + 1, b + 3, trim, 4, True)
        self.line(l + 3, b + 4, r - 3, b + 4, trim[1])
        for x in range(l + 3, r - 3, 14):
            self.box(x, b + 4, x + 4, b + 6, trim[2], trim[0])

    def window(self, x, t, w=20, h=24, shutters=FIR, trim=OAK, glass=SEA):
        l = x - w // 2
        r = l + w
        b = t + h
        shade = 8 if shutters else 2
        self.penumbra(l - shade, t - 1, r + shade, b + 1, 5, 3)
        self.penumbra(l - 3, b - 1, r + 3, b + 4, 5, 2)
        if shutters is not None:
            for a in (l - 7, r + 1):
                self.siding(a, t + 1, a + 6, b, shutters, 3)
                for y in (t + 4, b - 5):
                    self.line(a, y, a + 6, y, shutters[2])
                    self.line(a + 1, y - 1, a + 5, y - 1, shutters[7])
                    self.dot(a + 2, y, shutters[0])
        self.beam(l - 1, t - 1, r + 1, b + 2, trim, 3)
        self.box(l + 1, t + 2, r - 1, b - 1, glass[2], trim[0])
        for xx in (l + 2, x + 1):
            for yy in (t + 3, (t + b) // 2 + 2):
                self.box(xx, yy, xx + w // 2 - 3, yy + h // 2 - 5, glass[5])
                self.line(xx, yy, xx + w // 2 - 3, yy, glass[3])
                self.line(xx + 1, yy + 1, xx + w // 2 - 3, yy + 1, glass[4])
                self.line(xx, yy + 2, xx, yy + h // 2 - 5, glass[4])
                if (xx == l + 2) == (yy == t + 3):
                    self.line(xx + 2, yy + 3, xx + 3, yy + 2, glass[7])
                    self.dot(xx + 4, yy + 3, glass[8])
                self.line(xx, yy + h // 2 - 5, xx + w // 2 - 3, yy + h // 2 - 5, glass[6])
                if yy > t + 3 and w // 2 >= 11:
                    self.line(xx + 1, yy + 3, xx + w // 2 - 4, yy + 3, glass[6])
        self.line(x, t + 2, x, b - 1, trim[2])
        self.line(l + 1, (t + b) // 2, r - 1, (t + b) // 2, trim[2])
        self.beam(l - 3, b, r + 3, b + 4, trim, 5)
        self.line(l, b + 5, r, b + 5, trim[1])

    def door(self, x, b, paint=OAK, frame=OAK, glass=SEA):
        y = b - 43
        self.penumbra(x - 15, y - 3, x + 14, b + 1, 5, 3)
        self.beam(x - 14, y - 3, x + 14, b, frame, 3, True)
        self.beam(x - 16, y - 4, x + 16, y + 2, frame, 4, True)
        self.box(x - 11, y + 2, x + 11, b, paint[4], paint[1])
        self.line(x - 10, y + 3, x - 10, b - 1, paint[6])
        self.line(x + 10, y + 3, x + 10, b - 1, paint[2])
        self.box(x - 10, y + 2, x + 10, y + 4, paint[2])
        self.grain(x - 10, y + 5, x + 10, b - 1, paint)
        self.box(x - 8, y + 5, x + 8, y + 19, paint[3], paint[1])
        self.box(x - 6, y + 7, x + 6, y + 17, glass[5], glass[3])
        self.line(x - 4, y + 11, x - 2, y + 9, glass[7])
        self.line(x - 3, y + 13, x + 1, y + 9, glass[6])
        self.line(x + 1, y + 9, x + 4, y + 9, glass[7])
        self.box(x - 7, y + 23, x + 7, b - 4, paint[3], paint[1])
        self.line(x - 6, b - 5, x + 6, b - 5, paint[5])
        self.line(x + 6, y + 24, x + 6, b - 5, paint[5])
        self.beam(x - 7, y + 30, x + 7, y + 32, paint, 5)
        self.grain(x - 6, y + 24, x + 6, b - 5, paint)
        for dy in range(4, 11):
            for i in range(x - 10, x + 11):
                self.glaze(i, y + dy, 11 - dy)
        self.box(x + 6, b - 20, x + 10, b - 17, BRASS[4], paint[0])
        self.line(x + 7, b - 19, x + 8, b - 19, BRASS[7])
        self.box(x - 14, b + 1, x + 14, b + 5, CEDAR[3], OAK[1])
        self.line(x - 13, b + 4, x + 13, b + 4, CEDAR[6])

    def lamp(self, x, y):
        self.penumbra(x - 5, y - 2, x + 5, y + 10, 5, 5)
        self.beam(x - 1, y - 8, x + 2, y + 9, IRON, 2)
        self.box(x - 4, y, x + 4, y + 10, BRASS[6], IRON[0])
        self.box(x - 2, y + 2, x + 2, y + 8, BRASS[8])
        self.box(x - 5, y + 9, x + 5, y + 12, IRON[3], IRON[0])
        self.poly([(x - 6, y), (x - 1, y - 5), (x + 1, y - 5), (x + 6, y)], IRON[4], IRON[0])
        self.line(x - 3, y - 1, x - 1, y - 3, IRON[7])
        self.line(x - 2, y + 3, x - 2, y + 6, BRASS[7])

    def herbpot(self, x, b, flower=BRASS):
        for u in range(-8, 16):
            for v in range(-3, 4):
                if (u - 4) ** 2 + v * v * 12 <= 130:
                    self.glaze(x + u, b + v, 5)
        self.poly([(x - 8, b - 12), (x + 8, b - 12), (x + 6, b), (x - 5, b)], CEDAR[4], CEDAR[0])
        self.line(x - 5, b - 8, x - 4, b - 2, CEDAR[6], 2)
        self.line(x + 6, b - 8, x + 4, b - 2, CEDAR[2], 2)
        self.beam(x - 9, b - 14, x + 9, b - 10, CEDAR, 5)
        self.line(x - 7, b - 14, x + 7, b - 14, OAK[0], 2)
        self.greenery(x, b - 14, flower)

    def greenery(self, x, b, flower=None):
        for n in range(11):
            dx = self.r.randint(-10, 10)
            dy = -self.r.randint(5, 15) + abs(dx) // 3
            tint = 2 if n < 5 else 3
            self.line(x, b, x + dx, b + dy, FIR[tint - 1], 2)
            self.poly(
                [
                    (x + dx, b + dy - 2),
                    (x + dx + 2, b + dy),
                    (x + dx + 1, b + dy + 4),
                    (x + dx - 3, b + dy + 3),
                    (x + dx - 3, b + dy),
                ],
                FIR[tint + 1],
                FIR[1],
            )
            self.line(x + dx - 2, b + dy, x + dx, b + dy - 1, FIR[tint + 3])
        if flower:
            for xx, yy in [(-4, -13), (4, -9), (-1, -5)]:
                a, c = x + xx, b + yy
                self.box(a - 3, c - 1, a + 3, c + 1, flower[3])
                self.box(a - 1, c - 3, a + 1, c + 3, flower[4])
                self.line(a - 2, c - 2, a + 1, c - 2, flower[7], 2)
                self.line(a - 2, c - 1, a - 2, c + 1, flower[6])
                self.dot(a, c, BRASS[8])

    def rack(self, l, t, cols=4, rows=3):
        for row in reversed(range(rows)):
            for i in range(cols - row % 2):
                x = l + i * 11 + 5 + 5 * (row % 2)
                y = t + 5 + row * 10
                self.d.ellipse((x - 6, y - 6, x + 5, y + 5), fill=OAK[0])
                self.d.ellipse((x - 6, y - 7, x + 5, y + 3), fill=OAK[2], outline=OAK[0])
                self.d.ellipse((x - 4, y - 4, x + 4, y + 4), fill=OAK[self.r.choice([4, 5])], outline=OAK[1])
                self.line(x - 2, y - 2, x + 1, y - 3, OAK[6])
                self.line(x, y + 1, x + 1, y - 1, OAK[3])
                self.dot(x - 1, y + 1, OAK[6])

    def brace(self, x, y, x1, y1, wood=OAK):
        for n, k in [(6, 0), (4, 3), (2, 5)]:
            self.line(x, y, x1, y1, wood[k], n)
        self.dot(x, y, wood[1])
        self.dot(x1, y1, wood[1])

    def boxgarden(self, x, b, flower=BRASS):
        self.penumbra(x - 17, b - 7, x + 17, b, 4, 5)
        self.beam(x - 17, b - 9, x + 17, b, OAK, 5, True)
        self.beam(x - 19, b - 12, x + 19, b - 8, OAK, 3, True)
        for i in (-10, 2, 12):
            self.greenery(x + i, b - 9, flower if i != 2 else None)

    def louvers(self, x, y, w=14, n=3):
        self.beam(x - w // 2 - 2, y - 2, x + w // 2 + 2, y + n * 4 + 2, OAK, 3, True)
        self.box(x - w // 2, y, x + w // 2, y + n * 4, OAK[0])
        for i in range(n):
            self.line(x - w // 2, y + i * 4 + 1, x + w // 2, y + i * 4 + 1, OAK[5])
            self.line(x - w // 2, y + i * 4 + 2, x + w // 2, y + i * 4 + 2, OAK[3])

    def pitch_beams(self, x, y, w, h, wood=OAK):
        # Supporting knee braces fill the corners, leaving the clear
        # rectangle of an attic window between the king posts.
        for d in (-1, 1):
            self.brace(x + d * 18, y - 18, x + d * (w - 8), y - 3, wood)
            self.beam(x + d * 15 - 2, y - h - 5, x + d * 15 + 2, y, wood, 4, True)
        self.beam(x - w, y - 4, x + w, y + 1, wood, 4, True)

    def loft_sill(self, x, y, wood=OAK):
        self.beam(x - 20, y - 3, x + 20, y + 2, wood, 4, True)
        for i in (-14, 10):
            self.beam(x + i, y + 1, x + i + 4, y + 6, wood, 3)

    def sack(self, x, b):
        outline = [
            (x - 8, b),
            (x - 10, b - 2),
            (x - 10, b - 11),
            (x - 7, b - 16),
            (x - 3, b - 18),
            (x - 6, b - 23),
            (x + 5, b - 23),
            (x + 3, b - 18),
            (x + 8, b - 13),
            (x + 10, b - 4),
            (x + 8, b),
        ]
        self.poly(outline, SAND[3], SAND[0])
        self.poly(
            [
                (x - 8, b - 3),
                (x - 8, b - 11),
                (x - 3, b - 17),
                (x + 2, b - 17),
                (x + 6, b - 11),
                (x + 6, b - 5),
                (x + 3, b - 2),
            ],
            SAND[5],
        )
        self.line(x - 6, b - 10, x - 3, b - 15, SAND[7], 2)
        self.line(x - 4, b - 18, x + 3, b - 18, OAK[0], 2)
        self.line(x - 6, b - 4, x - 1, b - 3, SAND[6])
        self.line(x - 2, b - 7, x + 2, b - 9, OAK[3])
        self.line(x, b - 12, x, b - 6, OAK[3])


def farmhouse():
    a = Joiner(252, 228, 261)
    a.stonework(12, 173, 239, 215)
    a.siding(131, 111, 238, 186, CHALK, 10)
    a.beam(232, 122, 239, 189, OAK, 4, True)
    a.slope(125, 71, 245, 127, CLAY)
    a.window(190, 142, 34, 23, FIR)
    a.deck(12, 237, 187, 84, 25, False)
    a.gable(5, 159, 3, 65, 60, 185, CLAY, board=9, frame=False, cap=18, stack=(126, 10, 19, 24))
    a.brace(14, 161, 37, 184)
    a.beam(12, 181, 235, 187, OAK, 3)
    a.beam(145, 135, 152, 186, OAK, 4)
    a.beam(12, 132, 17, 186, OAK, 4)
    a.window(82, 84, 28, 19, None)
    a.door(84, 185, JUNIPER)
    a.lamp(106, 152)
    a.window(40, 145, 20, 24, FIR)
    a.window(126, 144, 16, 24, None)
    a.herbpot(38, 204, CEDAR)
    a.boxgarden(190, 188, BRASS)
    return a.im


def barn():
    a = Joiner(192, 167, 280)
    a.stonework(8, 145, 184, 163)
    a.siding(11, 92, 69, 156, OAK)
    a.slope(3, 65, 62, 107, PETROL)
    a.box(11, 114, 60, 154, OAK[1])
    a.rack(13, 124)
    a.beam(8, 107, 14, 163, OAK, 3, True)
    a.gable(51, 188, 3, 50, 44, 154, PETROL, CEDAR)
    a.louvers(120, 74, 20, 4)
    wide_doors(a, 120, 156)
    a.lamp(163, 117)
    a.beam(84, 155, 155, 161, OAK, 4)
    a.beam(81, 161, 158, 166, OAK, 5)
    a.herbpot(70, 160)
    # Two sacks up against the shed jamb.
    a.sack(175, 157)
    a.sack(163, 159)
    return a.im


# Recessed amber lamps and blue skylight reflected from the far hillside.
GLOW = ramp('46263a 713634 90412f b96636 dc8d3e f3b256 face7d ffda8a fff0b8')
MILK = ramp('302335 5d3b46 7a5260 976770 b08484 c4a098 d9bbab ecd3ba f9e4c6')
PITCH = ramp('242033 292434 322c40 45354b 4e4256 625267 716274 8b7884 a39495 c0aba3')
INK = ramp('201e31 2d2737 3e3545 524357 685465 846e78 9f8890 b49ba3 cdb9b5')


def bunting(a, l, r, y, k=6):
    prev = (l, y)
    for i in range(k):
        x = l + (r - l) * (i + 1) // k
        q = y + [0, 2, 4, 5, 4, 2, 0][round((i + 1) * 6 / k)]
        t = (x + prev[0]) // 2
        v = (q + prev[1]) // 2
        c = (PETROL, BRASS, CLAY, LAPIS)[i % 4]
        a.poly([(t - 4, v), (t + 3, v), (t, v + 10)], c[5], c[0])
        a.line(t - 2, v + 2, t + 1, v + 2, c[7])
        a.line(*prev, x, q, OAK[0], 2)
        prev = (x, q)


def pennant(a, x, y, w=16, h=22, ink=PETROL):
    a.beam(x - w // 2 - 3, y - 3, x + w // 2 + 3, y + 1, OAK, 4)
    a.poly(
        [(x - w // 2, y), (x + w // 2, y), (x + w // 2, y + h - 3), (x, y + h + 1), (x - w // 2, y + h - 3)],
        ink[4],
        ink[0],
    )
    a.line(x - w // 2 + 2, y + 1, x - w // 2 + 2, y + h - 4, ink[7])
    a.line(x + w // 2 - 2, y + 1, x + w // 2 - 2, y + h - 4, ink[2])
    a.poly(
        [
            (x, y + 3),
            (x + 2, y + 8),
            (x + 6, y + 10),
            (x + 2, y + 11),
            (x, y + 17),
            (x - 2, y + 11),
            (x - 6, y + 10),
            (x - 2, y + 8),
        ],
        BRASS[7],
        BRASS[3],
    )


def barrel(a, x, b, wide=10):
    l, r = x - wide, x + wide
    a.poly(
        [
            (l + 1, b - 22),
            (r - 1, b - 22),
            (r, b - 16),
            (r, b - 6),
            (r - 2, b - 1),
            (r - 6, b + 1),
            (l + 6, b + 1),
            (l + 2, b - 1),
            (l, b - 6),
            (l, b - 16),
        ],
        OAK[4],
        OAK[0],
    )
    for xx in range(l + 3, r - 1, 5):
        a.line(xx, b - 20, xx, b - 1, OAK[2])
        a.line(xx + 1, b - 20, xx + 1, b - 1, OAK[6] if xx < x else OAK[3])
    for y in (b - 16, b - 5):
        a.beam(l, y - 2, r, y + 1, IRON, 3)
    a.d.ellipse((l + 1, b - 26, r - 1, b - 19), fill=OAK[7], outline=OAK[0])
    a.d.ellipse((l + 3, b - 24, r - 3, b - 20), fill=OAK[2])


def notice(a, x, y, w=17):
    a.beam(x - 2, y - 2, x + w + 1, y + 20, OAK, 3, True)
    a.box(x, y, x + w, y + 18, CHALK[7], CHALK[2])
    a.box(x + 2, y + 4, x + 5, y + 8, FIR[4])
    a.line(x + 4, y + 8, x + w - 3, y + 4, JUNIPER[4])
    a.line(x + 4, y + 7, x + 11, y + 12, SEA[5], 2)
    a.line(x + 4, y + 13, x + w - 4, y + 13, CEDAR[5])
    a.dot(x + 2, y + 1, IRON[0])
    a.dot(x + w - 2, y + 1, IRON[0])


def arms(a, x, y, w, wood=OAK):
    # Crossed timbers holding up a projecting loft.
    for sign in (-1, 1):
        dx = sign * w
        a.beam(x + dx - 3, y, x + dx + 3, y + 30, wood, 4, True)
        a.brace(x + dx, y + 20, x + dx - sign * 17, y + 4, wood)


def shutter(a, x, y, w=48):
    a.siding(x, y, x + w, y + 19, OAK, 6)
    for t in range(y + 2, y + 18, 5):
        a.beam(x - 2, t, x + w + 2, t + 3, PINE, 4)


def wide_doors(a, x, b, wood=OAK):
    for i in range(2):
        z = x - 31 + i * 31
        a.siding(z, b - 49, z + 31, b, wood)
        for t in (b - 49, b - 5):
            a.beam(z, t, z + 31, t + 5, wood, 4, True)
        a.brace(z + 2, b - (42 if i else 7), z + 28, b - (7 if i else 42), wood)
        a.beam(z + i * 27, b - 45, z + i * 27 + 4, b, wood, 3)
        a.beam(z + 26 - i * 24, b - 25, z + 29 - i * 24, b - 18, IRON, 4)


def wren():
    # Map room with a shallow observatory wing and a rope drying on the wall.
    a = Joiner(192, 223, 127)
    a.stonework(7, 169, 181, 210, SAND)
    a.siding(114, 126, 183, 184, SEA, 7)
    a.slope(131, 76, 189, 130, LAPIS, IRON, metal=True, course=16)
    a.beam(179, 129, 185, 186, IRON, 4)
    a.deck(7, 184, 188, 94, 20, False)
    a.gable(3, 146, 4, 66, 51, 187, CLAY, SEA, INK, stack=(109, 9, 18, 26))
    a.pitch_beams(74, 121, 51, 28, INK)
    a.window(74, 91, 18, 20, None, INK, GLOW)
    a.window(42, 134, 26, 30, CEDAR, INK)
    a.window(163, 142, 16, 22, None, INK, GLOW)
    a.door(94, 186, OAK, INK)
    a.penumbra(116, 147, 133, 167)
    notice(a, 116, 147)
    a.lamp(70, 146)
    # Plaited rope in the shadow of the shutters, mud boots on the steps.
    for i in range(4):
        a.d.ellipse((26 + i, 167 + i, 48 - i, 189 - i), outline=PINE[1 if i % 2 == 0 else 5])
    a.box(34, 166, 40, 172, OAK[3], OAK[1])
    for x in (56, 64):
        a.beam(x, 182, x + 6, 193, CEDAR, 2)
        a.box(x - 3, 191, x + 6, 195, OAK[2], OAK[0])
        a.line(x - 1, 192, x + 2, 192, OAK[5])
    pennant(a, 149, 159, 16, 28, LAPIS)
    a.herbpot(168, 200, CEDAR)
    return a.im


def okko():
    # The long timber bay projects to the left of the cabin.
    a = Joiner(261, 207, 74)
    a.stonework(9, 155, 250, 201, SAND)
    a.siding(8, 92, 136, 185, OAK, 10)
    a.box(10, 122, 120, 187, OAK[1])
    a.slope(2, 42, 137, 111, MOSS)
    for x in (7, 62, 105):
        a.beam(x, 114, x + 8, 194, OAK, 4, True)
        a.brace(x + 7, 135, x + 26, 116, OAK)
    a.rack(16, 146, 4, 4)
    a.rack(72, 163, 3, 2)
    shutter(a, 21, 121, 33)
    a.beam(4, 187, 116, 193, OAK, 3)
    a.deck(114, 250, 173, 167, 19, False)
    a.gable(110, 257, 3, 54, 55, 172, MOSS, OAK, OAK, cap=8, stack=(127, 7, 17, 26))
    a.louvers(183, 83, 21, 4)
    a.door(167, 171, OAK)
    a.window(219, 124, 24, 24, FIR, OAK, GLOW)
    a.lamp(141, 132)
    barrel(a, 233, 189)
    # A carpenter's trestle, set clear of the steps.
    for x in (69, 98):
        a.brace(x - 5, 200, x + 2, 175)
        a.brace(x + 8, 200, x + 2, 175)
    a.beam(61, 174, 109, 180, PINE, 5, True)
    a.beam(121, 181, 148, 185, OAK, 3)
    return a.im


SHALE = ramp('433b43 504348 5e5053 736263 897571 9a8578 a7927d b9a889 c7b595')
LIME = ramp('3e4338 4a5033 5b6237 6d7539 869048 9b9d4a b0ac51 c6bd68 d0c57a')


def outcrop(a, x, y, w, h, seed, moss=1):
    """Slabs form a low, interlocking stack under the west wall.
    Pale bands of sediment wrap across the upper edge into the shade."""
    rng = Random(seed)
    # Source of the bedding planes, in art pixels.
    bands = [rng.randint(2, 5) for _ in range(18)]
    tooth = [v for _ in range(w // 3 + 1) for v in [rng.choice([-1, 0, 0, 0, 1])] * 3]
    split = [rng.randint(5, w - 3) for _ in range(max(1, w // 17))]
    level = rng.randint(-1, 0)
    for i in range(w + 1):
        left = max(0, (w - i * 5) // 3)
        right = max(0, (i * 4 - w * 3) // 2)
        lip = (w - i) * 3 // 16 + tooth[i] // 2
        crown = min(h - 3, left + right + lip)
        slope = min(h - 2, crown + max(1, (w - i) // 4) + tooth[(i + 1) % w])
        bottom = max(crown + 2, h - left // 3 - right // 3 + tooth[(i + 3) % w])
        face = 2 if i > w * 0.78 else (5 if i < w * 0.38 else 4)
        for j in range(crown, bottom + 1):
            bed = j + i // 7
            k = face + level - int(j > h * 0.74)
            if j < slope:
                k = 6 + int(i < w * 0.55)
            elif j == slope:
                k = 3
            if bed % 8 == 0 and i % 17 < bands[bed // 7]:
                k += 1
            if bed % 13 in (3, 4):
                k -= int(i % 9 >= 4)
            if j >= bottom - 2:
                k = 2
            if j == bottom or i == 0 or i == w:
                k = 1
            if j == crown:
                k = 2
            if rng.randrange(38) == 0:
                k += rng.choice([-1, 1])
            if any(i == cr + (j // 4) % 2 - j // 6 and j < h * 0.55 for cr in split):
                k -= 2
            if j == bottom or (i == w and j > crown + 2):
                k = 0
            a.dot(x + i, y + j, SHALE[max(0, min(k, 8))])
        if i < w - 1 and moss and (i // 9) % 3 == 0:
            for j in range(rng.randint(1, 3) + int(i < w // 4) * 3):
                c = x + i
                t = y + crown + j
                k = 4 - j // 2 + rng.randint(-1, 1)
                a.dot(c, t, LIME[max(k, 1)])
                if j == 1 and rng.randrange(3):
                    a.dot(c, t - 1, LIME[6])


def footgrass(a, x, y, n=9):
    for i in range(n):
        dx = a.r.randint(-9, 9)
        dx1 = dx + a.r.choice([-3, -2, 1, 2])
        dy = a.r.randint(3, 9)
        b = y + a.r.randint(-1, 1)
        k = a.r.randint(2, 4)
        a.line(x + dx, b, x + dx1, b - dy, LIME[k - 1], 2)
        a.line(x + dx, b - 2, x + dx1, b - dy, LIME[k + 1])


def garo():
    a = Joiner(186, 207, 35)
    a.stonework(26, 121, 158, 200, STONE, tall=8, length=17)
    a.gable(20, 174, 3, 64, 55, 140, MOSS, JUNIPER, OAK, cap=11, stack=(135, 8, 20, 26))
    a.window(97, 91, 16, 20, None, OAK, GLOW)
    a.stonework(26, 124, 162, 176, STONE, tall=8, length=16)
    a.beam(20, 119, 171, 125, OAK, 4, True)
    a.beam(79, 126, 84, 178, OAK, 4)
    a.beam(110, 126, 115, 178, OAK, 4)
    a.beam(26, 122, 32, 175, OAK, 4)
    a.beam(157, 122, 163, 175, OAK, 4)
    a.beam(28, 169, 160, 176, OAK, 3)
    a.deck(48, 145, 175, 97, 17, False, STONE)
    a.door(97, 175, PINE)
    a.window(137, 134, 18, 22, None, OAK)
    a.lamp(66, 138)
    # Individual courses fill the wall down to the common ground line.
    for l, r in ((5, 73), (136, 181)):
        a.d.ellipse((l, 192, r, 205), fill=(51, 36, 43, 100))
    outcrop(a, 9, 131, 41, 46, 11)
    outcrop(a, 5, 155, 28, 38, 16)
    outcrop(a, 23, 157, 32, 36, 17, 0)
    outcrop(a, 13, 178, 32, 20, 25)
    outcrop(a, 1, 185, 23, 15, 28)
    outcrop(a, 38, 179, 26, 22, 31)
    outcrop(a, 28, 194, 17, 8, 36, 0)
    outcrop(a, 146, 168, 29, 30, 41)
    outcrop(a, 138, 187, 19, 14, 47)
    outcrop(a, 157, 188, 26, 14, 29, 0)
    for x, y in ((13, 200), (36, 204), (60, 202), (165, 202), (149, 203)):
        footgrass(a, x, y)
    for x, h in [(131, 12), (139, 8), (144, 10)]:
        a.poly(
            [(x - 3, 156), (x - 3, 155 - h), (x, 151 - h), (x + 3, 155 - h), (x + 3, 156)],
            PETROL[6],
            PETROL[1],
        )
        a.line(x - 1, 155, x - 1, 156 - h, PETROL[9])
    # The old carved horns meet above the door.
    for sign in (-1, 1):

        def pt(dx, dy, sign=sign):
            return (97 + sign * dx, 119 + dy)

        a.poly(
            [pt(1, 1), pt(12, -3), pt(17, -9), pt(18, -16), pt(21, -11), pt(19, -2), pt(10, 5), pt(2, 6)],
            CHALK[6],
            STONE[0],
        )
        a.line(*pt(5, 2), *pt(14, -3), CHALK[8], 2)
    a.beam(92, 118, 102, 128, BRASS, 3, True)
    return a.im


def net(a, l, r, y, sag=9):
    """Old seine on two pegs, with two rows of small cork floats."""
    width = r - l

    def drop(k):
        return 4 * sag * k * (width - k) // (width * width)

    for side in (-1, 1):
        for start in range(-18, width + 18, 7):
            prev = None
            for j in range(18):
                k = start + side * j
                if not 0 <= k <= width:
                    continue
                pt = l + k, y + j + drop(k)
                if prev:
                    a.line(*prev, *pt, SAND[5 if side == 1 else 4])
                prev = pt
    for i in range(width + 1):
        for j in (0, 17):
            a.line(l + i, y + j + drop(i), l + i, y + j + drop(i) + 1, SAND[2])
            a.dot(l + i, y + j + drop(i), SAND[6])
        if i % 10 == 1:
            a.box(l + i - 1, y + drop(i) - 2, l + i + 2, y + drop(i) + 2, PINE[5], OAK[2])
    for x in (l, r):
        a.beam(x - 2, y - 5, x + 2, y + 3, IRON, 4, True)


def hull(a, l, t, r, b, metal=IRON, w=19):
    # Riveted repair plates. Long scratches stop at the seams.
    a.box(l, t, r, b, metal[3], metal[0])
    for row, y in enumerate(range(t + 1, b, 12)):
        for start in range(l + 1 - (w // 2) * (row % 2), r, w):
            x, x1 = max(l + 1, start), min(r - 1, start + w - 2)
            y1 = min(b - 1, y + 10)
            if x1 <= x + 1 or y1 <= y:
                continue
            k = a.r.choice([4, 5, 5, 5, 6])
            a.box(x, y, x1, y1, metal[k])
            a.line(x, y, x1, y, metal[k + 1])
            a.line(x, y, x, y1, metal[k + 1])
            a.line(x1, y + 1, x1, y1, metal[k - 1])
            a.line(x + 1, y1, x1, y1, metal[k - 1])
            if x1 - x > 5 and y1 - y > 5:
                for xx, yy in ((x + 2, y + 2), (x1 - 2, y1 - 3)):
                    a.dot(xx, yy, metal[2])
                    a.dot(xx, yy + 1, metal[7])
                if a.r.randrange(2):
                    xx = a.r.randint(x + 3, x1 - 3)
                    a.line(xx, y + 3, xx - 2, y + 6, metal[k - 1])
                    a.dot(xx - 1, y + 6, metal[k + 1])


def porthole(a, x, y, r=12):
    for size, k in ((r + 2, 0), (r + 1, 5), (r, 6), (r - 2, 2), (r - 3, 0)):
        a.d.ellipse((x - size, y - size, x + size, y + size), BRASS[k])
    r -= 4
    a.d.ellipse((x - r, y - r, x + r, y + r), LAPIS[4])
    a.d.arc((x - r + 1, y - r + 1, x + r - 1, y + r - 1), 0, 170, fill=LAPIS[6], width=2)
    for dx in (-5, -2):
        a.line(x + dx, y + 1, x + dx + 5, y - 4, SEA[6], 2)
    for i in (-1, 1):
        for j in (-1, 1):
            a.dot(x + i * (r - 1), y + j * (r - 1), BRASS[2])


def bow():
    # The weathered plating of the ship still projects through the porch.
    a = Joiner(250, 223, 18)
    a.stonework(8, 183, 240, 218, STONE)
    a.beam(7, 143, 104, 196, OAK, 3)
    for x in (9, 54, 87):
        a.beam(x, 146, x + 8, 215, OAK, 4, True)
    a.box(18, 164, 87, 204, OAK[1])
    a.rack(22, 174, 5, 3)
    a.beam(9, 205, 91, 213, OAK, 4)
    a.deck(75, 241, 189, 175, 19, False)
    # The nose curves in broad, stepped sections. Keep it clear of the stairs.
    hull(a, 2, 72, 138, 162)
    for y in range(72, 163):
        inset = max(0, (107 - y) * 2 - 8) + max(0, 115 - y) // 2 + max(0, y - 142)
        a.line(1, y, inset, y, (0, 0, 0, 0))
        a.dot(inset + 1, y, IRON[1])
        a.dot(inset + 2, y, IRON[7])
    for x in range(14, 83):
        t = max(80, 112 - (x - 14) * 2 // 5)
        a.line(x, t, x, t + 17, IRON[2])
        a.line(x, t, x, t + 1, IRON[8])
        a.line(x, t + 3, x, t + 15, LAPIS[3])
        a.line(x, t + 10, x, t + 15, LAPIS[5])
        if (x + 2) % 21 <= 3:
            a.line(x, t + 2, x, t + 16, IRON[5])
        elif x % 13 <= 1:
            a.line(x, t + 8, x, t + 13, LAPIS[7])
    a.beam(12, 133, 86, 138, PETROL, 5, True)
    porthole(a, 56, 134, 13)
    a.louvers(26, 140, 14, 3)
    a.gable(76, 246, 4, 61, 62, 190, PETROL, JUNIPER, OAK, cap=12, stack=(205, 10, 18, 24))
    a.window(161, 88, 25, 25, None, OAK, GLOW)
    a.window(119, 139, 26, 25, OAK, OAK, GLOW)
    a.window(212, 141, 20, 24, None, OAK)
    a.beam(85, 185, 237, 189, OAK, 4, True)
    a.door(175, 188, CEDAR)
    a.lamp(151, 151)
    net(a, 12, 80, 165, 9)
    barrel(a, 224, 207)
    a.boxgarden(116, 194, CEDAR)
    # Ring buoy beside the fishing nets.
    for rad, c in ((12, OAK[1]), (11, CEDAR[4]), (9, CEDAR[6]), (8, OAK[1])):
        a.d.ellipse((81 - rad, 164 - rad, 81 + rad, 164 + rad), outline=c, width=2)
    for deg in (0, 90, 180, 270):
        a.d.arc((70, 153, 92, 175), deg - 11, deg + 11, CHALK[7], width=3)
    return a.im


def collector(a, l, t, w, h):
    # Dark glass and faded insulation strips on the original sun collectors.
    a.beam(l - 3, t - 3, l + w + 3, t + h + 4, IRON, 5, True)
    a.box(l, t, l + w, t + h, LAPIS[2], INK[0])
    for y in range(t + 1, t + h - 2, 9):
        for x in range(l + 1, l + w - 2, 11):
            r = min(l + w - 1, x + 9)
            b = min(t + h - 1, y + 7)
            a.box(x, y, r, b, LAPIS[3])
            a.line(x, y, r, y, LAPIS[5])
            a.line(x, y, x, b, LAPIS[4])
            if (x + y) // 11 % 3 == 1:
                a.line(x + 1, b, r - 1, y + 1, LAPIS[4])


def ilvessa():
    # A seam of the landing module survives on each side of the timber porch.
    a = Joiner(220, 190, 320)
    a.stonework(7, 130, 212, 179, STONE)
    hull(a, 6, 43, 213, 152)
    for y in range(43, 153):
        cut = max(0, 64 - y) + max(0, y - 125) // 2
        for l, r in ((6, 5 + cut), (214 - cut, 213)):
            a.box(l, y, r, y, (0, 0, 0, 0))
        a.dot(6 + cut, y, IRON[1])
        a.dot(213 - cut, y, IRON[1])
    a.slope(6, 50, 213, 103, PETROL, IRON, metal=True, course=16)
    a.deck(13, 207, 155, 110, 20, False)
    for x in (11, 46, 167, 201):
        a.beam(x, 104, x + 7, 154, OAK, 4, True)
    for x in (33, 186):
        porthole(a, x, 131, 11)
    a.gable(45, 175, 4, 52, 43, 155, LAPIS, SEA, INK, cap=17)
    a.pitch_beams(110, 99, 48, 26, INK)
    a.window(110, 69, 18, 19, None, INK, GLOW)
    a.window(71, 118, 24, 23, None, INK, GLOW)
    a.window(149, 118, 24, 23, None, INK, GLOW)
    a.door(110, 154, PETROL, INK)
    for x in (87, 133):
        a.lamp(x, 124)
    for x in (10, 165):
        collector(a, x, 60, 44, 27)
    bunting(a, 15, 91, 105, 7)
    bunting(a, 128, 204, 105, 7)
    a.boxgarden(42, 162, CEDAR)
    a.boxgarden(177, 162, BRASS)
    return a.im


def awning(a, l, r, t, cloth, interval=9):
    for x in range(l, r + 1):
        i = x - l
        stripe = i // interval
        d = i % interval
        edge = min(interval - 1 - d, d)
        col = cloth[stripe % len(cloth)]
        a.line(x, t, x, t + 16, col[6])
        a.line(x, t + 1, x, t + 2, col[7])
        a.line(x, t + 11, x, t + 13, col[5])
        a.line(x, t + 14, x, t + 15, col[7])
        if not edge:
            a.line(x, t + 2, x, t + 14, col[5])
        a.line(x, t + 16, x, t + 18 + edge, col[4])
        a.dot(x, t + 19 + edge, col[1])
        if i % 17 == 1:
            a.line(x, t + 6, x, t + 10, col[5])
    a.beam(l, t - 3, r, t + 1, OAK, 4, True)


def corvin():
    a = Joiner(150, 221, 283)
    a.stonework(9, 175, 141, 218, SAND)
    a.siding(11, 136, 137, 201, OAK, 7)
    a.gable(3, 146, 4, 65, 55, 142, LAPIS, OAK, OAK, cap=12, stack=(24, 11, 16, 30))
    a.window(74, 86, 26, 24, CEDAR, OAK, GLOW)
    a.box(14, 136, 136, 189, OAK[1])
    for x in (26, 61, 98):
        a.beam(x, 141, x + 7, 185, OAK, 3, True)
    for x in (21, 127):
        a.lamp(x, 157)
    a.window(51, 146, 21, 24, None, OAK, GLOW)
    a.window(100, 146, 21, 24, None, OAK, GLOW)
    for x in (6, 136):
        a.beam(x, 126, x + 7, 214, OAK, 4, True)
        a.brace(x + 4, 162, x + (20 if x < 22 else -12), 146)
    a.siding(9, 186, 139, 210, OAK, 7)
    a.beam(6, 182, 144, 189, PINE, 5, True)
    a.beam(8, 205, 142, 212, OAK, 3, True)
    awning(a, 3, 146, 120, (CEDAR, CHALK), 12)
    a.herbpot(32, 182, CEDAR)
    a.herbpot(108, 182, BRASS)
    pennant(a, 109, 190, 17, 26, PLUM)
    for x, t, k in [(52, 165, JUNIPER), (61, 172, SEA), (88, 168, PLUM)]:
        a.box(x - 3, t + 3, x + 4, 181, k[4], k[0])
        a.box(x - 1, t - 2, x + 2, t + 4, k[3], k[1])
        a.box(x - 2, t - 2, x + 3, t, k[6], k[2])
        a.line(x - 1, t + 5, x - 1, t + 8, k[7])
    a.lamp(75, 169)
    return a.im


def saw():
    a = Joiner(186, 140, 224)
    a.stonework(5, 123, 180, 138)
    a.siding(7, 64, 178, 127, OAK, 9)
    a.box(9, 70, 177, 125, OAK[1])
    a.rack(12, 87, 4, 4)
    a.rack(130, 95, 4, 3)
    a.rack(105, 108, 2, 2)
    for x in (7, 54, 120, 173):
        a.beam(x, 57, x + 7, 127, OAK, 4, True)
        a.brace(x + 3, 87, x + (20 if x < 90 else -15), 65)
    a.slope(3, 12, 182, 62, MOSS)
    a.beam(36, 5, 147, 12, OAK, 5, True)
    a.beam(54, 11, 129, 16, OAK, 3)
    a.lamp(34, 76)
    # The workshop band runs around two iron spindles behind the cutting bench.
    a.beam(61, 75, 71, 124, IRON, 3)
    a.beam(62, 78, 91, 84, IRON, 4)
    for y in (83, 116):
        a.d.ellipse((80, y - 9, 98, y + 9), IRON[3], IRON[0])
        a.d.ellipse((82, y - 7, 96, y + 7), IRON[6], IRON[1])
        a.d.ellipse((86, y - 3, 92, y + 3), BRASS[4], BRASS[1])
    for x in (80, 98):
        a.line(x, 83, x, 116, IRON[6], 2)
        a.line(x + 1, 83, x + 1, 116, IRON[1])
    for x in (58, 107):
        for d in (-6, 6):
            a.brace(x, 110, x + d, 135)
    a.beam(47, 107, 117, 114, OAK, 5, True)
    a.beam(67, 103, 124, 107, PINE, 6)
    a.beam(72, 99, 126, 103, PINE, 5)
    return a.im


def hall():
    # Two wings and a bell chamber under a short copper cap.
    a = Joiner(240, 223, 141)
    a.stonework(8, 151, 232, 213)
    a.siding(8, 112, 232, 184, CHALK, 7)
    a.slope(3, 66, 236, 125, LAPIS, INK)
    for x in (7, 60, 173, 226):
        a.beam(x, 127, x + 6, 187, OAK, 4, True)
    a.deck(7, 232, 187, 120, 21, False)
    for x in (38, 201):
        a.window(x, 143, 29, 27, LAPIS, OAK, GLOW)
    a.gable(56, 184, 17, 59, 50, 187, LAPIS, CHALK, OAK)
    a.pitch_beams(120, 125, 49, 26, OAK)
    a.d.ellipse((109, 97, 131, 119), BRASS[5], BRASS[1], width=2)
    a.d.ellipse((112, 100, 128, 116), BRASS[7], BRASS[3])
    for i in (-6, 0, 6):
        a.dot(120 + i, 108, BRASS[0])
        a.dot(120, 108 + i, BRASS[0])
    a.line(120, 108, 120, 102, INK[2], 2)
    a.line(120, 108, 124, 110, INK[2], 2)
    a.door(120, 187, CEDAR)
    for i in (-1, 1):
        x = 120 + i * 36
        a.window(x, 146, 19, 26, None, OAK)
        a.lamp(120 + i * 21, 150)
        a.boxgarden(120 + i * 84, 188, PLUM)
    bunting(a, 10, 88, 127, 7)
    bunting(a, 152, 230, 127, 7)
    # Separate back plane above a pair of timber posts.
    a.box(104, 29, 136, 59, OAK[1])
    for x in (103, 132):
        a.beam(x, 28, x + 5, 61, OAK, 4)
    a.beam(100, 55, 140, 61, OAK, 4, True)
    a.gable(99, 141, 2, 14, 15, 35, PETROL, OAK, OAK)
    a.poly(
        [(110, 51), (114, 46), (115, 39), (118, 35), (122, 35), (125, 38), (126, 46), (130, 51)],
        BRASS[4],
        BRASS[1],
    )
    a.line(116, 45, 118, 38, BRASS[7], 2)
    a.beam(110, 49, 130, 53, BRASS, 5)
    return a.im


def store():
    a = Joiner(168, 207, 586)
    a.stonework(7, 149, 161, 202, SAND)
    a.gable(3, 164, 5, 58, 54, 187, MOSS, OAK, OAK, cap=14)
    # Upper hay door with the lifting beam in the gable.
    a.siding(66, 78, 102, 115, PINE, 7)
    a.beam(63, 79, 105, 84, OAK, 4, True)
    a.beam(63, 110, 105, 116, OAK, 4)
    a.brace(68, 108, 101, 87)
    a.beam(79, 71, 89, 80, OAK, 3, True)
    a.d.ellipse((80, 76, 88, 84), IRON[5], IRON[1])
    a.line(84, 83, 84, 98, SAND[1], 2)
    a.line(83, 83, 83, 97, SAND[6])
    a.d.arc((79, 94, 85, 101), 330, 550, IRON[1], width=2)
    a.beam(9, 185, 157, 192, OAK, 4, True)
    wide_doors(a, 84, 187, CEDAR)
    for x in (31, 135):
        a.louvers(x, 135, 25, 4)
    a.beam(47, 187, 121, 193, OAK, 4)
    a.beam(42, 193, 126, 200, OAK, 5)
    barrel(a, 145, 196)
    a.sack(31, 184)
    a.sack(17, 196)
    a.sack(39, 199)
    a.lamp(123, 156)
    return a.im


def smoke():
    a = Joiner(144, 207, 731)
    a.stonework(9, 102, 135, 199, STONE, tall=7, length=15)
    a.gable(4, 139, 16, 49, 54, 143, PITCH, OAK, INK, cap=9, stack=(92, 3, 23, 34))
    a.louvers(71, 90, 34, 5)
    a.stonework(11, 129, 132, 193, SAND, 7, 14)
    a.beam(6, 119, 137, 127, INK, 5, True)
    a.window(33, 138, 18, 22, None, INK, GLOW)
    a.window(110, 138, 18, 22, None, INK, GLOW)
    a.door(71, 189, OAK, INK)
    a.beam(45, 193, 97, 198, INK, 4)
    a.beam(42, 198, 101, 204, INK, 5)
    a.rack(9, 177, 3, 2)
    # A weatherboard for the last of the day's catch.
    for x in (99, 135):
        a.beam(x, 151, x + 4, 202, OAK, 4)
    a.beam(94, 151, 141, 156, OAK, 4)
    for x, h in ((106, 2), (116, 0), (125, 3), (134, 1)):
        y = 161 + h
        a.line(x, 154, x, y, SAND[2])
        a.poly(
            [
                (x - 3, y),
                (x + 3, y),
                (x + 1, y + 5),
                (x + 3, y + 11),
                (x + 1, y + 17),
                (x, y + 18),
                (x - 3, y + 12),
                (x - 2, y + 7),
                (x - 1, y + 5),
            ],
            SEA[4],
            SEA[1],
        )
        a.line(x - 1, y + 9, x - 1, y + 13, SEA[6])
        a.dot(x + 1, y + 14, SEA[1])
    return a.im


def hens():
    a = Joiner(84, 72, 86)
    a.stonework(5, 51, 78, 68, SAND)
    a.siding(6, 23, 78, 61, PINE, 6)
    a.slope(2, 7, 81, 34, CLAY, course=7)
    a.box(14, 39, 32, 60, OAK[2], OAK[0])
    a.box(17, 42, 29, 60, INK[1])
    a.beam(12, 39, 34, 43, OAK, 4)
    a.window(59, 39, 16, 13, None, OAK, GLOW)
    for i in range(3):
        a.beam(14 - i, 58 + i * 4, 32 + i, 62 + i * 4, OAK, 5)
    a.louvers(43, 42, 9, 2)
    return a.im


def shed():
    a = Joiner(84, 72, 145)
    a.stonework(6, 54, 77, 69)
    a.siding(8, 21, 76, 65, JUNIPER, 7)
    a.slope(3, 6, 80, 32, MOSS, course=7)
    a.siding(36, 36, 59, 65, OAK, 6)
    a.brace(40, 61, 55, 40)
    a.beam(34, 34, 61, 38, OAK, 3)
    a.beam(35, 63, 60, 67, OAK, 4)
    a.louvers(21, 40, 14, 2)
    a.herbpot(69, 64, CEDAR)
    return a.im


def mailbox(a, x, b):
    a.beam(x - 2, b - 23, x + 3, b, OAK, 4, True)
    a.beam(x - 8, b - 25, x + 8, b - 14, PETROL, 5)
    a.beam(x - 9, b - 26, x + 9, b - 23, PETROL, 6)
    a.line(x - 5, b - 20, x + 3, b - 20, INK[1], 2)
    a.line(x + 7, b - 18, x + 7, b - 31, CEDAR[2], 2)
    a.box(x + 7, b - 32, x + 12, b - 29, CEDAR[6], CEDAR[2])


def cott_w():
    a = Joiner(168, 223, 266)
    a.stonework(12, 168, 156, 218)
    a.deck(9, 159, 188, 84, 20, False)
    a.gable(4, 163, 4, 61, 62, 188, PETROL, CHALK, OAK, cap=18, stack=(21, 10, 16, 27))
    for x in (66, 102):
        a.window(x, 86, 25, 26, None, OAK, SEA)
    for x in (39, 128):
        a.window(x, 138, 22, 25, FIR, OAK, GLOW)
        a.boxgarden(x, 189, CEDAR)
    a.door(84, 187, JUNIPER)
    a.lamp(63, 145)
    mailbox(a, 143, 217)
    return a.im


def cott_e():
    # The roof over the laundry leans against the taller return.
    a = Joiner(168, 207, 267)
    a.stonework(9, 151, 159, 198, SAND)
    a.siding(9, 101, 65, 169, JUNIPER)
    a.slope(3, 67, 67, 120, CLAY)
    a.beam(8, 123, 14, 176, OAK, 4, True)
    a.window(30, 131, 18, 22, None, OAK)
    a.deck(8, 158, 174, 90, 18, False)
    a.gable(46, 164, 5, 60, 48, 173, CLAY, JUNIPER, OAK, cap=8, stack=(130, 9, 17, 29))
    a.window(105, 83, 20, 20, None, OAK, GLOW)
    a.door(90, 172, CEDAR)
    a.window(132, 123, 18, 25, OAK, OAK)
    a.lamp(64, 132)
    a.herbpot(126, 183)
    a.herbpot(144, 190, CEDAR)
    mailbox(a, 23, 201)
    return a.im


def cott_l():
    a = Joiner(168, 223, 215)
    a.stonework(10, 157, 156, 215)
    a.deck(8, 158, 187, 84, 21, False)
    a.gable(4, 163, 5, 67, 52, 187, PITCH, SEA, INK, stack=(106, 9, 16, 31))
    a.pitch_beams(84, 124, 58, 27, INK)
    a.window(84, 93, 19, 21, None, INK, GLOW)
    a.door(84, 186, PETROL, INK)
    for x in (40, 127):
        a.window(x, 137, 23, 28, PLUM, INK)
        a.herbpot(x, 196, PLUM)
    a.lamp(64, 145)
    mailbox(a, 143, 216)
    return a.im


def build():
    """Pack the painted village at the same feet as the placement table.
    Keep the original radio mast and its beacon unchanged. Farm sprites
    are placed directly in sec_spring as they don't occur in the village.
    """
    import settlers

    sprites = (
        bow,
        corvin,
        ilvessa,
        garo,
        wren,
        okko,
        saw,
        hall,
        store,
        hens,
        smoke,
        cott_w,
        cott_e,
        cott_l,
        shed,
    )
    assert [make.__name__ for make in sprites] + ['mast'] == list(settlers.HOUSES)
    sheet = Image.new('RGBA', (1056, 896))
    for i, name in enumerate(settlers.HOUSES):
        art = settlers.house('mast') if name == 'mast' else sprites[i]()
        assert art.size == settlers.HOUSES[name], name
        row, col = divmod(i, 4)
        sheet.alpha_composite(art, (col * 264 + 132 - art.width // 2, (row + 1) * 224 - art.height))
    sheet.save(HERE / 'homesteads.png', optimize=True)


if __name__ == '__main__':
    build()
