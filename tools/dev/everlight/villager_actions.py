"""Action sheets for the Everlight villagers (29 Nov 2026): what each does at their stops.

    python3 tools/dev/everlight/villager_actions.py      (after villager_art.py)

Writes art/npc_<id>_act.png (4 frames of 36 x 48 across, one row per action and facing) and
art/npc_<id>_act_rows.txt (the row labels, top to bottom), the same format as the station residents' sheets.
Each row is the villager's own standing pose from their walk sheet, with the thing they work with drawn in their
hands and moving over the four frames:
    Okko     chop     an axe raised over his shoulder and brought down
    Moro     pour     a teapot tipped over a cup, at the stream bar;  fish  a rod out over the water, the float bobbing
    Wren     sketch   a map board held up, her pencil moving across it
    Tav'rin  drill    his spear thrust forward and drawn back
    Garo     watch    leaning on his staff, shifting his weight
    Ilvessa  write    an open logbook, her pen moving
    Corvin   arrange  turning a glow-lamp in his hands to show it off
and for everyone: eat (a bowl, the spoon to the mouth) and sleep (eyes closed, for the bed).
Left is drawn and mirrored for right. Up (facing away) shows the body working with the tool mostly hidden.
"""
import os, sys
import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..'))
ART = os.path.join(ROOT, 'art')
FW, FH = 36, 48
DIRS = ['d', 'u', 'l', 'r']

WOOD = [(60, 34, 24), (110, 70, 40), (160, 112, 66), (204, 156, 98)]
STEEL = [(40, 44, 58), (110, 118, 136), (176, 184, 198), (236, 240, 248)]
PAPER = [(90, 76, 58), (204, 190, 160), (236, 226, 200), (252, 248, 236)]
CERAMIC = [(60, 50, 70), (150, 170, 190), (200, 214, 226), (240, 246, 250)]
BOWL = [(70, 40, 30), (150, 96, 60), (196, 140, 90), (230, 190, 140)]
GLOW = [(80, 60, 120), (150, 120, 220), (200, 180, 255), (250, 240, 255)]
OUT = (24, 16, 22)

JOB = {'okko': 'chop', 'moro': 'pour', 'wren': 'sketch', 'tavrin': 'drill', 'garo': 'watch', 'ilvessa': 'write',
       'corvin': 'arrange'}
EXTRA = {'moro': ['fish'], 'tavrin': ['fish']}


def put(f, x, y, c):
    if 0 <= x < FW and 0 <= y < FH:
        f[y, x] = (*c, 255)


def line(f, x0, y0, x1, y1, c):
    n = max(abs(x1 - x0), abs(y1 - y0), 1)
    for i in range(n + 1):
        put(f, round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n), c)


def box(f, x0, y0, x1, y1, ramp, outline=True):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            t = 3 if y == y0 else (1 if y == y1 or x == x1 else 2)
            put(f, x, y, ramp[t])
    if outline:
        for x in range(x0 - 1, x1 + 2):
            put(f, x, y0 - 1, OUT); put(f, x, y1 + 1, OUT)
        for y in range(y0, y1 + 1):
            put(f, x0 - 1, y, OUT); put(f, x1 + 1, y, OUT)


def base_frame(sheet, col):
    """The standing pose for a facing, centred in a 36-wide frame."""
    f = np.zeros((FH, FW, 4), np.uint8)
    f[:, 6:30] = sheet[0:48, col * 24:(col + 1) * 24]
    return f


def bbox(f):
    ys, xs = np.nonzero(f[..., 3] > 0)
    return xs.min(), ys.min(), xs.max(), ys.max()


def erase_colours(f, cols):
    for c in cols:
        m = (f[..., 0] == c[0]) & (f[..., 1] == c[1]) & (f[..., 2] == c[2]) & (f[..., 3] > 0)
        f[m] = 0


def shift_down(f, d):
    if d <= 0:
        return f
    g = np.zeros_like(f)
    g[d:] = f[:-d]
    return g


