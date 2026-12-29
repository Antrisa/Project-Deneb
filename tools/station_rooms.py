"""Room coordinates shared by graphics, player interaction and resident routes.

The original room builders still supply their furniture definitions, beds,
guest-room boundaries and machinery. Move gameplay fixtures with their hit
targets. New furniture is sorted by its feet just like earlier station art.
"""

import survey
from dev import interiors
from dev.station_fronts import TERRACES


def connect(g):
    def portal(room, dest, x, y, face="S"):
        step = 1 if face == "S" else -1
        # The entrance record and the NPC warp target the same physical door.
        for i, entry in enumerate(g["ENTRANCES"]):
            row = list(entry)
            if row[0] == room and row[3] == dest:
                row[1:3] = x, y
                row[6] = face
            elif row[0] == dest and row[3] == room:
                row[4:6] = x, y + step
            else:
                continue
            g["ENTRANCES"][i] = row
        for key in (room, dest):
            a = g["A"][key]
            for i, warp in enumerate(a.warps):
                xx, yy, target, u, v = warp
                if key == room and target == dest:
                    a.warps[i] = (x, y, target, u, v)
                if key == dest and target == room:
                    a.warps[i] = (xx, yy, target, x, y + step)

    for n, (x, y, _) in enumerate(TERRACES, 1):
        portal("east", "home" + str(n), x, y)
    portal("top", "lounge", 23, 7)
    portal("hotel", "west", 60, 6)
    portal("agri", "west", 55, 81, "N")
    g["INNER_DOORS"].append(["bay", 35, 28, 1, 2, "E", "suite_restored", "suite"])
    for d in g["INNER_DOORS"]:
        if d[0] == "agri" and d[6] == "repair:ponds" and d[5] == "S":
            d[1] = 88
    # The new upper and western shelves belong to the sealed storage
    # dome too. Repair effects and placement recovery use this same box.
    storage = [6, 16, 33, 43]
    g["SEALED_ROOMS"]["storage"] = ["agri", *storage]
    g["A"]["agri"].zones = [
        [z[0], *storage] if z[0] == "Storage dome" else z for z in g["A"]["agri"].zones
    ]
    g["A"]["top"].zones = [
        ["Lift lobby", 18, 39, 28, 45],
        ["Memory bank", 11, 36, 17, 41],
        ["Survey archive", 29, 36, 37, 44],
        ["S.A.R.A.'s core", 6, 7, 40, 45],
    ]


def core(g):
    # All off-centre equipment lives in the observation niches or the
    # instrument galleries. Keep S.A.R.A.'s projector and sealed lab fixed.
    rooms = g["A"]["top"]
    props = g["AREA_PROPS"]["top"]
    spots = {
        "wall_screen": [(15, 11), (28, 11)],
        "tape_archive": [(29, 37)],
        "sensor_panel": [(32, 37)],
        "memory_core": [
            (7, 26),
            (10, 26),
            (13, 26),
            (32, 26),
            (35, 26),
            (38, 26),
            (13, 37),
            (16, 37),
        ],
        "console": [(14, 14), (31, 14), (16, 28), (29, 28)],
        "concierge_desk": [(15, 32)],
        "paris_pictures": [(29, 32)],
        "flowers": [(9, 12)],
        "plants": [(35, 12), (18, 39), (26, 39)],
        "cargo": [(35, 42), (32, 42)],
    }
    rooms.obj = [[" "] * rooms.w for _ in range(rooms.h)]
    targets = {(t[1], *t[4]): t for t in g["THINGS"] if t[3] == "top"}
    for p in props:
        n, x, y, w, h, title = p[:6]
        if n in spots:
            target = targets.get((title, x * 16 + 8 * w, (y + h) * 16 - 8))
            x, y = spots[n].pop(0)
            p[1:3] = x, y
            if target:
                target[4] = [x * 16 + 8 * w, (y + h) * 16 - 8]
        solid = survey.SIZES[n][2]
        for j in range(y + h - solid, y + h):
            for i in range(x, x + w):
                assert rooms.obj[j][i] == " " and rooms.floor[j][i] in g["WALK"], (
                    n,
                    i,
                    j,
                )
                rooms.obj[j][i] = "x"


