"""Everlight Falls (Zachary, 29 Nov 2026): the twilight planet the Great Storm hid, in nine walkable sectors.
It replaces the first Tidelight map. The first sector keeps the area key "tidelight", so the shuttle, the jump-map
stop, the arrival scene and saved games all carry on working; its title is now "Everlight Falls".

    tidelight   Everlight Falls, the village (11 Dec redo, option B "Where the Waters Meet"): the falls come down a
                cliff into a pool in the north-west, their stream meets the east stream below the square and the two
                run south as one river; the shuttle apron, the homes, the gardens (150 x 100)
    sunward     The Sunward Road (11 Dec): west of the village, drying to scrub, scorched ground, a sun-rock gap and
                the glass flats, to the Glare's waystone (110 x 60)
    upperlake   Upper Lake: the lake, the northwest islet and Flower Hill (88 x 64)
    timber      Timber Reach: the logging loop and the spring hollow (96 x 56)
    nightfall   Nightfall Forest: the dark side, with the ravines and the Warden's clearing (96 x 56)
    warden      The Warden's Hollow: the Warden's crystal on its dais, up a trail from Nightfall's clearing (44 x 32)

The maps are painted pictures, not tiles: tools/dev/everlight/ paints each sector from Zachary's plans and
install.py copies them to art/lunar/floor_<key>.png (+ walls_<key>.png, empty, and walls_<key>_top.png, the tree tops
and roofs drawn in front of characters). This file only lays out what the game needs on top: which tiles you can walk
on (read from the same plans, tools/everlight_data/<key>_tiles.txt), the houses' solid footprints, the warps between
sectors, the shuttle, things to look at, forage and zones. These areas are not in bake_floor.AREA_FLOORS, so the
build never rebakes their pictures.

Exits (11 Dec redo; trailheads where a path ends at the forest or the map edge):
    Everlight, the stair beside the falls and on up through the trees (51-52, 0)  <->  Upper Lake, the village stair
        at the south edge (24-25, 63)
    Everlight, the road east along the stream (149, 36-38)  <->  Timber Reach, west edge (0, 27-28)
    Everlight, the Sunward Road out west (0, 55-57)  <->  the Sunward Road, east edge (109, 29-31)
    Everlight, north-west gate (8-9, 0) <-> Wellspring Farm (tools/spring_farm.py)
    Timber Reach, east edge (95, 27-28)  <->  Nightfall Forest, west edge, the root gate (0, 27-28)
    Nightfall, the trail north out of the clearing (85-86, 3)  <->  the Hollow Ravines, south edge (12-13, 39)
    the Hollow Ravines, east edge (79, 9-10)  <->  the Crystal Seams, west edge (0, 49-50)
    the Crystal Seams, north edge (20-21, 0)  <->  the Warden's Approach, south edge (22-23, 63)
    the Warden's Approach, north edge (23-24, 0)  <->  the Warden's Hollow, south edge (21-22, 31)
    The ward lamps at Nightfall's root gate (4, 25) and in the Hollow (24, 25): the quick way, once you've been.
The Warden's crystal was in Nightfall's clearing (29 Nov); Zachary, 3 Dec: "the warden crystal should be its own map
sector", so it has the Warden's Hollow, up the trail from the clearing.
"""
import json
import os
import random
import re

import numpy as np
from PIL import Image

import survey
from dev.everlight.plan_nightdeep import OBSTACLES
from survey import Room, SIZES

REACH = {}
INSIDE = {}
SIZES.setdefault('bed_cabin', (2, 3, 2))
DATA = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'everlight_data')
SIZES.setdefault('tarp_fighter', (9, 5, 3))
WALK = 'jeukpf'                                   # grass, path, forest floor, bridge, pad (and sand, unused)
# plan tile -> map character. Solid: forest, cliff faces, high rock, water, the waterfall, the ravine hollows.
CHAR = {'F': '#', 'k': '#', 'r': '#', 'd': '#', 'w': 'Y', '~': 'Y',
        'g': 'e', 'h': 'e', 'i': 'e', 't': 'e', 'f': 'e', 'p': 'u', '=': 'u', 'b': 'p',
        's': 'k', 'n': 'k', 'm': 'u'}

# The campfire's seats (30 Nov): [prop, x, y, title]. Logs are three tiles wide; the sitters' tiles are below.
# 11 Dec: the village redo (option B) moved the fire to the middle of the square (tools/dev/everlight/sec_village_b.py FIRE).
FIRE_PROPS = [('log_seat_s', 74, 27, 'Log bench [N]'), ('log_seat_n', 74, 31, 'Log bench [S]'),
              ('stump_e', 73, 29, 'Stump [W]'), ('stump_e', 73, 30, 'Stump [W]'),
              ('stump_w', 77, 29, 'Stump [E]'), ('stump_w', 77, 30, 'Stump [E]')]
FIRE_SEATS = {(74, 27), (75, 27), (76, 27), (74, 31), (75, 31), (76, 31), (73, 29), (73, 30), (77, 29), (77, 30)}
SIZES.update({'tiki_counter': (7, 1, 1), 'log_seat_s': (3, 1, 0), 'log_seat_n': (3, 1, 0), 'stump_e': (1, 1, 0), 'stump_w': (1, 1, 0)})
LANDING = (71, 66)                                # the foot of the shuttle apron, where the shuttle sets you down
PAD = (66, 60)                                    # the apron's top-left tile (10 x 7)
TIKI = (49, 46)                                   # the tiki bar's back row, left tile (7 wide): sec_village_b.py
SUN_GATE = (9, 26)                                # the sunward waystone (the Glare's gate), top-left tile, on the Sunward Road
SUN_GATE_AREA = 'sunward'
SIZES.setdefault('sun_waystone', (1, 2, 1))
WARDEN_AREA = 'warden'
WARDEN = (22, 11)                                 # the Warden's crystal, on its dais in the Warden's Hollow (3 Dec)
SIZE = {'tidelight': (150, 100), 'sunward': (110, 60), 'upperlake': (88, 64), 'timber': (96, 56), 'nightfall': (96, 56), 'warden': (44, 32),
        'nightfall2': (80, 40), 'nightfall3': (56, 60), 'nightfall4': (48, 64)}
TITLE = {'tidelight': 'Everlight Falls', 'sunward': 'The Sunward Road', 'upperlake': 'Upper Lake', 'timber': 'Timber Reach', 'nightfall': 'Nightfall Forest',
         'warden': "The Warden's Hollow", 'nightfall2': 'Nightfall: the Hollow Ravines',
         'nightfall3': 'Nightfall: the Crystal Seams', 'nightfall4': "Nightfall: the Warden's Approach"}
# 4 Dec, Zachary: "kind of like the caverns we should do like different map sectors you have to fight through to get
# to the warden". A fixed chain: Nightfall Forest -> the Hollow Ravines -> the Crystal Seams -> the Warden's
# Approach -> the Warden's Hollow, each with more of the forest's creatures (you can run past them). Once you've
# reached the Warden, the ward lamp at Nightfall's root gate takes you straight to the Hollow and back
# (WARD_LAMPS; main.gd _ward_lamp).
DEEP = ('nightfall2', 'nightfall3', 'nightfall4')
WARD_LAMPS = {'nightfall': (4, 25), 'warden': (24, 25)}

