"""Turns the system machines in the ships' cut-aways the right way up (7 Dec 2026).

    python3 -I tools/dev/ship_art/upright_machines.py [--write]     (from the repo root)

Zachary, 7 Dec, of the cutter's shields and oxygen machines: "what are those decorations on the ship, they look
upside down". The art pack (6 Dec) drew each room's machine from art/ships/interior_modules/ against one of its
walls, and turned it to face away from that wall: half round on a bottom wall, a quarter round on a side wall. The
modules are drawn standing, seen a little from the front, so turned they read upside down or on their sides.
This finds each one that isn't on a top wall (not the cockpit seats, which face the nose on purpose), works out its
outline and turn by laying the artist's module over it at every size and turn, fills the floor where it stood
from each row's floor either side, and puts it back standing as the module does, against the same wall. Both
cut-aways of a ship (interior.png, interior_rabble.png). Without --write it only draws a before-and-after sheet
(/tmp/upright_machines.png).

Fixed on 7 Dec: the cutter's shields and oxygen; the oxygen in the Moogli trader, Scyldar lantern and Arachnay
weaver; the Collective freighter's weapons and oxygen; the Long Wren's weapons. The break-up pieces (gib_*.png)
keep the artist's, where a machine only shows at a torn edge.
"""
import os, sys
from collections import Counter
import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "dev"))
import gd_data                                # the game's tables, read from the GDScript
os.chdir(ROOT)
P = "scripts/ship_data.gd"
K = 48                                        # cut-away pixels to a room cell (24 ship px, art scale 2)


def defs():
    out = {}
    for name in ("FRAME_SHIPS", "CULTURE_SHIPS", "ENEMIES"):
        out.update(gd_data.const(P, name))
    for name in ("STARTER", "COVERED_FIGHTER"):
        out[name.lower()] = gd_data.const(P, name)
    return out


def art_dir(d):
    a = d.get("art", "")
    return a.split("/")[-2] if "/" in a else None


D = defs()


def load(sid, f="interior.png"):
    p = os.path.join("art/ships", sid, f)
    return np.array(Image.open(p).convert("RGBA")).astype(int) if os.path.exists(p) else None


def room_cells(r):
    x, y, w, h = r["cells"]
    return {(x + i, y + j) for i in range(w) for j in range(h)}


def floor_palette():
    """Colours seen in rooms with no system, in every ship: floor, walls, pillars."""
    pal = set()
    for sid, d in D.items():
        a = load(art_dir(d) or sid)
        if a is None:
            continue
        for r in d.get("rooms", []):
            if r["sys"] != "":
                continue
            for (cx, cy) in room_cells(r):
                for px in a[cy * K:(cy + 1) * K, cx * K:(cx + 1) * K].reshape(-1, 4):
                    if px[3] > 0:
                        pal.add(tuple(px[:3]))
    return pal


def core_box(a, r):
    x, y, w, h = r["cells"]
    sub = a[y * K:(y + h) * K, x * K:(x + w) * K]
    off = np.zeros(sub.shape[:2], bool)
    for j in range(sub.shape[0]):
        for i in range(sub.shape[1]):
            p = sub[j, i]
            off[j, i] = p[3] > 0 and tuple(p[:3]) not in PAL
    if off.sum() < 20:
        return None
    ys, xs = np.where(off)
    bb = (xs.min() + x * K, ys.min() + y * K, xs.max() + x * K + 1, ys.max() + y * K + 1)
    rx0, ry0, rx1, ry1 = x * K, y * K, (x + w) * K, (y + h) * K
    gaps = {"top": bb[1] - ry0, "bottom": ry1 - bb[3], "left": bb[0] - rx0, "right": rx1 - bb[2]}
    return bb, min(gaps, key=gaps.get)


PAL = floor_palette()
MODS = {n[:-4]: Image.open("art/ships/interior_modules/" + n).convert("RGBA") for n in os.listdir("art/ships/interior_modules")}
MOD_FOR = {"pods": "teleporter"}
TURN = {"half": Image.ROTATE_180, "cw": Image.ROTATE_270, "ccw": Image.ROTATE_90}
BACK = {"half": lambda p: p[::-1, ::-1], "cw": lambda p: np.rot90(p, 1), "ccw": lambda p: np.rot90(p, -1)}


def match(a, bb, sysn):
    """The module, turned and scaled, that best lies over the machine: (turn, mask over the image, box)."""
    mod = MODS[MOD_FOR.get(sysn, sysn)]
    mod = mod.crop(mod.getbbox())
    best = None
    cx, cy = (bb[0] + bb[2]) / 2, (bb[1] + bb[3]) / 2
    for tn, op in list(TURN.items()) + [("as is", None)]:
        t = mod if op is None else mod.transpose(op)
        for s in np.arange(0.55, 1.06, 0.03):
            w, h = max(4, round(t.width * s)), max(4, round(t.height * s))
            m = np.array(t.resize((w, h), Image.NEAREST)).astype(int)
            op_ = m[:, :, 3] > 0
            for dy in range(-6, 7):
                for dx in range(-6, 7):
                    x0, y0 = int(round(cx - w / 2)) + dx, int(round(cy - h / 2)) + dy
                    if x0 < 0 or y0 < 0 or x0 + w > a.shape[1] or y0 + h > a.shape[0]:
                        continue
                    sub = a[y0:y0 + h, x0:x0 + w]
                    d = np.abs(sub[:, :, :3] - m[:, :, :3]).sum(axis=2)[op_].mean()
                    if best is None or d < best[0]:
                        best = (d, tn, (x0, y0, x0 + w, y0 + h), op_)
    return best


