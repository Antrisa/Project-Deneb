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
DOOR_MASTER, DOOR_CHILD = (7, 24), (22, 24)

# The flat's footprint grows with each upgrade (Zachary, 3 Dec: "have the home get physically bigger with the
# upgrade not just unlocking a room, and dont make it just a giant rectable"): each room is a wing built out from
# the open room, the master bedroom down and to the west of the front door, the child's room down and to the east,
# their outer corners cut at 45 degrees. The front door stays where it is, in the notch between them.
H_NEW = 36
MASTER_ROOM = (3, 11, 25, 32, "h", DOOR_MASTER, "left")      # interior x0, x1, y0, y1, floor, door, cut corner
CHILD_ROOM = (20, 25, 25, 31, "j", DOOR_CHILD, "right")       # smaller, so the front door has room
MASTER = [["bed_double", 4, 25, 3, 3], ["wardrobe", 9, 25, 2, 3], ["dresser", 9, 29, 2, 2],
          ["rug_berry", 5, 29, 3, 2], ["tree_tub", 3, 27, 1, 2]]
CHILD = [["bed", 20, 25, 2, 3], ["star_chart", 24, 25, 2, 3], ["footlocker", 20, 29, 2, 1],
         ["hologame", 22, 29, 2, 2]]


def load_map():
    s = open(os.path.join(ROOT, "scripts", "map_data.gd")).read()
    parts = re.split(r"^const (\w+) = ", s, flags=re.M)
    d = {}
    for i in range(1, len(parts), 2):
        if parts[i] in ("AREAS", "AREA_PROPS"):
            d[parts[i]] = ast.literal_eval(parts[i + 1].strip())
    return d["AREAS"]["aptPlayer"]["floor"], d["AREA_PROPS"]["aptPlayer"]


def wing(out, room):
    """A wing below the open room: its own walls two tiles thick (as the flat's), the wall it shares with the open
    room one tile (its face seen from inside), and the outer bottom corner cut at 45 degrees, walls and all."""
    x0, x1, y0, y1, ch, door, cut = room
    for y in range(y0 - 1, y1 + 3):
        for x in range(x0 - 2, x1 + 3):
            if out[y][x] == "~":
                out[y][x] = "#"
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            out[y][x] = ch
    for x in range(x0, x1 + 1):
        out[y0 - 1][x] = "W"
    out[door[1]][door[0]] = "o"
    # the 45-degree cut: three tiles of floor, then the walls follow it, and the void outside them
    cx = x0 if cut == "left" else x1
    sx = 1 if cut == "left" else -1
    for k in range(3):
        for j in range(3 - k):
            out[y1 - k][cx + sx * j] = "#"
    ox = x0 - 2 if cut == "left" else x1 + 2
    for k in range(4):
        for j in range(4 - k):
            out[y1 + 2 - k][ox + sx * j] = "~"


def stage(rows, n):
    """The flat at upgrade n: 0 as it is now, 1 with the master bedroom wing, 2 with the child's room wing too."""
    W = len(rows[0])
    out = [list(r) for r in rows[:-1]]
    while len(out) < H_NEW:
        out.append(list("~" * W))
    if n >= 1:
        wing(out, MASTER_ROOM)
    if n >= 2:
        wing(out, CHILD_ROOM)
    if n == 0:
        out = out[:len(rows)]
    return ["".join(r) for r in out]


def paste_prop(canvas, im, x, y, w, h):
    canvas.alpha_composite(im, (int(round(x * PX + (w * PX - im.width) / 2.0)), int(round((y + h) * PX)) - im.height))


def render(rows, props, people=()):
    bake_floor.AREA_FLOORS["aptPlayer"] = dict({"h": (residences.CARPET, ("7a5a3a", .2)), "j": (residences.NAVY, None)},
                                               o=residences.DECK, k=residences.KITCHEN, t=residences.BATH)
    floor = warm_shift.warm(bake_floor.bake_area("aptPlayer", list(rows), ART, None)).convert("RGBA")
    walls = warm_shift.warm(bake_floor.bake_walls("aptPlayer", [list(r) for r in rows], ART, None)).convert("RGBA")
    top = warm_shift.warm(bake_floor.LAST_TOP).convert("RGBA")
    canvas = Image.alpha_composite(floor, walls)
    things = []
    for p in props:
        name, x, y, w, h = p[:5]
        things.append(((y + h) * PX, Image.open(os.path.join(ART, name + ".png")).convert("RGBA"), x, y, w, h))
    for sheet, col, fx, fy in people:
        im = Image.open(os.path.join(ROOT, "art", sheet)).convert("RGBA").crop((col * 24, 0, col * 24 + 24, 48))
        things.append((int(fy * PX), im, fx - .5, fy - 2, 1, 2))
    for _, im, x, y, w, h in sorted(things, key=lambda t: t[0]):
        paste_prop(canvas, im, x, y, w, h)
    return Image.alpha_composite(canvas, top)


def main():
    out_dir = sys.argv[1] if len(sys.argv) > 1 else "."
    os.makedirs(out_dir, exist_ok=True)
    rows, props = load_map()
    bold = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 22)
    small = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 15)
    you = ("player.png", 1, 14.5, 23.0)
    panels = [
        ("1. As it is now", "The flat you start in.", render(stage(rows, 0), props, [you])),
        ("2. Master bedroom (10,000)", "A new wing out to the south-west. S.A.R.A.'s crew build\nit; Tobbin makes the bed and wardrobe. Needed to marry.",
         render(stage(rows, 1), props + MASTER, [you])),
        ("3. Child's room (30,000)", "A second, smaller wing to the south-east: a child's\nbed, a toy chest, a star chart and a holo-game.",
         render(stage(rows, 2), props + MASTER + CHILD, [you])),
    ]
    k = 0.75
    pw, ph = int(panels[2][2].width * k), int(panels[2][2].height * k)
    sheet = Image.new("RGBA", (pw * 3 + 80, ph + 130), (30, 26, 36, 255))
    d = ImageDraw.Draw(sheet)
    for i, (title, note, im) in enumerate(panels):
        x = 20 + i * (pw + 20)
        sheet.alpha_composite(im.resize((int(im.width * k), int(im.height * k)), Image.LANCZOS), (x, 110))
        d.text((x, 18), title, font=bold, fill=(255, 236, 200))
        d.multiline_text((x, 52), note, font=small, fill=(220, 210, 200), spacing=4)
    sheet.save(os.path.join(out_dir, "home_expansion.png"))
    print("wrote", os.path.join(out_dir, "home_expansion.png"), sheet.size)


if __name__ == "__main__":
    main()
