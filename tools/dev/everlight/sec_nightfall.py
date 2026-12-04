from make_sector import *
import buildings as B
import natural as NA                 # 4 Dec: natural detail (natural.py)
T = 24
NP = dict(S.NIGHT_PINE)
R.MAT[6] = [(62, 54, 60), (88, 76, 80), (110, 96, 96), (134, 118, 114)]  # moonlit path
# 3 Dec (Zachary: "the warden crystal should be its own map sector"): the crystal has moved to the Warden's Hollow
# (sec_warden.py). Where it stood, a trail runs north out of the clearing into the trees: since 4 Dec, on into the
# deep Nightfall sectors (sec_nightdeep.py) that lead to the Hollow.
def _trail(g, cls):
    carve(g, cls, 85, 3, 86, 16, 6, 'p')
    cm = np.zeros(cls.shape, bool); cm[13 * T:18 * T, 83 * T:88 * T] = True; cm[22 * T:29 * T, 0:9 * T] = True
    NA.copses(g, cls, 31, avoid=NA.avoid_points('nightfall') + [(2, 27), (85, 6)], n=4, night=True, clear=cm)
g, cls, canvas, clearm = base('nightfall', 31, night=True, keep_clear=[(83, 13, 88, 18)], edit=_trail)
canvas = NA.vary_ground(canvas, cls, 31, night=True, clear=clearm)
ground_detail(canvas, cls, 31, night=True, clear=clearm)
L = R.Layer()
R.forest(L, cls, 31, night=True)
props(L, cls, 31, night=True, clear=clearm)
NA.natural_props(L, cls, 31, night=True, clear=clearm)
NA.stone_props(L, cls, 31)          # the old Warden's clearing: rubble, moss and crystals on the warden stone
lights = []
# hollows: glowing fungus rims and violet seams
rr = random.Random(32)
rim = (cls == 11) & nd.binary_dilation(cls == 13, iterations=3)
ys, xs = np.nonzero(rim)
for _ in range(160):
    i = rr.randrange(len(ys)); L.add(S.mushroom_glow(rr.random()), xs[i], ys[i])
    if rr.random() < 0.5:
        lights.append((int(xs[i]), int(ys[i] - 5), 16, (60, 200, 180), 0.25))
for (cx, cy, n) in ((40, 13, 10), (51, 34, 12), (25, 20, 3)):  # crystal ledge, violet seam
    for _ in range(n):
        x = int((cx + rr.uniform(-4, 4)) * T); y = int((cy + rr.uniform(-2, 2)) * T)
        if cls[min(y, cls.shape[0] - 1), min(x, cls.shape[1] - 1)] in (11, 12):
            L.add(S.crystal(rr.randint(14, 26), seed=rr.random()), x, y)
            lights.append((x, y - 10, 26, (150, 90, 240), 0.3))
# split cedar at marker 2, root gate at marker 1
big = S.pine(60, 96, NP, seed=2)
L.add(big, 26 * T, 18 * T)
L.add(S.log(70, seed=3), 21 * T, 23 * T)
# a glow through the trees at the head of the trail, deeper in
lights.append((int(86 * T), int(3 * T), 90, (150, 100, 255), 0.4))
G2.place_tall_grass(L, cls, 91, clearm if 'clearm' in dir() else None, night=True, density=0.6)
# 4 Dec: the ward lamp, the quick way between Nightfall's root gate and the Warden's Hollow (main.gd _ward_lamp)
import creatures3 as C3
L.add(C3.ward_post(True), (4 + 0.5) * T, (25 + 1) * T)
lights.append((int((4 + 0.5) * T), int((25 + 1) * T - 30), 40, (110, 240, 210), 0.45))
L.draw(canvas)
for _ in range(90):  # floating motes over the night ground
    ys, xs = np.nonzero(cls[::10, ::10] == 11); i = rr.randrange(len(ys))
    lights.append((int(xs[i] * 10), int(ys[i] * 10), 12, (90, 180, 200), 0.15))
canvas = R.add_lights(canvas, lights)
save(canvas, 'nightfall_forest', g, L)
