"""The Sunward Road (11 Dec mock-up): a new sector west of the village, the natural way to the Glare.
The village's meadow dries out going west, the trees thin to scrub, the grass gives way to scorched ground,
and the road drops through a sun-rock gap onto the glass flats. The Glare's waystone stands in the last shade,
under the west cliff, where the dungeon begins."""
from plan_kit import Plan

def build():
    p = Plan(110, 60, 'meadow')
    # bands, east (dusk) to west (sun)
    p.poly('flowers', [(92, 6), (110, 6), (110, 20), (96, 20), (92, 16)])
    p.poly('scorched', [(0, 0), (70, 0), (78, 8), (78, 20), (70, 28), (74, 32), (74, 44), (66, 52), (66, 60), (0, 60)])
    p.poly('scorched', [(78, 30), (86, 30), (86, 38), (78, 38)])
    p.poly('scorched', [(82, 46), (90, 46), (92, 48), (92, 52), (82, 52)])
    p.poly('glass', [(0, 0), (34, 0), (42, 8), (42, 22), (36, 28), (36, 44), (44, 52), (44, 60), (0, 60)])
    # forest on the dusk side, thinning out; sun-rock on the day side
    p.poly('forest', [(84, 0), (110, 0), (110, 6), (92, 6), (86, 12), (84, 12)])
    p.poly('forest', [(96, 52), (110, 52), (110, 60), (88, 60)])
    p.poly('forest', [(100, 20), (110, 20), (110, 26), (106, 26)])
    p.poly('knoll', [(84, 16), (92, 16), (94, 18), (94, 22), (84, 22)])
    p.poly('sunrock', [(52, 0), (68, 0), (68, 12), (60, 20), (52, 20)])               # the gap's north side
    p.poly('sunrock', [(52, 36), (60, 36), (68, 44), (68, 60), (52, 60)])            # the gap's south side
    p.poly('sunrock', [(18, 12), (26, 12), (30, 16), (30, 22), (18, 22)])            # mesas on the flats
    p.poly('sunrock', [(22, 38), (30, 38), (30, 46), (24, 46), (20, 42), (20, 40)])
    p.poly('sunrock', [(0, 0), (10, 0), (10, 14), (6, 18), (6, 40), (10, 44), (10, 60), (0, 60)])   # the west cliff
    p.poly('scorched', [(6, 20), (12, 20), (14, 22), (14, 34), (6, 34)])             # the last shade
    # the road: in from the village, through the gap, across the flats to the waystone
    p.line('path', [(109, 30), (96, 30), (88, 38), (76, 38), (66, 28), (58, 28), (50, 28), (46, 32), (28, 32), (24, 28), (11, 28)], 3)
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
