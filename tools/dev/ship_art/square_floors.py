"""Square floors and thin walls in the ships' cut-aways (7 Dec 2026).

    python3 -I tools/dev/ship_art/square_floors.py [ship ...] [--write]     (from the repo root)

Zachary, 7 Dec: "in FTL the floor is a grid and the the npcs can stand in each grid sqaure, our floors are also a grid
but the sqaures are not where the NPCs stand and it bothers me", and "also the interiour walls are alittle thick".
Crew stand on floor tiles half a room cell each way (ShipBattle.TILE, 12 ship px, 24 cut-away px), four to a cell.
The art pack (6 Dec) drew its floor seams a pixel or two off those tiles, thick wall blocks over the floor, and each
room's machine on the middle of a wall, across two tiles. This redraws the floor inside every room as one square
per tile, the walls between rooms 6 px thick (3 ship px) with a doorway at each door, the outside walls' inner face
2 px, and moves each system's machine into the tile its console is in (ShipBattle._console_at, the tile beside
_desk_tile, where whoever mans it stands). Other machines (cargo crates and the like) move into the square they were
mostly on; floor markings that aren't machines (the medbay's crosses) stay where they are. The hull, the frame and
everything outside the rooms are left alone. The floor and wall colours are each picture's own.

Both cut-aways of a ship (interior.png, interior_rabble.png; a repaint's machines are found where the plain one's
are), and the starter's interior_broken.png (its rooms are the plain one's). Without --write it only draws
before-and-after sheets in /tmp/square_floors/. Run it once on the artist's art: it reads the floor it redraws.
"""
import colorsys, os, sys, zlib
from collections import Counter
import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import upright_machines as U                 # the ship tables, the machine modules (and chdir to the repo root)

K = U.K                                      # cut-away px to a room cell
T = K // 2                                   # a floor tile: where one crew member stands
WALL = 3                                     # an inner wall: this many px into each room
BAND = 2                                     # an outside wall's inner face, inside the room (the frame is outside)
DOOR = 10                                    # a doorway: this many px each side of the door's middle (the slab is 20)
GAP = 4                                      # a machine stands this far from the wall line
TURNS = list(U.TURN.items()) + [("as is", None)]
SCALES = np.arange(0.55, 0.91, 0.03)


def lum(c):
    return max(c[:3])


def sat(c):
    m = max(c[:3])
    return 0.0 if m == 0 else (m - min(c[:3])) / m


def rgba(c):
    return np.array(tuple(c[:3]) + (255,))


def owner(d):
    m = {}
    for r in d["rooms"]:
        for c in U.room_cells(r):
            m[c] = r
    return m


def door_set(d, key="doors"):
    return {frozenset((tuple(p[0]), tuple(p[1]))) for p in d.get(key, [])}


def console_at(d, room):
    """ShipBattle._console_at: the cell whose wall holds the room's console, and which wall."""
    x, y, w, h = room["cells"]
    sides = [(1, 0), (0, -1), (0, 1), (-1, 0)] if room["sys"] == "pilot" else [(0, -1), (0, 1), (-1, 0), (1, 0)]
    doors = door_set(d)
    for sx, sy in sides:
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                there = (xx + sx, yy + sy)
                if x <= there[0] < x + w and y <= there[1] < y + h:
                    continue
                if frozenset(((xx, yy), there)) in doors:
                    continue
                return (xx, yy), (sx, sy)
    return (x, y), (0, -1)


def machine_tile(d, room):
    """The tile the console's machine stands in: next to ShipBattle._desk_tile, toward the wall."""
    (cx, cy), (sx, sy) = console_at(d, room)
    t = [cx * 2, cy * 2]
    if (sx, sy) == (0, -1):
        t[1] += 1
    elif (sx, sy) == (-1, 0):
        t[0] += 1
    return (t[0] + sx, t[1] + sy), (sx, sy)


def tint(c):
    m = sum(c[:3]) / 3.0
    return [v - m for v in c[:3]]


