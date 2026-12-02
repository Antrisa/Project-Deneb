"""Room frames for the ships that have no art yet (2 Dec 2026).

    python3 tools/dev/ship_art/frames.py [out_dir]

Zachary, 2 Dec: "at least 8 ships to unlock and use as total, we can design art later just make the frame and we
can design around that". Then, on the first boxy frames: "those ship hulls are too simple see how ftl has alot of
different layouts between ship styles, they are not just squres, engi ship is a hollow box, have some creativity
and some empty rooms, and we will design the ship around the hull".

So each frame is drawn here as a little map, one character a cell (24 px in the game, 48 in the art):
  a letter  - a room (every cell of one letter must make a rectangle: rooms are 1x1, 2x1, 1x2, 2x2 and so on)
  .         - outside the ship (or a hollow in it: the Hearthbarge's cargo well, the warden's cage)
Rooms are named in "rooms": letter -> (id, label, system). A system of "" is an empty room (a hall, a hold, a
shrine), as FTL ships have. Your ships' cockpit is "cockpit" (ship_battle.gd seats you there); an enemy's is
"pilot". "doors": two letters for a door between those rooms (where they touch; add a digit to pick another spot
along a long wall). "airlocks": a letter and ^ v < > for the side of that room that opens to space.

It checks each frame (rectangular rooms, doors where rooms touch, airlocks on an outside wall, every room
reachable, every system it flies with has a room), prints the GDScript for scripts/ship_data.gd FRAME_SHIPS
(paste it over the old block), and draws a blueprint of each at art resolution into out_dir (default
docs/ship_frames/), plus all_frames.png with them all, for whoever draws the art. Draw the hull around the rooms;
the rooms stay where they are. Until art comes the game draws a plain hull hugging the rooms.
"""
import os, sys, textwrap
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "docs", "ship_frames")
CELL = 24
PAD = 8            # how far the plain hull reaches past the rooms (picture px)

