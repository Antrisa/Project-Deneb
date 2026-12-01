"""Builds the ChatGPT art handoff for the decorations (30 Nov 2026).

    python3 tools/dev/decor/decor_handoff.py [out.zip]

Zachary: "I want chatgpt run on the art make a handoff for it". The pack has the instructions (docs/
DECOR_ART_HANDOFF.md), one prompt per picture (PROMPTS.md), each piece's current stand-in drawn large as its
reference, the master palette, look references, and a checklist. What comes back goes through
tools/dev/decor/decor_import.py, which fixes size, background and palette (ChatGPT gets sizes wrong).
"""
import json, os, sys, zipfile, io
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
ART = os.path.join(ROOT, "art", "decor")
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "Echo_Landing_Decor_ChatGPT_Handoff.zip")
man = json.load(open(os.path.join(ART, "manifest.json")))
sys.path.insert(0, os.path.dirname(__file__))
from decor_import import PAL, targets, fence_row_image      # the same palette and picture list the import uses

# What each piece looks like: material, colours, the details that make it read. (Claude, from the stand-ins.)
VIS = {
    "deck_plating": "riveted steel floor plates in warm moon-rock grey, four plates per tile, copper rivets, raised tread bars",
    "grated_deck": "steel grating: lit bars with dark slots between them, depth visible through the slots",
    "regolith_pavers": "large cream-tan stone slabs in a running bond, chipped edges, light joints",
    "crater_cobbles": "rounded grey moon-rock cobbles, a few warm soil-brown ones, moss in a joint or two",
    "brick_path": "terracotta bricks in a running bond, two close tones, light mortar, a few chips",
    "basketweave_brick": "orange terracotta bricks laid in pairs, alternating horizontal and vertical squares",
    "parquet": "small warm wood blocks in a woven pattern, grain lines, three wood tones",
    "duskwood_boards": "dark brown planks with a faint violet grain, staggered seams",
    "moss_tiles": "grey stone tiles with green moss growing in the joins",
    "glow_strip_path": "cream stone tiles with a recessed channel across the middle holding a glowing blue-teal light strip",
    "marble": "pale cream marble tiles with soft diagonal veins and a hint of violet",
    "checker_tile": "bevelled tiles alternating cream and soft teal",
    "diamond_tile": "cream tiles with small brass diamonds where four corners meet",
    "gravel_bed": "loose crushed grey and tan rock on dark soil",
    "guard_rail": "square steel posts with a teal stripe, two steel rails between posts",
    "glass_panel": "clear blue glass panels framed between square steel posts, a diagonal glint",
    "steel_fence": "spiked steel railings: square posts with a pointed cap, thin vertical bars, two rails",
    "duskwood_fence": "square dark-wood posts with a pointed cap, two wooden rails, iron nails",
    "low_planter_wall": "knee-high cream stone planter wall with a clipped green hedge growing on top",
    "hedge": "a thick clipped green hedge, leafy clusters, darker underneath, soil at its foot",
    "hazard_barrier": "a yellow-and-black striped bar on two short steel feet",
    "steel_gate": "a steel gate of vertical bars with a diagonal brace and a brass latch",
    "duskwood_gate": "a dark wooden picket gate with pointed tops, a diagonal brace and a brass latch",
    "floor_lamp": "a brass floor lamp: weighted base, thin pole, pleated cream shade glowing warm underneath",
    "lumen_post": "a tall cream post with teal bands and a boxy lamp head glowing pale blue",
    "glow_lantern": "a steel lantern with a squared handle, warm orange light behind glass panes",
    "everlight_firefly_jar": "a glass jar with a cork lid, moss at the bottom, three glowing yellow fireflies",
    "wall_lamp": "a small cream lamp shade on a brass wall bracket, warm glow beneath",
    "string_lights": "a sagging string of coloured bulbs (red, yellow, teal, blue) along a wall",
    "hazard_beacon": "a striped yellow-and-black base with an orange beacon light on top",
    "quartz_crystal_lamp": "pale quartz crystals (white, violet, blue) on a wooden base, lit from inside",
    "glow_moss_sconce": "a wooden wall shelf holding a mound of glowing teal moss",
    "desk_lamp": "a brass desk lamp with a jointed arm and a teal shade",
    "moogli_paper_lantern": "a square red paper lantern with wooden frame and ribs, on a short wooden pole",
    "neon_sign": "a dark violet board with a pink neon rocket outline and blue neon zigzags",
    "park_bench": "a park bench: wooden slat back and seat on cast teal metal ends with armrests",
    "duskwood_bench": "a dark wooden bench with a violet cushioned seat and back",
    "picnic_bench": "a plain wooden bench of three planks, no back",
    "patio_chair": "a padded teal chair on a light steel frame, tufted back cushion",
    "bistro_chair": "a small brass-framed chair with a red seat and back",
    "stool": "a round-topped copper stool on four thin steel legs",
    "crate_seat": "a wooden crate with a violet cushion on top and a teal stencil band",
    "floor_cushion": "a big tufted violet floor cushion with brass tassels",
    "deck_lounger": "a reclining teal lounger on a steel frame, raised head end",
    "patio_table": "a cream table with a teal inlay ring, on a single steel pedestal",
    "bistro_table": "a small wooden table top on a brass pedestal, a cup on it",
    "picnic_table": "a long wooden plank table on four legs",
    "coffee_table": "a low wooden table with a teapot and a red book on it",
    "work_table": "a heavy wooden workbench with a steel vice and a wrench on it",
    "potted_fern": "a green fern with arching fronds in a terracotta pot",
    "potted_sunflower": "one tall sunflower with two leaves in a terracotta pot",
    "glow_moss_pot": "a mound of glowing teal moss in a steel pot",
    "dwarf_star_apple_tub": "a small round-crowned fruit tree with golden fruit, in a wooden tub with teal bands",
    "sun_lily_planter": "a long wooden planter of yellow trumpet lilies",
    "ember_aster_planter": "a long cream planter of red and orange star-shaped asters over green leaves",
    "herb_trough": "a steel trough of three herbs: green, pale sage, dark basil",
    "hanging_basket": "a basket on a wall bracket with trailing green vines",
    "moon_cactus_pot": "a small segmented green cactus with one pink flower, in a cream pot",
    "duskwood_bonsai": "a tiny twisted tree with violet leaves in a shallow teal tray",
    "vine_trellis": "a wooden lattice trellis with green vines and small flowers",
    "flower_box": "a wooden window box of mixed flowers (red, yellow, violet, orange)",
    "hydro_tower": "a tall cream hydroponic column with teal rings and leafy pockets, a water drip",
    "tree_in_tub": "a leafy green tree in a wooden tub with brass bands; the canopy is wider than the tub",
    "lumen_fungus": "a giant mushroom: wide violet cap with glowing teal spots, thick cream stem with a ring",
    "crystal_spire": "a tall cluster of violet and blue cavern crystals on a rocky base",
    "duskwood_tree": "a large tree with a violet-leaved canopy and a dark trunk with roots",
    "geode_cluster": "a split grey rock with violet and teal crystals inside",
    "meteorite_chunk": "a dark pitted space rock with copper metal veins",
    "kelp_column": "a tall glass water tank in a steel frame, green kelp swaying, bubbles",
    "custodian_sovereign": "a green crystal (a crown of three points) on a two-step stone plinth",
    "custodian_chancellor": "a broad red crystal block on a two-step stone plinth",
    "custodian_forgemaster": "twin gold crystals on a two-step stone plinth",
    "custodian_harbinger": "a tall ember-orange crystal with two small side shards on a two-step stone plinth",
    "custodian_shepherd": "a leaning violet crystal shard on a two-step stone plinth",
    "custodian_warden": "a teal crystal diamond standing on its point on a two-step stone plinth",
    "ship_model": "a small cream Terran fighter model with teal trim, on a wooden stand",
    "relic_case": "a glass display case on a wooden cabinet, a brass relic inside",
    "trophy_plinth": "a big teal fish scale shaped like a shield on a two-step stone plinth",
    "spear_rack": "three spears standing in a wooden rack, coloured bindings",
    "armour_stand": "a padded brown vest and a brass hard hat on a wooden stand",
    "fountain_kit": "a cream stone fountain: wide octagonal basin of water, a pillar with a small bowl, a water jet",
    "water_wall": "a sheet of water falling down a cream stone wall panel into a catch basin",
    "floor_aquarium": "a fish tank on a wooden cabinet: water, sand, plants, an orange fish and a yellow fish",
    "glow_moss_terrarium": "a glass box on a wooden base with glowing teal moss and a little plant",
    "holo_projector": "a steel base with a teal lens projecting a glowing blue wireframe shape",
    "chime_mobile": "brass wind chimes hanging from a wooden L-shaped stand",
    "arcade_cabinet": "a violet arcade cabinet with a red marquee, a dark screen and a control deck",
    "jukebox": "a wooden jukebox with an angled top, coloured light bands and a speaker grille",
    "crate_stack": "two wooden crates, a smaller one on top, metal corner brackets",
    "barrel": "a teal steel drum with grey bands and a yellow label",
    "tool_rack": "a wooden board on legs with a hammer, wrench and screwdriver hanging",
    "notice_board": "a cork board in a wooden frame on legs, notes pinned with red pins",
    "rug": "a woven red rug with cream diamond pattern and a fringe",
    "banner": "a teal banner with a swallowtail bottom and a cream diamond emblem, on a brass rod",
    "poster": "a framed poster of a cream rocket on a violet background",
    "recycling_bin": "a teal bin with a lid and a green recycling mark",
    "landing_day_moon_banner": "a violet banner with a cream crescent moon on a brass pole",
    "refugee_night_lantern": "a copper lantern with a warm glow and a red ribbon",
}
EXTRA_VIS = {
    "rug_b": "a woven teal rug with cream stripes and a fringe",
    "rug_c": "a woven violet rug with a pale violet zigzag pattern and a fringe",
    "poster_b": "a framed poster of grey moon mountains, a cream moon and stars on a blue background",
    "poster_c": "a framed poster of an orange planet with a gold ring on a teal background",
}

