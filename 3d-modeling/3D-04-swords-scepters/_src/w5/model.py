"""3D-04 w5: Bone Scepter. A shaft of stacked bone vertebrae with a black
cloth grip, topped by a small skull with glowing green eyes and a dark iron
spiked crown."""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from common import *

BONE = (232, 220, 192)
BONE_DARK = (196, 180, 148)
IRON = (54, 54, 62)
GREEN = (90, 255, 120)
CLOTH = (32, 32, 38)

reset()
part('Grip', *ribbed(-0.5, 0.5, 0.105, n=8, step=0.09, depth=0.016), CLOTH, 'Fabric')
verts = []
y = -1.15
while y < 1.75:
    if not (-0.52 < y < 0.52):
        verts.append(lathe([(y, 0.06), (y + 0.03, 0.095), (y + 0.09, 0.1), (y + 0.12, 0.065)], n=8))
        verts.append(translate(loft([(-0.13, diamond(0.05, 0.04)), (0.13, diamond(0.05, 0.04))], axis='x'), dy=y + 0.06))
    y += 0.14
part('Vertebrae', *merge(*verts), BONE, 'Marble')
part('Core', *lathe([(-1.2, 0.04), (1.8, 0.05)], n=8), BONE_DARK, 'Marble')
# skull: cranium, cheek/upper jaw, lower jaw, dark sockets with green eyes
part('Cranium', *ico(0, 2.12, 0.02, 1.0, 2, sx=0.2, sy=0.19, sz=0.22), BONE, 'Marble')
part('Face', *loft([(1.88, rect(0.26, 0.24, 0.05)), (2.02, rect(0.3, 0.27, 0.06)), (2.12, rect(0.3, 0.25, 0.06))]), BONE, 'Marble')
part('Jaw', *loft([(1.78, rect(0.2, 0.2, 0.05)), (1.88, rect(0.25, 0.22, 0.05))]), BONE_DARK, 'Marble')
sockets = []
for sx in (-0.07, 0.07):
    sockets.append(translate(ico(0, 0, 0, 1.0, 1, sx=0.055, sy=0.05, sz=0.03), sx, 2.06, -0.13))
sockets.append(translate(loft([(0, [(0.025, 0), (-0.025, 0), (0, 0.04)])], apex_end=(0.02, 0, 0), axis='z'), 0, 1.95, -0.14))
part('Sockets', *merge(*sockets), IRON, 'Slate')
part('Eyes', *merge(*[ico(sx, 2.06, -0.15, 0.025, 1) for sx in (-0.07, 0.07)]), GREEN, 'Neon')
teeth = [box(x, 1.875, -0.115, 0.03, 0.04, 0.02) for x in (-0.075, -0.025, 0.025, 0.075)]
part('Teeth', *merge(*teeth), (248, 244, 230), 'SmoothPlastic')
crown = [lathe([(2.24, 0.2), (2.3, 0.21), (2.33, 0.19)], n=12)]
for k in range(6):
    a = k * math.pi / 3
    crown.append(translate(loft([(0, ngon(0.035, 4))], apex_end=(0.17, 0, 0)), math.cos(a) * 0.19, 2.32, math.sin(a) * 0.19))
part('Crown', *merge(*crown), IRON, 'Metal')
finish('scepter-5', 'BoneScepter', 'Bone Scepter')
