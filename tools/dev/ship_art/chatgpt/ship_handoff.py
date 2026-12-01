"""Builds the ChatGPT art handoff for ships, weapons and battle animations, and a catalog page of what's in the
game now (30 Nov 2026).

    python3 tools/dev/ship_art/chatgpt/ship_handoff.py [out.zip] [catalog_dir]

Zachary: "i want to redo ships and weapons and animations make a handoff and html of what we have so far for
chatgpt to update art". The pack has the instructions (docs/SHIP_ART_CHATGPT_HANDOFF.md), one prompt per picture in
batches, each picture's current version as its reference (hulls with the room grid they must cover), and the
catalog. What comes back goes through tools/dev/ship_art/chatgpt/ship_import.py.
"""
import io, os, re, sys, zipfile, html
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "..", ".."))
SHIPS_DIR = os.path.join(ROOT, "art", "ships")
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "Echo_Landing_Ships_ChatGPT_Handoff.zip")
CAT = sys.argv[2] if len(sys.argv) > 2 else None
MAGENTA = (255, 0, 255, 255)
CELL = 48                                   # art pixels per room cell

SRC = open(os.path.join(ROOT, "scripts", "ship_data.gd")).read()

# ---------------------------------------------------------------- what's in the game

FACTION = {
    "Terran": "white hull, orange or blue trim, 45-degree armour plates, clean and by the book",
    "Chernobog": "rust and gunmetal, welded patches, red stripes, spikes and trophies, crude and patched",
    "Zaa'sh": "bone-white and bronze, ribbed like a carapace, small bells and banners, a shrine mast",
    "Collective": "green-grey, utilitarian, bolted-together modules that don't quite match",
    "Moogli": "rounded, cheerful colours, cargo racks and hanging goods",
    "Scyldar": "smooth and finned, teal and coral, like something from the sea",
    "Vuultam": "a living ship: greenhouse domes, vines and leaves over a pale hull",
    "Ervani": "a fast courier: sleek warm tan and red, long nose, swept fins",
    "Arachnay": "a weaver's ship: dark violet and silver, many-legged struts, silk-like cables",
}
SHIPS = [   # id, who, faction, what it should look like (Claude, from docs/SHIP_ART_UI.md and the current art)
    ("starter", "Your fighter", "Terran", "a single-seat fighter: plane wings with an orange band, two engine pods out behind, a long teal canopy over the cockpit at the nose, guns on housings near the wing tips"),
    ("covered_fighter", "The covered fighter (your bigger ship)", "Terran", "your first bigger ship, found under a tarp in the bay: a broader fighter-gunship with a walkable crew deck, two engines, four gun housings"),
    ("rabble_cutter", "Chernobog cutter", "Chernobog", "a small patched raider, spiky, red stripes, the first fight"),
    ("loyalist_gunship", "Loyalist gunship", "Chernobog", "a Chernobog cutter variant bristling with more guns"),
    ("ivan_flagship", "Ivan's flagship (boss)", "Chernobog", "big and ugly, armour slabs welded on, trophies, a heavy gun mount on the nose for his overcharged cannon"),
    ("ana_corsair", "Ana's corsair (boss)", "Chernobog", "sleek and fast, a navigator's ship: big engines, small guns, dark with a red streak"),
    ("terran_patrol", "Terran patrol", "Terran", "clean white and blue, sponsons top and bottom, by the book"),
    ("zaash_skiff", "Zaa'sh skiff", "Zaa'sh", "a pilgrim or duellist's skiff, ribbed bone hull, bronze fittings, a shrine mast"),
    ("collective_freighter", "Collective freighter", "Collective", "patched cargo modules, green-grey, mismatched, a convoy or distress ship"),
    ("moogli_trader", "Moogli trader (the stores)", "Moogli", "round, cargo pods and racks of goods, bright colours"),
    ("scyldar_lantern", "Scyldar lantern ship", "Scyldar", "a sea-creature shape with a glowing lure like an angler fish"),
    ("vuultam_garden", "Vuultam garden ship", "Vuultam", "a ship that is half greenhouse"),
    ("ervani_courier", "Ervani courier", "Ervani", "a fast mail courier"),
    ("arachnay_weaver", "Arachnay weaver", "Arachnay", "a weaver's ship"),
    ("pirate_stronghold", "Pirate stronghold", "Chernobog", "a small asteroid base with turrets, docks and welded hab modules"),
    ("rabble_nest", "The Nest (the Rabble's base)", "Chernobog", "the Chernobog's main asteroid fortress: a big hollowed rock with gun towers, hangars, wrecks lashed on as armour"),
]
WEAPONS = []
_w = SRC[SRC.find("const WEAPONS"):SRC.find("const WEAPONS") + 9000]
for m in re.finditer(r'\n\t"(\w+)": \{[^\n]*"name": "([^"]+)"', _w):
    if os.path.exists(os.path.join(SHIPS_DIR, "weapons", m.group(1) + ".png")):
        about = re.search(r'"about": "([^"]+)"', _w[m.end():m.end() + 900])
        WEAPONS.append((m.group(1), m.group(2), about.group(1) if about else ""))
