"""Room frames for the ships that have no art yet (2 Dec 2026).

    python3 tools/dev/ship_art/frames.py [out_dir]

Zachary, 2 Dec: "at least 8 ships to unlock and use as total, we can design art later just make the frame and we
can design around that. Maybe a final mystery ship unlock is a refitted custodian ship with some exotic alien tech
weapons". The ships unlocked by Eshu's capture contracts reuse the culture hulls (their art and rooms already exist);
the quest ships and the Custodian guardian below are new, so they're only frames: rooms, doors, airlocks and gun
mounts on the 24-px cell grid. The game draws them as a plain outline with their rooms until art comes.

This file is where the frames are designed. It checks each one (no overlapping rooms, every door joins two cells
next to each other, every room reachable from the cockpit, every airlock on an outside wall), prints the GDScript
for scripts/ship_data.gd (FRAME_SHIPS and the "glass_warden" enemy; paste it over the old block), and draws a
blueprint for each ship at art resolution (48 px a cell, as the hull art is drawn) into out_dir (default
docs/ship_frames/), for whoever draws the art. Draw the hull around the rooms: the rooms must stay where they are.
"""
import os, sys
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "docs", "ship_frames")
CELL = 24

# room: (id, label, system, x, y, w, h). The cockpit's id is "cockpit" on your ships (ship_battle.gd puts you there).
FRAMES = {
    # Zaa'sh: Kesh'ra's duelling skiff, taken by a cheat and won back (quest "fallen_duelist"). Long and lean.
    "duelist_fang": {
        "name": "Duelist's Fang", "faction": "Zaa'sh",
        "look": "a long, lean duelling skiff: ribbed bone-white hull, bronze blade fins, a shrine mast with bells, a needle nose",
        "rooms": [("engines", "Engines", "engines", 1, 1, 1, 2), ("life", "Oxygen", "life", 2, 1, 1, 1),
                  ("shields", "Shields", "shields", 2, 2, 1, 1), ("crew", "Shrine", "", 3, 1, 2, 1),
                  ("weapons", "Weapons", "weapons", 3, 2, 2, 1), ("cockpit", "Cockpit", "pilot", 5, 1, 2, 2)],
        "doors": [((1, 1), (2, 1)), ((1, 2), (2, 2)), ((2, 1), (3, 1)), ((2, 2), (3, 2)), ((3, 1), (3, 2)),
                  ((4, 1), (5, 1)), ((4, 2), (5, 2))],
        "airlocks": [((2, 1), (2, 0)), ((3, 2), (3, 3))],
        "nose": 30,
    },
    # Collective: the refugees' ark (quest "convoy_home"). Big, slow, a commons down the middle, a medbay.
    "hearthbarge": {
        "name": "Hearthbarge", "faction": "Collective",
        "look": "a slow, wide refugee ark: green-grey bolted modules, patched plating, washing lines and lamps, a blunt bow",
        "rooms": [("engines", "Engines", "engines", 1, 1, 1, 3), ("life", "Oxygen", "life", 2, 1, 1, 1),
                  ("commons", "Commons", "", 2, 2, 5, 1), ("shields", "Shields", "shields", 2, 3, 1, 1),
                  ("medbay", "Medbay", "medbay", 3, 1, 2, 1), ("hold", "Hold", "", 3, 3, 2, 1),
                  ("weapons", "Weapons", "weapons", 5, 1, 2, 1), ("crew", "Bunks", "", 5, 3, 2, 1),
                  ("cockpit", "Bridge", "pilot", 7, 2, 2, 1)],
        "doors": [((1, 2), (2, 2)), ((2, 2), (2, 1)), ((2, 2), (2, 3)), ((3, 2), (3, 1)), ((3, 2), (3, 3)),
                  ((5, 2), (5, 1)), ((5, 2), (5, 3)), ((6, 2), (7, 2))],
        "airlocks": [((2, 1), (2, 0)), ((4, 3), (4, 4))],
        "nose": 12,
    },
    # Terran: a decommissioned boarding cutter from a yard the Admiralty forgot (quest "boarding_yard").
    "yard_breacher": {
        "name": "Yard Breacher", "faction": "Terran",
        "look": "a stubby Terran boarding cutter: white and orange, armoured prow with a docking clamp, two boarding-pod tubes on top",
        "rooms": [("engines", "Engines", "engines", 1, 1, 1, 2), ("shields", "Shields", "shields", 2, 1, 1, 1),
                  ("life", "Oxygen", "life", 2, 2, 1, 1), ("pods", "Boarding pods", "pods", 3, 1, 1, 1),
                  ("crew", "Crew", "", 3, 2, 1, 1), ("weapons", "Weapons", "weapons", 4, 1, 1, 1),
                  ("medbay", "Medbay", "medbay", 4, 2, 1, 1), ("cockpit", "Cockpit", "pilot", 5, 1, 2, 2)],
        "doors": [((1, 1), (2, 1)), ((1, 2), (2, 2)), ((2, 1), (2, 2)), ((2, 1), (3, 1)), ((2, 2), (3, 2)),
                  ((3, 1), (3, 2)), ((3, 1), (4, 1)), ((3, 2), (4, 2)), ((4, 1), (5, 1)), ((4, 2), (5, 2))],
        "airlocks": [((3, 1), (3, 0)), ((3, 2), (3, 3))],
        "nose": 18,
    },
    # Ervani: the missing courier's long-range scout (quest "missing_courier"). Small and very fast.
    "long_wren": {
        "name": "Long Wren", "faction": "Ervani",
        "look": "a small, very fast Ervani scout: sleek warm tan and red, long swept fins, a big engine for its size",
        "rooms": [("engines", "Engines", "engines", 1, 1, 1, 2), ("life", "Oxygen", "life", 2, 1, 1, 1),
                  ("shields", "Shields", "shields", 2, 2, 1, 1), ("weapons", "Weapons", "weapons", 3, 1, 1, 1),
                  ("crew", "Crew", "", 3, 2, 1, 1), ("cockpit", "Cockpit", "pilot", 4, 1, 2, 2)],
        "doors": [((1, 1), (2, 1)), ((1, 2), (2, 2)), ((2, 1), (3, 1)), ((2, 2), (3, 2)), ((3, 1), (3, 2)),
                  ((3, 1), (4, 1)), ((3, 2), (4, 2))],
        "airlocks": [((2, 1), (2, 0))],
        "nose": 30,
    },
    # The mystery ship: a Custodian seed-keel, asleep in the neutral zone for longer than the zone has had a name,
    # refitted by the Forgemaster of Keels (quest "silver_hum"). Grown rather than built.
    "seedship_hymn": {
        "name": "Seedship Hymn", "faction": "Custodian",
        "look": "a Precursor seed-keel, grown not built: pale silver-glass shell like a seed pod, ribs of light, "
                "crystal vanes in the Custodians' colours, no straight lines, a soft inner glow; refitted with a "
                "few Terran parts bolted on where the Forgemaster had to",
        "rooms": [("engines", "Wake-sail", "engines", 1, 1, 1, 3), ("life", "Breath", "life", 2, 1, 1, 1),
                  ("crew", "Heart", "", 2, 2, 2, 1), ("shields", "Ward", "shields", 2, 3, 1, 1),
                  ("medbay", "Mending", "medbay", 3, 1, 1, 1), ("vault", "Seed vault", "", 3, 3, 1, 1),
                  ("weapons", "Choir", "weapons", 4, 1, 2, 1), ("spine", "Spine", "", 4, 2, 2, 1),
                  ("lens", "Lens", "", 4, 3, 2, 1), ("cockpit", "Crown", "pilot", 6, 1, 2, 3)],
        "doors": [((1, 1), (2, 1)), ((1, 2), (2, 2)), ((1, 3), (2, 3)), ((2, 1), (2, 2)), ((2, 2), (2, 3)),
                  ((3, 2), (3, 1)), ((3, 2), (3, 3)), ((3, 2), (4, 2)), ((4, 2), (4, 1)), ((4, 2), (4, 3)),
                  ((5, 2), (6, 2))],
        "airlocks": [((4, 1), (4, 0)), ((4, 3), (4, 4))],
        "nose": 20,
    },
    # Enemy: the keel's guardian, a Custodian construct that still keeps watch (quest "silver_hum", step 2).
    "glass_warden": {
        "name": "Glass warden", "faction": "Custodian", "enemy": True,
        "look": "a guardian construct, not a crewed ship: a cage of silver-glass ribs around a bright core, slow and patient",
        "rooms": [("engines", "Drift", "engines", 1, 1, 1, 2), ("shields", "Ward", "shields", 2, 1, 1, 1),
                  ("life", "Breath", "life", 2, 2, 1, 1), ("weapons", "Choir", "weapons", 3, 1, 1, 2),
                  ("pilot", "Core", "pilot", 4, 1, 1, 2)],
        "doors": [((1, 1), (2, 1)), ((1, 2), (2, 2)), ((2, 1), (2, 2)), ((2, 1), (3, 1)), ((2, 2), (3, 2)),
                  ((3, 1), (4, 1))],
        "airlocks": [],
        "nose": 16,
    },
}