def lineness(a, inside, c):
    """How much of colour c lies in lines one pixel thin (floor seams do; shadows and markings don't)."""
    hit = inside & (np.abs(a[:, :, :3] - np.array(c)).sum(axis=2) == 0)
    if hit.sum() == 0:
        return 0.0
    h = hit[1:-1, 1:-1] & hit[1:-1, :-2] & hit[1:-1, 2:] & ~hit[:-2, 1:-1] & ~hit[2:, 1:-1]
    v = hit[1:-1, 1:-1] & hit[:-2, 1:-1] & hit[2:, 1:-1] & ~hit[1:-1, :-2] & ~hit[1:-1, 2:]
    return float((h | v).sum()) / float(hit.sum())


def hue_gap(a, b):
    ha = colorsys.rgb_to_hsv(*[v / 255.0 for v in a[:3]])[0] * 360
    hb = colorsys.rgb_to_hsv(*[v / 255.0 for v in b[:3]])[0] * 360
    return min(abs(ha - hb), 360 - abs(ha - hb))


def palette(a, d, frame):
    """Floor face, seam, shadow and highlight; wall cap, body, dark edge and lit edge."""
    inside = room_mask(a, d) & (a[:, :, 3] > 0)
    cnt = Counter(tuple(int(v) for v in p[:3]) for p in a[inside])
    face = cnt.most_common(1)[0][0]
    ft = tint(face)
    lights = [c for c, n in cnt.most_common(40) if c != face and n > 30 and sat(c) <= sat(face) + 0.15
              and (sat(c) <= 0.15 or sat(face) <= 0.08 or hue_gap(c, face) <= 20)
              and 0.6 * lum(face) <= lum(c) <= 1.25 * lum(face) and sum(abs(x - y) for x, y in zip(tint(c), ft)) <= 30]
    darker = [c for c in lights if sum(c) < sum(face)][:3]
    lighter = [c for c in lights if sum(c) > sum(face)]
    seam = max(darker, key=lambda c: lineness(a, inside, c))
    rest = [c for c in darker if c != seam]
    shadow = rest[0] if rest else tuple(int(v * 0.9) for v in seam)
    hi = lighter[0] if lighter and cnt[lighter[0]] > 100 else face
    fc = Counter()
    if frame is not None:
        for p in frame.reshape(-1, 4):
            if p[3] > 0 and lum(p) < 150:
                fc[tuple(int(v) for v in p[:3])] += 1
    walls = [c for c, _ in fc.most_common(6)] or [c for c, _ in cnt.most_common(30) if lum(c) < 140][:4]
    cap = walls[0]
    dark = min(walls[:4], key=sum)
    ct = tint(cap)
    lits = [c for c in walls[1:] if sum(c) > sum(cap) and sum(abs(x - y) for x, y in zip(tint(c), ct)) <= 40]
    lit = lits[0] if lits else tuple(min(255, int(v * 1.3)) for v in cap)
    body = next((c for c, _ in cnt.most_common(40) if lum(c) < 110), cap)
    return {"face": face, "seam": seam, "shadow": shadow, "hi": hi, "cap": cap, "dark": dark, "lit": lit, "body": body,
            "structure": {face, seam, shadow, hi, cap, dark, lit, body} | set(fc) | set(lights)}


def room_mask(a, d):
    m = np.zeros(a.shape[:2], bool)
    for r in d["rooms"]:
        x, y, w, h = r["cells"]
        m[y * K:(y + h) * K, x * K:(x + w) * K] = True
    return m


def detail_mask(a, d, pal):
    """Pixels in the rooms that aren't floor or wall: machines and markings."""
    inside = room_mask(a, d)
    st = np.array(sorted(pal["structure"]))
    rgb = a[:, :, :3]
    near = np.zeros(a.shape[:2], bool)
    for c in st:
        near |= np.abs(rgb - c).sum(axis=2) <= 9
    return inside & (a[:, :, 3] > 0) & ~near


