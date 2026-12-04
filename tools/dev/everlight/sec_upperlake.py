from make_sector import *
import natural as NA                 # 4 Dec: natural detail (natural.py)
T = 24
STAIRS = [(24, 60, 27, 62.5)]
def _edit(g, cls):                   # a few copses in the meadows (not on Flower Hill)
    cm = np.zeros(cls.shape, bool); cm[59 * T:64 * T, 23 * T:28 * T] = True
    NA.copses(g, cls, 21, avoid=NA.avoid_points('upperlake'), n=6, clear=cm, open_chars='g')
g, cls, canvas, clearm = base('upperlake', 21, stair_boxes=STAIRS, keep_clear=[(23, 59, 28, 64)], edit=_edit)
canvas = NA.vary_ground(canvas, cls, 21, clear=clearm)
ground_detail(canvas, cls, 21, clear=clearm)
# Flower Hill: dense wildflowers
fl = [S.flower(c) for c in ((236, 120, 120), (250, 214, 110), (244, 244, 250), (196, 140, 236), (250, 160, 90))]
# clustered flower drifts: dense where a slow noise is high
fm = (cls == 5) & (R.rng_noise(cls.shape, 40, 24) > 0.45)
R.decals(canvas, np.where(fm, 5, 0).astype(np.uint8), [5], 1 / 26, fl, 22, clearm)
R.decals(canvas, cls, [5], 1 / 140, fl, 25, clearm)
L = R.Layer()
R.forest(L, cls, 21)
props(L, cls, 21, clear=clearm, grass=(1, 5))
NA.natural_props(L, cls, 21, clear=clearm, grass=(1,))
# reeds along the shore
reed = S.new(6, 12)
from PIL import ImageDraw
d = ImageDraw.Draw(reed)
for x, h in ((1, 9), (3, 11), (5, 8)):
    d.line([(x, 11), (x, 11 - h)], fill=(96, 140, 60)); d.point((x, 11 - h), fill=(140, 96, 60))
shore = (cls == 1) & nd.binary_dilation(cls == 7, iterations=4) & ~nd.binary_dilation(cls == 6, iterations=2)
rr = random.Random(23); ys, xs = np.nonzero(shore)
for _ in range(220):
    i = rr.randrange(len(ys)); L.add(reed, xs[i], ys[i])
G2.place_tall_grass(L, cls, 91, clearm if 'clearm' in dir() else None)
L.draw(canvas)
save(canvas, 'upper_lake', g, L)
