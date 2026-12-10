"""3D-05 r4: Desert world, rare sword - Sunscarab Blade.
Broad bronze-gold blade with lapis-blue edge bands, a sculpted scarab relief
and carved sand-glyph bands; guard of spread scarab wings in gold and
turquoise; sand-wrapped grip; ring pommel with a lapis stone."""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from common import *

BRONZE = (214, 160, 72)
GOLD = (246, 202, 88)
LAPIS = (36, 70, 168)
TURQ = (54, 196, 186)
SAND = (222, 196, 150)

reset()
part('Grip', *ribbed(-0.56, 0.5, 0.125, n=10, step=0.07), SAND, 'Fabric')
bands = [lathe([(y - 0.04, 0.135), (y, 0.162), (y + 0.04, 0.135)], n=10) for y in (-0.6, -0.2, 0.2, 0.54)]
part('LapisBands', *merge(*bands), LAPIS, 'SmoothPlastic')
part('PommelRing', *torus(0, -0.84, 0, 0.19, 0.11, 0.1, n=16, tilt=math.pi / 2), GOLD, 'Metal')
part('PommelStone', *merge(gem(0, -0.84, -0.02, 0.08, n=8, axis='-z'), gem(0, -0.84, 0.02, 0.08, n=8, axis='z')), LAPIS, 'Glass', 0.05)
part('PommelNeck', *lathe([(-0.66, 0.09), (-0.62, 0.12), (-0.58, 0.1)], n=10), GOLD, 'Metal')
# scarab-wing guard: layered wing plates with volume, turquoise inner wings
wings, inner = [], []
for s in (-1, 1):
    for (L, a, W2) in ((0.72, 0.28, 0.22), (0.58, -0.05, 0.18)):
        f = leaf((0.1 * s, 0.68, 0.02), (math.cos(a) * s, math.sin(a), 0), L, W2, 0.08)
        wings.append(f)
    inner.append(leaf((0.12 * s, 0.7, -0.05), (math.cos(0.1) * s, math.sin(0.1), 0), 0.48, 0.14, 0.06))
part('Wings', *merge(*wings), GOLD, 'Metal')
part('InnerWings', *merge(*inner), TURQ, 'SmoothPlastic')
part('ScarabBody', *ico(0, 0.7, 0, 1.0, 2, sx=0.17, sy=0.2, sz=0.17), LAPIS, 'Metal')
part('ScarabHead', *ico(0, 0.92, 0, 1.0, 1, sx=0.1, sy=0.07, sz=0.1), GOLD, 'Metal')
# broad blade, slightly leafed, full width up to the point
W = 0.3
w = sword_width(W, 3.75, 4.85)
ys = sample_ys(0.62, 4.5, 0.12)
body, el, er = blade_parts(ys, lambda y: 0.0, w, w, lambda y: 0.14, lambda y: 0.09, (0.0, 4.85))
part('Blade', *body, BRONZE, 'Metal')
part('Edges', *merge(el, er), LAPIS, 'Metal')
part('Ridge', *ridge(sample_ys(1.5, 4.4, 0.25), lambda y: 0.0, lambda y: 0.08, lambda y: 0.09, tip=(0.0, 4.65)), GOLD, 'Metal')
# scarab relief at the ricasso and glyph bands
rel = []
rel.append(relief([(math.cos(a) * 0.1, 1.08 + math.sin(a) * 0.13) for a in [k * math.pi / 6 for k in range(12)]], 0.07, 0.025, inset=0.25))
for s in (-1, 1):
    rel.append(relief([(s * 0.06, 1.12), (s * 0.2, 1.22), (s * 0.18, 1.05), (s * 0.06, 1.0)], 0.07, 0.02, inset=0.2))
for y in (1.65, 2.35, 3.05):
    for k in range(-2, 3):
        x = k * 0.1
        shape = [(x - 0.03, y), (x + 0.03, y), (x + 0.03, y + 0.1), (x - 0.03, y + 0.1)] if k % 2 == 0 else \
                [(x, y), (x + 0.04, y + 0.05), (x, y + 0.1), (x - 0.04, y + 0.05)]
        rel.append(relief(shape, 0.07, 0.016, inset=0.2))
part('Glyphs', *merge(*rel), GOLD, 'Metal')
sk, gm = socket_gem(0, 1.08, 0.095, 0.045, n=8)
part('ScarabGem', *gm, TURQ, 'Glass', 0.05)
finish('result-4', 'SunscarabSword', 'Desert · Sunscarab Blade (rare)')
