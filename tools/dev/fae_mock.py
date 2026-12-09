"""Mock-ups of The Gloaming Table (9 Dec 2026), following scripts/arcade_cards.gd at 640 x 360. Not screenshots.
Run: python3 -I tools/dev/fae_mock.py . docs/mockups   (needs tools/dev/arcade_mock.py beside it)"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(HERE, "arcade_mock.py")).read().split("# ---- 1.")[0]
exec(src)
C.update({"CREAM": "#1d1830", "PANEL": "#2b2344", "IVORY": "#fff6dc", "INK": "#eee6fa", "MUTED": "#a89bc4", "RULE": "#4a3d6b",
          "OCHRE": "#e0b84e", "ORANGE": "#7a4fb0", "TEAL": "#7fd6b4", "COPPER": "#5b3f8f", "COPPER_DARK": "#2a1c47",
          "COPPER_LIT": "#b995e8", "SCREEN_TEXT": "#d9f2e2", "RED": "#e0607a", "GOLD": "#f0cc60",
          "EDGE": "#6a55a0", "HILITE": "#4a3d6b", "SHADE": "#1a1430", "PANEL_HOVER": "#3a2f5c"})
SCENE = Image.open(os.path.join(ROOT, "art/arcade/gloaming_table.png")).convert("RGBA")
DARK = "#0a0817"
RANKS = ["", "A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]
INKS = ["#3f8a4a", "#c7742a", "#a4472f", "#3f6fa8"]
COURTS = ["SPRING", "SUMMER", "AUTUMN", "WINTER"]

def panel(cv, x, y, w, h, hov=False):
    cv.rect(x, y, w, h, C["EDGE"]); cv.rect(x + 1, y + 1, w - 2, h - 2, C["PANEL_HOVER"] if hov else C["PANEL"])
    cv.rect(x + 1, y + 1, w - 2, 1, C["HILITE"]); cv.rect(x + 1, y + h - 2, w - 2, 1, C["SHADE"])
def button(cv, x, y, w, h, label, lit=False, enabled=True):
    lit = lit and enabled
    cv.rect(x, y, w, h, "#3f2670" if lit else C["EDGE"]); cv.rect(x + 1, y + 1, w - 2, h - 2, C["ORANGE"] if lit else (C["PANEL"] if enabled else "#221b36"))
    cv.rect(x + 1, y + 1, w - 2, 1, "#a680dc" if lit else C["HILITE"]); cv.rect(x + 1, y + h - 2, w - 2, 1, "#5a3890" if lit else C["SHADE"])
    cv.txt_c(x + w / 2, y + (h - 13) / 2, label, "label", C["IVORY"] if lit else (C["INK"] if enabled else C["MUTED"]))
def suit(cv, s, cx, cy, k, col):
    if s == 0: cv.poly([(cx, cy - k), (cx + k * .75, cy), (cx, cy + k), (cx - k * .75, cy)], col)
    elif s == 1:
        q = k * .3; cv.poly([(cx, cy - k), (cx + q, cy - q), (cx + k, cy), (cx + q, cy + q), (cx, cy + k), (cx - q, cy + q), (cx - k, cy), (cx - q, cy - q)], col)
    elif s == 2: cv.poly([(cx, cy - k), (cx + k, cy + k * .8), (cx - k, cy + k * .8)], col)
    else:
        h = k * .5; cv.poly([(cx - h, cy - k), (cx + h, cy - k), (cx + k, cy), (cx + h, cy + k), (cx - h, cy + k), (cx - k, cy)], col)
def lighten(c, t):
    r, g, b, _ = rgba(c); return "#%02x%02x%02x" % tuple(round(v + (255 - v) * t) for v in (r, g, b))
def card(cv, x, y, rank=1, s=0, neg=False, star=False, gilt=False, down=False):
    cv.poly(cv.cut(x + 1, y + 2, 30, 42, 3), "#000000", 90); cv.poly(cv.cut(x - 1, y - 1, 32, 44, 3), "#150f24")
    if down:
        cv.poly(cv.cut(x, y, 30, 42, 3), "#4a2f7a"); e = [(x + 4, y + 4), (x + 25, y + 4), (x + 25, y + 37), (x + 4, y + 37), (x + 4, y + 4)]
        cv.line(e, "#8f6fd0"); suit(cv, 1, x + 15, y + 21, 8, "#f0cc60"); return
    cv.poly(cv.cut(x, y, 30, 42, 3), "#f7ecc9" if star else ("#2a2238" if neg else "#f2efe7"))
    if gilt or star:
        e = cv.cut(x + 1, y + 1, 28, 40, 3); cv.line(e + [e[0]], "#d8aa3f")
    if star:
        suit(cv, 1, x + 15, y + 25, 9, "#d8aa3f"); cv.txt(x + 4, y + 2, "WILD", "micro", "#a45736"); return
    col = lighten(INKS[s], .45) if neg else INKS[s]
    cv.txt(x + 3, y + 1, ("-" if neg else "") + RANKS[rank], "strong", col); suit(cv, s, x + 17, y + 28, 6, col)
def tag(cv, x, y, s, col):
    w = cv.width(s, "micro") + 8; cv.rect(x, y, w, 13, DARK, 200); cv.txt(x + 4, y, s, "micro", col)

def base(boss=None, hands=True, msg="", turn=True, patrons=(), tip="", hover_seat=-1, sell=-1):
    cv = Canvas(Image.new("RGBA", (640, 360)))
    W, H = 640, 360
    cv.rect(0, 0, W, H, C["COPPER_DARK"]); cv.rect(1, 1, W - 2, H - 2, C["COPPER"]); cv.rect(2, 2, W - 4, 1, C["COPPER_LIT"])
    cv.poly(cv.cut(4, 4, W - 8, H - 8, 4), C["CREAM"])
    cv.txt(12, 6, "The Gloaming Table", "strong", C["OCHRE"])
    cv.txt(12 + cv.width("The Gloaming Table", "strong") + 6, 9, "|  FAE CASINO", "micro", C["MUTED"])
    hint = "H HIT   S STAND   D DOUBLE   1-4 SPELLS   ESC LEAVE"
    cv.txt(W - 12 - cv.width(hint, "micro"), 9, hint, "micro", C["MUTED"]); cv.rect(10, 23, W - 20, 1, C["RULE"])
    ax, ay, aw, ah = 10, 27, W - 20, H - 37
    fx, fy, fw, fh = ax + 2, ay + 2, aw - 150 - 14, ah - 4
    cv.rect(fx - 2, fy - 2, fw + 4, fh + 4, "#0d0a18"); cv.rect(fx - 1, fy - 1, fw + 2, fh + 2, C["EDGE"])
    cv.im.alpha_composite(SCENE.resize((int(fw), int(fh)), Image.NEAREST), (int(fx), int(fy)))
    for (px, py) in [(60, 50), (120, 78), (190, 44), (286, 92), (330, 60), (396, 84), (430, 46)]:
        cv.rect(fx + px - 1, fy + py, 3, 1, "#c0ffb8", 200); cv.rect(fx + px, fy + py - 1, 1, 3, "#c0ffb8", 200)
    mid = fx + fw / 2
    cv.rect(fx, fy, fw, 27 if boss else 15, DARK, 184)
    name = boss[0] if boss else "SORREL"
    cv.txt(fx + 8, fy + 1, "ROUND 1   GAME %d OF 5   %s" % (5 if boss else 3, name.upper()), "micro", C["GOLD"] if boss else C["SCREEN_TEXT"])
    st = "HER GOLD %d" % (11 if boss else 4); cv.txt(fx + fw - 8 - cv.width(st, "micro"), fy + 1, st, "micro", C["GOLD"])
    if boss: cv.txt(fx + 8, fy + 12, "House rule: " + boss[1], "label", C["COPPER_LIT"])
    if hands:
        dx = mid - (2 * 34 - 4) / 2; dy = fy + 138
        card(cv, dx, dy, 12, 3); card(cv, dx + 34, dy, down=True); tag(cv, dx + 72, dy + 14, "?", C["SCREEN_TEXT"])
        px = mid - (3 * 34 - 4) / 2; py = fy + fh - 108
        card(cv, px, py, 9, 0, gilt=True); card(cv, px + 34, py, 6, 2, neg=True); card(cv, px + 68, py, star=True)
        tag(cv, px + 106, py + 14, "21", C["GOLD"]); bet = "STAKE 2"; tag(cv, px - 12 - cv.width(bet, "micro"), py + 14, bet, C["SCREEN_TEXT"])
    if msg:
        mw = cv.width(msg, "label") + 16; cv.rect(mid - mw / 2, fy + 187, mw, 17, DARK, 204); cv.txt_c(mid, fy + 188, msg, "label", C["IVORY"])
    by, bx = fy + fh - 30, fx + 10
    if turn:
        button(cv, bx, by, 62, 20, "Hit  H", True); button(cv, bx + 66, by, 66, 20, "Stand  S"); button(cv, bx + 136, by, 74, 20, "Double  D", False, False)
    sx0, sy0, side = fx + fw + 12, ay, 150
    panel(cv, sx0, sy0, side, ah)
    x, y = sx0 + 9, sy0 + 8
    cv.txt(x, y, "FAIRY GOLD", "micro", C["MUTED"]); cv.txt(x, y + 9, "23", "strong", C["GOLD"])
    cv.txt(x + 74, y, "GAMES WON", "micro", C["MUTED"]); cv.txt(x + 74, y + 9, "4" if boss else "2", "strong", C["INK"])
    y += 34; cv.txt(x, y, "DECK 52 CARDS", "micro", C["MUTED"]); cv.txt(x, y + 10, "SHADOW 2  WILD 1  GILT 1", "micro", C["MUTED"]); y += 24
    cv.rect(x, y, side - 18, 1, C["RULE"]); y += 6; cv.txt(x, y, "SPELLS", "micro", C["MUTED"]); y += 11
    for i, (n, l) in enumerate([("Flip", 1), ("Peek", 2), ("Ward", 0)]):
        button(cv, x, y, side - 18, 18, "%d  %s  %d" % (i + 1, n, l), False, turn and l > 0); y += 22
    if tip: cv.wrap(x, sy0 + ah - 84, side - 18, tip, "label", C["INK"], 12)
    cv.txt(x, sy0 + ah - 18, "BEST  7 GAMES", "micro", C["TEAL"])
    cv.felt = (fx, fy, fw, fh); cv.pat = patrons; cv.hs = hover_seat; cv.sell = sell
    return cv
def seats(cv):
    fx, fy, fw, fh = cv.felt
    x0 = fx + fw - 10 - 5 * 27 + 3; y = fy + fh - 32
    for i in range(5):
        x = x0 + i * 27
        if i >= len(cv.pat): cv.poly(cv.cut(x, y, 24, 24, 4), DARK, 140); continue
        n, barg = cv.pat[i]; col = C["RED"] if barg else C["GOLD"]
        cv.poly(cv.cut(x, y, 24, 24, 4), col); cv.poly(cv.cut(x + 1, y + 1, 22, 22, 3), C["PANEL_HOVER"] if i in (cv.hs, cv.sell) else C["PANEL"])
        cv.txt_c(x + 12, y + 5, n[:3].upper(), "micro", col)
def dim(cv, title, sub):
    fx, fy, fw, fh = cv.felt
    cv.rect(fx, fy, fw, fh, DARK, 200); cv.txt_c(fx + fw / 2, fy + 12, title, "strong", C["GOLD"]); cv.txt_c(fx + fw / 2, fy + 31, sub, "micro", C["SCREEN_TEXT"])
def tile(cv, x, y, w, h, n, kind, name, text, btn, lit=False, can=True):
    panel(cv, x, y, w, h, lit and can)
    cv.txt(x + 7, y + 6, "%d  %s" % (n, kind), "micro", C["RED"] if kind == "BARGAIN" else C["OCHRE"])
    yy = cv.wrap(x + 7, y + 18, w - 14, name, "strong", C["INK"], 15); cv.wrap(x + 7, yy + 4, w - 14, text, "label", C["MUTED"], 12)
    button(cv, x + 7, y + h - 27, w - 14, 20, btn, lit, can)

PAT = [("Magpie", False), ("Moth", False), ("Thorn Sprite", True)]
# 1. your turn, an ordinary game
a = base(patrons=PAT, hover_seat=2, tip="Thorn Sprite: Wins pay double. Busts cost double."); seats(a); save(a, "fae_table_turn.png")
# 2. the boss
b = base(boss=("The Thorn Queen", "Each face card she draws costs you 1 gold."), msg="A thorn: -1 gold.", patrons=PAT); seats(b); save(b, "fae_table_boss.png")
# 3. the reward after a game
c = base(hands=False, turn=False, patrons=PAT); fx, fy, fw, fh = c.felt
dim(c, "SORREL IS OUT OF GOLD", "TAKE ONE BEFORE THE NEXT GAME")
w = 132; x0 = fx + fw / 2 - (w * 3 + 16) / 2
for i, (k, n, t) in enumerate([("SPELL", "Echo", "Take a copy of your last card."), ("CHARM", "Shadow Ink", "Make a card a shadow: it counts minus its value."), ("FAIRY GOLD", "A purse", "Take 4 gold.")]):
    tile(c, x0 + i * (w + 8), fy + 50, w, 160, i + 1, k, n, t, "Take it", i == 1)
seats(c); save(c, "fae_table_reward.png")
# 4. the market
m = base(hands=False, turn=False, patrons=PAT, sell=0); fx, fy, fw, fh = m.felt
dim(m, "THE MOONLIT MARKET", "ROUND 1 IS WON. SPEND YOUR FAIRY GOLD.")
items = [("PATRON", "Autumn Fox", "Ties count as wins.", 7), ("BARGAIN", "Kelpie", "You bust over 23. The dealer draws to 18.", 6),
         ("PACK", "Charm pack", "Keep one of three charms and use it on a card in your deck.", 4), ("PACK", "Patron pack", "Keep one of three patrons.", 6)]
w = 108; x0 = fx + fw / 2 - (w * 4 + 18) / 2
for i, (k, n, t, p) in enumerate(items):
    tile(m, x0 + i * (w + 6), fy + 46, w, 164, i + 1, k, n, t, "Buy  %d" % p, i == 1)
y = fy + 220; x = fx + 14
button(m, x, y, 86, 20, "Reroll  2"); button(m, x + 92, y, 170, 20, "Sell Magpie  +3"); button(m, fx + fw - 14 - 96, y, 96, 20, "Next round", True)
seats(m); save(m, "fae_table_market.png")
# 5. a charm: pick a card
p = base(hands=False, turn=False, patrons=PAT); fx, fy, fw, fh = p.felt
dim(p, "SHADOW INK", "MAKE A CARD A SHADOW: IT COUNTS MINUS ITS VALUE.")
cards5 = [(13, 3), (5, 0), (10, 1), (2, 2), (8, 3)]; x0 = fx + fw / 2 - (5 * 56 - 26) / 2
for i, (r, s) in enumerate(cards5):
    cx_ = x0 + i * 56; card(p, cx_, fy + 90, r, s); p.txt_c(cx_ + 15, fy + 136, COURTS[s], "micro", C["SCREEN_TEXT"]); button(p, cx_ - 5, fy + 152, 40, 18, str(i + 1), i == 0)
seats(p); save(p, "fae_table_charm.png")
sheet = Image.new("RGB", (1920, 1080))
for i, n in enumerate(["fae_table_turn.png", "fae_table_boss.png", "fae_table_reward.png", "fae_table_market.png"]):
    sheet.paste(Image.open(os.path.join(OUT, n)).resize((960, 540), Image.LANCZOS), ((i % 2) * 960, (i // 2) * 540))
sheet.save(os.path.join(OUT, "fae_table_sheet.png"))