VIEW = {
    "": "", "up": "Seen from behind (it faces away from the viewer): the back of the backrest is in front, the seat partly hidden.",
    "left": "Turned to face left (side view of the seat): the backrest is on the right side, seen edge-on.",
}

def prompt(t):
    pid, kind, w, h, tiles = t["id"], t["kind"], t["w"], t["h"], t["tiles"]
    vis = EXTRA_VIS.get(t["name"], VIS[pid])
    big_w, big_h = w * 8, h * 8
    lines = [
        "Pixel art game asset for a cozy sci-fi life sim on a moon station (original design; Stardew Valley-like charm, do not copy it).",
        "Top-down 3/4 view, like Stardew Valley: the camera looks DOWN, so the top of the object is large and clearly visible above its front. Round things are seen from above (a squashed, faceted oval top), never side-on.",
    ]
    if kind == "floor":
        lines = ["Seamless pixel art floor tile, seen straight from above, for a cozy sci-fi moon station (original design).",
                 "It must tile seamlessly on all four sides. Calm and warm: 3-4 colours, each brick/stone/plank shaded on its own (lit top-left edge, darker bottom-right), joints one shade darker, never black. No noise, no blur, no gradients."]
    elif kind == "fence_row":
        lines.append("Draw a straight row of THREE joined fence sections side by side (post, rails, post, rails, post), then one empty gap, then ONE standalone post with no rails, all on one line, same scale.")
    elif kind == "hung":
        lines.append("It hangs on a wall: draw it flat against a wall, seen from the front and slightly above; no floor, no wall behind it (transparent around it).")
    if VIEW.get(t.get("view", ""), ""):
        lines.append(VIEW[t["view"]])
    if kind != "floor":
        lines += [
            "Depth: light from the top left. Top faces light, front faces clearly darker, the side away from the light darker still, undersides and gaps near-black. Back legs and back parts darker than front ones. Round parts shaded as volumes (lit left, dark right; domes bright at the crown, dark at the rim). Foliage as many small lit leaf clusters, dark underneath.",
            "Texture on every surface: wood grain and knots, chips on stone, glints and rivets on metal, tufts on fabric, a diagonal glint on glass. Chunky, slightly exaggerated, cozy shapes with 45-degree corner cuts. NO circles anywhere: round shapes are faceted.",
            "Outline: dark shade of the object's own colour on the lit side, near-black warm brown (#4a2a28) on the bottom and shadow side.",
            "No ground shadow under it (the game draws that), no text, no anti-aliasing, no blur.",
        ]
    lines += [
        "Use ONLY the colours in the attached palette (echo_landing_palette.png).",
        "Canvas: the finished art is %d x %d pixels (%s at 24 px per tile). Draw it on that pixel grid but output it enlarged 8x, so the image is %d x %d with every art pixel an 8 x 8 square. Flat pure magenta #FF00FF background." % (w, h, tiles, big_w, big_h),
        "Object: %s." % vis,
        "Match the shape, size and layout of the attached reference (%s), but make it look finished and hand-made." % t["ref"],
    ]
    return "\n".join(lines)


