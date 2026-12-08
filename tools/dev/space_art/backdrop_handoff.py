"""Builds the ChatGPT handoff for the space backgrounds (8 Dec 2026).

    python3 -I tools/dev/space_art/backdrop_handoff.py [out.zip]

Zachary: "space background i dont think is a exciting and colorful as FTLs art, give a new handoff to update space
backgrounds". The pack: the instructions (docs/SPACE_BACKDROP_HANDOFF.md), one prompt per scene, each scene as it
is now at 1920 x 1080 for its layout, and for Zachary a guide to each (what a battle hides, where the ships sit,
the spots scripts/space_life.gd animates). What comes back goes through tools/dev/space_art/backdrop_import.py.
"""
import io, os, sys, zipfile
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
ART = os.path.join(ROOT, "art", "ships", "backdrops")
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "Echo_Landing_Space_Backgrounds_Handoff.zip")
SIZE = (1920, 1080)
SHOWN = 0.75              # the share of the height a battle shows

STYLE = ("A space background for a 2D spaceship battle game, in the style of the backgrounds in FTL: Faster Than "
         "Light. Painted, rich and colourful, on deep space that is indigo, navy and violet, never flat black. Glowing "
         "nebulae with soft edges and bright knots of light; crisp stars of many sizes and colours (most tiny, a few "
         "bright ones with small four-point glints); planets and moons painted with real detail: a lit side with a "
         "thin bright rim of atmosphere, a soft edge into night, and surface detail (clouds, bands, craters, cracks). "
         "Luminous, saturated colour with strong contrast between the glowing things and the dark sky. Clean digital "
         "painting at full resolution: sharp, no blur, no film grain, not chunky pixel art.")
RULES = ("Wide landscape, 16:9, as wide and sharp as you can make it. Just space: no spaceships, no stations, no "
         "satellites, no people, no text, no logos, no frame or border, no lens-flare streaks, no signature. Ships "
         "fight in front of this picture, so keep its middle calm, with the big things toward the edges and corners "
         "as described, and keep anything important out of the top and bottom eighth, which the game cuts off. A "
         "still picture: the game adds the twinkling, the lightning and the drifting sparks, so no motion blur. Keep "
         "the layout of the attached reference ({ref}), where each thing sits and how big it is, and paint it far "
         "better.")

