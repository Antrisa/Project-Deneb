from make_sector import *
import buildings as B
T = 24
BLD = [  # (id, name, x0, y0, x1, y1) in tiles, from the plan key
 (1, 'Shuttle apron', 14, 63, 24, 70), (2, 'Distress mast', 24, 62, 27, 67), (3, 'Ship-bow house', 48, 50, 53, 54),
 (4, 'Stream bar', 47, 60, 50, 62), (5, 'Market stall', 60, 61, 63, 63), (6, 'Fire and benches', 66, 66, 71, 69),
 (7, 'Hull house', 75, 30, 81, 33), (8, 'Boulder cottage', 85, 22, 89, 25), (9, 'Porch cottage', 90, 30, 94, 33),
 (10, 'Chimney cottage', 80, 45, 84, 48), (11, 'Saw shed', 109, 54, 114, 57)]
STAIRS = [(57, 48, 59, 51), (92, 38, 94, 41)]
BRIDGE = [(40, 55, 44, 57)]
clear = [(x0 - 3, y0 - 6, x1 + 3, y1 + 1) for _, _, x0, y0, x1, y1 in BLD] + [(a - 1, b, c + 1, d) for a, b, c, d in STAIRS + BRIDGE]
def npath(cls):
    near = nd.binary_dilation(cls == 10, iterations=40)
    return (cls == 6) & near
g, cls, canvas, clearm = base('everlight', 7, stair_boxes=STAIRS, bridge_boxes=BRIDGE, keep_clear=clear, night_path=npath)
# landing pad is ground-level
pad = B.landing_pad(10, 7)
canvas.alpha_composite(pad, (14 * T, 63 * T))
ground_detail(canvas, cls, 7, clear=clearm)
L = R.Layer()
R.forest(L, cls, 7, night_mix=lambda x: min(1, max(0, (x / T - 118) / 50)))
props(L, cls, 7, clear=clearm, grass=(1, 2, 3, 4))
R.scatter(L, cls, [9], 0.12, lambda r: S.rock(r.randint(8, 30), r.randint(6, 18), ROCK, r.random()), 74)
R.scatter(L, cls, [9], 0.05, lambda r: __import__("leafy").bush(r.randint(16, 24), r.randint(12, 16), __import__("leafy").DUSK, r.randrange(999)), 75)
# ravine and warden clearing: night dressing
R.scatter(L, cls, [10], 0.05, lambda r: S.rock(r.randint(10, 18), r.randint(7, 12), NROCK, r.random()), 71, clearm)
R.scatter(L, cls, [10], 0.03, lambda r: S.mushroom_glow(r.random()), 72, clearm)
R.scatter(L, cls, [10], 0.015, lambda r: S.crystal(r.randint(12, 20), seed=r.random()), 73, clearm)
lights = []
PLACED = []
def put(spr, x0, x1, y1, dy=0, name=None):
    fx, fy = (x0 + x1) / 2 * T, y1 * T + dy
    L.add(spr, fx, fy)
    if name:
        PLACED.append(dict(name=name, foot=[fx, fy], w=spr.width, h=spr.height))
put(B.mast(), 24, 27, 67, name='mast')
lights.append((int(25.5 * T), int(67 * T - 146), 22, (255, 60, 40), 0.7))
for (lx, ly) in ((14.2, 63.6), (23.8, 63.6), (14.2, 70.2), (23.8, 70.2)):
    L.add(B.pad_lamp(), lx * T, ly * T)
    lights.append((int(lx * T), int(ly * T - 20), 34, (255, 200, 110), 0.35))
import buildings3 as B2
put(B2.bow_house(), 48, 53, 54, 6, name='bow')
put(B2.stream_bar(), 45, 48, 64, 30, name='bar')
lights.append((int(48.5 * T), int(62 * T - 50), 30, (255, 200, 110), 0.3))
put(B2.corvin_stall(), 65, 69, 62, 0, name='corvin')
# the ladder up to Corvin's loft, against the stall's right wall (its foot is the way in: tools/everlight.py)
def _ladder():
    from creatures3 import Spr, R as RR
    from buildings2 import tex, pat_flat, WOOD
    lad = Spr(18, 84)
    for x in (2, 12):
        tex(lad, WOOD, RR(x, 1, x + 3, 83), pat_flat(2), k=1)
    for y in range(8, 82, 9):
        tex(lad, WOOD, RR(5, y, 11, y + 2), pat_flat(3), k=1)
    return lad.image()
L.add(_ladder(), 70.5 * T, 62 * T - 2)
fp = B.fire_pit(5, 3, seed=6); L.add(fp, 68.5 * T, 70 * T + 6)
lights.append((int(68.5 * T), int(70 * T + 6 - fp.height // 2 + 4), 64, (255, 150, 60), 0.45))
put(B2.ilvessa_hull(), 75, 81, 33, 8, name='ilvessa')
put(B2.garo_house()[0], 84, 88, 25, -22, name='garo')
put(B2.wren_house()[0], 90, 94, 33, 8, name='wren')
put(B2.okko_house()[0], 80, 84, 48, 40, name='okko')
put(B2.saw_shed(), 109, 114, 57, 4, name='saw')
# lamps at the bridge ends and the stair heads
for (lx, ly) in ((39.6, 55.2), (44.6, 55.2), (56.6, 48.2), (91.6, 38.2)):
    L.add(B.pad_lamp(), lx * T, ly * T)
    lights.append((int(lx * T), int(ly * T - 20), 30, (255, 200, 110), 0.3))
# a couple of fallen logs in Timber Reach
for (lx, ly) in ((118, 66), (131, 58)):
    L.add(S.log(46, seed=lx), lx * T, ly * T)
G2.place_tall_grass(L, cls, 91, clearm if 'clearm' in dir() else None)
L.draw(canvas)
# glowing ravine bits
H, W = cls.shape
rr = random.Random(5)
ys, xs = np.nonzero(cls[::12, ::12] == 10)
PATHNIGHT = None
for _ in range(60):
    i = rr.randrange(len(ys)); lights.append((int(xs[i] * 12), int(ys[i] * 12), 18, (80, 200, 190), 0.18))
canvas = R.add_lights(canvas, lights)
save(canvas, 'everlight_falls', g, L)
json.dump(PLACED, open(OUT + 'everlight_falls_placed.json', 'w'), indent=1)
json.dump([dict(id=i, name=n, x0=a, y0=b, x1=c, y1=d) for i, n, a, b, c, d in BLD], open(OUT + 'everlight_falls_buildings.json', 'w'), indent=1)
