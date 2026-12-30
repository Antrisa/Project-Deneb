"""Echo Station. Stepped pressure blocks and spaced promenades inside a round hull."""
import math
from collections import deque

from station_layout import BAYS, RADIUS, ground
# Whole-tile terrace boundaries, mirrored through the fountain.
COURT_STEPS = [(103,73,111,74), (102,75,111,79),
               (104,80,111,81), (105,82,110,82)]
FORECOURT_HALF=6

def court_tile(x,y,side):
    if side < 0:
        x,y=230-x,190-y
    return any(left<=x<=right and top<=y<=bottom for left,top,right,bottom in COURT_STEPS)

def even_decks(rows):
    """One paving to an island. The old plan switched between the blue and
    the green deck in the middle of a court, without any edge between them."""
    import numpy as np
    from scipy import ndimage
    import bake_floor
    kind=bake_floor.promenade_tiles(np.array([[ord(c) for c in r] for r in rows]))
    islands,n=ndimage.label((kind==0)|(kind==2))
    for k in range(1,n+1):
        ys,xs=np.nonzero(islands==k)
        ch='a' if 2*sum(rows[y][x]=='a' for y,x in zip(ys,xs))>=len(ys) else 'i'
        for y,x in zip(ys,xs):rows[y][x]=ch

