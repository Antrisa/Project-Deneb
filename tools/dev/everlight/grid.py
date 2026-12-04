# Reads the flat-colour sector plans into tile grids.
import os
from PIL import Image
from collections import Counter
import json, sys
C = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'plans') + '/'
# class codes
F,G0,G1,G2,P,W,K,R,S,N0,N1,H,FL,BR,X,FALL,STAIR,M='F','g','h','i','p','w','k','r','s','n','m','d','f','b','?','~','=','#'
# F forest, g/h/i grass level0/1/2, p path, w water, k cliff face, r mountain rock,
# s ravine stone, n night ground, m warden stone, d dark hollow, f flower hill, b bridge, ? unknown, ~ falls, = stair
SECT={
 'everlight':dict(file='Everlight_Falls_Terraces.png',ox=48,oy=139,ts=8,w=192,h=120,pal={
   (55,83,70):F,(120,126,104):R,(172,175,120):G0,(116,105,86):K,(133,150,100):'t',(239,207,147):P,
   (101,110,112):S,(86,143,149):W,(197,189,138):G1,(208,201,154):G2,(52,76,64):X,(80,106,119):'B',
   (136,91,68):'M',(144,95,66):BR,(212,233,220):FALL,(250,241,205):X,(124,82,112):'V'}),
 'upperlake':dict(file='Upper_Lake_Island_Loop.png',ox=42,oy=134,ts=12.0114,w=88,h=64,pal={
   (64,93,73):F,(174,181,130):G0,(84,148,148):W,(199,191,133):FL,(239,207,149):P,(53,77,67):X,
   (153,132,95):K,(192,146,97):BR,(143,101,70):BR,(118,84,63):BR,(204,140,116):FL,(235,200,121):FL,
   (220,240,216):FALL,(255,244,218):X,(187,188,129):X}),
 'timber':dict(file='Timber_Reach_and_Nightfall_Forest.png',ox=44,oy=186,ts=10.01,w=96,h=56,pal={
   (62,90,72):F,(166,172,120):G0,(187,194,140):G1,(234,205,150):P,(97,94,84):K,(100,141,137):W,
   (255,243,207):X,(73,57,52):X}),
 # the Warden's Hollow (3 Dec): drawn in code by plan_warden.py, in Nightfall's colours
 'warden':dict(file='Warden_Hollow.png',ox=0,oy=0,ts=10,w=44,h=32,pal={
   (51,69,63):F,(115,126,119):N0,(203,181,159):P,(150,144,141):N1,(65,78,80):H}),
 # the deep Nightfall sectors (4 Dec): drawn in code by plan_nightdeep.py, in Nightfall's colours
 'nightfall2':dict(file='Nightfall_Ravines.png',ox=0,oy=0,ts=10,w=80,h=40,pal={
   (51,69,63):F,(115,126,119):N0,(203,181,159):P,(150,144,141):N1,(65,78,80):H}),
 'nightfall3':dict(file='Nightfall_Seams.png',ox=0,oy=0,ts=10,w=56,h=60,pal={
   (51,69,63):F,(115,126,119):N0,(203,181,159):P,(150,144,141):N1,(65,78,80):H,(86,143,149):W,(97,94,84):K,
   (212,233,220):FALL}),
 'nightfall4':dict(file='Nightfall_Approach.png',ox=0,oy=0,ts=10,w=48,h=64,pal={
   (51,69,63):F,(115,126,119):N0,(203,181,159):P,(150,144,141):N1,(65,78,80):H}),
 'nightfall':dict(file='Timber_Reach_and_Nightfall_Forest.png',ox=44,oy=872,ts=10.01,w=96,h=56,pal={
   (51,69,63):F,(115,126,119):N0,(203,181,159):P,(150,144,141):N1,(65,78,80):H,(67,82,86):H,(97,94,84):K,
   (255,243,207):X,(73,57,52):X}),
}
def near(c,pal):
    best=None;bd=1e9
    for k,v in pal.items():
        d=sum((a-b)**2 for a,b in zip(c,k))
        if d<bd: bd=d;best=v
    return best if bd<900 else X
def read(name):
    s=SECT[name]; im=Image.open(C+s['file']).convert('RGB'); px=im.load()
    g=[]
    for ty in range(s['h']):
        row=[]
        for tx in range(s['w']):
            cnt=Counter()
            for dy in (0.3,0.5,0.7):
                for dx in (0.3,0.5,0.7):
                    x=int(s['ox']+(tx+dx)*s['ts']); y=int(s['oy']+(ty+dy)*s['ts'])
                    cnt[near(px[x,y],s['pal'])]+=1
            row.append(cnt.most_common(1)[0][0])
        g.append(row)
    return g
if __name__=='__main__':
    for n in sys.argv[1:]:
        g=read(n)
        print(n); print('\n'.join(''.join(r) for r in g))
