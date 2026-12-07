"""Mock-ups of FTL-style space screens in the Terran datapad style (7 Dec 2026).

    python3 -I tools/dev/space_ui_mock.py [out_dir]

Zachary, 7 Dec: "I think the UI for space is still a bit lacking with the scrolling, and its hard to tell what weapons
you have equiped, whats in the hold. the store page, and item/system descriptions. can we make it a bit more FTL"
(with FTL's store, upgrade and equipment screens). Draws the screens at 1080p (the 768 x 432 page at 2.5x), with the
parts of ui/ship_screen.gd (case, frames, panels, buttons, scopes, pips) and the game's own art and data, so the
mock-ups show real weapons, prices and ships. Mock-ups only: nothing here is used by the game.
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, os.path.dirname(__file__))
import gd_data as G

ROOT = G.ROOT
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "docs", "mockups")
S = 2.5                                         # screen pixels per page pixel (1080p)
W, H = 768, 432
INK, MUTED, RULE = "#373b36", "#595e55", "#cbc7ba"
OCHRE, ORANGE, IVORY = "#a45736", "#ac5c36", "#fffdf7"
PIP_ON, PIP_OFF, PIP_RED = "#6e9a76", "#d6d1c4", "#c6403a"
SCOPE_TEXT, BAD, GREY = "#bac9b0", "#a43a2a", "#a8a69e"

FONT_DIRS = ["/mnt/skills/examples/canvas-design/canvas-fonts", "/usr/share/fonts/truetype"]


def _font(names, size):
    for d in FONT_DIRS:
        for n in names:
            p = os.path.join(d, n)
            if os.path.exists(p):
                return ImageFont.truetype(p, size)
    return ImageFont.load_default(size=size)


# the game's text sizes (ui/ship_screen.gd TEXT_SIZE) and where each sits above its baseline (TEXT_BASE)
SIZES = {"label": 11.2, "body": 12.6, "strong": 14.0, "mid": 18.2, "title": 25.2, "micro": 8.4}
BASE = {"label": 12, "body": 14, "strong": 15, "mid": 20, "title": 27, "micro": 9}
FONTS = {k: _font(["JetBrainsMono-Bold.ttf"] if k == "micro" else
                  (["WorkSans-Bold.ttf"] if k in ("strong", "title", "mid") else ["WorkSans-Regular.ttf"]), round(v * S))
         for k, v in SIZES.items()}

WEAPONS = G.const("scripts/ship_data.gd", "WEAPONS")
AUGMENTS = G.const("scripts/ship_data.gd", "AUGMENTS")
STORES = G.const("scripts/ship_data.gd", "STORES")
TRADE = G.const("scripts/ship_data.gd", "TRADE_VALUE")
SYS_LABEL = G.const("scripts/ship_data.gd", "SYSTEM_LABELS")
SYS_ABOUT = G.const("scripts/ship_data.gd", "SYSTEM_ABOUT")
SYS_EFFECT = G.const("scripts/ship_data.gd", "SYSTEM_EFFECTS")
ITEMS = G.const("scripts/item_data.gd", "ITEMS")
FRAME = G.const("scripts/ship_data.gd", "FRAME_SHIPS")
CULTURE = G.const("scripts/ship_data.gd", "CULTURE_SHIPS")
COVERED = G.const("scripts/ship_data.gd", "COVERED_FIGHTER")
STARTER = G.const("scripts/ship_data.gd", "STARTER")
PLAYER = G.const("scripts/ship_data.gd", "PLAYER_SHIPS")


def player_ship(sid):
    """A ship of yours as the screens show it: its art and mounts from the hull it's built on, the rest its own."""
    if sid == "starter":
        d = dict(STARTER); d["name"] = "Your fighter"; d.setdefault("seats", 0)
    elif sid == "covered_fighter":
        d = dict(COVERED); d["name"] = "Covered fighter"; d.setdefault("seats", 3)
    else:
        base = dict(CULTURE.get(PLAYER[sid]["from"]) or FRAME.get(PLAYER[sid]["from"]) or {})
        base.update({k: v for k, v in PLAYER[sid].items() if k not in ("systems",)})
        d = base
    d.setdefault("art", "res://art/ships/%s/hull.png" % sid)
    d.setdefault("interior", "res://art/ships/%s/interior.png" % sid)
    d.setdefault("art_scale", 2)
    return d
ICON_ORDER = ["shields", "engines", "weapons", "life", "pilot", "drones", "cannon", "medbay", "crew", "doors", "sensors", "pods"]


def art(path):
    return Image.open(os.path.join(ROOT, path)).convert("RGBA")


ITEM_ATLAS = art("art/items.png")
SYS_ICONS = art("art/ui/ship/icons_systems.png")


def effect_words(w):
    out = []
    for key, word in [("fire_chance", "FIRE"), ("breach_chance", "BREACH")]:
        if w.get(key):
            out.append("%s %d%%" % (word, w[key]))
    if w.get("ion"):
        out.append("JAMS %d S" % round(float(w["ion"])))
    return "   ".join(out)


