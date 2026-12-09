"""3D-02 r5: Legendary Sword v2. Long broad white-silver blade with a gold
fuller inlay and five violet rune gems, grand gold wings of layered
feathers, a prong-set heart gem, purple grip with gold rings, crown
pommel. Far more detail than the common swords."""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from common import *

WHITE = (238, 241, 248)
GOLD = (244, 192, 72)
VIOLET = (170, 92, 255)
PURPLE = (74, 36, 116)

reset()
part('Grip', *ribbed(-0.58, 0.52, 0.125, n=12, step=0.07), PURPLE, 'Fabric')
for i, y in enumerate((-0.6, -0.05, 0.52)):
    part(f'GoldRing{i + 1}', *loft([(y - 0.04, ngon(0.145, 12)), (y, ngon(0.17, 12)), (y + 0.04, ngon(0.145, 12))]),
         GOLD, 'Metal')
# crown pommel: ring of spikes around a violet gem
part('Pommel', *loft([(-0.92, ngon(0.17, 12)), (-0.8, ngon(0.22, 12)), (-0.7, ngon(0.2, 12)), (-0.64, ngon(0.12, 12))]),
     GOLD, 'Metal')
spikes = []
for i in range(6):
    a = i * math.pi / 3
    v, f = loft([(0, diamond(0.07, 0.05))], cap_start=True, apex_end=(0.2, 0, 0))
    v = [(math.cos(a) * (0.17 + y * 0.15), -0.9 - y * 0.75, math.sin(a) * (0.17 + y * 0.15)) for (x, y, z) in v]
    spikes.append((v, f))
part('Crown', *merge(*spikes), GOLD, 'Metal')
part('PommelGem', *loft([(-1.0, ngon(0.09, 8)), (-0.95, ngon(0.11, 8))], apex_start=(-1.08, 0, 0), apex_end=(-0.9, 0, 0)),
     VIOLET, 'Neon')
# guard: arched bar + layered feather wings
rings = []
for x, h, d, dy in ((-0.62, 0.12, 0.18, 0.14), (-0.42, 0.18, 0.24, 0.05), (-0.2, 0.24, 0.3, 0.0), (0.0, 0.26, 0.32, 0.0),
                    (0.2, 0.24, 0.3, 0.0), (0.42, 0.18, 0.24, 0.05), (0.62, 0.12, 0.18, 0.14)):
    rings.append((x, [(u + 0.68 + dy, w) for (u, w) in ngon(h * 0.6, 8, math.pi / 8, sz=d / h)]))
part('GuardBar', *loft(rings, axis='x'), GOLD, 'Metal')


def feather(length, width, ang, base, curl):
    rings = []
    for k in range(7):
        t = k / 6
        w = width * (1 - t * 0.85)
        rings.append((t * length, [(u, w2) for (u, w2) in diamond(w, 0.07 * (1 - t * 0.6))]))
    v, f = loft(rings, apex_end=(length * 1.12, 0, 0))
    out = []
    for (x, y, z) in v:
        a = ang + curl * (y / length) ** 1.5
        out.append((base[0] + math.cos(a) * y - math.sin(a) * x, base[1] + math.sin(a) * y + math.cos(a) * x, z))
    return out, f


wings = []
for s in (-1, 1):
    for (L, W, a, curl, dz) in ((0.95, 0.2, 0.18, 0.55, 0.0), (0.8, 0.17, -0.12, 0.45, 0.03), (0.62, 0.14, -0.42, 0.35, -0.03),
                               (0.45, 0.11, -0.7, 0.25, 0.02)):
        v, f = feather(L, W, a, (0.48, 0.72), curl)
        v = [(s * x, y, z + dz) for (x, y, z) in v]
        if s < 0:
            f = [list(reversed(q)) for q in f]
        wings.append((v, f))
part('Wings', *merge(*wings), GOLD, 'Metal')
# heart gem in a prong setting, both faces
part('GemSetting', *merge(translate(loft([(-0.2, ngon(0.21, 12)), (-0.16, ngon(0.24, 12)), (0.16, ngon(0.24, 12)),
                                          (0.2, ngon(0.21, 12))], axis='z'), dy=0.7)), GOLD, 'Metal')
part('HeartGem', *merge(gem(0, 0.7, -0.19, 0.19, n=10, axis='-z'), gem(0, 0.7, 0.19, 0.19, n=10, axis='z')), VIOLET, 'Neon')
# broad blade with a slight leaf flare, sharp tip
part('Blade', *blade([(0.8, 0.52), (1.35, 0.62), (3.1, 0.54), (4.05, 0.42), (4.4, 0.28)], 0.13, 4.92,
                     fuller=(1.0, 3.9, 0.17, 0.035), bevel=0.09, step=0.18), WHITE, 'Metal')
part('Inlay', *loft([(1.02, rect(0.165, 0.098)), (3.85, rect(0.12, 0.098))], apex_start=(0.92, 0, 0), apex_end=(4.1, 0, 0)),
     GOLD, 'Metal')
for i in range(5):
    y = 1.45 + i * 0.55
    part(f'Rune{i + 1}', *merge(gem(0, y, -0.05, 0.07, n=6, axis='-z', sy=0.6), gem(0, y, 0.05, 0.07, n=6, axis='z', sy=0.6)),
         VIOLET, 'Neon')
finish(5, 'LegendarySword', 'Legendary Sword v2')