MODS = {}
for name, im in U.MODS.items():
    im = im.crop(im.getbbox())
    for tn, op in TURNS:
        t = im if op is None else im.transpose(op)
        for s in SCALES:
            w, h = max(4, round(t.width * s)), max(4, round(t.height * s))
            m = np.array(t.resize((w, h), Image.NEAREST)).astype(int)
            MODS[(name, tn, round(float(s), 2))] = (m[:, :, :3], m[:, :, 3] > 0)


def match(a, box):
    """The machine module, turned and sized, that best lies over the markings in box: (difference, key, box, mask)."""
    cx, cy = (box[0] + box[2]) / 2, (box[1] + box[3]) / 2
    bw, bh = box[2] - box[0], box[3] - box[1]
    best = None
    for key, (m, op_) in MODS.items():
        h, w = op_.shape
        if w < bw - 6 or h < bh - 6 or w > bw + 10 or h > bh + 10:
            continue
        for dy in range(-5, 6):
            for dx in range(-5, 6):
                x0, y0 = int(round(cx - w / 2)) + dx, int(round(cy - h / 2)) + dy
                if x0 < 0 or y0 < 0 or x0 + w > a.shape[1] or y0 + h > a.shape[0]:
                    continue
                sub = a[y0:y0 + h, x0:x0 + w, :3]
                diff = np.abs(sub - m).sum(axis=2)[op_].mean()
                if best is None or diff < best[0]:
                    best = (diff, key, (x0, y0, x0 + w, y0 + h), op_)
    return best


def greenish(a):
    r, g, b = a[:, :, 0], a[:, :, 1], a[:, :, 2]
    return (g > r + 4) & (g > b + 12)


def slide(a, box):
    """match() over every place in a bigger patch (a machine standing on a floor marking)."""
    best = None
    for key, (m, op_) in MODS.items():
        h, w = op_.shape
        if w < 12 or h < 10:
            continue
        for y0 in range(max(0, box[1] - 2), min(a.shape[0] - h, box[3] + 2 - h) + 1):
            for x0 in range(max(0, box[0] - 2), min(a.shape[1] - w, box[2] + 2 - w) + 1):
                diff = np.abs(a[y0:y0 + h, x0:x0 + w, :3] - m).sum(axis=2)[op_].mean()
                if best is None or diff < best[0]:
                    best = (diff, key, (x0, y0, x0 + w, y0 + h), op_)
    return best


FIT = 90                                     # a module lying over the markings with less difference than this is it


def find(a, d, pal):
    """The machines (module matches) and the other markings in a cut-away, and the medbay's floor colours."""
    det = detail_mask(a, d, pal)
    med = np.zeros(det.shape, bool)
    for r in d["rooms"]:
        if r["sys"] == "medbay":
            x, y, w, h = r["cells"]
            med[y * K:(y + h) * K, x * K:(x + w) * K] = True
    cross = det & med & greenish(a)
    if cross.sum() < 300:                        # no crosses on this medbay's floor (a green machine isn't one)
        cross[:] = False
    crosses = Counter(tuple(int(v) for v in p[:3]) for p in a[cross])
    det &= ~cross
    old_walls = walls_mask(a, d, pal)
    reach = open_floor(a, d, pal)
    on_walls = ndimage.binary_dilation(ndimage.binary_closing(old_walls, iterations=3), iterations=2)
    # a pod bay's hatches and launcher stay as the artist drew them: a hatch to each square already
    pods = np.zeros(det.shape, bool)
    for r in d["rooms"]:
        if r["sys"] == "pods":
            x, y, w, h = r["cells"]
            pods[y * K:(y + h) * K, x * K:(x + w) * K] = True
    lab, n = ndimage.label(ndimage.binary_dilation(det, iterations=2))
    machines, marks = [], []
    for i in range(1, n + 1):
        part = (lab == i) & det
        cnt = int(part.sum())
        if cnt < 3:
            continue
        ys, xs = np.where(part)
        box = (int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1)
        if (part & pods).sum() * 2 >= cnt:
            marks.append({"box": box, "mask": whole(a, d, pal, part, box, old_walls, reach), "n": cnt, "best": "pods"})
            continue
        m = match(a, box) if cnt >= 15 else None
        if cnt >= 15 and (m is None or m[0] >= FIT) and (box[2] - box[0] > 24 or box[3] - box[1] > 24):
            m = slide(a, box)
        if m is not None and m[0] < FIT:
            x0, y0, x1, y1 = m[2]
            full = np.zeros(a.shape[:2], bool)
            full[y0:y1, x0:x1] = m[3]
            near = np.zeros_like(full)
            near[max(0, y0 - 2):y1 + 2, max(0, x0 - 2):x1 + 2] = True
            full |= near & det
            machines.append({"diff": round(float(m[0]), 1), "mod": m[1][0], "turn": m[1][1], "box": m[2], "mask": full})
            rest = part & ~near                          # anything else in the patch stays where it is
            if rest.sum() >= 3 and (rest & on_walls).sum() * 2 < rest.sum():
                marks.append({"box": box, "mask": whole(a, d, pal, rest, box, old_walls | full, reach), "n": int(rest.sum())})
        elif (part & on_walls).sum() * 2 >= cnt:
            continue                                     # trim on the artist's thick walls: they're gone
        else:
            marks.append({"box": box, "mask": whole(a, d, pal, part, box, old_walls, reach) if cnt >= 15 else part, "n": cnt,
                          "best": m and (round(float(m[0]), 1), m[1])})
    return machines, marks, [c for c, _ in crosses.most_common(2)]


