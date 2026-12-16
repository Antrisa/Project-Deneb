"""Mock-up: the Precursor Sanctum laid out again for the scene where the Custodians first speak (30 Nov 2026).

Zachary: "relic quest start cutscene needs some work, and the map here needs redone for it, you should see which
crystal is speaking". As built, the altar is on the west side with the three crystals one above the other, so the
talk box at the foot of the screen covers the lowest of them and the scene can't show all three at once.

This draws the proposed room with the game's own floor and wall bakers and prop pictures, so it looks as it would
in the game, and a second picture of what the screen shows during the scene. Nothing in the game changes: the
layout goes into tools/survey.py once Zachary has approved it.

Run: python3 tools/dev/mock_sanctum.py out_dir
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, HERE)
import bake_floor  # noqa: E402
import warm_shift  # noqa: E402
import sanctum_crystals as sc  # noqa: E402

PX = 24
W, H = 48, 40
SX, SY, SR = 25.0, 19.5, 15.0          # the room's middle is now the line between two tiles, so a pedestal can stand on it
ART = os.path.join(ROOT, "art", "lunar")


def dist(x, y):
    return math.hypot(x + .5 - SX, y + .5 - SY)


def rows():
    """The floor: 's' stone, 'i' the raised dais, '#' wall. The dais is a U open to the south: a head along the
    north wall for the three crystals, a wing down each side for the cradles, and a 45-degree fillet where they meet
    (straight and 45-degree edges only)."""
    out = []
    for y in range(H):
        row = ""
        for x in range(W):
            d = dist(x, y)
            ch = "~"
            if d <= SR + 2.2: ch = "#"
            if d <= SR:
                ch = "s"
                xc, yc = abs(x + .5 - SX), y + .5
                if yc <= 12.5 or (xc >= 9.5 and yc <= 18.5) or (yc <= 18.5 and (9.5 - xc) + (yc - 12.5) <= 3.0): ch = "i"
            row += ch
        out.append(row)
    out[19] = out[19][:40] + "s" + out[19][41:]          # the door to the museum, where it is now
    return out


# [picture, x, y, w, h, label]: as the game's props, standing on the bottom edge of their tiles, centred on them.
HEAD = {"sovereign": (24, 7), "chancellor": (19, 8), "forgemaster": (29, 8)}
CRADLES = [(15, 10), (33, 10), (13, 13), (35, 13), (12, 16), (36, 16)]
PROPS = [["holy_banner", 22, 6, 1, 3], ["holy_banner", 27, 6, 1, 3],
         ["brazier", 21, 12, 1, 2], ["brazier", 28, 12, 1, 2], ["brazier", 16, 17, 1, 2], ["brazier", 33, 17, 1, 2],
         ["prayer_mat", 21, 16, 2, 1], ["prayer_mat", 24, 16, 2, 1], ["prayer_mat", 27, 16, 2, 1],
         ["bench_n", 21, 20, 2, 2], ["bench_n", 27, 20, 2, 2], ["bench_n", 21, 23, 2, 2], ["bench_n", 27, 23, 2, 2],
         ["bench_n", 21, 26, 2, 2], ["bench_n", 27, 26, 2, 2],
         ["precursor_mural", 13, 23, 3, 3], ["precursor_mural", 34, 23, 3, 3],
         ["precursor_mural", 17, 27, 3, 3], ["precursor_mural", 30, 27, 3, 3],
         ["terminal", 20, 29, 1, 2], ["test_rig", 22, 28, 2, 3], ["console", 26, 29, 2, 2], ["spectrometer", 29, 29, 2, 2]]


def paste_prop(canvas, im, x, y, w, h):
    canvas.alpha_composite(im, (int(round(x * PX + (w * PX - im.width) / 2.0)), int(round((y + h) * PX)) - im.height))


def figure(sheet, col):
    im = Image.open(os.path.join(ROOT, "art", sheet)).convert("RGBA")
    return im.crop((col * 24, 0, col * 24 + 24, 48))


def render(talking="", awake=True, people=()):
    r = rows()
    floor = warm_shift.warm(bake_floor.bake_area("sanctum", list(r), ART, None)).convert("RGBA")
    walls = warm_shift.warm(bake_floor.bake_walls("sanctum", [list(x) for x in r], ART, None)).convert("RGBA")
    top = warm_shift.warm(bake_floor.LAST_TOP).convert("RGBA")
    canvas = Image.alpha_composite(floor, walls)
    things = []                                  # (bottom row, picture, x, y, w, h), drawn back to front
    for name, x, y, w, h in PROPS:
        things.append(((y + h) * PX, Image.open(os.path.join(ART, name + ".png")).convert("RGBA"), x, y, w, h))
    empty = Image.open(os.path.join(ART, "crystal_pedestal_empty.png")).convert("RGBA")
    for x, y in CRADLES:
        things.append(((y + 3) * PX, empty, x, y, 2, 3))
    glows = []
    for cid, (x, y) in HEAD.items():
        state = "talk" if cid == talking else ("idle" if awake else "asleep")
        im = Image.fromarray(sc.frame(cid, state, 3), "RGBA")
        things.append(((y + 3) * PX, im, x, y, 2, 3))
        if state != "asleep":
            glows.append((cid, x, y, .95 if state == "talk" else .3, 1.2 if state == "talk" else 1.0))
    for sheet, col, fx, fy in people:
        things.append((int(fy * PX), figure(sheet, col), fx - .5, fy - 2, 1, 2))
    for _, im, x, y, w, h in sorted(things, key=lambda t: t[0]):
        paste_prop(canvas, im, x, y, w, h)
    canvas = Image.alpha_composite(canvas, top)
    # each waking crystal's light, added on top as the game adds it
    lit = np.asarray(canvas).astype(np.float32)
    g = np.asarray(Image.fromarray(sc.glow(), "RGBA")).astype(np.float32)
    tint = {"sovereign": (140, 201, 74), "chancellor": (237, 198, 90), "forgemaster": (143, 211, 255)}
    for cid, x, y, strength, size in glows:
        n = int(round(g.shape[0] * size))
        gi = np.asarray(Image.fromarray(g.astype(np.uint8), "RGBA").resize((n, n), Image.NEAREST)).astype(np.float32)
        cx, cy = (x + 1) * PX, (y + 3) * PX - 66
        x0, y0 = cx - n // 2, cy - n // 2
        a = gi[..., 3:4] / 255.0 * strength
        lit[y0:y0 + n, x0:x0 + n, :3] = np.minimum(255, lit[y0:y0 + n, x0:x0 + n, :3] + a * np.array(tint[cid], np.float32))
    return Image.fromarray(lit.astype(np.uint8), "RGBA")


def main():
    out_dir = sys.argv[1] if len(sys.argv) > 1 else "."
    os.makedirs(out_dir, exist_ok=True)
    font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 15)
    small = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 13)
    people = [("player.png", 1, 25.5, 13.75), ("npc_tarbesh.png", 1, 23.5, 14.75)]     # on tiles (25, 13) and (23, 14)

    # 1. the whole room, awake and quiet
    room = render(people=people).crop((6 * PX, 1 * PX, 44 * PX, 37 * PX))
    d = ImageDraw.Draw(room)
    def label(tx, ty, text, anchor="mm"):
        x, y = (tx - 6) * PX, (ty - 1) * PX
        for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            d.text((x + dx, y + dy), text, font=small, fill=(20, 14, 30), anchor=anchor)
        d.text((x, y), text, font=small, fill=(255, 240, 200), anchor=anchor)
    label(25, 5.4, "The Sovereign")
    label(18.6, 6.6, "The Chancellor")
    label(31.4, 6.6, "The Forgemaster")
    label(11.2, 13.4, "six cradles\n(three each side)", "rm")
    label(25, 18.2, "prayer mats")
    label(25, 22.2, "pews face the crystals")
    label(41.2, 20.6, "door to\nthe museum", "rm")
    label(25, 32.6, "Tar'Besh's instruments")
    room.save(os.path.join(out_dir, "sanctum_redo_room.png"))

    # 2. what the screen shows while the Sovereign speaks: 640 x 360 at the game's zoom, shown twice the size
    scene = render(talking="sovereign", people=people)
    vw, vh = 640, 360                                     # one tile is 24 screen pixels
    cx, cy = int(25.5 * PX), int(13.75 * PX) - 12         # the camera sits half a tile above your feet
    view = scene.crop((cx - vw // 2, cy - vh // 2, cx + vw // 2, cy + vh // 2)).resize((vw * 2, vh * 2), Image.NEAREST)
    d = ImageDraw.Draw(view, "RGBA")
    bx0, by0, bx1, by1 = 150, 470, 1130, 700              # the talk box, where the datapad draws it
    d.rectangle((bx0, by0, bx1, by1), fill=(244, 242, 235, 250), outline=(176, 106, 70, 255), width=5)
    d.rectangle((bx0 + 22, by0 + 22, bx0 + 208, by1 - 22), fill=(44, 31, 74, 255), outline=(176, 106, 70, 255), width=3)
    face = Image.open(os.path.join(ROOT, "art", "portrait_sovereign.png")).convert("RGBA")
    if face.size == (1792, 2048):
        face = face.crop((0, 0, 256, 256))
    face = face.resize((180, 180), Image.NEAREST)
    view.alpha_composite(face, (bx0 + 25, by0 + 25))
    d.text((bx0 + 232, by0 + 26), "The Sovereign of Hydro-Flora", font=ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 26), fill=(158, 82, 48, 255))
    d.text((bx0 + 232, by0 + 70), "We felt her go quiet, down in the dark. And then we felt you.", font=ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 22), fill=(48, 44, 44, 255))
    view.save(os.path.join(out_dir, "sanctum_redo_scene.png"))
    print("wrote sanctum_redo_room.png and sanctum_redo_scene.png to", out_dir, font.getname()[0])


if __name__ == "__main__":
    main()
