"""3D-03 r4: Tidecaller Scimitar. Curved teal-steel blade that widens toward
the tip, white-gold edge bands, a chain of curling wave reliefs on both
faces, coral-branch guard, pearl pommel."""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from common import *

TEAL = (72, 150, 164)
GOLDW = (240, 222, 172)
AQUA = (176, 232, 232)
CORAL = (240, 118, 106)
PEARL = (246, 240, 228)
WRAP = (34, 70, 92)

reset()
part('Grip', *ribbed(-0.56, 0.5, 0.12, n=12, step=0.07), WRAP, 'Fabric')
for nm, y in (('RingLow', -0.6), ('RingHigh', 0.54)):
    part(nm, *loft([(y - 0.05, ngon(0.135, 12)), (y, ngon(0.16, 12)), (y + 0.05, ngon(0.135, 12))]), GOLDW, 'Metal')
part('Pearl', *ico(0, -0.82, 0, 0.17, 2), PEARL, 'SmoothPlastic')
part('PearlCup', *loft([(-0.72, ngon(0.15, 12)), (-0.66, ngon(0.12, 12))]), GOLDW, 'Metal')
# coral guard: a bar with branching coral arms
part('GuardBar', *crossbar([(-0.5, 0.11, 0.1), (-0.2, 0.15, 0.14), (0.2, 0.15, 0.14), (0.5, 0.11, 0.1)], 0.64), GOLDW, 'Metal')
coral = []
for s in (-1, 1):
    for (b, d, L, r, curl) in (((0.42, 0.66), (0.7, 0.8), 0.46, 0.08, 0.4), ((0.62, 0.9), (0.15, 1.0), 0.26, 0.055, -0.3),
                               ((0.7, 0.84), (1.0, 0.2), 0.2, 0.05, 0.2), ((0.4, 0.62), (0.9, -0.4), 0.32, 0.065, 0.5),
                               ((0.62, 0.52), (0.6, -0.8), 0.2, 0.05, 0.0)):
        v, f = spike(b, d, L, r, n=6, curl=curl)
        v = [(s * x, y, z) for (x, y, z) in v]
        coral.append((v, f if s > 0 else [list(reversed(q)) for q in f]))
part('Coral', *merge(*coral), CORAL, 'SmoothPlastic')
# scimitar: curves back, widens toward the tip
ys = sample_ys(0.72, 4.25, 0.12)
cx = lambda y: -0.38 * ((y - 0.72) / 3.6) ** 1.7
wl = lambda y: 0.2 if y < 3.9 else max(0.03, 0.2 - (y - 3.9) * 0.4)
wr = lambda y: (0.22 + 0.16 * ((y - 0.72) / 3.2) ** 1.4) if y < 3.95 else 0.38 - (y - 3.95) * 1.1
body, el, er = blade_parts(ys, cx, wl, wr, lambda y: 0.12, lambda y: 0.075, (-0.48, 4.62))
part('Blade', *body, TEAL, 'Metal')
part('Edges', *merge(el, er), GOLDW, 'Metal')
waves = []
for i in range(6):
    y = 1.15 + i * 0.47
    c = cx(y) + 0.02
    # crescent wave crest curling toward the tip
    outer = [(c + 0.13 * math.cos(a), y + 0.13 * math.sin(a)) for a in [math.radians(d) for d in range(-150, 91, 30)]]
    inner = [(c + 0.02 + 0.08 * math.cos(a), y + 0.03 + 0.08 * math.sin(a)) for a in [math.radians(d) for d in range(90, -151, -30)]]
    waves.append(relief(outer + inner, 0.058, 0.02, inset=0.08))
part('Waves', *merge(*waves), AQUA, 'Metal')
finish(4, 'TideSword', 'Tidecaller Scimitar')
