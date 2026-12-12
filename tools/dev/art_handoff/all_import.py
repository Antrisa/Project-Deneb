"""Brings ChatGPT's pictures for the remaining art into the game (5 Dec 2026). Handoff: docs/ALL_ART_HANDOFF.md.

    python3 tools/dev/art_handoff/all_import.py returns/

For each picture named as in PROMPTS.md it removes the magenta, fits the picture where the old one sits (same
canvas, same box, bottom-centred; ChatGPT gets sizes wrong) and snaps it to the master palette (not skies and
the title, which keep smooth shading). Then, by kind:
  tile   a 3 x 3 grid of the repeat: the middle one is taken at the grid's scale (a single tile fills its square); the _a/_b variants are remade (mirrored; shifted half a tile) so they still tile
  sheet  the grid is cut evenly and each cell fitted where the old cell's drawing sat
  icon   written into its slot of items.png (and art/items/<id>.png) or perks.png
  atlas  written into its slot of tiles.png
  scene  resized to fill the canvas
  still  parked in art/_stills/, listed for Claude to animate (the live strip is left alone)
Every file it writes is added to art/hand_edited.txt, so the build's generators never paint over it.
Set ALL_ART to a copy of art/ to try it without touching the game.
"""
import os, sys
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from all_art import ART, targets, reference, snap, unmagenta, fit


