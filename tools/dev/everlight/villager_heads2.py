"""Head transplants for Corvin and Ilvessa (30 Nov 2026).

    (called by villager_art.py)

Zachary, 30 Nov: Corvin and Ilvessa needed their own hairstyles so they wouldn't be mistaken for Quill and Evarra,
and hand-placed hair came out "all glitched". So, like their bodies, their heads now come from the game's artist:
    Corvin    Artie's head (tousled waves): his hair burgundy, his skin Corvin's teal, Quill's pointed ears
    Ilvessa   Owen's head (neat, soft waves close to the head): the hair cream, the skin mauve, pointed ears
(Tried and dropped: Ana's fringe falls across her face; Freya's head is smaller and needed stretching.)
Every pixel of a donor head is the artist's; only colours change, each shade moved to the same step of the new ramp,
so the shading and outlines stay as drawn. The face is found as the bright skin joined to the middle of the head below
the hairline, with the holes in it (eyes, brows, mouth) filled; the rest of the head is hair. Each frame's head sits
on the recipient's neck by lining up the chins.
"""
import colorsys
import numpy as np

FW, FH = 24, 48


def hsv(c):
    h, s, v = colorsys.rgb_to_hsv(c[0] / 255, c[1] / 255, c[2] / 255)
    return h * 360, s, v


def lum(c):
    return 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]


def _flood(mask, seeds):
    out = np.zeros_like(mask)
    stack = [s for s in seeds if mask[s[1], s[0]]]
    while stack:
        x, y = stack.pop()
        if out[y, x]:
            continue
        out[y, x] = True
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = x + dx, y + dy
            if 0 <= nx < FW and 0 <= ny < FH and mask[ny, nx] and not out[ny, nx]:
                stack.append((nx, ny))
    return out


def face(f, is_skin, hairline, bottom=23):
    """The face of one frame: bright skin joined to the middle, below the hairline, with its holes filled."""
    sk = np.zeros((FH, FW), bool)
    for y in range(hairline, bottom + 1):
        for x in range(FW):
            if f[y, x, 3] and is_skin(tuple(int(v) for v in f[y, x, :3])):
                sk[y, x] = True
    seeds = [(x, y) for y in range(hairline + 3, bottom) for x in range(7, 17) if sk[y, x]]
    fm = _flood(sk, seeds) if seeds else sk & False
    for _ in range(2):                           # fill the holes: eyes, brows, nose and mouth shading
        for y in range(FH):
            xs = np.nonzero(fm[y])[0]
            if len(xs) > 1:
                fm[y, xs.min():xs.max() + 1] |= f[y, xs.min():xs.max() + 1, 3] > 0
        for x in range(FW):
            ys = np.nonzero(fm[:, x])[0]
            if len(ys) > 1:
                fm[ys.min():ys.max() + 1, x] |= f[ys.min():ys.max() + 1, x, 3] > 0
    return fm


def _bob(f, ref):
    """How far this frame sits below the standing frame (-2..2), by lining up rows 12-30."""
    best, best_d = 0, None
    r = ref[12:31].astype(int)
    for d in range(-2, 3):
        g = f[12 + d:31 + d].astype(int)
        diff = np.abs(g - r).sum()
        if best_d is None or diff < best_d:
            best, best_d = d, diff
    return best


