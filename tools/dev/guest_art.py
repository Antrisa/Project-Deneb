"""Hotel guests' walk sheets (30 Nov 2026): Zachary: "lets generate 10 random sprites of random races to see them".

Ten guests, each a 96 x 240 walk sheet like art/npc_<id>.png (4 facings across: down, up, left, right; 5 rows: stand,
contact A/B, passing A/B; 24 x 48 cells), written to art/guests/guest_01.png ... guest_10.png. Claude's stand-ins
until the artist draws real guests (on the Art Fix List):
  - Humans are put together from the character creator's layers (art/player/), with random clothes, hairstyles and
    colours, recoloured exactly as scripts/player_maker.gd does it.
  - The other races are residents of that race, recoloured so they read as strangers: the colours of the head
    (skin, fur, scales, hair, hats) get the race's kind of change, everything else (the clothes) a new colour.
    Ervani fur stays fox-like (browns, greys, creams); the others' skin can turn any colour.

Run from the repo root:  python3 -I tools/dev/guest_art.py   (the same guests every time: the seed is fixed)
It also writes /tmp/guests/preview.png, the ten standing side by side.
"""
import colorsys
import os
import random
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "art", "guests")
SEED = 3011
CELL = (24, 48)

# The guests: [race, how they're made]. "human" comes from the creator; anything else names the resident it's
# recoloured from.
GUESTS = [
    ["Human", "human"],
    ["Ervani", "saffi"],
    ["Moogli", "stu"],
    ["Zaa'sh", "tavrin"],
    ["Human", "human"],
    ["Scyldar", "garo"],
    ["Vuultam", "ilvessa"],
    ["Arachnay", "okko"],
    ["Ervani", "rusk"],
    ["Human", "human"],
]

# ------------------------------------------------------------------ humans, from the creator's layers

LAYERS = ["bottoms", "faces", "tops", "hair"]
PRIMARY = {"hair": "hairColor", "tops": "topColor", "bottoms": "bottomColor", "faces": "skinColor"}
DIVISOR = [140.0, 185.0, 150.0]
CHOICES = 10
PALETTES = {
    "hairColor": ["#82482e", "#492835", "#68452f", "#2b1d16", "#111418", "#8c5a2e", "#c98a3d", "#e8c36a", "#b5432e", "#d9d9df", "#5a6fb0", "#7a3f8f", "#3c8f6a", "#e07aa8"],
    "eyeColor": ["#42613a", "#45643d", "#54b7c4", "#3f6fb3", "#4c8f4a", "#7a5230", "#2e2a2a", "#8a8f99", "#b08a2e", "#8f4fb0"],
    "skinColor": ["#f5b88a", "#ce835e", "#efb583", "#f6d0b0", "#f0c6a0", "#e0a070", "#c68652", "#a5683c", "#7d4a2a", "#59341f"],
    "topColor": ["#58686a", "#b5603e", "#578d99", "#b5432e", "#3f6fb3", "#4c8f4a", "#d0a030", "#7a3f8f", "#d9d9df", "#30343c", "#c96a2e", "#e07aa8"],
    "bottomColor": ["#51454b", "#506063", "#657081", "#30343c", "#6b4a2e", "#3f5a8a", "#4a6a4a", "#8a8f99", "#7a2e2e", "#c9b38a"],
}
# Guests travel in their good clothes: no light armour or mechanic's coveralls.
GUEST_TOPS = [0, 1, 2, 4, 5, 6, 8, 9]


def hex_rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def tinted(layer, look):
    art = Image.open(os.path.join(ROOT, "art", "player", layer + ".png")).convert("RGBA")
    mask = Image.open(os.path.join(ROOT, "art", "player", layer + "_mask.png")).convert("RGBA")
    height = art.height // CHOICES
    choice = look[layer]
    box = (0, choice * height, art.width, (choice + 1) * height)
    art, mask = art.crop(box), mask.crop(box)
    targets = [hex_rgb(look[PRIMARY[layer]]), hex_rgb(look["skinColor"]), hex_rgb(look["eyeColor"])]
    px, mk = art.load(), mask.load()
    for y in range(art.height):
        for x in range(art.width):
            r, g, b, a = px[x, y]
            mr, mg, mb, ma = mk[x, y]
            if a == 0 or ma == 0:
                continue
            kind = 0 if mr != 0 else (1 if mg != 0 else 2)
            t = targets[kind]
            div = DIVISOR[kind]
            painted = mb == 64 and kind != 2
            lum = 0.2126 * r + 0.7152 * g + 0.0722 * b
            light = (r, g, b) if painted else (lum, lum, lum)
            px[x, y] = tuple(max(0, min(255, round(t[i] * light[i] / div))) for i in range(3)) + (a,)
    return art


def human(rng):
    look = {"hair": rng.randrange(CHOICES), "tops": rng.choice(GUEST_TOPS), "bottoms": rng.randrange(CHOICES),
            "faces": 0}
    for k, colours in PALETTES.items():
        look[k] = rng.choice(colours)
    out = tinted(LAYERS[0], look)
    for k in LAYERS[1:]:
        layer = tinted(k, look)
        out.alpha_composite(layer)
    return out


# ------------------------------------------------------------------ the other races, recoloured residents

