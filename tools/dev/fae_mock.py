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
def scene(n): return Image.open(os.path.join(ROOT, "art/arcade/gloaming_%s.png" % n)).convert("RGBA")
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


SPELLC = {"flip": "#b995e8", "peek": "#8fd0ff", "ward": "#f0cc60", "echo": "#e889b8", "nudge": "#f0a050", "tithe": "#d8aa3f"}
def motif(cv, id, cx, cy, k, a):
    col = SPELLC[id]; A = int(255 * a)
    if id == "flip":
        cv.poly([(cx, cy - k), (cx - k, cy), (cx, cy + k)], col, A); cv.poly([(cx, cy - k), (cx + k, cy), (cx, cy + k)], col, int(A * .45))
    elif id == "peek":
        cv.line([(cx - k, cy), (cx, cy - k * .6), (cx + k, cy), (cx, cy + k * .6), (cx - k, cy)], col, 1, A); cv.rect(cx - k * .25, cy - k * .25, max(1, k * .5), max(1, k * .5), col, A)
    elif id == "echo":
        for j in range(3):
            q = k * (.4 + .3 * j); cv.line([(cx - q, cy), (cx, cy - q), (cx + q, cy), (cx, cy + q), (cx - q, cy)], col, 1, int(A * (1 - .3 * j)))
    elif id == "nudge":
        cv.poly([(cx - k, cy - k * .3), (cx, cy - k * .3), (cx, cy - k * .8), (cx + k, cy), (cx, cy + k * .8), (cx, cy + k * .3), (cx - k, cy + k * .3)], col, A)
    elif id == "ward":
        pts = [(cx - k * .8, cy - k * .8), (cx + k * .8, cy - k * .8), (cx + k * .8, cy + k * .1), (cx, cy + k), (cx - k * .8, cy + k * .1)]
        cv.poly(pts, col, int(A * .45)); cv.line(pts + [pts[0]], col, 1, A)
    else:
        for j in range(3): cv.rect(cx - k * .7, cy + k * .5 - j * k * .55, k * 1.4, max(1, k * .4), col, int(A * (.6 + .2 * j)))
def spell_button(cv, x, y, w, n, id, name, left, can=True, lit=False, seal=""):
    col = SPELLC[id]
    cv.rect(x, y, w, 19, col if can else C["EDGE"]); cv.rect(x + 1, y + 1, w - 2, 17, C["PANEL_HOVER"] if lit else (C["PANEL"] if can else "#221b36"))
    cv.rect(x + 1, y + 1, 15, 17, col, 56 if can else 26); motif(cv, id, x + 9, y + 9.5, 5, .95 if can else .4)
    cv.txt(x + 20, y + 3, "%d  %s" % (n, name), "label", C["INK"] if can else C["MUTED"])
    cv.txt(x + w - 5 - cv.width(left, "micro"), y + 3, left, "micro", C["RED"] if left == "TIED" else (C["GOLD"] if can else C["MUTED"]))
    if seal:
        sx, sy = x + w - 34, y + 9.5; cv.poly([(sx, sy - 4), (sx + 4, sy), (sx, sy + 4), (sx - 4, sy)], "#e0607a" if seal == "red" else "#c8f0ff")