def walls_mask(a, d, pal):
    """The artist's thick walls: wall-coloured blocks at least 4 px thick that stand on a room's edge (not a pod
    hatch or a fitting in the middle of a room)."""
    walls = np.array(sorted({pal["cap"], pal["dark"], pal["lit"], pal["body"]}))
    dark = np.zeros(a.shape[:2], bool)
    for c in walls:
        dark |= np.abs(a[:, :, :3] - c).sum(axis=2) <= 9
    dark &= a[:, :, 3] > 0
    thick = ndimage.binary_opening(dark, np.ones((4, 4), bool))
    own = owner(d)
    line = np.zeros(a.shape[:2], bool)
    for (cx, cy), room in own.items():
        for side in ((0, -1), (0, 1), (-1, 0), (1, 0)):
            if own.get((cx + side[0], cy + side[1])) is room:
                continue
            x0, y0 = cx * K, cy * K
            if side == (0, -1):
                line[max(0, y0 - 2):y0 + 3, x0:x0 + K] = True
            elif side == (0, 1):
                line[y0 + K - 3:y0 + K + 2, x0:x0 + K] = True
            elif side == (-1, 0):
                line[y0:y0 + K, max(0, x0 - 2):x0 + 3] = True
            else:
                line[y0:y0 + K, x0 + K - 3:x0 + K + 2] = True
    lab, _ = ndimage.label(thick, np.ones((3, 3), bool))
    ids = np.unique(lab[line & thick])
    on_edge = np.isin(lab, ids[ids > 0])
    return ndimage.binary_dilation(on_edge, iterations=1)


def open_floor(a, d, pal):
    """The artist's floor that runs to a wall: every floor-coloured patch touching a room's edge. A fitting's own
    floor-coloured panels, inside its outline, don't."""
    floors = np.array(sorted({pal["face"], pal["seam"], pal["shadow"], pal["hi"]}))
    fl = np.zeros(a.shape[:2], bool)
    for c in floors:
        fl |= np.abs(a[:, :, :3] - c).sum(axis=2) <= 9
    fl &= room_mask(a, d)
    own = owner(d)
    seed = np.zeros_like(fl)
    for (cx, cy), room in own.items():
        x0, y0 = cx * K, cy * K
        if own.get((cx, cy - 1)) is not room:
            seed[y0:y0 + 12, x0:x0 + K] = True
        if own.get((cx, cy + 1)) is not room:
            seed[y0 + K - 12:y0 + K, x0:x0 + K] = True
        if own.get((cx - 1, cy)) is not room:
            seed[y0:y0 + K, x0:x0 + 12] = True
        if own.get((cx + 1, cy)) is not room:
            seed[y0:y0 + K, x0 + K - 12:x0 + K] = True
    lab, _ = ndimage.label(fl)
    ids = np.unique(lab[seed & fl])
    return np.isin(lab, ids[ids > 0])


