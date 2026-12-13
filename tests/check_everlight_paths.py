"""Check the shipped Everlight floor, foreground, NPC stops and areas of interaction.

Run from the project folder with python3 tests/check_everlight_paths.py.
Walking uses the same solid floor and open object codes as main.gd.
All walkable tiles must connect to *one* arrival with either intact or
cleared roadblocks. Test the full width of each bridge and its landings.
"""
import ast
import json
import re
import sys
from collections import defaultdict, deque
from pathlib import Path

from PIL import Image

ROOT = Path(sys.argv[1] if len(sys.argv) > 1 else ".")
fails = []


def read(path):
    return (ROOT / path).read_text(encoding="utf-8")


def literal(text, key):
    match = re.search(r"^" + key + r" = ", text, re.M)
    return ast.literal_eval(text[match.end():text.index("\n}", match.end()) + 2])


md = read("scripts/map_data.gd")
main = read("scripts/main.gd")
el = read("tools/everlight.py")


def const(key):
    value = md.split("const " + key + " = ", 1)[1].split("\nconst ", 1)[0].strip()
    try:
        return json.loads(value)
    except ValueError:
        # AREAS and SCHEDULES have trailing commas.
        return ast.literal_eval(value)


SOLID = const("SOLID_FLOOR")
OPEN = const("OPEN_OBJ")
maps = const("AREAS")
areas = re.findall(r"'([a-z0-9_]+)': \(", re.search(r"^SIZE = \{(.*?)\}", el, re.M | re.S).group(1))
areas.append("springfarm")
outdoors = re.findall(r'"([a-z0-9_]+)"', re.search(r"const EVERLIGHT_OUTDOORS := \[(.*?)\]", main).group(1))
for a in areas:
    if a not in outdoors:
        fails.append(f"{a} missing from EVERLIGHT_OUTDOORS: wall faces would block the last row of bridges")


# The floor shader looks up a water mask by area name. An old river image
# left on a dry map can make the whole room ripple. All planes share the
# same origin and the same 24 art pixels per tile.
rooms = json.loads(read("tools/everlight_data/rooms.json"))["rooms"]
farm_data = json.loads(read("tools/everlight_data/spring_rooms.json"))
rooms.extend(farm_data["rooms"])
for a in areas + [room["key"] for room in rooms]:
    floor = maps[a]["floor"]
    expected = (len(floor[0]) * 24, len(floor) * 24)
    tiles = read(f"tools/everlight_data/{a}_tiles.txt")
    wet = "w" in tiles or "~" in tiles
    mask = ROOT / f"art/lunar/watermask_{a}.png"
    if wet != mask.is_file():
        fails.append(f"{a} has {'missing' if wet else 'unexpected'} water mask")
    layers = [f"floor_{a}", f"walls_{a}", f"walls_{a}_top"]
    if mask.is_file():
        layers.append(mask.stem)
    for layer in layers:
        with Image.open(ROOT / f"art/lunar/{layer}.png") as image:
            if image.size != expected:
                fails.append(f"{layer} is {image.size}, expected {expected}")


def ok(a, pos):
    x, y = pos
    fl, ob = maps[a]["floor"], maps[a]["obj"]
    return (0 <= y < len(fl) and 0 <= x < len(fl[0]) and fl[y][x] not in SOLID
            and (ob[y][x] == " " or ob[y][x] in OPEN))


def neighbours(p):
    x, y = p
    return ((x+1,y), (x-1,y), (x,y+1), (x,y-1))


def reach(tiles, start):
    if start not in tiles:
        return set()
    seen, q = {start}, deque([start])
    while q:
        for n in neighbours(q.popleft()):
            if n in tiles and n not in seen:
                seen.add(n)
                q.append(n)
    return seen


def rectangles(path, name):
    src = read("scripts/" + path + ".gd").split("const " + name + " := {", 1)[1].split("\n}", 1)[0]
    result = set()
    for section in re.split(r'^\s*"(\w+)":', src, flags=re.M)[1:]:
        if section in maps:
            key = section
            continue
        for kind, coords in re.findall(r'(?:"(bramble|boulders)",\s*)?Rect2i\(([\d, ]+)\)', section):
            result.add((key, kind or "log", *map(int, coords.split(","))))
    return result


runtime = rectangles("fallen_log", "SITES") | rectangles("roadblock", "ROADBLOCKS")
plan = literal(read("tools/dev/everlight/plan_nightdeep.py"), "OBSTACLES")
expected = set()
for a, obstacles in plan.items():
    for kind,x,y,*size in obstacles:
        if kind in ("log","vlog"):
            w,h = (size[0],1) if kind == "log" else (1,size[0])
            expected.add((a,"log",x,y,w,h))
        elif kind != "stone":
            expected.add((a,kind,x,y,size[0]-x,size[1]-y))
different = expected ^ {r for r in runtime if r[0] in plan}
if different:
    fails.append(f"art and runtime obstacle mismatch: {different}")

