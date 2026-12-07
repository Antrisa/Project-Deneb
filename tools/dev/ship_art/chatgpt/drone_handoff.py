"""Builds the ChatGPT art pack for the battle drones (7 Dec 2026).

    python3 -I tools/dev/ship_art/chatgpt/drone_handoff.py [out.zip]

Zachary, 7 Dec: "drones need updated art to reflect art style, and animation, for the attack drones since they fly
around, FTL has most of them be a ball with a gun/turrent keeping aimed at the ship. idk about a ball but we need it
to be somewhat round to have that same effect".

ChatGPT draws one still per drone (round body, gun or drill or tool pointing right); ship_import.py turns each into
its sheet with tools/dev/ship_art/drones2x.py, and the game turns the drone and plays the rest
(docs/DRONE_ART_HANDOFF.md, the pack's README).
"""
import io, os, sys, zipfile
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "..", ".."))
sys.path.insert(0, os.path.dirname(__file__))
sys.path.insert(0, os.path.join(ROOT, "tools", "dev", "ship_art"))
import ship_handoff as H                      # STYLE, on_magenta
import drones2x as D                          # the stand-ins

OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "Echo_Landing_Drone_Art.zip")
SHIPS = os.path.join(ROOT, "art", "ships")
FONT = ImageFont.load_default(size=18)
BG = (16, 18, 26, 255)


def png(im):
    b = io.BytesIO(); im.save(b, "PNG"); return b.getvalue()


def caption(im, text):
    out = Image.new("RGBA", (max(im.width, 300), im.height + 34), BG)
    ImageDraw.Draw(out).text((10, 8), text, font=FONT, fill=(255, 255, 255, 255))
    out.alpha_composite(im, (0, 34))
    return out


def row(ims, gap=30):
    out = Image.new("RGBA", (sum(i.width for i in ims) + gap * (len(ims) + 1), max(i.height for i in ims) + gap * 2), BG)
    x = gap
    for i in ims:
        out.alpha_composite(i, (x, gap)); x += i.width + gap
    return out


