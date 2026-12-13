"""Exercise the station's corner tiles, water masks, posts and door art."""

import ast
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "art" / "lunar"
sys.path.insert(0, str(ROOT / "tools"))
import station_edges as edges


def table(key):
    src = (ROOT / "scripts/map_data.gd").read_text(encoding="utf8")
    decode = json.loads if key == "ENTRANCES" else ast.literal_eval
    return decode(src.split("const " + key + " = ", 1)[1].split("\nconst ", 1)[0].strip())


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
for key in ("agri", "east", "west"):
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

porches = set()
for src, x, y, dst, _, _, direction, *_ in table("ENTRANCES"):
    path = ART / "entrances" / f"{src}_{dst}.png"
    if not path.exists():
        continue
    porches.add(path)
    pixels = np.asarray(Image.open(path).convert("RGBA"))[:, :, 3]
    assert pixels.shape == (228, 480)
    w, h = {"N": (38, 12), "S": (36, 50), "W": (18, 40), "E": (18, 40)}[direction]
    assert not pixels[:, 432:436].any()
    assert np.all(pixels[:h, 436 : 436 + w] == 255), path
assert len(porches) == 37 and porches == set((ART / "entrances").glob("*.png"))
print(
    f"1024 station neighbour patterns, {wet_count} water tiles, four docks and {len(porches)} covered entrance sprites"
)
