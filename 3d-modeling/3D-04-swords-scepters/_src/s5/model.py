"""3D-04 s5: Leviathan Blade. A deep-sea blue blade lined on both edges with
rows of white shark teeth ending in one big tooth, teal glowing lures set in
sockets down the center, a shark-jaw guard and a forked tail-fin pommel."""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from common import *

DEEP = (36, 66, 98)
DEEP_DARK = (22, 40, 62)
TOOTH = (242, 238, 226)
TEAL = (60, 232, 220)
SKIN = (112, 124, 136)

reset()
part('Grip', *ribbed(-0.56, 0.5, 0.12, n=10, step=0.07, depth=0.012), SKIN, 'Fabric')
for nm, y in (('CollarLow', -0.6), ('CollarHigh', 0.54)):
    part(nm, *loft([(y - 0.05, ngon(0.14, 10)), (y, ngon(0.165, 10)), (y + 0.05, ngon(0.14, 10))]), DEEP_DARK, 'Metal')
fins = []
for s in (-1, 1):
    f = leaf((0, -0.64, 0), (0.75 * s, -1, 0), 0.42, 0.18, 0.05)
    fins.append(f)
part('TailFin', *merge(*fins), DEEP, 'SmoothPlastic')
# shark-jaw guard: upper and lower jaw arcs with teeth
jaw = []
teeth = []
for s in (-1, 1):
    arc = curve((0, 0.62, 0.0), (0.5 * s, 0.95, 0.0), (0.18 * s, -0.12, 0.0), 12)
    jaw.append(tube(arc, lambda t: 0.085 * (1 - t * 0.6), n=8, point_end=True))
    for k in range(2, 11, 2):
        p = arc[k]
        teeth.append(spike((p[0], p[1]), (-0.3 * s, 1), 0.1, 0.03, n=5))
part('Jaw', *merge(*jaw, ico(0, 0.64, 0, 1.0, 2, sx=0.2, sy=0.12, sz=0.17)), DEEP_DARK, 'SmoothPlastic')
part('JawTeeth', *merge(*teeth), TOOTH, 'SmoothPlastic')
# blade with tooth rows on both edges
ys = sample_ys(0.75, 4.2, 0.13)
w = lambda y: 0.25 - (y - 0.75) * 0.01 if y < 3.8 else 0.215 * (1 - ((y - 3.8) / 0.9) ** 1.2)
body, el, er = blade_parts(ys, lambda y: 0.0, w, w, lambda y: 0.14, lambda y: 0.05, (0.0, 4.7))
part('Blade', *merge(body, el, er), DEEP, 'SmoothPlastic')
rows = []
y = 0.95
while y < 3.95:
    for s in (-1, 1):
        rows.append(spike((s * (w(y) - 0.02), y), (s, 0.25), 0.1, 0.045, n=4, flat=0.45))
    y += 0.16
rows.append(loft([(4.35, diamond(0.14, 0.09))], apex_start=None, apex_end=(4.92, 0, 0)))
part('Teeth', *merge(*rows), TOOTH, 'SmoothPlastic')
socks, lures = [], []
for y in (1.3, 2.05, 2.8, 3.45):
    sk, gm = socket_gem(0, y, 0.07, 0.06, n=8)
    socks.append(sk)
    lures.append(gm)
part('Sockets', *merge(*socks), DEEP_DARK, 'Metal')
part('Lures', *merge(*lures), TEAL, 'Neon')
finish('sword-5', 'LeviathanSword', 'Leviathan Blade')
