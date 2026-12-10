"""3D-05 r1: Grass World, starter sword - Meadow Guardian Sword.
Polished steel sword with a raised vine-and-leaf relief at the ricasso and
a green enamel fuller; guard of two broad sculpted leaves; warm wood and
green leather grip; acorn pommel."""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from common import *

STEEL = (206, 212, 222)
STEEL_EDGE = (236, 240, 246)
LEAF = (82, 168, 70)
LEAF_DARK = (44, 108, 48)
WOOD = (150, 100, 58)
GOLD = (232, 182, 72)

reset()
part('Grip', *ribbed(-0.56, 0.5, 0.125, n=10, step=0.08), LEAF_DARK, 'Fabric')
for nm, y in (('CollarLow', -0.6), ('CollarHigh', 0.54)):
    part(nm, *lathe([(y - 0.05, 0.14), (y, 0.165), (y + 0.05, 0.14)], n=10), WOOD, 'Wood')
part('Acorn', *ico(0, -0.8, 0, 1.0, 2, sx=0.15, sy=0.17, sz=0.15), WOOD, 'Wood')
part('AcornCap', *merge(lathe([(-0.72, 0.1), (-0.68, 0.17), (-0.63, 0.16), (-0.6, 0.09)], n=12),
                        loft([(-0.6, ngon(0.03, 6)), (-0.56, ngon(0.025, 6))]), ), (96, 64, 38), 'Wood')
# guard: two broad leaves curling up, gold vein ridges
leaves, veins = [], []
for s in (-1, 1):
    l = leaf((0.36 * s, 0.68, 0), (0.95 * s, 0.38, 0), 0.5, 0.28, 0.08, droop=-0.1)
    leaves.append(l)
    veins.append(tube(curve((0.36 * s, 0.69, 0.0), (0.8 * s, 0.86, 0.0), (0.0, 0.02, 0.0), 8), lambda t: 0.026 * (1 - t * 0.6), n=6,
                      point_end=True))
# center leaf lying across the guard: joins the two side leaves, the blade grows out of it
rings = []
for k in range(13):
    x = -0.52 + k * (1.04 / 12)
    f = max(0.0, 1 - (x / 0.56) ** 2) ** 0.6
    rings.append((x, [(u + 0.68, v) for (u, v) in ngon(1.0, 8, math.pi / 8, sx=0.1 * f + 0.012, sz=0.15 * f + 0.012)]))
leaves.append(loft(rings, axis='x', apex_start=(-0.6, 0.68, 0), apex_end=(0.6, 0.68, 0)))
for sz in (-1, 1):
    veins.append(tube([(-0.5, 0.68, sz * 0.02), (-0.25, 0.68, sz * 0.13), (0.25, 0.68, sz * 0.13), (0.5, 0.68, sz * 0.02)],
                      0.016, n=5))
part('LeafGuard', *merge(*leaves), LEAF, 'SmoothPlastic')
part('LeafVeins', *merge(*veins), GOLD, 'Metal')
part('GuardCore', *lathe([(0.56, 0.12), (0.64, 0.16), (0.74, 0.15), (0.8, 0.1)], n=10), WOOD, 'Wood')
# blade: full width to 3.7, one smooth point
W = 0.28
w = sword_width(W, 3.7, 4.82, base_y=0.62, shoulder=(1.05, 0.03))
ys = sample_ys(0.62, 4.78, 0.1)
fuller = lambda y: (0.12, 0.028) if 1.3 < y < 3.5 else (0.0, 0.0)
body, el, er = blade_parts(ys, lambda y: 0.0, w, w, blade_thick(w, W, 0.14), lambda y: 0.085, (0.0, 4.82), fuller=fuller,
                           edge_fill=(3.7, 4.45))
part('Blade', *body, STEEL, 'Metal')
part('Edges', *merge(el, er), STEEL_EDGE, 'Metal')
# sculpted leaves climbing the blade in pairs (both faces)
climb = []
for i, y in enumerate((1.6, 2.15, 2.7, 3.25)):
    for side in (-1, 1):
        yy = y + (0.12 if side > 0 else 0)
        climb.append(relief([(0.0, yy), (side * 0.09, yy + 0.04), (side * 0.15, yy + 0.13), (side * 0.04, yy + 0.1)], 0.042, 0.03, inset=0.15))
part('ClimbingLeaves', *merge(*climb), LEAF, 'SmoothPlastic')
# vine-and-leaf relief at the ricasso (both faces)
vine = []
for s in (-1, 1):
    pts = [(0.03 * s + math.sin(k * 0.9) * 0.08, 0.88 + k * 0.055) for k in range(8)]
    for (x, y) in pts[::2]:
        vine.append(relief([(x - 0.012, y), (x + 0.012, y), (x + 0.012, y + 0.11), (x - 0.012, y + 0.11)], 0.07, 0.016, inset=0.1))
    for k, (x, y) in enumerate(pts[1::2]):
        side = 1 if k % 2 == 0 else -1
        vine.append(relief([(x, y), (x + side * 0.09, y + 0.03), (x + side * 0.12, y + 0.08), (x + side * 0.03, y + 0.06)], 0.07, 0.02,
                           inset=0.2))
part('VineRelief', *merge(*vine), LEAF_DARK, 'SmoothPlastic')
finish('result-1', 'MeadowSword', 'Grass World · Meadow Guardian (starter)')
