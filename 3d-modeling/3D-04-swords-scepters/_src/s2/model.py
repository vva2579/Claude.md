"""3D-04 s2: Phoenix Feather. The blade is a long crimson feather with a
gold quill ridge and orange barbs sculpted on both faces; the guard is a
phoenix with spread wings; tail feathers fan out of the pommel."""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from common import *

CRIMSON = (196, 44, 40)
ORANGE = (252, 140, 40)
GOLD = (246, 190, 70)
EMBER = (92, 24, 22)
LEATHER = (64, 36, 30)

reset()
part('Grip', *ribbed(-0.56, 0.5, 0.12, n=10, step=0.075), LEATHER, 'Fabric')
for nm, y in (('BandLow', -0.6), ('BandHigh', 0.54)):
    part(nm, *loft([(y - 0.05, ngon(0.135, 10)), (y, ngon(0.16, 10)), (y + 0.05, ngon(0.135, 10))]), GOLD, 'Metal')
tail = []
for (ang, L) in ((-90, 0.42), (-112, 0.34), (-68, 0.34), (-130, 0.24), (-50, 0.24)):
    a = math.radians(ang)
    tail.append(leaf((0, -0.62, 0), (math.cos(a), math.sin(a), 0), L, 0.1, 0.035))
part('TailFeathers', *merge(*tail), CRIMSON, 'SmoothPlastic')
tips = []
for (ang, L) in ((-90, 0.42), (-112, 0.34), (-68, 0.34)):
    a = math.radians(ang)
    tips.append(leaf((math.cos(a) * L * 0.7, -0.62 + math.sin(a) * L * 0.7, 0), (math.cos(a), math.sin(a), 0), L * 0.38, 0.07, 0.045))
part('TailTips', *merge(*tips), ORANGE, 'SmoothPlastic')
# phoenix guard: body, head with beak, layered wings
part('Body', *ico(0, 0.7, 0, 1.0, 2, sx=0.2, sy=0.17, sz=0.16), GOLD, 'Metal')
part('Head', *merge(ico(0, 0.86, -0.1, 0.09, 2),
                    translate(loft([(0, ngon(0.04, 5)), (0.06, ngon(0.03, 5))], apex_end=(0.12, 0, 0), axis='z'), dy=0.84, dz=-0.18)),
     GOLD, 'Metal')
wings = []
wtips = []
for s in (-1, 1):
    for i, (L, a, curl) in enumerate(((0.75, 0.35, 0.5), (0.62, 0.1, 0.4), (0.48, -0.15, 0.3), (0.36, -0.4, 0.2))):
        f = leaf((0.12, 0.72, (i - 1.5) * 0.02), (math.cos(a), math.sin(a), 0), L, 0.16 - i * 0.02, 0.05, droop=-0.1)
        wings.append(f if s > 0 else flip(f))
        t = leaf((0.12 + math.cos(a) * L * 0.72, 0.72 + math.sin(a) * L * 0.72, (i - 1.5) * 0.02), (math.cos(a), math.sin(a), 0),
                 L * 0.34, 0.1 - i * 0.01, 0.06)
        wtips.append(t if s > 0 else flip(t))
part('Wings', *merge(*wings), CRIMSON, 'SmoothPlastic')
part('WingTips', *merge(*wtips), ORANGE, 'SmoothPlastic')
# feather blade: narrow at the base, widest mid-way, smooth point
ys = sample_ys(0.88, 4.45, 0.11)
w = lambda y: 0.16 + 0.2 * math.sin(min(1, (y - 0.88) / 3.0) * math.pi * 0.62) if y < 3.6 else 0.33 * (1 - ((y - 3.6) / 1.28) ** 1.3)
body, el, er = blade_parts(ys, lambda y: 0.0, w, w, lambda y: 0.12, lambda y: 0.065, (0.0, 4.88))
part('Blade', *body, CRIMSON, 'SmoothPlastic')
part('Edges', *merge(el, er), EMBER, 'Slate')
part('Quill', *ridge(sample_ys(0.95, 4.5, 0.25), lambda y: 0.0, lambda y: 0.08 * (1 - (y - 0.95) / 4.5), lambda y: 0.085, tip=(0.0, 4.75)),
     GOLD, 'Metal')
barbs = []
for i in range(9):
    y = 1.2 + i * 0.36
    ww = w(y + 0.12)
    for sd in (-1, 1):
        barbs.append(relief([(sd * 0.05, y), (sd * ww * 0.8, y + 0.16), (sd * ww * 0.8, y + 0.23), (sd * 0.05, y + 0.08)], 0.06, 0.02, inset=0.18))
part('Barbs', *merge(*barbs), ORANGE, 'SmoothPlastic')
finish('sword-2', 'PhoenixSword', 'Phoenix Feather')
