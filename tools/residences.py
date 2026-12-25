"""The homes off the Community Concourse, rebuilt in the promenade style (Zachary, 20 Nov).

The outside stays as it is: the same six doors on the promenade, the same signs (only "Empty flats" becomes
"Residences C", because it is no longer empty). Inside, each home is its own map and bigger than its door
suggests. Every home has:
  - a room for each person (couples share one), along the top, and in the bigger homes along the bottom
    too, either side of the entrance hall. Bedroom doors lock until you have BEDROOM_HEARTS hearts with the
    owner (scripts/main.gd);
  - one open room in the middle: the kitchen, the dining table and the family area;
  - a washroom.
Who lives where:
  aptB    Residences B           Bram, two guest rooms and Bram's stock room (Freya, Job and Zaas moved to
                                 the East Complex, 20 Nov)
  aptA    Residences A           Jasper, Evarra
  aptDoc  Family residences      Maren and Owen, Pip, Owen's study, Maren's home clinic
  aptSec  Security residences    Garrick and Saffi, Kit
  aptMoog Moogli residences      Tobbin and Merrow, Nub
  aptEmpty Residences C          a hall with three flats off it, each its own map: flatQuill, flatIxali,
                                 flatTarBesh (Tar'Besh's has a little Zaa'sh shrine)
  aptPlayer Your apartment       yours (23 Nov): its front door is on the agri complex's front porch, not here
                                 (player_home, below)
Each room is decorated for whoever sleeps in it, and each resident's night stop is beside their own bed
(HOME_SPOTS, used by SCHEDULES_RAW in tools/build.py).
Drawn in the promenade style; floors and walls baked by tools/bake_floor.py."""
import os
import survey
import engineering, spaceport, east     # their prop sizes
from survey import Room, SIZES
from spaceport import fill

WALKABLE = '.shafkoteuj'
SIZES.update({'textiles': (3, 2, 1), 'clothes': (3, 2, 1), 'medical': (2, 3, 1), 'hologame': (2, 2, 1),
              'chess': (2, 2, 1), 'play_piece': (3, 2, 1), 'mailbox': (1, 2, 1), 'bench_s': (2, 2, 1)})

SIZES['family_bookshelf'] = SIZES['books']

DECK = ('home/deck', None)
KITCHEN = ('home/kitchen', None)
BATH = ('home/bath', None)
CARPET = 'home/carpet'
NAVY = 'home/navy'
SLATE = 'home/slate'
MINERAL = 'home/dining'


def free_spot(room, fx, fy, taken, doors):
    """The free floor tile nearest (fx, fy) for someone to stand on: not under a prop, not in a doorway."""
    best = None
    for y in range(int(fy) - 4, int(fy) + 5):
        for x in range(int(fx) - 4, int(fx) + 5):
            if room.free(x, y, door=True) and (x, y) not in taken and (x, y) not in doors:
                d = (x + .5 - fx) ** 2 + (y + .5 - fy) ** 2
                if best is None or d < best[0]: best = (d, x, y)
    assert best, ('nowhere to stand', room.key, fx, fy)
    taken.add(best[1:])
    return best[1], best[2]


class Home:
    """One home's map. Top rooms: y 3..10, their doors in the wall at y 11. The open room: y 12..21 (with
    bottom rooms) or 12..23. Bottom rooms: y 23..30, doors in the wall at y 22, either side of the entrance
    hall. The front door is in the bottom wall at door_x."""
    def __init__(self, g, key, title, W, bottom, door_x, floors):
        H = 34 if bottom else 27
        self.g, self.key, self.title, self.W, self.H, self.bottom = g, key, title, W, H, bottom
        self.r = Room(g, key, title, W, H)
        self.F = self.r.F
        fill(self.F, 1, 1, W - 2, H - 2, '#')
        self.y1 = 21 if bottom else 23
        self.door = (door_x, H - 3)
        self.floors = dict(floors, o=DECK, k=KITCHEN, t=BATH)
        self.zones, self.inner, self.spots, self.taken, self.doors = [], [], {}, set(), set()
        self.notes = []
        self.carve(3, 12, W - 4, self.y1, 'o')
        if bottom:
            self.carve(door_x - 2, 22, door_x + 2, 30, 'o')
            self.zones.append(['Entrance hall', door_x - 2, 22, door_x + 2, 30])
        self.F[H - 3][door_x] = 'o'
        self.r.keep_clear(door_x - 1, (20 if bottom else self.y1 - 2), door_x + 1, H - 3)

    def carve(self, x0, y0, x1, y1, ch):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.F[y][x] = ch

    def room(self, label, x0, x1, row, ch, door_x, owner='', what='bedroom'):
        """A room along the top or bottom, with a sliding door into the open room."""
        y0, y1, wall = (3, 10, 11) if row == 'top' else (23, 30, 22)
        self.rect_room(label, x0, y0, x1, y1, ch, (door_x, wall), owner, what)

    def rect_room(self, label, x0, y0, x1, y1, ch, door, owner='', what='bedroom', door_ch='o'):
        """Any rectangular room, with a sliding door in a wall running east-west at door (x, y)."""
        self.carve(x0, y0, x1, y1, ch)
        dx, dy = door
        self.F[dy][dx] = door_ch
        self.doors.add((dx, dy))
        self.inner.append([self.key, dx, dy, 1, 1, 'S', owner, what])
        self.r.keep_clear(dx, dy - 2, dx, dy + 2)
        self.zones.append([label, x0, y0, x1, y1])

    def open_plan(self, kitchen_x1, kitchen_y1, dining, family):
        """Names the parts of the open room: the kitchen in the top-left corner (floored in tile), the dining
        table and the family area."""
        self.carve(3, 12, kitchen_x1, kitchen_y1, 'k')
        self.zones.append(['Kitchen', 3, 12, kitchen_x1, kitchen_y1])
        self.zones.append(['Dining area'] + list(dining))
        self.zones.append(['Family area'] + list(family))

    def put(self, name, fx, fy, title, kind=None, hint='Look'):
        if kind in ('inspect',): hint = 'Inspect'
        if kind == 'seat': hint = 'Sit'
        at = self.r.near(name, fx, fy, title, kind, hint)
        if at is None: self.notes.append((name, title))
        return at

    def bed(self, name, fx, fy, title, sleepers):
        """A bed, and a place beside it for each sleeper's night stop."""
        at = self.put(name, fx, fy, title, 'look')
        assert at, ('no room for a bed', self.key, title)
        w, h, _ = SIZES[name]
        x, y = at
        sides = [(x + w + .5, y + h - .5), (x + w / 2, y + h + .5), (x - .5, y + h - .5)]
        for who, (sx, sy) in zip(sleepers, sides):
            self.spots[who] = (self.key,) + free_spot(self.r, sx, sy, self.taken, self.doors)
        return at

    def spot(self, label, fx, fy):
        """A daytime stop at home (HOME_SPOTS[label]): Saffi sweeping, Kit playing in his room."""
        self.spots[label] = (self.key,) + free_spot(self.r, fx, fy, self.taken, self.doors)

    def finish(self, hall=None, hall_door=None, outside=None):
        """hall: for a flat, the hall map it opens off and the door there (a door each way, like the East
        Complex homes). outside: (map key, door tile) for a home whose front door is in a wall of another
        map, entered from the south (your apartment, off the agri complex's front porch). Otherwise the home
        opens straight onto the promenade."""
        g, r = self.g, self.r
        r.t.zones += self.zones
        if outside is not None:
            from survey import door_pair
            key, at = outside
            there = g['A'][key]
            door_pair(g.setdefault('RES_ENTRANCES', []), {key: there.warps, self.key: r.t.warps},
                      key, at, 'S', self.key, self.door, 'N', self.title, there.title)
            g['MAP_PARENT'][self.key] = [key, at[0], at[1] + 1]
        elif hall is None:
            # the way out: concourse.rebuild points it at the promenade door; the promenade door lands you here
            r.t.warps.append([self.door[0], self.door[1], 'main', 0, 0])
            bx, by, ch, _, _ = g['DOORS'][self.key]
            old = g['m']
            old.warps = [w for w in old.warps if w[2] != self.key]
            old.warp(ch, [(bx, by)], self.key, self.door[0], self.door[1] - 1)
        else:
            from survey import door_pair
            door_pair(g.setdefault('RES_ENTRANCES', []), {hall.key: hall.r.t.warps, self.key: r.t.warps},
                      hall.key, hall_door, 'S', self.key, self.door, 'N', self.title, hall.title)
            g['MAP_PARENT'][self.key] = [hall.key, hall_door[0], hall_door[1] + 1]
        g.setdefault('INNER_DOORS', []).extend(self.inner)
        import bake_floor
        bake_floor.AREA_FLOORS[self.key] = self.floors
        flush_kitchen(self.F, r.props)
        g.setdefault('AREA_PROPS', {})[self.key] = r.props
        g.setdefault('AREA_ROOF_PROPS', {})[self.key] = []
        g.setdefault('AREA_LIGHTS', {})[self.key] = []
        g.setdefault('EXTRA_THINGS', []).extend(r.things)
        g.setdefault('LUNAR_EXTRA', {})[self.title] = self.key
        g.setdefault('HOME_SPOTS', {}).update(self.spots)
        self.check()
        for name, title in self.notes:
            print('note: no room in %s for %s (%s)' % (self.key, name, title))

    def check(self):
        """Everyone can get from the front door to every room, bed-side spot and seat."""
        r = self.r
        start = (self.door[0], self.door[1] - 1)
        seen, todo = {start}, [start]
        while todo:
            x, y = todo.pop()
            for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if (nx, ny) not in seen and r.F[ny][nx] in WALKABLE and r.obj[ny][nx] == ' ':
                    seen.add((nx, ny)); todo.append((nx, ny))
        for (_, x, y) in self.spots.values():
            assert (x, y) in seen, ('night stop cut off', self.key, x, y)
        for d in self.doors:
            assert d in seen, ('door cut off', self.key, d)


