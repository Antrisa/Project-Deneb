"""Builds the ChatGPT art handoff for the space-event pictures (30 Nov 2026).

    python3 tools/dev/space_art/space_handoff.py [out.zip]

Zachary: "lets have chatgpt do it write a handoff for space art". The pack has the instructions
(docs/SPACE_ART_HANDOFF.md), one prompt per picture, each picture's current stand-in as its reference, the battle
ships as a style reference, and the stand-ins on the event screen. What comes back goes through
tools/dev/space_art/space_import.py.
"""
import io, os, random, sys, zipfile
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
ART = os.path.join(ROOT, "art", "ships", "events")
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "Echo_Landing_Space_ChatGPT_Handoff.zip")
MAGENTA = (255, 0, 255, 255)

STYLE = ("High-resolution pixel art in the style of FTL: Faster Than Light's ships, seen straight from above, lit from "
         "the top left. Crisp pixels with no blur and no painterly strokes. Real depth: bright upper edges, darker lower "
         "edges, a cast shadow under every raised part, metal with seams, rivets, vents, hatches, small greebles, "
         "scuffs and grime. Match the colours, detail and lighting of the attached battle ships (style_ships.png) so "
         "this sits beside them.")
RULES = ("One object only, centred on a flat solid magenta background (#FF00FF). No stars, no planets, no frame, no "
         "border, no text, no signature, no glow or haze spreading onto the background; lamps are lit but crisp. "
         "Keep the subject, layout and proportions of the attached reference ({ref}) and draw it far better.")

PICS = [
    ("cache", "Tumbling supply cache",
     "A Terran Navy supply crate the size of a cargo pod, drawn long and horizontal. White armour plates on a dark "
     "gunmetal frame, a blue Navy stripe along its length, three orange chevrons, a small stencil plate and a vent "
     "grille. Heavy docking clamps on all four corners with yellow-and-black hazard stripes. A small red beacon lamp "
     "on a mount at the top centre, lit. At the right end a heavy lock panel with a keypad and a red indicator, its "
     "paint burnt black by a cutting torch, cut marks still glowing orange. Light scuffs on the white plates."),
    ("nav_beacon", "Old navigation beacon",
     "A pre-war Terran navigation beacon, forty years in the dark. A hexagonal white drum in the middle with a faded "
     "blue band, rust and chipped paint, and a small screen on its face still showing a green readout. A thin "
     "lattice mast runs up from the drum to a shallow dish antenna and a lit yellow lamp at the very top. Two long "
     "dark-blue solar panel wings on booms either side, gridded with cells; the right wing is cracked right through. "
     "A squat vented foot below the drum, trailing a torn cable."),
    ("prayer_buoy", "Zaa'sh prayer buoy",
     "A Zaa'sh prayer buoy: a tall carved spire of bone-white material, tapering to a point at the top, with carved "
     "bands and notch patterns down its length and a small lit cyan lamp set in an eye near the tip. It stands on a "
     "polished brass collar. Across its upper third, a long brass yoke, riveted. Hanging from the yoke on thin wires: "
     "three brass bells of different sizes, two stacks of gold coins, strings of red and blue beads, a braid of bright "
     "red and cyan wire, and one carved white tooth. Sacred and a little worn. The Zaa'sh ships use warm bone, tan "
     "and brass, as in the skiff in style_ships.png."),
    ("pirate_market", "Pirate market",
     "A hollowed-out asteroid used as a pirate market, wider than tall. Rough grey-brown rock, cratered and lumpy, "
     "with a few boulders on its surface. In the middle a big hangar mouth cut into the rock, its rim dark, its inside "
     "glowing warm orange, with a row of market stalls under striped awnings in different colours. Above the mouth a "
     "dark sign in red lit letters: NO SHOOTING. Three small ships moored at the rock on gangways: a red pirate cutter "
     "on the right, a tan courier on the left, a green barge lower right. Strings of small coloured lanterns sag "
     "between points of the rock. Busy, cheerful and shady."),
    ("solar_flare", "Solar flare",
     "The edge of a huge restless star coming in from the right side of the picture: only its left limb is visible, "
     "filling the right third. White-hot inside, through yellow and orange to a deep red rim, its surface mottled "
     "with granulation and a small group of dark sunspots. A great looping arch of flame (a prominence) lifts off the "
     "limb into space on the left, ragged and layered red, orange and yellow, throwing sparks. The star is the one "
     "round thing allowed in this set. Here, and only here, the star's light may fade softly into the magenta."),
]


