"""3D-04 s4: Clockwork Blade. Dark iron blade with a polished steel edge,
brass gears set into both faces, a copper pipe along the spine with rivets,
a big gear for a guard with piston quillons."""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from common import *

IRON = (74, 76, 86)
STEEL = (222, 228, 238)
BRASS = (204, 152, 58)
COPPER = (192, 104, 62)
LEATHER = (58, 40, 32)

reset()
part('Grip', *ribbed(-0.56, 0.5, 0.12, n=10, step=0.08), LEATHER, 'Fabric')
for i, y in enumerate((-0.6, -0.05, 0.54)):
    part(f'BrassBand{i + 1}', *loft([(y - 0.05, ngon(0.14, 10)), (y, ngon(0.165, 10)), (y + 0.05, ngon(0.14, 10))]), BRASS, 'Metal')
part('PommelGear', *gear(0, -0.8, 0, 0.16, 10, 0.12, 0.045), BRASS, 'Metal')
part('PommelBolt', *merge(translate(loft([(-0.1, ngon(0.06, 6)), (0.1, ngon(0.06, 6))], axis='z'), dy=-0.8),
                          translate(loft([(-0.13, ngon(0.035, 6)), (0.13, ngon(0.035, 6))], axis='z'), dy=-0.8)), COPPER, 'Metal')
part('GuardGear', *gear(0, 0.7, 0, 0.36, 14, 0.18, 0.07), BRASS, 'Metal')
part('GuardHub', *translate(loft([(-0.13, ngon(0.12, 8)), (-0.1, ngon(0.16, 8)), (0.1, ngon(0.16, 8)), (0.13, ngon(0.12, 8))], axis='z'), dy=0.7),
     COPPER, 'Metal')
pistons = []
for s in (-1, 1):
    pistons.append(loft([(0.3, ngon(0.07, 10)), (0.62, ngon(0.07, 10)), (0.64, ngon(0.09, 10)), (0.7, ngon(0.09, 10)),
                         (0.72, ngon(0.05, 10)), (0.9, ngon(0.05, 10)), (0.92, ngon(0.07, 10)), (0.98, ngon(0.06, 10))], axis='x'))
    pistons[-1] = translate(pistons[-1] if s > 0 else flip(pistons[-1]), dy=0.7)
part('Pistons', *merge(*pistons), STEEL, 'Metal')
ys = sample_ys(0.86, 4.25, 0.13)
w = lambda y: 0.3 - (y - 0.86) * 0.01 if y < 3.75 else 0.27 * (1 - ((y - 3.75) / 1.05) ** 1.15)
body, el, er = blade_parts(ys, lambda y: 0.0, w, w, lambda y: 0.15, lambda y: 0.08, (0.0, 4.8))
part('Blade', *body, IRON, 'Metal')
part('Edges', *merge(el, er), STEEL, 'Metal')
part('BladeGears', *merge(gear(-0.03, 1.4, 0.075, 0.13, 10, 0.05, 0.04), gear(0.07, 1.72, 0.075, 0.09, 8, 0.05, 0.032),
                          gear(-0.03, 1.4, -0.075, 0.13, 10, 0.05, 0.04), gear(0.07, 1.72, -0.075, 0.09, 8, 0.05, 0.032),
                          gear(0.0, 2.7, 0.075, 0.1, 9, 0.05, 0.035), gear(0.0, 2.7, -0.075, 0.1, 9, 0.05, 0.035)), BRASS, 'Metal')
pipe = [(-0.17, 0.95, 0.09), (-0.17, 1.15, 0.09), (-0.12, 1.25, 0.09), (-0.12, 2.4, 0.09), (-0.05, 2.55, 0.09), (-0.05, 3.5, 0.09)]
part('Pipes', *merge(tube(pipe, 0.03, n=8), tube([(x, y, -z) for (x, y, z) in pipe], 0.03, n=8)), COPPER, 'Metal')
rivets = []
for y in (1.6, 2.0, 3.0, 3.3):
    for sz in (-1, 1):
        rivets.append(translate(loft([(0, ngon(0.035, 8)), (0.02, ngon(0.022, 8))], axis='z'), 0.14, y, sz * 0.072) if sz > 0 else
                      translate(loft([(-0.02, ngon(0.022, 8)), (0, ngon(0.035, 8))], axis='z'), 0.14, y, -0.072))
part('Rivets', *merge(*rivets), BRASS, 'Metal')
finish('sword-4', 'ClockworkSword', 'Clockwork Blade')
