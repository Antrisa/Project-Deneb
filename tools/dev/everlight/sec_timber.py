from make_sector import *
import natural as NA                 # 4 Dec: natural detail (natural.py)
import ecology
import trails
T = 24
plan = trails.timber()
def _edit(g, cls):
    NA.copses(g, cls, 11, avoid=NA.avoid_points('timber') + [(2, 27), (93, 27)], n=7)
g, cls, canvas, clear = base('timber', 11, edit=_edit, layout=plan,
                             keep_clear=[(56,36,64,45),(20,33,26,41),(62,25,69,32)])
canvas = NA.vary_ground(canvas, cls, 11, clear=clear)
ground_detail(canvas, cls, 11, clear=clear)
L = R.Layer()
ecology.forest(L, cls, 11)
# Timber stacks and a broken redwood past the western fork, the last
# warmth before the trail to Nightfall. Wren climbs down in the east.
ecology.landmarks(L, cls, [
    ('woodpile',20,34,2),('log',23,33,2),('bole',24,38,1),('sign',21,38,1),
    ('mossrock',62,38,2),('fern',58,38,0),('bells',59,38,0),
    ('willow',62,31,1),('mossrock',63,29,2),('fern',63,31,0),
    ('daisies',64,30,0),('bole',67,28,1),
],seed=31)
for x,y,name in [(58,36.5,'crag'),(60.8,37.4,'crag'),(62.2,36.7,'mossrock'),
                 (62.5,37.3,'vine'),(64.6,36.2,'vine'),(59.3,35.8,'fern'),
                 (47,24.5,'crag'),(45.2,24.6,'vine'),(52.9,23.9,'mossrock'),
                 (33.8,24.8,'vine'),(37.8,25.8,'crag'),(39.3,25.8,'vine')]:
    L.add(ecology.sprite(name),x*T,y*T,shadow=False)
ecology.grove(L, cls, 'timber', 11, clear)
ecology.shore(L, cls, 11, clear)
props(L, cls, 11, clear=clear, grass=(1,2))
NA.natural_props(L, cls, 11, clear=clear, grass=(1, 2))
G2.place_tall_grass(L, cls, 91, clear)
import afterglow
afterglow.draw(canvas, L)
save(canvas, 'timber_reach', g, L)
