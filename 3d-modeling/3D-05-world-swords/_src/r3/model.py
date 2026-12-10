"""3D-05 r3: Desert, starter sword - Nomad's Blade.
A sturdy sun-bleached steel sword with bronze edge bands and a sand-colored
cloth-wrapped grip with a trailing tassel; carved sun-and-dune reliefs on the
blade; bronze crescent guard with turquoise studs; bronze dome pommel."""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from common import *

STEEL = (222, 214, 196)
BRONZE = (184, 120, 60)
SAND = (226, 202, 156)
CLOTH = (176, 72, 48)
TURQ = (54, 190, 180)

reset()
part('Grip', *ribbed(-0.64, 0.6, 0.125, n=10, step=0.09, depth=0.018), SAND, 'Fabric')
part('Collars', *merge(lathe([(0.52, 0.14), (0.56, 0.16), (0.6, 0.14)], n=10), lathe([(-0.66, 0.14), (-0.62, 0.16), (-0.58, 0.14)], n=10)),
     BRONZE, 'Metal')
part('Wrap', *tube(helix(-0.56, 0.5, 0.13, 2.8, steps=64), 0.02, n=6), CLOTH, 'Fabric')
part('Pommel', *lathe([(-0.62, 0.12), (-0.66, 0.17), (-0.74, 0.17), (-0.82, 0.12), (-0.86, 0.05)], n=12), BRONZE, 'Metal')
part('Tassel', *merge(tube([(0, -0.86, 0), (0.05, -1.0, 0.02), (0.07, -1.18, 0.04)], 0.025, n=6, point_end=True),
                      ico(0.07, -1.2, 0.04, 0.05, 1)), CLOTH, 'Fabric')
# crescent guard, tips curving toward the blade, turquoise studs
rings = []
for x, h, d, dy in ((-0.72, 0.06, 0.1, 0.22), (-0.55, 0.11, 0.16, 0.09), (-0.3, 0.15, 0.22, 0.02), (0.0, 0.17, 0.26, 0.0),
                    (0.3, 0.15, 0.22, 0.02), (0.55, 0.11, 0.16, 0.09), (0.72, 0.06, 0.1, 0.22)):
    rings.append((x, [(u + 0.64 + dy, w2) for (u, w2) in rect(h, d, min(h, d) * 0.3)]))
part('Guard', *loft(rings, axis='x'), BRONZE, 'Metal')
studs = [gem(x, 0.64 + (0.02 if abs(x) > 0.2 else 0), sz * 0.12, 0.04, n=6, axis='z' if sz > 0 else '-z') for x in (-0.32, 0.0, 0.32) for sz in (-1, 1)]
part('Studs', *merge(*studs), TURQ, 'SmoothPlastic')
# blade
W = 0.28
w = sword_width(W, 3.65, 4.72)
ys = sample_ys(0.62, 4.68, 0.1)
body, el, er = blade_parts(ys, lambda y: 0.0, w, w, blade_thick(w, W, 0.14), lambda y: 0.085, (0.0, 4.72), edge_fill=(3.65, 4.4))
part('Blade', *body, STEEL, 'Metal')
part('Edges', *merge(el, er), BRONZE, 'Metal')
# sun over dunes relief near the guard, dune ridges up the blade
rel = []
rel.append(relief([(math.cos(a) * 0.08, 1.1 + math.sin(a) * 0.08) for a in [k * math.pi / 8 for k in range(16)]], 0.07, 0.022, inset=0.2))
for k in range(8):
    a = k * math.pi / 4
    rel.append(relief([(math.cos(a - 0.12) * 0.11, 1.1 + math.sin(a - 0.12) * 0.11), (math.cos(a) * 0.17, 1.1 + math.sin(a) * 0.17),
                       (math.cos(a + 0.12) * 0.11, 1.1 + math.sin(a + 0.12) * 0.11)], 0.07, 0.016, inset=0.1))
for y in (1.6, 2.1, 2.6, 3.1):
    pts = [(x / 10 - 0.2, y + 0.05 * math.sin(x * 0.9)) for x in range(5)]
    top = [(x, yy + 0.035) for (x, yy) in pts]
    rel.append(relief(pts + top[::-1], 0.07, 0.016, inset=0.05))
part('Reliefs', *merge(*rel), BRONZE, 'Metal')
finish('result-3', 'NomadSword', "Desert · Nomad's Blade (starter)")
