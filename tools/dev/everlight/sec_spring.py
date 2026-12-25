"""Wellspring Farm. A small holding between the woods and the cold spring.

Run this script, then install.py and tools/build.py. The outdoor tiles
are also the collision, fishing and planting map. Bounds are half open.
"""

import json
from pathlib import Path

from PIL import Image

import afterglow
import ecology
import interiors as I
import loam
import make_sector as M
import natural
import rafters
import river
import tile_edges
from settlers import sprite

OUT = Path(M.OUT)
T = 24
W, H = 92, 70
# Side clearings stay green until you dig them. A machine can go in any bed.
FIELDS = [(15, 32, 33, 47), (62, 32, 77, 44)]
MEADOWS = [(9, 17, 18, 26), (60, 48, 78, 57)]
TREES = [
    (23, 11),
    (29, 9),
    (31, 13),
    (79, 18),
    (83, 21),
    (81, 25),
    (13, 12),
    (10, 9),
    (8, 41),
    (11, 45),
    (29, 63),
    (23, 65),
]
BRIDGES = [(49, 27, 56, 30), (39, 50, 42, 56), (17, 51, 20, 57)]
DOCK = (44, 19, 48, 21)
STAIRS = [(61, 13, 63, 17)]
YARD = [
    (7, 15, 35, 30),
    (16, 8, 35, 24),
    (13, 29, 36, 50),
    (37, 18, 45, 70),
    (35, 26, 74, 31),
    (58, 27, 80, 60),
    (59, 18, 71, 27),
    (42, 16, 60, 25),
    (16, 47, 22, 61),
    (13, 49, 42, 51),
    (35, 3, 68, 18),
    (55, 22, 61, 30),
    *[(x - 2, y - 5, x + 3, y + 2) for x, y in TREES],
]


