"""Check station tiles, water masks, walls, doors and furniture placement."""

import ast
import json
import sys
from functools import lru_cache
from itertools import combinations
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "art" / "lunar"
sys.path.insert(0, str(ROOT / "tools"))
import station_edges as edges
import bake_floor
import warm_shift
from dev import interiors, wall_panels
from east import home_finishes


def table(key):
    src = (ROOT / "scripts/map_data.gd").read_text(encoding="utf8")
    decode = ast.literal_eval if key in ("AREAS", "INNER_DOORS") else json.loads
    return decode(src.split("const " + key + " = ", 1)[1].split("\nconst ", 1)[0].strip())


# Game tiles that formerly used the large pale confetti panels. Measure
# the old flat fields per tile, so small highlights of the same RGB on a
# bolt or a stair edge remain legal. The PNG has the final warm grade.
def check_paving(key, picture):
    pixels = np.asarray(picture.convert("RGBA")).view(np.uint32)
    blocks = pixels.reshape(picture.height // t, t, picture.width // t, t)
    for rgb, threshold in [("e8d3aa", 330), ("c9b196", 395)]:
        colour = np.frombuffer(bytes.fromhex(rgb + "ff"), dtype=np.uint32)[0]
        hits = (blocks == colour).sum((1, 3)) > threshold
        assert not hits.any(), (key, "legacy paving", rgb, np.argwhere(hits)[:3])


# Check actual pixels, including the outermost movement of each loop.
@lru_cache(maxsize=None)
def artwork(name):
    with Image.open(ART / f"{name}.png") as sheet:
        mask = np.asarray(sheet.convert("RGBA"))[:, :, 3] >= 192
    loop = ART / "anim" / f"{name}.png"
    if loop.is_file():
        with Image.open(loop) as strip:
            size = mask.shape[1]
            assert strip.width % size == 0 and strip.height == len(mask)
            frames = np.hsplit(np.asarray(strip.convert("RGBA"))[:, :, 3], strip.width // size)
            mask = np.logical_or(mask, np.maximum.reduce(frames) >= 192)
    return mask


@lru_cache(maxsize=2)
def overhead(key):
    with Image.open(ART / f"walls_{key}_top.png") as layer:
        return layer.getchannel("A")


def placed_picture(prop):
    name, x, y, w, h = prop[:5]
    mask = artwork(name)
    if name == "game_chair" and "left" in prop[5]:
        mask = mask[:, ::-1]
    left = round(x * t + (w * t - mask.shape[1]) / 2)
    top = (y + h) * t - mask.shape[0]
    if len(prop) > 6 and isinstance(prop[6], list):
        left += prop[6][0]
        top += prop[6][1]
    return name, left, top, mask


def check_clearance(key, prop, picture):
    name, left, top, mask = picture
    _, x, y, w, h = prop[:5]
    # A wall cabinet may project over its backing, but its feet need
    # a floor. The hangar shutter is part of the wall itself.
    if (key, name) != ("bay", "launch_door"):
        row = maps[key]["floor"][y + h - 1]
        assert all(c not in solid_floor for c in row[x:x + w]), (key, name, x, y, "base in wall")
    right, bottom = left + mask.shape[1], top + mask.shape[0]
    front = overhead(key).crop((left, top, right, bottom))
    covered = mask & (np.asarray(front) > 0)
    assert not covered.any(), (key, name, x, y, "foreground covers fixture", covered.sum())
    if key == "main" and name == "lamp_post":
        # A foot flush with the raised roof edge looks mounted on it.
        base = np.flatnonzero(mask.any(axis=1))[-1].item()
        below = top + base + 1
        strip = overhead(key).crop((left, below, right, below + 3))
        assert not np.asarray(strip)[:, mask[base]].any(), (key, x, y, "lamp touches roof")
    # Include the approach on each side of every interior sliding door.
    # Only opaque pixels matter here, not the transparent sprite padding.
    for l, t0, r, b in approaches.get(key, ()):
        u, v = max(left, l), max(top, t0)
        end, foot = min(right, r), min(bottom, b)
        if u < end and v < foot:
            inside = mask[v - top : foot - top, u - left : end - left]
            assert not inside.any(), (key, name, x, y, "blocks doorway")


def check_spacing(key, fixtures):
    for (name, x, y, a), (other, u, v, b) in combinations(fixtures, 2):
        left, top = max(x, u), max(y, v)
        right = min(x + a.shape[1], u + b.shape[1])
        end = min(y + a.shape[0], v + b.shape[0])
        if left >= right or top >= end:
            continue
        # Chairs tuck under a table. Leaves within a copse can overlap.
        if (name, other) in {
            ("table", "chair_e"),
            ("table", "chair_w"),
            ("mess_table", "chair_s"),
            ("mess_table", "chair_n"),
            ("school_desk", "chair_n"),
            ("reading_table", "chair_n"),
            ("doctor_desk", "chair_n"),
        }:
            continue
        if "park_tree" in (name, other) and {name, other} <= {"park_tree", "fern", "boulder"}:
            continue
        shared = a[top - y : end - y, left - x : right - x] & b[top - v : end - v, left - u : right - u]
        # Keep the hand-joined shop counters and canopy together, and
        # allow the back of the game chair to tuck under its table.
        joined = (name, other) in {
            ("side_counter", "side_counter"), ("market_canopy", "market_counter"),
            ("hologame", "chair_n"), ("kitchen_stove", "side_counter"),
        }
        limit = 10 if joined else 4
        assert 100 * shared.sum() <= limit * min(a.sum(), b.sum()), (
            key, name, other, "overlap at", left // t, top // t
        )


# Every orientation, including diagonal-only contacts, inverse corners,
# straight narrow branches and solitary cells. The lane remains full-width.
t = edges.T
pairs = {
    "main": (1, 2),
    "east": (ord("s"), ord(".")),
    "agri": (ord("s"), ord("O")),
    "west": (ord("p"), ord("Y")),
}
for area, (inside, outside) in pairs.items():
    for i in range(256):
        bits = [(i >> k) & 1 for k in range(8)]
        cells = np.where(np.insert(bits, 4, 1).reshape(3, 3), inside, outside)
        art = cells.repeat(t, axis=0).repeat(t, axis=1)
        edges.bevel(cells, art, area)
        core = art[t : 2 * t, t : 2 * t]
        assert (core[t // 2, :] == inside).all() and (core[:, t // 2] == inside).all()
        for y in (0, 2):
            for x in (0, 2):
                join = cells[y, x] == cells[y, 1] == cells[1, x] == outside
                assert core[0 if not y else -1, 0 if not x else -1] == (outside if join else inside)

maps = table("AREAS")

# Area.setup and Area._draw both gate the baked renderer on the displayed
# title. A miss used to quietly show the legacy tiles, even when the full
# pictures existed on disk (the lake and the prologue). Expanded flats have
# a shared title and an explicit key for their own, larger set of layers.
registry = table("LUNAR_AREAS")
solid_floor = table("SOLID_FLOOR")
for key, area in maps.items():
    title = area["title"]
    assert title in registry, (key, "unregistered area", title)
    assert area.get("lunar", registry[title]) == key, (key, "wrong art", title)
    expected = len(area["floor"][0]) * t, len(area["floor"]) * t
    for name in (f"floor_{key}", f"walls_{key}", f"walls_{key}_top"):
        with Image.open(ART / f"{name}.png") as layer:
            assert layer.size == expected, (name, layer.size, expected)
            if name.startswith("floor_"):
                plan = np.array([list(row) for row in area["floor"]])
                walk = ~np.isin(plan, list(solid_floor))
                alpha = np.asarray(layer.convert("RGBA").getchannel("A"))
                holes = walk & (alpha[t // 2::t, t // 2::t] != 255)
                assert not holes.any(), (key, "transparent floor", np.argwhere(holes)[:4])
print(f"{len(maps)} map titles and complete 24 px layer sets")

# East study rooms have woven edges and cloth footsteps. Check a real
# clear section of carpet in each bake, including the resident's tint.
for n in (6, 7):
    key = f"home{n}"
    finish = interiors.materials(key, home_finishes(n, "couple"))
    carpet, tint = finish["j"]
    assert carpet == "surfaces/ocean" and finish["o"][0] != carpet
    sheet = bake_floor.surface(ART, "ocean", key)
    tinted = np.rint(sheet * (1 - tint[1]) + 255 * bake_floor.hexc(tint[0]) * tint[1])
    swatch = warm_shift.warm_array(tinted.astype(np.uint8))
    with Image.open(ART / f"floor_{key}.png") as image:
        floor = np.asarray(image.convert("RGB"))
    cells = np.array([list(row) for row in maps[key]["floor"]])
    ys, xs = np.nonzero(cells == "j")
    cy, cx = (ys.max() - 1) * t, int(np.median(xs)) * t
    yy, xx = np.mgrid[cy:cy + t, cx:cx + t]
    assert np.all(cells[yy // t, xx // t] == "j")
    assert np.array_equal(floor[yy, xx], swatch[yy % len(sheet), xx % len(sheet)]), key

# The cavern shoreline can cross a tile edge, but the animated water
# needs to stay off the pier, stair landing and walkable tile centres.
for key, pool in (("lake", "Y"), ("cav_45", "O")):
    floor = np.array([list(row) for row in maps[key]["floor"]])
    with Image.open(ART / f"watermask_{key}.png") as image:
        mask = np.asarray(image)
    assert mask.shape == (t * floor.shape[0], t * floor.shape[1])
    blocks = mask.reshape(floor.shape[0], t, floor.shape[1], t).transpose(0, 2, 1, 3)
    centers = blocks[:, :, t // 2, t // 2] > 0
    assert not centers[~np.isin(floor, [pool, "#"])].any(), (key, "flooded path")
    # A few water tiles under the rock overhang intentionally stay dark.
    assert centers[floor == pool].mean() > 0.95, (key, "missing pool")
    assert not blocks[np.isin(floor, ["p", "R"])].any(), (key, "wet decking")

wet_count = 0
for key in ("agri", "east", "west", "bathhouse"):
    floor = np.array([list(row) for row in maps[key]["floor"]])
    mask = np.asarray(Image.open(ART / f"watermask_{key}.png"))
    assert mask.shape == (t * floor.shape[0], t * floor.shape[1])
    blocks = mask.reshape(floor.shape[0], t, floor.shape[1], t).transpose(0, 2, 1, 3)
    wet = np.isin(floor, ["O", "Y"])
    wet_count += wet.sum()
    assert np.all((blocks[wet] > 0).sum((1, 2)) > 50)
    assert not np.any(blocks[~wet, 10:14, 10:14]), (key, "ripples on dry tiles")
    if key == "east":
        assert not blocks[floor == "p"].any()
        assert not (edges.expand(floor == "Y", 1) & (floor == "O")).any()
        # Test both open water and the foot of a post, next to one
        # another under the southern rail of each fishing deck.
        for x, y in [(158, 24), (158, 34), (160, 70), (127, 58)]:
            assert floor[y, x] == "Y"
            assert blocks[y, x, 1:15].min() == 0 and blocks[y, x, 1:15].max() == 255

# Sills, jambs and plates must fill the course at every height and
# width. A hole would show the lunar surface inside the pressure hull.
finishes = "port quarters copper works garden pools salon survey cafe sanctum".split()
for finish in finishes:
    assert wall_panels.sheet(finish).getchannel("A").getextrema() == (255, 255)
    for width in range(1, 22):
        run = Image.new("RGBA", (t * width, t * 6))
        for base, rise in [(3, 3), (5, 2), (6, 1)]:
            wall_panels.face(run, 0, t * base, width, rise, finish)
        assert run.getchannel("A").getextrema() == (255, 255), (finish, width)

# Full courses through the former medallions, arrows and service plates.
# Check both layers, since paint on the wall overlay also covers the floor.
clear_runs = {
    "agri": [("walk", 54, 45, 57, 49), ("walk", 52, 62, 59, 67),
             ("oak", 50, 58, 52, 60), ("oak", 59, 58, 61, 60)],
    "east": [("court", 28, 39, 36, 42)],
    "west": [("walk", 68, 36, 75, 45), ("walk", 69, 16, 74, 19)],
    "hotel": [("walk", 57, 27, 63, 34), ("wine", 6, 58, 115, 59), ("oak", 51, 47, 55, 49),
              ("terracotta", 18, 16, 36, 28), ("wine", 87, 17, 100, 28)],
    "common": [("wine", 22, 17, 27, 22)],
    "top": [("walk", 22, 32, 25, 35)],
    "lounge": [("walk", 36, 13, 39, 14)],
    "museum": [("walk", 12, 21, 15, 22)],
    "bathhouse": [("walk", 9, 21, 10, 25)],
}


def check_courses(key, picture):
    with Image.open(ART / f"walls_{key}.png") as wall:
        for material, left, top, right, bottom in clear_runs[key]:
            box = (left * t, top * t, right * t, bottom * t)
            sheet = warm_shift.warm_array(bake_floor.surface(ART, material, key))
            y, x = np.mgrid[box[1]:box[3], box[0]:box[2]]
            expected = sheet[y % sheet.shape[0], x % sheet.shape[1]]
            assert np.array_equal(np.asarray(picture.crop(box).convert("RGB")), expected), (key, material, box)
            assert wall.crop(box).getchannel("A").getbbox() is None, (key, "paint over floor", box)


porches = set()
decks = set(table("INSET_DECKS")) | {"main"}
props = table("AREA_PROPS")
props["main"] = table("CONCOURSE_PROPS")
# Added at runtime in main.gd, including the temporarily sealed hotel.
props["bay"].append(["crew_board", 11, 27, 2, 3, "Crew board"])
props["hotel"].extend([["cargo", 89, 61, 2, 2, "Sealed"], ["hazard_sign", 91, 61, 1, 2, "Sealed"]])
rooms = {key for key in maps if interiors.design(key)}
approaches = {}
for key, x, y, w, h, direction, *_ in table("INNER_DOORS"):
    dx, dy = int(direction == "E"), int(direction == "S")
    pad = ((x - dx) * t, (y - dy) * t, (x + w + dx) * t, (y + h + dy) * t)
    approaches.setdefault(key, []).append(pad)
fixtures = {}
spouses = table("SPOUSE_ROOMS")
for key in sorted(decks | rooms):
    furniture = props.get(key, [])
    fixtures[key] = [placed_picture(p) for p in furniture]
    for prop, pic in zip(furniture, fixtures[key]):
        check_clearance(key, prop, pic)
    if key.startswith(("aptPlayer_ms", "aptCoop_ms")):
        for studio in spouses.values():
            extra = [placed_picture(p) for p in studio]
            for prop, pic in zip(studio, extra):
                check_clearance(key, prop, pic)
            check_spacing(key, fixtures[key] + extra)
# Underground, check actual art bounds after the contact offset. The
# broad face of an ancient lens used to cover up to 37% of a pillar.
remote = {k for k in maps if k.startswith(("cav_", "sun_"))} | {"mine", "lake", "tunnels"}
for key in sorted(remote):
    pictures = [placed_picture(p) for p in props[key]]
    for name, x, y, mask in pictures:
        cover = overhead(key).crop((x, y, x+mask.shape[1], y+mask.shape[0]))
        assert not np.any(mask & (np.asarray(cover) != 0)), (key, name, x, y, "under rock")
    check_spacing(key, pictures)
print(f"Checked fixtures and overhangs across {len(remote)} underground and Glare areas")

outside = 0
for key in decks:
    cells = np.array([list(row) for row in maps[key]["floor"]])
    # Stray columns left after merging two rooms can sit behind
    # furniture. Reject disconnected stubs in the actual walk grid.
    walls, _ = ndi.label(np.isin(cells, list("#Wwz")))
    sizes = np.bincount(walls.ravel())[1:]
    assert np.all(sizes >= 5), (key, "orphaned wall", sizes[sizes < 5])
    with Image.open(ART / f"floor_{key}.png") as picture:
        check_paving(key, picture)
        if key in clear_runs:
            check_courses(key, picture)
        centers = np.asarray(picture.getchannel("A"))[t // 2 :: t, t // 2 :: t]
    # A star field baked into the deck would hide the regolith.
    assert not centers[cells == "~"].any(), key
    outside += (cells == "~").sum()
assert outside > 0
for field, dim in [("basalt", (44, 32)), ("impacts", (50, 32))]:
    with Image.open(ART / "surfaces" / f"{field}.png") as layer:
        assert layer.size == (dim[0] * t, dim[1] * t)
        assert layer.convert("RGBA").getchannel("A").getextrema() == (
            255 if field == "basalt" else 0, 255
        )
        if field == "impacts":
            alpha = np.asarray(layer.getchannel("A")).reshape(4, 192, 5, 240)
            assert not alpha[:, [0, -1], :, :].any() and not alpha[:, :, :, [0, -1]].any()
            assert (alpha[:, 96, :, 120] == 255).all()
fields = """
    walk crossing court commons arcade garden patina spring marble
    walnut oak maple terracotta ocean wine galley porcelain cabin
    tread kiln coolant grate hangar apron module cement track court_mat
""".split()
patterns = set()
for field in fields:
    with Image.open(ART / "surfaces" / f"{field}.png") as layer:
        assert layer.size == (8 * t, 8 * t), field
        image = layer.convert("RGBA")
        assert image.getchannel("A").getextrema() == (255, 255), field
        patterns.add(image.tobytes())
assert len(patterns) == len(fields)
with Image.open(ART / "surfaces/jet.png") as water:
    assert water.size == (8 * 7 * t, 7 * t)
    animation = np.hsplit(np.asarray(water.convert("RGBA")), 8)
    assert len({frame.tobytes() for frame in animation}) == len(animation)
    for frame in animation:
        alpha = frame[:, :, 3]
        assert not alpha[[0, -1]].any() and not alpha[:, [0, -1]].any()
        assert alpha.max() == 255
print(f"{len(fields)} unique materials with no old paving, eight fountain frames")
print(f"{outside} exterior tiles across {len(decks)} pressure shells")
public = [e for e in table("ENTRANCES") if e[0] in decks]
for src, x, y, dst, _, _, direction, *_ in public:
    path = ART / "entrances" / f"{src}_{dst}.png"
    assert path.is_file(), (src, dst, "missing door art")
    porches.add(path)
    pixels = np.asarray(Image.open(path).convert("RGBA"))[:, :, 3]
    assert pixels.shape == (228, 480)
    w, h = {"N": (38, 12), "S": (36, 50), "W": (18, 40), "E": (18, 40)}[direction]
    assert not pixels[:, 432:436].any()
    assert np.all(pixels[:h, 436 : 436 + w] == 255), path
    # Register the actual frame pixels to the centre of every tile, including
    # the second instance of each bath hatch. An opaque panel needs a wall
    # behind it. The concourse alone has a raised back lip over a walk lane.
    rows = maps[src]["floor"]
    def solid(xx, yy):
        return 0 <= yy < len(rows) and 0 <= xx < len(rows[yy]) and rows[yy][xx] in "#WzZwMN78"

    dx, dy = 216, {"N": 48, "S": 192, "W": 108, "E": 108}[direction]
    if direction == "S":
        drop = 0
        while solid(x - 1, y + drop) and solid(x + 1, y + drop):
            drop += 1
        dy -= t * drop
    if direction in ("W", "E"):
        inset = 6 if solid(x, y - 1) else 30
        dx += inset if direction == "E" else -inset
    left, top = x * t + t // 2 - dx, y * t + t // 2 - dy
    frame = pixels[:, :432] >= 192
    fixtures[src].append((dst, left, top, frame))
    # Roof lips and room signs are drawn after the moving entrances.
    # Check the frame and the shutter aperture, including the outer
    # fans and sign housings that fall between the tile centres.
    cover = overhead(src).crop((left, top, left + 432, top + 228))
    aperture = {"S": (198, 130), "N": (197, 48), "E": (207, 88), "W": (207, 88)}
    u, v = aperture[direction]
    closed = frame.copy()
    closed[v:v + h, u:u + w] = True
    blocked = closed & (np.asarray(cover) > 0)
    assert not blocked.any(), (src, dst, x, y, "overhead covers entrance", blocked.sum())
    for v in range(dy % t, 228, t):
        for u in range(dx % t, 432, t):
            if pixels[v, u] < 192:
                continue
            xx, yy = x + (u - dx) // t, y + (v - dy) // t
            if (xx, yy) == (x, y) or solid(xx, yy):
                continue
            assert src == "main" and direction == "S" and solid(xx, yy + 1), (
                src, dst, "open floor under door art", xx, yy
            )
for key, items in fixtures.items():
    check_spacing(key, items)
print(f"{sum(map(len, fixtures.values()))} fixtures and thresholds across {len(fixtures)} station areas")
# Two doors in each direction share the matching bathhouse frame.
assert len(public) == 48 and len(porches) == 46
assert porches == set((ART / "entrances").glob("*.png"))
inlays = np.asarray(Image.open(ART / "course_inlays.png").convert("RGBA"))
assert inlays.shape == (36, 48 * 12, 4)
symbols = np.hsplit(inlays, 12)
assert len({block.tobytes() for block in symbols}) == 12
assert all((block[:, :, 3] > 0).any() and not block[0, 0, 3] for block in symbols)
print(
    f"1024 station neighbour patterns, {wet_count} water tiles, four docks and {len(porches)} covered entrance sprites"
)
