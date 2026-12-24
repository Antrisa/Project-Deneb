"""Art direction and tile plans for the public decks of Echo Landing.

Called by build.py before route validation. A single plan supplies the walk
grid, the roof boundary and the floor material. A letter used by an artist
for a rug can stand for a closed tile in MapData, so translate materials to
the game's actual walk codes only at the boundary. All coordinates are in
tiles. Wall panels, glazing and floor inlays use 24 native pixels per tile.
"""

import math
import random
from itertools import groupby, pairwise
from pathlib import Path

import bake_floor as bake
import numpy as np
import station_rooms
import warm_shift
from dev import lunar_view, wall_panels
from dev.station_fronts import (
    AMBER,
    BERRY,
    COPPER,
    CREAM,
    GLASS,
    GOLD,
    GREEN,
    HULL,
    ICE,
    INKED,
    LUNAR,
    NAVY,
    PLUM,
    RED,
    SAGE,
    TERRACES,
    TILE,
    Joiner,
    bev,
    bulkhead,
    conduit,
    lettering,
    mixed,
    panels,
    ramp,
    slit,
    stars,
    strip,
)
from dev.station_fronts import air_unit as draw_air_unit
from dev.station_fronts import sunlight as draw_sunlight
from PIL import Image
from scipy import ndimage as ndi

KEYS = (
    "agri",
    "top",
    "lounge",
    "west",
    "east",
    "eng",
    "bay",
    "hotel",
    "bathhouse",
    "museum",
    "sanctum",
    "common",
    "mess",
    "mine",
)
P = 24
VOID = "~#WwQz"
AQUA = mixed(GREEN, ICE, 45)
WIN = mixed(INKED, ICE, 38)
SMOKE = mixed(NAVY, TILE, 16)
TERRA = mixed(RED, COPPER, 38)
FROST = mixed(TILE, GLASS, 44)
VIOLET = mixed(PLUM, INKED, 48)
SAND = mixed(CREAM, GOLD, 24)
MOSS = ramp(
    "13202a 192e3d 1f4243 2d5a53 3f6d56 508958 65a766 88bd70 aacf7a cfe999 fefcc8"
)


def spans(mask):
    xs = np.flatnonzero(mask)
    for _, g in groupby(enumerate(xs), lambda t: t[1] - t[0]):
        pts = list(g)
        yield int(pts[0][1]), int(pts[-1][1])


CONTACT_MATERIALS = {
    "b": ("surfaces/oak", "surfaces/maple", "east/dock"),
    "c": ("surfaces/ocean", "surfaces/wine", "surfaces/court_mat", "surfaces/cabin"),
    "d": ("surfaces/grate", "surfaces/tread", "surfaces/kiln", "surfaces/apron",
          "surfaces/hangar", "surfaces/coolant", "surfaces/commons"),
    "l": ("ea_grass",),
    "e": ("agri/soil", "sp_soil"),
    "g": ("east/stones",),
}
CONTACT_CODES = {mat: kind for kind, mats in CONTACT_MATERIALS.items() for mat in mats}


def sunlight(a, l, t, n, tint=GLASS):
    """A skylight, on the nearest stretch of roof that holds all of it."""
    spot = a.deck.seat(l, t, n * 34 + 15, 53)
    if spot:
        draw_sunlight(a, *spot, n, tint)


def air_unit(a, l, t, w, p, n=2):
    spot = a.deck.seat(l, t, w + 4, 66)
    if spot:
        draw_air_unit(a, *spot, w, p, n)


def plaza_contacts(floor):
    """The fountain and the corner forecourts extend across the hex deck."""
    rows = bake.wall_border_chars(floor)
    kinds = bake.promenade_tiles(np.array([[ord(c) for c in row] for row in rows]))
    codes = [CONTACT_CODES.get("surfaces/" + name, ".") for name in bake.PROMENADE_MATERIALS]
    return ["".join(codes[i] if i >= 0 else "." for i in row) for row in kinds]


