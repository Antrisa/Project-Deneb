"""Hand-drawn heads for the Everlight villagers whose shape differs from their species' base sprite (29 Nov).

The walk sheets in villager_art.py borrow a body and walk cycle from a resident of the same species. Where the
portraits give a villager a different head (Moro's knit beanie, Old Garo's bare mantle, Ilvessa's bun, Wren's hood),
the head is redrawn here pixel by pixel, as text, for the down, up and left views (right is the left view
mirrored), and pasted over the base frame, moving with the body's bob in each walk pose.

Keys: '.' clear (the base frame is erased there), ' ' keep the base pixel, 'O' outline, 'a'-'e' skin from dark
to light, 'h'-'k' hat/hair from dark to light, 'W' eye white, 'P' pupil, 'w' eye shadow, 'K' 'L' beak dark and
light, 'C' clouded eye.
"""
import numpy as np
from PIL import Image

# ---------------------------------------------------------------- Scyldar: rows 3..22 of the frame
MORO_DOWN = """
........OOOOOOOO........
......OOkkjjjjiiOO......
.....OkjjjjiiiiihhO.....
....OkjjjiiiiiiiihhO....
....OjjjiiiiiiiiihhO....
...OjjiiiiiiiiiiihhhO...
...OhjhjhjhjhihihihhO...
...OhjhjhjhjhihihihhO...
...OOOOOOOOOOOOOOOOOO...
...OddddcccccccccbbbO...
..OdddcccccccccccbbbbO..
..OddOOOOccccOOOOcbbbO..
..OdcOWWPOccccOWWPObbbO.
..OdcOWWPOccccOWWPObbbO.
..OccOwwOccLLccOwwObbbO.
..OcccOOccKLLKccOOcbbbO.
..OdcccccccKKcccccbbbbO.
..OcdcbcdcbcbcdcbcdcbbO.
..ObcOObcOObcbOObcOObbO.
..ObcO.bcO.ObcO.bcO.bO..
"""
MORO_UP = """
........OOOOOOOO........
......OOkjjjjiiiOO......
.....OkjjjjiiiiihhO.....
....OkjjjiiiiiiiihhO....
....OjjjiiiiiiiiihhO....
...OjjiiiiiiiiiiihhhO...
...OhjhjhjhjhihihihhO...
...OhjhjhjhjhihihihhO...
...OOOOOOOOOOOOOOOOOO...
...OddddcccccccccbbbO...
..OdddcccccccccccbbbbO..
..OddccccccccccccbbbbO..
..OdcccccccccccccbbbbO..
..OdccccccccccccccbbbO..
..OccccccccccccccbbbbO..
..OcccccccccccccccbbbO..
..OdcccccccccccccbbbbO..
..OcdcbcdcbcbcdcbcdcbO..
..ObcOObcOObcbOObcOObO..
..ObcO.bcO.ObcO.bcO.bO..
"""
MORO_LEFT = """
.........OOOOOOOO.......
.......OOkjjjjiiiOO.....
......OkjjjjiiiiihhO....
.....OkjjjiiiiiiiihhO...
.....OjjjiiiiiiiiihhO...
....OjjiiiiiiiiiiihhhO..
....OhjhjhjhjhihihihhO..
....OhjhjhjhjhihihihhO..
....OOOOOOOOOOOOOOOOOO..
....OdddccccccccccbbbO..
...OddcccccccccccbbbbO..
...OOOOcccccccccccbbbO..
..OWWPOcccccccccccbbbO..
..OWWPOcccccccccccbbbO..
..OwwOcccccccccccbbbbO..
.OLLOcccccccccccccbbbO..
.OKKccccccccccccccbbbO..
..OcdcbcdcbcbcdcbcdcbO..
..ObcOObcOObcbOObcOObO..
..ObcO.bcO.ObcO.bcO.bO..
"""
GARO_DOWN = """
.......OOOOOOOOOO.......
.....OOddeeeddcccOO.....
....OdeeeddcccccccbO....
...OdeedddcccccccccbO...
...OdedddccccccccccbO...
..OdddddcccccccccccbbO..
..OddddcccccccccccbbbO..
..OdddcccccccccccbbbbO..
..OddcccccccccccbbbbbO..
..OdcccccccccccccbbbbO..
..OdcccccccccccccbbbaO..
..OccOOOOccccOOOOcbbbO..
..OccOWWPOccccOCCCObbO..
..OccOWWPOccccOCCCObbO..
..OccOwwOccLLccOwwObbO..
..OcccOOccKLLKccOOcbbO..
..OdcccccccKKcccccbbbO..
..OcdcbcdcbcbcdcbcdcbO..
..ObcOObcOObcbOObcOObO..
..ObcO.bcO.ObcO.bcO.bO..
"""
GARO_UP = """
.......OOOOOOOOOO.......
.....OOddeeeddcccOO.....
....OdeeeddcccccccbO....
...OdeedddcccccccccbO...
...OdedddccccccccccbO...
..OdddddcccccccccccbbO..
..OddddcccccccccccbbbO..
..OdddcccccccccccbbbbO..
..OddcccccccccccbbbbbO..
..OdcccccccccccccbbbbO..
..OdcccccccccccccbbbaO..
..OdcccccccccccccbbbbO..
..OdccccccccccccccbbbO..
..OccccccccccccccbbbbO..
..OcccccccccccccccbbbO..
..OccccccccccccccbbbbO..
..OdcccccccccccccbbbbO..
..OcdcbcdcbcbcdcbcdcbO..
..ObcOObcOObcbOObcOObO..
..ObcO.bcO.ObcO.bcO.bO..
"""
GARO_LEFT = """
........OOOOOOOOOO......
......OOddeeeddcccOO....
.....OdeeeddcccccccbO...
....OdeedddcccccccccbO..
....OdedddcccccccccccbO.
...OdddddccccccccccbbbO.
...OddddcccccccccccbbbO.
...OdddcccccccccccbbbbO.
...OddcccccccccccbbbbO..
...OdcccccccccccccbbbO..
...OdcccccccccccccbbaO..
...OOOOcccccccccccbbbO..
..OWWPOcccccccccccbbbO..
..OWWPOcccccccccccbbbO..
..OwwOcccccccccccbbbbO..
.OLLOcccccccccccccbbbO..
.OKKccccccccccccccbbbO..
..OcdcbcdcbcbcdcbcdcbO..
..ObcOObcOObcbOObcOObO..
..ObcO.bcO.ObcO.bcO.bO..
"""