GUN_LOOK = {
    "burst_laser": "a compact twin-barrel laser, orange-red charge lights, Terran white and grey",
    "rabble_laser": "a crude welded laser, a single stubby barrel, green charge lights, rusted",
    "heavy_laser": "a long single heavy barrel with cooling fins, red charge lights",
    "missile_launcher": "a boxy launcher with a missile tube, a yellow-tipped missile visible in the breech",
    "cutting_beam": "a slim beam emitter with a lens at the tip, red-orange glow",
    "heavy_beam": "a big beam emitter with a wide lens and capacitor rings, yellow glow",
    "twin_missile": "a launcher with two tubes side by side",
    "ion_blast": "an ion cannon with coils down the barrel, blue crackling glow",
    "toxin_dart": "a thin dart gun with a green gas canister on top",
    "fire_beam": "a beam emitter with a heat-glowing nozzle, orange flame glow",
    "flak_cannon": "a short wide-mouthed cannon with three bores, ammo drum",
    "chain_laser": "a rotary laser with several barrels round a drum, red glow",
    "ivan_cannon": "Ivan's overcharged cannon: huge, ugly, welded, a gold slug glowing in the breech",
}
FX = [("fire", 4, 24, "one small fire, looping: flames licking up, for a burning room cell"),
      ("smoke", 4, 24, "light smoke rising, looping, for a damaged room"),
      ("hit", 6, 48, "a shot hitting a ship's hull: a bright flash, a fireball, flying debris, a puff of smoke fading out")]


