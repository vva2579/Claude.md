"""3D-01 r4: Wooden Starter Sword (Blender, low-poly).
A chunky practice sword: plank blade with a blunt rounded tip, nailed
crosspiece, cloth-wrapped grip. Shorter than the others (starter weapon).
Run: python model.py -> ../../result-4/"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', '..', '_blender'))
from lowpoly import *

WOOD = (190, 142, 92)
WOOD_DARK = (126, 86, 52)
CLOTH = (228, 210, 172)
TWINE = (150, 108, 68)

reset()
part('Grip', *loft([(-0.46, ngon(0.125, 8, math.pi / 8)), (0.46, ngon(0.125, 8, math.pi / 8))]), CLOTH, 'Fabric')
for i, y in enumerate((-0.3, -0.02, 0.26)):
    part(f'Twine{i + 1}', *loft([(y - 0.03, ngon(0.14, 8, math.pi / 8)), (y + 0.03, ngon(0.14, 8, math.pi / 8))]),
         TWINE, 'Fabric')
part('Pommel', *loft([(-0.66, ngon(0.12, 8, math.pi / 8)), (-0.58, ngon(0.16, 8, math.pi / 8)),
                      (-0.5, ngon(0.14, 8, math.pi / 8))]), WOOD_DARK, 'Wood')
# crosspiece: a short plank, chamfered
part('Guard', *loft([(-0.5, [(u + 0.56, w) for (u, w) in rect(0.16, 0.28, 0.04)]),
                     (0.5, [(u + 0.56, w) for (u, w) in rect(0.16, 0.28, 0.04)])], axis='x'), WOOD_DARK, 'Wood')
part('Nails', *merge(box(-0.3, 0.56, -0.145, 0.05, 0.05, 0.02), box(0.3, 0.56, -0.145, 0.05, 0.05, 0.02),
                     box(-0.3, 0.56, 0.145, 0.05, 0.05, 0.02), box(0.3, 0.56, 0.145, 0.05, 0.05, 0.02)),
     (72, 72, 78), 'Metal')
# plank blade with a blunt, rounded tip
plank = lambda w: rect(w, 0.16, 0.045)
part('Blade', *loft([(0.64, plank(0.5)), (2.5, plank(0.5)), (2.68, plank(0.44)), (2.8, plank(0.32)),
                     (2.86, plank(0.16))]), WOOD, 'Wood')
export(os.path.join(HERE, '..', '..', 'result-4'), 'WoodenSword')
