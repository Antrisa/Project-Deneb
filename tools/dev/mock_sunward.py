"""The sunward dungeon (9 Dec 2026): layout mock-ups for the random map pack, and an overview of the run.
Proposal pictures only (docs: echo-landing-sunward-dungeon). Straight and 45-degree edges only; no circles, even for
markers. Run: python3 tools/dev/mock_sunward.py <out dir>"""
from PIL import Image, ImageDraw, ImageFont
import os, random, sys

OUT = sys.argv[1] if len(sys.argv) > 1 else "mock"
os.makedirs(OUT, exist_ok=True)
FB = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
FR = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
F, FS, FT, FX = ImageFont.truetype(FB, 15), ImageFont.truetype(FR, 12), ImageFont.truetype(FB, 24), ImageFont.truetype(FB, 12)
BG = (24, 22, 30)
INK = (236, 232, 224)
W, H, S = 50, 36, 7          # a leg is about 50 x 36 tiles; 7 px a tile in the mock

BANDS = {
    "flats": dict(name="The Glass Flats", legs="legs 1-10", floor=(236, 231, 216), patch=(228, 176, 116),
                  solid=(168, 80, 56), edge=(92, 40, 32), off=(132, 66, 48)),
    "canyons": dict(name="The Sunscar Canyons", legs="legs 11-20", floor=(206, 116, 72), patch=(186, 96, 62),
                    solid=(112, 48, 40), edge=(60, 24, 22), off=(112, 48, 40)),
    "anchor": dict(name="The Anchor", legs="legs 21-25", floor=(188, 174, 212), patch=(170, 156, 198),
                   solid=(56, 46, 78), edge=(26, 20, 40), off=(56, 46, 78)),
}
SHADE = (60, 70, 150, 90)
CACHE, VEIN, ROCK, MOB, IN_, VENT, POOL, PILLAR, GOLD = ((120, 226, 236), (250, 206, 64), (134, 84, 60), (220, 40, 60),
                                                        (90, 220, 110), (255, 120, 30), (255, 176, 40), (130, 236, 246),
                                                        (240, 196, 80))


def octo(x0, y0, x1, y1, c=3):
    c = min(c, (x1 - x0) / 2, (y1 - y0) / 2)
    return [(x0 + c, y0), (x1 - c, y0), (x1, y0 + c), (x1, y1 - c), (x1 - c, y1), (x0 + c, y1), (x0, y1 - c), (x0, y0 + c)]


def para(x0, y0, length, width, down=True):
    """A ridge running at 45 degrees: from (x0, y0), `length` tiles along the diagonal, `width` tiles across."""
    dy = 1 if down else -1
    return [(x0, y0), (x0 + width, y0), (x0 + width + length, y0 + dy * length), (x0 + length, y0 + dy * length)]