class Hall(Home):
    """A shared entrance hall behind a promenade door, with a door in its north wall to each flat. Each flat
    is a map of its own (Zachary, 20 Nov: all homes are their own map). Hall: y 5..8; front door at y 9."""
    def __init__(self, g, key, title, W, door_x):
        H = 12
        self.g, self.key, self.title, self.W, self.H, self.bottom = g, key, title, W, H, False
        self.r = Room(g, key, title, W, H)
        self.F = self.r.F
        fill(self.F, 1, 1, W - 2, H - 2, '#')
        self.door = (door_x, H - 3)
        self.floors = {'o': DECK}
        self.zones, self.inner, self.spots, self.taken, self.doors, self.notes = [['Hall', 3, 5, W - 4, 8]], [], {}, set(), set(), []
        self.carve(3, 5, W - 4, 8, 'o')
        self.F[H - 3][door_x] = 'o'
        self.r.keep_clear(door_x - 1, 7, door_x + 1, H - 3)

    def flat_door(self, x):
        """A door in the hall's north wall, to a flat."""
        self.F[4][x] = 'o'
        self.doors.add((x, 4))
        self.r.keep_clear(x, 5, x, 6)
        return (x, 4)


def build(g):
    saved = survey.WALKABLE
    survey.WALKABLE = WALKABLE

    # ============================================================ Residences B: Bram, Freya, Job, Zaas
    hm = Home(g, 'aptB', 'Residences B', 33, True, 16, {
        'h': (CARPET, ('7a6a3a', .25)), 'j': (NAVY, None), 's': (SLATE, None), 'a': (NAVY, ('2a8a90', .35))})
    hm.room("Bram's room", 3, 11, 'top', 'h', 9, 'Bram')
    hm.room('Spare room', 13, 21, 'top', 'j', 19, '', 'spare room')
    hm.room('Washroom', 23, 29, 'top', 't', 26, '', 'washroom')
    hm.room("Bram's stock room", 3, 12, 'bottom', 's', 8, 'Bram', 'stock room')
    hm.room('Guest room', 20, 29, 'bottom', 'a', 24, '', 'guest room')
    hm.open_plan(14, 16, (3, 17, 14, 21), (16, 12, 29, 21))
    hm.bed('bed', 4, 5.5, "Bram's bed", ['Bram'])
    hm.put('wardrobe', 7, 4.5, 'Wardrobe'); hm.put('books', 11, 4.5, "Bram's ledgers", 'look')
    hm.put('footlocker', 4, 8.5, "Bram's strongbox", 'look'); hm.put('cargo', 7, 8.5, 'Salvage crate', 'look')
    hm.put('bed', 14, 5.5, 'Spare bed', 'look'); hm.put('wardrobe', 18, 4.5, 'Empty wardrobe')
    hm.put('plants', 17.5, 8.5, 'Plant')
    # One bay on either side of the storeroom's sliding door.
    for fx in (4.5, 11.5): hm.put('storage_shelf', fx, 25.5, "Bram's stock shelves", 'look')
    hm.put('cargo', 4.5, 29.5, 'Salvage crate', 'look'); hm.put('barrel_stack', 8, 29.5, 'Barrels of who-knows-what', 'look')
    hm.put('cargo', 11.5, 29.5, 'Salvage crate', 'look')
    # Eshu sleeps in the guest room for now (Claude placeholder, 21 Nov) until his home is decided
    hm.bed('bed', 29, 25.5, 'Guest bed', ['Eshu']); hm.put('wardrobe', 28.5, 29.5, 'Empty wardrobe')
    hm.put('plants', 22, 29.5, 'Plant'); hm.put('armchair', 21.5, 25.5, 'Armchair', 'seat')
    hm.put('shower', 24, 5.5, 'Shower'); hm.put('toilet', 27.5, 3.5, 'Toilet'); hm.put('bath_sink', 29.5, 3.5, 'Washbasin')
    hm.put('laundry_basket', 29.5, 8.5, 'Laundry basket')
    hm.put('kitchenette', 5, 14.5, 'Kitchenette', 'inspect'); hm.put('fridge', 8, 14.5, 'Fridge')
    hm.put('kitchen_stove', 12, 14.5, 'Stove'); hm.put('table', 11.5, 18.5, 'Dining table', 'seat')
    hm.put('fireplace', 22.5, 14.5, 'Electric hearth', 'inspect'); hm.put('sofa', 22.5, 17.5, 'Sofa', 'seat')
    hm.put('cafe_table', 22, 19.5, 'Coffee table'); hm.put('armchair', 26, 18.5, 'Armchair', 'seat')
    hm.put('books', 29, 13.5, 'Bookshelf'); hm.put('tree_tub', 29.5, 20.5, 'Potted tree')
    hm.put('tree_tub', 14.5, 29.5, 'Potted tree'); hm.put('tree_tub', 18.5, 29.5, 'Potted tree')
    hm.finish()

    # ============================================================ Residences A: Jasper, Evarra
    hm = Home(g, 'aptA', 'Residences A', 33, False, 16, {
        'h': (CARPET, None), 'j': (SLATE, ('5a8a4a', .35))})
    hm.room("Jasper's room", 3, 11, 'top', 'h', 9, 'Jasper')
    hm.room("Evarra's room", 13, 21, 'top', 'j', 19, 'Evarra')
    hm.room('Washroom', 23, 29, 'top', 't', 26, '', 'washroom')
    hm.open_plan(15, 17, (3, 18, 15, 23), (17, 12, 29, 23))
    hm.bed('bed', 4, 5.5, "Jasper's bed", ['Jasper'])
    hm.put('wardrobe', 7, 4.5, 'Wardrobe'); hm.put('paris_pictures', 10.5, 4.5, "Jasper's pictures of Paris", 'look')
    hm.put('books', 4, 8.5, "Jasper's cookbooks", 'look'); hm.put('armchair', 7, 8.5, 'Armchair', 'seat')
    hm.bed('bed', 14, 5.5, "Evarra's bed", ['Evarra'])
    hm.put('flowers', 18, 4.5, "Evarra's flower box", 'look'); hm.put('potted_plant', 21.5, 4.5, 'Fern')
    hm.put('wardrobe', 14, 8.5, 'Wardrobe'); hm.put('plants', 17.5, 8.5, 'Drying herbs', 'look')
    hm.put('shower', 24, 5.5, 'Shower'); hm.put('toilet', 27.5, 3.5, 'Toilet'); hm.put('bath_sink', 29.5, 3.5, 'Washbasin')
    hm.put('kitchenette', 5, 14.5, 'Kitchenette', 'inspect'); hm.put('fridge', 8, 14.5, 'Fridge')
    hm.put('kitchen_stove', 12, 14.5, "Jasper's range", 'look'); hm.put('seed_rack', 15, 13.5, 'Spice rack', 'look')
    hm.put('table', 5.5, 17.5, 'Breakfast table', 'seat')
    hm.put('table', 11.5, 20.5, 'Dining table', 'seat')
    hm.put('wall_screen', 23, 13.5, 'Family screen', 'look'); hm.put('cafe_table', 23, 16.5, 'Coffee table')
    hm.put('sofa', 23.5, 19.5, 'Sofa', 'seat'); hm.put('armchair', 27.5, 17.5, 'Armchair', 'seat')
    hm.put('books', 29, 13.5, 'Bookshelf'); hm.put('planter_long', 28, 22.5, "Evarra's herb bed", 'look')
    hm.put('tree_tub', 20.5, 22.5, 'Potted tree')
    hm.finish()

    # ============================================================ Family residences: Maren and Owen, Pip
    hm = Home(g, 'aptDoc', 'Family residences', 35, True, 17, {
        'h': (CARPET, None), 'j': (NAVY, ('d0a040', .25)), 's': (SLATE, ('8a6a4a', .2)), 'f': (MINERAL, None)})
    hm.room("Maren and Owen's room", 3, 13, 'top', 'h', 11, 'Maren|Owen')
    hm.room("Pip's room", 15, 23, 'top', 'j', 21, 'Pip')
    hm.room('Washroom', 25, 31, 'top', 't', 28, '', 'washroom')
    hm.room("Owen's study", 3, 13, 'bottom', 's', 9, 'Owen', 'study')
    hm.room("Maren's home clinic", 21, 31, 'bottom', 'f', 25, '', 'clinic')
    hm.open_plan(10, 16, (3, 17, 12, 21), (14, 12, 31, 21))
    hm.bed('bed_double', 4.5, 5.5, "Maren and Owen's bed", ['Maren', 'Owen'])
    hm.put('wardrobe', 8, 4.5, 'Wardrobe'); hm.put('wardrobe', 10, 4.5, "Maren's wardrobe")
    hm.put('books', 13, 4.5, "Owen's bedside books", 'look'); hm.put('armchair', 4, 8.5, 'Armchair', 'seat')
    hm.put('plants', 8, 8.5, 'Plant')
    hm.bed('bed', 16, 5.5, "Pip's bed", ['Pip'])
    hm.put('star_chart', 19, 5.5, "Pip's map of the station", 'look'); hm.put('books', 23, 4.5, "Pip's schoolbooks", 'look')
    hm.put('footlocker', 16, 8.5, "Pip's toy chest", 'look'); hm.put('play_piece', 19.5, 8.5, "Pip's play set", 'look')
    hm.put('curator_desk', 5.5, 24.5, "Owen's desk", 'look'); hm.put('books', 13, 24.5, "Owen's codex collection", 'look')
    hm.put('case_relic', 13, 28.5, 'Codex under glass', 'look'); hm.put('armchair', 5, 28.5, 'Reading chair', 'seat')
    hm.put('books', 8, 29.5, 'Library overflow', 'look'); hm.put('tree_tub', 3.5, 29.5, 'Potted tree')
    hm.put('bed', 22, 25.5, 'Spare cot', 'look'); hm.put('terminal', 27.5, 24.5, "Maren's medical terminal", 'look')
    hm.put('medical', 31, 25.5, "Maren's medicine cabinet", 'look'); hm.put('armchair', 29, 29.5, 'Armchair', 'seat')
    hm.put('plants', 23, 29.5, 'Plant')
    hm.put('shower', 26, 5.5, 'Shower'); hm.put('toilet', 29.5, 3.5, 'Toilet'); hm.put('bath_sink', 31.5, 3.5, 'Washbasin')
    hm.put('laundry_basket', 31.5, 8.5, 'Laundry basket')
    hm.put('kitchenette', 5, 14.5, 'Kitchenette', 'inspect'); hm.put('fridge', 8, 14.5, 'Fridge')
    hm.put('table', 7.5, 18.5, 'Family table', 'seat')
    hm.put('hologame', 16, 13.5, "Pip's holo-game", 'look')
    hm.put('fireplace', 24.5, 14.5, 'Electric hearth', 'inspect'); hm.put('cafe_table', 24, 16.5, 'Coffee table')
    hm.put('sofa', 24.5, 18.5, 'Sofa', 'seat'); hm.put('armchair', 28.5, 17.5, 'Armchair', 'seat')
    hm.put('armchair', 20, 17.5, 'Armchair', 'seat'); hm.put('family_bookshelf', 31, 13.5, 'Family bookshelf', 'look')
    hm.put('tree_tub', 13.5, 20.5, 'Potted tree')
    hm.finish()

    # ============================================================ Security residences: Garrick and Saffi, Kit
    hm = Home(g, 'aptSec', 'Security residences', 35, False, 17, {
        'h': (CARPET, ('6a2a2a', .2)), 'j': (NAVY, ('c87a3a', .3))})
    hm.room("Garrick and Saffi's room", 3, 13, 'top', 'h', 11, 'Garrick|Saffi')
    hm.room("Kit's room", 15, 23, 'top', 'j', 21, 'Kit')
    hm.room('Washroom', 25, 31, 'top', 't', 28, '', 'washroom')
    hm.open_plan(10, 16, (3, 17, 14, 23), (16, 12, 31, 23))
    hm.bed('bed_double', 4.5, 5.5, "Garrick and Saffi's bed", ['Garrick', 'Saffi'])
    hm.put('locker', 8, 5.5, "Garrick's uniform locker", 'look'); hm.put('wardrobe', 10, 5.5, 'Wardrobe')
    hm.put('plants', 12.5, 4.5, "Saffi's plants", 'look'); hm.put('armchair', 4, 8.5, 'Armchair', 'seat')
    hm.bed('bed', 16, 5.5, "Kit's bed", ['Kit'])
    hm.put('telescope', 19, 5.5, "Kit's telescope", 'look'); hm.put('star_chart', 23, 5.5, "Kit's sky chart", 'look')
    hm.put('footlocker', 16, 8.5, "Kit's toy chest", 'look'); hm.put('play_piece', 19.5, 8.5, "Kit's toys", 'look')
    hm.put('shower', 26, 5.5, 'Shower'); hm.put('toilet', 29.5, 3.5, 'Toilet'); hm.put('bath_sink', 31.5, 3.5, 'Washbasin')
    hm.put('kitchenette', 5, 14.5, 'Kitchenette', 'inspect'); hm.put('fridge', 8, 14.5, 'Fridge')
    for fx in (7.5, 11.5):
        hm.put('table', fx, 19.5, "Saffi's potluck table", 'seat')
    hm.put('hologame', 15, 13.5, "Kit's holo-game", 'look')
    hm.put('wall_screen', 24, 13.5, 'Family screen', 'look'); hm.put('cafe_table', 24, 16.5, 'Coffee table')
    hm.put('sofa', 24.5, 19.5, 'Sofa', 'seat'); hm.put('armchair', 28.5, 17.5, 'Armchair', 'seat')
    hm.put('books', 31, 13.5, 'Bookshelf'); hm.put('punching_bag', 30.5, 22.5, "Garrick's training bag", 'look')
    hm.put('tree_tub', 20.5, 22.5, 'Potted tree')
    hm.spot('Saffi sweeping', 19.5, 17.5); hm.spot('Kit playing', 19.5, 6.5)
    hm.finish()

    # ============================================================ Moogli residences: Tobbin and Merrow, Nub
    hm = Home(g, 'aptMoog', 'Moogli residences', 35, False, 17, {
        'h': (CARPET, ('4a7a3a', .3)), 'j': (SLATE, ('d0b040', .25))})
    hm.room("Tobbin and Merrow's room", 3, 13, 'top', 'h', 11, 'Tobbin|Merrow')
    hm.room("Nub's room", 15, 23, 'top', 'j', 21, 'Nub')
    hm.room('Washroom', 25, 31, 'top', 't', 28, '', 'washroom')
    hm.open_plan(10, 16, (3, 17, 14, 23), (16, 12, 31, 23))
    hm.bed('bed_double', 4.5, 5.5, "Tobbin and Merrow's bed", ['Tobbin', 'Merrow'])
    hm.put('wardrobe', 8, 5.5, "Tobbin's wardrobe", 'look'); hm.put('star_chart', 10.5, 5.5, "Tobbin's furniture blueprints", 'look')
    hm.put('plants', 12.5, 4.5, "Merrow's seedlings", 'look'); hm.put('armchair', 4, 8.5, 'Armchair', 'seat')
    hm.bed('bed', 16, 5.5, "Nub's bed", ['Nub'])
    hm.put('curator_desk', 19.5, 4.5, "Nub's drawing desk", 'look'); hm.put('star_chart', 23, 5.5, "Nub's drawings", 'look')
    hm.put('footlocker', 16, 8.5, "Nub's toy chest", 'look'); hm.put('play_piece', 19.5, 8.5, "Nub's toys", 'look')
    hm.put('shower', 26, 5.5, 'Shower'); hm.put('toilet', 29.5, 3.5, 'Toilet'); hm.put('bath_sink', 31.5, 3.5, 'Washbasin')
    hm.put('kitchenette', 5, 14.5, 'Kitchenette', 'inspect'); hm.put('fridge', 8, 14.5, 'Fridge')
    hm.put('table', 9.5, 19.5, 'Handmade table', 'seat')
    hm.put('hydroponics', 23.5, 13.5, "Merrow's grow bed", 'look'); hm.put('water_tank', 26, 13.5, "Merrow's water filter", 'look')
    hm.put('cafe_table', 24, 16.5, 'Coffee table'); hm.put('sofa', 24.5, 19.5, 'Sofa', 'seat')
    hm.put('armchair', 28.5, 17.5, 'Armchair', 'seat'); hm.put('books', 31, 13.5, 'Bookshelf')
    hm.put('workbench', 30, 22.5, "Tobbin's home bench", 'look'); hm.put('tree_tub', 20.5, 22.5, 'Potted tree')
    hm.finish()

    # ============================================================ Residences C: a hall, and a flat each for Quill,
    # Ix'ali and Tar'Besh behind its own door, each its own map and sized for its owner (Zachary, 20 Nov).
    hall = Hall(g, 'aptEmpty', 'Residences C', 31, 15)
    doors = {who: hall.flat_door(x) for who, x in (('Quill', 7), ("Ix'ali", 15), ("Tar'Besh", 23))}
    hall.put('mailbox', 4.5, 6.5, 'Post boxes', 'look'); hall.put('bench_s', 11, 6.5, 'Hall bench [S]', 'seat')
    hall.put('tree_tub', 19.5, 6.5, 'Potted tree'); hall.put('terminal', 27.5, 6.5, "Residents' notice screen", 'look')
    hall.finish()

    # Quill: small and tidy, with a study corner
    hm = Home(g, 'flatQuill', "Quill's flat", 27, False, 13, {'j': (SLATE, ('3a8a8a', .3)), 's': (CARPET, ('2a6a6a', .3))})
    hm.room("Quill's room", 3, 14, 'top', 's', 9, 'Quill')
    hm.room('Washroom', 16, 23, 'top', 't', 19, '', 'washroom')
    hm.open_plan(9, 15, (3, 16, 10, 23), (11, 12, 23, 23))
    hm.bed('bed', 4, 5.5, "Quill's bed", ['Quill']); hm.put('wardrobe', 7, 4.5, 'Wardrobe')
    hm.put('books', 13, 4.5, "Quill's medical journals", 'look'); hm.put('potted_plant', 12.5, 8.5, 'Pressed ferns', 'look')
    hm.put('shower', 17, 5.5, 'Shower'); hm.put('toilet', 21.5, 3.5, 'Toilet'); hm.put('bath_sink', 23.5, 3.5, 'Washbasin')
    hm.put('kitchenette', 5, 14.5, 'Kitchenette', 'inspect'); hm.put('fridge', 8, 14.5, 'Fridge')
    hm.put('cafe_table', 5, 19.5, 'Little table', 'seat')
    hm.put('curator_desk', 19.5, 14.5, "Quill's desk", 'look'); hm.put('books', 23, 13.5, 'Bookshelf')
    hm.put('armchair', 19, 18.5, 'Reading chair', 'seat'); hm.put('plants', 22, 22.5, 'Plant')
    hm.finish(hall, doors['Quill'])

    # Ix'ali: a practice room for her blades
    hm = Home(g, 'flatIxali', "Ix'ali's flat", 31, False, 15, {
        'f': (DECK[0], ('5a3a7a', .18)), 'h': (CARPET, ('5a3a7a', .3)), 'e': (MINERAL, None)})
    hm.room("Ix'ali's room", 3, 13, 'top', 'h', 9, "Ix'ali")
    hm.room('Practice room', 15, 21, 'top', 'e', 18, "Ix'ali", 'practice room')
    hm.room('Washroom', 23, 27, 'top', 't', 25, '', 'washroom')
    hm.open_plan(9, 15, (3, 16, 12, 23), (13, 12, 27, 23))
    hm.bed('bed', 4, 5.5, "Ix'ali's bed", ["Ix'ali"]); hm.put('wardrobe', 7, 4.5, 'Wardrobe')
    hm.put('case_wreck', 11, 4.5, "Ix'ali's human weapons", 'look')
    hm.put('punching_bag', 16.5, 4.5, 'Practice dummy', 'look'); hm.put('gym_rack', 20, 4.5, 'Practice blades', 'look')
    hm.put('prayer_mat', 17, 8.5, 'Sparring mat', 'look')
    hm.put('shower', 24, 5.5, 'Shower'); hm.put('toilet', 26.5, 3.5, 'Toilet'); hm.put('bath_sink', 27.5, 3.5, 'Washbasin')
    hm.put('kitchenette', 5, 14.5, 'Kitchenette', 'inspect'); hm.put('fridge', 8, 14.5, 'Fridge')
    hm.put('table', 6.5, 19.5, 'Dining table', 'seat')
    hm.put('sofa', 21.5, 17.5, 'Sofa', 'seat'); hm.put('cafe_table', 21, 20.5, 'Coffee table')
    hm.put('armchair', 25.5, 18.5, 'Armchair', 'seat'); hm.put('tree_tub', 27.5, 22.5, 'Potted tree')
    hm.finish(hall, doors["Ix'ali"])

    # Tar'Besh: books, his writing desk and a small Zaa'sh shrine
    hm = Home(g, 'flatTarBesh', "Tar'Besh's flat", 31, False, 15, {
        'a': (NAVY, ('6f5a9a', .3)), 's': (MINERAL, ('6f5a9a', .32))})
    hm.room("Tar'Besh's room", 3, 13, 'top', 'a', 9, "Tar'Besh")
    hm.room('Shrine', 15, 21, 'top', 's', 18, '', 'shrine')
    hm.room('Washroom', 23, 27, 'top', 't', 25, '', 'washroom')
    hm.open_plan(9, 15, (3, 16, 12, 23), (13, 12, 27, 23))
    hm.bed('bed', 4, 5.5, "Tar'Besh's bed", ["Tar'Besh"]); hm.put('wardrobe', 7, 4.5, 'Wardrobe')
    hm.put('books', 11, 4.5, "Tar'Besh's books", 'look'); hm.put('plants', 11, 8.5, "Tar'Besh's prayer garden", 'look')
    for fx in (15.5, 21.5): hm.put('holy_banner', fx, 5.5, 'Sky-Weaver banner', 'look')
    hm.put('prayer_mat', 18, 6.5, 'Prayer mat', 'inspect')
    for fx in (16, 20.5): hm.put('brazier', fx, 8.5, 'Violet brazier', 'inspect')
    hm.put('shower', 24, 5.5, 'Shower'); hm.put('toilet', 26.5, 3.5, 'Toilet'); hm.put('bath_sink', 27.5, 3.5, 'Washbasin')
    hm.put('kitchenette', 5, 14.5, 'Kitchenette', 'inspect'); hm.put('fridge', 8, 14.5, 'Fridge')
    hm.put('cafe_table', 5, 19.5, 'Tea table', 'seat')
    hm.put('curator_desk', 21.5, 14.5, "Tar'Besh's writing desk", 'look'); hm.put('books', 26, 13.5, 'Bookshelf')
    hm.put('chess', 21, 19.5, 'Chess set', 'look'); hm.put('armchair', 25, 19.5, 'Armchair', 'seat')
    hm.put('tree_tub', 3.5, 22.5, 'Potted tree')
    hm.finish(hall, doors["Tar'Besh"])

    player_home(g)
    coop_home(g)
    flat_stages(g)
    survey.WALKABLE = saved


