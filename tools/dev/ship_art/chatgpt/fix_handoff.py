"""Builds the fix-round handoff for the space combat art pack that came back on 5 Dec 2026.

    python3 -I tools/dev/ship_art/chatgpt/fix_handoff.py <pack>/project/art [out.zip]
    python3 -I tools/dev/ship_art/chatgpt/fix_handoff.py --round2 art [out.zip]

Round 2 (6 Dec, after the second pack went into the game): the plates still behind Ana's corsair, Ivan's flagship,
the Long Wren and the Arachnay weaver, the weaver's repaint to follow, and (optional) a slimmer Zaa'sh skiff. Zachary,
6 Dec, on the skiff: "im not 100 on they super bulbus one but they better" (docs/SPACE_ART_FIX_ROUND2.md).

Zachary, 5 Dec: "new space art, anythiung missing check if it follows art rules, see if we need anything else", then
"write a new handoff". Most of the pack (Echo_Landing_Space_Combat_Art.zip) is ready; this pack lists what's
missing and what needs redrawing, with a marked-up reference for each (docs/SPACE_ART_FIX_HANDOFF.md):

  A  six hulls: five with a flat plate drawn behind the ship, the Terran patrol covered in blotches (and, optional, the
     fighter's cockpit corners);
  B  the 8 Chernobog repaints, which came back as a colour wash and a see-through stripe;
  C  the 5 event pictures, which weren't in the pack;
  D  optional: the Mother-Drone, which came back standing on legs, and its prologue strips, which came back as whole
     drones instead of the light laid over her.

Pictures that come back from a ChatGPT image chat go through tools/dev/ship_art/chatgpt/ship_import.py (hulls,
repaints, events); the drone files go in by hand.
"""
import io, os, sys, zipfile
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "..", ".."))
sys.path.insert(0, os.path.dirname(__file__))
import ship_handoff as H                      # ship_info, FACTION, SHIPS, STYLE, on_magenta
sys.path.insert(0, os.path.join(ROOT, "tools", "dev", "space_art"))
import space_handoff as EVENT_PACK            # the event pictures' prompts

ROUND2 = "--round2" in sys.argv
ARGS = [a for a in sys.argv[1:] if not a.startswith("--")]
if not ARGS:
    sys.exit(__doc__)
PACK = os.path.abspath(ARGS[0])               # the pack's project/art folder (round 2: the game's art)
OUT = ARGS[1] if len(ARGS) > 1 else os.path.join(ROOT, "Echo_Landing_Space_Art_Fix_Round%s.zip" % ("_2" if ROUND2 else ""))
GAME = os.path.join(ROOT, "art")
MAGENTA = (255, 0, 255, 255)
CYAN = (0, 255, 255, 255)
RED = (255, 40, 40, 255)
CELL = 48
FONT = ImageFont.load_default(size=18)
SMALL = ImageFont.load_default(size=14)

PLATE_SHIPS = {   # id -> (the plate's colour, what has to change; Claude, from looking at each hull)
    "duelist_fang": ("tan", "The spear-shaped body must stay thick until it is past the cockpit (the rightmost boxes) "
                     "and only then taper to its point; the two blade fins must cover the top and bottom fin rooms."),
    "ervani_courier": ("tan", "The body must reach out over the rooms' right-hand corners before it narrows into the "
                       "nose."),
    "zaash_skiff": ("tan", "The ribbed body must cover the rooms' corners, top and bottom, before it rounds off into "
                    "the nose."),
    "rabble_cutter": ("brown", "The armour must reach over the right-hand end of the rooms before the spiked nose."),
    "loyalist_gunship": ("brown", "The armour plates must reach over the right-hand end of the rooms before the "
                         "hazard-striped nose."),
}
PLATE_SHIPS_2 = {   # round 2: the plates that were left (Claude, from looking at each hull in the game, 6 Dec)
    "ana_corsair": ("brown", "The body must cover the rooms between and behind the engines, and the nose must cover "
                    "the cockpit's corners; keep it sleek."),
    "ivan_flagship": ("brown", "The armour must reach down over the rooms' lower right-hand corner, under the "
                      "hazard-striped nose."),
    "long_wren": ("tan", "The wing roots must cover the rooms beside the engines, so no plate shows between the "
                  "wings and the body."),
    "arachnay_weaver": ("purple", "The body must cover the rooms at the right-hand end, round the head, without the "
                        "flat rectangle that sticks out past it now."),
}
if ROUND2:
    PLATE_SHIPS = PLATE_SHIPS_2
