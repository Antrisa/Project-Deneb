"""The catalogue for the ChatGPT handoff of all remaining art (5 Dec 2026), shared by all_handoff.py and
all_import.py. Zachary: "did that handoff include redoing things like walls floors, inventory items and crops?"
... "for all other art".

Every source picture in art/ that no other handoff covers becomes one target: what file ChatGPT returns, what
kind of picture it is, where it goes, its batch and its reference. Not here (their own handoffs): decorations,
ships and space, the Leviathan, portraits (seasonal ones too), character and player sprites. Not here because
the build makes them: the baked floor, wall and water maps, the _a/_b material variants (the import remakes them),
glows, and the store-front / dressing copies inside tiles.png.

Kinds:
  prop    one picture, fitted where the old one sits (same canvas, same box, bottom-centred), palette-snapped
  tile    a seamless texture filling its canvas (floors, wall faces, roofs, soil); _a/_b variants remade
  sheet   a grid of cells (cols x rows); ChatGPT draws the same grid, the import cuts it evenly
  icon    one 24 x 24 slot of items.png or perks.png
  atlas   one 24 x 48 slot of tiles.png
  scene   a full picture (skies, title, cutscene backdrops): resized to the canvas, smooth shading kept
  still   the first frame of an animated strip: parked in art/_stills/ for Claude to animate (the live strip stays)
"""
import os, re
from PIL import Image
import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
ART = os.environ.get("ALL_ART", os.path.join(ROOT, "art"))       # ALL_ART: try the import on a copy

PAL = {
    "ink": ["4a2a28", "5b332d", "6e4238"],
    "cream": ["6e6178", "9c8a8f", "c9b8a6", "e8d9bd", "fff3d6"],
    "teal": ["263a52", "2f5a6e", "3f7f88", "66a7a0", "9fd1bf"],
    "wood": ["3d2426", "6b3a2c", "9a5b36", "c9844a", "e8b46a"],
    "brass": ["5a3a22", "8f5f24", "c99231", "edc65a", "fff0a0"],
    "copper": ["4c2224", "8a3a2a", "c8602f", "ee8f3e", "ffc070"],
    "leaf": ["1f3a32", "2f6a3a", "4f9a3c", "8cc94a", "d2ea7a"],
    "soil": ["33242a", "5a3a33", "86593f", "b08158", "d8b07c"],
    "rock": ["2f2c3d", "4b4659", "6f6878", "9c94a0", "c9c1c4"],
    "berry": ["4a1c2e", "8a2a3a", "c94a4a", "ee7a62", "ffb39a"],
    "violet": ["2c1f4a", "4f3384", "7d55c0", "b085e6", "e0c6ff"],
    "glow": ["1f2f5a", "2f5cab", "4a9be0", "8fd3ff", "e6fbff"],
    "skin": ["6b3a3a", "a85f4f", "d9926e", "f2c29a", "ffe3c8"],
    "skin2": ["3a2026", "5e3430", "86503c", "a8704f", "c99470"],
}
PALETTE = np.array([[int(h[i:i + 2], 16) for i in (0, 2, 4)] for r in PAL.values() for h in r], dtype=np.int32)

BAKED = ("floor_", "walls_", "wallmap_", "watermask_", "subfloor", "paving", "geo_")
SKIP_DIRS = ("decor", "ships", "player", "rig", "guests", "boss", "summer", "winter", "later", "items", "sara", "_stills")
SKIP_TOP = ("npc_", "portrait", "player", "enemy_leviathan", "items.png", "perks.png", "tiles.png", "glow.png")
TILE_WORDS = re.compile(r"(^|_)(roof|wall|floor|material|carpet|plaza|grass|tile|deck|court|rubber|concrete|grate|hangar|lino|"
                        r"pad|plate|slate|moss|sand|forest|shingle|water|rock|stones|basin|glass|terminal|stone|dock|soil|"
                        r"gravel|turf|cobble|brick|boards|planks|tilled|ice|snow|mud|path)")
