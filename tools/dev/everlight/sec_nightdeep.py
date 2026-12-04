# The deep Nightfall sectors (4 Dec; plans: plan_nightdeep.py): painted like Nightfall Forest. Zachary: "different map
# sectors you have to fight through to get to the warden". Run with no argument for all three, or one name.
import sys
from make_sector import *
import buildings as B
T = 24
R.MAT[6] = [(62, 54, 60), (88, 76, 80), (110, 96, 96), (134, 118, 114)]  # moonlit path
SECTORS = {          # key: (out name, seed, crystals on the stone, extra scattered crystals)
    'nightfall2': ('nightfall_ravines', 51, 0, 10),
    'nightfall3': ('nightfall_seams', 52, 40, 14),
    'nightfall4': ('nightfall_approach', 53, 18, 6),
}


def paint(key):
    out, seed, stone_crystals, loose = SECTORS[key]
    g, cls, canvas, clearm = base(key, seed, night=True)
    ground_detail(canvas, cls, seed, night=True, clear=clearm)
    L = R.Layer()
    R.forest(L, cls, seed, night=True)
    props(L, cls, seed, night=True, clear=clearm)
    lights = []
    rr = random.Random(seed + 1)
    rim = (cls == 11) & nd.binary_dilation(cls == 13, iterations=3)
    ys, xs = np.nonzero(rim)
    for _ in range(70 if len(ys) else 0):           # glow fungus on the hollows' rims
        i = rr.randrange(len(ys)); L.add(S.mushroom_glow(rr.random()), xs[i], ys[i])
        if rr.random() < 0.5:
            lights.append((int(xs[i]), int(ys[i] - 5), 16, (60, 200, 180), 0.25))
    way = nd.binary_dilation(np.isin(cls, (6,)), iterations=14)
    for want, where in ((stone_crystals, (cls == 12) & ~way), (loose, (cls == 11) & ~way & ~rim)):
        ys, xs = np.nonzero(where[::6, ::6])
        for _ in range(want if len(ys) else 0):     # crystals on the warden stone, and a few on the night ground
            i = rr.randrange(len(ys)); x, y = int(xs[i] * 6), int(ys[i] * 6)
            L.add(S.crystal(rr.randint(12, 22), seed=rr.random()), x, y)
            lights.append((x, y - 10, 24, (150, 90, 240), 0.28))
    G2.place_tall_grass(L, cls, seed + 40, clearm, night=True, density=0.6)
    L.draw(canvas)
    for _ in range(50):                             # floating motes over the night ground
        ys, xs = np.nonzero(cls[::10, ::10] == 11); i = rr.randrange(len(ys))
        lights.append((int(xs[i] * 10), int(ys[i] * 10), 12, (90, 180, 200), 0.15))
    canvas = R.add_lights(canvas, lights)
    save(canvas, out, g, L)


for key in (sys.argv[1:] or SECTORS):
    paint(key)
    print(key, 'painted')