def _stretch(sheet, n):
    """Makes each frame's hair n rows taller: rows 3 and 4 below the top of the head are doubled (pure hair in
    every view), and everything above them moves up. The face and everything below stay where they are."""
    a = sheet.copy()
    for row in range(a.shape[0] // FH):
        for col in range(4):
            f = a[row * FH:(row + 1) * FH, col * FW:(col + 1) * FW]
            for k in range(n):
                d = _toprow(f) + 3 + k
                f[0:d] = f[1:d + 1].copy()       # rows above d move up one; row d is doubled
    return a


def _toprow(f):
    ys = np.nonzero(f[..., 3].any(axis=1))[0]
    return int(ys.min()) if len(ys) else 0


def chin(fm):
    ys = np.nonzero(fm.any(axis=1))[0]
    return int(ys.max()) if len(ys) else None


def to_ramp(c, ramp, lo, hi):
    t = 0.5 if hi - lo < 1 else (lum(c) - lo) / (hi - lo)
    return ramp[min(len(ramp) - 1, max(0, int(t * len(ramp))))]


def transplant(rec, don, skin_r, skin_d, hairline_r, hairline_d, hair_ramp, skin_ramp, neck_rows=2, ears=None,
               ear_skin=None, outline_v=0.17, outline_col=(30, 14, 24), stretch=None, dark_lines_to_skin=False, dark_to=None, face_hue=lambda h: h <= 45 or h >= 340, don_faces=None):
    """don_faces: {col: {row: (x0, x1)}}: the donor's face drawn by hand for its standing frames, where its hair
    falls across the face and the colours can't tell the two apart (Ana's fringe). Walking frames follow the bob."""
    """Puts the donor's head on the recipient. hairline_*: {view col: first row the face can start}."""
    out = rec.copy()
    if stretch:
        don = _stretch(don, stretch)
    rec0 = rec.copy()
    for row in range(rec.shape[0] // FH):
        fr = {}
        for col in range(4):
            fr[col] = (out[row * FH:(row + 1) * FH, col * FW:(col + 1) * FW],
                       don[row * FH:(row + 1) * FH, col * FW:(col + 1) * FW])
        # chins from the front view (the back view has no face)
        cr = chin(face(rec0[row * FH:(row + 1) * FH, 0:FW], skin_r, hairline_r[0], bottom=21))
        def dface(col, D):
            ref = don[0:FH, col * FW:(col + 1) * FW]
            if don_faces is None:
                # the standing frame's face, found by colour, moved with the walking frame's bob (a walking
                # frame's own face can't always be found: an arm or the hair crosses it)
                m0 = face(ref, skin_d, hairline_d[col], bottom=20)   # (an open collar's skin is not face)
                b = _bob(D, ref)
                m = np.zeros((FH, FW), bool)
                if b >= 0:
                    m[b:] = m0[:FH - b]
                else:
                    m[:b] = m0[-b:]
                return m & (D[..., 3] > 0)
            b = _bob(D, ref)
            m = np.zeros((FH, FW), bool)
            for y, (x0, x1) in don_faces[col].items():
                if 0 <= y + b < FH:
                    m[y + b, x0:x1 + 1] = True
            return m & (D[..., 3] > 0)
        cd = chin(dface(0, fr[0][1]))
        if cr is None or cd is None:
            continue
        # chin on chin, so the neck is the base resident's own length; if the donor's head is then shorter than
        # the base resident's, its hair is made that many rows taller (rows near the crown doubled), so the
        # villager keeps the base resident's height too
        dy = cr - cd
        need = (_toprow(fr[0][1]) + dy) - _toprow(rec0[row * FH:(row + 1) * FH, 0:FW])
        if need < 0:
            dy -= need                            # a taller donor head sits a row lower instead of standing out
        if need > 0:
            for col in range(4):
                D = fr[col][1].copy()
                for k in range(need):
                    d = _toprow(D) + 3 + k
                    D[0:d] = D[1:d + 1].copy()
                fr[col] = (fr[col][0], D)
        for col in range(4):
            R, D = fr[col]
            ref = 0 if col == 1 else col
            if col != 1:
                fmr = face(rec0[row * FH:(row + 1) * FH, col * FW:(col + 1) * FW], skin_r, hairline_r[col], bottom=21)
                fmd = dface(col, D)
                cr_, cd_ = chin(fmr), chin(fmd)
            else:
                fmd = np.zeros((FH, FW), bool)
                cr_, cd_ = cr, cd
            if cr_ is None or cd_ is None:
                continue
            # (one shift, dy, for every view of the row: a per-view chin put the side heads two rows high)
            last = cd_ + neck_rows                # the donor's head and a little neck
            hair, skin = set(), set()
            for y in range(last + 1):
                for x in range(FW):
                    if not D[y, x, 3]:
                        continue
                    c = tuple(int(v) for v in D[y, x, :3])
                    if hsv(c)[2] < outline_v:
                        continue
                    if fmd[y, x] or y > cd_:
                        skin.add(c)
                    else:
                        hair.add(c)
            hl = [lum(c) for c in hair] or [0]
            if len(hl) > 4:                       # a lone bright streak (Ana's red one) shouldn't set the top
                hl = sorted(hl)[:-max(1, len(hl) // 8)] + [sorted(hl)[-max(1, len(hl) // 8) - 1]]
            sl = [lum(c) for c in skin if hsv(c)[2] >= 0.45] or [0]
            # the recipient's old head goes, down to its chin
            # the recipient's old head goes, down to the bottom of the new one; below that, down to its old chin,
            # only its neck stays (and the outline beside it)
            top_keep = cd_ + dy + 1 + neck_rows
            R[0:top_keep] = 0
            if col != 1 or True:
                # between the new chin and the old one: a neck, drawn in the new skin under the middle of the new
                # chin, and nothing else (the old jaw and its dark chin shadow made the head look as if it floated)
                cx = [x for x in range(FW) if fmd[cd_, x]] if (col != 1 and cd_ < FH) else []
                mid = (min(cx) + max(cx)) // 2 if cx else (FW // 2 if col < 2 else (FW // 2 + (2 if col == 2 else -2)))
                half = 2
                for y in range(top_keep, min(FH, cr_ + 2)):
                    # stop where the body (its collar) begins: a row of the recipient wider than a neck
                    row_px = [x for x in range(FW) if R[y, x, 3]]
                    if y > cr_ and row_px and max(row_px) - min(row_px) > 8:
                        break
                    R[y] = 0
                    for x in range(mid - half, mid + half + 1):
                        R[y, x, :3] = skin_ramp[0] if y == top_keep else skin_ramp[1]; R[y, x, 3] = 255
                    for x in (mid - half - 1, mid + half + 1):
                        R[y, x, :3] = outline_col; R[y, x, 3] = 255
            for y in range(top_keep, min(FH, top_keep + 6)):   # stray one-row lines left from the old hair
                for x in range(FW):
                    if R[y, x, 3] and not R[y - 1, x, 3] and (y + 1 >= FH or not R[y + 1, x, 3]):
                        R[y, x] = 0
            for y in range(last + 1):
                ty = y + dy
                if not 0 <= ty < FH:
                    continue
                for x in range(FW):
                    if not D[y, x, 3]:
                        continue
                    c = tuple(int(v) for v in D[y, x, :3])
                    h, s, v = hsv(c)
                    in_face = fmd[y, x] or (col == 1 and y > cd_ - 2 and face_hue(h) and v >= 0.45) or y > cd_
                    if v < outline_v:
                        nc = c
                    elif in_face:
                        if v >= 0.45 and face_hue(h):
                            nc = to_ramp(c, skin_ramp, min(sl), max(sl))
                        elif dark_lines_to_skin and 0.2 <= v < 0.45 and (h <= 40 or h >= 340):
                            nc = dark_to or skin_ramp[0]   # the donor's brown eyes and ear lines, darkened for the new skin
                        elif v > 0.8 and s < 0.3:
                            nc = (236, 234, 226)      # the whites of the eyes
                        else:
                            nc = c                    # eyes, brows and lashes stay as the artist drew them
                    else:
                        nc = to_ramp(c, hair_ramp, min(hl), max(hl))
                    R[ty, x, :3] = nc
                    R[ty, x, 3] = 255
            if ears is not None and col in (0, 1):
                E = ears[row * FH:(row + 1) * FH, col * FW:(col + 1) * FW]
                ce = chin(face(ears[row * FH:(row + 1) * FH, 0:FW], ear_skin, 9))
                if ce is None:
                    continue
                edy = cr_ - ce
                for y in range(9, 19):
                    for x in list(range(0, 5)) + list(range(19, FW)):
                        if not E[y, x, 3]:
                            continue
                        c = tuple(int(v) for v in E[y, x, :3])
                        ty = y + edy
                        if not 0 <= ty < FH:
                            continue
                        if ear_skin(c):
                            R[ty, x, :3] = to_ramp(c, skin_ramp, 80, 220); R[ty, x, 3] = 255
                        elif hsv(c)[2] < 0.2 and not R[ty, x, 3]:
                            R[ty, x, :3] = c; R[ty, x, 3] = 255
    return out


# Ana's face, by hand (her fringe falls across it): {view col: {row: (x0, x1)}} for her standing frames
_ANA_DOWN = {10: (12, 15), 11: (12, 16), 12: (10, 16), 13: (8, 16), 14: (8, 16), 15: (7, 16), 16: (6, 18), 17: (6, 17),
             18: (7, 16), 19: (8, 15), 20: (9, 14)}
_ANA_LEFT = {10: (6, 6), 11: (6, 7), 12: (6, 7), 13: (6, 6), 14: (6, 9), 15: (6, 10), 16: (5, 13), 17: (5, 13),
             18: (6, 11), 19: (6, 10), 20: (9, 11)}
ANA_FACES = {0: _ANA_DOWN, 1: {}, 2: _ANA_LEFT, 3: {y: (FW - 1 - b, FW - 1 - a) for y, (a, b) in _ANA_LEFT.items()}}

# Freya's face, by hand (her hair's orange shades are the same colours as her skin), for Ilvessa
_FREYA_DOWN = {9: (12, 16), 10: (12, 17), 11: (10, 17), 12: (8, 17), 13: (8, 17), 14: (8, 17), 15: (9, 17), 16: (10, 16),
               17: (9, 15)}                     # (18-19 are her neck)
_FREYA_LEFT = {10: (5, 9), 11: (5, 7), 12: (5, 6), 13: (5, 6), 14: (5, 9), 15: (5, 10), 16: (5, 9), 17: (6, 9)}
FREYA_FACES = {0: _FREYA_DOWN, 1: {}, 2: _FREYA_LEFT,
               3: {y: (FW - 1 - b, FW - 1 - a) for y, (a, b) in _FREYA_LEFT.items()}}

# Artie's face, by hand (his hair's warm shades are close to his skin), for Corvin
_ARTIE_DOWN = {10: (13, 15), 11: (12, 16), 12: (11, 17), 13: (7, 17), 14: (7, 17), 15: (7, 16), 16: (6, 17), 17: (6, 16),
               18: (8, 16), 19: (9, 15)}
_ARTIE_LEFT = {11: (7, 8), 12: (6, 7), 13: (6, 11), 14: (6, 11), 15: (6, 11), 16: (6, 14), 17: (6, 13), 18: (7, 12),
               19: (7, 12)}
ARTIE_FACES = {0: _ARTIE_DOWN, 1: {}, 2: _ARTIE_LEFT,
               3: {y: (FW - 1 - b, FW - 1 - a) for y, (a, b) in _ARTIE_LEFT.items()}}
