# Art for the space events that had nothing to show (30 Nov, Zachary: "space art"): the tumbling supply cache,
# the old navigation beacon, the Zaa'sh prayer buoy, the pirate market and the solar flare. Drawn small and
# doubled, like the battle hulls (art/ships/<id>/hull.png). Writes art/ships/events/<name>.png.
#   python3 tools/dev/event_art.py [out_dir]
import os, sys
from PIL import Image, ImageDraw

OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "..", "art", "ships", "events")


def C(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


class Pic:
    def __init__(self, w, h):
        self.im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)

    def r(self, x, y, w, h, c):
        if w > 0 and h > 0:
            self.d.rectangle([x, y, x + w - 1, y + h - 1], fill=C(c) if isinstance(c, str) else c)

    def p(self, x, y, c):
        if 0 <= x < self.im.width and 0 <= y < self.im.height:
            self.im.putpixel((x, y), C(c) if isinstance(c, str) else c)

    def poly(self, pts, c):
        self.d.polygon(pts, fill=C(c))

    def line(self, pts, c):
        self.d.line(pts, fill=C(c), width=1)

    def outline(self, c):
        # a one-pixel dark edge round everything drawn so far, like the hulls
        src = self.im.copy(); px = src.load(); W, H = src.size
        for y in range(H):
            for x in range(W):
                if px[x, y][3] == 0:
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        nx, ny = x + dx, y + dy
                        if 0 <= nx < W and 0 <= ny < H and px[nx, ny][3] > 0 and px[nx, ny][:3] != C(c)[:3]:
                            self.im.putpixel((x, y), C(c)); break

    def save(self, name):
        os.makedirs(OUT, exist_ok=True)
        self.im.resize((self.im.width * 2, self.im.height * 2), Image.NEAREST).save(os.path.join(OUT, name + ".png"))


# 3 x 5 letters for the market's sign
FONT = {"N": ["101", "111", "111", "111", "101"], "O": ["111", "101", "101", "101", "111"], "S": ["111", "100", "111", "001", "111"],
        "H": ["101", "101", "111", "101", "101"], "T": ["111", "010", "010", "010", "010"], "I": ["111", "010", "010", "010", "111"],
        "G": ["111", "100", "101", "101", "111"], "D": ["110", "101", "101", "101", "110"], "E": ["111", "100", "110", "100", "111"]}


def text(pic, x, y, s, c):
    for ch in s:
        if ch in FONT:
            for j, row in enumerate(FONT[ch]):
                for i, b in enumerate(row):
                    if b == "1":
                        pic.p(x + i, y + j, c)
        x += 4


def cache():
    # A Terran supply crate: white panels, the Navy's blue stripe and orange chevrons, bumpers on the corners,
    # its beacon lamp on top (main.gd blinks it) and scorch marks round a forced lock.
    P = Pic(76, 50)
    P.r(6, 10, 64, 32, "e6e8ec")            # body
    P.r(6, 10, 64, 4, "f6f7f9")             # lit top edge
    P.r(6, 36, 64, 6, "b9bec8")             # shaded underside
    for x in (22, 38, 54):                   # panel seams
        P.r(x, 12, 1, 28, "c3c7cf")
    P.r(6, 24, 64, 3, "3a6fd0"); P.r(6, 27, 64, 1, "2a4f9a")      # the stripe
    for i in range(2):                       # chevrons
        x = 26 + i * 6
        P.poly([(x, 15), (x + 3, 15), (x + 6, 19), (x + 3, 23), (x, 23), (x + 3, 19)], "f08a24")
    for (x, y) in ((4, 8), (64, 8), (4, 36), (64, 36)):            # bumpers
        P.r(x, y, 8, 8, "6c727e"); P.r(x + 1, y + 1, 6, 2, "8c929c")
    P.r(56, 16, 10, 16, "9aa0ab"); P.r(57, 17, 8, 14, "c9ccd4")    # the lock panel
    P.r(59, 21, 4, 5, "4a4f58"); P.r(60, 22, 2, 2, "e04040")
    for (x, y, w, h) in ((53, 14, 4, 3), (54, 30, 5, 3), (63, 13, 4, 2), (66, 29, 3, 4), (51, 21, 3, 4)):   # scorch
        P.r(x, y, w, h, "4a3a30")
    for (x, y) in ((52, 17), (55, 33), (65, 15), (68, 31), (50, 24)):
        P.p(x, y, "2a1f1a")
    P.r(34, 5, 8, 5, "6c727e"); P.r(35, 2, 6, 4, "e04040"); P.r(36, 2, 2, 1, "ff9a9a")   # beacon lamp
    P.r(10, 30, 9, 4, "9aa0ab"); text(P, 11, 31, "", "4a4f58")                           # a stencil plate
    P.outline("3c4048")
    P.save("cache")