class Spring:
    def terrain(self):
        cells = [list('F' * W) for _ in range(H)]

        def fill(k, *rects):
            for x0, y0, x1, y1 in rects:
                assert 0 <= x0 < x1 <= W and 0 <= y0 < y1 <= H
                for row in cells[y0:y1]:
                    row[x0:x1] = [k] * (x1 - x0)

        # A broad central valley flanked by copses. Two folds in the woods
        # separate the high spring from the house and yard below.
        fill(
            'g',
            (9, 12, 35, 32),
            (7, 15, 82, 46),
            (5, 19, 10, 27),
            (4, 21, 8, 25),
            (8, 9, 20, 23),
            (8, 7, 13, 12),
            (13, 8, 24, 24),
            (18, 7, 33, 17),
            (22, 5, 27, 14),
            (26, 6, 32, 12),
            (33, 12, 35, 20),
            (68, 11, 79, 29),
            (74, 9, 79, 17),
            (71, 13, 82, 21),
            (79, 16, 86, 29),
            (82, 19, 88, 24),
            (81, 28, 85, 40),
            (78, 37, 88, 48),
            (5, 34, 17, 48),
            (9, 43, 84, 51),
            (11, 48, 26, 54),
            (23, 48, 49, 56),
            (7, 47, 13, 53),
            (4, 50, 12, 55),
            (58, 49, 82, 59),
            (74, 49, 84, 55),
            (63, 57, 74, 62),
            (65, 60, 70, 64),
            (49, 48, 66, 62),
            (45, 48, 57, 64),
            (33, 50, 47, 66),
            (36, 64, 44, 68),
            (24, 54, 37, 63),
            (15, 54, 35, 61),
            (10, 55, 21, 59),
            (18, 57, 32, 67),
            (21, 64, 27, 68),
            (14, 57, 25, 62),
        )
        fill(
            't',
            (9, 12, 16, 16),
            (10, 16, 18, 25),
            (9, 24, 13, 28),
            (9, 35, 13, 44),
            (25, 58, 33, 66),
            (35, 59, 39, 64),
            (77, 12, 80, 25),
            (80, 19, 85, 26),
            (56, 47, 68, 60),
            (71, 44, 82, 52),
            (52, 58, 56, 64),
            (48, 57, 54, 62),
        )
        fill(
            'F',
            (69, 10, 73, 16),
            (33, 11, 38, 15),
            (34, 15, 37, 16),
            (67, 14, 70, 16),
            (7, 29, 11, 32),
            (7, 32, 9, 35),
            (83, 31, 88, 35),
            (84, 36, 87, 39),
            (26, 63, 28, 68),
            (46, 62, 50, 68),
            (58, 60, 63, 65),
        )
        # Spring head. The lip is several tiles wide and opens onto a lawn
        # with its own flight of cedar steps on the east side of the water.
        fill(
            'g',
            (38, 6, 66, 14),
            (41, 4, 61, 8),
            (47, 3, 57, 6),
            (56, 5, 64, 11),
            (37, 8, 42, 13),
            (65, 9, 68, 15),
            (40, 11, 66, 17),
        )
        fill(
            'k',
            (36, 11, 42, 15),
            (38, 12, 45, 16),
            (42, 13, 47, 17),
            (45, 13, 58, 17),
            (57, 12, 60, 16),
            (58, 13, 65, 17),
            (64, 12, 69, 15),
            (66, 11, 70, 14),
        )
        fill(
            'w',
            (49, 6, 56, 11),
            (47, 7, 52, 10),
            (53, 8, 57, 10),
            (48, 9, 54, 12),
            (50, 11, 54, 13),
            (54, 10, 56, 11),
        )
        fill('~', (50, 13, 54, 17))
        fill('=', *STAIRS)
        # A still reach for casting, then narrower runs under the main
        # bridge. A second bend holds the big lower fishing pool.
        fill(
            'w',
            (47, 17, 57, 23),
            (45, 18, 58, 22),
            (46, 21, 55, 24),
            (49, 23, 56, 25),
            (50, 24, 55, 32),
            (49, 31, 54, 34),
            (48, 33, 53, 36),
            (47, 35, 51, 38),
            (46, 37, 50, 41),
            (47, 40, 52, 43),
            (48, 42, 54, 45),
            (50, 44, 55, 49),
            (48, 47, 54, 51),
            (46, 49, 52, 53),
            (43, 50, 49, 54),
            (37, 51, 45, 55),
            (33, 52, 38, 56),
            (31, 53, 36, 57),
            (27, 54, 34, 58),
            (24, 53, 31, 59),
            (23, 52, 29, 58),
            (19, 53, 26, 56),
            (17, 52, 23, 56),
            (10, 52, 18, 56),
            (7, 51, 13, 55),
            (3, 50, 9, 54),
            (0, 51, 6, 54),
        )
        fill('b', *BRIDGES, DOCK)
        # Field roads keep the whole width of each deck walkable.
        fill(
            'p',
            (39, 56, 42, 68),
            (39, 68, 41, 70),
            (40, 59, 43, 64),
            (39, 43, 42, 50),
            (38, 36, 41, 45),
            (37, 29, 40, 37),
            (38, 32, 41, 40),
            (34, 27, 49, 30),
            (30, 26, 38, 29),
            (25, 25, 32, 28),
            (25, 21, 28, 27),
            (23, 23, 30, 25),
            (21, 24, 25, 26),
            (18, 25, 22, 27),
            (13, 26, 19, 28),
            (12, 27, 15, 30),
            (11, 29, 13, 37),
            (40, 19, 44, 21),
            (40, 20, 43, 23),
            (41, 22, 44, 27),
            (56, 27, 65, 30),
            (62, 26, 68, 29),
            (65, 23, 68, 27),
            (57, 29, 60, 36),
            (56, 35, 59, 42),
            (57, 39, 60, 48),
            (57, 45, 63, 47),
            (60, 45, 69, 47),
            (68, 45, 72, 46),
            (59, 21, 61, 28),
            (59, 19, 62, 22),
            (61, 17, 63, 20),
            (61, 10, 63, 13),
            (59, 9, 62, 11),
            (58, 9, 60, 10),
            (35, 47, 40, 49),
            (32, 48, 37, 50),
            (28, 49, 34, 51),
            (17, 49, 28, 51),
            (17, 57, 20, 60),
            (19, 59, 23, 61),
            (21, 59, 25, 60),
            (42, 59, 50, 61),
            (49, 58, 54, 60),
            (53, 56, 59, 59),
            (56, 47, 59, 57),
        )
        # Keep one narrow opening at the southern warp.
        fill('F', (36, 67, 39, 70), (41, 67, 44, 70), (4, 54, 7, 55))
        for y in (19, 20):
            assert ''.join(cells[y][40:49]) == 'ppppbbbbw'
        for x0, y0, x1, y1 in BRIDGES:
            assert all(cells[y][x] == 'b' for y in range(y0, y1) for x in range(x0, x1))
        return cells, tile_edges.paint(cells)


