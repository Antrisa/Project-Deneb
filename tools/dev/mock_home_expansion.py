"""Mock-up: your flat growing to the right, a master bedroom, a spouse's room and a child's room (3 Dec 2026).

Zachary, 3 Dec: "we should add a home expansion mechanic like stardew where you can only getr married once you build
a bigger house with a master bedroom and then can buy another room for children". Then: ordered from S.A.R.A.
(Tobbin does the furniture), the master bedroom first, the child's room after; each player does their own flat;
"have the home get physically bigger with the upgrade not just unlocking a room, and dont make it just a giant
rectable". Third pass, after the second mock-up: "maybe not on the south side where the door is, add like a hallway
extension to the right side, and the master bedroom shoudlent be another room it hsould expand and add more detail
to your bedroom, then like stardew when your spouse moved in add a room with details about your spouse."

So the flat grows east, through its right-hand wall, and nothing moves to the south:
1. Master bedroom: your bedroom is knocked through into the washroom beside it and gets a double bed and more
   furniture. A hall is built out of the right-hand wall of the living room, with a new, bigger washroom off it.
2. Your spouse moves in (free, as in Stardew): the hall goes on to a room of their own, full of their things.
3. Child's room: off the hall, on its south side.
Every new room's outer corner is cut at 45 degrees, and each sits at a different height, so the outline steps.
Everything already in the flat keeps its tile (the map only grows to the right).

This draws the flat with the game's own floor and wall bakers and prop pictures. Nothing in the game changes: the
layout goes into tools/residences.py once Zachary has approved it.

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
W_NEW = 50

# The hall: through the living room's right-hand wall (x 26-27), two tiles tall, rows 14-15.
HALL_Y = (14, 15)
HALL_END = {1: 35, 2: 45, 3: 45}                    # its last floor column at each stage
# rooms: interior x0, x1, y0, y1, floor, door (in the hall's wall), the corner cut at 45 degrees
WASHROOM = (28, 35, 6, 12, "t", (31, 13), "top_right")
SPOUSE_ROOM = (38, 45, 3, 12, "h", (41, 13), "top_right")
CHILD_ROOM = (33, 41, 17, 22, "j", (37, 16), "bottom_right")

# The master bedroom: the old bedroom (x 3-15) and the old washroom (x 17-25) as one room.
MASTER = [["dresser", 3, 3, 2, 2], ["wardrobe", 6, 2, 2, 3], ["clothes", 9, 3, 3, 2],
          ["bedside_lamp", 12, 3, 1, 2], ["bed_double", 13, 3, 3, 3], ["bedside_lamp", 16, 3, 1, 2],
          ["rug_berry", 13, 7, 3, 2], ["laundry_basket", 18, 4, 1, 1], ["books", 22, 3, 2, 2],
          ["potted_plant", 25, 3, 1, 2], ["armchair", 21, 7, 2, 2], ["bedside_lamp", 23, 7, 1, 2],
          ["plants", 3, 8, 3, 2], ["tree_tub", 9, 8, 1, 2], ["footlocker", 13, 6, 2, 1]]
WASH = [["shower", 28, 6, 2, 3], ["bath_sink", 30, 6, 1, 2], ["toilet", 32, 6, 1, 2], ["washer", 28, 10, 2, 2],
        ["laundry_basket", 30, 11, 1, 1], ["potted_plant", 34, 10, 1, 2]]
HALL = [["tree_tub", 35, 14, 1, 2]]          # (the hall's end, before it goes on to a spouse's room)
# What a spouse's room holds: their own things (four examples here; every spouse would get one)
SPOUSE_THINGS = {
    "Freya (engineer)": [["tinker_bench", 38, 3, 3, 3], ["work_light", 41, 3, 1, 2], ["tool_wall", 42, 5, 3, 3],
                         ["parts_shelf", 38, 8, 3, 3], ["toy_rocket", 41, 9, 1, 2], ["armchair", 43, 10, 2, 2]],
    "Job (miner)": [["workbench", 38, 3, 3, 2], ["ore_cart", 41, 3, 2, 2], ["work_light", 44, 6, 1, 2],
                    ["ore_pile", 38, 8, 3, 2], ["crystal_cluster", 42, 8, 2, 2], ["armchair", 43, 10, 2, 2]],
    "Jasper (cook)": [["kitchen_stove", 38, 3, 2, 2], ["side_counter", 40, 3, 1, 2], ["paris_pictures", 42, 5, 3, 2],
                      ["cafe_table", 39, 8, 2, 2], ["chair_e", 38, 8, 1, 2], ["menu_board", 43, 8, 2, 3],
                      ["potted_plant", 41, 3, 1, 2]],
    "Evarra (gardener)": [["planter_long", 38, 3, 4, 2], ["seed_rack", 43, 5, 2, 2], ["garden_tools", 38, 8, 2, 2],
                          ["lumen_fern", 41, 8, 1, 2], ["flowers", 42, 8, 4, 3]],
}
CHILD = [["bed", 33, 17, 2, 3], ["toy_rocket", 35, 17, 1, 2], ["star_chart", 39, 17, 2, 3],
         ["footlocker", 33, 21, 2, 1], ["hologame", 36, 20, 2, 2]]


def load_map():
    s = open(os.path.join(ROOT, "scripts", "map_data.gd")).read()
    parts = re.split(r"^const (\w+) = ", s, flags=re.M)
    d = {}
    for i in range(1, len(parts), 2):
        if parts[i] in ("AREAS", "AREA_PROPS"):
            d[parts[i]] = ast.literal_eval(parts[i + 1].strip())
    return d["AREAS"]["aptPlayer"]["floor"], d["AREA_PROPS"]["aptPlayer"]


def walls_round(out, x0, x1, y0, y1):
    """Walls two tiles thick round an interior, wherever there's nothing yet."""
    for y in range(y0 - 2, y1 + 3):
        for x in range(x0 - 2, x1 + 3):
            if out[y][x] == "~":
                out[y][x] = "#"


