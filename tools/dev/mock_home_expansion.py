"""Mock-up: your flat with a master bedroom and a child's room (3 Dec 2026).

Zachary: "we should add a home expansion mechanic like stardew where you can only getr married once you build a
bigger house with a master bedroom and then can buy another room for children". Then: ordered from S.A.R.A. (Tobbin
does the furniture), the master bedroom first, the child's room after; 10,000 and 30,000 credits and materials,
three days each; each player does their own flat.

The flat grows south. Everything you have now keeps its place: the open room's south wall gets two sealed doors and
the front door moves to the end of a short entrance hall between them. Behind the left door is the master bedroom,
behind the right one the child's room; each opens when S.A.R.A.'s crew has finished it.

This draws the flat with the game's own floor and wall bakers and prop pictures, at three stages, side by side.
Nothing in the game changes: the layout goes into tools/residences.py once Zachary has approved it.

Run: python3 -I tools/dev/mock_home_expansion.py out_dir
"""
import ast
import os
import re
import sys

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, HERE)
import residences  # noqa: E402  (its imports fill survey.SIZES)
import bake_floor  # noqa: E402
import warm_shift  # noqa: E402

PX = 24
ART = os.path.join(ROOT, "art", "lunar")
DOOR_MASTER, DOOR_CHILD, FRONT = (7, 24), (21, 24), (14, 32)

# The new rooms, south of the open room (y 25..31), and their furniture: [picture, x, y, w, h]
MASTER = [["bed_double", 4, 25, 3, 3], ["wardrobe", 9, 25, 2, 3], ["dresser", 3, 29, 2, 2],
          ["rug_berry", 6, 29, 3, 2], ["armchair", 9, 29, 2, 2]]
CHILD = [["bed", 18, 25, 2, 3], ["star_chart", 23, 25, 2, 3], ["footlocker", 18, 29, 2, 1],
         ["play_piece", 21, 29, 3, 2], ["hologame", 24, 29, 2, 2]]


def load_map():
    s = open(os.path.join(ROOT, "scripts", "map_data.gd")).read()
    parts = re.split(r"^const (\w+) = ", s, flags=re.M)
    d = {}
    for i in range(1, len(parts), 2):
        if parts[i] in ("AREAS", "AREA_PROPS"):
            d[parts[i]] = ast.literal_eval(parts[i + 1].strip())
    return d["AREAS"]["aptPlayer"]["floor"], d["AREA_PROPS"]["aptPlayer"]


def grown(rows):
    """The flat as it is, rows 0..23, then the new south wing: the wall with two doors and the hall opening at row
    24, the two rooms (y 25..31) either side of the entrance hall (x 12..16), the front door at (14, 32)."""
    W = len(rows[0])
    out = [list(r) for r in rows[:24]]
    for y in range(24, 34):
        out.append(list("~##" + "#" * (W - 6) + "##~"))
    out.append(list("~" * W))
    for x in range(3, W - 3):
        out[24][x] = "W"                       # the new rooms' north wall, its face seen from inside them
    for y in range(25, 32):
        for x in range(3, 11):
            out[y][x] = "h"                    # the master bedroom: the warm carpet of your bedroom
        for x in range(18, 26):
            out[y][x] = "j"                    # the child's room: navy carpet, as Pip's, Kit's and Nub's
    for y in range(24, 32):
        for x in range(12, 17):
            out[y][x] = "o"                    # the entrance hall
    for (x, y) in (DOOR_MASTER, DOOR_CHILD, FRONT):
        out[y][x] = "o"
    return ["".join(r) for r in out]


def paste_prop(canvas, im, x, y, w, h):
    canvas.alpha_composite(im, (int(round(x * PX + (w * PX - im.width) / 2.0)), int(round((y + h) * PX)) - im.height))


