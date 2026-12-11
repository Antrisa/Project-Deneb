"""The insides of Everlight Falls' houses (29 Nov 2026), painted like the village: Stardew's 3/4 view, 24 art
pixels a tile, straight and 45-degree edges, lit from the west, every part outlined in its own darkest colour.

    python3 tools/dev/everlight/interiors.py

For each house (key el_<owner>) it writes to out/:
    int_<key>.png        the room: floor, back wall with windows onto the dusk, and the furniture
    int_<key>_top.png    the parts of tall furniture drawn in front of you
    int_<key>_tiles.txt  '#' wall or furniture, '.' floor, 'u' the way out
and int_rooms.json: each room's size, its door, the beds (drawn by the game as the bed_cabin prop, so villagers
sleep in them), and things to look at. It also writes the cabin bed prop the game draws: art/lunar/bed_cabin.png
and bed_cabin_blanket.png (2 x 3 tiles; the covers drawn over a sleeper, head at the top).
install.py copies the rooms into the game; tools/everlight.py builds them.

A room is W x H tiles: rows 0-2 are the back wall (72 art pixels tall, with its windows, shelves and pictures),
rows 3 to H-2 the floor, row H-1 the front wall, open at the door. Columns 0 and W-1 are the side walls.
"""
import os, sys, json, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
from creatures3 import Spr, P, R
import buildings2 as B2
from buildings2 import (tex, pat_flat, pat_planks, pat_boards, pat_logs, pat_stones, pat_metal, WOOD, DARKWOOD, LOGS,
                        STONE, METAL, GLASS, CLOTH_RED, CLOTH_TEAL, CLOTH_CREAM, LEAF, CRYS, FLOWERS, WALL_SAGE,
                        WALL_BLUE, WALL_CREAM, HULL_CREAM, SHUT_BLUE, SHUT_RED, SHUT_GREEN)
from buildings3 import bevel, outline_box
import ground_sd as G

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'out')
ROOT = os.path.abspath(os.path.join(HERE, '..', '..', '..'))
T = 24
VOID = (14, 10, 20)
CLOTH_PLUM = [(40, 16, 40), (86, 36, 80), (124, 58, 112), (164, 92, 146), (210, 148, 190)]
CLOTH_GOLD = [(70, 46, 14), (150, 104, 30), (200, 150, 52), (232, 194, 92), (252, 232, 160)]
CLOTH_GREEN = [(18, 40, 30), (40, 84, 52), (66, 122, 70), (104, 160, 92), (170, 204, 140)]
IRON = [(20, 20, 26), (44, 44, 52), (66, 66, 76), (96, 96, 108), (140, 140, 150)]
PAPER = [(96, 80, 60), (190, 176, 146), (226, 214, 184), (242, 234, 212), (255, 252, 240)]
STRAW = [(90, 70, 30), (170, 140, 64), (208, 178, 92), (232, 206, 130), (250, 236, 180)]
FIRE = [(110, 30, 10), (210, 80, 20), (250, 150, 40), (255, 210, 90), (255, 246, 200)]


def spr(w, h):
    return Spr(w, h)