def swatch():
    font = ImageFont.load_default()
    rows = list(PAL.items())
    im = Image.new("RGB", (5 * 120 + 90, len(rows) * 44 + 10), (40, 30, 34))
    d = ImageDraw.Draw(im)
    for r, (name, hexes) in enumerate(rows):
        d.text((8, r * 44 + 18), name, fill=(255, 243, 214), font=font)
        for i, hx in enumerate(hexes):
            x = 90 + i * 120; y = r * 44 + 6
            d.rectangle([x, y, x + 112, y + 34], fill="#" + hx)
            d.text((x + 4, y + 22), "#" + hx, fill=(0, 0, 0) if sum(int(hx[k:k + 2], 16) for k in (0, 2, 4)) > 380 else (255, 255, 255), font=font)
    return im


def refpic(t):
    """The current stand-in enlarged 8x on magenta: what ChatGPT should match in size and layout."""
    if t["ref_src"].startswith("fence:"):
        src = fence_row_image(t["id"])
    else:
        src = Image.open(os.path.join(ART, t["ref_src"])).convert("RGBA")
    if t.get("ref_crop"): src = src.crop(t["ref_crop"])
    bg = Image.new("RGBA", src.size, (255, 0, 255, 255)); bg.alpha_composite(src)
    return bg.convert("RGB").resize((src.width * 8, src.height * 8), Image.NEAREST)


