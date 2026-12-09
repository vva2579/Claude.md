"""3D-03 r3: Shadow Reaver. Slightly curved gunmetal blade with violet steel
edge bands, a notch and hooked tip, three violet gems in beveled sockets
joined by a raised spine, bat-wing guard, violet-wrapped grip."""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from common import *

GUNMETAL = (60, 62, 76)
VIOLET = (150, 92, 232)
GEM = (178, 110, 255)
WRAP = (52, 30, 80)
DARK = (34, 34, 42)

reset()
part('Grip', *ribbed(-0.56, 0.5, 0.12, n=10, step=0.07), WRAP, 'Fabric')
for nm, y in (('CapLow', -0.6), ('CapHigh', 0.54)):
    part(nm, *loft([(y - 0.05, ngon(0.13, 8)), (y, ngon(0.16, 8)), (y + 0.05, ngon(0.13, 8))]), DARK, 'Metal')
part('Pommel', *loft([(-0.78, ngon(0.11, 4)), (-0.66, ngon(0.14, 4))], apex_start=(-1.05, 0, 0)), DARK, 'Metal')
part('PommelGem', *merge(gem(0, -0.72, -0.12, 0.06, n=6, axis='-z'), gem(0, -0.72, 0.12, 0.06, n=6, axis='z')), GEM, 'Neon')
# bat-wing guard: scalloped wing plates
wing = []
outline = [(0.12, 0.62), (0.45, 0.66), (0.78, 0.9), (0.72, 0.74), (0.62, 0.7), (0.58, 0.58), (0.46, 0.6), (0.4, 0.5),
           (0.28, 0.54), (0.12, 0.5)]
for s in (-1, 1):
    pts = [(s * x, y) for (x, y) in outline]
    v = [(x, y, -0.06) for (x, y) in pts] + [(x, y, 0.06) for (x, y) in pts]
    n = len(pts)
    f = [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)] + [list(range(n))[::-1], list(range(n, 2 * n))]
    wing.append((v, f))
part('Wings', *merge(*wing), DARK, 'Metal')
part('GuardCore', *loft([(0.5, ngon(0.16, 8, math.pi / 8, sx=1.2)), (0.68, ngon(0.18, 8, math.pi / 8, sx=1.2)),
                         (0.78, ngon(0.12, 8, math.pi / 8, sx=1.2))]), VIOLET, 'Metal')
# curved blade with a back-edge notch and hooked tip
ys = sample_ys(0.8, 4.2, 0.12, extra=(3.55, 3.65, 3.8))
cx = lambda y: 0.22 * ((y - 0.8) / 3.6) ** 2
wl = lambda y: (0.22 if not (3.55 < y < 3.8) else 0.12) * (1 if y < 3.9 else max(0.2, 1 - (y - 3.9) * 2.2))
wr = lambda y: 0.26 + 0.04 * math.sin((y - 0.8) / 3.4 * math.pi) if y < 3.9 else 0.3 - (y - 3.9) * 0.6
body, el, er = blade_parts(ys, cx, wl, wr, lambda y: 0.13, lambda y: 0.07, (0.36, 4.75))
part('Blade', *body, GUNMETAL, 'Metal')
part('Edges', *merge(el, er), VIOLET, 'Metal')
sockets, gems, spines = [], [], []
for y in (1.25, 2.0, 2.75):
    sk, gm = socket_gem(cx(y), y, 0.062, 0.07)
    sockets.append(sk)
    gems.append(gm)
for (a, b) in ((1.38, 1.87), (2.13, 2.62), (2.88, 3.9)):
    spines.append(ridge(sample_ys(a, b, 0.12), cx, lambda y: 0.07, lambda y: 0.085))
part('Sockets', *merge(*sockets, *spines), DARK, 'Metal')
part('Gems', *merge(*gems), GEM, 'Neon')
finish(3, 'ShadowSword', 'Shadow Reaver')
