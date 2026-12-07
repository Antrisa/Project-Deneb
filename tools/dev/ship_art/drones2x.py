"""The battle drones' sprite sheets (7 Dec 2026), and the stand-ins Claude draws until ChatGPT's pictures come back.

    python3 -I tools/dev/ship_art/drones2x.py [--previews]

Zachary, 7 Dec: "drones need updated art to reflect art style, and animation, for the attack drones since they fly
around, FTL has most of them be a ball with a gun/turrent keeping aimed at the ship. idk about a ball but we need it
to be somewhat round to have that same effect".

Each drone is ONE still picture, seen from above, gun (or drill, or tool) pointing RIGHT. The game turns the whole
picture: an attack drone keeps its gun on their ship as it circles, the boarding drone flies nose first and faces
where it's going aboard. That is why the bodies are round: a round body turning in place looks like a turret
tracking, as FTL's do. Everything else that moves is made here from the still, as a sheet of 4 frames x 2 rows
(art/ships/drones/<art>.png, the layout repair.png always had):
  row 1   idle: the lamps pulse (dim, lit, bright, lit), a thruster flicker at the back;
  row 2   attack drones: the shot (a big flash at each muzzle, a small one, the gun kicked back a pixel, settled);
          the boarding drone: drilling (a pixel of shake each frame, sparks at the drill's point);
          the repair drone: mending (sparks at its tool, as before).
Frames are 32 x 32 (the repair drone's 20 x 20), two art pixels to a ship unit like the crew and the guns, the
picture centred so it turns about its middle.

drones2x.sheet(still, art) makes a sheet from any still (ChatGPT's, through ship_import.py, or a stand-in here).
With --previews it also writes docs/mockups/drones_turning.gif: the stand-ins at work round an enemy ship.

The boarding drone aboard (7 Dec; Zachary: "borading drone should look kinda like a person or humanid robot once
it enters the ship ... you can order it around like its a npc boarder"): once it has broken in it stands up as a
robot boarder, drawn from a crew sheet like anyone aboard (art/ships/crew/boarding_drone.png, the 12 rows of 4
frames of 48 px the crew have). The stand-in here is the Terran marine's sheet repainted as a robot in the drone's
colours: gunmetal plates (they stand out on the cream floors), the hazard orange trim, a dark visor with an
amber eye slit for its lamp.
ChatGPT's boarding_drone_crew.png replaces it (ship_import.py, as any crew).

Only the sheets that aren't there yet are written, so ChatGPT's art is never painted over; --force rewrites them.
"""
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
OUT = os.path.join(ROOT, "art", "ships", "drones")
FRAME = {"laser": 32, "ion": 32, "boarding": 32, "repair": 20}
KIND = {"laser": "attack", "ion": "attack", "boarding": "board", "repair": "repair"}

# the battle art's colours (the first fighter's hull and the guns)
OUTLINE = (43, 37, 52, 255)
CREAM = [(240, 232, 214, 255), (222, 212, 192, 255), (196, 186, 166, 255), (160, 150, 136, 255)]
METAL = [(150, 144, 158, 255), (112, 106, 122, 255), (82, 76, 92, 255), (58, 53, 66, 255)]
ORANGE = [(240, 150, 70, 255), (214, 110, 48, 255), (160, 76, 36, 255)]
LAMP = {"laser": [(255, 120, 96, 255), (214, 62, 52, 255)], "ion": [(150, 220, 255, 255), (70, 150, 220, 255)],
        "boarding": [(255, 200, 90, 255), (224, 140, 40, 255)]}


# ---------------------------------------------------------------- the stand-ins (Claude's, until ChatGPT's)

def _body(im, cx, cy, r, lamp, band=None):
    """A round armoured body lit from the top left: cream plates, a seam ring, a lamp in the middle."""
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            dx, dy = x + 0.5 - cx, y + 0.5 - cy
            d = math.hypot(dx, dy)
            if d > r + 0.5:
                continue
            if d > r - 0.7:
                px[x, y] = OUTLINE
                continue
            nx, ny = dx / r, dy / r
            lit = -(nx * 0.7 + ny * 0.7)                   # toward the top left
            shade = 0 if lit > 0.45 else 1 if lit > -0.1 else 2 if lit > -0.55 else 3
            col = CREAM[shade]
            if band and abs(d - r * 0.62) < 1.0:
                col = band[min(2, shade)]
            elif abs(d - r * 0.62) < 0.55:
                col = METAL[2]                             # the seam between the rim plates and the dome
            px[x, y] = col
    # the dome and its lamp
    for y in range(im.height):
        for x in range(im.width):
            d = math.hypot(x + 0.5 - cx, y + 0.5 - cy)
            if d <= r * 0.42:
                px[x, y] = METAL[1] if d > r * 0.3 else lamp[1]
                if d <= r * 0.16 or (x + 0.5 - cx < 0 and y + 0.5 - cy < 0 and d <= r * 0.26):
                    px[x, y] = lamp[0]
    # rivets on the rim, and a vent at the back
    for a in (0.6, 2.2, 3.8, 5.3):
        x, y = int(cx + math.cos(a) * r * 0.8), int(cy + math.sin(a) * r * 0.8)
        px[x, y] = METAL[2]
    for k in range(-2, 3, 2):
        px[int(cx - r * 0.82), int(cy + k)] = OUTLINE