REPAINTS = H.REPAINTS
FIXED_FIRST = {"ervani_courier", "zaash_skiff", "terran_patrol"}     # their repaints start from the batch A hull
STYLE_SHIPS = ["covered_fighter", "collective_freighter", "moogli_trader", "scyldar_lantern", "vuultam_garden", "ana_corsair"]
EVENT_SIZE = {"cache": (300, 176), "nav_beacon": (300, 300), "pirate_market": (520, 330), "prayer_buoy": (280, 320),
              "solar_flare": (400, 330)}
LENS = (58, 84, 17)                           # the drone's lens in its prop (tools/dev/crash_site_art.py)


def png(im):
    b = io.BytesIO(); im.save(b, "PNG"); return b.getvalue()


def who(sid):
    return next(s[1] for s in H.SHIPS + H.NEW_SHIPS if s[0] == sid)


def faction(sid):
    return next(s[2] for s in H.SHIPS + H.NEW_SHIPS if s[0] == sid)


def rooms(sid):
    """(id, label, x, y, w, h) in room cells."""
    return [(r[0], r[1], int(r[3]), int(r[4]), int(r[5]), int(r[6])) for r in H.ship_info(sid)["rooms"]]


def pack(sid, f="hull.png"):
    return Image.open(os.path.join(PACK, "ships", sid, f)).convert("RGBA")


def label(im, text, font=FONT, fill=(255, 255, 255, 255), bg=(20, 22, 30, 255)):
    """The picture with a caption bar above it."""
    lines = []
    for para in text.split("\n"):                # wrapped to the picture's width
        cur = ""
        for word in para.split(" "):
            if cur and font.getlength(cur + " " + word) > max(260, im.width) - 20:
                lines.append(cur); cur = word
            else:
                cur = (cur + " " + word).strip()
        lines.append(cur)
    h = 10 + len(lines) * (font.size + 6)
    out = Image.new("RGBA", (max(260, im.width), im.height + h), bg)
    d = ImageDraw.Draw(out)
    for i, ln in enumerate(lines):
        d.text((10, 6 + i * (font.size + 6)), ln, font=font, fill=fill)
    out.alpha_composite(im, (0, h))
    return out


def row(ims, gap=24, bg=(20, 22, 30, 255)):
    out = Image.new("RGBA", (sum(i.width for i in ims) + gap * (len(ims) - 1), max(i.height for i in ims)), bg)
    x = 0
    for i in ims:
        out.alpha_composite(i, (x, 0)); x += i.width + gap
    return out


def column(ims, gap=24, bg=(20, 22, 30, 255)):
    out = Image.new("RGBA", (max(i.width for i in ims), sum(i.height for i in ims) + gap * (len(ims) - 1)), bg)
    y = 0
    for i in ims:
        out.alpha_composite(i, (0, y)); y += i.height + gap
    return out


def boxes(im, sid, k, pad, d=None):
    d = d or ImageDraw.Draw(im)
    for (_id, name, x, y, w, h) in rooms(sid):
        x0, y0 = pad + x * CELL * k, pad + y * CELL * k
        d.rectangle([x0, y0, x0 + w * CELL * k - 1, y0 + h * CELL * k - 1], outline=CYAN, width=3)
        d.text((x0 + 6, y0 + 4), name, font=SMALL, fill=CYAN)
    return d


# ---------------------------------------------------------------- references

def plate_ref(sid):
    """The hull as it came back, 2x on magenta, rooms in cyan, the plate (the rooms' bounding box and its margin)
    outlined in red."""
    k, pad = 2, 24
    im = H.on_magenta(pack(sid), k, pad)
    d = boxes(im, sid, k, pad)
    # the plate follows the rooms' footprint with a margin of about 7 px: outline that shape in red
    hull = pack(sid)
    foot = Image.new("L", hull.size, 0)
    fd = ImageDraw.Draw(foot)
    for (_i, _n, x, y, w, h) in rooms(sid):
        fd.rectangle([x * CELL - 7, y * CELL - 7, (x + w) * CELL + 6, (y + h) * CELL + 6], fill=255)
    big = foot.resize((foot.width * k, foot.height * k), Image.NEAREST)
    edge = ImageChops.subtract(big, big.filter(ImageFilter.MinFilter(7)))
    im.paste(Image.new("RGBA", big.size, RED), (pad, pad), edge)
    return label(im, "%s: a flat %s plate the shape of the rooms (outlined in red) sits behind the ship and shows round "
                     "it.\nRemove it. The ship's own armour must cover every cyan box." % (who(sid), PLATE_SHIPS[sid][0]))


