"""The Sunward Road (11 Dec mock-up): a new sector west of the village, the natural way to the Glare.
The village's meadow dries out going west, the trees thin to scrub, the grass gives way to scorched ground,
and the road drops through a sun-rock gap onto the glass flats. The Glare's waystone stands in the last shade,
under the west cliff, where the dungeon begins."""
from plan_kit import Plan

def build():
    p = Plan(110, 60, 'meadow')
    from courses import cove, ribbon
    # The dry stream bed snakes east into the forest at the same height
    # as the sunward edge of the village. Grass survives on the high side.
    cove(p, 'flowers',(82,5),(90,7),(100,12),(105,18),(98,22),(90,20),(83,15))
    cove(p, 'scorched',(-8,-12),(72,-5),(79,6),(75,14),(78,19),(74,25),(81,31),
         (88,33),(98,29),(101,23),(112,21),(114,38),(103,42),(95,39),(91,45),
         (80,40),(76,43),(81,50),(73,56),(71,68),(-6,66))
    cove(p, 'scorched',(80,4),(82,1),(89,3),(85,6))
    cove(p, 'scorched',(87,50),(92,47),(96,51),(93,56),(88,57))
    cove(p, 'glass',(-4,-4),(28,-7),(39,1),(41,8),(47,16),(43,22),(39,26),
         (42,32),(47,36),(46,42),(36,50),(42,60),(34,65),(-7,68))
    cove(p, 'glass',(44,8),(49,8),(47,12))
    cove(p, 'glass',(38,54),(43,50),(46,53),(41,58))
    # The shade of the last cottonwoods, the eastern knoll and the
    # ribbons of rust at either side of the pass.
    cove(p, 'forest',(83,-6),(94,-7),(116,-5),(118,17),(111,19),(106,17),
         (101,12),(93,10),(87,11),(82,8))
    cove(p, 'forest',(105,22),(104,19),(109,17),(115,20),(110,25))
    cove(p, 'forest',(113,42),(108,41),(103,45),(99,54),(91,57),(91,64),(118,67))
    cove(p, 'forest',(87,46),(85,45),(82,47),(84,52),(89,51))
    cove(p, 'knoll',(82,18),(85,15),(90,14),(95,18),(96,21),(94,23),(89,22),(84,23))
    cove(p, 'sunrock',(50,-6),(74,-5),(72,7),(67,12),(70,18),(64,24),
         (60,22.7),(54,23.5),(51,18),(53,11),(50,6))
    cove(p, 'sunrock',(51,64),(48,54),(55,48),(52,41),(56,35),(62,34),
         (66,39),(70,41),(69,51),(64,55),(67,64))
    cove(p, 'sunrock',(19,7),(25,9),(30,13),(32,18),(28,23),(19,22),(15,19),
         (17,15),(15,10))
    cove(p, 'sunrock',(15,44),(18,39),(23,38),(28,39),(32,46),(26,50),
         (20,49),(18,52),(15,50))
    cove(p, 'sunrock',(37,3),(41,4),(40.6,7.4),(38.2,8),(35,6))
    cove(p, 'sunrock',(44,40),(46,39),(49,42),(46.1,45.5),(42,45.4))
    cove(p, 'scorched',(5,20),(9,21),(17,25),(18,29),(14,31),(11,36),(5,36))
    cove(p, 'sunrock',(-6,-5),(10,-5),(12,4),(9,10),(11,18),(7,24),
         (6,30),(9,33),(8,39),(12,44),(9,50),(12,60),(7,69),(-6,68))
    # Wind-driven bends and a shorter meander into the shade camp.
    ribbon(p,'path',(113,30.5,3),(108,30.5,3.1),(102,32.2,3.1),(98,32,3),
           (94,35,3.2),(88,36.4,3),(82,35.1,3.1),(77,36.9,3),(72,34.7,2.9),
           (67.6,29.3,3.1),(62.7,28,3.3),(57.7,29.2,3.5),(52,28.6,3.5),
           (47,31,3.1),(41,34,2.9),(34,33,3),(27.5,34,3.2),(21,31.2,3.1),
           (16.8,28.3,2.8),(12,28.6,2.9),(9.3,28.4,3))
    ribbon(p,'path',(93,35.7,2.4),(91,31,2.1),(92,26.4,2.3),(91.4,23,2.1),
           (89.6,20.2,1.6),(89.4,19,.8))
    ribbon(p,'path',(34,34,2.5),(35.3,31.6,2.5),(34.8,29.7,2.2),(33.3,28.6,2))
    cove(p,'path',(28.3,26.3),(33.5,24.4),(37.1,25.6),(38.4,28),(36,30.3),
         (31.3,30.2),(29.1,29))
    cove(p,'path',(7.8,26.3),(10,24.5),(12.5,25),(13.4,27.7),(12.6,30),(9,31),(7.8,29.9))
    p.exit([(109, 29), (109, 30), (109, 31)], '')
    p.note(102, 34, 'To the village')
    p.spot(9, 26, 'Waystone', 2, 3)
    p.spot(32, 26, 'Shade camp', 2, 2)
    p.spot(78, 34, 'Signpost', 1, 1)
    p.spot(88, 18, 'Lookout', 2, 2)
    p.note(60, 6, 'Sun-rock')
    p.note(20, 54, 'Glass flats')
    p.note(80, 56, 'Scrub')
    p.note(99, 13, 'Last trees')
    return p

KEY = ["110 x 60 tiles", "",
       "East to west, the way gets brighter", "and harsher, the way the sun lies:",
       "meadow and the last trees, scrub and", "scorched ground, then a gap between", "two walls of baked sun-rock, and",
       "the white glass flats beyond.", "",
       "Waystone: the Glare's gate, in the", "last shade under the west cliff.",
       "It moves here from the village edge.", "",
       "Shade camp: somewhere to rest before", "a run (a bench, a water barrel).",
       "Lookout: a knoll with a view west,", "a spot for Wren and Garo.", "",
       "Fights and the dungeon stay inside", "the Glare; this sector is safe."]

if __name__ == '__main__':
    import os
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'out')
    build().save(out, 'sunward_road', 'The Sunward Road: the way to the Glare', KEY)