def rooms_cells(f):
    cells = {}
    for (rid, _l, _s, x, y, w, h) in f["rooms"]:
        for cx in range(x, x + w):
            for cy in range(y, y + h):
                assert (cx, cy) not in cells, f"{rid} overlaps {cells.get((cx, cy))} at {(cx, cy)}"
                cells[(cx, cy)] = rid
    return cells


def check(sid, f):
    cells = rooms_cells(f)
    graph = {r[0]: set() for r in f["rooms"]}
    for a, b in f["doors"]:
        assert abs(a[0] - b[0]) + abs(a[1] - b[1]) == 1, f"{sid}: door {a}-{b} not between neighbours"
        ra, rb = cells.get(a), cells.get(b)
        assert ra and rb and ra != rb, f"{sid}: door {a}-{b} must join two different rooms ({ra}, {rb})"
        graph[ra].add(rb)
        graph[rb].add(ra)
    for a, b in f["airlocks"]:
        assert abs(a[0] - b[0]) + abs(a[1] - b[1]) == 1, f"{sid}: airlock {a}-{b} not between neighbours"
        assert cells.get(a) and not cells.get(b), f"{sid}: airlock {a}-{b} must go from a room to space"
    start = "pilot" if f.get("enemy") else "cockpit"
    seen, todo = {start}, [start]
    while todo:
        for n in graph[todo.pop()]:
            if n not in seen:
                seen.add(n)
                todo.append(n)
    assert seen == set(graph), f"{sid}: can't reach {set(graph) - seen} from the {start}"


