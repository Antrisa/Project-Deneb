"""Assemble the 24 px room plates exported from artwork/station/rooms.

Room symbols still drive wallpaper, footsteps and interactions. The plate
names below only select materials. Never stamp a lamp across a doorway,
through a cupboard or halfway round a corner.
"""
from functools import lru_cache
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SHEETS = ROOT / "artwork/station/rooms"
T = 24

# The main room and the hall share one timber course. Existing bedroom
# and studio tints still belong to the individual resident.
FINISH = {
    "aptPlayer": ("berth", "oak"),
    "aptCoop": ("meridian", "maple"),
    "aptB": ("market", "oak"),
    "aptA": ("meridian", "maple"),
    "aptDoc": ("cloud", "maple"),
    "aptSec": ("cloud", "walnut"),
    "aptMoog": ("lilac", "oak"),
    "aptEmpty": ("stacks", "walnut"),
    "flatQuill": ("meridian", "walnut"),
    "flatIxali": ("velvet", "maple"),
    "flatTarBesh": ("tide", "walnut"),
    "bar": ("lounge", "walnut"),
    "furn": ("cedar", "oak"),
    "armoury": ("forge", "tread"),
    "fab": ("forge", "apron"),
    "medbay": ("clinic", "marble"),
    "library": ("stacks", "maple"),
    "weaver": ("velvet", "walnut"),
    "bram": ("market", "oak"),
    "home1": ("meridian", "maple"),
    "home2": ("cloud", "walnut"),
    "home3": ("tide", "oak"),
    "home4": ("lilac", "maple"),
    "home5": ("berth", "oak"),
    "home6": ("market", "walnut"),
    "home7": ("stacks", "oak"),
    "home8": ("velvet", "maple"),
}
EDGES = dict(seam="1d2439", seam_hi="485773", left="182336", right="495770",
             top="1c2134", top_hi="5e7487", lip="957367", lip_lo="533a42", foot="332432")


def design(key):
    return FINISH.get(key.split("_", 1)[0])


def parquet(sheet):
    """Short boards laid at right angles, in the same timber as the plates.
    Use a complete 192-pixel repeat. Each board spans four batten widths
    and the pair of directions repeats every eight along either axis.
    """
    y, x = np.indices(sheet.shape[:2])
    u, v = x + y, y - x
    col, row = u // T, v // T
    run = (col - row) % 8
    left = run < 4
    along = np.where(left, run * T + u % T, (7 - run) * T + v % T)
    across = np.where(left, v % T, u % T)
    # Label boards in their own coordinates. Reducing both indices
    # modulo eight keeps complete planks through all four repeat seams.
    a = np.where(left, col - run, col) % 8
    b = np.where(left, row, row + run - 7) % 8
    label = (a * 17 + b * 29 + a * b * 13 + 5 * left) % 37
    shade = (label % 7 - 3) * 3 + np.where(left, 2, -2)
    # Short grain marks run with the board. Both axes share a parity,
    # so a two-unit diagonal stroke is a continuous one-pixel line.
    for salt, delta in [(3, -13), (5, 10), (13, -8), (17, 14), (29, -9)]:
        start = 7 + (label * salt + salt * 7) % 61
        knot = 3 + (label * (salt + 2) + salt) % 17
        streak = (along >= start) & (along < start + 7 + (salt + label) % 16)
        shade[streak & (abs(across - knot - .5) < 1)] += delta
    # A few small checks and a reflected pinprick on the cut end.
    knot = abs(along - (19 + label * 3 % 52)) + 2 * abs(across - (6 + label * 5 % 12))
    shade[(label % 3 != 0) & (knot < 4)] -= 20
    shade[(label % 3 != 0) & (knot == 5)] += 8
    shade[(abs(along - 6) + abs(across - 6) <= 1) & (label % 2 == 0)] += 20
    shade[(along == 1) | (across == 1)] += 14
    shade[(along == 4 * T - 1) | (across == T - 1)] -= 7
    shade[(along == 0) | (across == 0)] -= 28
    base = np.median(sheet.reshape(-1, 3), axis=0)
    return np.clip(base + shade[:, :, None] * [1.0, .85, .68], 0, 255).astype(np.uint8)


