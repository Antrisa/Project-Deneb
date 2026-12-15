"""Exercise the station's corner tiles, water masks, posts and door art."""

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
from dev import wall_panels


def table(key):
    src = (ROOT / "scripts/map_data.gd").read_text(encoding="utf8")
    decode = ast.literal_eval if key == "AREAS" else json.loads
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


def placed_picture(prop):
    name, x, y, w, h = prop[:5]
    mask = artwork(name)
    left = round(x * t + (w * t - mask.shape[1]) / 2)
    top = (y + h) * t - mask.shape[0]
    if len(prop) > 6 and isinstance(prop[6], list):
        left += prop[6][0]
        top += prop[6][1]
    return name, left, top, mask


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
        }:
            continue
        if "park_tree" in (name, other) and {name, other} <= {"park_tree", "fern", "boulder"}:
            continue
        shared = a[top - y : end - y, left - x : right - x] & b[top - v : end - v, left - u : right - u]
        # A little shared trim is fine. Hiding more than a tenth
        # of the smaller sprite is a likely misplaced fixture.
        assert 10 * shared.sum() <= min(a.sum(), b.sum()), (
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

porches = set()
decks = set(table("INSET_DECKS")) | {"main"}
props = table("AREA_PROPS")
props["main"] = table("CONCOURSE_PROPS")
fixtures = {key: [placed_picture(p) for p in props.get(key, ())] for key in decks}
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
    fixtures[src].append((dst, x * t + t // 2 - dx, y * t + t // 2 - dy, pixels[:, :432] >= 192))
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
print(f"{sum(map(len, fixtures.values()))} public fixtures and thresholds checked for clipping")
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
