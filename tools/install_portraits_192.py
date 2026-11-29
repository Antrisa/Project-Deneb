"""Install Zachary's 192-pixel portrait pack (28 Nov, "Echo_Landing_All_Expressions_192"): seven expressions for
each resident in each outfit, on a flat cream background.

What it does to each outfit's seven pictures before writing the game's strip (1344 x 192, seven squares):
  1. The cream background, wherever it touches the edge, becomes transparent (as the old 128-pixel strips were).
  2. The six expressions were drawn together and agree with each other; the neutral face came from an earlier pack
     and is framed differently (bigger or smaller, lower, to one side), so the head jumped when a resident changed
     expression. Whichever is smaller (the neutral or the six expressions) is enlarged and moved (nearest
     neighbour: no new colours) until the outlines line up; never shrunk, so nothing has to be made up.
  3. Any expression sitting a few pixels off the others is moved back into line (whole pixels only).
  4. Remove reachable remnants of the original cream matte along the final inked outline.

Outfits: spring (also autumn) -> art/portrait_<id>.png, summer -> art/summer/, winter -> art/winter/. Extra
outfits go next to them as art/portrait_<id>_<outfit>.png (ana_chernog, maren_weekend, sara_solid); the game
doesn't switch to those yet. Eshu, an alternate design rather than a resident, is skipped.

Usage: python3 -I tools/install_portraits_192.py PACK_DIR GAME_DIR [--sheet OUT.png]
PACK_DIR is the folder holding portraits/<character>/<outfit>/<expression>.png.
"""
import os, sys
import numpy as np
from PIL import Image
from scipy import ndimage

ORDER = ["neutral", "happy", "sad", "surprised", "love_bashful", "angry", "shocked"]
SIDE = 192
SKIP = {"eshu"}


def load_rgba(path):
    a = np.array(Image.open(path).convert("RGB")).astype(np.int16)
    bg = a[0, 0]
    same = np.abs(a - bg).max(-1) <= 6
    lab, _ = ndimage.label(same)
    edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    clear = np.isin(lab, list(edge))
    # the generator softened the outline against the cream: pale in-between pixels next to the background go too
    near = np.abs(a - bg).max(-1) <= 48
    for _ in range(2):
        clear |= ndimage.binary_dilation(clear) & near
    rgba = np.zeros((SIDE, SIDE, 4), np.uint8)
    rgba[..., :3] = a
    rgba[..., 3] = np.where(clear, 0, 255)
    return rgba


def shift_to(a, b):
    """Whole-pixel move (dy, dx) that best lays mask a over mask b (FFT cross-correlation)."""
    fa, fb = np.fft.rfft2(a.astype(float)), np.fft.rfft2(b.astype(float))
    c = np.fft.irfft2(fb * np.conj(fa), s=a.shape)
    dy, dx = np.unravel_index(np.argmax(c), c.shape)
    if dy > SIDE // 2: dy -= SIDE
    if dx > SIDE // 2: dx -= SIDE
    return int(dy), int(dx)


def move(rgba, dy, dx):
    out = np.zeros_like(rgba)
    ys, xs = slice(max(0, dy), min(SIDE, SIDE + dy)), slice(max(0, dx), min(SIDE, SIDE + dx))
    yd, xd = slice(max(0, -dy), min(SIDE, SIDE - dy)), slice(max(0, -dx), min(SIDE, SIDE - dx))
    out[ys, xs] = rgba[yd, xd]
    return out


def place(rgba, s, ty, tx, run_on=False):
    """Nearest-neighbour scale by s, then move by (ty, tx): out[y, x] = src[(y - ty) / s, (x - tx) / s]. Where the
    picture would run out at the sides, the edge column carries on (bodies run off the sides of some pictures)."""
    yy, xx = np.mgrid[0:SIDE, 0:SIDE]
    sy = np.floor((yy - ty) / s).astype(int)
    sx = np.clip(np.floor((xx - tx) / s).astype(int), 0, SIDE - 1)
    if run_on:                       # only for measuring the fit: pretend the picture carries on below its edge
        sy = np.where(sy >= SIDE, SIDE - 1, sy)
    ok = (sy >= 0) & (sy < SIDE)
    out = np.zeros_like(rgba)
    out[ok] = rgba[sy[ok], sx[ok]]
    return out


def iou(a, b):
    return (a & b).sum() / max(1, (a | b).sum())