def _rect(d, x0, y0, x1, y1, fill, rim=OUTLINE):
    d.rectangle([x0, y0, x1, y1], fill=fill, outline=rim)


def stand_in(art):
    """A still, gun pointing right, centred on a frame of FRAME[art]."""
    n = FRAME[art]
    im = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = n / 2.0
    if art == "laser":
        _rect(d, 19, 12, 24, 20, METAL[1])                 # the gun block on the rim
        for y in (13, 17):                                 # twin barrels, an orange band near the muzzle
            _rect(d, 22, y, 30, y + 2, METAL[2])
            d.line([23, y + 1, 29, y + 1], fill=METAL[1])
            d.line([27, y + 1, 27, y + 1], fill=ORANGE[0])
            d.point((30, y + 1), fill=METAL[0])
        _body(im, c, c, 9.0, LAMP["laser"])
    elif art == "ion":
        _rect(d, 21, 13, 30, 19, METAL[2])                 # one thick barrel with ion coils
        for x in (23, 25, 27):
            d.line([x, 14, x, 18], fill=LAMP["ion"][1])
        d.line([29, 14, 29, 18], fill=LAMP["ion"][0])
        _rect(d, 18, 12, 22, 20, METAL[1])
        _body(im, c, c, 9.0, LAMP["ion"])
    elif art == "boarding":
        # a drill cone: lit on top, shaded below, with the dark grooves of its spiral
        d.polygon([(20, c - 6), (31, c), (20, c + 6)], fill=OUTLINE)
        d.polygon([(21, c - 5), (29, c - 0.5), (21, c - 0.5)], fill=METAL[0])
        d.polygon([(21, c), (29, c), (21, c + 5)], fill=METAL[1])
        for x in (22, 25, 28):
            h = (31 - x) * 6 / 11.0
            d.line([x, c - h + 1, x + 1, c + h - 1], fill=METAL[3])
        _body(im, c, c, 9.2, LAMP["boarding"], band=ORANGE)
    return im


# ---------------------------------------------------------------- sheets (from any still)

def _lights(a):
    lum = a[:, :, :3].max(axis=2); sat = lum - a[:, :, :3].min(axis=2)
    return (sat > 80) & (lum > 140) & (a[:, :, 3] > 0)


def _lit(still, level):
    a = np.array(still).astype(float)
    m = _lights(a)
    a[m, :3] = np.clip(a[m, :3] * level, 0, 255)
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def _muzzles(still):
    """Where the shots leave: the middle of each run of solid pixels in the picture's rightmost columns."""
    a = np.array(still)[:, :, 3] > 0
    cols = np.where(a.any(axis=0))[0]
    if len(cols) == 0:
        return []
    right = cols[-1]
    rows = a[:, max(0, right - 1):right + 1].any(axis=1)
    out, y = [], 0
    while y < len(rows):
        if rows[y]:
            s = y
            while y < len(rows) and rows[y]:
                y += 1
            out.append((int(right), (s + y - 1) / 2.0))
        y += 1
    return out


def _flash(im, at, size, col):
    d = ImageDraw.Draw(im)
    x, y = at
    hot = (255, 250, 220, 255)
    for r, c in ((size, col), (max(0, size - 1), hot)):
        d.polygon([(x + 1, y - r), (x + 1 + r, y), (x + 1, y + r), (x + 1 - r, y)], fill=c)


def _shift(im, dx, dy):
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    out.alpha_composite(im, (dx, dy))
    return out


def _sparks(im, at, seed):
    rnd = np.random.default_rng(seed)
    d = ImageDraw.Draw(im)
    x, y = at
    for _i in range(3):
        sx, sy = x + int(rnd.integers(0, 3)), int(round(y + rnd.integers(-2, 3)))
        if 0 <= sx < im.width and 0 <= sy < im.height:
            d.point((sx, sy), fill=(255, 236, 150, 255) if rnd.random() < 0.6 else (255, 160, 60, 255))


def _thruster(im, level):
    """A flicker at the back: the leftmost solid pixel in the middle row warms up."""
    a = np.array(im)
    y = im.height // 2
    xs = np.where(a[y, :, 3] > 0)[0]
    if len(xs) and level > 0:
        x = max(0, int(xs[0]) - 1)
        d = ImageDraw.Draw(im)
        col = (255, 190, 90, 255) if level > 1 else (230, 120, 50, 255)
        d.point((x, y), fill=col)
        d.point((x, y - 1), fill=col)


