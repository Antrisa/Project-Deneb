"""Read the exported talking portraits and check the game-facing frame layout."""
from pathlib import Path
import struct

import numpy as np
from PIL import Image
from scipy.ndimage import binary_fill_holes, label

ROOT = Path(__file__).resolve().parents[1]
EXTRA = {"ana": "chernog", "sara": "solid", "maren": "weekend"}
SIZE, MOODS = 96, 7


def inspect(path):
    with Image.open(path) as sheet:
        assert sheet.size == (SIZE * MOODS, SIZE), path
        pixels = np.stack(np.hsplit(np.asarray(sheet.convert("RGBA")), MOODS))
    assert set(np.unique(pixels[..., 3])) == {0, 255}, (path, "soft edge")
    ink = pixels[..., 3] > 0
    assert not ink[:, 0].any() and not ink[:, :, [0, -1]].any(), (path, "clipped head")
    assert ink[:, -1].any(axis=1).all(), (path, "floating shoulders")
    assert np.all(ink == ink[0]), (path, "silhouette jumps on expression change")
    assert label(ink[0], structure=np.ones((3, 3)))[1] == 1, (path, "isolated pixel")
    gaps = binary_fill_holes(ink[0], structure=np.ones((3, 3))) ^ ink[0]
    assert not gaps.any(), (path, "holes in portrait", np.argwhere(gaps)[:5])
    for i, cel in enumerate(pixels):
        for j in range(i):
            changes = np.any(cel != pixels[j], axis=2)
            assert changes.any(), (path, "duplicate", j, i)
            assert not changes[78:].any(), (path, "shoulders moved", j, i)
    return pixels[0].tobytes()


def check_all():
    files = sorted((ROOT / "artwork/portraits").glob("*.aseprite"))
    assert files
    total = 0
    for src in files:
        name = src.stem
        paths = [ROOT / "art" / season / f"portrait_{name}.png"
                 for season in ("", "summer", "winter")]
        if name in EXTRA:
            paths.append(ROOT / "art" / f"portrait_{name}_{EXTRA[name]}.png")
        with src.open("rb") as stream:
            magic, frames, w, h, depth = struct.unpack("<4x5H", stream.read(14))
        assert (magic, frames, w, h, depth) == (0xA5E0, len(paths) * MOODS, SIZE, SIZE, 32), src
        samples = {inspect(path) for path in paths}
        assert len(samples) == len(paths), (src, "repeated outfit")
        total += len(paths)
    print(f"{len(files)} speakers, {total} outfits, {total * MOODS} expressions")


if __name__ == "__main__":
    check_all()