T = targets(man)
buf = io.BytesIO()
with zipfile.ZipFile(OUT, "w", zipfile.ZIP_DEFLATED) as z:
    z.write(os.path.join(ROOT, "docs", "DECOR_ART_HANDOFF.md"), "README.md")
    pal = swatch(); b = io.BytesIO(); pal.save(b, "PNG"); z.writestr("palette/echo_landing_palette.png", b.getvalue())
    z.writestr("palette/echo_landing_palette.hex", "\n".join(h for r in PAL.values() for h in r) + "\n")
    z.writestr("palette/echo_landing_palette.gpl", "GIMP Palette\nName: Echo Landing\nColumns: 5\n#\n" + "\n".join(
        "%3d %3d %3d %s" % (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), "%s_%d" % (n, i)) for n, r in PAL.items() for i, h in enumerate(r)) + "\n")
    for f in ("scene.png", "seating_tables.png", "plants.png", "statues.png"):
        z.write(os.path.join(ROOT, "previews", "decor", f), "look/stand_ins_%s" % f)
    md = ["# Echo Landing decorations: one prompt per picture\n",
          "Attach to every prompt: `palette/echo_landing_palette.png` and that picture's reference from `refs/`. "
          "Save what ChatGPT gives you as `returns/<file name>` (the name in each heading). See README.md for the steps.\n"]
    batch = None
    for t in T:
        if t["batch"] != batch:
            batch = t["batch"]; md.append("\n---\n\n## Batch %s\n" % batch)
        r = refpic(t); b = io.BytesIO(); r.save(b, "PNG"); z.writestr("refs/" + t["ref"], b.getvalue())
        md.append("### `%s`  (%s; %d x %d art px)\n\nReference: `refs/%s`\n\n```\n%s\n```\n" % (
            t["file"], t["label"], t["w"], t["h"], t["ref"], prompt(t)))
    z.writestr("PROMPTS.md", "\n".join(md))
    z.writestr("returns/PUT_CHATGPT_PICTURES_HERE.txt", "Save each picture here with the file name from PROMPTS.md (e.g. park_bench.png, park_bench_left.png, guard_rail_row.png).\n")
print("%s: %d pictures to draw" % (OUT, len(T)))
