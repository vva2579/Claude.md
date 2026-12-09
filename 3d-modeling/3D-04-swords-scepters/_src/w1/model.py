"""3D-04 w1: Arcane Scepter. Deep blue shaft with gold bands; four gold
claws rise from a cup to hold a large faceted violet crystal, ringed by a
fixed gold halo band; gold spike ferrule."""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from common import *

BLUE = (34, 44, 116)
GOLD = (244, 192, 70)
VIOLET = (150, 80, 240)

reset()
part('Grip', *ribbed(-0.5, 0.5, 0.1, n=10, step=0.07), BLUE, 'Fabric')
part('Shaft', *lathe([(-1.05, 0.07), (-0.5, 0.09), (0.5, 0.09), (1.7, 0.08)], n=10), BLUE, 'SmoothPlastic')
bands = [lathe([(y - 0.04, 0.1), (y, 0.125), (y + 0.04, 0.1)], n=10) for y in (-0.55, 0.55, 1.0, 1.45)]
part('GoldBands', *merge(*bands), GOLD, 'Metal')
part('Ferrule', *loft([(-1.12, ngon(0.09, 8)), (-1.02, ngon(0.11, 8))], apex_start=(-1.3, 0, 0)), GOLD, 'Metal')
part('Cup', *lathe([(1.68, 0.09), (1.76, 0.16), (1.86, 0.2), (1.9, 0.17)], n=12), GOLD, 'Metal')
claws = []
for k in range(4):
    a = k * math.pi / 2 + math.pi / 4
    c, s = math.cos(a), math.sin(a)
    path = curve((c * 0.16, 1.86, s * 0.16), (c * 0.08, 2.62, s * 0.08), (c * 0.2, 0.0, s * 0.2), 10)
    claws.append(tube(path, lambda t: 0.04 * (1 - t * 0.7), n=6, point_end=True))
part('Claws', *merge(*claws), GOLD, 'Metal')
part('Crystal', *loft([(2.02, ngon(0.2, 8)), (2.3, ngon(0.22, 8)), (2.48, ngon(0.16, 8))], apex_start=(1.84, 0, 0), apex_end=(2.78, 0, 0)),
     VIOLET, 'Glass', 0.06)
n, ro, ri, h, cy = 16, 0.36, 0.31, 0.05, 2.25
verts, faces = [], []
for i in range(n):
    a = 2 * math.pi * i / n
    for (r, yy) in ((ro, -h / 2), (ro, h / 2), (ri, h / 2), (ri, -h / 2)):
        verts.append((math.cos(a) * r, cy + yy + math.sin(a) * 0.08, math.sin(a) * r))
for i in range(n):
    j = (i + 1) % n
    for k in range(4):
        k2 = (k + 1) % 4
        faces.append([i * 4 + k, j * 4 + k, j * 4 + k2, i * 4 + k2])
part('Halo', verts, faces, GOLD, 'Metal')
finish('scepter-1', 'ArcaneScepter', 'Arcane Scepter')