# name, title, the scene (its layout as the reference has it; scripts/space_life.gd's LIFE goes by it)
SCENES = [
    ("home", "Home orbit",
     "Home orbit, near the settlers' moon. A big blue and green ocean world fills the lower-right corner: its curved "
     "edge rises from the bottom, about two-thirds of the way across, to the right edge about a quarter of the way "
     "down. White swirling cloud bands and one storm spiral on its face, a thin bright cyan rim of atmosphere on its "
     "lit upper-left edge, its far side falling into night. A small grey-violet moon hangs just off its upper-left "
     "edge, about three-quarters of the way across and two-fifths of the way down. A soft violet nebula drifts "
     "across the upper-left corner. A bright four-point star near the top, two-thirds of the way across. A rich star "
     "field. Calm and welcoming: cool blues, teal and violet."),
    ("empty", "Deep space",
     "Deep space between the stars, and still beautiful. A faint violet and rose nebula drifts across the top quarter "
     "from the left, thinning out toward the right. A small purple spiral galaxy low in the right corner. A bright "
     "four-point star on the right, a little above the middle. A dense, varied star field with a faint band of the "
     "galaxy crossing it diagonally. Mostly open dark-indigo sky in the middle."),
    ("asteroids", "Asteroid field",
     "An asteroid field near a gas giant. A banded orange and cream gas giant, mostly out of frame, peeks in at the "
     "top-left corner. Big lumpy, cratered brown and rust asteroids crowd the top-right corner and the left edge low "
     "down, with smaller rocks trailing from them and fine dust catching the light. Lit from the top left: bright "
     "rims on the rocks, deep shadows. Warm oranges and browns against deep navy."),
    ("comet", "A great comet",
     "A great comet. Its bright head, white at the centre and glowing pale cyan, sits a third of the way across and a "
     "little over a quarter of the way down; its long blue-green tail streams up and to the left, out past the "
     "top-left corner, in long luminous strands with a fainter gas tail beside them. A blue and violet spiral galaxy "
     "in the lower-right corner. Bright, cold cyans and blues."),
    ("eclipse", "A planet in eclipse",
     "A planet in eclipse on the left edge. A huge black disc, its centre just inside the left edge a little below "
     "the middle, its right edge reaching about a third of the way across the picture; only its right side shows. "
     "Round it a blazing corona of white-gold through orange to deep red, with flares and prominences licking "
     "outward from the rim. A small orange and violet spiral galaxy in the upper right, a quarter of the way in from "
     "the right edge. Dark plum sky; the corona is the brightest thing in the picture."),
    ("ion_storm", "Ion storm",
     "A violent ion storm. Billowing crimson, magenta and violet storm clouds fill the right half and the lower part "
     "of the picture, lit from inside, with two or three forked white-violet lightning bolts frozen in them on the "
     "right, from a third of the way down to near the bottom. The left side is darker open space with a small pink "
     "spiral galaxy in the upper left. Electric and dangerous: saturated reds, magentas and purples."),
    ("nebula", "Inside a nebula",
     "Inside a nebula. A huge bright emerald-green and violet nebula fills the left third of the picture from top to "
     "bottom, with glowing cores of mint and white light and dark dust lanes winding through it, its right edge "
     "breaking up into wisps. The rest is deep indigo space with a small violet galaxy in the upper right and one "
     "green-tinted bright star low on the right."),
    ("ice_field", "Ice asteroid field",
     "An ice asteroid field. Big faceted ice rocks, pale blue-white with cyan cracks and frosted edges, crowd the "
     "top-left corner and the bottom-right corner, with smaller shards and glittering ice dust between them. A small "
     "pale cratered moon at the top right. Lit from the top left: bright facets, deep blue shadows. Cold, crisp and "
     "sparkling."),
    ("ice_moon", "Ice moon",
     "A huge icy moon rising in the upper-right corner: its curved edge runs from the top, about a third of the way "
     "across, down to the right edge about half way down. Its surface is teal and pale aqua, broken into plates by "
     "dark cracks, with a frosty bright rim on its lit edge. A thin crescent moon high on the left. Calm and cold: "
     "teal, aqua and indigo."),
    ("moons", "Twin moons",
     "Twin moons. A large lavender and grey cratered moon on the left edge, a little above the middle, lit from the "
     "top left with a soft edge into shadow; a small dark moon just to its right. A teal and pink spiral galaxy in "
     "the lower-right corner. Soft lilac and teal."),
    ("ocean_planet", "Ocean world",
     "A living world. A planet with teal oceans, rust-orange continents and white cloud swirls, with a thin cyan rim "
     "of atmosphere, sits in the lower right: its edge curves from the bottom, about two-thirds of the way across, up "
     "to the right edge about two-fifths of the way down. A small crescent moon above it. A silver-violet galaxy in "
     "the upper-left corner. Inviting: warm land against cool sea and sky."),
    ("ringed_planet", "Ringed giant",
     "A ringed gas giant. A big cream, gold and violet banded planet in the upper right, partly out of frame, with a "
     "tilted ring sweeping across it. An asteroid belt of purple-grey rocks sweeps across the lower part of the "
     "picture, the nearest rocks big and dark in the bottom-left corner, the far ones small and fading into the "
     "distance. Majestic: gold and violet."),
]

# the spots scripts/space_life.gd animates, for the guides (as its LIFE table; picture terms, 0..1)
SPOTS = {
    "comet": [("comet head: sparks", (0.336, 0.278))],
    "eclipse": [("corona: sparks round the rim", (-0.02, 0.694), 0.31)],
    "ion_storm": [("lightning box", (0.62, 0.18, 0.35, 0.62))],
    "nebula": [("glints", (0.0, 0.08, 0.38, 0.86))],
    "ice_field": [("glints", (0.28, 0.58, 0.7, 0.4))],
    "ice_moon": [("glints", (0.6, 0.05, 0.38, 0.4))],
}


def png(im):
    b = io.BytesIO(); im.save(b, "PNG", optimize=True); return b.getvalue()