def player_home(g):
    """Your apartment (Zachary, 23 Nov): its front door is on the agri complex's front porch, between your field,
    the workshop and the hot springs, with your mailbox on the porch (tools/spaceport.py). You start the game here and
    wake here every morning ("Your bed"); the wardrobe opens the character screen. A bedroom and a washroom along
    the top; the kitchen, a little table and a sitting area in the open room. Furnished sparely: it has stood
    empty for years, and you have only just arrived."""
    hm = Home(g, 'aptPlayer', 'Your apartment', 29, False, 14, {
        'h': (CARPET, ('7a5a3a', .2)), 'j': (NAVY, None)})
    hm.room('Your bedroom', 3, 15, 'top', 'h', 9)
    hm.room('Washroom', 17, 25, 'top', 't', 21, '', 'washroom')
    hm.open_plan(9, 15, (3, 16, 11, 23), (12, 12, 25, 23))
    bed = hm.r.near('bed', 4, 5.5, 'Your bed', 'bed', 'Sleep')
    assert bed, 'no room for your bed'
    hm.put('wardrobe', 8, 4.5, 'Your wardrobe', 'wardrobe', 'Change your look')
    hm.put('footlocker', 4.5, 8.5, 'Footlocker'); hm.put('armchair', 13.5, 5.5, 'Armchair', 'seat')
    hm.put('plants', 13, 8.5, 'Plant')
    hm.put('shower', 18, 5.5, 'Shower'); hm.put('toilet', 22.5, 4.5, 'Toilet'); hm.put('bath_sink', 25.5, 4.5, 'Washbasin')
    hm.put('kitchenette', 5, 14.5, 'Kitchenette', 'inspect'); hm.put('fridge', 8, 14.5, 'Fridge')
    hm.put('table', 6.5, 19.5, 'Dining table', 'seat')          # and its two chairs (Zachary, 23 Nov)
    hm.put('sofa', 20.5, 17.5, 'Sofa', 'seat'); hm.put('cafe_table', 20.5, 20.5, 'Coffee table')
    hm.put('armchair', 24.5, 18.5, 'Armchair', 'seat'); hm.put('books', 24.5, 13.5, 'Old bookshelf', 'look')
    hm.put('curator_desk', 17, 13.5, 'Writing desk', 'look'); hm.put('tree_tub', 3.5, 22.5, 'Potted tree')
    key, door = g['PLAYER_HOME_DOOR']
    hm.finish(outside=(key, door))
    # You start beside your bed (the game then tucks you in: scripts/main.gd _go_home). S.A.R.A. has no pad here
    # (25 Nov, Zachary: "get rid of the SARA mount in your home"); she has her core, Reception and the plaza.
    bx, by = bed
    w, h, _ = SIZES['bed']
    g['PLAYER_START'] = ['aptPlayer'] + list(free_spot(hm.r, bx + w + .5, by + h - .5, hm.taken, hm.doors))


