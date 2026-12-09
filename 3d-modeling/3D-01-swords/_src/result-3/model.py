"""3D-01 r3: Flame Sword (Blender, low-poly).
Wavy obsidian flamberge blade split by a molten core (three Neon segments so
it can ignite guard-to-tip), iron horned guard, red leather grip.
Run: python model.py -> ../../result-3/"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', '..', '_blender'))
from lowpoly import *

OBSIDIAN = (52, 42, 46)
IRON = (74, 68, 72)
EMBER = (255, 124, 32)
LEATHER = (124, 32, 26)

reset()
part('Grip', *loft([(-0.5, ngon(0.12, 8, math.pi / 8)), (0.0, ngon(0.135, 8, math.pi / 8)),
                    (0.5, ngon(0.12, 8, math.pi / 8))]), LEATHER, 'Fabric')
for i, y in enumerate((-0.28, 0.08, 0.42)):
    part(f'Band{i + 1}', *loft([(y - 0.035, ngon(0.15, 8, math.pi / 8)), (y + 0.035, ngon(0.15, 8, math.pi / 8))]),
         IRON, 'Metal')
# pommel: iron flame-tongue spike
part('Pommel', *loft([(-0.72, ngon(0.12, 6)), (-0.6, ngon(0.17, 6)), (-0.5, ngon(0.11, 6))],
                     apex_start=(-0.92, 0, 0)), IRON, 'Metal')
# horned guard: thick in the middle, tips hook up toward the blade
rings = []
for x, h, d, dy in ((-0.74, 0.03, 0.05, 0.42), (-0.66, 0.08, 0.1, 0.26), (-0.5, 0.13, 0.16, 0.1), (-0.24, 0.2, 0.26, 0.0),
                    (0.24, 0.2, 0.26, 0.0), (0.5, 0.13, 0.16, 0.1), (0.66, 0.08, 0.1, 0.26), (0.74, 0.03, 0.05, 0.42)):
    rings.append((x, [(u + 0.62 + dy, w) for (u, w) in rect(h, d, chamfer=min(h, d) * 0.3)]))
part('Guard', *loft(rings, axis='x'), IRON, 'Metal')
part('GuardGem', *merge(gem(0, 0.62, -0.13, 0.1, n=6, axis='-z'), gem(0, 0.62, 0.13, 0.1, n=6, axis='z')),
     EMBER, 'Neon')
# flamberge blade: width waves along the length
wave = []
y, k = 0.74, 0
while y < 3.0:
    w = 0.5 if k % 2 == 0 else 0.38
    wave.append((y, hexblade(w * (1 - (y - 0.74) * 0.12), 0.11, flat=0.3)))
    y += 0.3
    k += 1
part('Blade', *loft(wave, apex_end=(3.5, 0, 0)), OBSIDIAN, 'Slate')
# molten core in three segments (ignites base -> tip on equip)
core = lambda y0, y1, w0, w1: loft([(y0, hexblade(w0, 0.118, flat=0.5)), (y1, hexblade(w1, 0.118, flat=0.5))])
part('Core1', *core(0.8, 1.6, 0.14, 0.13), EMBER, 'Neon')
part('Core2', *core(1.6, 2.4, 0.13, 0.12), EMBER, 'Neon')
part('Core3', *loft([(2.4, hexblade(0.12, 0.118, flat=0.5)), (2.95, hexblade(0.1, 0.118, flat=0.5))],
                    apex_end=(3.3, 0, 0)), EMBER, 'Neon')
export(os.path.join(HERE, '..', '..', 'result-3'), 'FlameSword')