def extent(f):
    mx = max(x + w for (_i, _l, _s, x, y, w, h) in f["rooms"])
    my = max(y + h for (_i, _l, _s, x, y, w, h) in f["rooms"])
    return mx, my


def size_of(f):
    mx, my = extent(f)
    return ((mx + 1) * CELL + max(0, f["nose"] - CELL // 2), (my + 1) * CELL)


def shape(f):
    """The outline drawn until art comes (picture pixels): a hull round the rooms, pointed toward the nose."""
    mx, my = extent(f)
    l, t, r, b = CELL - 10, CELL - 8, mx * CELL + 4, my * CELL + 8
    mid = (t + b) / 2
    n = f["nose"]
    return [(l + 8, t), (r - 6, t), (r + n, mid), (r - 6, b), (l + 8, b), (l, b - 8), (l, t + 8)]


def mounts(f):
    """Gun mounts just outside the hull's top and bottom edges: front pair, back pair, then the nose."""
    mx, my = extent(f)
    t, b = CELL - 8, my * CELL + 8
    front = round(mx * CELL * 0.68)
    back = round(mx * CELL * 0.4)
    return [(front, t), (front, b), (back, t), (back, b), (mx * CELL + f["nose"] - 6, (t + b) / 2)]


def v2i(p):
    return f"Vector2i({p[0]}, {p[1]})"


def gd(sid, f):
    w, h = size_of(f)
    rooms = ",\n".join(
        f'\t\t{{"id": "{rid}", "label": "{lab}", "sys": "{sys_}", "cells": Rect2i({x}, {y}, {ww}, {hh}){", " + chr(34) + "crew" + chr(34) + ": true" if not f.get("enemy") else ""}}}'
        for (rid, lab, sys_, x, y, ww, hh) in f["rooms"])
    doors = ", ".join(f"[{v2i(a)}, {v2i(b)}]" for a, b in f["doors"])
    locks = ", ".join(f"[{v2i(a)}, {v2i(b)}]" for a, b in f["airlocks"])
    shp = ", ".join(f"Vector2({x:g}, {y:g})" for x, y in shape(f))
    mts = ", ".join(f"Vector2({x:g}, {y:g})" for x, y in mounts(f))
    return (f'\t"{sid}": {{\n'
            f'\t\t"name": "{f["name"]}", "size": Vector2({w}, {h}), "frame_only": true,\n'
            f'\t\t"art": "res://art/ships/{sid}/hull.png", "interior": "res://art/ships/{sid}/interior.png", "art_scale": 2,\n'
            f'\t\t"shape": [{shp}],\n'
            f'\t\t"mounts": [{mts}],\n'
            f'\t\t"rooms": [\n{rooms},\n\t\t],\n'
            f'\t\t"doors": [{doors}],\n'
            f'\t\t"airlocks": [{locks}],\n'
            f'\t}},')


def blueprint(sid, f):
    k = 2                                     # art pixels per picture pixel (48 per cell)
    w, h = size_of(f)
    pad = 40
    import textwrap
    words = textwrap.wrap(f'{f["name"]} ({sid}), {f["faction"]}: {f["look"]}', max(40, (w * k + pad * 2) // 6 - 4))
    im = Image.new("RGBA", (max(w * k + pad * 2, 520), h * k + pad * 2 + 16 + 12 * len(words)), (24, 28, 40, 255))
    d = ImageDraw.Draw(im)
    o = lambda p: (pad + p[0] * k, pad + p[1] * k)
    for gx in range(0, w + 1, CELL):
        d.line([o((gx, 0)), o((gx, h))], fill=(40, 46, 62))
    for gy in range(0, h + 1, CELL):
        d.line([o((0, gy)), o((w, gy))], fill=(40, 46, 62))
    d.polygon([o(p) for p in shape(f)], outline=(150, 160, 190), fill=(52, 58, 76))
    for (rid, lab, sys_, x, y, ww, hh) in f["rooms"]:
        r = [o((x * CELL, y * CELL)), o(((x + ww) * CELL - 1, (y + hh) * CELL - 1))]
        d.rectangle(r, fill=(205, 196, 178) if sys_ else (232, 228, 216), outline=(30, 30, 40), width=2)
        d.text((r[0][0] + 5, r[0][1] + 4), lab, fill=(30, 26, 22))
        if sys_:
            d.text((r[0][0] + 5, r[0][1] + 16), sys_.upper(), fill=(120, 70, 40))
    for a, b in f["doors"]:
        if a[1] == b[1]:
            x = max(a[0], b[0]) * CELL
            c = o((x, (a[1] + 0.5) * CELL))
            d.rectangle([c[0] - 3, c[1] - 12, c[0] + 3, c[1] + 12], fill=(230, 140, 40))
        else:
            y = max(a[1], b[1]) * CELL
            c = o(((a[0] + 0.5) * CELL, y))
            d.rectangle([c[0] - 12, c[1] - 3, c[0] + 12, c[1] + 3], fill=(230, 140, 40))
    for a, b in f["airlocks"]:
        if a[1] == b[1]:
            c = o((max(a[0], b[0]) * CELL, (a[1] + 0.5) * CELL))
            d.rectangle([c[0] - 4, c[1] - 12, c[0] + 4, c[1] + 12], fill=(250, 220, 60), outline=(40, 40, 40))
        else:
            c = o(((a[0] + 0.5) * CELL, max(a[1], b[1]) * CELL))
            d.rectangle([c[0] - 12, c[1] - 4, c[0] + 12, c[1] + 4], fill=(250, 220, 60), outline=(40, 40, 40))
    for i, m in enumerate(mounts(f)):
        c = o(m)
        d.rectangle([c[0] - 5, c[1] - 5, c[0] + 5, c[1] + 5], outline=(255, 90, 90), width=2)
        d.text((c[0] + 8, c[1] - 6), f"gun {i + 1}", fill=(255, 140, 140))
    for i, line in enumerate(words):
        d.text((pad, h * k + pad + 12 + 12 * i), line, fill=(220, 224, 236))
    d.text((pad, 12), "rooms (stay put), doors orange, airlocks yellow, gun mounts red; 48 px a cell, faces right", fill=(160, 168, 190))
    return im


def main():
    os.makedirs(OUT, exist_ok=True)
    print("# --- generated by tools/dev/ship_art/frames.py ---")
    for sid, f in FRAMES.items():
        check(sid, f)
        print(gd(sid, f))
        blueprint(sid, f).save(os.path.join(OUT, f"{sid}.png"))
    print("# --- end generated ---")


if __name__ == "__main__":
    main()