def render(rows, props, sealed, people=()):
    bake_floor.AREA_FLOORS["aptPlayer"] = dict({"h": (residences.CARPET, ("7a5a3a", .2)), "j": (residences.NAVY, None)},
                                               o=residences.DECK, k=residences.KITCHEN, t=residences.BATH)
    floor = warm_shift.warm(bake_floor.bake_area("aptPlayer", list(rows), ART, None)).convert("RGBA")
    walls = warm_shift.warm(bake_floor.bake_walls("aptPlayer", [list(r) for r in rows], ART, None)).convert("RGBA")
    top = warm_shift.warm(bake_floor.LAST_TOP).convert("RGBA")
    canvas = Image.alpha_composite(floor, walls)
    d = ImageDraw.Draw(canvas, "RGBA")
    for (x0, x1) in sealed:                    # a sealed room: dark, as S.A.R.A. has it shut
        d.rectangle((x0 * PX, 25 * PX, (x1 + 1) * PX - 1, 32 * PX - 1), fill=(14, 12, 22, 215))
    things = []
    for p in props:
        name, x, y, w, h = p[:5]
        things.append(((y + h) * PX, Image.open(os.path.join(ART, name + ".png")).convert("RGBA"), x, y, w, h))
    for sheet, col, fx, fy in people:
        im = Image.open(os.path.join(ROOT, "art", sheet)).convert("RGBA").crop((col * 24, 0, col * 24 + 24, 48))
        things.append((int(fy * PX), im, fx - .5, fy - 2, 1, 2))
    for _, im, x, y, w, h in sorted(things, key=lambda t: t[0]):
        paste_prop(canvas, im, x, y, w, h)
    canvas = Image.alpha_composite(canvas, top)
    d = ImageDraw.Draw(canvas, "RGBA")
    for (x, y), shut in ((DOOR_MASTER, (3, 10) in sealed), (DOOR_CHILD, (18, 25) in sealed)):
        col = (190, 70, 60, 255) if shut else (90, 170, 120, 255)
        d.rectangle((x * PX + 2, y * PX + 6, x * PX + PX - 3, y * PX + PX - 4), outline=col, width=3)
    return canvas


def main():
    out_dir = sys.argv[1] if len(sys.argv) > 1 else "."
    os.makedirs(out_dir, exist_ok=True)
    rows, props = load_map()
    props = [p for p in props]
    new_rows = grown(rows)
    bold = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 22)
    small = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 15)
    you = ("player.png", 1, 14.5, 30.0)
    panels = [
        ("1. To start", "The open room keeps everything. Two sealed\ndoors, and the entrance hall between them.",
         render(new_rows, props, [(3, 10), (18, 25)], [you])),
        ("2. Master bedroom (10,000)", "Opened up by S.A.R.A.'s crew; Tobbin builds the\nbed and the wardrobe. Needed to marry.",
         render(new_rows, props + MASTER, [(18, 25)], [you])),
        ("3. Child's room (30,000)", "The second door opens: a child's bed, a toy\nchest, a star chart, a play set and a holo-game.",
         render(new_rows, props + MASTER + CHILD, [], [you])),
    ]
    k = 0.75
    pw, ph = int(panels[0][2].width * k), int(panels[0][2].height * k)
    sheet = Image.new("RGBA", (pw * 3 + 80, ph + 150), (30, 26, 36, 255))
    d = ImageDraw.Draw(sheet)
    for i, (title, note, im) in enumerate(panels):
        x = 20 + i * (pw + 20)
        sheet.alpha_composite(im.resize((pw, ph), Image.LANCZOS), (x, 110))
        d.text((x, 18), title, font=bold, fill=(255, 236, 200))
        d.multiline_text((x, 52), note, font=small, fill=(220, 210, 200), spacing=4)
    lab = ImageDraw.Draw(sheet)
    for i in range(3):
        x = 20 + i * (pw + 20)
        def at(tx, ty):
            return (x + tx * PX * k, 110 + ty * PX * k)
        for (tx, ty, text) in ((6.5, 33.2, "master bedroom"), (21.5, 33.2, "child's room"), (14.5, 33.8, "front door")):
            px, py = at(tx, ty)
            lab.text((px, py), text, font=small, fill=(255, 240, 200), anchor="mm")
    sheet.save(os.path.join(out_dir, "home_expansion.png"))
    print("wrote", os.path.join(out_dir, "home_expansion.png"), sheet.size)


if __name__ == "__main__":
    main()