def fit_neutral(neutral, target):
    """Scale and position for the neutral picture so its outline matches the expressions' shared outline."""
    m = neutral[..., 3] > 0
    best = (iou(m, target), 1.0, 0, 0)
    for s in np.arange(0.85, 1.36, 0.01):
        sm = place(np.dstack([m.astype(np.uint8) * 255] * 4), s, 0, 0, True)[..., 3] > 0
        dy, dx = shift_to(sm, target)
        score = iou(np.roll(np.roll(sm, dy, 0), dx, 1), target)
        if score > best[0]:
            best = (score, s, dy, dx)
    score, s, dy, dx = best
    # refine to a tenth of a pixel of scale around the best whole-percent one
    for s2 in np.arange(s - 0.01, s + 0.011, 0.002):
        for ty in range(dy - 1, dy + 2):
            for tx in range(dx - 1, dx + 2):
                sm = place(np.dstack([m.astype(np.uint8) * 255] * 4), s2, ty, tx, True)[..., 3] > 0
                sc = iou(sm, target)
                if sc > score:
                    score, s, dy, dx = sc, s2, ty, tx
    return s, dy, dx, score


def clean_matte(frame, background):
    """Peel paint mixed with the cream matte off the outside of the existing ink."""
    solid = frame[..., 3] != 0
    outside = ~solid
    eight = np.ones((3, 3), bool)
    rim = solid & ndimage.binary_dilation(outside, structure=eight)
    if not rim.any():
        return frame
    rgb = frame[..., :3].astype(float)
    cream = np.asarray(background, dtype=float)
    lum = rgb @ np.array([.299, .587, .114])
    ink = solid & (lum <= min(108., np.percentile(lum[rim], 25) + 30.))
    if not ink.any():
        return frame
    # A legitimate pale coat or hair swatch is mostly used inside the silhouette.
    # Limit mixed-colour removal to swatches with evidence of exterior use.
    near = solid & ndimage.maximum_filter(outside, size=5, mode='nearest')
    codes = frame[..., 0].astype(np.uint32) * 65536 + frame[..., 1].astype(np.uint32) * 256 + frame[..., 2]
    _, ids = np.unique(codes, return_inverse=True)
    ids = ids.reshape(solid.shape)
    totals = np.bincount(ids[solid], minlength=ids.max() + 1)
    fraction = np.bincount(ids[near], minlength=len(totals)) / np.maximum(totals, 1)
    edge_use = fraction[ids]
    candidate = near & ~ink & (edge_use >= .13)
    peel = np.zeros_like(solid)
    nearby_ink = ink & ndimage.maximum_filter(outside, size=11, mode='nearest')
    for color in np.unique(frame[..., :3][nearby_ink], axis=0):
        local_ink = nearby_ink & (frame[..., :3] == color).all(axis=2)
        touches = candidate & ndimage.binary_dilation(local_ink, structure=eight, iterations=2)
        if not touches.any():
            continue
        line = cream - color
        length = line @ line
        if length < 1:
            continue
        c = rgb[touches] - color
        t = (c @ line) / length
        error = np.sqrt(np.mean((c - t[:, None] * line)**2, axis=1))
        # A scarce swatch concentrated on the edge is stronger evidence of a
        # quantized fringe. Keep interior material swatches and the dark line.
        limit = np.where(edge_use[touches] >= .46, 31., 17.)
        peel[touches] |= (t >= .19) & (t <= 1.05) & (error <= limit)
    # A blocked gap between two inked contours can still contain the exact
    # source cream. Only open it from existing transparency, beside ink.
    key = (np.max(abs(rgb - cream), axis=2) <= 8) & ~ink
    key &= ndimage.maximum_filter(ink, size=5, mode='nearest')
    key &= ndimage.maximum_filter(outside, size=17, mode='nearest')
    removed = ndimage.binary_propagation(outside, mask=outside | peel | key) & solid
    # A thin strand must remain attached. Roll back a local peel if it would
    # split a continuous shape, including one-pixel tips on narrow appendages.
    remaining = solid & ~removed
    pieces, count = ndimage.label(remaining, structure=eight)
    if count > 1:
        patches, _ = ndimage.label(removed, structure=eight)
        for label, region in enumerate(ndimage.find_objects(patches), start=1):
            if region is None:
                continue
            area = tuple(
                slice(max(0, segment.start - 1), min(segment.stop + 1, side))
                for segment, side in zip(region, solid.shape)
            )
            # Distinct components in a tiny bounding box can only be joined
            # where a removed patch contacts both; inspect the touched labels.
            part = patches[area] == label
            adjacent = ndimage.binary_dilation(part, structure=eight) & remaining[area]
            if np.unique(pieces[area][adjacent]).size > 1:
                removed[area] &= ~part
    result = frame.copy()
    result[removed] = 0
    return result