def coop_home(g):
    """The second player's apartment (Zachary, 23 Nov: "for co op lets also fill in the top left to make another house
    for your multiplayer person"): the house on the left of the link up to your field, the mirror image of yours. The
    same rooms, furnished the same way, but nothing in it is yours: no bed to sleep in, no wardrobe to change in. Its
    door on the porch is locked (scripts/main.gd says why) until co-op exists; then the second player starts and
    sleeps here as you do in yours."""
    hm = Home(g, 'aptCoop', "Player 2's apartment", 29, False, 14, {
        'h': (CARPET, ('3a5a7a', .2)), 'j': (NAVY, None)})
    hm.room('Bedroom', 13, 25, 'top', 'h', 19)
    hm.room('Washroom', 3, 11, 'top', 't', 7, '', 'washroom')
    hm.open_plan(9, 15, (3, 16, 11, 23), (12, 12, 25, 23))
    hm.put('bed', 23, 5.5, "Player 2's bed", 'look'); hm.put('wardrobe', 18, 4.5, 'Wardrobe')
    hm.put('footlocker', 23, 8.5, 'Footlocker'); hm.put('armchair', 15, 5.5, 'Armchair', 'seat'); hm.put('plants', 16, 8.5, 'Plant')
    hm.put('shower', 4, 5.5, 'Shower'); hm.put('toilet', 8.5, 4.5, 'Toilet'); hm.put('bath_sink', 10.5, 4.5, 'Washbasin')
    # Leave a clear path from the washroom door between the two appliances.
    hm.put('kitchenette', 5, 14.5, 'Kitchenette', 'inspect'); hm.put('fridge', 9, 14.5, 'Fridge')
    hm.put('table', 6.5, 19.5, 'Dining table', 'seat')
    hm.put('sofa', 20.5, 17.5, 'Sofa', 'seat'); hm.put('cafe_table', 20.5, 20.5, 'Coffee table')
    hm.put('armchair', 24.5, 18.5, 'Armchair', 'seat'); hm.put('books', 24.5, 13.5, 'Bookshelf')
    hm.put('tree_tub', 3.5, 22.5, 'Potted tree')
    key, door = g['COOP_HOME_DOOR']
    hm.finish(outside=(key, door))
    for e in g['RES_ENTRANCES']:                     # locked from the porch until there is a second player
        if e[0] == key and e[3] == 'aptCoop':
            e[8] = True


