"""Puts the decorations (art/decor/manifest.json) into the game (30 Nov 2026).

    python3 tools/dev/decor/decor_godot.py

- art/items.png: one 24 x 24 icon per piece, added on the end (the start index is kept in
  tools/dev/decor/icons.json, so running again replaces them rather than adding more).
- scripts/decor_data.gd: PLACEABLE specs for main.gd (art, footprint, facings, flags).
- scripts/item_data.gd: the pieces as items (between the DECOR markers), "use": "build".
Run it again whenever decor_art.py changes the set.
"""
import json, os, re, sys
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
ART = os.path.join(ROOT, "art", "decor")
man = json.load(open(os.path.join(ART, "manifest.json")))

# ---------------------------------------------------------------- descriptions (Claude's drafts, 30 Nov)
DESC = {
    "deck_plating": "Riveted floor plates from the station's old stores. Lay a path anywhere; people walk over it.",
    "grated_deck": "Open grating over the service ducts. Clanks nicely underfoot.",
    "regolith_pavers": "Moon dust pressed into warm slabs. The plainest, kindest path.",
    "crater_cobbles": "Rounded crater stones, set by hand.",
    "brick_path": "Terracotta bricks, a little uneven, the way old paths are.",
    "basketweave_brick": "Bricks laid in pairs, crossing over and under.",
    "parquet": "Small blocks of wood in a woven pattern.",
    "duskwood_boards": "Dark Everlight boards with a violet grain.",
    "moss_tiles": "Stone tiles with moss growing in the joins.",
    "glow_strip_path": "A path with a light strip that pulses toward wherever you're going.",
    "marble": "Pale stone with soft veins. Fancy.",
    "checker_tile": "Cream and teal tiles, like the old mess hall floor.",
    "diamond_tile": "Cream tiles with brass diamonds where four corners meet.",
    "gravel_bed": "Loose crushed rock. Crunchy.",
    "guard_rail": "A steel rail with teal trim. Set several in a row and they join.",
    "glass_panel": "Clear panels in steel posts, for a view and a wall at once.",
    "steel_fence": "Spiked steel railings.",
    "duskwood_fence": "Rails of Everlight duskwood on square posts.",
    "low_planter_wall": "A knee-high planter with a hedge on top. Joins up in a row.",
    "hedge": "A thick, clipped hedge. Joins up in a row.",
    "hazard_barrier": "Yellow and black stripes. Keeps people out of trouble, mostly.",
    "steel_gate": "A gate for a steel fence. Right-click to open or shut it.",
    "duskwood_gate": "A gate for a duskwood fence. Right-click to open or shut it.",
    "floor_lamp": "A brass lamp with a pleated shade. Warm at night.",
    "lumen_post": "A tall cream post with a light on top, like the promenade's.",
    "glow_lantern": "A steel lantern with a warm glow behind glass.",
    "everlight_firefly_jar": "Everlight fireflies on a bed of moss, under a cork. They don't seem to mind.",
    "wall_lamp": "A small shaded lamp on a bracket. Hangs on a wall.",
    "string_lights": "A string of coloured bulbs that twinkle. Hangs on a wall.",
    "hazard_beacon": "A blinking orange beacon on a striped base.",
    "quartz_crystal_lamp": "Cavern quartz on a wooden base, lit from inside.",
    "glow_moss_sconce": "A shelf of glowing moss. Hangs on a wall.",
    "desk_lamp": "A brass lamp with a bendy arm and a teal shade.",
    "moogli_paper_lantern": "A square paper lantern on a pole, Moogli-made.",
    "neon_sign": "A neon rocket and a flicker of zigzags. Hangs on a wall.",
    "park_bench": "Wooden slats on cast teal ends. Turn it with T before setting it down.",
    "duskwood_bench": "A duskwood bench with a violet cushioned seat.",
    "picnic_bench": "A plain wooden bench without a back.",
    "patio_chair": "A padded teal chair on a steel frame. Turn it with T.",
    "bistro_chair": "A little brass chair with a red seat. Turn it with T.",
    "stool": "A round-topped copper stool.",
    "crate_seat": "A crate with a cushion on it. Good enough.",
    "floor_cushion": "A big tufted cushion for the floor.",
    "deck_lounger": "A reclining lounger. Turn it with T to lay it sideways.",
    "patio_table": "A cream table on a single steel pedestal.",
    "bistro_table": "A small round-topped table on a brass stand.",
    "picnic_table": "A long wooden table for sharing.",
    "coffee_table": "A low wooden table, with a teapot and a book.",
    "work_table": "A heavy bench with a vice and a wrench left on it.",
    "potted_fern": "A fern in a clay pot.",
    "potted_sunflower": "One very tall sunflower.",
    "glow_moss_pot": "A mound of glowing moss in a steel pot.",
    "dwarf_star_apple_tub": "A little Star-apple tree in a tub, fruit and all.",
    "sun_lily_planter": "A long planter of Sun-lilies.",
    "ember_aster_planter": "A long planter of red and orange asters.",
    "herb_trough": "Sage, mint and basil in a steel trough.",
    "hanging_basket": "Trailing greenery in a basket. Hangs on a wall.",
    "moon_cactus_pot": "A small cactus with one pink flower.",
    "duskwood_bonsai": "A tiny duskwood tree, violet leaves and all.",
    "vine_trellis": "A lattice with flowering vines.",
    "flower_box": "A window box of mixed flowers. Hangs on a wall.",
    "hydro_tower": "A hydroponic tower, dripping quietly.",
    "tree_in_tub": "A leafy tree in a wooden tub.",
    "lumen_fungus": "A giant glowing mushroom from Nightfall Forest.",
    "crystal_spire": "A tall cluster of cavern crystal. It hums, a little.",
    "duskwood_tree": "A full-grown duskwood tree. It needs room.",
    "geode_cluster": "A split geode, crystals inside.",
    "meteorite_chunk": "A lump of space rock with metal running through it.",
    "kelp_column": "A tall water tank with kelp swaying in it.",
    "custodian_sovereign": "A crystal likeness of the Sovereign of Hydro-Flora. One of a kind.",
    "custodian_chancellor": "A crystal likeness of the Chancellor of Hearths. One of a kind.",
    "custodian_forgemaster": "A crystal likeness of the Forgemaster of Keels. One of a kind.",
    "custodian_harbinger": "A crystal likeness of the Harbinger. One of a kind.",
    "custodian_shepherd": "A crystal likeness of the Shepherd of Storms. One of a kind.",
    "custodian_warden": "A crystal likeness of the Warden. One of a kind.",
    "ship_model": "A little Terran fighter on a stand.",
    "relic_case": "A glass case for showing off a find.",
    "trophy_plinth": "A Leviathan scale on a stone plinth. One of a kind.",
    "spear_rack": "Three spears on a rack, Zaa'sh-style.",
    "armour_stand": "A padded vest and hard hat on a stand.",
    "fountain_kit": "A small fountain with a basin. It needs a 2 x 2 space.",
    "water_wall": "A sheet of falling water. Hangs on a wall.",
    "floor_aquarium": "A fish tank on a cabinet.",
    "glow_moss_terrarium": "A glass box of glowing moss.",
    "holo_projector": "Projects slowly turning shapes.",
    "chime_mobile": "Brass chimes on a stand, stirred by the air scrubbers.",
    "arcade_cabinet": "An old arcade game. It still plays its demo.",
    "jukebox": "A wooden jukebox with lights that chase.",
    "crate_stack": "Two crates, one on the other.",
    "barrel": "A teal steel drum.",
    "tool_rack": "A board of tools.",
    "notice_board": "A cork board with notes pinned on it.",
    "rug": "A woven rug. People walk over it; furniture can stand on it.",
    "banner": "A teal banner on a brass rod. Hangs on a wall.",
    "poster": "A framed poster. Hangs on a wall.",
    "recycling_bin": "A teal bin with the recycling mark.",
    "landing_day_moon_banner": "The moon banner from Landing Day.",
    "refugee_night_lantern": "A lantern from Refugee Night, with a red ribbon.",
}