def nav_beacon():
    # A pre-war Terran navigation beacon: a drum on a mast, two solar wings (one cracked), a dish, Navy paint
    # chipped to rust. The lamp at the top blinks in the game.
    P = Pic(84, 84)
    P.r(41, 6, 2, 70, "8c929c")              # mast
    P.r(40, 2, 4, 4, "6c727e"); P.r(41, 0, 2, 2, "ffd25a")          # lamp housing and lamp
    for side in (-1, 1):                     # solar wings
        x0 = 6 if side < 0 else 52
        P.r(x0, 34, 26, 16, "1f3a6a")
        for gx in range(x0 + 1, x0 + 26, 5):
            P.r(gx, 35, 1, 14, "2f5a9a")
        P.r(x0, 41, 26, 1, "2f5a9a")
        P.r(x0 - 1 if side < 0 else x0 + 25, 33, 2, 18, "6c727e")
        P.r(32 if side < 0 else 46, 41, 6, 2, "8c929c")             # struts
    P.line([(56, 35), (63, 44), (60, 49)], "0f1a30")                 # the crack
    P.r(32, 26, 20, 32, "d6d9df"); P.r(32, 26, 20, 3, "eef0f3"); P.r(32, 52, 20, 6, "a9aeb8")   # drum
    P.r(32, 40, 20, 3, "3a6fd0")             # faded stripe
    for (x, y, w, h) in ((34, 30, 3, 2), (46, 48, 4, 3), (49, 31, 2, 4), (35, 50, 2, 2)):        # rust
        P.r(x, y, w, h, "9a6038")
    P.p(36, 31, "6e3f24"); P.p(47, 49, "6e3f24")
    P.r(36, 44, 12, 5, "4a4f58"); P.r(37, 45, 10, 3, "2a6a5a")      # its little screen, still on
    P.p(38, 46, "7affd0"); P.p(41, 46, "7affd0"); P.p(44, 46, "7affd0")
    P.poly([(30, 18), (54, 18), (48, 24), (36, 24)], "c9ccd4")       # the dish
    P.r(36, 22, 12, 2, "9aa0ab"); P.r(41, 13, 2, 5, "8c929c")
    P.r(36, 58, 12, 6, "6c727e"); P.r(39, 64, 6, 10, "8c929c")       # the foot, trailing a cable
    P.line([(42, 74), (46, 78), (44, 82)], "6c727e")
    P.outline("2e3238")
    P.save("nav_beacon")