def landscape():
    cells, cls, canvas, clear = M.base(
        'springfarm', 81, layout=Spring(), bridge_boxes=BRIDGES + [DOCK], stair_boxes=STAIRS, keep_clear=YARD
    )
    canvas = natural.vary_ground(canvas, cls, 81)
    M.ground_detail(canvas, cls, 81)
    for rect in FIELDS:
        loam.field(canvas, rect)
    layer = M.R.Layer()
    ecology.forest(layer, cls, 81)
    M.props(layer, cls, 81, clear=clear, grass=(1, 4))
    natural.natural_props(layer, cls, 81, clear=clear, grass=(1,))
    M.G2.place_tall_grass(layer, cls, 81, clear)
    ecology.shore(layer, cls, 81, clear)

    # Clutter is excluded from the lanes, log bridge and fishing banks.
    # Reserve real foot tiles wherever a solid prop touches the ground.
    def put(key, x, y, width=1, *, mirror=False):
        if not width and cells[y][x] not in 'gt':
            return
        art = sprite(key)
        if mirror:
            art = art.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        fx = x * T + (width or 1) * T // 2
        layer.add(art, fx, y * T + 22, shadow=width > 0)
        for tx in range(x, x + width):
            assert (tx, y) not in M.BLOCKS and cells[y][tx] in 'gt', (key, tx, y, cells[y][tx])
            M.BLOCKS.add((tx, y))

    lights = []
    for x, y, flip in [
        (35, 25, True),
        (44, 24, False),
        (57, 26, True),
        (38, 50, False),
        (42, 57, True),
        (72, 26, False),
        (63, 17, False),
        (16, 50, True),
        (60, 47, True),
    ]:
        put('lamp', x, y, mirror=flip)
        lights.append((x * T + (6 if flip else 18), y * T - 12, 37, (255, 162, 83), 0.42))
    for key, x, y, w in [
        # Spring and approach
        ('willow', 45, 8, 1),
        ('bench', 42, 9, 2),
        ('cedar', 40, 10, 1),
        ('fern', 44, 11, 0),
        ('blossom', 59, 7, 1),
        ('cedar', 64, 9, 1),
        ('willow', 58, 11, 1),
        ('bench', 41, 18, 2),
        ('willow', 39, 19, 1),
        ('tackle', 39, 23, 1),
        ('cedar', 36, 20, 1),
        ('fern', 36, 21, 0),
        ('bole', 34, 17, 1),
        # West yard
        ('blossom', 20, 22, 1),
        ('roses', 23, 22, 1),
        ('planter', 31, 23, 1),
        ('bees', 16, 14, 2),
        ('citrus', 9, 14, 1),
        ('citrus', 19, 16, 1),
        ('scarecrow', 14, 31, 1),
        ('mossrock', 8, 37, 2),
        ('bole', 10, 39, 1),
        ('blossom', 9, 47, 1),
        ('citrus', 14, 48, 1),
        # Shed and eastern smallholding
        ('woodpile', 72, 23, 2),
        ('cart', 69, 24, 2),
        ('blossom', 74, 22, 1),
        ('grain', 71, 24, 1),
        ('scarecrow', 76, 31, 1),
        ('citrus', 79, 36, 1),
        ('citrus', 81, 39, 1),
        ('citrus', 79, 42, 1),
        ('cedar', 43, 34, 1),
        ('willow', 55, 38, 1),
        ('mossrock', 60, 40, 2),
        ('blossom', 79, 54, 1),
        ('bench', 72, 58, 2),
        ('pots', 74, 58, 1),
        # Broad pool and southern woods
        ('willow', 33, 51, 1),
        ('bench', 28, 48, 2),
        ('pots', 30, 48, 1),
        ('willow', 22, 57, 1),
        ('grain', 21, 51, 1),
        ('bole', 20, 62, 1),
        ('cedar', 34, 59, 1),
        ('tackle', 38, 57, 1),
        ('bench', 35, 57, 2),
        ('blossom', 47, 58, 1),
        ('bees', 52, 53, 2),
        ('sign', 38, 61, 1),
        ('citrus', 35, 62, 1),
        ('bole', 44, 63, 1),
        ('mossrock', 50, 56, 2),
        ('fern', 45, 33, 0),
    ]:
        put(key, x, y, w)
    for y, group in [
        (12, [48, 54]),
        (11, [63]),
        (23, [56]),
        (30, [16, 18, 20, 25, 27, 29]),
        (31, [63, 65, 71, 73]),
        (47, [20, 22, 24, 30, 32, 66, 68, 70, 72]),
        (45, [74, 76]),
        (15, [10, 12, 14]),
        (25, [73, 75, 77]),
        (60, [30, 32, 63, 65]),
        (58, [61, 63, 65, 67]),
    ]:
        for x in group:
            put('fence', x, y, 2)
    for x, y in [
        (20, 23),
        (25, 29),
        (32, 23),
        (35, 18),
        (39, 21),
        (58, 21),
        (58, 22),
        (63, 18),
        (82, 38),
        (73, 24),
        (61, 27),
        (25, 60),
        (44, 57),
        (46, 58),
        (40, 17),
        (59, 8),
    ]:
        put('roses', x, y, 0)
    for i, (x, y) in enumerate(
        [
            (16, 31),
            (15, 31),
            (24, 30),
            (22, 30),
            (30, 31),
            (13, 33),
            (31, 48),
            (20, 16),
            (10, 16),
            (13, 14),
            (24, 22),
            (26, 29),
            (34, 23),
            (38, 17),
            (39, 22),
            (41, 17),
            (40, 21),
            (43, 21),
            (44, 23),
            (46, 17),
            (57, 17),
            (56, 23),
            (58, 23),
            (55, 32),
            (50, 58),
            (58, 59),
            (69, 25),
            (74, 23),
            (71, 26),
            (72, 29),
            (63, 30),
            (66, 47),
            (59, 54),
            (70, 58),
            (15, 51),
            (21, 50),
            (28, 51),
            (31, 51),
            (35, 51),
            (36, 51),
            (43, 57),
            (47, 55),
            (42, 11),
            (41, 9),
            (46, 8),
            (58, 10),
            (63, 10),
            (65, 10),
            (35, 60),
            (37, 63),
        ]
    ):
        put(('daisies', 'bells', 'fern')[i % 3], x, y, 0)
    # Corner markers around the grassy growing ground.
    for x0, y0, x1, y1 in MEADOWS:
        for x in (x0 - 1, x1):
            for y in (y0 - 1, y1):
                if cells[y][x] in 'gt' and (x, y) not in M.BLOCKS:
                    put('daisies', x, y, 0)
    for x, y in [
        (49, 8),
        (55, 9),
        (48, 18),
        (56, 20),
        (52, 23),
        (51, 32),
        (50, 42),
        (47, 51),
        (31, 55),
        (25, 54),
        (15, 53),
        (8, 52),
    ]:
        assert cells[y][x] == 'w', (x, y)
        layer.add(sprite('lotus'), x * T + 11, y * T + 10, shadow=False)
    layer.add(rafters.farmhouse(), int(28.25 * T), 23 * T)
    layer.add(rafters.barn(), int(65.5 * T), 24 * T)
    lights.extend([(27 * T, 22 * T, 55, (254, 160, 82), 0.27), (68 * T, 22 * T, 44, (255, 162, 83), 0.25)])
    afterglow.draw(canvas, layer)
    canvas = M.R.add_lights(canvas, lights)
    M.save(canvas, 'springfarm', cells, layer)
    river.current_mask(canvas, cls).save(OUT / 'springfarm_water.png', optimize=True)


