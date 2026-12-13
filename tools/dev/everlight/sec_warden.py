"""Warden's Hollow. A high dais between two sinkholes."""
from make_sector import *
from settlers import relic
import trails
import twilight
import natural

T = 24
WX, WY = 22, 11
clear = [(15,4,30,21),(18,19,28,32)]
g, cls, canvas, clearm = base('warden', 37, night=True, keep_clear=clear, layout=trails.hollow())
canvas = natural.vary_ground(canvas, cls, 37, night=True, clear=clearm)
ground_detail(canvas, cls, 37, night=True, clear=clearm)
twilight.slabs(canvas, cls, 37)
twilight.dais(canvas)
L = R.Layer()
lights = []
twilight.stand(L, cls, lights, [
    ('pillar',16,9,1), ('pillar',28,9,1), ('ruins',14,12,2),
    ('seam',16,14,2), ('seam',27,14,2), ('geode',27,6,2),
    ('dreamtree',19,7,1), ('dreamtree',25,7,1), ('caps',20,7,1),
    ('pillar',18,18,1), ('pillar',26,18,1), ('shelf',30,19,2),
    ('dreamtree',9,10,1), ('dreamtree',33,9,1),
])
L.add(relic('warden'), (WX+.5)*T, (WY+2)*T)
lights.append((int((WX+.5)*T), (WY+2)*T-69, 109, (255,140,61), .49))
twilight.ward(L, 24, 25, lights)
twilight.scatter(L, canvas, cls, 'warden', 37, clearm, lights)
L.draw(canvas)
canvas = R.add_lights(canvas, lights)
save(canvas, 'warden_hollow', g, L)