# The first round's test set (batch A) is done: since round 2 its pictures sit in their own batches.
TEST_ROUND1 = ["lunar/bench.png", "lunar/material_1.png", "lunar/hydroponics.png", "icon:items:iron_ore", "icon:items:moon_wheat_bread",
        "farm/crops/dust_carrot.png", "copper_ore.png", "tools/hoe_basic/east.png", "enemy_bug.png", "museum/captain_log.png",
        "concourse/front_bar.png", "lunar/bay_sky/sunrise.png", "lunar/anim/console.png", "atlas:10"]
TEST = []
# Folders of art/ this pack covers; any other folder (the residents' sprite folders) has its own handoff.
KNOWN_DIRS = ("lunar", "farm", "tools", "story", "museum", "concourse", "mess_hall", "fx", "ui", "prologue")
# items.png slots filled with the artist's own unused icons by tools/dev/perk_item_icons.py (10 Dec)
ARTIST_SLOTS = set(range(400, 414))
DONE_FILE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "done.txt")


def done_keys():
    """Pictures already redrawn (round 1: ChatGPT batches 01-18 and the story art pack), by key."""
    if not os.path.exists(DONE_FILE):
        return set()
    return {l.split("#")[0].strip() for l in open(DONE_FILE) if l.split("#")[0].strip()}


def hand_edited():
    p = os.path.join(ART, "hand_edited.txt")
    return {l.strip() for l in open(p) if l.strip() and not l.startswith("#")} if os.path.exists(p) else set()


def words(rel):
    """A plain-words name from a path: lunar/hotel/front_desk.png -> 'hotel front desk'."""
    parts = rel[:-4].split("/")
    folder = [p for p in parts[:-1] if p not in ("lunar", "art")]
    name = re.sub(r"_(n|s|e|w)$", lambda m: {"n": " (back)", "s": " (front)", "e": " (facing right)", "w": " (facing left)"}[m.group(1)], parts[-1])
    return " ".join(folder + [name.replace("_", " ")]).strip()


def _gd_items():
    src = open(os.path.join(ROOT, "scripts", "item_data.gd")).read()
    a, b = src.find("# --- DECOR (generated"), src.find("# --- END DECOR ---")
    if a >= 0: src = src[:a] + src[b:]
    out = {}
    for m in re.finditer(r'^\t"([a-z0-9_]+)": \{(.*?)\},?\s*$', src, re.M | re.S):
        body = m.group(2)
        ic = re.search(r'"icon": (\d+)', body); nm = re.search(r'"name": "([^"]+)"', body); ds = re.search(r'"desc": "([^"]*)"', body)
        if ic: out.setdefault(int(ic.group(1)), (m.group(1), nm.group(1) if nm else m.group(1), ds.group(1) if ds else ""))
    return out


def _gd_perks():
    src = open(os.path.join(ROOT, "scripts", "perk_data.gd")).read()
    out = {}
    for m in re.finditer(r'"([a-z0-9_]+)": \{"icon": (\d+), "name": "([^"]+)"(?:, "from": "([^"]+)")?', src):
        out.setdefault(int(m.group(2)), (m.group(1), m.group(3), m.group(4) or ""))
    return out


