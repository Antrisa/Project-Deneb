from make_sector import *
g, cls, canvas, clear = base('timber', 11)
ground_detail(canvas, cls, 11, clear=clear)
L = R.Layer()
R.forest(L, cls, 11)
props(L, cls, 11, clear=clear, grass=(1,2))
G2.place_tall_grass(L, cls, 91, clearm if 'clearm' in dir() else None)
L.draw(canvas)
save(canvas, 'timber_reach', g, L)
