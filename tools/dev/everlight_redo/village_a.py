"""Everlight Falls redo, option A: "Below the Falls" (11 Dec mock-up).
The falls come down a cliff at the north edge into a pool; the river winds south through the village in
straight and 45-degree runs. The square sits on the east bank, the shuttle apron on the west bank, and the
Sunward Road leaves west, the ground turning scorched as it goes."""
from plan_kit import Plan

def build():
    p = Plan(150, 100)
    # ---- the land: forest stands, the falls' cliff, the plateau above
    p.poly('forest', [(0, 0), (150, 0), (150, 38), (142, 38), (134, 30), (134, 20), (126, 12), (40, 12), (34, 18), (24, 18), (14, 28), (0, 28)])
    p.poly('cliff', [(40, 12), (126, 12), (130, 16), (44, 16)])
    p.poly('forest', [(150, 52), (150, 100), (96, 100), (102, 94), (124, 94), (130, 88), (130, 72), (140, 62), (140, 52)])
    p.poly('forest', [(0, 70), (8, 70), (16, 78), (16, 88), (26, 88), (34, 96), (34, 100), (0, 100)])
    p.poly('forest', [(62, 100), (66, 96), (80, 96), (84, 100)])
    p.poly('forest', [(118, 24), (128, 24), (128, 34), (124, 38), (118, 32)])        # a copse on Cedar Rise's shoulder
    p.poly('forest', [(34, 30), (40, 30), (40, 36), (34, 36)])                         # a small copse by the farm trail
    # knolls (grassy hills)
    p.poly('knoll', [(110, 22), (116, 22), (120, 26), (120, 30), (114, 30), (110, 26)])   # Cedar Rise
    p.poly('knoll', [(30, 60), (38, 60), (42, 64), (42, 68), (34, 68), (30, 64)])
    p.poly('knoll', [(112, 40), (118, 40), (120, 42), (120, 46), (112, 46)])
    p.poly('knoll', [(70, 82), (78, 82), (82, 86), (78, 90), (70, 90)])
    p.poly('flowers', [(20, 74), (40, 74), (48, 82), (48, 92), (36, 92), (28, 84), (20, 84)])
    p.poly('flowers', [(84, 88), (100, 88), (104, 92), (88, 92)])
    # the sunward edge: the meadow gives way to scorched ground and baked rock
    p.poly('scorched', [(0, 34), (6, 34), (12, 40), (12, 64), (6, 70), (0, 70)])
    p.poly('sunrock', [(2, 40), (6, 40), (8, 42), (8, 46), (2, 46)])
    p.poly('sunrock', [(3, 60), (7, 60), (9, 62), (9, 65), (3, 65)])
    p.poly('scorched', [(12, 44), (16, 48), (16, 58), (12, 62)])
    # ---- the water: the falls, the pool, the river
    p.rect('falls', 66, 12, 71, 16)
    p.poly('water', [(62, 16), (75, 16), (79, 20), (79, 24), (75, 28), (62, 28), (58, 24), (58, 20)])
    p.line('water', [(68, 28), (68, 40), (56, 52), (56, 70), (44, 82), (44, 100)], width=4)
    # ---- paths
    p.line('path', [(22, 47), (46, 47), (56, 37), (65, 37)], 3)                       # apron to the bridge
    p.rect('bridge', 65, 36, 72, 39)                                                   # over the river
    p.line('path', [(72, 37), (76, 37), (82, 43), (82, 47)], 3)
    p.line('path', [(102, 54), (118, 54), (126, 46), (149, 46)], 3)                    # east, to Timber Reach
    p.line('path', [(100, 47), (106, 41), (106, 30), (100, 24), (90, 24), (90, 16)], 3)  # up to the stairs
    p.rect('stairs', 89, 12, 92, 16)
    p.line('path', [(90, 12), (90, 0)], 2, only=('forest',))
    p.line('path', [(22, 47), (14, 47), (8, 53), (0, 53)], 3)                          # the Sunward Road
    p.line('path', [(27, 44), (27, 36), (20, 29), (20, 0)], 2)                         # to the Falls farm
    p.line('path', [(90, 62), (90, 70), (98, 78), (122, 78)], 3)                       # south lane, settlers' row
    p.line('path', [(78, 62), (72, 68), (64, 68)], 2)                                  # down to the smokehouse
    p.line('path', [(82, 62), (82, 70)], 2)
    p.line('path', [(46, 47), (46, 53)], 2)                                            # the bow house
    p.poly('plaza', [(80, 46), (98, 46), (102, 50), (102, 58), (98, 62), (80, 62), (76, 58), (76, 50)])   # the square
    p.rect('plaza', 22, 44, 32, 51)                                                    # shuttle apron
    p.poly('plaza', [(62, 48), (66, 48), (66, 56), (62, 56)])                          # the hangout deck by the bar
    # ---- buildings (footprints; doors on the south edge)
    p.building(85, 40, 10, 5, '1 Meeting hall')
    p.building(66, 42, 6, 5, '2 Stream bar')
    p.building(103, 57, 4, 3, '3 Corvin')
    p.building(96, 34, 7, 5, '4 Ilvessa')
    p.building(110, 16, 7, 5, '5 Garo')
    p.building(112, 32, 7, 5, '6 Wren')
    p.building(118, 58, 7, 5, '7 Okko')
    p.building(132, 50, 7, 4, '8 Saw shed')
    p.building(42, 50, 9, 6, '9 Moro & Tav\'rin')
    p.building(60, 60, 6, 5, '10 Smokehouse')
    p.building(108, 63, 7, 5, '11 Storehouse')
    p.building(117, 67, 4, 2, '12 Hens')
    p.building(94, 72, 7, 5, 'E1')
    p.building(104, 72, 7, 5, 'E2')
    p.building(114, 72, 7, 5, 'E3')
    p.building(72, 71, 4, 2, '13 Shed')
    p.rect('soil', 77, 72, 89, 78)                                                     # community gardens
    p.rect('soil', 108, 82, 117, 88)                                                   # village garden
    p.rect('plaza', 22, 44, 32, 51)
    # ---- spots
    p.spot(88, 52, 'Campfire', 3, 3)
    p.spot(96, 56, 'Well')
    p.spot(33, 41, 'Beacon', 2, 3)
    p.spot(63, 51, 'Hangout', 2, 2)
    p.spot(60, 38, 'Fishing')
    p.spot(76, 20, 'Pool')
    p.spot(10, 49, 'Signpost', 1, 1)
    p.exit([(89, 0), (90, 0)], 'Upper Lake')
    p.exit([(149, 45), (149, 46), (149, 47)], 'Timber Reach')
    p.exit([(0, 52), (0, 53), (0, 54)], '')
    p.note(9, 57, 'Sunward Road')
    p.exit([(19, 0), (20, 0)], 'Falls farm')
    p.note(27, 54, 'Apron')
    p.note(118, 21.5, 'Cedar Rise')
    p.note(72, 58, 'Green')
    p.note(83, 75, 'Allotments')
    p.note(112, 85, 'Village garden')
    p.note(118, 80.5, 'Settlers\' Row')
    p.note(34, 80, 'Meadows')
    p.note(68, 7, 'The falls\' cliff (Upper Lake above)')
    return p

KEY = ["150 x 100 tiles (now 192 x 120)", "",
       "1 Meeting hall, on the square", "2 Moro's stream bar, with a deck",
       "   on the river for visitors", "3 Corvin's stall (loft above)", "4 Ilvessa's hull house",
       "5 Garo's boulder cottage", "6 Wren's porch cottage", "7 Okko's chimney cottage",
       "8 Okko's saw shed", "9 Moro & Tav'rin's ship-bow house", "10 Moro's smokehouse",
       "11 Storehouse  12 Hen house  13 Garden shed", "E1-E3 the three empty cottages", "",
       "The falls drop over the north cliff", "into a pool; the river winds south.",
       "Stairs beside the falls: Upper Lake.", "North-west trail: the Falls farm.",
       "West: the Sunward Road. The grass", "turns scorched toward the map edge,", "and the road goes on toward the Glare.",
       "East: Timber Reach, then Nightfall."]

if __name__ == '__main__':
    import os
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'out')
    os.makedirs(out, exist_ok=True)
    build().save(out, 'village_a', 'Option A: Below the Falls', KEY)
