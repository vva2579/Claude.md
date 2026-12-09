"""3D-03 r5: Sunforged Paladin Sword (legendary). Flared white-gold blade
with blade-wings near the guard and a flame-like flare before the point,
gold edge bands and a gold center ridge, a sun gem in a beveled socket ringed
by relief rays, chevron engravings, sunburst guard, crimson grip."""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from common import *

WHITEGOLD = (242, 236, 222)
GOLD = (246, 194, 74)
AMBER = (255, 160, 40)
CRIMSON = (150, 30, 44)

reset()
part('Grip', *ribbed(-0.56, 0.5, 0.125, n=12, step=0.065), CRIMSON, 'Fabric')
for i, y in enumerate((-0.6, -0.05, 0.54)):
    part(f'GoldRing{i + 1}', *loft([(y - 0.045, ngon(0.145, 12)), (y, ngon(0.172, 12)), (y + 0.045, ngon(0.145, 12))]), GOLD, 'Metal')
# pommel: small sun disk with rays
part('PommelDisk', *translate(loft([(-0.07, ngon(0.13, 16)), (-0.05, ngon(0.17, 16)), (0.05, ngon(0.17, 16)),
                                    (0.07, ngon(0.13, 16))], axis='z'), dy=-0.82), GOLD, 'Metal')
prays = []
for k in range(8):
    a = k * math.pi / 4
    v, f = spike((math.cos(a) * 0.15, -0.82 + math.sin(a) * 0.15), (math.cos(a), math.sin(a)), 0.1, 0.035, n=4)
    prays.append((v, f))
part('PommelRays', *merge(*prays), GOLD, 'Metal')
part('PommelGem', *merge(gem(0, -0.82, -0.07, 0.07, n=8, axis='-z'), gem(0, -0.82, 0.07, 0.07, n=8, axis='z')), AMBER, 'Neon')
# sunburst guard: disk + 12 rays + short quillons
part('SunDisk', *translate(loft([(-0.1, ngon(0.3, 16)), (-0.07, ngon(0.36, 16)), (0.07, ngon(0.36, 16)), (0.1, ngon(0.3, 16))],
                                axis='z'), dy=0.68), GOLD, 'Metal')
rays = []
for k in range(12):
    a = k * math.pi / 6 + math.pi / 12
    L = 0.3 if k % 2 == 0 else 0.2
    rays.append(spike((math.cos(a) * 0.34, 0.68 + math.sin(a) * 0.34), (math.cos(a), math.sin(a)), L, 0.06, n=4))
part('SunRays', *merge(*rays), GOLD, 'Metal')
part('Quillons', *crossbar([(-0.95, 0.06, 0.06), (-0.7, 0.1, 0.1), (0.7, 0.1, 0.1), (0.95, 0.06, 0.06)], 0.68,
                           dy=lambda x: 0.12 * (abs(x) - 0.7) / 0.25 if abs(x) > 0.7 else 0.0), GOLD, 'Metal')
sk, gm = socket_gem(0, 0.68, 0.1, 0.12, n=10)
part('SunSocket', *sk, GOLD, 'Metal')
part('SunGem', *gm, AMBER, 'Neon')
# flared blade: wings at the base, flame flare before the point
ys = sample_ys(0.9, 4.4, 0.1, extra=(1.12, 1.22, 1.5, 3.6, 3.9))
def w(y):
    if y < 1.12: return 0.22
    if y < 1.5: return 0.22 + 0.2 * (1 - (y - 1.12) / 0.38) ** 0.6   # blade wings
    if y < 3.3: return 0.3 - (y - 1.5) * 0.02
    if y < 3.9: return 0.264 + 0.12 * math.sin((y - 3.3) / 0.6 * math.pi / 2)  # flame flare
    return 0.384 - (y - 3.9) * 0.55
body, el, er = blade_parts(ys, lambda y: 0.0, w, w, lambda y: 0.14, lambda y: 0.085, (0.0, 4.9))
part('Blade', *body, WHITEGOLD, 'Metal')
part('Edges', *merge(el, er), GOLD, 'Metal')
part('Ridge', *ridge(sample_ys(1.3, 4.5, 0.25), lambda y: 0.0, lambda y: 0.09, lambda y: 0.096, tip=(0.0, 4.7)), GOLD, 'Metal')
# ricasso sun: socket + relief rays, and chevrons up the blade
sk, gm = socket_gem(0, 1.0, 0.07, 0.06, n=8)
part('RicassoSocket', *sk, GOLD, 'Metal')
part('RicassoGem', *gm, AMBER, 'Neon')
marks = []
for k in range(8):
    a = k * math.pi / 4
    c, s_ = math.cos(a), math.sin(a)
    marks.append(relief([(c * 0.1 - s_ * 0.02, 1.0 + s_ * 0.1 + c * 0.02), (c * 0.17, 1.0 + s_ * 0.17),
                         (c * 0.1 + s_ * 0.02, 1.0 + s_ * 0.1 - c * 0.02)], 0.07, 0.015, inset=0.15))
for y in (1.9, 2.3, 2.7, 3.1):
    for sd in (-1, 1):
        marks.append(relief([(0.0, y), (sd * 0.2, y + 0.14), (sd * 0.2, y + 0.21), (0.0, y + 0.07)], 0.07, 0.016,
                            inset=0.15))
part('Engravings', *merge(*marks), GOLD, 'Metal')
finish(5, 'SunSword', 'Sunforged Paladin Sword')
