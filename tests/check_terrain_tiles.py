"""Check whole-cell artwork against saved landmarks and shop landings."""
import ast
import json
import sys
from pathlib import Path

import numpy as np

root = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(root / 'tools'))
sys.path.insert(0, str(root / 'tools/dev/everlight'))
import bake_floor
import tile_edges

src = (root / 'scripts/map_data.gd').read_text(encoding='utf-8')


def table(name):
    text = src.split('const ' + name + ' = ', 1)[1].split('\nconst ', 1)[0].strip()
    return ast.literal_eval(text)


# Corner pieces must not change the middle of a straight, touch the
# walker's feet or clip the stair, bridge or waterfall at its edge.
t = tile_edges.T
for key in 'pgwdkn':
    terrain = ['ggg', 'g'+key+'g', 'ggg']
    grid = tile_edges.paint(terrain)
    tile = grid[t:2*t, t:2*t]
    middle = tile_edges.R.CODES[key]
    assert (tile[:, t//2] == middle).all() and (tile[t//2, :] == middle).all(), key
    assert tile[18, 12] == middle
    if key != 'g':
        assert tile[0,0] == 1 and tile[-1,-1] == 1, key
for key in 'b=~':
    art = tile_edges.paint(['ggg', 'g'+key+'g', 'ggg'])
    assert (art[t:2*t,t:2*t] == tile_edges.R.CODES[key]).all()

trees = json.loads((root/'tools/everlight_data/harvest_trees.json').read_text(encoding='utf-8'))
assert len({tuple(t[1:]) for t in trees}) == len(trees) == 44
assert table('TREES')[:len(trees)] == trees, 'Keep the existing save keys and order'
areas = table('AREAS')
for species,area,x,y in trees:
    floor = areas[area]['floor']
    assert floor[y][x] in '#W', (species, area, x, y)
    assert all(floor[v][u] in 'ek' for v in range(y-1, y+2)
               for u in range(x-1, x+2) if (u,v) != (x,y)), (species,area,x,y)

rows = areas['main']['floor']
chars = np.array([[ord(c) for c in row] for row in rows], dtype=np.int32)
kind = bake_floor.promenade_tiles(chars)
for x,y in bake_floor.FORECOURTS:
    x,y = int(x),int(y)
    assert np.all(kind[y-6:y+7,x-6:x+7] == 1), (x,y,'incomplete shop landing')
assert np.all(kind[chars == ord('p')] == 1), 'shop threshold'
for x,y,surface in [(108,74,4),(107,78,4),(121,112,5),(124,117,5),(115,95,1)]:
    assert kind[y,x] == surface, (x, y)
print('Whole tiles OK, 44 saved trees, 4 shop landings, fountain and both courts')
