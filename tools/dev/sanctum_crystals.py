"""The six Custodians' crystals as they stand in the Sanctum (30 Nov 2026).

Zachary, watching the scene where they first speak: "you should see which crystal is speaking ... the crystals on
the map should look different and do something when speaking". Until now all of them were the one violet crystal
(art/lunar/crystal_pedestal.png), told apart only by the portrait in the talk box.

Each Custodian gets its own crystal, in the colours and proportions of its portrait (tools/dev/custodian_art.py),
standing on a carved Sanctum pedestal. Each seal matches its story shard (art/story/<id>_crystal.png).
Three strips of eight 40 x 90 frames keep the size and timing of the original (main.gd, "the Custodians' crystals").

  art/lunar/custodians/crystal_<id>_asleep.png   dull violet-grey and still: before it wakes
  art/lunar/custodians/crystal_<id>.png          awake: a glint down its facets, its small shards floating
  art/lunar/custodians/crystal_<id>_talk.png     speaking: brighter, its heart flaring, shards circling, sparks rising
  art/lunar/custodians/crystal_glow.png          the light round it, white, tinted by the game (no circle: eight-sided)

Run: python3 tools/dev/sanctum_crystals.py [preview.png]
"""
import math
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from prologue_art import C, poly, edge, sh  # noqa: E402
from sanctum_inlay import crystal_portrait, pedestal_base  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_DIR = os.path.join(ROOT, "art", "lunar", "custodians")
FW, FH, FRAMES = 40, 90, 8
BASE = 40                  # the crystal stands on the pedestal's slab, whose top edge is row 40
CX = 19.5

# id -> its five tones, dark to light, and its build. Each part of a build is one shard:
# (centre x, top row, width, lean of the tip, how far down the shoulders sit, foot width, a flat crown's width).
CRYSTALS = {
    # emerald-teal, serene: one tall slender shard with two buds at its foot
    "sovereign": dict(ramp=[("teal", 0), ("teal", 1), ("teal", 2), ("leaf", 3), ("leaf", 4)],
                      parts=[(13.5, 28, 4, -1, .3, .7, 0), (25.5, 31, 4, 1, .3, .7, 0), (19.5, 3, 9, -1.5, .22, .62, 0)],
                      floaters=[(11, 16, 0.0), (28, 11, .4), (29, 24, .7)]),
    # amber-gold, warm and fussy: a lantern, wide at the shoulder
    "chancellor": dict(ramp=[("brass", 0), ("brass", 1), ("brass", 2), ("brass", 3), ("brass", 4)],
                       parts=[(19.5, 9, 14, .5, .4, .42, 0)],
                       floaters=[(10, 20, .1), (29, 15, .5), (27, 30, .8)]),
    # cobalt-silver, gruff and naval: a broad block with a flat crown and a forged band
    "forgemaster": dict(ramp=[("glow", 0), ("glow", 1), ("glow", 2), ("rock", 3), ("rock", 4)],
                        parts=[(19.5, 14, 16, 0, .2, .82, 6)], band=.62, gem=[("glow", 1), ("glow", 2), ("glow", 3)],
                        floaters=[(10, 24, .2), (29, 21, .6)]),
    # ember-red, sorry about his title: two spires, one cracked off the other
    "harbinger": dict(ramp=[("berry", 0), ("berry", 1), ("copper", 2), ("copper", 3), ("copper", 4)],
                      parts=[(15.0, 17, 7, -2, .25, .7, 0), (21.5, 5, 9, 2, .22, .66, 0)],
                      floaters=[(11, 11, .3), (29, 18, .0), (27, 31, .6)]),
    # storm violet: a needle, with slivers of itself hanging in the air beside it
    "shepherd": dict(ramp=[("violet", 0), ("violet", 1), ("violet", 2), ("glow", 3), ("glow", 4)],
                     parts=[(19.5, 2, 7, -.5, .16, .55, 0)],
                     floaters=[(12, 12, .0), (27, 8, .35), (28, 22, .6), (11, 27, .85)], big_floaters=True),
    # sunset rose-gold, Tidelight: a split tip, two points from one root
    "warden": dict(ramp=[("berry", 1), ("berry", 2), ("berry", 3), ("copper", 4), ("brass", 4)],
                   parts=[(22.5, 13, 8, 1.5, .25, .7, 0), (17.0, 8, 9, -1, .24, .7, 0)],
                   floaters=[(10, 18, .5), (29, 14, .1), (28, 29, .75)]),
}
ASLEEP = [C("violet", 0), C("rock", 0), C("rock", 1), C("rock", 2), C("rock", 3)]


