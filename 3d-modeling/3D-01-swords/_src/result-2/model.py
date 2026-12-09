"""3D-01 r2: Crystal Sword (Blender, low-poly).
A hexagonal crystal blade that floats above a silver crescent guard, three
small shards orbit it. Run: python model.py -> ../../result-2/"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', '..', '_blender'))
from lowpoly import *

SILVER = (206, 214, 228)
CRYSTAL = (128, 226, 255)
CORE = (90, 205, 255)
NAVY = (38, 44, 78)

reset()
part('Grip', *loft([(-0.5, ngon(0.115, 8, math.pi / 8)), (0.0, ngon(0.13, 8, math.pi / 8)),
                    (0.5, ngon(0.115, 8, math.pi / 8))]), NAVY, 'Fabric')
for i, y in enumerate((-0.42, 0.42)):
    part(f'Ring{i + 1}', *loft([(y - 0.04, ngon(0.15, 8, math.pi / 8)), (y + 0.04, ngon(0.15, 8, math.pi / 8))]),
         SILVER, 'Metal')
# pommel: silver cup holding a crystal that points down
part('PommelCap', *loft([(-0.64, ngon(0.17, 6)), (-0.56, ngon(0.17, 6)), (-0.5, ngon(0.1, 6))]), SILVER, 'Metal')
part('PommelGem', *loft([(-0.64, ngon(0.13, 6)), (-0.6, ngon(0.13, 6))], apex_start=(-0.92, 0, 0)),
     CRYSTAL, 'Glass', 0.1)
# crescent guard: thin silver arc, tips sweep up
rings = []
for x, h, d, dy in ((-0.78, 0.05, 0.08, 0.34), (-0.62, 0.1, 0.14, 0.17), (-0.36, 0.14, 0.2, 0.05), (0.0, 0.16, 0.24, 0.0),
                    (0.36, 0.14, 0.2, 0.05), (0.62, 0.1, 0.14, 0.17), (0.78, 0.05, 0.08, 0.34)):
    rings.append((x, [(u + 0.6 + dy, w) for (u, w) in diamond(h * 1.6, d)]))
part('Guard', *loft(rings, axis='x'), SILVER, 'Metal')
part('GuardGem', *merge(gem(0, 0.6, -0.1, 0.13, n=6, axis='-z'), gem(0, 0.6, 0.1, 0.13, n=6, axis='z')),
     CRYSTAL, 'Glass', 0.05)
# floating crystal blade: hexagonal prism, pointed at both ends
hexr = lambda r: ngon(r, 6, 0, sx=1.25, sz=0.5)
part('Blade', *loft([(0.98, hexr(0.2)), (2.95, hexr(0.18))], apex_start=(0.78, 0, 0), apex_end=(3.62, 0, 0)),
     CRYSTAL, 'Glass', 0.12)
part('Core', *loft([(1.05, ngon(0.06, 6, 0, sx=1.3, sz=0.6)), (2.9, ngon(0.05, 6, 0, sx=1.3, sz=0.6))],
                   apex_start=(0.92, 0, 0), apex_end=(3.35, 0, 0)), CORE, 'Neon')
# orbiting shards (placed around the blade; the animator moves them)
for i in range(3):
    a = i * 2 * math.pi / 3
    v, f = loft([(-0.08, ngon(0.06, 4)), (0.08, ngon(0.06, 4))], apex_start=(-0.2, 0, 0), apex_end=(0.2, 0, 0))
    part(f'Shard{i + 1}', *translate((v, f), dx=math.cos(a) * 0.45, dy=1.5 + i * 0.55, dz=math.sin(a) * 0.45),
         CRYSTAL, 'Glass', 0.1)
export(os.path.join(HERE, '..', '..', 'result-2'), 'CrystalSword')