def ship_info(sid):
    m = re.search(r'"art": "res://art/ships/%s/hull\.png"' % sid, SRC)
    if not m:
        return None
    seg = SRC[max(0, m.start() - 600):m.start() + 4000]
    pre = SRC[max(0, m.start() - 600):m.start()]
    size = re.findall(r'"size": Vector2\((\d+), (\d+)\)', pre + SRC[m.start():m.start() + 200])[-1]
    rooms = re.findall(r'\{"id": "(\w+)", "label": "([^"]+)", "sys": "(\w*)", "cells": Rect2i\((\d+), (\d+), (\d+), (\d+)\)\}',
                       SRC[m.start():SRC.find('"doors"', m.start())])
    return {"cells": (int(size[0]) // 24, int(size[1]) // 24), "rooms": rooms}


# ---------------------------------------------------------------- pictures

def png(im):
    b = io.BytesIO(); im.save(b, "PNG"); return b.getvalue()


def on_magenta(im, k=2, pad=24):
    big = im.resize((im.width * k, im.height * k), Image.NEAREST)
    bg = Image.new("RGBA", (big.width + pad * 2, big.height + pad * 2), MAGENTA)
    alpha = big.split()[3].point(lambda v: 255 if v > 40 else 0)
    flat = Image.new("RGBA", big.size, MAGENTA); flat.alpha_composite(big)
    bg.paste(flat, (pad, pad), alpha)
    return bg


def grid_ref(sid):
    """The hull with its room grid on top: where the rooms are (they're cut into the hull in the game), labelled."""
    hull = Image.open(os.path.join(SHIPS_DIR, sid, "hull.png")).convert("RGBA")
    info = ship_info(sid)
    k = 2
    im = on_magenta(hull, k, 24)
    d = ImageDraw.Draw(im)
    for (rid, label, sys_, cx, cy, cw, ch) in info["rooms"]:
        x0, y0 = 24 + int(cx) * CELL * k, 24 + int(cy) * CELL * k
        x1, y1 = x0 + int(cw) * CELL * k, y0 + int(ch) * CELL * k
        d.rectangle([x0, y0, x1 - 1, y1 - 1], outline=(0, 255, 255, 255), width=3)
        d.text((x0 + 6, y0 + 4), label, fill=(0, 255, 255, 255))
    return im


def strip_frames(path, n):
    im = Image.open(path).convert("RGBA")
    w = im.width // n
    return [im.crop((i * w, 0, (i + 1) * w, im.height)) for i in range(n)]


def strip_ref(path, n, k=4):
    frames = strip_frames(path, n)
    fw, fh = frames[0].size
    out = Image.new("RGBA", ((fw * k + 24) * n + 24, fh * k + 48), MAGENTA)
    for i, f in enumerate(frames):
        big = f.resize((fw * k, fh * k), Image.NEAREST)
        out.paste(big, (24 + i * (fw * k + 24), 24), big.split()[3].point(lambda v: 255 if v > 40 else 0))
    return out


def gib_sheet(sid, prefix="gib"):
    files = sorted(f for f in os.listdir(os.path.join(SHIPS_DIR, sid)) if re.match(prefix + r"_\d+\.png$", f))
    if not files:
        return None
    hull = Image.open(os.path.join(SHIPS_DIR, sid, "hull.png"))
    out = Image.new("RGBA", (hull.width * 2 + 60, hull.height * 2 + 60), (14, 16, 24, 255))
    import math
    for i, f in enumerate(files):
        g = Image.open(os.path.join(SHIPS_DIR, sid, f)).convert("RGBA")
        bb = g.getbbox()
        if not bb:
            continue
        cx, cy = (bb[0] + bb[2]) / 2 - hull.width / 2, (bb[1] + bb[3]) / 2 - hull.height / 2
        n = math.hypot(cx, cy) or 1
        out.alpha_composite(g, (int(hull.width / 2 + 30 + cx / n * 26), int(hull.height / 2 + 30 + cy / n * 26)))
    return out


# ---------------------------------------------------------------- prompts

STYLE = ("High-resolution pixel art in the style of FTL: Faster Than Light's ships, seen straight from above, lit "
         "from the top left. Crisp pixels with no blur and no painterly strokes. Real depth: bright upper edges, darker "
         "lower edges, a cast shadow under every raised part, armour plates with seams, rivets, vents, hatches, "
         "antennae, small greebles, scuffs and grime.")
SHIP_RULES = ("The nose points RIGHT, the engines at the left. One ship only, on a flat solid magenta background "
              "(#FF00FF): no stars, no frame, no text, no signature, no glow spreading onto the background, no "
              "engine flames (the game adds them). Show the OUTSIDE of the hull, rooms covered. Keep the outline and "
              "proportions of the attached reference ({ref}): the cyan boxes are the rooms, which the game cuts into "
              "the hull, so the hull must cover every box completely with some armour round them. Don't draw the "
              "boxes.")
GUN_RULES = ("A ship's gun turret seen straight from above, barrel pointing RIGHT, its mount on the left middle. "
             "Draw a horizontal strip of exactly 6 frames of the same gun, evenly spaced, left to right: 1 idle, "
             "2 charging (a few charge lights lit), 3 charging (more lit), 4 ready (all lights lit, a glow on the "
             "barrel), 5 firing (muzzle flash, barrel kicked back a little), 6 recoil (settling back). The gun must "
             "be identical in every frame except the lights, flash and recoil. Flat solid magenta background "
             "(#FF00FF), nothing else, no text. Keep the shape of the attached reference ({ref}).")
STORE_RULES = ("A store icon: the same gun on its own, angled a little, chunky, with a dark outline, filling a square. "
               "Flat solid magenta background (#FF00FF), nothing else, no text. Match the turret you just drew.")
FX_RULES = ("A battle effect for a top-down space game, seen from above. Draw a horizontal strip of exactly {n} "
            "frames, evenly spaced, left to right, each frame the same size: {what}. Bright, readable at small size, "
            "crisp pixel art like FTL's effects. Flat solid magenta background (#FF00FF), nothing else, no text. "
            "{loop}Keep the size and feel of the attached reference ({ref}).")


def prompts():
    out = ["# Prompts: ships, weapons and battle animations\n",
           "Attach to every prompt the picture's reference from `refs/` (named under each heading). Paste the grey block. "
           "Save what comes back in `returns/` under the heading's file name. One new ChatGPT chat per batch.\n"]
    out.append("\n# Batch A: test set\n\nDo these first and check them in the game before the rest: your fighter, the Chernobog cutter, the burst laser and the hit effect.\n")
    order = [("A", ["starter", "rabble_cutter"], ["burst_laser"], ["hit"])]
    rest_ships = [s for s in SHIPS if s[0] not in ("starter", "rabble_cutter")]
    story = lambda s: s[2] == "Chernobog" or s[0] == "covered_fighter"
    batches = [("B", "Story and Chernobog ships", [s[0] for s in rest_ships if story(s)], [], []),
               ("C", "Culture ships", [s[0] for s in rest_ships if not story(s)], [], []),
               ("D", "Weapons and store icons", [], [w[0] for w in WEAPONS if w[0] != "burst_laser"], []),
               ("E", "Effects and shots", [], [], ["fire", "smoke"])]

    def ship_block(sid):
        who, fac, look = next((s[1], s[2], s[3]) for s in SHIPS if s[0] == sid)
        info = ship_info(sid)
        c = info["cells"]
        txt = ("Draw a spaceship for a game: %s.\n\nIt looks like: %s. Faction style (%s): %s.\n\nIt's %d by %d room "
               "cells (about twice as long as it is tall if that's its shape); the rooms inside are: %s.\n\n%s\n\n%s"
               % (who, look, fac, FACTION[fac], c[0], c[1], ", ".join(r[1] for r in info["rooms"]), STYLE,
                  SHIP_RULES.format(ref=sid + "_ref.png")))
        return "## %s_hull.png\n\n%s. Attach `refs/%s_ref.png`.\n\n```\n%s\n```\n" % (sid, who, sid, txt)

    def gun_block(wid):
        name, about = next((w[1], w[2]) for w in WEAPONS if w[0] == wid)
        txt = "Draw a ship's weapon for a game: %s (%s). It looks like: %s.\n\n%s\n\n%s" % (
            name, about, GUN_LOOK.get(wid, name), STYLE, GUN_RULES.format(ref=wid + "_ref.png"))
        s = "## %s_weapon.png\n\n%s, 6 frames. Attach `refs/%s_ref.png`.\n\n```\n%s\n```\n" % (wid, name, wid, txt)
        s += "\n## %s_store.png\n\n%s, store icon, in the same chat. Attach `refs/%s_store_ref.png`.\n\n```\n%s\n```\n" % (
            wid, name, wid, STORE_RULES)
        return s

    def fx_block(fid):
        n, size, what = next((f[1], f[2], f[3]) for f in FX if f[0] == fid)
        loop = "The last frame must flow back into the first (it loops). " if fid in ("fire", "smoke") else ""
        txt = FX_RULES.format(n=n, what=what, loop=loop, ref=fid + "_ref.png")
        return "## %s_fx.png\n\nThe %s effect, %d frames. Attach `refs/%s_ref.png`.\n\n```\n%s\n```\n" % (fid, fid, n, fid, txt)

    for sid in order[0][1]:
        out.append(ship_block(sid))
    out.append(gun_block("burst_laser"))
    out.append(fx_block("hit"))
    for key, title, ships, guns, fxs in batches:
        out.append("\n# Batch %s: %s\n" % (key, title))
        for sid in ships:
            out.append(ship_block(sid))
        for wid in guns:
            out.append(gun_block(wid))
        for fid in fxs:
            out.append(fx_block(fid))
    out.append("\n## missile_shot.png\n\nThe missile in flight. Attach `refs/missile_ref.png`.\n\n```\nDraw a small ship-to-ship missile for a game, seen from above, flying RIGHT: a slim body, fins at the back, a yellow tip, no flame (the game adds it). %s Flat solid magenta background (#FF00FF), nothing else, no text.\n```\n" % STYLE)
    out.append("\n## pod_shot.png\n\nA boarding pod in flight (yours). Attach `refs/pod_ref.png`.\n\n```\nDraw a boarding pod for a game, seen from above, flying RIGHT: a stubby armoured capsule with a drill or clamp nose and small thrusters at the back. Terran white and orange. %s Flat solid magenta background (#FF00FF), nothing else, no text.\n```\n" % STYLE)
    out.append("\n## pod_rabble_shot.png\n\nA Chernobog boarding pod. Attach `refs/pod_rabble_ref.png`.\n\n```\nDraw a Chernobog boarding pod for a game, seen from above, flying RIGHT: the same kind of stubby capsule, rusted and patched, red stripes, a crude drill nose. %s Flat solid magenta background (#FF00FF), nothing else, no text.\n```\n" % STYLE)
    return "\n".join(out)


# ---------------------------------------------------------------- the catalog page

def catalog(files):
    """files: dict path-in-site -> PIL image. Returns index.html."""
    def img(path, im, cls="", scale=2):
        files[path] = im
        return '<img class="%s" src="%s" width="%d" height="%d" alt="">' % (cls, path, im.width * scale, im.height * scale)

    def anim(path, im, n, scale, dur):
        files[path] = im
        fw, fh = im.width // n, im.height
        name = re.sub(r"\W", "_", path)
        return ('<div class="anim" style="width:%dpx;height:%dpx;background-image:url(%s);background-size:%dpx %dpx;'
                'animation:%s %.2fs steps(%d) infinite"></div><style>@keyframes %s{to{background-position:-%dpx 0}}</style>'
                % (fw * scale, fh * scale, path, im.width * scale, fh * scale, name, dur, n, name, im.width * scale))

    h = []
    h.append("<section><h2>Ships</h2><p class='lede'>Each ship: the hull (outside), the Chernobog repaint where it has one, the cut-away "
             "(rooms and consoles, drawn by Claude's tools from the hull and the room layout), and the pieces it breaks into. "
             "Art is at 48 art pixels per room cell and shown here at 1x.</p>")
    for sid, who, fac, look in SHIPS:
        d = os.path.join(SHIPS_DIR, sid)
        info = ship_info(sid)
        hull = Image.open(os.path.join(d, "hull.png")).convert("RGBA")
        h.append("<article class='ship'><header><h3>%s</h3><span class='tag'>%s</span><span class='meta'>%s &middot; %d &times; %d cells &middot; %d &times; %d px</span></header><div class='row'>"
                 % (html.escape(who), html.escape(fac), sid, info["cells"][0], info["cells"][1], hull.width, hull.height))
        h.append("<figure>%s<figcaption>hull.png</figcaption></figure>" % img("img/%s_hull.png" % sid, hull, scale=1))
        if os.path.exists(os.path.join(d, "hull_rabble.png")):
            h.append("<figure>%s<figcaption>hull_rabble.png (Chernobog repaint)</figcaption></figure>" % img("img/%s_hull_rabble.png" % sid, Image.open(os.path.join(d, "hull_rabble.png")).convert("RGBA"), scale=1))
        inside = Image.open(os.path.join(d, "interior.png")).convert("RGBA")
        h.append("<figure>%s<figcaption>interior.png</figcaption></figure>" % img("img/%s_interior.png" % sid, inside, scale=1))
        g = gib_sheet(sid)
        if g:
            h.append("<figure>%s<figcaption>gib_N.png, drifting apart</figcaption></figure>" % img("img/%s_gibs.png" % sid, g, scale=1))
        h.append("</div><p class='rooms'>Rooms: %s</p></article>" % html.escape(", ".join("%s (%sx%s)" % (r[1], r[5], r[6]) for r in info["rooms"])))
    h.append("</section>")

    h.append("<section><h2>Weapons</h2><p class='lede'>Each gun is a strip of 6 frames (idle, charging, charging, ready, "
             "firing, recoil), played here on a loop at 4x, with its 48 &times; 48 store icon.</p><div class='grid'>")
    for wid, name, about in WEAPONS:
        strip = Image.open(os.path.join(SHIPS_DIR, "weapons", wid + ".png")).convert("RGBA")
        h.append("<div class='card'><h4>%s</h4>%s<div class='still'>%s%s</div><p>%s</p></div>" % (
            html.escape(name), anim("img/w_%s.png" % wid, strip, 6, 4 if strip.height <= 24 else 3, 1.6),
            img("img/w_%s_strip.png" % wid, strip, cls="strip", scale=1),
            img("img/s_%s.png" % wid, Image.open(os.path.join(SHIPS_DIR, "store", wid + ".png")).convert("RGBA"), cls="icon", scale=2)
            if os.path.exists(os.path.join(SHIPS_DIR, "store", wid + ".png")) else "", html.escape(about)))
    h.append("</div></section>")

    h.append("<section><h2>Effects and shots</h2><div class='grid'>")
    for fid, n, size, what in FX:
        im = Image.open(os.path.join(SHIPS_DIR, "fx", fid + ".png")).convert("RGBA")
        h.append("<div class='card'><h4>%s</h4>%s<p>%d frames of %d &times; %d. %s</p></div>" % (
            fid, anim("img/fx_%s.png" % fid, im, n, 6 if size == 24 else 3, 0.6 if fid != "hit" else 0.7), n, size, size, html.escape(what)))
    mis = Image.open(os.path.join(SHIPS_DIR, "shots", "missile.png")).convert("RGBA")
    h.append("<div class='card'><h4>missile</h4>%s<p>3 frames of 16 &times; 8; the flame flickers.</p></div>" % anim("img/shot_missile.png", mis, 3, 8, 0.3))
    for pid in ("pod", "pod_rabble"):
        h.append("<div class='card'><h4>%s</h4>%s<p>A boarding pod in flight.</p></div>" % (pid, img("img/shot_%s.png" % pid, Image.open(os.path.join(SHIPS_DIR, "shots", pid + ".png")).convert("RGBA"), scale=3)))
    h.append("<div class='card'><h4>lasers and beams</h4><p>Drawn by the game in code: a bright bolt in the weapon's colour, and beams as a cutting line. Not pictures.</p></div>")
    h.append("</div></section>")

    h.append("<section><h2>Crew</h2><p class='lede'>Crew sheets: 48 &times; 48 frames, 4 across, 12 rows. Shown: walking down, working a console, repairing. Not in this pack (characters have their own handoff).</p><div class='grid'>")
    for f in sorted(os.listdir(os.path.join(SHIPS_DIR, "crew"))):
        sheet = Image.open(os.path.join(SHIPS_DIR, "crew", f)).convert("RGBA")
        rows = ""
        for r in (0, 4, 7):
            rows += anim("img/crew_%s_%d.png" % (f[:-4], r), sheet.crop((0, r * 48, 192, r * 48 + 48)), 4, 2, 0.8)
        h.append("<div class='card crew'><h4>%s</h4><div class='rowa'>%s</div></div>" % (f[:-4], rows))
    h.append("</div></section>")

    h.append("<section><h2>Event pictures</h2><p class='lede'>The space events with no ship (their own ChatGPT pack).</p><div class='row'>")
    for f in sorted(os.listdir(os.path.join(SHIPS_DIR, "events"))):
        if f.endswith(".png"):
            im = Image.open(os.path.join(SHIPS_DIR, "events", f)).convert("RGBA")
            h.append("<figure>%s<figcaption>%s</figcaption></figure>" % (img("img/ev_%s" % f, im, scale=1), f))
    h.append("</div></section>")

    h.append("<section><h2>Backdrops</h2><div class='row'>")
    for f in sorted(os.listdir(os.path.join(SHIPS_DIR, "backdrops"))):
        if f.endswith(".png"):
            im = Image.open(os.path.join(SHIPS_DIR, "backdrops", f)).convert("RGB")
            im.thumbnail((360, 200))
            h.append("<figure>%s<figcaption>%s</figcaption></figure>" % (img("img/bd_%s" % f.replace(" ", "_"), im, scale=1), f))
    h.append("</div></section>")

    style = """
:root{--bg:#10131b;--panel:#181c27;--line:#2a3142;--ink:#e8e4d8;--mute:#8e93a3;--accent:#e8832a;--cyan:#5fd8e8}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--ink);font:15px/1.5 system-ui,-apple-system,Segoe UI,sans-serif}
header.top{padding:40px 48px 24px;border-bottom:1px solid var(--line)}header.top h1{margin:0;font-size:30px;letter-spacing:.5px}
header.top p{margin:8px 0 0;color:var(--mute);max-width:820px}
nav{position:sticky;top:0;background:rgba(16,19,27,.94);border-bottom:1px solid var(--line);padding:10px 48px;z-index:5}
nav a{color:var(--mute);text-decoration:none;margin-right:22px;font-size:14px}nav a:hover{color:var(--accent)}
section{padding:28px 48px;border-bottom:1px solid var(--line)}h2{margin:0 0 6px;font-size:22px;color:var(--accent)}
.lede{color:var(--mute);margin:0 0 18px;max-width:900px}
.ship{background:var(--panel);border:1px solid var(--line);margin:0 0 18px;padding:16px}
.ship header{display:flex;gap:12px;align-items:baseline;flex-wrap:wrap;margin-bottom:10px}.ship h3{margin:0;font-size:17px}
.tag{background:#2a3142;color:var(--cyan);font-size:12px;padding:2px 8px}.meta{color:var(--mute);font-size:13px}
.row{display:flex;gap:18px;flex-wrap:wrap;align-items:flex-end}figure{margin:0}figcaption{color:var(--mute);font-size:12px;margin-top:4px}
img{image-rendering:pixelated;display:block}.rooms{color:var(--mute);font-size:13px;margin:10px 0 0}
.grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(300px,1fr));gap:14px}
.card{background:var(--panel);border:1px solid var(--line);padding:14px}.card h4{margin:0 0 10px;font-size:15px}
.card p{color:var(--mute);font-size:13px;margin:10px 0 0}.still{display:flex;gap:12px;align-items:center;margin-top:10px;flex-wrap:wrap}
.strip{max-width:100%}.anim{image-rendering:pixelated;background-repeat:no-repeat}.rowa{display:flex;gap:10px}
"""
    nav = "<nav><a href='#'>Top</a>" + "".join("<a href='#s%d'>%s</a>" % (i, t) for i, t in enumerate(["Ships", "Weapons", "Effects", "Crew", "Events", "Backdrops"])) + "</nav>"
    body = "".join(h)
    for i in range(6):
        body = body.replace("<section>", "<section id='s%d'>" % i, 1)
    return ("<!DOCTYPE html><html lang='en'><head><meta charset='utf-8'><meta name='viewport' content='width=device-width,initial-scale=1'>"
            "<title>Echo Landing: ship art so far</title><style>%s</style></head><body><header class='top'><h1>Echo Landing: ship art so far</h1>"
            "<p>Every ship, weapon, battle animation, crew sheet, event picture and backdrop in the game on 30 Nov 2026, before the ChatGPT redraw. "
            "Animations play on a loop. Pixel art is shown without smoothing.</p></header>%s%s</body></html>" % (style, nav, body))


# ---------------------------------------------------------------- build

def main():
    files = {}
    page = catalog(files)
    if CAT:
        os.makedirs(os.path.join(CAT, "img"), exist_ok=True)
        open(os.path.join(CAT, "index.html"), "w").write(page)
        for p, im in files.items():
            im.save(os.path.join(CAT, p))
    with zipfile.ZipFile(OUT, "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("README.md", open(os.path.join(ROOT, "docs", "SHIP_ART_CHATGPT_HANDOFF.md")).read())
        z.writestr("PROMPTS.md", prompts())
        z.writestr("catalog/index.html", page)
        for p, im in files.items():
            z.writestr("catalog/" + p, png(im))
        for sid, *_ in SHIPS:
            z.writestr("refs/%s_ref.png" % sid, png(grid_ref(sid)))
        for wid, *_ in WEAPONS:
            z.writestr("refs/%s_ref.png" % wid, png(strip_ref(os.path.join(SHIPS_DIR, "weapons", wid + ".png"), 6, 3)))
            sp = os.path.join(SHIPS_DIR, "store", wid + ".png")
            if os.path.exists(sp):
                z.writestr("refs/%s_store_ref.png" % wid, png(on_magenta(Image.open(sp).convert("RGBA"), 6)))
        for fid, n, size, _ in FX:
            z.writestr("refs/%s_ref.png" % fid, png(strip_ref(os.path.join(SHIPS_DIR, "fx", fid + ".png"), n, 6 if size == 24 else 3)))
        z.writestr("refs/missile_ref.png", png(strip_ref(os.path.join(SHIPS_DIR, "shots", "missile.png"), 3, 8)))
        for pid in ("pod", "pod_rabble"):
            z.writestr("refs/%s_ref.png" % pid, png(on_magenta(Image.open(os.path.join(SHIPS_DIR, "shots", pid + ".png")).convert("RGBA"), 4)))
        z.writestr("returns/PUT_CHATGPT_PICTURES_HERE.txt", "Save each picture here under the exact name from its heading in PROMPTS.md.\n")
    print("wrote", OUT, "with", len(files), "catalog pictures")


if __name__ == "__main__":
    main()