BAY_GLASS = ((8, 18), (30, 43))


def shipwright(g):
    room = g["A"]["bay"]
    # The sky renderer reads these window runs out of the solid wall face.
    for left, right in BAY_GLASS:
        room.floor[5][left:right] = ["w"] * (right - left)
    props = g["AREA_PROPS"]["bay"]
    props[:] = [p for p in props if p[0] != "lab_door" or p[5] != "Shipwright's Suite"]
    for y in (28, 29, 30):
        room.obj[y][35] = " "
    room.floor[30][35] = "#"
    for t in g["THINGS"]:
        if t[3] == "bay" and t[1] == "Shipwright's Suite":
            t[4] = [568, 464]
    for name, kind, hint in [
        ("Old shipwright's bench", "craft", "Craft"),
        ("Shipwright's logbooks", "look", "Read"),
        ("Hull blueprints", "look", "Study"),
    ]:
        _, x, y, w, h, *_ = next(p for p in props if p[5] == name)
        g["THINGS"].append(
            [kind, name, hint, "bay", [x * 16 + 8 * w, (y + h) * 16 - 8], 28]
        )


def align_fixtures(g, key):
    # Fit shelves against the new wall and leave a route around each end.
    # Origins in the source rooms precede the final wall-face conversion.
    moves = {
        "museum": [
            ("flowers", 31, 6, 31, 8, 2),
            ("terminal", 42, 33, 44, 33, 1),
            ("books", 41, 44, 43, 41, 1),
        ],
        "west": [
            ("signpost", 74, 18, 77, 16, 1),
            ("signpost", 74, 62, 77, 63, 1),
        ],
        "east": [
            ("lamp_post", 133, 40, 135, 40, 1),
            ("treadmill", 42, 66, 42, 67, 1),
            ("treadmill", 45, 66, 45, 67, 1),
            ("fern", 127, 14, 130, 17, 1),
            ("park_tree", 134, 8, 134, 10, 1),
        ],
        "eng": [
            ("furnace", 29, 9, 28, 9, 1),
            ("furnace", 33, 9, 31, 9, 1),
            ("bollard_light", 65, 47, 64, 47, 1),
            ("bollard_light", 73, 47, 75, 47, 1),
            ("cargo", 8, 49, 12, 49, 1),
            ("terminal", 104, 30, 102, 30, 1),
            ("barrel_stack", 106, 29, 106, 28, 1),
        ],
        "sanctum": [("precursor_mural", 30, 27, 32, 27, 1)],
        "hotel": [
            ("tree_tub", 14, 11, 16, 11, 1),
            # Two worktops on the back wall, cold storage beside the
            # right counter and one prep island past the cross aisle.
            ("kitchenette", 14, 37, 14, 36, 1),
            ("kitchenette", 24, 37, 24, 36, 1),
            ("fridge", 28, 43, 28, 36, 1),
            ("table", 17, 44, 20, 42, 1),
            ("sofa", 87, 17, 88, 17, 1),
            ("armchair", 85, 24, 88, 23, 1),
            ("armchair", 100, 24, 97, 23, 1),
            ("cafe_table", 92, 23, 88, 20, 1),
        ],
        "mine": [("work_light", 3, 29, 2, 29, 1)],
        "bay": [
            ("workbench", 40, 26, 40, 27, 1),
            ("tool_cart", 31, 12, 33, 12, 1),
            ("tool_cart", 10, 11, 11, 10, 1),
        ],
    }
    if key == "hotel":
        # The pub treats both stools as part of its three-tile table.
        # Here each stool has its own seat. Reserve only the centre foot.
        bar = next(p for p in g["AREA_PROPS"][key] if p[0] == "bar_table")
        x, y, w, h = bar[1:5]
        assert w == 3
        for edge in (x, x + 2):
            assert g["A"][key].obj[y + h - 1][edge] == "x"
            g["A"][key].obj[y + h - 1][edge] = " "
        bar[1], bar[3] = x + 1, 1
    for kind, x, y, u, v, depth in moves.get(key, ()):
        area = g["A"][key]
        p = next(p for p in g["AREA_PROPS"][key] if p[:3] == [kind, x, y])
        _, _, _, w, h, name = p[:6]
        for i, j in rectangles(x, y + h - depth, w, depth):
            assert area.obj[j][i] == "x", (key, name, i, j)
            area.obj[j][i] = " "
        for i, j in rectangles(u, v + h - depth, w, depth):
            assert area.floor[j][i] in g["WALK"] and area.obj[j][i] == " ", (
                key,
                name,
                i,
                j,
            )
            area.obj[j][i] = "x"
        for t in g["THINGS"]:
            if (
                t[3] == key
                and t[1] == name
                and t[4] == [x * 16 + 8 * w, (y + h) * 16 - 8]
            ):
                t[4] = [u * 16 + 8 * w, (v + h) * 16 - 8]
        p[1:3] = u, v