# The village houses (tools/dev/everlight/sec_everlight.py PLACED): who lives where (docs: echo-landing-everlight-cast)
HOUSES = {
    'wren': ("Wren's cottage", "Maps pinned by the door, a coil of climbing rope, boots on the porch."),
    'okko': ("Okko's cabin", "A log cabin with a woodshed and an axe rack. It smells of cut cedar."),
    'garo': ("Old Garo's cottage", "Built into a boulder. Crystals on the sill and horns over the door."),
    'ilvessa': ("Elder Ilvessa's house", "The old colony ship's hull, with the settlers' flags strung across the porch."),
    'bow': ("Moro and Tav'rin's house", "A ship's bow grown into a cabin. Nets drying, a straw training dummy."),
    'bar': ("Moro's stream bar", "Bait, tackle and tea, by the water."),
    'corvin': ("Corvin's stall", "Duskwood furniture, glow lamps and pressed flowers. Everything made on Everlight."),
    'saw': ("Okko's saw shed", "Log stacks, a sawhorse and a bandsaw."),
    'mast': ("The old Collective beacon", "The distress mast that called for years through the storm. Its light still blinks."),
    # 4 Dec, Zachary: "it just doesnt look quite like a villige yet just a couple of houses" (tools/dev/everlight/village.py)
    'hall': ("The meeting hall", "Where the settlers vote, mend nets and eat when the fire is rained out."),
    'store': ("The village storehouse", "Grain, salt, dried fish and seed, kept against the next storm."),
    'hens': ("The hen house", "A little hen house. Someone inside is complaining."),
    'smoke': ("Moro's smokehouse", "Fish curing over duskwood smoke."),
    'cott_w': ("The west cottage", "Built for settlers who never came down."),
    'cott_e': ("The east cottage", "Its family went back up on the last shuttle before the storm."),
    'cott_l': ("The lane cottage", "Kept ready for whoever comes next."),
    'shed': ("The garden shed", "Tools for the community gardens."),
}


def grid(key):
    rows = [ln.rstrip('\n') for ln in open(os.path.join(DATA, key + '_tiles.txt')) if ln.strip()]
    return rows


def falls_contacts(floor):
    """The village walk code 'u' covers both gravel and painted flagstones."""
    # Sample the actual partial paving of dev/everlight/square.py. Its
    # irregular ends and the sand through the middle vary from tile to tile.
    path = os.path.join(DATA, '..', '..', 'art', 'lunar', 'floor_tidelight.png')
    with Image.open(path) as image:
        rgb = np.asarray(image.convert("RGB"))[1::3, 1::3]
    dyes = "845144 995f48 af7751 c59262 d5a470 e2b77e efc98e f5dda5 ffe8b9"
    stone = np.zeros(rgb.shape[:2], bool)
    for ink in dyes.split():
        stone |= (rgb == list(bytes.fromhex(ink))).all(axis=2)
    w, h = SIZE['tidelight']
    paved = stone.reshape(h, 8, w, 8).sum(axis=(1, 3)) >= 30
    # The inlaid hearth shares the stone footing.
    paved[26:33, 71:80] = True
    ground = np.array([list(row) for row in floor])
    codes = np.full(ground.shape, 'e')
    codes[(ground == 'u') & paved] = '.'
    codes[ground == 'e'] = 'l'
    codes[ground == 'p'] = 'b'
    codes[ground == 'f'] = 'd'
    return ["".join(row) for row in codes]


def occluded(key):
    """Tiles where a baked canopy or roof would cover a head or torso.
    The character stands at art offset (12,18), 24 art px per tile.
    The two samples also protect the shorter forage sprites.
    """
    path = os.path.join(DATA, '..', '..', 'art', 'lunar', 'walls_%s_top.png' % key)
    with Image.open(path) as im:
        alpha = np.asarray(im.getchannel('A')) > 127
    w, h = SIZE[key]
    assert alpha.shape == (h * 24, w * 24), ('top dimensions', key)
    over = np.pad(alpha, ((24, 0), (0, 0)))
    # Face and belt to shoe, sampled independently. Ignore wisps.
    covered = np.zeros((h, w), bool)
    for y in (0, 18):
        tiles = over[y:y+24*h].reshape(h, 24, w, 24)
        covered |= tiles[:, 4:22, :, 5:19].mean(axis=(1, 3)) > .20
    return {(int(x), int(y)) for y, x in zip(*np.nonzero(covered))}


def lay(T, key):
    rows = grid(key)
    W, H = SIZE[key]
    assert len(rows) == H and all(len(r) == W for r in rows), ('tile grid size', key)
    for y in range(H):
        for x in range(W):
            T.F[y][x] = CHAR.get(rows[y][x], '#')
    return rows


def fill(T, x0, y0, x1, y1, ch):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            T.F[y][x] = ch


def link(g, a, at_tiles, arrive_a, b, bt_tiles, arrive_b):
    """Step-on exits between two sectors: walking onto any of a's tiles lands you at arrive_b on b, and back."""
    for x, y in at_tiles:
        g['A'][a].warps.append([x, y, b, arrive_b[0], arrive_b[1]])
    for x, y in bt_tiles:
        g['A'][b].warps.append([x, y, a, arrive_a[0], arrive_a[1]])


def reach(T, start):
    """Tiles you can walk to in this sector from start (exits are not followed)."""
    from collections import deque
    seen, q = {start}, deque([start])
    while q:
        x, y = q.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if (nx, ny) not in seen and 0 <= nx < T.W and 0 <= ny < T.H and T.F[ny][nx] in WALK and T.obj[ny][nx] == ' ':
                seen.add((nx, ny)); q.append((nx, ny))
    return seen


def look(T, ok, title, x, y, rad=40):
    """A thing to look at, moved to the nearest tile you can stand on if (x, y) is in water or rock."""
    if (int(x), int(y)) not in ok:
        x, y = min(ok, key=lambda t: (t[0] - x) ** 2 + (t[1] - y) ** 2)
    T.thing('look', title, 'Look', x, y, rad)


def scatter(T, n, ok, box, rnd, avoid):
    """n walkable tiles inside box whose floor is in ok, spread out, away from paths and the avoid set."""
    x0, y0, x1, y1 = box
    picks, tries = [], 0
    while len(picks) < n and tries < 4000:
        tries += 1
        x, y = rnd.randint(x0, x1), rnd.randint(y0, y1)
        if T.F[y][x] not in ok or (x, y) in avoid or T.obj[y][x] != ' ' or (x, y) not in REACH[T.key]:
            continue
        if any(abs(x - px) + abs(y - py) < 5 for px, py in picks):
            continue
        if any(T.F[y + dy][x + dx] == 'u' for dx in (-1, 0, 1) for dy in (-1, 0, 1)):
            continue
        picks.append((x, y))
    assert len(picks) == n, ('no room for forage', T.key, box)
    avoid.update(picks)
    return picks