def base(dealer="sorrel", name="SORREL", rnd=1, game=2, trick="", stack=7, hands=True, msg="", mode="turn", patrons=(), tip="", spells=None, sell=-1, gold=23, done=0):
    cv = Canvas(Image.new("RGBA", (640, 360)))
    W, H = 640, 360
    cv.rect(0, 0, W, H, C["COPPER_DARK"]); cv.rect(1, 1, W - 2, H - 2, C["COPPER"]); cv.rect(2, 2, W - 4, 1, C["COPPER_LIT"])
    cv.poly(cv.cut(4, 4, W - 8, H - 8, 4), C["CREAM"])
    cv.txt(12, 6, "The Gloaming Table", "strong", C["OCHRE"]); cv.txt(12 + cv.width("The Gloaming Table", "strong") + 6, 9, "|  FAE CASINO", "micro", C["MUTED"])
    hint = "H HIT   S STAND   D DOUBLE   1-5 SPELLS   ESC LEAVE"
    cv.txt(W - 12 - cv.width(hint, "micro"), 9, hint, "micro", C["MUTED"]); cv.rect(10, 23, W - 20, 1, C["RULE"])
    ax, ay, aw, ah = 10, 27, W - 20, H - 37
    fx, fy, fw, fh = ax + 2, ay + 2, aw - 150 - 14, ah - 4
    cv.rect(fx - 2, fy - 2, fw + 4, fh + 4, "#0d0a18"); cv.rect(fx - 1, fy - 1, fw + 2, fh + 2, C["EDGE"])
    cv.im.alpha_composite(scene(dealer), (int(fx), int(fy)))
    for (px, py) in [(60, 50), (120, 78), (190, 44), (286, 92), (330, 60), (396, 84), (430, 46)]:
        cv.rect(fx + px - 1, fy + py, 3, 1, "#c0ffb8", 200); cv.rect(fx + px, fy + py - 1, 1, 3, "#c0ffb8", 200)
    mid = fx + fw / 2
    cv.rect(fx, fy, fw, 27 if trick else 15, DARK, 184)
    cv.txt(fx + 8, fy + 1, "DEALER %d   GAME %d OF 5   %s" % (rnd, game, name), "micro", C["GOLD"] if trick else C["SCREEN_TEXT"])
    st = "HER GOLD %d" % stack; cv.txt(fx + fw - 8 - cv.width(st, "micro"), fy + 1, st, "micro", C["GOLD"])
    if trick: cv.txt(fx + 8, fy + 12, trick, "label", C["COPPER_LIT"])
    if hands:
        dx = mid - (2 * 34 - 4) / 2; dy = fy + 138
        card(cv, dx, dy, 12, 3); card(cv, dx + 34, dy, down=True); tag(cv, dx + 72, dy + 14, "?", C["SCREEN_TEXT"])
        px = mid - (3 * 34 - 4) / 2; py = fy + 208
        card(cv, px, py, 9, 0, gilt=True); card(cv, px + 34, py, 6, 2, neg=True); card(cv, px + 68, py, star=True)
        tag(cv, px + 106, py + 14, "21", C["GOLD"]); bet = "BET %d" % (2 * rnd); tag(cv, px - 12 - cv.width(bet, "micro"), py + 14, bet, C["SCREEN_TEXT"])
    if msg:
        mw = cv.width(msg, "label") + 16; cv.rect(mid - mw / 2, fy + 187, mw, 17, DARK, 204); cv.txt_c(mid, fy + 188, msg, "label", C["IVORY"])
    by, bx = fy + fh - 30, fx + 8
    if mode == "turn":
        button(cv, bx, by, 60, 20, "Hit  H", True); button(cv, bx + 63, by, 64, 20, "Stand  S"); button(cv, bx + 130, by, 72, 20, "Double  D", False, trick != "You can't double.")
    elif mode == "bet":
        for i, (wd, n) in enumerate([("Low", rnd), ("Bet", rnd * 2), ("High", rnd * 3)]): button(cv, bx + i * 68, by, 65, 20, "%s  %d" % (wd, n), i == 1)
        for i, (wn, on) in enumerate([("Court Match", True), ("She Busts", False)]): button(cv, bx + i * 103, by - 24, 100, 20, "%s  %d" % (wn, rnd), on)
    sx0, sy0, side = fx + fw + 12, ay, 150
    panel(cv, sx0, sy0, side, ah)
    x, y = sx0 + 9, sy0 + 8
    cv.txt(x, y, "FAIRY GOLD", "micro", C["MUTED"]); cv.txt(x, y + 9, str(gold), "strong", C["GOLD"])
    cv.txt(x + 74, y, "DEALERS", "micro", C["MUTED"]); cv.txt(x + 74, y + 9, str(done), "strong", C["INK"])
    y += 34; cv.txt(x, y, "DECK 52 CARDS", "micro", C["MUTED"]); cv.txt(x, y + 10, "SHADOW 2  WILD 1  GILT 1", "micro", C["MUTED"]); y += 24
    cv.rect(x, y, side - 18, 1, C["RULE"]); y += 6
    spells = spells or [("flip", "Flip", "1", True, ""), ("peek", "Peek", "0", False, ""), ("ward", "Ward", "2", True, "red"), ("echo", "Echo", "ANY", True, "glass")]
    cv.txt(x, y, "SPELLS %d/5  ONCE A ROUND" % len(spells), "micro", C["MUTED"]); y += 11
    for i, (id, n, left, can, seal) in enumerate(spells):
        spell_button(cv, x, y, side - 18, i + 1, id, n, left, can and mode in ("turn", "shop"), False, seal); y += 22
    if tip: cv.wrap(x, sy0 + ah - 74, side - 18, tip, "label", C["INK"], 12)
    cv.txt(x, sy0 + ah - 18, "BEST  6 DEALERS", "micro", C["TEAL"])
    cv.felt = (fx, fy, fw, fh); cv.pat = patrons; cv.sell = sell
    return cv
