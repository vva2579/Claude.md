"""3D-02 r4: Wooden Starter Sword v2. Carved wood, but sharp: beveled
edges, pointed tip and a shallow carved fuller; dark-wood crossguard with
iron rivets, leather-strip grip, wooden pommel with an iron cap."""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from common import *

WOOD = (196, 150, 98)
WOOD_DARK = (122, 82, 50)
LEATHER = (110, 72, 44)
IRON = (86, 86, 92)

reset()
part('Grip', *ribbed(-0.52, 0.48, 0.125, n=10, step=0.09, depth=0.018), LEATHER, 'Fabric')
part('Pommel', *loft([(-0.82, ngon(0.13, 10)), (-0.72, ngon(0.18, 10)), (-0.6, ngon(0.17, 10)), (-0.52, ngon(0.12, 10))]),
     WOOD_DARK, 'Wood')
part('PommelCap', *loft([(-0.88, ngon(0.1, 10)), (-0.82, ngon(0.135, 10))], apex_start=(-0.92, 0, 0)), IRON, 'Metal')
rings = []
for x, h, d in ((-0.74, 0.13, 0.22), (-0.66, 0.17, 0.26), (0.0, 0.19, 0.3), (0.66, 0.17, 0.26), (0.74, 0.13, 0.22)):
    rings.append((x, [(u + 0.6, w) for (u, w) in rect(h, d, 0.04)]))
part('Guard', *loft(rings, axis='x'), WOOD_DARK, 'Wood')
rivets = []
for x in (-0.45, 0.45):
    for z in (-0.155, 0.155):
        rivets.append(translate(loft([(-0.02, ngon(0.045, 8)), (0.02, ngon(0.03, 8))], axis='z'), dx=x, dy=0.6, dz=z))
part('Rivets', *merge(*rivets), IRON, 'Metal')
part('Blade', *blade([(0.69, 0.5), (3.4, 0.46), (3.95, 0.3)], 0.15, 4.4, fuller=(0.85, 3.2, 0.1, 0.025), bevel=0.09),
     WOOD, 'Wood')
finish(4, 'WoodenSword', 'Wooden Starter Sword v2')