# ---------------------------------------------------------------- the kitchen against its wall (3 Dec)
# Zachary, 3 Dec: "fix the kitchen area, so the fridge and counter are fluth with the wall". A prop's picture stands
# centred on its tiles, on their bottom edge. The counter's picture is 8 pixels shorter and 8 narrower than its
# tiles and the fridge's 12 narrower, so both stood off the wall behind them, the counter off the wall beside it and
# the fridge off the counter, with the kitchen floor showing round them. Now, in every home: each one with a wall
# behind it is lifted until its back is FLUSH_OVER pixels into that wall's face; one with a wall beside it moves
# against it; and the next one along moves against it. The nudge goes with the prop as a seventh item, [dx, dy] in
# art pixels (scripts/main.gd _spawn_prop).
FLUSH_PROPS = ('kitchenette', 'fridge', 'kitchen_stove')
FLUSH_OVER = 6
_ART_SIZE = {}


def _art_size(name):
    if name not in _ART_SIZE:
        from PIL import Image
        _ART_SIZE[name] = Image.open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'art', 'lunar',
                                                  name + '.png')).size
    return _ART_SIZE[name]


def flush_kitchen(F, props, mirror=False):
    walls = '#W'
    # Work from the outside wall in, even in a right-handed kitchen.
    if mirror:
        F = [row[::-1] for row in F]
    rights = {}                                    # (row, x just past it) -> its picture's right edge, in pixels
    for p in sorted((p for p in props if p[0] in FLUSH_PROPS), key=lambda p: (p[2] + p[4], p[1]), reverse=mirror):
        name, x, y, w, h = p[:5]
        # A low range sits on the same base row as the tall units. Line
        # its feet up with the counter instead of lifting it by its top.
        y = y + h - 3
        if mirror:
            x = len(F[y]) - x - w
        if not all(F[y - 1][xx] in walls for xx in range(x, x + w)):
            continue                               # nothing behind it
        iw, ih = _art_size(name)
        left = x * 24 + (w * 24 - iw) / 2.0
        back_height = _art_size('kitchenette')[1] if name == 'kitchen_stove' else ih
        dy = min(0, back_height - 3 * 24 - FLUSH_OVER)
        dx = 0.0
        if (y, x) in rights:
            dx = rights[(y, x)] - left
        elif F[y][x - 1] in walls:
            dx = x * 24 - left
        elif F[y][x + w] in walls:
            dx = (x + w) * 24 - iw - left
        rights[(y, x + w)] = left + dx + iw
        if dx or dy:
            p.append([int(round(-dx if mirror else dx)), int(dy)])


