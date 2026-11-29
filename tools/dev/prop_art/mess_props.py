"""Mess hall and shop furniture (Zachary, 24 Nov: the mess hall redone in the new style), drawn with lit_props.py's light:
the serving counter with its food wells, the long mess table set with trays, and the menu board.
    python3 tools/dev/prop_art/mess_props.py art/lunar"""
import sys, os, math
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lit_props import Lit, R, FRAME, BRASS, RUB, DARKM, CREAM, GLOW, TEALG, CYAN, LEAF, TOM, PIPE, RED

WOOD = R("ffdc9e", "eeb066", "c8803f", "975634", "663626", "432226")
STEW = R("ffd09a", "f59a4a", "cc6430", "8e3e2a")
PEAS = R("e8ffa8", "a8dc5c", "6ea83e", "40703a")
MASH = R("fffbe8", "f4e6c0", "dcc490", "a89070")
BOARD = R("4f7a6c", "3c5f56", "2e4846", "223636")
CHALK = np.array([236, 240, 224])


# ---- hand-painted finishing (Zachary, 24 Nov: "make sure the new assets follow the art style and have depth and
# detail"). The light gives the shapes; these paint the C-style detail on top with exact ramp colours, no dither:
# cabinet doors and drawers with a lit top-left bevel and a dark bottom-right one, brass handles, wood grain, the
# lit lip along a top's front edge and the shadow under it, a dark kick plate.
def _c(ramp, i):
    return np.asarray(ramp[max(0, min(len(ramp) - 1, i))], np.uint8)