def seats(cv):
    fx, fy, fw, fh = cv.felt
    x0 = fx + fw - 7 - 5 * 37 + 3; y = fy + fh - 52
    for i in range(5):
        x = x0 + i * 37
        if i >= len(cv.pat):
            cv.poly(cv.cut(x, y, 34, 46, 4), DARK, 128); continue
        n, barg, s = cv.pat[i]; col = C["RED"] if barg else C["GOLD"]
        cv.poly(cv.cut(x + 1, y + 2, 34, 46, 4), "#000000", 100); cv.poly(cv.cut(x, y, 34, 46, 4), col)
        cv.poly(cv.cut(x + 1, y + 1, 32, 44, 3), C["PANEL_HOVER"] if i == cv.sell else C["PANEL"])
        cv.rect(x + 2, y + 2, 30, 26, "#17122a"); suit(cv, s, x + 17, y + 15, 9, col); cv.rect(x + 2, y + 28, 30, 1, col)
        cv.txt_c(x + 17, y + 30, n.split(" ")[-1][:6].upper(), "micro", col)
def dim(cv, title, sub):
    fx, fy, fw, fh = cv.felt
    cv.rect(fx, fy, fw, fh, DARK, 200); cv.rect(fx, fy, fw, 44, DARK); cv.txt_c(fx + fw / 2, fy + 12, title, "strong", C["GOLD"]); cv.txt_c(fx + fw / 2, fy + 31, sub, "micro", C["SCREEN_TEXT"])
def tile(cv, x, y, w, h, n, kind, name, text, btn, lit=False, can=True, spell=None):
    panel(cv, x, y, w, h, lit and can)
    if spell:
        cv.rect(x + 1, y + 1, w - 2, 3, SPELLC[spell]); motif(cv, spell, x + w / 2, y + h - 58, min(26, w * .3), .3)
    cv.txt(x + 7, y + 7, "%d  %s" % (n, kind), "micro", C["RED"] if kind in ("BARGAIN", "RED SEAL") else C["OCHRE"])
    yy = cv.wrap(x + 7, y + 19, w - 14, name, "strong", C["INK"], 15)
    if text: cv.wrap(x + 7, yy + 4, w - 14, text, "label", C["MUTED"], 12)
    button(cv, x + 7, y + h - 27, w - 14, 20, btn, lit, can)