def fit(still, art):
    """A picture (ChatGPT's, any size, magenta already out) trimmed and scaled onto its frame, the middle of its
    round body on the frame's middle, where the game turns it. The body is taken to be as wide as the picture is
    tall, from its left edge (the gun, drill or tool sticks out to the right, narrower than the body)."""
    n = FRAME[art]
    bb = still.getbbox()
    im = still.crop(bb) if bb else still
    cx, cy = im.height / 2.0, im.height / 2.0                 # the body's middle, in the trimmed picture
    reach = max(cx, im.width - cx, cy)                        # the farthest it goes from there
    k = (n / 2.0 - 1.0) / reach
    w, h = max(1, round(im.width * k)), max(1, round(im.height * k))
    g = im.resize((w, h), Image.LANCZOS if k < 1 else Image.NEAREST)
    a = np.array(g); a[:, :, 3] = np.where(a[:, :, 3] >= 110, 255, 0)
    g = Image.fromarray(a, "RGBA")
    out = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    out.alpha_composite(g, (int(round(n / 2.0 - cx * k)), int(round(n / 2.0 - cy * k))))
    return out


def sheet(still, art):
    """4 frames x 2 rows from a still on its frame (see the top of the file)."""
    n = FRAME[art]
    kind = KIND[art]
    out = Image.new("RGBA", (n * 4, n * 2), (0, 0, 0, 0))
    for i, level in enumerate((0.8, 1.0, 1.15, 1.0)):
        f = _lit(still, level)
        if kind != "repair":
            _thruster(f, i % 3)
        out.alpha_composite(f, (i * n, 0))
    muzz = _muzzles(still)
    for i in range(4):
        if kind == "attack":
            col = (130, 210, 255, 255) if art == "ion" else (255, 170, 70, 255)
            if i < 2:
                f = _lit(still, 1.2)
                for m in muzz:
                    _flash(f, m, 3 if i == 0 else 2, col)
            elif i == 2:
                f = _shift(_lit(still, 1.1), -1, 0)            # the kick
            else:
                f = _lit(still, 1.0)
        elif kind == "board":
            f = _shift(_lit(still, 1.15), 0, (0, 1, 0, -1)[i])  # drilling shake
            for m in muzz[:1]:
                if i % 2 == 0:
                    _sparks(f, (m[0] - 1, m[1]), i)
        else:
            f = _lit(still, 1.1)
            for m in muzz[:2]:
                if i in (1, 2):
                    _sparks(f, (m[0] - 1, m[1]), i + 7)
        out.alpha_composite(f, (i * n, n))
    return out


def write(art, still):
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, art + ".png")
    sheet(still, art).save(path)
    return path


# ---------------------------------------------------------------- the boarding drone aboard: a robot

AMBER = [(255, 222, 140, 255), (246, 170, 70, 255), (208, 116, 40, 255), (126, 62, 30, 255)]
VISOR = (36, 30, 44, 255)                                     # the dark visor glass; its top row is the eye
GUN = [(198, 196, 204, 255), (140, 138, 152, 255), (108, 104, 120, 255), (84, 80, 96, 255)]
BAND = [(250, 196, 128, 255), (240, 150, 70, 255), (196, 98, 40, 255)]


def _robot_colour(px):
    r, g, b, a = px
    if a == 0:
        return px
    lum, low = max(r, g, b), min(r, g, b)
    if lum < 50:
        return OUTLINE
    if r > 200 and g > 170 and b < 150:
        return px                                             # a muzzle flash
    if r > g + 60 and r > b + 40:
        return px                                             # the extinguisher
    if b > g + 15 and r > g + 10 and lum - low > 25:          # purples: the chest lamp amber, the rest dark metal
        if lum > 160:
            return AMBER[1]
        return VISOR if lum > 120 else METAL[3]
    if b > r + 25:                                            # the blue trim: the drone's hazard orange
        return BAND[0] if lum > 200 else BAND[1] if lum > 150 else BAND[2]
    # the plates: gunmetal with pale edges, so it stands out on the ships' cream floors
    if lum > 210:
        return GUN[0]
    if lum > 180:
        return GUN[1]
    if lum > 135:
        return GUN[2]
    if lum > 100:
        return GUN[3]
    if lum > 70:
        return METAL[2]
    return METAL[3]


