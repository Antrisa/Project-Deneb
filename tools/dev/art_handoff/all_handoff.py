"""Builds the ChatGPT handoff for all remaining art (5 Dec 2026; round 2, 8 Dec 2026).

    python3 tools/dev/art_handoff/all_handoff.py [out.zip]

The pack: README.md (docs/ALL_ART_HANDOFF.md), PROMPTS.md (one prompt per picture, by batch), INDEX.csv (every
picture left, by batch), DONE.md (what's already redrawn, so ChatGPT leaves it alone), refs/ (each picture as it is
now, enlarged on magenta), the master palette, and returns/. What comes back goes through all_import.py.

Round 2 (8 Dec): Zachary lost the ChatGPT chat after batches 01-18. Pictures listed in done.txt are left out, and
the batches carry on from 19 in tens, like ChatGPT's own, grouped by kind (floors, map tiles, props...).
"""
import csv, io, os, sys, zipfile
from PIL import Image, ImageDraw, ImageFont
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from all_art import ROOT, ART, PAL, targets, reference

OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "Echo_Landing_All_Art_ChatGPT_Handoff.zip")

COMMON = [
    "Pixel art game asset for Echo Landing, a cozy sci-fi life sim on a moon station (original design; Stardew Valley-like charm, do not copy it).",
]
DEPTH = [
    "Top-down 3/4 view, like Stardew Valley: the camera looks DOWN, so tops are large and clearly visible above fronts; round things are seen from above (a squashed, faceted top), never side-on.",
    "Depth: light from the top left. Top faces light, front faces clearly darker, the side away from the light darker still, undersides and gaps near-black; back parts darker than front ones; round parts shaded as volumes (lit left, dark right; domes bright at the crown, dark at the rim); foliage as many small lit leaf clusters, dark underneath.",
    "Texture on every surface: wood grain and knots, chips on stone, glints and rivets on metal, tufts on fabric, a diagonal glint on glass. Machines look sci-fi, not 1980s. Chunky, slightly exaggerated, cozy shapes with 45-degree corner cuts. NO circles anywhere: round shapes are faceted.",
    "Outline: a dark shade of the object's own colour on the lit side, near-black warm brown (#4a2a28) on the bottom and shadow side.",
    "No ground shadow under it (the game draws that), no text, no anti-aliasing, no blur.",
]
PALETTE_LINE = "Use ONLY the colours in the attached palette (echo_landing_palette.png)."


def canvas_line(w, h, extra=""):
    return ("Canvas: the finished art is %d x %d pixels (24 px per tile). Draw it on that pixel grid but output it enlarged 8x, "
            "so the image is %d x %d with every art pixel an 8 x 8 square.%s Flat pure magenta #FF00FF background." % (w, h, w * 8, h * 8, extra))


