"""Copies the Everlight Falls art made by this folder's generator into the game (29 Nov 2026).

    cd tools/dev/everlight
    python3 sec_village_b.py
    python3 sec_sunward.py
    python3 sec_upperlake.py
    python3 sec_timber.py
    python3 sec_nightfall.py
    python3 sec_nightdeep.py
    python3 sec_warden.py
    python3 interiors.py
    python3 orchard_gate.py
    python3 sec_spring.py
    cd ../../..
    python3 tools/dev/everlight/install.py

The generator paints each sector from its terrain plan at 24 art pixels a tile, the same scale as every
baked floor. install.py writes, for each area key:
    art/lunar/floor_<key>.png       the painted map (ground, water, cliffs, trees, houses)
    art/lunar/walls_<key>.png       empty: these maps have no station walls, but the file must exist or the game draws them
    art/lunar/walls_<key>_top.png   tree tops and roofs, drawn in front of characters so you can walk behind them
    art/lunar/watermask_<key>.png  river animation, only for outdoor maps with water
and copies the tile grids and the house placements to tools/everlight_data/, which tools/everlight.py reads.
These areas are not in bake_floor.AREA_FLOORS, so tools/build.py never rebakes them.
"""
import json, os
from pathlib import Path
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, '..', '..', '..'))
OUT = os.path.join(HERE, 'out')
LUNAR = os.path.join(ROOT, 'art', 'lunar')
DATA = os.path.join(ROOT, 'tools', 'everlight_data')
AREAS = {'tidelight': 'everlight_falls', 'upperlake': 'upper_lake', 'timber': 'timber_reach', 'nightfall': 'nightfall_forest',
         'warden': 'warden_hollow', 'nightfall2': 'nightfall_ravines', 'nightfall3': 'nightfall_seams',
         'nightfall4': 'nightfall_approach', 'sunward': 'sunward_road', 'springfarm': 'springfarm'}

def install_data(source, dest):
    # Keep the maps identical on Windows and Unix.
    with open(dest, 'w', encoding='utf-8', newline='\n') as f:
        f.write(Path(source).read_text(encoding='utf-8'))


os.makedirs(DATA, exist_ok=True)
for key, name in AREAS.items():
    if not os.path.exists(os.path.join(OUT, name + '.png')):       # not painted this time: leave the game's copy
        print('skipped', key)
        continue
    floor = Image.open(os.path.join(OUT, name + '.png')).convert('RGBA')
    tiles = os.path.join(OUT, name + '_tiles.txt')
    terrain = Path(tiles).read_text(encoding='utf-8')
    if 'w' in terrain or '~' in terrain:
        with Image.open(os.path.join(OUT, name + '_water.png')) as mask:
            if mask.size != floor.size:
                raise ValueError(f'{name} water mask size {mask.size} does not match floor {floor.size}')
            mask.save(os.path.join(LUNAR, 'watermask_%s.png' % key), optimize=True)
    floor.save(os.path.join(LUNAR, 'floor_%s.png' % key), optimize=True)
    if key == 'springfarm':
        for soil_sheet in ('spring_soil.png', 'spring_soil_wet.png', 'dome_soil.png', 'dome_soil_wet.png'):
            Image.open(os.path.join(OUT, soil_sheet)).save(os.path.join(LUNAR, soil_sheet), optimize=True)
    Image.new('RGBA', floor.size, (0, 0, 0, 0)).save(os.path.join(LUNAR, 'walls_%s.png' % key), optimize=True)
    top = os.path.join(OUT, name + '_top.png')
    (Image.open(top) if os.path.exists(top) else Image.new('RGBA', floor.size, (0, 0, 0, 0))).save(os.path.join(LUNAR, 'walls_%s_top.png' % key), optimize=True)
    install_data(tiles, os.path.join(DATA, key + '_tiles.txt'))
    print('installed', key, floor.size)
    if key in ('tidelight','sunward'):
        for suffix in (('_placed.json', '_solid.json') if key == 'tidelight' else ('_solid.json',)):
            install_data(os.path.join(OUT, name + suffix), os.path.join(DATA, key + suffix))

# The houses' insides (interiors.py): art/lunar/floor_el_<owner>.png and its walls, their tile grids and int_rooms.json.
for source, dest in [('int_rooms.json', 'rooms.json'), ('spring_rooms.json', 'spring_rooms.json')]:
    rooms_json = os.path.join(OUT, source)
    if not os.path.exists(rooms_json):
        continue
    for room in json.loads(Path(rooms_json).read_text(encoding='utf-8'))['rooms']:
        key = room['key']
        floor = Image.open(os.path.join(OUT, 'int_%s.png' % key)).convert('RGBA')
        floor.save(os.path.join(LUNAR, 'floor_%s.png' % key), optimize=True)
        Image.new('RGBA', floor.size, (0, 0, 0, 0)).save(os.path.join(LUNAR, 'walls_%s.png' % key), optimize=True)
        Image.open(os.path.join(OUT, 'int_%s_top.png' % key)).save(os.path.join(LUNAR, 'walls_%s_top.png' % key), optimize=True)
        install_data(os.path.join(OUT, 'int_%s_tiles.txt' % key), os.path.join(DATA, key + '_tiles.txt'))
        print('installed', key, floor.size)
    install_data(rooms_json, os.path.join(DATA, dest))
