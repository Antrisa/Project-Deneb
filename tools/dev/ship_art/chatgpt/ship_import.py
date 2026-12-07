"""Brings ChatGPT's ship, weapon and effect pictures into the game (30 Nov 2026).

    python3 tools/dev/ship_art/chatgpt/ship_import.py returns/ [--mounts]

What it takes (names from PROMPTS.md), and what it does with each:
  <ship>_hull.png          the ship's outside. Magenta out, trimmed, fitted onto the old hull's footprint (so it
                           covers the same rooms), saved as art/ships/<ship>/hull.png. Then the cut-away is rebuilt:
                           the old interior's rooms, walls, consoles and dark frame laid over the new hull, saved as
                           interior.png. Warns if the new hull leaves any room uncovered.
  <ship>_hull_rabble.png   (optional) the Chernobog repaint, the same way, as hull_rabble.png / interior_rabble.png.
  <weapon>_weapon.png      a strip of 6 frames. Cut into its frames (by the gaps between them), all scaled the same,
                           the mount at the left middle, saved as art/ships/weapons/<weapon>.png (6 x 64 x 24, Ivan's
                           cannon 6 x 96 x 32). One frame instead of six: the other five are made from it.
  <weapon>_store.png       the store icon, fitted to 48 x 48.
  <fx>_fx.png              a strip of frames (fire 4, smoke 4, hit 6), cut, scaled the same, centred.
  missile_shot.png         the missile: 3 frames of 16 x 8, with a flickering flame added at its tail.
  pod_shot.png, pod_rabble_shot.png   the boarding pods, fitted to 116 x 22.
  (2 Dec) A new ship's <ship>_hull.png (one of tools/dev/ship_art/frames.py's, with no picture before): fitted to
                           its floor plan instead (the smallest size, and the place, that covers every room with
                           some armour), then its cut-away is drawn from the plan by the same tool that drew the
                           others (kit2x.interior), with its dark frame as frame.png. Warns if it couldn't cover the
                           rooms, or ran past the ship's canvas.
  (2 Dec, "add all") <kind>_crew.png   a crew member: 20 frames in a 5 x 4 grid (three walks; standing, console
                           from behind, console from the side, repairing; knocked out, punching, extinguisher,
                           pistol). Cut, scaled to the height the game's crew stand at now, feet where theirs are,
                           and spread over the crew sheet's 12 rows (art/ships/crew/<kind>.png).
  <event>_event.png        an event picture: fitted as the event pack's import does (art/ships/events, lamps.json).
  <name>_backdrop.png      a backdrop: cropped to fill 640 x 360 (art/ships/backdrops), then the faded copies the
                           fights use are remade (tools/dev/backdrop_depth.py).
  <name>_prop.png          a planet for the story's space scenes, fitted to the old one's size (backdrops/props).
  After starter_hull.png   the Shuttle Bay's picture of your ship (art/lunar/player_ship.png, its 4 repair stages)
                           is remade from the new hull with tools/dev/ship_art/starter.py's damage.
  glass_mote_crew.png      the Custodian warden's crew: 4 frames of a floating mote, fitted to 48 x 48 and used for
                           every row of a crew sheet (it floats: walking, working and fighting all look the same),
                           saved as art/ships/crew/glass_mote.png.
  (7 Dec) <art>_drone.png  a battle drone (laser, ion, boarding, repair): one still, pointing right. Magenta out,
                           trimmed, fitted onto its frame (32 px, the repair drone's 20), and made into its sheet of
                           4 x 2 frames by tools/dev/ship_art/drones2x.py (lamps pulsing; the shot, the drilling or
                           the mending), saved as art/ships/drones/<art>.png.
After any hull it re-breaks every ship into its pieces (tools/dev/ship_art/gibs2x.py), so the break-up and your
fighter's chips match the new art. With --mounts it also refits the gun mounts to the new hull edges
(tools/dev/ship_art/fit_mounts.py --write, which edits scripts/ship_data.gd).
"""
import os, subprocess, sys
import numpy as np
from PIL import Image, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "..", ".."))
SHIPS = os.path.join(ROOT, "art", "ships")
sys.path.insert(0, os.path.join(ROOT, "tools", "dev", "ship_art"))
import frames as FRAMES_TOOL                  # the new ships' floor plans
sys.path.insert(0, os.path.join(ROOT, "tools", "dev", "space_art"))
FX = {"fire": (4, 24), "smoke": (4, 24), "hit": (6, 48)}
import drones2x as DRONES                      # the battle drones' sheets (7 Dec)