# ---------------------------------------------------------------- home expansion (3 Dec)
# Zachary, 3 Dec: "we should add a home expansion mechanic like stardew where you can only getr married once you build
# a bigger house with a master bedroom and then can buy another room for children"; "have the home get physically
# bigger with the upgrade not just unlocking a room, and dont make it just a giant rectable"; then, on the second
# mock-up: "maybe not on the south side where the door is, add like a hallway extension to the right side, and the
# master bedroom shoudlent be another room it hsould expand and add more detail to your bedroom, then like stardew
# when your spouse moved in add a room with details about your spouse"; and on the third: "make that room and the kids
# bedroom a bi tbigger but yes". (Mock-up: tools/dev/mock_home_expansion.py.)
#
# Each flat (yours, aptPlayer, and Player 2's, aptCoop) has four bigger versions, each a map of its own, built the
# same way for both flats:
#   _m    the master bedroom: the bedroom knocked through into the washroom, with a double bed and more furniture;
#         a hall out of the living room's right-hand wall to a new washroom
#   _ms   and your spouse's room at the end of the hall (filled with their own things by the game: SPOUSE_ROOMS)
#   _mc   and the child's room, off the hall's south side
#   _msc  both
# Everything in the flat as it was keeps its tile (the maps only grow to the right), so the game can move what you've
# set down from one version to the next (scripts/main.gd "home expansion"). The new rooms sit at different heights and
# their outer corners are cut at 45 degrees, so the outline steps.
FLAT_W = 54
FLAT_HALL_Y = (14, 15)
FLAT_ROOMS = {                                   # interior x0, y0, x1, y1, floor, door, the corner cut at 45 degrees
    'wash': (28, 6, 35, 12, 't', (31, 13), 'top_right'),
    'spouse': (38, 3, 48, 12, 'a', (43, 13), 'top_right'),
    'child': (32, 17, 43, 23, 'j', (37, 16), 'bottom_right'),
}
FLAT_HALL_END = {'m': 35, 'ms': 48, 'mc': 43, 'msc': 48}
SIZES.update({'med_cabinet': (2, 3, 1), 'med_scanner': (2, 3, 1), 'weapon_rack': (3, 3, 1), 'schematic_table': (2, 2, 1),
              'desk_steel': (2, 2, 1), 'reading_table': (3, 2, 1), 'lab_bench': (2, 2, 1), 'tinker_bench': (3, 2, 1),
              'tool_wall': (3, 3, 1), 'parts_shelf': (3, 3, 1), 'work_light': (1, 2, 1), 'toy_rocket': (1, 1, 1),
              'crystal_cluster': (2, 2, 1), 'kitchen_stove': (2, 2, 1), 'side_counter': (1, 2, 1), 'lumen_fern': (1, 2, 1),
              'menu_board': (2, 3, 1), 'dresser': (2, 2, 1), 'bedside_lamp': (1, 2, 1), 'nightwood_carving': (1, 2, 1),
              'firefly_jar': (1, 1, 1)})