def farmhouse():
    w, h, door = 19, 13, 9
    s = I.shell(
        w,
        h,
        door,
        I.WALL_SAGE,
        I.pat_boards(6),
        I.WOOD,
        I.pat_planks(6),
        [3, 9, 13],
        seed=85,
        curtain=I.CLOTH_RED,
    )
    I.rug(s, 6 * T, 5 * T + 2, 12 * T, 8 * T + 2, I.CLOTH_TEAL, I.CLOTH_CREAM)
    I.rug(s, 8 * T, 10 * T, 11 * T, 11 * T + 12, I.CLOTH_RED, I.DARKWOOD)
    I.frame_pic(s, 7 * T, 24, 24, 18, I.CLOTH_GREEN)
    I.wall_maps(s, 11 * T + 6, 26, 1, 52)
    items = [
        (I.fireplace(56), 1, 3, 2, 1, None),
        (I.log_pile(4), 3, 3, 2, 1, None),
        (I.armchair(I.CLOTH_RED), 2, 6, 1, 1, None),
        (I.shelf(48, 64, 'books', 11), 5, 3, 2, 1, None),
        (I.plant(56, True), 10, 3, 1, 1, None),
        (I.desk(54, True, True), 11, 4, 3, 1, None),
        (I.table(48, I.CLOTH_CREAM), 8, 6, 2, 1, None),
        (I.chair('r'), 7, 6, 1, 1, None),
        (I.chair('l'), 10, 6, 1, 1, None),
        (I.shelf(48, 52, 'jars', 23), 1, 10, 2, 1, None),
        (I.plant(13), 7, 11, 1, 1, None),
        (I.boots(), 11, 11, 1, 1, None),
        (I.plant(8, True), 17, 10, 1, 1, None),
        (I.mirror(), 15, 3, 1, 1, None),
        (I.stove(), 17, 3, 1, 1, None),
    ]
    return s, w, h, door, items, [('Farm', 14, 5)]


