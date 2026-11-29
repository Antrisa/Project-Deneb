"""Everlight Falls (Zachary, 29 Nov 2026): the twilight planet the Great Storm hid, in four walkable sectors.
It replaces the first Tidelight map. The first sector keeps the area key "tidelight", so the shuttle, the jump-map
stop, the arrival scene and saved games all carry on working; its title is now "Everlight Falls".

    tidelight   Everlight Falls, the terraced valley: the village, the falls and the stream, the shuttle apron, a
                logging loop and the Deepwood ravine (192 x 120)
    upperlake   Upper Lake: the lake, the northwest islet and Flower Hill (88 x 64)
    timber      Timber Reach: the logging loop and the spring hollow (96 x 56)
    nightfall   Nightfall Forest: the dark side, with the ravines and the Warden's clearing (96 x 56)

The maps are painted pictures, not tiles: tools/dev/everlight/ paints each sector from Zachary's plans and
install.py copies them to art/lunar/floor_<key>.png (+ walls_<key>.png, empty, and walls_<key>_top.png, the tree tops
and roofs drawn in front of characters). This file only lays out what the game needs on top: which tiles you can walk
on (read from the same plans, tools/everlight_data/<key>_tiles.txt), the houses' solid footprints, the warps between
sectors, the shuttle, things to look at, forage and zones. These areas are not in bake_floor.AREA_FLOORS, so the
build never rebakes their pictures.

Exits (trailheads where a path ends at the forest):
    Everlight, north-west trail (37, 32)  <->  Upper Lake, the village stair at the south edge (24-25, 63)
    Everlight, east trail past the ravine (179-180, 45)  <->  Timber Reach, west edge (0, 27-28)
    Timber Reach, east edge (95, 27-28)  <->  Nightfall Forest, west edge, the root gate (0, 27-28)
The Warden's crystal is in Nightfall's clearing (Zachary, 29 Nov: "warden stays in nightfall").
"""
import json
import os
import random

import survey
from survey import Room, SIZES

REACH = {}
DATA = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'everlight_data')
SIZES.setdefault('tarp_fighter', (9, 5, 3))
WALK = 'jeukpf'                                   # grass, path, forest floor, bridge, pad (and sand, unused)
# plan tile -> map character. Solid: forest, cliff faces, high rock, water, the waterfall, the ravine hollows.
CHAR = {'F': '#', 'k': '#', 'r': '#', 'd': '#', 'w': 'Y', '~': 'Y',
        'g': 'e', 'h': 'e', 'i': 'e', 't': 'e', 'f': 'e', 'p': 'u', '=': 'u', 'b': 'p',
        's': 'k', 'n': 'k', 'm': 'u'}

LANDING = (19, 69)                                # the foot of the shuttle apron, where the shuttle sets you down
WARDEN_AREA = 'nightfall'
WARDEN = (85, 15)                                 # the Warden's crystal, in Nightfall's clearing
SIZE = {'tidelight': (192, 120), 'upperlake': (88, 64), 'timber': (96, 56), 'nightfall': (96, 56)}
TITLE = {'tidelight': 'Everlight Falls', 'upperlake': 'Upper Lake', 'timber': 'Timber Reach', 'nightfall': 'Nightfall Forest'}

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
}


def grid(key):
    rows = [ln.rstrip('\n') for ln in open(os.path.join(DATA, key + '_tiles.txt')) if ln.strip()]
    return rows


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
    return picks