def body(img, x0, y0, x1, y1, ramp, grain=False, seed=1):
    """A front face: lit top row, a darker band at the foot, the right-hand column in shade."""
    img[y0:y1 + 1, x0:x1 + 1, :3] = _c(ramp, 2)
    img[y0, x0:x1 + 1, :3] = _c(ramp, 1)
    img[y1 - 1, x0:x1 + 1, :3] = _c(ramp, 3)
    img[y1, x0:x1 + 1, :3] = _c(ramp, 4)
    img[y0 + 1:y1, x1, :3] = _c(ramp, 3)
    if grain:
        g = np.random.default_rng(seed)
        for _ in range((x1 - x0) * (y1 - y0) // 18):
            x, y, L = g.integers(x0 + 1, x1 - 2), g.integers(y0 + 2, y1 - 2), g.integers(2, 6)
            img[y, x:min(x1 - 1, x + L), :3] = _c(ramp, 3)


def panel(img, x0, y0, x1, y1, ramp, handle=None, knob=BRASS):
    """An inset door or drawer: lit top and left edge, dark bottom and right edge, a handle."""
    img[y0:y1 + 1, x0:x1 + 1, :3] = _c(ramp, 2)
    img[y0, x0:x1 + 1, :3] = _c(ramp, 4); img[y0:y1 + 1, x0, :3] = _c(ramp, 4)        # the recess's shadowed rim
    img[y0 + 1, x0 + 1:x1, :3] = _c(ramp, 3)
    img[y1, x0:x1 + 1, :3] = _c(ramp, 1); img[y0:y1 + 1, x1, :3] = _c(ramp, 1)        # its lit far rim
    if handle == 'bar':
        cx, cy = (x0 + x1) // 2, y0 + 3
        img[cy, cx - 3:cx + 3, :3] = _c(knob, 1); img[cy + 1, cx - 3:cx + 3, :3] = _c(knob, 3)
    elif handle == 'knob':
        cx, cy = x1 - 3, (y0 + y1) // 2
        img[cy, cx, :3] = _c(knob, 0); img[cy, cx + 1, :3] = _c(knob, 2); img[cy + 1, cx:cx + 2, :3] = _c(knob, 3)


def lip(img, x0, x1, y, ramp):
    """The front edge of a top: a bright lit line, then the shadow it throws on the face below."""
    img[y, x0:x1 + 1, :3] = _c(ramp, 0)
    img[y + 1, x0:x1 + 1, :3] = _c(ramp, 1)
    img[y + 2, x0:x1 + 1, :3] = _c(ramp, 4)


def kick(img, x0, x1, y0, y1):
    img[y0:y1 + 1, x0:x1 + 1, :3] = _c(DARKM, 3)
    img[y0, x0:x1 + 1, :3] = _c(DARKM, 2)


def doors(img, x0, y0, x1, y1, ramp, n, handle='knob', gap=2):
    w = (x1 - x0 + 1 - gap * (n - 1)) // n
    for k in range(n):
        a = x0 + k * (w + gap)
        panel(img, a, y0, a + w - 1, y1, ramp, handle)


def serving_counter():
    s = Lit(72, 52)
    # front face: warm steel panels, a brass trim along the top, a dark kick plate
    s.face(1, 24, 70, 50, 6, FRAME)
    for x in (24, 48):
        for y in range(27, 47):
            s.put(x, y, (-0.7, 0.3, 0.6), 6, FRAME, 0, False, -0.25)
            s.put(x + 1, y, (0.7, 0.3, 0.6), 6, FRAME, 0, False, 0.1)
    s.face(1, 47, 70, 50, 5, RUB)
    s.slab(0, 22, 71, 25, 9, BRASS, 1, 0.6)
    # the counter top and three food wells
    s.slab(0, 8, 71, 22, 8, FRAME, 1, 0.4, 0.05)
    g = np.random.default_rng(5)
    for (x0, food) in ((4, STEW), (27, PEAS), (50, MASH)):
        s.slab(x0, 11, x0 + 17, 20, 6, PIPE, 1, 0.8, -0.1)
        for k in range(22 if food is PEAS else 7):
            if food is PEAS:
                s.dome(x0 + 3 + g.uniform(0, 12), 14 + g.uniform(0, 4), 1.4, 1.3, 6.5, 1, food, 0.8)
            else:
                s.dome(x0 + 4 + g.uniform(0, 10), 14 + g.uniform(0, 4), 3.4, 2.4, 6.5, 1.4, food, 0.6)
        s.slab(x0 + 13, 9, x0 + 14, 15, 9, PIPE, 0, 0.9)                         # a ladle handle
        s.dome(x0 + 13.5, 16, 2.2, 1.6, 8, 1, PIPE, 0.9)
    # sneeze guard on the cook's side: brass posts, a glass top, a warm heat-lamp strip
    for x in (2, 35, 68):
        s.slab(x, 0, x + 1, 10, 13, BRASS, 0, 0.8)
    s.slab(1, 0, 70, 4, 14, TEALG, 1, 0.9, 0.15)
    s.slab(6, 5, 65, 6, 13, GLOW, 0, 0.3, 0.3)
    img = s.render()
    for k in range(0, 60, 14):
        for j in range(3):
            if 0 <= 1 + j < 4: img[1 + j, 6 + k + j, :3] = (255, 255, 240)
    body(img, 1, 26, 70, 46, FRAME)
    doors(img, 4, 29, 67, 44, FRAME, 3, 'bar')
    for x in range(8, 64, 4):                            # a vent strip along the foot
        img[45, x:x + 2, :3] = _c(FRAME, 4)
    kick(img, 1, 70, 47, 50)
    return img


def mess_table():
    s = Lit(54, 34)
    for x in (3, 47):                                   # legs
        s.face(x, 24, x + 3, 32, 2, DARKM)
    s.face(1, 19, 52, 24, 6, WOOD)                       # the table's front edge
    s.slab(0, 0, 53, 19, 7, WOOD, 1, 0.35, 0.05)
    for y in (6, 13):                                    # plank seams
        for x in range(2, 52):
            s.put(x, y, (0, -0.6, 0.8), 7, WOOD, 0, False, -0.25)
    # two trays, each with a bowl, a cup and a bread roll
    for (tx, food) in ((5, STEW), (30, PEAS)):
        s.slab(tx, 3, tx + 18, 15, 8, PIPE, 1, 0.7)
        s.dome(tx + 6, 9, 4.2, 3.4, 8.5, 2.2, CREAM, 0.7)
        s.dome(tx + 6, 8.6, 3, 2.3, 10.5, 0.8, food, 0.7)
        s.dome(tx + 14, 7, 2.2, 2.2, 8.5, 3, R("e8f6ff", "a8d8f0", "70a8d0", "4a7aa8"), 0.9)
        s.dome(tx + 14, 12, 2.6, 1.8, 8.5, 1.6, WOOD, 0.4, 0.15)
    img = s.render()
    body(img, 1, 19, 52, 24, WOOD, True, 3)
    lip(img, 1, 52, 18, WOOD)
    for x in (3, 47):                                    # legs: lit left side, shaded right
        img[25:33, x, :3] = _c(DARKM, 1); img[25:33, x + 1:x + 3, :3] = _c(DARKM, 2); img[25:33, x + 3, :3] = _c(DARKM, 3)
    return img


def menu_board():
    s = Lit(50, 72)
    for x in (6, 40):                                    # stand legs
        s.face(x, 52, x + 3, 71, 2, WOOD)
    s.slab(0, 4, 49, 56, 6, WOOD, 2, 0.4)                # frame
    s.face(4, 8, 45, 52, 5, BOARD)                       # chalkboard
    s.slab(2, 56, 47, 59, 6, WOOD, 1, 0.3)               # chalk ledge
    s.dome(10, 56.5, 2.5, 1, 7, 0.6, CREAM, 0.3)
    s.slab(16, 0, 33, 4, 7, BRASS, 1, 0.7)               # a little lamp on top
    s.dome(24.5, 4, 6, 2.2, 7, 1, GLOW, 0.4, 0.2)
    img = s.render()
    def chalk(x0, x1, y, gap=5):
        for x in range(x0, x1):
            if (x - x0) % gap != gap - 1: img[y, x, :3] = CHALK
    for x in range(12, 38):
        if x % 4 != 3: img[12, x, :3] = (255, 214, 120); img[13, x, :3] = (232, 176, 90)
    for i, y in enumerate((20, 27, 34, 41)):
        chalk(8, 30 + (i * 3) % 7, y, 6 - i % 2)
        img[y, 36:40, :3] = (255, 214, 120)
    # a bowl doodle
    for x in range(30, 41):
        img[48, x, :3] = CHALK
    for k in range(5):
        img[47 - k // 2, 30 + k, :3] = CHALK; img[47 - k // 2, 40 - k, :3] = CHALK
    for k in range(3):
        img[44 - k, 33 + k * 2, :3] = (210, 220, 210)
    return img


SILK = [R("ffd6f0", "f08ac8", "c0509a", "7e3070"), R("d8f4ff", "7cc8f0", "3e8ac8", "2a5a8e"),
        R("fff0b0", "f4c850", "c88a2a", "8a5226"), R("dcffd0", "8ad870", "4e9a44", "2e6036")]
STEELB = R("e8f0f8", "b8c8dc", "8496b4", "5c6a8c", "3e4766", "2a2e48")


def counter_front(s, w, z=6, ramp=WOOD):
    """A shop counter's body: a lit top with a front face, panels and a kick plate (w pixels wide, 52 tall)."""
    s.face(1, 26, w - 2, 50, z, ramp)
    for x in range(12, w - 8, 22):
        for y in range(30, 46):
            s.put(x, y, (-0.7, 0.3, 0.6), z, ramp, 0, False, -0.25)
            s.put(x + 1, y, (0.7, 0.3, 0.6), z, ramp, 0, False, 0.1)
    s.face(1, 47, w - 2, 50, z - 1, DARKM)
    s.slab(0, 10, w - 1, 26, z + 2, ramp, 1, 0.45, 0.05)


def finish_counter(img, w, ramp, n=3, handle='knob', grain=True):
    body(img, 1, 26, w - 2, 46, ramp, grain)
    lip(img, 1, w - 2, 25, ramp)
    doors(img, 4, 30, w - 5, 44, ramp, n, handle)
    kick(img, 1, w - 2, 47, 50)


def fabric_counter():
    """Sesska's counter: bolts of bug silk, a folded stack and a spool on a warm wood top."""
    s = Lit(72, 52)
    counter_front(s, 72)
    for k, col in enumerate(SILK):                       # bolts of cloth lying along the top
        y = 12 + (k % 2) * 6; x0 = 4 + k * 9
        s.tube([(x0, y + 2), (x0 + 16, y + 2)], 3.2, 9, col, 0.6)
    s.slab(44, 13, 58, 18, 10, SILK[0], 1, 0.4)
    s.slab(45, 18, 59, 22, 10, SILK[1], 1, 0.4)
    s.dome(65, 15, 3.5, 3.5, 9, 3, BRASS, 0.8)
    s.dome(65, 15, 1.4, 1.4, 12, 1, CREAM, 0.6)
    img = s.render()
    finish_counter(img, 72, WOOD, 3, 'bar')
    for x in range(8, 64, 3):                            # a tape measure hanging over the front edge
        img[27, x, :3] = (248, 216, 96) if x % 6 else (120, 70, 40)
    return img


def arms_counter():
    """Ix'ali's counter: a steel case with a glass top over blades and a blaster on felt."""
    s = Lit(72, 52)
    counter_front(s, 72, 6, STEELB)
    s.slab(3, 11, 68, 24, 8, R("7a3048", "5c2440", "421c34", "2e1426"), 1, 0.1)      # felt bed
    s.tube([(8, 15), (30, 19)], 1.4, 9, STEELB, 1.0)                                   # a blade
    s.slab(30, 17, 34, 21, 9.5, BRASS, 1, 0.8)
    s.tube([(42, 15), (52, 15)], 2.2, 9, DARKM, 0.9)                                    # a blaster
    s.slab(52, 13, 57, 21, 9.5, DARKM, 1, 0.6)
    s.dome(46, 15, 1.2, 1.2, 11, 0.5, CYAN, 1, 0.2)
    s.tube([(14, 21), (24, 21)], 1, 9, BRASS, 0.9)                                     # a dagger
    img = s.render()
    finish_counter(img, 72, STEELB, 3, 'knob', False)
    for x in range(4, 68):                               # the glass lid: a pale rim and two glints
        img[11, x, :3] = (220, 244, 250)
    for k in range(8):
        for j in (0, 1):
            img[13 + k, 20 + k + j * 26, :3] = (236, 250, 255)
    return img


def side_counter():
    """One length of Bram's counter, seen end-on: it runs north to south down the middle of his shop."""
    s = Lit(26, 50)
    s.face(2, 40, 23, 49, 5, WOOD)                       # the near end
    s.slab(1, 0, 24, 40, 7, WOOD, 1, 0.4, 0.05)          # the long top
    for y in range(4, 38):
        s.put(4, y, (-0.6, 0, 0.8), 7, WOOD, 0, False, -0.2)
    g = np.random.default_rng(9)
    for y in (6, 20, 32):                                # jars and a tin on it
        s.dome(9 + g.uniform(-1, 1), y, 3, 2.6, 8, 4, R("e8f8ff", "a8d8ea", "6aa8c8", "3e6e94"), 1.0)
        s.dome(9, y - 1.5, 2.2, 1.2, 12, 0.8, [SILK[2], TOM, PEAS][int(y) % 3], 0.6)
        s.dome(18, y + 2, 2.4, 2.4, 8, 3, BRASS, 0.8)
    img = s.render()
    body(img, 2, 41, 23, 46, WOOD, True, 5)
    lip(img, 2, 23, 40, WOOD)
    panel(img, 5, 43, 20, 46, WOOD, 'bar')
    kick(img, 2, 23, 47, 49)
    for y in range(2, 38, 3):                            # wood grain along the top
        img[y, 6 + (y * 7) % 11:9 + (y * 7) % 11, :3] = _c(WOOD, 3)
    return img


def weapon_rack():
    """A wall rack in the armoury: two blasters and a blade hung on pegs, a shelf of charge packs below."""
    s = Lit(70, 76)
    for x in (4, 63):
        s.face(x, 6, x + 3, 74, 3, DARKM)
    s.face(6, 4, 63, 60, 2, R("6a4a56", "553a48", "40303c", "2e2230"))               # back board
    for y in (6, 30, 54):
        s.slab(4, y, 66, y + 3, 6, STEELB, 1, 0.6)
    for (x0, x1, y) in ((10, 34, 16), (38, 60, 16)):     # blasters
        s.tube([(x0, y), (x1, y)], 2.6, 8, DARKM, 0.9)
        s.slab(x1 - 6, y, x1 - 1, y + 8, 8.5, DARKM, 1, 0.5)
        s.dome(x0 + 6, y, 1.2, 1.2, 10.5, 0.5, CYAN, 1, 0.2)
    s.tube([(12, 42), (54, 42)], 1.6, 8, STEELB, 1.0)    # a blade
    s.slab(52, 39, 58, 45, 9, BRASS, 1, 0.8)
    s.face(8, 57, 61, 70, 6, STEELB)                     # shelf of charge packs
    for x in range(12, 58, 8):
        s.slab(x, 59, x + 5, 66, 8, R("fff0c0", "ffd060", "e09a30", "a86020"), 1, 0.6)
    img = s.render()
    board = R("7a5866", "6a4a56", "553a48", "40303c", "2e2230")
    for y in range(8, 56, 4):                            # pegboard holes where nothing hangs
        for x in range(10, 62, 4):
            if s.z[y, x] <= 2.5 and s.z[y + 1, x] <= 2.5: img[y, x, :3] = _c(board, 4); img[y + 1, x, :3] = _c(board, 1)
    body(img, 8, 57, 61, 70, STEELB)
    for x in range(12, 58, 8):
        img[59:67, x:x + 6, :3] = _c(R("fff0c0", "ffd060", "e09a30", "a86020", "6a3a20"), 2)
        img[59, x:x + 6, :3] = (255, 240, 192); img[59:67, x + 5, :3] = (168, 96, 32); img[66, x:x + 6, :3] = (106, 58, 32)
        img[62, x + 1:x + 4, :3] = (60, 40, 50)
    return img


STONE = R("fbf2e6", "e4d4c0", "bfa894", "8e7a74", "605262", "3e3448")
CLOTH = R("f0e0ff", "b890e8", "8460c0", "5a3e8e", "3a2a62")


def altar():
    """The quiet room's altar: a stone table under a long cloth, candles, a bowl of flowers and a silver moon."""
    s = Lit(74, 60)
    s.face(2, 34, 71, 58, 5, STONE)
    for x in range(8, 66, 14):                           # carved panels
        for y in range(38, 54):
            s.put(x, y, (-0.7, 0.2, 0.6), 5, STONE, 0, False, -0.2)
    s.slab(0, 20, 73, 34, 8, STONE, 1, 0.4)
    s.slab(24, 20, 49, 34, 8.5, CLOTH, 1, 0.3)            # the runner down the middle
    s.face(25, 35, 48, 52, 7, CLOTH)
    for y in range(38, 50, 4):
        for x in range(27, 47):
            if (x + y) % 6 < 2: s.put(x, y, (0, 0.2, 0.9), 7, BRASS, 0.5)
    s.dome(37, 9, 8, 8, 10, 3, R("ffffff", "eef2ff", "c8d0ec", "98a0c8", "6a6e98"), 0.9)   # the moon disc
    s.dome(40, 7, 4, 4, 12.5, 1.2, R("eef2ff", "c8d0ec", "98a0c8"), 0.6, -0.1)
    s.face(35, 16, 38, 22, 9, BRASS)
    for x in (8, 18, 56, 66):                            # candles in brass cups
        s.slab(x - 2, 23, x + 2, 26, 9, BRASS, 1, 0.8)
        s.face(x - 1, 14, x + 1, 23, 9, CREAM)
        s.dome(x, 12, 1.4, 2.2, 11, 1, GLOW, 1, 0.3)
    s.dome(60, 28, 4, 3, 9, 3, LEAF, 0.4)
    for (fx, fy) in ((58, 26), (61, 27), (59, 29), (63, 28)):
        s.dome(fx, fy, 1.4, 1.4, 12, 1, R("ffe0f0", "f8a0d0", "d060a0", "903070"), 0.6)
    img = s.render()
    body(img, 2, 35, 71, 55, STONE)
    lip(img, 2, 71, 34, STONE)
    for (a, b) in ((6, 20), (53, 67)):                   # carved stone panels either side of the runner
        panel(img, a, 39, b, 52, STONE)
        img[45, a + 4:b - 3, :3] = _c(STONE, 3); img[46, a + 4:b - 3, :3] = _c(STONE, 1)
    body(img, 25, 35, 48, 54, CLOTH)                     # the runner hanging down the front
    for y in range(38, 52, 3):
        for x in range(28, 46):
            if (x + y) % 4 == 0: img[y, x, :3] = _c(BRASS, 1)
    img[53, 25:49:2, :3] = _c(BRASS, 2)                  # fringe
    kick(img, 2, 71, 56, 58)
    return img


def candle_stand():
    """A tall brass candle stand, three candles lit."""
    s = Lit(24, 52)
    s.dome(12, 48, 7, 3, 1, 2, BRASS, 0.9)
    s.slab(11, 16, 13, 47, 4, BRASS, 0, 0.9)
    s.tube([(3, 16), (21, 16)], 1.4, 5, BRASS, 0.9)
    for x in (4, 12, 20):
        s.face(x - 1, 8, x + 1, 15, 6, CREAM)
        s.dome(x, 6, 1.3, 2.2, 8, 1, GLOW, 1, 0.3)
    return s.render()


IRON = R("d8dcec", "a4a8c4", "767a9a", "50526e", "34344c", "222234")


def anvil():
    """Ix'ali's arc-anvil on a squat stand, a hammer resting on it, the face still warm."""
    s = Lit(28, 30)
    s.face(8, 18, 19, 28, 3, DARKM)                      # the stand
    s.slab(5, 26, 22, 29, 1, DARKM, 1, 0.3)
    s.slab(2, 8, 25, 13, 8, IRON, 1, 0.9)                 # the face, with a horn to the left
    s.face(6, 14, 21, 17, 7, IRON)
    s.dome(3, 10.5, 3, 2.4, 8, 2, IRON, 0.9)
    s.slab(13, 9, 21, 11, 9, R("fff0b0", "ffb050", "e06a30", "9a3a28"), 0, 0.6, 0.15)   # glowing where it was struck
    s.slab(6, 2, 9, 8, 10, WOOD, 1, 0.5)                  # the hammer
    s.slab(3, 0, 12, 3, 11, IRON, 1, 0.9)
    img = s.render()
    body(img, 6, 14, 21, 17, IRON)
    return img


def fitting_stool():
    """Sesska's fitting stool: a low round dais with a brass rim, for standing on while she pins hems."""
    s = Lit(26, 20)
    s.face(2, 9, 23, 18, 2, WOOD)
    for y in range(1, 15):                               # the round top, flat, seen from above and in front
        for x in range(1, 25):
            u, v = (x + 0.5 - 13) / 12, (y + 0.5 - 8) / 6.5
            d = u * u + v * v
            if d <= 1:
                s.put(x, y, (u * 0.3 if d > 0.7 else 0, v * 0.3 if d > 0.7 else 0, 1), 5, BRASS if d > 0.72 else WOOD,
                      0.6 if d > 0.72 else 0.2)
    img = s.render()
    body(img, 2, 15, 23, 18, WOOD)
    for y in range(4, 12, 3):                            # grain on the top
        img[y, 8 + y % 5:13 + y % 5, :3] = _c(WOOD, 3)
    return img


# ---- the library (25 Nov) ----------------------------------------------------------------------------------------
DARKWOOD = R("e8b088", "b77a5a", "8a5244", "613a3c", "43283a", "2e1c2e")
BOOKS = [R("ffb4a0", "e8584a", "a83440", "6e2234"), R("b8e0ff", "5a9ae0", "34609e", "243e6a"),
         R("e8ffb0", "8cc85a", "4e8a40", "305830"), R("fff0b0", "f0c050", "b88030", "7a5028"),
         R("f0d0ff", "b080e0", "7850a8", "4c3474"), R("ffe0c8", "e8a070", "b06a48", "744036"),
         R("e0f0f0", "a8c4c8", "72888e", "4a5862")]


def _books(img, x0, x1, y_floor, height, seed):
    """A row of book spines standing on a shelf: lit left edge, dark right edge, a title band, the odd one leaning."""
    g = np.random.default_rng(seed)
    x = x0
    while x <= x1 - 2:
        w = int(g.integers(2, 5))
        if x + w > x1 + 1: w = x1 + 1 - x
        h = int(height - g.integers(0, 4))
        ramp = BOOKS[int(g.integers(0, len(BOOKS)))]
        if g.random() < 0.08:            # a gap, or a book lying flat
            if g.random() < 0.5:
                img[y_floor - 2:y_floor + 1, x:min(x1 + 1, x + 6), :3] = _c(ramp, 2)
                img[y_floor - 2, x:min(x1 + 1, x + 6), :3] = _c(ramp, 1)
                img[y_floor, x:min(x1 + 1, x + 6), :3] = _c(ramp, 3)
            x += 4
            continue
        top = y_floor - h + 1
        img[top:y_floor + 1, x:x + w, :3] = _c(ramp, 2)
        img[top:y_floor + 1, x, :3] = _c(ramp, 1)
        img[top:y_floor + 1, x + w - 1, :3] = _c(ramp, 3)
        img[top, x:x + w, :3] = _c(ramp, 1)
        band = top + 2 + int(g.integers(0, 3))
        if band < y_floor - 1:
            img[band, x:x + w, :3] = _c(BRASS, 1) if g.random() < 0.5 else _c(ramp, 0)
        x += w


def library_shelf(seed=3, ramp=WOOD, rows=4):
    """A tall wooden bookcase, four shelves of books, a carved top."""
    s = Lit(72, 78)
    s.face(1, 6, 70, 77, 3, ramp)
    s.slab(0, 0, 71, 6, 6, ramp, 1, 0.5)                   # the crown
    img = s.render()
    body(img, 1, 7, 70, 76, ramp)
    for x0, x1 in ((1, 4), (67, 70)):                      # side posts: lit on the left
        img[7:77, x0:x1 + 1, :3] = _c(ramp, 2); img[7:77, x0, :3] = _c(ramp, 1); img[7:77, x1, :3] = _c(ramp, 3)
    inner = R(*["%02x%02x%02x" % tuple(int(v * 0.62) for v in ramp[i]) for i in range(len(ramp))])
    for k in range(rows):
        y0 = 9 + k * 17
        img[y0:y0 + 14, 5:67, :3] = _c(inner, 3)           # the back of the shelf, in shadow
        img[y0, 5:67, :3] = _c(inner, 4)
        _books(img, 6, 65, y0 + 12, 12, seed * 10 + k)
        img[y0 + 13, 5:67, :3] = _c(ramp, 1)              # the shelf board, lit edge
        img[y0 + 14, 5:67, :3] = _c(ramp, 3)
        img[y0 + 15, 5:67, :3] = _c(ramp, 4)
    img[76, 1:71, :3] = _c(ramp, 4)
    return img


def archive_shelf():
    """The archive: dark old wood behind glass doors, scroll tubes and boxes, a brass plaque."""
    img = library_shelf(7, DARKWOOD, 4)
    glass = np.array([200, 236, 240])
    for x0 in (6, 37):                                     # two glass doors over the shelves
        for y in range(9, 74):
            for x in range(x0, x0 + 29):
                img[y, x, :3] = (img[y, x, :3] * 0.72 + glass * 0.28).astype(np.uint8)
        img[9:74, x0, :3] = _c(BRASS, 2); img[9:74, x0 + 28, :3] = _c(BRASS, 3)
        img[9, x0:x0 + 29, :3] = _c(BRASS, 1); img[73, x0:x0 + 29, :3] = _c(BRASS, 3)
        for k in range(10):
            img[12 + k, x0 + 4 + k, :3] = (240, 252, 255)
            img[30 + k, x0 + 14 + k // 2, :3] = (220, 244, 248)
    img[40:43, 34:38, :3] = _c(BRASS, 1); img[43, 34:38, :3] = _c(BRASS, 3)      # the lock
    img[1:5, 26:46, :3] = _c(BRASS, 2); img[1, 26:46, :3] = _c(BRASS, 0); img[4, 26:46, :3] = _c(BRASS, 3)
    for x in range(28, 44, 3):
        img[2:4, x, :3] = _c(DARKWOOD, 4)
    return img


def school_desk():
    """A pupil's desk with a glowing lesson screen."""
    s = Lit(26, 30)
    for x in (3, 20):
        s.face(x, 16, x + 2, 29, 2, DARKM)
    s.face(1, 12, 24, 16, 5, WOOD)
    s.slab(0, 2, 25, 12, 6, WOOD, 1, 0.4)
    s.slab(5, 3, 20, 9, 7, RUB, 1, 0.3)
    img = s.render()
    body(img, 1, 13, 24, 16, WOOD)
    lip(img, 1, 24, 12, WOOD)
    img[4:9, 6:20, :3] = _c(CYAN, 2)
    img[4, 6:20, :3] = _c(CYAN, 1)
    for y in (5, 7):
        img[y, 8:8 + (11 if y == 5 else 7), :3] = _c(CYAN, 0)
    img[8, 6:20, :3] = _c(CYAN, 3)
    return img


def reading_table():
    """A long reading table: an open book, a stack of three, a little green-shaded lamp."""
    s = Lit(76, 32)
    for x in (4, 68):
        s.face(x, 22, x + 3, 31, 2, DARKM)
    s.face(1, 17, 74, 22, 6, WOOD)
    s.slab(0, 0, 75, 17, 7, WOOD, 1, 0.35)
    s.slab(8, 4, 30, 13, 8, CREAM, 1, 0.2)              # the open book
    s.slab(44, 3, 56, 7, 9, BOOKS[1], 1, 0.4)
    s.slab(45, 7, 57, 11, 8.5, BOOKS[0], 1, 0.4)
    s.slab(44, 11, 56, 14, 8, BOOKS[3], 1, 0.4)
    s.dome(66, 4, 5, 3, 11, 2, R("d8ffd0", "7cd890", "3e9a60", "246a40"), 0.9)   # the lamp shade
    s.slab(65, 6, 66, 12, 9, BRASS, 0, 0.8)
    s.dome(65.5, 12.5, 3, 1.5, 8, 1, BRASS, 0.8)
    img = s.render()
    body(img, 1, 18, 74, 22, WOOD)
    lip(img, 1, 74, 17, WOOD)
    img[5:12, 19, :3] = _c(CREAM, 3)                     # the open book's spine and lines of text
    for y in range(6, 12, 2):
        img[y, 10:18, :3] = _c(CREAM, 2); img[y, 21:29, :3] = _c(CREAM, 2)
    for x in (4, 68):
        img[23:32, x, :3] = _c(DARKM, 1); img[23:32, x + 1:x + 3, :3] = _c(DARKM, 2); img[23:32, x + 3, :3] = _c(DARKM, 3)
    return img


def lesson_board():
    """Owen's lesson board: a chalkboard on a stand with letters, sums and a ringed planet."""
    img = menu_board()
    board = R("4f7a6c", "3c5f56", "2e4846", "223636")
    img[9:52, 5:45, :3] = _c(board, 2)
    img[9, 5:45, :3] = _c(board, 1); img[51, 5:45, :3] = _c(board, 3)
    ch = np.array([236, 240, 224])
    A = ["010", "101", "111", "101", "101"]; B = ["110", "101", "110", "101", "110"]; C_ = ["011", "100", "100", "100", "011"]
    for i, glyph in enumerate((A, B, C_)):
        for y, row in enumerate(glyph):
            for x, c in enumerate(row):
                if c == "1": img[13 + y, 9 + i * 5 + x, :3] = ch
    for y, row in enumerate(["01000", "11011", "01000", "01011", "11100"]):        # 1+1=2, roughly
        for x, c in enumerate(row):
            if c == "1": img[22 + y, 9 + x, :3] = (255, 214, 120)
    cx, cy = 33, 22                                          # a ringed planet
    for y in range(-4, 5):
        for x in range(-4, 5):
            if 12 <= x * x + y * y <= 20: img[cy + y, cx + x, :3] = ch
    for x in range(-8, 9):
        img[cy + (x // 4), cx + x, :3] = (255, 214, 120) if abs(x) > 4 else img[cy + (x // 4), cx + x, :3]
    for x in range(9, 40, 1):                                # a line of "writing"
        if x % 5 != 4: img[34, x, :3] = ch
        if x % 4 != 3 and x < 30: img[40, x, :3] = ch
    return img


def lumen_fern():
    """A potted luminescent fern from the east domes, its fronds glowing a soft teal."""
    s = Lit(28, 40)
    s.face(7, 28, 20, 39, 3, R("f0b090", "d07a58", "a0523e", "6e3432"))         # the pot
    s.slab(5, 24, 22, 29, 5, R("f8c8a0", "e08a60", "b05c40", "783a34"), 1, 0.4)
    fr = R("e8fff8", "9ef0e0", "4cc8c0", "2e8a9a", "245e78")
    g = np.random.default_rng(5)
    for k in range(9):                                     # fronds arching out of the pot
        ang = -math.pi / 2 + (k - 4) * 0.33
        for t in np.linspace(0, 1, 9):
            x = 13.5 + math.cos(ang) * 13 * t + (k - 4) * t * t * 1.5
            y = 25 + math.sin(ang) * 20 * t + 9 * t * t
            s.dome(x, y, 1.5 - t * 0.6, 1.2, 6 + t, 1, fr, 0.6)
    img = s.render()
    body(img, 7, 30, 20, 39, R("f0b090", "d07a58", "a0523e", "6e3432", "4e2a2e"))
    return img


def lumen_fern_glow():
    yy, xx = np.mgrid[0:56, 0:56]
    d = np.hypot((xx - 28) / 26.0, (yy - 26) / 24.0)
    a = np.clip(1 - d, 0, 1) ** 1.6
    out = np.zeros((56, 56, 4), np.uint8)
    out[..., 0], out[..., 1], out[..., 2] = 190, 255, 240
    out[..., 3] = (a * 150).astype(np.uint8)
    return out


# ---- the medbay (25 Nov) -----------------------------------------------------------------------------------------
CLINIC = R("ffffff", "eef3f0", "cfdad6", "a2b2b6", "717e8e", "4a5068")
MINT = R("e8fff4", "a8ecd0", "6cc8b0", "45988e", "2e6a6e", "20485a")
GLASS = R("f4ffff", "c8eef4", "8cc8d8", "6096b4", "3e6688")
VIALS = [R("ffe0f0", "ff8ac0", "d0508e", "8a3060"), R("e0f8ff", "7ad8ff", "389cd8", "24609a"),
         R("f0ffd0", "b6ec6a", "72b83e", "467832"), R("fff0c8", "ffc85a", "e08a30", "9a5428"),
         R("f0e0ff", "c09cf4", "8a62d0", "5a3e98")]


def _cross(img, cx, cy, r=3):
    """A red cross on a white plate."""
    img[cy - r - 1:cy + r + 2, cx - r - 1:cx + r + 2, :3] = _c(CLINIC, 0)
    img[cy + r + 1, cx - r - 1:cx + r + 2, :3] = _c(CLINIC, 3); img[cy - r - 1:cy + r + 2, cx + r + 1, :3] = _c(CLINIC, 3)
    img[cy - r:cy + r + 1, cx - 1:cx + 2, :3] = _c(RED, 1)
    img[cy - 1:cy + 2, cx - r:cx + r + 1, :3] = _c(RED, 1)
    img[cy - r, cx - 1:cx + 2, :3] = _c(RED, 0); img[cy - 1, cx - r:cx - 1, :3] = _c(RED, 0)
    img[cy + r, cx - 1:cx + 2, :3] = _c(RED, 2); img[cy + 1, cx + 2:cx + r + 1, :3] = _c(RED, 2)


def _beat(img, x0, x1, y, col):
    """A heartbeat trace across a little screen."""
    pts = {3: -3, 4: 2, 5: -1}
    for x in range(x0, x1):
        k = (x - x0) % 9
        img[y + pts.get(k, 0), x, :3] = col


def med_bed():
    """A medbay bed, head to the wall: a headboard with a read-out, a white mattress and pillow, a mint blanket
    folded over the foot, a steel foot rail and castors. Patients sit on the foot of it (main.gd SEATS)."""
    W, Hh = 46, 74
    s = Lit(W, Hh)
    s.face(3, 2, 42, 15, 7, CLINIC)                        # the headboard
    s.slab(2, 0, 43, 3, 9, CLINIC, 1, 0.4)
    s.face(6, 5, 39, 12, 7.5, RUB)                         # its read-out panel
    s.slab(3, 15, 42, 55, 5, FRAME, 1, 0.3)                # the frame under the mattress
    s.slab(4, 14, 41, 53, 7, CLINIC, 2, 0.25)              # the mattress
    s.dome(22.5, 21, 16, 5.2, 8, 3.2, R("ffffff", "fbfdfc", "e6eeec", "c4d0d0", "94a2aa"), 0.25, 0.08)      # the pillow
    s.slab(4, 33, 41, 53, 8, MINT, 2, 0.3)                 # the blanket over the lower half
    s.slab(4, 33, 41, 37, 8.6, CLINIC, 1, 0.3)             # the sheet turned down over it
    s.face(3, 54, 42, 63, 6, FRAME)                        # the foot of the bed
    s.tube([(3, 56), (42, 56)], 1.5, 8, FRAME, 0.9)        # the foot rail
    for x in (6, 39):
        s.face(x - 1, 64, x + 1, 69, 2, DARKM)
        s.dome(x, 70.5, 2.4, 2.2, 1, 1.5, RUB, 0.5)        # castors
    img = s.render()
    img[5:13, 6:40, :3] = _c(RUB, 3)                       # the read-out: a green trace and two figures
    img[5, 6:40, :3] = _c(RUB, 1)
    _beat(img, 8, 30, 9, _c(LEAF, 1))
    img[7:9, 33:37, :3] = _c(CYAN, 1); img[10:12, 33:37, :3] = _c(TOM, 1)
    body(img, 3, 57, 42, 63, FRAME)
    img[59, 8:38, :3] = _c(FRAME, 4)                       # the foot panel's chart slot
    img[59:62, 17:28, :3] = _c(CLINIC, 1); img[60, 18:27, :3] = _c(CLINIC, 3)
    for y in range(40, 53, 4):                             # the blanket's quilting
        img[y, 6:40, :3] = _c(MINT, 3)
    return img


def bed_monitor():
    """A drip stand and monitor on castors between the beds: a bag on the hook, a screen with a heartbeat."""
    s = Lit(24, 54)
    s.dome(12, 50, 9, 3, 1, 1.5, DARKM, 0.6)              # the base
    s.slab(11, 6, 13, 49, 4, FRAME, 0, 0.9)               # the pole
    s.tube([(5, 5), (19, 5)], 1.0, 6, FRAME, 0.9)
    s.dome(6, 13, 4, 6, 7, 2, GLASS, 0.9)                 # the drip bag
    s.slab(5, 19, 6, 30, 5, GLASS, 0, 0.5)
    s.slab(7, 22, 22, 35, 7, CLINIC, 1, 0.4)              # the monitor
    s.face(7, 36, 22, 39, 6, CLINIC)
    img = s.render()
    img[24:34, 9:21, :3] = _c(RUB, 3)
    img[24, 9:21, :3] = _c(RUB, 1)
    _beat(img, 9, 21, 29, _c(LEAF, 1))
    img[32, 10:13, :3] = _c(TOM, 1)
    body(img, 7, 36, 22, 39, CLINIC)
    img[19:31, 6, :3] = _c(GLASS, 1)
    return img


def med_cabinet():
    """Maren's medicine cabinet: glass doors over shelves of bottles and boxes, a red cross on the cornice,
    drawers below."""
    W, Hh = 48, 78
    s = Lit(W, Hh)
    s.slab(1, 0, 46, 5, 9, CLINIC, 1, 0.4)
    s.face(2, 6, 45, 74, 6, CLINIC)
    img = s.render()
    body(img, 2, 6, 45, 74, CLINIC)
    for (a, b) in ((5, 23), (25, 43)):                     # the glass doors
        img[9:47, a:b + 1, :3] = _c(GLASS, 3)
        img[9, a:b + 1, :3] = _c(CLINIC, 4); img[9:47, a, :3] = _c(CLINIC, 4)
        img[47, a:b + 1, :3] = _c(CLINIC, 1); img[9:48, b, :3] = _c(CLINIC, 1)
        g = np.random.default_rng(a)
        for sy in (20, 33, 46):                            # shelves and what's on them
            img[sy, a + 1:b, :3] = _c(CLINIC, 2); img[sy - 1, a + 1:b, :3] = _c(CLINIC, 4)
            x = a + 2
            while x < b - 2:
                v = VIALS[int(g.integers(0, len(VIALS)))]
                w_, h_ = int(g.integers(2, 4)), int(g.integers(5, 10))
                if x + w_ >= b - 1: break
                img[sy - 1 - h_:sy - 1, x:x + w_, :3] = _c(v, 2)
                img[sy - 1 - h_:sy - 1, x, :3] = _c(v, 1)
                img[sy - 1 - h_, x:x + w_, :3] = _c(v, 0)
                if h_ > 6: img[sy - 2 - h_, x:x + w_, :3] = _c(CLINIC, 3)       # a cap
                x += w_ + 1
        for k in range(4):                                 # a glint down the glass
            img[11 + k * 2:14 + k * 2, a + 3 + k, :3] = _c(GLASS, 0)
    for k, y0 in enumerate((51, 62)):                      # drawers
        panel(img, 5, y0, 23, y0 + 9, CLINIC, 'bar', FRAME)
        panel(img, 25, y0, 43, y0 + 9, CLINIC, 'bar', FRAME)
    _cross(img, 24, 3, 2)
    kick(img, 2, 45, 75, 77)
    return img


def med_scanner():
    """The diagnostic scanner: a booth of two light pillars under a canopy, a pale back panel, a glowing ring set
    in the floor plate."""
    W, Hh = 48, 80
    s = Lit(W, Hh)
    s.slab(1, 62, 46, 78, 2, FRAME, 2, 0.4)                # the floor plate
    s.face(9, 14, 38, 63, 3, GLASS)                        # the back panel
    for x0 in (2, 38):                                     # the pillars
        s.face(x0, 12, x0 + 7, 76, 6, CLINIC)
        s.slab(x0, 9, x0 + 7, 12, 8, CLINIC, 1, 0.4)
    s.slab(1, 0, 46, 9, 9, CLINIC, 1, 0.5)                # the canopy
    s.face(2, 10, 45, 14, 8, CLINIC)
    s.dome(24, 12, 7, 2.4, 8, 1.5, CYAN, 0.9)             # the emitter
    img = s.render()
    for x0 in (2, 38):
        body(img, x0, 13, x0 + 7, 76, CLINIC)
        img[18:70, x0 + 3:x0 + 5, :3] = _c(CYAN, 1)        # light strips
        img[18:70:6, x0 + 3:x0 + 5, :3] = _c(CYAN, 0)
    body(img, 2, 10, 45, 14, CLINIC)
    img[12, 8:16, :3] = _c(LEAF, 1); img[12, 32:40, :3] = _c(CYAN, 2)
    yy, xx = np.mgrid[0:Hh, 0:W]
    d = np.hypot((xx + 0.5 - 24) / 13.0, (yy + 0.5 - 70) / 5.0)
    ring = (d > 0.78) & (d < 1.0) & (xx > 9) & (xx < 38)
    img[ring, :3] = _c(CYAN, 1)
    img[ring & (yy < 70), :3] = _c(CYAN, 0)
    inner = (d <= 0.78) & (xx > 9) & (xx < 38)
    img[inner, :3] = (img[inner, :3].astype(int) * 0.6 + np.array([140, 230, 255]) * 0.4).astype(np.uint8)
    for y in range(20, 62, 6):                             # the scan field between the pillars
        img[y, 10:38, :3] = _c(CYAN, 1)
        img[y + 1, 10:38, :3] = _c(GLASS, 2)
    _cross(img, 24, 4, 3)
    return img


def lab_bench():
    """The lab bench: a white top with a rack of vials, a burner, a microscope; cupboards under it."""
    W, Hh = 48, 46
    s = Lit(W, Hh)
    s.face(1, 22, 46, 42, 5, CLINIC)
    s.slab(0, 6, 47, 22, 7, R("f4f6fa", "dfe4ec", "bcc4d2", "8e96ac", "62687e"), 1, 0.5)
    s.slab(4, 10, 20, 15, 8, FRAME, 1, 0.5)                # the vial rack
    for k, x in enumerate(range(6, 20, 3)):
        s.slab(x, 2, x + 1, 11, 9 + k % 2, VIALS[k % len(VIALS)], 0, 0.9)
    s.dome(28, 15, 3.5, 2, 8, 1, DARKM, 0.5)               # the burner and its flame
    s.dome(28, 9, 1.6, 3.4, 10, 1, R("ffffff", "c8f0ff", "6ac8ff", "3a7ce0"), 1, 0.3)
    s.slab(37, 14, 44, 18, 8, IRON, 1, 0.6)                # the microscope
    s.slab(39, 1, 41, 14, 10, IRON, 0, 0.9)
    s.tube([(40, 3), (43, 8)], 1.5, 11, IRON, 0.9)
    s.dome(40.5, 1.5, 2.2, 1.6, 12, 1, RUB, 0.8)
    img = s.render()
    body(img, 1, 23, 46, 42, CLINIC)
    lip(img, 1, 46, 22, CLINIC)
    doors(img, 4, 26, 43, 40, CLINIC, 2, 'knob')
    kick(img, 1, 46, 43, 45)
    return img


def supply_counter():
    """Quill's supply counter: rolls of gauze, boxes of dressings, a tray of vials being sorted, drawers."""
    W, Hh = 48, 44
    s = Lit(W, Hh)
    s.face(1, 18, 46, 40, 5, CLINIC)
    s.slab(0, 4, 47, 18, 7, MINT, 1, 0.4)
    for x in (4, 10):
        s.dome(x + 2, 9, 3, 3, 8, 3, CLINIC, 0.3)          # rolls of gauze
    s.slab(16, 2, 26, 12, 9, CLINIC, 1, 0.3)               # a box of dressings
    s.slab(30, 8, 44, 15, 8, FRAME, 1, 0.4)                # the sorting tray
    for k, x in enumerate(range(32, 43, 3)):
        s.dome(x + 1, 11, 1.2, 1.2, 9, 1, VIALS[(k + 2) % len(VIALS)], 0.9)
    img = s.render()
    body(img, 1, 19, 46, 40, CLINIC)
    lip(img, 1, 46, 18, CLINIC)
    for y0 in (22, 31):
        doors(img, 4, y0, 43, y0 + 7, CLINIC, 3, 'bar')
    img[5:9, 18:25, :3] = _c(CLINIC, 1)
    _cross(img, 21, 7, 2)
    kick(img, 1, 46, 41, 43)
    return img


def doctor_desk():
    """Maren's desk: a terminal with a patient file up, a stack of charts, a mug of something strong, a small fern."""
    W, Hh = 72, 54
    s = Lit(W, Hh)
    s.face(1, 30, 70, 50, 5, WOOD)
    s.slab(0, 16, 71, 30, 7, WOOD, 1, 0.35)
    s.face(24, 2, 47, 16, 9, RUB)                          # the terminal
    s.slab(23, 0, 48, 2, 10, FRAME, 1, 0.5)
    s.face(33, 17, 38, 21, 8, FRAME)
    s.slab(6, 19, 18, 26, 8, CLINIC, 1, 0.3)               # charts
    s.slab(7, 18, 17, 24, 8.6, MINT, 1, 0.3)
    s.face(53, 19, 58, 25, 8, CLINIC)                     # the mug
    s.slab(53, 17, 58, 19, 9, R("8a5a3e", "6e4030", "4e2c26"), 0, 0.6)
    s.dome(65, 19, 4, 3, 9, 3, LEAF, 0.5)                  # a fern in a pot
    s.face(63, 21, 67, 25, 8, R("f0b090", "d07a58", "a0523e", "6e3432"))
    img = s.render()
    img[3:15, 25:46, :3] = _c(CYAN, 3)                     # the patient file on screen
    img[3, 25:46, :3] = _c(CYAN, 2)
    for y in range(5, 14, 2):
        img[y, 27:27 + (16 if y % 4 == 1 else 10), :3] = _c(CYAN, 1)
    img[5:9, 39:44, :3] = _c(CLINIC, 1)
    body(img, 1, 31, 70, 50, WOOD, True, 4)
    lip(img, 1, 70, 30, WOOD)
    doors(img, 4, 34, 22, 48, WOOD, 1, 'knob')
    doors(img, 49, 34, 67, 48, WOOD, 1, 'knob')
    return img


def clinic_floor():
    """The medbay's floor: big pale tiles, a lit top-left edge, a mint inset where four meet."""
    T = 24
    out = np.zeros((144, 144, 4), np.uint8); out[..., 3] = 255
    g = np.random.default_rng(9)
    base = [np.array(c, int) for c in (CLINIC[1], CLINIC[2])]
    for ty in range(6):
        for tx in range(6):
            tone = base[0] if (tx + ty) % 2 == 0 else (base[0] * 0.6 + base[1] * 0.4).astype(int)
            tone = np.clip(tone + int(g.integers(-4, 5)), 0, 255)
            y0, x0 = ty * T, tx * T
            out[y0:y0 + T, x0:x0 + T, :3] = tone
            out[y0 + 1, x0 + 1:x0 + T - 1, :3] = np.clip(tone + 10, 0, 255)
            out[y0 + 1:y0 + T - 1, x0 + 1, :3] = np.clip(tone + 10, 0, 255)
            out[y0 + T - 2, x0 + 1:x0 + T - 1, :3] = np.clip(tone - 18, 0, 255)
            out[y0 + 1:y0 + T - 1, x0 + T - 2, :3] = np.clip(tone - 18, 0, 255)
            out[y0, x0:x0 + T, :3] = _c(CLINIC, 3); out[y0:y0 + T, x0, :3] = _c(CLINIC, 3)
            for _ in range(3):                                # faint speckle in the stone
                x, y = int(g.integers(x0 + 3, x0 + T - 3)), int(g.integers(y0 + 3, y0 + T - 3))
                out[y, x, :3] = np.clip(tone - 12, 0, 255)
    for ty in range(0, 6, 2):                                 # a mint inset where four tiles meet
        for tx in range(0, 6, 2):
            cy, cx = ty * T + T, tx * T + T
            for d in range(-3, 4):
                w = 3 - abs(d)
                out[(cy + d) % 144, [(cx + k) % 144 for k in range(-w, w + 1)], :3] = _c(MINT, 2)
            out[(cy - 3) % 144, cx % 144, :3] = _c(MINT, 1); out[(cy + 3) % 144, cx % 144, :3] = _c(MINT, 3)
    return out



# ---- Tobbin's furniture workshop (25 Nov) ------------------------------------------------------------------------
PLASTIC = [R("d8fff4", "7ee8d0", "3cb8a8", "2a7e80", "1e5262"), R("fff0d0", "ffbe6e", "f08a3c", "b0582e", "703428"),
           R("ffe0ec", "ff98b8", "e05e8a", "a03a68", "642648")]
BLUEBARK = R("e8f0ff", "b0c4ec", "7a8ec8", "56629e", "3c4270", "2a2c4c")       # the pale blue-grey of Moogli bluebark
SHEET = R("ffffff", "f6f2ea", "ded6c8", "b4a898", "847a76")


def _px(img, ys, xs, col):
    """Paint and make opaque (painting can run past what the shapes covered)."""
    img[ys, xs, :3] = col; img[ys, xs, 3] = 255


def _board(img, x0, x1, y0, th, ramp, g, ends=(True, True)):
    """A board on its edge, long way across: a lit top edge, a dark under edge, grain streaks, and end grain
    showing where an end sticks out (lit on the left end, which faces the light)."""
    _px(img, slice(y0, y0 + th), slice(x0, x1 + 1), _c(ramp, 2))
    _px(img, y0, slice(x0, x1 + 1), _c(ramp, 1))
    _px(img, y0 + th - 1, slice(x0, x1 + 1), _c(ramp, 3 if th > 2 else 2))
    for _ in range((x1 - x0) // 5):
        if th < 4: break
        y = int(g.integers(y0 + 1, y0 + th - 1)); x = int(g.integers(x0 + 2, max(x0 + 3, x1 - 6)))
        _px(img, y, slice(x, min(x1 - 1, x + int(g.integers(3, 9)))), _c(ramp, 3))
    if ends[0]:
        _px(img, slice(y0, y0 + th), slice(x0, x0 + 2), _c(ramp, 0 if ramp is not BLUEBARK else 1))
        if th >= 4: _px(img, y0 + th // 2, x0 + 1, _c(ramp, 3))
    if ends[1]:
        _px(img, slice(y0, y0 + th), x1, _c(ramp, 4))


def lumber_rack():
    """A steel rack of timber and plastic sheet: boards stacked on two arms, the long ones at the back, end grain
    showing; a bin of off-cuts standing on end below; a paper tag on one board."""
    W, Hh = 72, 80
    s = Lit(W, Hh)
    back = R("6a5a70", "554a60", "443a50", "342c40", "261f30")
    s.face(5, 4, 66, 72, 1, back)                          # the dark back of the bay
    for x in (2, 34, 66):                                  # the uprights, punched with holes
        s.face(x, 3, x + 3, 76, 5, DARKM)
        s.slab(x, 1, x + 3, 3, 7, DARKM, 1, 0.6)
    for y in (26, 50):                                     # the arms
        s.slab(1, y, 70, y + 2, 6, DARKM, 1, 0.8)
    s.face(4, 60, 30, 76, 4, RUB)                          # the off-cut bin
    s.slab(3, 57, 31, 60, 6, RUB, 1, 0.6)
    img = s.render()
    g = np.random.default_rng(31)
    for x in (2, 34, 66):
        for y in range(8, 74, 6):
            _px(img, y, x + 1, _c(DARKM, 4)); _px(img, y + 1, x + 1, _c(DARKM, 1))
    for y_arm in (26, 50):                                 # boards stacked on each arm, bottom up
        top = y_arm
        for j in range(6):
            ramp = [WOOD, DARKWOOD, BLUEBARK, WOOD, PLASTIC[j % 3], DARKWOOD][(j + y_arm) % 6]
            plast = any(ramp is q for q in PLASTIC)
            th = 2 if plast else int(g.integers(3, 5))
            x0 = int(g.integers(0, 9)); x1 = int(g.integers(60, 72))
            _board(img, x0, x1, top - th, th, ramp, g, (x0 > 1, x1 < 71))
            if plast:                                      # plastic sheet: a gloss streak
                _px(img, top - th, slice(x0 + 6, x0 + 18), _c(ramp, 0))
            top -= th
    for x in (2, 34, 66):                                  # repaint the uprights over the boards' ends
        _px(img, slice(4, 76), x, _c(DARKM, 1)); _px(img, slice(4, 76), slice(x + 1, x + 3), _c(DARKM, 2))
        _px(img, slice(4, 76), x + 3, _c(DARKM, 4))
        for y in range(8, 74, 6):
            _px(img, y, x + 1, _c(DARKM, 4)); _px(img, y + 1, x + 1, _c(DARKM, 1))
    for y_arm in (26, 50):
        _px(img, y_arm, slice(1, 71), _c(DARKM, 0)); _px(img, y_arm + 1, slice(1, 71), _c(DARKM, 2))
        _px(img, y_arm + 2, slice(1, 71), _c(DARKM, 4))
    x = 6                                                  # off-cuts standing in the bin, end grain up
    for k in range(7):
        w = int(g.integers(2, 5)); h = int(g.integers(8, 17)); ramp = [WOOD, DARKWOOD, BLUEBARK][k % 3]
        if x + w > 29: break
        _px(img, slice(60 - h, 60), slice(x, x + w), _c(ramp, 2))
        _px(img, slice(60 - h, 60), x, _c(ramp, 1)); _px(img, slice(60 - h, 60), x + w - 1, _c(ramp, 3))
        _px(img, 60 - h, slice(x, x + w), _c(ramp, 0)); _px(img, 61 - h, slice(x, x + w), _c(ramp, 1))
        x += w + 1
    body(img, 4, 61, 30, 75, RUB)
    _px(img, slice(64, 70), slice(9, 25), _c(CREAM, 1))   # the bin's label
    _px(img, 66, slice(11, 23), _c(CREAM, 3)); _px(img, 68, slice(11, 19), _c(CREAM, 3))
    for k, x in enumerate((40, 46, 52, 58)):               # longer pieces leaning in the other bay
        h = 30 - k * 4
        ramp = [WOOD, BLUEBARK, DARKWOOD, PLASTIC[0]][k]
        for y in range(76 - h, 76):
            xx = x + (76 - y) // 6
            _px(img, y, slice(xx, xx + 3), _c(ramp, 2)); _px(img, y, xx, _c(ramp, 1)); _px(img, y, xx + 2, _c(ramp, 3))
        _px(img, 76 - h, slice(x + h // 6, x + h // 6 + 3), _c(ramp, 0))
    _px(img, slice(29, 37), slice(48, 54), _c(CREAM, 0))  # a paper tag on string
    _px(img, slice(29, 37), 53, _c(CREAM, 2)); _px(img, 36, slice(48, 54), _c(CREAM, 3))
    _px(img, 31, slice(49, 52), _c(TOM, 2)); _px(img, 33, slice(49, 53), _c(RUB, 1))
    _px(img, slice(26, 29), 50, _c(CREAM, 3))
    kick(img, 1, 70, 77, 79)
    return img


PEG = R("fbe8c4", "eccc98", "d0a670", "a47a54", "74523e")


def tool_wall():
    """Tobbin's tool wall: a framed pegboard (every tool has its outline drawn behind it), a hammer, a saw, chisels,
    screwdrivers, a square, a spirit level, a tape, clamps; a shelf of screw jars, glue pots and a drawer box."""
    W, Hh = 72, 72
    s = Lit(W, Hh)
    s.face(1, 0, 70, 52, 1, WOOD)                          # the frame
    s.face(4, 3, 67, 49, 2, PEG)                           # the board
    s.slab(0, 50, 71, 56, 6, WOOD, 1, 0.4)                 # the shelf
    s.face(1, 57, 70, 61, 5, WOOD)
    # hammer
    s.tube([(9, 14), (9, 36)], 1.6, 6, WOOD, 0.4)
    s.slab(5, 9, 14, 14, 7.5, IRON, 1, 0.9)
    s.slab(13, 10, 16, 13, 7.5, IRON, 1, 0.9)
    # hand saw: a tapering blade and a looped handle
    for y in range(9, 33):
        for x in range(22, 36 - (y - 9) // 2):
            s.put(x, y, (0.1, -0.1, 1), 5, IRON, 0.9)
    s.slab(19, 5, 27, 15, 6.5, DARKWOOD, 1, 0.4)
    # chisels: wood handles, steel blades
    for k, x in enumerate(range(40, 57, 4)):
        s.slab(x, 6, x + 2, 15, 6, (WOOD, DARKWOOD)[k % 2], 1, 0.4)
        s.slab(x, 16, x + 2, 30 - k * 2, 5.5, IRON, 0, 0.9)
    # screwdrivers
    for k, x in enumerate((60, 63)):
        s.slab(x, 6, x + 2, 14, 6, PLASTIC[k], 1, 0.7)
        s.slab(x + 1, 15, x + 1, 26, 5.5, IRON, 0, 0.9)
    # square and spirit level
    s.slab(6, 39, 30, 41, 5, IRON, 0, 0.9); s.slab(6, 28, 8, 41, 5, IRON, 0, 0.9)
    s.slab(36, 39, 66, 44, 5.5, PLASTIC[1], 1, 0.6)
    s.slab(48, 40, 54, 43, 6.5, R("f6ffd0", "c8f070", "88c040", "5a8a34"), 0, 1.0)
    # a tape measure and a coil of cord
    s.dome(17, 25, 3.6, 3.6, 5.5, 2.5, R("fff6b0", "ffe060", "e8b030", "a87028", "6e4428"), 0.7)
    s.ring(64, 33, 2, 4.5, 5.5, PLASTIC[2], 0.8)
    # jars, glue pots and a little drawer box on the shelf
    for k, x in enumerate((5, 12)):
        s.face(x, 42, x + 5, 50, 7, GLASS)
        s.slab(x, 40, x + 5, 42, 8, PLASTIC[k], 1, 0.7)
    for k, x in enumerate((48, 54)):
        s.dome(x, 47, 2.6, 2.6, 7, 3, PLASTIC[(k + 1) % 3], 0.7)
    s.face(24, 42, 42, 50, 7, BLUEBARK)
    s.slab(24, 40, 42, 42, 8, BLUEBARK, 1, 0.4)
    s.face(60, 44, 68, 50, 7, CREAM)                       # a folded rag
    img = s.render()
    for y in range(6, 48, 4):                              # pegboard holes where nothing hangs
        for x in range(7, 65, 4):
            if s.z[y, x] <= 2.5 and s.z[y + 1, x] <= 2.5 and s.z[y - 1, x - 1] <= 2.5:
                img[y, x, :3] = _c(PEG, 4); img[y + 1, x, :3] = _c(PEG, 1)
    for (x0, y0, x1, y1) in ((4, 8, 17, 37), (18, 4, 37, 34), (39, 5, 58, 31)):   # outlines drawn round the tools
        for x in range(x0, x1 + 1):
            for y in (y0, y1):
                if s.z[y, x] <= 2.5: img[y, x, :3] = _c(PEG, 3)
        for y in range(y0, y1 + 1):
            for x in (x0, x1):
                if s.z[y, x] <= 2.5: img[y, x, :3] = _c(PEG, 3)
    for y in range(10, 33):                                # saw teeth
        img[y, 35 - (y - 9) // 2, :3] = _c(IRON, 4)
    img[9:13, 22:25, :3] = _c(DARKWOOD, 4)                 # the hole in the saw's handle
    for k, x in enumerate((5, 12)):                        # screws in the jars
        for j in range(5):
            img[45 + j % 4, x + 1 + (j * 2) % 4, :3] = _c(IRON, 1 + j % 2)
    panel(img, 25, 43, 32, 49, BLUEBARK, 'knob', BRASS); panel(img, 34, 43, 41, 49, BLUEBARK, 'knob', BRASS)
    for x0, x1 in ((1, 3), (68, 70)):                      # the frame's sides: lit left, dark right
        img[0:53, x0, :3] = _c(WOOD, 1); img[0:53, x1, :3] = _c(WOOD, 3)
    img[0, 1:71, :3] = _c(WOOD, 0); img[1, 3:69, :3] = _c(WOOD, 2)
    body(img, 1, 57, 70, 61, WOOD)
    lip(img, 1, 70, 56, WOOD)
    for x in (6, 64):                                      # the shelf brackets
        _px(img, slice(62, 70), slice(x, x + 2), _c(DARKM, 2)); _px(img, slice(62, 70), x, _c(DARKM, 1))
        for k in range(5): _px(img, 62 + k, x + 2 + k // 2, _c(DARKM, 3))
    return img


HAZ = R("fff2a8", "ffd23c", "e09a2a", "9a6428")


def plastic_moulder():
    """The plastic moulder: a hopper with a window full of coloured pellets, a feed pipe, a heated barrel glowing
    at the nozzle, a pressure gauge, a control box, a hazard stripe, and fresh chair legs in the out-tray."""
    W, Hh = 48, 80
    s = Lit(W, Hh)
    s.face(3, 32, 44, 76, 5, PIPE)                         # the body
    s.slab(2, 24, 45, 32, 7, PIPE, 1, 0.6)
    for y in range(6, 23):                                 # the hopper narrowing to the feed
        inset = (y - 6) // 3
        for x in range(9 + inset, 32 - inset):
            nx = 0.5 if x > 29 - inset else (-0.5 if x < 11 + inset else 0)
            s.put(x, y, (nx, 0.35, 0.85), 9, PIPE, 0.3)
    s.slab(7, 1, 33, 6, 11, PIPE, 1, 0.7)
    s.tube([(20, 22), (20, 26)], 2.4, 9, DARKM, 0.9)       # the feed throat
    s.tube([(36, 30), (36, 20), (40, 16)], 1.5, 8, RUB, 0.6)   # a cable up to the control box
    s.slab(35, 6, 45, 18, 9, DARKM, 1, 0.6)                # the control box
    for x in (5, 41):                                      # rivets
        for y in (35, 73):
            s.bolt(x, y, 6, IRON)
    img = s.render()
    body(img, 3, 33, 44, 76, PIPE)
    lip(img, 2, 45, 32, PIPE)
    g = np.random.default_rng(8)                           # the hopper's window of pellets
    _px(img, slice(8, 16), slice(14, 27), _c(DARKM, 3))
    for _ in range(46):
        x, y = int(g.integers(14, 27)), int(g.integers(9, 16))
        img[y, x, :3] = _c(PLASTIC[int(g.integers(0, 3))], int(g.integers(1, 3)))
    _px(img, 8, slice(14, 27), _c(PIPE, 5)); _px(img, slice(8, 16), 26, _c(PIPE, 1)); _px(img, 16, slice(14, 27), _c(PIPE, 1))
    for k in range(3): img[9 + k, 15 + k, :3] = (255, 255, 255)
    for k in range(-3, 4):                                 # pellets spilling over the hopper rim
        img[2, 12 + k * 3, :3] = _c(PLASTIC[(k + 3) % 3], 1); img[3, 13 + k * 3, :3] = _c(PLASTIC[k % 3], 2)
    _px(img, slice(8, 12), slice(37, 44), _c(RUB, 3))     # the control screen and its buttons
    _px(img, 9, slice(38, 42), _c(LEAF, 1)); _px(img, 10, slice(38, 40), _c(LEAF, 2))
    for k, c in enumerate((LEAF, HAZ, TOM)):
        _px(img, slice(14, 16), slice(37 + k * 3, 39 + k * 3), _c(c, 1)); _px(img, 15, 38 + k * 3, _c(c, 3))
    for y in range(37, 40):                                # the hazard stripe
        for x in range(4, 44):
            img[y, x, :3] = _c(HAZ, 1) if ((x + y) // 3) % 2 == 0 else _c(RUB, 2)
    _px(img, 36, slice(4, 44), _c(PIPE, 4)); _px(img, 40, slice(4, 44), _c(PIPE, 4))
    yy, xx = np.mgrid[0:Hh, 0:W]                           # the gauge: a cream dial in a dark bezel, needle in the red
    d = np.hypot(xx + 0.5 - 10.5, yy + 0.5 - 47.5)
    img[(d < 5.2) & (d >= 4.2), :3] = _c(DARKM, 3)
    img[(d < 4.2), :3] = _c(CREAM, 1)
    img[(d < 4.2) & (xx + yy > 59), :3] = _c(CREAM, 2)
    for k in range(4): img[47 - k, 10 + k, :3] = _c(TOM, 2)
    img[44, 7:9, :3] = _c(LEAF, 2); img[44, 13:15, :3] = _c(TOM, 1)
    img[47:49, 10:12, :3] = _c(RUB, 1)
    for x in range(18, 34):                                # the heated barrel, across the front
        for y, c in ((49, 0), (50, 1), (51, 1), (52, 2), (53, 3), (54, 4)):
            img[y, x, :3] = _c(IRON, c)
        if x % 4 == 0: img[49:55, x, :3] = _c(IRON, 4)     # its heater bands
    for y, c in ((49, 0), (50, 1), (51, 1), (52, 2), (53, 2), (54, 3)):   # the glowing nozzle
        img[y, 34:38, :3] = _c(R("fff0c0", "ffb860", "f07030", "a83a28"), c)
    img[51, 38, :3] = (255, 200, 120); img[51, 39, :3] = (255, 150, 80)
    for y in range(58, 64):                                # vents
        if y % 2 == 0: _px(img, y, slice(26, 41), _c(PIPE, 4)); _px(img, y + 1, slice(26, 41), _c(PIPE, 1))
    _px(img, slice(60, 73), slice(5, 23), _c(DARKM, 3))   # the out-tray, with three fresh legs in it
    _px(img, 60, slice(5, 23), _c(DARKM, 4)); _px(img, 72, slice(5, 23), _c(DARKM, 1))
    _px(img, slice(60, 73), 22, _c(DARKM, 1))
    for k, y in enumerate((63, 66, 69)):
        c = PLASTIC[k]
        _px(img, y, slice(7, 20), _c(c, 1)); _px(img, y + 1, slice(7, 20), _c(c, 3)); _px(img, y, 7, _c(c, 0))
        _px(img, slice(y, y + 2), 19, _c(c, 3))
    kick(img, 3, 44, 77, 79)
    return img


def carpentry_bench():
    """Tobbin's bench: a laminated top with bench-dog holes, a wooden-screw vice, a tool tray at the back, a teal
    chair frame waiting for a leg, a steel pin, shavings; a lower shelf with a toolbox and boards."""
    W, Hh = 48, 54
    s = Lit(W, Hh)
    for x in (2, 41):                                      # chunky legs
        s.face(x, 24, x + 5, 50, 4, WOOD)
    s.face(5, 40, 42, 43, 3.5, WOOD)                       # the shelf
    s.slab(9, 34, 21, 40, 4, TOM, 1, 0.6)                  # a red toolbox on it
    s.face(9, 38, 21, 40, 4, TOM)
    s.face(1, 18, 46, 23, 6, WOOD)                         # the apron
    s.slab(0, 8, 47, 18, 7, WOOD, 1, 0.3)                  # the top
    s.slab(1, 3, 46, 8, 7.5, DARKWOOD, 1, 0.3)             # the tool tray at the back
    for k, x in enumerate(range(30, 44, 3)):
        s.slab(x, 0, x + 1, 5, 9, (WOOD, PLASTIC[0], DARKWOOD, PLASTIC[1], WOOD)[k], 0, 0.6)
    s.slab(39, 10, 47, 22, 8.5, WOOD, 1, 0.4)              # the vice jaw
    s.tube([(43, 22), (43, 26)], 1.2, 9, WOOD, 0.4)
    s.tube([(39, 26), (47, 26)], 0.9, 9, DARKWOOD, 0.6)   # its handle
    # the chair frame: a seat, a back with two rails, three legs (one missing at the front right)
    s.slab(6, 9, 24, 15, 9, PLASTIC[0], 1, 0.7)
    s.slab(6, 1, 24, 3, 11, PLASTIC[0], 1, 0.7)
    for x in (6, 23):
        s.slab(x, 3, x + 1, 9, 10.5, PLASTIC[0], 0, 0.7)
    s.slab(6, 5, 24, 6, 10.8, PLASTIC[0], 0, 0.7)
    for x in (7, 22):
        s.slab(x, 15, x + 1, 18, 8.5, PLASTIC[0], 0, 0.6)
    s.tube([(28, 14), (34, 12)], 1.0, 8, IRON, 1.0)        # the steel pin
    s.tube([(26, 16), (36, 17)], 0.7, 7.6, R("fff4c0", "ffd860", "e8a030", "a86020"), 0.4)   # a pencil
    img = s.render()
    for y in range(9, 18, 3):                              # the laminated top: strip lines
        img[y, 1:39, :3] = np.minimum(img[y, 1:39, :3], _c(WOOD, 2))
    for x in range(4, 38, 6):                              # bench-dog holes along the front
        if s.z[16, x] < 7.2: _px(img, 16, x, _c(WOOD, 5)); _px(img, 17, x, _c(WOOD, 2))
    g = np.random.default_rng(11)
    for _ in range(10):                                    # shavings: little lit curls
        x, y = int(g.integers(2, 38)), int(g.integers(9, 17))
        if s.z[y, x] < 7.5:
            _px(img, y, x, _c(R("fff4d8", "ffe0a8", "e8b878", "b88850"), 0)); _px(img, y, x + 1, _c(R("fff4d8", "ffe0a8", "e8b878", "b88850"), 1))
    for x, y in ((6, 51), (16, 52), (33, 52), (38, 51)):  # and on the floor
        _px(img, y, slice(x, x + 2), (255, 228, 170)); _px(img, y + 1, x + 1, (232, 184, 120))
    body(img, 1, 18, 46, 23, WOOD, True, 6)
    lip(img, 1, 46, 17, WOOD)
    panel(img, 12, 19, 28, 22, WOOD, 'bar', BRASS)         # a drawer in the apron
    for x in (2, 41):
        img[24:51, x, :3] = _c(WOOD, 1); img[24:51, x + 5, :3] = _c(WOOD, 4)
    _px(img, slice(41, 44), slice(26, 40), _c(BLUEBARK, 2)); _px(img, 41, slice(26, 40), _c(BLUEBARK, 1))   # boards on the shelf
    _px(img, 38, slice(12, 18), _c(TOM, 0)); _px(img, 36, slice(14, 17), _c(IRON, 1))        # the toolbox's catch
    return img


def saw_table():
    """The bench saw: a cast-iron table with mitre slots, a fence along its rail, the blade showing through a red
    throat plate under an orange guard, a dust pipe; a steel cabinet base; cut lengths and a push stick."""
    W, Hh = 48, 48
    s = Lit(W, Hh)
    s.face(4, 20, 43, 44, 4, STEELB)                       # the cabinet base
    s.face(1, 17, 46, 20, 6, IRON)                         # the table's edge
    s.tube([(0, 19), (47, 19)], 1.2, 7, IRON, 1.0)         # the fence rail
    s.slab(0, 4, 47, 17, 7, IRON, 1, 0.8)                  # the table
    s.slab(28, 3, 31, 17, 8.5, PLASTIC[1], 1, 0.7)         # the rip fence
    s.slab(14, 8, 25, 13, 7.2, RED, 1, 0.5)                # the throat plate
    for x in range(16, 24):                                # the blade, its arc showing through
        h = 3 - abs(x - 19.5) / 2.5
        s.slab(x, int(10 - h), x, 11, 8 + h, IRON, 0, 1.0)
    s.slab(15, 1, 24, 6, 11, R("fff0c0", "ffc070", "f08a3c", "b0582e", "703428"), 1, 0.9)   # the guard
    s.tube([(42, 30), (42, 44)], 2.2, 5, RUB, 0.5)         # the dust pipe
    s.slab(34, 8, 46, 11, 8, WOOD, 1, 0.3)                 # cut lengths stacked by the fence
    s.slab(35, 11, 46, 14, 8.6, DARKWOOD, 1, 0.3)
    s.tube([(4, 7), (11, 13)], 1.0, 8, R("ffe8a0", "ffc860", "d89038", "8a5428"), 0.5)       # a push stick
    img = s.render()
    for x in (9, 33):                                      # mitre slots
        _px(img, slice(5, 17), x, _c(IRON, 5)); _px(img, slice(5, 17), x + 1, _c(IRON, 1))
    for x in range(16, 24, 2):                             # teeth along the blade's arc
        h = 3 - abs(x - 19.5) / 2.5
        img[int(10 - h) - 1, x, :3] = _c(IRON, 0)
    body(img, 4, 21, 43, 44, STEELB)
    panel(img, 7, 24, 24, 41, STEELB, 'bar', IRON)         # the cabinet door
    for y in range(26, 40, 3):                             # a vent grille
        _px(img, y, slice(28, 38), _c(STEELB, 4)); _px(img, y + 1, slice(28, 38), _c(STEELB, 1))
    _px(img, slice(26, 30), slice(12, 19), _c(TOM, 1)); _px(img, 29, slice(12, 19), _c(TOM, 3))   # the stop button
    _px(img, 27, slice(13, 18), _c(TOM, 0))
    for y in range(4, 17, 4):                              # a ruled scale along the fence rail
        pass
    for x in range(2, 46, 3):
        _px(img, 18, x, _c(IRON, 4))
    kick(img, 4, 43, 45, 47)
    g = np.random.default_rng(3)
    for _ in range(14):                                    # sawdust on the table
        x, y = int(g.integers(13, 30)), int(g.integers(12, 17))
        if s.z[y, x] < 7.6: img[y, x, :3] = (246, 220, 170)
    return img


def half_cabinet():
    """A bluebark cabinet half built: the carcass with shelf-pin holes and a shelf of jars inside, one panelled
    door hung (the other isn't made yet), a spirit level left on top."""
    W, Hh = 48, 76
    s = Lit(W, Hh)
    s.face(3, 8, 38, 72, 4, BLUEBARK)                      # the carcass
    s.slab(2, 3, 39, 8, 7, BLUEBARK, 1, 0.35)
    s.face(7, 12, 34, 68, 1, R("4a4058", "3a3248", "2c2638", "201c2a"))   # the open inside
    s.slab(7, 38, 34, 40, 3, BLUEBARK, 1, 0.3)             # a shelf, with jars on it
    for k, x in enumerate((9, 14, 19)):
        s.face(x, 31, x + 3, 37, 3.5, (GLASS, PLASTIC[1], GLASS)[k])
    s.face(21, 12, 34, 68, 5, BLUEBARK)                    # the hung door
    for y in (18, 60):                                     # its hinges
        s.slab(19, y, 21, y + 3, 6, BRASS, 1, 0.9)
    s.slab(8, 0, 30, 3, 9, PLASTIC[1], 1, 0.7)             # a spirit level on top
    img = s.render()
    body(img, 3, 9, 38, 72, BLUEBARK, True, 4)
    _px(img, slice(12, 69), slice(7, 21), _c(R("4a4058", "3a3248", "2c2638", "201c2a"), 2))     # the inside again,
    _px(img, slice(12, 69), 7, _c(R("4a4058", "3a3248", "2c2638", "201c2a"), 3))                # left in shadow
    for y in range(16, 66, 5):                             # shelf-pin holes
        _px(img, y, 9, _c(BLUEBARK, 5))
    _px(img, 38, slice(7, 21), _c(BLUEBARK, 1)); _px(img, 39, slice(7, 21), _c(BLUEBARK, 3))    # the shelf's edge
    for k, x in enumerate((9, 13, 17)):                    # jars on it
        c = (GLASS, PLASTIC[1], GLASS)[k]
        _px(img, slice(31, 38), slice(x, x + 3), _c(c, 2)); _px(img, slice(31, 38), x, _c(c, 1))
        _px(img, 30, slice(x, x + 3), _c(c, 3 if c is GLASS else 0))
    panel(img, 21, 12, 34, 68, BLUEBARK)                   # the hung door: a raised panel
    panel(img, 24, 16, 31, 38, BLUEBARK); panel(img, 24, 42, 31, 64, BLUEBARK, 'knob', BRASS)
    _px(img, slice(1, 3), slice(17, 21), _c(R("f6ffd0", "c8f070", "88c040", "5a8a34"), 1))     # the level's bubble
    kick(img, 3, 38, 73, 75)
    out = np.zeros_like(img)                               # centre the cabinet in its two tiles
    out[:, 4:W] = img[:, 0:W - 4]
    return out


def chair_stack():
    """Three moulded plastic chairs stacked, teal under orange under pink: each back has a hand-hole and a gloss
    streak, the seats' edges stack up at the front, the bottom chair's legs splay a little."""
    W, Hh = 24, 52
    s = Lit(W, Hh)
    order = (0, 1, 2)
    for k in order:                                        # bottom chair first; each one sits 6 px higher
        col = PLASTIC[k]
        dy = -k * 6
        for y in range(4 + dy + 12, 18 + dy + 12):         # the back, curved across
            for x in range(3, 21):
                u = (x + 0.5 - 12) / 9
                s.put(x, y, (u * 0.6, -0.15, 0.8), 8 + k * 2, col, 0.6)
        s.slab(3, 30 + dy, 20, 34 + dy, 7 + k * 2, col, 1, 0.7)   # the seat
        s.face(3, 35 + dy, 20, 36 + dy, 6.5 + k * 2, col)          # its front edge
    for x, d in ((3, -1), (19, 1)):                        # the bottom chair's legs
        for y in range(37, 51):
            xx = x + d * ((y - 37) // 7)
            s.put(xx, y, (d * 0.3, 0, 1), 4, PLASTIC[0], 0.5); s.put(xx + 1, y, (d * 0.3, 0, 1), 4, PLASTIC[0], 0.5)
    img = s.render()
    k = 2                                                  # the top chair's back shows whole
    col = PLASTIC[k]
    dy = -k * 6
    _px(img, slice(8 + dy + 12, 11 + dy + 12), slice(9, 15), _c(col, 4))       # its hand-hole
    _px(img, 8 + dy + 12, slice(9, 15), _c(col, 5))
    for j in range(5):                                     # a gloss streak
        _px(img, 6 + dy + 12 + j, 5 + j // 2, (255, 255, 255) if j < 2 else _c(col, 0))
    for k in range(3):                                     # each seat's lit front lip
        _px(img, 35 - k * 6, slice(4, 20), _c(PLASTIC[k], 0))
    return img


def pellet_crates():
    """Two slatted crates of plastic pellets for the moulder, the front one open and heaped, a scoop in it; a sack
    slumped beside them."""
    W, Hh = 48, 46
    s = Lit(W, Hh)
    s.face(18, 6, 46, 24, 4, DARKWOOD)                     # the back crate, lid on
    s.slab(17, 2, 47, 6, 6, DARKWOOD, 1, 0.3)
    s.dome(8, 33, 7, 9, 3, 6, CREAM, 0.2)                  # a sack
    s.face(2, 24, 36, 43, 5, WOOD)                         # the front crate
    s.slab(1, 16, 37, 24, 6, WOOD, 1, 0.3)
    g = np.random.default_rng(12)
    for _ in range(70):                                    # its heap of pellets
        x, y = g.uniform(4, 34), g.uniform(17, 23)
        hump = 2.5 - abs(x - 19) / 8
        s.dome(x, y - hump, 1.1, 1.1, 7 + hump, 1, PLASTIC[int(g.integers(0, 3))], 0.9)
    s.tube([(24, 16), (32, 10)], 1.0, 9, IRON, 0.9)        # the scoop's handle
    s.dome(23, 18, 3, 2, 8.5, 1.2, IRON, 0.9)
    img = s.render()
    for (x0, x1, y0, y1, ramp) in ((18, 46, 7, 24, DARKWOOD), (2, 36, 24, 43, WOOD)):
        if ramp is DARKWOOD:                               # the back crate shows only above and right of the front one
            keep = img.copy()
        body(img, x0, y0, x1, y1, ramp, True, x0)
        for y in range(y0 + 5, y1, 6):                     # the slats
            _px(img, y, slice(x0 + 1, x1), _c(ramp, 4)); _px(img, y + 1, slice(x0 + 1, x1), _c(ramp, 1))
        for x in (x0 + 1, x1 - 3):                         # corner posts
            _px(img, slice(y0 + 1, y1), x, _c(ramp, 1)); _px(img, slice(y0 + 1, y1), x + 2, _c(ramp, 4))
        if ramp is DARKWOOD:
            img[15:25, 0:38] = keep[15:25, 0:38]
    for k, c in enumerate(PLASTIC):                        # colour dots stencilled on the crates
        _px(img, slice(32, 35), slice(12 + k * 5, 15 + k * 5), _c(c, 1)); _px(img, 34, slice(12 + k * 5, 15 + k * 5), _c(c, 3))
    _px(img, slice(10, 13), slice(30, 40), _c(CREAM, 1)); _px(img, 12, slice(30, 40), _c(CREAM, 3))   # a label
    lip(img, 2, 36, 23, WOOD)
    _px(img, 30, slice(4, 12), _c(CREAM, 3)); _px(img, slice(26, 30), 8, _c(CREAM, 3))                # the sack's tie
    return img


def sheeted_chair():
    """A chair under a sheet, for Tobbin's 8: the back pokes up, the hem rests on the floor."""
    s = Lit(26, 36)
    for y in range(0, 36):
        for x in range(0, 26):
            if y < 14:                                     # the back under the cloth
                u = (x + 0.5 - 13) / 9.5
                if abs(u) > 1 or y < 2 + 3 * u * u: continue
                s.put(x, y, (u * 0.6, -0.2 if y < 5 else 0.1, 1), 8, SHEET, 0.2)
            else:                                          # the seat and the drape down to the floor
                t = (y - 14) / 22
                half = 10 + 3 * t
                u = (x + 0.5 - 13) / half
                if abs(u) > 1: continue
                fold = math.sin(x * 0.9 + t * 2) * 0.25
                s.put(x, y, (u * 0.5 + fold, 0.25 + t * 0.4, 1), 6 - t * 4, SHEET, 0.1)
    img = s.render()
    img[34:36, 2:24:3, :3] = _c(SHEET, 3)                  # the hem
    return img



# ---- Tikka's fabrication shop (29 Nov) ---------------------------------------------------------------------------
GUN = R("dce4f0", "aab6cc", "7c88a4", "56607e", "3c425c", "282c40")       # gunmetal
HOLO = R("f0ffff", "a8f4ff", "58d8f4", "2c9cc8", "1e6890")
WIRE = [R("ffd0c0", "ff7a5a", "d0402e", "882a26"), R("d8f0ff", "6ac0ff", "2e80d8", "245a98"),
        R("fff4c0", "ffd85a", "e0a030", "9a6428"), R("e0ffd0", "8ae06a", "48a83e", "2e7034")]


def _rivets(img, xs, ys, ramp):
    for x in xs:
        for y in ys:
            _px(img, y, x, _c(ramp, 0)); _px(img, y + 1, x + 1, _c(ramp, 4)); _px(img, y, x + 1, _c(ramp, 2))


def _screen(img, x0, y0, x1, y1, ramp=HOLO, seed=1):
    """A little lit screen: dark glass, a bright top-left glint, lines of read-out."""
    _px(img, slice(y0, y1 + 1), slice(x0, x1 + 1), _c(RUB, 3))
    _px(img, y0, slice(x0, x1 + 1), _c(RUB, 2)); _px(img, slice(y0, y1 + 1), x0, _c(RUB, 2))
    g = np.random.default_rng(seed)
    for y in range(y0 + 2, y1, 2):
        L = int(g.integers(2, max(3, x1 - x0 - 2)))
        _px(img, y, slice(x0 + 2, x0 + 2 + L), _c(ramp, 1 if y % 4 else 2))
    _px(img, y0 + 1, x0 + 1, (255, 255, 255))


def fabricator():
    """The fabricator: a glass-walled print chamber on a steel cabinet, the gantry and its glowing head laying down
    a part (a gear, half printed), a spool of filament on the side, a control screen and a hazard-striped base."""
    W, Hh = 72, 80
    s = Lit(W, Hh)
    s.face(2, 46, 64, 76, 5, GUN)                          # the cabinet
    s.slab(1, 40, 65, 46, 7, GUN, 1, 0.6)
    s.face(4, 6, 62, 40, 2, R("504860", "3e3850", "302a40", "221e30"))   # the chamber, dark behind the glass
    for x in (2, 61):
        s.face(x, 4, x + 3, 40, 6, GUN)                   # its corner posts
    s.slab(1, 0, 65, 5, 8, GUN, 1, 0.6)                   # its lid
    s.slab(7, 34, 59, 39, 3.5, IRON, 1, 0.7)              # the build plate
    s.tube([(6, 20), (60, 20)], 1.2, 4, IRON, 1.0)        # the gantry rail
    s.slab(28, 17, 38, 25, 5, DARKM, 1, 0.7)               # the head
    s.slab(66, 18, 71, 34, 6, DARKM, 1, 0.5)               # the filament spool on its arm
    s.dome(68.5, 26, 3.2, 6, 7, 2, PLASTIC[1], 0.7)
    img = s.render()
    yy, xx = np.mgrid[0:Hh, 0:W]                           # the part: a gear, half printed, seen from above
    d = np.hypot((xx + 0.5 - 33) / 11.0, (yy + 0.5 - 32) / 4.2)
    ang = np.arctan2((yy + 0.5 - 32) / 4.2, (xx + 0.5 - 33) / 11.0)
    teeth = (np.cos(ang * 10) > 0.2)
    gear = ((d < 0.82) | ((d < 1.0) & teeth)) & (d > 0.32)
    img[gear, :3] = _c(PLASTIC[1], 1)
    img[gear & (yy > 32), :3] = _c(PLASTIC[1], 2)
    img[gear & (d > 0.75) & (yy > 32), :3] = _c(PLASTIC[1], 3)
    side = np.roll(gear, 2, axis=0) & ~gear & (yy > 31)    # its printed wall, two layers tall
    img[side, :3] = _c(PLASTIC[1], 3)
    img[(d <= 0.32) & (d > 0.2), :3] = _c(PLASTIC[1], 3)
    _px(img, slice(28, 34), slice(32, 35), (255, 236, 180))   # the hot nozzle and its glow on the part
    _px(img, 33, slice(30, 37), (255, 180, 90)); _px(img, 34, slice(31, 36), _c(PLASTIC[1], 0))
    for k in range(0, 52, 9):                              # glass: diagonal glints
        for j in range(5):
            y, x = 8 + j, 8 + k + j
            if x < 60: img[y, x, :3] = np.minimum(255, img[y, x, :3].astype(int) + 70)
    _px(img, 6, slice(4, 62), _c(GUN, 4)); _px(img, slice(6, 40), 4, _c(GLASS, 3))
    body(img, 2, 47, 64, 76, GUN)
    lip(img, 1, 65, 46, GUN)
    _screen(img, 8, 50, 28, 62, HOLO, 4)
    _px(img, 54, slice(24, 28), _c(LEAF, 1))
    panel(img, 33, 50, 60, 60, GUN, 'bar', IRON)           # a drawer of spares
    for y in range(66, 72):                                # the hazard base
        for x in range(3, 64):
            img[y, x, :3] = _c(HAZ, 1) if ((x + y) // 3) % 2 == 0 else _c(RUB, 2)
    _px(img, 65, slice(3, 64), _c(GUN, 4)); _px(img, 72, slice(3, 64), _c(GUN, 1))
    _rivets(img, (4, 61), (49, 63), GUN)
    kick(img, 2, 64, 77, 79)
    return img


def parts_shelf():
    """Steel shelving of labelled parts bins, coils of wire, a motor, a jar of screws, a dented helmet on top."""
    W, Hh = 72, 80
    s = Lit(W, Hh)
    s.face(4, 4, 67, 74, 1, R("5a5070", "463e5c", "36304a", "28243a"))
    for x in (2, 66):
        s.face(x, 2, x + 3, 76, 5, GUN)
    for y in (26, 50, 72):
        s.slab(1, y, 70, y + 2, 6, GUN, 1, 0.7)
    s.dome(14, 3, 7, 4, 8, 4, HAZ, 0.8)                    # the helmet on top
    s.dome(60, 18, 6, 6, 4, 4, IRON, 0.8)                  # a motor on the top shelf
    s.slab(56, 22, 66, 25, 4, GUN, 1, 0.6)
    for k, x in enumerate((8, 21)):                        # coils of wire
        s.ring(x + 5, 42, 2, 6, 5, WIRE[k], 0.8)
    s.face(42, 36, 52, 49, 4, GLASS)                       # a jar of screws
    s.slab(42, 34, 52, 36, 5, TOM, 1, 0.8)
    img = s.render()
    for x in (2, 66):
        for y in range(8, 74, 6):
            _px(img, y, x + 1, _c(GUN, 5)); _px(img, y + 1, x + 1, _c(GUN, 1))
    bins = R("fff0c0", "ffd060", "e09a30", "a86020", "6a3a20")
    g = np.random.default_rng(6)
    for (y0, xs) in ((10, (6, 20, 34)), (58, (6, 20, 34, 48))):   # rows of bins, a label and a part peeking out of each
        for x in xs:
            col = [bins, WIRE[1], WIRE[3], PLASTIC[0]][int(g.integers(0, 4))]
            _px(img, slice(y0 + 4, y0 + 14), slice(x, x + 12), _c(col, 2))
            _px(img, y0 + 4, slice(x, x + 12), _c(col, 1)); _px(img, slice(y0 + 4, y0 + 14), x + 11, _c(col, 3))
            _px(img, y0 + 13, slice(x, x + 12), _c(col, 4))
            _px(img, slice(y0 + 7, y0 + 10), slice(x + 3, x + 9), _c(CREAM, 1)); _px(img, y0 + 8, slice(x + 4, x + 8), _c(RUB, 2))
            pc = [IRON, BRASS, WIRE[0]][int(g.integers(0, 3))]
            for j in range(3):
                _px(img, y0 + 1 + j, slice(x + 2 + j * 3, x + 4 + j * 3), _c(pc, 1 + j % 2))
    for y in (26, 50, 72):
        _px(img, y, slice(1, 71), _c(GUN, 0)); _px(img, y + 2, slice(1, 71), _c(GUN, 4))
    for j in range(6):                                     # screws in the jar
        _px(img, 40 + j % 3 * 2, 44 + (j * 3) % 7, _c(IRON, 1 + j % 2))
    kick(img, 1, 70, 77, 79)
    return img


def welding_station():
    """A welding cart: two gas bottles chained on, the torch hung on its hose, a mask on a hook, a tray of rods,
    a scorched steel plate with a bright bead along it."""
    W, Hh = 48, 80
    s = Lit(W, Hh)
    s.face(3, 52, 44, 72, 5, GUN)                          # the cart
    s.slab(2, 46, 45, 52, 7, GUN, 1, 0.6)
    for k, x in enumerate((8, 22)):                        # the bottles
        col = (R("f0ffe0", "a0e8a0", "58b868", "347c4a", "22503a"), R("e0ecff", "9ab8ff", "5a78e0", "3a4ea0", "283470"))[k]
        s.face(x, 10, x + 10, 46, 6, col)
        s.dome(x + 5, 9, 5, 3, 7, 3, col, 0.7)
        s.slab(x + 3, 2, x + 7, 6, 9, BRASS, 1, 0.9)       # the valve
    s.tube([(4, 30), (36, 30)], 0.8, 8, IRON, 1.0)          # the chain
    s.tube([(13, 4), (13, 0), (38, 0), (40, 10), (40, 28)], 1.2, 9, RUB, 0.5)   # the hose to the torch
    s.slab(38, 28, 42, 40, 9, GUN, 1, 0.8)                 # the torch
    s.slab(32, 12, 44, 24, 8, RUB, 1, 0.5)                 # the mask on its hook
    s.slab(34, 15, 42, 18, 9, R("a0ffa0", "48c060", "2a8040", "1e5030"), 0, 1.0)   # its visor
    s.slab(4, 54, 30, 58, 7, IRON, 1, 0.7)                 # the plate
    img = s.render()
    for k, x in enumerate((8, 22)):
        col = (R("f0ffe0", "a0e8a0", "58b868", "347c4a", "22503a"), R("e0ecff", "9ab8ff", "5a78e0", "3a4ea0", "283470"))[k]
        body(img, x, 11, x + 10, 46, col)
        _px(img, slice(12, 45), x + 2, _c(col, 1))
        _px(img, slice(24, 30), slice(x + 2, x + 9), _c(CREAM, 1)); _px(img, 26, slice(x + 3, x + 8), _c(RUB, 2))
    body(img, 3, 53, 44, 72, GUN)
    lip(img, 2, 45, 52, GUN)
    _px(img, 55, slice(6, 28), (255, 248, 210)); _px(img, 56, slice(6, 28), (255, 180, 100))   # the weld bead
    for x in range(8, 28, 3): _px(img, 57, x, _c(GUN, 4))
    panel(img, 6, 60, 22, 70, GUN, 'bar', IRON)
    for k in range(6):                                     # a tray of rods
        _px(img, slice(60, 70), 27 + k * 2, _c(BRASS, 1 + k % 2))
    _px(img, slice(73, 77), slice(4, 8), _c(RUB, 2)); _px(img, slice(73, 77), slice(39, 43), _c(RUB, 2))   # castors
    _px(img, 73, slice(4, 8), _c(RUB, 1)); _px(img, 73, slice(39, 43), _c(RUB, 1))
    return img


def robot_frame():
    """A maintenance bot half built in a gantry: a domed head with one lit eye, its chest open on wires, an arm
    hung up separately, a hoist chain from the top bar."""
    W, Hh = 72, 80
    s = Lit(W, Hh)
    for x in (2, 66):                                      # the gantry
        s.face(x, 2, x + 4, 76, 5, HAZ)
    s.slab(1, 0, 71, 4, 7, HAZ, 1, 0.7)
    s.tube([(30, 4), (30, 14)], 0.8, 8, IRON, 1.0)         # the hoist chain
    s.dome(30, 22, 11, 9, 6, 6, GUN, 0.9)                  # the head
    s.face(16, 30, 44, 58, 5, GUN)                         # the body
    s.face(22, 34, 38, 52, 2, R("4a4058", "3a3248", "2c2638", "201c2a"))   # the open chest
    for k, y in enumerate((38, 42, 46)):                   # wires in it
        s.tube([(23, y), (30, y + 3), (37, y)], 0.9, 3, WIRE[k], 0.7)
    s.dome(30, 44, 3, 3, 4, 2, CYAN, 1.0, 0.2)             # its core
    for x in (18, 34):                                     # legs
        s.face(x, 58, x + 8, 74, 5, GUN)
        s.slab(x - 1, 72, x + 9, 76, 6, DARKM, 1, 0.5)
    s.tube([(52, 10), (52, 30), (56, 46)], 3, 6, GUN, 0.9) # the spare arm, hung on a hook
    s.slab(52, 46, 60, 52, 6.5, DARKM, 1, 0.6)
    s.tube([(52, 4), (52, 10)], 0.6, 8, IRON, 1.0)
    img = s.render()
    _px(img, slice(20, 24), slice(25, 30), _c(CYAN, 1)); _px(img, 21, slice(26, 28), (255, 255, 255))   # the eye
    _px(img, slice(20, 24), slice(33, 37), _c(RUB, 3))     # the other socket, empty
    chest = img[34:53, 22:39].copy()
    body(img, 16, 30, 44, 58, GUN)
    img[34:53, 22:39] = chest                              # (keep the chest)
    _px(img, 33, slice(21, 40), _c(GUN, 5)); _px(img, slice(33, 54), 21, _c(GUN, 5))   # the chest's open rim
    _px(img, 53, slice(21, 40), _c(GUN, 1)); _px(img, slice(33, 54), 39, _c(GUN, 1))
    _px(img, slice(36, 52), slice(40, 43), _c(GUN, 1))     # the chest plate, swung open on its hinge
    _px(img, slice(36, 52), 43, _c(GUN, 4))
    for y in (38, 48): _px(img, y, 40, _c(BRASS, 1))
    _px(img, slice(30, 33), slice(18, 42), _c(GUN, 3))     # the neck ring
    _px(img, 30, slice(18, 42), _c(GUN, 1))
    for x in (2, 66):
        for y in range(6, 76):
            if ((y + x) // 4) % 2 == 0: _px(img, y, slice(x, x + 4), _c(RUB, 2))
        _px(img, slice(4, 76), x, _c(HAZ, 0))
    _rivets(img, (17, 42), (31, 56), GUN)
    _px(img, 55, slice(20, 28), _c(HAZ, 1)); _px(img, 55, slice(28, 32), _c(RUB, 2))   # a stencil
    return img


def tinker_bench():
    """Tikka's bench: a magnifier lamp on its arm, a soldering iron in its stand with a wisp, circuit boards, a
    little scope screen, a bin of parts, a tiny bot she's fixing; drawers under it."""
    W, Hh = 72, 56
    s = Lit(W, Hh)
    s.face(1, 26, 70, 52, 5, GUN)
    s.slab(0, 12, 71, 26, 7, R("e8f4ff", "c4d4ec", "98a8c8", "6c7898", "4a5070"), 1, 0.5)   # an anti-static top
    s.tube([(8, 24), (8, 6), (20, 2)], 1.0, 9, IRON, 0.9)  # the lamp's arm
    s.dome(22, 4, 6, 3, 10, 2, GUN, 0.8)                   # its head with the magnifier
    s.slab(24, 14, 42, 21, 7.6, R("c8ffd8", "6ad890", "2e9a5e", "1e6a44"), 1, 0.8)    # a circuit board
    s.slab(44, 4, 58, 14, 9, DARKM, 1, 0.5)                # the scope
    s.dome(63, 18, 4, 3, 7.5, 4, GUN, 0.9)                 # the tiny bot
    s.dome(63, 14, 3, 2.5, 11, 2, GUN, 0.9)
    s.tube([(12, 18), (19, 21)], 0.9, 8, IRON, 1.0)        # the soldering iron
    s.slab(9, 16, 13, 20, 8, DARKM, 1, 0.5)
    s.slab(46, 17, 56, 23, 7.6, HAZ, 1, 0.6)               # a parts bin
    img = s.render()
    _screen(img, 46, 6, 56, 12, LEAF and R("e0ffd0", "8ae06a", "48a83e", "2e7034"), 7)
    for x in range(47, 56):                                # a waveform on the scope
        img[9 + int(2 * math.sin(x * 1.3)), x, :3] = (200, 255, 180)
    _px(img, 5, slice(19, 26), (255, 255, 230))           # the lamp's ring of light
    _px(img, slice(15, 21), slice(26, 41, 3), _c(BRASS, 1))   # traces and chips on the board
    _px(img, slice(16, 19), slice(30, 35), _c(RUB, 3)); _px(img, slice(16, 19), slice(36, 39), _c(RUB, 3))
    _px(img, 14, 13, (255, 255, 255)); _px(img, 12, 14, (220, 220, 230))   # a wisp off the iron
    _px(img, 14, slice(62, 65), _c(CYAN, 1))               # the bot's eye
    g = np.random.default_rng(9)
    for _ in range(9):
        x, y = int(g.integers(47, 56)), int(g.integers(18, 23))
        img[y, x, :3] = _c([IRON, BRASS, TOM][int(g.integers(0, 3))], 1)
    body(img, 1, 27, 70, 52, GUN)
    lip(img, 1, 70, 26, R("e8f4ff", "c4d4ec", "98a8c8", "6c7898", "4a5070"))
    for x0 in (4, 26, 48):
        panel(img, x0, 30, x0 + 19, 37, GUN, 'bar', IRON)
        panel(img, x0, 40, x0 + 19, 48, GUN, 'bar', IRON)
    _px(img, slice(31, 34), slice(56, 62), _c(CREAM, 1))   # a sticker on a drawer: a little heart
    _px(img, 32, slice(58, 60), _c(TOM, 1))
    kick(img, 1, 70, 53, 55)
    return img


def schematic_table():
    """A holo table: a dark glass top throwing up a turning schematic of a ship's coupling, rings and lines."""
    W, Hh = 48, 56
    s = Lit(W, Hh)
    s.face(10, 36, 37, 52, 4, GUN)                         # the pedestal
    s.slab(4, 52, 43, 55, 5, DARKM, 1, 0.5)
    s.face(1, 30, 46, 35, 6, GUN)
    s.slab(0, 20, 47, 30, 7, R("6a7aa0", "4a5880", "343e62", "242a48"), 1, 0.9)   # the glass top
    img = s.render()
    body(img, 10, 37, 37, 52, GUN)
    body(img, 1, 30, 46, 35, GUN)
    for x in range(6, 42, 5): _px(img, 32, x, _c(CYAN, 1))     # lights round the rim
    yy, xx = np.mgrid[0:Hh, 0:W]                           # the projection: a translucent cone of light and the part
    cone = (yy < 26) & (np.abs(xx + 0.5 - 24) < 4 + (26 - yy) * 0.6) & (yy > 0)
    a = img[..., 3] == 0
    img[cone & a] = (88, 216, 244, 70)
    img[cone & ~a, :3] = (img[cone & ~a, :3].astype(int) * 0.6 + np.array([88, 216, 244]) * 0.4).astype(np.uint8)
    for r, cy in ((10, 10), (6, 4), (13, 17)):             # rings of the coupling, drawn in light
        d = np.hypot((xx + 0.5 - 24) / r, (yy + 0.5 - cy) / (r * 0.35))
        ring = (d > 0.86) & (d < 1.12)
        img[ring] = (168, 244, 255, 255)
        img[ring & (yy > cy)] = (88, 216, 244, 255)
    _px(img, slice(3, 18), 24, (240, 255, 255))
    for y in range(22, 29):                                # grid lines in the glass
        if y % 2: _px(img, y, slice(3, 45), _c(R("6a7aa0", "4a5880", "343e62", "242a48"), 1))
    return img


def lathe():
    """A small metal lathe: the headstock with its dials, a bar of brass in the chuck, the tool post, the tailstock,
    swarf curling in the tray; on a steel stand with a chip guard."""
    W, Hh = 72, 54
    s = Lit(W, Hh)
    s.face(2, 30, 69, 50, 5, GUN)                          # the stand
    s.slab(1, 24, 70, 30, 6, GUN, 1, 0.6)
    s.slab(3, 18, 68, 24, 7, IRON, 1, 0.8)                 # the bed
    s.face(4, 4, 20, 20, 9, R("f0ffe0", "a0e8a0", "58b868", "347c4a", "22503a"))   # the headstock
    s.slab(4, 1, 20, 4, 11, R("f0ffe0", "a0e8a0", "58b868", "347c4a", "22503a"), 1, 0.6)
    s.dome(24, 12, 4, 6, 9, 3, IRON, 0.9)                  # the chuck
    s.tube([(27, 12), (44, 12)], 1.8, 10, BRASS, 1.0)      # the bar being turned
    s.slab(36, 14, 44, 20, 9, DARKM, 1, 0.6)               # the tool post
    s.face(54, 8, 64, 20, 9, R("f0ffe0", "a0e8a0", "58b868", "347c4a", "22503a"))   # the tailstock
    s.tube([(46, 12), (54, 12)], 1.2, 10, IRON, 1.0)
    s.tube([(64, 12), (69, 12)], 0.8, 10, IRON, 1.0)       # its hand wheel's spindle
    img = s.render()
    green = R("f0ffe0", "a0e8a0", "58b868", "347c4a", "22503a")
    body(img, 4, 5, 20, 20, green)
    _px(img, slice(8, 14), slice(7, 13), _c(CREAM, 1))     # the speed dial, and a lever beside it
    _px(img, 8, slice(7, 13), _c(CREAM, 0)); _px(img, slice(8, 14), 12, _c(CREAM, 3)); _px(img, 13, slice(7, 13), _c(CREAM, 3))
    for k in range(3): _px(img, 11 - k, 9 + k, _c(RUB, 1))
    _px(img, slice(7, 16), 16, _c(IRON, 1)); _px(img, slice(7, 9), slice(15, 18), _c(TOM, 1))
    _px(img, slice(16, 19), slice(6, 18), _c(green, 4))   # a plate
    body(img, 54, 9, 64, 20, green)
    body(img, 2, 31, 69, 50, GUN)
    lip(img, 1, 70, 30, GUN)
    panel(img, 6, 34, 30, 47, GUN, 'bar', IRON); panel(img, 34, 34, 62, 47, GUN, 'bar', IRON)
    for x in range(30, 44, 3):                             # swarf curls on the bed
        _px(img, 22, x, (255, 226, 140)); _px(img, 23, x + 1, (232, 170, 70))
    for y in range(31, 50):                                # the stand's legs' shadow line
        _px(img, y, 66, _c(GUN, 4))
    kick(img, 2, 69, 51, 53)
    return img


def scrap_bin():
    """A steel bin of offcuts and dead parts with a hazard band: a pipe end, a gear, a tangle of wire, a fan blade."""
    W, Hh = 48, 46
    s = Lit(W, Hh)
    s.face(2, 18, 45, 42, 5, GUN)
    s.slab(1, 12, 46, 18, 6, GUN, 1, 0.6)
    s.tube([(8, 12), (16, 2)], 2.2, 9, IRON, 0.9)          # a pipe end sticking up
    s.ring(26, 10, 2, 6, 8.5, BRASS, 0.9)                  # a gear
    s.tube([(32, 14), (36, 8), (40, 13), (44, 7)], 0.8, 8, WIRE[0], 0.7)    # wire
    s.slab(16, 9, 22, 15, 8, PLASTIC[0], 1, 0.6)           # a fan blade
    img = s.render()
    body(img, 2, 19, 45, 42, GUN)
    lip(img, 1, 46, 18, GUN)
    for y in range(24, 30):
        for x in range(3, 45):
            img[y, x, :3] = _c(HAZ, 1) if ((x + y) // 3) % 2 == 0 else _c(RUB, 2)
    for x in range(20, 34, 4): _px(img, slice(8, 12), x, _c(BRASS, 3))    # the gear's teeth gaps
    _rivets(img, (4, 42), (21, 38), GUN)
    _px(img, slice(33, 37), slice(18, 30), _c(CREAM, 1)); _px(img, 35, slice(19, 29), _c(RUB, 2))   # a label: SCRAP
    kick(img, 2, 45, 43, 45)
    return img


PROPS = (("serving_counter", serving_counter), ("mess_table", mess_table), ("menu_board", menu_board),
         ("fabric_counter", fabric_counter), ("arms_counter", arms_counter), ("side_counter", side_counter),
         ("weapon_rack", weapon_rack), ("altar", altar), ("candle_stand", candle_stand),
         ("anvil", anvil), ("bench_fitting", fitting_stool),
         ("library_shelf", library_shelf), ("archive_shelf", archive_shelf), ("school_desk", school_desk),
         ("reading_table", reading_table), ("lesson_board", lesson_board), ("lumen_fern", lumen_fern),
         ("lumen_fern_glow", lumen_fern_glow),
         ("med_bed", med_bed), ("bed_monitor", bed_monitor), ("med_cabinet", med_cabinet), ("med_scanner", med_scanner),
         ("lab_bench", lab_bench), ("supply_counter", supply_counter), ("doctor_desk", doctor_desk),
         ("home/clinic", clinic_floor),
         ("lumber_rack", lumber_rack), ("tool_wall", tool_wall), ("plastic_moulder", plastic_moulder),
         ("carpentry_bench", carpentry_bench), ("saw_table", saw_table), ("half_cabinet", half_cabinet),
         ("chair_stack", chair_stack), ("sheeted_chair", sheeted_chair), ("pellet_crates", pellet_crates),
         ("fabricator", fabricator), ("parts_shelf", parts_shelf), ("welding_station", welding_station),
         ("robot_frame", robot_frame), ("tinker_bench", tinker_bench), ("schematic_table", schematic_table),
         ("lathe", lathe), ("scrap_bin", scrap_bin))
if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "/tmp/r5"
    os.makedirs(out, exist_ok=True)
    for name, fn in PROPS:
        Image.fromarray(fn(), "RGBA").save(os.path.join(out, name + ".png"))
