"""The plot north-west of Everlight Falls. Rebuild with tools/dev/everlight/sec_spring.py."""

import json
from pathlib import Path

import everlight as E
import survey


def register(g, room):
    key = room.key
    g['AREA_PROPS'][key] = room.props
    g['AREA_ROOF_PROPS'][key] = []
    g['AREA_LIGHTS'][key] = []
    g['EXTRA_THINGS'].extend(room.things)
    g['LUNAR_EXTRA'][room.t.title] = key
    g['MAP_PARENT'][key] = ['west', 22, 26]
    room.t.zones.append([room.t.title, 0, 0, room.W - 1, room.H - 1])


def build(g):
    data = json.loads((Path(E.DATA) / 'spring_rooms.json').read_text(encoding='utf-8'))
    key = 'springfarm'
    rows = E.grid(key)
    width, height = len(rows[0]), len(rows)
    farm = survey.Room(g, key, 'Wellspring Farm', width, height)
    for y, row in enumerate(rows):
        assert len(row) == width
        farm.F[y][:] = [E.CHAR[c] for c in row]

    # The grassy orchard and the south clearing can be tilled or used
    # for equipment. Never let a build spot spill across a path.
    for x0, y0, x1, y1 in data['fields'] + data['meadows']:
        assert all(farm.F[y][x] == 'e' for y in range(y0, y1) for x in range(x0, x1))
        E.fill(farm, x0, y0, x1 - 1, y1 - 1, 'a')
    for x, y in data['trees']:
        assert all(farm.F[j][i] == 'e' for j in range(y - 1, y + 2) for i in range(x - 1, x + 2))
        farm.F[y][x] = '#'
        g['TREES'].append(['duskwood', key, x, y])
    # Only the steps at each door trigger travel. Leave the walk across
    # the front of each building free all the way to either side.
    E.fill(farm, 23, 18, 32, 22, '#')
    E.fill(farm, 25, 22, 27, 22, 'u')
    E.fill(farm, 26, 21, 26, 21, 'u')
    E.fill(farm, 61, 20, 68, 23, '#')
    E.fill(farm, 65, 23, 67, 23, 'u')
    farm.prop('shipping_bin', 21, 23, 'Shipping crate', 'ship', 'Ship to Bram')
    farm.prop('water_spigot', 33, 22, 'Spring pump', 'garden', 'Fill your can')
    farm.thing('spring_sign', 'Wellspring Farm', 'Read', 38, 61)
    register(g, farm)
    g['EXTRA_THINGS'].append(
        ['spring_gate', 'Wellspring gate', 'Repair', 'tidelight', [9 * 16, 4 * 16 + 8], 30]
    )
    E.link(g, 'tidelight', [(8, 0), (9, 0)], (9, 2), key, [(39, 69), (40, 69)], (40, 67))

    for room in data['rooms']:
        name, w, h, door = room['key'], room['W'], room['H'], room['door']
        interior = survey.Room(g, name, room['title'], w, h)
        grid = E.grid(name)
        assert len(grid) == h and all(len(row) == w for row in grid)
        for y, row in enumerate(grid):
            interior.F[y][:] = [{'#': '#', '.': 'f', 'u': 'u'}[c] for c in row]
        if name == 'el_farmhouse':
            for _, x, y in room['beds']:
                interior.prop('bed_cabin', x, y, 'Farm bed', 'bed', 'Sleep', door=True)
            interior.thing('farm_stove', 'Stone stove', 'Cook', 17, 3)
            interior.thing('wardrobe', 'Dressing mirror', 'Change', 15, 3)
            step, outside = (26, 21), (26, 23)
        else:
            assert name == 'el_farmshed'
            interior.thing('farm_chest', 'Wellspring storage', 'Open', 2.5, 5)
            interior.thing('craft', 'Workbench', 'Craft', 7, 4, 31)
            step, outside = (66, 23), (66, 24)
        register(g, interior)
        E.link(g, key, [step], outside, name, [(door, h - 1)], (door, h - 2))
