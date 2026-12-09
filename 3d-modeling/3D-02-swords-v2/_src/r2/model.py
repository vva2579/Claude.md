"""3D-02 r2: Crystal Sword v2. A long faceted crystal blade fixed in a
silver socket, crystal growths at its base, crescent guard tipped with
crystals, navy grip, claw pommel holding a crystal."""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from common import *

SILVER = (210, 218, 232)
CRYSTAL = (120, 224, 255)
DEEP = (40, 150, 220)
NAVY = (36, 42, 80)

reset()
part('Grip', *ribbed(-0.56, 0.5, 0.12, n=10), NAVY, 'Fabric')
for nm, y in (('CollarLow', -0.6), ('CollarHigh', 0.53)):
    part(nm, *loft([(y - 0.05, ngon(0.14, 10)), (y, ngon(0.165, 10)), (y + 0.05, ngon(0.14, 10))]), SILVER, 'Metal')
# claw pommel: 4 silver prongs around a downward crystal
part('PommelCup', *loft([(-0.78, ngon(0.12, 8)), (-0.7, ngon(0.16, 8)), (-0.65, ngon(0.11, 8))]), SILVER, 'Metal')
claws = []
for i in range(4):
    a = i * math.pi / 2 + math.pi / 4
    v, f = loft([(0, diamond(0.06, 0.05)), (0.16, diamond(0.04, 0.035))], apex_end=(0.24, 0, 0))
    v = [(math.cos(a) * (0.13 + y * 0.25), -0.78 - y * 0.95, math.sin(a) * (0.13 + y * 0.25)) for (x, y, z) in v]
    claws.append((v, f))
part('PommelClaws', *merge(*claws), SILVER, 'Metal')
part('PommelCrystal', *loft([(-0.84, ngon(0.11, 6)), (-0.78, ngon(0.11, 6))], apex_start=(-1.08, 0, 0),
                           apex_end=(-0.7, 0, 0)), CRYSTAL, 'Glass', 0.15)
# crescent guard with crystal tips
rings = []
for x, h, d, dy in ((-0.86, 0.06, 0.08, 0.36), (-0.74, 0.1, 0.12, 0.22), (-0.55, 0.13, 0.17, 0.09), (-0.28, 0.15, 0.21, 0.02),
                    (0.0, 0.17, 0.24, 0.0), (0.28, 0.15, 0.21, 0.02), (0.55, 0.13, 0.17, 0.09), (0.74, 0.1, 0.12, 0.22),
                    (0.86, 0.06, 0.08, 0.36)):
    rings.append((x, [(u + 0.66 + dy, w) for (u, w) in ngon(h * 0.75, 8, math.pi / 8, sz=d / h)]))
part('Guard', *loft(rings, axis='x'), SILVER, 'Metal')
tips = []
for s in (-1, 1):
    v, f = loft([(0, ngon(0.055, 6)), (0.12, ngon(0.05, 6))], apex_end=(0.3, 0, 0))
    v = [(s * (0.9 + y * 0.45) + x, 1.0 + y * 0.8, z) for (x, y, z) in v]
    tips.append((v, f) if s > 0 else (v, [list(reversed(q)) for q in f]))
part('GuardCrystals', *merge(*tips), CRYSTAL, 'Glass', 0.15)
part('Socket', *loft([(0.7, ngon(0.2, 8, 0, sx=1.25, sz=0.7)), (0.84, ngon(0.22, 8, 0, sx=1.25, sz=0.7)),
                      (0.9, ngon(0.17, 8, 0, sx=1.25, sz=0.7))]), SILVER, 'Metal')
# faceted crystal blade, fixed in the socket
facet = lambda r: ngon(r, 8, 0, sx=1.3, sz=0.42)
part('Blade', *loft([(0.82, facet(0.17)), (1.3, facet(0.21)), (2.6, facet(0.22)), (3.7, facet(0.19)), (4.2, facet(0.13))],
                    apex_end=(4.85, 0, 0)), CRYSTAL, 'Glass', 0.18)
part('BladeCore', *loft([(0.9, facet(0.07)), (3.8, facet(0.06))], apex_end=(4.3, 0, 0)), DEEP, 'Glass', 0.05)
growths = []
for i, (a, h, s) in enumerate(((0.5, 0.55, 0.06), (2.3, 0.42, 0.05), (3.8, 0.5, 0.055), (5.2, 0.36, 0.045))):
    v, f = loft([(0, ngon(s, 6)), (h * 0.6, ngon(s * 0.9, 6))], apex_end=(h, 0, 0))
    tilt = 0.5
    v = [(x * math.cos(tilt) + y * math.sin(tilt), y * math.cos(tilt) - x * math.sin(tilt), z) for (x, y, z) in v]
    growths.append(translate(rot_y((v, f), a), dy=0.86))
part('Growths', *merge(*growths), CRYSTAL, 'Glass', 0.15)
finish(2, 'CrystalSword', 'Crystal Sword v2')