# ---------------------------------------------------------------- the shell: walls, floor, windows
def window_dusk(s, x, y, w=30, h=26, rnd=None):
    """A window onto Everlight's dusk: violet above, amber at the bottom where the sun sits, a line of pines."""
    tex(s, WOOD, R(x - 3, y - 3, x + w + 2, y + h + 2), pat_flat(3), k=1)
    for yy in range(h):
        f = yy / max(1, h - 1)
        c = tuple(int(a + (b - a) * f) for a, b in zip((86, 62, 140), (252, 170, 96)))
        s.rect(x, y + yy, x + w - 1, y + yy, c)
    sx = x + w // 3
    s.rect(sx - 3, y + h - 7, sx + 3, y + h - 3, (255, 230, 160)); s.rect(sx - 2, y + h - 8, sx + 2, y + h - 2, (255, 230, 160))
    for i in range(0, w, 4):                                        # far pines
        ph = 3 + (i * 7) % 5
        for k in range(ph):
            s.rect(x + i + 2 - k // 2, y + h - 1 - k, x + i + 2 + k // 2, y + h - 1 - k, (40, 40, 70))
    s.rect(x + w // 2 - 1, y, x + w // 2, y + h - 1, WOOD[1])        # mullions
    s.rect(x, y + h // 2 - 1, x + w - 1, y + h // 2, WOOD[1])
    s.rect(x + 1, y + 1, x + 4, y + 1, (255, 255, 255))
    tex(s, WOOD, R(x - 5, y + h + 2, x + w + 4, y + h + 4), pat_flat(4), k=1)   # sill


def curtains(s, x, y, w, h, ramp):
    tex(s, ramp, R(x - 8, y - 6, x - 2, y + h + 4), pat_boards(3), k=1)
    tex(s, ramp, R(x + w + 1, y - 6, x + w + 7, y + h + 4), pat_boards(3), k=1)
    tex(s, DARKWOOD, R(x - 10, y - 8, x + w + 9, y - 6), pat_flat(2), k=1)


def shell(W, H, door_x, wall_ramp, wall_pat, floor_ramp, floor_pat, windows, seed=0, curtain=None):
    """The empty room: back wall (rows 0-2), floor, side walls, front wall open at door_x."""
    s = spr(W * T, H * T)
    s.rect(0, 0, W * T - 1, H * T - 1, VOID)
    # floor
    tex(s, floor_ramp, R(T, 3 * T - 2, (W - 1) * T - 1, (H - 1) * T - 1), floor_pat, k=1, edge=False, line=False)
    # back wall face, with a dark beam along the ceiling and a skirting board
    tex(s, wall_ramp, R(T, 10, (W - 1) * T - 1, 3 * T - 5), wall_pat, k=2, edge=False, line=False)
    tex(s, DARKWOOD, R(T, 2, (W - 1) * T - 1, 9), pat_planks(4), k=1, line=False)
    s.rect(T, 10, (W - 1) * T - 1, 11, DARKWOOD[1])
    tex(s, DARKWOOD, R(T, 3 * T - 6, (W - 1) * T - 1, 3 * T - 2), pat_flat(3), k=1, line=False)
    s.rect(T, 3 * T - 1, (W - 1) * T - 1, 3 * T + 3, tuple(int(c * .72) for c in floor_ramp[2]))   # the wall's shadow on the floor
    for tx in windows:
        if curtain:
            curtains(s, tx * T + 9, 22, 30, 26, curtain)
        window_dusk(s, tx * T + 9, 22, 30, 26)
    # side walls: a dark post along each edge
    for x0 in (T - 6, (W - 1) * T):
        tex(s, DARKWOOD, R(x0, 2, x0 + 5, (H - 1) * T + 4), pat_flat(2), k=1)
    # front wall: the top of the wall seen from above, open at the door
    tex(s, DARKWOOD, R(T - 6, (H - 1) * T, (W - 1) * T + 5, (H - 1) * T + 10), pat_planks(5), k=1)
    s.rect(door_x * T, (H - 1) * T, door_x * T + T - 1, H * T - 1, floor_ramp[1])
    tex(s, floor_ramp, R(door_x * T + 1, (H - 1) * T, door_x * T + T - 2, (H - 1) * T + 14), pat_planks(4), k=1)
    tex(s, CLOTH_RED, R(door_x * T + 2, (H - 1) * T - 8, door_x * T + T - 3, (H - 1) * T - 2), pat_flat(2), k=1)   # doormat
    return s


def rug(s, x0, y0, x1, y1, ramp, border):
    tex(s, border, R(x0, y0, x1, y1), pat_flat(2), k=1)
    tex(s, ramp, R(x0 + 3, y0 + 3, x1 - 3, y1 - 3), pat_boards(4), k=1, line=False)
    for x in range(x0 + 6, x1 - 5, 6):                           # a woven diamond band
        s.px([(x, (y0 + y1) // 2), (x + 1, (y0 + y1) // 2 - 1), (x + 1, (y0 + y1) // 2 + 1), (x + 2, (y0 + y1) // 2)], border[3])


# ---------------------------------------------------------------- furniture (each a sprite, its foot at the bottom)
def table(w=48, cloth=None):
    s = spr(w, 34)
    tex(s, WOOD, R(2, 4, w - 3, 19), pat_planks(4), k=2)                  # the top, seen from above
    tex(s, WOOD, R(2, 20, w - 3, 24), pat_flat(1), k=1)                   # its front edge
    for lx in (4, w - 8):
        tex(s, DARKWOOD, R(lx, 24, lx + 3, 33), pat_flat(2), k=1)
    if cloth:
        tex(s, cloth, R(w // 2 - 10, 3, w // 2 + 9, 22), pat_flat(3), k=1)
    return s


def chair(facing='d'):
    """A chair on its own (never one sprite with the table): back up for one facing down, back down for up."""
    s = spr(20, 34)
    tex(s, WOOD, R(3, 16, 16, 22), pat_planks(3), k=1)                    # seat
    for lx in (3, 14):
        tex(s, DARKWOOD, R(lx, 22, lx + 2, 33), pat_flat(2), k=1)
    if facing == 'd':
        tex(s, WOOD, R(3, 2, 16, 15), pat_boards(4), k=1)
    elif facing == 'u':
        tex(s, WOOD, R(3, 19, 16, 25), pat_boards(4), k=1)
    else:
        x = 3 if facing == 'r' else 13
        tex(s, WOOD, R(x, 2, x + 3, 21), pat_flat(2), k=1)
    return s


def shelf(w=48, h=62, stuff='books', seed=0):
    rnd = random.Random(seed)
    s = spr(w, h)
    tex(s, DARKWOOD, R(1, 1, w - 2, h - 2), pat_flat(2), k=2)
    for i, y in enumerate(range(6, h - 6, 16)):
        tex(s, WOOD, R(4, y, w - 5, y + 12), pat_flat(1), k=1, line=False)
        tex(s, WOOD, R(3, y + 12, w - 4, y + 14), pat_flat(3), k=1)
        x = 6
        while x < w - 8:
            if stuff == 'books' or (stuff == 'mixed' and rnd.random() < .6):
                bw = rnd.choice((3, 3, 4, 5)); bh = rnd.randint(7, 11)
                c = rnd.choice([CLOTH_RED, CLOTH_TEAL, CLOTH_PLUM, CLOTH_GOLD, CLOTH_GREEN, PAPER])
                tex(s, c, R(x, y + 12 - bh, x + bw - 1, y + 11), pat_flat(2), k=1, line=False)
                s.rect(x, y + 12 - bh, x, y + 11, c[3])
                x += bw + (1 if rnd.random() < .3 else 0)
            elif stuff == 'jars' or stuff == 'mixed':
                c = rnd.choice([GLASS, CLOTH_GREEN, PAPER])
                tex(s, c, R(x, y + 4, x + 5, y + 11), pat_flat(2), k=1)
                s.rect(x + 1, y + 2, x + 4, y + 3, WOOD[3])
                x += 8
            elif stuff == 'crystals':
                hgt = rnd.randint(5, 10)
                tex(s, CRYS, P([(x, y + 11), (x + 2, y + 11 - hgt), (x + 4, y + 11)]), pat_flat(rnd.choice((2, 3))), k=1)
                x += 6
    return s


def stove():
    """A cast-iron stove with its pipe up the wall, a kettle on top and a glow at the grate."""
    s = spr(40, 84)
    tex(s, IRON, R(17, 0, 22, 44), pat_flat(2), k=1)                     # pipe
    s.rect(15, 20, 24, 21, IRON[3])
    tex(s, IRON, R(4, 44, 35, 76), pat_metal(8, 8), k=3)
    tex(s, IRON, R(2, 40, 37, 46), pat_flat(3), k=1)
    tex(s, FIRE, R(10, 58, 29, 68), pat_flat(2), k=1)
    for x in range(12, 28, 4):
        s.rect(x, 58, x, 68, IRON[1])
    tex(s, IRON, R(6, 76, 9, 83), pat_flat(1), k=1); tex(s, IRON, R(30, 76, 33, 83), pat_flat(1), k=1)
    tex(s, METAL, P([(22, 32), (32, 32), (34, 39), (20, 39)]), pat_flat(3), k=1)  # kettle
    s.rect(26, 29, 28, 31, METAL[2])
    return s


def fireplace(w=58):
    s = spr(w, 80)
    tex(s, STONE, R(2, 8, w - 3, 79), pat_stones(3), k=2)
    tex(s, DARKWOOD, R(0, 4, w - 1, 11), pat_planks(4), k=1)            # mantel
    tex(s, IRON, R(12, 42, w - 13, 79), pat_flat(0), k=1, line=False)    # the opening
    s.rect(12, 42, w - 13, 79, (24, 16, 20))
    for i, (x, y) in enumerate(((18, 70), (w // 2, 66), (w - 22, 70))):
        tex(s, FIRE, P([(x - 5, 78), (x, y - 8 - i * 2), (x + 5, 78)]), pat_flat(2 + i % 2), k=1, line=False)
    tex(s, LOGS, R(15, 74, w - 16, 78), pat_flat(2), k=1)
    return s


def bed_cabin(quilt):
    """The prop the game draws (2 x 3 tiles; art 44 x 66) and its covers: a wooden frame, the head at the top."""
    bed = spr(44, 66)
    tex(bed, WOOD, R(1, 0, 42, 18), pat_boards(5), k=2)                  # headboard
    tex(bed, WOOD, R(1, 0, 42, 3), pat_flat(4), k=1)
    tex(bed, CLOTH_CREAM, R(5, 12, 38, 64), pat_flat(3), k=2)             # sheet
    tex(bed, CLOTH_CREAM, R(8, 14, 35, 24), pat_flat(4), k=2)            # pillow
    tex(bed, DARKWOOD, R(1, 18, 4, 65), pat_flat(2), k=1); tex(bed, DARKWOOD, R(39, 18, 42, 65), pat_flat(2), k=1)
    covers = spr(44, 66)
    tex(covers, quilt, R(4, 30, 39, 61), pat_planks(6), k=2)
    tex(covers, quilt, R(4, 30, 39, 34), pat_flat(4), k=1)             # the turned-down top
    for y in range(37, 60, 6):
        for x in range(8, 38, 6):
            covers.px([(x, y), (x + 1, y + 1)], quilt[3])
    tex(covers, WOOD, R(1, 58, 42, 65), pat_boards(5), k=1)             # footboard
    return bed.image(), covers.image()


def chest(w=30, ramp=WOOD):
    s = spr(w, 28)
    tex(s, ramp, R(1, 8, w - 2, 26), pat_planks(5), k=2)
    tex(s, ramp, R(1, 2, w - 2, 9), pat_flat(3), k=1)
    s.rect(1, 9, w - 2, 10, IRON[2]); s.rect(w // 2 - 2, 10, w // 2 + 1, 14, CLOTH_GOLD[3])
    return s


def barrel():
    s = spr(16, 22)
    B2.barrel(s, 1, 5)
    return s


def crate_s(w=18):
    s = spr(w + 2, w + 6)
    B2.crate(s, 1, 6, w - 2)
    return s


def plant(seed=0, tall=False):
    rnd = random.Random(seed)
    s = spr(22, 40 if tall else 30)
    tex(s, CLOTH_RED if seed % 2 else STONE, P([(5, s.h - 12), (16, s.h - 12), (15, s.h - 1), (6, s.h - 1)]), pat_flat(2), k=1)
    for i in range(6 if tall else 4):
        x = rnd.randint(2, 14); y = rnd.randint(1, s.h - 20)
        tex(s, LEAF, P([(x, y + 6), (x + 3, y), (x + 7, y + 6), (x + 3, y + 10)]), pat_flat(rnd.choice((2, 3))), k=1)
    return s


def armchair(ramp):
    s = spr(32, 36)
    tex(s, ramp, R(3, 2, 28, 18), pat_boards(4), k=2)                     # back
    tex(s, ramp, R(2, 14, 29, 28), pat_flat(2), k=2)
    tex(s, ramp, R(0, 12, 5, 30), pat_flat(3), k=1); tex(s, ramp, R(26, 12, 31, 30), pat_flat(1), k=1)
    tex(s, DARKWOOD, R(3, 30, 5, 35), pat_flat(2), k=1); tex(s, DARKWOOD, R(26, 30, 28, 35), pat_flat(2), k=1)
    return s


def desk(w=48, paper=True, lamp=True):
    s = table(w)
    if paper:
        for (x, y) in ((8, 8), (14, 10)):
            tex(s, PAPER, R(x, y, x + 9, y + 7), pat_flat(3), k=1)
            s.px([(x + 2, y + 2), (x + 5, y + 2), (x + 3, y + 4), (x + 6, y + 4)], (110, 90, 70))
    if lamp:
        tex(s, METAL, R(w - 14, 2, w - 9, 12), pat_flat(2), k=1)
        tex(s, GLASS, R(w - 15, 0, w - 8, 4), pat_flat(3), k=1)
    return s


def map_table():
    s = table(60)
    tex(s, PAPER, R(6, 6, 52, 18), pat_flat(3), k=1)
    for i in range(24):                                                # contour lines and a trail
        s.px([(8 + i * 2, 12 + (i * 5) % 5 - 2)], (150, 120, 80))
    for i in range(10):
        s.px([(12 + i * 3, 16 - (i % 3))], (220, 70, 60))
    s.px([(40, 9), (41, 9), (40, 10)], (60, 110, 160))
    tex(s, WOOD, R(44, 2, 50, 4), pat_flat(4), k=1)                     # a pencil
    return s


def rope_coil():
    s = spr(26, 14)
    for k in range(4):
        s.rect(2 + k * 2, 2 + k * 2, 23 - k * 2, 3 + k * 2, (206, 176, 120) if k % 2 == 0 else (160, 128, 82))
    s.rect(1, 1, 24, 1, (110, 84, 50)); s.rect(1, 12, 24, 12, (110, 84, 50))
    return s


def boots():
    s = spr(20, 14)
    for x in (2, 11):
        tex(s, DARKWOOD, P([(x, 1), (x + 4, 1), (x + 4, 9), (x + 7, 9), (x + 7, 12), (x, 12)]), pat_flat(2), k=1)
    return s


def log_pile(n=5):
    s = spr(54, 34)
    for row, k in ((0, n), (1, n - 1), (2, n - 2)):
        for i in range(k):
            x = 3 + i * 10 + row * 5; y = 22 - row * 9
            tex(s, LOGS, P([(x + 2, y), (x + 7, y), (x + 9, y + 2), (x + 9, y + 7), (x + 7, y + 9), (x + 2, y + 9), (x, y + 7), (x, y + 2)]), pat_flat(3), k=2)
            s.px([(x + 4, y + 4), (x + 5, y + 5)], LOGS[1])
    return s


def workbench():
    s = table(64)
    tex(s, IRON, R(8, 2, 16, 8), pat_flat(2), k=1)                        # vice
    tex(s, WOOD, R(24, 8, 44, 12), pat_flat(3), k=1)                       # a plank
    for i in range(6):
        s.px([(48 + i, 6 + (i % 2))], (226, 196, 140))                     # shavings
    return s


def dummy():
    s = spr(26, 58)
    tex(s, DARKWOOD, R(11, 18, 14, 57), pat_flat(2), k=1)
    tex(s, STRAW, R(4, 20, 21, 40), pat_boards(3), k=3)
    tex(s, STRAW, P([(7, 4), (18, 4), (19, 18), (6, 18)]), pat_flat(3), k=2)
    tex(s, DARKWOOD, R(0, 24, 25, 27), pat_flat(2), k=1)
    for (x, y) in ((9, 26), (15, 31), (12, 36), (10, 12)):                 # spear holes
        s.px([(x, y)], STRAW[0])
    return s


def pod():
    """The Collective cargo pod Tav'rin hatched in: a battered capsule on its side, its lid open."""
    s = spr(64, 40)
    tex(s, METAL, P([(6, 12), (52, 12), (60, 20), (60, 32), (52, 38), (6, 38), (2, 34), (2, 16)]), pat_metal(12, 8), k=4)
    tex(s, HULL_CREAM, R(10, 18, 46, 30), pat_flat(2), k=1)
    tex(s, CLOTH_TEAL, R(14, 21, 42, 28), pat_flat(2), k=1, line=False)      # a blanket in it
    tex(s, METAL, P([(16, 2), (40, 2), (46, 12), (10, 12)]), pat_metal(12, 6), k=2)   # the lid, propped up
    s.rect(20, 14, 34, 14, (230, 190, 70))
    return s


def rod_rack():
    s = spr(30, 66)
    tex(s, DARKWOOD, R(2, 54, 27, 61), pat_flat(2), k=1)
    for i, x in enumerate((6, 13, 20)):
        s.px([(x + j // 12, 2 + j) for j in range(52)], WOOD[3 if i == 0 else 2])
        s.px([(x + 1 + j // 12, 2 + j) for j in range(52)], WOOD[1])
        s.rect(x - 1, 38, x + 3, 41, IRON[3])
    return s


def coat_rack():
    s = spr(22, 66)
    tex(s, DARKWOOD, R(9, 6, 12, 64), pat_flat(2), k=1)
    tex(s, DARKWOOD, R(4, 60, 17, 64), pat_flat(2), k=1)
    tex(s, CLOTH_PLUM, P([(3, 10), (11, 8), (12, 36), (4, 38)]), pat_boards(3), k=2)
    tex(s, CLOTH_GOLD, R(13, 10, 17, 22), pat_flat(3), k=1)
    return s


def mirror():
    s = spr(24, 58)
    tex(s, WOOD, R(2, 2, 21, 50), pat_flat(3), k=1)
    tex(s, GLASS, R(5, 5, 18, 47), pat_flat(3), k=1)
    s.rect(6, 6, 6, 22, (255, 255, 255)); s.rect(8, 6, 8, 14, (255, 255, 255))
    tex(s, DARKWOOD, R(4, 50, 7, 57), pat_flat(2), k=1); tex(s, DARKWOOD, R(16, 50, 19, 57), pat_flat(2), k=1)
    return s


def staff_stand():
    s = spr(16, 70)
    tex(s, DARKWOOD, R(6, 6, 9, 69), pat_flat(2), k=1)
    tex(s, CRYS, P([(3, 6), (8, 0), (12, 6), (8, 12)]), pat_flat(3), k=1)
    tex(s, CRYS, P([(2, 16), (4, 12), (6, 16), (4, 20)]), pat_flat(2), k=1)
    return s


def crystal_cluster(seed=0):
    rnd = random.Random(seed)
    s = spr(30, 34)
    for i in range(5):
        x = 4 + i * 5; hgt = rnd.randint(12, 30)
        tex(s, CRYS, P([(x, 33), (x + 3, 33 - hgt), (x + 7, 33)]), pat_flat(rnd.choice((2, 3))), k=2)
    return s


def bones():
    s = spr(36, 14)
    tex(s, PAPER, R(4, 6, 30, 9), pat_flat(3), k=1)
    for x in (2, 30):
        tex(s, PAPER, R(x, 3, x + 4, 12), pat_flat(3), k=1)
    return s


def notice_board():
    s = spr(44, 40)
    tex(s, WOOD, R(1, 1, 42, 30), pat_flat(1), k=1)
    tex(s, (CLOTH_CREAM[0], (150, 120, 84), (176, 146, 104), (196, 168, 124), (220, 196, 156)), R(4, 4, 39, 27), pat_flat(2), k=1)
    for (x, y, c) in ((7, 6, PAPER), (20, 8, PAPER), (29, 5, CLOTH_GOLD), (10, 16, PAPER)):
        tex(s, c, R(x, y, x + 9, y + 8), pat_flat(3), k=1)
        s.px([(x + 4, y)], (220, 60, 60))
    for lx in (6, 36):
        tex(s, DARKWOOD, R(lx, 30, lx + 2, 39), pat_flat(2), k=1)
    return s


def flag_string(s, x0, x1, y):
    """Settlers' flags strung along the back wall."""
    cols = [CLOTH_RED, CLOTH_TEAL, CLOTH_GOLD, CLOTH_PLUM, CLOTH_GREEN, CLOTH_CREAM]
    for i, x in enumerate(range(x0, x1 - 8, 12)):
        sag = 3 - abs((x - (x0 + x1) // 2)) * 6 // max(1, x1 - x0)
        tex(s, cols[i % len(cols)], P([(x, y + sag), (x + 9, y + sag), (x + 4, y + sag + 9)]), pat_flat(2), k=1)
    s.rect(x0, y, x1, y, DARKWOOD[1])


def wall_maps(s, x, y, n=3, seed=0):
    rnd = random.Random(seed)
    for i in range(n):
        mx, my = x + i * 15 + rnd.randint(-1, 1), y + rnd.randint(-2, 3)
        tex(s, PAPER, R(mx, my, mx + 11, my + 10), pat_flat(3), k=1)
        for k in range(5):
            s.px([(mx + 2 + k * 2, my + 4 + (k * 3) % 4)], (140, 110, 70))
        s.px([(mx + 5, my)], (220, 60, 60))


def axe_rack(s, x, y):
    tex(s, DARKWOOD, R(x, y + 18, x + 40, y + 21), pat_flat(2), k=1)
    for i, ax in enumerate((x + 6, x + 18, x + 30)):
        tex(s, WOOD, R(ax, y, ax + 2, y + 26), pat_flat(3), k=1)
        tex(s, METAL if i != 1 else IRON, P([(ax - 5, y + 1), (ax + 1, y + 1), (ax + 1, y + 8), (ax - 6, y + 10)]), pat_flat(3), k=1)


def horns(s, x, y):
    tex(s, PAPER, R(x + 8, y + 4, x + 16, y + 10), pat_flat(3), k=1)
    tex(s, PAPER, P([(x + 8, y + 5), (x, y), (x + 2, y - 2), (x + 10, y + 4)]), pat_flat(3), k=1)
    tex(s, PAPER, P([(x + 16, y + 5), (x + 24, y), (x + 22, y - 2), (x + 14, y + 4)]), pat_flat(3), k=1)


def nets(s, x, y, w=60, h=26):
    s.rect(x, y, x + w, y + 1, DARKWOOD[1])
    for yy in range(y + 2, y + h, 3):
        for xx in range(x + 2, x + w - 2, 3):
            if abs(xx - (x + w // 2)) < w // 2 - (yy - y) // 3:
                s.px([(xx + (yy // 3) % 2, yy)], (210, 196, 150)); s.px([(xx + 1 + (yy // 3) % 2, yy + 1)], (150, 136, 100))


def frame_pic(s, x, y, w=20, h=16, ramp=CLOTH_TEAL):
    tex(s, WOOD, R(x, y, x + w, y + h), pat_flat(3), k=1)
    tex(s, ramp, R(x + 3, y + 3, x + w - 3, y + h - 3), pat_flat(2), k=1, line=False)
    s.rect(x + 3, y + h - 6, x + w - 3, y + h - 3, LEAF[2])


def hull_wall(Y, X):
    return pat_metal(22, 12)(Y, X)


# ---------------------------------------------------------------- the rooms
QUILTS = {'Wren': CLOTH_TEAL, 'Okko': CLOTH_RED, 'Garo': CLOTH_PLUM, 'Ilvessa': CLOTH_GOLD, 'Moro': SHUT_BLUE,
          "Tav'rin": CLOTH_GREEN, 'Corvin': CLOTH_PLUM}


def room_wren():
    W, H, door = 12, 10, 6
    s = shell(W, H, door, WALL_BLUE, pat_boards(6), WOOD, pat_planks(5), [2, 6], seed=1, curtain=CLOTH_TEAL)
    wall_maps(s, 4 * T + 2, 24, 3, 1); wall_maps(s, 9 * T - 6, 26, 2, 2)
    rug(s, 3 * T, 6 * T, 8 * T, 8 * T + 6, CLOTH_TEAL, CLOTH_CREAM)
    items = [(map_table(), 3, 4, 3, 1, 'Wren\'s map table'), (chair('u'), 4, 5, 1, 1, None),
             (shelf(48, 62, 'books', 3), 1, 3, 2, 1, 'Wren\'s shelves'), (stove(), 9, 3, 1, 1, None),
             (rope_coil(), 7, 8, 1, 1, None), (boots(), 2, 8, 1, 1, None), (plant(2, True), 10, 8, 1, 1, None)]
    beds = [('Wren', 9, 5)]
    return s, W, H, door, items, beds


def room_okko():
    W, H, door = 13, 10, 6
    s = shell(W, H, door, LOGS, pat_logs(7), DARKWOOD, pat_planks(6), [3, 8], seed=2)
    axe_rack(s, 5 * T + 2, 30)
    rug(s, 5 * T, 6 * T, 9 * T, 8 * T, CLOTH_RED, DARKWOOD)
    items = [(fireplace(58), 1, 3, 2, 1, 'Okko\'s fireplace'), (log_pile(5), 1, 6, 2, 1, 'Log pile'),
             (table(48, CLOTH_RED), 6, 6, 2, 1, None), (chair('r'), 5, 6, 1, 1, None), (chair('l'), 8, 6, 1, 1, None),
             (workbench(), 9, 4, 3, 1, 'Okko\'s workbench'), (barrel(), 11, 8, 1, 1, None), (crate_s(), 1, 8, 1, 1, None)]
    beds = [('Okko', 3, 3)]
    return s, W, H, door, items, beds


def room_garo():
    W, H, door = 11, 10, 5
    s = shell(W, H, door, STONE, pat_stones(4), DARKWOOD, pat_planks(4), [2], seed=3)
    horns(s, 5 * T, 24); horns(s, 7 * T + 6, 30)
    rug(s, 3 * T, 6 * T, 7 * T, 8 * T, CLOTH_PLUM, CLOTH_GOLD)
    items = [(shelf(48, 62, 'crystals', 4), 4, 3, 2, 1, 'Garo\'s crystals'), (armchair(CLOTH_PLUM), 4, 6, 1, 1, 'Garo\'s armchair'),
             (fireplace(52), 6, 3, 2, 1, None), (crystal_cluster(2), 1, 7, 1, 1, None), (staff_stand(), 9, 7, 1, 1, None),
             (bones(), 7, 8, 1, 1, None), (chest(30, DARKWOOD), 1, 8, 1, 1, 'Garo\'s sea chest')]
    beds = [('Garo', 8, 3)]
    return s, W, H, door, items, beds


def room_ilvessa():
    W, H, door = 14, 10, 7
    s = shell(W, H, door, HULL_CREAM, hull_wall, METAL, pat_metal(24, 12), [3, 9], seed=4, curtain=CLOTH_GOLD)
    flag_string(s, T + 6, (W - 1) * T - 6, 14)
    frame_pic(s, 6 * T, 26, 22, 18, CLOTH_TEAL)
    rug(s, 4 * T, 6 * T, 10 * T, 8 * T + 4, CLOTH_GOLD, CLOTH_RED)
    items = [(desk(56), 5, 4, 3, 1, 'Ilvessa\'s desk'), (chair('u'), 6, 5, 1, 1, None),
             (notice_board(), 8, 3, 2, 1, 'Village notice board'), (stove(), 1, 3, 1, 1, None),
             (shelf(48, 62, 'jars', 5), 2, 3, 2, 1, None), (plant(5, True), 1, 8, 1, 1, None), (plant(6), 12, 8, 1, 1, None),
             (table(48, CLOTH_CREAM), 7, 7, 2, 1, None), (chair('r'), 6, 7, 1, 1, None), (chair('l'), 9, 7, 1, 1, None)]
    beds = [('Ilvessa', 11, 3)]
    return s, W, H, door, items, beds


def room_bow():
    W, H, door = 15, 11, 7
    s = shell(W, H, door, WALL_SAGE, pat_boards(6), WOOD, pat_planks(5), [5, 9], seed=5, curtain=SHUT_BLUE)
    nets(s, T + 6, 16, 56, 34)
    rug(s, 5 * T, 6 * T, 10 * T, 9 * T, SHUT_BLUE, CLOTH_CREAM)
    items = [(rod_rack(), 7, 3, 1, 1, 'Moro\'s rods'), (stove(), 8, 3, 1, 1, None),
             (table(48, None), 6, 7, 2, 1, None), (chair('r'), 5, 7, 1, 1, None), (chair('l'), 8, 7, 1, 1, None),
             (pod(), 11, 7, 3, 1, 'The cargo pod'), (dummy(), 13, 9, 1, 1, 'Training dummy'), (barrel(), 1, 9, 1, 1, None),
             (chest(30), 3, 9, 1, 1, None)]
    beds = [('Moro', 1, 3), ("Tav'rin", 12, 3)]
    return s, W, H, door, items, beds


def room_corvin():
    W, H, door = 11, 9, 5
    s = shell(W, H, door, WALL_CREAM, pat_boards(5), WOOD, pat_planks(4), [6], seed=6, curtain=CLOTH_PLUM)
    frame_pic(s, 2 * T + 4, 26, 26, 20, CLOTH_PLUM)
    rug(s, 3 * T, 5 * T, 7 * T, 7 * T, CLOTH_PLUM, CLOTH_GOLD)
    items = [(desk(48), 3, 3, 2, 1, 'Corvin\'s ledger desk'), (chair('u'), 4, 4, 1, 1, None),
             (crate_s(), 1, 6, 1, 1, None), (crate_s(16), 1, 7, 1, 1, None), (crate_s(), 2, 7, 1, 1, 'Crates of stock'),
             (mirror(), 9, 6, 1, 1, 'Corvin\'s mirror'), (coat_rack(), 9, 7, 1, 1, None), (plant(9), 7, 3, 1, 1, None)]
    beds = [('Corvin', 8, 3)]
    return s, W, H, door, items, beds


ROOMS = {'el_wren': ("Wren's cottage", room_wren), 'el_okko': ("Okko's cabin", room_okko),
         'el_garo': ("Old Garo's cottage", room_garo), 'el_ilvessa': ("Elder Ilvessa's house", room_ilvessa),
         'el_bow': ("Moro and Tav'rin's house", room_bow), 'el_corvin': ("Corvin's loft", room_corvin)}


def build(key):
    title, make = ROOMS[key]
    s, W, H, door, items, beds = make()
    grid = [['#'] * W for _ in range(H)]
    for y in range(3, H - 1):
        for x in range(1, W - 1):
            grid[y][x] = '.'
    grid[H - 1][door] = 'u'
    canvas = s.image()
    L = G.Layer()
    looks = []
    for sp, x, y, w, h, look in items:
        im = sp.image() if hasattr(sp, 'image') else sp
        L.add(im, (x + w / 2) * T, (y + h) * T - 1, shadow=True)
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                assert grid[yy][xx] == '.', ('furniture overlaps', key, look, xx, yy)
                grid[yy][xx] = '#'
        if look:
            looks.append([look, x + w // 2, y + h])
    bed_list = []
    for who, x, y in beds:
        for yy in range(y, y + 3):
            for xx in (x, x + 1):
                assert grid[yy][xx] == '.', ('bed overlaps', key, who, xx, yy)
        bed_list.append([who, x, y])
    L.draw(canvas)
    canvas = light_pass(canvas, grid, W, H, door, items, key)
    # the cabin beds themselves are props the game draws (so a sleeper lies under the covers)
    grid_s = [''.join(r) for r in grid]
    canvas.convert('RGB').save(os.path.join(OUT, 'int_%s.png' % key))
    L.top.save(os.path.join(OUT, 'int_%s_top.png' % key))
    open(os.path.join(OUT, 'int_%s_tiles.txt' % key), 'w').write('\n'.join(grid_s) + '\n')
    return dict(key=key, title=title, W=W, H=H, door=door, beds=bed_list, looks=looks)


WINDOWS = {'el_wren': [2, 6], 'el_okko': [3, 8], 'el_garo': [2], 'el_ilvessa': [3, 9], 'el_bow': [5, 9], 'el_corvin': [6]}
GLOWS = {'el_wren': [(9, 3)], 'el_okko': [(1.5, 3)], 'el_garo': [(6.5, 3)], 'el_ilvessa': [(1, 3)], 'el_bow': [(8, 3)],
         'el_corvin': [(4, 3)]}


def windows_of(key):
    return key


def light_pass(canvas, grid, W, H, door, items, key):
    """Depth for a room: ambient occlusion where the floor meets walls and furniture, the low sun coming through the
    windows in long amber shafts slanting east, and a warm pool round the stove, the fire or the desk lamp."""
    a = np.array(canvas.convert('RGBA')).astype(np.float32)
    Hp, Wp = a.shape[:2]
    Y, X = np.mgrid[0:Hp, 0:Wp]
    solid = np.zeros((Hp, Wp), bool)
    for ty, row in enumerate(grid):
        for tx, ch in enumerate(row):
            if ch == '#':
                solid[ty * T:(ty + 1) * T, tx * T:(tx + 1) * T] = True
    floor = ~solid & (Y >= 3 * T - 2) & (Y < (H - 1) * T) & (X >= T) & (X < (W - 1) * T)
    # occlusion: distance to the nearest wall or furniture, in art pixels, rounded into bands (no dithering)
    from scipy import ndimage
    dist = ndimage.distance_transform_cdt(~solid, metric='chessboard').astype(np.float32)
    occ = np.select([dist <= 3, dist <= 7, dist <= 12], [0.70, 0.82, 0.92], 1.0)
    # the floor is darker toward the front of the room, away from the windows
    depth = 1.0 - 0.10 * np.clip((Y - 3 * T) / max(1, (H - 4) * T), 0, 1)
    shade = np.where(floor, occ * depth, 1.0)
    # sun shafts: from each window, down across the floor and leaning east (the sun is low in the west)
    warm = np.zeros((Hp, Wp), np.float32)
    for wx in WINDOWS.get(key, []):
        x0, x1 = wx * T + 9, wx * T + 39
        for y in range(3 * T, (H - 1) * T):
            k = y - 3 * T
            lo, hi = x0 + int(k * 0.55), x1 + int(k * 0.55)
            fade = 1.0 - k / max(1.0, (H - 4) * T * 1.15)
            if fade <= 0:
                break
            band = 0.30 if (k // 6) % 7 else 0.22
            warm[y, max(0, lo):min(Wp, hi)] = np.maximum(warm[y, max(0, lo):min(Wp, hi)], band * fade)
        # the mullions' shadow lines in the shaft
        for y in range(3 * T, (H - 1) * T):
            k = y - 3 * T
            mx = x0 + 15 + int(k * 0.55)
            if 0 <= mx < Wp:
                warm[y, mx:mx + 2] *= 0.3
    for gx, gy in GLOWS.get(key, []):
        cx, cy = gx * T + T // 2, (gy + 1) * T + 6
        d = np.maximum(np.abs(X - cx), np.abs(Y - cy) * 1.4) + 0.4 * np.minimum(np.abs(X - cx), np.abs(Y - cy) * 1.4)
        warm = np.maximum(warm, np.select([d < 22, d < 40, d < 62], [0.34, 0.22, 0.10], 0.0))
    inside = (X >= T) & (X < (W - 1) * T) & (Y >= 10) & (Y < (H - 1) * T)
    warm = np.where(floor, warm, np.where(inside, warm * 0.5, 0.0))
    rgb = a[..., :3] * shade[..., None]
    sun = np.array([255, 196, 120], np.float32)
    rgb = rgb + (sun - rgb) * (warm[..., None] * 0.55) + rgb * warm[..., None] * 0.35
    a[..., :3] = np.clip(rgb, 0, 255)
    return Image.fromarray(a.astype(np.uint8))


def door_spots():
    """Where each house's front door is on the village map: the tiles of its doormat, from the house pictures."""
    import buildings3 as B3
    placed = {p['name']: p for p in json.load(open(os.path.join(ROOT, 'tools', 'everlight_data', 'tidelight_placed.json')))}
    make = {'bow': B3.bow_house, 'garo': lambda: B3.garo_house()[0], 'wren': lambda: B3.wren_house()[0],
            'okko': lambda: B3.okko_house()[0], 'ilvessa': B3.ilvessa_hull}
    out = {}
    reds = {tuple(c) for c in B2.CLOTH_RED}
    for name, f in make.items():
        im = f(); a = np.array(im)
        m = np.zeros(a.shape[:2], bool)
        for c in reds:
            m |= (a[..., 0] == c[0]) & (a[..., 1] == c[1]) & (a[..., 2] == c[2]) & (a[..., 3] > 0)
        if name == 'ilvessa':                   # the doormat is under the middle; its flags are red too
            keep = np.zeros_like(m); keep[140:152, im.width // 2 - 12:im.width // 2 + 12] = True
            m &= keep
        else:
            keep = np.zeros_like(m); keep[im.height - 50:, :] = True
            m &= keep
        ys, xs = np.nonzero(m)
        p = placed[name]
        left, top = p['foot'][0] - im.width // 2, p['foot'][1] - im.height
        x0, x1 = (left + xs.min()) / T, (left + xs.max()) / T
        row = int((top + ys.mean()) // T)
        tiles = list(range(int(x0 + .25), int(x1 - .25) + 1))
        out[name] = dict(tiles=tiles, row=row)
    # Corvin's loft: up the ladder on the right of his stall (sec_village_b.py draws the ladder 3.5 tiles right of
    # the stall's middle, its foot on the stall's foot row)
    c = placed['corvin']
    out['corvin'] = dict(tiles=[int(c['foot'][0] / T + 3.5)], row=int(c['foot'][1] / T) - 1)
    return out


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    rooms = [build(k) for k in ROOMS]
    doors = door_spots()
    json.dump(dict(rooms=rooms, doors=doors), open(os.path.join(OUT, 'int_rooms.json'), 'w'), indent=1)
    b, c = bed_cabin(CLOTH_TEAL)
    b.save(os.path.join(ROOT, 'art', 'lunar', 'bed_cabin.png')); c.save(os.path.join(ROOT, 'art', 'lunar', 'bed_cabin_blanket.png'))
    print('rooms:', ', '.join(r['key'] for r in rooms)); print('doors:', doors)