def to_grid(src, cols, rows, cw, ch):
    """Trim ChatGPT's margins, then pad to the grid's shape, so an even split lands on the cells."""
    bb = src.getbbox()
    if bb: src = src.crop(bb)
    want = (cols * cw) / (rows * ch)
    w, h = src.size
    if w / h > want: nh, nw = round(w / want), w
    else: nw, nh = round(h * want), h
    out = Image.new("RGBA", (nw, nh), (0, 0, 0, 0)); out.alpha_composite(src, ((nw - w) // 2, (nh - h) // 2))
    return out


def middle_repeat(s, w, h):
    """Floors, walls and roofs come back as a 3 x 3 grid of the same repeat (since 11 Dec): take the middle one at the
    grid's own scale (about 8 to 1, so no detail is blurred away). A single tile (round 1's prompt) is shrunk whole."""
    import numpy as np
    big = s.convert("RGBA").resize((w * 3, h * 3), Image.BOX)
    a = np.array(big).astype(np.int32)[:, :, :3]
    mid = a[h:2 * h, w:2 * w]
    diffs = [np.abs(a[r * h:(r + 1) * h, c * w:(c + 1) * w] - mid).mean() for r in range(3) for c in range(3) if (r, c) != (1, 1)]
    if np.mean(diffs) < 24:                                    # the nine cells match: it's the 3 x 3 grid
        return big.crop((w, h, 2 * w, 2 * h))
    return s.resize((w, h), Image.BOX)


def import_dir(ret):
    done, stills, missing, written = [], [], 0, set()
    atlases = {}
    for t in targets():
        p = os.path.join(ret, t["file"])
        if not os.path.exists(p):
            missing += 0 if t["done"] else 1; continue
        raw = Image.open(p)
        k = t["kind"]
        if k == "scene":
            src = raw.convert("RGBA"); W, H = t["w"], t["h"]
            s = max(W / src.width, H / src.height)
            big = src.resize((max(W, round(src.width * s)), max(H, round(src.height * s))), Image.LANCZOS)
            big.crop(((big.width - W) // 2, (big.height - H) // 2, (big.width - W) // 2 + W, (big.height - H) // 2 + H)).save(os.path.join(ART, t["dest"]))
            written.add(t["dest"]); done.append(t["file"]); continue
        src = unmagenta(raw)
        if k == "tile":
            bb = src.getbbox(); s = src.crop(bb) if bb else src
            side = min(s.size); s = s.crop(((s.width - side) // 2, (s.height - side) // 2, (s.width + side) // 2, (s.height + side) // 2))
            tile = snap(middle_repeat(s, t["w"], t["h"]))
            if Image.open(os.path.join(ART, t["dest"])).mode == "RGB":    # the floor bakers read textures as RGB
                tile = tile.convert("RGB")
            tile.save(os.path.join(ART, t["dest"])); written.add(t["dest"])
            for suf, make in (("_a", lambda im: im.transpose(Image.FLIP_LEFT_RIGHT)),
                              ("_b", lambda im: Image.fromarray(__import__("numpy").roll(__import__("numpy").array(im), im.width // 2, axis=1)))):
                v = t["dest"][:-4] + suf + ".png"
                if os.path.exists(os.path.join(ART, v)):
                    make(tile).save(os.path.join(ART, v)); written.add(v)
            done.append(t["file"]); continue
        old = reference(t)
        if k == "sheet":
            cols, rows = t["cols"], t["rows"]; cw, ch = t["w"] // cols, t["h"] // rows
            grid = to_grid(src, cols, rows, cw, ch)
            gw, gh = grid.width / cols, grid.height / rows
            out = Image.new("RGBA", (t["w"], t["h"]), (0, 0, 0, 0))
            for r in range(rows):
                for c in range(cols):
                    cell = grid.crop((round(c * gw), round(r * gh), round((c + 1) * gw), round((r + 1) * gh)))
                    oc = old.crop((c * cw, r * ch, (c + 1) * cw, (r + 1) * ch))
                    if cell.getbbox() is None or oc.getbbox() is None:
                        continue
                    out.alpha_composite(fit(cell, (cw, ch), oc.getbbox()), (c * cw, r * ch))
            out.save(os.path.join(ART, t["dest"])); written.add(t["dest"]); done.append(t["file"]); continue
        if k in ("icon", "atlas"):
            box = old.getbbox() or (1, 1, t["w"] - 1, t["h"] - 1)
            if k == "icon": box = (min(box[0], 2), min(box[1], 2), max(box[2], 22), max(box[3], 22))
            new = fit(src, (t["w"], t["h"]), box)
            a = atlases.setdefault(t["atlas"], Image.open(os.path.join(ART, t["atlas"])).convert("RGBA"))
            x = t["slot"] * t["w"]
            a.paste(Image.new("RGBA", (t["w"], t["h"]), (0, 0, 0, 0)), (x, 0)); a.alpha_composite(new, (x, 0))
            if t["atlas"] == "items.png":
                os.makedirs(os.path.join(ART, "items"), exist_ok=True)
                new.save(os.path.join(ART, t["dest"])); written.add(t["dest"])
            written.add(t["atlas"]); done.append(t["file"]); continue
        new = fit(src, old.size, old.getbbox() or (0, 0) + old.size)
        if k == "still":
            dest = os.path.join(ART, "_stills", t["dest"]); os.makedirs(os.path.dirname(dest), exist_ok=True)
            new.save(dest); stills.append(t["dest"]); done.append(t["file"]); continue
        new.save(os.path.join(ART, t["dest"])); written.add(t["dest"]); done.append(t["file"])
    for name, im in atlases.items():
        im.save(os.path.join(ART, name))
    hp = os.path.join(ART, "hand_edited.txt")
    have = {l.strip() for l in open(hp)} if os.path.exists(hp) else set()
    new_lines = sorted(w for w in written if w not in have)
    if new_lines:
        with open(hp, "a") as fh:
            fh.write("# ChatGPT art brought in by tools/dev/art_handoff/all_import.py\n" + "\n".join(new_lines) + "\n")
    print("imported %d picture(s); %d still to redraw" % (len(done), missing))
    if stills:
        print("animated, parked in art/_stills/ for Claude to animate (the game still shows the old strips):")
        for s in stills: print("  " + s)
    if new_lines:
        print("added %d file(s) to art/hand_edited.txt" % len(new_lines))


if __name__ == "__main__":
    import_dir(sys.argv[1] if len(sys.argv) > 1 else "returns")