def unmagenta(im):
    a = np.array(im.convert("RGBA")).astype(np.int32)
    r, g, b = a[:, :, 0], a[:, :, 1], a[:, :, 2]
    key = (r > 170) & (b > 170) & (g < 120) & (abs(r - b) < 90)
    a[key, 3] = 0
    near = np.zeros_like(key)
    near[1:, :] |= key[:-1, :]; near[:-1, :] |= key[1:, :]; near[:, 1:] |= key[:, :-1]; near[:, :-1] |= key[:, 1:]
    fringe = near & ~key & (r > g + 40) & (b > g + 40)
    a[fringe, 0] = np.minimum(a[fringe, 0], a[fringe, 1] + 40)
    a[fringe, 2] = np.minimum(a[fringe, 2], a[fringe, 1] + 40)
    a[:, :, 3] = np.where(a[:, :, 3] >= 128, 255, 0)
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def trim(im):
    bb = im.getbbox()
    return im.crop(bb) if bb else im


def shrink(im, w, h):
    w, h = max(1, int(round(w))), max(1, int(round(h)))
    out = im.resize((w, h), Image.LANCZOS if w < im.width else Image.NEAREST)
    a = np.array(out); a[:, :, 3] = np.where(a[:, :, 3] >= 110, 255, 0)
    return Image.fromarray(a, "RGBA")


def split_frames(im, n):
    """Cut a strip into n frames at the empty columns between them; equal slices if that doesn't give n."""
    alpha = np.array(im)[:, :, 3] > 0
    cols = alpha.any(axis=0)
    runs, x = [], 0
    while x < len(cols):
        if cols[x]:
            s = x
            while x < len(cols) and cols[x]:
                x += 1
            runs.append([s, x])
        x += 1
    while len(runs) > n:                       # join the two runs with the smallest gap between them
        gaps = [runs[i + 1][0] - runs[i][1] for i in range(len(runs) - 1)]
        i = int(np.argmin(gaps)); runs[i][1] = runs[i + 1][1]; del runs[i + 1]
    if len(runs) == n:
        return [im.crop((a, 0, b, im.height)) for a, b in runs]
    w = im.width / n
    return [im.crop((int(i * w), 0, int((i + 1) * w), im.height)) for i in range(n)]


# ---------------------------------------------------------------- hulls

def hull(path, sid, rabble=False):
    d = os.path.join(SHIPS, sid)
    stem = "hull_rabble" if rabble else "hull"
    old_hull = Image.open(os.path.join(d, stem + ".png")).convert("RGBA")
    old_in_path = os.path.join(d, stem.replace("hull", "interior") + ".png")
    old_in = Image.open(old_in_path).convert("RGBA") if os.path.exists(old_in_path) else None
    new = trim(unmagenta(Image.open(path)))
    bb = old_hull.getbbox()
    fitted = shrink(new, bb[2] - bb[0], bb[3] - bb[1])     # onto the old footprint, so it covers the same rooms
    out = Image.new("RGBA", old_hull.size, (0, 0, 0, 0))
    out.alpha_composite(fitted, (bb[0], bb[1]))
    if old_in is not None:
        # the cut-away: wherever the old interior differs from the old hull (rooms, walls, consoles, frame)
        oh, oi = np.array(old_hull).astype(int), np.array(old_in).astype(int)
        cut = (oi[:, :, 3] > 0) & ((np.abs(oi[:, :, :3] - oh[:, :, :3]).sum(axis=2) > 24) | (oh[:, :, 3] == 0))
        newa = np.array(out)[:, :, 3] > 0
        holes = cut & ~newa & (oh[:, :, 3] > 0)    # rooms the old hull covered and the new one doesn't
        if holes.sum() > 0:
            print("  %s: the new hull leaves %d pixels of rooms uncovered (filled from the old cut-away)" % (sid, int(holes.sum())))
        inside = np.array(out).copy()
        inside[cut] = oi[cut]
        Image.fromarray(inside.astype(np.uint8), "RGBA").save(old_in_path)
    out.save(os.path.join(d, stem + ".png"))
    return True