def prompt(t):
    k, w, h, name = t["kind"], t["w"], t["h"], t["name"]
    ref = "refs/" + t["file"]
    if k == "tile":
        return "\n".join(COMMON + [
            "A seamless square texture seen straight from above (a floor, a wall face or a roof): it must tile seamlessly on all four sides.",
            "Calm and warm: 3-4 colours; each plank, stone, tile or panel shaded on its own (lit top-left edge, darker bottom-right); joints one shade darker, never black. Texture from small hand-placed clusters: no noise, no blur, no gradients.",
            PALETTE_LINE,
            "Canvas: %d x %d pixels, output enlarged 8x (%d x %d), every art pixel an 8 x 8 square. It fills the whole image (no magenta)." % (w, h, w * 8, h * 8),
            "Texture: %s." % name,
            "Match the material, colours and pattern scale of the attached reference (%s), but make it look finished and hand-made." % ref])
    if k == "scene":
        return "\n".join([
            "A full picture for Echo Landing, a cozy sci-fi life sim on a moon station (original art).",
            "Detailed high-resolution pixel art with real depth and atmosphere, crisp pixels, no blur, no text, no signature.",
            "Size: %d x %d (or the same shape larger). It fills the whole image (no magenta, no border)." % (w, h),
            "Subject: %s." % name,
            "Keep the composition, horizon and main shapes of the attached reference (%s), but make it look finished and hand-made." % ref])
    if k == "icon":
        return "\n".join(COMMON + [
            "A 24 x 24 inventory icon. The object fills about 20 px of the 24, centred, with a closed 1-px outline in a dark shade of its own colour.",
            "Straight-on view, not angled: long upright things stand vertically; tools with a working end are a side view pointing right; round things (fruit, ore, gems) sit upright, seen slightly from above; metal bars are 3D ingots lying on a diagonal; swords, spears and rods point diagonally from bottom left to top right.",
            "One strong main colour, one accent, a 1-2 px highlight at the top left; shaded as a solid volume. Food on a dish, bowl or plate, with a small steam wisp or shine. Tiers keep the same shape: basic = moon-rock grey with orange tape, steel = cool grey with rivets, titanium = cream-white with teal light strips, Precursor = violet with a glow.",
            "No text, no numbers, no ground shadow.",
            PALETTE_LINE,
            canvas_line(24, 24),
            "Item: %s." % name,
            "Match the attached reference (%s) in subject and colours, but make it look finished and hand-made." % ref])
    lines = list(COMMON) + list(DEPTH)
    if k == "sheet":
        cols, rows = t["cols"], t["rows"]
        cw, ch = w // cols, h // rows
        lines.append("This is a sheet of %d frames: %d across and %d down, each %d x %d pixels, in exactly the same grid as the reference. "
                     "Every frame shows the SAME thing, same size and same position in its cell; only what's described changes. "
                     "Fill the whole image with the grid, no margin round it." % (cols * rows, cols, rows, cw, ch))
    elif k == "atlas":
        lines.append("A map tile, 24 x 48: the lower 24 x 24 is the tile itself; only a tall object uses the upper half (drawn over the tile above).")
    elif k == "still":
        lines.append("This thing is animated in the game; draw ONE still frame of it, its resting look (lights on, nothing mid-motion).")
    if t.get("dest", "").startswith(("tools/",)):
        lines.append("Only the tool, at the angle and position of the reference (the player's body is drawn by the game).")
    lines += [PALETTE_LINE, canvas_line(w, h), "Object: %s." % name,
              "Match the shape, size, angle and layout of the attached reference (%s), but make it look finished and hand-made." % ref]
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
            light = sum(int(hx[k:k + 2], 16) for k in (0, 2, 4)) > 380
            d.text((x + 4, y + 22), "#" + hx, fill=(0, 0, 0) if light else (255, 255, 255), font=font)
    return im


def refpic(t):
    src = reference(t)
    if t["kind"] in ("scene",):
        return src.convert("RGB")
    scale = 8 if max(src.size) <= 120 else 4 if max(src.size) <= 400 else 2
    bg = Image.new("RGBA", src.size, (255, 0, 255, 255)); bg.alpha_composite(src)
    if t["kind"] == "sheet":                                   # show the grid
        d = ImageDraw.Draw(bg); cw, ch = src.width // t["cols"], src.height // t["rows"]
    out = bg.convert("RGB").resize((src.width * scale, src.height * scale), Image.NEAREST)
    if t["kind"] == "sheet" and t["cols"] * t["rows"] > 1:
        d = ImageDraw.Draw(out); cw, ch = out.width // t["cols"], out.height // t["rows"]
        for c in range(1, t["cols"]): d.line([(c * cw, 0), (c * cw, out.height)], fill=(0, 255, 255))
        for r in range(1, t["rows"]): d.line([(0, r * ch), (out.width, r * ch)], fill=(0, 255, 255))
    return out


FIRST_BATCH = 19                                               # ChatGPT's round 1 was batches 01-18
PER_BATCH = 10
GROUP = {"B": "Floors, walls and roofs", "C": "Map tiles and set dressing", "D1": "Station props a-l", "D2": "Station props m-z",
         "E": "Props in the areas", "F": "Store fronts, mess hall and museum", "G1": "Item icons", "G2": "Item icons",
         "G3": "Item icons", "H": "Perk icons", "I": "Crops and farm", "J": "Tools and weapons", "K": "Rocks, ores and effects",
         "L": "Creatures and story figures", "M": "UI", "N": "Skies, title and cutscene pictures",
         "O": "Animated machines (stills)"}