class Deck:
    def __init__(self, key, area):
        self.key = key
        self.old = np.array([list(s) for s in area.floor])
        self.h, self.w = self.old.shape
        self.source = ~np.isin(self.old, list(VOID))
        self.grid = np.full(self.old.shape, "#", dtype="U1")
        self.area = np.zeros_like(self.grid, dtype=int)
        self.trims = [TILE]
        self.art = None
        self.props = []
        self.sockets = []
        self.returns = []
        self.blocks = []
        self.hull = 3
        self.keep = "OYA"
        self.add = {}
        self.cap = 3
        self.full = False
        self.deco = []
        self.courses = []
        self.late = []

    def material(self, k, path=None):
        if path:
            self.add[k] = path
        return k

    def zone(self, pigment):
        self.trims.append(pigment)
        return len(self.trims) - 1

    def rect(self, l, t, r, b, c, p=None):
        if l > r or t > b:
            return
        sl = np.s_[max(t, 0) : b + 1, max(l, 0) : r + 1]
        if c is not None:
            self.grid[sl] = c
        if p is not None:
            self.area[sl] = self.zone(p)

    def stamp(self, material, palette, *runs):
        for row in runs:
            l, t, r, b = row
            self.rect(l, t, r, b, material, palette)

    def room(self, l, t, r, b, c, p, shoulder=3, far=None):
        # Stepped pressure cells. Long flats at the doors, shorter returns.
        def joints(i, n):
            if n == 0:
                return 0
            if n == 1:
                return max(0, 1 - i)
            if n == 2:
                return 2 if i < 1 else 1 if i < 2 else 0
            if n == 3:
                return 3 if i < 2 else 1 if i < 4 else 0
            if n == 4:
                return 5 if i < 2 else 2 if i < 4 else 0
            if n == 5:
                return 7 if i < 2 else 4 if i < 5 else 2 if i < 7 else 0
            if n == 6:
                return (
                    10 if i < 2 else 6 if i < 5 else 3 if i < 8 else 1 if i < 10 else 0
                )
            if n == 7:
                return (
                    14 if i < 2 else 9 if i < 5 else 6 if i < 8 else 3 if i < 12 else 0
                )
            if n == 8:
                return (
                    20
                    if i < 3
                    else 14
                    if i < 6
                    else 10
                    if i < 10
                    else 6
                    if i < 14
                    else 3
                    if i < 18
                    else 0
                )

        for y in range(t, b + 1):
            offset = max(
                joints(y - t, shoulder),
                joints(b - y, far if far is not None else shoulder),
            )
            self.rect(l + offset, y, r - offset, y, c, p)

    def sign(self, text, x, y, p=GLASS, tint=ICE, scale=2):
        self.sockets.append((text, x, y, p, tint, scale))

    def repaint(self, chars, clip=None):
        mask = np.isin(self.old, list(chars))
        if clip:
            l, t, r, b = clip
            mask[:t] = mask[b + 1 :] = mask[:, :l] = mask[:, r + 1 :] = False
        self.grid[mask] = self.old[mask]

    def home(self, types=None):
        # Carry existing floors through, then give each activity a distinct finish.
        self.grid[self.source] = self.old[self.source]
        for chars, p in types or []:
            self.area[np.isin(self.old, list(chars))] = self.zone(p)

    def prop(self, n, x, y):
        self.props.append((n, x, y))

    def planter(self, x, y, n=3, name="planter_long"):
        for i in range(n):
            self.prop(name, x + 3 * i, y)

    def repack(self, g):
        self.repaint(self.keep)
        # The near edge of a north-facing transfer has a working centre
        # lane and two recessed posts. Keep the side lanes behind the posts
        # out of the same walk grid that supplies placements and drops.
        for room, x, y, _, _, _, facing, *_ in g["ENTRANCES"]:
            if room == self.key and facing == "N":
                for offset in (-2, -1, 1, 2):
                    self.grid[y, x + offset] = "#"
        self.landings = [(e[1], e[2], e[6]) for e in g["ENTRANCES"] if e[0] == self.key]
        area = g["A"][self.key]
        for x, y, *_ in area.warps:
            assert self.grid[y, x] not in VOID, ("warp outside deck", self.key, x, y)
        self.floor = ~np.isin(self.grid, list(VOID))
        if self.key == "agri":
            assert np.all(self.grid[self.old == "a"] == "a")
        if self.key == "hotel":
            assert np.all(self.grid[self.old == "e"] == "e")
        self.dist, idx = ndi.distance_transform_cdt(
            ~self.floor, metric="chessboard", return_indices=True
        )
        self.paint = self.area[idx[0], idx[1]]
        self.body = self.dist <= self.hull
        if self.full:
            self.body[:, :] = True
        if self.key == "agri":
            self.body[42:54, 11:37] = True
            self.body[40:58, 30:53] = True
            self.body[41:58, 58:73] = True
        for l, t, r, b in self.blocks:
            self.body[t : b + 1, l : r + 1] = True
        self.roof = self.body & ~self.floor
        # Only fit equipment on a complete roof plate clear of the sill,
        # pressure rails and the animated entrance above each landing.
        self.service = ndi.binary_erosion(self.roof, np.ones((3, 3)))
        for h in range(2, self.cap + 1):
            self.service[:-h] &= ~self.floor[h:]
        for room, x, y, _, _, _, facing, *_ in g["ENTRANCES"]:
            if room == self.key:
                rise = 10 if facing == "S" else 4
                self.service[max(y - rise, 0) : y + 6, max(x - 5, 0) : x + 6] = False
        self.grid[~self.body] = "~"
        self.grid[self.roof] = "#"
        if self.key != "mine":
            # The wall faces are added by the final build pass.
            sim = self.grid.copy()
            for mat in set(self.grid.flat) - set(g["WALK"]) - set("#~OYV"):
                sim[sim == mat] = "."
            area.floor = sim.tolist()
        station_rooms.dress(g, self)

    def cover(self, choices, finish, *runs):
        """Carry a finish across adjacent floor kinds without moving a tile.

        Explicit source kinds leave the rim, pools and planted ground alone.
        """
        for box in runs:
            self.courses.append((list(choices), finish, box))

    def paving_plan(self):
        """One tile plan drives the baked floor and its footstep sounds."""
        plan = self.grid.copy()
        for choices, finish, (l, t, r, b) in self.courses:
            patch = plan[t : b + 1, l : r + 1]
            patch[np.isin(patch, choices)] = finish
        return plan

    def contacts(self, art_dir):
        # repack() deliberately collapses art-only symbols to walkable
        # dots. Read the actual finishes here, including carpet runners
        # laid across several different floors in cover().
        table = {c: mat for c, (mat, _) in bake.AREA_FLOORS.get(self.key, {}).items()}
        table.update(self.add)
        legend = str.maketrans({c: CONTACT_CODES.get(table.get(c), ".") for c in set(table) | set(VOID)})
        rows = ["".join(row).translate(legend) for row in self.paving_plan()]
        return bake.hotel_contacts(rows, art_dir) if self.key == "hotel" else rows

    def pave(self, art_dir):
        k = self.key
        a = self.art
        table = bake.AREA_FLOORS.setdefault(k, {})
        for c, mat in self.add.items():
            table[c] = (mat, None)
        un = set(self.grid.flat) - set(table) - set(VOID)
        if un:
            raise KeyError((k, un))
        print("  Materials", k, flush=True)
        plan = self.paving_plan()
        im = bake.bake_area(k, ["".join(row) for row in plan], str(art_dir))
        if k == "agri":
            import station_edges as joins

            seg = np.zeros(self.grid.shape, np.int32)
            seg[self.grid == "c"] = ord("s")
            seg[np.isin(self.grid, list("auv"))] = ord(".")
            ch = seg.repeat(24, axis=0).repeat(24, axis=1)
            joins.bevel(seg, ch, "east")
            ground = np.asarray(im).copy()
            joins.lawn(ground, ch, np.random.default_rng(109))
            im = Image.fromarray(ground)
        if k == "bathhouse":
            import station_edges as joins

            seg = np.zeros(self.grid.shape, np.int32)
            for c in "tOY":
                seg[self.grid == c] = ord("s" if c == "t" else c)
            ch = seg.repeat(24, axis=0).repeat(24, axis=1)
            joins.bevel(seg, ch, "agri")
            ground = np.asarray(im).copy()
            mask = joins.pools(ground, ch, "agri", np.random.default_rng(317))
            Image.fromarray(mask.astype(np.uint8) * 255).save(
                art_dir / "watermask_bathhouse.png"
            )
            im = Image.fromarray(ground)
        a.im.alpha_composite(im)
        # A contact shadow just inside the load-bearing walls.
        for iy in range(self.h):
            for ix in np.flatnonzero(self.floor[iy]):
                x, y = 24 * int(ix), 24 * iy
                if iy > 0 and self.roof[iy - 1, ix]:
                    self.shade(x, y, x + 23, y + 15, 15)
                    self.shade(x, y, x + 23, y + 8, 25)
                    self.shade(x, y, x + 23, y + 3, 42)
                if ix > 0 and self.roof[iy, ix - 1]:
                    self.shade(x, y, x + 6, y + 23, 13)
                    self.shade(x, y, x + 2, y + 23, 21)

    def shade(self, l, t, r, b, f=25, colour=(12, 19, 40)):
        a = self.art
        for x in range(int(l), int(r) + 1):
            for y in range(int(t), int(b) + 1):
                a.glaze(x, y, round(f * 16 / 100), colour)

    def rail(self, x, y, u, v, tint, outer=False):
        a = self.art
        width = 10 if outer else 4
        if x == u:
            l, r = x - width, x + width
            t, b = sorted([y, v])
        else:
            t, b = y - width, y + width
            l, r = sorted([x, u])
        bev(a, l, t, r, b, HULL, 4, 1, 0)
        bev(a, l + 2, t + 2, r - 2, b - 2, tint, 6, 1, 0)
        if outer:
            if x == u:
                a.line(x - 5, t + 1, x - 5, b - 1, tint[8])
                a.box(x - 3, t, x + 3, b, NAVY[1])
                for yy in range(t + 7, b - 3, 60):
                    if yy + 10 < b:
                        strip(a, x - 2, yy, x + 2, min(yy + 35, b - 4), ICE)
            else:
                a.line(l + 1, y - 5, r - 1, y - 5, tint[8])
                a.box(l, y - 3, r, y + 3, NAVY[1])
                for xx in range(l + 7, r - 3, 60):
                    if xx + 10 < r:
                        strip(a, xx, y - 2, min(xx + 35, r - 4), y + 2, ICE)

    def finish(self, pigment):
        """Match the face, roof and plinth to the room on the other side."""
        if self.key in ("bay", "eng"):
            return "copper" if pigment in (COPPER, TERRA) else "works"
        if self.key in ("top", "lounge"):
            return "survey"
        if self.key == "hotel":
            return "cafe" if pigment == COPPER else "salon"
        if self.key == "bathhouse":
            return "pools" if pigment != COPPER else "copper"
        if self.key == "sanctum":
            return "sanctum"
        if self.key == "mess":
            return "cafe"
        if pigment in (SAGE, GREEN):
            return "garden"
        if pigment in (BERRY, PLUM):
            return "salon"
        if pigment in (COPPER, TERRA, RED):
            return "copper"
        if pigment == AQUA:
            return "pools"
        if self.key in ("agri", "east", "common"):
            return "quarters"
        return "port"

    def build(self):
        a = self.art
        # A calm, dark field of connected roof plates around each chamber.
        for y in range(self.h):
            for left, right in spans(self.roof[y]):
                i = left
                while i <= right:
                    pigment = self.trims[self.paint[y, i]]
                    width = 2 if i % 2 == 0 and i < right else 1
                    top = y & ~1
                    paired = (
                        width == 2
                        and self.service[top : top + 2, i : i + 2].all()
                        and self.paint[top, i] == self.paint[top + 1, i]
                    )
                    wall_panels.plate(a.im, i * 24, y * 24, width, self.finish(pigment), paired)
                    i += width
        for j, mask in enumerate((self.body, self.body.T)):
            # Upright and flat pressure rails. Always turn on a square joint.
            pts = set()
            for i in range(mask.shape[0] + 1):
                edge = (
                    (mask[i - 1] ^ mask[i])
                    if 0 < i < mask.shape[0]
                    else mask[0 if i == 0 else -1]
                )
                for l, r in spans(edge):
                    if j == 0:
                        coords = (l * 24, i * 24, (r + 1) * 24, i * 24)
                    else:
                        coords = (i * 24, l * 24, i * 24, (r + 1) * 24)
                    self.rail(*coords, TILE, True)
                    pts.add(coords[:2])
                    pts.add(coords[2:])
            if j == 1:
                for x, y in sorted(pts):
                    d = 9
                    bev(a, x - d, y - d, x + d, y + d, HULL, 5, 2, 0)
                    bev(
                        a,
                        x - 6,
                        y - 6,
                        x + 6,
                        y + 6,
                        GOLD if (x + y) % 144 == 0 else TILE,
                        6,
                        2,
                        0,
                    )
                    strip(a, x - 4, y - 3, x + 4, y + 3, ICE)
        # An inset rail borders the open side of the floor.
        for x in range(1, self.w):
            for l, r in spans(self.floor[:, x - 1] ^ self.floor[:, x]):
                k = -1 if self.floor[l, x] else 1
                n = x if k == 1 else x - 1
                v = x * 24 + 6 * k
                tint = self.trims[self.paint[l, n]]
                self.rail(v, l * 24, v, r * 24 + 23, tint)
                if r - l >= 5:
                    for t in range(l * 24 + 45, r * 24, 144):
                        bev(a, v - 6, t - 12, v + 6, t + 12, HULL, 4, 3)
                        strip(a, v - 3, t - 8, v + 3, t + 8, AMBER)
        for y in range(1, self.h):
            # Recess the near edge of the deck into the roof, with warm marker lamps.
            for l, r in spans(self.floor[y - 1] & self.roof[y]):
                v = y * 24 + 5
                tint = self.trims[self.paint[y, l]]
                self.rail(l * 24, v, r * 24 + 23, v, tint)
                for x in range(l * 24 + 15, r * 24 + 12, 120):
                    if x + 20 <= r * 24 + 23:
                        strip(a, x, v - 2, x + 19, v + 2, ICE)
            # Join the tall wall at the far edge to the same deck plates.
            edge = self.roof[y - 1] & self.floor[y]
            for l, r in spans(edge):
                idx = l
                while idx <= r:
                    n = idx
                    pigment = self.trims[self.paint[y - 1, idx]]
                    height = self.rise(idx, y)
                    while (
                        n + 1 <= r
                        and self.rise(n + 1, y) == height
                        and pigment == self.trims[self.paint[y - 1, n + 1]]
                    ):
                        n += 1
                    wall_panels.face(
                        a.im, idx * 24, y * 24, n + 1 - idx, height, self.finish(pigment)
                    )
                    idx = n + 1

    def open_roof(self):
        """The roof as pixels, without its wall faces, rails, doors and signs."""
        flat = self.roof.copy()
        for y, x in np.argwhere(self.roof[:-1] & self.floor[1:]):
            flat[max(y + 1 - self.rise(x, y + 1), 0) : y + 1, x] = False
        for x, y, facing in self.landings:
            rise = 10 if facing == "S" else 4
            flat[max(y - rise, 0) : y + 1, max(x - 4, 0) : x + 5] = False
        clear = flat.repeat(24, axis=0).repeat(24, axis=1)
        clear = ndi.minimum_filter(clear, 21, mode="constant")
        for text, x, y, *_ in self.sockets:
            half = len(text) * 8 + 24
            x, y = round(x * 24), round(y * 24)
            clear[max(y - 20, 0) : y + 20, max(x - half, 0) : x + half] = False
        return clear

    def seat(self, x, y, w, h, reach=120):
        """Where a w x h roof unit meant for x, y fits, or None. Units used to
        sit half over a wall face, the outer rail or even the floor."""
        if self.room_left is None:
            self.room_left = self.open_roof()
        free = self.room_left
        if h >= free.shape[0] or w >= free.shape[1]:
            return None
        total = np.pad(free.astype(np.int32).cumsum(0).cumsum(1), ((1, 0), (1, 0)))
        held = total[h:, w:] - total[:-h, w:] - total[h:, :-w] + total[:-h, :-w]
        top, left = max(y - reach, 0), max(x - reach, 0)
        ys, xs = np.nonzero(held[top : y + reach + 1, left : x + reach + 1] == w * h)
        if not len(ys):
            return None
        best = np.argmin(np.hypot(ys + top - y, xs + left - x))
        x, y = int(xs[best]) + left, int(ys[best]) + top
        free[max(y - 8, 0) : y + h + 8, max(x - 8, 0) : x + w + 8] = False
        return x, y

    def rise(self, x, y):
        offset = 1
        while offset < min(y, self.cap) and self.roof[y - offset - 1, x]:
            offset += 1
        return offset

    def return_wall(self, x, base, width, trim, light=ICE, height=96, view=None):
        """Fit a complete panel between a doorway and the next step."""
        top = base - math.ceil(height / P)
        if not (
            0 <= x < x + width <= self.w
            and 0 <= top < base <= self.h
            and self.roof[top:base, x : x + width].all()
        ):
            raise ValueError(f"{self.key}: unsupported wall return at {x}, {base}")
        panel = bulkhead(width, height, trim, light, view)
        self.returns.append((panel, (x * P, base * P - height)))

    def render(self, art_dir):
        art_dir = Path(art_dir)
        self.returns.clear()
        a = self.art = Joiner(self.w * 24, self.h * 24, 531 + len(self.key))
        a.deck = self
        self.room_left = None
        if self.key != "mine":
            # Transparent outside the pressure shell. LunarSurface supplies
            # the moon and casts the footprint shadow behind the floor.
            self.pave(art_dir)
            warm_shift.warm(a.im).save(art_dir / f"floor_{self.key}.png")
            a.im.paste((0, 0, 0, 0), (0, 0, a.w, a.h))
            self.build()
        for paint in self.deco:
            paint(a)
        if self.key == "mine":
            # The existing stone face is still the mine's occlusion layer.
            base = Image.open(art_dir / "floor_mine.png").convert("RGBA")
            base.alpha_composite(warm_shift.warm(a.im))
            base.save(art_dir / "floor_mine.png")
        else:
            # The door strips and the returns use their final colours.
            walls = warm_shift.warm(a.im)
            for panel, origin in self.returns:
                walls.paste(panel, origin)
            for paint in self.late:  # pieces already in the final palette
                paint(walls)
            walls.save(art_dir / f"walls_{self.key}.png")
        a.im.paste((0, 0, 0, 0), (0, 0, a.w, a.h))
        for text, x, y, p, tint, sc in self.sockets:
            lettering(a, round(x * 24), round(y * 24), text, p, tint, sc)
        overlay = warm_shift.warm(a.im)
        if self.key == "mine":
            ceiling = Image.open(art_dir / "walls_mine_top.png").convert("RGBA")
            ceiling.alpha_composite(overlay)
            overlay = ceiling
        overlay.save(art_dir / f"walls_{self.key}_top.png")
        self.art = None


def install(g):
    station_rooms.connect(g)
    decks = {}
    for key in KEYS:
        deck = Deck(key, g["A"][key])
        globals()[key](deck)
        decks[key] = deck
        deck.repack(g)
    station_rooms.fit_art(g)
    return decks


def runners(a, x, y, u, v, p=AMBER):
    # Beacon lights in the margin of a walkway or beside a row of machines.
    x, y, u, v = (round(i * 24) for i in (x, y, u, v))
    vertical = x == u
    for j, k in [(-2, 1), (-1, 5), (0, 8), (1, 4), (2, 1)]:
        dx, dy = (j, 0) if vertical else (0, j)
        a.line(x + dx, y + dy, u + dx, v + dy, p[k])
    for k in range(6, max(v - y, u - x), 120):
        i, j = (x, y + k) if vertical else (x + k, y)
        bev(a, i - 5, j - 5, i + 5, j + 5, SMOKE, 5, 1, 0)
        a.box(i - 2, j - 2, i + 2, j + 2, p[8], p[3])