def whole(a, d, pal, part, box, old_walls, reach):
    """A marking that isn't a known machine (a Custodian ship's own fittings): the piece of it that the open floor
    doesn't reach, less the old walls."""
    x0, y0 = max(0, box[0] - 64), max(0, box[1] - 64)
    x1, y1 = min(a.shape[1], box[2] + 64), min(a.shape[0], box[3] + 64)
    keep = ~reach[y0:y1, x0:x1] & ~old_walls[y0:y1, x0:x1] & (a[y0:y1, x0:x1, 3] > 0) & room_mask(a, d)[y0:y1, x0:x1]
    lab2, _ = ndimage.label(keep, np.ones((3, 3), bool))
    ids = np.unique(lab2[part[y0:y1, x0:x1] & keep])
    keep = np.isin(lab2, ids[ids > 0])
    out = np.zeros(a.shape[:2], bool)
    out[y0:y1, x0:x1] = keep
    return out | part


def patch(a, mach):
    """The machine's pixels, cut out and stood upright (the cockpit seat keeps its turn: it faces the nose)."""
    x0, y0, x1, y1 = mach["box"]
    ys, xs = np.where(mach["mask"])
    bx0, by0, bx1, by1 = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
    px = a[by0:by1, bx0:bx1].copy()
    pm = mach["mask"][by0:by1, bx0:bx1].copy()
    if mach["mod"] != "pilot" and mach["turn"] in U.BACK:
        px, pm = U.BACK[mach["turn"]](px), U.BACK[mach["turn"]](pm)
    return px, pm


MOD_FOR = dict(U.MOD_FOR, cannon="weapons")


def edge_depth(own, room, cell, side, bands):
    """How far a wall on this side of a cell reaches into it (0 for none)."""
    nb = own.get((cell[0] + side[0], cell[1] + side[1]))
    if nb is room:
        return 0
    return WALL if nb is not None else bands.get((cell, side), BAND)


