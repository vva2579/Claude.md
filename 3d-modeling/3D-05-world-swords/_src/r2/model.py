"""3D-05 r2: Grass World, upgrade sword - Verdant Champion.
Bright steel blade with emerald-green edge bands, sculpted grass-blade
reliefs rising from the ricasso and two socketed emeralds; guard of layered
gold leaves around an emerald; green leather grip with gold bands; gold
flower-bud pommel."""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from common import *

STEEL = (214, 220, 230)
EMERALD = (28, 160, 92)
EMERALD_DARK = (18, 96, 62)
GOLD = (240, 190, 70)
LEATHER = (40, 92, 56)

reset()
part('Grip', *ribbed(-0.56, 0.5, 0.125, n=12, step=0.07), LEATHER, 'Fabric')
bands = [lathe([(y - 0.04, 0.14), (y, 0.165), (y + 0.04, 0.14)], n=12) for y in (-0.6, -0.05, 0.54)]
part('GoldBands', *merge(*bands), GOLD, 'Metal')
petals = []
for k in range(5):
    a = k * 2 * math.pi / 5
    petals.append(leaf((math.cos(a) * 0.05, -0.66, math.sin(a) * 0.05), (math.cos(a) * 0.6, -1, math.sin(a) * 0.6), 0.24, 0.14, 0.05))
part('BudPommel', *merge(*petals), GOLD, 'Metal')
part('BudCore', *ico(0, -0.78, 0, 0.08, 2), EMERALD, 'Glass', 0.04)
# guard: three layers of gold leaves per side, emerald heart
leaves = []
for s in (-1, 1):
    for (L, a, W2, z) in ((0.66, 0.22, 0.24, 0.0), (0.5, 0.62, 0.18, 0.03), (0.42, -0.25, 0.17, -0.03)):
        leaves.append(leaf((0.1 * s, 0.66, z), (math.cos(a) * s, math.sin(a), 0), L, W2, 0.07, droop=-0.06))
part('LeafGuard', *merge(*leaves), GOLD, 'Metal')
part('GuardCore', *lathe([(0.54, 0.12), (0.62, 0.18), (0.76, 0.17), (0.84, 0.11)], n=12), EMERALD_DARK, 'Metal')
part('HeartGem', *merge(gem(0, 0.69, -0.16, 0.1, n=8, axis='-z'), gem(0, 0.69, 0.16, 0.1, n=8, axis='z')), EMERALD, 'Glass', 0.04)
# blade: full width with a small shoulder, one clean point
W = 0.29
w = sword_width(W, 3.75, 4.86, base_y=0.62, shoulder=(1.05, 0.04))
ys = sample_ys(0.62, 4.5, 0.12)
fuller = lambda y: (0.1, 0.026) if 2.1 < y < 3.6 else (0.0, 0.0)
body, el, er = blade_parts(ys, lambda y: 0.0, w, w, lambda y: 0.14, lambda y: 0.09, (0.0, 4.86), fuller=fuller)
part('Blade', *body, STEEL, 'Metal')
part('Edges', *merge(el, er), EMERALD, 'Metal')
# grass blades rising from the ricasso (sculpted, both faces)
grass = []
for k, (x, h, lean) in enumerate(((-0.17, 0.5, -0.05), (-0.09, 0.72, -0.02), (0.0, 0.9, 0.0), (0.09, 0.7, 0.03), (0.17, 0.48, 0.06))):
    y0 = 0.92
    grass.append(relief([(x - 0.035, y0), (x + 0.035, y0), (x + lean + 0.006, y0 + h), (x + lean - 0.006, y0 + h)], 0.07, 0.02, inset=0.08))
part('GrassRelief', *merge(*grass), EMERALD_DARK, 'Metal')
sk, gm = socket_gem(0, 1.95, 0.07, 0.05, n=8)
part('BladeSocket', *sk, GOLD, 'Metal')
part('BladeGem', *gm, EMERALD, 'Glass', 0.04)
finish('result-2', 'VerdantSword', 'Grass World · Verdant Champion (upgrade)')
