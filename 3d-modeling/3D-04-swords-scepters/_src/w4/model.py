"""3D-04 w4: Lunar Scepter. Navy shaft with silver bands and raised silver
stars; a silver crescent moon crowns it, holding a gold five-point star and
a pale blue moonstone."""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from common import *

NAVY = (30, 36, 84)
SILVER = (214, 222, 236)
GOLD = (246, 196, 70)
MOON = (170, 220, 255)

reset()
part('Shaft', *lathe([(-1.1, 0.075), (-0.5, 0.09), (0.5, 0.09), (1.7, 0.08)], n=10), NAVY, 'SmoothPlastic')
part('Grip', *ribbed(-0.5, 0.5, 0.1, n=10, step=0.07), NAVY, 'Fabric')
bands = [lathe([(y - 0.04, 0.1), (y, 0.12), (y + 0.04, 0.1)], n=10) for y in (-0.55, 0.55, 1.15)]
part('SilverBands', *merge(*bands), SILVER, 'Metal')
part('Foot', *loft([(-1.18, ngon(0.08, 8)), (-1.08, ngon(0.1, 8))], apex_start=(-1.32, 0, 0)), SILVER, 'Metal')
stars = []
for i, y in enumerate((0.75, 0.95, 1.4, 1.55)):
    a = i * 1.7
    pts = [(math.cos(b) * (0.045 if k % 2 == 0 else 0.018), math.sin(b) * (0.045 if k % 2 == 0 else 0.018)) for k, b in
           enumerate([k * math.pi / 4 for k in range(8)])]
    v = [(math.cos(a) * 0.09 + px * math.sin(a), y + py, math.sin(a) * 0.09 - px * math.cos(a)) for (px, py) in pts]
    v += [(math.cos(a) * 0.115 + px * 0.6 * math.sin(a), y + py * 0.6, math.sin(a) * 0.115 - px * 0.6 * math.cos(a)) for (px, py) in pts]
    f = [[k, (k + 1) % 8, 8 + (k + 1) % 8, 8 + k] for k in range(8)] + [list(range(8, 16))]
    stars.append((v, f))
part('Stars', *merge(*stars), SILVER, 'Metal')
part('Neck', *lathe([(1.68, 0.08), (1.78, 0.13), (1.86, 0.1)], n=10), SILVER, 'Metal')
# crescent moon: beveled crescent facing front/back
outer = [(math.cos(a) * 0.42, 2.25 + math.sin(a) * 0.42) for a in [math.radians(d) for d in range(-120, 121, 12)]]
inner = [(0.14 + math.cos(a) * 0.32, 2.25 + math.sin(a) * 0.3) for a in [math.radians(d) for d in range(110, -111, -11)]]
crescent = [(x - 0.1, y) for (x, y) in outer + inner]
sc = lambda k: [(x * k, 2.25 + (y - 2.25) * k) for (x, y) in crescent]
part('Crescent', *loft([(-0.08, sc(0.94)), (-0.05, sc(1.0)), (0.05, sc(1.0)), (0.08, sc(0.94))], axis='z'), SILVER, 'Metal')
star = [(0.1 + math.cos(b) * (0.17 if k % 2 == 0 else 0.07), 2.25 + math.sin(b) * (0.17 if k % 2 == 0 else 0.07))
        for k, b in enumerate([math.pi / 2 + k * math.pi / 5 for k in range(10)])]
ssc = lambda k: [(0.1 + (x - 0.1) * k, 2.25 + (y - 2.25) * k) for (x, y) in star]
part('Star', *loft([(-0.07, ssc(0.85)), (-0.04, ssc(1.0)), (0.04, ssc(1.0)), (0.07, ssc(0.85))], axis='z'), GOLD, 'Metal')
part('Moonstone', *merge(gem(0.1, 2.25, -0.07, 0.05, n=8, axis='-z'), gem(0.1, 2.25, 0.07, 0.05, n=8, axis='z')), MOON, 'Neon')
finish('scepter-4', 'MoonScepter', 'Lunar Scepter')