def rooms_template(sid):
    """At the hull's exact size: the rooms in cyan on the grey footprint the hull must cover at least, on magenta.
    Lines up 1:1 with hull.png."""
    w, h = pack(sid).size
    im = Image.new("RGBA", (w, h), MAGENTA)
    d = ImageDraw.Draw(im)
    for (_i, _n, x, y, ww, hh) in rooms(sid):
        d.rectangle([x * CELL - 12, y * CELL - 12, (x + ww) * CELL + 11, (y + hh) * CELL + 11], fill=(120, 124, 136, 255))
    for (_i, name, x, y, ww, hh) in rooms(sid):
        d.rectangle([x * CELL, y * CELL, (x + ww) * CELL - 1, (y + hh) * CELL - 1], outline=CYAN, width=2)
        d.text((x * CELL + 4, y * CELL + 3), name, font=SMALL, fill=CYAN)
    return im


def blotch_ref():
    hull = pack("terran_patrol")
    whole = H.on_magenta(hull, 2, 24)
    crop = hull.crop((40, 40, 200, 104))
    zoom = H.on_magenta(crop, 5, 12)
    return column([label(whole, "Terran patrol: the white plates are covered in blotches, mottled pink, lilac and grey patches, and the trim is lavender, not Terran blue."),
                   label(zoom, "Zoomed in (5x). Redraw it with clean, flat shading: a few tones per plate, deliberate "
                               "panel lines, rivets and vents, white with blue trim.")])


def cockpit_ref():
    k, pad = 2, 24
    hull = pack("starter")
    im = H.on_magenta(hull, k, pad)
    a = hull.split()[3]
    _i, _n, x, y, w, h = next(r for r in rooms("starter") if r[0] == "cockpit")
    px = im.load()
    for yy in range(y * CELL, (y + h) * CELL):
        for xx in range(x * CELL, (x + w) * CELL):
            if a.getpixel((xx, yy)) <= 200:
                for dy in range(k):
                    for dx in range(k):
                        px[pad + xx * k + dx, pad + yy * k + dy] = RED
    boxes(im, "starter", k, pad)
    return label(im, "Your fighter (optional): the cockpit's front corners run past the nose (red).\nBroaden the nose "
                     "just enough to cover them, only if it keeps the look you have.")


def repaint_ref(sid):
    k = 2
    a = H.on_magenta(pack(sid), k, 16)
    b = H.on_magenta(pack(sid, "hull_rabble.png"), k, 16)
    c = H.on_magenta(Image.open(os.path.join(GAME, "ships", sid, "hull_rabble.png")).convert("RGBA"), k, 16)
    note = " (redo from your fixed hull, batch A)" if sid in FIXED_FIRST else ""
    return row([label(a, "The hull%s" % note), label(b, "What came back: a colour wash and a\nsee-through stripe. Not this."),
                label(c, "The game's old repaint: the kind of\nchange wanted (patches, spikes, skull).")])