class Leg:
    """One layout: walkable floor polygons, solid polygons on top, shade, hazards, and scattered markers."""
    def __init__(self, band, title, note):
        self.b = BANDS[band]
        self.title, self.note = title, note
        self.floor, self.solid, self.shade, self.hazard, self.pillars, self.lines = [], [], [], [], [], []
        self.ops = []                # optional: ("floor" | "solid", polygon) in order, instead of floor then solid
        self.entry = (3, 18)

    def order(self):
        return self.ops or [("floor", p) for p in self.floor] + [("solid", p) for p in self.solid]

    def mask(self):
        im = Image.new("L", (W, H), 0)
        d = ImageDraw.Draw(im)
        for kind, p in self.order():
            d.polygon(p, fill=255 if kind == "floor" else 0)
        for p in self.hazard + self.pillars:
            d.polygon(p, fill=0)
        return im.load()

    def draw(self, seed):
        b = self.b
        im = Image.new("RGBA", (W * S, H * S), b["off"] + (255,))
        d = ImageDraw.Draw(im)
        P = lambda pts: [(x * S, y * S) for x, y in pts]
        for kind, p in self.order():
            d.polygon(P(p), fill=b["floor"] if kind == "floor" else b["solid"], outline=b["edge"], width=2)
        rnd = random.Random(seed)
        for _ in range(9):                                     # scorched or worn patches in the floor
            x, y = rnd.randint(4, W - 8), rnd.randint(4, H - 7)
            m = self.mask()
            if m[x, y] and m[min(x + 3, W - 1), min(y + 2, H - 1)]:
                d.polygon(P(octo(x, y, x + rnd.randint(3, 6), y + rnd.randint(2, 4), 1)), fill=b["patch"])
        for p in self.hazard:
            d.polygon(P(p), fill=POOL, outline=VENT, width=2)
        if not self.ops:
            for p in self.solid:
                d.polygon(P(p), fill=b["solid"], outline=b["edge"], width=2)
        for a, c in self.lines:
            d.line(P([a, c]), fill=GOLD, width=3)
        for p in self.pillars:
            d.polygon(P(p), fill=PILLAR, outline=(40, 90, 110), width=2)
        sh = Image.new("RGBA", im.size, (0, 0, 0, 0))
        sd = ImageDraw.Draw(sh)
        for p in self.shade:
            sd.polygon(P(p), fill=SHADE)
        im.alpha_composite(sh)
        m = self.mask()
        free = [(x, y) for x in range(1, W - 1) for y in range(1, H - 1)
                if m[x, y] and m[x - 1, y] and m[x + 1, y] and m[x, y - 1] and m[x, y + 1]
                and abs(x - self.entry[0]) + abs(y - self.entry[1]) > 5]
        rnd.shuffle(free)
        taken = []

        def pick(gap):
            for t in free:
                if all(abs(t[0] - u[0]) + abs(t[1] - u[1]) >= gap for u in taken):
                    taken.append(t)
                    return t
            return None
        for _ in range(26):                                    # sun-rocks: one hides the way on
            t = pick(2)
            if t:
                d.rectangle((t[0] * S - 3, t[1] * S - 3, t[0] * S + 3, t[1] * S + 3), fill=ROCK, outline=(60, 34, 24))
        for _ in range(6):                                     # ore veins
            t = pick(3)
            if t:
                d.rectangle((t[0] * S - 3, t[1] * S - 3, t[0] * S + 3, t[1] * S + 3), fill=VEIN, outline=(120, 90, 10))
        for _ in range(3 if self.b is BANDS["flats"] else 4):  # crystal caches
            t = pick(6)
            if t:
                x, y = t[0] * S, t[1] * S
                d.polygon([(x, y - 7), (x + 6, y), (x, y + 7), (x - 6, y)], fill=CACHE, outline=(20, 80, 100))
        for _ in range(6 if self.b is BANDS["flats"] else 7):  # creatures
            t = pick(5)
            if t:
                x, y = t[0] * S, t[1] * S
                d.polygon([(x, y - 5), (x + 5, y), (x, y + 5), (x - 5, y)], fill=MOB, outline=(80, 0, 10))
        x, y = self.entry[0] * S, self.entry[1] * S
        d.rectangle((x - 6, y - 6, x + 6, y + 6), fill=IN_, outline=(10, 70, 20), width=2)
        return im


# ---------------------------------------------------------------- the layouts
def flats_open():
    L = Leg("flats", "F1  Open flats", "wide open glass; shade only in the lee of the rock islands")
    L.floor = [octo(1, 1, W - 1, H - 1, 6)]
    for x, y, w, h in ((12, 6, 5, 4), (24, 12, 7, 5), (36, 5, 5, 4), (17, 22, 6, 5), (32, 24, 8, 5), (42, 16, 4, 5), (7, 27, 4, 3)):
        L.solid.append(octo(x, y, x + w, y + h, 1.5))
        L.shade.append(octo(x + w, y + 1, x + w + 3, y + h, 1))
    return L


def flats_ridges():
    L = Leg("flats", "F2  Ridges", "long sun-rock ridges at 45 degrees make lanes; gaps to cross between them")
    L.floor = [octo(1, 1, W - 1, H - 1, 4)]
    L.solid = [para(8, 2, 12, 2), para(19, 4, 8, 2), para(22, 18, 11, 2), para(31, 3, 13, 2), para(8, 20, 9, 2),
               para(38, 20, 8, 2)]
    L.shade = [para(10, 2, 12, 2), para(21, 4, 8, 2), para(24, 18, 11, 2), para(33, 3, 13, 2), para(10, 20, 9, 2)]
    return L


def flats_pan():
    L = Leg("flats", "F3  The pan", "a molten-glass pan in the middle (hazard); the way round is in the open")
    L.floor = [octo(1, 1, W - 1, H - 1, 7)]
    L.hazard = [octo(16, 10, 34, 26, 5)]
    L.solid = [octo(4, 3, 9, 7, 1.5), octo(40, 4, 46, 8, 1.5), octo(5, 28, 10, 32, 1.5), octo(39, 27, 45, 32, 1.5),
               octo(24, 3, 28, 6, 1)]
    L.shade = [octo(9, 4, 12, 7, 1), octo(46, 5, 48, 8, 0.5), octo(10, 29, 13, 32, 1), octo(28, 4, 30, 6, 0.5)]
    return L


