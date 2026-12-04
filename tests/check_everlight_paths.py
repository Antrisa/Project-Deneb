"""Can you walk everywhere you should on Everlight (4 Dec)? Without Godot, from the built maps (scripts/map_data.gd).

Zachary, 3 and 4 Dec: the bridges "were glitchy, I couldn't walk on the bottom half of them", and the northwest
islet couldn't be reached. The cause was the station's wall-face rule (main.gd wall_face_at: a walkable tile with
something solid below it counts as the front of a wall), which outdoors turned the bottom row of every bridge into
a wall. Everlight's open-air sectors are exempt (main.gd EVERLIGHT_OUTDOORS). This checks:

- every Everlight sector (tools/everlight.py SIZE) is in EVERLIGHT_OUTDOORS, so no wall faces there;
- every bridge can be crossed end to end along each of its rows (or columns);
- every path and bridge tile can be reached from where you arrive in the sector;
- every way out (warp) can be reached, and every arrival tile is walkable.

Run from the project folder: python3 tests/check_everlight_paths.py
"""
import json
import re
import sys
from collections import deque

ROOT = sys.argv[1] if len(sys.argv) > 1 else "."
fails = []


def read(path):
    with open(f"{ROOT}/{path}", encoding="utf-8") as f:
        return f.read()


md = read("scripts/map_data.gd")
main = read("scripts/main.gd")
el = read("tools/everlight.py")
SOLID = re.search(r'const SOLID_FLOOR = "(.*)"', md).group(1)
OPEN = re.search(r'const OPEN_OBJ = "(.*)"', md).group(1)
sizes = re.search(r"^SIZE = \{(.*?)\}", el, re.M | re.S).group(1)
areas = re.findall(r"'([a-z0-9_]+)': \(", sizes)
outdoors = re.findall(r'"([a-z0-9_]+)"', re.search(r"const EVERLIGHT_OUTDOORS := \[(.*?)\]", main).group(1))
for a in areas:
    if a not in outdoors:
        fails.append(f"{a} isn't in main.gd EVERLIGHT_OUTDOORS: its bridges and banks would get wall faces")


def area_block(a):
    i = md.index('"%s": {' % a)
    return i


def rows(a, key):
    i = area_block(a)
    k = md.index('"%s": [' % key, i)
    e = md.index("\n\t]", k)
    return [json.loads('"%s"' % r) for r in re.findall(r'"((?:[^"\\]|\\.)*)"', md[k + len(key) + 4:e])]


def warps(a):
    i = area_block(a)
    m = re.search(r'"warps": (\[.*?\]\]|\[\])', md[i:i + 400000])
    return json.loads(m.group(1)) if m else []


def ok(fl, ob, x, y):
    return 0 <= y < len(fl) and 0 <= x < len(fl[0]) and fl[y][x] not in SOLID and (ob[y][x] == " " or ob[y][x] in OPEN)


def reach(fl, ob, start):
    seen, q = {start}, deque([start])
    while q:
        x, y = q.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            n = (x + dx, y + dy)
            if n not in seen and ok(fl, ob, *n):
                seen.add(n)
                q.append(n)
    return seen


# where you arrive in each sector: the far end of any warp leading into it
arrive = {}
for a in areas:
    for w in warps(a):
        arrive.setdefault(w[2], []).append((int(w[3]), int(w[4])))
landing = re.search(r"^LANDING = \((\d+), (\d+)\)", el, re.M)
arrive.setdefault("tidelight", []).append((int(landing.group(1)), int(landing.group(2))))

bridges = 0
for a in areas:
    fl, ob = rows(a, "floor"), rows(a, "obj")
    starts = arrive.get(a, [])
    if not starts:
        fails.append(f"{a}: nothing leads into it")
        continue
    for s in starts:
        if not ok(fl, ob, *s):
            fails.append(f"{a}: you arrive on a tile you can't stand on {s}")
    seen = set()
    for s in starts:
        if ok(fl, ob, *s):
            seen |= reach(fl, ob, s)
    for w in warps(a):
        x, y = int(w[0]), int(w[1])
        if not any((x + dx, y + dy) in seen for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1))):
            fails.append(f"{a}: the way to {w[2]} at ({x}, {y}) can't be reached")
    lost = [(x, y) for y, r in enumerate(fl) for x, c in enumerate(r) if c in "up" and ok(fl, ob, x, y) and (x, y) not in seen]
    if lost:
        fails.append(f"{a}: {len(lost)} path tiles can't be reached, e.g. {lost[:5]}")
    # bridges: floor 'p'; each must be crossable end to end along every row (or column)
    br = {(x, y) for y, r in enumerate(fl) for x, c in enumerate(r) if c == "p"}
    done = set()
    for t in sorted(br):
        if t in done:
            continue
        comp, q = {t}, deque([t])
        while q:
            x, y = q.popleft()
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                n = (x + dx, y + dy)
                if n in br and n not in comp:
                    comp.add(n)
                    q.append(n)
        done |= comp
        bridges += 1
        xs, ys = [x for x, _ in comp], [y for _, y in comp]
        x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
        if x1 - x0 >= y1 - y0:
            lanes = [[(x, y) for x in range(x0 - 1, x1 + 2)] for y in range(y0, y1 + 1)]
        else:
            lanes = [[(x, y) for y in range(y0 - 1, y1 + 2)] for x in range(x0, x1 + 1)]
        for lane in lanes:
            if not all(ok(fl, ob, *c) for c in lane):
                fails.append(f"{a}: the bridge at ({x0}, {y0})-({x1}, {y1}) can't be crossed along {lane[0]}-{lane[-1]}")

if fails:
    print("\n".join(fails))
    sys.exit(1)
print(f"Everlight paths OK ({len(areas)} sectors, {bridges} bridges)")
