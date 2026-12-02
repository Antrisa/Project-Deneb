"""Brings ChatGPT's Leviathan-fight pictures into the game (2 Dec 2026). Handoff: docs/LEVIATHAN_ART_HANDOFF.md
(the Project doc claude/echo-landing-leviathan-art-handoff.md).

    python3 -I tools/dev/boss_art/boss_import.py returns/      # the folder of pictures from ChatGPT
    BOSS_ART=/tmp/art python3 -I tools/dev/boss_art/boss_import.py returns/     # try it on a copy of art/

For each picture named as in PROMPTS.md it removes the magenta, trims it, shrinks it to the size the game expects
(the game's own 24 px a tile), snaps every pixel to the master palette, and builds the file the game reads:

  leviathan_idle, _rear, _throw, _roar  ->  art/boss/leviathan_boss.png, 1536 x 192: eight 192 x 192 frames, the
      waterline at y 168. All four are shrunk by the same amount (set by the idle), so it doesn't change size between
      poses. Frames: 0 idle, 1 idle a breath lower, 2 rear, 3 throw, 4 roar, 5 hurt (the idle a shade lighter),
      6 half under (the idle sunk to 60 %), 7 all but under (sunk to its eyes). Only the four poses are drawn.
  tentacle_segment, tentacle_tip  ->  art/boss/tentacle_segment.png, tentacle_tip.png, 24 x 24 (the tip points right)
  boss_rock, boss_rock_falling  ->  art/boss/boss_rock.png, 48 x 24: two 24 x 24 frames
  tide_pool  ->  art/boss/tide_pool.png, 144 x 48: three 48 x 48 frames; the bubbling and churning frames are drawn
      here on top of ChatGPT's still (ChatGPT can't keep frames the same)
  treasure_chest, treasure_chest_open  ->  art/lunar/treasure_chest.png, 48 x 24: two 24 x 24 frames
  blaster_bolt  ->  art/fx/blaster_bolt.png, 18 x 9, pointing right
  leech_ring  ->  art/items/leech_ring.png, 24 x 24, then the icon atlas (tools/dev/mine_boss_art.py icons)

Every file written goes in art/hand_edited.txt, so tools/dev/mine_boss_art.py and the build leave it alone.
A pose that hasn't come back keeps the stand-in's frames only if none of the four have; otherwise all four are needed.
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
ART = os.environ.get("BOSS_ART", os.path.join(ROOT, "art"))

# The master palette (style guide section 2; the same as tools/dev/decor/decor_import.py), each ramp dark to light.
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
RAMPS = [[tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) for h in ramp] for ramp in PAL.values()]
PALETTE = np.array([c for ramp in RAMPS for c in ramp], dtype=np.int32)
LIGHTER = {}                       # each colour to the next one up its ramp (the hurt frame)
for ramp in RAMPS:
    for i, c in enumerate(ramp):
        LIGHTER[c] = ramp[min(i + 1, len(ramp) - 1)]

FRAME = 192                        # a Leviathan frame, art px (8 tiles at 24 px a tile)
WATER = 168                        # its waterline in each frame
BODY_W, BODY_H = 156, 144          # the idle is shrunk to fit this above the water (headroom at the top)
POSES = ["leviathan_idle", "leviathan_rear", "leviathan_throw", "leviathan_roar"]


def snap(im):
    """Every opaque pixel to its nearest palette colour; alpha to fully on or off."""
    a = np.array(im.convert("RGBA")).astype(np.int32)
    rgb = a[:, :, :3].reshape(-1, 1, 3)
    w = np.array([3, 4, 2])                                # weighted RGB distance (green matters most)
    d = (((rgb - PALETTE[None, :, :]) ** 2) * w).sum(axis=2)
    a[:, :, :3] = PALETTE[d.argmin(axis=1)].reshape(a.shape[0], a.shape[1], 3)
    a[:, :, 3] = np.where(a[:, :, 3] >= 128, 255, 0)
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def unmagenta(im):
    """The flat magenta off, and the pink fringe ChatGPT leaves round things."""
    a = np.array(im.convert("RGBA")).astype(np.int32)
    r, g, b = a[:, :, 0], a[:, :, 1], a[:, :, 2]
    key = (r > 170) & (b > 170) & (g < 120) & (abs(r - b) < 90)
    a[key, 3] = 0
    out = Image.fromarray(a.astype(np.uint8), "RGBA")
    bb = out.getbbox()
    return out.crop(bb) if bb else out


def load(ret, name):
    p = os.path.join(ret, name + ".png")
    return unmagenta(Image.open(p)) if os.path.exists(p) else None


def shrink(src, k):
    return src.resize((max(1, round(src.width * k)), max(1, round(src.height * k))), Image.BOX)


def fit_in(src, size, box, bottom=False):
    """Shrink src into box (w, h) inside a canvas of size (w, h): centred, or bottom-centred."""
    k = min(box[0] / src.width, box[1] / src.height)
    small = shrink(src, k)
    out = Image.new("RGBA", size, (0, 0, 0, 0))
    y = (size[1] - box[1]) // 2 + box[1] - small.height if bottom else (size[1] - small.height) // 2
    out.alpha_composite(small, ((size[0] - small.width) // 2, y))
    return snap(out)


def lighter(im):
    a = im.load()
    out = im.copy()
    b = out.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, bl, al = a[x, y]
            if al:
                b[x, y] = LIGHTER.get((r, g, bl), (r, g, bl)) + (255,)
    return out


def sunk(body, show):
    """The body sunk until only its top `show` (0-1) is above the water."""
    cut = max(1, round(body.height * show))
    return body.crop((0, 0, body.width, cut))


def leviathan(ret, done):
    pics = {n: load(ret, n) for n in POSES}
    got = [n for n in POSES if pics[n] is not None]
    if not got:
        return
    missing = [n for n in POSES if pics[n] is None]
    if missing:
        print("leviathan: still needed before the sheet can be built: " + ", ".join(m + ".png" for m in missing))
        return
    idle = pics["leviathan_idle"]
    k = min(BODY_W / idle.width, BODY_H / idle.height)
    bodies = {}
    for n in POSES:
        b = shrink(pics[n], k)
        if b.width > FRAME - 4 or b.height > WATER - 2:      # a pose too big for the frame: shrink that one more
            k2 = min((FRAME - 4) / b.width, (WATER - 2) / b.height)
            b = shrink(b, k2)
            print("leviathan: %s was too big for the frame and was shrunk a further %d %%" % (n, round(100 - k2 * 100)))
        bodies[n] = snap(b)
    plan = [(bodies["leviathan_idle"], 0), (bodies["leviathan_idle"], 2), (bodies["leviathan_rear"], 0),
            (bodies["leviathan_throw"], 0), (bodies["leviathan_roar"], 0), (lighter(bodies["leviathan_idle"]), 0),
            (sunk(bodies["leviathan_idle"], 0.6), 0), (sunk(bodies["leviathan_idle"], 0.25), 0)]
    sheet = Image.new("RGBA", (FRAME * len(plan), FRAME), (0, 0, 0, 0))
    for i, (b, drop) in enumerate(plan):
        if drop:
            b = b.crop((0, 0, b.width, b.height - drop))     # a breath lower: the bottom goes under
        sheet.alpha_composite(b, (i * FRAME + (FRAME - b.width) // 2, WATER - b.height))
    write(sheet, "boss/leviathan_boss.png", done)
    head = bodies["leviathan_idle"]
    print("leviathan: the idle stands %d px above the water and is %d px wide (bolts hit its outline)" % (head.height, head.width))


def tide_pool(still):
    """The still, then two frames with bubbles drawn on its water (faceted, palette colours)."""
    frames = [still]
    bb = still.getbbox() or (0, 0, 48, 48)
    cx, cy = (bb[0] + bb[2]) / 2.0, (bb[1] + bb[3]) / 2.0
    rx, ry = (bb[2] - bb[0]) * 0.28, (bb[3] - bb[1]) * 0.25
    for f, spots in ((1, [(-0.5, -0.2, 2), (0.3, 0.3, 1), (0.4, -0.4, 1)]),
                     (2, [(-0.6, 0.0, 2), (0.0, -0.5, 3), (0.5, 0.2, 2), (-0.2, 0.5, 1), (0.6, -0.5, 1), (0.1, 0.1, 4)])):
        im = still.copy()
        d = ImageDraw.Draw(im)
        for (u, v, r) in spots:
            x, y = cx + u * rx * 1.4, cy + v * ry * 1.4
            d.polygon(_oct(x, y, r, r), outline=RAMPS[11][3])
        if f == 2:
            d.polygon(_oct(cx, cy, rx, ry), outline=RAMPS[11][4])          # churning
        frames.append(im)
    sheet = Image.new("RGBA", (48 * 3, 48), (0, 0, 0, 0))
    for i, im in enumerate(frames):
        sheet.alpha_composite(im, (48 * i, 0))
    return sheet


def _oct(cx, cy, rx, ry):
    import math
    return [(cx + math.cos(math.pi / 8 + k * math.tau / 8) * rx, cy + math.sin(math.pi / 8 + k * math.tau / 8) * ry)
            for k in range(8)]


def pair(a, b):
    sheet = Image.new("RGBA", (a.width * 2, a.height), (0, 0, 0, 0))
    sheet.alpha_composite(a, (0, 0))
    sheet.alpha_composite(b, (a.width, 0))
    return sheet


def write(im, rel, done):
    path = os.path.join(ART, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path)
    done.append(rel)
    print("wrote art/" + rel, "%d x %d" % im.size)


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(1)
    ret = sys.argv[1]
    done = []
    leviathan(ret, done)
    for name in ("tentacle_segment", "tentacle_tip"):
        pic = load(ret, name)
        if pic is not None:
            write(fit_in(pic, (24, 24), (22, 22) if name == "tentacle_segment" else (24, 18)), "boss/%s.png" % name, done)
    rock, falling = load(ret, "boss_rock"), load(ret, "boss_rock_falling")
    if rock is not None and falling is not None:
        write(pair(fit_in(rock, (24, 24), (21, 21)), fit_in(falling, (24, 24), (21, 21))), "boss/boss_rock.png", done)
    elif rock is not None or falling is not None:
        print("rocks: both boss_rock.png and boss_rock_falling.png are needed")
    pool = load(ret, "tide_pool")
    if pool is not None:
        write(tide_pool(fit_in(pool, (48, 48), (46, 46))), "boss/tide_pool.png", done)
    shut, opened = load(ret, "treasure_chest"), load(ret, "treasure_chest_open")
    if shut is not None and opened is not None:
        # both shrunk by the same amount (set by the shut chest), so the open lid can stand taller
        k = min(22 / shut.width, 20 / shut.height)
        frames = []
        for im in (shut, opened):
            s = shrink(im, k)
            if s.width > 24 or s.height > 24:
                s = shrink(s, min(24 / s.width, 24 / s.height))
            c = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
            c.alpha_composite(s, ((24 - s.width) // 2, 23 - s.height))
            frames.append(snap(c))
        write(pair(frames[0], frames[1]), "lunar/treasure_chest.png", done)
    elif shut is not None or opened is not None:
        print("chest: both treasure_chest.png and treasure_chest_open.png are needed")
    bolt = load(ret, "blaster_bolt")
    if bolt is not None:
        write(fit_in(bolt, (18, 9), (18, 9)), "fx/blaster_bolt.png", done)
    ring = load(ret, "leech_ring")
    if ring is not None:
        write(fit_in(ring, (24, 24), (20, 20)), "items/leech_ring.png", done)
    if not done:
        print("nothing to bring in: name the pictures as in PROMPTS.md")
        return
    hand = os.path.join(ART, "hand_edited.txt")
    lines = open(hand).read().splitlines() if os.path.exists(hand) else []
    added = [rel for rel in done if rel not in lines]
    if added:
        open(hand, "w").write("\n".join(lines + ["# The Leviathan fight, from ChatGPT (tools/dev/boss_art/boss_import.py)"] + added) + "\n")
    if "items/leech_ring.png" in done:
        sys.path.insert(0, os.path.join(ROOT, "tools", "dev"))
        import mine_boss_art
        mine_boss_art.ART = ART
        mine_boss_art.ATLAS = os.path.join(ART, "items.png")
        mine_boss_art.ITEMS = os.path.join(ART, "items")
        mine_boss_art.icons()
    left = [n for n in POSES + ["tentacle_segment", "tentacle_tip", "boss_rock", "boss_rock_falling", "tide_pool",
                                "treasure_chest", "treasure_chest_open", "blaster_bolt", "leech_ring"]
            if not os.path.exists(os.path.join(ret, n + ".png"))]
    if left:
        print("still to come: " + ", ".join(n + ".png" for n in left))
    print("Then try it in a debug build: Shift+F5 for the fight, Shift+F4 for the treasure floors.")


if __name__ == "__main__":
    main()