def new_hull(path, sid):
    """A ship that was only a floor plan: fit ChatGPT's hull to the plan, then draw its cut-away from the plan."""
    import kit2x
    from pixkit import Pix
    from scipy import ndimage as nd
    rooms, doors, locks, (w, h), _at = FRAMES_TOOL.build(sid, FRAMES_TOOL.FRAMES[sid])
    W, H, C = w * 2, h * 2, 48
    d = os.path.join(SHIPS, sid)
    os.makedirs(d, exist_ok=True)
    new = trim(unmagenta(Image.open(path)))
    need = np.zeros((H, W), bool)                 # the rooms and a little armour round them (the reference's grey)
    for (_i, _l, _s, x, y, ww, hh) in rooms:
        need[max(0, y * C - 16):(y + hh) * C + 16, max(0, x * C - 16):(x + ww) * C + 16] = True
    ys, xs = np.nonzero(need)
    bx0, by0, bx1, by1 = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
    best = None
    # ChatGPT adds engines, a nose and fins past the plan, and not evenly: try sizes from the plan's own box up to
    # a third bigger and nudge it about; keep the smallest that covers the rooms (or the best cover there is).
    for i in range(18):
        grow = 1.0 + 0.02 * i
        k = min((bx1 - bx0) * grow / new.width, (by1 - by0) * grow / new.height)
        g = shrink(new, new.width * k, new.height * k)
        ga = np.array(g)[:, :, 3] > 0
        for dy in range(-16, 17, 8):
            for dx in range(-64, 65, 8):
                ox = int(round((bx0 + bx1) / 2 - g.width / 2)) + dx
                oy = int(round((by0 + by1) / 2 - g.height / 2)) + dy
                cov = np.zeros((H, W), bool)
                x0, y0 = max(0, ox), max(0, oy)
                x1, y1 = min(W, ox + g.width), min(H, oy + g.height)
                if x1 <= x0 or y1 <= y0:
                    continue
                cov[y0:y1, x0:x1] = ga[y0 - oy:y1 - oy, x0 - ox:x1 - ox]
                score = cov[need].mean() - abs(dx) * 1e-5 - abs(dy) * 1e-5
                if best is None or score > best[0]:
                    best = (score, g, ox, oy, int(ga.sum() - cov.sum()))
        if best[0] >= 0.995:
            break
    score, g, ox, oy, cut_off = best
    out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    out.paste(g, (ox, oy), g)
    if score < 0.995:
        print("  %s: the new hull covers only %d%% of the rooms and their armour (the cut-away still shows every room)" % (sid, int(score * 100)))
    if cut_off > 0:
        print("  %s: %d pixels of the picture ran past the ship's canvas and were cut off" % (sid, cut_off))
    p = Pix(W, H)
    kit2x.interior(p, {r[0]: (r[3], r[4], r[5], r[6], r[2]) for r in rooms}, doors, cell=C, airlocks=locks)
    cut = p.render()
    inside = out.copy()
    inside.alpha_composite(cut)
    inside.save(os.path.join(d, "interior.png"))
    a = np.array(cut)
    keep = nd.binary_dilation(getattr(p, "frame_mask", np.zeros(a.shape[:2], bool)), iterations=1)
    a[~keep, 3] = 0
    Image.fromarray(a, "RGBA").save(os.path.join(d, "frame.png"))
    out.save(os.path.join(d, "hull.png"))
    return True


