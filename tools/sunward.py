"""The Glare: the sunward dungeon on Tidelight's day side (Zachary, 9 Dec 2026; docs: echo-landing-sunward-dungeon).

West of the village, toward the sun that never sets: a run of 25 legs, each a map picked at random from its band's
pack, as in the caverns. The game (scripts/main.gd, "the Glare") scatters rocks, ore, crystal caches and creatures
over the open spots listed here (SUNWARD), and hides the way on under a rock.

    flats     legs 1-10   the Glass Flats: blinding salt-glass flats with islands and ridges of red sun-rock
    canyons   legs 11-20  the Sunscar Canyons: red sand between sun-rock walls, mesas, cinder vents
    anchor    legs 21-24  the Anchor: the Precursor halls under the point where the sun stands straight up
    leg 25    the heart: the Kindler, the Custodian that failed to keep the old Starborn alive (no fight)

Nine layouts (the shapes Zachary passed in tools/dev/mock_sunward.py, 9 Dec: "i think they all fine"), three per
band, each also mirrored left to right: 18 maps, plus the heart. No heat (Zachary: "lets not do heat battle and
time is already hard"). Drawn in the promenade style like the caverns: the sun-rock and the Anchor's walls are
faceted by tools/bake_floor.py; art by tools/dev/sunward_art.py."""
import math
import random

import survey
from caverns import fill_poly, reachable
from survey import Room, SIZES

W, H = 50, 36                                 # every leg, in tiles
WALK = 'mp'
SIZES.update({
    'sun_waystone': (1, 2, 1), 'glass_spire': (1, 2, 1), 'dead_tree_sun': (2, 3, 1), 'anchor_pillar': (1, 3, 1),
    'dead_lens': (2, 2, 1), 'kindler': (3, 4, 2),
})
MOLTEN = ('sp_water', ('ff9a2a', .72))         # molten glass and cinder vents: hot, glowing, no way across
BANDS = {
    'flats': dict(title='the Glass Flats', floor=('sun_glass', None), walls=('sunrock/roof', 'sunrock/wall'),
                  decor=[('glass_spire', 'Spire of sun-glass'), ('dead_tree_sun', 'Bleached tree'), ('glass_spire', 'Spire of sun-glass')]),
    'canyons': dict(title='the Sunscar Canyons', floor=('sun_sand', None), walls=('sunrock/roof', 'sunrock/wall'),
                    decor=[('dead_tree_sun', 'Bleached tree'), ('glass_spire', 'Spire of sun-glass')]),
    'anchor': dict(title='the Anchor', floor=('anchor_floor', None), walls=('anchor/roof', 'anchor/wall'),
                   decor=[('dead_lens', 'Dead lens')]),
}
LEGS = {'flats': (1, 10), 'canyons': (11, 20), 'anchor': (21, 24)}
LAST = 25


def octo(x0, y0, x1, y1, c=3):
    c = min(c, (x1 - x0) / 2, (y1 - y0) / 2)
    return [(x0 + c, y0), (x1 - c, y0), (x1, y0 + c), (x1, y1 - c), (x1 - c, y1), (x0 + c, y1), (x0, y1 - c), (x0, y0 + c)]


def ridge(x0, y0, length, width=3):
    """A ridge of sun-rock running down to the south-east at 45 degrees."""
    return [(x0, y0), (x0 + width, y0), (x0 + width + length, y0 + length), (x0 + length, y0 + length)]