def shard(part):
    """One standing shard: its outline and its three facets (left, middle, right), as masks."""
    cx, top, w, lean, shoulder, foot, flat = part
    hw, h = w / 2.0, BASE - top
    sy = top + h * shoulder
    l, r = cx - hw, cx + hw
    bl, br = cx - hw * foot, cx + hw * foot
    tl, tr = (cx + lean - flat / 2.0, top), (cx + lean + flat / 2.0, top)
    ml, mr = cx - hw * .3, cx + hw * .38
    fl, fr = cx - hw * foot * .3, cx + hw * foot * .38
    outline = [tl, tr, (r, sy), (br, BASE), (bl, BASE), (l, sy)]
    left = [tl, (ml, sy + 2), (fl, BASE), (bl, BASE), (l, sy)]
    mid = [tl, tr, (mr, sy + 2), (fr, BASE), (fl, BASE), (ml, sy + 2)]
    right = [tr, (r, sy), (br, BASE), (fr, BASE), (mr, sy + 2)]
    body = poly(outline, FW, FH)
    return body, poly(left, FW, FH) & body, poly(mid, FW, FH) & body, poly(right, FW, FH) & body



def floater(a, x, y, tones, big):
    """A small loose shard: two tones, lit from the upper left."""
    pts = [(0, 0), (0, 1), (0, 2), (1, 1), (1, 2), (1, 3)] if not big else \
        [(1, 0), (0, 1), (1, 1), (0, 2), (1, 2), (2, 2), (1, 3), (2, 3), (1, 4)]
    for dx, dy in pts:
        px, py = int(x) + dx, int(y) + dy
        if 0 <= px < FW and 0 <= py < BASE - 1:
            a[py, px] = tones[1] if dx == 0 and dy < (2 if not big else 3) else tones[0]