def fill_rows(a, mask_full, box, pal):
    """Floor where the old machine was: each row's commonest colour just outside it (the floor, or a seam that runs
    across)."""
    out = a.copy()
    x0, y0, x1, y1 = box
    for y in range(y0, y1):
        xs = np.where(mask_full[y])[0]
        if len(xs) == 0:
            continue
        lo, hi = xs.min(), xs.max()
        near = [tuple(a[y, x]) for x in list(range(max(0, lo - 12), lo)) + list(range(hi + 1, min(a.shape[1], hi + 13)))
                if not mask_full[y, x] and a[y, x, 3] > 0 and tuple(a[y, x, :3]) in pal]
        if not near:
            continue
        col = Counter(near).most_common(1)[0][0]
        for x in xs:
            out[y, x] = col
    return out


def own_palette(a, d):
    """The floor colours of this picture (a Chernobog repaint has its own): its empty rooms', and the shared ones."""
    pal = set(PAL)
    for r in d.get("rooms", []):
        if r["sys"] != "":
            continue
        for (cx, cy) in room_cells(r):
            for px in a[cy * K:(cy + 1) * K, cx * K:(cx + 1) * K].reshape(-1, 4):
                if px[3] > 0:
                    pal.add(tuple(px[:3]))
    return pal


def fix(a, bb, side, sysn, pal=None):
    pal = pal or PAL
    m = match(a, bb, sysn)
    if m is None:
        return None, "no match"
    score, tn, (x0, y0, x1, y1), op_ = m
    if tn == "as is":
        return None, "already upright (fit %.0f)" % score
    mask = np.zeros(a.shape[:2], bool)
    mask[y0:y1, x0:x1] = op_
    # its own odd pixels round the edge the template missed
    g = 2
    for y in range(max(0, y0 - g), min(a.shape[0], y1 + g)):
        for x in range(max(0, x0 - g), min(a.shape[1], x1 + g)):
            p = a[y, x]
            if p[3] > 0 and tuple(p[:3]) not in pal:
                mask[y, x] = True
    ys, xs = np.where(mask)
    sb = (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)
    piece = np.zeros((sb[3] - sb[1], sb[2] - sb[0], 4), int)
    pm = mask[sb[1]:sb[3], sb[0]:sb[2]]
    piece[pm] = a[sb[1]:sb[3], sb[0]:sb[2]][pm]
    up = BACK[tn](piece)
    out = fill_rows(a, mask, sb, pal)
    h, w = up.shape[:2]
    if side == "bottom":
        px, py = (sb[0] + sb[2]) // 2 - w // 2, sb[3] - h
    elif side == "left":
        px, py = sb[0], (sb[1] + sb[3]) // 2 - h // 2
    elif side == "right":
        px, py = sb[2] - w, (sb[1] + sb[3]) // 2 - h // 2
    else:
        px, py = (sb[0] + sb[2]) // 2 - w // 2, sb[1]
    reg = out[py:py + h, px:px + w]
    mm = up[:, :, 3] > 0
    reg[mm] = up[mm]
    return out, "turned back from %s (fit %.0f)" % (tn, score)


def run(write):
    shots = []
    for sid, d in D.items():
        base = art_dir(d) or sid
        p0 = os.path.join("art/ships", base, "interior.png")
        if not os.path.exists(p0):
            continue
        a0 = np.array(Image.open(p0).convert("RGBA")).astype(int)
        found = []
        for r in d.get("rooms", []):
            if r["sys"] in ("", "pilot") or MOD_FOR.get(r["sys"], r["sys"]) not in MODS:
                continue
            cb = core_box(a0, r)
            if cb and cb[1] != "top":
                found.append((r, cb))
        for f in ("interior.png", "interior_rabble.png"):
            p = os.path.join("art/ships", base, f)
            if not os.path.exists(p) or not found:
                continue
            a = np.array(Image.open(p).convert("RGBA")).astype(int)
            pal = own_palette(a, d)
            orig = a.copy(); changed = False
            for r, (bb, side) in found:
                a2, why = fix(a, bb, side, r["sys"], pal)
                print(base, f, r["id"], side, why)
                if a2 is not None:
                    box = (max(0, bb[0] - 22), max(0, bb[1] - 22), bb[2] + 22, bb[3] + 22)
                    shots.append((Image.fromarray(orig[box[1]:box[3], box[0]:box[2]].astype(np.uint8), "RGBA"),
                                  Image.fromarray(a2[box[1]:box[3], box[0]:box[2]].astype(np.uint8), "RGBA")))
                    a = a2; changed = True
            if changed and write:
                Image.fromarray(a.astype(np.uint8), "RGBA").save(p)
    return shots


if __name__ == "__main__":
    shots = run("--write" in sys.argv)
    if shots:
        W = max(b.width for b, _ in shots) * 2 + 20
        H = sum(b.height + 8 for b, _ in shots)
        sheet = Image.new("RGBA", (W, H), (30, 30, 40, 255)); y = 0
        for b, af in shots:
            sheet.alpha_composite(b, (0, y)); sheet.alpha_composite(af, (b.width + 20, y)); y += b.height + 8
        sheet.resize((sheet.width * 4, sheet.height * 4), Image.NEAREST).save("/tmp/upright_machines.png")
    print(len(shots), "turned upright" if "--write" in sys.argv else "to turn (dry run: --write to save)")
