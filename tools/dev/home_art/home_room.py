"""The player flat's floors, wallpaper and wall tops, Stardew-style (8 Dec 2026).

    python3 tools/dev/home_art/home_room.py OUT_DIR      (writes OUT_DIR/home/*.png)
"""
import os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from home_lib import S, R, grain, mirror, shift_half

OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/home_art"


def deck():
    """Living-room floor: wide warm boards, 8 px tall, staggered ends. Calm: one shade per board, a few long grain
    lines, a lit top edge and a dark seam (Stardew's floors are clean, not speckled)."""
    w = 144
    s = S(w, w, wrap=True)
    rp = R["wood"]
    rnd = random.Random(7)
    for row in range(w // 8):
        y0 = row * 8
        x = (row * 29) % 48
        start = x
        while x < start + w:
            L = min(rnd.choice((36, 48, 60, 72)), start + w - x)
            base = 3 if rnd.random() < 0.7 else 2
            s.r(x, y0, x + L - 1, y0 + 6, rp[base])
            for k in range(rnd.randrange(1, 3)):                      # a couple of long grain lines
                gy = y0 + rnd.randrange(2, 6); gx = x + rnd.randrange(2, max(3, L // 2))
                s.hl(gx, min(x + L - 3, gx + rnd.randrange(8, 20)), gy, rp[base - 1])
            s.hl(x, x + L - 1, y0, rp[base + 1] if base == 2 else rp[base])  # lit top edge (soft)
            s.hl(x, x + L - 1, y0 + 7, rp[1])                         # seam
            s.vl(x + L - 1, y0, y0 + 7, rp[1])                        # end gap
            s.p(x, y0 + 1, rp[4])
            s.p(x + 2, y0 + 3, rp[1]); s.p(x + L - 4, y0 + 4, rp[1])  # nails
            if L >= 48 and rnd.random() < 0.3:
                kx = x + rnd.randrange(10, L - 12)
                s.r(kx, y0 + 3, kx + 2, y0 + 4, rp[base - 1]); s.p(kx + 1, y0 + 3, rp[1])
            x += L
    return s.im


def carpet():
    """Bedroom carpet: flat deep berry red with a bold gold-studded diamond lattice every 24 px."""
    w = 144
    s = S(w, w, wrap=True, fill=R["berry"][1])
    b, g = R["berry"], R["brass"]
    for cy in range(0, w, 24):
        for cx in range(0, w, 24):
            for k in range(12):                                       # the lattice lines
                s.p(cx + k, cy + k, b[2]); s.p(cx + 24 - k, cy + k, b[2])
                s.p(cx + k, cy + k + 1, b[0]); s.p(cx + 24 - k, cy + k + 1, b[0])
            s.p(cx, cy, g[3]); s.p(cx, cy - 1, g[4]); s.p(cx + 1, cy, g[2]); s.p(cx - 1, cy, g[2]); s.p(cx, cy + 1, g[1])
            m = (cx + 12, cy + 12)                                     # a small rosette in each diamond
            for dx, dy, c in ((0, 0, b[3]), (1, 0, b[2]), (-1, 0, b[2]), (0, 1, b[2]), (0, -1, b[4]), (0, 2, b[0]), (2, 0, b[0])):
                s.p(m[0] + dx, m[1] + dy, c)
    return s.im


def kitchen():
    """Kitchen floor: 12 px cream and terracotta checks, each tile bevelled, grout a shade darker."""
    W, H = 240, 192
    s = S(W, H, wrap=True)
    cr, so = R["cream"], R["soil"]
    rnd = random.Random(5)
    for ty in range(H // 12):
        for tx in range(W // 12):
            rp, lvl = (cr, 3) if (tx + ty) % 2 == 0 else (R["wood"], 3)
            x0, y0 = tx * 12, ty * 12
            s.r(x0, y0, x0 + 11, y0 + 11, rp[lvl])
            s.hl(x0 + 1, x0 + 10, y0 + 1, rp[lvl + 1]); s.vl(x0 + 1, y0 + 1, y0 + 10, rp[lvl + 1])
            s.hl(x0 + 2, x0 + 10, y0 + 10, rp[lvl - 1]); s.vl(x0 + 10, y0 + 2, y0 + 10, rp[lvl - 1])
            if rnd.random() < 0.5:                           # a glint
                s.p(x0 + 3, y0 + 3, rp[4]); s.p(x0 + 4, y0 + 3, rp[4])
            for _ in range(2):
                s.p(x0 + rnd.randrange(3, 9), y0 + rnd.randrange(3, 9), rp[lvl - 1])
            s.hl(x0, x0 + 11, y0, cr[1]); s.vl(x0, y0, y0 + 11, cr[1])     # grout
    return s.im


def bath():
    """Washroom floor: glossy teal tiles, 12 px, white grout, a glint on each."""
    w = 144
    s = S(w, w, wrap=True)
    t, cr = R["teal"], R["cream"]
    rnd = random.Random(9)
    for ty in range(w // 12):
        for tx in range(w // 12):
            x0, y0 = tx * 12, ty * 12
            lvl = 3
            s.r(x0, y0, x0 + 11, y0 + 11, t[lvl])
            s.hl(x0 + 1, x0 + 10, y0 + 1, t[min(4, lvl + 1)]); s.vl(x0 + 1, y0 + 1, y0 + 10, t[min(4, lvl + 1)])
            s.hl(x0 + 2, x0 + 10, y0 + 10, t[lvl - 1]); s.vl(x0 + 10, y0 + 2, y0 + 10, t[lvl - 1])
            s.p(x0 + 3, y0 + 4, t[4]); s.p(x0 + 4, y0 + 3, t[4])
            s.hl(x0, x0 + 11, y0, cr[2]); s.vl(x0, y0, y0 + 11, cr[2])
    return s.im


def wall():
    """The wall face, 48 px tall: crown moulding, sprigged cream wallpaper, a chair rail, panelled wainscot, a
    skirting board. Seamless across."""
    w = 48
    s = S(w, w, wrap=True)
    wd, cr, lf, be = R["wood"], R["cream"], R["leaf"], R["berry"]
    # crown moulding
    s.hl(0, w - 1, 0, wd[1]); s.hl(0, w - 1, 1, wd[3]); s.hl(0, w - 1, 2, wd[4]); s.hl(0, w - 1, 3, wd[2]); s.hl(0, w - 1, 4, wd[1])
    for x in range(0, w, 6):
        s.p(x, 3, wd[1]); s.p(x + 1, 2, wd[3])                      # dentils on the moulding
    # wallpaper: cream with fine stripes, a sprig in every other band
    for y in range(5, 30):
        for x in range(w):
            s.p(x, y, cr[3])
    for x in range(0, w, 12):
        s.vl(x, 5, 29, cr[2]); s.vl(x + 2, 5, 29, cr[2])
    s.hl(0, w - 1, 5, cr[2]); s.hl(0, w - 1, 6, cr[2])                # shadow under the moulding
    def sprig(cx, cy):
        for dx, dy, c in ((0, 0, lf[2]), (0, 1, lf[2]), (0, 2, lf[1]), (-1, -1, lf[3]), (-2, -1, lf[2]), (1, -1, lf[3]), (2, -2, lf[2]),
                          (-1, 1, lf[3]), (1, 1, lf[2]), (0, -2, be[3]), (0, -3, be[4]), (1, -3, be[2])):
            s.p(cx + dx, cy + dy, c)
    for k, x in enumerate(range(7, w, 12)):
        sprig(x, 13 if k % 2 == 0 else 23)
    for k, x in enumerate(range(7, w, 12)):
        s.p(x, 23 if k % 2 == 0 else 13, cr[2]); s.p(x + 1, 23 if k % 2 == 0 else 13, be[3])   # a little dot of red
    # chair rail
    s.hl(0, w - 1, 30, cr[1]); s.hl(0, w - 1, 31, wd[4]); s.hl(0, w - 1, 32, wd[3]); s.hl(0, w - 1, 33, wd[1])
    # wainscot: two panels per 24 px
    grain(s, 0, 34, w - 1, 44, wd, 11, vertical=True, base=2, dark=1, light=3, density=0.25)
    for x0 in range(0, w, 24):
        s.r(x0 + 3, 36, x0 + 20, 42, wd[3])
        s.hl(x0 + 3, x0 + 20, 36, wd[1]); s.vl(x0 + 3, 36, 42, wd[1])       # recessed: shadow top and left
        s.hl(x0 + 4, x0 + 20, 42, wd[4]); s.vl(x0 + 20, 37, 42, wd[4])
        s.r(x0 + 6, 38, x0 + 17, 40, wd[2]); s.hl(x0 + 6, x0 + 17, 38, wd[3])
        s.p(x0 + 0, 39, wd[1]); s.p(x0 + 23, 39, wd[3])
    # skirting board
    s.hl(0, w - 1, 45, wd[3]); s.hl(0, w - 1, 46, wd[1]); s.hl(0, w - 1, 47, wd[0])
    return s.im


def roof():
    """The wall tops: flat dark warm timber with faint board lines (the warm rim is drawn round the rooms)."""
    w = 48
    s = S(w, w, wrap=True, fill=R["wood"][0])
    wd = R["wood"]
    for row in range(w // 12):
        y0 = row * 12
        s.hl(0, w - 1, y0, R["ink"][0]); s.hl(0, w - 1, y0 + 1, wd[1])
        ex = (row * 17) % 24
        s.vl(ex, y0, y0 + 11, R["ink"][0]); s.vl(ex + 24, y0, y0 + 11, R["ink"][0])
    return s.im


def main(out):
    d = os.path.join(out, "home")
    os.makedirs(d, exist_ok=True)
    for name, fn in (("deck", deck), ("carpet", carpet), ("kitchen", kitchen), ("bath", bath), ("wall", wall), ("roof", roof)):
        im = fn().convert("RGB")
        im.save(os.path.join(d, name + ".png"))
        if name in ("wall", "roof"):
            mirror(im).save(os.path.join(d, name + "_a.png"))
            shift_half(im).save(os.path.join(d, name + "_b.png"))
    print("wrote", d)


if __name__ == "__main__":
    main(OUT)