def fit_art(g):
    """Register overhanging artwork in native pixels, keeping its usable base.

    Tile moves belong in the room layout. These are small corrections for
    the part of a picture that extends past its allotted tiles. Apply before
    baking the contact shadows and the fixtures on the wall behind it.
    """
    rooms = g["AREA_PROPS"]
    # The back row stands in a shallow recess immediately below the
    # foreground cap. Keep two pixels of wall visible above each picture.
    for key in ("library", "armoury", "furn", "fab", "medbay", "bram"):
        for p in rooms[key]:
            name, _, y, _, h = p[:5]
            if y == 1:
                _, height, _ = interiors.footprint(name)
                drop = height - h * interiors.T + 2
                if drop > 0:
                    p.append([0, drop])

    def offset(key, name, x, y, dx, dy):
        props = g["CONCOURSE_PROPS"] if key == "main" else rooms[key]
        (prop,) = [p for p in props if p[:3] == [name, x, y]]
        assert len(prop) == 6, (key, name, "duplicate offset")
        prop.append([dx, dy])

    # The gate stands between a tall banner and a low rail. Use the
    # short safety lamp here so the stand clears both rail and rock lip.
    # Preserve Vzz'ket's campsite, the shaft logic and inspection tiles.
    (lamp,) = [p for p in rooms["mine"] if p[:3] == ["work_light", 2, 29]]
    lamp[0] = "bollard_light"
    offset("mine", "bollard_light", 2, 29, 5, -18)
    offset("mine", "locker", 62, 28, 0, -6)
    offset("mine", "work_light", 35, 20, 0, -6)
    offset("mine", "ore_cart", 35, 21, 0, 7)
    offset("mine", "cargo", 3, 28, 2, 7)
    offset("mine", "banner_pole", 2, 21, 0, -20)
    offset("lake", "work_light", 36, 6, 0, -4)
    offset("lake", "signpost", 36, 8, 5, 6)

    # A concourse roof projects one row past its wall. Leave a sliver
    # of pavement between the lip and the feet of the street lamps.
    floor = g["A"]["main"].floor
    for p in g["CONCOURSE_PROPS"]:
        name, x, y, _, h = p[:5]
        if name == "lamp_post" and y + h + 1 < len(floor) and floor[y + h + 1][x] in "#Wwz":
            p.append([0, -6])

    # Leave a sliver of daylight beside the market roof. Other signs
    # and the play corner already sit on clear tiles in the new plan.
    offset("main", "signpost", 143, 72, -9, 0)

    # Narrow side walls and projecting trim.
    offset("eng", "hazard_sign", 26, 11, -9, 0)
    for x in (97, 100, 103):
        offset("east", "suit_locker_broken", x, 58, 0, -5)
    offset("museum", "holy_banner", 4, 16, 5, 0)
    offset("museum", "holy_banner", 4, 23, 5, 0)
    offset("flatTarBesh", "holy_banner", 15, 3, 5, 0)
    offset("flatTarBesh", "holy_banner", 21, 3, -5, 0)
    offset("aptDoc", "medical", 30, 23, -6, -12)
    offset("aptEmpty", "terminal", 27, 5, -6, 0)
    offset("aptMoog", "hydroponics", 22, 12, 3, 0)
    offset("common", "tree_tub", 14, 25, 5, 0)
    offset("common", "tree_tub", 34, 25, -5, 0)
    offset("library", "lumen_fern", 17, 9, -4, 0)
    offset("library", "lumen_fern", 17, 13, -4, -2)
    offset("library", "reading_table", 3, 12, 3, 0)
    offset("library", "bedside_lamp", 6, 11, 8, 0)
    offset("armoury", "anvil", 8, 3, 9, 7)
    offset("furn", "carpentry_bench", 4, 4, 0, 9)

    # A sofa is three tiles wide and a coffee table two. Centre each table
    # on the sofa behind it.
    for n in range(1, 9):
        room = rooms["home" + str(n)]
        sofas = [p for p in room if p[0] == "sofa"]
        for p in room:
            if p[0] == "cafe_table":
                sofa = min(sofas, key=lambda s: abs(s[1] - p[1]))
                p.append([int((sofa[1] + sofa[3] / 2 - p[1] - p[3] / 2) * interiors.T), 0])

    # Clear the edges of display glass, counters and neighbouring equipment.
    offset("museum", "terminal", 30, 4, 8, 0)
    offset("museum", "terminal", 35, 4, -8, 0)
    offset("museum", "terminal", 23, 33, -6, 0)
    offset("museum", "terminal", 44, 33, 6, 0)
    offset("sanctum", "terminal", 20, 29, 6, 0)
    offset("bar", "barrel_stack", 32, 3, 0, -10)
    offset("bar", "barrel_stack", 35, 3, 0, -10)
    offset("bram", "cargo", 11, 6, 0, -5)
    offset("mess", "recycler", 8, 3, 5, 0)
    offset("mess", "menu_board", 5, 2, -4, 0)
    offset("mess", "potted_plant", 18, 3, 0, -11)
    offset("mess", "potted_plant", 19, 3, 0, -11)
    offset("hotel", "kitchenette", 14, 36, -4, -8)
    offset("hotel", "kitchenette", 24, 36, -4, -8)
    offset("hotel", "fridge", 28, 36, -12, -2)


