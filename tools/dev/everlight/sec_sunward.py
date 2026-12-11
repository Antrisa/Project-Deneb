"""The Sunward Road (11 Dec 2026): the new sector west of Everlight Falls, the way to the Glare.

    python3 tools/dev/everlight/sec_sunward.py      (then install.py)

Zachary (11 Dec) wanted "a natural way to get to the dungeon". Going west from the village the meadow dries to straw,
the last trees give way to scrub and baked earth, the road goes through a gap between two walls of red sun-rock and
out across the white glass flats to the waystone, in the last shade under the west cliff. The plan is
tools/dev/everlight_redo/sunward_road.py; the sun-side ground is recoloured by sun_ground.py.
"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'everlight_redo'))
from make_sector import *
import grid
import natural as NA
import village as V
import sunward_road as PLAN
import sun_ground as SG
from plan_kit import CODE, LEGEND

T = 24
W_T, H_T = 110, 60
_plan = PLAN.build()
_img, CODEMAP = _plan.hires(10)
_img.save(grid.C + 'Sunward_Road.png')
_rgb = lambda n: tuple(int(LEGEND[n][i:i + 2], 16) for i in (1, 3, 5))
_CH = {'meadow': 'g', 'flowers': 't', 'forest': 'F', 'path': 'p', 'plaza': 'p', 'water': 'w', 'knoll': 'h',
       'cliff': 'k', 'upland': 'r', 'soil': 'g', 'scorched': 'g', 'glass': 'g', 'sunrock': 'r', 'exit': 'p'}
grid.SECT['sunward'] = dict(file='Sunward_Road.png', ox=0, oy=0, ts=10, w=W_T, h=H_T, pal={_rgb(n): c for n, c in _CH.items()})

WAYSTONE = (9, 26)                 # the Glare's waystone (tools/everlight.py SUN_GATE): its top-left tile
CAMP = (32, 26)
SPOTS = [WAYSTONE, (10, 29), CAMP, (78, 34), (88, 18), (106, 30), (60, 28)]
CLEAR = [(6, 22, 14, 31), (29, 23, 37, 30), (76, 31, 81, 36), (85, 15, 93, 22)]
sun = np.kron(np.isin(CODEMAP[5::10, 5::10], (CODE['scorched'], CODE['sunrock'], CODE['glass'])), np.ones((T, T), bool))


def _edit(g, cls):
    cm = np.zeros(cls.shape, bool)
    for (x0, y0, x1, y1) in CLEAR:
        cm[y0 * T:y1 * T, x0 * T:x1 * T] = True
    NA.copses(g, cls, 23, avoid=SPOTS, n=5, clear=cm | sun)       # the last trees, on the dusk side only


g, cls, canvas, clearm = base('sunward', 23, keep_clear=CLEAR, edit=_edit, hills=True, hill_avoid=SPOTS,
                              hill_region=(80, 12, 98, 26), hill_clear=CLEAR)
canvas = NA.vary_ground(canvas, cls, 23, clear=clearm)
canvas = NA.crags(canvas, cls, 23)
canvas, DRY = SG.paint(canvas, cls, CODEMAP, seed=511)
keep = clearm | DRY
ground_detail(canvas, cls, 23, clear=keep)
R.decals(canvas, cls, [1, 2, 3, 4, 5], 1 / 300, [S.tuft((226, 196, 120), (140, 104, 52)), S.tuft((200, 160, 90), (120, 84, 44))],
         29, ~DRY | clearm | SG.GLAZED)
L = R.Layer()
R.forest(L, cls, 23)
green = np.where(sun, 255, cls).astype(np.uint8)        # the dusk-side dressing stays off the sun side
props(L, green, 23, clear=keep, grass=(1, 2, 3, 4))
NA.natural_props(L, green, 23, clear=keep)
R.scatter(L, cls, [9], 0.05, lambda r: S.rock(r.randint(10, 30), r.randint(7, 18),
                                              ((92, 40, 30), (150, 70, 46), (196, 110, 70), (230, 160, 110)), r.random()), 41)
dry_rock = ((92, 60, 48), (138, 92, 64), (180, 128, 84), (214, 168, 112))
R.scatter(L, np.where(DRY, cls, 255), [1, 6], 0.025, lambda r: S.rock(r.randint(8, 18), r.randint(6, 12), dry_rock, r.random()), 42, clearm)
lights = []
# the shade camp: an awning of sailcloth on poles, a bench and a water barrel (our own pieces)
L.add(V.bench_sprite(), (CAMP[0] + 0.5) * T, (CAMP[1] + 1) * T + 22)
L.add(V.stores(7), (CAMP[0] + 2.5) * T, (CAMP[1] + 1) * T + 22)
L.add(V.signpost('lr'), 78 * T + 12, 34 * T + 22)
G2.place_tall_grass(L, cls, 37, keep)
L.draw(canvas)
canvas = R.add_lights(canvas, lights)
save(canvas, 'sunward_road', g, L)
json.dump([dict(name='bench', tiles=[(CAMP[0], CAMP[1] + 1)], look='A bench in the shade'),
           dict(name='stores', tiles=[(CAMP[0] + 2, CAMP[1] + 1), (CAMP[0] + 3, CAMP[1] + 1)], look='Water barrels'),
           dict(name='sign', tiles=[(78, 34)], look='Signpost')],
          open(OUT + 'sunward_road_solid.json', 'w'), indent=1)
print('sunward road painted', canvas.size)