FRAMES = {
    # Zaa'sh: Ruu'tha's duelling skiff (quest "fallen_duelist"). A long two-deck spine with swept blade fins stepping
    # back from it above and below, like a Zaa'sh blade's guard.
    "duelist_fang": {
        "name": "Duelist's Fang", "faction": "Zaa'sh",
        "look": "a long, lean duelling skiff: ribbed bone-white hull, two bronze blade fins swept back above and below "
                "the spine, a shrine mast hung with bells, a needle nose",
        "map": ["aa.........",
                ".bb........",
                "EEcSSWWxxPP",
                "EEcLLWWxxPP",
                ".dd........",
                "ff........."],
        "rooms": {"a": ("fin_top", "Blade fin", ""), "b": ("shrine", "Shrine", ""), "E": ("engines", "Engines", "engines"),
                  "c": ("hall", "Hall", ""), "S": ("shields", "Shields", "shields"), "L": ("life", "Oxygen", "life"),
                  "W": ("weapons", "Weapons", "weapons"), "x": ("crew", "Duelling deck", ""),
                  "P": ("cockpit", "Cockpit", "pilot"), "d": ("armoury", "Armoury", ""), "f": ("fin_bottom", "Blade fin", "")},
        "doors": ["ab", "bc", "Ec", "cS", "cL", "SW", "LW", "Wx", "xP", "cd", "df"],
        "airlocks": ["a^", "fv"],
        "systems": ["shields", "engines", "weapons", "life", "pilot"],
    },
    # Collective: the refugees' ark (quest "convoy_home"). A hollow box like an Engi ship: the rooms run round an open
    # cargo well, with cargo pods hung off top and bottom, the engines out behind and the bridge out front.
    "hearthbarge": {
        "name": "Hearthbarge", "faction": "Collective",
        "look": "a slow, wide refugee ark built round an open cargo well: green-grey bolted modules, patched plating, "
                "washing lines and lamps strung across the well, two cargo pods slung top and bottom, a blunt bow",
        "map": ["....tt....",
                "..aabbcc..",
                "EEd....ePP",
                "EEd....ePP",
                "..ffgghh..",
                "....uu...."],
        "rooms": {"t": ("hold_top", "Cargo pod", ""), "a": ("life", "Oxygen", "life"), "b": ("commons", "Commons", ""),
                  "c": ("weapons", "Weapons", "weapons"), "E": ("engines", "Engines", "engines"),
                  "d": ("hall_aft", "Aft hall", ""), "e": ("hall_fore", "Fore hall", ""), "P": ("cockpit", "Bridge", "pilot"),
                  "f": ("medbay", "Medbay", "medbay"), "g": ("crew", "Bunks", ""), "h": ("shields", "Shields", "shields"),
                  "u": ("hold_bottom", "Cargo pod", "")},
        "doors": ["tb", "Ed", "da", "ab", "bc", "ce", "eP", "df", "fg", "gh", "he", "gu"],
        "airlocks": ["t^", "uv"],
        "systems": ["shields", "engines", "weapons", "life", "pilot", "medbay"],
    },
    # Terran: a decommissioned boarding cutter (quest "boarding_yard"). A cross, like the Kestrel: a long hull with a
    # tall cross-deck through the middle, a pod bay at its top and a brig at its bottom.
    "yard_breacher": {
        "name": "Yard Breacher", "faction": "Terran",
        "look": "a Terran boarding cutter shaped like a cross: white and orange, a tall armoured cross-deck amidships "
                "with the boarding-pod launch tubes on top, an armoured prow with a docking clamp",
        "map": ["....A.....",
                "....A.....",
                "EESxBBWWPP",
                "EELxBBMMPP",
                "....C.....",
                "....C....."],
        "rooms": {"A": ("pods", "Pod bay", "pods"), "E": ("engines", "Engines", "engines"), "S": ("shields", "Shields", "shields"),
                  "L": ("life", "Oxygen", "life"), "x": ("hall", "Hall", ""), "B": ("crew", "Cross-deck", ""),
                  "W": ("weapons", "Weapons", "weapons"), "M": ("medbay", "Medbay", "medbay"),
                  "P": ("cockpit", "Cockpit", "pilot"), "C": ("brig", "Brig", "")},
        "doors": ["ES", "EL", "Sx", "Lx", "xB", "BA", "BC", "BW", "BM", "WP", "MP"],
        "airlocks": ["A^", "Cv"],
        "systems": ["shields", "engines", "weapons", "life", "pilot", "pods", "medbay"],
    },
    # Ervani: the missing courier's scout (quest "missing_courier"). Small and fast: an arrow, one long spine with
    # rooms either side and two fins swept back at the tail.
    "long_wren": {
        "name": "Long Wren", "faction": "Ervani",
        "look": "a small, very fast Ervani scout shaped like an arrowhead: sleek warm tan and red, a long spine, two "
                "fins swept back at the tail, a big engine for its size",
        "map": ["FF.....",
                "ESSW...",
                "EccccPP",
                "ELLx...",
                "GG....."],
        "rooms": {"F": ("fin_top", "Sensor fin", ""), "E": ("engines", "Engines", "engines"), "S": ("shields", "Shields", "shields"),
                  "W": ("weapons", "Weapons", "weapons"), "c": ("spine", "Spine", ""), "P": ("cockpit", "Cockpit", "pilot"),
                  "L": ("life", "Oxygen", "life"), "x": ("crew", "Bunk", ""), "G": ("fin_bottom", "Cargo fin", "")},
        "doors": ["Ec", "cS", "cW", "cL", "cx", "cP", "SF", "LG"],
        "airlocks": ["W^", "xv"],
        "systems": ["shields", "engines", "weapons", "life", "pilot"],
    },
    # The mystery ship: a Custodian seed-keel (quest "silver_hum"). A seed pod: a ring of rooms round a great empty
    # Heart, crystal vanes above and below, the Crown up front and a prism at the very tip.
    "seedship_hymn": {
        "name": "Seedship Hymn", "faction": "Custodian",
        "look": "a Precursor seed-keel, grown not built: an oval pod of pale silver-glass ribs round a glowing hollow "
                "heart, crystal vanes above and below in the Custodians' colours, a prism at the nose, no straight "
                "lines; a few Terran parts bolted on where the Forgemaster had to",
        "map": ["....VV.....",
                "..aabbcc...",
                "WWdHHHHeCCN",
                "WWdHHHHeCCN",
                "..ffgghh...",
                "....UU....."],
        "rooms": {"V": ("vane_top", "Vane", ""), "a": ("life", "Breath", "life"), "b": ("weapons", "Choir", "weapons"),
                  "c": ("shields", "Ward", "shields"), "W": ("engines", "Wake-sail", "engines"), "d": ("root", "Root", ""),
                  "H": ("crew", "Heart", ""), "e": ("stem", "Stem", ""), "C": ("cockpit", "Crown", "pilot"),
                  "N": ("prism", "Prism", ""), "f": ("medbay", "Mending", "medbay"), "g": ("vault", "Seed vault", ""),
                  "h": ("lens", "Lens", ""), "U": ("vane_bottom", "Vane", "")},
        "doors": ["Wd", "da", "df", "dH", "ab", "bc", "Hb", "Hg", "He", "ec", "eh", "eC", "CN", "bV", "gU", "fg"],
        "airlocks": ["V^", "Uv"],
        "systems": ["shields", "engines", "weapons", "life", "pilot", "medbay"],
    },
    # Enemy: the keel's guardian (quest "silver_hum", step 2), a construct: a cage of rooms round its core.
    "glass_warden": {
        "name": "Glass warden", "faction": "Custodian", "enemy": True,
        "look": "a guardian construct, not a crewed ship: a cage of silver-glass ribs round a bright core, slow and patient",
        "map": [".aabb.",
                "EcKKdP",
                "EcKKdP",
                ".ffgg."],
        "rooms": {"a": ("shields", "Ward", "shields"), "b": ("weapons", "Choir", "weapons"), "E": ("engines", "Drift", "engines"),
                  "c": ("rib_aft", "Rib", ""), "K": ("pilot", "Core", "pilot"), "d": ("rib_fore", "Rib", ""),
                  "P": ("prism", "Prism", ""), "f": ("life", "Breath", "life"), "g": ("hum", "Hum", "")},
        "doors": ["Ec", "ca", "cf", "cK", "Kd", "db", "dg", "dP", "ab", "fg"],
        "airlocks": [],
        "systems": ["shields", "engines", "weapons", "life", "pilot"],
    },
}
DIRS = {"^": (0, -1), "v": (0, 1), "<": (-1, 0), ">": (1, 0)}