def ref(name):
    return Image.open(os.path.join(ART, "old" if os.path.exists(os.path.join(ART, "old", name + ".png")) else "", name + ".png")).convert("RGB").resize(SIZE, Image.NEAREST)


def guide(name):
    im = ref(name).convert("RGBA")
    W, H = SIZE
    o = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(o)
    band = round(H * (1 - SHOWN) / 2)
    d.rectangle((0, 0, W, band), fill=(0, 0, 0, 150))
    d.rectangle((0, H - band, W, H), fill=(0, 0, 0, 150))
    d.text((12, 8), "HIDDEN IN BATTLE", fill=(255, 230, 200, 255))
    d.text((12, H - band + 8), "HIDDEN IN BATTLE", fill=(255, 230, 200, 255))
    # where the ships sit: your side (left, about 60%) and theirs (right)
    for box, words in (((0.17, 0.3, 0.57, 0.72), "YOUR SHIP"), ((0.64, 0.3, 0.97, 0.72), "THEIR SHIP")):
        x0, y0, x1, y1 = box[0] * W, box[1] * H, box[2] * W, box[3] * H
        for i in range(int(x0), int(x1), 24):
            d.line((i, y0, min(i + 12, x1), y0), fill=(255, 255, 255, 170), width=3)
            d.line((i, y1, min(i + 12, x1), y1), fill=(255, 255, 255, 170), width=3)
        for j in range(int(y0), int(y1), 24):
            d.line((x0, j, x0, min(j + 12, y1)), fill=(255, 255, 255, 170), width=3)
            d.line((x1, j, x1, min(j + 12, y1)), fill=(255, 255, 255, 170), width=3)
        d.text((x0 + 10, y0 + 8), words + " (keep calm here)", fill=(255, 255, 255, 220))
    for spot in SPOTS.get(name, []):
        words, where = spot[0], spot[1]
        if len(where) == 4:
            x, y, w, h = where
            d.rectangle((x * W, y * H, (x + w) * W, (y + h) * H), outline=(120, 255, 200, 230), width=4)
            d.text((x * W + 10, y * H + 10), "ANIMATED: " + words, fill=(120, 255, 200, 255))
        elif len(spot) == 3:
            cx, cy = where[0] * W, where[1] * H
            r = spot[2] * W
            d.arc((cx - r, cy - r, cx + r, cy + r), -72, 33, fill=(120, 255, 200, 230), width=4)
            d.text((cx + r * 0.9 + 16, cy - r * 0.35), "ANIMATED: " + words, fill=(120, 255, 200, 255))
        else:
            cx, cy = where[0] * W, where[1] * H
            d.rectangle((cx - 18, cy - 18, cx + 18, cy + 18), outline=(120, 255, 200, 230), width=4)
            d.text((cx + 26, cy - 6), "ANIMATED: " + words, fill=(120, 255, 200, 255))
    im.alpha_composite(o)
    return im.convert("RGB")


def prompts():
    out = ["# Prompts: space backgrounds\n",
           "Attach to each prompt that scene's reference from `refs/` (and, if you like, an FTL screenshot of your own "
           "for the mood). Paste the grey block. Save what comes back in `returns/` under the heading's file name.\n"]
    for name, title, what in SCENES:
        out.append("## %s.png\n\n%s. Attach `refs/%s_ref.png`.\n\n```\nPaint a space background for a game.\n\n%s\n\n%s\n\n%s\n```\n" % (
            name, title, name, what, STYLE, RULES.format(ref=name + "_ref.png")))
    return "\n".join(out)


def main():
    with zipfile.ZipFile(OUT, "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("README.md", open(os.path.join(ROOT, "docs", "SPACE_BACKDROP_HANDOFF.md")).read())
        z.writestr("PROMPTS.md", prompts())
        for name, _, _ in SCENES:
            z.writestr("refs/%s_ref.png" % name, png(ref(name)))
            z.writestr("check/%s_guide.png" % name, png(guide(name)))
        z.writestr("returns/PUT_CHATGPT_PICTURES_HERE.txt",
                   "Save each picture here under its exact name: " + ", ".join(n + ".png" for n, _, _ in SCENES) + "\n")
    print("wrote", OUT)


if __name__ == "__main__":
    main()