blocked = defaultdict(set)
for a,kind,x,y,w,h in sorted(runtime):
    tiles = {(tx,ty) for ty in range(y,y+h) for tx in range(x,x+w)}
    if tiles & blocked[a] or not all(ok(a,t) for t in tiles):
        fails.append(f"{a}: obstructed {kind} site at {(x,y)} after clearing")
    blocked[a] |= tiles

world = const("TIDELIGHT")
sun = const("SUNWARD")
arrive = defaultdict(list)
arrive["tidelight"].append(tuple(world["landing"]))
arrive[sun["gate_area"]].append(tuple(sun["gate"]))
for a in areas:
    for x,y,dest,u,v in maps[a]["warps"]:
        if not ok(dest, (u,v)):
            fails.append(f"{a} -> {dest}: blocked destination {(u,v)}")
        if dest in areas:
            arrive[dest].append((u,v))
        if not any(r[2] == a for r in maps[dest]["warps"]):
            fails.append(f"{a}: no return from {dest}")
        if dest.startswith("el_"):
            for exit_x,exit_y,_,u,v in maps[dest]["warps"]:
                arrive[a].append((u,v))
                if abs(x-u)>1 or not y < v <= y+3:
                    fails.append(f"{dest} returns to {(u,v)} away from its door at {(x,y)}")

paths = {}
bridges = 0
lanes_checked = 0
for a in areas:
    fl = maps[a]["floor"]
    open_tiles = {(x,y) for y,row in enumerate(fl) for x in range(len(row)) if ok(a,(x,y))}
    if not arrive[a]:
        fails.append(f"{a}: nothing leads into this area")
        continue
    start = arrive[a][0]
    for state,tiles in (("cleared",open_tiles),("intact",open_tiles-blocked[a])):
        seen = reach(tiles,start)
        if tiles-seen:
            fails.append(f"{a}: {len(tiles-seen)} stranded tiles from {start}, {state}: {sorted(tiles-seen)[:8]}")
    paths[a] = seen
    for p in arrive[a]:
        if p not in seen:
            fails.append(f"{a}: blocked arrival at {p}")
    for x,y,dest,_,_ in maps[a]["warps"]:
        if (x,y) not in seen or not any(n in seen for n in neighbours((x,y))):
            fails.append(f"{a}: inaccessible warp to {dest} at {(x,y)}")
    br = {(x,y) for y,row in enumerate(fl) for x,c in enumerate(row) if c == "p"}
    while br:
        comp = reach(br, min(br))
        br -= comp
        xs, ys = zip(*comp)
        x0,x1,y0,y1 = min(xs),max(xs),min(ys),max(ys)
        if a == "springfarm" and (x0,y0) == (44,19):
            # The open end of the jetty is for casting. Both rows
            # must meet a full two tiles of dry path on the west.
            if len(comp) != 8 or (x1,y1) != (47,20):
                fails.append("springfarm: broken fishing dock")
            if any(fl[y][42:49] != "uuppppY" for y in (19,20)):
                fails.append("springfarm: fishing dock disconnected from path or water")
            continue
        bridges += 1
        if x1-x0 >= y1-y0:
            lanes = [[(x,y) for x in range(x0-1,x1+2)] for y in range(y0,y1+1)]
        else:
            lanes = [[(x,y) for y in range(y0-1,y1+2)] for x in range(x0,x1+1)]
        if len(lanes)<3 or len(comp) != (x1-x0+1)*(y1-y0+1):
            fails.append(f"{a}: broken or narrow bridge at {(x0,y0)}")
        for lane in lanes:
            lanes_checked += 1
            if not all(t in seen for t in lane):
                fails.append(f"{a}: blocked lane {lane[0]} to {lane[-1]}")

if bridges != 13 or lanes_checked != 39:
    fails.append(f"expected 13 bridges with 39 lanes, found {bridges} and {lanes_checked}")

growing = {(x,y) for x0,y0,x1,y1 in farm_data["fields"]+farm_data["meadows"]
           for y in range(y0,y1) for x in range(x0,x1)}
soil = {(x,y) for y,row in enumerate(maps["springfarm"]["floor"])
        for x,c in enumerate(row) if c == "a"}
if soil != growing or not soil.issubset(paths["springfarm"]):
    fails.append("springfarm: inaccessible, extra or missing soil")
if any(tile in reach(paths["tidelight"]-{(8,4),(9,4)},tuple(world["landing"]))
       for tile in [(8,0),(9,0)]):
    fails.append("village: can bypass the broken gate")
if any(t not in paths["springfarm"] for t in [(26,22),(66,23),(61,11),(62,18),(47,19),(47,20)]):
    fails.append("springfarm: blocked porch, stairs or jetty")


# Count body and face separately so being half-hidden in two different
# places does not average out. Pixel (12,18) is the runtime foot pivot.
top = {a: Image.open(ROOT / f"art/lunar/walls_{a}_top.png").getchannel("A") for a in areas}
owners = defaultdict(set)


