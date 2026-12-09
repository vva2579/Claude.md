"""3D-03 r1: Frost Greatsword. Pale steel blade with ice edge bands, a
raised ice ridge, ice-shard reliefs climbing both faces and a frost rune on
the ricasso; guard of ice shards; white-wrapped grip; ice spike pommel."""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from common import *

STEEL = (198, 214, 232)
ICE = (168, 222, 255)
ICE_LIGHT = (220, 242, 255)
SILVER = (214, 220, 232)
WRAP = (226, 234, 246)

reset()
part('Grip', *ribbed(-0.56, 0.5, 0.125, n=12, step=0.07), WRAP, 'Fabric')
for nm, y in (('FerruleLow', -0.6), ('FerruleHigh', 0.54)):
    part(nm, *loft([(y - 0.05, ngon(0.14, 12)), (y, ngon(0.165, 12)), (y + 0.05, ngon(0.14, 12))]), SILVER, 'Metal')
part('Pommel', *loft([(-0.74, ngon(0.12, 6)), (-0.66, ngon(0.15, 6))], apex_start=(-1.02, 0, 0)), ICE, 'Glass', 0.08)
# guard: hexagonal block with ice shards fanning up and out
part('GuardBlock', *loft([(0.56, ngon(0.24, 6, 0, sx=1.5, sz=0.75)), (0.74, ngon(0.26, 6, 0, sx=1.5, sz=0.75)),
                          (0.82, ngon(0.18, 6, 0, sx=1.5, sz=0.75))]), SILVER, 'Metal')
shards = []
for s in (-1, 1):
    for (bx, by, ang, L, r) in ((0.3, 0.68, 0.15, 0.62, 0.07), (0.28, 0.72, 0.55, 0.48, 0.06), (0.25, 0.64, -0.25, 0.4, 0.05)):
        v, f = spike((bx, by), (math.cos(ang), math.sin(ang)), L, r)
        v = [(s * x, y, z) for (x, y, z) in v]
        shards.append((v, f if s > 0 else [list(reversed(q)) for q in f]))
part('GuardShards', *merge(*shards), ICE, 'Glass', 0.08)
# blade: stepped ricasso, broad body, long point
ys = sample_ys(0.8, 4.25, 0.14, extra=(1.05, 1.1))
w = lambda y: 0.2 if y < 1.05 else (0.3 - (y - 1.1) * 0.012 if y < 3.7 else 0.267 - (y - 3.7) * 0.18)
body, el, er = blade_parts(ys, lambda y: 0.0, w, w, lambda y: 0.13, lambda y: 0.075, (0.0, 4.88))
part('Blade', *body, STEEL, 'Metal')
part('Edges', *merge(el, er), ICE, 'Glass', 0.06)
part('Ridge', *ridge(sample_ys(1.15, 4.3, 0.3), lambda y: 0.0, lambda y: 0.1 * (1 - (y - 1.15) / 4), lambda y: 0.088,
                     tip=(0.0, 4.6)), ICE, 'Ice')
# ice-shard reliefs climbing both faces, alternating sides of the ridge
reliefs = []
for i in range(7):
    y = 1.35 + i * 0.36
    s = 1 if i % 2 == 0 else -1
    cxp = s * 0.13
    poly = [(cxp, y - 0.13), (cxp + s * 0.055, y), (cxp + s * 0.015, y + 0.16), (cxp - s * 0.03, y + 0.02)]
    reliefs.append(relief(poly, 0.065, 0.022))
# frost rune on the ricasso: six-point star
star = [(math.cos(a) * (0.075 if k % 2 == 0 else 0.035), 0.93 + math.sin(a) * (0.075 if k % 2 == 0 else 0.035))
        for k, a in enumerate([i * math.pi / 6 + math.pi / 2 for i in range(12)])]
reliefs.append(relief(star, 0.065, 0.02))
part('Frost', *merge(*reliefs), ICE_LIGHT, 'Ice')
finish(1, 'FrostSword', 'Frost Greatsword')