def materials(key, table):
    wood = design(key)[1]
    fields = {
        "home/kitchen": "galley", "home/bath": "porcelain",
        "home/deck": wood, "home/dining": "terracotta",
        "home/navy": "ocean", "home/carpet": "wine",
        "home/slate": "module", "home/hearth": "oak",
    }
    result = {}
    for c, (name, tint) in table.items():
        material = wood if c == "o" else fields[name]
        if c == "o" and key in ("home1", "home4", "home6", "home8"):
            material = "parquet_" + wood
        result[c] = ("surfaces/" + material, tint)
    return result


@lru_cache(maxsize=None)
def plate(name):
    with Image.open(SHEETS / (name + ".png")) as art:
        assert art.size == (288 if name.endswith("_trim") else 192, 96)
        return np.asarray(art.convert("RGBA"))


@lru_cache(maxsize=None)
def footprint(name):
    with Image.open(ROOT / "art/lunar" / (name + ".png")) as pic:
        return pic.width, pic.height, pic.convert("RGBA").getchannel("A").getbbox()


def bounds(props):
    """Same bottom alignment and offsets as main.gd _spawn_prop."""
    for row in props:
        name, x, y, w, h = row[:5]
        u, v = row[6] if len(row) > 6 and isinstance(row[6], (tuple, list)) else (0, 0)
        width, height, rect = footprint(name)
        if not rect:
            continue
        x = x * T + (w * T - width) // 2 + u
        y = (y + h) * T - height + v
        yield name, int(x + rect[0]), int(y + rect[1]), int(x + rect[2]), int(y + rect[3])