def spot(a, x, y, label, solid=False):
    if a not in areas:
        return
    if solid:
        if (x,y) in paths[a] or not any(p in paths[a] for p in neighbours((x,y))):
            fails.append(f"{a}: {label} has a missing or inaccessible trunk at {(x,y)}")
    elif (x,y) not in paths[a]:
        fails.append(f"{a}: {label} cannot stand on {(x,y)}")
    owners[a,x,y].add(label)
    for dy in (-20,-2):
        left, upper = 24*x+5, 24*y+dy
        body = top[a].crop((left, upper, left+14, upper+18))
        if sum(body.histogram()[128:]) > 14*18*.2:
            fails.append(f"{a}: {label} under the canopy at {(x,y)}")
            break


for kind,a,x,y in const("TREES"):
    spot(a,x,y,kind,True)
    # Live trees (standing frame on the left) are y-sorted over the
    # player, so they need testing as well as the baked crowns.
    tree = Image.open(ROOT / f"art/lunar/tree_{kind}.png").getchannel("A")
    width = tree.width//2
    crown = tree.crop((0,0,width,tree.height))
    origin = (24*x+12-width//2, 24*(y+1)-tree.height+4)
    top[a].paste(255, origin, crown)
for kind,a,x,y,*_ in const("ENEMIES"):
    spot(a,x,y,kind)
for kind,name,verb,a,(u,v),r in const("THINGS"):
    if kind == "forage":
        spot(a,u//16,v//16,name)
for name,(a,slots,facing) in world["visits"].items():
    for i,(x,y) in enumerate(slots):
        spot(a,x,y,f"visit {name} #{i}")
names = ("apron stream_bar stream_bank green fire stall saw_shed allotments "
         "cedar_rise beacon meadow lake_shore flower_hill")
if set(world["visits"]) != set(names.split()):
    fails.append("check the 13 visit names in TidelightVisits")
for group in ("SCHEDULES","SCHEDULES_ALT","SCHEDULE_DAYS"):
    for npc,entries in const(group).items():
        variants = [row[1] for row in entries] if group == "SCHEDULE_DAYS" else [entries]
        for stops in variants:
            for minute,a,x,y,*_ in stops:
                spot(a,x,y,npc)
for position,names in owners.items():
    if len(names)>1:
        fails.append(f"{position} shared by {sorted(names)}")

# The six named approaches are part of gameplay, not generic instanced
# building centres. In particular Corvin has a ladder beside his stall.
doors = json.loads(read("tools/everlight_data/rooms.json"))["doors"]
warps = {(x,y,dest) for x,y,dest,_,_ in maps["tidelight"]["warps"] if dest.startswith("el_")}
entrances = {(x,d["row"],"el_"+owner) for owner,d in doors.items() for x in d["tiles"]}
if len(doors) != 6 or entrances != warps:
    fails.append(f"thresholds do not match warps: {entrances ^ warps}")
for x,y,dest in entrances:
    if (x,y+1) not in paths["tidelight"]:
        fails.append(f"blocked steps at {dest}")

# All ten seats have to be usable, including Artie's Friday seat and
# the two other places the visiting crew rotate through at dinner.
seats = {(x,y) for x in (74,75,76) for y in (27,31)} | {(x,y) for x in (73,77) for y in (29,30)}
for x,y in seats:
    if not owners.get(("tidelight",x,y)):
        fails.append(f"no assigned seat at {(x,y)}")
for a,positions in {
    "tidelight": [(52,47),(55,47),(54,41),(62,42),(56,51),(57,46),(51,21),(51,23)],
    "warden": [(22,13),(24,26),(23,27)],
    "nightfall": [(4,26),(4,27)],
    "sunward": [(9,28),(32,28),(35,28),(89,19)]
}.items():
    for p in positions:
        if p not in paths[a]:
            fails.append(f"{a}: blocked story or interaction tile at {p}")

# All foundations should sit on land. The same fixed furnishing cannot
# claim a tile twice, or block a building's threshold.
occupied = {}
terrain = read("tools/everlight_data/tidelight_tiles.txt").splitlines()
for item in json.loads(read("tools/everlight_data/tidelight_placed.json")):
    name = item["name"]
    x,y = (v/24 for v in item["foot"])
    w,h = item["w"]/24, item["h"]/24
    left,right = int(x-w/2+.5),int(x+w/2-.5)
    start,end = int(y-h*.55),int(y-.6)
    if name == "mast":
        left,right,start,end = int(x-.5),int(x),int(y)-1,int(y)-1
    for yy in range(start,end+1):
        for xx in range(left,right+1):
            if (xx,yy) in occupied:
                fails.append(f"{name} overlaps building at {(xx,yy)}")
            occupied[xx,yy] = name
for item in json.loads(read("tools/everlight_data/tidelight_solid.json")):
    for x,y in item["tiles"]:
        if (x,y) in occupied or (x,y) in paths["tidelight"]:
            fails.append(f"{item['name']} overlaps or lacks collision at {(x,y)}")
        occupied[x,y] = item["name"]
for (x,y),item in occupied.items():
    if terrain[y][x] in "w~Frk":
        fails.append(f"{item} over water, rock or canopy at {(x,y)}")

if fails:
    print("\n".join(sorted(set(fails))))
    sys.exit(1)
print(f"Everlight paths OK ({len(areas)} sectors, {bridges} bridges, {lanes_checked} lanes, "
      f"{len(runtime)} removable obstacles, {len(owners)} standing places and spawns)")
