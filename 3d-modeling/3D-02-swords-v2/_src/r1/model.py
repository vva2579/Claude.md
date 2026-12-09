"""3D-02 r1: Knight Sword v2. Longer (5.6 studs), sharp, detailed:
beveled blade with a real fuller, langet, drooping crossguard with finials,
ribbed leather grip with gold ferrules, wheel pommel."""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from common import *

STEEL = (200, 206, 216)
GOLD = (214, 168, 72)
LEATHER = (92, 56, 36)

reset()
part('Grip', *ribbed(-0.56, 0.5, 0.125), LEATHER, 'Fabric')
part('FerruleLow', *loft([(-0.66, ngon(0.13, 12, math.pi / 12)), (-0.6, ngon(0.155, 12, math.pi / 12)),
                          (-0.54, ngon(0.145, 12, math.pi / 12))]), GOLD, 'Metal')
part('FerruleHigh', *loft([(0.48, ngon(0.145, 12, math.pi / 12)), (0.55, ngon(0.16, 12, math.pi / 12)),
                           (0.6, ngon(0.14, 12, math.pi / 12))]), GOLD, 'Metal')
# wheel pommel: a beveled disc facing front/back with a raised boss
part('Pommel', *translate(loft([(-0.1, ngon(0.16, 14)), (-0.07, ngon(0.23, 14)), (0.07, ngon(0.23, 14)),
                                (0.1, ngon(0.16, 14))], axis='z'), dy=-0.86), GOLD, 'Metal')
part('PommelBoss', *merge(translate(loft([(0.1, ngon(0.1, 8)), (0.14, ngon(0.06, 8))], axis='z'), dy=-0.86),
                          translate(loft([(-0.14, ngon(0.06, 8)), (-0.1, ngon(0.1, 8))], axis='z'), dy=-0.86)),
     (232, 196, 110), 'Metal')
# crossguard: octagonal bar drooping slightly toward the blade, ball finials
rings = []
for x, s_, dy in ((-0.92, 0.09, 0.1), (-0.8, 0.11, 0.07), (-0.6, 0.13, 0.03), (-0.3, 0.15, 0.0), (0.0, 0.17, 0.0),
                  (0.3, 0.15, 0.0), (0.6, 0.13, 0.03), (0.8, 0.11, 0.07), (0.92, 0.09, 0.1)):
    rings.append((x, [(u + 0.66 + dy, w) for (u, w) in ngon(s_ / 2 * 1.25, 8, math.pi / 8, sx=1.0, sz=1.5)]))
part('Guard', *loft(rings, axis='x'), GOLD, 'Metal')
part('Finials', *merge(ico(-1.0, 0.77, 0, 0.09, 2), ico(1.0, 0.77, 0, 0.09, 2)), GOLD, 'Metal')
# langet: a pointed gold plate that runs up onto the blade
part('Langet', *loft([(0.6, rect(0.3, 0.2, 0.04)), (0.78, rect(0.26, 0.18, 0.04)), (0.92, rect(0.12, 0.17, 0.04))],
                     apex_end=(1.0, 0, 0)), GOLD, 'Metal')
part('Blade', *blade([(0.72, 0.52), (1.2, 0.5), (3.6, 0.44), (4.15, 0.3)], 0.12, 4.68,
                     fuller=(0.95, 3.45, 0.13, 0.03), bevel=0.08), STEEL, 'Metal')
finish(1, 'KnightSword', 'Knight Sword v2')