# Your spouse's room (Zachary: "a room with details about your spouse"): their own things, by what they do. The game
# puts them in when they move in (main.gd _flat_spouse_props), so one map serves every spouse. Claude's picks, from
# the art there is: [picture, x, y, title]. The room is x 38-48, y 3-12; its door is at (43, 13), and its top-right
# corner is cut (row 3 ends at x 45, row 4 at 46, row 5 at 47).
SPOUSE_ROOM_THINGS = {
    "Freya": [('tinker_bench', 38, 3, "Freya's tinker bench"), ('work_light', 41, 3, 'Work light'),
              ('tool_wall', 42, 3, "Freya's tool wall"), ('parts_shelf', 38, 7, 'Ship parts'),
              ('toy_rocket', 46, 6, 'A model of the covered fighter'), ('armchair', 46, 9, 'Armchair')],
    "Job": [('workbench', 38, 3, "Job's bench"), ('ore_cart', 42, 3, 'Ore cart'), ('weight_bench', 38, 8, "Job's weights"),
            ('punching_bag', 46, 6, 'Punching bag'), ('crystal_cluster', 45, 9, 'Geodes from the deep seams'),
            ('work_light', 44, 4, 'Miner\'s lamp')],
    "Artie": [('star_chart', 38, 3, "Artie's knot board"), ('books', 41, 3, "Artie's history books"),
              ('reading_table', 38, 8, 'Scout plans'), ('toy_rocket', 44, 4, 'Scout badge rocket'),
              ('firefly_jar', 46, 6, 'Firefly jar'), ('footlocker', 46, 9, 'Scout gear')],
    "Ana": [('console', 38, 3, "Ana's nav console"), ('star_chart', 41, 3, 'Flight charts'), ('telescope', 43, 3, "Ana's telescope"),
            ('weapon_rack', 38, 8, 'A pirate cutlass, never drawn'), ('armchair', 46, 9, 'Armchair')],
    "Jasper": [('kitchen_stove', 38, 3, 'A second stove'), ('side_counter', 40, 3, 'Spice shelf'),
               ('paris_pictures', 42, 3, 'Pictures of Paris'), ('cafe_table', 39, 8, 'Café table'),
               ('menu_board', 45, 7, "Jasper's menu board"), ('potted_plant', 47, 10, 'Basil')],
    "Wren": [('schematic_table', 38, 3, 'Station survey'), ('desk_steel', 41, 3, "Wren's desk"), ('books', 43, 3, 'Survey logs'),
             ('star_chart', 38, 8, 'Maps of every deck'), ('telescope', 46, 7, 'Survey scope')],
    "Evarra": [('planter_long', 38, 3, 'Herb planter'), ('seed_rack', 43, 3, "Evarra's seeds"),
               ('garden_tools', 38, 8, 'Garden tools'), ('lumen_fern', 41, 9, 'Lumen fern'), ('flowers', 44, 8, 'Moonflowers')],
    "Quill": [('med_cabinet', 38, 3, "Quill's medicine cabinet"), ('books', 41, 3, 'Medical texts'),
              ('lab_bench', 43, 3, 'Tinctures'), ('reading_table', 38, 8, 'Case notes'), ('potted_plant', 46, 9, 'Healing herbs')],
    "Ix'ali": [('weapon_rack', 38, 3, "Ix'ali's blades"), ('holy_banner', 42, 3, 'Clan banner'), ('prayer_mat', 39, 8, 'Prayer mat'),
               ('punching_bag', 46, 6, 'Sparring bag'), ('brazier', 46, 9, 'Brazier')],
    "Tav'rin": [('weight_bench', 38, 3, "Tav'rin's weights"), ('holy_banner', 42, 3, 'Clan banner'), ('gym_rack', 38, 8, 'Weights rack'),
                ('punching_bag', 46, 6, 'Sparring bag'), ('prayer_mat', 43, 9, 'Prayer mat')],
    "Stu": [('luggage_cart', 38, 3, "Stu's luggage cart"), ('cargo', 41, 3, 'The hydroponics crate'), ('hologame', 38, 8, 'Holo-game'),
            ('chess', 42, 8, 'Chess set'), ('potted_plant', 46, 9, 'Plant')],
}


def _flat_walls(F, x0, y0, x1, y1):
    """Walls two tiles thick round an interior, wherever there's nothing yet."""
    for y in range(y0 - 2, y1 + 3):
        for x in range(x0 - 2, x1 + 3):
            if F[y][x] == '~':
                F[y][x] = '#'


def _flat_cut(F, room, others):
    """The room's outer corner at 45 degrees: three tiles of floor become wall, the walls follow, void outside. Only
    where the corner is outside: if another room or the hall has its walls there (the washroom's corner, once the
    spouse's room is built beside it), the corner stays square, or the cut would open a hole in their wall
    (Zachary, 3 Dec: "missung walls")."""
    x0, y0, x1, y1, _, _, corner = room
    cx, ix = (x1, -1) if corner.endswith('right') else (x0, 1)
    cy, iy = (y0, 1) if corner.startswith('top') else (y1, -1)
    ox, oy = cx - ix * 2, cy - iy * 2
    void = [(ox + ix * j, oy + iy * k) for k in range(4) for j in range(4 - k)]
    for (ax, ay, bx, by) in others:
        if any(ax - 2 <= x <= bx + 2 and ay - 2 <= y <= by + 2 for (x, y) in void):
            return
    for k in range(3):
        for j in range(3 - k):
            F[cy + iy * k][cx + ix * j] = '#'
    for (x, y) in void:
        F[y][x] = '~'