def frame(cid, state, f):
    spec = CRYSTALS[cid]
    ramp = [C(*t) for t in spec["ramp"]]
    asleep, talk = state == "asleep", state == "talk"
    tones = ASLEEP if asleep else ramp
    # out line, right, middle, left facet, the brightest
    line, dark, midc, light, top = (tones[1], tones[2], tones[3], tones[4], C("cream", 4)) if talk else \
        (tones[0], tones[1], tones[2], tones[3], tones[4])
    pulse = [2, 3, 4, 5, 4, 3, 2, 3][f]                         # the heart's flare while it speaks
    # The crystal and the inlay on the front of the pedestal flash together.
    gem = [tones[1], tones[2], tones[3]] if asleep or "gem" not in spec else [C(*t) for t in spec["gem"]]
    if talk and pulse >= 4:
        gem = [tones[2], tones[4], C("cream", 4)]
    a = np.array(pedestal_base(cid, gem, pulse if talk else 0))
    whole = np.zeros((FH, FW), bool)
    lit = np.zeros((FH, FW), bool)                              # the facets a glint can cross
    for part in spec["parts"]:
        body, left, mid, right = shard(part)
        a[right] = dark
        a[mid] = midc
        a[left] = light
        # Cut the crown and two diagonal planes into the large facets.
        px, py, width, lean, shoulder, _, _ = part
        yy, xx = np.mgrid[0:FH, 0:FW]
        crown = py + (BASE - py) * shoulder
        across = (yy - crown) + .8 * (xx - px)
        a[body & (yy < crown) & (xx < px + lean)] = light
        a[left & (abs(across - 3) < 1.25)] = top
        a[mid & (abs(across - 3) < .75)] = light
        a[right & (across > 8) & (across < 12)] = midc
        a[body & (yy > BASE - 4) & (xx > px)] = dark
        a[edge(body)] = line
        a[edge(body) & (yy < crown) & (xx <= px + lean)] = midc if asleep else top
        whole |= body
        lit |= (left | mid) & ~edge(body)
    main = spec["parts"][-1]
    cx, tip_y, h = main[0], main[1], BASE - main[1]
    if "band" in spec:                                          # the Forgemaster's forged band
        by = int(round(tip_y + h * spec["band"]))
        a[(np.mgrid[0:FH, 0:FW][0] == by) & whole] = line
    yy, xx = np.mgrid[0:FH, 0:FW]
    inner = whole & ~edge(whole)
    heart_y = tip_y + h * .5
    if not asleep:
        # the light inside: a thin seam down the middle, breathing; a flare in its heart when it speaks
        seam = inner & (np.abs(xx - (cx + main[3] * .3)) < .6) & (yy > tip_y + h * .28) & (yy < tip_y + h * .74)
        a[seam] = top if (talk or f >= 4) else light
        if talk:
            d = np.abs(xx - cx) + np.abs(yy - heart_y) * .55
            a[inner & (d <= pulse)] = tones[4]
            a[inner & (d <= pulse - 2)] = C("cream", 4)
        # a glint running down the lit facets: once round awake, twice round speaking
        step = (f * 2) % FRAMES if talk else f
        if talk or step <= 5:
            gy = tip_y - 2 + step / (FRAMES - (2 if not talk else 0)) * (h + 6)
            a[lit & (np.abs((yy - gy) + (xx - cx) * .8) < .9)] = top
    # its small shards: lying by its foot asleep, floating awake, circling when it speaks
    big = bool(spec.get("big_floaters"))
    for i, (x, y, ph) in enumerate(spec["floaters"]):
        if asleep:
            floater(a, (9, 27, 12, 24)[i % 4], BASE - 4, (tones[1], tones[2]), False)
            continue
        ang = 2 * math.pi * (f / FRAMES + ph)
        if talk:
            x, y = x + round(2 * math.cos(ang)), y - 2 + round(2.4 * math.sin(ang))
        else:
            y = y + round(1.2 * math.sin(ang))
        if not whole[min(max(int(y) + 1, 0), FH - 1), min(max(int(x), 0), FW - 1)]:
            floater(a, x, y, (tones[2], tones[4]) if talk else (tones[2], tones[3]), big)
    if talk:
        # sparks lifting off the tip
        for k, (sx, ph) in enumerate(((-4, 0), (3, 3), (-1, 5), (6, 6))):
            age = (f + ph) % FRAMES
            px, py = int(round(cx + main[3] + sx)), int(round(tip_y + 5 - age * 1.6))
            if age < 6 and 0 <= py < FH and 0 <= px < FW and not whole[py, px]:
                a[py, px] = C("cream", 4) if age < 3 else tones[4]
                if age < 2:
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        qx, qy = px + dx, py + dy
                        if 0 <= qy < FH and 0 <= qx < FW and not whole[qy, qx] and a[qy, qx, 3] == 0:
                            a[qy, qx] = tones[4]
        # and a rim of its own light when the flare is at its widest
        if pulse >= 4:
            rim = (sh(whole, 1, 0) | sh(whole, -1, 0) | sh(whole, 0, -1)) & ~whole & (a[..., 3] == 0) & (yy < BASE)
            a[rim] = tones[3][:3] + (150,)
    return a


def strip(cid, state):
    out = np.zeros((FH, FW * FRAMES, 4), np.uint8)
    for f in range(FRAMES):
        out[:, f * FW:(f + 1) * FW] = frame(cid, state, f)
    return out