def style_sheet():
    ims = [pack(n) for n in STYLE_SHIPS]
    W = max(i.width for i in ims) * 3 + 80; rows_ = (len(ims) + 2) // 3
    H_ = max(i.height for i in ims) * rows_ + 20 * (rows_ + 1)
    c = Image.new("RGBA", (W, H_), (16, 18, 26, 255))
    for n, im in enumerate(ims):
        c.alpha_composite(im, (20 + (n % 3) * (W // 3), 20 + (n // 3) * (max(i.height for i in ims) + 20)))
    return c


def drone_ref():
    now = Image.open(os.path.join(GAME, "lunar", "mother_drone.png")).convert("RGBA")
    came = Image.open(os.path.join(PACK, "lunar", "mother_drone.png")).convert("RGBA")
    a = H.on_magenta(now, 2, 16)
    d = ImageDraw.Draw(a)
    x, y, r = LENS
    d.ellipse([16 + (x - r) * 2, 16 + (y - r) * 2, 16 + (x + r) * 2, 16 + (y + r) * 2], outline=CYAN, width=2)
    b = H.on_magenta(came, 2, 16)
    return row([label(a, "The game's drone: the pose to keep (half sunk,\ncracked, crystal). Cyan: the lens, keep it there."),
                label(b, "What came back: the rocks round her have become\nfeet on legs, so she stands. Not this.")])


def strip_ref(name, n):
    """The prologue strip as the game has it: over the drone, then alone (what the file holds), 4 frames a row, 1x."""
    prop = Image.open(os.path.join(GAME, "lunar", "mother_drone.png")).convert("RGBA")
    strip = Image.open(os.path.join(GAME, "prologue", name + ".png")).convert("RGBA")
    fw = strip.width // n
    frames = [strip.crop((i * fw, 0, (i + 1) * fw, strip.height)) for i in range(n)]
    over, alone = [], []
    for i, f in enumerate(frames):
        o = prop.copy(); o.alpha_composite(f)
        over.append(label(H.on_magenta(o, 2, 8), "frame %d" % (i + 1), SMALL))
        alone.append(label(H.on_magenta(f, 2, 8), "frame %d" % (i + 1), SMALL))
    grid = lambda fs: column([row(fs[i:i + 4], 12) for i in range(0, len(fs), 4)], 12)
    return column([label(grid(over), "%s as the game has it, laid over the drone:" % name),
                   label(grid(alone), "The same frames alone, as the file holds them: light only, the rest empty.")], 36)


# ---------------------------------------------------------------- prompts

SHIP_TAIL = ("The nose points RIGHT, the engines at the left, seen straight from above. One ship only, on a flat solid "
             "magenta background (#FF00FF): no stars, no frame, no text, no signature, no glow spreading onto the "
             "background, no engine flames (the game adds them). Don't draw the cyan boxes or the red outline.")


def prompts():
    o = ["# Prompts: space art, fix round (5 Dec 2026)\n",
         "Each heading is the file name to save the picture as in `returns/`. Attach the pictures named under it from "
         "`refs/`, then paste the grey block. One new ChatGPT chat per batch.\n",
         "\n# Batch A: six hulls\n"]
    for sid, (colour, what) in PLATE_SHIPS.items():
        fac = faction(sid)
        txt = ("Fix a spaceship I drew for a game: %s (%s style: %s). The first attached picture (%s_hull_now.png) is "
               "the ship. Keep its design, colours and details, but it has a flat %s plate the shape of its rooms drawn "
               "behind it, which shows round its edges (outlined in red in the second picture, %s_fix.png, where the "
               "cyan boxes are the rooms; the third, %s_rooms.png, has the rooms at the ship's exact size, and its grey "
               "is the least the hull must cover). Remove that plate. Make the ship's own armour cover every cyan box "
               "completely, with some armour round each: where the hull is narrower or shorter than the rooms, widen "
               "or lengthen it, keeping its character. %s Nothing flat may show behind the ship.\n\n%s\n\n%s"
               % (who(sid), fac, H.FACTION[fac], sid, colour, sid, sid, what, H.STYLE, SHIP_TAIL))
        o.append("## %s_hull.png\n\n%s. Attach `refs/%s_hull_now.png`, `refs/%s_fix.png` and `refs/%s_rooms.png`.\n\n```\n%s\n```\n"
                 % (sid, who(sid), sid, sid, sid, txt))
    txt = ("Clean up a spaceship I drew for a game: the Terran patrol (Terran style: %s). The first attached picture "
           "(terran_patrol_hull_now.png) is the ship. Keep its design, colours, outline and layout, but its white "
           "plates are covered in blotches: mottled pink, lilac and grey patches, like a compressed photo (zoomed in the "
           "second picture, terran_patrol_fix.png). Redraw it with clean, flat shading: a few tones per plate, crisp "
           "bevels, deliberate panel lines, rivets and vents, no blotches or noise. White plates with Terran blue trim: "
           "make the lavender bands blue; keep the orange chevrons.\n\n%s\n\n%s" % (H.FACTION["Terran"], H.STYLE, SHIP_TAIL))
    o.append("## terran_patrol_hull.png\n\nThe Terran patrol. Attach `refs/terran_patrol_hull_now.png` and `refs/terran_patrol_fix.png`.\n\n```\n%s\n```\n" % txt)
    txt = ("A small fix to a spaceship I drew for a game: your fighter. The first attached picture (starter_hull_now.png) "
           "is the ship, and its look is approved: change nothing else. In the second picture (starter_fix.png) the "
           "cyan boxes are the rooms, and the cockpit's front corners (red) run past the nose. Broaden the nose just "
           "enough to cover them with armour.\n\n%s\n\n%s" % (H.STYLE, SHIP_TAIL))
    o.append("## starter_hull.png\n\n**Optional.** Your fighter. Attach `refs/starter_hull_now.png` and `refs/starter_fix.png`.\n\n```\n%s\n```\n" % txt)

    o.append("\n# Batch B: Chernobog repaints\n\nDo these after batch A. For the Ervani courier, Zaa'sh skiff and "
             "Terran patrol, attach your fixed hull from batch A instead of `<ship>_hull_now.png`.\n")
    for sid in REPAINTS:
        first = ("your fixed %s_hull.png from batch A" % sid) if sid in FIXED_FIRST else ("%s_hull_now.png" % sid)
        txt = ("Repaint this spaceship (the first attached picture, %s, which I drew for a game) as if Chernobog pirates "
               "had captured it and made it their own. Change the ship itself, not just its colours: don't lay a colour "
               "wash or a see-through band over it. Rust and gunmetal patches; welded plates over battle damage; crude "
               "red stripes and hazard paint painted onto the plates, following their shapes; spikes and trophies "
               "bolted on; a skull plate; scorch marks; mismatched replacement panels. Keep the same outline, size and "
               "layout (spikes and trophies may stick out past the edge a little), and the same quality as the "
               "original. The second attached picture (%s_repaint_fix.png) shows the hull, a repaint that was only a "
               "colour wash (not this), and the game's old repaint, for the kind of changes.\n\n%s\n\n%s"
               % (first, sid, H.STYLE, SHIP_TAIL))
        att = ("your fixed `%s_hull.png` from batch A" % sid) if sid in FIXED_FIRST else ("`refs/%s_hull_now.png`" % sid)
        o.append("## %s_hull_rabble.png\n\nThe %s, repainted by the Chernobog. Attach %s, then `refs/%s_repaint_fix.png`.\n\n```\n%s\n```\n"
                 % (sid, who(sid), att, sid, txt))

    o.append("\n# Batch C: event pictures\n\nAttach `refs/style_ships.png` (hulls from the new pack) to every prompt "
             "as well as the picture's own reference.\n")
    for name, title, what in EVENT_PACK.PICS:
        rules = EVENT_PACK.RULES.format(ref=name + "_event_ref.png")
        if name == "solar_flare":
            rules = rules.replace("One object only, centred on", "The star's limb on the right, the flare reaching left, on").replace(
                "no glow or haze spreading onto the background; lamps are lit but crisp", "only the star's own light fading into the magenta")
        o.append("## %s_event.png\n\n%s (%d &times; %d in the game). Attach `refs/style_ships.png` and `refs/%s_event_ref.png`.\n\n```\nDraw this for a game: %s.\n\n%s\n\n%s\n\n%s\n```\n"
                 % (name, title, EVENT_SIZE[name][0], EVENT_SIZE[name][1], name, title, what, EVENT_PACK.STYLE, rules))

    o.append("\n# Batch D (optional): the Mother-Drone\n\nOnly if Zachary wants her redrawn; the current drone already "
             "lines up with its light, its beam and the music. These three files go straight into the game, so save "
             "them at the sizes given, on a transparent background.\n")
    o.append("## mother_drone.png\n\nFor `art/lunar/mother_drone.png`. Attach `refs/mother_drone_fix.png`.\n\n```\n"
             "Draw the Mother-Drone for a top-down pixel-art game's cavern map, 312 x 192 pixels (13 x 8 tiles of 24 "
             "pixels), seen from above at the same slight angle as the left picture in mother_drone_fix.png, in the same "
             "pixel style. A dying machine of a people older than anyone, lying half sunk in dark basalt: only the top "
             "of it shows, the rock heaped round its sides. Its shell is seamless silver, shaped like a sleeping seed: "
             "blunt at the left end, drawn out to the right, where the tail has broken open and a crown of violet "
             "crystal grows out of it. Raised ribs, a channel of engraved glyphs along its side, dark veins, cracks "
             "across the top of the shell with violet crystals grown up through them, crystal columns round it. She "
             "lies in the rock: no legs, no feet, nothing bolted or welded. On the blunt left end, an "
             "aperture lens facing left, shut and dark, centred at (58, 84) and 34 pixels across, ringed with aperture "
             "blades. Transparent background.\n```\n")
    o.append("## mother_drone_wake.png\n\nFor `art/prologue/mother_drone_wake.png`. Attach your new `mother_drone.png` and `refs/mother_drone_wake_ref.png`.\n\n```\n"
             "Draw the light for the moment the Mother-Drone (the first attached picture) wakes: a horizontal strip of 8 "
             "frames of 312 x 192 pixels (2496 x 192 in all), played once at 5 frames a second over the drone, lined up "
             "with it pixel for pixel. Light only: each frame holds only the lit veins, the lens and the crystals that "
             "glow, and is transparent everywhere else. Gold light runs out along the veins from the lens to the tail "
             "over the 8 frames; the lens blades turn and the iris opens by frame 6, glowing; the crystals catch the "
             "light in frames 6 to 8. mother_drone_wake_ref.png shows how the game's current strip does it, over the "
             "drone and alone.\n```\n")
    o.append("## mother_drone_pulse.png\n\nFor `art/prologue/mother_drone_pulse.png`. Attach your new `mother_drone.png` and `refs/mother_drone_pulse_ref.png`.\n\n```\n"
             "Draw the light for the Mother-Drone (the first attached picture) while she speaks: a horizontal strip of 6 "
             "frames of 312 x 192 pixels (1872 x 192 in all), looping at 8 frames a second over the drone, lined up "
             "with it pixel for pixel. Light only, transparent everywhere else: the veins lit gold with a brighter band "
             "running along them from the lens to the tail, the crystals shimmering one after another, the lens open "
             "and its blades turning a step. The last frame flows back into the first. mother_drone_pulse_ref.png shows "
             "the game's current strip, over the drone and alone.\n```\n")
    return "\n".join(o)


def skiff_ref():
    k, pad = 2, 24
    im = H.on_magenta(pack("zaash_skiff"), k, pad)
    boxes(im, "zaash_skiff", k, pad)
    return label(im, "Zaa'sh skiff (optional): keep the style, the plates, the bronze bands and no bells or banners, but "
                     "slimmer and longer instead of a round gourd. It must still cover every cyan box.")


def repaint_now_ref(sid):
    return label(H.on_magenta(pack(sid, "hull_rabble.png"), 2, 16),
                 "%s, Chernobog repaint as it is now: keep its pirate details, on the fixed outline." % who(sid))


def prompts2():
    o = ["# Prompts: space art, fix round 2 (6 Dec 2026)\n",
         "Each heading is the file name to save the picture as in `returns/`. Attach the pictures named under it from "
         "`refs/`, then paste the grey block.\n", "\n# Plates\n"]
    for sid, (colour, what) in PLATE_SHIPS.items():
        fac = faction(sid)
        txt = ("Fix a spaceship I drew for a game: %s (%s style: %s). The first attached picture (%s_hull_now.png) is "
               "the ship. Keep its design, colours and details, but it has a flat %s plate the shape of its rooms drawn "
               "behind it, which shows round its edges (outlined in red in the second picture, %s_fix.png, where the "
               "cyan boxes are the rooms; the third, %s_rooms.png, has the rooms at the ship's exact size, and its grey "
               "is the least the hull must cover). Remove that plate. Make the ship's own armour cover every cyan box "
               "completely, with some armour round each: where the hull is narrower or shorter than the rooms, widen "
               "or lengthen it, keeping its character. %s Nothing flat may show behind the ship.\n\n%s\n\n%s"
               % (who(sid), fac, H.FACTION[fac], sid, colour, sid, sid, what, H.STYLE, SHIP_TAIL))
        o.append("## %s_hull.png\n\n%s. Attach `refs/%s_hull_now.png`, `refs/%s_fix.png` and `refs/%s_rooms.png`.\n\n```\n%s\n```\n"
                 % (sid, who(sid), sid, sid, sid, txt))
    txt = ("Repaint this spaceship (the first attached picture, my fixed arachnay_weaver_hull.png) as the Chernobog "
           "pirates' captured copy, exactly as the second attached picture (arachnay_weaver_rabble_now.png) does it: the "
           "same skulls, spikes, patches, stripes and scorch marks, moved onto the new outline. Same outline, size and "
           "layout as the fixed hull; spikes and trophies may stick out past the edge a little.\n\n%s\n\n%s"
           % (H.STYLE, SHIP_TAIL))
    o.append("## arachnay_weaver_hull_rabble.png\n\nAfter the weaver's fixed hull. Attach your new `arachnay_weaver_hull.png`, "
             "then `refs/arachnay_weaver_rabble_now.png`.\n\n```\n%s\n```\n" % txt)
    txt = ("Reshape a spaceship I drew for a game: the Zaa'sh skiff (Zaa'sh style, but no bells, banners or shrine "
           "mast). The first attached picture (zaash_skiff_hull_now.png) is the ship. Keep its colours, bone-white "
           "plates, bronze bands, rivets, two engines and the cockpit glass at the nose, but make it slimmer and longer "
           "instead of a round gourd; a gentle waist is fine. In the second picture (zaash_skiff_fix.png) the cyan boxes "
           "are its rooms: the new hull must still cover every one, with some armour round each, on the same %d x %d "
           "canvas.\n\n%s\n\n%s" % (pack("zaash_skiff").size + (H.STYLE, SHIP_TAIL)))
    o.append("\n# Optional: a slimmer skiff\n\n## zaash_skiff_hull.png\n\nAttach `refs/zaash_skiff_hull_now.png` and "
             "`refs/zaash_skiff_fix.png`. If you redo it, redo its repaint too (`zaash_skiff_hull_rabble.png`), "
             "keeping its pirate details on the new outline.\n\n```\n%s\n```\n" % txt)
    return "\n".join(o)


def main2():
    refs = {}
    for sid in PLATE_SHIPS:
        refs["%s_fix.png" % sid] = plate_ref(sid)
        refs["%s_rooms.png" % sid] = rooms_template(sid)
        refs["%s_hull_now.png" % sid] = H.on_magenta(pack(sid), 2, 24)
    refs["arachnay_weaver_rabble_now.png"] = repaint_now_ref("arachnay_weaver")
    refs["zaash_skiff_hull_now.png"] = H.on_magenta(pack("zaash_skiff"), 2, 24)
    refs["zaash_skiff_fix.png"] = skiff_ref()
    with zipfile.ZipFile(OUT, "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("README.md", open(os.path.join(ROOT, "docs", "SPACE_ART_FIX_ROUND2.md")).read())
        z.writestr("PROMPTS.md", prompts2())
        for n, im in sorted(refs.items()):
            z.writestr("refs/" + n, png(im))
        z.writestr("returns/PUT_CHATGPT_PICTURES_HERE.txt", "Save each picture here under the exact name from its heading in PROMPTS.md.\n")
    print("wrote", OUT, "with", len(refs), "references")


# ---------------------------------------------------------------- build

def main():
    refs = {}
    for sid in PLATE_SHIPS:
        refs["%s_fix.png" % sid] = plate_ref(sid)
        refs["%s_rooms.png" % sid] = rooms_template(sid)
    for sid in set(PLATE_SHIPS) | {"terran_patrol", "starter"} | set(REPAINTS):
        refs["%s_hull_now.png" % sid] = H.on_magenta(pack(sid), 2, 24)
    refs["terran_patrol_fix.png"] = blotch_ref()
    refs["starter_fix.png"] = cockpit_ref()
    for sid in REPAINTS:
        refs["%s_repaint_fix.png" % sid] = repaint_ref(sid)
    refs["style_ships.png"] = style_sheet()
    for name, _t, _w in EVENT_PACK.PICS:
        refs["%s_event_ref.png" % name] = EVENT_PACK.on_magenta(Image.open(os.path.join(GAME, "ships", "events", name + ".png")).convert("RGBA"))
    refs["mother_drone_fix.png"] = drone_ref()
    refs["mother_drone_wake_ref.png"] = strip_ref("mother_drone_wake", 8)
    refs["mother_drone_pulse_ref.png"] = strip_ref("mother_drone_pulse", 6)
    with zipfile.ZipFile(OUT, "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("README.md", open(os.path.join(ROOT, "docs", "SPACE_ART_FIX_HANDOFF.md")).read())
        z.writestr("PROMPTS.md", prompts())
        for n, im in sorted(refs.items()):
            z.writestr("refs/" + n, png(im))
        z.writestr("returns/PUT_CHATGPT_PICTURES_HERE.txt", "Save each picture here under the exact name from its heading in PROMPTS.md.\n")
    print("wrote", OUT, "with", len(refs), "references")


if __name__ == "__main__":
    main2() if ROUND2 else main()