def workshop():
    w, h, door = 16, 12, 8
    s = I.shell(w, h, door, I.LOGS, I.pat_logs(7), I.DARKWOOD, I.pat_planks(7), [3, 11], seed=86)
    I.axe_rack(s, 6 * T + 4, 28)
    I.nets(s, 13 * T + 2, 24, 40, 25)
    I.rug(s, 6 * T, 8 * T, 10 * T, 10 * T, I.CLOTH_GREEN, I.DARKWOOD)
    items = [
        (I.workbench(), 6, 4, 3, 1, None),
        (I.shelf(48, 57, 'jars', 6), 1, 3, 2, 1, None),
        (I.log_pile(5), 3, 3, 2, 1, None),
        (I.barrel(), 10, 3, 1, 1, None),
        (I.rod_rack(), 13, 4, 2, 1, None),
        (I.rope_coil(), 12, 5, 1, 1, None),
        (I.chest(42, I.WOOD), 2, 5, 2, 1, None),
        (I.crate_s(), 1, 5, 1, 1, None),
        (I.crate_s(), 1, 9, 1, 1, None),
        (I.barrel(), 2, 9, 1, 1, None),
        (I.plant(10, True), 14, 10, 1, 1, None),
        (I.stove(), 9, 3, 1, 1, None),
    ]
    return s, w, h, door, items, []


def rooms():
    for key, title, fn, windows, lights in [
        ('el_farmhouse', 'Wellspring Farmhouse', farmhouse, [3, 9, 13], [(1.5, 3), (12, 4), (17, 3)]),
        ('el_farmshed', 'Wellspring Shed', workshop, [3, 11], [(9, 3)]),
    ]:
        I.ROOMS[key] = (title, fn)
        I.WINDOWS[key] = windows
        I.GLOWS[key] = lights
        yield I.build(key)


if __name__ == '__main__':
    landscape()
    loam.dug(False).save(OUT / 'spring_soil.png')
    loam.dug(True).save(OUT / 'spring_soil_wet.png')
    loam.dug(False, dome=True).save(OUT / 'dome_soil.png')
    loam.dug(True, dome=True).save(OUT / 'dome_soil_wet.png')
    (OUT / 'spring_rooms.json').write_text(
        json.dumps({'rooms': list(rooms()), 'fields': FIELDS, 'meadows': MEADOWS, 'trees': TREES}, indent=1)
        + '\n',
        encoding='utf-8',
        newline='\n',
    )
