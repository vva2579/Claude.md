"""3D-05 r5: King Castle, royal sword - Kingsblade. Legendary tier.
Polished silver blade with gold edge bands, royal-blue enamel channel with
a sculpted gold crown at the ricasso and socketed rubies; a crown-shaped
guard with fleur tips and a big ruby; red velvet grip wrapped in gold wire;
lion-head-like crowned pommel."""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from common import *

SILVER = (226, 230, 238)
GOLD = (248, 196, 72)
ROYAL = (34, 60, 170)
RUBY = (214, 24, 48)
VELVET = (150, 20, 36)

reset()
part('Grip', *ribbed(-0.56, 0.5, 0.125, n=12, step=0.065), VELVET, 'Fabric')
part('GoldWire', *merge(tube(helix(-0.54, 0.48, 0.13, 4, steps=80), 0.014, n=5),
                        tube(helix(-0.54, 0.48, 0.13, 4, steps=80, phase=math.pi), 0.014, n=5)), GOLD, 'Metal')
for nm, y in (('CollarLow', -0.6), ('CollarHigh', 0.54)):
    part(nm, *lathe([(y - 0.05, 0.14), (y, 0.17), (y + 0.05, 0.14)], n=12), GOLD, 'Metal')
# crowned pommel: gold orb, crown band with points, ruby
part('PommelOrb', *ico(0, -0.82, 0, 0.17, 2), GOLD, 'Metal')
crown = [lathe([(-1.0, 0.13), (-0.96, 0.15), (-0.92, 0.14)], n=12)]
for k in range(6):
    a = k * math.pi / 3
    crown.append(translate(loft([(0, ngon(0.035, 4))], apex_end=(-0.1, 0, 0)), math.cos(a) * 0.13, -0.98, math.sin(a) * 0.13))
part('PommelCrown', *merge(*crown), GOLD, 'Metal')
part('PommelRuby', *merge(gem(0, -0.82, -0.16, 0.05, n=8, axis='-z'), gem(0, -0.82, 0.16, 0.05, n=8, axis='z')), RUBY, 'Glass', 0.04)
# crown guard: wide gold bar sweeping up, fleur tips, crown points over the blade, ruby heart
rings = []
for x, h, d, dy in ((-0.86, 0.08, 0.12, 0.18), (-0.66, 0.13, 0.18, 0.07), (-0.36, 0.18, 0.26, 0.01), (0.0, 0.22, 0.32, 0.0),
                    (0.36, 0.18, 0.26, 0.01), (0.66, 0.13, 0.18, 0.07), (0.86, 0.08, 0.12, 0.18)):
    rings.append((x, [(u + 0.66 + dy, w2) for (u, w2) in rect(h, d, min(h, d) * 0.3)]))
part('Guard', *loft(rings, axis='x'), GOLD, 'Metal')
fleurs = []
for s in (-1, 1):
    base = (0.9 * s, 0.86)
    fleurs.append(leaf((base[0], base[1], 0), (0, 1, 0), 0.24, 0.12, 0.07))
    fleurs.append(leaf((base[0], base[1], 0), (s * 0.8, 0.6, 0), 0.18, 0.09, 0.06))
    fleurs.append(leaf((base[0], base[1], 0), (-s * 0.5, 0.8, 0), 0.16, 0.08, 0.06))
    fleurs.append(ico(base[0], base[1], 0, 0.06, 1))
part('Fleurs', *merge(*fleurs), GOLD, 'Metal')
points = []
for x in (-0.24, 0.0, 0.24):
    h = 0.32 if x == 0 else 0.22
    points.append(translate(loft([(0, rect(0.1, 0.16, 0.03)), (h * 0.6, rect(0.07, 0.12, 0.02))], apex_end=(h, 0, 0)), x, 0.78, 0))
part('CrownPoints', *merge(*points), GOLD, 'Metal')
part('RoyalHeart', *merge(gem(0, 0.68, -0.17, 0.12, n=10, axis='-z'), gem(0, 0.68, 0.17, 0.12, n=10, axis='z')), RUBY, 'Glass', 0.04)
# blade: wide royal blade, full width, clean point
W = 0.3
w = sword_width(W, 3.8, 4.92, base_y=0.62, shoulder=(1.1, 0.05))
ys = sample_ys(0.62, 4.88, 0.1)
fuller = lambda y: (0.13, 0.03) if 1.45 < y < 3.7 else (0.0, 0.0)
body, el, er = blade_parts(ys, lambda y: 0.0, w, w, blade_thick(w, W, 0.145), lambda y: 0.09, (0.0, 4.92), fuller=fuller,
                           edge_fill=(3.8, 4.55))
part('Blade', *body, SILVER, 'Metal')
part('Edges', *merge(el, er), GOLD, 'Metal')
# royal-blue heater shield raised on the ricasso, the gold crown sits on it
shield = [(-0.2, 0.94), (0.2, 0.94), (0.2, 1.2), (0.15, 1.3), (0.0, 1.38), (-0.15, 1.3), (-0.2, 1.2)]
part('RoyalShield', *relief(shield, 0.0725, 0.022, inset=0.06), ROYAL, 'SmoothPlastic')
# ricasso crown relief + ruby sockets along the enamel
rel = []
crown_poly = [(-0.13, 1.0), (0.13, 1.0), (0.13, 1.1), (0.09, 1.19), (0.055, 1.11), (0.0, 1.23), (-0.055, 1.11), (-0.09, 1.19), (-0.13, 1.1)]
rel.append(relief(crown_poly, 0.0925, 0.026, inset=0.12))
for y in (1.55, 3.55):
    rel.append(relief([(-0.08, y), (0.0, y - 0.05), (0.08, y), (0.0, y + 0.05)], 0.05, 0.03, inset=0.2))
part('CrownRelief', *merge(*rel), GOLD, 'Metal')
socks, gems = [], []
for y in (2.0, 2.55, 3.1):
    sk, gm = socket_gem(0, y, 0.05, 0.055, n=8)
    socks.append(sk)
    gems.append(gm)
part('RubySockets', *merge(*socks), GOLD, 'Metal')
part('Rubies', *merge(*gems), RUBY, 'Glass', 0.04)
finish('result-5', 'Kingsblade', 'King Castle · Kingsblade (royal)')
