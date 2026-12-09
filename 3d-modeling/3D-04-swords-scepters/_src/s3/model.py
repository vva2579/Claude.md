"""3D-04 s3: Thornroot Blade. A living-wood sword: dark heartwood blade
with a pale sapwood edge, thorns along the spine, a green vine wrapping its
base with leaves, a guard of gnarled roots holding an amber sap gem."""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from common import *

HEART = (92, 60, 40)
SAP = (218, 186, 132)
BARK = (66, 46, 34)
VINE = (70, 140, 60)
LEAF = (118, 196, 72)
AMBER = (255, 168, 40)

reset()
part('Grip', *loft([(y, ngon(0.125 + 0.012 * math.sin(y * 17), 9, y * 2.5)) for y in [k / 10 - 0.56 for k in range(12)]]), BARK, 'Wood')
part('PommelKnot', *ico(0, -0.72, 0, 1.0, 2, sx=0.2, sy=0.18, sz=0.19), BARK, 'Wood')
part('PommelRoots', *merge(*[tube(curve((0, -0.75, 0), (math.cos(a) * 0.22, -0.98, math.sin(a) * 0.22), (0, -0.05, 0), 6),
                                  lambda t: 0.05 * (1 - t) + 0.01, n=6, point_end=True) for a in (0.4, 2.5, 4.4)]), BARK, 'Wood')
# guard: gnarled roots curling out and down, amber gem at the heart
roots = []
for s in (-1, 1):
    roots.append(tube(curve((0.05 * s, 0.68, 0), (0.62 * s, 0.98, 0.04), (0.1 * s, -0.22, 0), 10), lambda t: 0.08 * (1 - t) + 0.015, n=7, point_end=True))
    roots.append(tube(curve((0.05 * s, 0.62, 0.02), (0.5 * s, 0.38, -0.05), (0.1 * s, 0.1, 0), 8), lambda t: 0.06 * (1 - t) + 0.012, n=6, point_end=True))
    roots.append(tube(curve((0.1 * s, 0.7, -0.04), (0.38 * s, 1.08, -0.08), (0.12 * s, -0.05, 0), 8), lambda t: 0.045 * (1 - t) + 0.01, n=6, point_end=True))
part('Roots', *merge(*roots), BARK, 'Wood')
part('GuardKnot', *ico(0, 0.68, 0, 1.0, 2, sx=0.24, sy=0.16, sz=0.18), BARK, 'Wood')
sk, gm = socket_gem(0, 0.68, 0.14, 0.08, n=8)
part('SapGem', *gm, AMBER, 'Glass', 0.05)
# heartwood blade with sapwood edges, smooth taper
ys = sample_ys(0.82, 4.3, 0.13)
w = lambda y: 0.28 - (y - 0.82) * 0.012 if y < 3.8 else 0.236 * (1 - ((y - 3.8) / 1.0) ** 1.2)
body, el, er = blade_parts(ys, lambda y: 0.0, w, w, lambda y: 0.14, lambda y: 0.08, (0.0, 4.82))
part('Blade', *body, HEART, 'Wood')
part('Edges', *merge(el, er), SAP, 'Wood')
part('Grain', *ridge(sample_ys(1.0, 4.3, 0.3), lambda y: 0.0, lambda y: 0.07, lambda y: 0.09, tip=(0.0, 4.5)), SAP, 'Wood')
thorns = []
for i in range(7):
    y = 1.5 + i * 0.4
    for sz in (-1, 1):
        v, f = loft([(0, ngon(0.03, 5)), (0.04, ngon(0.022, 5))], apex_end=(0.11, 0, 0), axis='z')
        v = [(x + (0.08 if i % 2 else -0.08), yy + y - x * 0.0, sz * (0.065 + z)) for (x, yy, z) in v]
        thorns.append((v, f if sz > 0 else [list(reversed(q)) for q in f]))
part('Thorns', *merge(*thorns), BARK, 'Wood')
part('Vine', *tube(helix(0.8, 2.1, 0.2, 1.6, steps=48, phase=0.5), lambda t: 0.04 * (1 - t * 0.6), n=7, point_end=True), VINE, 'SmoothPlastic')
leaves = []
for i, (y, a) in enumerate(((1.0, 0.3), (1.35, 2.4), (1.7, 4.2), (2.0, 1.2), (0.9, 3.6))):
    leaves.append(leaf((math.cos(a) * 0.2, y, math.sin(a) * 0.2), (math.cos(a), 0.5, math.sin(a)), 0.26, 0.12, 0.025))
part('Leaves', *merge(*leaves), LEAF, 'SmoothPlastic')
finish('sword-3', 'ThornSword', 'Thornroot Blade')