def crew(path, kind):
    """A floating crew member: 4 frames, fitted to 48 x 48 (its middle at the frame's waist, 24, 28), repeated on all
    12 rows of a crew sheet."""
    frames = [trim(f) for f in split_frames(trim(unmagenta(Image.open(path))), 4)]
    frames = [f for f in frames if f.getbbox()] or [trim(unmagenta(Image.open(path)))]
    while len(frames) < 4:
        frames.append(frames[len(frames) % max(1, len(frames))])
    k = min(40.0 / max(f.width for f in frames), 40.0 / max(f.height for f in frames))
    sheet = Image.new("RGBA", (48 * 4, 48 * 12), (0, 0, 0, 0))
    for i, f in enumerate(frames[:4]):
        g = shrink(f, f.width * k, f.height * k)
        for row in range(12):
            sheet.alpha_composite(g, (i * 48 + 24 - g.width // 2, row * 48 + 28 - g.height // 2))
    sheet.save(os.path.join(SHIPS, "crew", kind + ".png"))


def split_grid(im, rows, cols):
    """Cut a grid of frames: rows at the empty bands between them (equal slices if that doesn't give rows), then
    each row into cols frames as split_frames does."""
    a = np.array(im)[:, :, 3] > 0
    filled = a.any(axis=1)
    bands, y = [], 0
    while y < len(filled):
        if filled[y]:
            y0 = y
            while y < len(filled) and filled[y]:
                y += 1
            bands.append((y0, y))
        else:
            y += 1
    if len(bands) != rows:
        h = im.height / rows
        bands = [(int(i * h), int((i + 1) * h)) for i in range(rows)]
    return [split_frames(im.crop((0, b0, im.width, b1)), cols) for b0, b1 in bands]


def crew_sheet(path, kind):
    """A crew member drawn as 5 x 4 frames, spread over the game's 12 rows of 4 (ship_battle.gd CREW_ROW):
    walk down, walk up, walk right, idle, work up, work right, work down, repair, down, fight, extinguish, shoot."""
    old_path = os.path.join(SHIPS, "crew", kind + ".png")
    grid = [[trim(f) for f in row] for row in split_grid(trim(unmagenta(Image.open(path))), 5, 4)]
    ref_h, feet = 22, 37                      # how tall the crew stand now, and where their feet are
    if os.path.exists(old_path):
        bb = Image.open(old_path).convert("RGBA").crop((0, 0, 48, 48)).getbbox()
        if bb:
            ref_h, feet = bb[3] - bb[1], bb[3]
    k = ref_h / max(1, max(f.height for f in grid[0] if f.getbbox()))
    def cell(f, dy=0, lying=False):
        out = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
        if not f.getbbox():
            return out
        g = shrink(f, f.width * k, f.height * k)
        g = g.crop((0, 0, min(48, g.width), min(48, g.height)))
        y = (28 - g.height // 2) if lying else (feet - g.height)
        out.alpha_composite(g, (max(0, 24 - g.width // 2), max(0, y - dy)))
        return out
    w = [[cell(f) for f in row] for row in grid]
    bob = lambda f: cell(f, 1)
    r4, r5 = grid[3], grid[4]
    rows = [w[0], w[1], w[2],
            [w[3][0], bob(r4[0]), w[3][0], bob(r4[0])],              # idle: breathing
            [w[3][1], bob(r4[1]), w[3][1], bob(r4[1])],              # work up: at a console, from behind
            [w[3][2], bob(r4[2]), w[3][2], bob(r4[2])],              # work right
            [w[0][0], bob(grid[0][0]), w[0][0], bob(grid[0][0])],    # work down: facing you at a console
            [w[3][3], bob(r4[3]), w[3][3], bob(r4[3])],              # repair
            [cell(r5[0], lying=True)] * 4,                           # down
            [w[4][1], w[2][0], w[4][1], w[2][0]],                    # fight: punch and back
            [w[4][2], bob(r5[2]), w[4][2], bob(r5[2])],              # extinguisher
            [w[4][3], w[2][0], w[4][3], w[2][0]]]                    # shoot: flash and back
    sheet = Image.new("RGBA", (48 * 4, 48 * 12), (0, 0, 0, 0))
    for r, row in enumerate(rows):
        for c, f in enumerate(row):
            sheet.alpha_composite(f, (c * 48, r * 48))
    sheet.save(old_path)


def event_pic(path, name):
    """An event picture, as the event pack's own import does it (its size on the event screen, and its lamp)."""
    import json
    import space_import as EV
    size, where, lamp = EV.PICTURES[name]
    out = EV.fit(EV.unmagenta(Image.open(path)), size, where)
    out.save(os.path.join(EV.ART, name + ".png"))
    lamps_path = os.path.join(EV.ART, "lamps.json")
    lamps = json.load(open(lamps_path)) if os.path.exists(lamps_path) else {}
    if lamp:
        lamps[name] = EV.find_lamp(out, lamp)
        if not lamps[name]:
            print("  %s: couldn't find its %s lamp; the game won't blink one" % (name, lamp))
    json.dump(lamps, open(lamps_path, "w"), indent=1)


def backdrop(path, name):
    """A backdrop, cropped to fill the game's 640 x 360 (no magenta: it fills the picture)."""
    im = Image.open(path).convert("RGB")
    k = max(640 / im.width, 360 / im.height)
    im = im.resize((max(640, round(im.width * k)), max(360, round(im.height * k))), Image.LANCZOS if k < 1 else Image.NEAREST)
    x, y = (im.width - 640) // 2, (im.height - 360) // 2
    im.crop((x, y, x + 640, y + 360)).save(os.path.join(SHIPS, "backdrops", name + ".png"))


def prop(path, name):
    old = Image.open(os.path.join(SHIPS, "backdrops", "props", name + ".png"))
    new = trim(unmagenta(Image.open(path)))
    k = min(old.width / new.width, old.height / new.height)
    g = shrink(new, new.width * k, new.height * k)
    out = Image.new("RGBA", old.size, (0, 0, 0, 0))
    out.alpha_composite(g, ((old.width - g.width) // 2, (old.height - g.height) // 2))
    out.save(os.path.join(SHIPS, "backdrops", "props", name + ".png"))


def bay_stages():
    """The Shuttle Bay's picture of your ship (art/lunar/player_ship.png): its four repair stages, from wrecked to
    whole, made from the new hull with the same damage starter.py gives the old one."""
    import starter as ST
    big = Image.open(os.path.join(SHIPS, "starter", "hull.png")).convert("RGBA")
    clean = shrink(big, ST.W, ST.H)
    s3 = clean.copy()
    s2 = clean.copy()
    ST._primer(s2, [tuple(p) for p in ST.my(ST.WING)])
    ST._scorch(s2, [(34, 33, 3)], 2)
    s1 = clean.copy()
    ST._primer(s1, [tuple(p) for p in ST.my(ST.WING)])
    ST._primer(s1, [(10, 50), (46, 50), (46, 70), (10, 70)])
    ST._scorch(s1, [(34, 33, 4), (78, 40, 3), (112, 60, 3)], 3)
    s0 = ST._cut(clean.copy(), [(38, 75), (92, 75), (70, 95), (34, 95)])
    s0 = ST._cut(s0, [(0, 49), (24, 49), (24, 71), (0, 71)])
    ST._scorch(s0, [(34, 33, 5), (62, 58, 6), (86, 36, 4), (112, 56, 4), (150, 46, 3), (30, 60, 4)], 4)
    sheet = Image.new("RGBA", (ST.W * 4, ST.H), (0, 0, 0, 0))
    for i, st in enumerate((s0, s1, s2, s3)):
        sheet.alpha_composite(st, (i * ST.W, 0))
    sheet.save(os.path.join(ROOT, "art", "lunar", "player_ship.png"))


# ---------------------------------------------------------------- weapons, store, fx, shots

def weapon(path, wid):
    size = (96, 32) if wid == "ivan_cannon" else (64, 24)
    frames = split_frames(trim(unmagenta(Image.open(path))), 6)
    if sum(1 for f in frames if f.getbbox()) < 6:          # one gun, not six: make the other frames from it
        frames = synth_gun(trim(unmagenta(Image.open(path))))
    frames = [trim(f) for f in frames]
    W = max(f.width for f in frames); H = max(f.height for f in frames)
    k = min((size[0] - 4) / W, (size[1] - 2) / H)
    strip = Image.new("RGBA", (size[0] * 6, size[1]), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        g = shrink(f, f.width * k, f.height * k)
        strip.alpha_composite(g, (i * size[0] + 2, (size[1] - g.height) // 2))
    strip.save(os.path.join(SHIPS, "weapons", wid + ".png"))


def synth_gun(idle):
    a = np.array(idle).astype(float)
    lum = a[:, :, :3].max(axis=2); sat = lum - a[:, :, :3].min(axis=2)
    lights = (sat > 90) & (lum > 150) & (a[:, :, 3] > 0)

    def lit(level):
        b = a.copy(); b[lights, :3] = np.clip(b[lights, :3] * (0.6 + 0.25 * level), 0, 255)
        return Image.fromarray(b.astype(np.uint8), "RGBA")
    ready = lit(2)
    glow = ready.filter(ImageFilter.GaussianBlur(2))
    fire = Image.new("RGBA", (idle.width + 8, idle.height), (0, 0, 0, 0)); fire.alpha_composite(ready, (0, 0))
    fy = idle.height // 2
    for dx, rr in ((idle.width, 4), (idle.width + 3, 3), (idle.width + 6, 2)):
        Image.Image.paste(fire, Image.new("RGBA", (rr, rr * 2), (255, 236, 160, 255)), (dx - 2, fy - rr))
    recoil = Image.new("RGBA", fire.size, (0, 0, 0, 0)); recoil.alpha_composite(ready, (0, 0))
    return [lit(0), lit(1), lit(1.6), Image.alpha_composite(ready, glow.point(lambda v: v // 3)), fire, recoil]


def store(path, wid):
    im = trim(unmagenta(Image.open(path)))
    k = 44 / max(im.width, im.height)
    g = shrink(im, im.width * k, im.height * k)
    out = Image.new("RGBA", (48, 48), (0, 0, 0, 0)); out.alpha_composite(g, ((48 - g.width) // 2, (48 - g.height) // 2))
    out.save(os.path.join(SHIPS, "store", wid + ".png"))


def fx(path, fid):
    n, size = FX[fid]
    frames = [trim(f) for f in split_frames(trim(unmagenta(Image.open(path))), n)]
    W = max(f.width for f in frames); H = max(f.height for f in frames)
    k = min((size - 2) / W, (size - 2) / H)
    strip = Image.new("RGBA", (size * n, size), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        if not f.getbbox():
            continue
        g = shrink(f, f.width * k, f.height * k)
        y = size - g.height - 1 if fid in ("fire", "smoke") else (size - g.height) // 2   # flames sit on the floor
        strip.alpha_composite(g, (i * size + (size - g.width) // 2, y))
    strip.save(os.path.join(SHIPS, "fx", fid + ".png"))


def missile(path):
    im = trim(unmagenta(Image.open(path)))
    k = min(12 / im.width, 8 / im.height)
    g = shrink(im, im.width * k, im.height * k)
    strip = Image.new("RGBA", (48, 8), (0, 0, 0, 0))
    flames = [[(255, 210, 90), (255, 140, 40)], [(255, 236, 140), (255, 120, 30), (220, 70, 20)], [(255, 200, 80)]]
    for i in range(3):
        strip.alpha_composite(g, (i * 16 + 4, (8 - g.height) // 2))
        for j, c in enumerate(flames[i]):
            strip.putpixel((i * 16 + 3 - j, 3), c + (255,)); strip.putpixel((i * 16 + 3 - j, 4), c + (255,))
    strip.save(os.path.join(SHIPS, "shots", "missile.png"))


def pod(path, name):
    im = trim(unmagenta(Image.open(path)))
    k = min(114 / im.width, 22 / im.height)
    g = shrink(im, im.width * k, im.height * k)
    out = Image.new("RGBA", (116, 22), (0, 0, 0, 0)); out.alpha_composite(g, (116 - g.width, (22 - g.height) // 2))
    out.save(os.path.join(SHIPS, "shots", name + ".png"))


def main(ret, mounts=False):
    done, hulls, backdrops = [], False, False
    for f in sorted(os.listdir(ret)):
        if not f.endswith(".png"):
            continue
        p, stem = os.path.join(ret, f), f[:-4]
        try:
            if stem.endswith("_hull_rabble"):
                hull(p, stem[:-12], rabble=True); hulls = True
            elif stem.endswith("_hull") and stem[:-5] in FRAMES_TOOL.FRAMES:
                new_hull(p, stem[:-5]); hulls = True
            elif stem.endswith("_hull"):
                hull(p, stem[:-5]); hulls = True
            elif stem == "glass_mote_crew":
                crew(p, "glass_mote")
            elif stem.endswith("_crew"):
                crew_sheet(p, stem[:-5])
            elif stem.endswith("_event"):
                event_pic(p, stem[:-6])
            elif stem.endswith("_backdrop"):
                backdrop(p, stem[:-9]); backdrops = True
            elif stem.endswith("_prop"):
                prop(p, stem[:-5])
            elif stem.endswith("_weapon"):
                weapon(p, stem[:-7])
            elif stem.endswith("_store"):
                store(p, stem[:-6])
            elif stem.endswith("_fx") and stem[:-3] in FX:
                fx(p, stem[:-3])
            elif stem == "missile_shot":
                missile(p)
            elif stem in ("pod_shot", "pod_rabble_shot"):
                pod(p, stem[:-5])
            elif stem.endswith("_drone") and stem[:-6] in DRONES.FRAME:
                DRONES.write(stem[:-6], DRONES.fit(unmagenta(Image.open(p)), stem[:-6]))
            else:
                print("  skipped %s (name not recognised)" % f); continue
            done.append(stem)
        except FileNotFoundError as e:
            print("  skipped %s: %s" % (f, e))
    if "starter_hull" in done:
        bay_stages()
        print("  remade the Shuttle Bay's picture of your ship from the new hull")
    if backdrops:
        subprocess.run([sys.executable, "-I", os.path.join(ROOT, "tools/dev/backdrop_depth.py")], check=False, cwd=ROOT)
    if hulls:
        subprocess.run([sys.executable, "-I", os.path.join(ROOT, "tools/dev/ship_art/gibs2x.py"), ROOT], check=False)
        if mounts:
            subprocess.run([sys.executable, "-I", os.path.join(ROOT, "tools/dev/ship_art/fit_mounts.py"), ROOT, "/tmp/mounts_preview.png", "--write"], check=False)
    print("imported %d: %s" % (len(done), ", ".join(done) or "nothing"))


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 and not sys.argv[1].startswith("--") else "returns", "--mounts" in sys.argv)