def prayer_buoy():
    # A Zaa'sh prayer buoy: a bone-white spire with a brass crossbar, hung with bells on wires, coins, bright wire
    # and a carved tooth.
    P = Pic(80, 88)
    P.poly([(40, 2), (46, 30), (44, 70), (36, 70), (34, 30)], "e9dcc0")          # spire
    P.poly([(40, 2), (40, 70), (36, 70), (34, 30)], "cdb894")                    # its shaded side
    for y in (20, 34, 48, 60):               # carved bands
        P.r(35, y, 10, 1, "a98f68")
    P.poly([(34, 70), (46, 70), (50, 78), (30, 78)], "a98f68"); P.r(30, 78, 20, 3, "7a6244")   # foot
    P.r(10, 26, 60, 3, "d9a43a"); P.r(10, 28, 60, 1, "a87420")           # brass crossbar
    P.r(38, 23, 4, 9, "d9a43a")
    hang = [(12, 44, "bell"), (21, 54, "coin"), (28, 40, "wire"), (53, 42, "tooth"), (60, 56, "bell"), (67, 40, "coin")]
    for x, y, what in hang:
        P.line([(x, 29), (x, y)], "8a8f9a")
        if what == "bell":
            P.poly([(x - 3, y + 7), (x - 2, y + 2), (x, y), (x + 2, y + 2), (x + 3, y + 7)], "d9a43a")
            P.r(x - 3, y + 6, 7, 2, "a87420"); P.p(x, y + 8, "7a5418"); P.p(x - 1, y + 2, "f6d27a")
        elif what == "coin":
            P.r(x - 2, y, 5, 5, "f2c24a"); P.r(x - 1, y + 1, 3, 3, "d9a43a"); P.p(x, y + 2, "a87420")
        elif what == "wire":
            for j in range(10):
                P.p(x + (j % 3) - 1, y + j, "37c8e0" if j % 2 else "e04060")
        else:
            P.poly([(x - 2, y), (x + 2, y), (x + 1, y + 8), (x - 1, y + 10)], "f6f1e6"); P.p(x, y + 3, "cdb894")
    for x in (16, 33, 47, 64):               # short strings of beads between them
        for j in range(5):
            P.p(x, 30 + j * 2, "c24a3a" if j % 2 else "37c8e0")
    P.r(39, 10, 2, 3, "37c8e0")              # a lamp in the spire's eye
    P.outline("6a5236")
    P.save("prayer_buoy")