def canyon_gorge():
    L = Leg("canyons", "C1  The gorge", "one long zig-zag canyon with side pockets; the walls throw shade")
    L.floor = [[(1, 14), (12, 14), (20, 6), (30, 6), (38, 14), (49, 14), (49, 23), (36, 23), (28, 15), (22, 15),
                (14, 23), (1, 23)],
               octo(20, 13, 30, 30, 3), octo(39, 3, 47, 16, 2), octo(4, 20, 12, 33, 2)]
    L.shade = [[(12, 14), (20, 6), (22, 6), (14, 14)], [(30, 6), (38, 14), (40, 14), (32, 6)],
               [(1, 14), (12, 14), (12, 16), (1, 16)]]
    L.entry = (3, 18)
    return L


def canyon_mesas():
    L = Leg("canyons", "C2  Mesas", "big mesas leave narrow passes; rock arches give shade")
    L.floor = [octo(1, 1, W - 1, H - 1, 5)]
    L.solid = [octo(7, 3, 19, 14, 3), octo(24, 2, 34, 10, 3), octo(37, 8, 47, 20, 3), octo(9, 19, 22, 31, 3),
               octo(27, 15, 35, 26, 3), octo(38, 25, 46, 33, 2)]
    L.shade = [octo(19, 5, 24, 9, 1), octo(34, 10, 37, 15, 0.5), octo(22, 20, 27, 25, 1), octo(35, 21, 38, 26, 0.5)]
    return L


def canyon_vents():
    L = Leg("canyons", "C3  Cinder bowl", "a sunken bowl full of cinder vents that flare (hazard); ledges round it")
    L.floor = [octo(1, 1, W - 1, H - 1, 8)]
    L.solid = [[(1, 12), (8, 12), (14, 6), (14, 1), (1, 1)], [(49, 24), (42, 24), (36, 30), (36, 35), (49, 35)],
               octo(22, 14, 28, 20, 2)]
    for x, y in ((12, 22), (18, 10), (33, 9), (39, 17), (20, 28), (30, 25), (8, 17), (44, 11)):
        L.hazard.append(octo(x, y, x + 2, y + 2, 0.5))
    L.shade = [[(8, 12), (14, 6), (16, 6), (10, 12)], octo(28, 15, 31, 20, 1)]
    return L


def anchor_lenses():
    L = Leg("anchor", "A1  Hall of lenses", "a great octagonal hall, crystal pillars in a ring; alcoves off it. Indoors: all shade")
    L.floor = [octo(8, 3, 42, 33, 9), octo(1, 14, 9, 22, 1), octo(41, 8, 49, 16, 1), octo(41, 21, 49, 29, 1),
               octo(20, 1, 30, 4, 1)]
    for x, y in ((24, 8), (33, 11), (36, 17), (33, 23), (24, 26), (15, 23), (12, 17), (15, 11)):
        L.pillars.append(octo(x - 1, y - 1, x + 1, y + 1, 0.5))
    L.lines = [((16, 18), (34, 18)), ((25, 9), (25, 27))]
    L.entry = (3, 18)
    return L


def anchor_rings():
    L = Leg("anchor", "A2  Conduit rings", "two rings of corridor round a sealed core; cross-halls link them")
    L.ops = [("floor", octo(4, 2, 46, 34, 9)), ("solid", octo(10, 8, 40, 28, 7)), ("floor", octo(14, 12, 36, 24, 5)),
             ("solid", octo(19, 15, 31, 21, 3)), ("floor", octo(23, 7, 27, 13, 0.5)), ("floor", octo(23, 23, 27, 29, 0.5)),
             ("floor", octo(9, 16, 15, 20, 0.5)), ("floor", octo(35, 16, 41, 20, 0.5)), ("floor", octo(1, 15, 5, 21, 1))]
    L.lines = [((6, 18), (12, 18)), ((38, 18), (44, 18))]
    L.entry = (2, 18)
    return L


def anchor_galleries():
    L = Leg("anchor", "A3  Galleries", "a chain of rooms joined by short halls; each room a separate fight")
    rooms = [(2, 13, 11, 23), (14, 3, 25, 14), (14, 22, 25, 33), (28, 12, 38, 24), (40, 3, 49, 13), (40, 23, 49, 33)]
    L.floor = [octo(*r, 2) for r in rooms]
    L.floor += [octo(10, 16, 15, 20, 0), octo(18, 13, 21, 23, 0), octo(24, 16, 29, 20, 0), octo(37, 9, 41, 13, 0),
                octo(37, 23, 41, 27, 0), octo(43, 12, 46, 24, 0)]
    for x, y in ((19, 8), (19, 27), (33, 18), (44, 8), (44, 28)):
        L.pillars.append(octo(x - 1, y - 1, x + 1, y + 1, 0.5))
    L.entry = (4, 18)
    return L