def build(g):
    survey.WALKABLE = WALK
    rooms = {}
    for key in ('tidelight', 'sunward', 'upperlake', 'timber', 'nightfall', 'warden') + DEEP:
        W, H = SIZE[key]
        T = Room(g, key, TITLE[key], W, H)
        lay(T, key)
        rooms[key] = T
    hidden = {key: occluded(key) for key in rooms}
    # Keep original spawn positions and tree IDs when building a world with removable logs.
    # The underlying floor is restored for export once the fixed scenery and creatures are placed.
    # 10 Dec: the boulder piles and thorn thickets can be cleared too (scripts/roadblock.gd), so their tiles are
    # held the same way.
    under_logs = []
    for key, obstacles in OBSTACLES.items():
        for kind, x, y, *size in obstacles:
            cells = []
            if kind in ('log', 'vlog'):
                cells = [(x + (step if kind == 'log' else 0), y + (step if kind == 'vlog' else 0)) for step in range(size[0])]
            elif kind in ('boulders', 'bramble'):
                cells = [(tx, ty) for ty in range(y, size[1]) for tx in range(x, size[0])]
            for tx, ty in cells:
                room = rooms[key]
                under_logs.append((room, tx, ty, room.F[ty][tx]))
                room.F[ty][tx] = '#'
    E, U, TR, N, WH = rooms['tidelight'], rooms['upperlake'], rooms['timber'], rooms['nightfall'], rooms['warden']

    SW = rooms['sunward']
    # ---- Everlight Falls: the shuttle apron (11 Dec redo: the bridges and the stair beside the falls are walkable
    # in the painted tile grid itself)
    fill(E, PAD[0], PAD[1], PAD[0] + 9, PAD[1] + 6, 'f')
    # the houses' solid footprints (the walls and porches: the roofs behind them are drawn in front of you instead)
    placed = json.load(open(os.path.join(DATA, 'tidelight_placed.json')))
    HOUSE_SPOTS = []
    FOOT = {}
    for p in placed:
        fx, fy = p['foot'][0] / 24.0, p['foot'][1] / 24.0
        w, h = p['w'] / 24.0, p['h'] / 24.0
        if p['name'] == 'mast':
            x0, x1, y0, y1 = int(fx - .5), int(fx), int(fy) - 1, int(fy) - 1
        else:
            x0, x1 = int(fx - w / 2 + .5), int(fx + w / 2 - .5)
            y0, y1 = int(fy - h * .55), int(fy - .6)
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                if E.F[y][x] in WALK:
                    E.F[y][x] = '#'
        HOUSE_SPOTS.append((p['name'], fx - .5, y1 + 1))
        FOOT[p['name']] = (x0, y0, x1, y1)
    # the village's smaller pieces (4 Dec, village.py): the well, signposts, gardens, lamp posts, the cart, woodpiles,
    # barrels, benches and planters are solid on their tiles; some can be looked at
    VILLAGE_LOOKS = []
    for piece in json.load(open(os.path.join(DATA, 'tidelight_solid.json'))):
        for x, y in piece['tiles']:
            if E.F[y][x] in WALK:
                E.F[y][x] = '#'
        if piece['look']:
            xs = [t[0] for t in piece['tiles']]; ys = [t[1] for t in piece['tiles']]
            VILLAGE_LOOKS.append((piece['look'], (min(xs) + max(xs)) / 2.0, max(ys) + 1))
    # the front doors (tools/dev/everlight/interiors.py found them on the house pictures): a short path up the porch
    # steps to the door, which you step onto to go in
    inside = json.load(open(os.path.join(DATA, 'rooms.json')))
    for name, d in inside['doors'].items():
        y1 = FOOT[name][3] if name in FOOT and name != 'corvin' else d['row']
        for x in d['tiles']:
            for y in range(d['row'], y1 + 1):
                E.F[y][x] = 'u'
    fill(U, 24, 60, 26, 63, 'u')                  # Upper Lake: the village stair at the south edge, down to Everlight
    E.prop('tarp_fighter', PAD[0] + 1, PAD[1] - 1, 'The shuttle', 'shuttle', 'Fly home')
    # the Sunward Road's bench, water barrels and signpost (tools/dev/everlight/sec_sunward.py)
    shade = json.load(open(os.path.join(DATA, 'sunward_solid.json')))
    for piece in shade:
        for x, y in piece['tiles']:
            SW.F[y][x] = '#'
    fill(WH, WARDEN[0] - 1, WARDEN[1], WARDEN[0] + 1, WARDEN[1] + 1, '#')    # the Warden crystal's pedestal is solid
    # The campfire (30 Nov): log benches north and south of the stone ring and two stumps each side, so the village
    # sits down to supper (main.gd SEATS; art by tools/dev/everlight/fire_seats.py). The ring itself is solid.
    for name, x, y, title in FIRE_PROPS:
        E.prop(name, x, y, title, 'seat', 'Sit', door=True)
    fill(E, 74, 29, 76, 30, '#')
    # Moro's stream bar (11 Dec, Zachary: a tiki bar "he can actually stand behind"): the back shelf is painted on
    # row 46 (solid, tidelight_solid.json), Moro stands on row 47, and the counter is this prop on row 48, drawn in
    # depth order so it hides his legs (tools/dev/everlight/tiki_bar.py)
    E.prop('tiki_counter', TIKI[0], TIKI[1] + 2, "Moro's stream bar", 'look', 'Look')
    REACH['tidelight'] = rE = reach(E, LANDING)
    assert (TIKI[0] + 3, TIKI[1] + 1) in rE, 'bar entrance blocked'
    REACH['upperlake'] = rU = reach(U, (25, 60))
    REACH['sunward'] = rS = reach(SW, (106, 30))
    REACH['timber'] = rT = reach(TR, (2, 27))
    N2, N3, N4 = rooms['nightfall2'], rooms['nightfall3'], rooms['nightfall4']
    for (lk, (lx, ly)) in WARD_LAMPS.items():          # the ward lamps stand on their tiles
        fill(rooms[lk], lx, ly, lx, ly, '#')
    REACH['nightfall'] = rN = reach(N, (2, 27))
    REACH['warden'] = rW = reach(WH, (21, 29))
    REACH['nightfall2'] = r2 = reach(N2, (12, 37))
    REACH['nightfall3'] = r3 = reach(N3, (2, 49))
    REACH['nightfall4'] = r4 = reach(N4, (22, 61))
    E.keep_clear(LANDING[0] - 2, LANDING[1] - 1, LANDING[0] + 2, LANDING[1])
    for name, hx, hy in HOUSE_SPOTS:
        look(E, rE, HOUSES[name][0], hx, hy, 34)
    for title, lx, ly in VILLAGE_LOOKS:
        look(E, rE, title, lx, ly, 30)
    E.thing('look', 'Campfire', 'Look', 75, 29.5, 30)
    look(E, rE, 'Fishing spot: the stream', 41.5, 34, 40)
    look(E, rE, 'The falls', 42, 16, 40)
    look(E, rE, 'Where the streams meet', 53, 53, 50)
    E.t.zones += [['The square', 62, 22, 88, 36], ['The meeting hall', 68, 10, 82, 21],
                  ["Okko's saw shed", 130, 40, 142, 49], ["Corvin's stall", 88, 33, 97, 42], ["Moro's stream bar", 46, 42, 58, 54],
                  ['The shuttle apron', 60, 57, 78, 68], ['The falls', 18, 0, 60, 27], ['Cedar Rise', 34, 60, 50, 72],
                  ["Settlers' Row", 76, 62, 112, 80], ['The north bank', 76, 37, 130, 43], ['The meadows', 28, 72, 100, 99],
                  ['The sunward edge', 0, 30, 24, 80], ['Everlight Falls', 0, 0, 149, 99]]
    # ---- the Sunward Road (11 Dec; tools/dev/everlight/sec_sunward.py): west of the village, to the Glare's waystone
    for piece in shade:
        if piece['look']:
            xs, ys = zip(*piece['tiles'])
            look(SW, rS, piece['look'], (min(xs)+max(xs)) / 2.0, max(ys)+1, 25)
    look(SW, rS, 'The sun-rock gap', 60, 28, 60)
    look(SW, rS, 'The glass flats', 30, 40, 60)
    look(SW, rS, 'Lookout', 89, 19, 40)
    SW.t.zones += [['The glass flats', 0, 0, 46, 59], ['The sun-rock gap', 48, 0, 70, 59], ['The last trees', 84, 0, 109, 59],
                   ['The Sunward Road', 0, 0, 109, 59]]

    # ---- Upper Lake
    look(U, rU, 'Fishing spot: Upper Lake', 44, 30, 40)
    look(U, rU, 'Flower Hill', 66, 46, 60)
    U.t.zones += [['Flower Hill', 52, 34, 87, 63], ['The northwest islet', 4, 6, 30, 22], ['Upper Lake', 0, 0, 87, 63]]

    # ---- Timber Reach and Nightfall
    look(TR, rT, 'The spring hollow', 60, 40, 50)
    TR.t.zones += [['Timber Reach', 0, 0, 95, 55]]
    look(N, rN, 'The root gate', 6, 26, 40)
    look(N, rN, 'The split cedar', 26, 19, 40)
    look(N, rN, 'Fungus ravine', 36, 36, 60)
    look(N, rN, 'Violet seam', 51, 33, 50)
    look(N, rN, 'The trail north, deeper into Nightfall', 85.5, 6, 40)
    look(N, rN, 'Ward lamp', WARD_LAMPS['nightfall'][0] + 0.5, WARD_LAMPS['nightfall'][1] + 1, 30)
    N.t.zones += [["The Warden's clearing", 78, 8, 94, 24], ['Nightfall Forest', 0, 0, 95, 55]]
    # ---- the Warden's Hollow (3 Dec; tools/dev/everlight/plan_warden.py, sec_warden.py)
    look(WH, rW, 'Precursor crystal', WARDEN[0], WARDEN[1] + 2, 40)
    assert min(abs(x - WARDEN[0]) + abs(y - WARDEN[1]) for x, y in rW) <= 3, 'cannot get near the Warden'
    WH.keep_clear(WARDEN[0] - 2, WARDEN[1] + 2, WARDEN[0] + 2, WARDEN[1] + 4)
    look(WH, rW, 'Dark hollow', 9.5, 22, 40)
    look(WH, rW, 'Dark hollow', 33.5, 21, 40)
    WH.t.zones += [["The Warden's dais", 15, 5, 29, 17], ["The Warden's Hollow", 0, 0, 43, 31]]
    look(WH, rW, 'Ward lamp', WARD_LAMPS['warden'][0] + 0.5, WARD_LAMPS['warden'][1] + 1, 30)
    # ---- the deep sectors (4 Dec; tools/dev/everlight/plan_nightdeep.py, sec_nightdeep.py)
    look(N2, r2, 'The stone bridge', 39, 19.5, 50)
    look(N2, r2, 'The chasm', 30, 12, 50)
    look(N3, r3, 'Crystal seam', 16, 18, 50)
    look(N3, r3, 'Waterfall', 44, 33, 50)
    look(N3, r3, 'Log bridge', 29.5, 48, 40)
    look(N4, r4, 'Standing stones', 20, 30, 50)
    look(N4, r4, 'The causeway', 22, 12, 40)
    N2.t.zones += [['The stone bridge', 32, 15, 47, 23], ['The Hollow Ravines', 0, 0, 79, 39]]
    N3.t.zones += [['The Crystal Seams', 4, 2, 52, 30], ['The basin', 0, 30, 55, 59]]
    N4.t.zones += [['The ring of stones', 6, 20, 42, 40], ["The Warden's Approach", 0, 0, 47, 63]]

    # ---- the ways between the sectors
    link(g, 'tidelight', [(51, 0), (52, 0)], (52, 3), 'upperlake', [(24, 63), (25, 63)], (25, 60))
    link(g, 'tidelight', [(149, 36), (149, 37), (149, 38)], (147, 37), 'timber', [(0, 27), (0, 28)], (2, 27))
    link(g, 'tidelight', [(0, 55), (0, 56), (0, 57)], (2, 56), 'sunward', [(109, 29), (109, 30), (109, 31)], (107, 30))
    link(g, 'timber', [(95, 27), (95, 28)], (93, 27), 'nightfall', [(0, 27), (0, 28)], (2, 27))
    link(g, 'nightfall', [(85, 3), (86, 3)], (85, 6), 'nightfall2', [(12, 39), (13, 39)], (12, 37))
    link(g, 'nightfall2', [(79, 9), (79, 10)], (77, 9), 'nightfall3', [(0, 49), (0, 50)], (2, 49))
    link(g, 'nightfall3', [(20, 0), (21, 0)], (20, 2), 'nightfall4', [(22, 63), (23, 63)], (22, 61))
    link(g, 'nightfall4', [(23, 0), (24, 0)], (23, 2), 'warden', [(21, 31), (22, 31)], (21, 28))
    for (T, x, y) in ((E, 51, 0), (E, 52, 0), (E, 149, 36), (E, 149, 37), (E, 149, 38), (E, 0, 55), (E, 0, 56), (E, 0, 57),
                      (SW, 109, 29), (SW, 109, 30), (SW, 109, 31), (U, 24, 63), (U, 25, 63),
                      (TR, 0, 27), (TR, 0, 28), (TR, 95, 27), (TR, 95, 28), (N, 0, 27), (N, 0, 28),
                      (N, 85, 3), (N, 86, 3), (WH, 21, 31), (WH, 22, 31), (N2, 12, 39), (N2, 13, 39),
                      (N2, 79, 9), (N2, 79, 10), (N3, 0, 49), (N3, 0, 50), (N3, 20, 0), (N3, 21, 0),
                      (N4, 22, 63), (N4, 23, 63), (N4, 23, 0), (N4, 24, 0)):
        assert T.F[y][x] in WALK, ('exit on a solid tile', T.key, x, y, T.F[y][x])
        assert (x, y) in REACH[T.key], ('cannot walk to the exit', T.key, x, y)

    # ---- inside the houses (29 Nov; tools/dev/everlight/interiors.py paints them). Each has a cabin bed for whoever
    # lives there, so they sleep in it (build.py sleep_spot), and things to look at.
    owner_of = {'el_wren': 'wren', 'el_okko': 'okko', 'el_garo': 'garo', 'el_ilvessa': 'ilvessa', 'el_bow': 'bow',
                'el_corvin': 'corvin'}
    INSIDE.clear()
    for room in inside['rooms']:
        key, W, H, dx = room['key'], room['W'], room['H'], room['door']
        TITLE[key] = room['title']
        SIZE[key] = (W, H)
        R_ = Room(g, key, room['title'], W, H)
        rows = grid(key)
        assert len(rows) == H and all(len(r) == W for r in rows), ('room grid size', key)
        for y in range(H):
            for x in range(W):
                R_.F[y][x] = {'#': '#', '.': 'f', 'u': 'u'}[rows[y][x]]
        for who, bx, by in room['beds']:
            R_.prop('bed_cabin', bx, by, "%s's bed" % who, door=True)
        rooms[key] = R_
        d = inside['doors'][owner_of[key]]
        ex = (d['tiles'][0], (FOOT[owner_of[key]][3] if owner_of[key] in FOOT and owner_of[key] != 'corvin' else d['row']) + 1)
        link(g, 'tidelight', [(x, d['row']) for x in d['tiles']], ex, key, [(dx, H - 1)], (dx, H - 2))
        REACH[key] = reach(R_, (dx, H - 2))
        for title, lx, ly in room['looks']:
            look(R_, REACH[key], title, lx, ly, 30)
        R_.t.zones += [[room['title'], 0, 0, W - 1, H - 1]]
        INSIDE[key] = dict(R=R_, W=W, H=H, door=dx, outside=ex, beds=room['beds'])
        assert ex in REACH['tidelight'], ('the way out of %s lands nowhere' % key, ex)

    # ---- trees you can chop (29 Nov): duskwood out on the grass, nightwood in Nightfall, gloak past it. Each blocks only its trunk
    # tile, and stands with open ground all round it so it can never cut a way off. They grow back (main.gd).
    def scene_spots(area):
        """Where heart events, story scenes, festivals and dates put people in this area (4 Dec: a nightwood trunk
        had landed on Tav'rin's walk in his 8-heart event)."""
        pts = set()
        for f in ('heart_events.gd', 'story_scenes.gd', 'festival_data.gd', 'spouse_data.gd'):
            src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'scripts', f)).read()
            for part in re.split(r'"area": ', src)[1:]:
                if part.startswith('"%s"' % area):
                    pts |= {(int(x), int(y)) for x, y in re.findall(r'\[\s*(\d+),\s*(\d+)', part)}
                    pts |= {(int(x), int(y)) for x, y in re.findall(r'"[^"]+",\s*(\d+),\s*(\d+)', part)}
        return pts
    # The map keeps a felling date for each species and trunk location.
    # Paint around those fixed sites, then check them against the actual
    # scenery. A changed lane must not silently move every following tree.
    with open(os.path.join(DATA, 'harvest_trees.json'), encoding='utf-8') as f:
        trees = json.load(f)
    for kind, area, x, y in trees:
        T = rooms[area]
        key = (area, x, y)
        assert (x,y) not in hidden[area], ('tree behind scenery', key)
        assert T.F[y][x] == ('e' if kind == 'duskwood' else 'k'), ('tree ground', key)
        for ty in range(y-1,y+2):
            for tx in range(x-1,x+2):
                assert T.F[ty][tx] in 'ek' and T.obj[ty][tx] == ' ' and (tx,ty) in REACH[area], ('tree access', key, tx, ty)
        busy = {(int(th[4][0] // 16), int(th[4][1] // 16)) for th in T.things}
        busy |= {(w[0], w[1]) for w in T.t.warps}
        busy |= scene_spots(area)
        assert all(abs(x-bx)+abs(y-by) >= 4 for bx,by in busy), ('tree at a story or action spot', key)
        assert not any(T.F[ty][tx] in 'upf' or (tx,ty) in busy
                       for ty in range(y-5,y) for tx in range(x-1,x+2)), ('tree across a path', key)
        T.F[y][x] = '#'
    g['TREES'] = trees
    for _, area, x, y in trees:
        REACH[area].discard((x, y))
        hidden[area].update((x+dx, y+dy) for dx in (-1, 0, 1) for dy in range(-6, 0))

    # ---- the villagers' days (docs: echo-landing-everlight-cast). Each stop is the nearest free tile you can walk to,
    # never on a doorstep, a look spot, an exit or another villager's spot. Mornings start at home, evenings end
    # there; they sleep in their own beds (build.py adds the bed stop at their bedtime). Weekends differ: Wren goes
    # walking, the saw shed and the stall shut on Sunday, Moro takes Tav'rin fishing, and on Saturday night the whole
    # village sits round the fire.
    home = {'Wren': 'el_wren', 'Okko': 'el_okko', 'Garo': 'el_garo', 'Ilvessa': 'el_ilvessa', 'Moro': 'el_bow',
            "Tav'rin": 'el_bow', 'Corvin': 'el_corvin'}
    door = {name: (int(round(hx)), int(hy)) for name, hx, hy in HOUSE_SPOTS}
    taken = {}

    def blocked_in(T):
        out = set()
        for th in T.things:
            tx, ty = int(th[4][0] // 16), int(th[4][1] // 16)
            out.update((tx + dx, ty + dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1))
        for w in T.t.warps:
            out.update((w[0] + dx, w[1] + dy) for dx in range(-2, 3) for dy in range(-2, 3))
        for p_ in T.props:                         # beds: their tiles and the row in front of the foot
            out.update((xx, yy) for xx in range(p_[1], p_[1] + p_[3]) for yy in range(p_[2], p_[2] + p_[4] + 1))
        return out
    BLOCK = {k: blocked_in(rooms[k]) | hidden.get(k, set()) for k in rooms}
    # The bar's back aisle belongs to Moro, even on fishing mornings.
    BLOCK['tidelight'].update((x, TIKI[1]+1) for x in range(TIKI[0], TIKI[0]+7))
    BLOCK['tidelight'].update((LANDING[0] + dx, LANDING[1] + dy) for dx in range(-2, 3) for dy in range(-1, 1))
    for k in INSIDE:                                # indoors, things are close together: only keep off the looks
        BLOCK[k] = {(int(th[4][0] // 16), int(th[4][1] // 16)) for th in rooms[k].things} | \
                   {(w[0], w[1]) for w in rooms[k].t.warps} | {(w[0], w[1] - 1) for w in rooms[k].t.warps} | \
                   {(xx, yy) for p_ in rooms[k].props for xx in range(p_[1], p_[1] + p_[3]) for yy in range(p_[2], p_[2] + p_[4] + 1)}

    def stand(area, x, y, who):
        if area.endswith('!'):                               # a spot on the station, in today's coordinates (build.py moved)
            return x, y
        if area == 'tidelight' and ((x, y) in FIRE_SEATS or (x, y) == (TIKI[0] + 3, TIKI[1] + 1)):   # a fire seat, or behind the bar: exactly
            assert taken.get((area, x, y), who) == who, ('two on one fire seat', who, x, y)
            taken[(area, x, y)] = who
            return x, y
        T = rooms[area]
        ok = [t for t in REACH[area] if t not in BLOCK[area] and taken.get((area,) + t, who) == who and T.obj[t[1]][t[0]] == ' ']
        t = min(ok, key=lambda t: ((t[0] - x) ** 2 + (t[1] - y) ** 2, t))
        assert (t[0] - x) ** 2 + (t[1] - y) ** 2 <= 36, ('no room to stand near', area, x, y)
        taken[(area,) + t] = who
        return t

    def front(name, dx=0):
        x, y = door[name]
        return 'tidelight', (x + dx, y + 1)

    def inside(who, where='middle'):
        k = home[who]
        I = INSIDE[k]
        if where == 'table':                        # by the room's table: the middle of the floor, a row down
            return k, (I['W'] // 2, I['H'] // 2 + 1)
        return k, (I['W'] // 2 + (2 if who == "Tav'rin" else 0), I['H'] - 3)

    def out(x, y):
        return 'tidelight', (x, y)

    # each villager's own seat at the fire (FIRE_SEATS): the north log faces the camera, the south log its back
    seat = {who: out(*t) for who, t in {'Corvin': (74, 27), "Tav'rin": (76, 27), 'Wren': (73, 29), 'Garo': (73, 30),
                                        'Okko': (77, 29), 'Ilvessa': (77, 30), 'Moro': (75, 31)}.items()}
    SAW, STALL, BAR = out(136, 48), front('corvin'), out(TIKI[0] + 3, TIKI[1] + 1)     # Moro behind his counter
    # 10 Dec: the village's new buildings and gardens get used. Moro sees to the smokehouse fire before the bar
    # opens; Ilvessa keeps the village's records on the meeting hall's porch; Garo keeps an eye on the village garden
    # in the afternoons; Okko splits firewood by the community gardens after work; Wren sketches the allotments in
    # the evening; Corvin checks the storehouse after closing, and on Sundays.
    HALL, STORE, SMOKE = front('hall'), front('store'), front('smoke')
    VILLAGE_GARDEN, ALLOTMENTS_N, WOODPILE_E = out(111, 83), out(91, 51), out(128, 42)
    # 11 Dec redo: Wren sketches the village from Cedar Rise and the falls from the pool's east bank; Tav'rin drills
    # on the dry ground by his house and in the late morning looks out along the Sunward Road
    SKETCH_VILLAGE, SKETCH_FALLS, DRILL, SUNWARD_LOOK = out(42, 64), out(43, 17), out(12, 49), out(5, 53)
    week = {
        # who: [(time, (area, (x, y)), face, act)]; before the first stop they are where they slept (in bed)
        "Wren": [("07:00", inside('Wren', 'table'), "u", "eat"), ("08:00", SKETCH_VILLAGE, "u", "work"),
                 ("12:30", out(70, 33), "d", "eat"), ("13:30", SKETCH_FALLS, "l", "work"),     # lunch on the square (4 Dec)
                 ("18:00", seat['Wren'], "r", "eat"), ("19:30", ALLOTMENTS_N, "u", "work"), ("21:30", inside('Wren'), "u", "idle")],
        "Okko": [("07:00", inside('Okko', 'table'), "u", "eat"), ("08:00", SAW, "u", "work"),
                 ("12:00", seat['Okko'], "l", "eat"), ("13:00", SAW, "u", "work"),
                 ("18:00", seat['Okko'], "l", "eat"), ("19:30", WOODPILE_E, "l", "work"), ("21:00", inside('Okko'), "u", "idle")],
        "Moro": [("06:00", SMOKE, "u", "idle"), ("08:00", BAR, "d", "work"),       # the bar opens at 8 (3 Dec)
                 ("18:00", seat['Moro'], "u", "eat"), ("19:00", BAR, "d", "work"), ("22:00", inside('Moro'), "u", "idle")],
        "Garo": [("08:00", inside('Garo', 'table'), "d", "eat"), ("10:00", out(146, 35), "r", "work"),
                 ("13:00", inside('Garo', 'table'), "d", "eat"), ("15:30", VILLAGE_GARDEN, "u", "work"),
                 ("18:00", seat['Garo'], "u", "eat"), ("20:30", inside('Garo'), "u", "idle")],
        "Ilvessa": [("07:00", front('mast'), "u", "work"), ("10:00", HALL, "u", "work"),
                    ("12:00", inside('Ilvessa', 'table'), "d", "eat"), ("14:00", front('mast'), "u", "work"),
                    ("18:00", seat['Ilvessa'], "u", "eat"), ("20:00", inside('Ilvessa'), "u", "idle")],
        "Corvin": [("08:00", inside('Corvin', 'table'), "u", "eat"), ("08:45", STALL, "d", "work"),
                   ("12:30", out(80, 33), "u", "eat"), ("13:15", STALL, "d", "work"), ("18:00", seat['Corvin'], "d", "eat"),
                   ("19:30", STORE, "u", "work"), ("21:30", inside('Corvin'), "u", "idle")],
        "Tav'rin": [("07:00", DRILL, "r", "work"), ("11:00", SUNWARD_LOOK, "l", "idle"),
                    ("13:00", inside("Tav'rin", 'table'), "d", "eat"), ("14:00", DRILL, "r", "work"),
                    ("18:00", seat["Tav'rin"], "d", "eat"), ("19:00", out(60, 66), "l", "idle"), ("21:30", inside("Tav'rin"), "u", "idle")],
    }
    days = {
        # Wren goes walking at weekends: Flower Hill, the northwest islet, Timber Reach; home late
        "Wren": [({"days": [5, 6]}, "23:00", [("08:00", ('upperlake', (66, 46)), "d", "work"), ("12:00", ('upperlake', (14, 14)), "r", "eat"),
                                              ("15:00", ('timber', (60, 40)), "u", "work"), ("19:30", seat['Wren'], "r", "eat"),
                                              ("22:00", inside('Wren'), "u", "idle")])],
        # Sunday the saw shed is shut: a lie-in, the fire, the bar
        "Okko": [({"days": [6]}, None, [("09:00", inside('Okko', 'table'), "u", "eat"), ("11:00", seat['Okko'], "l", "idle"),
                                         ("14:00", out(55, 51), "d", "eat"), ("18:00", seat['Okko'], "l", "eat"), ("21:00", inside('Okko'), "u", "idle")]),
                 ({"days": [5]}, "23:00", None)],
        # weekends: Moro takes Tav'rin fishing on the stream, then the bar
        "Moro": [({"days": [5, 6]}, "23:00", [("07:00", out(41, 33), "l", "idle"), ("12:00", BAR, "d", "work"),
                                               ("18:00", seat['Moro'], "u", "eat"), ("22:00", inside('Moro'), "u", "idle")])],
        "Tav'rin": [({"days": [5, 6]}, "23:00", [("07:00", out(41, 37), "l", "work"), ("12:30", inside("Tav'rin", 'table'), "d", "eat"),
                                                  ("14:00", DRILL, "r", "work"), ("18:00", seat["Tav'rin"], "d", "eat"),
                                                  ("19:00", out(60, 66), "l", "idle"), ("22:00", inside("Tav'rin"), "u", "idle")])],
        # Sunday Corvin counts the week's takings in his loft, then sees what Moro's selling
        "Corvin": [({"days": [6]}, None, [("09:00", inside('Corvin', 'table'), "u", "work"), ("11:00", STORE, "u", "work"),
                                           ("13:00", out(69, 27), "u", "eat"),
                                           ("18:00", seat['Corvin'], "d", "eat"), ("21:30", inside('Corvin'), "u", "idle")]),
                   ({"days": [5]}, "23:00", None)],
        "Garo": [({"days": [5]}, "23:00", None)],
        "Ilvessa": [({"days": [5]}, "23:00", None)],
    }
    # ---- once the story opens things up (30 Nov; docs: echo-landing-everlight-cast, "Later")
    # The shuttle: they wait on the apron, then are at the station's Gate 2 (people take the shuttle off-screen, as
    # the game has no shuttle ride for residents), and the same back. Station spots are in today's coordinates ("!").
    APRON = out(LANDING[0] + 3, LANDING[1] - 1)
    days["Tav'rin"].append((
        # The Ward done (the Warden goes home): on Saturdays Tav'rin takes the shuttle to spar with Vzz'ket at the
        # cavern gate, eats with him in the mess, and is back for the fire
        {"days": [5], "flags": ["warden_home"]}, "23:00",
        [("07:00", inside("Tav'rin", 'table'), "d", "eat"), ("08:30", APRON, "u", "idle"),
         ("09:00", ('west!', (23, 29)), "r", "idle"), ("09:30", ('mine!', (10, 27)), "l", "work"),
         ("13:00", ('mess!', (15, 11)), "u", "eat"), ("14:00", ('mine!', (10, 27)), "l", "work"),
         ("16:30", ('west!', (23, 29)), "l", "idle"), ("17:00", APRON, "d", "idle"),
         ("18:00", seat["Tav'rin"], "d", "eat"), ("19:30", seat["Tav'rin"], "d", "idle"), ("22:30", inside("Tav'rin"), "u", "idle")]))
    days["Okko"].append((
        # Okko's timber reaches the station (the Warden's Kindling bundle): on Saturdays he takes the shuttle and spends
        # the day at Tobbin's workshop on the Promenade, talking wood
        {"days": [5], "flags": ["timber_trade"]}, "23:00",
        [("07:00", inside('Okko', 'table'), "u", "eat"), ("08:00", APRON, "u", "idle"),
         ("08:30", ('west!', (25, 29)), "r", "idle"), ("09:00", ('main!', (103, 118)), "l", "idle"),
         ("12:00", ('mess!', (14, 12)), "u", "eat"), ("13:00", ('main!', (103, 118)), "l", "idle"),
         ("16:30", ('west!', (25, 29)), "l", "idle"), ("17:00", APRON, "d", "idle"),
         ("18:00", seat['Okko'], "l", "eat"), ("19:30", seat['Okko'], "l", "idle"), ("22:30", inside('Okko'), "u", "idle")]))
    # After the Warden goes home: Corvin keeps a stall on the station's Concourse on Wednesdays (his shop opens
    # there: main.gd SHOP_AT), and Wren spends Thursdays mapping the station
    days['Corvin'].append((
        {"days": [2], "flags": ["warden_home"]}, None,
        [("07:30", inside('Corvin', 'table'), "u", "eat"), ("08:15", out(LANDING[0] + 5, LANDING[1] - 1), "u", "idle"),
         ("08:30", ('west!', (26, 30)), "r", "idle"), ("09:00", ('main!', (120, 80)), "d", "work"),
         ("12:30", ('mess!', (12, 12)), "u", "eat"), ("13:15", ('main!', (120, 80)), "d", "work"),
         ("17:00", ('west!', (26, 30)), "l", "idle"), ("17:30", out(LANDING[0] + 5, LANDING[1] - 1), "d", "idle"),
         ("18:00", seat['Corvin'], "d", "eat"), ("21:30", inside('Corvin'), "u", "idle")]))
    days['Wren'].append((
        {"days": [3], "flags": ["warden_home"]}, None,
        [("07:00", inside('Wren', 'table'), "u", "eat"), ("08:00", out(LANDING[0] + 5, LANDING[1] - 4), "u", "idle"),
         ("08:30", ('west!', (24, 31)), "r", "idle"), ("09:00", ('main!', (101, 70)), "u", "work"),
         ("11:00", ('main!', (140, 60)), "u", "work"), ("12:30", ('mess!', (18, 12)), "u", "eat"),
         ("13:30", ('lounge!', (30, 10)), "u", "work"), ("16:30", ('west!', (24, 31)), "l", "idle"),
         ("17:00", out(LANDING[0] + 5, LANDING[1] - 4), "d", "idle"), ("18:00", seat['Wren'], "r", "eat"), ("21:30", inside('Wren'), "u", "idle")]))
    # The ward lamps lit along Nightfall's paths: on weekday evenings Tav'rin drills and old Garo keeps watch by the
    # Warden's crystal (in its Hollow since 3 Dec), after supper at the fire. 10 Dec: they go by the ward lamp at the
    # root gate, as you can (main.gd lamp_hop), not the long way through the three deep sectors, which took them the
    # whole evening there and back. It's still a walk of about 50 minutes each way, so they leave the fire at 18:45.
    CLEAR = WARDEN
    days["Tav'rin"].append((
        {"days": [0, 1, 2, 3, 4], "flags": ["ward_lamps"]}, None,
        [st for st in week["Tav'rin"] if st[0] < "18:45"] +
        [("18:45", ('warden', (CLEAR[0] - 4, CLEAR[1] + 4)), "r", "work"), ("21:00", inside("Tav'rin"), "u", "idle")]))
    days["Garo"].append((
        {"days": [0, 1, 2, 3, 4, 6], "flags": ["ward_lamps"]}, None,
        [st for st in week['Garo'] if st[0] < "18:45"] +
        [("18:45", ('warden', (CLEAR[0] + 3, CLEAR[1] + 4)), "l", "work"), ("20:30", inside('Garo'), "u", "idle")]))

    def resolve(who, stops):
        rows = []
        for when, (area, (x, y)), face, act in stops:
            sx, sy = stand(area, x, y, who)
            rows.append((when, area, sx, sy, 26, face, act))
        return rows

    # what they do at each stop: a row of their action sheet (tools/dev/everlight/villager_actions.py)
    JOB = {'Okko': 'chop', 'Moro': 'pour', 'Wren': 'sketch', "Tav'rin": 'drill', 'Garo': 'watch', 'Ilvessa': 'write',
           'Corvin': 'arrange'}
    STREAM = {(41, 33), (41, 37)}                 # fishing spots on the falls' stream (11 Dec redo)

    def action(who, stop):
        when, (area, (x, y)), face, act = stop
        if who in ('Moro', "Tav'rin") and (x, y) in STREAM:
            return 'fish'
        return {'work': JOB[who], 'eat': 'eat'}.get(act)
    sched = {who: resolve(who, stops) for who, stops in week.items()}
    g['EVERLIGHT_ACTIONS'] = {who: [action(who, st) for st in stops] for who, stops in week.items()}
    special = {}
    for who, variants in days.items():
        for when, bed, stops in variants:
            if stops is None:
                # Saturday night round the fire: their usual day until supper, then the fire until late
                stops = [st for st in week[who] if st[0] < "18:00"] + [("18:00", seat[who], "u", "eat"),
                                                                      ("19:30", seat[who], "u", "idle"), ("22:30", inside(who), "u", "idle")]
            v = {"when": when, "stops": [r + (action(who, st) or "",) for r, st in zip(resolve(who, stops), stops)]}
            if bed:
                v["bed"] = bed
            special.setdefault(who, []).append(v)
    # ---- station residents' days out at Everlight (11 Dec; scripts/tidelight_visits.gd). Named spots, each with a few
    # places to stand, so several visitors can share one. The schedule code only knows these names: when the map is
    # redone, keep the names and move the tiles (stand() snaps each to the nearest open tile, as for the villagers,
    # after theirs, so a visitor never takes a villager's spot). The apron is where they wait for the shuttle; "fire"
    # is the campfire's spare seats (FIRE_SEATS that no villager sits on; Artie has the north one on Fridays).
    # Reserve the two personal trips before allocating rotating guests.
    # build.py retains the station segments of these schedules.
    personal = {
        'artie_apron': ('tidelight', 76, 64), 'artie_sketch': ('tidelight', 42, 66),
        'artie_fire': ('tidelight', 75, 27), 'zaas_apron': ('tidelight', 76, 63),
        'zaas_fish': ('upperlake', 50, 33), 'zaas_lunch': ('tidelight', 53, 51),
        'zaas_observe': ('upperlake', 50, 34),
    }
    g['EVERLIGHT_TRIPS'] = {name: (area, *stand(area, x, y, name))
                            for name, (area, x, y) in personal.items()}
    VISIT_SPOTS = {
        'apron': ('tidelight', [(75, 64), (76, 63), (76, 65), (77, 64)], 'u'),
        'stream_bar': ('tidelight', [(50, 51), (53, 52), (56, 50), (57, 48)], 'u'),
        'stream_bank': ('tidelight', [(40, 35), (43, 39), (41, 31), (44, 43)], 'l'),
        'green': ('tidelight', [(64, 28), (86, 28), (65, 34), (85, 34)], 'd'),
        'fire': ('tidelight', [(74, 31), (76, 31)], 'u'),
        'stall': ('tidelight', [(89, 42), (95, 42), (88, 43)], 'u'),
        'saw_shed': ('tidelight', [(134, 48), (139, 48)], 'u'),
        'allotments': ('tidelight', [(90, 59), (97, 59), (85, 57)], 'u'),
        'cedar_rise': ('tidelight', [(40, 64), (44, 66), (38, 68)], 'u'),
        'beacon': ('tidelight', [(61, 64), (64, 65)], 'u'),
        'meadow': ('tidelight', [(44, 84), (58, 88), (76, 93), (86, 90)], 'd'),
        'lake_shore': ('upperlake', [(48, 33), (52, 35), (47, 36)], 'l'),
        'flower_hill': ('upperlake', [(64, 44), (68, 44), (66, 48)], 'd'),
    }
    visits = {}
    for name, (area, slots, face) in VISIT_SPOTS.items():
        visits[name] = [area, [list(stand(area, x, y, 'visit:%s:%d' % (name, i))) for i, (x, y) in enumerate(slots)], face]
    g['TIDELIGHT_VISITS'] = visits
    g['EVERLIGHT_SCHEDULES'] = sched
    g['EVERLIGHT_DAYS'] = special
    g['EVERLIGHT_BEDTIMES'] = {"Garo": "21:30", "Ilvessa": "21:00", "Moro": "22:45", "Wren": "22:30", "Okko": "22:00",
                               "Corvin": "22:30", "Tav'rin": "22:30"}
    g['EVERLIGHT_PEOPLE'] = list(sched)

    # ---- forage that grows back each day (main.gd "forage" things)
    # Exclude scene marks, trees, quests and all scheduled standing
    # places. Coordinates in different maps are unrelated.
    avoid = {k: BLOCK[k] | scene_spots(k) for k in rooms}
    for area, x, y in taken:
        avoid[area].add((x, y))
    rng = {k: random.Random('forage:' + k) for k in rooms}
    for T in rooms.values():
        for w in T.t.warps:
            avoid[T.key].update((w[0] + dx, w[1] + dy) for dx in range(-2, 3) for dy in range(-2, 3))
    forage = []
    forage += [('ember_aster', E, p) for p in scatter(E, 3, 'e', (30, 52, 75, 88), rng[E.key], avoid[E.key])]
    forage += [('sun_lily', E, p) for p in scatter(E, 2, 'e', (20, 30, 60, 52), rng[E.key], avoid[E.key])]
    forage += [('sun_lily', SW, p) for p in scatter(SW, 2, 'e', (76, 10, 104, 50), rng[SW.key], avoid[SW.key])]
    forage += [('sun_lily', U, p) for p in scatter(U, 3, 'e', (54, 36, 84, 60), rng[U.key], avoid[U.key])]
    # (3 Dec: glow plankton grows in water, not on the grass; Zachary found it "sitting on the ground")
    forage += [('ember_aster', U, p) for p in scatter(U, 2, 'e', (8, 24, 50, 58), rng[U.key], avoid[U.key])]
    forage += [('hardwood', TR, p) for p in scatter(TR, 3, 'e', (5, 5, 90, 50), rng[TR.key], avoid[TR.key])]
    forage += [('resin', TR, p) for p in scatter(TR, 2, 'e', (40, 25, 90, 50), rng[TR.key], avoid[TR.key])]
    forage += [('glow_moss', N, p) for p in scatter(N, 3, 'k', (10, 5, 75, 50), rng[N.key], avoid[N.key])]
    forage += [('resin', N, p) for p in scatter(N, 1, 'k', (10, 5, 75, 50), rng[N.key], avoid[N.key])]
    for item, T, (x, y) in forage:
        T.thing('forage', item, 'Pick', x, y, 22)

    # ---- Nightfall's creatures (the Warden's Hunt): shade crawlers over the night ground, hollow stalkers by the
    # ravines, the gloamhound by the split cedar. They come back each morning; "thin" ones stop coming back once the
    # Hunt bundle is done (main.gd _reset_enemies). Kept well away from the root gate where you arrive.
    # 4 Dec: spread over the chain, more of them and more stalkers the deeper you go, the gloamhound on the Warden's
    # Approach. Each sector's are kept away from where you come in and go out.
    # Keep saved encounter positions stable when a canopy is repainted.
    # A moved obstacle can invalidate a perch. Preserve each legal one
    # first and only then fill gaps from the remaining reachable ground.
    dens = {
        'nightfall': {'hollow_stalker': [(45, 32), (72, 17)], 'shade_crawler': [(77, 25), (57, 18), (43, 42), (52, 9), (38, 36), (14, 28), (21, 23)]},
        'nightfall2': {'hollow_stalker': [(5, 9), (46, 13), (42, 16), (47, 7)], 'shade_crawler': [(55, 14), (70, 3), (66, 30)]},
        'nightfall3': {'hollow_stalker': [(12, 8), (50, 32), (7, 12)], 'shade_crawler': [(31, 5), (39, 18), (13, 53), (24, 48)]},
        'nightfall4': {'gloamhound': [(24, 37)], 'hollow_stalker': [(13, 22), (29, 21), (34, 22)], 'shade_crawler': [(17, 45), (9, 47), (30, 48), (34, 40)]},
    }
    enemies = []
    def place(key, room, rch, ends, crawlers, stalkers, hound=None):
        erng = random.Random('enemy:' + key)
        rows = grid(key)
        def by_hollow(x, y):
            return any(0 <= y + dy < len(rows) and 0 <= x + dx < len(rows[0]) and rows[y + dy][x + dx] == 'd'
                       for dx in range(-3, 4) for dy in range(-3, 4))
        ground = sorted(t for t in rch if room.F[t[1]][t[0]] == 'k' and t not in avoid[key]
                        and all(abs(t[0] - ex) + abs(t[1] - ey) > 9 for ex, ey in ends))
        here = []
        def spread(kind, cands, n, gap):
            picks = []
            cands = cands[:]
            preferred = [p for p in dens[key][kind] if p in cands]
            erng.shuffle(cands)
            cands = preferred + cands
            for t in cands:
                if all(abs(t[0] - p[0]) + abs(t[1] - p[1]) >= gap for p in picks + here):
                    picks.append(t)
                    if len(picks) == n:
                        break
            assert len(picks) == n, ('no room for creatures', key, n)
            here.extend(picks)
            return picks
        if hound:
            spot = min(ground, key=lambda t: (t[0] - hound[0]) ** 2 + (t[1] - hound[1]) ** 2)
            if dens[key]['gloamhound'][0] in ground:
                spot = dens[key]['gloamhound'][0]
            here.append(spot)
            enemies.append(['gloamhound', key, spot[0], spot[1], False])
        for i, (x, y) in enumerate(spread("hollow_stalker", [t for t in ground if by_hollow(*t)], stalkers, 6)):
            enemies.append(['hollow_stalker', key, x, y, i % 2 == 1])
        for i, (x, y) in enumerate(spread("shade_crawler", [t for t in ground if not by_hollow(*t)], crawlers, 6)):
            enemies.append(['shade_crawler', key, x, y, i % 2 == 1])
    place('nightfall', N, rN, [(2, 27), (85, 6)], 7, 2)
    place('nightfall2', N2, r2, [(12, 37), (77, 9)], 3, 4)
    place('nightfall3', N3, r3, [(2, 49), (20, 2)], 4, 3)
    place('nightfall4', N4, r4, [(22, 61), (23, 2)], 4, 3, hound=(24, 30))
    g['EVERLIGHT_ENEMIES'] = enemies
    for room, x, y, floor in under_logs:
        room.F[y][x] = floor

    # The Glare (9 Dec; tools/sunward.py): its waystone. 11 Dec redo: at the end of the Sunward Road, in the last
    # shade under the west cliff, the natural way to the day side. You come back in front of it.
    SW.prop('sun_waystone', SUN_GATE[0], SUN_GATE[1], 'The sunward waystone', 'sun_gate', 'Look')
    g['SUNWARD_GATE'] = [SUN_GATE[0], SUN_GATE[1] + 2]
    g['SUNWARD_GATE_AREA'] = SUN_GATE_AREA
    for key, T in rooms.items():
        g.setdefault('AREA_PROPS', {})[key] = T.props
        g.setdefault('AREA_ROOF_PROPS', {})[key] = []
        g.setdefault('AREA_LIGHTS', {})[key] = []
        g.setdefault('EXTRA_THINGS', []).extend(T.things)
        g.setdefault('LUNAR_EXTRA', {})[TITLE[key]] = key
        g['MAP_PARENT'][key] = ['west', 22, 26]          # on the station map: Gate 2, where the shuttle leaves
    assert E.free(*LANDING, door=True), 'landing blocked'
    g['TIDELIGHT_LANDING'] = list(LANDING)
    g['TIDELIGHT_WARDEN'] = list(WARDEN)
    g['TIDELIGHT_WARDEN_AREA'] = WARDEN_AREA
    return E
