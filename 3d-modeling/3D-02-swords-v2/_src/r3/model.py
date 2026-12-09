"""3D-02 r3: Flame Sword v2. Long wavy flamberge of dark obsidian with a
molten core and ember cracks, iron guard with dragon horns and an ember
gem, red ribbed grip with iron bands, spiked pommel."""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from common import *

OBSIDIAN = (46, 38, 42)
IRON = (78, 72, 76)
EMBER = (255, 120, 30)
LEATHER = (128, 30, 24)

reset()
part('Grip', *ribbed(-0.56, 0.5, 0.125), LEATHER, 'Fabric')
for i, y in enumerate((-0.6, -0.05, 0.53)):
    part(f'Band{i + 1}', *loft([(y - 0.045, ngon(0.145, 8, math.pi / 8)), (y, ngon(0.165, 8, math.pi / 8)),
                                (y + 0.045, ngon(0.145, 8, math.pi / 8))]), IRON, 'Metal')
part('Pommel', *loft([(-0.86, ngon(0.13, 6)), (-0.74, ngon(0.18, 6)), (-0.64, ngon(0.12, 6))], apex_start=(-1.08, 0, 0)),
     IRON, 'Metal')
prongs = []
for i in range(3):
    a = i * 2 * math.pi / 3
    v, f = loft([(0, diamond(0.05, 0.05))], cap_start=True, apex_end=(0.2, 0, 0))
    v = [(math.cos(a) * (0.15 + y * 0.5), -0.8 - y * 0.6, math.sin(a) * (0.15 + y * 0.5)) for (x, y, z) in v]
    prongs.append((v, f))
part('PommelProngs', *merge(*prongs), IRON, 'Metal')
# guard: heavy center block + two curved horns
part('GuardBlock', *loft([(0.56, rect(0.62, 0.3, 0.06)), (0.7, rect(0.7, 0.32, 0.06)), (0.8, rect(0.5, 0.26, 0.06))]),
     IRON, 'Metal')
horns = []
for s in (-1, 1):
    rings = []
    for k in range(8):
        tt = k / 7
        r = 0.11 * (1 - tt) + 0.012
        ang = tt * 1.25
        cx = s * (0.32 + math.sin(ang) * 0.55)
        cy = 0.68 + (1 - math.cos(ang)) * 0.55
        rings.append((cx, cy, r))
    v, f = [], []
    n = 7
    for i, (cx, cy, r) in enumerate(rings):
        for j in range(n):
            a = 2 * math.pi * j / n
            v.append((cx + math.cos(a) * r * 0.2, cy + math.cos(a) * r, math.sin(a) * r))
    for i in range(len(rings) - 1):
        for j in range(n):
            a, b = i * n + j, i * n + (j + 1) % n
            f.append([a, b, b + n, a + n] if s > 0 else [a + n, b + n, b, a])
    horns.append((v, f))
part('Horns', *merge(*horns), IRON, 'Metal')
part('GuardGem', *merge(gem(0, 0.68, -0.17, 0.11, n=6, axis='-z'), gem(0, 0.68, 0.17, 0.11, n=6, axis='z')), EMBER, 'Neon')
# flamberge: width waves along the length
prof = []
y, k = 0.78, 0
while y < 3.9:
    base = 0.56 - (y - 0.78) * 0.05
    prof.append((y, base + (0.07 if k % 2 == 0 else -0.05)))
    y += 0.26
    k += 1
prof.append((4.15, 0.26))
part('Blade', *blade(prof, 0.12, 4.7, bevel=0.07, step=0.13), OBSIDIAN, 'Slate')
part('Core', *blade([(0.84, 0.13), (3.9, 0.1), (4.2, 0.06)], 0.126, 4.45, bevel=0.03, step=0.3), EMBER, 'Neon')
cracks = []
for i, (y, a, l) in enumerate(((1.3, 0.6, 0.18), (1.9, -0.7, 0.16), (2.5, 0.55, 0.17), (3.1, -0.6, 0.14), (3.6, 0.5, 0.12))):
    v, f = box(0, 0, 0, 0.025, l, 0.128)
    v = [(x * math.cos(a) - yy * math.sin(a) + math.copysign(0.12, a), y + x * math.sin(a) + yy * math.cos(a), z) for (x, yy, z) in v]
    cracks.append((v, f))
part('Cracks', *merge(*cracks), EMBER, 'Neon')
finish(3, 'FlameSword', 'Flame Sword v2')
