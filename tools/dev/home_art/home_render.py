"""Renders your flat (aptPlayer) with the game's floor and wall bakers, using the new pictures in OVERLAY on top of
art/lunar, next to how it looks now (8 Dec 2026).

    python3 tools/dev/home_art/home_render.py OVERLAY OUT.png
"""
import os, shutil, sys
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "dev")); sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.argv = sys.argv[:1] + sys.argv[1:]
from PIL import Image, ImageDraw, ImageFont
import numpy as np
import mock_home_expansion as M

OVERLAY, OUT = sys.argv[1], sys.argv[2]
RIM = "--rim" in sys.argv


def art_with(overlay):
    """A symlinked copy of art/lunar with the overlay's files on top."""
    dst = "/tmp/home_mock_art"
    shutil.rmtree(dst, ignore_errors=True)
    shutil.copytree(os.path.join(ROOT, "art", "lunar"), dst, symlinks=True,
                    copy_function=os.symlink)
    for d, _, fs in os.walk(overlay):
        for f in fs:
            src = os.path.join(d, f); rel = os.path.relpath(src, overlay)
            t = os.path.join(dst, rel)
            if os.path.lexists(t): os.remove(t)
            os.makedirs(os.path.dirname(t), exist_ok=True)
            shutil.copy(src, t)
    return dst


def rim(im, rows):
    """Stardew's warm border: a band round each room on the wall tops, light outside, a dark line inside."""
    a = np.array(im).astype(np.int32)
    H, W = a.shape[:2]
    from scipy.ndimage import distance_transform_edt
    wall = np.zeros((H, W), bool)
    for ty, r in enumerate(rows):
        for tx, ch in enumerate(r):
            if ch == "#":
                wall[ty * 24:(ty + 1) * 24, tx * 24:(tx + 1) * 24] = True
    # the wall tops as drawn: the '#' tiles lifted a tile (the faces take the bottom 2 tiles of each wall)
    top = np.zeros_like(wall); top[:-24] = wall[24:]
    top &= wall | np.roll(wall, -24, 0)
    d = distance_transform_edt(top)
    band = top & (d <= 6)
    cols = {1: "4a2a28", 2: "ee8f3e", 3: "ffc070", 4: "ee8f3e", 5: "c8602f", 6: "4a2a28"}
    for k, h in cols.items():
        m = band & (np.round(d) == k)
        a[m, :3] = [int(h[i:i + 2], 16) for i in (0, 2, 4)]
    return Image.fromarray(a.astype(np.uint8))


# A lived-in version: a few decorations a player might put down (rugs, lamps, plants), to compare with a decorated
# Stardew farmhouse. Pieces from art/lunar and art/decor; [name, x, y, w, h] like AREA_PROPS.
DRESSED = [["rug", 19, 18, 3, 2], ["rug_berry", 8, 5, 3, 2], ["floor_lamp", 18, 16, 1, 1], ["bedside_lamp", 5, 3, 1, 2],
           ["potted_fern", 25, 22, 1, 1], ["potted_sunflower", 14, 22, 1, 1], ["floor_cushion", 22, 20, 1, 1],
           ["potted_plant", 24, 8, 1, 2], ["potted_fern", 10, 15, 1, 1], ["floor_lamp", 22, 12, 1, 1],
           ["hanging_basket", 3, 9, 1, 1], ["duskwood_bonsai", 13, 3, 1, 1]]


def main():
    rows, props = M.load_map()
    before = M.render(rows, props)
    M.ART = art_with(OVERLAY)
    for d_ in DRESSED:                                   # decorations live in art/decor: link them in
        src = os.path.join(ROOT, "art", "decor", d_[0] + ".png")
        if os.path.exists(src) and not os.path.lexists(os.path.join(M.ART, d_[0] + ".png")):
            os.symlink(src, os.path.join(M.ART, d_[0] + ".png"))
    after = M.render(rows, props)
    dressed = M.render(rows, props + DRESSED)
    if RIM:
        after = rim(after, rows); dressed = rim(dressed, rows)
    bb = before.getbbox()
    before, after, dressed = before.crop(bb), after.crop(bb), dressed.crop(bb)
    k = 1.5
    pw, ph = int(before.width * k), int(before.height * k)
    sheet = Image.new("RGBA", (pw * 3 + 80, ph + 70), (14, 12, 18, 255))
    d = ImageDraw.Draw(sheet)
    f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 22)
    dressed.save(OUT.replace(".png", "_dressed.png"))
    for i, (t, im) in enumerate((("Now", before), ("Redrawn", after), ("Redrawn, with a few decorations", dressed))):
        sheet.alpha_composite(im.resize((pw, ph), Image.NEAREST), (20 + i * (pw + 20), 50))
        d.text((20 + i * (pw + 20), 14), t, font=f, fill=(255, 236, 200))
    sheet.save(OUT)
    after.save(OUT.replace(".png", "_after.png"))
    print("wrote", OUT, sheet.size)


main()
