"""Brings ChatGPT's decoration pictures into the game (30 Nov 2026). Handoff: docs/DECOR_ART_HANDOFF.md.

    python3 tools/dev/decor/decor_import.py returns/          # the folder of pictures from ChatGPT
    python3 tools/dev/decor/decor_import.py --snap-existing    # snap the current art/decor set to the palette

For each picture named as in PROMPTS.md (park_bench.png, park_bench_left.png, guard_rail_row.png, ...):
removes the magenta background, shrinks it to fit exactly where the current stand-in sits (same canvas, same
footprint, bottom-aligned, so placing, shadows and glows still line up), snaps every pixel to the master
palette, and writes it into art/decor/. Then:
- seats: the left view is mirrored for the right view;
- fences: the row picture is cut into the four join frames (alone, joined east, joined west, both);
- gates: the shut and open pictures become the two-frame strip;
- floors: a second variant is made by mirroring, unless one came back too;
- animated pieces: the new still replaces frame 1's look; the old code-drawn strip stays until frames are
  redrawn from it (listed at the end);
- glows are kept.
Finally it runs decor_godot.py, so the icons and item data follow. ChatGPT gets sizes wrong: this fixes that.
"""
import json, os, subprocess, sys
from PIL import Image
import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
ART = os.environ.get("DECOR_ART", os.path.join(ROOT, "art", "decor"))   # DECOR_ART: try it on a copy

# The master palette (style guide section 2; same as tools/dev/perk_icons.py).
PAL = {
    "ink": ["4a2a28", "5b332d", "6e4238"],
    "cream": ["6e6178", "9c8a8f", "c9b8a6", "e8d9bd", "fff3d6"],
    "teal": ["263a52", "2f5a6e", "3f7f88", "66a7a0", "9fd1bf"],
    "wood": ["3d2426", "6b3a2c", "9a5b36", "c9844a", "e8b46a"],
    "brass": ["5a3a22", "8f5f24", "c99231", "edc65a", "fff0a0"],
    "copper": ["4c2224", "8a3a2a", "c8602f", "ee8f3e", "ffc070"],
    "leaf": ["1f3a32", "2f6a3a", "4f9a3c", "8cc94a", "d2ea7a"],
    "soil": ["33242a", "5a3a33", "86593f", "b08158", "d8b07c"],
    "rock": ["2f2c3d", "4b4659", "6f6878", "9c94a0", "c9c1c4"],
    "berry": ["4a1c2e", "8a2a3a", "c94a4a", "ee7a62", "ffb39a"],
    "violet": ["2c1f4a", "4f3384", "7d55c0", "b085e6", "e0c6ff"],
    "glow": ["1f2f5a", "2f5cab", "4a9be0", "8fd3ff", "e6fbff"],
    "skin": ["6b3a3a", "a85f4f", "d9926e", "f2c29a", "ffe3c8"],
    "skin2": ["3a2026", "5e3430", "86503c", "a8704f", "c99470"],
}
PALETTE = np.array([[int(h[i:i + 2], 16) for i in (0, 2, 4)] for r in PAL.values() for h in r], dtype=np.int32)

TEST = ["park_bench", "patio_chair", "patio_table", "tree_in_tub", "lumen_fungus", "floor_lamp", "crate_stack",
        "custodian_harbinger", "potted_sunflower", "duskwood_fence", "brick_path"]
BATCH = {"flooring": "B (floors)", "fences": "C (fences and gates)", "lighting": "D (lights)", "seating": "E (seats and tables)",
         "tables": "E (seats and tables)", "plants": "F (plants)", "big": "G (big pieces, statues)", "statues": "G (big pieces, statues)",
         "animated": "H (animated, clutter, festival)", "clutter": "H (animated, clutter, festival)", "festival": "H (animated, clutter, festival)"}


