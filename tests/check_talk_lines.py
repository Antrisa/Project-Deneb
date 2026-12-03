"""Checks the everyday talk lines and the married lines (2 Dec), without Godot.

- A "repeat" line's place tag ("@work ", "@<area> ") names work or a real area.
- NpcData.AREA_TALK, AREA_SKIP and OFF_DUTY name real areas and residents.
- Every romance candidate has married lines (scripts/spouse_data.gd) for every situation, and the items they hand
  over are real items.
- Vzz'ket's guard post (main.gd GUARD_POSTS) is a stop in his day.
- Every date goes somewhere real, gives real things, and every spouse has lines for it.
- No line is longer than the dialogue box takes.

Run from the project folder: python3 tests/check_talk_lines.py
"""
import re
import sys

ROOT = sys.argv[1] if len(sys.argv) > 1 else "."
MAX_LEN = 150
fails = []


def read(path):
    with open(f"{ROOT}/{path}", encoding="utf-8") as f:
        return f.read()


npc = read("scripts/npc_data.gd")
spouse = read("scripts/spouse_data.gd")
items = read("scripts/item_data.gd")
maps = read("scripts/map_data.gd")
main = read("scripts/main.gd")

areas = set(re.findall(r'^"([A-Za-z0-9_]+)": \{', maps[maps.index("const AREAS"):], re.M))
item_ids = set(re.findall(r'^\t"([a-z0-9_]+)": \{"name"', items, re.M))
people_block = npc[npc.index("const PEOPLE"):npc.index("const FAREWELLS")]
people = set(re.findall(r'^\t"([^"]+)": \{$', people_block, re.M))


def strip(line):
    line = re.sub(r"^@\S+ ", "", line)
    return re.sub(r"\[(happy|sad|surprised|love|angry)\] ?", "", line)


# Place tags on the "repeat" lines.
for m in re.finditer(r'\n\t"([^"]+)": \{(.*?)\n\t\},', people_block, re.S):
    who, body = m.groups()
    rep = body[body.index('"repeat"'):]
    lines = re.findall(r'^\t\t\t"(.*)",?$', rep, re.M)
    free = 0
    for line in lines:
        if line.startswith("@"):
            tag = line.split(" ", 1)[0][1:]
            if tag != "work" and tag not in areas:
                fails.append(f"{who}: unknown place tag @{tag}")
        else:
            free += 1
        if len(strip(line)) > MAX_LEN:
            fails.append(f"{who}: line too long: {line[:60]}...")
    if free == 0:
        fails.append(f"{who}: every repeat line is tied to a place; give them one that isn't")

# The off-duty and area lines.
off = npc[npc.index("const OFF_DUTY"):]
for who in re.findall(r'^\t"([^"]+)": \[$', off[:off.index("const AREA_TALK")], re.M):
    if who not in people:
        fails.append(f"OFF_DUTY: no resident {who}")
talk = off[off.index("const AREA_TALK"):off.index("const AREA_SKIP")]
for area in re.findall(r'^\t"([a-z0-9_]+)": \[$', talk, re.M):
    if area not in areas:
        fails.append(f"AREA_TALK: no area {area}")
skip = off[off.index("const AREA_SKIP"):]
for area in re.findall(r'"([a-z0-9_]+)": \[', skip):
    if area not in areas:
        fails.append(f"AREA_SKIP: no area {area}")
for line in re.findall(r'^\t\t"(.*)",$', off[:off.index("const AREA_SKIP")], re.M):
    if len(strip(line)) > MAX_LEN:
        fails.append(f"off-duty line too long: {line[:60]}...")

# Married lines.
romance = re.search(r"^const ROMANCE := \[(.*?)\]", main, re.M)
romance = re.findall(r'"([^"]+)"', romance.group(1)) if romance else []
if len(romance) < 11:
    fails.append(f"main.gd ROMANCE not found ({romance})")
