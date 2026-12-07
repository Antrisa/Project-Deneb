# Stand-ins for the young Starborn boards (7 Dec): the ion-storm backdrop's clouds turned green, kept dark.
# Run: python3 tools/dev/young_starborn_standins.py art/ships/backdrops/far/ion_storm.png art/story/young_starborn_wild.png art/story/young_starborn_calm.png
# wild: with its lightning; calm: the lightning gone.
import sys, colorsys
from PIL import Image
src, wild_out, calm_out = sys.argv[1:4]
im = Image.open(src).convert("RGBA")
w, h = im.size
wild = im.copy(); calm = im.copy()
pw, pc, ps = wild.load(), calm.load(), im.load()
BG = {(19, 20, 29), (20, 21, 30), (20, 20, 30), (19, 20, 30)}
for y in range(h):
    for x in range(w):
        r, g, b, a = ps[x, y]
        if (r, g, b) in BG or (x < 200 and y < 130):      # the sky and the far galaxy stay as they are
            continue
        hh, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
        if hh > 0.6 and hh < 0.7 and s > 0.25:           # other stars and blue-black sky
            continue
        lightning = (r, g, b) == (84, 72, 74)
        if lightning:
            wr, wg, wb = colorsys.hsv_to_rgb(0.36, 0.30, 0.52)
            cr, cg, cb = colorsys.hsv_to_rgb(0.37, 0.45, 0.27)   # calm: the bolt sinks back into cloud
        else:
            wr, wg, wb = colorsys.hsv_to_rgb(0.37, min(1, s * 1.9), v)
            cr, cg, cb = colorsys.hsv_to_rgb(0.40, min(1, s * 1.6), min(1, v * 1.08))
        pw[x, y] = (int(wr * 255), int(wg * 255), int(wb * 255), a)
        pc[x, y] = (int(cr * 255), int(cg * 255), int(cb * 255), a)
wild.save(wild_out); calm.save(calm_out)