def targets(man):
    """Every picture ChatGPT is asked for: file name, kind, canvas size, reference."""
    out = []
    for m in man:
        pid = m["id"]; fw, fh = m["footprint"]
        main = Image.open(os.path.join(ART, pid + ".png"))
        tiles = "%d x %d tile%s" % (fw, fh, "" if fw * fh == 1 else "s") + ("; it may overhang its tiles" if m.get("overhang") else "")
        batch = "A (test set: check these before the rest)" if pid in TEST else BATCH[m["category"]]
        base = dict(id=pid, batch=batch, tiles=tiles, label=m["name"], name=pid)
        if m.get("floor"):
            out.append(dict(base, file=pid + ".png", kind="floor", w=24, h=24, ref=pid + ".png", ref_src=pid + ".png"))
        elif m.get("fence"):
            out.append(dict(base, file=pid + "_row.png", kind="fence_row", w=120, h=48, ref=pid + "_row.png", ref_src="fence:" + pid,
                            label=m["name"] + ", a row of three joined sections, a gap, one lone post"))
        elif m.get("gate"):
            out.append(dict(base, file=pid + ".png", kind="prop", w=24, h=48, ref=pid + ".png", ref_src=pid + ".png", label=m["name"] + ", shut"))
            out.append(dict(base, file=pid + "_open.png", kind="prop", w=24, h=48, ref=pid + "_open.png", ref_src=pid + "_strip.png",
                            ref_crop=(24, 0, 48, 48), label=m["name"] + ", swung open (seen edge-on)"))
        elif pid in ("rug", "poster"):
            for suf in ("", "_b", "_c"):
                im = Image.open(os.path.join(ART, pid + suf + ".png"))
                out.append(dict(base, file=pid + suf + ".png", kind="hung" if pid == "poster" else "prop", w=im.width, h=im.height,
                                ref=pid + suf + ".png", ref_src=pid + suf + ".png", name=pid + suf))
        else:
            kind = "hung" if m.get("wall") else "prop"
            out.append(dict(base, file=pid + ".png", kind=kind, w=main.width, h=main.height, ref=pid + ".png", ref_src=pid + ".png",
                            label=m["name"] + (", facing you" if m.get("facings") else "")))
            if m.get("facings"):
                for v, lab in (("up", "facing away"), ("left", "facing left (the right view is mirrored from it)")):
                    im = Image.open(os.path.join(ART, "%s_%s.png" % (pid, v)))
                    turned = dict(base, tiles="%d x %d tile%s" % (fh, fw, "" if fw * fh == 1 else "s")) if (v == "left" and fw != fh) else base
                    out.append(dict(turned, file="%s_%s.png" % (pid, v), kind="prop", w=im.width, h=im.height, view=v,
                                    ref="%s_%s.png" % (pid, v), ref_src="%s_%s.png" % (pid, v), label="%s, %s" % (m["name"], lab)))
            if pid == "deck_lounger":
                im = Image.open(os.path.join(ART, pid + "_side.png"))
                out.append(dict(base, file=pid + "_side.png", kind="prop", w=im.width, h=im.height, ref=pid + "_side.png",
                                ref_src=pid + "_side.png", label=m["name"] + ", turned sideways (2 x 1)"))
    order = {b: i for i, b in enumerate(sorted({t["batch"] for t in out}))}
    out.sort(key=lambda t: (order[t["batch"]], ))
    return out


def fence_row_image(pid):
    """The stand-in fence as the row ChatGPT is asked to draw: east, both, west, (gap), alone."""
    st = Image.open(os.path.join(ART, pid + "_strip.png")).convert("RGBA")
    fr = [st.crop((k * 24, 0, k * 24 + 24, 48)) for k in range(4)]
    row = Image.new("RGBA", (120, 48), (0, 0, 0, 0))
    for slot, k in ((0, 1), (1, 3), (2, 2), (4, 0)):
        row.alpha_composite(fr[k], (slot * 24, 0))
    return row