def close_eyes(f):
    """Sleeping: the bright eye whites in the face become a closed lid line."""
    x0, y0, x1, y1 = bbox(f)
    face = f[y0 + 8:y0 + 19]               # the eyes sit in the upper face, above the muzzle and chest
    rgb = face[..., :3].astype(int)
    white = (rgb.sum(axis=2) > 600) & (np.ptp(rgb, axis=2) < 40) & (face[..., 3] > 0)
    from scipy import ndimage
    lab, n = ndimage.label(white)                 # eyes are small spots; a pale muzzle or chest is not
    for i in range(1, n + 1):
        if (lab == i).sum() > 6:
            white[lab == i] = False
    dark = (rgb.sum(axis=2) < 140) & (face[..., 3] > 0)
    near_white = np.zeros_like(white)
    near_white[:, 1:] |= white[:, :-1]; near_white[:, :-1] |= white[:, 1:]
    near_white[1:] |= white[:-1]; near_white[:-1] |= white[1:]
    ys, xs = np.nonzero(white)
    if len(xs) == 0:
        # dark eyes with no whites (Wren, Tav'rin, Okko...): small dark spots inside the face, not its outline
        inside = face[..., 3] > 0
        edge = np.zeros_like(inside)
        edge[1:] |= ~inside[:-1]; edge[:-1] |= ~inside[1:]; edge[:, 1:] |= ~inside[:, :-1]; edge[:, :-1] |= ~inside[:, 1:]
        inner = inside & ~ndimage.binary_dilation(edge, iterations=2)
        lum = rgb.sum(axis=2)
        cand = inner & (lum < np.percentile(lum[inside], 12))
        lab, n = ndimage.label(cand)
        spots = [lab == i for i in range(1, n + 1) if 1 <= (lab == i).sum() <= 5]
        if not spots:
            return f
        skin = np.median(rgb[inner & ~cand], axis=0).astype(np.uint8)
        for m in spots[:4]:
            yy, xx = np.nonzero(m)
            face[m, :3] = skin
            for x in range(xx.min() - 1, xx.max() + 2):
                if 0 <= x < face.shape[1] and inside[yy.max(), x]:
                    face[yy.max(), x, :3] = OUT           # the closed lid
        return f
    skin = np.median(rgb[(face[..., 3] > 0) & ~white & ~dark], axis=0).astype(np.uint8)
    face[white | (dark & near_white), :3] = skin
    for y, x in zip(ys, xs):                       # the lid: a dark line across the bottom of each eye
        if not white[min(y + 1, white.shape[0] - 1), x]:
            face[y, x, :3] = OUT
    return f


# ---------------------------------------------------------------- props, per frame k (0..3), facing d/u/l
def prop_chop(f, k, d):
    x0, y0, x1, y1 = bbox(f)
    hx, hy = (x1 - 2, y0 + 30) if d != 'l' else (x0 + 3, y0 + 30)
    sweep = [(-4, -16), (2, -12), (6, -2), (2, -12)][k] if d != 'l' else [(4, -16), (-4, -12), (-9, -2), (-4, -12)][k]
    if d == 'u':
        sweep = [(-2, -18), (0, -14), (0, -6), (0, -14)][k]
    tx, ty = hx + sweep[0], hy + sweep[1]
    line(f, hx, hy, tx, ty, WOOD[2])
    bx = tx - 1 if (d != 'l') else tx - 2
    box(f, bx, ty - 2, bx + 2, ty + 1, STEEL)
    if k == 2:
        put(f, tx + (3 if d != 'l' else -3), ty + 2, (226, 196, 140))    # chips flying
        put(f, tx + (4 if d != 'l' else -4), ty, (226, 196, 140))