def pirate_market():
    # A hollowed asteroid strung with lights: a lit hangar mouth, ships moored, lanterns on lines between spikes of
    # rock, and the sign over the mouth: NO SHOOTING INSIDE.
    P = Pic(168, 100)
    rock = [(14, 40), (30, 16), (62, 8), (100, 10), (132, 20), (156, 42), (160, 66), (144, 88), (104, 96), (58, 94), (24, 82), (8, 62)]
    P.poly(rock, "6b5a4e")
    P.poly([(14, 40), (30, 16), (62, 8), (100, 10), (70, 22), (36, 34), (20, 52), (8, 62)], "857264")   # lit side
    P.poly([(160, 66), (144, 88), (104, 96), (58, 94), (100, 86), (138, 74)], "4d4038")                  # shadow side
    for (x, y, w, h) in ((40, 70, 6, 4), (120, 30, 8, 5), (30, 50, 5, 3), (136, 60, 6, 4), (90, 20, 5, 3), (66, 84, 7, 3)):
        P.r(x, y, w, h, "4d4038"); P.r(x + 1, y, w - 2, 1, "3a3028")                # craters
    P.poly([(62, 44), (110, 40), (120, 60), (110, 76), (66, 78), (56, 62)], "2a201a")                    # the mouth
    P.poly([(68, 50), (106, 47), (113, 61), (106, 72), (70, 73), (63, 62)], "d8743a")                    # lit inside
    P.poly([(76, 56), (100, 54), (104, 62), (98, 68), (78, 69), (72, 63)], "ffb84a")
    for x in range(78, 100, 5):              # stalls inside
        P.r(x, 62, 3, 4, "8a3a20"); P.r(x, 61, 3, 1, "ffe08a")
    P.r(62, 31, 52, 9, "2a201a"); P.r(63, 32, 50, 7, "3a1a1a")      # the sign
    text(P, 66, 33, "NO SHOOTING", "ff5a4a")
    P.r(86, 40, 6, 3, "2a201a")
    # lantern lines between spikes, sagging, each lantern a colour
    cols = ["ffd25a", "ff5a4a", "7affd0", "ffd25a", "c07aff", "ff9a2a"]
    for (x0, y0, x1, y1) in ((24, 42, 62, 30), (112, 28, 152, 44), (20, 74, 60, 84), (114, 82, 150, 70)):
        steps = abs(x1 - x0)
        for i in range(steps + 1):
            t = i / steps
            x = int(x0 + (x1 - x0) * t); y = int(y0 + (y1 - y0) * t + 6 * (1 - (2 * t - 1) ** 2))
            P.p(x, y, "b0a090")
            if i % 6 == 3:
                P.r(x, y + 1, 2, 2, cols[(i // 6 + x0) % len(cols)])
    # moored ships: a Chernobog cutter, an Ervani courier and a Moogli barge, small
    P.poly([(118, 52), (134, 49), (140, 53), (134, 57), (118, 56)], "8a3a2a"); P.r(121, 52, 6, 2, "c8c0b0")
    P.poly([(32, 58), (48, 56), (52, 60), (48, 63), (32, 62)], "d6b06a"); P.r(36, 59, 4, 2, "6aa0d0")
    P.r(124, 66, 14, 6, "7a9a5a"); P.r(126, 64, 8, 2, "9aba7a"); P.r(138, 68, 3, 2, "e0d06a")
    P.r(50, 59, 12, 1, "8c929c"); P.r(110, 54, 9, 1, "8c929c"); P.r(112, 68, 12, 1, "8c929c")      # gangways
    P.outline("2a201a")
    P.save("pirate_market")


def solar_flare():
    # The limb of a restless star coming in from the right, stepped like the rest of the pixel art, with a loop of
    # flame lifting off it. The game pulses it and flashes the screen.
    P = Pic(120, 100)
    cx, cy, R = 150, 50, 92
    for y in range(100):
        for x in range(120):
            d2 = (x - cx) ** 2 + (y - cy) ** 2
            if d2 <= R * R:
                d = R - d2 ** 0.5
                c = "e0541c" if d < 3 else "ff8a2a" if d < 9 else "ffb84a" if d < 20 else "ffd27a" if d < 34 else "fff0c0"
                P.p(x, y, c)
    for (x, y, w, h) in ((84, 30, 6, 3), (96, 62, 8, 4), (104, 18, 5, 3), (92, 80, 6, 3), (110, 44, 6, 4)):   # granules
        P.r(x, y, w, h, "ffe6a0")
    for (x, y) in ((80, 46), (88, 52), (100, 40)):                   # a sunspot
        P.r(x, y, 4, 3, "c0602a"); P.p(x + 1, y + 1, "7a3010")
    # the flare: a loop of flame lifting off the limb, three tones
    import math, random
    rnd = random.Random(7)
    loop = []
    wob = [rnd.uniform(-4, 4) for _ in range(9)]
    for i in range(48):
        a = math.pi * i / 47
        w = wob[int(i / 48 * 8)] + (wob[int(i / 48 * 8) + 1] - wob[int(i / 48 * 8)]) * ((i / 48 * 8) % 1)
        rad = 28 + w + 6 * math.sin(a) ** 3            # ragged, and tallest at the top of the arch
        loop.append((int(66 - rad * math.sin(a) * 1.15), int(38 + rad * math.cos(a)), 3 if 0.2 < i / 47 < 0.8 else 2))
    for k, c in ((0, "ff5a1c"), (-1, "ff8a2a"), (-2, "ffd25a")):
        for (x, y, th) in loop:
            t = max(1, th + k)
            P.r(x - t, y - t, t * 2, t * 2, c)
    for (x, y, th) in loop[8:40:5]:                # tongues licking off it
        P.r(x - 6, y - 1, 3, 2, "ff8a2a"); P.p(x - 8, y, "ffd25a")
    for (x, y) in ((22, 34), (18, 48), (26, 60), (30, 20)):            # sparks thrown off
        P.r(x, y, 2, 2, "ffd25a"); P.p(x - 3, y + 1, "ff8a2a")
    P.save("solar_flare")


cache(); nav_beacon(); prayer_buoy(); pirate_market(); solar_flare()
print("wrote", OUT)
