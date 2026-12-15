"""Test the actual station room exports, including the expanded flats."""
import ast
import json
from pathlib import Path
import sys

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "art/lunar"
sys.path.insert(0, str(ROOT / "tools"))
from dev import interiors


def read(key):
    return content.split("const " + key + " = ", 1)[1].split("\nconst ", 1)[0].strip()


content = (ROOT / "scripts/map_data.gd").read_text(encoding="utf8")
areas = ast.literal_eval(read("AREAS"))
doors = json.loads(read("ENTRANCES"))
flat_keys = {key for key in areas if key.startswith(("aptPlayer", "aptCoop"))}
keys = {key for key in areas if interiors.design(key)}
assert len(flat_keys) == 10
assert len(keys) == 35
styles = set()
mats = set()
for key in sorted(keys):
    style, wood = interiors.design(key)
    styles.add(style)
    cabin = interiors.plate(style)
    trim = interiors.plate(("locker" if key == "armoury" else style) + "_trim")
    assert (cabin[:, :96, 3] == 255).all()
    assert (trim[48:, :, 3] == 255).all()
    for fixture in np.hsplit(trim[:48], 6):
        ink = fixture[..., 3]
        assert ink.any() and not ink[:, [0, -1]].any() and not ink[[0, -1], :].any()
    floor = np.array([list(row) for row in areas[key]["floor"]])
    h, w = floor.shape
    names = ["floor_" + key, "walls_" + key, "walls_" + key + "_top"]
    for name in names:
        with Image.open(ART / (name + ".png")) as pic:
            assert pic.size == (w * 24, h * 24), name
            pixels = np.array(pic.convert("RGBA"))
        if name.startswith("floor_"):
            centers = pixels[12::24, 12::24, 3]
            assert (centers[floor == "o"] == 255).all(), key
            assert not centers[floor == "~"].any(), key
        elif name.endswith("_top"):
            assert not np.any((pixels[..., 3] > 0) & (base[..., 3] == 0)), name
        else:
            base = pixels
    # Compare the pressure columns just outside the shutter. A missing
    # column, partial decal or ground showing through breaks the pair.
    x, y = next(d[1:3] for d in doors if d[0] == key and d[6] == "N")
    un = x*24 + 12
    posts = base[-72:-24, [un - 43, un + 43]]
    assert (posts[..., 3] == 255).all(), key
    assert np.array_equal(posts[:, 0], posts[:, 1]), (key, "misaligned pressure posts")
    assert len(np.unique(posts[:, 0], axis=0)) >= 8, key
    if key in flat_keys:
        with Image.open(ART / ("wallmap_" + key + ".png")) as overlay:
            mask = np.array(overlay.convert("RGBA"))
        assert not mask[-72:, :, 3].any(), (key, "paper outside")
        assert not (mask[..., 3][base[..., 3] < 255]).any(), (key, "paper on open floor")
    shape = key.split("_", 1)[0]
    if shape in interiors.MATS:
        mat, x, y = interiors.MATS[shape]
        mats.add(mat)
        assert interiors.textile(mat)[2:116, 4:164, 3].min() == 255, mat
        assert (floor[int(y):int(y + 5.99), int(x):int(x + 7.99)] == "o").all(), key

assert len(styles) == 12 and len(mats) == 6
print(f"{len(keys)} interiors, {len(flat_keys)} paintable flats, {len(styles)} finishes, {len(mats)} rugs")