def caps(key, roof, yy, xx, cuts):
    art = plate(design(key)[0])
    # Only place a ventilator where all of its pixels lie on a full cap.
    full = roof[:, :roof.shape[1] // 48 * 48].copy()
    for x0, y0, x1, y1 in cuts:
        full[max(0, int(y0*T)):int(y1*T), max(0, int(x0*T)):int(x1*T)] = False
    y, x = np.nonzero(full.reshape(roof.shape[0] // T, T, -1, 48).all(axis=(1, 3)))
    img = art[48 + yy % T, xx % 96, :3].copy()
    for i, j in zip(y, x):
        if (j * 3 + 2 * i) % 7:
            continue
        u = j % 2 * 48
        img[i*T:(i+1)*T, j*48:(j+1)*48] = art[72:, u:u+48, :3]
    return img / np.float32(255)


def exterior(trim, image, face, by, v, xx, chars, door_cuts, key):
    """Clad the last two courses below each room that face the moon."""
    ty = (by + 1) // T
    tx = xx // T
    below = chars[np.minimum(len(chars)-1, ty), tx]
    # Follow the cut edge of a diagonal to the next complete cell.
    step = np.isin(below, [ord("#"), ord("W")])
    outside = face & (chars[np.minimum(len(chars)-1, ty + step), tx] == ord("~"))
    image[outside] = trim[48 + v[outside], xx[outside] % 48, :3] / np.float32(255)

    # The four-tile cut is the north-facing exit. Register the support
    # columns to its centre. Leave partial plates at corners plain.
    north = next((cut for cut in door_cuts if cut[2] - cut[0] == 4), None)
    if not north:
        return
    centre = int(round((north[0] + 2) * T))
    badge = key in ("medbay", "weaver", "bram", "library", "furn", "fab", "bar", "armoury")
    for direction in (-1, 1):
        x = centre - 84 if direction < 0 else centre + 36
        part = 0
        while 0 <= x <= image.shape[1] - 48:
            if part == 0:
                plate_id = 2 if direction < 0 else 3
            elif part == 1 and direction > 0 and badge:
                plate_id = 5
            elif part % 5 == 2 and direction < 0:
                plate_id = 1
            elif part % 6 == 3 and direction > 0:
                plate_id = 4
            else:
                plate_id = 0
            if plate_id:
                for y in np.flatnonzero(outside[:, x] & (v[:, x] == 0)):
                    box = np.s_[y:y+48, x:x+48]
                    if outside[box].all() and (by[box] == y+47).all():
                        u = plate_id * 48
                        image[box] = trim[48:, u:u+48, :3] / np.float32(255)
            x += direction * 48
            part += 1


def wall_details(key, face, open_cells, chars, xx, v, by, props, room_doors, door_cuts):
    art = plate(design(key)[0])
    image = art[v, xx % 96, :3] / np.float32(255)
    lamps = np.zeros_like(face)
    fittings = np.zeros_like(face)
    clear = face.copy()
    for _, x0, y0, x1, y1 in bounds(props):
        clear[max(0, y0-3):y1+3, max(0, x0-3):x1+3] = False
    for x, y, w, h in room_doors:
        clear[max(0, (y-3)*T):(y+h)*T, (x-1)*T:(x+w+1)*T] = False

    # Restrict the mounts to straight runs above open floor, even in
    # expanded apartments with diagonal walls in the annex.
    style = "locker" if key == "armoury" else design(key)[0]
    trim = plate(style + "_trim")
    exterior(trim, image, face, by, v, xx, chars, door_cuts, key)
    small, light, wide = art[:48, 96:144], art[:48, 144:], art[48:, 96:]
    herb, clock, books, chart, vent, towels = np.hsplit(trim[:48], 6)
    room_art = [herb, books, small, chart, clock]
    start_id = sum(map(ord, key.split("_", 1)[0]))
    used_wide = False
    hung = 0
    for room_y in range(2, len(open_cells)):
        y = (room_y - 2) * T
        span = slice(y, y + 48)
        valid = np.repeat(open_cells[room_y], T) & clear[span].all(axis=0)
        valid &= (v[y] == 0) & (v[y + 47] == 47)
        for x0, x1 in np.flatnonzero(np.diff(np.r_[False, valid, False])).reshape(-1, 2):
            width = x1 - x0
            if width < 48:
                continue
            middle = (x0 + x1) // 2
            use = chr(int(chars[room_y, middle // T]))
            motif = room_art[(start_id + hung) % len(room_art)]
            hung += 1
            if use == "t":
                picks = [(middle, towels)]
                if width >= 202:
                    picks = [(x0 + 43, vent), (x1 - 43, towels)]
            elif use == "k":
                picks = [(middle, herb)]
            elif width >= 236 and not used_wide:
                picks = [(x0 + 38, light), (middle, wide), (x1 - 38, light)]
                used_wide = True
            elif use == "o" and width >= 108 and not used_wide:
                picks = [(middle, wide)]
                used_wide = True
            elif width >= 176:
                picks = [(x0 + 35, light), (middle, motif), (x1 - 35, light)]
            elif width >= 132:
                picks = [(x0 + 32, motif), (x1 - 32, light)]
            elif width >= 108 and not used_wide:
                picks = [(middle, wide)]
                used_wide = True
            elif width >= 80:
                picks = [(middle, motif)]
            elif width >= 60 or key == "aptEmpty":
                picks = [(middle, light)]
            else:
                continue
            for pivot, item in picks:
                start = pivot - item.shape[1] // 2
                box = span, slice(start, start + item.shape[1])
                alpha = item[..., 3:4] / np.float32(255)
                image[box] += alpha * (item[..., :3] / np.float32(255) - image[box])
                fittings[box] |= item[..., 3] > 70
                if item is light:
                    lamps[y + 47, pivot-6:pivot+6] = True
    return image, fittings, lamps


def finish_floor(key, image, pixels, props, table=None):
    """Anchor fixed cabinets and furniture to the floor beneath their feet."""
    from scipy.ndimage import maximum_filter

    # A narrow brass strip between the glazed kitchen tile and timber.
    kitchen = pixels == ord("k")
    room = pixels == ord("o")
    # Homes with one timber floor throughout have no joint to cover.
    joint = table is None or table.get("k") != table.get("o")
    if kitchen.any() and joint:
        for layer, colour in enumerate([(110, 62, 50), (226, 165, 91), (100, 61, 50)]):
            lip = kitchen & maximum_filter(room, size=7 - 2 * layer)
            image[lip, :3] = colour
    shade = np.zeros(pixels.shape, dtype=np.uint8)
    for name, x0, y0, x1, foot in bounds(props):
        if foot <= 0 or y0 >= len(image):
            continue
        middle = (x0 + x1) // 2
        radius = max(5, (x1 - x0) // 2 - 2)
        if name in ("cafe_table", "bar_table", "bedside_lamp"):
            radius = 9
        for dx, dy, strength in [(4, 5, 30), (2, 3, 48), (0, 1, 68)]:
            height = max(0, foot - 8)
            for j in range(height, min(len(shade), foot + dy)):
                end = max(0, j - foot + 2)
                half = max(1, radius + dx - end)
                part = shade[j, max(0, middle - half):middle + half]
                np.maximum(part, strength, out=part)
    shaded = shade > 0
    if shaded.any():
        amount = shade[shaded, None] / 255
        image[shaded, :3] = image[shaded, :3] * (1 - amount) + (40, 22, 50) * amount