def glow(size=96):
    """The light round a crystal: white, eight-sided (straight and 45-degree edges, no circle), in five soft steps.
    The game draws it added to what's behind and tints it the crystal's colour."""
    yy, xx = np.mgrid[0:size, 0:size]
    dx, dy = np.abs(xx - size / 2 + .5), np.abs(yy - size / 2 + .5) * .8
    d = np.maximum(np.maximum(dx, dy), (dx + dy) * .72) / (size / 2.0)
    a = np.zeros((size, size, 4), np.uint8)
    a[..., :3] = 255
    for edge_at, alpha in ((1.0, 14), (.82, 30), (.62, 52), (.42, 84), (.24, 130)):
        a[d <= edge_at, 3] = alpha
    return a


def pedestal_frame(occupied, f):
    """The two generic pedestals in the same footprint as the Custodians."""
    ramp = [C("violet", i) for i in range(5)]
    phase = (1, 1, 2, 3, 3, 2, 2, 1)[f]
    a = np.array(pedestal_base(None, [ramp[1], ramp[phase], ramp[4]]))
    if occupied:
        part = (19.5, 2, 13, -.5, .2, .9, 0)
        body, left, mid, right = shard(part)
        yy, xx = np.mgrid[0:FH, 0:FW]
        a[right] = ramp[1]
        a[mid] = ramp[2]
        a[left] = ramp[3]
        a[body & (yy < 11) & (xx < 21)] = ramp[3]
        a[left & (abs(yy + xx - 33) < 2)] = ramp[4]
        a[body & (abs(yy + xx - 17 - 6 * f) <= 1)] = ramp[4]
        a[edge(body)] = ramp[0]
        a[mid & (xx == 20) & (yy > 14) & (yy < 32)] = ramp[4]
        a[body & (abs(xx - 20) + abs(yy - 22) < 2 + int(f in (3, 4)))] = C("cream", 4)
        for x, y in ((10, 15), (28, 19)):
            floater(a, x, y - (f + x) % 8, (ramp[2], ramp[4]), False)
    for x in (8, 30):
        a[28, x:x+2] = ramp[min(4, phase+1)]
    a[43, 7 + f * 3:10 + f * 3] = C("brass", 4)
    return a


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    for name, occupied in (("crystal_pedestal", True), ("crystal_pedestal_empty", False)):
        strip_image = [pedestal_frame(occupied, f) for f in range(FRAMES)]
        Image.fromarray(strip_image[0]).save(os.path.join(ROOT, "art", "lunar", name + ".png"))
        Image.fromarray(np.hstack(strip_image)).save(os.path.join(ROOT, "art", "lunar", "anim", name + ".png"))
    for cid in CRYSTALS:
        portrait = crystal_portrait(cid, [C(*t) for t in CRYSTALS[cid]["ramp"]])
        portrait.save(os.path.join(ROOT, "art", "story", cid + "_crystal.png"))
        for state, suffix in (("asleep", "_asleep"), ("idle", ""), ("talk", "_talk")):
            Image.fromarray(strip(cid, state), "RGBA").save(os.path.join(OUT_DIR, "crystal_%s%s.png" % (cid, suffix)))
    Image.fromarray(glow(), "RGBA").save(os.path.join(OUT_DIR, "crystal_glow.png"))
    print("wrote %d strips and the glow to %s" % (len(CRYSTALS) * 3, os.path.relpath(OUT_DIR, ROOT)))
    if len(sys.argv) > 1:
        # a sheet to look at: each crystal asleep, awake (two frames) and speaking (three frames), four times life size
        z, pad = 4, 6
        cols = [("asleep", 0), ("idle", 0), ("idle", 4), ("talk", 0), ("talk", 3), ("talk", 5)]
        sheet = Image.new("RGBA", (len(cols) * (FW * z + pad) + pad, len(CRYSTALS) * (FH * z + pad) + pad), (58, 46, 78, 255))
        for r, cid in enumerate(CRYSTALS):
            for c, (state, f) in enumerate(cols):
                im = Image.fromarray(frame(cid, state, f), "RGBA").resize((FW * z, FH * z), Image.NEAREST)
                sheet.alpha_composite(im, (pad + c * (FW * z + pad), pad + r * (FH * z + pad)))
        sheet.save(sys.argv[1])


if __name__ == "__main__":
    main()
