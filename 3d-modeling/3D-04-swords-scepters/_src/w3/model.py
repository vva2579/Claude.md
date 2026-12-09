"""3D-04 w3: Sylvan Wand. A twisted pale-wood wand wrapped by a green vine
with leaves and small pink blossoms; its top splits into branches that
cradle a glowing green seed."""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from common import *

WOOD = (204, 162, 112)
WOOD_DARK = (150, 108, 70)
VINE = (64, 136, 58)
LEAF = (112, 192, 70)
SEED = (110, 236, 120)
PINK = (244, 150, 186)

reset()
part('Shaft', *loft([(y, ngon(0.07 + 0.025 * (1 - (y + 1.1) / 3), 7, y * 2.2)) for y in [k / 8 - 1.1 for k in range(23)]],
                    apex_start=(-1.22, 0, 0)), WOOD, 'Wood')
part('Grip', *ribbed(-0.45, 0.4, 0.1, n=8, step=0.1, depth=0.014), WOOD_DARK, 'Wood')
branches = []
for k in range(3):
    a = k * 2 * math.pi / 3
    c, s = math.cos(a), math.sin(a)
    path = curve((c * 0.03, 1.6, s * 0.03), (c * 0.05, 2.5, s * 0.05), (c * 0.32, 0.0, s * 0.32), 12)
    branches.append(tube(path, lambda t: 0.055 * (1 - t * 0.75), n=6, point_end=True))
part('Branches', *merge(*branches), WOOD, 'Wood')
part('Seed', *ico(0, 2.12, 0, 1.0, 2, sx=0.14, sy=0.18, sz=0.14), SEED, 'Neon')
part('Vine', *tube(helix(-0.5, 1.7, 0.095, 2.5, steps=70), 0.026, n=6), VINE, 'SmoothPlastic')
leaves, buds = [], []
for i, y in enumerate((0.7, 1.0, 1.3, 1.55, 1.85, 2.3)):
    a = i * 2.2
    leaves.append(leaf((math.cos(a) * 0.1, y, math.sin(a) * 0.1), (math.cos(a), 0.6, math.sin(a)), 0.22, 0.1, 0.025))
for (y, a) in ((1.15, 1.0), (1.65, 3.8), (2.0, 5.4)):
    p = (math.cos(a) * 0.11, y, math.sin(a) * 0.11)
    for k in range(5):
        b = k * 2 * math.pi / 5
        buds.append(leaf(p, (math.cos(a) + 0.5 * math.cos(b), 0.6 + 0.5 * math.sin(b), math.sin(a)), 0.07, 0.05, 0.02))
part('Leaves', *merge(*leaves), LEAF, 'SmoothPlastic')
part('Blossoms', *merge(*buds), PINK, 'SmoothPlastic')
finish('scepter-3', 'SylvanWand', 'Sylvan Wand')