# ---------------------------------------------------------------- the nine layouts (tiles; the way back is at `up`)
# Each: (name, band, shapes, up, pillars). shapes are ('floor' | 'solid' | 'hole', polygon), filled in order.
def layouts():
    L = []
    s = [('floor', octo(1, 1, 49, 35, 6))]
    for x, y, w, h in ((12, 6, 5, 4), (24, 12, 7, 5), (36, 5, 5, 4), (17, 22, 6, 5), (32, 24, 8, 5), (42, 16, 4, 5), (7, 27, 4, 3)):
        s.append(('solid', octo(x, y, x + w, y + h, 1.5)))
    L.append(('open flats', 'flats', s, (4, 18), []))
    s = [('floor', octo(1, 1, 49, 35, 4))]
    for x, y, n in ((8, 2, 12), (19, 4, 8), (22, 18, 11), (31, 3, 13), (8, 20, 9), (38, 20, 8)):
        s.append(('solid', ridge(x, y, n)))
    L.append(('ridges', 'flats', s, (4, 18), []))
    s = [('floor', octo(1, 1, 49, 35, 7)), ('hole', octo(16, 10, 34, 26, 5))]
    for b in ((4, 3, 9, 7), (40, 4, 46, 8), (5, 28, 10, 32), (39, 27, 45, 32), (24, 3, 28, 6)):
        s.append(('solid', octo(*b, 1.5)))
    L.append(('the pan', 'flats', s, (4, 18), []))
    s = [('floor', [(1, 14), (12, 14), (20, 6), (30, 6), (38, 14), (49, 14), (49, 23), (36, 23), (28, 15), (22, 15),
                    (14, 23), (1, 23)]),
         ('floor', octo(20, 13, 30, 30, 3)), ('floor', octo(39, 3, 47, 16, 2)), ('floor', octo(4, 20, 12, 33, 2))]
    L.append(('the gorge', 'canyons', s, (4, 18), []))
    s = [('floor', octo(1, 1, 49, 35, 5))]
    for b in ((7, 3, 19, 14), (24, 2, 34, 10), (37, 8, 47, 20), (9, 19, 22, 31), (27, 15, 35, 26), (38, 25, 46, 33)):
        s.append(('solid', octo(*b, 3)))
    L.append(('mesas', 'canyons', s, (4, 17), []))
    s = [('floor', octo(1, 1, 49, 35, 8)), ('solid', [(1, 12), (8, 12), (14, 6), (14, 1), (1, 1)]),
         ('solid', [(49, 24), (42, 24), (36, 30), (36, 35), (49, 35)]), ('solid', octo(22, 14, 28, 20, 2))]
    for x, y in ((12, 22), (18, 10), (33, 9), (39, 17), (20, 28), (30, 25), (8, 17), (44, 11)):
        s.append(('hole', octo(x, y, x + 2, y + 2, .5)))
    L.append(('the cinder bowl', 'canyons', s, (4, 19), []))
    s = [('floor', octo(8, 3, 42, 33, 9)), ('floor', octo(1, 14, 9, 22, 1)), ('floor', octo(41, 8, 49, 16, 1)),
         ('floor', octo(41, 21, 49, 29, 1)), ('floor', octo(20, 1, 30, 4, 1))]
    L.append(('the hall of lenses', 'anchor', s, (4, 18),
              [(24, 8), (33, 11), (36, 17), (33, 23), (24, 26), (15, 23), (12, 17), (15, 11)]))
    s = [('floor', octo(4, 2, 46, 34, 9)), ('solid', octo(10, 8, 40, 28, 7)), ('floor', octo(14, 12, 36, 24, 5)),
         ('solid', octo(19, 15, 31, 21, 3)), ('floor', octo(23, 7, 27, 13, .5)), ('floor', octo(23, 23, 27, 29, .5)),
         ('floor', octo(9, 16, 15, 20, .5)), ('floor', octo(35, 16, 41, 20, .5)), ('floor', octo(1, 15, 5, 21, 1))]
    L.append(('the conduit rings', 'anchor', s, (3, 18), []))
    rooms = [(2, 13, 11, 23), (14, 3, 25, 14), (14, 22, 25, 33), (28, 12, 38, 24), (40, 3, 49, 13), (40, 23, 49, 33)]
    s = [('floor', octo(*r, 2)) for r in rooms]
    s += [('floor', octo(10, 16, 19, 20, 0)), ('floor', octo(18, 13, 22, 23, 0)), ('floor', octo(21, 16, 29, 20, 0)),
          ('floor', octo(36, 9, 42, 14, 0)), ('floor', octo(36, 22, 42, 27, 0)), ('floor', octo(43, 12, 46, 24, 0))]
    L.append(('the galleries', 'anchor', s, (5, 18), [(19, 8), (19, 27), (33, 18), (44, 8), (44, 28)]))
    return L


def lay_out(room, shapes):
    F = room.F
    for y in range(H):
        for x in range(W):
            F[y][x] = '#'
    for kind, pts in shapes:
        ch = {'floor': 'm', 'solid': '#', 'hole': 'O'}[kind]
        fill_poly(F, pts, ch)
    for y in range(H):                     # the map's own edge is always rock
        F[y][0] = F[y][W - 1] = '#'
    for x in range(W):
        F[0][x] = F[H - 1][x] = '#'