def flat_stage(g, base, stage, title, floors, mine):
    """One bigger version of a flat. mine: yours (the bed to sleep in, the wardrobe to change in) or Player 2's."""
    key = '%s_%s' % (base, stage)
    hm = Home(g, key, title, FLAT_W, False, 14, floors)
    F = hm.F
    for y in range(hm.H):
        for x in range(hm.W):
            F[y][x] = '~'
    for y in range(1, 26):                         # the flat as it was: x 1-27, y 1-25
        for x in range(1, 28):
            F[y][x] = '#'
    end = FLAT_HALL_END[stage]
    rooms = ['wash'] + (['spouse'] if 's' in stage else []) + (['child'] if 'c' in stage else [])
    _flat_walls(F, 26, FLAT_HALL_Y[0], end, FLAT_HALL_Y[1])
    for name in rooms:
        x0, y0, x1, y1 = FLAT_ROOMS[name][:4]
        _flat_walls(F, x0, y0, x1, y1)
    # the open room and the kitchen, as in the flat as it was
    hm.carve(3, 12, 25, 23, 'o')
    hm.open_plan(9, 15, (3, 16, 11, 23), (12, 12, 25, 23))
    F[hm.door[1]][hm.door[0]] = 'o'                # the front door, where it always was
    # the master bedroom: the old bedroom and washroom as one room (its one door where the bedroom's was)
    hm.rect_room('Your bedroom' if mine else 'Bedroom', 3, 3, 25, 10, 'h', (9, 11))
    # the hall, through the living room's right-hand wall
    hm.carve(26, FLAT_HALL_Y[0], end, FLAT_HALL_Y[1], 'o')
    hm.zones.append(['Hall', 26, FLAT_HALL_Y[0], end, FLAT_HALL_Y[1]])
    labels = {'wash': ('Washroom', '', 'washroom'), 'spouse': ("Your spouse's room", '', 'bedroom'),
              'child': ("Child's room", '', 'bedroom')}
    for name in rooms:
        x0, y0, x1, y1, ch, door, _ = FLAT_ROOMS[name]
        label, owner, what = labels[name]
        hm.rect_room(label, x0, y0, x1, y1, ch, door, owner, what)
        others = [(26, FLAT_HALL_Y[0], end, FLAT_HALL_Y[1])] + [FLAT_ROOMS[n][:4] for n in rooms if n != name]
        _flat_cut(F, FLAT_ROOMS[name], others)
    r = hm.r
    r.keep_clear(26, FLAT_HALL_Y[0], 27, FLAT_HALL_Y[1])      # the way into the hall
    # the open room, furnished as before
    hm.put('kitchenette', 5, 14.5, 'Kitchenette', 'inspect'); hm.put('fridge', 8, 14.5, 'Fridge')
    hm.put('table', 6.5, 19.5, 'Dining table', 'seat')
    hm.put('sofa', 20.5, 17.5, 'Sofa', 'seat'); hm.put('cafe_table', 20.5, 20.5, 'Coffee table')
    hm.put('armchair', 24.5, 18.5, 'Armchair', 'seat')
    hm.put('books', 24.5, 13.5, 'Old bookshelf' if mine else 'Bookshelf', 'look' if mine else None)
    if mine:
        hm.put('curator_desk', 17, 13.5, 'Writing desk', 'look')
    hm.put('tree_tub', 3.5, 22.5, 'Potted tree')
    # the master bedroom: a double bed between two lamps, a dresser, the wardrobe, a clothes rail, a reading corner
    if mine:
        r.prop('bed_double', 13, 3, 'Your bed', 'bed', 'Sleep')
        r.prop('wardrobe', 6, 3, 'Your wardrobe', 'wardrobe', 'Change your look')
    else:
        r.prop('bed_double', 13, 3, "Player 2's bed", 'look')
        r.prop('wardrobe', 6, 3, 'Wardrobe', 'look')
    r.prop('bedside_lamp', 12, 3, 'Bedside lamp'); r.prop('bedside_lamp', 16, 3, 'Bedside lamp')
    r.prop('dresser', 3, 3, 'Dresser'); r.prop('clothes', 8, 3, 'Clothes rail')
    r.prop('footlocker', 3, 9, 'Footlocker'); r.prop('plants', 18, 3, 'Plant')
    r.prop('books', 22, 3, 'Bookshelf'); r.prop('potted_plant', 25, 3, 'Plant')
    r.prop('armchair', 21, 7, 'Armchair', 'seat'); r.prop('bedside_lamp', 23, 7, 'Reading lamp')
    r.prop('laundry_basket', 18, 6, 'Laundry basket'); r.prop('tree_tub', 9, 7, 'Potted tree')
    # the new washroom
    r.prop('shower', 28, 6, 'Shower'); r.prop('bath_sink', 30, 6, 'Washbasin'); r.prop('toilet', 32, 6, 'Toilet')
    r.prop('washer', 28, 10, 'Washing machine'); r.prop('laundry_basket', 30, 11, 'Laundry basket')
    r.prop('potted_plant', 34, 10, 'Plant')
    if 'c' in stage:
        r.prop('bed', 32, 17, "Child's bed")
        r.prop('star_chart', 41, 17, 'Star chart'); r.prop('footlocker', 32, 22, 'Toy chest')
        r.prop('toy_rocket', 34, 22, 'Toy rocket')
        r.prop('hologame', 36, 20, 'Holo-game'); r.prop('potted_plant', 35, 17, 'Plant')
    if 's' in stage:
        r.keep_clear(38, 3, 48, 12)                # the spouse's own things go here (SPOUSE_ROOMS, in the game)
    # the spouse's side of the double bed (main.gd _spouse_flat): the right of its foot row
    g.setdefault('FLAT_SPOTS', {})[key] = {'bed': [15, 5]}
    _flat_finish(g, hm, base)
    return hm


def _flat_finish(g, hm, base):
    """Home.finish for a bigger version: no new door on the porch (the game sends the porch door to whichever version
    stands: main.gd flat_key), just its own way out, the same as the flat's."""
    r = hm.r
    r.t.zones += hm.zones
    for e in g['RES_ENTRANCES']:
        if e[0] == base and (e[1], e[2]) == hm.door:
            g['RES_ENTRANCES'].append([hm.key] + list(e[1:]))
            r.t.warps.append([e[1], e[2], e[3], e[4], e[5]])
            break
    else:
        raise AssertionError(('no way out of', base))
    g['MAP_PARENT'][hm.key] = list(g['MAP_PARENT'][base])
    g.setdefault('INNER_DOORS', []).extend(hm.inner)
    import bake_floor
    bake_floor.AREA_FLOORS[hm.key] = hm.floors
    flush_kitchen(hm.F, r.props)
    g.setdefault('AREA_PROPS', {})[hm.key] = r.props
    g.setdefault('AREA_ROOF_PROPS', {})[hm.key] = []
    g.setdefault('AREA_LIGHTS', {})[hm.key] = []
    g.setdefault('EXTRA_THINGS', []).extend(r.things)
    g.setdefault('LUNAR_MORE', []).append(hm.key)       # drawn from its own baked pictures (map_data.gd AREAS "lunar")
    g.setdefault('FLAT_BASE', {})[hm.key] = base
    hm.check()
    for name, title in hm.notes:
        raise AssertionError(('no room in %s for %s' % (hm.key, name), title))


def _check_spouse_rooms(hm):
    """Every spouse's things fit their room (one at a time, on a copy of the map), and leave its door and the way
    into it clear."""
    out = {}
    for who, things in SPOUSE_ROOM_THINGS.items():
        tmp = Room.__new__(Room)
        tmp.A, tmp.key, tmp.t = hm.r.A, hm.key, hm.r.t
        tmp.F, tmp.W, tmp.H = hm.r.F, hm.r.W, hm.r.H
        tmp.obj = [row[:] for row in hm.r.obj]
        tmp.props, tmp.things = [], []
        tmp.clear = {(43, 12), (43, 11), (42, 12), (44, 12)}
        for (name, x, y, title) in things:
            tmp.prop(name, x, y, title, None)
        # the whole room can still be walked round from its door
        seen, todo = {(43, 12)}, [(43, 12)]
        while todo:
            x, y = todo.pop()
            for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if 38 <= nx <= 48 and 3 <= ny <= 12 and (nx, ny) not in seen and tmp.F[ny][nx] == 'a' and tmp.obj[ny][nx] == ' ':
                    seen.add((nx, ny)); todo.append((nx, ny))
        for (name, x, y, title) in things:
            w, h, solid = SIZES[name]
            front = [(xx, y + h) for xx in range(x, x + w)] + [(x - 1, y + h - 1), (x + w, y + h - 1)]
            assert any(t in seen for t in front), ('cannot get to', who, name, x, y)
        out[who] = [[name, x, y, SIZES[name][0], SIZES[name][1], title, SIZES[name][2]] for (name, x, y, title) in things]
    return out


def flat_stages(g):
    for base, title, floors, mine in (
            ('aptPlayer', 'Your apartment', {'h': (CARPET, ('7a5a3a', .2)), 'j': (NAVY, None), 'a': (CARPET, ('6f5a9a', .3))}, True),
            ('aptCoop', "Player 2's apartment", {'h': (CARPET, ('3a5a7a', .2)), 'j': (NAVY, None), 'a': (CARPET, ('6f5a9a', .3))}, False)):
        for stage in ('m', 'ms', 'mc', 'msc'):
            hm = flat_stage(g, base, stage, title, floors, mine)
            if base == 'aptPlayer' and stage == 'ms':
                g['SPOUSE_ROOMS'] = _check_spouse_rooms(hm)
        g.setdefault('FLAT_STAGES', {})[base] = {s: '%s_%s' % (base, s) for s in ('m', 'ms', 'mc', 'msc')}