# ---------------------------------------------------------------- additions on top of the base head
# Ilvessa's bun: a coil of cream hair on the crown (rows 0..7); ' ' leaves the base alone
ILV_BUN_DOWN = """
         OOOOOO
        OkkjjjiO
       OkjjjiiihO
       OjjihhiihO
       OjiijjjihO
        OiihhhhO
         OOOOOO
"""
ILV_BUN_LEFT = """
            OOOOOO
           OkkjjjiO
          OkjjjiiihO
          OjjihhiihO
          OjiijjjihO
           OiihhhhO
            OOOOOO
"""

PAL_KEYS = 'Oabcdehijk'


def _rows(txt):
    """The art's rows: every line between the opening and closing quotes (trailing spaces may have been trimmed,
    and a row of nothing but spaces still counts as a row)."""
    lines = txt.split('\n')
    return lines[1:-1] if len(lines) > 2 else lines


def paste(frame, art, pal, top, dy=0, mirror=False):
    """frame: an RGBA array (48 x 24). art: text rows; pal: key -> colour. top: the frame row of art's first row."""
    rows = _rows(art)
    for i, row in enumerate(rows):
        row = row.ljust(24)[:24]
        if mirror:
            row = row[::-1]
        y = top + i + dy
        if not 0 <= y < frame.shape[0]:
            continue
        for x, ch in enumerate(row):
            if ch == ' ':
                continue
            if ch == '.':
                frame[y, x] = (0, 0, 0, 0)
            else:
                frame[y, x] = (*pal[ch], 255)


