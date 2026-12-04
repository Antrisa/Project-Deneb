from make_sector import *
import natural as NA                 # 4 Dec: natural detail (natural.py)
def _edit(g, cls):
    NA.copses(g, cls, 11, avoid=NA.avoid_points('timber') + [(2, 27), (93, 27)], n=7)
g, cls, canvas, clear = base('timber', 11, edit=_edit)
canvas = NA.vary_ground(canvas, cls, 11, clear=clear)
ground_detail(canvas, cls, 11, clear=clear)
L = R.Layer()
R.forest(L, cls, 11)
props(L, cls, 11, clear=clear, grass=(1,2))
NA.natural_props(L, cls, 11, clear=clear, grass=(1, 2))
G2.place_tall_grass(L, cls, 91, clearm if 'clearm' in dir() else None)
L.draw(canvas)
save(canvas, 'timber_reach', g, L)