def frame0(path, n):
    im = Image.open(path).convert("RGBA")
    fw = im.width // n
    return im.crop((0, 0, fw, im.height if n == 6 else im.height // 2))


def style_sheet():
    """The game's battle art the drones must sit beside: the fighter, two guns, the old repair drone, a crew
    member, at 3x."""
    big = lambda im, k=3: im.resize((im.width * k, im.height * k), Image.NEAREST)
    hull = Image.open(os.path.join(SHIPS, "starter", "hull.png")).convert("RGBA")
    guns = [big(frame0(os.path.join(SHIPS, "weapons", g + ".png"), 6)) for g in ("burst_laser", "ion_blast")]
    repair = big(frame0(os.path.join(SHIPS, "drones", "repair.png"), 4), 6)
    crew_path = os.path.join(SHIPS, "crew", "freya.png")
    parts = [caption(big(hull, 2), "The first fighter"), caption(guns[0], "Burst laser"), caption(guns[1], "Ion blast"),
             caption(repair, "The old repair drone")]
    if os.path.exists(crew_path):
        c = Image.open(crew_path).convert("RGBA").crop((0, 0, 48, 48))
        parts.append(caption(big(c), "A crew member"))
    top = row(parts[:1])
    rest = row(parts[1:])
    out = Image.new("RGBA", (max(top.width, rest.width), top.height + rest.height), BG)
    out.alpha_composite(top, (0, 0)); out.alpha_composite(rest, (0, top.height))
    return out


def size_ref():
    """A stand-in drone beside an enemy ship at the sizes the game draws them, so it's clear how small they are."""
    hull = Image.open(os.path.join(SHIPS, "rabble_cutter", "hull.png")).convert("RGBA").transpose(Image.FLIP_LEFT_RIGHT)
    c = Image.new("RGBA", (hull.width + 120, hull.height + 60), (11, 15, 24, 255))
    c.alpha_composite(hull, (90, 30))
    for art, (x, y) in (("laser", (30, 40)), ("ion", (40, hull.height - 10)), ("boarding", (52, hull.height // 2 + 14))):
        c.alpha_composite(D.stand_in(art), (x, y))
    return caption(c.resize((c.width * 3, c.height * 3), Image.NEAREST),
                   "In the game: the drones circle the ship this small. Big, simple shapes read; fine detail is lost.")


# ---------------------------------------------------------------- prompts

DRONE_RULES = ("Seen straight from above, like the ships. The body is ROUND (a disc or a ball, or a squat octagon), "
               "because the game turns the whole drone to keep its gun on the enemy ship as it circles, the way FTL's "
               "combat drones do: it has to look right at any angle, so no writing and nothing that only works one way "
               "up. {front} points RIGHT and sticks out past the rim by about a third of the body's width; it is "
               "narrower than the body. It is shown small (about 30 pixels across in the game), so keep it chunky: big "
               "clear shapes, a dark outline like the ships', two or three armour plates, one lit lamp, a few rivets "
               "and seams, no fine clutter. One drone only, on a flat solid magenta background (#FF00FF): no stars, no "
               "frame, no text, no signature, no glow or haze around it, no muzzle flash, no sparks, no thruster "
               "flames (the game adds those). Size doesn't matter: the game shrinks it.")

DRONE_PICS = [
    ("laser_drone", "Laser drone", "The gun",
     "a laser combat drone, Terran-made: cream armour plates like the fighter in the first picture, with orange "
     "accents; a grey gun with two short laser barrels banded in orange, like the burst laser; and a red sensor lamp "
     "in the middle of the body",
     ["refs/style_ships.png", "refs/laser_drone_ref.png"]),
    ("ion_drone", "Ion drone", "The gun",
     "an ion combat drone, the laser drone's sister: the same round cream body (attach your laser_drone.png as well, "
     "to keep them a set), but one thick barrel wrapped in glowing blue ion coils like the ion blast gun, and a blue "
     "lamp",
     ["refs/style_ships.png", "refs/ion_drone_ref.png", "your laser_drone.png"]),
    ("boarding_drone", "Boarding drone", "A heavy drill cone",
     "a boarding drone: a tough round armoured body with an orange-and-dark hazard band round its rim and an amber "
     "lamp, and a heavy grey drill cone with spiral grooves at the front. It flies drill-first into an enemy ship, "
     "breaks in and fights the crew inside, so it should look rugged, with the same cream plates as the others",
     ["refs/style_ships.png", "refs/boarding_drone_ref.png", "your laser_drone.png"]),
    ("repair_drone", "Repair drone (optional: redraws the old one to match the set)", "A short arm with a welding tool",
     "the repair drone that works inside your own ship: smaller and friendlier than the combat drones, round-ish, "
     "yellow plates with dark grey (like the old one in refs/repair_drone_ref.png), a short arm with a welding tool "
     "and a yellow work lamp",
     ["refs/style_ships.png", "refs/repair_drone_ref.png", "your laser_drone.png"]),
]


ROBOT = ("Draw a crew member for a game: the boarding drone after it has broken into an enemy ship. It unfolds and "
         "stands up as a humanoid robot boarder, the same machine as the boarding drone (attach your boarding_drone.png): "
         "gunmetal grey armour plates with pale edges (so it stands out on the ships' cream floors), dark joints, the "
         "drone's orange hazard colour on its shoulders and chest, and a rounded helmet with a dark visor and one "
         "glowing amber eye slit across it. Sturdy and a bit "
         "squat, clearly a machine, not a person in armour. It fights with a blaster built into its right arm and "
         "punches to wreck consoles.\n\n%s")


def prompts():
    o = ["# Prompts: battle drones (7 Dec 2026)\n",
         "Each heading is the file name to save the picture as in `returns/`. Attach the pictures listed under it, "
         "then paste the grey block. Do the laser drone first: the others attach it to stay a set.\n"]
    for name, title, front, what, attach in DRONE_PICS:
        txt = ("Draw %s, for my game's FTL-style space battles. The attached pictures are the game's own art (match "
               "its look) and a rough stand-in for this drone (keep its layout, draw it far better).\n\n%s\n\n%s"
               % (what, H.STYLE, DRONE_RULES.format(front=front)))
        o.append("## %s.png\n\n%s. Attach %s.\n\n```\n%s\n```\n" % (name, title, ", ".join("`%s`" % a for a in attach), txt))
    o.append("## boarding_drone_crew.png\n\nThe boarding drone aboard, as a robot boarder: a crew sheet, 20 frames in a "
             "5 by 4 grid. Do it after the boarding drone. Attach `refs/boarding_drone_crew_ref.png` and your "
             "`boarding_drone.png`.\n\n```\n%s\n```\n" % (ROBOT % H.CREW_RULES.format(ref="boarding_drone_crew_ref.png")))
    return "\n".join(o)


def main():
    refs = {"style_ships.png": style_sheet()}
    for art in ("laser", "ion", "boarding"):
        refs["%s_drone_ref.png" % art] = H.on_magenta(D.stand_in(art), 10, 24)
    refs["repair_drone_ref.png"] = H.on_magenta(frame0(os.path.join(SHIPS, "drones", "repair.png"), 4), 12, 24)
    refs["boarding_drone_crew_ref.png"] = H.crew_sheet_ref("boarding_drone")
    look = {"size_in_game.png": size_ref()}
    gif = os.path.join(ROOT, "docs", "mockups", "drones_turning.gif")
    with zipfile.ZipFile(OUT, "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("README.md", open(os.path.join(ROOT, "docs", "DRONE_ART_HANDOFF.md")).read())
        z.writestr("PROMPTS.md", prompts())
        for n, im in sorted(refs.items()):
            z.writestr("refs/" + n, png(im))
        for n, im in sorted(look.items()):
            z.writestr("look/" + n, png(im))
        if os.path.exists(gif):
            z.write(gif, "look/drones_turning.gif")
        z.writestr("returns/PUT_CHATGPT_PICTURES_HERE.txt", "Save each picture here under the exact name from its heading in PROMPTS.md.\n")
    print("wrote", OUT)


if __name__ == "__main__":
    main()
