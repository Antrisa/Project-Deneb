"""Root gate to Nightfall Forest. The upper path continues to the Hollow Ravines."""
from make_sector import *
import natural
import trails
import twilight

T = 24
clear = [(0,22,12,31),(19,16,29,29),(80,3,91,25),(48,30,54,35)]
g, cls, canvas, clearm = base('nightfall', 31, night=True, keep_clear=clear, layout=trails.nightfall())
canvas = natural.vary_ground(canvas, cls, 31, night=True, clear=clearm)
ground_detail(canvas, cls, 31, night=True, clear=clearm)
twilight.slabs(canvas, cls, 31)
L = R.Layer()
lights = []
# Leave the approach to the gate clear for Tav'rin's watch and the route past
# the split cedar open for the walk in his eight-heart scene.
twilight.stand(L, cls, lights, [
    ('split',25,18,3),('caps',27,19,1),('shelf',20,22,2),('geode',27,20,2),
    ('dreamtree',7,25,1),('pillar',3,30,1),('ruins',9,24,2),
    ('shelf',11,31,2),('seam',39,12,2),('seam',51,35,2),
    ('geode',48,36,2),('caps',47,34,1),('ruins',78,21,2),('pillar',83,13,1),
    ('pillar',87,13,1),('dreamtree',88,23,1),('caps',88,14,1),
])
twilight.ward(L, 4, 25, lights)
twilight.scatter(L, canvas, cls, 'nightfall', 31, clearm, lights)
lights.append((86*T,4*T,100,(131,92,255),.41))
L.draw(canvas)
canvas = R.add_lights(canvas, lights)
save(canvas, 'nightfall_forest', g, L)
