"""Everlight Falls redo, option B: "Where the Waters Meet" (11 Dec mock-up).
Two streams meet in the village: one down from the falls in the north-west, one out of the forest to the east
(the way to Timber Reach and the night). Together they run south as one river (11 Dec, Z: not west, where the sun would burn it up), and the
Sunward Road leaves west over dry ground. The square sits on the tongue of land between the two streams."""
from plan_kit import Plan

def build():
    p = Plan(150, 100)
    # ---- the land
    p.poly('forest', [(0, 0), (150, 0), (150, 26), (142, 26), (128, 12), (124, 8), (60, 8), (58, 6), (24, 6), (14, 16), (14, 30), (6, 38), (0, 38)])
    p.poly('cliff', [(20, 6), (56, 6), (60, 10), (60, 14), (24, 14), (20, 10)])
    p.poly('upland', [(20, 6), (56, 6), (59, 9), (59, 11), (22, 11), (20, 9)])       # rock above the cliff face
    p.poly('forest', [(150, 46), (150, 100), (120, 100), (126, 94), (132, 94), (138, 88), (138, 62), (144, 56), (144, 46)])
    p.poly('forest', [(0, 78), (10, 78), (18, 86), (30, 86), (38, 94), (38, 100), (0, 100)])
    p.poly('forest', [(72, 100), (76, 96), (90, 96), (94, 100)])
    p.poly('forest', [(124, 66), (132, 66), (132, 76), (128, 80), (124, 76)])
    p.poly('knoll', [(36, 62), (44, 62), (48, 66), (48, 70), (36, 70)])        # Cedar Rise, by the river
    p.poly('flowers', [(40, 76), (60, 76), (68, 84), (68, 90), (48, 90), (40, 82)])
    p.poly('flowers', [(110, 62), (120, 62), (124, 66), (114, 66)])
    # the sunward edge
    p.poly('scorched', [(0, 38), (6, 38), (12, 44), (12, 72), (6, 78), (0, 78)])
    p.poly('scorched', [(12, 46), (18, 52), (18, 64), (12, 70)])
    p.poly('sunrock', [(2, 42), (7, 42), (9, 44), (9, 48), (2, 48)])
    p.poly('sunrock', [(4, 68), (8, 68), (10, 70), (10, 73), (4, 73)])
    # ---- the water
    p.rect('falls', 36, 6, 41, 14)
    p.poly('water', [(32, 14), (45, 14), (49, 18), (49, 22), (45, 26), (32, 26), (28, 22), (28, 18)])
    p.line('water', [(38, 26), (38, 44), (48, 54), (56, 54)], width=4)             # the falls' stream
    p.line('water', [(149, 62), (130, 62), (114, 46), (64, 46), (56, 54)], width=4)  # the east stream, out of the forest
    p.line('water', [(56, 54), (56, 70), (64, 78), (64, 100)], width=5)             # one river, south, away from the sun
    p.poly('water', [(46, 43), (61, 43), (64, 46), (64, 56), (59, 61), (48, 61), (42, 55), (42, 47)])  # the pool where they meet
    # ---- paths
    p.line('path', [(88, 29), (126, 29), (134, 37), (149, 37)], 3)                 # east, to Timber Reach
    p.line('path', [(75, 36), (75, 60)], 3)                              # the square to the apron
    p.rect('bridge', 74, 43, 77, 49)                                               # over the east stream
    p.line('path', [(62, 29), (46, 29), (34, 29), (26, 37), (26, 46), (16, 56), (0, 56)], 3)   # west: the Sunward Road
    p.rect('bridge', 35, 28, 41, 31)                                               # over the falls' stream
    p.line('path', [(75, 22), (75, 20)], 3)
    p.line('path', [(62, 26), (52, 16), (52, 14)], 3)                              # up beside the falls
    p.rect('stairs', 51, 6, 54, 14)
    p.line('path', [(52, 6), (52, 0)], 2, only=('forest',))
    p.line('path', [(32, 29), (20, 17), (20, 16), (12, 8), (12, 0)], 2)           # to the Falls farm, round the cliff
    p.line('path', [(77, 41), (124, 41), (130, 47), (138, 47)], 2)                # the north bank: Corvin, storehouse, Okko, saw shed
    p.line('path', [(64, 35), (60, 39), (57, 42)], 3)
    p.rect('plaza', 56, 42, 58, 46)                                                # the dock walk out to the bar
    p.line('path', [(19, 47), (24, 47)], 2)                                        # Moro & Tav'rin's step
    p.line('path', [(75, 66), (75, 70), (79, 74), (110, 74)], 3)
    p.line('path', [(80, 74), (72, 82), (52, 82), (46, 76), (34, 76)], 2)   # over the river to the meadows
    p.rect('bridge', 61, 81, 68, 83)
    p.line('path', [(105, 74), (105, 81)], 2)                   # south lane: settlers' row
    p.line('path', [(76, 50), (94, 50)], 2)                                        # to the allotments
    p.poly('plaza', [(66, 22), (84, 22), (88, 26), (88, 32), (84, 36), (66, 36), (62, 32), (62, 26)])   # the square
    p.rect('plaza', 66, 60, 76, 67)                                                # shuttle apron
    p.rect('plaza', 49, 46, 58, 53)                                                # the bar's dock, out on the pool where the streams meet
    # ---- buildings
    p.building(70, 15, 10, 5, '1 Meeting hall')
    p.building(49, 45, 6, 4, '2 Stream bar')
    p.building(89, 35, 6, 5, '3 Corvin')
    p.building(92, 22, 9, 5, '4 Ilvessa')
    p.building(114, 22, 8, 5, '5 Garo')
    p.building(103, 22, 8, 5, '6 Wren')
    p.building(116, 35, 10, 5, '7 Okko')
    p.building(132, 42, 8, 4, '8 Saw shed')
    p.building(14, 41, 10, 5, "9 Moro & Tav'rin")
    p.building(68, 85, 6, 5, '10 Smokehouse')
    p.building(102, 35, 7, 5, '11 Storehouse')
    p.building(110, 38, 4, 2, '12 Hens')
    p.building(80, 66, 7, 5, 'E1')
    p.building(90, 66, 7, 5, 'E2')
    p.building(100, 66, 7, 5, 'E3')
    p.building(84, 52, 4, 2, '13 Shed')
    p.rect('soil', 88, 52, 100, 58)                                                # community gardens
    p.rect('soil', 100, 81, 110, 87)                                               # village garden
    # ---- spots
    p.spot(74, 28, 'Campfire', 3, 3)
    p.spot(82, 30, 'Well')
    p.spot(62, 60, 'Beacon', 2, 3)
    p.spot(52, 50, 'Deck', 2, 2)
    p.spot(44, 34, 'Fishing')
    p.spot(30, 22, 'Pool')
    p.spot(18, 55, 'Signpost', 1, 1)
    p.exit([(51, 0), (52, 0)], 'Upper Lake')
    p.exit([(149, 36), (149, 37), (149, 38)], 'Timber Reach')
    p.exit([(0, 55), (0, 56), (0, 57)], '')
    p.note(9, 52, 'Sunward Road')
    p.exit([(11, 0), (12, 0)], 'Falls farm')
    p.note(71, 69, 'Apron')
    p.note(42, 66, 'Cedar Rise')
    p.note(94, 61, 'Allotments')
    p.note(105, 88.5, 'Village garden')
    p.note(96, 77.5, "Settlers' Row")
    p.note(46, 90, 'Meadows')
    p.note(86, 49.5, 'Green (south bank)')
    p.note(40, 4, "The falls' cliff")
    return p

KEY = ["150 x 100 tiles (now 192 x 120)", "",
       "1 Meeting hall, on the square", "2 Moro's stream bar, where the", "   streams meet, with a deck",
       "3 Corvin's stall (loft above)", "4 Ilvessa's hull house", "5 Garo's boulder cottage", "6 Wren's porch cottage",
       "7 Okko's chimney cottage", "8 Okko's saw shed", "9 Moro & Tav'rin's ship-bow house", "10 Moro's smokehouse",
       "11 Storehouse  12 Hen house", "13 Garden shed", "E1-E3 the three empty cottages", "",
       "The falls' stream and the east stream", "(out of the dark forest) meet below",
       "the square and run south as one river,", "away from the sun.", "",
       "The Sunward Road leaves west over", "dry ground; the grass",
       "turns scorched toward the map edge.", "Stairs beside the falls: Upper Lake.",
       "Round the cliff, north-west: the farm.", "East, along the stream: Timber Reach."]

if __name__ == '__main__':
    import os
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'out')
    os.makedirs(out, exist_ok=True)
    build().save(out, 'village_b', 'Option B: Where the Waters Meet', KEY)
