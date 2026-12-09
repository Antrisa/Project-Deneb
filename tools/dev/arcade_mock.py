"""Mock-ups (9 Dec 2026) of the derby board, three in a row, Belt Runner and Twenty-One Stars, drawn at the game's
# Run: python3 -I tools/dev/arcade_mock.py . docs/mockups
640 x 360 with the datapad's bitmap fonts by following scripts/arcade*.gd and fishing.gd _draw_derby. Not screenshots."""
import json, math, os, random, sys
from PIL import Image, ImageDraw
ROOT, OUT = sys.argv[1], sys.argv[2]
FONTS = json.load(open(os.path.join(ROOT, "datapad/art/fonts.json")))
ATLAS = {k: Image.open(os.path.join(ROOT, "datapad/art/f_%s.png" % k)).convert("RGBA") for k in ["micro", "label", "body", "strong"]}
C = {"CREAM": "#f2efe7", "PANEL": "#eae9df", "IVORY": "#fffdf7", "INK": "#373b36", "MUTED": "#595e55", "RULE": "#cbc7ba",
     "OCHRE": "#a45736", "ORANGE": "#ac5c36", "TEAL": "#69877d", "COPPER": "#c66d3c", "COPPER_DARK": "#7a3f24",
     "COPPER_LIT": "#eaa673", "SCREEN": "#202924", "SCREEN_LINE": "#2c3731", "SCREEN_TEXT": "#bac9b0", "RED": "#c3554a",
     "GOLD": "#d8aa3f", "BACK": "#2b302c", "PLATE": "#f2efe7", "PLATE_RULE": "#cbc7ba"}
def rgba(c, a=255):
    c = c.lstrip("#"); return (int(c[0:2], 16), int(c[2:4], 16), int(c[4:6], 16), a)

