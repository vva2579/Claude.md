"""3D-04 s1: Serpent Fang. The blade is an ivory fang coming out of a cobra's
open hood; emerald scales climb the fang's base; the grip is the snake's
coiled body; the pommel is its rattle tail."""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from common import *

IVORY = (238, 228, 204)
IVORY_EDGE = (252, 248, 236)
EMERALD = (36, 148, 92)
EMERALD_DARK = (20, 84, 56)
GOLD = (236, 184, 64)
RED = (210, 40, 40)

reset()
part('Grip', *ribbed(-0.56, 0.5, 0.115, n=10, step=0.08), EMERALD_DARK, 'Fabric')
part('Coil', *tube(helix(-0.55, 0.5, 0.13, 3.2, steps=64), 0.045, n=8), EMERALD, 'SmoothPlastic')
rattle = []
for i, (y, r) in enumerate(((-0.66, 0.12), (-0.8, 0.105), (-0.93, 0.085), (-1.03, 0.06))):
    rattle.append(loft([(y - 0.065, ngon(r * 0.7, 8)), (y - 0.03, ngon(r, 8)), (y + 0.03, ngon(r, 8)), (y + 0.06, ngon(r * 0.75, 8))]))
part('Rattle', *merge(*rattle), GOLD, 'Metal')
# cobra hood: a domed, flared hood behind the fang base, gold pattern + eyes
part('Hood', *ico(0, 0.82, 0, 1.0, 2, sx=0.56, sy=0.42, sz=0.17), EMERALD, 'SmoothPlastic')
part('HoodRim', *ico(0, 0.8, 0, 1.0, 2, sx=0.6, sy=0.45, sz=0.12), EMERALD_DARK, 'SmoothPlastic')
pattern = []
for s in (-1, 1):
    pattern.append(relief([(s * 0.22, 0.72), (s * 0.32, 0.86), (s * 0.22, 1.0), (s * 0.12, 0.86)], 0.15, 0.025))
part('HoodPattern', *merge(*pattern), GOLD, 'Metal')
eyes = [gem(sx, 1.02, sz * 0.13, 0.045, n=6, axis='z' if sz > 0 else '-z') for sx in (-0.13, 0.13) for sz in (-1, 1)]
part('Eyes', *merge(*eyes), RED, 'Neon')
fangs = [spike((sx, 0.62), (0, -1), 0.18, 0.03, n=5) for sx in (-0.08, 0.08)]
part('SmallFangs', *merge(*[translate(m, dz=-0.12) for m in fangs]), IVORY, 'SmoothPlastic')
# fang blade: gentle curve, one smooth taper into a clean point
ys = sample_ys(0.95, 4.45, 0.12)
cx = lambda y: 0.16 * ((y - 0.95) / 3.9) ** 2
w = lambda y: 0.3 * (1 - ((y - 0.95) / 4.0) ** 1.8) + 0.01
body, el, er = blade_parts(ys, cx, w, w, lambda y: 0.14 * (1 - (y - 0.95) / 6), lambda y: 0.07, (cx(4.85) + 0.01, 4.85))
part('Fang', *body, IVORY, 'SmoothPlastic')
part('FangEdge', *merge(el, er), IVORY_EDGE, 'Marble')
# emerald scales climbing the base of the fang (rows of sculpted scales)
scales = []
for row in range(5):
    y = 1.08 + row * 0.13
    n = 4 if row % 2 == 0 else 3
    for k in range(n):
        x = cx(y) + (k - (n - 1) / 2) * 0.13
        arc = [(x + 0.06 * math.cos(a), y + 0.07 * math.sin(a)) for a in [math.radians(d) for d in range(200, 341, 28)]]
        arc += [(x + 0.06, y + 0.04), (x, y + 0.075), (x - 0.06, y + 0.04)]
        scales.append(relief(arc, 0.066 - row * 0.002, 0.025, inset=0.2))
part('Scales', *merge(*scales), EMERALD, 'SmoothPlastic')
finish('sword-1', 'SerpentSword', 'Serpent Fang')