def build(g):
    survey.WALKABLE = WALK
    rnd = random.Random(29)
    rooms = {}
    for key in ('tidelight', 'upperlake', 'timber', 'nightfall'):
        W, H = SIZE[key]
        T = Room(g, key, TITLE[key], W, H)
        lay(T, key)
        rooms[key] = T
    E, U, TR, N = rooms['tidelight'], rooms['upperlake'], rooms['timber'], rooms['nightfall']

    # ---- Everlight Falls: the bridge over the stream, the two stairs up the terraces, the shuttle apron
    fill(E, 40, 55, 43, 56, 'p')
    fill(E, 57, 48, 58, 50, 'u')
    fill(E, 92, 38, 93, 40, 'u')
    fill(E, 14, 63, 23, 69, 'f')
    # the houses' solid footprints (the walls and porches: the roofs behind them are drawn in front of you instead)
    placed = json.load(open(os.path.join(DATA, 'tidelight_placed.json')))
    HOUSE_SPOTS = []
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
    fill(U, 24, 60, 26, 63, 'u')                  # Upper Lake: the village stair at the south edge, down to Everlight
    E.prop('tarp_fighter', 15, 62, 'The shuttle', 'shuttle', 'Fly home')
    fill(E, 36, 31, 38, 33, 'u')
    fill(N, WARDEN[0] - 1, WARDEN[1], WARDEN[0] + 1, WARDEN[1] + 1, '#')     # the Warden crystal's pedestal is solid
    REACH['tidelight'] = rE = reach(E, LANDING)
    REACH['upperlake'] = rU = reach(U, (25, 60))
    REACH['timber'] = rT = reach(TR, (2, 27))
    REACH['nightfall'] = rN = reach(N, (2, 27))
    E.keep_clear(LANDING[0] - 2, LANDING[1] - 1, LANDING[0] + 2, LANDING[1])
    for name, hx, hy in HOUSE_SPOTS:
        look(E, rE, HOUSES[name][0], hx, hy, 34)
    look(E, rE, 'Campfire', 68.5, 69, 34)
    look(E, rE, 'Fishing spot: the stream', 41.5, 57, 40)
    look(E, rE, 'The falls', 38, 30, 60)
    E.t.zones += [['The shuttle apron', 13, 61, 25, 70], ['Lower Landing', 0, 56, 30, 119],
                  ['Bridge Commons', 30, 52, 75, 90], ['Cedar Rise', 55, 12, 112, 52], ['The falls', 15, 0, 55, 30],
                  ['Timber Reach', 108, 25, 150, 90], ['Deepwood ravine', 150, 20, 191, 90], ['Everlight Falls', 0, 0, 191, 119]]

    # ---- the villagers' days (docs: echo-landing-everlight-cast). All in this sector for now: each stop is the
    # nearest free tile you can walk to, never on a doorstep, a look spot or another villager's spot at that hour.
    door = {name: (int(round(hx)), int(hy)) for name, hx, hy in HOUSE_SPOTS}
    blocked = set()
    for th in E.things:
        tx, ty = int(th[4][0] // 16), int(th[4][1] // 16)
        blocked.update((tx + dx, ty + dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1))
    for w in E.t.warps:
        blocked.update((w[0] + dx, w[1] + dy) for dx in range(-2, 3) for dy in range(-2, 3))
    blocked.update((LANDING[0] + dx, LANDING[1] + dy) for dx in range(-2, 3) for dy in range(-1, 1))
    taken = {}

    def stand(x, y, who):
        # a spot belongs to one villager all day (build.py checks no two residents ever share one)
        ok = [t for t in rE if t not in blocked and taken.get(t, who) == who and E.obj[t[1]][t[0]] == ' ']
        t = min(ok, key=lambda t: ((t[0] - x) ** 2 + (t[1] - y) ** 2, t))
        assert (t[0] - x) ** 2 + (t[1] - y) ** 2 <= 36, ('no room to stand near', x, y)
        taken[t] = who
        return t

    def front(name, dx=0):
        x, y = door[name]
        return x + dx, y + 1

    fire = (68, 69)
    seats = [(fire[0] + dx, fire[1] + dy) for dx, dy in ((-2, 0), (2, 0), (0, 2), (-2, 2), (2, 2), (-1, -2), (1, -2))]
    plan = {
        # who: [(time, (x, y), face, act)]; the first one each day is where they slept
        "Wren": [("07:30", front('wren'), "d", "idle"), ("08:30", (35, 42), "l", "work"),
                 ("12:30", (52, 72), "d", "eat"), ("13:30", (60, 40), "u", "work"),
                 ("18:00", seats[0], "r", "eat"), ("20:00", (47, 69), "u", "idle"), ("22:30", front('wren'), "u", "idle")],
        "Okko": [("07:00", front('okko'), "d", "idle"), ("08:00", (111, 59), "u", "work"),
                 ("12:00", seats[1], "l", "eat"), ("13:00", (111, 59), "u", "work"),
                 ("18:00", seats[1], "l", "eat"), ("20:00", (45, 69), "u", "idle"), ("22:00", front('okko'), "u", "idle")],
        "Moro": [("06:00", (42, 58), "u", "work"), ("11:00", front('bar'), "d", "work"),
                 ("18:00", seats[2], "u", "eat"), ("19:00", front('bar'), "d", "work"), ("23:00", front('bow', 2), "u", "idle")],
        "Garo": [("08:00", front('garo'), "d", "idle"), ("10:00", (160, 40), "r", "work"),
                 ("13:00", front('garo'), "d", "eat"), ("16:00", seats[3], "u", "idle"),
                 ("18:00", seats[3], "u", "eat"), ("21:00", front('garo'), "u", "idle")],
        "Ilvessa": [("07:00", front('mast'), "u", "work"), ("10:00", front('corvin', -3), "r", "idle"),
                    ("12:00", front('ilvessa'), "d", "eat"), ("14:00", front('mast'), "u", "work"),
                    ("18:00", seats[4], "u", "eat"), ("20:00", front('ilvessa'), "u", "idle")],
        "Corvin": [("08:30", front('corvin'), "d", "work"), ("12:30", (49, 69), "u", "eat"),
                   ("13:15", front('corvin'), "d", "work"), ("18:00", seats[5], "d", "eat"),
                   ("19:30", (47, 70), "u", "idle"), ("22:00", front('corvin', 2), "u", "idle")],
        "Tav'rin": [("07:00", (58, 59), "r", "work"), ("11:00", (172, 48), "r", "idle"),
                    ("13:00", front('bow', -2), "d", "eat"), ("14:00", (58, 59), "r", "work"),
                    ("18:00", seats[6], "d", "eat"), ("19:00", (66, 71), "r", "idle"), ("22:30", front('bow', -2), "u", "idle")],
    }
    sched = {}
    for who, stops in plan.items():
        out = []
        for when, (x, y), face, act in stops:
            sx, sy = stand(x, y, who)
            out.append((when, 'tidelight', sx, sy, 26, face, act))
        sched[who] = out
    g['EVERLIGHT_SCHEDULES'] = sched
    g['EVERLIGHT_PEOPLE'] = list(sched)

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
    look(N, rN, 'Precursor crystal', WARDEN[0], WARDEN[1] + 1, 40)
    assert min(abs(x - WARDEN[0]) + abs(y - WARDEN[1]) for x, y in rN) <= 3, 'cannot get near the Warden'
    N.keep_clear(WARDEN[0] - 2, WARDEN[1] + 2, WARDEN[0] + 2, WARDEN[1] + 4)
    N.t.zones += [["The Warden's clearing", 78, 8, 94, 24], ['Nightfall Forest', 0, 0, 95, 55]]

    # ---- the ways between the sectors
    link(g, 'tidelight', [(37, 32)], (37, 34), 'upperlake', [(24, 63), (25, 63)], (25, 60))
    link(g, 'tidelight', [(179, 45), (180, 45)], (180, 47), 'timber', [(0, 27), (0, 28)], (2, 27))
    link(g, 'timber', [(95, 27), (95, 28)], (93, 27), 'nightfall', [(0, 27), (0, 28)], (2, 27))
    for (T, x, y) in ((E, 37, 32), (E, 179, 45), (E, 180, 45), (U, 24, 63), (U, 25, 63), (TR, 0, 27), (TR, 0, 28),
                      (TR, 95, 27), (TR, 95, 28), (N, 0, 27), (N, 0, 28)):
        assert T.F[y][x] in WALK, ('exit on a solid tile', T.key, x, y, T.F[y][x])
        assert (x, y) in REACH[T.key], ('cannot walk to the exit', T.key, x, y)

    # ---- forage that grows back each day (main.gd "forage" things)
    avoid = set()
    for T in rooms.values():
        for w in T.t.warps:
            avoid.update((w[0] + dx, w[1] + dy) for dx in range(-2, 3) for dy in range(-2, 3))
    forage = []
    forage += [('ember_aster', E, p) for p in scatter(E, 3, 'e', (30, 52, 75, 88), rnd, avoid)]
    forage += [('sun_lily', E, p) for p in scatter(E, 2, 'e', (20, 30, 60, 52), rnd, avoid)]
    forage += [('sun_lily', U, p) for p in scatter(U, 3, 'e', (54, 36, 84, 60), rnd, avoid)]
    forage += [('bio_plankton', U, p) for p in scatter(U, 2, 'e', (8, 24, 50, 58), rnd, avoid)]
    forage += [('hardwood', TR, p) for p in scatter(TR, 3, 'e', (5, 5, 90, 50), rnd, avoid)]
    forage += [('resin', TR, p) for p in scatter(TR, 2, 'e', (40, 25, 90, 50), rnd, avoid)]
    forage += [('glow_moss', N, p) for p in scatter(N, 3, 'k', (10, 5, 75, 50), rnd, avoid)]
    forage += [('resin', N, p) for p in scatter(N, 1, 'k', (10, 5, 75, 50), rnd, avoid)]
    for item, T, (x, y) in forage:
        T.thing('forage', item, 'Pick', x, y, 22)

    # ---- Nightfall's creatures (the Warden's Hunt): shade crawlers over the night ground, hollow stalkers by the
    # ravines, the gloamhound by the split cedar. They come back each morning; "thin" ones stop coming back once the
    # Hunt bundle is done (main.gd _reset_enemies). Kept well away from the root gate where you arrive.
    rows = grid('nightfall')
    def by_hollow(x, y):
        return any(0 <= y + dy < len(rows) and 0 <= x + dx < len(rows[0]) and rows[y + dy][x + dx] == 'd'
                   for dx in range(-3, 4) for dy in range(-3, 4))
    ground = sorted(t for t in rN if N.F[t[1]][t[0]] == 'k' and abs(t[0] - 2) + abs(t[1] - 27) > 14
                    and abs(t[0] - WARDEN[0]) + abs(t[1] - WARDEN[1]) > 8)
    erng = random.Random(45)
    def spread(cands, n, gap):
        picks = []
        cands = cands[:]
        erng.shuffle(cands)
        for t in cands:
            if all(abs(t[0] - p[0]) + abs(t[1] - p[1]) >= gap for p in picks + taken):
                picks.append(t)
                if len(picks) == n:
                    break
        assert len(picks) == n, ('no room for creatures', n)
        taken.extend(picks)
        return picks
    taken = []
    cedar = min(ground, key=lambda t: (t[0] - 26) ** 2 + (t[1] - 21) ** 2)
    taken.append(cedar)
    enemies = [['gloamhound', 'nightfall', cedar[0], cedar[1], False]]
    for i, (x, y) in enumerate(spread([t for t in ground if by_hollow(*t)], 5, 6)):
        enemies.append(['hollow_stalker', 'nightfall', x, y, i % 2 == 1])
    for i, (x, y) in enumerate(spread([t for t in ground if not by_hollow(*t)], 10, 6)):
        enemies.append(['shade_crawler', 'nightfall', x, y, i % 2 == 1])
    g['EVERLIGHT_ENEMIES'] = enemies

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