# Room left round the plan on the ship's canvas, in cells: two at each end, for the engines and nose ChatGPT draws
# past the rooms (the import fits the hull to the rooms, so anything beyond the canvas would be cut off), one above
# and below.
MARGIN_X, MARGIN_Y = 2, 1


def cells_of(f):
    """letter -> list of (x, y) cells, in game cells, with the margin above added."""
    out = {}
    for y, row in enumerate(f["map"]):
        for x, ch in enumerate(row):
            if ch != ".":
                out.setdefault(ch, []).append((x + MARGIN_X, y + MARGIN_Y))
    return out


def rect_of(cells):
    xs = [c[0] for c in cells]
    ys = [c[1] for c in cells]
    return min(xs), min(ys), max(xs) - min(xs) + 1, max(ys) - min(ys) + 1


def build(sid, f):
    cells = cells_of(f)
    at = {}
    rooms = []
    for ch, cs in cells.items():
        assert ch in f["rooms"], f"{sid}: no room named for '{ch}'"
        x, y, w, h = rect_of(cs)
        assert w * h == len(cs), f"{sid}: room '{ch}' isn't a rectangle"
        rid, label, sys_ = f["rooms"][ch]
        rooms.append((rid, label, sys_, x, y, w, h))
        for c in cs:
            at[c] = ch
    ids = [r[0] for r in rooms]
    assert len(ids) == len(set(ids)), f"{sid}: two rooms share an id"
    doors = []
    graph = {ch: set() for ch in cells}
    for spec in f["doors"]:
        a, b, k = spec[0], spec[1], (int(spec[2:]) - 1 if len(spec) > 2 else None)
        pairs = []
        for c in cells[a]:
            for dx, dy in DIRS.values():
                n = (c[0] + dx, c[1] + dy)
                if at.get(n) == b:
                    pairs.append((c, n))
        pairs.sort(key=lambda p: (p[0][1], p[0][0]))
        assert pairs, f"{sid}: door {spec}: those rooms don't touch"
        doors.append(pairs[k if k is not None else (len(pairs) - 1) // 2])
        graph[a].add(b)
        graph[b].add(a)
    locks = []
    for spec in f["airlocks"]:
        ch, d = spec[0], DIRS[spec[1]]
        out = [(c, (c[0] + d[0], c[1] + d[1])) for c in cells[ch] if (c[0] + d[0], c[1] + d[1]) not in at]
        assert out, f"{sid}: airlock {spec}: that side isn't open to space"
        locks.append(out[(len(out) - 1) // 2])
    start = next(ch for ch, r in f["rooms"].items() if r[2] == "pilot")
    seen, todo = {start}, [start]
    while todo:
        for n in graph[todo.pop()]:
            if n not in seen:
                seen.add(n)
                todo.append(n)
    assert seen == set(cells), f"{sid}: can't walk to {set(cells) - seen} from the cockpit"
    have = {r[2] for r in rooms}
    for s in f["systems"]:
        assert s in have, f"{sid}: no room for its {s}"
    w = (max(r[3] + r[5] for r in rooms) + MARGIN_X) * CELL
    h = (max(r[4] + r[6] for r in rooms) + MARGIN_Y) * CELL
    return rooms, doors, locks, (w, h), at


def mounts(at):
    """Gun mounts just off the hull, front pair first (top, bottom), then the back pair, then the nose."""
    xs = sorted({c[0] for c in at})
    out = []
    for frac in (0.68, 0.38):
        col = xs[min(len(xs) - 1, int(round((len(xs) - 1) * frac)))]
        ys = [c[1] for c in at if c[0] == col]
        cx = (col + 0.5) * CELL
        out += [(cx, min(ys) * CELL - PAD), (cx, (max(ys) + 1) * CELL + PAD)]
    right = max(c[0] for c in at)
    ys = [c[1] for c in at if c[0] == right]
    out.append(((right + 1) * CELL + PAD, (min(ys) + max(ys) + 1) / 2 * CELL))
    return out


def v2i(p):
    return f"Vector2i({p[0]}, {p[1]})"


def gd(sid, f):
    rooms, doors, locks, (w, h), at = build(sid, f)
    crew = "" if f.get("enemy") else ', "crew": true'
    rs = ",\n".join(f'\t\t\t{{"id": "{r[0]}", "label": "{r[1]}", "sys": "{r[2]}", "cells": Rect2i({r[3]}, {r[4]}, {r[5]}, {r[6]}){crew}}}'
                    for r in rooms)
    ds = ", ".join(f"[{v2i(a)}, {v2i(b)}]" for a, b in doors)
    ls = ", ".join(f"[{v2i(a)}, {v2i(b)}]" for a, b in locks)
    ms = ", ".join(f"Vector2({x:g}, {y:g})" for x, y in mounts(at))
    return (f'\t"{sid}": {{\n'
            f'\t\t"name": "{f["name"]}", "size": Vector2({w}, {h}), "frame_only": true,\n'
            f'\t\t"art": "res://art/ships/{sid}/hull.png", "interior": "res://art/ships/{sid}/interior.png", "art_scale": 2,\n'
            f'\t\t"mounts": [{ms}],\n'
            f'\t\t"rooms": [\n{rs},\n\t\t],\n'
            f'\t\t"doors": [{ds}],\n'
            f'\t\t"airlocks": [{ls}],\n'
            f'\t}},')


def blueprint(sid, f):
    rooms, doors, locks, (w, h), at = build(sid, f)
    k, pad = 2, 40
    words = textwrap.wrap(f'{f["name"]} ({sid}), {f["faction"]}: {f["look"]}', max(48, (w * k + pad * 2) // 6 - 4))
    im = Image.new("RGBA", (max(w * k + pad * 2, 560), h * k + pad * 2 + 16 + 12 * len(words)), (24, 28, 40, 255))
    d = ImageDraw.Draw(im)
    o = lambda p: (pad + p[0] * k, pad + p[1] * k)
    for gx in range(0, w + 1, CELL):
        d.line([o((gx, 0)), o((gx, h))], fill=(40, 46, 62))
    for gy in range(0, h + 1, CELL):
        d.line([o((0, gy)), o((w, gy))], fill=(40, 46, 62))
    for (_i, _l, _s, x, y, ww, hh) in rooms:           # the plain hull: the rooms, grown a little
        d.rectangle([o((x * CELL - PAD, y * CELL - PAD)), o(((x + ww) * CELL + PAD, (y + hh) * CELL + PAD))], fill=(58, 64, 84))
    for (rid, lab, sys_, x, y, ww, hh) in rooms:
        r = [o((x * CELL, y * CELL)), o(((x + ww) * CELL - 1, (y + hh) * CELL - 1))]
        d.rectangle(r, fill=(205, 196, 178) if sys_ else (232, 228, 216), outline=(30, 30, 40), width=2)
        d.text((r[0][0] + 4, r[0][1] + 3), lab, fill=(30, 26, 22))
        if sys_:
            d.text((r[0][0] + 4, r[0][1] + 15), sys_.upper(), fill=(120, 70, 40))
    for a, b in doors:
        if a[1] == b[1]:
            c = o((max(a[0], b[0]) * CELL, (a[1] + 0.5) * CELL))
            d.rectangle([c[0] - 3, c[1] - 12, c[0] + 3, c[1] + 12], fill=(230, 140, 40))
        else:
            c = o(((a[0] + 0.5) * CELL, max(a[1], b[1]) * CELL))
            d.rectangle([c[0] - 12, c[1] - 3, c[0] + 12, c[1] + 3], fill=(230, 140, 40))
    for a, b in locks:
        if a[1] == b[1]:
            c = o((max(a[0], b[0]) * CELL, (a[1] + 0.5) * CELL))
            d.rectangle([c[0] - 4, c[1] - 12, c[0] + 4, c[1] + 12], fill=(250, 220, 60), outline=(40, 40, 40))
        else:
            c = o(((a[0] + 0.5) * CELL, max(a[1], b[1]) * CELL))
            d.rectangle([c[0] - 12, c[1] - 4, c[0] + 12, c[1] + 4], fill=(250, 220, 60), outline=(40, 40, 40))
    for i, m in enumerate(mounts(at)):
        c = o(m)
        d.rectangle([c[0] - 5, c[1] - 5, c[0] + 5, c[1] + 5], outline=(255, 90, 90), width=2)
        d.text((c[0] + 8, c[1] - 6), f"gun {i + 1}", fill=(255, 140, 140))
    for i, line in enumerate(words):
        d.text((pad, h * k + pad + 12 + 12 * i), line, fill=(220, 224, 236))
    d.text((pad, 12), "rooms stay put; empty rooms pale; doors orange, airlocks yellow, gun mounts red; 48 px a cell, faces right",
           fill=(160, 168, 190))
    return im


def sheet(ims):
    cols = 2
    w = max(i.width for i in ims)
    rows = [ims[i:i + cols] for i in range(0, len(ims), cols)]
    hs = [max(i.height for i in r) for r in rows]
    out = Image.new("RGBA", (w * cols + 10 * (cols + 1), sum(hs) + 10 * (len(rows) + 1) + 24), (16, 18, 26, 255))
    ImageDraw.Draw(out).text((12, 8), "Echo Landing: ship frames - draw each hull around its rooms", fill=(230, 230, 240))
    y = 30
    for r, h in zip(rows, hs):
        for j, im in enumerate(r):
            out.paste(im, (10 + j * (w + 10), y))
        y += h + 10
    return out


def main():
    os.makedirs(OUT, exist_ok=True)
    ims = []
    print("# --- generated by tools/dev/ship_art/frames.py ---")
    for sid, f in FRAMES.items():
        print(gd(sid, f))
        im = blueprint(sid, f)
        im.save(os.path.join(OUT, f"{sid}.png"))
        ims.append(im)
    print("# --- end generated ---")
    sheet(ims).save(os.path.join(OUT, "all_frames.png"))


if __name__ == "__main__":
    main()