def free_rect(own, room, tile, bands):
    tx, ty = tile
    cell = (tx // 2, ty // 2)
    x0, y0 = tx * T, ty * T
    l = edge_depth(own, room, cell, (-1, 0), bands) if tx % 2 == 0 else 0
    r = edge_depth(own, room, cell, (1, 0), bands) if tx % 2 == 1 else 0
    t = edge_depth(own, room, cell, (0, -1), bands) if ty % 2 == 0 else 0
    b = edge_depth(own, room, cell, (0, 1), bands) if ty % 2 == 1 else 0
    return x0 + l + 1, y0 + t + 1, x0 + T - r - 1, y0 + T - b - 1


def place(d, own, mach, size, bands):
    """Where a machine goes: (x0, y0, tile). A system's machine stands in its console's tile against the console's
    wall; anything else in the square its middle is on, against the wall it was against."""
    x0, y0, x1, y1 = mach["box"]
    w, h = size
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    room = own.get((int(cx) // K, int(cy) // K))
    if room is None:
        return x0, y0, None
    if MOD_FOR.get(room["sys"], room["sys"]) == mach["mod"]:
        (tx, ty), side = machine_tile(d, room)
    else:
        tx, ty = int(cx) // T, int(cy) // T
        rx, ry, rw, rh = room["cells"]
        gaps = {(0, -1): y0 - ry * K, (0, 1): (ry + rh) * K - y1, (-1, 0): x0 - rx * K, (1, 0): (rx + rw) * K - x1}
        side = min(gaps, key=gaps.get)
        if gaps[side] > 12:
            side = None
    fx0, fy0, fx1, fy1 = free_rect(own, room, (tx, ty), bands)
    nx, ny = fx0 + (fx1 - fx0 - w) // 2, fy0 + (fy1 - fy0 - h) // 2
    if side == (0, -1):
        ny = fy0
    elif side == (0, 1):
        ny = fy1 - h
    elif side == (-1, 0):
        nx = fx0
    elif side == (1, 0):
        nx = fx1 - w
    return nx, ny, (tx, ty)


FULL = 6                                     # an outside wall drawn whole inside the room, where the frame is thin


def bands(a, frame, d):
    """How deep each outside wall's face is drawn inside the room: BAND where the frame's wall is thick outside the
    room, FULL where it's a line (the starter's cockpit)."""
    comp = a.copy()
    if frame is not None:
        f = frame[:, :, 3] > 0
        comp[f] = frame[f]
    own = owner(d)
    out = {}
    for (cx, cy), room in own.items():
        for side in ((0, -1), (0, 1), (-1, 0), (1, 0)):
            if (cx + side[0], cy + side[1]) in own:
                continue
            runs = []
            for s in range(12, 36):
                n = 0
                for k in range(1, 16):
                    if side == (0, -1):
                        x, y = cx * K + s, cy * K - k
                    elif side == (0, 1):
                        x, y = cx * K + s, (cy + 1) * K - 1 + k
                    elif side == (-1, 0):
                        x, y = cx * K - k, cy * K + s
                    else:
                        x, y = (cx + 1) * K - 1 + k, cy * K + s
                    if not (0 <= x < a.shape[1] and 0 <= y < a.shape[0]) or comp[y, x, 3] == 0 or lum(comp[y, x]) >= 150:
                        break
                    n += 1
                runs.append(n)
            out[((cx, cy), side)] = BAND if sorted(runs)[len(runs) // 2] >= 4 else FULL
    return out


def vent_here(seed, tx, ty):
    return zlib.crc32(("%s/%d/%d" % (seed, tx, ty)).encode()) % 10 == 0


def wall_layers(side, depth, pal):
    """A wall's rows (or columns) from the room's edge inward, lit from the top left."""
    cap, dark, lit = (rgba(pal[k]) for k in ("cap", "dark", "lit"))
    if depth == WALL:                        # half of a wall between two rooms
        return [cap, cap, dark] if side in ((0, -1), (-1, 0)) else [cap, lit, dark]
    if depth == FULL:
        return [dark, lit, cap, cap, cap, dark] if side in ((0, -1), (-1, 0)) else [dark, cap, cap, cap, lit, dark]
    return [cap, dark]


def paint_floor(out, d, pal, seed, busy, band, crosses):
    own = owner(d)
    face, seam, shadow, hi = (rgba(pal[k]) for k in ("face", "seam", "shadow", "hi"))
    cap, dark, lit = (rgba(pal[k]) for k in ("cap", "dark", "lit"))
    doors = door_set(d)
    locks = door_set(d, "airlocks")
    vents = set()
    # the squares: one for each place a crew member stands
    for (cx, cy), room in sorted(own.items()):
        for j in range(2):
            for i in range(2):
                tx, ty = cx * 2 + i, cy * 2 + j
                x0, y0 = tx * T, ty * T
                out[y0:y0 + T, x0:x0 + T] = face
                out[y0 + 1, x0 + 1:x0 + T] = hi
                out[y0, x0:x0 + T] = seam
                out[y0:y0 + T, x0] = seam
                for (rx, ry) in ((3, 3), (T - 3, 3), (3, T - 3), (T - 3, T - 3)):
                    out[y0 + ry, x0 + rx] = seam
                if room["sys"] == "medbay" and len(crosses) == 2:
                    if (tx, ty) in busy:
                        continue
                    # a green cross on each square of the medbay, where the hurt stand to heal
                    fill, rim = rgba(crosses[0]), rgba(crosses[1])
                    if sum(crosses[0][:3]) < sum(crosses[1][:3]):
                        fill, rim = rim, fill
                    mx, my = x0 + 12, y0 + 12
                    for (ax, ay, bx, by) in ((mx - 3, my - 8, mx + 3, my + 8), (mx - 8, my - 3, mx + 8, my + 3)):
                        out[ay:by, ax:bx] = rim
                    for (ax, ay, bx, by) in ((mx - 2, my - 7, mx + 2, my + 7), (mx - 7, my - 2, mx + 7, my + 2)):
                        out[ay:by, ax:bx] = fill
                elif vent_here(seed, tx, ty) and (tx, ty) not in busy and (tx - 1, ty) not in vents \
                        and (tx, ty - 1) not in vents and (tx + 1, ty - 1) not in vents:
                    vents.add((tx, ty))
                    vx, vy = x0 + 6, y0 + 8
                    out[vy:vy + 9, vx:vx + 13] = shadow
                    for k in range(1, 9, 2):
                        out[vy + k, vx + 1:vx + 12] = seam

    def doorway(a, b):
        return frozenset((a, b)) in doors or frozenset((a, b)) in locks

    # the walls: between rooms (a doorway at each door), and the inside face of the outside walls; and the shadow
    # each wall on the top or left casts on the floor
    for (cx, cy), room in own.items():
        x0, y0 = cx * K, cy * K
        for side in ((0, -1), (0, 1), (-1, 0), (1, 0)):
            dx, dy = side
            nb = own.get((cx + dx, cy + dy))
            if nb is room:
                continue
            gap = doorway((cx, cy), (cx + dx, cy + dy))
            depth = WALL if nb is not None else band.get(((cx, cy), side), BAND)
            layers = wall_layers(side, depth, pal)
            casts = side in ((0, -1), (-1, 0))
            for s in range(K):
                if gap and abs(s - K // 2 + 0.5) < DOOR:
                    continue
                for k, col in enumerate(layers + ([shadow, shadow] if casts else [])):
                    if dy == -1:
                        px, py = x0 + s, y0 + k
                    elif dy == 1:
                        px, py = x0 + s, y0 + K - 1 - k
                    elif dx == -1:
                        px, py = x0 + k, y0 + s
                    else:
                        px, py = x0 + K - 1 - k, y0 + s
                    if k >= len(layers) and tuple(out[py, px, :3]) in (tuple(dark[:3]), tuple(cap[:3]), tuple(lit[:3])):
                        continue                          # a shadow doesn't fall on a wall
                    out[py, px] = col
            if gap:                                       # the wall's ends at the doorway
                for s in (K // 2 - DOOR, K // 2 + DOOR - 1):
                    for k in range(depth):
                        if dy != 0:
                            out[y0 + (k if dy < 0 else K - 1 - k), x0 + s] = dark
                        else:
                            out[y0 + s, x0 + (k if dx < 0 else K - 1 - k)] = dark
    # a post where walls between rooms meet from two ways
    for (cx, cy) in own:
        X, Y = cx * K, cy * K
        quad = [own.get((cx - 1, cy - 1)), own.get((cx, cy - 1)), own.get((cx - 1, cy)), own.get((cx, cy))]
        if any(q is None for q in quad):
            continue
        across = quad[0] is not quad[2] or quad[1] is not quad[3]
        down = quad[0] is not quad[1] or quad[2] is not quad[3]
        if not (across and down):
            continue
        p = WALL + 1
        out[Y - p:Y + p, X - p:X + p] = dark
        out[Y - p + 1:Y + p - 1, X - p + 1:X + p - 1] = cap
        out[Y - p + 1, X - p + 1:X + p - 1] = lit


def regrid(a, d, frame, found=None, seed=""):
    """The cut-away with square floors. found: the plain picture's machines and markings, for a repaint."""
    pal = palette(a, d, frame)
    found = found if found is not None else find(a, d, pal)
    machines, marks, crosses = found
    own = owner(d)
    band = bands(a, frame, d)
    cut = [patch(a, m) for m in machines]
    spots = [place(d, own, m, (px.shape[1], px.shape[0]), band) for m, (px, pm) in zip(machines, cut)]
    busy = {s[2] for s in spots if s[2] is not None}
    for mk in marks:
        ys, xs = np.where(mk["mask"])
        x0, y0, x1, y1 = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
        busy |= {(tx, ty) for tx in range(x0 // T, (x1 - 1) // T + 1) for ty in range(y0 // T, (y1 - 1) // T + 1)}
    out = a.copy()
    inside = room_mask(a, d)
    paint_floor(out, d, pal, seed, busy, band, crosses)
    for mk in marks:                                     # markings stay where they are
        out[mk["mask"]] = a[mk["mask"]]
    for (px, pm), (nx, ny, _) in zip(cut, spots):
        h, w = pm.shape
        reg = out[ny:ny + h, nx:nx + w]
        reg[pm] = px[pm]
    out[~inside] = a[~inside]
    return out, found, spots, pal


D = dict(U.D)
D.update(U.gd_data.const(U.P, "ANA_SHIPS"))       # Ana's corsair and the loyalist gunship


def jobs(names):
    for sid, d in sorted(D.items()):
        base = U.art_dir(d) or sid
        if names and base not in names and sid not in names:
            continue
        yield sid, base, d


def load(p):
    return np.array(Image.open(p).convert("RGBA")).astype(int) if os.path.exists(p) else None


def run(names, write=False):
    os.makedirs("/tmp/square_floors", exist_ok=True)
    report = []
    for sid, base, d in jobs(names):
        p = "art/ships/%s/interior.png" % base
        a = load(p)
        if a is None:
            continue
        b, found, spots, pal = regrid(a, d, load("art/ships/%s/frame.png" % base), seed=base)
        outs = [(p, a, b)]
        pr = "art/ships/%s/interior_rabble.png" % base
        ar = load(pr)
        if ar is not None:
            fr = load("art/ships/%s/frame_rabble.png" % base)
            br, _, _, _ = regrid(ar, d, fr if fr is not None else load("art/ships/%s/frame.png" % base), found, seed=base)
            outs.append((pr, ar, br))
        pb = "art/ships/%s/interior_broken.png" % base
        ab = load(pb)
        if ab is not None:
            inside = room_mask(a, d)                     # its rooms are the plain one's; its hull is holed
            bb = ab.copy()
            bb[inside] = b[inside]
            outs.append((pb, ab, bb))
        machines, marks, _ = found
        report.append((base, [(m["mod"], m["turn"], m["diff"], m["box"], s[:2]) for m, s in zip(machines, spots)],
                       [(mk["box"], mk["n"], mk.get("best")) for mk in marks if mk["n"] >= 12]))
        for path, before, after in outs:
            if write:
                Image.fromarray(after.astype(np.uint8), "RGBA").save(path)
            sheet(path, before, after, d, base)
    return report


def sheet(path, before, after, d, base):
    fr = load("art/ships/%s/%s" % (base, "frame_rabble.png" if "rabble" in path and os.path.exists(
        "art/ships/%s/frame_rabble.png" % base) else "frame.png"))
    ims = []
    for x in (before, after):
        im = Image.fromarray(x.astype(np.uint8), "RGBA")
        if fr is not None:
            im.alpha_composite(Image.fromarray(fr.astype(np.uint8), "RGBA"))
        bg = Image.new("RGBA", im.size, (14, 16, 24, 255))
        bg.alpha_composite(im)
        ims.append(bg)
    w, h = ims[0].size
    out = Image.new("RGBA", (w * 2 + 8, h), (30, 30, 40, 255))
    out.paste(ims[0], (0, 0))
    out.paste(ims[1], (w + 8, 0))
    out.resize((out.width * 2, out.height * 2), Image.NEAREST).save(
        "/tmp/square_floors/%s.png" % path.replace("art/ships/", "").replace("/", "_").replace(".png", ""))


if __name__ == "__main__":
    names = [n for n in sys.argv[1:] if not n.startswith("--")]
    for base, ms, mk in run(names, "--write" in sys.argv):
        print(base)
        for m in ms:
            print("   machine", m)
        for x in mk:
            print("   marking", x)