def bob(sheet, col, row):
    """How far this walk pose's body sits below the standing pose (from the top of their opaque rows)."""
    def top(r):
        f = sheet[r * 48:(r + 1) * 48, col * 24:(col + 1) * 24, 3]
        ys = np.nonzero(f.any(axis=1))[0]
        return ys.min() if len(ys) else 0
    return top(row) - top(0)


def apply(sheet_img, views, pal, top, below=None):
    """views: {'down': art, 'up': art, 'left': art}; draws every walk pose. below: clear the base under the
    pasted rows up to this row as well (for heads replacing a taller hat)."""
    a = np.array(sheet_img.convert('RGBA'))
    rows = a.shape[0] // 48
    for col, view, mirror in ((0, 'down', False), (1, 'up', False), (2, 'left', False), (3, 'left', True)):
        art = views.get(view)
        if art is None:
            continue
        for r in range(rows):
            f = a[r * 48:(r + 1) * 48, col * 24:(col + 1) * 24]
            d = bob(a, col, r)
            t = top[view] if isinstance(top, dict) else top
            if below is not None:
                f[max(0, d):t + d, :] = 0            # the base's hat brim above the new head goes
            paste(f, art, pal, t, d, mirror)
    return Image.fromarray(a).copy()


# ---------------------------------------------------------------- Tav'rin: a young lizard's head, his pale crest
# swept back (rows 1..17; his body, the orange jacket, starts below)
TAV_DOWN = """
..........OOO...........
........OOkjjO..OO......
.......OkjjiihOOjkO.....
......OjjiihhOOkjiiO....
.....OOiihhOOccccOOhO...
....OddcOOccccccccbbO...
...OddcccccccccccccbbO..
...OdccccccccccccccbbO..
...OdcOOccccccccOOcbbO..
...OdOWPOccccccOWPObbO..
...OcOPPOccccccOPPObbO..
...OccrcccccccccccrcbO..
...ObcccccmmmmmmcccbbO..
....ObcccccccccccccbO...
.....ObbcccccccccbbO....
......OOObbbbbbbOOO.....
........OOOOOOOOO.......
"""
TAV_UP = """
..........OOO...........
........OOkjjO..OO......
.......OkjjiihOOjkO.....
......OjjiihhOOkjiiO....
.....OOiihhOOiihhhhO....
....OddOOhhOOhhcccbbO...
...OddccOOOOccccccbbO...
...OdcccccccccccccbbbO..
...OdcccccccccccccccbO..
...OdcccccccccccccccbO..
...OccccccccccccccccbO..
...OcccccccccccccccbbO..
...ObcccccccccccccbbbO..
....ObcccccccccccccbO...
.....ObbcccccccccbbO....
......OOObbbbbbbOOO.....
........OOOOOOOOO.......
"""
TAV_LEFT = """
.............OOO........
...........OOkjjO.OO....
..........OkjjiihOjkO...
.........OjjiihhOkjiiO..
........OOiihhOOiihhhO..
.......OcccOOOOccchhhO..
.....OOccccccccccccbbO..
....OdccccccccccccccbO..
...OddcOOOccccccccccbO..
..OddcOWPOcccccccccbbO..
.OdccccOOccccccccccbbO..
.OccccccccrcccccccbbO...
.OmmmmccccccccccccbbO...
..OcccccccccccccbbbO....
...OObbbbbcccccbbO......
.....OOOOObbbbbbO.......
..........OOOOOO........
"""

# ---------------------------------------------------------------- Wren's hood, bunched round her neck (rows 19..25)
WREN_HOOD_DOWN = """
                        
    OhhO        OhhO    
   OhiiO        OiihO   
   OhiO          OihO   
    OO            OO    
"""
WREN_HOOD_UP = """
     OOOOOOOOOOOOOO     
    OhiijjjjjjjiihhO    
    OhiijjjjjjjiihhO    
    OhhiiiiiiiiihhhO    
     OhhiiiiiiiihhO     
      OOhhhhhhhhOO      
        OOOOOOOO        
"""
WREN_HOOD_LEFT = """
             OOOOO      
            OhiijiO     
            OhiiihO     
            OhhihO      
             OOOO       
"""
