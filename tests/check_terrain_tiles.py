"""Check whole-cell artwork against saved landmarks and shop landings."""
import ast
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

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
    grid = tile_edges.paint(terrain, blended=True)
    tile = grid[t:2*t, t:2*t]
    middle = tile_edges.R.CODES[key]
    assert (tile[:, t//2] == middle).all() and (tile[t//2, :] == middle).all(), key
    assert tile[18, 12] == middle
    if key == 'p':
        assert np.all(tile[0,5:19] == middle) and np.all(tile[5:19,0] == middle)
    if key != 'g':
        assert tile[0,0] == 1 and tile[-1,-1] == 1, key
for key in 'b=~':
    art = tile_edges.paint(['ggg', 'g'+key+'g', 'ggg'], blended=True)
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

# There are four variations of every neighbour pattern for the outdoor
# soil and the dome. No holes at internal seams, even in a mixed row.
for field in ('spring', 'dome'):
    for wet in ('', '_wet'):
        path = root / 'art/lunar' / f'{field}_soil{wet}.png'
        atlas = np.asarray(Image.open(path).convert('RGBA'))
        assert atlas.shape == (384, 96, 4), path
        for i in range(64):
            u, v = i%4*t, i//4*t
            tile = atlas[v:v+t, u:u+t, 3]
            assert tile[12, 12] == 255, (path, i)
            # The broken edges can have a fully bare outside pixel.
            for j, side in enumerate((tile[:4], tile[:, :-5:-1].T, tile[:-5:-1], tile[:, :4].T)):
                if i & (1<<j):
                    assert np.all(side[0, 10:14] == 255), (path, i, j)
                else:
                    assert side[0].min() < 200 and np.any((side < 255) & (side > 0)), (path, i, j)
            # A straight join must match in colour and coverage, including
            # the two exposed ends of each bank, for every variant pairing.
            rgba = atlas[v:v+t, u:u+t]
            for variant in range(4):
                for toward, back in ((2, 8), (4, 1)):
                    if not i & toward:
                        continue
                    other = (i % 16 ^ toward) | back
                    x, y = other % 4 * t, (other // 4 + 4 * variant) * t
                    peer = atlas[y:y+t, x:x+t]
                    a, b = (rgba[:, -1], peer[:, 0]) if toward == 2 else (rgba[-1], peer[0])
                    assert np.array_equal(a, b), (path, i, variant, toward)
            if i%16 == 0:
                assert tile[0, 0] == tile[-1, -1] == 0, "square corner on single tile"
print('Wellspring and Agri, all 256 sets of soil joins and transitions OK')

# The terrain installer must retain the farm's map key when it also installs
# the four soil sheets. Otherwise players walk over roofs and tree crowns.
with Image.open(root / 'art/lunar/walls_springfarm_top.png') as overlay:
    alpha = overlay.getchannel('A')
    for x, y in [(26, 16), (66, 19), (45, 6)]:
        assert alpha.crop((x*t, y*t, (x+1)*t, (y+1)*t)).getbbox(), (x,y,'missing cover')
    assert not alpha.crop((36*t, 26*t, 38*t, 28*t)).getbbox(), 'road under cover'
print('Wellspring roofs and spring canopy OK')
