"""Brings ChatGPT's space-event pictures into the game (30 Nov 2026).

    python3 tools/dev/space_art/space_import.py returns/

For each picture in PICTURES that's in the folder it:
  1. removes the flat magenta background, and the pink fringe ChatGPT leaves on edges;
  2. trims it and shrinks it to fit the size the game expects (the current picture's canvas), keeping its shape:
     centred, except the solar flare, which sits on the right edge (the star comes in from the right);
  3. finds the lamp the game blinks (the cache's red beacon, the nav beacon's yellow lamp) and records where it is
     in art/ships/events/lamps.json, so the blink lands on the lamp wherever ChatGPT put it;
  4. writes art/ships/events/<name>.png.
No palette snapping: space art keeps its smooth shading, as FTL's does.
"""
import json, os, sys
import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
ART = os.path.join(ROOT, "art", "ships", "events")

# name: (canvas size the game draws it in, how it sits, lamp colour to find or None)
PICTURES = {
    "cache": ((300, 176), "centre", "red"),
    "nav_beacon": ((300, 300), "centre", "yellow"),
    "prayer_buoy": ((280, 320), "centre", None),
    "pirate_market": ((520, 330), "centre", None),
    "solar_flare": ((400, 330), "right", None),
}


def unmagenta(im):
    a = np.array(im.convert("RGBA")).astype(np.int32)
    r, g, b = a[:, :, 0], a[:, :, 1], a[:, :, 2]
    key = (r > 170) & (b > 170) & (g < 120) & (abs(r - b) < 90)
    a[key, 3] = 0
    # the fringe: half-pink pixels next to the cut get their pink pulled out
    near = np.zeros_like(key)
    near[1:, :] |= key[:-1, :]; near[:-1, :] |= key[1:, :]; near[:, 1:] |= key[:, :-1]; near[:, :-1] |= key[:, 1:]
    fringe = near & ~key & (r > g + 40) & (b > g + 40)
    a[fringe, 0] = np.minimum(a[fringe, 0], a[fringe, 1] + 40)
    a[fringe, 2] = np.minimum(a[fringe, 2], a[fringe, 1] + 40)
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def fit(src, size, where):
    bb = src.getbbox()
    if bb:
        src = src.crop(bb)
    k = min(size[0] / src.width, size[1] / src.height)
    nw, nh = max(1, round(src.width * k)), max(1, round(src.height * k))
    small = src.resize((nw, nh), Image.LANCZOS if k < 1 else Image.NEAREST)
    out = Image.new("RGBA", size, (0, 0, 0, 0))
    x = size[0] - nw if where == "right" else (size[0] - nw) // 2
    out.alpha_composite(small, (x, (size[1] - nh) // 2))
    return out


def find_lamp(im, colour):
    a = np.array(im).astype(float)
    r, g, b, al = a[..., 0], a[..., 1], a[..., 2], a[..., 3]
    if colour == "red":
        score = (r - np.maximum(g, b)) * (r > 200)
    else:
        score = (np.minimum(r, g) - b) * (r > 200) * (g > 170)
    score = score * (al > 0)
    h = im.height
    score[int(h * 0.45):, :] = 0                 # lamps are on top
    if score.max() <= 30:
        return None
    ys, xs = np.where(score >= score.max() * 0.7)
    return [round(float(xs.mean()), 1), round(float(ys.mean()), 1)]


def main(ret):
    lamps_path = os.path.join(ART, "lamps.json")
    lamps = json.load(open(lamps_path)) if os.path.exists(lamps_path) else {}
    done, missing = [], []
    for name, (size, where, lamp) in PICTURES.items():
        path = os.path.join(ret, name + ".png")
        if not os.path.exists(path):
            missing.append(name)
            continue
        out = fit(unmagenta(Image.open(path)), size, where)
        out.save(os.path.join(ART, name + ".png"))
        if lamp:
            at = find_lamp(out, lamp)
            if at:
                lamps[name] = at
            else:
                print("  %s: couldn't find its %s lamp; the game won't blink one" % (name, lamp))
                lamps[name] = None
        done.append(name)
    json.dump(lamps, open(lamps_path, "w"), indent=1)
    print("imported:", ", ".join(done) or "nothing")
    if missing:
        print("not returned yet:", ", ".join(missing))


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "returns")