class Page:
    def __init__(self, tag):
        self.im = Image.new("RGBA", (round(W * S), round(H * S)), "#10151f")
        self.d = ImageDraw.Draw(self.im)
        self.off = (0, 0)
        self._case(tag)
        self.off = (0, -16)        # ship_screen.shift: the page's content sits 16 px up

    # -------- primitives (page pixels)
    def _r(self, x, y, w, h):
        x += self.off[0]; y += self.off[1]
        return [round(x * S), round(y * S), round((x + w) * S) - 1, round((y + h) * S) - 1]

    def rect(self, x, y, w, h, col):
        self.d.rectangle(self._r(x, y, w, h), fill=col)

    def outline(self, x, y, w, h, col, thick=1.0):
        r = self._r(x, y, w, h)
        self.d.rectangle(r, outline=col, width=max(1, round(thick * S)))

    def dashed(self, x, y, w, h, col):
        r = self._r(x, y, w, h)
        t = max(1, round(S))
        for xx in range(r[0], r[2], round(6 * S)):
            self.d.rectangle([xx, r[1], min(r[2], xx + round(3 * S)), r[1] + t - 1], fill=col)
            self.d.rectangle([xx, r[3] - t + 1, min(r[2], xx + round(3 * S)), r[3]], fill=col)
        for yy in range(r[1], r[3], round(6 * S)):
            self.d.rectangle([r[0], yy, r[0] + t - 1, min(r[3], yy + round(3 * S))], fill=col)
            self.d.rectangle([r[2] - t + 1, yy, r[2], min(r[3], yy + round(3 * S))], fill=col)

    def text(self, x, y, s, font="label", col=INK):
        f = FONTS[font]
        self.d.text(((x + self.off[0]) * S, (y + self.off[1] + BASE[font]) * S), s, font=f, fill=col, anchor="ls")

    def width(self, s, font="label"):
        return FONTS[font].getlength(s) / S

    def text_right(self, right, y, s, font="label", col=INK):
        self.text(right - self.width(s, font), y, s, font, col)

    def text_center(self, cx, y, s, font="label", col=INK):
        self.text(cx - self.width(s, font) / 2, y, s, font, col)

    def text_fit(self, x, y, w, s, font="micro", col=INK):
        while s and self.width(s, font) > w:
            s = s[:-1]
        self.text(x, y, s, font, col)

    def wrap(self, x, y, w, s, font="label", col=MUTED, gap=15.0, most=99):
        lines = []
        for para in s.split("\n"):
            ln = ""
            for word in para.split():
                if ln and self.width(ln + " " + word, font) > w:
                    lines.append(ln); ln = word
                else:
                    ln = word if not ln else ln + " " + word
            lines.append(ln)
        for ln in lines[:most]:
            self.text(x, y, ln, font, col); y += gap
        return y

    def pic(self, img, x, y, w, h, tint=None, mul=False):
        img = img.convert("RGBA")
        if tint and mul:                   # as Godot's modulate: the picture's own shading times the colour
            r, g, b = Image.new("RGB", (1, 1), tint).getpixel((0, 0))
            px = img.load()
            for yy in range(img.height):
                for xx in range(img.width):
                    pr, pg, pb, pa = px[xx, yy]
                    px[xx, yy] = (pr * r // 255, pg * g // 255, pb * b // 255, pa)
        elif tint:
            r, g, b = Image.new("RGB", (1, 1), tint).getpixel((0, 0))
            a = img.split()[3]
            img = Image.new("RGBA", img.size, (r, g, b, 255)); img.putalpha(a)
        box = self._r(x, y, w, h)
        img = img.resize((box[2] - box[0] + 1, box[3] - box[1] + 1), Image.NEAREST)
        self.im.alpha_composite(img, (box[0], box[1]))

    def icon(self, name, x, y, w, h, tint=OCHRE):
        self.pic(art("datapad/art/i_%s.png" % name), x, y, w, h, tint)

    def item(self, item_id, x, y, size):
        cell = ITEM_ATLAS.height
        i = ITEMS[item_id]["icon"]
        self.pic(ITEM_ATLAS.crop((i * cell, 0, i * cell + cell, cell)), x, y, size, size)

    def sys_icon(self, key, x, y, size, tint="#6e9a76"):
        i = ICON_ORDER.index(key) if key in ICON_ORDER else 0
        self.pic(SYS_ICONS.crop((i * 32, 0, i * 32 + 32, 32)), x, y, size, size, tint, mul=True)

    def gun(self, wid, x, y, size):
        p = "art/ships/store/%s.png" % wid
        if not os.path.exists(os.path.join(ROOT, p)):
            p = "art/ships/store/%s.png" % WEAPONS[wid].get("variant_of", wid)
        self.pic(art(p), x, y, size, size)

    # -------- the datapad's parts (ui/ship_screen.gd)
    def _case(self, tag):
        self.rect(0, 0, W, H, "#c2643a")
        self.rect(2, 2, W - 4, H - 4, "#f4f1e8")
        self.outline(2, 2, W - 4, H - 4, "#e9b68c")
        self.outline(5, 5, W - 10, H - 10, "#dcd6c8")
        self.icon("mark", 14, 9, 15, 15)
        self.text(34, 8, "TERRAN", "strong")
        self.rect(99, 13, 1, 12, "#9d927c")
        self.text(107, 12, "FIELD DATAPAD", "micro", MUTED)
        w = self.width(tag.upper(), "micro")
        self.rect(W - 22 - w, 17, 4, 4, "#62816e")
        self.text(W - 14 - w, 12, tag.upper(), "micro")

    def frame(self, x, y, w, h, fill, rim="#b5ac9e", hi="#fffdf5", edge="#dad4c7"):
        self.rect(x, y, w, h, fill)
        self.outline(x, y, w, h, rim)
        self.rect(x + 1, y + 1, w - 2, 1, hi)
        self.rect(x + 1, y + 1, 1, h - 3, hi)
        self.rect(x + 2, y + h - 2, w - 3, 1, edge)
        self.rect(x + w - 2, y + 2, 1, h - 4, edge)

    def panel(self, x, y, w, h, icon, heading, right=""):
        self.frame(x, y, w, h, "#f0ede4", "#bdb4a5", "#fffdf7", "#d9d4c7")
        tx = x + 8
        if icon:
            self.icon(icon, x + 6, y + 5, 14, 14)
            tx = x + 24
        self.text(tx, y + 4, heading, "strong")
        if right:
            self.text_right(x + w - 8, y + 8, right, "micro", MUTED)
        self.rect(x + 6, y + 22, w - 13, 1, RULE)

    def button(self, x, y, w, h, label, on=False, font="label", enabled=True, hover=False):
        if not enabled:
            self.frame(x, y, w, h, "#e6e4de", "#d0c9bb", "#f2f0ea", "#dcd7cc")
        elif on:
            self.frame(x, y, w, h, "#f0d4b9", "#c3b8a5", "#f9e8d2", "#bd8b67")
        else:
            self.frame(x, y, w, h, "#f0eee7", "#c3b8a5", "#fffdf6", "#d5cfc1")
        col = INK if on else (MUTED if enabled else GREY)
        fh = {"label": 13, "micro": 9, "strong": 16}[font]
        self.text_center(x + w / 2, y + (h - fh) // 2 + 1, label, font, col)
        if on:
            self.rect(x, y + h - 2, w, 2, ORANGE)
        if hover:
            self.outline(x, y, w, h, ORANGE)

    def solid(self, x, y, w, h, label, enabled=True):
        self.rect(x, y, w, h, "#a9552f" if enabled else "#c9b4a6")
        self.outline(x, y, w, h, "#7c3d22" if enabled else "#a8968a")
        self.rect(x + 1, y + 1, w - 2, 1, "#c87650" if enabled else "#d6c6ba")
        self.text_center(x + w / 2, y + (h - 16) // 2 + 1, label, "strong", "#fff6ea")

    def scope(self, x, y, w, h):
        self.rect(x, y, w, h, "#3d4946")
        for xx in range(12, int(w), 14):
            for yy in range(10, int(h), 14):
                self.rect(x + xx, y + yy, 1, 1, "#48544e")
        self.outline(x, y, w, h, "#343b35")
        self.outline(x + 1, y + 1, w - 2, h - 2, "#71806b")
        for cx, cy, sx, sy in [(6, 6, 1, 1), (w - 7, 6, -1, 1), (6, h - 7, 1, -1), (w - 7, h - 7, -1, -1)]:
            self.rect(x + cx + (0 if sx > 0 else -9), y + cy, 10, 1, "#b5bc9c")
            self.rect(x + cx, y + cy + (0 if sy > 0 else -7), 1, 8, "#b5bc9c")

    def pips(self, x, y, n, filled, w=5.0, h=9.0, gap=2.0, on=PIP_ON, off=PIP_OFF):
        for i in range(n):
            self.rect(x + i * (w + gap), y, w, h, on if i < filled else off)
            self.outline(x + i * (w + gap), y, w, h, "#4d5a4e" if i < filled else "#bdb4a5")

    def bottom(self, status, leave="Leave"):
        self.off = (0, 0)
        self.text_fit(61, 391, 556, status, "label")
        self.solid(625, 388, 82, 22, leave)
        self.off = (0, -16)

    def pointer(self, x, y):
        """The mouse, as an arrow (no circles)."""
        px, py = (x + self.off[0]) * S, (y + self.off[1]) * S
        pts = [(0, 0), (0, 17), (4.5, 13), (8, 20), (10.5, 19), (7, 12), (12.5, 12)]
        poly = [(px + a * S * 0.55, py + b * S * 0.55) for a, b in pts]
        self.d.polygon(poly, fill="#fffdf7", outline="#1d201c", width=2)

    def save(self, name):
        os.makedirs(OUT, exist_ok=True)
        p = os.path.join(OUT, name)
        self.im.convert("RGB").save(p)
        return p


# ---------------------------------------------------------------- shared pieces

def scrip_box(p, credits, x=544, y=54, w=171):
    p.frame(x, y, w, 24, "#f8f6ef")
    p.icon("scrip", x + 6, y + 4, 16, 16)
    p.text(x + 26, y + 4, "{:,}".format(credits), "strong")
    p.text_right(x + w - 8, y + 8, "SCRIP", "micro", MUTED)


def weapon_card(p, wid, x, y, w, h, price=None, tag="", picked=False, hover=False, sold=False, note=""):
    wd = WEAPONS[wid]
    p.frame(x, y, w, h, "#f8f6ef" if picked else "#f0ede4", ORANGE if picked else "#bdb4a5")
    if picked:
        p.outline(x, y, w, h, ORANGE, 2)
    elif hover:
        p.outline(x, y, w, h, ORANGE)
    size = min(48, h - 32)
    p.gun(wid, x + (w - size) / 2, y + 2, size)
    if tag:
        p.rect(x + 3, y + 3, p.width(tag, "micro") + 6, 12, "#3d4946")
        p.text(x + 6, y + 4, tag, "micro", SCOPE_TEXT)
    if p.width(wd["name"], "label") <= w - 10:
        p.text(x + 5, y + h - 30, wd["name"], "label", INK)
    else:
        p.text_fit(x + 5, y + h - 28, w - 10, wd["name"].upper(), "micro", INK)
    cost = int(wd["power"])
    p.icon("bolt", x + 5, y + h - 14, 9, 9)
    p.pips(x + 16, y + h - 14, cost, cost, 5, 9, 2)
    if price is not None:
        s = "{:,}".format(price)
        p.text_right(x + w - 6, y + h - 13, s, "micro", OCHRE)
        p.icon("scrip", x + w - 18 - p.width(s, "micro"), y + h - 15, 11, 11)
    if note:
        p.text_right(x + w - 6, y + h - 13, note, "micro", MUTED)
    if sold:
        p.rect(x + 1, y + 1, w - 2, h - 2, "#ece9e0")
        p.text_center(x + w / 2, y + h / 2 - 5, "SOLD", "micro", GREY)


def empty_card(p, x, y, w, h, words, sub=""):
    p.rect(x, y, w, h, "#ebe8df")
    p.dashed(x, y, w, h, "#bdb4a5")
    p.text_center(x + w / 2, y + h / 2 - (10 if sub else 5), words, "micro", GREY)
    if sub:
        p.text_center(x + w / 2, y + h / 2 + 3, sub, "micro", GREY)


def stat_lines(p, x, y, wd):
    """A weapon's numbers, each with its icon: power, damage and shots, charge, effects."""
    p.icon("bolt", x, y, 11, 11)
    p.text(x + 16, y + 1, "POWER", "micro", MUTED)
    p.pips(x + 70, y + 1, int(wd["power"]), int(wd["power"]), 5, 9, 2)
    y += 15
    p.icon("blaster", x - 1, y - 1, 13, 13)
    dmg = "%d DAMAGE" % int(wd["damage"]) + (" x %d SHOTS" % int(wd["shots"]) if int(wd["shots"]) > 1 else "")
    if wd.get("type") == "beam":
        dmg = "%d DAMAGE A ROOM" % int(wd["damage"])
    if int(wd["damage"]) == 0:
        dmg = "NO HULL DAMAGE"
    p.text(x + 16, y + 1, dmg, "micro", INK)
    y += 15
    p.rect(x, y + 3, 11, 5, PIP_OFF); p.rect(x, y + 3, 7, 5, ORANGE); p.outline(x, y + 3, 11, 5, "#8a7f70")
    p.text(x + 16, y + 1, "CHARGES IN %d S" % round(float(wd["charge"])), "micro", INK)
    y += 15
    e = effect_words(wd)
    if wd.get("ammo"):
        e = ("USES %d MISSILE  " % int(wd["ammo"])) + e
    if e:
        p.icon("power", x, y, 11, 11)
        p.text_fit(x + 16, y + 1, 150, e, "micro", OCHRE)
        y += 15
    return y


def description(p, x, y, w, h, heading, picture=None, lines=None, about="", foot=None, button=None, kind=""):
    p.panel(x, y, w, h, "blaster" if kind == "weapon" else ("system" if kind == "system" else "inventory"), heading)
    cy = y + 30
    if picture:
        picture(cy)
        cy += 78
    if lines:
        cy = lines(cy) + 2
    p.rect(x + 8, cy, w - 16, 1, RULE)
    cy += 6
    room = (y + h - (58 if foot else 40)) - cy
    p.wrap(x + 9, cy, w - 18, about, "label", MUTED, 15, max(1, int(room // 15)))
    if foot:
        p.text(x + 9, y + h - 52, foot, "micro", MUTED)
    if button:
        p.solid(x + 8, y + h - 34, w - 16, 26, button[0], button[1] if len(button) > 1 else True)


# ---------------------------------------------------------------- the store

def store_frame(p, selling, page, credits, ship_guns, hold, augs):
    p.button(56, 54, 68, 24, "Buy", on=not selling, font="strong")
    p.button(128, 54, 68, 24, "Sell", on=selling, font="strong")
    names = ["Weapons & augments", "Systems & goods"] if not selling else ["Guns & augments", "Salvage & goods"]
    for i, n in enumerate(names):
        p.button(202 + i * 170, 54, 166, 24, n, on=page == i)
    scrip_box(p, credits)


def store_left(p, stock, hull, full):
    # supplies, as FTL's items: what you have and a price to buy one more
    p.panel(56, 84, 140, 112, "bolt", "Supplies")
    rows = [("Fuel", "power", 3, stock["fuel"]), ("Missiles", "blaster", 8, stock["missiles"]),
            ("Drone parts", "tool", 2, stock["drone_parts"])]
    for i, (name, ic, have, price) in enumerate(rows):
        yy = 110 + i * 28
        p.icon(ic, 62, yy + 2, 14, 14)
        p.text(81, yy, name, "label")
        p.text(81, yy + 13, "YOU HAVE %d" % have, "micro", MUTED)
        p.button(150, yy + 1, 40, 22, str(price), font="micro")
        p.icon("scrip", 155, yy + 6, 9, 9)
    # repair
    p.panel(56, 202, 140, 96, "power", "Hull")
    p.text(64, 228, "HULL %d / %d" % (hull, full), "micro", INK if hull >= full else BAD)
    for i in range(full):
        p.rect(64 + (i % 15) * 8, 242 + (i // 15) * 11, 6, 9, PIP_ON if i < hull else PIP_OFF)
        p.outline(64 + (i % 15) * 8, 242 + (i // 15) * 11, 6, 9, "#4d5a4e" if i < hull else "#bdb4a5")
    p.button(62, 268, 58, 22, "FIX 1  %d" % stock["repair"], font="micro")
    p.button(124, 268, 66, 22, "ALL  %d" % (stock["repair"] * (full - hull)), font="micro")


def your_ship(p, guns, hold, augs, x=56, y=304, w=140, h=78):
    """What you have now: the guns on your mounts and in the hold, and your augments."""
    p.panel(x, y, w, h, "system", "Your ship")
    for i, g in enumerate(guns):
        bx = x + 7 + i * 32
        p.frame(bx, y + 28, 29, 24, "#f8f6ef", "#bdb4a5")
        if g:
            p.gun(g, bx + 2, y + 28, 24)
        else:
            p.dashed(bx + 2, y + 30, 25, 20, "#cfc8ba")
        p.text(bx + 1, y + 29, str(i + 1), "micro", MUTED)
    p.text(x + 8, y + 58, "HOLD %d   AUGMENTS %d/3" % (len(hold), len(augs)), "micro", MUTED)


def mock_store_buy():
    stock = STORES["moogli_trader"]
    p = Page(stock["name"])
    store_frame(p, False, 0, 1240, None, None, None)
    store_left(p, stock, 22, 30)
    guns, hold, augs = ["burst_laser", "missile_launcher", ""], ["rabble_laser"], ["coil_tune"]
    your_ship(p, guns, hold, augs)
    # weapons: two rows of three cards, so six fit without scrolling
    p.panel(202, 84, 336, 192, "blaster", "Weapons", "5 FOR SALE")
    ws = stock["weapons"]
    for i in range(6):
        x, y = 208 + (i % 3) * 110, 108 + (i // 3) * 84
        if i < len(ws):
            tag = "IN HOLD" if ws[i] in hold else ("FITTED" if ws[i] in guns else "")
            weapon_card(p, ws[i], x, y, 106, 80, price=round(WEAPONS[ws[i]]["price"] * stock["markup"]), tag=tag,
                        picked=i == 1, hover=False, sold=False)
        else:
            empty_card(p, x, y, 106, 80, "SOLD OUT")
    # augments: up to three
    p.panel(202, 282, 336, 100, "system", "Augments", "YOU HAVE 1 OF 3")
    aug_ids = stock["augments"] + ["coil_tune"]
    for i, a in enumerate(aug_ids[:3]):
        x = 208 + i * 110
        owned = a in augs
        p.frame(x, 306, 106, 70, "#f0ede4", "#bdb4a5")
        if i == 0:
            p.outline(x, 306, 106, 70, ORANGE)
        p.frame(x + 39, 310, 28, 28, "#3d4946", "#343b35", "#71806b", "#2c332f")
        p.icon("tool" if i == 0 else ("power" if i == 1 else "bolt"), x + 45, 316, 16, 16, SCOPE_TEXT)
        p.text_center(x + 53, 342, AUGMENTS[a]["name"] if p.width(AUGMENTS[a]["name"]) < 98 else AUGMENTS[a]["name"].split("'s ")[-1].capitalize(), "label")
        if owned:
            p.text_center(x + 53, 360, "ON YOUR SHIP", "micro", MUTED)
        else:
            s = str(round(AUGMENTS[a]["price"] * stock["markup"]))
            p.icon("scrip", x + 53 - (p.width(s, "micro") + 13) / 2, 358, 10, 10)
            p.text(x + 53 - (p.width(s, "micro") + 13) / 2 + 13, 360, s, "micro", OCHRE)
    p.pointer(370, 156)
    # description: the hovered or picked thing
    wid = ws[1]
    wd = WEAPONS[wid]
    description(p, 544, 84, 171, 298, wd["name"],
                picture=lambda cy: (p.scope(552, cy, 155, 72), p.gun(wid, 594, cy + 1, 70)),
                lines=lambda cy: stat_lines(p, 554, cy, wd), about=wd.get("about", ""),
                foot="1 IN YOUR HOLD   1 FREE MOUNT", button=("Buy for %d" % round(wd["price"] * stock["markup"]),),
                kind="weapon")
    p.bottom("Point at anything to read about it. Click a card, then Buy. Six to a section: no scrolling.")
    return p.save("space_store_buy_1080p.png")


def mock_store_goods():
    stock = STORES["moogli_trader"]
    p = Page(stock["name"])
    store_frame(p, False, 1, 1240, None, None, None)
    store_left(p, stock, 22, 30)
    your_ship(p, ["burst_laser", "missile_launcher", ""], ["rabble_laser"], ["coil_tune"])
    # systems: a level for Scrip alone, two columns of four
    p.panel(202, 84, 336, 140, "system", "Systems", "A LEVEL, NO PARTS")
    offers = [("shields", 1, 2, 288), ("engines", 1, 2, 230), ("weapons", 2, 3, 346), ("life", 1, 2, 173),
              ("pilot", 1, 2, 202), ("drones", 0, 1, 260)]
    for i, (k, lv, mx, price) in enumerate(offers):
        x, y = 208 + (i % 2) * 165, 108 + (i // 2) * 37
        hover = i == 0
        p.frame(x, y, 161, 33, "#f8f6ef" if hover else "#f0ede4", ORANGE if hover else "#bdb4a5")
        if hover:
            p.outline(x, y, 161, 33, ORANGE, 2)
        p.sys_icon(k, x + 5, y + 6, 20)
        p.text(x + 30, y + 3, SYS_LABEL[k], "label")
        p.pips(x + 30, y + 19, 4, lv, 6, 8, 2)
        p.pips(x + 30 + lv * 8, y + 19, 1, 0, 6, 8, 2, off="#f0d4b9")
        s = str(price)
        p.text_right(x + 155, y + 19, s, "micro", OCHRE)
        p.icon("scrip", x + 141 - p.width(s, "micro"), y + 17, 10, 10)
    # trade goods: a grid of ten, five to a row, the whole name on up to two lines
    p.panel(202, 230, 336, 152, "inventory", "Trade goods", "THEY SELL 4")
    goods = stock["goods"]
    for i in range(10):
        x, y = 208 + (i % 5) * 66, 254 + (i // 5) * 62
        if i < len(goods):
            g = goods[i]
            p.frame(x, y, 62, 58, "#f0ede4", "#bdb4a5")
            p.item(g, x + 19, y + 3, 24)
            p.wrap(x + 4, y + 29, 56, ITEMS[g]["name"].upper(), "micro", INK, 9, 2)
            s = str(round(TRADE[g] * stock["sells_at"]))
            p.icon("scrip", x + 4, y + 46, 9, 9)
            p.text(x + 15, y + 47, s, "micro", OCHRE)
            p.text_right(x + 58, y + 47, "x%d" % [3, 0, 1, 5][i % 4], "micro", MUTED)
        else:
            p.rect(x, y, 62, 58, "#ebe8df")
            p.dashed(x, y, 62, 58, "#d0c9bb")
    p.pointer(300, 126)
    k = "shields"
    description(p, 544, 84, 171, 298, "Shields: 1 to 2",
                picture=lambda cy: (p.scope(552, cy, 155, 72), p.sys_icon(k, 610, cy + 16, 40, "#8fc39a")),
                lines=lambda cy: (p.text(554, cy, "NOW: 1 LAYER AT 2 BARS", "micro", INK),
                                  p.text(554, cy + 14, "NEXT: +1 BAR", "micro", OCHRE),
                                  p.wrap(554, cy + 28, 152, SYS_EFFECT[k].upper(), "micro", MUTED, 12, 2))[-1],
                about=SYS_ABOUT[k] + " Freya fits it for less, with parts.",
                foot="NO PARTS NEEDED HERE", button=("Fit for 288",), kind="system")
    p.bottom("Systems, then goods, on the second page. A store's whole stock fits on two pages.")
    return p.save("space_store_systems_goods_1080p.png")


def mock_store_sell():
    stock = STORES["moogli_trader"]
    p = Page(stock["name"])
    store_frame(p, True, 0, 1240, None, None, None)
    store_left(p, stock, 22, 30)
    guns, hold, augs = ["burst_laser", "missile_launcher", ""], ["rabble_laser", "ion_blast"], ["coil_tune"]
    your_ship(p, guns, hold, augs)
    p.panel(202, 84, 336, 108, "blaster", "On your mounts", "THE LAST GUN STAYS")
    for i, g in enumerate(guns):
        x = 208 + i * 110
        if g:
            weapon_card(p, g, x, 108, 106, 80, price=WEAPONS[g]["price"] // 2, tag="MOUNT %d" % (i + 1), hover=i == 0)
        else:
            empty_card(p, x, 108, 106, 80, "MOUNT %d" % (i + 1), "EMPTY")
    p.panel(202, 198, 336, 108, "inventory", "In the hold", "%d GUNS" % len(hold))
    for i in range(3):
        x = 208 + i * 110
        if i < len(hold):
            weapon_card(p, hold[i], x, 222, 106, 80, price=WEAPONS[hold[i]]["price"] // 2, picked=i == 1)
        else:
            empty_card(p, x, 222, 106, 80, "EMPTY")
    p.panel(202, 312, 336, 70, "system", "Augments", "SELL FOR HALF")
    for i in range(3):
        x = 208 + i * 110
        if i < len(augs):
            a = augs[i]
            p.frame(x, 336, 106, 40, "#f0ede4", "#bdb4a5")
            p.text_center(x + 53, 340, AUGMENTS[a]["name"].split("'s ")[-1].capitalize(), "label")
            s = "+%d" % (AUGMENTS[a]["price"] // 2)
            p.text_center(x + 53, 358, s, "micro", OCHRE)
        else:
            empty_card(p, x, 336, 106, 40, "EMPTY SLOT")
    p.pointer(372, 266)
    wid = hold[1]
    wd = WEAPONS[wid]
    description(p, 544, 84, 171, 298, wd["name"],
                picture=lambda cy: (p.scope(552, cy, 155, 72), p.gun(wid, 594, cy + 1, 70)),
                lines=lambda cy: stat_lines(p, 554, cy, wd), about=wd.get("about", ""),
                foot="IN YOUR HOLD, NOT FITTED", button=("Sell for %d" % (wd["price"] // 2),), kind="weapon")
    p.bottom("Selling: your mounts and your hold, side by side. Salvage and goods are on the second page.")
    return p.save("space_store_sell_1080p.png")


# ---------------------------------------------------------------- the ship screen

SHIP_TABS = ["Upgrades", "Equipment", "Crew", "Contracts", "Hangar"]


def ship_frame(p, tab, ship_label):
    for i, t in enumerate(SHIP_TABS):
        p.button(56 + i * 96, 54, 92, 24, t, on=SHIP_TABS[i] == tab)
    p.frame(544, 54, 171, 24, "#f8f6ef")
    p.text(550, 57, ship_label, "label")
    p.text_right(709, 62, "FLYING", "micro", "#62816e")


def ship_picture(p, ship, x, y, w, h, mounts=True, label=True, hull_now=None):
    p.scope(x, y, w, h)
    d = ship
    hull = art(d["art"].replace("res://", ""))
    inside = art(d["interior"].replace("res://", "")) if d.get("interior") else None
    k = min((w - 24) / hull.width, (h - 30) / hull.height)
    pw, ph = hull.width * k, hull.height * k
    ox, oy = x + (w - pw) / 2, y + 16 + (h - 24 - ph) / 2
    p.pic(hull, ox, oy, pw, ph)
    if inside:
        p.pic(inside, ox, oy, pw, ph)
    if mounts:
        sc = float(d.get("art_scale", 2))
        for i, m in enumerate(d.get("mounts", [])[:len(d.get("weapons", []))]):
            mx, my = ox + m[0] * sc * k, oy + m[1] * sc * k
            p.rect(mx - 5, my - 5, 11, 11, "#f2c94c")
            p.outline(mx - 5, my - 5, 11, 11, "#1d201c")
            p.text_center(mx + 0.5, my - 5, str(i + 1), "micro", "#1d201c")
    if label:
        p.text(x + 14, y + 7, d.get("name", "COVERED FIGHTER").upper(), "micro", SCOPE_TEXT)
        if hull_now is not None:
            p.text_right(x + w - 14, y + 7, "HULL %d / %d" % (hull_now, d["hull"]), "micro", SCOPE_TEXT)


def mock_equipment():
    ship = player_ship("terran_patrol")
    p = Page("Freya's bench")
    ship_frame(p, "Equipment", ship["name"])
    ship_picture(p, ship, 56, 84, 482, 112, hull_now=12)
    p.text(70, 180, "YELLOW TAGS: WHERE EACH MOUNT SITS", "micro", SCOPE_TEXT)
    guns = ["burst_laser", "missile_launcher", ""]
    p.panel(56, 202, 482, 96, "blaster", "Weapons", "2 OF 3 MOUNTS FITTED   NEEDS 3 POWER")
    for i, g in enumerate(guns):
        x = 62 + i * 158
        if g:
            weapon_card(p, g, x, 226, 154, 66, tag="MOUNT %d" % (i + 1), hover=i == 1)
        else:
            empty_card(p, x, 226, 154, 66, "MOUNT %d: EMPTY" % (i + 1), "DROP A GUN HERE")
    hold = ["rabble_laser", "ion_blast", "heavy_laser", "missile_launcher"]
    p.panel(56, 304, 482, 78, "inventory", "Hold", "%d OF 6" % len(hold))
    for i in range(6):
        x = 62 + i * 79
        if i < len(hold):
            p.frame(x, 328, 75, 48, "#f0ede4", "#bdb4a5")
            if i == 1:
                p.outline(x, 328, 75, 48, ORANGE, 2)
            p.gun(hold[i], x + 1, 330, 28)
            p.wrap(x + 30, 332, 43, WEAPONS[hold[i]]["name"].upper(), "micro", INK, 10, 2)
            cost = int(WEAPONS[hold[i]]["power"])
            p.icon("bolt", x + 4, 362, 8, 8)
            p.pips(x + 14, 362, cost, cost, 4, 8, 2)
        else:
            p.rect(x, 328, 75, 48, "#ebe8df")
            p.dashed(x, 328, 75, 48, "#d0c9bb")
    # right: augments, supplies, description
    p.panel(544, 84, 171, 92, "system", "Augments", "1 OF 3")
    for i, a in enumerate(["coil_tune", "", ""]):
        y = 108 + i * 22
        if a:
            p.frame(550, y, 159, 19, "#f8f6ef")
            p.text_fit(556, y + 3, 147, AUGMENTS[a]["name"], "label")
        else:
            p.rect(550, y, 159, 19, "#ebe8df")
            p.dashed(550, y, 159, 19, "#d0c9bb")
            p.text(556, y + 6, "EMPTY SLOT", "micro", GREY)
    p.frame(544, 182, 171, 24, "#f8f6ef")
    p.text(552, 189, "FUEL 3   MISSILES 8   PARTS 2", "micro", INK)
    wid = hold[1]
    wd = WEAPONS[wid]
    description(p, 544, 212, 171, 170, wd["name"], lines=lambda cy: stat_lines(p, 554, cy, wd),
                about=wd.get("about", ""), button=("Fit on mount 3",), kind="weapon")
    p.pointer(140, 358)
    p.bottom("Drag a gun between a mount and the hold, or click it. The ship shows where each mount sits.")
    return p.save("space_ship_equipment_1080p.png")


SYS_COST = {"shields": 120, "engines": 90, "weapons": 140, "life": 60, "pilot": 70, "drones": 110, "medbay": 80, "pods": 100}


def mock_upgrades():
    ship = dict(COVERED)
    p = Page("Freya's bench")
    ship_frame(p, "Upgrades", "Covered fighter")
    p.panel(56, 84, 482, 176, "system", "Systems", "CLICK A BAR TO UPGRADE")
    systems = [("shields", 2, 8), ("engines", 2, 8), ("weapons", 3, 8), ("life", 1, 3), ("pilot", 1, 3),
               ("drones", 0, 6), ("pods", 1, 3), ("medbay", 1, 3)]
    for i, (k, lv, mx) in enumerate(systems):
        x = 64 + i * 59
        hover = k == "shields"
        p.frame(x, 108, 55, 146, "#f8f6ef" if hover else "#f0ede4", ORANGE if hover else "#d0c9bb")
        if hover:
            p.outline(x, 108, 55, 146, ORANGE, 2)
        p.sys_icon(k, x + 18, 112, 20, PIP_ON if lv else GREY)
        # the bars, bottom up: owned green, the next one ochre, the rest pale; FTL's column
        for b in range(8):
            by = 214 - b * 11
            if b >= mx:
                continue
            col = PIP_ON if b < lv else ("#f0d4b9" if b == lv else PIP_OFF)
            rim = "#4d5a4e" if b < lv else (ORANGE if b == lv else "#bdb4a5")
            p.rect(x + 12, by, 31, 8, col)
            p.outline(x + 12, by, 31, 8, rim)
        p.text_center(x + 27.5, 226, SYS_LABEL[k].upper()[:9], "micro", INK)
        if lv < mx:
            s = str(SYS_COST[k])
            p.button(x + 5, 238, 45, 14, "", font="micro", hover=hover)
            p.icon("scrip", x + 27 - (p.width(s, "micro") + 11) / 2, 240, 9, 9)
            p.text(x + 27 - (p.width(s, "micro") + 11) / 2 + 11, 241, s, "micro", OCHRE)
        else:
            p.text_center(x + 27.5, 241, "MAX", "micro", MUTED)
    # hull, tank, tether as short columns
    p.panel(56, 266, 236, 116, "power", "Hull & tank")
    for i, (name, lv, mx, cost) in enumerate([("HULL", 2, 5, 150), ("TANK", 3, 5, 200), ("TETHER", 0, 1, 180)]):
        x = 64 + i * 75
        p.frame(x, 290, 71, 86, "#f0ede4", "#d0c9bb")
        for b in range(mx):
            col = PIP_ON if b < lv else ("#f0d4b9" if b == lv else PIP_OFF)
            p.rect(x + 8 + b * 11, 298, 9, 22, col)
            p.outline(x + 8 + b * 11, 298, 9, 22, "#4d5a4e" if b < lv else (ORANGE if b == lv else "#bdb4a5"))
        p.text(x + 8, 326, name, "micro", INK)
        p.text(x + 8, 338, {"HULL": "+5 HULL", "TANK": "RING 4", "TETHER": "BOARDERS"}[name], "micro", MUTED)
        s = str(cost)
        p.button(x + 6, 354, 59, 16, "", font="micro")
        p.icon("scrip", x + 35 - (p.width(s, "micro") + 11) / 2, 357, 9, 9)
        p.text(x + 35 - (p.width(s, "micro") + 11) / 2 + 11, 358, s, "micro", OCHRE)
    # reactor, FTL's long row
    p.panel(298, 266, 240, 116, "bolt", "Reactor", "8 POWER")
    for b in range(15):
        col = PIP_ON if b < 8 else ("#f0d4b9" if b == 8 else PIP_OFF)
        p.rect(306 + b * 15, 296, 12, 30, col)
        p.outline(306 + b * 15, 296, 12, 30, "#4d5a4e" if b < 8 else (ORANGE if b == 8 else "#bdb4a5"))
    p.text(306, 334, "POWER TO SHARE BETWEEN SYSTEMS IN A FIGHT", "micro", MUTED)
    p.button(306, 350, 224, 22, "", font="micro")
    p.text(316, 356, "+1 POWER", "micro", INK)
    p.icon("scrip", 470, 355, 10, 10)
    p.text(484, 356, "95", "micro", OCHRE)
    p.item("coil_wire", 502, 353, 14)
    p.text(518, 356, "x2", "micro", INK)
    # right: the ship, then what the hovered system does and costs
    ship["name"] = "Covered fighter"
    ship_picture(p, ship, 544, 84, 171, 96, mounts=False, label=False)
    k = "shields"
    def costs(cy):
        p.text(554, cy, "NOW 2 BARS: 1 LAYER", "micro", INK)
        p.text(554, cy + 14, "NEXT +1 BAR", "micro", OCHRE)
        cy += 32
        p.text(554, cy, "COSTS (FREYA: 20% OFF)", "micro", MUTED)
        cy += 14
        for item, n, have in [("coil_wire", 2, 5), ("circuit_board", 1, 0)]:
            p.item(item, 554, cy - 3, 12)
            p.text(570, cy, "%d %s   HAVE %d" % (n, ITEMS[item]["name"].upper(), have), "micro", INK if have >= n else BAD)
            cy += 14
        p.icon("scrip", 554, cy - 2, 10, 10)
        p.text(570, cy, "120 SCRIP   HAVE 1,240", "micro", OCHRE)
        return cy + 14
    description(p, 544, 186, 171, 196, "Shields: 2 to 3", lines=costs, about=SYS_ABOUT[k],
                button=("Needs 1 circuit board", False), kind="system")
    p.pointer(105, 200)
    p.bottom("Each system is a column of bars, as in FTL. Point at one to see what the next bar does and costs.")
    return p.save("space_ship_upgrades_1080p.png")


def mock_hangar():
    p = Page("Freya's bench")
    ship_frame(p, "Hangar", "Terran patrol")
    p.panel(56, 84, 659, 298, "map", "Hangar", "6 SHIPS   CLICK ONE TO LOOK AT IT")
    ships = ["starter", "covered_fighter", "terran_patrol", "duelist_fang", "hearthbarge", "long_wren"]
    for i in range(8):
        x, y = 62 + (i % 4) * 162, 108 + (i // 4) * 136
        if i >= len(ships):
            p.rect(x, y, 158, 130, "#ebe8df")
            p.dashed(x, y, 158, 130, "#d0c9bb")
            p.text_center(x + 79, y + 56, "EMPTY BERTH", "micro", GREY)
            p.text_center(x + 79, y + 68, "CAPTURE OR EARN A SHIP", "micro", GREY)
            continue
        sid = ships[i]
        d = player_ship(sid)
        flying = sid == "terran_patrol"
        p.frame(x, y, 158, 130, "#f8f6ef" if flying else "#f0ede4", ORANGE if flying else "#bdb4a5")
        if flying:
            p.outline(x, y, 158, 130, ORANGE, 2)
        elif i == 3:
            p.outline(x, y, 158, 130, ORANGE)
        ship_picture(p, d, x + 5, y + 5, 148, 70, mounts=False, label=False)
        p.text_fit(x + 8, y + 79, 142, d["name"], "strong")
        guns = len(d.get("weapons", []))
        p.text(x + 8, y + 97, "HULL %d   %d GUNS   %d CREW" % (int(d.get("hull", 12)), guns, int(d.get("seats", 0))), "micro", MUTED)
        if flying:
            p.rect(x + 5, y + 111, 148, 15, "#62816e")
            p.text_center(x + 79, y + 114, "FLYING", "micro", IVORY)
        else:
            p.button(x + 5, y + 111, 148, 15, "Fly this ship", font="micro", hover=i == 3)
    p.pointer(590, 238)
    p.bottom("Every ship you own on one page, instead of stepping through them one at a time.")
    return p.save("space_ship_hangar_1080p.png")


if __name__ == "__main__":
    for f in (mock_store_buy, mock_store_goods, mock_store_sell, mock_equipment, mock_upgrades, mock_hangar):
        print(f())