def dress(g, d):
    align_fixtures(g, d.key)
    if d.key == "top":
        core(g)
    if d.key == "bay":
        shipwright(g)
    furnish(g, d)


# Width and height in tiles. Wall shelves block only their base. Keep low
# ground plants soft, and leave the table chairs available to seated guests.
FURNISHINGS = {
    "tree_tub": (1, 3),
    "park_tree": (2, 4),
    "plants": (3, 2),
    "supply_counter": (2, 2),
    "lab_bench": (2, 2),
    "barrel_stack": (2, 2),
    "pallet": (2, 2),
    "parts_rack": (3, 3),
    "hydroponics": (3, 3),
    "planter_long": (4, 2),
    "cargo": (2, 2),
    "gloak_planter": (1, 2),
    "tool_cart": (2, 2),
    "lumber_rack": (3, 3),
    "water_tank": (2, 2),
    "bench_s": (2, 2),
    "bench_n": (2, 2),
    "bollard_light": (1, 2),
    "potted_plant_steel": (1, 2),
    "crystal_lamp": (1, 2),
    "luggage_cart": (2, 2),
    "potted_plant": (1, 2),
    "fruit_tree": (2, 3),
    "fern": (1, 1),
    "boulder": (2, 2),
    "lumen_fern": (1, 2),
    "flowers": (4, 3),
    "cafe_table": (2, 2),
    "lamp_post": (1, 4),
    "ingot_stack": (2, 2),
    "storage_shelf": (3, 4),
    "console": (2, 2),
    "coolant_tank": (3, 4),
    "chair_e": (1, 2),
    "chair_w": (1, 2),
    "sofa": (2, 2),
    "bar_table": (1, 2),
    "bar_stool": (1, 2),
    "armchair": (1, 2),
    "holy_banner": (1, 3),
    "sensor_panel": (2, 3),
}
SEATING = {
    "bench_s": "Bench [S]",
    "bench_n": "Bench [N]",
    "chair_e": "Dining chair [E]",
    "chair_w": "Dining chair [W]",
    "sofa": "Sofa",
    "bar_stool": "Bar stool",
    "armchair": "Armchair",
}


