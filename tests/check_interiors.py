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
import bake_floor
import warm_shift


def read(key):
    return content.split("const " + key + " = ", 1)[1].split("\nconst ", 1)[0].strip()


content = (ROOT / "scripts/map_data.gd").read_text(encoding="utf8")
areas = ast.literal_eval(read("AREAS"))
props = json.loads(read("AREA_PROPS"))
doors = json.loads(read("ENTRANCES"))
bake_floor.register_doors(doors, ast.literal_eval(read("INNER_DOORS")))
flat_keys = {key for key in areas if key.startswith(("aptPlayer", "aptCoop"))}
keys = {key for key in areas if interiors.design(key)}
assert len(flat_keys) == 10
assert len(keys) == 35
styles = set()
board_count = 0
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
    base = None
    for name in names:
        with Image.open(ART / (name + ".png")) as pic:
            assert pic.size == (w * 24, h * 24), name
            pixels = np.array(pic.convert("RGBA"))
        if name.startswith("floor_"):
            centers = pixels[12::24, 12::24, 3]
            assert (centers[floor == "o"] == 255).all(), key
            assert not centers[floor == "~"].any(), key
            if wood in ("oak", "maple", "walnut"):
                # A cabinet can sit between tile lines. Compare boards
                # at three heights, including any contact shadows, so a
                # rug or stale shadow under the furniture still fails.
                y, x = np.nonzero(floor == "o")
                y = y[:, None] * 24 + [5, 10, 18]
                x = x[:, None] * 24 + 12
                with Image.open(ART / "surfaces" / (wood + ".png")) as sheet:
                    plank = np.asarray(sheet.convert("RGB"))
                if key in {"home1", "home4", "home6", "home8"}:
                    # A full second repeat in both directions catches a
                    # split board or a grain change on the wrap line.
                    laid = interiors.parquet(plank)
                    assert not np.array_equal(plank, laid), key
                    joined = interiors.parquet(np.tile(plank, (2, 2, 1)))
                    assert np.array_equal(joined, np.tile(laid, (2, 2, 1))), (key, "parquet seam")
                    plank = laid
                repeat = ((h + 7) // 8, (w + 7) // 8, 1)
                boards = np.tile(plank, repeat)[:h * 24, :w * 24]
                rows = "".join(areas[key]["floor"]).encode("ascii")
                codes = np.frombuffer(rows, np.uint8).reshape(h, w)
                interiors.finish_floor(key, boards, codes.repeat(24, 0).repeat(24, 1), props[key])
                assert np.array_equal(pixels[y, x, :3], warm_shift.warm_array(boards[y, x])), key
                board_count += len(y)
        elif name.endswith("_top"):
            assert base is not None, key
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
        # A shifted fitting can leave an unpainted hole or disappear under
        # wallpaper even when the room and outside bounds are still correct.
        bake_floor.bake_walls(key, areas[key]["floor"], ART, props=props[key])
        assert np.array_equal(mask, np.asarray(bake_floor.LAST_WALLMAP)), (key, "stale wallpaper mask")

assert len(styles) == 12 and board_count > 0
print(f"{len(keys)} interiors, {len(flat_keys)} paintable flats, {len(styles)} finishes, {board_count} timber tiles")