# ---------------------------------------------------------------- icons
items_path = os.path.join(ROOT, "art", "items.png")
state_path = os.path.join(os.path.dirname(__file__), "icons.json")
items = Image.open(items_path).convert("RGBA")
cell = items.height
have = items.width // cell
state = json.load(open(state_path)) if os.path.exists(state_path) else {}
start = int(state.get("start", have))
if state and have == start + int(state.get("count", 0)):
    items = items.crop((0, 0, start * cell, cell))       # our earlier icons: replace them
elif state:
    start = have                                          # someone added icons after ours: go on the end
ids = [m["id"] for m in man]
strip = Image.new("RGBA", ((start + len(ids)) * cell, cell), (0, 0, 0, 0))
strip.paste(items, (0, 0))

def icon_for(m):
    im = Image.open(os.path.join(ART, m["files"][0])).convert("RGBA")
    if m.get("fence"):                       # a fence's icon is a joined piece, so it reads as a fence
        im = Image.open(os.path.join(ART, m["id"] + "_strip.png")).convert("RGBA").crop((72, 0, 96, 48))
    bb = im.getbbox()
    im = im.crop(bb) if bb else im
    if m.get("floor"):
        t = Image.new("RGBA", (24, 24)); t.paste(im.crop((0, 0, 24, 24)), (0, 0)); im = t
    box = 22
    if im.width > box or im.height > box:
        k = max(im.width, im.height) / box
        im = im.resize((max(1, round(im.width / k)), max(1, round(im.height / k))), Image.NEAREST)
    out = Image.new("RGBA", (cell, cell), (0, 0, 0, 0))
    out.paste(im, ((cell - im.width) // 2, (cell - im.height) // 2 + (1 if im.height < 20 else 0)))
    return out

for i, m in enumerate(man):
    strip.paste(icon_for(m), ((start + i) * cell, 0))
strip.save(items_path)
json.dump({"start": start, "count": len(ids)}, open(state_path, "w"))

# ---------------------------------------------------------------- scripts/decor_data.gd
def gd(v):
    if isinstance(v, bool): return "true" if v else "false"
    if isinstance(v, (int, float)): return repr(v)
    if isinstance(v, str): return json.dumps(v)
    if isinstance(v, list): return "[" + ", ".join(gd(x) for x in v) + "]"
    if isinstance(v, dict): return "{" + ", ".join("%s: %s" % (json.dumps(k), gd(x)) for k, x in v.items()) + "}"
    raise TypeError(v)

lines = []
for i, m in enumerate(man):
    pid = m["id"]; w, h = m["footprint"]
    main_img = Image.open(os.path.join(ART, m["files"][0]))
    spec = {"art": "decor/" + pid, "w": w, "h": h, "name": m["name"], "station": "", "decor": True, "deco": True}
    if m.get("floor"): spec.update(walk=True, floor=True)
    if m.get("walkable"): spec.update(walk=True)
    if m.get("wall"): spec["hung"] = True
    if m.get("unique"): spec["unique"] = True
    if m.get("fence"): spec["fence"] = True
    if m.get("gate"): spec["gate"] = True
    if m.get("anim_frames"): spec["anim"] = int(m["anim_frames"])
    if m.get("light") or any(f.endswith("_glow.png") for f in m["files"]):
        gc = m.get("glow_centre")
        spec["glow_at"] = round(1.0 - (gc[1] / main_img.height), 2) if gc else 0.5
    if m["category"] in ("plants",) or pid in ("hedge", "low_planter_wall", "duskwood_tree", "lumen_fungus"):
        spec["sway"] = True
    if m.get("facings"):
        spec["faces"] = {"down": ["", w, h], "up": ["_up", w, h], "left": ["_left", h, w], "right": ["_right", h, w]}
    if pid == "deck_lounger":
        spec["faces"] = {"down": ["", 1, 2], "side": ["_side", 2, 1]}
    lines.append("\t%s: %s," % (json.dumps(pid), gd(spec)))

hdr = '''extends RefCounted
# Decorations you can set down anywhere on the station (30 Nov 2026; design: claude/echo-landing-decorations.md).
# GENERATED by tools/dev/decor/decor_godot.py from art/decor/manifest.json: edit those, not this file.
# Each spec is a main.gd PLACEABLE entry ("art" is under art/, "w"/"h" its footprint in tiles) plus:
#   "deco"   a decoration: placed anywhere but the combat floors, blocks you but not residents (they break it)
#   "walk"   walked over (floors and the rug); "floor" lies under everything
#   "hung"   hangs on a wall face; "unique" is knocked over, not broken; "fence"/"gate" join up / open and shut
#   "anim"   frames in <art>_strip.png; "glow_at" where its <art>_glow.png sits, as a share of the height
#   "faces"  facing -> [art suffix, w, h] (T turns it before you set it down); "sway" leaves move in the breeze
'''
open(os.path.join(ROOT, "scripts", "decor_data.gd"), "w").write(hdr + "\nconst ICON_START := %d\n\nconst PLACEABLE := {\n%s\n}\n" % (start, "\n".join(lines)))

# ---------------------------------------------------------------- scripts/item_data.gd
item_lines = []
for i, m in enumerate(man):
    pid = m["id"]
    item_lines.append('\t%s: {"name": %s, "icon": %d, "use": "build", "decor": true,\n\t\t\t"desc": %s},'
                      % (json.dumps(pid), json.dumps(m["name"]), start + i, json.dumps(DESC.get(pid, m["name"] + "."))))
block = ("\t# --- DECOR (generated by tools/dev/decor/decor_godot.py; edit that, not these lines) ---\n"
         + "\n".join(item_lines) + "\n\t# --- END DECOR ---\n")
p = os.path.join(ROOT, "scripts", "item_data.gd")
src = open(p).read()
if "# --- DECOR (generated" in src:
    src = re.sub(r"\t# --- DECOR \(generated.*?# --- END DECOR ---\n", lambda _: block, src, flags=re.S)
else:
    src = src.replace("const ITEMS = {\n", "const ITEMS = {\n" + block, 1)
open(p, "w").write(src)
missing = [m["id"] for m in man if m["id"] not in DESC]
print("%d decorations; icons %d-%d; %s" % (len(man), start, start + len(man) - 1, "no missing descriptions" if not missing else "missing: %s" % missing))
