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
# guard: solid gold crossguard; scarab wings symmetric front/back, scarab on both faces
part('GuardBar', *loft([(x, [(u + 0.68, v) for (u, v) in rect(h, d, min(h, d) * 0.3)]) for (x, h, d) in
                      ((-0.46, 0.12, 0.22), (-0.36, 0.18, 0.3), (0.36, 0.18, 0.3), (0.46, 0.12, 0.22))], axis='x'), GOLD, 'Metal')
wings, inner = [], []
for s in (-1, 1):
    for (L, a, W2) in ((0.62, 0.32, 0.22), (0.5, -0.02, 0.18)):
        wings.append(leaf((0.38 * s, 0.68, 0.0), (math.cos(a) * s, math.sin(a), 0), L, W2, 0.09))
    for sz in (-1, 1):
        inner.append(leaf((0.4 * s, 0.7, sz * 0.045), (math.cos(0.2) * s, math.sin(0.2), 0), 0.4, 0.12, 0.025))
part('Wings', *merge(*wings), GOLD, 'Metal')
part('InnerWings', *merge(*inner), TURQ, 'SmoothPlastic')
part('Scarab', *merge(*[ico(0, 0.7, sz * 0.13, 1.0, 2, sx=0.16, sy=0.17, sz=0.08) for sz in (-1, 1)]), LAPIS, 'Metal')
part('ScarabHead', *merge(*[ico(0, 0.88, sz * 0.11, 1.0, 1, sx=0.08, sy=0.06, sz=0.05) for sz in (-1, 1)]), GOLD, 'Metal')
# broad blade, slightly leafed, full width up to the point
W = 0.3
w = sword_width(W, 3.75, 4.85)
ys = sample_ys(0.62, 4.81, 0.1)
body, el, er = blade_parts(ys, lambda y: 0.0, w, w, blade_thick(w, W, 0.14), lambda y: 0.09, (0.0, 4.85), edge_fill=(3.75, 4.5))
part('Blade', *body, BRONZE, 'Metal')
part('Edges', *merge(el, er), LAPIS, 'Metal')
part('Ridge', *ridge(sample_ys(1.5, 3.7, 0.25), lambda y: 0.0, lambda y: 0.08, lambda y: 0.09, tip=(0.0, 3.95)), GOLD, 'Metal')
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