def targets():
    hand = hand_edited()
    done = done_keys()
    out = []

    def add(t):
        t.setdefault("snap", t["kind"] != "scene")
        t["hand"] = t.get("dest", "") in hand
        key = t.get("key", t.get("dest"))
        t["done"] = key in done
        t["batch"] = "A (test set: do these first)" if key in TEST else t["batch"]
        out.append(t)

    files = []
    for d, _, fs in os.walk(ART):
        for f in fs:
            if f.endswith(".png"):
                files.append(os.path.relpath(os.path.join(d, f), ART).replace(os.sep, "/"))
    have = set(files)
    for rel in sorted(files):
        top, name = rel.split("/")[0], os.path.basename(rel)
        if top in SKIP_DIRS or (top != rel and top not in KNOWN_DIRS) or (top == rel and name.startswith(SKIP_TOP)) or "leviathan" in rel:
            continue
        if name.endswith("_glow.png") or name.startswith(BAKED):
            continue
        base = re.sub(r"_(a|b)\.png$", ".png", rel)
        if base != rel and base in have:
            continue                                               # a material variant: remade from its base
        im = Image.open(os.path.join(ART, rel)); w, h = im.size
        t = dict(dest=rel, file=rel.replace("/", "__"), w=w, h=h, name=words(rel))
        if rel.startswith("lunar/warm/"):
            # Generated: build.py writes warm copies of lunar/material_0-7 (warm_shift.runtime_copies). A redraw goes
            # into the source, so the build and the baked floors pick it up (12 Dec, batch 24). Its key stays.
            t.update(dest="lunar/" + name, key=rel)
        if rel.startswith("lunar/anim/"):
            still = "lunar/" + name
            fw = Image.open(os.path.join(ART, still)).size[0] if still in have else h
            add(dict(t, kind="still", batch="O (animated: stills for Claude to animate)", frame_w=fw, w=fw,
                     name=words(still) + ", animated machine or fixture", key=rel))
            continue
        if rel.startswith("lunar/custodians/crystal_") and w == 320:
            add(dict(t, kind="still", batch="O (animated: stills for Claude to animate)", frame_w=40, w=40,
                     name="the " + name[8:-4].replace("_", " ") + " Custodian crystal, a living crystal being, on its pedestal"))
            continue
        if top == "prologue":
            if name in ("approach.png", "jump_streaks.png"):
                add(dict(t, kind="scene", batch="N (skies, title, cutscene pictures)"))
            elif name.startswith("rock_fg"):
                add(dict(t, kind="prop", batch="N (skies, title, cutscene pictures)", name="a foreground moon rock"))
            continue                                               # the prologue's effects strips stay code-made
        if top == "lunar" and ("bay_sky/" in rel or rel == "lunar/lounge_sky/clear.png"):
            add(dict(t, kind="scene", batch="N (skies, title, cutscene pictures)", name="the sky outside the station: " + words(rel)))
            continue
        if rel == "ui/title_art.png":
            add(dict(t, kind="scene", batch="N (skies, title, cutscene pictures)", name="the game's title picture, Echo Landing"))
            continue
        if rel.startswith("lunar/") and w == h and w in (48, 96) and (TILE_WORDS.search(name[:-4]) or rel[:-4] + "_a.png" in have):
            add(dict(t, kind="tile", batch="B (floors, walls and roofs)"))
            continue
        if top == "farm":
            if rel.startswith("farm/crops/"):
                fw = 24 if h == 48 else 48
                add(dict(t, kind="sheet", cols=max(1, w // fw), rows=1, batch="I (crops and farm)",
                         name="the growth stages of " + name[:-4].replace("_", " ") + ", seedling to ready to harvest, left to right"))
            elif name in ("tilled.png", "tilled_wet.png", "field_border.png"):
                add(dict(t, kind="tile", batch="I (crops and farm)", name={"tilled.png": "tilled soil", "tilled_wet.png": "watered tilled soil",
                                                                          "field_border.png": "the edge of a field"}[name]))
            elif name == "field.png":
                add(dict(t, kind="sheet", cols=3, rows=1, batch="I (crops and farm)", name="field soil pieces"))
            else:
                add(dict(t, kind="prop", batch="I (crops and farm)"))
            continue
        if top == "tools":
            tool, d = rel.split("/")[1], name[:-4]
            add(dict(t, kind="prop", batch="J (tools and weapons)", name="the %s held in the player's hand, swung %s" % (tool.replace("_", " "),
                     {"east": "to the right", "west": "to the left", "north": "away (up)", "south": "toward you (down)"}[d])))
            continue
        if top == rel:                                             # files at the top of art/
            if name.startswith("enemy_"):
                add(dict(t, kind="sheet", cols=4, rows=5, batch="L (creatures and story figures)", name="a cave creature: " + name[6:-4].replace("_", " ")))
            elif w == 48 and h == 24 and name not in ("slash.png",):
                add(dict(t, kind="sheet", cols=2, rows=1, batch="K (rocks, ores and effects)",
                         name=name[:-4].replace("_", " ") + " rock in a mine wall: whole, then cracked"))
            elif name.startswith("boulder_"):
                add(dict(t, kind="prop", batch="K (rocks, ores and effects)", name="a big boulder, " + name[8:-4] + " cavern"))
            elif name.startswith("fx_"):
                add(dict(t, kind="sheet", cols=4, rows=1, batch="K (rocks, ores and effects)", name="a looping effect: " + name[3:-4]))
            elif name == "slash.png":
                add(dict(t, kind="sheet", cols=2, rows=1, batch="J (tools and weapons)", name="a weapon slash arc"))
            elif name.startswith("weapon_"):
                add(dict(t, kind="prop", batch="J (tools and weapons)", name="a " + name[7:-4] + ", held"))
            elif name == "dressing.png":
                add(dict(t, kind="sheet", cols=24, rows=1, batch="C (map tiles, store fronts, set dressing)", name="24 pieces of station set dressing in a row"))
            elif name.startswith("porch_"):
                add(dict(t, kind="sheet", cols=4, rows=1, batch="C (map tiles, store fronts, set dressing)", name="four pieces that stand outside the %s shop" % name[6:-4]))
            elif name == "hearts.png":
                add(dict(t, kind="sheet", cols=2, rows=1, batch="M (UI)", name="a friendship heart, full then empty"))
            elif name.startswith("ui_") or name == "station_map.png":
                add(dict(t, kind="prop", batch="M (UI)", name="a datapad UI piece: " + name[:-4].replace("_", " ")))
            else:
                add(dict(t, kind="prop", batch="K (rocks, ores and effects)"))
            continue
        if top == "story":
            if w >= 320:
                add(dict(t, kind="scene", batch="N (skies, title, cutscene pictures)",
                         name="a cutscene board seen from the Observation Lounge: the young Starborn, a living space storm of green "
                              "cloud, beside the stars and a distant galaxy, " + ("raging, lit by forks of lightning" if "wild" in name
                                                                                   else "calm now, its lightning faint, the clouds settling")))
                continue
            if name.endswith("_march.png"):
                add(dict(t, kind="sheet", cols=4, rows=1, batch="L (creatures and story figures)", name=name[:-11].replace("_", " ") + " walking, 4 frames"))
            else:
                add(dict(t, kind="prop", batch="L (creatures and story figures)"))
            continue
        if top == "museum":
            add(dict(t, kind="prop", batch="F (store fronts, rooms, museum)", name="a museum relic: " + name[:-4].replace("_", " ")))
            continue
        if top in ("concourse", "mess_hall"):
            add(dict(t, kind="prop", batch="F (store fronts, rooms, museum)"))
            continue
        if top == "fx":
            add(dict(t, kind="prop", batch="J (tools and weapons)"))
            continue
        if top == "ui":
            add(dict(t, kind="prop", batch="M (UI)"))
            continue
        if top == "lunar":
            sub = rel.split("/")[1] if rel.count("/") > 1 else ""
            if rel.startswith("lunar/") and "anim/" + name in {x[6:] for x in have if x.startswith("lunar/anim/")} and rel.count("/") == 1:
                continue                                           # an animated prop: its strip is the picture (batch O)
            batch = "E (props in the areas)" if sub else ("D1 (station props, a-l)" if name[0] <= "l" else "D2 (station props, m-z)")
            # The promenade's floor materials (bake_floor.PROMENADE_MATERIALS) are textures, not props. Found 12 Dec when
            # batch 22's new fountain_walk_plate showed as patches on the old walk. They keep their batch numbers (68-69).
            kind = "tile" if rel.startswith("lunar/promenade/") and (w, h) == (48, 48) else "prop"
            add(dict(t, kind=kind, batch=batch))
            continue
        add(dict(t, kind="prop", batch="K (rocks, ores and effects)"))
    # item and perk icons, and the map atlas
    items_img = Image.open(os.path.join(ART, "items.png"))
    for idx, (iid, nm, ds) in sorted(_gd_items().items()):
        if idx < items_img.width // 24:
            g = "G1 (item icons)" if idx < 80 else "G2 (item icons)" if idx < 160 else "G3 (item icons)"
            t = dict(kind="icon", atlas="items.png", slot=idx, key="icon:items:" + iid, file="icon__" + iid + ".png", dest="items/" + iid + ".png",
                     w=24, h=24, name="%s (%s)" % (nm, ds) if ds else nm, batch=g)
            add(t)
            t["hand"] = t["hand"] or idx in ARTIST_SLOTS
    for idx, (pid, nm, ds) in sorted(_gd_perks().items()):
        add(dict(kind="icon", atlas="perks.png", slot=idx, key="icon:perks:" + pid, file="perk__" + pid + ".png", dest="perks/" + pid,
                 w=24, h=24, name="the perk '%s'%s: the object the resident hands you or uses for it" % (nm, " from " + ds if ds else ""), batch="H (perk icons)"))
    tiles = Image.open(os.path.join(ART, "tiles.png")).convert("RGBA")
    for idx in range(tiles.width // 24):
        if 113 <= idx <= 176:
            continue                                               # copies of dressing.png and the porch files
        cell = tiles.crop((idx * 24, 0, idx * 24 + 24, 48))
        if cell.getbbox() is None:
            continue
        add(dict(kind="atlas", atlas="tiles.png", slot=idx, key="atlas:%d" % idx, file="tile__%03d.png" % idx, dest="tiles/%d" % idx,
                 w=24, h=48, name="map tile %d (match the reference)" % idx, batch="C (map tiles, store fronts, set dressing)"))
    order = sorted({t["batch"] for t in out})
    out.sort(key=lambda t: (order.index(t["batch"]), t.get("hand", False), t["file"]))
    return out


# ---------------------------------------------------------------- pictures
def reference(t):
    """What ChatGPT should match: the current picture (or frame, slot, cell grid), RGBA."""
    if t["kind"] == "icon":
        return Image.open(os.path.join(ART, t["atlas"])).convert("RGBA").crop((t["slot"] * 24, 0, t["slot"] * 24 + 24, 24))
    if t["kind"] == "atlas":
        return Image.open(os.path.join(ART, "tiles.png")).convert("RGBA").crop((t["slot"] * 24, 0, t["slot"] * 24 + 24, 48))
    im = Image.open(os.path.join(ART, t["dest"])).convert("RGBA")
    if t["kind"] == "still":
        return im.crop((0, 0, t["frame_w"], im.height))
    return im


def snap(im):
    a = np.array(im.convert("RGBA")).astype(np.int32)
    rgb = a[:, :, :3].reshape(-1, 1, 3)
    d = (((rgb - PALETTE[None, :, :]) ** 2) * np.array([3, 4, 2])).sum(axis=2)
    a[:, :, :3] = PALETTE[d.argmin(axis=1)].reshape(a.shape[0], a.shape[1], 3)
    a[:, :, 3] = np.where(a[:, :, 3] >= 128, 255, 0)
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def unmagenta(im):
    a = np.array(im.convert("RGBA")).astype(np.int32)
    r, g, b = a[:, :, 0], a[:, :, 1], a[:, :, 2]
    a[(r > 180) & (b > 180) & (g < 110) & (abs(r - b) < 80), 3] = 0
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def fit(src, size, box, do_snap=True):
    """Shrink a cut-out picture into box (x0, y0, x1, y1) of a canvas of size: shape kept, bottom-centred."""
    bb = src.getbbox()
    if bb: src = src.crop(bb)
    bw, bh = max(1, box[2] - box[0]), max(1, box[3] - box[1])
    k = min(bw / src.width, bh / src.height)
    small = src.resize((max(1, round(src.width * k)), max(1, round(src.height * k))), Image.BOX)
    out = Image.new("RGBA", size, (0, 0, 0, 0))
    out.alpha_composite(small, (box[0] + (bw - small.width) // 2, box[3] - small.height))
    return snap(out) if do_snap else out
