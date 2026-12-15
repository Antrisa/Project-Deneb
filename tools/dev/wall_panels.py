"""Assemble native pressure wall drawings without stretching any part.

One frame per finish in artwork/station/walls/casing.aseprite. The three
face rows share column positions, so a step in height never moves a sill.
The final two courses are roof tiles, registered to even map columns.
"""

from functools import lru_cache
from pathlib import Path

from PIL import Image


SHEETS = Path(__file__).resolve().parents[2] / "artwork/station/walls"
STEP = 24
FACE_TOP = {3: 0, 2: 72, 1: 120}
ROOF = 144

# Three lengths of plain ceramic, the intake, lamp, cable and window.
# A few of the two-tile panels have scored seams at one side.
FULL = (0, 48, 96, 144, 0, 48, 0, 192, 48, 0, 240, 96, 384, 0, 432, 0)
PLAIN, LAMP = 288, 312
LEFT, RIGHT, PIER = 336, 348, 360


@lru_cache(maxsize=None)
def sheet(name):
    with Image.open(SHEETS / f"{name}.png") as src:
        if src.size != (480, 192):
            raise ValueError(f"Unexpected wall sheet size for {name}")
        return src.convert("RGBA")


def face(image, x, base, width, rise, finish):
    """Fit a terrace of width tiles on a shared pixel baseline (exclusive)."""
    if rise not in FACE_TOP or width <= 0:
        raise ValueError((x, base, width, rise))
    y0 = FACE_TOP[rise]
    h = STEP * rise
    right = x + STEP * width
    atlas = sheet(finish)
    seed = x // STEP * 13 + base // STEP * 23

    def put(source, w):
        nonlocal x
        image.paste(atlas.crop((source, y0, source + w, y0 + h)), (x, base - h))
        x += w

    if width == 1:
        put(LAMP if seed % 7 == 0 else PLAIN, STEP)
        return
    # Pier ends meet in pairs. The foot of every stud stays on the same
    # line as the door. Never crop half a vent to close a short return.
    put(LEFT, STEP // 2)
    space = width - 1
    while space:
        if space == 1:
            put(LAMP if seed % 3 == 0 else PLAIN, STEP)
            space -= 1
        elif space % 7 == 1 and x >= right - (width - 3) * STEP:
            put(PIER, STEP)
            space -= 1
        else:
            choice = FULL[(seed + x // STEP * 3) % len(FULL)]
            put(choice, 2 * STEP)
            space -= 2
    put(RIGHT, STEP // 2)
    assert x == right


def plate(image, x, y, width, finish, paired):
    """Lay a row of roof, avoiding partial fittings at its exposed edges."""
    if width not in (1, 2):
        raise ValueError(width)
    row = (y // STEP) % 2
    # Both halves of a service hatch must have the same finish and be
    # free of steps. Keep single courses free of equipment.
    seed = ((x // STEP * 7919) ^ (y // 48 * 2539)) % 41
    if width == 2:
        column = (0, 48, 96, 144)[seed % 4]
        if paired and seed < 5:
            column = (192, 240, 288, 336, 192)[seed]
    else:
        column = 384 + STEP * (seed % 3)
    top = ROOF + row * STEP
    sample = sheet(finish).crop((column, top, column + width * STEP, top + STEP))
    image.paste(sample, (x, y))
