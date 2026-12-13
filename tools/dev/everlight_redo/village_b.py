"""Everlight Falls redo, option B: "Where the Waters Meet" (11 Dec mock-up).
Two streams meet in the village: one down from the falls in the north-west, one out of the forest to the east
(the way to Timber Reach and the night). Together they run south as one river (11 Dec, Z: not west, where the sun would burn it up), and the
Sunward Road leaves west over dry ground. The square sits on the tongue of land between the two streams."""
from plan_kit import Plan

def build():
    p = Plan(150, 100)
    # The western escarpment and wooded edge. Forest fingers divide the
    # gardens into clearings without enclosing the trails.
    from courses import cove, ribbon
    p.rect('forest', 0, 0, 150, 5)
    cove(p, 'forest', (-6,-5), (157,-5), (152,30), (145,28), (139,21), (130,20),
         (125,12), (113,14), (107,10), (96,13), (89,8), (82,10), (70,7),
         (63,12), (58,10), (48,6), (27,9), (17,14), (15,26), (9,29), (6,37), (-4,41))
    cove(p, 'upland', (18,6), (22,4), (34,5), (37,3), (44,4), (49,6), (56,5),
         (61,9), (59,12), (44,12), (25,13), (21,11))
    ribbon(p, 'cliff', (18.8,8,1.4), (22,11.1,2.8), (26,13.6,3.1), (32,13,3.9),
           (37,12,4.8), (41,11.9,4.5), (45,13.2,3.2), (49,12.6,3.5),
           (52,12.5,3), (57,13.5,2.7), (60,12,1.9))
    cove(p, 'forest', (151,45), (144,47), (142,54), (137,57), (137,69), (129,70),
         (127,76), (130,81), (120,86), (114,95), (106,103), (157,106))
    cove(p, 'forest', (-4,70), (11,73), (15,80), (24,82), (30,91), (39,91),
         (48,103), (-5,105))
    cove(p, 'forest', (72,104), (79,96), (87,97), (95,101))
    cove(p, 'forest', (109,59), (116,58), (121,64), (119,69), (115,67), (113,63))
    cove(p, 'forest', (19,58), (24,61), (28,69), (25,73), (20,68))
    cove(p, 'forest', (30,48), (34,49), (36.5,56), (34,60), (30,55))
    cove(p, 'knoll', (33,66), (39,60), (44,62), (49,66), (47,71), (36,70))
    cove(p, 'flowers', (33,77), (46,75), (54,79), (59,87), (54,92), (42,91), (37,85))
    cove(p, 'flowers', (97,62), (102,58), (108,60), (111,66), (104,66))
    # Dry wash down from the sunward pass
    cove(p, 'scorched', (-5,35), (6,37), (9,45), (15,50), (17,58), (13,71), (6,76), (-6,76))
    cove(p, 'sunrock', (0,42), (5,42), (9,45), (7,48), (2,47))
    cove(p, 'sunrock', (1,66), (7,67), (11,71), (9,73), (2,72))
    # A two-step cascade tumbles into the basin. Leave a grassy picnic
    # bank on the east. The stream narrows underneath the west bridge.
    ribbon(p, 'water', (38.8,1,4.8), (38.5,5,4.2), (38.1,10,6.6), (38,18,7.4))
    cove(p, 'water', (27.7,18), (30.2,15.2), (34.6,15.3), (36,13.6), (42.1,13.5),
         (44,15.2), (48,17.2), (49.5,20), (47.5,22.1), (46.5,24.5), (42.4,24.5),
         (39,26.3), (35.7,24.9), (33,25.1), (31.8,22.4), (28.5,21.7))
    p.rect('falls', 35, 7, 41, 15)
    ribbon(p, 'water', (38.1,23.6,6.2), (38.3,26,4.8), (38,29.6,4.4),
           (37.3,33,4.6), (37.6,35.8,4.1), (39.7,39,4.9), (39.5,42.8,5.8),
           (41.5,46.2,4.8), (45.5,47.5,4.6), (49,52,5.3))
    # The east stream slips round the workshops, then underneath a footbridge.
    ribbon(p, 'water', (152,62.2,5), (143,62.4,4.7), (136,60.1,7), (130,58,5),
           (125,53.2,5.8), (122,48.7,5), (116,46.1,4.1), (107,48.8,5.5),
           (101,47.6,4.6), (94,46.7,4.3), (88,46.1,3.7), (82,47.2,4.3),
           (75.5,46,4), (70,46,4.4), (67,47.5,5.6), (62,48.7,5.4), (59,50,5))
    # The broad inlet gives the derby deck a clear fishing edge.
    cove(p, 'water', (43.2,51.3), (45.4,46.8), (49.5,44.9), (54,44.5), (57.1,45.2),
         (61.9,44.6), (64.6,47.5), (63.6,52.5), (60.4,55.8), (59.6,59),
         (54,61.6), (49,59.3), (46.2,58.9), (42.8,56))
    ribbon(p, 'water', (54.8,56,7), (56.4,61.9,5.2), (55.1,66,4.6), (55.9,69,5.8),
           (61.5,72.4,6.1), (63.4,76.5,5.2), (64.4,82,5.4), (62.5,87.7,5.9),
           (63.8,92,5.2), (62.4,97.5,7.2), (62.7,103,6))
    # Streets. Main thoroughfares have room for two people to pass.
    def lane(*knots):
        ribbon(p, 'path', *knots)
    lane((86,29.7,3.4),(94,30.6,3.1),(98,30.7,3.4),(105,28.4,3.2),(111,28,3.3),
         (120,30,3.2),(126,30.3,3.4),(132,34.6,3.1),(137,37.7,3.5),(144,37.4,3.2),(151,37.5,3))
    lane((75.5,35,3.5),(74.9,39.5,3.1),(75.5,42.9,3.1),(75.5,49,3.1),
         (76.6,53.8,3.3),(75.4,57.4,3.2),(74.1,61,3))
    lane((-1,56.5,3),(5.5,56.4,3.1),(10,55.3,3.4),(17.5,56.2,3.2),
         (22,52.7,3.1),(26.2,47.6,3.5),(27.3,42.5,3.1),(26.7,37.2,3.3),
         (29,32.5,3.2),(33,29.6,3.1),(36,29.5,3),(40,29.5,3),(44,30,3.2),
         (49,28.8,3.5),(56,29.9,3.1),(63,29.5,3.4))
    lane((75.6,24,3.5),(75.6,18.7,3.1))
    lane((64,27,3.2),(59.5,25,3.3),(56.7,20,3.2),(53.1,17.1,3.3),(52.5,13.6,3.2))
    p.rect('stairs', 51, 6, 54, 14)
    lane((52.5,6.5,3),(52.1,3,2.6),(52,-1,2.3))
    # The old farm stub is now a woodland overlook. No inaccessible exit.
    lane((31,31,2.1),(27.8,27,2.4),(23.5,25,2),(21.6,20,2.2),(16,15,2),
         (11.6,12.8,2),(11.2,8.5,2.4))
    cove(p, 'meadow', (6,9),(8,5),(14,5.5),(16.1,8.3),(15,11.1),(9,11.8))
    cove(p, 'path', (8.5,9.3),(11,7),(13.5,9),(12,11.6),(10,11.7))
    lane((75,41,2.6),(80.2,40.4,2.2),(88,41.8,2.2),(94,42.5,2.4),
         (102,42.4,2.6),(106,43.2,2.4),(113.5,41.5,2.3),(121,41,2.5),
         (127,42.9,2.4),(132,47,2.1),(136,47.5,2.6),(141.2,43.8,2.1),(141,37.2,2.4))
    lane((64.8,34.3,3.4),(62.5,38.2,3.1),(58.2,40.8,3.2),(57.5,43.3,3.2))
    lane((20.8,45,2.1),(21.5,47.2,2),(25.5,48,2.2))
    lane((75,65,3.1),(76.8,70.7,3.4),(82.8,73.7,3.2),(89,73,3.1),
         (97,70.5,3.1),(106.8,76.4,3.1),(113.5,77.2,2.6),(117,73.5,2.1))
    # Meadow loop, east side of the old orchards and the two garden plots
    lane((81,73.4,2.6),(78.3,77,2.3),(72.5,81.8,2.8),(67,82.5,3),(61,82.5,3),
         (54.5,83.8,2.4),(48.6,81.2,2.1),(43,76.6,2.4),(36,76,2),(31,72,2.2),
         (31,66,2.1),(27.8,60.3,1.8),(20,55,2.3))
    lane((96.2,71,2.1),(95,76,2.1),(99.5,79.4,2.1),(106,79.5,2),(110,76.7,2))
    lane((76.5,51.5,2.4),(80.7,51.7,2.1),(85,50.7,2.4),(94,51,1.9),(102,53.8,2.1),
         (107.5,56.5,2.2),(116,55.8,2))
    lane((70.5,82,2.2),(75.7,86.6,2.2),(75.1,91.1,2.2),(70.9,91.4,2.1))
    lane((32,73.4,2.1),(39.5,69.5,1.6),(42.5,66.5,1.7))
    # Worn entrances to the porches, joining the lanes
    for x, y0, y1 in [(96.5,27,31),(107,23,28.5),(120,23.4,30),(123.5,37,41),
                      (136,45.5,47.9),(104.5,39,43),(92,39.5,42.8),(95.5,39.6,42.5),(83.5,69,74),
                      (95.5,66.5,71.2),(108.5,72,77),(104.5,79,81)]:
        lane((x,y0,1.9),(x,y1,2.5))
    for box in [(74,43,77,49), (35,28,41,31), (61,81,68,84)]:
        p.rect('bridge', *box)
    p.poly('plaza', [(66,22),(84,22),(88,26),(88,32),(84,36),(66,36),(62,32),(62,26)])
    p.rect('plaza', 66, 60, 76, 67)
    p.rect('plaza', 49, 46, 59, 53)
    p.rect('plaza', 56, 42, 59, 46)
    # ---- buildings
    p.building(70, 15, 10, 5, '1 Meeting hall')
    p.building(49, 45, 6, 4, '2 Stream bar')
    p.building(89, 35, 6, 5, '3 Corvin')
    p.building(92, 23, 9, 5, '4 Ilvessa')
    p.building(116, 20, 8, 5, '5 Garo')
    p.building(103, 19, 8, 5, '6 Wren')
    p.building(117, 33, 10, 5, '7 Okko')
    p.building(132, 42, 8, 4, '8 Saw shed')
    p.building(14, 41, 10, 5, "9 Moro & Tav'rin")
    p.building(68, 85, 6, 5, '10 Smokehouse')
    p.building(101, 35, 7, 5, '11 Storehouse')
    p.building(110, 38, 4, 2, '12 Hens')
    p.building(80, 65, 7, 5, 'E1')
    p.building(92, 62, 7, 5, 'E2')
    p.building(105, 68, 7, 5, 'E3')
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
    p.note(12, 7, 'Overlook')
    p.note(71, 69, 'Apron')
    p.note(42, 66, 'Cedar Rise')
    p.note(94, 61, 'Allotments')
    p.note(105, 88.5, 'Village garden')
    p.note(96, 77.5, "Settlers' Row")
    p.note(46, 90, 'Meadows')
    p.note(86, 49.5, 'Green (south bank)')
    p.note(40, 4, "The falls' cliff")
    return p

KEY = ["150 x 100 tiles", "",
       "1 Meeting hall, on the square", "2 Moro's stream bar, where the", "   streams meet, with a deck",
       "3 Corvin's stall (loft above)", "4 Ilvessa's hull house", "5 Garo's boulder cottage", "6 Wren's porch cottage",
       "7 Okko's chimney cottage", "8 Okko's saw shed", "9 Moro & Tav'rin's ship-bow house", "10 Moro's smokehouse",
       "11 Storehouse  12 Hen house", "13 Garden shed", "E1-E3 the three empty cottages", "",
       "The falls' stream and the east stream", "(out of the dark forest) meet below",
       "the square and run south as one river,", "away from the sun.", "",
       "The Sunward Road leaves west over", "dry ground; the grass",
       "turns scorched toward the map edge.", "Stairs beside the falls: Upper Lake.",
       "Above the cliff: woodland overlook.", "East, along the stream: Timber Reach."]

if __name__ == '__main__':
    import os
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'out')
    os.makedirs(out, exist_ok=True)
    build().save(out, 'village_b', 'Option B: Where the Waters Meet', KEY)