def finish(g, room, band, up, decor_seed, pillars=(), decor_n=5):
    """The waystone back, pillars, decoration, the open spots for the game to fill, and registration."""
    import bake_floor
    b = BANDS[band]
    ux, uy = up
    room.prop('sun_waystone', ux, uy - 2, 'The waystone', 'cav_up', 'Go back')
    room.keep_clear(ux - 2, uy - 1, ux + 2, uy + 2)
    for px, py in pillars:
        if room.fits('anchor_pillar', px, py - 2):
            room.prop('anchor_pillar', px, py - 2, 'Crystal pillar', None)
    seen = reachable(room, (ux, uy))
    walk = [(x, y) for y in range(room.H) for x in range(room.W) if room.F[y][x] == 'm']
    assert len(seen & set(walk)) >= .95 * len(walk), ('leg cut in two', room.key, len(seen), len(walk))
    rnd = random.Random(decor_seed)
    cand = [p for p in sorted(seen) if room.F[p[1]][p[0]] == 'm' and math.hypot(p[0] - ux, p[1] - uy) > 5
            and all(0 <= p[1] + j < room.H and 0 <= p[0] + i < room.W and room.F[p[1] + j][p[0] + i] == 'm'
                    for i in (-2, -1, 0, 1, 2) for j in (-2, -1, 0, 1))]
    rnd.shuffle(cand)
    placed = []
    for x, y in cand:
        if len(placed) >= decor_n:
            break
        if any(math.hypot(x - a, y - c) < 8 for a, c in placed):
            continue
        name, title = b['decor'][len(placed) % len(b['decor'])]
        w, h, solid = SIZES[name]
        if room.fits(name, x, y - h + 1):
            room.prop(name, x, y - h + 1, title, None)
            placed.append((x, y))
    # Only the feet of a lens and a pillar are solid. If the tall parts
    # share a column, draw their centres on opposite sides of that column.
    # No change to the stone ring, seed, candidate list or saved encounters.
    for lens in room.props:
        if lens[0] != 'dead_lens':
            continue
        for post in room.props:
            if post[0] != 'anchor_pillar':
                continue
            dx, dy = post[1]-lens[1], post[2]-lens[2]
            if dx in (0,1) and -2 <= dy <= 1:
                side = 1 if dx else -1
                post.append([8*side, 0])
                lens.append([-12*side, 0])
                break
    seen = reachable(room, (ux, uy))
    spots = sorted(p for p in seen if room.F[p[1]][p[0]] == 'm' and math.hypot(p[0] - ux, p[1] - uy) > 3.5
                   and p not in room.clear
                   and room.F[p[1] + 1][p[0]] != '#')   # (not under a wall's top: Z, 11 Dec, main.gd _open_spots)
    assert len(spots) >= 80, ('too few open spots', room.key, len(spots))
    bake_floor.AREA_FLOORS[room.key] = {'m': b['floor'], 'p': (3, ('5a4030', .3)), 'O': MOLTEN}
    bake_floor.SECTOR_WALLS[room.key] = b['walls']
    for k in ('AREA_PROPS', 'AREA_ROOF_PROPS', 'AREA_LIGHTS'):
        g.setdefault(k, {})[room.key] = room.props if k == 'AREA_PROPS' else []
    g.setdefault('EXTRA_THINGS', []).extend(room.things)
    g.setdefault('LUNAR_EXTRA', {})[room.t.title] = room.key
    g['MAP_PARENT'][room.key] = ['west', 22, 26]          # on the station map: Gate 2, where the shuttle leaves
    for x, y, dx in bake_floor.wall_stubs(room.F):         # one-tile wall ends opened up, as in the caverns
        room.F[y][x] = room.F[y][x + dx]
    keep = sorted(random.Random(decor_seed + 1).sample(spots, min(300, len(spots))))
    return {'up': [ux, uy], 'spots': [list(p) for p in keep], 'band': band}


def build(g):
    survey.WALKABLE = WALK
    maps, bands = {}, {k: [] for k in BANDS}
    for n, (name, band, shapes0, up0, pillars0) in enumerate(layouts(), 1):
        for mirror in (False, True):
            if mirror:
                shapes = [(k, [(W - x, y) for x, y in pts][::-1]) for k, pts in shapes0]
                up = (W - 1 - up0[0], up0[1])
                pillars = [(W - 1 - x, y) for x, y in pillars0]
            else:
                shapes, up, pillars = shapes0, up0, pillars0
            key = 'sun_%d%s' % (n, '_m' if mirror else '')
            room = Room(g, key, 'The Glare: %s%s' % (name, ' (mirrored)' if mirror else ''), W, H)
            lay_out(room, shapes)
            assert room.F[up[1]][up[0]] == 'm' and room.F[up[1] - 2][up[0]] == 'm', ('waystone spot not open', key, up)
            room.t.zones.append(['The Glare: ' + BANDS[band]['title'], 1, 1, W - 2, H - 2])
            holes = [pts for k, pts in shapes if k == 'hole']
            if holes:
                g.setdefault('FLOOR_EXTRAS', {})[key] = {'holes': [[list(p) for p in h] for h in holes]}
            maps[key] = finish(g, room, band, up, n * 11 + len(band), pillars)
            bands[band].append(key)
    # ================================================================== leg 25: the heart, where the Kindler is
    room = Room(g, 'sun_heart', 'The Glare: the heart of the Anchor', W, H)
    lay_out(room, [('floor', octo(12, 3, 38, 33, 8)), ('floor', octo(21, 30, 29, 35, 1))])
    ux, uy = 25, 31
    kx, ky = 24, 6                                            # the Kindler, in the north of the hall
    room.prop('kindler', kx, ky, 'The Kindler', 'kindler', 'Listen')
    for px, py in ((17, 12), (33, 12), (15, 20), (35, 20), (18, 27), (32, 27)):
        room.prop('dead_lens', px, py - 1, 'Dead lens', None)
    room.t.zones.append(['The heart of the Anchor', 1, 1, W - 2, H - 2])
    maps['sun_heart'] = finish(g, room, 'anchor', (ux, uy), 251, decor_n=0)
    g['SUNWARD'] = {'maps': maps, 'bands': bands, 'legs': LEGS, 'last': LAST, 'heart': 'sun_heart',
                    'kindler': [kx + 1, ky + 3], 'gate': g['SUNWARD_GATE'], 'gate_area': g.get('SUNWARD_GATE_AREA', 'tidelight')}