def align_outfit(frames):
    masks = [f[..., 3] > 0 for f in frames]
    # the expressions: line each up with the others (median of their offsets to "happy")
    offs = [shift_to(masks[i], masks[1]) for i in range(1, 7)]
    med = (int(np.median([o[0] for o in offs])), int(np.median([o[1] for o in offs])))
    notes = []
    for i in range(1, 7):
        dy, dx = offs[i - 1][0] - med[0], offs[i - 1][1] - med[1]
        if abs(dy) + abs(dx) >= 2:
            frames[i] = move(frames[i], dy, dx)
            masks[i] = frames[i][..., 3] > 0
            notes.append(f"{ORDER[i]} moved {dx:+d},{dy:+d}")
    target = np.mean([masks[i] for i in range(1, 7)], axis=0) >= 0.5
    before = iou(masks[0], target)
    s, ty, tx, after = fit_neutral(frames[0], target)
    if after <= before + 0.01:
        return frames, notes
    # Only ever enlarge, never shrink: if the neutral is the smaller one it grows to the expressions; if it's the
    # bigger one the six expressions grow to it instead. Either way nothing has to be invented.
    if s >= 1.0:
        moves = [(s, ty, tx)] + [(1.0, 0, 0)] * 6
    else:
        moves = [(1.0, 0, 0)] + [(1.0 / s, -ty / s, -tx / s)] * 6
    # Nothing exists below a picture's bottom edge (the body is cut off there), so if a frame would need it, all
    # seven move down together until none does.
    drop = max(0.0, max(SIDE - 1 - t - (SIDE - 1) * sc for sc, t, _ in moves))
    drop = int(np.ceil(drop))
    frames = [place(f, sc, t + drop, x) for f, (sc, t, x) in zip(frames, moves)]
    who = "neutral" if s >= 1.0 else "expressions"
    k = s if s >= 1.0 else 1.0 / s
    notes.append(f"{who} x{k:.3f}" + (f", all down {drop}" if drop else "") + f" (fit {before:.2f} -> {after:.2f})")
    return frames, notes


def fix_outfit(folder):
    frames = [load_rgba(os.path.join(folder, e + ".png")) for e in ORDER]
    backgrounds = [f[0, 0, :3].copy() for f in frames]
    aligned, notes = align_outfit(frames)
    return [clean_matte(f, bg) for f, bg in zip(aligned, backgrounds)], notes


def main():
    pack, game = sys.argv[1], sys.argv[2]
    sheet_out = sys.argv[sys.argv.index("--sheet") + 1] if "--sheet" in sys.argv else None
    root = os.path.join(pack, "portraits")
    rows = []
    for ch in sorted(os.listdir(root)):
        if ch in SKIP:
            continue
        for outfit in sorted(os.listdir(os.path.join(root, ch))):
            frames, notes = fix_outfit(os.path.join(root, ch, outfit))
            strip = Image.fromarray(np.concatenate(frames, axis=1), "RGBA")
            if outfit == "spring":
                dest = os.path.join(game, "art", f"portrait_{ch}.png")
            elif outfit in ("summer", "winter"):
                dest = os.path.join(game, "art", outfit, f"portrait_{ch}.png")
            else:
                dest = os.path.join(game, "art", f"portrait_{ch}_{outfit}.png")
            strip.save(dest, optimize=True)
            print(f"{ch}/{outfit}: " + ("; ".join(notes) if notes else "as drawn"))
            rows.append((f"{ch}/{outfit}", strip))
    if sheet_out:
        bg = Image.new("RGBA", (SIDE * 7, SIDE * len(rows)), (214, 140, 92, 255))   # roughly the dialogue's orange
        for i, (_, strip) in enumerate(rows):
            bg.alpha_composite(strip, (0, SIDE * i))
        bg.convert("RGB").save(sheet_out)


if __name__ == "__main__":
    main()