ALL = targets()
DONE = [t for t in ALL if t["done"]]
T = []                                                         # what's left, renumbered in batches of ten
n = FIRST_BATCH
for g in sorted({t["batch"].split(" ")[0] for t in ALL if not t["done"]}, key=lambda g: [t["batch"].split(" ")[0] for t in ALL].index(g)):
    left = [t for t in ALL if not t["done"] and t["batch"].split(" ")[0] == g]
    chunks = [left[i:i + PER_BATCH] for i in range(0, len(left), PER_BATCH)]
    for i, chunk in enumerate(chunks):
        name = GROUP[g] + (" (%d of %d)" % (i + 1, len(chunks)) if len(chunks) > 1 else "")
        if all(t["hand"] for t in chunk):
            name += ", artist's own art: optional"
        for k, t in enumerate(chunk):
            T.append(dict(t, batch="%02d: %s" % (n, name), num=n, num_name=name, pos=k + 1))
        n += 1
with zipfile.ZipFile(OUT, "w", zipfile.ZIP_DEFLATED) as z:
    z.write(os.path.join(ROOT, "docs", "ALL_ART_HANDOFF.md"), "README.md")
    b = io.BytesIO(); swatch().save(b, "PNG"); z.writestr("palette/echo_landing_palette.png", b.getvalue())
    z.writestr("palette/echo_landing_palette.hex", "\n".join(h for r in PAL.values() for h in r) + "\n")
    z.writestr("palette/echo_landing_palette.gpl", "GIMP Palette\nName: Echo Landing\nColumns: 5\n#\n" + "\n".join(
        "%3d %3d %3d %s_%d" % (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), n, i) for n, r in PAL.items() for i, h in enumerate(r)) + "\n")
    idx = io.StringIO(); w = csv.writer(idx)
    w.writerow(["batch", "batch_name", "number", "name", "kind", "width", "height", "game_path", "atlas_slot", "return_file", "artist_own_art"])
    for t in T:
        w.writerow([t["num"], t["num_name"], t["pos"], t["name"], t["kind"], t["w"], t["h"],
                    "art/" + t["dest"] if t["kind"] not in ("icon", "atlas") else "art/" + t["atlas"], t.get("slot", ""), t["file"],
                    "yes" if t["hand"] else ""])
    z.writestr("INDEX.csv", idx.getvalue())
    z.writestr("DONE.md", "# Already redrawn: leave these alone (%d pictures)\n\nRedrawn in round 1 (ChatGPT's batches 01-18), the story art pack "
               "and the space art pack. They're not in PROMPTS.md. If one of these comes back anyway, it still imports.\n\n" % len(DONE) +
               "\n".join("- `%s`" % t["file"] for t in sorted(DONE, key=lambda t: t["file"])) + "\n")
    md = ["# Echo Landing: one prompt per picture (all remaining art, round 2)\n",
          "Attach to every prompt: `palette/echo_landing_palette.png` and that picture's reference from `refs/` (skies and the title: the reference only). "
          "Save what ChatGPT gives you as `returns/<file name>` (the name in each heading). **(artist's own art)** marks pictures the artist painted by hand: "
          "redo those only if you want to. Batches 01-18 are done (see DONE.md); these carry on from batch 19. See README.md.\n"]
    batch = None
    counts = {}
    for t in T:
        counts[t["batch"]] = counts.get(t["batch"], 0) + 1
    for t in T:
        if t["batch"] != batch:
            batch = t["batch"]; md.append("\n---\n\n## Batch %s: %d pictures\n" % (batch, counts[batch]))
        b = io.BytesIO(); refpic(t).save(b, "PNG"); z.writestr("refs/" + t["file"], b.getvalue())
        where = t["dest"] if t["kind"] not in ("icon", "atlas") else "%s slot %d" % (t["atlas"], t["slot"])
        md.append("### `%s`%s\n\n%s, %d x %d. Goes to `%s`. Reference: `refs/%s`\n\n```\n%s\n```\n" % (
            t["file"], "  (artist's own art)" if t["hand"] else "", t["kind"], t["w"], t["h"], where, t["file"], prompt(t)))
    z.writestr("PROMPTS.md", "\n".join(md))
    z.writestr("returns/PUT_CHATGPT_PICTURES_HERE.txt",
               "Save each picture here with the file name from PROMPTS.md (e.g. lunar__bench.png, icon__iron_ore.png, tile__010.png).\n")
print("%s: %d pictures left in %d batches (%d-%d); %d already done" % (OUT, len(T), len(counts), FIRST_BATCH, n - 1, len(DONE)))