def on_magenta(im, k=2):
    bg = Image.new("RGBA", (im.width * k + 40, im.height * k + 40), MAGENTA)
    big = im.resize((im.width * k, im.height * k), Image.NEAREST)
    flat = Image.new("RGBA", big.size, MAGENTA); flat.alpha_composite(big)
    alpha = big.split()[3].point(lambda v: 255 if v > 40 else 0)
    bg.paste(flat, (20, 20), alpha)
    return bg


def png(im):
    b = io.BytesIO(); im.save(b, "PNG"); return b.getvalue()


def style_sheet():
    names = ["terran_patrol", "zaash_skiff", "rabble_cutter", "collective_freighter", "moogli_trader", "scyldar_lantern"]
    ims = [Image.open(os.path.join(ROOT, "art", "ships", n, "hull.png")).convert("RGBA") for n in names if os.path.exists(os.path.join(ROOT, "art", "ships", n, "hull.png"))]
    W = max(i.width for i in ims) * 3 + 80; rows = (len(ims) + 2) // 3
    H = max(i.height for i in ims) * rows + 20 * (rows + 1)
    c = Image.new("RGBA", (W, H), (16, 18, 26, 255))
    for k, im in enumerate(ims):
        c.alpha_composite(im, (20 + (k % 3) * (W // 3), 20 + (k // 3) * (im.height + 20)))
    return c


def look(name, title):
    pic = Image.open(os.path.join(ART, name + ".png")).convert("RGBA")
    W, H = 900, 300
    c = Image.new("RGBA", (W, H), (60, 62, 54, 255)); rnd = random.Random(2)
    for _ in range(400):
        v = rnd.randint(90, 140); c.putpixel((rnd.randrange(W), rnd.randrange(H)), (v, v, v - 10, 255))
    d = ImageDraw.Draw(c)
    d.rectangle([0, 0, W - 1, H - 1], outline=(110, 120, 100, 255), width=3)
    d.text((14, 10), title.upper(), fill=(236, 230, 214, 255))
    box = (320, 30, W - 30, H - 30)
    k = min((box[2] - box[0]) / pic.width, (box[3] - box[1]) / pic.height)
    small = pic.resize((int(pic.width * k), int(pic.height * k)), Image.NEAREST)
    x = box[2] - small.width if name == "solar_flare" else box[0] + (box[2] - box[0] - small.width) // 2
    c.alpha_composite(small, (x, box[1] + (box[3] - box[1] - small.height) // 2))
    sp = os.path.join(ROOT, "art", "ships", "needle", "needle_intact.png")     # your ship, on the left
    ship = Image.open(sp).convert("RGBA") if os.path.exists(sp) else None
    if ship:
        k2 = min(260 / ship.width, 220 / ship.height)
        s2 = ship.resize((int(ship.width * k2), int(ship.height * k2)), Image.NEAREST)
        c.alpha_composite(s2, (30, (H - s2.height) // 2))
    return c


def prompts():
    out = ["# Prompts: space events\n",
           "Attach to every prompt: `style/style_ships.png` and that picture's reference from `refs/`. Paste the grey block. "
           "Save what comes back in `returns/` under the heading's file name.\n"]
    for name, title, what in PICS:
        rules = RULES.format(ref=name + "_ref.png")
        if name == "solar_flare":
            rules = rules.replace("One object only, centred on", "The star's limb on the right, the flare reaching left, on").replace(
                "no glow or haze spreading onto the background; lamps are lit but crisp", "only the star's own light fading into the magenta")
        out.append("## %s.png\n\n%s. Attach `refs/%s_ref.png`.\n\n```\nDraw this for a game: %s.\n\n%s\n\n%s\n\n%s\n```\n" % (
            name, title, name, title, what, STYLE, rules))
    return "\n".join(out)


def main():
    with zipfile.ZipFile(OUT, "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("README.md", open(os.path.join(ROOT, "docs", "SPACE_ART_HANDOFF.md")).read())
        z.writestr("PROMPTS.md", prompts())
        z.writestr("style/style_ships.png", png(style_sheet()))
        for name, title, _ in PICS:
            pic = Image.open(os.path.join(ART, name + ".png")).convert("RGBA")
            z.writestr("refs/%s_ref.png" % name, png(on_magenta(pic)))
            z.writestr("look/%s_on_screen.png" % name, png(look(name, title)))
        z.writestr("returns/PUT_CHATGPT_PICTURES_HERE.txt", "Save each picture here under its exact name: " + ", ".join(n + ".png" for n, _, _ in PICS) + "\n")
    print("wrote", OUT)


# (2 Dec: the ship handoff, tools/dev/ship_art/chatgpt/ship_handoff.py, takes these pictures into its own pack too)
if __name__ == "__main__":
    main()