lines_block = spouse[spouse.index("const LINES"):spouse.index("const ANY")]
spouses = {}
for m in re.finditer(r'\n\t"([^"]+)": \{(.*?)\n\t\},', lines_block, re.S):
    spouses[m.group(1)] = m.group(2)
KEYS = ["morning", "evening", "work", "out", "breakfast", "gift", "water", "anniversary", "hurt", "late", "missed"]
for who in romance:
    body = spouses.get(who)
    if body is None:
        fails.append(f"spouse_data: no married lines for {who}")
        continue
    for k in KEYS:
        if f'"{k}":' not in body:
            fails.append(f"spouse_data: {who} has no {k}")
    g = re.search(r'"gift": \["([a-z0-9_]+)", (\d+), "(.*)"\]', body)
    if not g or g.group(1) not in item_ids:
        fails.append(f"spouse_data: {who}'s gift isn't a real item")
    for line in re.findall(r'"((?:[^"\\]|\\.)*)"', body):
        if len(strip(line)) > MAX_LEN:
            fails.append(f"spouse_data: {who}: line too long: {line[:60]}...")
for who in spouses:
    if who not in romance:
        fails.append(f"spouse_data: {who} isn't a romance candidate")
for dish in re.findall(r'"([a-z0-9_]+)"', re.search(r"const BREAKFASTS := \[(.*?)\]", spouse).group(1)):
    if dish not in item_ids:
        fails.append(f"spouse_data: breakfast {dish} isn't a real item")

# Dates: every date's place is a real area, its rewards real, and every spouse has a line for each and a favourite.
dates_block = spouse[spouse.index("const DATES"):spouse.index("const FAVOURITE :=")]
dates = re.findall(r'^\t"([a-z_]+)": \{$', dates_block, re.M)
if len(dates) < 4:
    fails.append(f"spouse_data: DATES not found ({dates})")
for area in re.findall(r'"area": "([a-z0-9_]+)"', dates_block):
    if area not in areas:
        fails.append(f"DATES: no area {area}")
for item in re.findall(r'"item": \["([a-z0-9_]+)"', dates_block):
    if item not in item_ids:
        fails.append(f"DATES: {item} isn't a real item")
for skill in re.findall(r'"skill": \["([a-z]+)"', dates_block):
    if f'"{skill}": {{' not in read("scripts/skill_data.gd"):
        fails.append(f"DATES: no skill {skill}")
fav = dict(re.findall(r'"([^"]+)": "([a-z_]+)"', spouse[spouse.index("const FAVOURITE :="):spouse.index("const DATE_LINES")]))
date_lines = spouse[spouse.index("const DATE_LINES"):]
by_spouse = dict(re.findall(r'\n\t"([^"]+)": \{(.*?)\n\t\},', date_lines, re.S))
for who in romance:
    if fav.get(who) not in dates:
        fails.append(f"FAVOURITE: {who} has no favourite date")
    body = by_spouse.get(who, "")
    for k in ["ask", "favourite"] + dates:
        if f'"{k}":' not in body:
            fails.append(f"DATE_LINES: {who} has no {k}")
    for line in re.findall(r'"((?:[^"\\]|\\.)*)",?$', body, re.M):
        if len(strip(line)) > MAX_LEN:
            fails.append(f"DATE_LINES: {who}: line too long: {line[:60]}...")

# Vzz'ket's guard post is in his day.
post = re.search(r'const GUARD_POSTS := \{"Vzz\'ket": \["(\w+)", (\d+), (\d+)\]\}', main)
sched = re.search(r'^\t"Vzz\'ket": (.*)$', maps[maps.index("const SCHEDULES = {"):], re.M)
if not post or not sched or f'"{post.group(1)}", {post.group(2)}, {post.group(3)},' not in sched.group(1):
    fails.append("Vzz'ket's guard post isn't one of his stops")

if fails:
    print("\n".join(fails))
    sys.exit(1)
print(f"talk lines OK ({len(people)} residents, {len(spouses)} spouses, {len(dates)} dates)")