def head_colours(sheet):
    """The colours in the top 11 rows of each facing's standing frame: skin, fur, hair, hats."""
    out = set()
    for col in range(4):
        frame = sheet.crop((col * CELL[0], 0, (col + 1) * CELL[0], CELL[1]))
        rows = [y for y in range(CELL[1]) if any(frame.getpixel((x, y))[3] > 0 for x in range(CELL[0]))]
        if not rows:
            continue
        for y in range(rows[0], min(rows[0] + 11, CELL[1])):
            for x in range(CELL[0]):
                p = frame.getpixel((x, y))
                if p[3] > 0:
                    out.add(p[:3])
    return out


def shifter(hue, sat, val):
    def f(rgb):
        h, s, v = colorsys.rgb_to_hsv(*(c / 255.0 for c in rgb))
        nv = min(0.93, v * val)
        # No neon: a bright orange trim turned magenta or lime was too loud next to the residents, so the brighter
        # a colour, the less saturated it may be.
        cap = 0.62 - 0.24 * max(0.0, min(1.0, (nv - 0.55) / 0.4))
        nr, ng, nb = colorsys.hsv_to_rgb((h + hue) % 1.0, min(cap, s * sat), nv)
        return (round(nr * 255), round(ng * 255), round(nb * 255))
    return f


def hue_mean(colours, f):
    """The average hue (weighted by how many pixels) of these colours after f, or None if they're all grey."""
    import math
    xs = ys = 0.0
    for rgb, n in colours.items():
        r, g, b = f(rgb)
        h, sat, v = colorsys.rgb_to_hsv(r / 255.0, g / 255.0, b / 255.0)
        if sat < 0.1 or v < 0.2:
            continue
        xs += math.cos(h * 2 * math.pi) * n * sat
        ys += math.sin(h * 2 * math.pi) * n * sat
    if abs(xs) + abs(ys) < 1e-6:
        return None
    return (math.atan2(ys, xs) / (2 * math.pi)) % 1.0


def alien(race, template, rng):
    sheet = Image.open(os.path.join(ROOT, "art", "npc_%s.png" % template)).convert("RGBA")
    head = head_colours(sheet)
    counts = {"head": {}, "rest": {}}
    for p in sheet.getdata() if not hasattr(sheet, "get_flattened_data") else sheet.get_flattened_data():
        if p[3] == 0:
            continue
        side = "head" if p[:3] in head else "rest"
        counts[side][p[:3]] = counts[side].get(p[:3], 0) + 1
    # Skin and clothes must end up clearly different colours (the first try had a green frog in green clothes):
    # draw again until their average hues are at least a fifth of the way round the colour wheel apart.
    for _try in range(60):
        if race == "Ervani":
            # fur stays fox-like: a nudge of hue, and lighter, darker or greyer
            skin = shifter(rng.uniform(-0.035, 0.035), rng.choice([0.35, 0.6, 0.9, 1.05]), rng.uniform(0.8, 1.12))
        else:
            skin = shifter(rng.uniform(0.12, 0.88), rng.uniform(0.85, 1.1), rng.uniform(0.95, 1.1))
        clothes = shifter(rng.uniform(0.15, 0.85), rng.uniform(0.75, 1.05), rng.uniform(0.9, 1.12))
        a, b = hue_mean(counts["head"], skin), hue_mean(counts["rest"], clothes)
        if a is None or b is None or min(abs(a - b), 1 - abs(a - b)) >= 0.2:
            break
    px = sheet.load()
    done = {}
    for y in range(sheet.height):
        for x in range(sheet.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            key = (r, g, b)
            if key not in done:
                h, s, v = colorsys.rgb_to_hsv(r / 255.0, g / 255.0, b / 255.0)
                if v < 0.2 or s < 0.1:
                    done[key] = key                     # outlines, blacks, greys and whites stay
                else:
                    done[key] = skin(key) if key in head else clothes(key)
            px[x, y] = done[key] + (a,)
    return sheet


def main():
    rng = random.Random(SEED)
    os.makedirs(OUT, exist_ok=True)
    sheets = []
    for i, (race, how) in enumerate(GUESTS):
        sheet = human(rng) if how == "human" else alien(race, how, rng)
        path = os.path.join(OUT, "guest_%02d.png" % (i + 1))
        sheet.save(path)
        sheets.append(sheet)
        print("%s  %s (%s)" % (os.path.relpath(path, ROOT), race, "creator layers" if how == "human" else "from " + how))
    # the preview: each one standing facing you, then walking left, four times size
    scale = 4
    w = len(sheets) * (CELL[0] * 2 + 4) * scale
    prev = Image.new("RGBA", (w, CELL[1] * scale), (214, 210, 200, 255))
    for i, s in enumerate(sheets):
        for j, col in enumerate((0, 2)):
            f = s.crop((col * CELL[0], 0, (col + 1) * CELL[0], CELL[1])).resize((CELL[0] * scale, CELL[1] * scale), Image.NEAREST)
            prev.alpha_composite(f, ((i * (CELL[0] * 2 + 4) + j * CELL[0]) * scale, 0))
    os.makedirs("/tmp/guests", exist_ok=True)
    prev.save("/tmp/guests/preview.png")


if __name__ == "__main__":
    main()