def rebuild(g):
    A,Area=g['A'],g['Area'];old=A['main'];cx,cy=115,95
    m=A['main']=Area('main','Community Concourse',231,191,'~');g['m']=m
    walk=g['WALK'];props=[];fronts=[];doors={};buildings=[];entries=[];things=[t for t in g['THINGS'] if t[3]!='main']
    def floor(x,y,ch='i'):
        if 0<=x<m.w and 0<=y<m.h:m.floor[y][x]=ch
    def rect(x0,y0,x1,y1,ch):
        for y in range(y0,y1+1):
            for x in range(x0,x1+1):floor(x,y,ch)
    def thing(kind,name,hint,x,y,r=28):things.append([kind,name,hint,'main',[x*16+8,y*16+8],r])
    ground(rect)
    exits=[('west',49,95,109,40),('east',185,95,2,46),('top',115,20,23,44),('eng',115,170,101,15)]
    for dest,x,y,tx,ty in exits:
        if x!=cx:rect(min(x,cx),cy-2,max(x,cx),cy+2,'a')
        else:rect(cx-2,min(y,cy),cx+2,max(y,cy),'a')
        # Enclosed access corridors continue through the lunar perimeter shell.
        if x==cx:
            for yy in range(min(y,cy),max(y,cy)+1):
                if abs(yy-cy)>RADIUS-1:
                    for xx in (cx-4,cx-3,cx+3,cx+4):floor(xx,yy,'#')
        else:
            for xx in range(min(x,cx),max(x,cx)+1):
                if abs(xx-cx)>RADIUS-1:
                    for yy in (cy-4,cy-3,cy+3,cy+4):floor(xx,yy,'#')
        if x!=cx:
            # The corridor runs into the next building, not into empty space: a block of roof beyond it.
            bx0,bx1=(x-9,x-1) if x<cx else (x+1,x+9)
            rect(bx0,cy-6,bx1,cy+6,'#')
        floor(x,y,'a');m.warps.append((x,y,dest,tx,ty))
        # The whole width of the corridor end takes you through, not only its middle tile.
        for k in ((-2,-1,1,2) if x!=cx else ()):
            wx,wy=(x+k,y) if x==cx else (x,y+k)
            m.warps.append((wx,wy,dest,tx,ty))
        for ar in A.values():
            if ar.key==dest:ar.warps=[(wx,wy,to,x+(1 if x<cx else -1 if x>cx else 0),y+(1 if y<cy else -1 if y>cy else 0)) if to=='main' else (wx,wy,to,dx,dy) for wx,wy,to,dx,dy in ar.warps]
        if dest in ('top','eng'):
            # Cabin sits beyond the public landing; south cabin faces inward/north.
            facing='S' if dest=='top' else 'N';dy=1 if facing=='S' else -1
            rect(x-3,y-4 if facing=='S' else y,x+3,y if facing=='S' else y+4,'#')
            floor(x,y,'a');fronts.append(['lift_'+dest,x,y,facing,7,5,'lift'])
            entries.append(['main',x,y,dest,tx,ty,facing,'Survey lift' if dest=='top' else 'Engineering lift',False])
            for wx,wy,to,dx,ddy in A[dest].warps:
                if to=='main':
                    A[dest].floor[wy][wx]='i'
                    entries.append([dest,wx,wy,'main',x,y+dy,'N' if dest=='top' else 'S','Concourse lift',False])
    Hf=FORECOURT_HALF
    # Use the structural bay plan for walks, transfers and blueprints.
    def bay(key,title,kind='shop'):
        x,y,facing=BAYS[key]
        w,h=(15,10) if facing=='S' else (10,13)
        return (key,title,x,y,facing,w,h,kind)
    shops=[bay('common','Community room','major'),bay('mess','Mess hall','major'),
           bay('fab','Manufacturing hub','major'),bay('medbay','Medbay','major'),
           bay('library','Library'),bay('weaver',"Sesska's textiles"),
           bay('bram',"Bram's supplies"),bay('bar',"Rusk's bar"),
           bay('furn',"Tobbin's workshop"),bay('armoury','Armoury')]
    homes=[bay('aptB','Residences B','home'),bay('aptA','Residences A','home'),
           bay('aptDoc','Family residences','home'),bay('aptSec','Security residences','home'),
           bay('aptEmpty','Residences C','home'),bay('aptMoog','Moogli residences','home')]
    offsets={'S':(0,1),'N':(0,-1),'W':(-1,0),'E':(1,0)}
    for key,title,x,y,facing,w,h,kind in shops+homes:
        ix,iy=offsets[facing]
        # Each facility has its own level forecourt.
        if kind=='major':
            # Square forecourt: the door is in the middle of its outer side.
            fy=y+iy*Hf
            for yy in range(fy-Hf,fy+Hf+1):
                for xx in range(x-Hf,x+Hf+1):
                    floor(xx,yy,'a')
        if facing in ('S','N'):
            x0,x1=x-w//2,x+w//2;y0,y1=(y-h+1,y) if facing=='S' else (y,y+h-1)
        else:
            x0,x1=(x,x+w-1) if facing=='W' else (x-w+1,x);y0,y1=y-h//2,y+h//2
        # A three-tile throat links each threshold to its through street.
        for step in range(0,5 if kind!='major' else 0):
            px,py=x+ix*step,y+iy*step
            for cross in (-1,0,1):floor(px+(cross if iy else 0),py+(cross if ix else 0),'p')
        src=next(w for w in old.warps if w[2]==key)
        m.warps.append((x,y,key,src[3],src[4]))
        A[key].warps=[(wx,wy,to,x+ix*2,y+iy*2) if to=='main' else (wx,wy,to,tx,ty) for wx,wy,to,tx,ty in A[key].warps]
        doors[key]=(x,y,'1',x+ix*2,y+iy*2);g['MAP_PARENT'][key]=['main',x+ix*2,y+iy*2]
        buildings.append([key,title,x0,y0,w,h]);fronts.append([key,x,y,facing,w,h,kind])
        entries.append(['main',x,y,key,src[3],src[4],facing,title,False])
        m.zones.append([title,x0-3,y0-3,x1+3,y1+3])
        # Room exits also require opening a door, so locking works consistently.
        for wx,wy,to,tx,ty in A[key].warps:
            if to=='main':entries.append([key,wx,wy,to,tx,ty,'N','Exit to promenade',False])
    # The hollow corners outside the hull ribs are part of the roof,
    # never sections of public deck. Close any gaps cut off by a bay.
    seen={(115,105)}
    q=deque(seen)
    while q:
        xx,yy=q.popleft()
        for ax,ay in ((0,-1),(0,1),(1,0),(-1,0)):
            z=(xx+ax,yy+ay)
            if z not in seen and m.floor[z[1]][z[0]] in walk:
                q.append(z);seen.add(z)
    for yy,row in enumerate(m.floor):
        for xx,ch in enumerate(row):
            if ch in walk and (xx,yy) not in seen:
                floor(xx,yy,'#')

    # ------------------------------------------------------------------ props, placed by rule
    # Every kind of prop has one size and one solid depth: (width, height, solid rows from the bottom).
    # x,y is the top-left tile of that footprint; the picture stands on its bottom edge, centred.
    SIZES={'bench':(3,2,1),'bench_s':(2,2,1),'bench_n':(2,2,1),'bench_e':(1,3,2),'bench_w':(1,3,2),
           'waiting_seat':(3,2,1),'table':(3,2,1),'cafe_table':(2,2,1),'chess':(2,2,1),'hologame':(2,2,1),
           'chair_e':(1,2,0),'chair_w':(1,2,0),'chair_s':(1,2,0),'chair_n':(1,2,0),
           'flowers':(4,2,2),'plants':(3,2,1),'hydroponics':(3,2,1),'water_tank':(2,2,1),'books':(2,2,1),
           'front_weaver_3':(3,2,1),'front_weaver_4':(3,2,1),'seed_rack':(2,2,1),'market_counter':(3,2,1),'cargo':(2,2,1),
           'trolley':(2,2,1),'workbench':(3,2,1),'medical':(2,3,1),'terminal':(1,2,1),'mailbox':(1,2,1),
           'telescope':(2,3,1),'market_canopy':(4,4,0),
           # Promenade Art Pack 5: back views, shop pieces, street furniture, garden and games extras
           'terminal_n':(1,2,1),'mailbox_n':(1,2,1),'books_n':(2,2,1),'medical_n':(2,3,1),'workbench_n':(3,2,1),
           'market_counter_n':(3,2,1),'waiting_seat_n':(3,2,1),'waiting_seat_e':(1,3,2),'waiting_seat_w':(1,3,2),
           'lamp_post':(1,2,1),'tree_tub':(1,2,1),'bollard_light':(1,1,1),'bin':(1,1,1),'drinking_fountain':(1,2,1),
           'signpost':(1,2,1),'banner_pole':(1,2,1),'kiosk':(3,3,2),'planter_long':(4,2,1),'play_piece':(3,2,1),
           'garden_tools':(2,2,1),'bird_bath':(1,2,1),'scoreboard':(2,3,1),'arcade':(1,3,1),'bar_table':(1,2,1),'bar_stool':(1,2,1),
           'garden_arch':(3,3,1)}
    for shop_ in ('bar','bram','library','weaver','furn','armoury','mess','common','medbay','fab'):
        SIZES['front_%s_1'%shop_]=SIZES['front_%s_2'%shop_]=(3,3,1)
    FRONT_TITLES={'bar':("Rusk's kegs","Rusk's mug sign"),'bram':('Salvage bins','Hanging scale'),
                  'library':('Outdoor bookcase','Globe and map stand'),'weaver':("Sesska's loom",'Dyed cloth on a frame'),
                  'furn':("Tobbin's chair and table",'Half-built cabinet'),'armoury':('Weapon rack','Training dummy'),
                  'mess':('Menu board and stock pot','Serving cart'),'common':('Notice pillar','Tea and coffee stand'),
                  'medbay':('Medbay banner','Stretcher trolley'),'fab':('Fabricator','Welding cart')}
    # Keep all approaches and through streets clear.
    clear={(w[0],w[1]) for w in m.warps}
    for key,title,x,y,facing,w,h,kind in shops+homes:
        ix,iy=offsets[facing]
        for step in range(0,8):
            for cross in (-1,0,1):clear.add((x+ix*step+(cross if iy else 0),y+iy*step+(cross if ix else 0)))
    # The supply counter and the pressure door share one clear lane.
    # Keep the sign flush with the bulkhead so a traveller need not
    # zigzag between the two bollards and the delivery trolley.
    # Cross the dining terrace straight from the residences to the east shop row.
    clear.update((x,60) for x in range(138,157))
    clear.update((142,y) for y in range(74,93))
    clear.update((143,y) for y in range(84,93))
    def free(x,y):
        return 0<=x<m.w and 0<=y<m.h and m.floor[y][x] in 'ihupa' and m.obj[y][x]==' ' and (x,y) not in clear
    def fits(name,x,y):
        w,h,solid=SIZES[name]
        # The upper lip projects one tile. Keep the bases of props off it.
        under_roof=any(0<=y+h<m.h and m.floor[y+h][xx] in '#Wzw' for xx in range(x,x+w))
        return not under_roof and all(free(xx,yy) for yy in range(y+h-max(solid,1),y+h) for xx in range(x,x+w))
    def prop(name,x,y,title,kind='inspect',hint='Inspect'):
        w,h,solid=SIZES[name]
        assert fits(name,x,y),('prop does not fit',name,x,y,title)
        props.append([name,x,y,w,h,title])
        for yy in range(y+h-solid,y+h):
            for xx in range(x,x+w):m.obj[yy][xx]='x'
        if solid==0:clear.update((xx,y+h-1) for xx in range(x,x+w))      # a chair keeps its own tile
        if kind:thing(kind,title,hint,x+(w-1)/2,y+h-1,30)
    def soft(name,x,y,title,kind='inspect',hint='Inspect'):
        """Places a prop if it fits; otherwise leaves it out quietly."""
        if name in SIZES and fits(name,x,y):
            prop(name,x,y,title,kind,hint);return True
        return False
    def near_spot(name,fx,fy,title,kind='inspect',hint='Inspect',reach=3,ok=None):
        """Places a prop as close as it fits to fx,fy (its base centre, in tiles), or leaves it out."""
        w,h,solid=SIZES[name];best=None
        for yy in range(int(fy)-reach-h,int(fy)+reach+1):
            for xx in range(int(fx)-reach-w,int(fx)+reach+1):
                if fits(name,xx,yy) and (ok is None or ok(xx,yy,w,h)):
                    d=math.hypot(xx+w/2-fx,yy+h-.5-fy)
                    if d<=reach+1 and (best is None or d<best[0]):best=(d,xx,yy)
        if best:prop(name,best[1],best[2],title,kind,hint);return best[1],best[2]
        return None
    def facing_letter(x,y,focus):
        dx,dy=focus[0]-x,focus[1]-y
        return ('e' if dx>0 else 'w') if abs(dx)>=abs(dy) else ('s' if dy>0 else 'n')
    def bench_at(x,y,focus,title):
        """A bench whose sitter is on tile x,y and looks at the focus tile."""
        d=facing_letter(x,y,focus)
        if d in 'ew':prop('bench_'+d,x,y-2,'%s [%s]'%(title,d.upper()),'seat','Sit')
        else:prop('bench_'+d,x-1,y-1,'%s [%s]'%(title,d.upper()),'seat','Sit')
    def chair_at(x,y,focus,title):
        d=facing_letter(x,y,focus)
        prop('chair_'+d,x,y-1,'%s [%s]'%(title,d.upper()),'seat','Sit')
    def beside(door,side,name,title,kind='inspect',hint='Inspect',first_step=1,first_off=2):
        """Stands a prop next to a door's approach: side -1 or 1, as near the door as it fits."""
        x,y,facing=door;ix,iy=offsets[facing];w,h,solid=SIZES.get(name,(1,1,1))
        for step in range(first_step,8):
            for off in range(first_off,9):
                if iy:x0=x+off if side>0 else x-off-w+1;y0=y+iy*step-h+1
                else:x0=x+ix*step if ix>0 else x+ix*step-w+1;y0=y+off if side>0 else y-off-h+1
                if name in SIZES:
                    if fits(name,x0,y0):prop(name,x0,y0,title,kind,hint);return x0,y0
                elif free(x0,y0):return x0,y0
        raise AssertionError(('no room beside door',door,name))
    def sign(key, title, x, y):
        # A lit directory at hand height, sorted with the furniture. It
        # occupies just its base and keeps the same Read interaction.
        assert free(x,y), ('sign',key,x,y)
        props.append(['directory_' + key,x,y-1,1,2,title])
        m.obj[y][x]='x'
        thing('sign',title,'Read the sign',x,y,22)

    # Four benches flank the public square, each looking at the water.
    for bx,by in [(104,91),(126,91),(104,101),(126,101)]:bench_at(bx,by,(cx,cy),'Fountain seating')
    thing('board','Community board','Read requests',cx-1,cy+3,21)
    thing('calendar','Community calendar','Open calendar',cx+1,cy+3,21)
    thing('inspect','Water-recycling fountain','Inspect',cx,cy-3,30)
    for yy in range(cy-2,cy+3):
        for xx in range(cx-3,cx+4):
            if ((xx-cx)/3.6)**2+((yy-cy)/2.6)**2<=1:m.obj[yy][xx]='x'
    # Keep the two tiled terraces off the main walks.
    for yy in range(cy-30,cy+31):
        for xx in range(cx-30,cx+31):
            if m.floor[yy][xx] in 'ia':
                if court_tile(xx,yy,1):floor(xx,yy,'h')
                elif court_tile(xx,yy,-1):floor(xx,yy,'u')
    even_decks(m.floor)
    # Garden: two flower beds, benches that look at them, the watering station and the book exchange.
    # Garden (spaced out after Zachary's 17 Nov play test: beds and seats were overlapping)
    prop('flowers',106,76,'Community planting bed','garden','Water flowers')
    prop('books',110,73,'Garden book exchange','read','Read a community story')
    prop('water_tank',111,77,'Garden watering station','garden','Water flowers')
    bench_at(104,76,(106,76),'Garden bench')
    # Games court: two tables with a chair on each side that faces the board, and a bench to watch from.
    prop('chess',122,111,'Community chess table','game','Play a short game')
    chair_at(121,112,(122,112),'Game chair');chair_at(124,112,(123,112),'Game chair')
    prop('hologame',124,115,'Holographic strategy table','game','Play a short game')
    chair_at(124,114,(124,115),'Game chair');chair_at(124,117,(124,116),'Game chair')
    bench_at(120,114,(124,114),'Games spectator bench')
    prop('plants',119,115,'Games court planter')
    # The four big facilities: furniture in the forecourt, set out the same way on both sides of the way in.
    def local(name,door,u,v,title,kind='inspect',hint='Inspect'):
        """Places a prop in a corner forecourt by local position: u across (positive is toward the
        plaza side, mirrored for the eastern pods), v out from the door wall. Falls back to the nearest
        spot that fits inside the same forecourt."""
        X,Y,facing=door;w,h,solid=SIZES[name];east=X>cx;sv=1 if facing=='S' else -1
        def at(uu,vv):
            x0=X-uu-(w-1) if east else X+uu
            base=Y+sv*vv
            return x0,base-h+1
        def inside(x0,y0):
            return all(abs(xx-X)<=Hf and abs(yy-(Y+sv*Hf))<=Hf for xx in (x0,x0+w-1) for yy in (y0+h-max(solid,1),y0+h-1))
        for r in range(0,4):
            for du in range(-r,r+1):
                for dv in range(-r,r+1):
                    if max(abs(du),abs(dv))!=r:continue
                    x0,y0=at(u+du,v+dv)
                    if inside(x0,y0) and fits(name,x0,y0):
                        prop(name,x0,y0,title,kind,hint);return x0,y0
        raise AssertionError(('no room in forecourt',name,door,u,v))
    for key,title,x,y,facing,w,h,kind in shops[:4]:
        door=(x,y,facing)
        assert facing == 'S', key
        if key=='mess':
            for u,v in [(-5,4),(3,4),(-5,9),(-2,12)]:
                tx,ty=local('table',door,u,v,'Dining table')
                # the chairs are their own pictures, in the table's outer columns (Zachary, 21 Nov)
                props.append(['chair_e',tx,ty,1,2,'Dining chair [E]']);props.append(['chair_w',tx+2,ty,1,2,'Dining chair [W]'])
                thing('seat','Dining chair left','Sit',tx,ty+1,22);thing('seat','Dining chair right','Sit',tx+2,ty+1,22)
        elif key=='common':
            local('waiting_seat',door,-5,5,'Community sofa','seat','Sit');local('waiting_seat',door,3,5,'Community sofa','seat','Sit')
            local('cafe_table',door,-5,7,'Coffee table');local('cafe_table',door,-2,12,'Coffee table')
        elif key in ('medbay','fab'):
            # Leave the centre aisle clear between two banks of seats.
            east_=x>cx
            plan={'medbay':[('front_medbay_2','outer',-9),('waiting_seat','outer',-5),('front_medbay_1','inner',-6),('medical','inner',-2)],
                  'fab':[('front_fab_2','outer',-9),('workbench','outer',-5),('front_fab_1','inner',-6),('cargo','inner',-2)]}[key]
            names={'waiting_seat':('Waiting seats','seat','Sit'),'medical':('First aid supplies','inspect','Inspect'),
                   'workbench':('Public repair bench','repair','Inspect tools'),'cargo':('Parts crates','inspect','Inspect'),
                   'front_medbay_1':(FRONT_TITLES['medbay'][0],'inspect','Inspect'),'front_medbay_2':(FRONT_TITLES['medbay'][1],'inspect','Inspect'),
                   'front_fab_1':(FRONT_TITLES['fab'][0],'inspect','Inspect'),'front_fab_2':(FRONT_TITLES['fab'][1],'inspect','Inspect')}
            for nm,side_,dy_ in plan:
                pw,ph,_=SIZES[nm];away=(side_=='outer')==east_
                x0_=x+3 if away else x-3-pw+1;y0_=y-dy_-ph+1
                t_=names[nm]
                if not soft(nm,x0_,y0_,*t_) and not near_spot(nm,x0_+pw/2,y0_+ph-.5,*t_,reach=2):
                    print('note: no room in the %s forecourt for %s'%(key,nm))
        # The four main facilities use south-facing counters.
        # Stock is visible inside each window. Two usable kiosks mark the
        # approach without scattering the former tiny stock tiles on it.
        local('terminal',door,*((6,2) if key in ('fab', 'medbay') else (3,2)),
              {'mess':'Mess hall menu','common':'Community activities','fab':'Manufacturing work orders','medbay':'Medbay reception'}[key])
        sign(key,title,x+(2 if x>cx else -2),y+1)
        if key == 'mess':
            # Stand the menu against the east bulkhead, off the through aisle.
            prop('front_mess_1', x+8, y+2, FRONT_TITLES[key][0])
            pieces = {2: ((3,8),(4,5),(5,10),(-5,11))}
        elif key == 'common':
            pieces = {1: ((-5,11),(-4,11)), 2: ((3,8),(4,5),(5,10),(-5,11))}
        else:
            pieces = {}
        for i_,choices in pieces.items():
            for (u,v) in choices:
                try:local('front_%s_%d'%(key,i_),door,u,v,FRONT_TITLES[key][i_-1]);break
                except AssertionError:pass
            else:print('note: no room in the %s forecourt for its shop piece %d'%(key,i_))
        if key=='common':
            try:local('play_piece',door,2,11,'Play corner')
            except AssertionError:print('note: no room for the play corner')
        if key not in ('medbay','fab'):
            try:local('bin',door,5,11,'Recycling bin')
            except AssertionError:pass
    # Bram's market: canopy, counter, crates and trolley, just below his door.
    prop('market_canopy',138,85,"Bram's canopy",None)
    for xx in (138,141):m.obj[88][xx]='x'
    prop('market_counter',139,88,"Bram's supply counter",'market','Browse supplies')
    prop('seed_rack',134,88,'Seed and plant display')
    prop('cargo',134,85,'Sealed supply crates')
    prop('trolley',134,90,'Delivery trolley')
    # Each display sits at a jamb, outside the marked through lanes.
    # The little items from the former market stalls are now displayed
    # behind glass. Retain the actual signs and the interactive exhibits.
    prop('front_weaver_3',122,68,'Textile display')
    prop('front_weaver_4',131,68,'Finished garments')
    # At Rusk's, the table base and two usable stools share the
    # original three-cell footprint. Leave the entrance lane untouched.
    for tx,ty in [(94,101),(92,111)]:
        prop('bar_table',tx,ty,'Tall bar table')
        prop('bar_stool',tx-1,ty,'Bar stool [E]','seat','Sit')
        prop('bar_stool',tx+1,ty,'Bar stool [W]','seat','Sit')
    for key,title,x,y,facing,w,h,kind in shops[4:]:
        door=(x,y,facing)
        for i,side in enumerate((-1,1)):
            name='front_%s_%d'%(key,i+1)
            if key=='weaver':
                prop(name,119 if i==0 else 134,67,FRONT_TITLES[key][i])
            elif key=='bram':
                prop(name,134 if i==0 else 131,78 if i==0 else 81,FRONT_TITLES[key][i])
            elif key=='bar':
                if i==0:prop(name,93,103,FRONT_TITLES[key][i])
            else:
                side_door=facing in 'EW'
                beside(door,side,name,FRONT_TITLES[key][i],
                       first_step=2 if key=='armoury' else 1,
                       first_off=2 if side_door else 4 if key=='armoury' else 5)
        if key!='bar':
            x0,y0=(143,80) if key=='bram' else beside(door,-1,'',title,first_off=2)
            sign(key,title,x0,y0)
    # Homes: a mail terminal on one side of the door and a planter on the other.
    for key,title,x,y,facing,w,h,kind in homes:
        door=(x,y,facing)
        beside(door,1,'mailbox','Residential mail terminal')
        beside(door,-1,'plants','Resident garden')
    # Lighting follows the straight streets. Flank each intersection,
    # putting trees and seating into alcoves outside the travel lanes.
    # Keep the west transfer lane, flower beds, reading shelf, games
    # court and market counter clear. A missing socket leaves an aisle.
    shifts = {
        ('signpost', -1, 1, 45, 4): (41, 4),
        ('signpost', 1, 1, 28, 21): (24, 23),
        ('tree_tub', 1, 1, 32, 23): (41, 23),
        ('tree_tub', 1, 1, 42, 32): None,             # the medbay's trolley stands there
        ('lamp_post', 1, -1, 37, 6): (40, 6),
        ('lamp_post', -1, -1, 44, 26): (53, 26),
        # Keep the corners of Moogli's, Tobbin's and the market clear.
        ('tree_tub', -1, 1, 11, 40): None,
        ('tree_tub', 1, -1, 32, 23): (30, 23),
        ('banner_pole', -1, 1, 5, 23): (4, 21),
        ('bollard_light', -1, -1, 4, 23): None,
        ('bollard_light', 1, -1, 27, 5): None,
        ('banner_pole', -1, -1, 5, 23): None,
        ('banner_pole', 1, 1, 5, 23): None,
    }
    def off_walls(xx,yy,w,h):
        # A tall thin picture reads badly against a corner or a shop window.
        return all(m.floor[y2][x2] not in '#Wzw' for y2 in range(yy-1,yy+h) for x2 in range(xx-1,xx+w+1))
    for dx in (-1,1):
        for dy in (-1,1):
            for name, title, pts in [
                ('signpost', 'Direction post', [(28,21),(45,4)]),
                ('lamp_post', 'Deck lamp', [(44,26),(37,6),(9,40)]),
                ('bollard_light','Path light',[(22,4),(4,23),(27,5),(4,39)]),
                ('tree_tub', 'Concourse tree', [(32,23),(42,32),(11,40)]),
                ('banner_pole','Promenade banner',[(21,21),(5,23)]),
                ('planter_long','Plaza planter',[(17,19),(17,6)]),
            ]:
                for u,v in pts:
                    socket = shifts.get((name, dx, dy, u, v), (u, v))
                    if socket is None:
                        continue
                    u, v = socket
                    near_spot(name,cx+dx*u+.5,cy+dy*v+.5,title,
                              None if name=='bollard_light' else 'inspect',reach=3,ok=off_walls)
    for fx_,fy_ in ((109.5,104.5),(121.5,86.5)):
        near_spot('drinking_fountain',fx_,fy_,'Drinking fountain','inspect','Inspect',reach=2)
    for fx_,fy_ in ((101.5,89.5),(129.5,89.5),(101.5,102.5),(129.5,102.5)):
        near_spot('bin',fx_,fy_,'Recycling bin',None,reach=2)
    near_spot('kiosk',131.5,93.0,"Ooma's kiosk (closed today)",'inspect','Inspect',reach=3)
    # Garden: an arch over the way in from the fountain, a tool rack and a bird bath.
    gx_,gy_=110,82
    for yy in range(int(gy_)-3,int(gy_)+3):
        placed_=False
        for xx in range(int(gx_)-3,int(gx_)+2):
            if all(free(xx+dx_,yy+2) for dx_ in (0,2)) and m.floor[yy+2][xx+1] in 'ihupa':
                props.append(['garden_arch',xx,yy,3,3,'Garden arch'])
                m.obj[yy+2][xx]='x';m.obj[yy+2][xx+2]='x'          # the two posts; you walk under the middle
                thing('inspect','Garden arch','Inspect',xx+1,yy+2,26);placed_=True;break
        if placed_:break
    garden_ok=lambda xx,yy,w,h:all(m.floor[y2][x2]=='h' for y2 in range(yy,yy+h+1) for x2 in range(xx-1,xx+w+1))
    games_ok=lambda xx,yy,w,h:all(m.floor[yy+h-1][x2]=='u' for x2 in range(xx,xx+w))
    prop('garden_tools',104,79,'Garden tool rack')
    near_spot('bird_bath',104.0,79.0,'Bird bath','inspect','Inspect',reach=3,ok=garden_ok)
    near_spot('scoreboard',128.0,111.0,'Games scoreboard','inspect','Inspect',reach=3,ok=games_ok)
    near_spot('arcade',128.5,115.5,'Arcade cabinet','inspect','Inspect',reach=3,ok=games_ok)
    # The observation bay sits out beyond the rim. A sealed three-tile
    # passage leaves a band of open sky on both sides of the glass.
    # The viewport hangs from the sill at the first walkable row.
    from station_layout import lookout
    lookout(rect)
    prop('telescope',28,75,'Lunar telescope','observe','Look through telescope')
    prop('tree_tub',25,78,'Star fern',None)
    prop('tree_tub',38,76,'Star fern',None)
    prop('books',26,82,'Book exchange','read','Read')
    bench_at(32,82,(32,73),'Observation bench')
    thing('observe','Panoramic lunar window','Look outside',32,73,38)
    m.zones.insert(0,['Observation bay',22,68,47,89])
    # The Library frontage includes the paving through row 71.
    m.zones.insert(0,['Flower garden',101,72,112,82])
    m.zones.insert(0,['Community games',119,109,130,121])
    m.zones.insert(0,["Bram's market",135,84,143,92])
    # The west and east galleries. Seating faces the planting and
    # the eastern workyard, leaving an uninterrupted route to the lifts.
    m.zones.insert(0,['West conservatory',62,63,73,77])
    m.zones.insert(0,['Transit lounge',163,101,172,113])
    for name,x,y,title in [
        ('tree_tub',64,66,'Concourse tree'), ('tree_tub',70,66,'Concourse tree'),
        ('planter_long',66,65,'Plaza planter'), ('garden_tools',71,73,'Garden tool rack'),
        ('hydroponics',66,70,'Resident garden'), ('water_tank',63,73,'Water reservoir'),
        ('flowers',66,74,'Community planting bed'), ('bird_bath',72,68,'Bird bath'),
        ('tree_tub',61,85,'Concourse tree'),('planter_long',62,85,'Plaza planter'),
        ('tree_tub',71,86,'Concourse tree'),('plants',72,86,'Resident garden'),
        ('plants',167,102,'Resident garden'), ('terminal',170,109,'Transit display'),
        ('tree_tub',170,104,'Concourse tree'), ('planter_long',166,111,'Plaza planter'),
        ('cafe_table',167,107,'Coffee table'),('drinking_fountain',165,109,'Drinking fountain'),
        ('trolley',159,124,'Delivery trolley'), ('cargo',159,127,'Parts crates'),
        ('plants',99,147,'Resident garden'), ('plants',127,148,'Resident garden'),
        ('tree_tub',105,148,'Concourse tree'),('lamp_post',124,148,'Deck lamp'),
        ('hydroponics',99,136,'Resident garden'),('tree_tub',110,134,'Concourse tree'),
        ('tree_tub',92,88,'Concourse tree'),('planter_long',93,88,'Plaza planter'),
        ('banner_pole',101,75,'Promenade banner'),('tree_tub',135,104,'Concourse tree'),
        ('planter_long',131,104,'Plaza planter'),('planter_long',165,68,'Plaza planter'),
        ('tree_tub',167,62,'Concourse tree'),('lamp_post',166,122,'Deck lamp'),
        ('tree_tub',73,114,'Concourse tree'),('plants',70,114,'Resident garden'),
        ('drinking_fountain',100,149,'Drinking fountain')]:
        soft(name,x,y,title)
    for x,y,d in [(64,71,'e'),(71,72,'w'),(73,90,'n'),(168,105,'s'),(103,149,'n'),(129,149,'n')]:
        vertical=d in 'ew'
        soft('bench_'+d,x-int(not vertical),y-(2 if vertical else 1),
             'Promenade bench ['+d.upper()+']','seat','Sit')
    # Reserve all service caps, door returns and sign housings before
    # fitting plant. Nothing is stuck over the front of a shop.
    from station_layout import cells, PLANS
    roof=[];lights=[]
    used=set().union(*(cells(name) for name in PLANS))
    for key,x,y,facing,w,h,kind in fronts:
        if facing in 'EW':
            dx = 1 if facing == 'W' else -1
            used.update((x+dx*i,y+j) for i in range(7) for j in range(-6,7))
        else:
            dy = -1 if facing == 'S' else 1
            used.update((x+i,y+dy*j) for i in range(-8,9) for j in range(10))
    def fit_roof(name,x,y,w,h):
        cells=[(xx,yy) for yy in range(y-1,y+h+2) for xx in range(x-1,x+w+1)]
        if all(m.floor[yy][xx]=='#' and (xx,yy) not in used for xx,yy in cells):
            if name=='light':lights.append([x,y])
            else:roof.append([name,x,y,w,h])
            used.update(cells)
    kinds=[('roof_fan',2,2),('roof_solar',4,2),('roof_duct',3,2),('roof_tank',2,3),('roof_hatch',2,2),
           ('roof_garden',4,3),('roof_pipe',2,2),('roof_dish',2,3),('roof_lights',3,1),('roof_box',2,2)]
    for i,y in enumerate(range(39,151,7)):
        for j,x in enumerate(range(57,175,9)):
            name,ww,hh=kinds[(i*3+j)%len(kinds)]
            fit_roof(name,x,y,ww,hh)
    for y in range(34,156,6):
        for x in range(56,174,7):fit_roof('light',x,y,2,2)
    g['ROOF_PROPS']=roof
    g['SOCIAL_SPOTS']=[['garden',108,74],['garden',107,78],['chess',121,112],['chess',124,112],['hologame',124,114],['hologame',124,117],['observe',30,78],['read',33,85],['browse',140,90],['restock',140,87]]
    m.obj[89][122]='E'
    invisible=[[x,y] for y in range(m.h) for x in range(m.w) if m.obj[y][x]=='x']
    g.update(ROOF_LIGHTS=lights,CONCOURSE_PROPS=props,CONCOURSE_FRONTS=fronts,CONCOURSE_LABELS=[],CONCOURSE_HIDDEN=invisible,ENTRANCES=entries,
             MESS_OBJECTS=[],DOORS=doors,BUILDINGS=buildings,FRONTS=[],SIGNS=[],PORCH_MOUTHS=[(v[3],v[4]) for v in doors.values()])
    reserved={(w[0],w[1]) for w in m.warps}|{(v[3],v[4]) for v in doors.values()};owners={}
    def nearest(x,y,owner):
        q=deque([(x,y)]);seen={(x,y)}
        while q:
            px,py=q.popleft()
            if 1<=px<m.w-1 and 1<=py<m.h-1 and m.floor[py][px] in walk and (m.obj[py][px]==' ' or m.obj[py][px] in g['OPEN_OBJ']) and (px,py) not in reserved and owners.get((px,py),owner)==owner:
                owners[(px,py)]=owner;return px,py
            for ax,ay in [(1,0),(-1,0),(0,1),(0,-1)]:
                n=(px+ax,py+ay)
                if n not in seen and 0<=n[0]<m.w and 0<=n[1]<m.h:seen.add(n);q.append(n)
        raise AssertionError('No activity tile')
    for p in g['PEOPLE']:
        if p[1]=='main':p[2],p[3]=122,89;reserved.add((122,89))
    outdoor={'Bram':(140,87),'Sesska':(128,71),'Tobbin':(102,125),'Tikka':(80,139),'Ooma':(120,108)}
    # Start Zaas's observatory stop as lunch ends. Otherwise the inserted
    # visit sends Zaas 350 tiles back to the mine for a 15-minute gap.
    visits=[('Evarra',840,900,108,74,'u','garden'),('Merrow',930,990,107,78,'u','garden'),
            ('Owen',840,930,121,112,'r','chess'),("Tar'Besh",840,930,124,112,'l','chess'),
            ('Kit',930,1020,124,114,'d','hologame'),('Pip',930,1020,124,117,'u','hologame'),
            ('Zaas',825,930,30,78,'l','observe'),('Quill',930,990,33,85,'l','read'),
            ('Saffi',780,840,140,90,'u','browse')]
    for who,start,end,x,y,facing,act in visits:
        rows=g['SCHEDULES'][who]
        resume=list([e for e in rows if e[0]<=end][-1]);resume[0]=end
        rows[:]=[e for e in rows if not start<=e[0]<=end]
        label=act+' '+facing
        sheet=g['ACTION_ROWS'][who]
        if label not in sheet:sheet.append(label)
        rows.extend([[start,'main',x,y,26,facing,act,sheet.index(label)],resume]);rows.sort(key=lambda e:e[0])
    for who,rows in g['SCHEDULES'].items():
        for e in rows:
            if who in outdoor and e[6]=='work' and (e[1] in {'bram','weaver','furn','fab'} or who=='Ooma'):e[1]='main';e[2],e[3]=outdoor[who];e[4]=26
            if who=='Bram' and e[1]=='main' and e[6]=='work':
                e[6]='restock'
                label='restock '+e[5]
                sheet=g['ACTION_ROWS'][who]
                if label not in sheet:sheet.append(label)
                e[7]=sheet.index(label)
            if e[1]=='main':e[2],e[3]=nearest(e[2],e[3],who)
    # Wednesday visits and alternate shifts use their own stop lists.
    # Move them across the same thresholds as the ordinary schedules.
    shifted={(104,119):(104,125), (103,118):(103,126), (80,127):(80,139)}
    for days in g['SCHEDULE_DAYS'].values():
        for _,timeline in days:
            for e in timeline:
                if e[1]=='main' and (e[2],e[3]) in shifted:
                    e[2],e[3]=shifted[e[2],e[3]]
    g['THINGS']=things;m.zones.append(['Fountain plaza',103,84,127,108])
    assert len(doors)==16
    import bake_floor
    tips=bake_floor.wall_stubs(m.floor)
    assert not tips, tips
    print('Echo Station: 16 rooms, pressure dome, two lifts.')
