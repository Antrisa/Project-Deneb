from make_sector import *
import natural as NA                 # 4 Dec: natural detail (natural.py)
import ecology
import trails
from settlers import sprite
T = 24
plan = trails.lake()
def _edit(g, cls):                   # a few copses in the meadows (not on Flower Hill)
    cm = np.zeros(cls.shape, bool); cm[59 * T:64 * T, 23 * T:28 * T] = True
    NA.copses(g, cls, 21, avoid=NA.avoid_points('upperlake'), n=5, clear=cm, open_chars='g', gap=2)
g, cls, canvas, clearm = base('upperlake', 21, stair_boxes=plan.stairs, bridge_boxes=plan.bridges,
                              keep_clear=[(23, 55, 30, 64),(29,9,36,16),(13,12,20,18),
                                          (47,30,54,38),(62,43,70,51),(39,55,45,61)], edit=_edit, layout=plan)
canvas = NA.vary_ground(canvas, cls, 21, clear=clearm)
ground_detail(canvas, cls, 21, clear=clearm)
# Flower Hill: dense wildflowers
fl = [S.flower(c) for c in ((236, 120, 120), (250, 214, 110), (244, 244, 250), (196, 140, 236), (250, 160, 90))]
# clustered flower drifts: dense where a slow noise is high
fm = (cls == 5) & (R.rng_noise(cls.shape, 40, 24) > 0.45)
R.decals(canvas, np.where(fm, 5, 0).astype(np.uint8), [5], 1 / 36, fl, 22)
R.decals(canvas, cls, [5], 1 / 128, fl, 25)
L = R.Layer()
ecology.forest(L, cls, 21)
props(L, cls, 21, clear=clearm, grass=(1, 5))
NA.natural_props(L, cls, 21, clear=clearm, grass=(1,))
# A willow and a stone seat on the islet. The sun-lilies around Wren's
# scene are short enough to be stepped through.
ecology.landmarks(L, cls, [
    ('willow',19,16,1), ('mossrock',16,20,2), ('bells',18,19,0),
    ('fern',14,20,0), ('daisies',19,17,0), ('bells',13,16,0),
    ('mossrock',29,14,2), ('bells',30,13,0), ('daisies',32,14,0),
    ('willow',28,11,1), ('bells',28,55,0),
    ('daisies',27,57,0), ('log',41,59,2), ('cedar',43,58,1), ('fern',41,58,0),
    ('bells',65,47,0),('daisies',66,47,0),('bells',66,46,0),('daisies',67,47,0),
    ('rushes',50,32,0), ('fern',50,35,0), ('bells',51,32,0), ('daisies',52,33,0),
],seed=20)
for x,y in ((56.8,50),(59.3,52.5),(63.2,53.8),(67.1,52),(70.7,49.2),(73,47.8),(76.7,44)):
    L.add(sprite('vine'),x*T,y*T,shadow=False)
# A few half-submerged outcrops leave the water open for the lake
# reflection, without adding any walkable offshore tiles.
for x,y in [(40,19),(22,34),(36,37)]:
    rock = sprite('mossrock')
    L.add(rock.crop((0,0,rock.width,17)),x*T,y*T,shadow=False)
    L.add(sprite('lotus'),x*T+18,y*T+8,shadow=False)
ecology.grove(L, cls, 'upperlake', 21, clearm)
ecology.shore(L, cls, 21, np.zeros_like(clearm))
# Alternate the daisies and lilies on open parts of Flower Hill.
rnd = random.Random(251)
fy, fx = np.nonzero(cls==5)
for i in rnd.sample(range(len(fy)), min(100,len(fy))):
    name = rnd.choice(('bells','daisies','daisies','fern'))
    L.add(ecology.flip(sprite(name),rnd),int(fx[i]),int(fy[i]),shadow=False)
G2.place_tall_grass(L, cls, 91, clearm)
import afterglow
afterglow.draw(canvas, L)
save(canvas, 'upper_lake', g, L)