def prop_pour(f, k, d):
    x0, y0, x1, y1 = bbox(f)
    if d == 'u':
        return
    cx = (x0 + x1) // 2 + (0 if d == 'd' else -5)
    tilt = [0, 1, 2, 1][k]
    box(f, cx - 4 + tilt, y0 + 27 - tilt, cx + 1 + tilt, y0 + 31 - tilt, CERAMIC)      # teapot
    put(f, cx + 2 + tilt, y0 + 28 - tilt, CERAMIC[1])
    box(f, cx + 3, y0 + 34, cx + 5, y0 + 36, CERAMIC)                                  # cup
    if tilt >= 1:
        for y in range(y0 + 29 - tilt, y0 + 34):
            put(f, cx + 3 + tilt // 2, y, (176, 110, 50))


def prop_fish(f, k, d):
    x0, y0, x1, y1 = bbox(f)
    hx, hy = (x1 - 2, y0 + 30) if d != 'l' else (x0 + 2, y0 + 30)
    if d == 'u':
        tip = (hx - 2, y0 - 2 + [0, 1, 0, 1][k])
    elif d == 'l':
        tip = (1, y0 + 6 + [0, 1, 0, -1][k])
    else:
        tip = (FW - 2, y0 + 6 + [0, 1, 0, -1][k])
    line(f, hx, hy, tip[0], tip[1], WOOD[2])
    if d != 'u':
        fy = FH - 6 + [0, 1, 0, 0][k]
        for y in range(tip[1] + 1, fy):
            put(f, tip[0], y, (220, 220, 230))
        put(f, tip[0], fy, (230, 60, 60)); put(f, tip[0], fy + 1, (250, 250, 250))


def prop_sketch(f, k, d):
    x0, y0, x1, y1 = bbox(f)
    if d == 'u':
        return
    cx = (x0 + x1) // 2 + (0 if d == 'd' else -6)
    box(f, cx - 4, y0 + 25, cx + 3, y0 + 31, WOOD)                    # the board
    box(f, cx - 3, y0 + 26, cx + 2, y0 + 30, PAPER, outline=False)  # the map on it
    for i, (px, py) in enumerate(((cx - 2, y0 + 28), (cx, y0 + 27), (cx + 1, y0 + 29))):
        put(f, px, py, (150, 110, 70))
    put(f, cx - 1, y0 + 29, (220, 70, 60))
    px = cx - 2 + [0, 2, 4, 2][k]
    line(f, px, y0 + 27, px + 2, y0 + 24, (232, 196, 92))            # the pencil
    put(f, px, y0 + 27, (60, 50, 50))


def prop_drill(f, k, d):
    x0, y0, x1, y1 = bbox(f)
    reach = [0, 4, 7, 3][k]
    y = y0 + 28
    if d == 'u':
        line(f, (x0 + x1) // 2 + 3, y0 - 2 - reach // 2, (x0 + x1) // 2 + 3, y1 - 4, WOOD[2])
        return
    if d == 'l':
        line(f, x1 - 2 - reach, y, 2 - reach + 4, y, WOOD[2])
        tip = 2 - reach + 4
        box(f, tip - 3, y - 1, tip - 1, y, STEEL)
    else:
        start = x0 + 2 + reach
        end = min(FW - 4, x1 + 6 + reach)
        line(f, start, y, end, y, WOOD[2])
        box(f, end + 1, y - 1, min(FW - 1, end + 3), y, STEEL)


def prop_watch(f, k, d):
    return                                       # the staff is already in his hand; he just shifts his weight


def prop_write(f, k, d):
    x0, y0, x1, y1 = bbox(f)
    if d == 'u':
        return
    cx = (x0 + x1) // 2 + (0 if d == 'd' else -6)
    box(f, cx - 4, y0 + 27, cx - 1, y0 + 31, PAPER)                  # the open logbook
    box(f, cx, y0 + 27, cx + 3, y0 + 31, PAPER)
    put(f, cx - 1, y0 + 28, PAPER[0]); put(f, cx, y0 + 28, PAPER[0])
    for i in range(3):
        put(f, cx - 3 + i, y0 + 29, (110, 90, 80))
    px = cx + [0, 1, 2, 1][k]
    line(f, px, y0 + 29, px + 2, y0 + 25, (60, 50, 70))              # the pen
    put(f, px + 2, y0 + 25, (230, 230, 240))


def prop_arrange(f, k, d):
    x0, y0, x1, y1 = bbox(f)
    if d == 'u':
        return
    cx = (x0 + x1) // 2 + [-2, 0, 2, 0][k] + (0 if d == 'd' else -5)
    box(f, cx - 1, y0 + 26, cx + 2, y0 + 30, GLOW)                   # a glow-moss lamp, turned to catch the light
    put(f, cx, y0 + 27, (255, 255, 255))
    put(f, cx, y0 + 25, WOOD[1]); put(f, cx + 1, y0 + 25, WOOD[1])


def prop_eat(f, k, d):
    x0, y0, x1, y1 = bbox(f)
    if d == 'u':
        return
    cx = (x0 + x1) // 2 + (0 if d == 'd' else -5)
    box(f, cx - 3, y0 + 30, cx + 2, y0 + 32, BOWL)
    for x in range(cx - 2, cx + 2):
        put(f, x, y0 + 30, (230, 170, 90))                              # stew
    sy = [y0 + 29, y0 + 24, y0 + 20, y0 + 24][k]                        # the spoon, up to the mouth and back
    line(f, cx + 1, sy, cx + 3, sy + 3, STEEL[2])
    put(f, cx + 1, sy, STEEL[3])


PROPS = {'chop': prop_chop, 'pour': prop_pour, 'fish': prop_fish, 'sketch': prop_sketch, 'drill': prop_drill,
         'watch': prop_watch, 'write': prop_write, 'arrange': prop_arrange, 'eat': prop_eat}
STRIP = {'tavrin': [(146, 104, 64), (206, 212, 224), (96, 66, 40)],    # his walk-sheet spear, while he drills or eats
         'moro': [(150, 112, 70)]}                                       # his rod, while he pours


def make(key):
    sheet = np.array(Image.open(os.path.join(ART, 'npc_%s.png' % key)).convert('RGBA'))
    actions = [JOB[key]] + EXTRA.get(key, []) + ['eat']
    rows, labels = [], []
    for act in actions:
        for d, col in (('d', 0), ('u', 1), ('l', 2)):
            row = []
            for k in range(4):
                f = base_frame(sheet, col)
                if key in STRIP and act not in ('watch',):
                    erase_colours(f, STRIP[key])
                if act in ('chop', 'drill', 'watch') and k in (1, 3):
                    f = shift_down(f, 1)
                PROPS[act](f, k, d)
                row.append(f)
            rows.append(row); labels.append('%s %s' % (act, d))
            if d == 'l':
                rows.append([fr[:, ::-1].copy() for fr in row]); labels.append('%s r' % act)
    sleep = close_eyes(base_frame(sheet, 0))
    if key in STRIP:
        erase_colours(sleep, STRIP[key])
    rows.append([sleep] * 4); labels.append('sleep d')
    out = np.zeros((FH * len(rows), FW * 4, 4), np.uint8)
    for r, row in enumerate(rows):
        for k, fr in enumerate(row):
            out[r * FH:(r + 1) * FH, k * FW:(k + 1) * FW] = fr
    Image.fromarray(out).save(os.path.join(ART, 'npc_%s_act.png' % key))
    open(os.path.join(ART, 'npc_%s_act_rows.txt' % key), 'w').write('\n'.join(labels) + '\n')
    return labels


if __name__ == '__main__':
    hand = os.path.join(ART, 'hand_edited.txt')
    lines = open(hand).read().splitlines()
    for key in JOB:
        labels = make(key)
        for f in ('npc_%s_act.png' % key, 'npc_%s_act_rows.txt' % key):
            if f not in lines:
                lines.append(f)
        print(key, len(labels), 'rows')
    open(hand, 'w').write('\n'.join(lines) + '\n')


# ---------------------------------------------------------------- heart-event poses (29 Nov): Wren and Tav'rin
# art/npc_<id>_event.png, the cast's format (scripts/resident.gd EVENT_ROWS): seven rows of four 36 x 48 frames,
# talk, laugh, sad, jump, gift, bench, wave. Built from their standing poses: arms drawn in their own colours,
# the head bowed for sad, eyes shut for laughing, a wrapped gift held out (side view), sat on a bench, a wave.
EVENT_ROWS = ["talk", "laugh", "sad", "jump", "gift", "bench", "wave"]
RIBBON = [(90, 20, 30), (180, 40, 60), (230, 80, 90), (250, 160, 160)]
BENCH = [(50, 30, 24), (100, 64, 40), (150, 100, 60), (196, 146, 92)]


def _common(f, y0, y1, x0=0, x1=FW):
    reg = f[y0:y1, x0:x1].reshape(-1, 4)
    reg = reg[reg[:, 3] > 0][:, :3]
    s = reg.astype(int).sum(axis=1)
    reg = reg[(s > 150) & (s < 650)]
    if len(reg) == 0:
        return (150, 150, 150)
    vals, counts = np.unique(reg, axis=0, return_counts=True)
    return tuple(int(v) for v in vals[counts.argmax()])


def _arm(f, sx, sy, ex, ey, sleeve, hand):
    line(f, sx, sy, ex, ey, sleeve)
    line(f, sx + 1, sy, ex + 1, ey, sleeve)
    for dx in (0, 1):
        for dy in (0, 1):
            put(f, ex + dx, ey + dy, hand)
    put(f, ex - 1, ey, OUT); put(f, ex + 2, ey + 1, OUT)


def _bow_head(f, neck, d=1):
    g = f.copy()
    g[d:neck + d] = f[:neck]
    g[:d] = 0
    return g


def event_sheet(key, skip_colours=()):
    sheet = np.array(Image.open(os.path.join(ART, 'npc_%s.png' % key)).convert('RGBA'))
    front, side = base_frame(sheet, 0), base_frame(sheet, 2)
    for f in (front, side):
        erase_colours(f, skip_colours)
    x0, y0, x1, y1 = bbox(front)
    neck = y0 + 21
    hand = _common(front, y0 + 6, y0 + 18)            # fur or skin: the face's main colour
    sleeve = _common(front, y0 + 24, y0 + 30)         # the top's main colour
    rows = []
    # talk: one hand up and open, then the other
    row = []
    for k in range(4):
        f = front.copy()
        if k in (1, 2):
            _arm(f, x1 - 2, y0 + 25, x1 + 2, y0 + 22 - (k == 2), sleeve, hand)
        if k == 3:
            _arm(f, x0 + 1, y0 + 25, x0 - 3, y0 + 23, sleeve, hand)
        row.append(f)
    rows.append(row)
    # laugh: eyes shut, a bounce
    row = []
    for k in range(4):
        f = close_eyes(front.copy())
        row.append(shift_down(f, 1) if k % 2 else f)
    rows.append(row)
    # sad: the head bowed, a slow breath
    rows.append([_bow_head(front.copy(), neck, 1 + (k % 2)) for k in range(4)])
    # jump: up off the ground with both arms high
    row = []
    for k, lift in enumerate((0, 3, 5, 2)):
        f = front.copy()
        if k:
            _arm(f, x0 + 1, y0 + 25, x0 - 2, y0 + 15, sleeve, hand)
            _arm(f, x1 - 2, y0 + 25, x1 + 1, y0 + 15, sleeve, hand)
        g = np.zeros_like(f)
        g[:FH - lift] = f[lift:]
        row.append(g)
    rows.append(row)
    # gift: side view, holding out a wrapped present
    row = []
    sx0, sy0, sx1, sy1 = bbox(side)
    for k in range(4):
        f = side.copy()
        reach = [0, 1, 2, 2][k]
        bx = sx0 - 5 - reach
        box(f, bx, sy0 + 24, bx + 5, sy0 + 29, RIBBON)
        for y in range(sy0 + 24, sy0 + 30):
            put(f, bx + 2, y, (250, 220, 120))
        put(f, bx + 1, sy0 + 23, (250, 220, 120)); put(f, bx + 3, sy0 + 23, (250, 220, 120))
        _arm(f, sx0 + 4, sy0 + 25, bx + 6, sy0 + 27, sleeve, hand)
        row.append(f)
    rows.append(row)
    # bench: sat on a bench, swinging a foot
    row = []
    for k in range(4):
        f = front.copy()
        legs = y1 - 5
        g = np.zeros_like(f)
        g[4:legs + 4] = f[:legs]                       # the body drops onto the seat; the shins tuck out of sight
        by = legs + 1
        for x in range(1, FW - 1):
            for y in (by, by + 1):
                if g[y, x, 3] == 0:
                    put(g, x, y, BENCH[2] if y == by else BENCH[1])
        for lx in (3, FW - 5):
            for y in range(by + 2, FH - 1):
                put(g, lx, y, BENCH[1]); put(g, lx + 1, y, BENCH[0])
        cx = (x0 + x1) // 2
        for i, sx in enumerate((cx - 3, cx + 2)):
            yy = by + 2 + (1 if (k + i) % 2 else 0)
            put(g, sx, yy, OUT); put(g, sx + 1, yy, OUT)
        row.append(g)
    rows.append(row)
    # wave: a hand up by the head, waving
    row = []
    for k in range(4):
        f = front.copy()
        _arm(f, x1 - 2, y0 + 25, x1 + 1 + [0, 2, 0, -1][k], y0 + 12, sleeve, hand)
        row.append(f)
    rows.append(row)
    out = np.zeros((FH * len(rows), FW * 4, 4), np.uint8)
    for r, row in enumerate(rows):
        for k, fr in enumerate(row):
            out[r * FH:(r + 1) * FH, k * FW:(k + 1) * FW] = fr
    Image.fromarray(out).save(os.path.join(ART, 'npc_%s_event.png' % key))


def make_events():
    event_sheet('wren')
    event_sheet('tavrin', STRIP['tavrin'])
    hand = os.path.join(ART, 'hand_edited.txt')
    lines = open(hand).read().splitlines()
    for f in ('npc_wren_event.png', 'npc_tavrin_event.png'):
        if f not in lines:
            lines.append(f)
    open(hand, 'w').write('\n'.join(lines) + '\n')


if __name__ == '__main__':
    make_events()
    print('event sheets: wren, tavrin')