def scope(a, cx, cy, rx, ry, p=ICE, point=True, wide=1):
    # A compass rose set into the deck, never placed over a threshold.
    x, y = round(cx * 24), round(cy * 24)
    dx, dy = round(rx * 24), round(ry * 24)
    for s in (-1, 1):
        for t in (-1, 1):
            a.poly(
                [
                    (x, y),
                    (x + s * dx, y),
                    (x + s * dx // 5, y + t * dy // 5),
                    (x, y + t * dy),
                ],
                p[3],
                p[1],
            )
            a.poly(
                [(x, y), (x + s * (dx - 2), y), (x + s * dx // 6, y + t * dy // 6)],
                p[7] if s * t > 0 else p[5],
            )
            a.poly(
                [(x, y), (x, y + t * (dy - 2)), (x + s * dx // 6, y + t * dy // 6)],
                p[6] if s * t > 0 else p[8],
            )
    if point:
        stars(a, x, y, 4, AMBER)


def tanks(a, x, y, n, p=GREEN):
    left, top = round(x * 24), round(y * 24)
    for i in range(n):
        l = left + 34 * i
        bev(a, l, top, l + 33, top + 75, HULL, 4, 8)
        bev(a, l + 3, top + 3, l + 30, top + 72, p, 6, 9)
        for dy in [12, 56]:
            bev(a, l, top + dy, l + 33, top + dy + 6, NAVY, 5, 2)
        a.line(l + 9, top + 19, l + 9, top + 56, p[8], 2)
        a.line(l + 26, top + 19, l + 26, top + 56, p[4], 3)
        slit(a, l + 13, top + 24, l + 22, top + 38)


def transit(a, x, y, dx, dy, p, sz=2):
    u, v = round(x * 24), round(y * 24)
    for i in range(3):
        a.line(
            u - (dy * 3 + dx * i * 3) * sz,
            v - (dx * 3 + dy * i * 3) * sz,
            u + (2 - i * 3) * sz * dx,
            v + (2 - i * 3) * sz * dy,
            p[5],
            sz + 1,
        )
        a.line(
            u + (dy * 3 - dx * i * 3) * sz,
            v + (dx * 3 - dy * i * 3) * sz,
            u + (2 - i * 3) * sz * dx,
            v + (2 - i * 3) * sz * dy,
            p[6],
            sz + 1,
        )


def top(d):
    # A small planetarium in the old navigation hub. Two working data bays
    # flank the long glass-roofed approach. The straight sightline ends at
    # the original hologram dais. A second loop serves the public galleries.
    d.hull = 3
    for c, material in [
        ("b", "surfaces/walk"),
        ("r", "surfaces/ocean"),
        ("p", "surfaces/crossing"),
        ("c", "surfaces/arcade"),
        ("i", "surfaces/commons"),
        ("t", "surfaces/terracotta"),
    ]:
        d.material(c, material)
    d.room(14, 8, 32, 36, "r", WIN, 4)
    d.room(6, 11, 17, 17, "i", WIN, 2)
    d.room(29, 11, 40, 17, "i", WIN, 2)
    d.rect(14, 11, 32, 19, "i", WIN)
    d.rect(21, 8, 25, 17, "b", PLUM)
    d.rect(23, 7, 23, 7, "b", PLUM)
    d.rect(18, 7, 22, 7, "#", PLUM)
    d.rect(24, 7, 28, 7, "#", PLUM)
    d.rect(12, 16, 34, 25, "i", WIN)
    d.rect(8, 18, 39, 24, "p", WIN)
    d.rect(7, 21, 7, 21, "p")
    d.rect(40, 20, 40, 22, "p")
    d.rect(9, 19, 38, 23, "b")
    d.room(14, 13, 32, 29, "r", WIN, 5, 5)
    d.room(15, 14, 31, 28, "i", WIN, 5, 5)
    d.room(17, 15, 29, 27, "r", WIN, 4, 4)
    # Split the servers into a colour-coded pair of alcoves.
    for left, right, ink in [(6, 14, AQUA), (32, 40, VIOLET)]:
        d.room(left, 25, right, 31, "p", ink, 1, 2)
        d.room(left, 26, right, 29, "r", ink, 0)
        d.rect(left, 30, right - 1, 30, "p", ink)
    d.rect(20, 29, 26, 44, "b", WIN)
    d.room(14, 31, 32, 36, "i", WIN, 2)
    d.rect(21, 30, 25, 44, "b", WIN)
    d.room(11, 37, 18, 41, "p", AQUA, 1)
    d.rect(12, 37, 17, 39, "r", AQUA)
    d.rect(14, 34, 17, 36, "p", AQUA)
    d.room(28, 36, 37, 44, "f", GOLD, 2)
    d.rect(29, 34, 32, 38, "f", GOLD)
    d.rect(28, 37, 36, 39, "r", GOLD)
    d.room(18, 39, 28, 45, "p", WIN, 1)
    d.rect(19, 40, 27, 44, "b", WIN)
    d.rect(17, 40, 19, 41, "p", AQUA)
    d.rect(27, 40, 29, 41, "f", GOLD)
    d.rect(23, 45, 23, 45, "p", WIN)
    # Join both sides of the Survey landing to the archive stair.
    d.stamp("p", AQUA, (18, 37, 18, 37), (19, 37, 19, 38))
    d.rect(27, 37, 27, 38, "p", GOLD)
    d.blocks.extend(
        [(17, 1, 29, 7), (4, 14, 9, 28), (37, 15, 42, 30), (28, 32, 37, 35)]
    )

    def chart(a):
        # Shorter wings on the two steps below the observatory windows.
        d.return_wall(16, 10, 3, PLUM, AMBER, view=152)
        d.return_wall(28, 10, 3, PLUM, AMBER, view=16)
        # S.A.R.A.'s horizon. The cool outer and warm inner rims follow
        # stepped contours. Radial markings are embedded in the floor.
        cx, cy = 23 * 24 + 12, 21 * 24

        def band(half, cols, corner):
            for i, c in enumerate(cols):
                r = half - i
                s = r - corner
                pairs = [
                    (-s, -r),
                    (s, -r),
                    (s, -r + 19),
                    (r - 19, -r + 19),
                    (r - 19, -s),
                    (r, -s),
                    (r, s),
                    (r - 19, s),
                    (r - 19, r - 19),
                    (s, r - 19),
                    (s, r),
                    (-s, r),
                    (-s, r - 19),
                    (-r + 19, r - 19),
                    (-r + 19, s),
                    (-r, s),
                    (-r, -s),
                    (-r + 19, -s),
                    (-r + 19, -r + 19),
                    (-s, -r + 19),
                ]
                for k, (x, y) in enumerate(pairs):
                    xx, yy = pairs[k - 1]
                    a.line(cx + x, cy + y, cx + xx, cy + yy, c)

        band(136, [HULL[1], GLASS[5], ICE[5], HULL[2]], 52)
        band(97, [HULL[2], GOLD[5], GOLD[7], HULL[2]], 39)
        band(69, [GLASS[4], ICE[6]], 39)
        for i in range(32):
            angle = math.pi * 2 * i / 32
            rad = 117 if i % 4 else 116
            x = cx + round(math.sin(angle) * rad)
            y = cy + round(math.cos(angle) * rad)
            if i % 4 == 0:
                stars(a, x, y, 7, GOLD)
            else:
                for z in range(5 if i % 2 else 10):
                    a.dot(
                        x + round(math.sin(angle) * z),
                        y + round(math.cos(angle) * z),
                        ICE[7] if z < 4 else GLASS[6],
                    )
        for side in [-1, 1]:
            for row in [
                [(-34, 71), (-15, 83), (-3, 74), (11, 82), (40, 75)],
                [(68, 39), (58, 26), (69, 8), (60, -18), (71, -37)],
            ]:
                pts = [(cx + x * side, cy + y * side) for x, y in row]
                for start, end in pairwise(pts):
                    a.line(*start, *end, GLASS[6])
                for j, (x, y) in enumerate(pts):
                    stars(a, x, y, 2 + j % 3, ICE if j % 3 else GOLD)
        for x, n in ((8, 6), (33, 6)):
            panorama(a, x, 8, n, 144 if x == 33 else 0)
        # A sealed hatch at the far end is a vertical slot in a broad
        # orange jamb. A twin red status lamp replaces the old LAB header.
        l = 41 * 24
        t = 19 * 24
        bev(a, l, t, l + 48, t + 111, HULL, 4, 4)
        bev(a, l + 3, t + 3, l + 43, t + 106, TERRA, 5, 4)
        slit(a, l + 8, t + 21, l + 38, t + 89)
        for x in [l + 13, l + 28]:
            strip(a, x, t + 9, x + 8, t + 13, RED)
        for y in [t + 32, t + 44, t + 56, t + 68, t + 80]:
            a.line(l + 13, y, l + 33, y, INKED[5], 2)
        for x, y in ((11, 34), (34, 34)):
            sunlight(a, x * 24, y * 24, 2, GLASS)

    # One uninterrupted velvet field under the star chart. Keep the eye
    # lines to the lounge and archive clear between the banks of equipment.
    d.cover("i", "r", (21, 13, 25, 14), (18, 15, 28, 15), (17, 16, 29, 17),
            (14, 19, 32, 23), (18, 26, 28, 28))
    d.cover("i", "p", (12, 25, 16, 25), (30, 25, 34, 25))
    d.cover("i", "r", (17, 25, 17, 25), (29, 25, 29, 25))
    # Keep the two banks of consoles on matching deck plates, with
    # the aisle continuing between them all the way to the door.
    d.cover("prf", "i", (14, 31, 20, 36), (26, 31, 32, 36))
    d.cover("ip", "b", (20, 31, 26, 39))
    # The archive and the workshop mirror each other: hex plate wall to
    # wall, with the velvet kept for the star chart.
    d.cover("prf", "i", (11, 34, 17, 44), (27, 34, 37, 44), (18, 37, 19, 38))
    d.cover("pf", "b", (18, 39, 28, 45), (20, 37, 26, 38))
    d.cover("p", "r", (6, 25, 16, 31), (30, 25, 40, 31))
    d.deco.append(chart)


def agri(d):
    # Four stepped terrariums share the original field. Storage and
    # springs each have two repair locks.
    d.hull = 3
    d.cap = 3
    d.keep += "a"
    d.material("c", "ea_grass")
    d.material("F", "surfaces/oak")
    d.material("v", "surfaces/walk")
    d.material("u", "surfaces/crossing")
    d.material("f", "surfaces/terracotta")
    d.stamp(
        "u",
        AQUA,
        (18, 38, 22, 56),
        (30, 27, 38, 31),
        (36, 37, 52, 39),
        (71, 39, 90, 43),
        (62, 36, 74, 41),
        (87, 40, 91, 55),
        (53, 39, 57, 82),
        (35, 62, 74, 66),
    )
    d.stamp(
        "c",
        SAGE,
        (46, 4, 63, 41),
        (42, 6, 67, 40),
        (38, 9, 71, 39),
        (36, 14, 73, 36),
        (34, 18, 75, 31),
    )
    d.stamp(
        "a",
        SAGE,
        (46, 4, 63, 41),
        (43, 6, 66, 39),
        (40, 10, 69, 37),
        (38, 15, 71, 34),
        (36, 19, 73, 26),
    )
    d.repaint("a")
    d.room(6, 16, 31, 42, "f", SAGE, 4)
    d.room(10, 20, 27, 38, "F", SAGE, 2)
    d.stamp("v", SAGE, (18, 19, 22, 42), (21, 27, 31, 31))
    d.room(9, 50, 39, 77, "f", COPPER, 5)
    d.room(12, 53, 36, 74, "F", COPPER, 4)
    d.stamp("v", COPPER, (18, 50, 22, 66), (18, 62, 39, 66))
    d.room(71, 49, 101, 78, "s", AQUA, 5)
    d.rect(84, 49, 89, 51, "u")
    d.room(46, 57, 64, 72, "F", GREEN, 2)
    d.rect(49, 57, 61, 61, "F", GREEN)
    d.rect(53, 40, 57, 81, "v")
    d.rect(52, 57, 58, 70, "v")
    d.rect(46, 62, 64, 66, "v")
    d.rect(51, 56, 51, 56, "F", GREEN)
    d.rect(59, 56, 59, 56, "F", GREEN)
    d.rect(53, 82, 57, 82, "#", GREEN)
    d.rect(55, 81, 55, 81, "u", GREEN)
    d.rect(52, 42, 58, 42, "v", GREEN)
    d.rect(85, 39, 91, 51, "v", GREEN)
    # A strip of lawn under each front window.
    d.rect(46, 57, 49, 60, "c", GREEN)
    d.rect(61, 57, 64, 60, "c", GREEN)
    # A threshold is part of the room it seals. No gaps around the door.
    d.rect(33, 26, 33, 32, "#")
    d.rect(33, 29, 33, 30, "u")
    d.rect(18, 43, 22, 43, "#")
    d.rect(20, 43, 20, 43, "u")
    d.rect(70, 62, 70, 66, "#")
    d.rect(70, 63, 70, 64, "u")
    d.rect(85, 46, 91, 46, "#")
    d.rect(88, 46, 88, 46, "u")
    for x, y in (
        (36, 22),
        (40, 15),
        (43, 12),
        (70, 11),
        (71, 14),
        (72, 32),
        (37, 31),
        (43, 38),
    ):
        if d.grid[y - 1, x] == "c" and d.old[y - 1, x] != "a":
            d.prop("tree_tub", x, y)
    for x, y in ((97, 57), (73, 65), (87, 76)):
        d.prop("park_tree", x, y)
    for x, y in ((74, 67), (87, 72), (98, 60), (95, 73)):
        d.prop("plants", x, y)
    d.prop("supply_counter", 25, 72)
    d.prop("lab_bench", 16, 73)
    d.prop("barrel_stack", 13, 60)
    d.prop("pallet", 26, 22)
    d.prop("parts_rack", 23, 19)
    d.prop("parts_rack", 11, 19)
    d.prop("hydroponics", 81, 41.8)
    d.prop("hydroponics", 74.5, 41.8)

    for x in (15, 22, 26):
        d.prop("planter_long", x, 17.7)
    for x in (11, 15, 24):
        d.prop("cargo", x, 23)
    for x in (24, 27):
        d.prop("pallet", x, 37)
    for x in (13, 24, 27):
        d.prop("parts_rack", x, 56)
    for x in (13, 31):
        d.prop("tree_tub", x, 72)
    for x, y in (
        (9, 34),
        (48, 63),
        (62, 63),
        (47, 68),
        (62, 68),
        (36, 23),
        (75, 63),
        (96, 66),
        (87, 74),
    ):
        if d.grid[y - 1, x] not in "a#OY":
            d.prop("gloak_planter", x, y)
    d.prop("tool_cart", 24, 59)
    d.prop("lumber_rack", 20, 72)
    d.prop("water_tank", 12, 57)
    d.prop("planter_long", 85, 51.5)
    d.prop("plants", 73, 59)
    d.prop("bench_s", 92, 60)
    for x, y in [(15, 28), (30, 32), (14, 65), (29, 67), (80, 65), (75, 69), (98, 62)]:
        d.prop("bollard_light", x, y)

    # Keep oak at the door sills and lawn under the windows. Carry the
    # pavers uninterrupted along the central path between the two homes.
    d.cover("u", "v", (0, 0, d.w - 1, d.h - 1))

    def sundries(a):
        for x, y, n in [
            (35.5, 10.5, 1),
            (72, 10.5, 1),
            (46, 1.45, 3),
            (59, 1.45, 3),
            (13, 47.5, 3),
            (93, 47, 2),
            (12, 43.6, 2),
            (24, 43.6, 2),
        ]:
            sunlight(a, round(x * 24), round(y * 24), n, GREEN)
        for x, y, n in [(40.2, 43.3, 2), (69, 44, 2)]:
            tanks(a, round(x * 24), round(y * 24), n, AQUA)
        # Water recycling and service feeds between the farms and homes.
        for x in [34, 38]:
            sunlight(a, round(x * 24), 44 * 24, 3, GLASS)
        for y in [47, 47.5]:
            conduit(a, 34 * 24, 42 * 24, round(y * 24), TILE)

    def homes(im):
        # Each front has a roof of its own width, in its own enamel.
        from dev import station_blocks

        for key, left in (("aptB", 45), ("aptA", 58)):
            roof = station_blocks.cottage(key, 192, 14 * 24)
            im.alpha_composite(roof, (left * 24, 43 * 24))

    d.deco.append(sundries)
    d.late.append(homes)
    for s, x, y, p in [
        ("STORAGE", 20.5, 14.8, SAGE),
        ("WORKSHOP", 27, 48.6, COPPER),
        ("SPRINGS", 83, 47.62, AQUA),
        ("AGRI", 55, 2.75, GREEN),
    ]:
        d.sign(s, x, y, p, AMBER if p is COPPER else ICE)


def west(d):
    d.cap = 3
    d.hull = 4
    d.material("b", "surfaces/ocean")
    d.material("r", "surfaces/walk")
    d.material("c", "surfaces/crossing")
    d.material("j", "surfaces/oak")
    d.material("i", "surfaces/commons")
    d.stamp("u", GLASS, (53, 11, 58, 18), (69, 4, 73, 78), (89, 38, 111, 42))
    d.room(51, 2, 64, 12, "h", GLASS, 2)
    d.room(22, 19, 37, 61, ".", COPPER, 3)
    d.stamp("f", BERRY, (38, 30, 47, 50), (17, 38, 21, 42))
    d.room(39, 29, 46, 51, "f", BERRY, 2)
    d.rect(57, 11, 60, 17, "u", WIN)
    d.room(48, 15, 94, 65, "p", GLASS, 6)
    d.room(51, 18, 91, 62, "c", AQUA, 4)
    d.stamp("p", AQUA, (54, 20, 88, 60), (52, 28, 90, 52))
    d.stamp("r", GLASS, (68, 15, 74, 65), (48, 37, 94, 43), (22, 38, 37, 42))
    d.room(64, 34, 78, 46, "r", WIN, 3)
    d.room(67, 36, 75, 44, "i", WIN, 2)
    d.rect(71, 3, 71, 3, "u", AQUA)
    d.rect(22, 38, 47, 42, "r", COPPER)
    d.repaint("VYgA")
    for x, y in [
        (24, 35),
        (27, 55),
        (32, 52),
        (33, 59),
        (32, 29),
        (42, 49),
        (40, 45),
        (40, 37),
    ]:
        d.prop("luggage_cart", x, y)
    for x in [38, 46]:
        for y in (36, 45):
            d.prop("gloak_planter", x, y)
    for x, y in ((54, 21), (54, 51), (86, 51), (86, 21), (50, 45), (63, 61), (78, 61)):
        d.prop("tree_tub", x, y)
    for x in [57, 76]:
        for y in (21.5, 49):
            d.planter(x, y, 3)
        for y in (35, 47.5):
            d.prop("planter_long", x + 2.8, y)
        d.prop("bench_s", x + 7, 47)
        d.prop("bench_n", x + 7, 34)
        d.prop("potted_plant", x + 1, 32.8)
        d.prop("potted_plant", x + 1, 48.8)
    d.prop("hydroponics", 84, 61.4)
    d.prop("barrel_stack", 34.5, 24)
    d.prop("pallet", 23, 23)
    d.prop("cargo", 26, 22)
    for x, y in ((51, 35), (88, 37), (92, 49)):
        d.prop("park_tree", x, y)
    for y in (18, 63):
        for x in (57.2, 80.3):
            d.prop("plants", x, y)
    d.prop("luggage_cart", 27, 46)
    d.prop("potted_plant", 23, 37.75)
    d.prop("potted_plant", 34, 46)

    # The cross aisle carries through the pools and all three transfer
    # corridors. The surrounding court extends to the planters.
    d.cover("c", "p", (48, 15, 94, 65))
    d.cover("uiA", "r", (0, 0, d.w - 1, d.h - 1))
    d.cover(".", "p", (22, 19, 37, 61))
    d.cover("f", "j", (38, 29, 47, 51))
    # The court runs up to the Star Dome's sill and the cross aisle right
    # through the boarding tube. Neither needs a patch of its own.
    d.cover("r", "p", (53, 11, 64, 18))
    d.cover("f", "r", (17, 38, 21, 42))

    def traffic(a):
        # Vented side panels sit below the hanging leaves. The opening
        # and both moving shutters keep the full five-tile aisle.
        for x in (67, 74):
            d.return_wall(x, 4, 2, GREEN, height=84)
        for x, y, n in [
            (22, 18, 2),
            (34, 17, 2),
            (51, 15.1, 2),
            (84, 15, 2),
            (52, 66, 3),
            (84, 65, 3),
        ]:
            sunlight(a, round(x * 24), round(y * 24), n, AMBER if x < 40 else ICE)
        for x, y in [(39, 52.5), (15.5, 27.5), (93, 19), (57.75, 66.2), (74.5, 66.2)]:
            air_unit(a, round(x * 24), round(y * 24), 99, WIN)
        # The actual ferry's folded frame, on an inset landing cradle.
        ship = Image.open(LUNAR / "player_ship.png").convert("RGBA")
        tw = ship.width // 4
        frame = ship.crop((tw, 0, tw * 2, ship.height)).resize(
            (tw * 3 // 2, ship.height * 3 // 2), Image.Resampling.NEAREST
        )
        a.im.alpha_composite(
            frame, (9 * 24 - frame.width // 2, 39 * 24 - frame.height // 2)
        )
        # Small aerators sit low in the four pools. Floating lily clusters
        # pick up the colours of the arrival hall.
        for x in (56, 75):
            for y in (51, 24):
                cx, cy = 24 * (x + 6), 24 * (y + 3)
                for u, v in [
                    (cx - 42, cy + 19),
                    (cx - 62, cy + 13),
                    (cx + 38, cy - 28),
                    (cx + 46, cy - 23),
                ]:
                    a.line(u - 9, v + 4, u + 9, v + 4, WIN[4], 2)
                    a.box(u - 5, v - 2, u + 4, v + 3, MOSS[5], MOSS[2])
                    a.line(u - 3, v - 2, u + 3, v - 2, MOSS[8])
                for dx in (0, 38, -31):
                    u = cx + dx
                    v = cy + dx // 3
                    for length, j in [(16, 3), (26, 6), (14, 9)]:
                        a.line(
                            u - length,
                            v + j,
                            u + length,
                            v + j,
                            ICE[7 if j == 6 else 5],
                        )
                    for n in range(9):
                        height = a.r.randrange(6, 22)
                        a.line(
                            u + n - 4,
                            v + 4,
                            u + n - 4,
                            v + 5 - height,
                            ICE[a.r.choice([4, 5, 6, 7])],
                        )
                        a.dot(u + n - 4, v + 3 - height, ICE[9])
                for i in range(5):
                    u = (x + 2) * 24 + 30 * i
                    v = (y + 1) * 24 + 6 * (i % 2)
                    a.line(u, v, u + 23, v, ICE[6])
                    a.line(u + 5, v + 2, u + 27, v + 2, ICE[4])

    d.deco.append(traffic)
    for s, x, y, p in [
        ("ARRIVALS", 30, 17.75, COPPER),
        ("CUSTOMS", 43, 28.6, RED),
        ("STAR DOME", 58, 1.2, GLASS),
        ("CONCOURSE", 102, 36.5, GLASS),
        ("HOTEL", 64.5, 66.85, PLUM),
    ]:
        d.sign(s, x, y, p, ICE if p == GLASS else GOLD)


def east(d):
    d.hull = 4
    d.cap = 3
    d.material("d", "surfaces/arcade")
    d.material("r", "surfaces/walk")
    d.material("n", "surfaces/ocean")
    d.material("v", "surfaces/crossing")
    # Laundry and greenhouse, two narrow side courts and a broad crossing.
    d.room(3, 25, 21, 41, "t", AQUA, 3)
    d.rect(10, 39, 14, 46, "v", AQUA)
    d.rect(1, 43, 115, 49, "u", GLASS)
    d.room(41, 6, 70, 23, "a", GREEN, 5)
    d.rect(47, 22, 65, 32, "d", GREEN)
    d.rect(52, 22, 60, 31, ".", GREEN)
    d.rect(41, 7, 69, 23, "a", GREEN)
    d.rect(43, 6, 66, 7, "a", GREEN)
    d.stamp(
        ".",
        GREEN,
        (24, 32, 90, 38),
        (35, 37, 80, 49),
        (43, 42, 68, 64),
        (16, 36, 28, 44),
        (86, 36, 90, 43),
        (10, 60, 43, 65),
        (38, 55, 67, 64),
        (68, 60, 81, 64),
        (42, 49, 68, 58),
        (41, 50, 45, 58),
        (68, 50, 69, 63),
    )
    d.rect(9, 49, 13, 62, "v", GLASS)
    d.rect(81, 49, 85, 61, "v", GLASS)
    d.rect(19, 37, 22, 43, "t", AQUA)
    d.rect(28, 39, 36, 42, "n", GLASS)
    d.rect(77, 37, 84, 41, "n", GLASS)
    d.rect(44, 35, 68, 57, "s", SAGE)
    d.rect(41, 38, 70, 54, "s", SAGE)
    d.rect(44, 42, 68, 50, "s", SAGE)
    d.room(51, 43, 61, 50, "h", SAGE, 2)
    d.rect(40, 45, 70, 47, ".", SAGE)
    d.rect(54, 35, 58, 57, ".", SAGE)
    d.room(51, 43, 61, 50, "h", SAGE, 2)
    d.rect(31, 42, 41, 43, ".", GLASS)
    d.rect(71, 42, 86, 43, ".", GLASS)
    # Leisure court, life support and lower lock.
    d.room(39, 65, 73, 86, "f", RED, 4)
    d.rect(47, 63, 64, 69, "f", RED)
    d.repaint("k")
    d.room(82, 57, 108, 78, "e", AQUA, 3)
    d.rect(91, 49, 97, 60, "u", AQUA)
    d.rect(92, 75, 96, 84, "u", AQUA)
    d.rect(88, 82, 101, 87, "u", GLASS)
    d.rect(81, 61, 84, 64, "v", GLASS)
    # The public garden has long one-level landings and square returns.
    d.stamp(
        "s",
        SAGE,
        (136, 6, 172, 86),
        (126, 9, 179, 82),
        (120, 14, 184, 78),
        (116, 22, 188, 73),
        (113, 29, 191, 62),
        (112, 39, 192, 53),
    )
    d.repaint("s.jhpOY", (111, 0, 194, 88))
    d.rect(134, 11, 134, 16, "s", SAGE)
    d.rect(153, 34, 172, 37, "s", SAGE)
    d.rect(169, 31, 172, 37, "j", SAGE)
    d.rect(168, 32, 173, 33, "j", SAGE)
    d.rect(169, 37, 171, 42, "j", SAGE)
    d.rect(121, 34, 123, 40, "j", SAGE)
    d.rect(122, 39, 129, 40, "j", SAGE)
    d.rect(139, 58, 150, 60, "j", SAGE)
    d.rect(148, 58, 150, 69, "j", SAGE)
    d.rect(139, 68, 150, 69, "j", SAGE)
    d.rect(174, 11, 183, 16, "s", SAGE)
    d.rect(191, 46, 192, 47, ".", AQUA)
    d.rect(181, 63, 187, 65, ".", AQUA)
    # Fill the recess behind the southern bath lobby right up to its sill.
    d.rect(188, 62, 191, 66, "#")
    # Terrace takes the place of old side-view doors. The southern pair is offset
    # for an uninterrupted route between the court and air reclamation.
    flats = [(number, x, y, trim) for number, (x, y, trim) in enumerate(TERRACES, 1)]
    d.blocks.extend([(23, 20, 44, 24), (68, 20, 90, 24)])
    for n, x, y, p in flats:
        d.rect(x - 5, y - 9, x + 5, y - 1, "#")
        d.rect(x - 1, y, x + 1, y + 2, "r", p)
        d.rect(x - 5, y - 9, x + 5, y - 1, None, p)
        d.blocks.append((x - 5, y - 9, x + 5, y - 1))
        if n in (4, 7, 8):
            continue  # The three adjoining porches share the seating below.
        for i in (-4, 3):
            d.prop(
                "planter_long" if (i + n) % 2 == 0 else "potted_plant", x + i, y + 1.5
            )
    # Short turned landings, with enamel vestibules between the terraces.
    d.rect(77, 43, 84, 45, "v", GLASS)
    d.rect(31, 42, 35, 42, "n", GLASS)
    d.rect(34, 43, 37, 43, "v", GLASS)
    d.rect(42, 43, 46, 44, "s", MOSS)
    d.rect(67, 49, 70, 52, "s", MOSS)
    d.rect(69, 50, 69, 59, "v", GLASS)
    d.rect(112, 44, 116, 48, ".", GREEN)
    d.rect(50, 38, 51, 41, "s", SAGE)
    d.rect(43, 29, 43, 31, "#")
    d.rect(54, 33, 58, 37, ".", GLASS)
    # Continue the paving past the planter and around the laundry.
    d.rect(85, 39, 85, 41, ".", GLASS)
    d.rect(15, 42, 15, 42, "t", AQUA)
    # Laundry tile stops at the laundry and paving fills the court. The two
    # strips behind the terraces belong to the promenade.
    d.cover("t", ".", (16, 36, 22, 43))
    d.cover("t", "v", (15, 39, 15, 46))
    d.cover("d", ".", (47, 22, 65, 32))
    d.cover(".", "u", (35, 48, 40, 49), (71, 48, 80, 49))
    d.prop("planter_long", 54.7, 44.7)
    d.prop("plants", 51, 9)
    # Tuck the seats into the gaps between landings, facing the promenade.
    for x in (19, 36):
        d.prop("bench_s", x, 62)
    for x in (22, 31):
        d.prop("planter_long", x, 62)
    for x in (13, 43):
        d.prop("potted_plant", x, 62)
    for x, y in (
        (26, 37),
        (36, 38),
        (74, 37),
        (83, 39),
        (11, 60),
        (51, 29),
        (63, 30),
        (62, 60),
    ):
        d.prop("tree_tub", x, y)
    d.prop("bench_n", 29, 37)
    d.prop("bench_n", 77, 37)
    d.prop("hydroponics", 43, 18)
    for x in (8, 15):
        d.prop("potted_plant", x, 40)
    d.prop("planter_long", 32, 42)
    d.prop("planter_long", 81, 42)
    for x in (91.05, 97):
        d.prop("gloak_planter", x, 55)
    for x in (47, 62):
        for y in (37, 55):
            d.prop("plants", x, y)
    # Wilder canopy pockets at the far rim of the garden, away from the
    # bathing apron. The dock tiles and all water cells remain where they were.
    for i, (x, y) in enumerate(
        [
            (136, 10),
            (141, 11),
            (143, 14),
            (145, 12),
            (146, 16),
            (149, 12),
            (153, 10),
            (161, 11),
            (166, 14),
            (169, 12),
            (174, 17),
            (177, 19),
            (174, 22),
            (180, 20),
            (182, 24),
            (178, 27),
            (185, 31),
            (119, 41),
            (116, 36),
            (121, 31),
            (128, 17),
            (130, 15),
            (130, 27),
            (187, 40),
            (183, 35),
            (180, 38),
            (188, 51),
            (185, 50),
            (171, 53),
            (169, 57),
            (174, 72),
            (171, 77),
            (162, 80),
            (155, 83),
            (149, 79),
            (141, 83),
            (138, 77),
            (127, 71),
            (118, 67),
            (116, 55),
            (152, 64),
            (157, 71),
            (143, 63),
            (151, 73),
            (125, 51),
        ]
    ):
        if (
            np.all(d.grid[y - 1, x : x + 2] == "s")
            and not (146 < x < 168 and y >= 68)
            and not (x == 161 and y == 11)
        ):
            d.prop("park_tree" if i % 4 else "fruit_tree", x, y)
    rng = random.Random(134)
    for _ in range(177):
        x = rng.randint(117, 183)
        y = rng.randint(12, 81)
        if np.all(d.grid[y - 2 : y + 1, x - 1 : x + 2] == "s") and not (
            134 <= x <= 143 or 43 <= y <= 51
        ):
            d.prop(rng.choice(["fern", "fern", "lumen_fern", "boulder"]), x, y)
    for x, y in [
        (141, 27),
        (147, 31),
        (176, 26),
        (183, 28),
        (161, 54),
        (140, 65),
        (128, 15),
        (128, 39),
        (174, 37),
        (127, 51),
        (125, 69),
        (152, 77),
    ]:
        if np.all(d.grid[y - 1, x : x + 2] == "s"):
            d.prop("fruit_tree", x, y)
    d.prop("bench_n", 181, 51.5)
    for x in (142, 146, 150, 154):
        d.prop("flowers", x, 14)
    d.prop("cafe_table", 174, 35)
    d.prop("lamp_post", 173, 40)
    d.prop("bench_n", 145, 66)
    for x, y in (
        (121, 45),
        (133, 49),
        (145, 45),
        (165, 45),
        (186, 49),
        (138, 73),
        (141, 29),
    ):
        if d.grid[y - 1, x] in "s.":
            d.prop("lamp_post", x, y)

    def houses(a):
        # The northern terraces share the existing street wall. End it
        # with whole bays instead of the cut-off window beside Home 02.
        d.return_wall(22, 36, 2, BERRY, AMBER)
        d.return_wall(22, 32, 1, BERRY, AMBER)
        d.return_wall(45, 32, 2, COPPER, AMBER)
        d.return_wall(66, 32, 3, GREEN)
        for u in (23, 69):
            for x in [u + 1, u + 7, u + 13]:
                draw_sunlight(a, x * 24, 21 * 24 + 5, 3, GLASS if u > 40 else COPPER)
        for number, x, y, colour in flats:
            # The terrace roof covers the front 157 pixels. Its paired
            # feeds meet this rear plinth along one continuous seam.
            u = x * 24 + 12
            t = (y - 9) * 24
            panels(a, u - 132, t, u + 131, t + 58, mixed(HULL, colour, 51), 44, 29)
            for j in (-1, 1):
                l = u + 99 * j
                bev(a, l - 23, t + 6, l + 23, t + 53, HULL, 5, 4)
                slit(a, l - 17, t + 12, l + 17, t + 36)
                strip(a, l - 13, t + 41, l + 13, t + 46, ICE)
            conduit(a, u - 76, u + 76, t + 21, colour, 36)
            conduit(a, u - 76, u + 76, t + 41, NAVY, 36)
            for j in (-61, 0, 61):
                bev(a, u + j - 6, t + 12, u + j + 6, t + 55, NAVY, 5, 4)
        for x, y, n in [
            (8, 22.4, 3),
            (44, 4, 3),
            (60, 4, 3),
            (100, 54, 4),
            (88, 79, 2),
        ]:
            sunlight(a, round(x * 24), round(y * 24), n, GREEN)
        for x, y in [(29, 51), (34, 51), (148, 2)]:
            if y != 51:
                air_unit(a, x * 24, y * 24, 87, WIN)

    # One continuous court outside the flats. Keep the garden walk
    # between the lawn and the southern gallery clear of stray end caps.
    d.cover("n", ".", (16, 32, 90, 43))
    d.cover("uv", ".", (16, 43, 37, 44), (77, 43, 90, 44))
    d.cover(".", "u", (16, 45, 34, 49), (81, 45, 90, 49))
    d.cover(".v", "u", (35, 45, 50, 47), (62, 45, 80, 47))
    d.cover("v", "s", (69, 50, 69, 57))
    d.cover("v", ".", (69, 58, 69, 59))
    d.deco.append(houses)
    for text, x, y, p in [
        ("LAUNDRY", 12, 23.4, AQUA),
        ("GLASSHOUSE", 56, 4.6, GREEN),
        ("GARDEN", 102, 41.6, SAGE),
        ("AIR", 88.3, 55.65, WIN),
        ("AIRLOCK", 99.3, 80.6, GLASS),
    ]:
        d.sign(text, x, y, p)


def hotel(d):
    d.hull = 3
    d.cap = 2
    d.material("r", "surfaces/wine")
    d.material("v", "surfaces/walk")
    d.material("g", "surfaces/terracotta")
    d.material("n", "surfaces/ocean")
    d.material("a", "surfaces/ocean")
    d.material("c", "surfaces/garden")
    d.blocks.extend(
        [(31, 41, 41, 56), (55, 61, 64, 89), (10, 7, 19, 14), (102, 7, 110, 14)]
    )
    d.room(45, 8, 75, 39, "i", COPPER, 5, 4)
    d.stamp(
        "u",
        BERRY,
        (6, 21, 84, 25),
        (5, 23, 9, 60),
        (57, 7, 63, 10),
        (57, 33, 63, 59),
        (29, 38, 84, 41),
        (79, 31, 82, 58),
        (93, 48, 97, 60),
        (4, 56, 116, 60),
    )
    d.room(13, 10, 41, 33, "p", COPPER, 3)
    d.room(12, 36, 31, 49, "k", BERRY, 2)
    d.rect(19, 30, 23, 39, "p", COPPER)
    d.rect(32, 33, 35, 39, "u", BERRY)
    d.rect(32, 30, 35, 33, "p", BERRY)
    d.room(78, 10, 108, 33, "h", PLUM, 4)
    d.room(42, 43, 56, 54, "o", COPPER, 2)
    d.room(64, 43, 78, 54, "t", GLASS, 2)
    d.rect(55, 46, 67, 50, "u", GOLD)
    d.rect(9, 41, 13, 44, "u", SAGE)
    d.rect(60, 6, 60, 6, "u", GOLD)
    d.blocks.extend([(55, 0, 65, 6), (54, 3, 66, 6)])
    # The hotel is customizable. Keep every building square free in the
    # two guest wings and the spare room, with no new furniture in the way.
    d.keep += "e"
    d.repaint("e")
    d.area[d.old == "e"] = d.zone(BERRY)
    d.repaint("u", (3, 55, 116, 65))
    for x in [29, 89]:
        d.rect(x - 1, 60, x + 1, 62, "u", COPPER)
    d.rect(12, 18, 12, 27, "p", COPPER)
    d.rect(46, 13, 74, 30, "i", COPPER)
    d.rect(47, 31, 73, 31, "i", COPPER)
    d.rect(45, 21, 75, 25, "r", BERRY)
    d.rect(58, 7, 62, 9, "r", BERRY)
    d.rect(58, 9, 62, 17, "r", BERRY)
    d.rect(58, 26, 62, 33, "r", BERRY)
    d.rect(58, 36, 62, 60, "r", BERRY)
    d.rect(5, 57, 115, 59, "r", BERRY)
    d.rect(5, 24, 7, 57, "n", BERRY)
    d.rect(54, 14, 66, 29, "i", COPPER)
    d.rect(55, 14, 65, 29, "i", COPPER)
    d.rect(58, 8, 62, 17, "r", BERRY)
    d.rect(58, 26, 62, 34, "r", BERRY)
    d.rect(48, 11, 52, 16, "n", PLUM)
    d.rect(66, 11, 70, 16, "n", PLUM)
    d.rect(15, 15, 38, 29, "u", TERRA)
    d.rect(17, 16, 36, 28, "p", TERRA)
    for x in (18, 25, 32):
        for y in (16, 24):
            d.room(x, y, x + 3, y + 3, "n", BERRY, 1)
            d.prop("chair_e", x - 0.3, y + 2.7)
            d.prop("chair_w", x + 3.2, y + 2.7)
    for x in (14.25, 39.3):
        for y in (16, 28):
            d.prop("potted_plant", x, y)
    for x in (17, 30):
        d.prop("planter_long", x, 12)
    for x in [48, 67]:
        d.prop("plants", x, 10.9)
    d.prop("luggage_cart", 67, 36)
    for x in [53, 63]:
        d.prop("planter_long", x, 38)
    for x, y in [
        (45, 41),
        (51, 41),
        (70, 41),
        (76, 41),
        (7, 53),
        (43, 36),
        (80, 32),
        (99, 32),
        (105, 23),
        (26, 54),
        (91, 55),
        (74, 55),
        (52, 55),
        (113, 56),
        (74, 34),
    ]:
        if d.grid[y - 1, x] not in "#e":
            d.prop("gloak_planter", x, y)
    # Two conversation corners with an open aisle from fireplace to bar.
    d.prop("cafe_table", 97, 22)
    d.prop("plants", 82, 20)
    d.prop("bench_n", 6, 29)
    d.prop("bench_s", 6, 36)
    d.prop("bench_n", 6, 43)
    d.prop("bench_s", 6, 50)
    d.prop("plants", 103, 20)
    d.prop("bar_table", 86, 31)
    for x in (85, 87, 102, 104):
        d.prop("bar_stool", x, 31)
    d.prop("armchair", 95, 27)
    d.prop("armchair", 91, 27)
    d.prop("planter_long", 100, 14)
    d.prop("planter_long", 85, 14)

    def foyer(a):
        d.return_wall(54, 8, 3, PLUM, AMBER, view=0)
        d.return_wall(64, 8, 3, PLUM, AMBER, view=200)
        for x in (18, 35, 49, 67, 86, 98):
            sunlight(a, x * 24, 24 * (6 if x in (49, 67) else 7) - 5, 3, GLASS)
        for x in [11, 32, 72, 100]:
            l = x * 24
            if x != 72:
                conduit(a, l - 24, l + 76, 54 * 24, NAVY)
                conduit(a, l - 24, l + 76, 54 * 24 + 9, COPPER)
        for x in (10.5, 105.8):
            air_unit(a, round(x * 24), 7 * 24 + 11, 93, HULL)
        # Linen ducts run behind both sets of guest rooms.
        for gap in [33, 36]:
            left = 24 * gap
            tanks(a, left, 24 * 45, 2, PLUM)
            sunlight(a, left, 24 * 49, 2, GOLD)
        for y in [66, 74, 82]:
            air_unit(a, 24 * 58, 24 * y, 98, VIOLET)

    # Give the dining tables one continuous terracotta floor. Set the
    # basin and lobby seats into limestone up to the reception desk.
    d.cover("un", "p", (15, 15, 38, 29))
    d.cover("irnu", "v", (45, 6, 75, 35))
    d.cover("u", "v", (42, 21, 44, 25), (76, 21, 77, 25))
    d.cover("n", "r", (5, 24, 7, 57))
    d.cover("r", "u", (58, 60, 62, 60))
    d.cover("u", "t", (64, 46, 67, 50))
    d.cover("h", "r", (86, 16, 100, 28))

    d.deco.append(foyer)
    for text, x, y, p in [
        ("DINING", 27, 9.15, COPPER),
        ("RECEPTION", 60, 35.1, COPPER),
        ("LOUNGE", 93.5, 8.65, PLUM),
        ("KITCHEN", 16, 35.05, GREEN),
        ("SUITE", 70, 42.5, GLASS),
        ("OFFICE", 50, 42.6, COPPER),
        ("WEST WING", 23.5, 61.5, BERRY),
        ("EAST WING", 83.5, 61.5, BERRY),
    ]:
        if text != "RECEPTION":
            d.sign(text, x, y, p, AMBER, 2)


def caution(a, x, y, w, p=AMBER):
    x, y, w = round(x * 24), round(y * 24), round(w * 24)
    a.box(x, y, x + w, y + 10, INKED[1], HULL[0])
    for i in range(2, w - 13, 18):
        a.poly(
            [
                (x + i, y + 9),
                (x + i + 6, y + 1),
                (x + i + 14, y + 1),
                (x + i + 8, y + 9),
            ],
            p[6],
        )
        a.line(x + i + 6, y + 1, x + i + 14, y + 1, p[9])
    a.line(x, y + 11, x + w, y + 11, NAVY[5])


def pipe(a, x, y, u, v, p=NAVY, bands=23):
    x, y, u, v = [round(i * 24) for i in [x, y, u, v]]
    if v == y:
        conduit(a, min(x, u), max(x, u), v, p, bands)
    elif x == u:
        t, b = sorted([y, v])
        a.box(x, t, x + 6, b, NAVY[1])
        for j, k in enumerate([4, 7, 6, 5, 3], 1):
            a.line(x + j, t + 1, x + j, b - 1, p[k])
        for m in range(t + 6, b - 3, bands):
            bev(a, x - 2, m - 2, x + 7, m + 3, NAVY, 5, 1)


def chain(a, pts, p, bands=40):
    for i, j in pairwise(pts):
        pipe(a, *i, *j, p, bands)
    for x, y in pts[1:-1]:
        u, v = round(x * 24), round(y * 24)
        bev(a, u - 5, v - 5, u + 11, v + 11, HULL, 5, 3)
        a.box(u, v, u + 6, v + 6, p[7], p[2])


def eng(d):
    d.hull = 4
    d.cap = 3
    d.material("c", "surfaces/crossing")
    d.material("n", "surfaces/ocean")
    d.material("r", "surfaces/arcade")
    d.material("z", "surfaces/coolant")
    d.material("s", "surfaces/walk")
    d.material("g", "surfaces/grate")
    # Restage the works around a clear circuit. Long sight lines down
    # either side of the machine, without an angled approach to the bay.
    d.room(6, 7, 38, 32, "o", COPPER, 5, 2)
    d.room(6, 40, 38, 59, "o", COPPER, 2, 5)
    d.room(40, 24, 100, 52, ".", TERRA, 0)
    d.room(48, 6, 95, 22, "t", WIN, 3, 2)
    d.room(87, 6, 95, 13, "h", AQUA, 1)
    d.room(98, 15, 104, 24, "s", GOLD, 1)
    d.room(102, 24, 114, 34, "f", COPPER, 3, 1)
    d.room(102, 42, 115, 59, "f", COPPER, 1, 4)
    d.room(98, 62, 110, 71, "f", TILE, 2)
    d.room(85, 54, 96, 64, "f", TILE, 2)
    d.room(58, 54, 82, 69, "e", AQUA, 0, 4)
    d.room(32, 54, 56, 73, "h", GREEN, 3, 4)
    d.stamp(
        "g",
        WIN,
        (2, 34, 47, 38),
        (40, 38, 46, 52),
        (40, 24, 100, 28),
        (94, 24, 100, 52),
        (40, 48, 99, 52),
        (95, 35, 116, 41),
    )
    d.stamp(
        ".",
        WIN,
        (10, 32, 15, 40),
        (25, 32, 31, 40),
        (42, 24, 44, 52),
        (42, 25, 99, 27),
        (96, 24, 98, 52),
        (96, 36, 116, 40),
        (42, 49, 98, 51),
        (41, 51, 46, 54),
        (68, 51, 72, 54),
        (87, 51, 94, 55),
        (102, 59, 106, 62),
        (106, 33, 110, 42),
        (99, 21, 102, 25),
    )
    d.stamp("s", GOLD, (100, 14, 102, 23), (99, 21, 101, 32), (99, 36, 116, 40))
    d.rect(117, 38, 117, 38, "s", GOLD)
    d.rect(68, 21, 73, 27, "t", AQUA)
    d.rect(68, 23, 73, 26, ".", WIN)
    d.keep = "R"
    d.repaint("a")
    d.room(48, 30, 92, 46, "q", RED, 4)
    d.room(52, 33, 88, 43, "k", GOLD, 3)
    d.rect(46, 37, 54, 39, "j", GOLD)
    d.rect(86, 37, 95, 39, "j", GOLD)
    d.rect(98, 19, 100, 21, "s", GOLD)
    d.rect(98, 14, 104, 14, "#", WIN)
    d.rect(101, 14, 101, 14, "s", GOLD)
    # A walkable aisle around the shelves in Stores.
    d.stamp(
        "f", COPPER, (102, 25, 104, 26), (104, 24, 104, 24),
        (102, 27, 102, 27), (102, 34, 102, 34),
    )
    d.rect(101, 33, 101, 34, "g", WIN)
    d.blocks.extend(
        [(39, 7, 49, 23), (83, 54, 90, 62), (96, 8, 104, 14), (4, 19, 40, 42)]
    )
    d.stamp("t", WIN, (57, 7, 64, 10), (50, 11, 55, 14))
    d.cover("t", ".", (68, 27, 73, 28))
    for x, y in [(35, 69), (49, 70), (89, 13)]:
        d.prop("potted_plant_steel", x, y)
    for x, y in [(106, 60), (87, 57), (106, 34), (29, 19)]:
        if y != 60:
            d.prop("pallet", x, y)
    for x, y in [(9, 19), (17, 30), (24, 57), (33, 52), (34, 22)]:
        d.prop("ingot_stack", x, y)
    d.prop("storage_shelf", 88, 63)
    d.prop("storage_shelf", 101, 69)
    d.prop("parts_rack", 91, 63)
    d.prop("tool_cart", 104, 68)
    d.prop("bench_s", 45, 71)
    d.prop("console", 36, 64)
    d.prop("bench_n", 51, 61)
    for x, y, n in [(42, 17, 3), (93, 18, 2), (55, 22, 1)]:
        if x == 42:
            d.prop("coolant_tank", x, y)

    def works(a):
        for x in (98, 104):
            d.return_wall(x, 16, 1, HULL, AMBER)
        # Recess a stepped iron casting into the deck. Every support turns
        # with the actual edge of the pit, with stairs at the two breaks.
        for y, x in np.argwhere(d.grid == "q"):
            u, v = int(x) * 24, int(y) * 24
            a.box(u, v, u + 23, v + 23, (28, 23, 39))
            for j, i in [(1, 0), (-1, 0), (0, -1), (0, 1)]:
                c = d.grid[y + j, x + i]
                if c in "qj":
                    continue
                contact = c == "k"
                for h, col in enumerate(
                    (RED[3], COPPER[4], AMBER[5], COPPER[5], TERRA[3], HULL[2])
                    if contact
                    else (HULL[1], TILE[6], TILE[8], TILE[5], HULL[4], HULL[2])
                ):
                    if i:
                        cx = u + (h if i < 0 else 23 - h)
                        a.line(cx, v, cx, v + 23, col)
                    else:
                        cy = v + (h if j < 0 else 23 - h)
                        a.line(u, cy, u + 23, cy, col)
                if x % 3 == 0 and not contact and j:
                    base = v + 12
                    a.line(u + 4, base, u + 18, base, AMBER[6], 2)
        for y in [37, 38, 39]:
            for x in [46, 86]:
                for i in range(0, 216, 12):
                    u = x * 24 + i
                    t = y * 24
                    a.box(u, t, u + 11, t + 23, HULL[3])
                    a.line(u, t, u, t + 23, TILE[7])
                    a.line(u + 1, t, u + 1, t + 23, TILE[5])
                    a.line(u + 11, t, u + 11, t + 23, HULL[1])
        for y in [36.7, 40.1]:
            for x in [46, 86]:
                runners(a, x, y, x + 8.9, y, GOLD)
        for y in [29.6, 47.2]:
            for x in (53, 73):
                caution(a, x, y, 14, COPPER)
        for x in (65.1, 74.1):
            for k, p in [(0, ICE), (0.46, NAVY)]:
                pipe(a, x + k, 43.6, x + k, 63.7, p, 34)
        for x, y in [(42.2, 26.2), (42.2, 50.7), (98.4, 26.2), (98.4, 50.7)]:
            scope(a, x, y, 0.5, 0.52, AMBER)
        chain(
            a,
            [(69, 34), (69, 26), (98, 26), (98, 23), (101.25, 23), (101.25, 17)],
            GOLD,
            44,
        )
        chain(a, [(23, 36.5), (44, 36.5), (44, 50), (62, 50), (62, 56)], ICE, 42)
        for x, y, dx, dy, n in [
            (6, 55, 1, 0, 14),
            (14.5, 18, 0, 1, 55),
            (14, 18.5, 1, 0, 27),
            (27, 12, 0, 1, 18),
            (31.5, 13, 0, 1, 23),
        ]:
            for j in range(0, round((n - x if dx else n - y) * 24), 9):
                cx, cy = round(x * 24 + j * dx), round(y * 24 + j * dy)
                if dx:
                    l, r, t, b = cx, cx + 8, cy - 9, cy + 9
                else:
                    l, r, t, b = cx - 9, cx + 9, cy, cy + 8
                a.box(l, t, r, b, NAVY[2], HULL[1])
                a.box(l + 1, t + 1, r - 2, b - 2, NAVY[4 if j % 18 else 5])
                if j % 36 == 0:
                    a.box(l, t, l + 2, t + 2, GOLD[7])
                    a.box(r - 2, b - 2, r, b, GOLD[7])
        for x, y, n, p in [
            (42, 17, 2, COPPER),
            (42, 8, 3, GOLD),
            (81, 3, 4, GLASS),
            (7, 33, 2, GOLD),
            (54, 3, 3, AQUA),
            (83, 56, 1, GLASS),
        ]:
            if x != 7:
                sunlight(a, x * 24, y * 24, n, p)
        # Set the fan back on the deep part of the roof. The shallow
        # section above the lift has room for the supply line only.
        air_unit(a, 96 * P + 14, 7 * P, 65, TILE, 1)
        chain(a, [(99.2, 9), (103, 9), (103, 11)], TILE, 26)
        for x, y, p in [
            (41, 11, TILE),
            (86, 65, TILE),
            (27, 6, COPPER),
            (76, 5, GLASS),
        ]:
            air_unit(a, x * 24, (y - 2) * 24, 99, p)
        for x, y, n in [(39.6, 9.5, 1), (43.25, 19.1, 2), (103, 17, 2)]:
            tanks(a, round(x * 24), round(y * 24), n, AQUA)
        for x in (46.5, 94.2):
            for y in (32, 45):
                transit(a, x, y, 0, -1 if y < 37 else 1, AMBER)

    d.deco.append(works)
    for s, x, y, p in [
        ("REFINERY", 21, 5.6, COPPER),
        ("ENGINEERING", 70.6, 4.6, WIN),
        ("STORES", 108, 22.6, GOLD),
        ("CREW", 51.5, 53.5, GREEN),
        ("COOLANT", 76.5, 53.5, GLASS),
        ("SERVICE", 102, 61, COPPER),
    ]:
        if s != "SERVICE":
            d.sign(s, x, y, p, ICE if p in (GREEN, GLASS, WIN) else AMBER)


def bay(d):
    d.hull = 3
    d.cap = 3
    d.material("g", "surfaces/grate")
    d.material("v", "surfaces/crossing")
    d.room(4, 6, 46, 24, "u", WIN, 3, 1)
    d.room(4, 27, 13, 34, "f", AQUA, 1)
    d.room(36, 27, 46, 34, "f", GREEN, 1)
    d.rect(15, 22, 34, 34, "u", WIN)
    d.rect(9, 24, 11, 27, "p", AQUA)
    d.rect(34, 28, 36, 29, "p", GOLD)
    d.rect(4, 17, 46, 19, "p", TILE)
    d.rect(3, 18, 3, 18, "p", TILE)
    d.rect(5, 8, 12, 15, "f", WIN)
    d.rect(17, 10, 31, 20, "a", TERRA)
    d.rect(34, 7, 44, 15, "a", WIN)
    d.rect(23, 6, 25, 34, "g", COPPER)
    d.room(17, 10, 31, 20, "a", TERRA, 1)
    d.blocks.extend([(5, 2, 44, 7), (1, 17, 5, 20)])

    def hangar(a):
        # BayWindow supplies the animated sky. Align the visible metal
        # surround to exactly those two full-width panes and no extra sky.
        for left, right in station_rooms.BAY_GLASS:
            l = left * 24
            r = right * 24
            for y in [85, 144]:
                bev(a, l - 6, y, r + 5, y + 9, TILE, 5, 1, 0)
            for x in (l - 5, r + 4):
                bev(a, x - 4, 83, x + 4, 154, WIN, 4, 1, 0)
                strip(a, x - 2, 89, x + 2, 99, ICE)
            for x in range(l + 20, r - 16, 65):
                strip(a, x, 88, x + 22, 91, ICE)
        for y in [9.6, 20.8]:
            caution(a, 17, y, 15, AMBER)
        for x in [16.8, 32.2]:
            runners(a, x, 10.2, x, 20.75, AMBER)
        for y in [7.5, 15.9]:
            caution(a, 34, y, 11, GOLD)
        for x in [22.9, 26.1]:
            runners(a, x, 21, x, 31.25, ICE)
        for x in [7, 13]:
            transit(a, x, 18.5, 1, 0, AMBER)
        # Flush thresholds leave the control console and the restored
        # bench clear. All four warning strips end inside a wall panel.
        for x, y, n in (
            (5, 26.65, 3.8),
            (12, 26.65, 1.8),
            (37, 26.52, 2.7),
            (43.2, 26.52, 2.6),
        ):
            caution(a, x, y, n)
        # Ribbed side casings run right into the door frame.
        for x in (17, 30):
            bev(a, 24 * x + 3, 63, 24 * x + 20, 84, NAVY, 4, 1, 0)
            for y in [70]:
                strip(a, x * 24 + 7, y, x * 24 + 16, y + 6, AMBER)
        for x in (8, 35):
            sunlight(a, x * 24, 24 + 2, 3, GLASS)

    d.deco.append(hangar)
    d.sign("CONTROL", 6.5, 25.98, GLASS, ICE)
    d.sign("SHIPWRIGHT", 41.5, 25.7, GREEN, AMBER)
    d.prop("pallet", 6, 24)
    d.prop("cargo", 9, 24)
    d.prop("tool_cart", 40, 23)
    d.prop("crystal_lamp", 43, 30)


def lounge(d):
    d.hull = 5
    d.cap = 3
    d.material("n", "surfaces/ocean")
    d.material("t", "surfaces/arcade")
    d.material("a", "surfaces/walk")
    ribs = [
        (9, 5, 16),
        (14, 6, 11),
        (20, 7, 8),
        (27, 5, 5),
        (32, 11, 4),
        (43, 5, 5),
        (48, 7, 8),
        (55, 6, 11),
        (61, 5, 16),
    ]
    for x, n, y in ribs:
        end = (
            25
            if x in (9, 14, 55, 61)
            else 22
            if x in (20, 48)
            else 19
            if x in (27, 43)
            else 17
        )
        d.rect(x, y, x + n - 1, end, "u", GLASS)
    d.room(8, 19, 24, 26, "t", WIN, 1, 2)
    d.room(50, 19, 66, 26, "t", WIN, 1, 2)
    d.room(32, 5, 42, 12, "n", GLASS, 2)
    d.room(13, 18, 24, 24, "n", WIN, 2)
    d.room(50, 18, 61, 24, "n", WIN, 2)
    d.stamp(
        "a",
        AQUA,
        (35, 13, 39, 18),
        (21, 12, 33, 14),
        (41, 12, 53, 14),
        (20, 12, 22, 17),
        (52, 12, 54, 17),
        (33, 12, 41, 14),
    )
    d.rect(35, 17, 39, 18, "u", WIN)
    d.rect(36, 18, 38, 18, "a", GOLD)
    d.rect(8, 19, 9, 22, "t", WIN)
    d.rect(65, 19, 66, 22, "t", WIN)

    def glazing(a):
        for x, n, y in ribs:
            for off in (x, x + n):
                bev(
                    a,
                    off * 24 - 3,
                    (y - 4) * 24,
                    off * 24 + 3,
                    y * 24 - 2,
                    INKED,
                    5,
                    1,
                    0,
                )
            for i, col in enumerate([HULL[0], GOLD[5], AMBER[9], TILE[2]]):
                a.line(
                    x * 24 + 3, 24 * y - 3 + i, (x + n) * 24 - 4, y * 24 - 3 + i, col
                )
        for x in (28, 43):
            sunlight(a, x * 24, 21 * 24, 2, GLASS)
        for x in (9, 62):
            air_unit(a, x * 24, 27 * 24, 95, GLASS)

    d.deco.append(glazing)
    for x in [10, 63]:
        d.prop("tree_tub", x, 25)
    for x in [25, 47]:
        d.prop("potted_plant_steel", x, 17)
    for x in [29, 44]:
        d.prop("crystal_lamp", x, 8)
    for x in [23, 49]:
        d.prop("crystal_lamp", x, 11)


def museum(d):
    d.cap = 3
    d.hull = 4
    d.material("r", "surfaces/wine")
    d.material("t", "surfaces/ocean")
    d.material("a", "surfaces/walk")
    d.material("u", "surfaces/oak")
    d.material("p", "surfaces/terracotta")
    d.material("b", "surfaces/arcade")
    d.room(4, 4, 60, 38, "h", GLASS, 5)
    d.rect(20, 8, 44, 34, "p", GOLD)
    d.room(6, 6, 22, 16, "b", GREEN, 2)
    d.room(43, 6, 59, 16, "u", COPPER, 2)
    d.room(6, 27, 22, 37, "u", RED, 2)
    d.room(42, 27, 59, 37, "t", PLUM, 2)
    d.room(23, 7, 41, 11, "t", AQUA, 1)
    d.room(23, 30, 41, 33, "t", AQUA, 1)
    d.stamp(
        "a",
        GOLD,
        (3, 20, 61, 22),
        (12, 17, 15, 26),
        (51, 17, 54, 26),
        (31, 10, 34, 30),
        (6, 11, 59, 12),
        (6, 32, 59, 33),
    )
    d.stamp("p", GOLD, (12, 17, 14, 25), (51, 17, 53, 25))
    d.stamp(
        "a",
        GOLD,
        (11, 11, 15, 12),
        (50, 11, 54, 12),
        (11, 32, 15, 33),
        (50, 32, 54, 33),
    )
    d.stamp("a", GOLD, (11, 20, 15, 22), (50, 20, 54, 22))
    d.rect(21, 20, 44, 22, "a", GOLD)
    d.room(23, 12, 42, 28, "a", GOLD, 5)
    d.room(26, 14, 39, 27, "r", GOLD, 4)
    d.room(29, 17, 36, 23, "t", GOLD, 3)
    d.stamp("t", AQUA, (24, 30, 29, 32), (35, 30, 40, 32))
    d.rect(42, 29, 58, 31, "t", PLUM)
    d.rect(42, 33, 58, 35, "t", PLUM)
    d.rect(6, 33, 22, 35, "u", COPPER)
    d.rect(7, 32, 58, 32, "a", GOLD)
    d.stamp("t", GLASS, (24, 31, 29, 32), (35, 31, 40, 32))
    d.room(41, 41, 50, 46, "u", COPPER, 1)
    d.rect(45, 36, 46, 41, "p", COPPER)

    # Keep both rows of display cases on uninterrupted stone. The
    # original three-tile strips left a single pale tile by each bench.
    d.cover("ap", "h", (12, 17, 15, 19), (12, 23, 15, 26),
            (51, 17, 54, 19), (51, 23, 54, 26))

    def gallery(a):
        for x in (16, 44):
            sunlight(a, x * 24, 24, 3, GLASS)
        for x in (18, 25, 37):
            air_unit(a, x * 24, 39 * 24, 91, INKED)

    d.deco.append(gallery)
    # One stone floor carries the four collections. The study keeps its oak
    # right up to the opening.
    d.cover("p", "h", (4, 4, 60, 35))
    d.cover("p", "u", (45, 36, 46, 41))
    for x, pig in [(8, GREEN), (54, COPPER)]:
        d.prop("tree_tub", x, 19)
        if x == 8:
            d.prop("tree_tub", x, 26)
    d.prop("tree_tub", 55, 27)
    d.prop("bench_s", 15, 19)
    d.prop("bench_s", 48, 19)
    d.prop("planter_long", 13, 26)
    d.prop("planter_long", 48, 26)
    d.sign("HISTORY", 12, 39.6, COPPER, AMBER, 2)
    d.sign("MINERALS", 32.8, 39.6, GLASS, ICE, 2)
    d.sign("PRECURSORS", 55, 39.65, VIOLET, ICE, 2)
    d.sign("LIFE", 8.7, 4.98, GREEN, ICE, 2)
    d.sign("RIM", 56.8, 4.98, COPPER, AMBER, 2)


def sanctum(d):
    # Old metal beneath the museum. Three occupied stations stand in the
    # marigold light. Each pair of vacant sockets shares one return line.
    d.cap = 3
    d.hull = 3
    d.material("t", "surfaces/ocean")
    d.material("c", "surfaces/commons")
    d.material("a", "surfaces/garden")
    d.material("r", "surfaces/terracotta")
    d.room(8, 4, 41, 34, "i", VIOLET, 6)
    d.room(11, 6, 38, 31, "s", VIOLET, 5)
    d.room(13, 16, 36, 30, "i", PLUM, 2, 4)
    d.room(18, 19, 31, 27, "t", GOLD, 1, 2)
    d.room(19, 28, 30, 31, "a", VIOLET, 1)
    for x, y in [
        (12, 16),
        (36, 16),
        (13, 13),
        (35, 13),
        (15, 10),
        (33, 10),
        (19, 8),
        (29, 8),
        (24, 7),
    ]:
        d.rect(x - 1, y + 1, x + 2, y + 3, "i", PLUM)
        d.rect(x, y + 1, x + 1, y + 2, "t", VIOLET)
    d.rect(23, 18, 26, 27, "s", GOLD)
    d.rect(39, 18, 40, 20, "s", PLUM)
    d.rect(41, 17, 41, 21, "#")  # back of the museum hatch

    def grid(a):
        def rune(u, v, w, h, p=AMBER):
            x, y, r, t = round(u * 24), round(v * 24), round(w * 24), round(h * 24)
            for off, tone in ((0, 2), (2, 6), (4, 8), (6, 2)):
                a.poly(
                    [
                        (x, y - t + off),
                        (x + r - off, y),
                        (x, y + t - off),
                        (x - r + off, y),
                    ],
                    p[tone],
                )
            scope(a, u, v, w * 0.55, h * 0.58, p)

        def link(points, p):
            for (x, y), (u, v) in pairwise(points):
                x, y, u, v = (round(t * 24) for t in (x, y, u, v))
                a.line(x, y, u, v, p[1], 6)
                a.line(x, y, u, v, p[6], 4)
                a.line(x, y, u, v, p[9], 1)

        for j, p in [(1, VIOLET), (-1, WIN)]:
            x = 25 + j * 5
            link([(x, 10), (x, 11.75), (25 + j * 3.25, 13.5), (25, 13.5)], GOLD)
            for u, v, dx in [(9, 13.2, 2), (11, 16.2, 1.4), (12, 19.2, 1.6)]:
                link(
                    [
                        (25 + j * u, v),
                        (25 + j * (u - dx), v),
                        (25 + j * (u - dx - 1.1), v - 1.1),
                    ],
                    p,
                )
                rune(25 + j * (u - dx - 1.1), v - 1.1, 0.52, 0.59, p)
            for y in [24.5, 27.5]:
                link([(25 + j * 6, y), (25 + j * 4.7, y)], VIOLET)
            for x in [18.5, 31.5]:
                link([(x, 21), (x, 26.6)], GOLD)
        link([(25, 9), (25, 16)], GOLD)
        rune(25, 13.55, 1.35, 1.65, AMBER)
        for y in [19.75, 23.2, 26.55]:
            rune(25, y, 0.63, 0.95, GLASS)
        for x, y, p in [(25, 2.6, GOLD), (23.7, 2.7, GLASS), (26.3, 2.7, VIOLET)]:
            rune(x, y, 0.53, 0.89, p)
        for y in [32.1, 33.7]:
            link([(21, y), (29, y)], VIOLET)
            rune(25, y, 0.45, 0.43, GOLD)

    d.deco.append(grid)
    for x in (11, 38):
        d.prop("holy_banner", x, 24)
    for x in (17, 31):
        d.prop("crystal_lamp", x, 10)


def bathhouse(d):
    d.cap = 3
    d.hull = 3
    d.full = True
    d.material("t", "surfaces/porcelain")
    d.material("o", "surfaces/oak")
    d.material("c", "surfaces/walk")
    d.material("n", "surfaces/ocean")
    d.material("b", "surfaces/arcade")
    d.material("g", "surfaces/grate")
    d.material("Y", "agri/water")
    d.material("O", "agri/water")
    d.room(3, 3, 15, 28, "o", COPPER, 2, 2)
    d.room(18, 3, 27, 13, "t", WIN, 1)
    d.room(18, 16, 27, 26, "t", PLUM, 1)
    d.room(29, 3, 52, 28, "t", AQUA, 2, 2)
    d.stamp(
        "b", GREEN, (14, 7, 18, 8), (14, 20, 18, 21), (26, 7, 30, 8), (26, 20, 30, 21)
    )
    d.stamp(
        "c",
        GOLD,
        (3, 8, 15, 10),
        (8, 6, 10, 26),
        (8, 22, 14, 23),
        (8, 27, 10, 29),
        (45, 26, 47, 29),
    )
    d.room(4, 11, 13, 16, "n", GOLD, 1)
    d.room(31, 18, 37, 27, "b", AQUA, 1)
    for y in (6, 19):
        d.rect(19, y, 26, y, "g", GLASS)
    d.rect(30, 5, 51, 5, "g", GLASS)
    d.repaint("OY")
    d.prop("tree_tub", 5, 9)
    d.prop("planter_long", 6, 5)
    d.prop("potted_plant_steel", 14, 19)
    for x, y in [(49, 7), (30, 16), (38, 26), (13, 27)]:
        d.prop("potted_plant", x, y)
    for x, y in [(47, 13), (40, 27)]:
        d.prop("crystal_lamp", x, y)

    # Turn the walk into the actual locker openings.
    d.cover("c", "o", (11, 22, 14, 23), (11, 9, 15, 10))
    d.cover("ob", "c", (11, 7, 18, 8), (11, 20, 18, 21))
    # Porcelain runs from the lockers to the pools without a break.
    d.cover("b", "t", (19, 3, 52, 28))

    def bather(a):
        for x in (6, 11):
            sunlight(a, x * 24, 8, 2, GLASS)
        for x in (33, 40):
            for i in [0, 10]:
                conduit(a, x * 24, x * 24 + 119, 12 + i, TILE)
        for x in [33, 40]:
            air_unit(a, x * 24, 29 * 24, 92, GLASS)

    d.deco.append(bather)
    d.sign("BATHS", 9.35, 2, COPPER, AMBER)
    d.sign("COLD", 37, 1.85, GLASS, ICE, 2)
    d.sign("HOT", 51.25, 30, COPPER, AMBER, 2)


def panorama(a, x, y, n=12, offset=0):
    lx = x * 24
    ty = y * 24
    span = 24 * n
    sky = lunar_view.landscape()
    bev(a, lx - 6, ty, lx + span + 6, ty + 65, HULL, 5, 1, 0)
    a.im.paste(sky.crop((offset, 9, offset + span, 68)), (lx, ty + 3))
    for i in range(0, n + 1, 3):
        off = lx + i * 24
        bev(a, off - 3, ty, off + 3, ty + 65, NAVY, 5, 1, 0)
        strip(a, off - 2, ty + 5, off + 1, ty + 13, ICE)
    for h in (ty, ty + 63):
        bev(a, lx - 3, h, lx + span + 3, h + 3, INKED, 5, 1, 0)


def common(d):
    d.cap = 3
    d.hull = 3
    d.full = True
    for c, pat in zip(
        "ajhotk",
        (
            "surfaces/arcade",
            "surfaces/ocean",
            "surfaces/wine",
            "surfaces/oak",
            "surfaces/terracotta",
            "surfaces/module",
        ),
    ):
        d.material(c, pat)
    d.material("n", "surfaces/walk")
    d.home(
        [
            ("a", WIN),
            ("j", AQUA),
            ("h", TERRA),
            ("o", COPPER),
            ("t", VIOLET),
            ("k", GLASS),
        ]
    )
    d.rect(3, 3, 11, 17, "j", AQUA)
    d.rect(13, 3, 35, 10, "a", WIN)
    d.rect(37, 3, 45, 17, "h", TERRA)
    d.rect(13, 13, 35, 27, "o", COPPER)
    d.room(18, 15, 30, 23, "h", COPPER, 2)
    d.stamp(
        "o",
        COPPER,
        (19, 10, 28, 13),
        (11, 13, 13, 15),
        (35, 13, 37, 15),
        (11, 22, 13, 24),
        (35, 22, 37, 24),
    )
    d.stamp("n", GOLD, (23, 24, 25, 27))
    d.rect(23, 28, 25, 28, "o", COPPER)
    d.prop("potted_plant", 18, 5)
    d.prop("potted_plant_steel", 34, 5)

    def room(a):
        panorama(a, 20, 0, 9)
        for x in (3, 37):
            sunlight(a, x * 24 + 7, 28 * 24, 2, GLASS)

    d.deco.append(room)
    # The dividers are only one tile deep. Put room names on the wide
    # front fascia so the candles and presentation screen stay visible.
    d.sign("CHAPEL", 9.35, 29, VIOLET, ICE)
    d.sign("MEETING", 43.35, 29, GLASS, AMBER)


def mess(d):
    d.cap = 3
    d.hull = 3
    d.full = True
    d.material("o", "surfaces/oak")
    d.material("k", "surfaces/galley")
    d.material("s", "surfaces/terracotta")
    d.material("t", "surfaces/arcade")
    d.material("r", "surfaces/wine")
    d.room(3, 3, 31, 20, "o", COPPER, 0, 1)
    d.rect(20, 3, 31, 6, "k", GREEN)
    d.stamp("s", WIN, (3, 3, 10, 6), (4, 7, 31, 8), (15, 18, 17, 20))
    d.rect(16, 20, 16, 21, "o", COPPER)
    for x in [5, 10, 15, 20, 25]:
        d.rect(x, 9, x + 3, 12, "r", COPPER)
        d.rect(x, 14, x + 3, 17, "r", COPPER)
    # Oak throughout, apart from the galley's own tiles.
    d.cover("s", "o", (3, 3, 31, 21))
    d.prop("planter_long", 11, 4)
    d.prop("potted_plant", 19, 5)
    d.prop("potted_plant", 30, 16)

    def kitchen(a):
        panorama(a, 10, 0, 9)
        for x in [24, 28]:
            air_unit(a, x * 24, 3, 80, GREEN)
        for x in (5, 11, 21, 27):
            sunlight(a, x * 24, 21 * 24, 2, GLASS)

    d.deco.append(kitchen)
    d.sign("GALLEY", 21.55, 0.95, GREEN, AMBER)


def mine(d):
    d.home()
    d.full = True
    d.keep = "R"

    def shaft(a):
        # Keep the rock itself and both ore fields unbroken.
        # The old sleepers use a narrow freight gauge. The player and
        # companions walk beside it on the existing five-tile track.
        for x in range(7 * 24, 49 * 24, 17):
            y = 26 * 24
            bev(a, x - 4, y - 24, x + 4, y + 24, COPPER, 3, 1, 0)
        for yy in (26 * 24 - 14, 26 * 24 + 14):
            for i, shade in enumerate((1, 8, 6, 4, 2, 1)):
                a.line(7 * 24 - 6, yy + i - 2, 49 * 24, yy + i - 2, TILE[shade])
            for x in range(7 * 24, 49 * 24, 51):
                bev(a, x - 3, yy - 5, x + 3, yy + 5, INKED, 5, 1, 0)
                a.dot(x, yy, AMBER[8])
        for x in (7, 49):
            u = x * 24
            bev(a, u - 8, 25 * 24, u + 7, 27 * 24, HULL, 4, 1, 0)
            for i in range(4):
                v = 25 * 24 + i * 12 + 3
                a.line(u - 5, v, u + 4, v + 6, AMBER[6], 4)

        # Framed exits. Wide enough to include the entire path.
        def girder(x, y, u, v, p):
            bev(a, x, y, u, v, p, 4, 1, 0)
            h = v - y
            span = u - x
            old = h > span
            for i in range(1, max(h, span) - 15, 18):
                if old:
                    a.line(x + 2, y + i, u - 2, y + i + 14, p[2], 4)
                    a.line(x + 2, y + i + 1, u - 2, y + i + 15, p[6], 2)
                    a.box(x + 1, y + i, u - 1, y + i + 2, p[7])
                else:
                    a.line(x + i, y + 2, x + i + 14, v - 2, p[2], 4)
                    a.line(x + i + 1, y + 2, x + i + 15, v - 2, p[6], 2)
                    a.box(x + i, y + 1, x + i + 2, v - 1, p[7])

        def portal(x, y, wd, ht, p, door, at):
            xx = x * 24
            yy = y * 24
            right = xx + wd * 24
            for u in [xx, right]:
                girder(u - 11, yy, u + 11, yy + 24 * ht, p)
                for b in (yy + ht * 24 - 13, yy):
                    bev(a, u - 15, b, u + 15, b + 12, SMOKE, 3, 1, 0)
                    strip(a, u - 10, b + 3, u + 10, b + 8, AMBER)
            if door in ("LAKE", "SURVEY"):
                # Looking south into the mine. A pair of lights and an
                # inset emblem sit on the landing, clear of the steps.
                for sign, next_x in [(-1, xx), (1, right)]:
                    u = next_x + 14 * sign
                    bev(a, u - 9, yy - 20, u + 9, yy + 2, SMOKE, 4, 2)
                    strip(a, u - 6, yy - 17, u + 6, yy - 9, ICE)
                mid = (xx + right) // 2
                line_y = yy - 30
                if door == "SURVEY":
                    scope(a, mid / 24, line_y / 24, 0.8, 0.66, AMBER)
                else:
                    for j in [0, 7, 14]:
                        for dx in [-15, -5, 5]:
                            a.line(
                                mid + dx,
                                line_y + j,
                                mid + dx + 5,
                                line_y + j - 3,
                                GLASS[3],
                                4,
                            )
                            a.line(
                                mid + dx + 5,
                                line_y + j - 3,
                                mid + dx + 10,
                                line_y + j,
                                GLASS[3],
                                4,
                            )
                            a.line(
                                mid + dx,
                                line_y + j - 1,
                                mid + dx + 5,
                                line_y + j - 4,
                                ICE[8],
                                2,
                            )
                            a.line(
                                mid + dx + 5,
                                line_y + j - 4,
                                mid + dx + 10,
                                line_y + j - 1,
                                ICE[8],
                                2,
                            )
            else:
                girder(xx - 19, yy - 23, right + 19, yy, p)
                d.sign(door, x + wd / 2, at, p, AMBER, 1)

        portal(26, 2, 6, 4, COPPER, "TUNNELS", 1.55)
        portal(32, 46, 8, 3, GLASS, "LAKE", 45.48)
        portal(7, 33, 8, 2, GLASS, "SURVEY", 32.52)
        portal(53, 14, 6, 2, COPPER, "LOADING", 13.55)
        for x in (46.8, 66.15):
            runners(a, x, 19, x, 21, AMBER)
        for y in [24.25, 27.75]:
            runners(a, 51, y, 67.7, y, GOLD)
        for x in [52, 60, 65]:
            transit(a, x, 26, 1, 0, GOLD)
        for y, x in [
            (22.6, 11.5),
            (29.4, 15.5),
            (22.6, 23.5),
            (29.4, 23.5),
            (22.6, 35.5),
            (29.4, 35.5),
        ]:
            scope(a, x + 1, y, 0.42, 0.42, COPPER)
        # A steel container office against exposed rock.
        for u, v, n in [(50, 37, 16), (49, 16, 4), (59, 16, 6), (46, 3, 6), (58, 3, 8)]:
            girder(u * 24, v * 24 - 18, (u + n) * 24, v * 24, COPPER)
        for u, v in [(51, 38), (59, 38), (60, 2)]:
            air_unit(a, u * 24, (v - 1) * 24, 75, SMOKE)

    d.deco.append(shaft)
