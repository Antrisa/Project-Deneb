# The Warden's Hollow (3 Dec): its own sector, entered from the trail north out of Nightfall's clearing
# (Zachary: "the warden crystal should be its own map sector"). Plan: plan_warden.py. Painted like Nightfall.
from make_sector import *
import buildings as B
import natural as NA                 # 4 Dec: natural detail (natural.py)
T = 24
R.MAT[6] = [(62, 54, 60), (88, 76, 80), (110, 96, 96), (134, 118, 114)]  # moonlit path
WX, WY = 22, 11                                   # the crystal (tools/everlight.py WARDEN)
g, cls, canvas, clearm = base('warden', 37, night=True, keep_clear=[(WX - 3, WY - 1, WX + 4, WY + 4), (20, 26, 24, 32)])
canvas = NA.vary_ground(canvas, cls, 37, night=True, clear=clearm)
ground_detail(canvas, cls, 37, night=True, clear=clearm)
L = R.Layer()
R.forest(L, cls, 37, night=True)
props(L, cls, 37, night=True, clear=clearm)
NA.natural_props(L, cls, 37, night=True, clear=clearm)
lights = []
rr = random.Random(38)
# the hollows' rims glow with fungus, as in Nightfall
rim = (cls == 11) & nd.binary_dilation(cls == 13, iterations=3)
ys, xs = np.nonzero(rim)
for _ in range(60):
    i = rr.randrange(len(ys)); L.add(S.mushroom_glow(rr.random()), xs[i], ys[i])
    if rr.random() < 0.5:
        lights.append((int(xs[i]), int(ys[i] - 5), 16, (60, 200, 180), 0.25))
# a ring of small crystals round the dais's edge, its corners and sides (none on the trail)
for (cx, cy) in ((16, 7), (28, 7), (15, 12), (29, 12), (17, 16), (27, 16), (20, 5), (25, 5)):
    x, y = int((cx + 0.5) * T), int((cy + 0.5) * T)
    L.add(S.crystal(rr.randint(14, 22), seed=rr.random()), x, y)
    lights.append((x, y - 10, 26, (150, 90, 240), 0.3))
# the Warden's crystal on its pedestal, and the settlers' flowers at its foot
L.add(B.warden_crystal(seed=6), (WX + 0.5) * T, (WY + 2) * T)
lights.append((int((WX + 0.5) * T), int((WY + 2) * T - 60), 90, (150, 100, 255), 0.55))
for i, col in enumerate(((236, 120, 120), (250, 220, 120), (240, 240, 250), (190, 140, 230), (250, 160, 90))):
    canvas.alpha_composite(S.flower(col), (int((WX - 1 + i * 0.6) * T), int((WY + 2.3) * T)))
G2.place_tall_grass(L, cls, 93, clearm, night=True, density=0.6)
# 4 Dec: the ward lamp, the quick way between Nightfall's root gate and the Warden's Hollow (main.gd _ward_lamp)
import creatures3 as C3
L.add(C3.ward_post(True), (24 + 0.5) * T, (25 + 1) * T)
lights.append((int((24 + 0.5) * T), int((25 + 1) * T - 30), 40, (110, 240, 210), 0.45))
L.draw(canvas)
for _ in range(40):  # floating motes over the night ground
    ys, xs = np.nonzero(cls[::10, ::10] == 11); i = rr.randrange(len(ys))
    lights.append((int(xs[i] * 10), int(ys[i] * 10), 12, (90, 180, 200), 0.15))
canvas = R.add_lights(canvas, lights)
save(canvas, 'warden_hollow', g, L)