def snap(im):
    """Every opaque pixel to its nearest palette colour; alpha to fully on or off."""
    a = np.array(im.convert("RGBA")).astype(np.int32)
    rgb = a[:, :, :3].reshape(-1, 1, 3)
    w = np.array([3, 4, 2])                                # weighted RGB distance (green matters most)
    d = (((rgb - PALETTE[None, :, :]) ** 2) * w).sum(axis=2)
    a[:, :, :3] = PALETTE[d.argmin(axis=1)].reshape(a.shape[0], a.shape[1], 3)
    a[:, :, 3] = np.where(a[:, :, 3] >= 128, 255, 0)
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def unmagenta(im):
    a = np.array(im.convert("RGBA")).astype(np.int32)
    r, g, b = a[:, :, 0], a[:, :, 1], a[:, :, 2]
    key = (r > 180) & (b > 180) & (g < 110) & (abs(r - b) < 80)
    a[key, 3] = 0
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def fit(src, canvas_size, box):
    """Shrink src (already cut out) into box (x0, y0, x1, y1) of a canvas: keep its shape, bottom-centred."""
    bb = src.getbbox()
    if bb: src = src.crop(bb)
    bw, bh = box[2] - box[0], box[3] - box[1]
    k = min(bw / src.width, bh / src.height)
    nw, nh = max(1, round(src.width * k)), max(1, round(src.height * k))
    small = src.resize((nw, nh), Image.BOX)
    out = Image.new("RGBA", canvas_size, (0, 0, 0, 0))
    out.alpha_composite(small, (box[0] + (bw - nw) // 2, box[3] - nh))
    return snap(out)


def import_dir(ret):
    man = json.load(open(os.path.join(ART, "manifest.json")))
    byid = {m["id"]: m for m in man}
    done, skipped, anim_old = [], [], []
    for t in targets(man):
        path = os.path.join(ret, t["file"])
        if not os.path.exists(path):
            skipped.append(t["file"]); continue
        src = unmagenta(Image.open(path))
        pid = t["id"]
        if t["kind"] == "floor":
            s = src.crop(src.getbbox() or (0, 0, src.width, src.height))
            side = min(s.width, s.height)
            s = s.crop(((s.width - side) // 2, (s.height - side) // 2, (s.width + side) // 2, (s.height + side) // 2))
            tile = snap(s.resize((24, 24), Image.BOX))
            tile.save(os.path.join(ART, pid + ".png"))
            if not os.path.exists(os.path.join(ret, pid + "_b.png")):
                tile.transpose(Image.FLIP_LEFT_RIGHT).save(os.path.join(ART, pid + "_b.png"))
            done.append(t["file"]); continue
        if t["kind"] == "fence_row":
            ref = fence_row_image(pid)
            row = fit(src, (120, 48), ref.getbbox() or (0, 0, 120, 48))
            fr = {slot: row.crop((slot * 24, 0, slot * 24 + 24, 48)) for slot in range(5)}
            strip = Image.new("RGBA", (96, 48), (0, 0, 0, 0))
            for k, slot in enumerate((4, 0, 2, 1)):          # alone, joined east, joined west, both
                strip.alpha_composite(fr[slot], (k * 24, 0))
            strip.save(os.path.join(ART, pid + "_strip.png")); fr[4].save(os.path.join(ART, pid + ".png"))
            done.append(t["file"]); continue
        cur_path = os.path.join(ART, t["file"]) if not t["file"].endswith("_open.png") else None
        if cur_path and os.path.exists(cur_path):
            cur = Image.open(cur_path).convert("RGBA")
        else:
            cur = Image.open(os.path.join(ART, pid + "_strip.png")).convert("RGBA").crop((24, 0, 48, 48))
        new = fit(src, cur.size, cur.getbbox() or (0, 0) + cur.size)
        if t["file"].endswith("_open.png"):
            st = Image.open(os.path.join(ART, pid + "_strip.png")).convert("RGBA")
            st.paste(new, (24, 0)); st.save(os.path.join(ART, pid + "_strip.png"))
        else:
            new.save(cur_path)
            if byid[pid].get("gate") and t["file"] == pid + ".png":
                st = Image.open(os.path.join(ART, pid + "_strip.png")).convert("RGBA")
                st.paste(new, (0, 0)); st.save(os.path.join(ART, pid + "_strip.png"))
            if t.get("view") == "left":
                new.transpose(Image.FLIP_LEFT_RIGHT).save(os.path.join(ART, pid + "_right.png"))
            if byid[pid].get("anim_frames") and t["file"] == pid + ".png":
                anim_old.append(pid)
        done.append(t["file"])
    print("imported %d picture(s)" % len(done))
    if anim_old:
        print("new stills, old animation strips (ask Claude to redraw the frames from the stills):", ", ".join(anim_old))
    print("not returned yet: %d" % len(skipped))
    if not os.environ.get("DECOR_ART"):
        subprocess.run([sys.executable, os.path.join(os.path.dirname(__file__), "decor_godot.py")], check=True)


def snap_existing():
    n = 0
    for f in sorted(os.listdir(ART)):
        if f.endswith(".png") and not f.endswith("_glow.png"):
            snap(Image.open(os.path.join(ART, f))).save(os.path.join(ART, f)); n += 1
    print("snapped %d pictures in art/decor to the master palette" % n)


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "--snap-existing":
        snap_existing()
    else:
        import_dir(sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "returns"))
