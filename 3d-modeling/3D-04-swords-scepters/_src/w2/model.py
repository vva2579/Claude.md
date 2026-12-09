"""3D-04 w2: Ember Scepter. Charred black-wood shaft with copper bands; a
wrought-iron cage of flame-shaped prongs holds a glowing orange ember orb."""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from common import *

CHAR = (40, 32, 30)
IRON = (86, 82, 86)
COPPER = (196, 108, 60)
EMBER = (255, 116, 28)

reset()
part('Shaft', *loft([(y, ngon(0.085 + 0.01 * math.sin(y * 11), 7, y * 1.3)) for y in [k / 8 - 1.1 for k in range(23)]]), CHAR, 'Wood')
part('Grip', *ribbed(-0.45, 0.45, 0.105, n=8, step=0.09, depth=0.015), (92, 54, 40), 'Fabric')
bands = [lathe([(y - 0.04, 0.1), (y, 0.12), (y + 0.04, 0.1)], n=9) for y in (-0.5, 0.5, 1.2)]
part('CopperBands', *merge(*bands), COPPER, 'Metal')
part('Foot', *loft([(-1.18, ngon(0.07, 7)), (-1.1, ngon(0.1, 7))], apex_start=(-1.3, 0, 0)), IRON, 'Metal')
part('Cup', *lathe([(1.7, 0.09), (1.8, 0.15), (1.88, 0.17), (1.92, 0.14)], n=10), IRON, 'Metal')
flames = []
for k in range(5):
    a = k * 2 * math.pi / 5
    c, s = math.cos(a), math.sin(a)
    path = [(c * 0.15, 1.88, s * 0.15), (c * 0.27, 2.05, s * 0.27), (c * 0.25, 2.25, s * 0.25), (c * 0.14, 2.42, s * 0.14),
            (c * 0.18 - s * 0.06, 2.58, s * 0.18 + c * 0.06), (c * 0.05, 2.72, s * 0.05)]
    flames.append(tube(path, lambda t: 0.035 * (1 - t * 0.7), n=6, point_end=True))
part('FlameCage', *merge(*flames), IRON, 'Metal')
part('EmberOrb', *ico(0, 2.22, 0, 0.17, 2), EMBER, 'Neon')
part('OrbShell', *ico(0, 2.22, 0, 0.2, 1), (255, 186, 90), 'Glass', 0.1)
finish('scepter-2', 'EmberScepter', 'Ember Scepter')
