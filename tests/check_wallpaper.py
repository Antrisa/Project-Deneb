"""Checks the wallpaper and the gloak floors (4 Dec 2026; scripts/home_style_data.gd), without Godot.

    python3 tests/check_wallpaper.py

- The papers in home_style_data.gd PAPERS are the ones in art/lunar/wallpapers.png, in the same order, and each is an
  item used as "paper" with a recipe and an icon.
- The gloak floors are items set down as decorations, with their art and recipes; both plans are on Corvin's stall.
- ROOM_KINDS is the same in bake_floor.py and home_style_data.gd.
- In every version of the players' flats, each room (the open floor split at the inner doors) is laid with floors
  that ROOM_OF puts in that one room, so the room the game finds under your feet is the room the wall map papers.
- Each version has a wall map (after tools/build.py), as big as its walls, whose papered pixels all belong to a room.
"""
import json, os, re, sys
import numpy as np
from PIL import Image
from scipy.ndimage import label

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'dev', 'everlight'))
import bake_floor

bad = []
def check(ok, msg):
    if not ok:
        bad.append(msg)

hs = open(os.path.join(ROOT, 'scripts', 'home_style_data.gd')).read()
papers = re.findall(r'"(\w+)"', re.search(r'const PAPERS := \[(.*?)\]', hs).group(1))
kinds = re.search(r'const ROOM_KINDS := "(\w+)"', hs).group(1)
room_of = dict(re.findall(r'"(\w)": "(\w)"', re.search(r'const ROOM_OF := \{(.*?)\}', hs).group(1)))
floors = re.findall(r'^\t"(\w+)": \{"art": "decor/(\w+)"', hs, re.M)
items = open(os.path.join(ROOT, 'scripts', 'item_data.gd')).read()
shop = open(os.path.join(ROOT, 'scripts', 'shop_data.gd')).read()
md = open(os.path.join(ROOT, 'scripts', 'map_data.gd')).read()

# ---------------------------------------------------------------- papers
import gloak_home
check(list(gloak_home.PAPERS) == papers, 'PAPERS order differs from gloak_home.py: %s' % papers)
exporter = open(os.path.join(ROOT, 'tools', 'dev', 'aseprite', 'export_interiors.lua'), encoding='utf8').read()
ids = re.findall(r'"(\w+)"', re.search(r'local sheets = \{(.*?)\}', exporter, re.S).group(1))
check(ids == papers + [name for name, _ in floors], 'Aseprite tags differ from room order')
check(list(gloak_home.FLOORS) == ids[4:], 'floor order in preview')

atlas = Image.open(os.path.join(ROOT, 'art', 'lunar', 'wallpapers.png'))
check(atlas.size == (48 * len(papers), 48), 'wallpapers.png is %s, wants %s' % (atlas.size, (48 * len(papers), 48)))
check(kinds == bake_floor.ROOM_KINDS, 'ROOM_KINDS: %s in home_style_data.gd, %s in bake_floor.py' % (kinds, bake_floor.ROOM_KINDS))
icons = Image.open(os.path.join(ROOT, 'art', 'items.png')).width // 24
for pid in papers:
    m = re.search(r'"%s": \{"name": "[^"]+", "icon": (\d+), "use": "paper"' % pid, items)
    check(m is not None, 'no paper item %s' % pid)
    if m:
        check(int(m.group(1)) < icons, '%s icon %s past the end of items.png' % (pid, m.group(1)))
    check('"makes": "%s"' % pid in items, 'no recipe for %s' % pid)
for fid, art in floors:
    check(fid == art, 'floor %s draws decor/%s' % (fid, art))
    m = re.search(r'"%s": \{"name": "[^"]+", "icon": (\d+), "use": "build"' % fid, items)
    check(m is not None, 'no floor item %s' % fid)
    if m:
        check(int(m.group(1)) < icons, '%s icon past the end of items.png' % fid)
    p = os.path.join(ROOT, 'art', 'decor', art + '.png')
    check(os.path.exists(p) and Image.open(p).size == (24, 24), 'art/decor/%s.png missing or not 24 x 24' % art)
    check('"makes": "%s"' % fid in items, 'no recipe for %s' % fid)
for plan in ('plan_gloak_papers', 'plan_gloak_floors'):
    check('"plan:%s"' % plan in shop, '%s not on sale' % plan)

# ---------------------------------------------------------------- rooms
doors = json.loads(re.search(r'const INNER_DOORS = (\[.*?\])  #', md).group(1))
stages = json.loads(re.search(r'const FLAT_STAGES = (\{.*?\})\n', md).group(1))
keys = []
for base, vers in stages.items():
    keys += [base] + list(vers.values())

def rows_of(key):
    for m in re.finditer(r'"%s": \{' % key, md):
        if 'title' in md[m.end():m.end() + 60]:
            j = md.find('"floor":', m.end()); k = md.find(']', j)
            return re.findall(r'"([^"]*)"', md[j + 8:k + 1])

for key in keys:
    rows = rows_of(key)
    check(rows is not None, 'no map %s' % key)
    if rows is None:
        continue
    ch = np.array([list(r) for r in rows])
    open_ = ~np.isin(ch, list(bake_floor.SOLID)) & (ch != '~')
    for d in doors:
        if d[0] == key:
            open_[d[2]:d[2] + d[4], d[1]:d[1] + d[3]] = False
    lab, n = label(open_)
    seen = set()
    for i in range(1, n + 1):
        cs, cnt = np.unique(ch[lab == i], return_counts=True)
        main = str(cs[np.argmax(cnt)])
        check(main in kinds, '%s: a room laid with %r, not one of ROOM_KINDS' % (key, main))
        check(main not in seen, '%s: two rooms laid with %r' % (key, main))
        seen.add(main)
        for c in cs:
            check(room_of.get(str(c)) == main, '%s: floor %r in the %r room, ROOM_OF says %r' % (key, str(c), main, room_of.get(str(c))))
    wm_path = os.path.join(ROOT, 'art', 'lunar', 'wallmap_%s.png' % key)
    check(os.path.exists(wm_path), 'no wall map for %s (run tools/build.py)' % key)
    if os.path.exists(wm_path):
        wm = np.asarray(Image.open(wm_path).convert('RGBA'))
        walls = Image.open(os.path.join(ROOT, 'art', 'lunar', 'walls_%s.png' % key))
        check(wm.shape[1::-1] == walls.size, '%s wall map %s, walls %s' % (key, wm.shape[1::-1], walls.size))
        papered = wm[..., 3] > 127
        rooms = np.round(wm[..., 2][papered] / 32.0).astype(int)
        check(papered.sum() > 1000, '%s: hardly any wall to paper (%d px)' % (key, papered.sum()))
        check(rooms.min() >= 1 and rooms.max() <= len(kinds), '%s: papered pixels outside the rooms' % key)
        for r_ in set(rooms.tolist()):
            check(kinds[r_ - 1] in seen, '%s: wall map room %r has no floor' % (key, kinds[r_ - 1]))

if bad:
    print('\n'.join(bad))
    sys.exit(1)
print('Wallpaper OK (%d papers, %d floors, %d flat maps)' % (len(papers), len(floors), len(keys)))