def row(cv, items, btn, lit=1):
    fx, fy, fw, fh = cv.felt
    n = len(items); w = min(132, (fw - 20 - 6 * (n - 1)) // n); x0 = fx + fw / 2 - (w * n + 6 * (n - 1)) / 2
    for i, it in enumerate(items):
        tile(cv, x0 + i * (w + 6), fy + 46, w, 160, i + 1, it[0], it[1], it[2], btn if len(it) < 5 else it[4], i == lit, True, it[3] if len(it) > 3 else None)

PAT = [("Magpie", False, 0), ("Moth", False, 3), ("Thorn Sprite", True, 2), ("Autumn Fox", False, 1)]
a = base(mode="bet", hands=False, msg="Place your bet. Empty her stack before game 5 for a big prize.", patrons=PAT, tip="Side bet: Your first two cards share a court. Pays 3 times its cost."); seats(a); save(a, "fae2_bet.png")
b = base("thorn_queen", "THE THORN QUEEN", 3, 4, "Each face card she draws costs you 1 gold.", 12, msg="A thorn: -1 gold.", patrons=PAT, gold=41, done=2); seats(b); save(b, "fae2_thorn_queen.png")
c = base("winter_king", "THE WINTER KING", 2, 3, "You can't double.", 0, hands=False, mode="", patrons=PAT, gold=38, done=1)
dim(c, "THE WINTER KING IS OUT OF GOLD!", "+16 GOLD, AND A FREE PACK. A STRONGER DEALER IS ON THE WAY.")
row(c, [("PACK", "Charm pack", "Keep one of three charms: change a card in your deck, or seal a spell."), ("PACK", "Patron pack", "Keep one of three patrons."), ("PACK", "Spell pack", "Keep one of three spells.")], "Open it"); seats(c); save(c, "fae2_sweep.png")
r = base(hands=False, mode="", patrons=PAT)
dim(r, "YOU WON THE GAME", "TAKE ONE")
row(r, [("SPELL", "Nudge", "When the dealer stops, she takes one more card.", "nudge"), ("CHARM", "Red Seal", "Seal a spell: it can be cast twice a round."), ("FAIRY GOLD", "A purse", "Take 3 gold.")], "Take it", 0); seats(r); save(r, "fae2_reward.png")
m = base("puck", "PUCK", 4, 5, "Once a game, if he busts, he swaps his last card.", 20, hands=False, mode="shop", patrons=PAT, sell=0, gold=52, done=4)
dim(m, "THE MOONLIT MARKET", "PUCK LEAVES THE TABLE. SPEND YOUR FAIRY GOLD.")
fx, fy, fw, fh = m.felt
items = [("PATRON", "Winter Owl", "Your first lost game each round costs nothing.", 6), ("BARGAIN", "Kelpie", "You bust over 23. The dealer draws to 18.", 6),
         ("PACK", "Charm pack", "Keep one of three charms: change a card in your deck, or seal a spell.", 4), ("PACK", "Spell pack", "Keep one of three spells.", 4)]
w = 108; x0 = fx + fw / 2 - (w * 4 + 18) / 2
for i, (k, n, t, p) in enumerate(items): tile(m, x0 + i * (w + 6), fy + 46, w, 160, i + 1, k, n, t, "Buy  %d" % p, i == 1)
y = fy + 214; x = fx + 12
button(m, x, y, 80, 20, "Reroll  2"); button(m, x + 86, y, 170, 20, "Sell Magpie  +3"); button(m, fx + fw - 12 - 100, y, 100, 20, "Next dealer", True)
seats(m); save(m, "fae2_market.png")
sheet = Image.new("RGB", (1920, 1080))
for i, n in enumerate(["fae2_bet.png", "fae2_thorn_queen.png", "fae2_sweep.png", "fae2_market.png"]):
    sheet.paste(Image.open(os.path.join(OUT, n)).resize((960, 540), Image.LANCZOS), ((i % 2) * 960, (i // 2) * 540))
sheet.save(os.path.join(OUT, "fae2_sheet.png"))