class Canvas:
    def __init__(s, bg):
        s.im = bg.copy().convert("RGBA"); s.hover = ""
    def ov(s): return Image.new("RGBA", s.im.size, (0, 0, 0, 0))
    def rect(s, x, y, w, h, c, a=255):
        x0, y0 = int(x), int(y)
        o = s.ov(); ImageDraw.Draw(o).rectangle([x0, y0, x0 + max(1, int(round(w))) - 1, y0 + max(1, int(round(h))) - 1], fill=rgba(c, a)); s.im.alpha_composite(o)
    def poly(s, pts, c, a=255):
        o = s.ov(); ImageDraw.Draw(o).polygon([(round(x), round(y)) for x, y in pts], fill=rgba(c, a)); s.im.alpha_composite(o)
    def line(s, pts, c, w=1, a=255):
        o = s.ov(); ImageDraw.Draw(o).line([(round(x), round(y)) for x, y in pts], fill=rgba(c, a), width=w); s.im.alpha_composite(o)
    def txt(s, x, y, t, font, c):
        f = FONTS[font]; cw, ch = f["cw"], f["ch"]; at = ATLAS[font]; col = rgba(c)
        for chx in t:
            i = min(max(ord(chx) - 32, 0), 94)
            if i:
                g = at.crop(((i % 16) * cw, (i // 16) * ch, (i % 16) * cw + cw, (i // 16) * ch + ch))
                tint = Image.new("RGBA", g.size, col); tint.putalpha(g.split()[3])
                s.im.alpha_composite(tint, (round(x), round(y)))
            x += f["advance"][i]
    def width(s, t, font): return sum(FONTS[font]["advance"][min(max(ord(ch) - 32, 0), 94)] for ch in t)
    def txt_c(s, cx, y, t, font, c): s.txt(round(cx - s.width(t, font) / 2), y, t, font, c)
    def wrap(s, x, y, w, t, font, c, gap=11):
        line = ""
        for word in t.split():
            tt = word if not line else line + " " + word
            if line and s.width(tt, font) > w: s.txt(x, y, line, font, c); y += gap; line = word
            else: line = tt
        if line: s.txt(x, y, line, font, c); y += gap
        return y
    def cut(s, x, y, w, h, c):
        return [(x + c, y), (x + w - c, y), (x + w, y + c), (x + w, y + h - c), (x + w - c, y + h), (x + c, y + h), (x, y + h - c), (x, y + c)]
    def panel(s, x, y, w, h, fill="PANEL"):
        s.rect(x, y, w, h, "#aa917c"); s.rect(x + 1, y + 1, w - 2, h - 2, C.get(fill, fill))
        s.rect(x + 1, y + 1, w - 2, 1, C["IVORY"]); s.rect(x + 1, y + h - 2, w - 2, 1, "#d4ccbe")
    def scope(s, x, y, w, h):
        s.rect(x - 2, y - 2, w + 4, h + 4, "#1a201c"); s.rect(x - 1, y - 1, w + 2, h + 2, "#4b574d"); s.rect(x, y, w, h, C["SCREEN"])
        gx = x + 24
        while gx < x + w: s.rect(gx, y, 1, h, C["SCREEN_LINE"]); gx += 24
        gy = y + 24
        while gy < y + h: s.rect(x, gy, w, 1, C["SCREEN_LINE"]); gy += 24
        gy = y
        while gy < y + h: s.rect(x, gy, w, 1, "#000000", 31); gy += 2
    def button(s, x, y, w, h, label, main=False, enabled=True, hover=False):
        lit = enabled and (main or hover)
        s.rect(x, y, w, h, "#864c35" if lit else "#aa917c")
        s.rect(x + 1, y + 1, w - 2, h - 2, C["ORANGE"] if lit else (C["PANEL"] if enabled else "#dedbd2"))
        s.rect(x + 1, y + 1, w - 2, 1, "#e6ac84" if lit else C["IVORY"]); s.rect(x + 1, y + h - 2, w - 2, 1, "#985434" if lit else "#d4ccbe")
        s.txt_c(x + w / 2, y + (h - 13) / 2, label, "label", C["IVORY"] if lit else (C["INK"] if enabled else C["MUTED"]))
    def frame(s, title, hint):
        W, H = s.im.size
        s.rect(0, 0, W, H, C["COPPER_DARK"]); s.rect(1, 1, W - 2, H - 2, C["COPPER"]); s.rect(2, 2, W - 4, 1, C["COPPER_LIT"])
        s.poly(s.cut(4, 4, W - 8, H - 8, 4), C["CREAM"])
        s.txt(12, 6, "TERRAN", "strong", C["OCHRE"]); s.txt(56, 9, "|  COMMUNITY ARCADE", "micro", C["MUTED"])
        s.txt(164, 6, title, "strong", C["INK"]); s.txt(W - 12 - s.width(hint, "micro"), 9, hint, "micro", C["MUTED"])
        s.rect(10, 23, W - 20, 1, C["RULE"])
        return (10, 27, W - 20, H - 37)

def save(cv, name):
    cv.im.convert("RGB").resize((1920, 1080), Image.NEAREST).save(os.path.join(OUT, name))

def floor(name, ox, oy):
    return Image.open(os.path.join(ROOT, "art/lunar", name)).convert("RGBA").crop((ox, oy, ox + 640, oy + 360))

# ---- 1. the derby board (fishing.gd _draw_derby), over the stream bank
cv = Canvas(floor("floor_tidelight.png", 620, 300))
rows = [("MORO", 110, 4, "rival", False), ("YOU", 90, 3, "you", True), ("LOKI", 70, 3, "partner", False),
        ("TAV'RIN", 60, 2, "rival", False), ("WREN", 40, 2, "rival", False), ("OKKO", 20, 1, "rival", False)]
hx, hy = 74, (17 + 11 * len(rows)) / 2
cx, cy = 320, 11 + hy
def octa(cx, cy, hx, hy, cut): return [(cx - hx + cut, cy - hy), (cx + hx - cut, cy - hy), (cx + hx, cy - hy + cut), (cx + hx, cy + hy - cut), (cx + hx - cut, cy + hy), (cx - hx + cut, cy + hy), (cx - hx, cy + hy - cut), (cx - hx, cy - hy + cut)]
cv.poly(octa(cx, cy, hx + 1, hy + 1, 6), C["COPPER_DARK"]); cv.poly(octa(cx, cy, hx, hy, 5), C["COPPER"]); cv.poly(octa(cx, cy, hx - 2, hy - 2, 4), C["PLATE"])
x0, x1, y0 = cx - hx + 7, cx + hx - 7, cy - hy
cv.txt(x0, y0 + 1, "FISHING DERBY", "micro", C["OCHRE"]); cv.txt(x1 - 5 * 4, y0 + 1, "1:12", "micro", C["INK"])
cv.rect(x0, y0 + 13, x1 - x0, 1, C["PLATE_RULE"])
for i, (n, pts, fish, kind, lit) in enumerate(rows):
    y = y0 + 15 + 11 * i
    col = C["OCHRE"] if lit else {"you": C["TEAL"], "partner": C["INK"], "rival": C["MUTED"]}[kind]
    if lit: cv.rect(x0 - 3, y + 1, x1 - x0 + 6, 10, C["OCHRE"], 36)
    f = "%d FISH" % fish; p = str(pts)
    cv.txt(x0, y, str(i + 1), "micro", col); cv.txt(x0 + 9, y, n, "micro", col)
    cv.txt(x1 - 30 - 5 * len(f), y, f, "micro", col); cv.txt(x1 - 5 * len(p), y, p, "micro", col)
save(cv, "arcade_derby_board.png")

# ---- 2. three in a row
cv = Canvas(Image.new("RGBA", (640, 360)))
ax, ay, aw, ah = cv.frame("Three in a row", "CLICK A SQUARE   ESC  LEAVE")
side, gap = 44, 4
bw = side * 3 + gap * 2
bx, by = ax + aw / 2 - bw / 2 - 96, ay + ah / 2 - bw / 2
cv.scope(bx - 6, by - 6, bw + 12, bw + 12)
cells = [1, 2, 0, 0, 1, 2, 0, 0, 1]; win = [0, 4, 8]
for i in range(9):
    rx, ry = bx + (i % 3) * (side + gap), by + (i // 3) * (side + gap)
    cv.rect(rx, ry, side, side, "#3a4840" if i == 2 else "#2f3a33"); cv.rect(rx, ry, side, 1, "#3f4c44")
    c = (rx + side / 2, ry + side / 2); s = 13
    col = C["GOLD"] if i in win else (C["COPPER_LIT"] if cells[i] == 1 else C["SCREEN_TEXT"])
    if cells[i] == 1:
        cv.line([(c[0] - s, c[1] - s), (c[0] + s, c[1] + s)], col, 4); cv.line([(c[0] - s, c[1] + s), (c[0] + s, c[1] - s)], col, 4)
    elif cells[i] == 2:
        k = s * 0.42
        cv.line([(c[0] - k, c[1] - s), (c[0] + k, c[1] - s), (c[0] + s, c[1] - k), (c[0] + s, c[1] + k), (c[0] + k, c[1] + s), (c[0] - k, c[1] + s), (c[0] - s, c[1] + k), (c[0] - s, c[1] - k), (c[0] - k, c[1] - s)], col, 4)
px, py, pw, ph = bx + bw + 22, by - 6, 170, bw + 12
cv.panel(px, py, pw, ph)
cv.txt(px + 10, py + 8, "COMMUNITY TABLE", "micro", C["MUTED"]); cv.wrap(px + 10, py + 24, pw - 20, "You win!", "label", C["INK"], 13)
cv.rect(px + 10, py + 62, pw - 20, 1, C["RULE"]); cv.txt(px + 10, py + 68, "WON 2   LOST 1   DRAWN 1", "micro", C["TEAL"])
cv.txt(px + 10, py + 82, "YOU  X     THE TABLE  O", "micro", C["MUTED"])
cv.button(px + 10, py + ph - 30, 70, 20, "Again", True); cv.button(px + pw - 80, py + ph - 30, 70, 20, "Leave")
save(cv, "arcade_table.png")

# ---- 3. Belt Runner: sector 4, mid-run, then the refit pick
random.seed(4)
def belt(refit):
    cv = Canvas(Image.new("RGBA", (640, 360)))
    ax, ay, aw, ah = cv.frame("Belt Runner", "W/A/D  FLY   SPACE  FIRE   ESC  PAUSE")
    FW, FH = 480, 290
    px, py = ax + (aw - 136 - 10 - FW) // 2, ay + (ah - FH) // 2
    cv.scope(px, py, FW, FH)
    rnd = random.Random(7)
    for (rx, ry, size) in [(80, 60, 3), (370, 80, 3), (300, 220, 2), (120, 230, 2), (420, 250, 1), (200, 120, 1), (60, 160, 1)]:
        R = {3: 17, 2: 10.5, 1: 6}[size]; n = rnd.randint(7, 10)
        pts = [(px + rx + math.cos(2 * math.pi * k / n + rnd.uniform(-.2, .2)) * R * rnd.uniform(.72, 1.12), py + ry + math.sin(2 * math.pi * k / n + rnd.uniform(-.2, .2)) * R * rnd.uniform(.72, 1.12)) for k in range(n)]
        cv.poly(pts, "#3b463f"); cv.line(pts + [pts[0]], C["SCREEN_TEXT"])
    # a cutter and its shot
    cx_, cy_ = px + 410, py + 150
    cv.poly([(cx_ - 8, cy_), (cx_ + 6, cy_ - 6), (cx_ + 3, cy_), (cx_ + 6, cy_ + 6)], C["OCHRE"])
    cv.rect(cx_ - 30, cy_ + 3, 3, 3, C["RED"])
    # shots and the ship
    a = -0.6; sx, sy = px + 240, py + 150
    d = (math.cos(a), math.sin(a)); n = (-d[1], d[0])
    for k in (1, 2, 3):
        for side_ in (-3.5, 3.5):
            cv.rect(sx + d[0] * (14 + k * 26) + n[0] * side_ - 1, sy + d[1] * (14 + k * 26) + n[1] * side_ - 1, 3, 3, C["COPPER_LIT"])
    hull = [(sx + d[0] * 9, sy + d[1] * 9), (sx - d[0] * 6 + n[0] * 6, sy - d[1] * 6 + n[1] * 6), (sx - d[0] * 3, sy - d[1] * 3), (sx - d[0] * 6 - n[0] * 6, sy - d[1] * 6 - n[1] * 6)]
    cv.poly(hull, C["IVORY"]); cv.line(hull + [hull[0]], C["TEAL"])
    cv.poly([(sx - d[0] * 4 + n[0] * 2, sy - d[1] * 4 + n[1] * 2), (sx - d[0] * 4 - n[0] * 2, sy - d[1] * 4 - n[1] * 2), (sx - d[0] * 11, sy - d[1] * 11)], C["COPPER_LIT"])
    ring = [(sx + math.cos(2 * math.pi * k / 8 + math.pi / 8) * 13, sy + math.sin(2 * math.pi * k / 8 + math.pi / 8) * 13) for k in range(8)]
    cv.line(ring + [ring[0]], C["TEAL"], 1, 180)
    for k in range(10):
        cv.rect(px + 300 + rnd.uniform(-14, 14), py + 220 + rnd.uniform(-14, 14), 2, 2, C["SCREEN_TEXT"], 200)
    # side panel
    sx0, sy0, sw, sh = px + FW + 12, py - 2, 136, FH + 4
    cv.panel(sx0, sy0, sw, sh)
    x, y = sx0 + 9, sy0 + 8
    cv.txt(x, y, "SECTOR", "micro", C["MUTED"]); cv.txt(x, y + 9, "4", "strong", C["INK"])
    cv.txt(x + 62, y, "SCORE", "micro", C["MUTED"]); cv.txt(x + 62, y + 9, "2340", "strong", C["OCHRE"])
    y += 36; cv.txt(x, y, "HULLS", "micro", C["MUTED"])
    for i in range(3):
        c = (x + 5 + i * 12, y + 17); cv.poly([(c[0], c[1] - 6), (c[0] + 4, c[1] + 4), (c[0], c[1] + 2), (c[0] - 4, c[1] + 4)], C["TEAL"])
    y += 30; cv.txt(x, y, "DEFLECTOR 1   CHARGES 0", "micro", C["MUTED"])
    y += 14; cv.rect(x, y, sw - 18, 1, C["RULE"]); y += 6
    cv.txt(x, y, "REFITS", "micro", C["MUTED"]); y += 12
    for t in ["Twin guns", "Quick trigger  x2", "Deflector"]:
        cv.txt(x, y, t, "label", C["INK"]); y += 13
    cv.txt(x, sy0 + sh - 20, "BEST  4120", "micro", C["TEAL"])
    if refit:
        cv.rect(px, py, FW, FH, "#000000", 115)
        cv.txt_c(px + FW / 2, py + 26, "SECTOR 4 CLEAR", "strong", C["SCREEN_TEXT"])
        cv.txt_c(px + FW / 2, py + 46, "PICK A REFIT FOR THE NEXT ONE", "micro", C["SCREEN_TEXT"])
        offers = [("Fan guns", "Three shots in a fan. Needs twin guns.", 0), ("Seismic charge", "Once a sector, B shatters every rock on screen.", 0), ("Quick trigger", "Shots come a quarter faster.", 2)]
        w = 140; x0 = px + FW / 2 - (w * 3 + 20) / 2
        for i, (t, d_, lv) in enumerate(offers):
            rx, ry = x0 + i * (w + 10), py + 70
            cv.panel(rx, ry, w, 150, "#f7e6d6" if i == 1 else "PANEL")
            cv.txt(rx + 8, ry + 8, str(i + 1), "micro", C["OCHRE"]); cv.txt(rx + 8, ry + 22, t, "strong", C["INK"])
            cv.wrap(rx + 8, ry + 46, w - 16, d_, "label", C["MUTED"], 13)
            if lv: cv.txt(rx + 8, ry + 150 - 44, "NOW LEVEL %d" % lv, "micro", C["TEAL"])
            cv.button(rx + 8, ry + 150 - 28, w - 16, 20, "Fit it", i == 1)
    return cv
save(belt(False), "arcade_belt_runner.png")
save(belt(True), "arcade_belt_runner_refit.png")

# ---- 4. Twenty-One Stars: table 3 (a boss), your turn
RANKS = ["", "A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]
def suit(cv, s, cx, cy, k, col):
    if s == 0: cv.poly([(cx, cy - k), (cx + k * .75, cy), (cx, cy + k), (cx - k * .75, cy)], col)
    elif s == 1: cv.rect(cx - k * .7, cy - k * .7, k * 1.4, k * 1.4, col)
    elif s == 2: cv.poly([(cx, cy - k), (cx + k, cy + k * .8), (cx - k, cy + k * .8)], col)
    else:
        q = k * .3; cv.poly([(cx, cy - k), (cx + q, cy - q), (cx + k, cy), (cx + q, cy + q), (cx, cy + k), (cx - q, cy + q), (cx - k, cy), (cx - q, cy - q)], col)
def card(cv, x, y, rank, s, neg=False, star=False, down=False):
    cv.poly(cv.cut(x - 1, y - 1, 32, 44, 3), "#1a201c")
    if down:
        cv.poly(cv.cut(x, y, 30, 42, 3), C["TEAL"])
        for k in range(6, 40, 4): cv.rect(x + 4, y + k, 22, 1, "#7f9c91")
        return
    cv.poly(cv.cut(x, y, 30, 42, 3), "#f3d6cf" if neg else ("#f7ecc9" if star else C["CREAM"]))
    if star:
        e = cv.cut(x, y, 30, 42, 3); cv.line(e + [e[0]], C["GOLD"]); suit(cv, 3, x + 15, y + 24, 8, C["GOLD"]); cv.txt(x + 4, y + 2, "STAR", "micro", C["OCHRE"]); return
    col = C["RED"] if neg else (C["OCHRE"] if s % 2 == 0 else C["INK"])
    cv.txt(x + 3, y + 1, ("-" if neg else "") + RANKS[rank], "strong", col); suit(cv, s, x + 17, y + 27, 6, col)
    if neg: cv.rect(x + 3, y + 37, 24, 2, C["RED"])
def cards(reward):
    cv = Canvas(Image.new("RGBA", (640, 360)))
    ax, ay, aw, ah = cv.frame("Twenty-One Stars", "H HIT   S STAND   D DOUBLE   1-4 SPELLS   ESC LEAVE")
    side = 150
    fx, fy, fw, fh = ax + 2, ay + 2, aw - side - 14, ah - 4
    cv.scope(fx, fy, fw, fh)
    x = fx + 12
    cv.txt(x, fy + 8, "DEALER   TABLE 3   BOSS", "micro", C["SCREEN_TEXT"])
    cv.txt(fx + fw - 12 - cv.width("STACK 9", "micro"), fy + 8, "STACK 9", "micro", C["GOLD"])
    cv.txt(x, fy + 20, "House rule: Only busts over 22.", "label", C["COPPER_LIT"])
    card(cv, x, fy + 38, 10, 1); card(cv, x + 34, fy + 38, 0, 0, down=True)
    cv.txt(x, fy + 86, "DEALER ?", "micro", C["SCREEN_TEXT"])
    pyy = fy + fh - 104
    card(cv, x, pyy, 9, 0); card(cv, x + 34, pyy, 6, 2, neg=True); card(cv, x + 68, pyy, 0, 0, star=True)
    cv.txt(x, pyy - 12, "YOU 21   STAKE 4", "micro", C["GOLD"])
    by = fy + fh - 30
    cv.button(x, by, 70, 20, "Hit  H", True); cv.button(x + 76, by, 70, 20, "Stand  S"); cv.button(x + 152, by, 80, 20, "Double  D", False, False)
    sx0, sy0 = fx + fw + 12, ay
    cv.panel(sx0, sy0, side, ah)
    x2, y = sx0 + 9, sy0 + 8
    cv.txt(x2, y, "CHIPS", "micro", C["MUTED"]); cv.txt(x2, y + 9, "17", "strong", C["OCHRE"])
    cv.txt(x2 + 66, y, "TABLE", "micro", C["MUTED"]); cv.txt(x2 + 66, y + 9, "3", "strong", C["INK"])
    y += 34; cv.txt(x2, y, "DECK 51 CARDS", "micro", C["MUTED"]); cv.txt(x2, y + 10, "MINUS 3   STARS 1", "micro", C["MUTED"]); y += 24
    cv.txt(x2, y + 14, "NEXT CARD", "micro", C["TEAL"]); card(cv, x2 + 64, y, 4, 3); y += 48
    cv.rect(x2, y, side - 18, 1, C["RULE"]); y += 6
    cv.txt(x2, y, "SPELLS", "micro", C["MUTED"]); y += 11
    for i, (n, l, m) in enumerate([("Flip", 0, 1), ("Peek", 1, 2), ("Ward", 1, 1)]):
        cv.button(x2, y, side - 18, 18, "%d  %s  %d/%d" % (i + 1, n, l, m), False, l > 0, hover=(i == 2)); y += 22
    cv.wrap(x2, sy0 + ah - 60, side - 18, "If you lose this hand, it costs nothing.", "label", C["INK"], 12)
    cv.txt(x2, sy0 + ah - 18, "BEST  5 TABLES", "micro", C["TEAL"])
    if reward:
        cv.rect(fx, fy, fw, fh, "#000000", 128)
        cv.txt_c(fx + fw / 2, fy + 22, "TABLE 3 CLEARED", "strong", C["SCREEN_TEXT"])
        cv.txt_c(fx + fw / 2, fy + 42, "TAKE ONE BEFORE THE NEXT DEALER", "micro", C["SCREEN_TEXT"])
        offers = [("Spell: Echo", "Take a copy of your last card."), ("Etch a minus", "Pick one of three cards from your deck. It counts negative from now on."), ("Star card", "Add a star to your deck: it counts whatever gets you closest to 21.")]
        w = 128; x0 = fx + fw / 2 - (w * 3 + 16) / 2
        for i, (t, d_) in enumerate(offers):
            rx, ry = x0 + i * (w + 8), fy + 62
            cv.panel(rx, ry, w, 150, "#f7e6d6" if i == 1 else "PANEL")
            cv.txt(rx + 8, ry + 8, str(i + 1), "micro", C["OCHRE"]); cv.wrap(rx + 8, ry + 20, w - 16, t, "strong", C["INK"], 15)
            cv.wrap(rx + 8, ry + 54, w - 16, d_, "label", C["MUTED"], 12)
            cv.button(rx + 8, ry + 150 - 28, w - 16, 20, "Take it", i == 1)
    return cv
save(cards(False), "arcade_twenty_one.png")
save(cards(True), "arcade_twenty_one_reward.png")

sheet = Image.new("RGB", (1920, 1080))
for i, n in enumerate(["arcade_derby_board.png", "arcade_table.png", "arcade_belt_runner.png", "arcade_twenty_one.png"]):
    sheet.paste(Image.open(os.path.join(OUT, n)).resize((960, 540), Image.LANCZOS), ((i % 2) * 960, (i // 2) * 540))
sheet.save(os.path.join(OUT, "arcade_and_derby_sheet.png"))
