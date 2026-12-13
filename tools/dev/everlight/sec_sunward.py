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
import ecology
from settlers import sprite, fixture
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
CLEAR = [(6, 21, 16, 33), (27, 21, 40, 32), (76, 31, 81, 36), (83, 13, 96, 23)]
sun = np.kron(np.isin(CODEMAP[5::10, 5::10], (CODE['scorched'], CODE['sunrock'], CODE['glass'])), np.ones((T, T), bool))


def _edit(g, cls):
    cm = np.zeros(cls.shape, bool)
    for (x0, y0, x1, y1) in CLEAR:
        cm[y0 * T:y1 * T, x0 * T:x1 * T] = True
    NA.copses(g, cls, 23, avoid=SPOTS, n=5, clear=cm | sun)       # the last trees, on the dusk side only


g, cls, canvas, clearm = base('sunward', 23, keep_clear=CLEAR, edit=_edit)
canvas = NA.vary_ground(canvas, cls, 23, clear=clearm)
canvas = NA.crags(canvas, cls, 23)
canvas, DRY = SG.paint(canvas, cls, CODEMAP, seed=511)
keep = clearm | DRY
ground_detail(canvas, cls, 23, clear=keep)
R.decals(canvas, cls, [1, 2, 3, 4, 5], 1 / 300, [S.tuft((226, 196, 120), (140, 104, 52)), S.tuft((200, 160, 90), (120, 84, 44))],
         29, ~DRY | clearm | SG.GLAZED)
SG.camp(canvas)
SG.sundial(canvas)
L = R.Layer()
ecology.forest(L,cls,23)
SG.outcrops(L,cls,910)
ecology.landmarks(L,cls,[
    ('bench',88,18,2), ('blossom',86,17,1), ('bells',85,17,0), ('bells',87,17,0),
    ('daisies',87,19,0), ('roses',90,17,1), ('cairn',93,20,1), ('fern',94,20,0),
    ('sign',92,18,1), ('daisies',92,18,0)
],seed=123)
ecology.grove(L,cls,'sunward',23,clearm,dry=DRY,glass=SG.GLAZED,avoid=SPOTS)
R.scatter(L, np.where(DRY, cls, 255), [1, 6], 0.025, lambda r: SG.chip(r.randint(8,16), r.randint(5,9), r), 42, clearm)
# The poles occupy their own tiles, leaving a passage under the awning.
L.add(fixture('canopy'), 33.5*T, 27*T+2)
L.add(sprite('bench'), 33*T, 28*T-2)
L.add(sprite('stores'), 35*T, 28*T-2)
L.add(sprite('sign'), 78*T+12, 34*T+22)
L.add(sprite('cairn'), 8*T+12, 25*T+22)
L.add(sprite('glass'), 11*T+12, 25*T+22)
G2.place_tall_grass(L, cls, 37, keep)
import afterglow
afterglow.draw(canvas, L)
save(canvas, 'sunward_road', g, L)
json.dump([dict(name='canopy', tiles=[(30,26), (36,26)], look=''),
           dict(name='bench', tiles=[(32,27), (33,27)], look='A bench in the shade'),
           dict(name='stores', tiles=[(34,27), (35,27)], look='Water barrels'),
           dict(name='cairn', tiles=[(8,25), (11,25)], look=''),
           dict(name='sign', tiles=[(78,34)], look='Signpost')],
          open(OUT + 'sunward_road_solid.json', 'w'), indent=1)
print('sunward road painted', canvas.size)