def rectangles(x, y, w, h):
    return {(i, j) for i in range(x, x + w) for j in range(y, y + h)}


def furnish(g, d):
    key = d.key
    a = g["A"][key]
    props = g["AREA_PROPS"][key]
    # Keep all door approaches and their destination tiles usable after
    # a return trip. Do not put any furniture over an NPC's standing place.
    avoid = set()
    for x, y, *_ in a.warps:
        avoid.update(rectangles(x - 1, y - 1, 3, 3))
    for door in g["INNER_DOORS"]:
        where, x, y, w, h, *_ = door
        if key == where:
            avoid.update(rectangles(x - 1, y - 1, w + 2, h + 2))

    def stops(rows):
        for entry in rows:
            if entry[1] == key:
                avoid.add((entry[2], entry[3]))

    for table in ("SCHEDULES", "SCHEDULES_ALT"):
        for rows in g[table].values():
            stops(rows)
    for days in g["SCHEDULE_DAYS"].values():
        for _, rows in days:
            stops(rows)
    for p in g["PEOPLE"]:
        if p[1] == key:
            avoid.update(rectangles(p[2] - 1, p[3] - 1, 3, 3))
    for p in g["THINGS"]:
        if p[3] == key:
            avoid.add(tuple(c // 16 for c in p[4]))
    occupied = set()
    for _, x, y, w, h, *_ in props:
        occupied.update(rectangles(x, y, w, h))
    # Space for home projects, seasonal gatherings, arrival queues and the
    # public portion of the theatre. The two hotel wings stay player-owned.
    if key == "agri":
        avoid.update(rectangles(16, 55, 8, 9))
        avoid.update(rectangles(45, 60, 22, 7))
    if key == "hotel":
        avoid.update(rectangles(4, 56, 112, 32))
        avoid.update(rectangles(56, 9, 9, 46))
    if key == "bay":
        avoid.update(rectangles(10, 26, 4, 6))
    if key == "west":
        avoid.update(rectangles(17, 38, 95, 5))
        avoid.update(rectangles(69, 4, 5, 73))
    if key == "east":
        avoid.update(rectangles(1, 44, 190, 5))
        avoid.update(rectangles(54, 36, 5, 21))
        avoid.update(rectangles(136, 8, 4, 76))
    for name, x, bottom in d.props:
        x, y = round(x), round(bottom) - 1
        w, h = FURNISHINGS[name]
        cells = rectangles(x, y, w, 1)
        space = rectangles(x, y - h + 1, w, h)
        if space & occupied or cells & avoid:
            continue
        if any(
            i < 1
            or j < 1
            or i >= a.w - 1
            or j >= a.h - 1
            or a.floor[j][i] not in g["WALK"]
            or a.obj[j][i] != " "
            for i, j in cells
        ):
            continue
        if key == "agri" and any(a.floor[j][i] == "a" for i, j in cells):
            continue
        if (
            key == "east"
            and name in ["park_tree", "fruit_tree", "fern", "lumen_fern", "boulder"]
            and any(a.floor[j][i] != "s" for i, j in cells)
        ):
            continue
        # Every additional seat needs a reachable open floor tile along it.
        if name in SEATING:
            step = -1 if name == "bench_n" else 1
            clear = rectangles(x, y + step, w, 1)
            if any(
                a.floor[j][i] not in g["WALK"] or a.obj[j][i] != " " for i, j in clear
            ):
                continue
            avoid.update(clear)
        occupied.update(space)
        title = SEATING.get(name, name.replace("_", " ").capitalize())
        if name == "bar_stool":
            table_right = any(
                p[0] == "bar_table" and p[1] == x + 1 and p[2] + p[4] - 1 == y
                for p in props
            )
            title += " [E]" if table_right else " [W]"
        props.append([name, x, y - h + 1, w, h, title])
        if name not in ("fern", "lumen_fern", "chair_e", "chair_w"):
            for i, j in cells:
                a.obj[j][i] = "x"
        if name in SEATING:
            g["THINGS"].append(
                ["seat", title, "Sit", key, [x * 16 + 8 * w, (y + 1) * 16 - 8], 25]
            )