LAYOUTS = [flats_open(), flats_ridges(), flats_pan(), canyon_gorge(), canyon_mesas(), canyon_vents(),
           anchor_lenses(), anchor_rings(), anchor_galleries()]


def sheet():
    tw, th = W * S, H * S
    pad, head, cap = 18, 86, 58
    im = Image.new("RGB", (pad + 3 * (tw + pad), head + 3 * (th + cap + 30) + 120), BG)
    d = ImageDraw.Draw(im)
    d.text((pad, 14), "The sunward dungeon: layouts for the random map pack (proposal)", fill=(255, 214, 130), font=FT)
    d.text((pad, 50), "Each leg picks one of its band's layouts (each also mirrored) and scatters rocks, ore, caches and "
                      "creatures over it. About 50 x 36 tiles each.", fill=INK, font=FS)
    for i, L in enumerate(LAYOUTS):
        r, c = divmod(i, 3)
        x = pad + c * (tw + pad)
        y = head + r * (th + cap + 30)
        if c == 0:
            d.text((x, y - 4), "%s   (%s)" % (L.b["name"], L.b["legs"]), fill=(255, 214, 130), font=F)
        y += 20
        im.paste(L.draw(1000 + i).convert("RGB"), (x, y))
        d.text((x, y + th + 4), L.title, fill=INK, font=F)
        words, line, yy = L.note.split(), "", y + th + 22
        for wd in words:
            if d.textlength(line + " " + wd, font=FS) > tw and line:
                d.text((x, yy), line, fill=(200, 196, 190), font=FS)
                line, yy = wd, yy + 15
            else:
                line = (line + " " + wd).strip()
        d.text((x, yy), line, fill=(200, 196, 190), font=FS)
    # legend
    y = im.height - 100
    x = pad
    items = [("you come in", IN_, "sq"), ("sun-rock (one hides the way on)", ROCK, "sq"), ("ore vein", VEIN, "sq"),
             ("crystal cache", CACHE, "di"), ("creature", MOB, "di"), ("molten glass / cinder vent", POOL, "sq"),
             ("crystal pillar", PILLAR, "sq"), ("shade (cools you)", (96, 104, 170), "sq")]
    for i, (t, col, kind) in enumerate(items):
        xx = x + (i % 4) * 272
        yy = y + (i // 4) * 30
        if kind == "sq":
            d.rectangle((xx, yy, xx + 14, yy + 14), fill=col, outline=(20, 20, 20))
        else:
            d.polygon([(xx + 7, yy - 1), (xx + 15, yy + 7), (xx + 7, yy + 15), (xx - 1, yy + 7)], fill=col, outline=(20, 20, 20))
        d.text((xx + 22, yy), t, fill=INK, font=FS)
    d.text((x, y + 66), "Proposal pictures for Zachary to pick from; nothing is built. Straight and 45-degree edges only.",
           fill=(170, 166, 160), font=FS)
    im.save(os.path.join(OUT, "sunward_layouts.png"))


def overview():
    w, h = 1640, 580
    im = Image.new("RGB", (w, h), BG)
    d = ImageDraw.Draw(im)
    d.text((24, 14), "The sunward dungeon: the run (proposal, ending option C)", fill=(255, 214, 130), font=FT)
    d.text((24, 50), "West of the village, toward the sun. Each leg is a random map; the way on is under a sun-rock. "
                     "Camps every fifth leg; the gate can send you back to the deepest camp.", fill=INK, font=FS)
    x0, y0, cell = 210, 150, 44
    # the village edge and the camp
    d.polygon(octo(24, y0 - 10, 150, y0 + 110, 10), fill=(92, 120, 74), outline=(40, 60, 34), width=2)
    d.text((40, y0 + 10), "Everlight Falls", fill=INK, font=F)
    d.text((40, y0 + 32), "(east: the village)", fill=(220, 226, 210), font=FS)
    d.text((40, y0 + 62), "Sunward camp", fill=(255, 230, 160), font=F)
    d.text((40, y0 + 84), "the gate", fill=(220, 226, 210), font=FS)
    bands = [("flats", 1, 10), ("canyons", 11, 20), ("anchor", 21, 24)]
    for key, a, b in bands:
        B = BANDS[key]
        bx0 = x0 + (a - 1) * cell
        bx1 = x0 + b * cell
        d.polygon(octo(bx0, y0 - 10, bx1 - 4, y0 + 110, 8), fill=B["floor"], outline=B["edge"], width=2)
        d.text((bx0 + 10, y0 - 34), "%s  (%s)" % (B["name"], "legs %d-%d" % (a, b)), fill=(255, 214, 130), font=F)
        for n in range(a, b + 1):
            cx = x0 + (n - 1) * cell + cell // 2
            d.rectangle((cx - 15, y0 + 34, cx + 15, y0 + 64), fill=B["solid"], outline=B["edge"], width=2)
            tw_ = d.textlength(str(n), font=FX)
            d.text((cx - tw_ / 2, y0 + 41), str(n), fill=INK, font=FX)
            if n % 5 == 0 and n < 25:
                d.polygon([(cx, y0 + 4), (cx + 12, y0 + 26), (cx - 12, y0 + 26)], fill=(250, 240, 200), outline=(80, 60, 30))
                d.text((cx - 22, y0 + 116), "camp +", fill=INK, font=FX)
                d.text((cx - 20, y0 + 132), "cache", fill=INK, font=FX)
    # the heart
    hx = x0 + 24 * cell + 74
    d.polygon(octo(hx, y0 - 10, hx + 170, y0 + 110, 14), fill=(120, 60, 150), outline=(40, 10, 60), width=3)
    d.polygon([(hx + 85, y0 + 10), (hx + 115, y0 + 50), (hx + 85, y0 + 90), (hx + 55, y0 + 50)], fill=(255, 220, 120),
              outline=(120, 60, 0), width=2)
    d.text((hx + 12, y0 - 34), "The heart (leg 25)", fill=(255, 214, 130), font=F)
    d.text((hx + 8, y0 + 114), "the Anchor's keeper (boss)", fill=INK, font=FS)
    d.text((hx + 8, y0 + 130), "+ the story scene", fill=INK, font=FS)
    # endless below
    d.line([(hx + 85, y0 + 150), (hx + 85, y0 + 200)], fill=(255, 214, 130), width=4)
    d.polygon([(hx + 75, y0 + 196), (hx + 95, y0 + 196), (hx + 85, y0 + 212)], fill=(255, 214, 130))
    d.text((hx + 100, y0 + 168), "below: endless legs,", fill=INK, font=FS)
    d.text((hx + 100, y0 + 184), "harder each time (C)", fill=INK, font=FS)
    # heat bar
    hy = y0 + 176
    d.text((24, hy), "Heat in the open", fill=(255, 214, 130), font=F)
    for i in range(24 * cell):
        t = i / (24 * cell)
        col = (250, int(196 * (1 - t) + 40), int(70 * (1 - t) + 24))
        d.line([(x0 + i, hy + 4), (x0 + i, hy + 20)], fill=col)
    d.text((x0, hy + 26), "warm: the bar fills slowly", fill=INK, font=FS)
    d.text((x0 + 24 * cell - 190, hy + 26), "the sun overhead: fills fast", fill=INK, font=FS)
    # what each band holds
    rows = [
        ("Glass Flats", "glass beetle (armoured front), sun-skimmer (diving flier), mirage (near-invisible)",
         "gold, titanium, rare earths; solarite from leg 6; small crystal caches"),
        ("Sunscar Canyons", "cinder hound (charges), slag spitter (spits from range), ember swarm (fliers in a pack)",
         "titanium, cobalt-60, basalt; solarite; bigger caches; sun garnet"),
        ("The Anchor", "Precursor sentinel (slow, hits hard), lens drone (beam from range), shard mite (splits)",
         "solarite, Precursor crystal shards, dawn opal; Precursor caches with gear and relics"),
    ]
    ty = hy + 70
    d.text((24, ty), "Band", fill=(255, 214, 130), font=F)
    d.text((220, ty), "Creatures", fill=(255, 214, 130), font=F)
    d.text((900, ty), "Loot", fill=(255, 214, 130), font=F)
    for i, (a, b, c) in enumerate(rows):
        yy = ty + 30 + i * 34
        d.text((24, yy), a, fill=INK, font=F)
        d.text((220, yy + 2), b, fill=INK, font=FS)
        d.text((900, yy + 2), c, fill=INK, font=FS)
    d.text((24, h - 40), "Proposal for Zachary to pick from; nothing is built. Endings: A endless, B a real end at "
                         "leg 25, C both (shown).", fill=(170, 166, 160), font=FS)
    im.save(os.path.join(OUT, "sunward_overview.png"))


if __name__ == "__main__":
    sheet()
    overview()
    print("wrote", OUT)
