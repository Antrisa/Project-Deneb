"""Check final serialized map data, including post-build corner processing."""
import ast
from pathlib import Path
from collections import deque
p=Path(__file__).resolve().parents[1]
d={}
import re, json
source=(p/'scripts/map_data.gd').read_text()
parts=re.split(r'^const (\w+) = ',source,flags=re.M)
for i in range(1,len(parts),2):
    try:d[parts[i]]=ast.literal_eval(parts[i+1].strip())
    except (ValueError,SyntaxError):pass
a=d['AREAS']['main'];f=a['floor'];o=a['obj']
def walk(x,y):return 0<=y<len(f) and 0<=x<len(f[0]) and f[y][x] not in d['SOLID_FLOOR'] and (o[y][x]==' ' or o[y][x] in d['OPEN_OBJ'])
q=deque([(115,108)]);seen=set(q)
while q:
    x,y=q.popleft()
    for n in ((x+1,y),(x-1,y),(x,y+1),(x,y-1)):
        if n not in seen and walk(*n):seen.add(n);q.append(n)
for x,y,to,tx,ty in a['warps']:
    assert (x,y) in seen, ('unreachable door',to,x,y)
    ar=d['AREAS'][to]
    assert ar['floor'][ty][tx] not in d['SOLID_FLOOR'],('blocked destination',to)
for ar in d['AREAS'].values():
    for x,y,to,tx,ty in ar['warps']:
        if to=='main':assert (tx,ty) in seen,('blocked return',tx,ty)
for who,stops in d['SCHEDULES'].items():
    for e in stops:
        if e[1]=='main':assert (e[2],e[3]) in seen,('unreachable resident',who,e)
for who,days in d.get('SCHEDULE_DAYS',{}).items():
    for when,stops in days:
        for e in stops:
            if e[1]=='main':assert (e[2],e[3]) in seen,('unreachable resident on a special day',who,when,e)
print('PASS: final map doorways, return landings and resident stops are connected;',len(seen),'reachable concourse tiles.')
# The through streets now turn at block corners instead of crossing the
# residential bays diagonally. Test the exported tiles, independently of
# the generator, including props and the approaches to all four transfers.
def street(*corners):
    for (x,y),(u,v) in zip(corners,corners[1:]):
        assert x == u or y == v, ('diagonal',x,y,u,v)
        for tx in range(min(x,u), max(x,u)+1):
            for ty in range(min(y,v), max(y,v)+1):
                assert (tx,ty) in seen and walk(tx,ty), ('street obstruction',tx,ty)

# A complete loop outside the fountain, including the step by the armoury.
street((89,70),(137,70),(137,120),(134,120),(134,125),(89,125),(89,70))
for y in range(93,98):
    street((49,y),(111,y))
    street((119,y),(185,y))
street((115,20),(115,92))
street((115,98),(115,170))
# The two residential rows and their four links to the inner loop.
street((89,70),(88,70),(88,53),(137,53),(137,70))
street((89,125),(89,144),(141,144),(141,120),(137,120))
# District shortcuts, including the gap between Security and the bar.
street((78,95),(78,71),(89,71))
street((137,70),(138,70),(138,60),(156,60),(156,85),(164,85),(164,95))
street((76,95),(76,119),(89,119))
street((76,112),(66,112),(66,139),(88,139),(88,125))
street((163,95),(163,139),(141,139))
for x in (75,76,77):
    street((x,95),(x,119))
for x in (88,89):
    street((x,125),(x,144))
for x in (141,142):
    street((x,120),(x,144))
for x in (154,155,156):
    street((x,66),(x,85))
print('PASS: continuous block loop, transfer lanes, outer districts and all ten shortcut lanes.')