def cut(out, room):
    """The room's outer corner at 45 degrees: three tiles of floor become wall, the walls follow, void outside."""
    x0, x1, y0, y1 = room[:4]
    corner = room[6]
    cx, ix = (x1, -1) if corner.endswith("right") else (x0, 1)
    cy, iy = (y0, 1) if corner.startswith("top") else (y1, -1)
    for k in range(3):
        for j in range(3 - k):
            out[cy + iy * k][cx + ix * j] = "#"
    ox, oy = cx - ix * 2, cy - iy * 2
    for k in range(4):
        for j in range(4 - k):
            out[oy + iy * k][ox + ix * j] = "~"


def faces(out):
    """A wall with floor straight below it shows its face."""
    floor = set("hjoktW") - {"W"}
    for y in range(len(out) - 1):
        for x in range(len(out[0])):
            if out[y][x] == "#" and out[y + 1][x] in floor:
                out[y][x] = "W"


def stage(rows, n):
    """The flat at upgrade n: 0 as it is now, 1 master bedroom (and the hall), 2 the spouse's room, 3 the child's."""
    out = [list(r) + ["~"] * (W_NEW - len(r)) for r in rows]
    if n == 0:
        return ["".join(r[:len(rows[0])]) for r in out]
    # the master bedroom: the wall between bedroom and washroom goes, the second door is walled up
    for y in range(3, 11):
        for x in range(16, 26):
            out[y][x] = "h"
    out[2][16] = "W"
    out[11][21] = "W"
    # the hall, through the living room's right-hand wall
    end = HALL_END[n]
    walls_round(out, 26, end, HALL_Y[0], HALL_Y[1])
    for y in HALL_Y:
        for x in range(26, end + 1):
            out[y][x] = "o"
    rooms = [WASHROOM] + ([SPOUSE_ROOM] if n >= 2 else []) + ([CHILD_ROOM] if n >= 3 else [])
    for room in rooms:
        x0, x1, y0, y1, ch, door, _ = room
        walls_round(out, x0, x1, y0, y1)
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                out[y][x] = ch
        cut(out, room)
    for y in range(len(out)):
        for x in range(len(out[0])):
            if out[y][x] == "W":
                out[y][x] = "#"
    faces(out)
    for room in rooms:
        dx, dy = room[5]
        out[dy][dx] = "o"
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


def sheet_of(panels, cols, k, out_path, title_h=110):
    pw = max(int(im.width * k) for _, _, im in panels)
    ph = max(int(im.height * k) for _, _, im in panels)
    rows_n = (len(panels) + cols - 1) // cols
    sheet = Image.new("RGBA", (cols * (pw + 20) + 20, rows_n * (ph + title_h + 20) + 10), (30, 26, 36, 255))
    d = ImageDraw.Draw(sheet)
    bold = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 20)
    small = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 14)
    for i, (title, note, im) in enumerate(panels):
        x = 20 + (i % cols) * (pw + 20)
        y = 10 + (i // cols) * (ph + title_h + 20)
        sheet.alpha_composite(im.resize((int(im.width * k), int(im.height * k)), Image.LANCZOS), (x, y + title_h))
        d.text((x, y + 10), title, font=bold, fill=(255, 236, 200))
        d.multiline_text((x, y + 40), note, font=small, fill=(220, 210, 200), spacing=4)
    sheet.save(out_path)
    print("wrote", out_path, sheet.size)


def main():
    out_dir = sys.argv[1] if len(sys.argv) > 1 else "."
    os.makedirs(out_dir, exist_ok=True)
    rows, props = load_map()
    old_bedroom = {"Your bed", "Your wardrobe", "Footlocker", "Armchair", "Plant", "Shower", "Toilet", "Washbasin"}
    kept = [p for p in props if not (p[5] in old_bedroom and p[2] < 11)]
    you = ("player.png", 1, 14.5, 23.0)
    freya = SPOUSE_THINGS["Freya (engineer)"]
    panels = [
        ("1. As it is now", "The flat you start in.", render(stage(rows, 0), props, [you])),
        ("2. Master bedroom (10,000)",
         "Your bedroom is knocked through into the washroom: a double bed,\nnightstands, a dresser, a clothes rail, a reading corner."
         "\nA hall goes out of the living room's right-hand wall to a\nnew washroom. Needed to marry.",
         render(stage(rows, 1), kept + MASTER + WASH + HALL, [you])),
        ("3. Your spouse moves in (free)",
         "As in Stardew: the hall goes on to a room of their own, with\ntheir things in it. Here Freya's: a tinker bench, her tool"
         "\nwall, a parts shelf, a model ship. Each spouse's is different.",
         render(stage(rows, 2), kept + MASTER + WASH + freya, [you])),
        ("4. Child's room (30,000)",
         "Off the hall, on its south side: a child's bed, a toy rocket,\na star chart, a toy chest and a holo-game.",
         render(stage(rows, 3), kept + MASTER + WASH + freya + CHILD, [you])),
    ]
    sheet_of(panels, 2, 0.5, os.path.join(out_dir, "home_expansion.png"))
    # the spouse's room for four of them, cropped to the room
    crops = []
    for name, things in SPOUSE_THINGS.items():
        im = render(stage(rows, 2), kept + MASTER + WASH + things)
        crops.append((name, "", im.crop((35 * PX, 0, 49 * PX, 18 * PX))))
    sheet_of(crops, 4, 0.75, os.path.join(out_dir, "home_expansion_spouse_rooms.png"), title_h=44)


if __name__ == "__main__":
    main()
