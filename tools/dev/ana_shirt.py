# Ana: a shirt under her open jacket (the bare-skin strip down her chest becomes crimson, the colour of her collar).
import sys
from PIL import Image
SKIN={(249,197,155):(181,78,86),(225,163,120):(149,58,67),(170,125,103):(112,42,55),(135,92,79):(90,34,46)}
def comps(px,w,h,x0,y0):
    seen=set(); out=[]
    for y in range(h):
        for x in range(w):
            p=px[x0+x,y0+y]
            if p[3]==0 or p[:3] not in SKIN or (x,y) in seen: continue
            st=[(x,y)]; seen.add((x,y)); c=[]
            while st:
                a,b=st.pop(); c.append((a,b))
                for dx,dy in ((1,0),(-1,0),(0,1),(0,-1)):
                    n=(a+dx,b+dy)
                    if 0<=n[0]<w and 0<=n[1]<h and n not in seen:
                        q=px[x0+n[0],y0+n[1]]
                        if q[3]>0 and q[:3] in SKIN: seen.add(n); st.append(n)
            out.append(c)
    return out
def fix(path,fw,fh,out,log):
    im=Image.open(path).convert('RGBA'); px=im.load(); n=0
    for fy in range(im.height//fh):
        for fx in range(im.width//fw):
            cs=comps(px,fw,fh,fx*fw,fy*fh)
            if not cs: continue
            face=min(cs,key=lambda c:min(p[1] for p in c))
            fb=max(p[1] for p in face)
            for c in cs:
                if c is face: continue
                xs=[p[0] for p in c]; ys=[p[1] for p in c]
                wdt=max(xs)-min(xs)+1; hgt=max(ys)-min(ys)+1
                cx=sum(xs)/len(xs)
                if min(ys)>fb and max(ys)<fh*0.72 and abs(cx-fw/2)<fw*0.2 and hgt>=4 and hgt>=wdt:
                    for a,b in c:
                        p=px[fx*fw+a,fy*fh+b]; px[fx*fw+a,fy*fh+b]=SKIN[p[:3]]+(p[3],); n+=1
    im.save(out); print(log,path,n,'pixels')
for path,fw,fh in [('npc_ana.png',24,48),('npc_ana_act.png',36,48),('npc_ana_event.png',36,48)]:
    fix(sys.argv[1]+'/'+path,fw,fh,sys.argv[2]+'/'+path,'fixed')
