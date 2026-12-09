"""3D-01 r5: Legendary Sword (Blender, low-poly).
Broad white-silver blade with a gold inlay and five violet rune gems, big
winged gold guard with a violet heart gem, and a gold halo that floats
around the blade. Run: python model.py -> ../../result-5/"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', '..', '_blender'))
from lowpoly import *

WHITE = (236, 239, 247)
GOLD = (242, 190, 70)
VIOLET = (176, 98, 255)
PURPLE = (72, 36, 112)

reset()
part('Grip', *loft([(-0.52, ngon(0.12, 8, math.pi / 8)), (0.0, ngon(0.135, 8, math.pi / 8)),
                    (0.52, ngon(0.12, 8, math.pi / 8))]), PURPLE, 'Fabric')
for i, y in enumerate((-0.4, 0.0, 0.4)):
    part(f'GoldRing{i + 1}', *loft([(y - 0.035, ngon(0.152, 8, math.pi / 8)), (y + 0.035, ngon(0.152, 8, math.pi / 8))]),
         GOLD, 'Metal')
part('Pommel', *loft([(-0.78, ngon(0.16, 8, math.pi / 8)), (-0.62, ngon(0.2, 8, math.pi / 8)),
                      (-0.52, ngon(0.11, 8, math.pi / 8))], apex_start=(-0.9, 0, 0)), GOLD, 'Metal')
part('PommelGem', *merge(gem(0, -0.68, -0.19, 0.08, n=6, axis='-z'), gem(0, -0.68, 0.19, 0.08, n=6, axis='z')),
     VIOLET, 'Neon')
# winged guard: wide gold arc, tips swept up and out like wings
rings = []
for x, h, d, dy in ((-1.0, 0.04, 0.06, 0.5), (-0.9, 0.1, 0.1, 0.36), (-0.72, 0.16, 0.16, 0.18), (-0.45, 0.2, 0.22, 0.05),
                    (-0.18, 0.26, 0.3, 0.0), (0.18, 0.26, 0.3, 0.0), (0.45, 0.2, 0.22, 0.05), (0.72, 0.16, 0.16, 0.18),
                    (0.9, 0.1, 0.1, 0.36), (1.0, 0.04, 0.06, 0.5)):
    rings.append((x, [(u + 0.66 + dy, w) for (u, w) in diamond(h * 1.4, d)]))
part('Guard', *loft(rings, axis='x'), GOLD, 'Metal')
part('HeartGem', *merge(gem(0, 0.68, -0.15, 0.17, n=8, axis='-z'), gem(0, 0.68, 0.15, 0.17, n=8, axis='z')),
     VIOLET, 'Neon')
# broad blade with a slight leaf flare
part('Blade', *loft([(0.78, hexblade(0.5, 0.11)), (1.3, hexblade(0.58, 0.11)), (2.7, hexblade(0.52, 0.11)),
                     (3.5, hexblade(0.42, 0.1)), (3.85, hexblade(0.26, 0.09))], apex_end=(4.25, 0, 0)), WHITE, 'Metal')
part('Inlay', *loft([(0.85, rect(0.15, 0.114)), (3.45, rect(0.11, 0.114))], apex_end=(3.7, 0, 0)), GOLD, 'Metal')
# five rune gems along the inlay (lit in a wave by the animator)
for i in range(5):
    y = 1.15 + i * 0.5
    part(f'Rune{i + 1}', *loft([(y - 0.04, diamond(0.1, 0.122)), (y + 0.04, diamond(0.1, 0.122))],
                               apex_start=(y - 0.11, 0, 0), apex_end=(y + 0.11, 0, 0)), VIOLET, 'Neon')
# halo: thin octagonal gold ring floating around the blade
n, ro, ri, h, cy = 10, 0.52, 0.44, 0.06, 1.9
verts, faces = [], []
for i in range(n):
    a = 2 * math.pi * i / n
    for (r, yy) in ((ro, -h / 2), (ro, h / 2), (ri, h / 2), (ri, -h / 2)):
        verts.append((math.cos(a) * r, cy + yy, math.sin(a) * r))
for i in range(n):
    j = (i + 1) % n
    for k in range(4):
        k2 = (k + 1) % 4
        faces.append([i * 4 + k, j * 4 + k, j * 4 + k2, i * 4 + k2])
part('Halo', verts, faces, GOLD, 'Metal')
export(os.path.join(HERE, '..', '..', 'result-5'), 'LegendarySword')