def robot_sheet():
    """The boarding drone stood up aboard: the Terran marine's crew sheet repainted as a robot. The helmet's visor
    goes dark, with a glowing amber eye slit along its top row (a robot's, not a face), in every frame."""
    src = Image.open(os.path.join(ROOT, "art", "ships", "crew", "terran_marine.png")).convert("RGBA")
    a = np.array(src)
    out = np.array([[_robot_colour(tuple(px)) for px in row] for row in a], dtype=np.uint8)
    visor = (a[:, :, 0] == 109) & (a[:, :, 1] == 81) & (a[:, :, 2] == 136) & (a[:, :, 3] > 0)
    for fy in range(0, a.shape[0], 48):
        for fx in range(0, a.shape[1], 48):
            cell = visor[fy:fy + 48, fx:fx + 48]
            ys = np.where(cell.any(axis=1))[0]
            if len(ys) == 0:
                continue
            top = ys[0]                                       # the visor's top row in this frame: the eye
            xs = np.where(cell[top])[0]
            for x in xs:
                out[fy + top, fx + x] = AMBER[0] if x not in (xs[0], xs[-1]) else AMBER[1]
    return Image.fromarray(out, "RGBA")


# ---------------------------------------------------------------- a moving preview

def preview(path):
    """drones_turning.gif: a laser and an ion drone circling an enemy ship, guns on it, firing; a boarding drone
    flying in nose first. At 2x, with the ship and the drones at their true sizes to each other."""
    hull = Image.open(os.path.join(ROOT, "art", "ships", "rabble_cutter", "hull.png")).convert("RGBA")
    hull = hull.transpose(Image.FLIP_LEFT_RIGHT)                 # theirs face left, at you
    sheets = {a: Image.open(os.path.join(OUT, a + ".png")).convert("RGBA") for a in ("laser", "ion", "boarding")}
    W, H = hull.width + 150, hull.height + 90
    cx, cy = W - hull.width / 2 - 40, H / 2
    rx, ry = hull.width / 2 + 20, hull.height / 2 + 16
    frames = []
    for t in range(48):
        bg = Image.new("RGBA", (W, H), (11, 15, 24, 255))
        for sx, sy in ((20, 30), (60, 150), (200, 20), (260, 170), (120, 90), (280, 60), (W - 20, H - 15), (W // 2, 8)):
            bg.putpixel((sx, sy), (90, 100, 130, 255))
        bg.alpha_composite(hull, (int(cx - hull.width / 2), int(cy - hull.height / 2)))
        for art, phase, every in (("laser", 0.0, 16), ("ion", math.pi, 22)):
            a = phase + t * (2 * math.pi / 48)
            x, y = cx + math.cos(a) * rx, cy + math.sin(a) * ry
            aim = math.atan2(cy - y, cx - x)
            since = (t + (5 if art == "ion" else 0)) % every
            row, fr = (1, since) if since < 4 else (0, (t // 2) % 4)
            f = sheets[art].crop((fr * 32, row * 32, fr * 32 + 32, row * 32 + 32))
            g = f.rotate(-math.degrees(aim), resample=Image.NEAREST, expand=True)
            bg.alpha_composite(g, (int(x - g.width / 2), int(y - g.height / 2)))
            if 0 < since < 4:                                  # the bolt on its way in
                k = since / 4.0
                bx, by = x + (cx - x) * k, y + (cy - y) * k
                d = ImageDraw.Draw(bg)
                col = (130, 210, 255, 255) if art == "ion" else (255, 110, 90, 255)
                d.line([bx - math.cos(aim) * 6, by - math.sin(aim) * 6, bx, by], fill=col, width=2)
        # the boarding drone, flying in nose first
        k = (t % 24) / 24.0
        x0, y0, x1, y1 = -10, H * 0.85, cx - hull.width * 0.15, cy + 6
        x, y = x0 + (x1 - x0) * k, y0 + (y1 - y0) * k - math.sin(k * math.pi) * 40
        dx, dy = (x1 - x0), (y1 - y0) - math.cos(k * math.pi) * 40 * math.pi
        f = sheets["boarding"].crop(((t // 2) % 4 * 32, 0, (t // 2) % 4 * 32 + 32, 32))
        g = f.rotate(-math.degrees(math.atan2(dy, dx)), resample=Image.NEAREST, expand=True)
        bg.alpha_composite(g, (int(x - g.width / 2), int(y - g.height / 2)))
        frames.append(bg.resize((W * 2, H * 2), Image.NEAREST).convert("RGB"))
    frames[0].save(path, save_all=True, append_images=frames[1:], duration=70, loop=0)
    return path


if __name__ == "__main__":
    force = "--force" in sys.argv
    for art in ("laser", "ion", "boarding"):
        if force or not os.path.exists(os.path.join(OUT, art + ".png")):
            print(write(art, stand_in(art)))
    robot = os.path.join(ROOT, "art", "ships", "crew", "boarding_drone.png")
    if force or not os.path.exists(robot):
        robot_sheet().save(robot)
        print(robot)
    if "--previews" in sys.argv:
        print(preview(os.path.join(ROOT, "docs", "mockups", "drones_turning.gif")))
