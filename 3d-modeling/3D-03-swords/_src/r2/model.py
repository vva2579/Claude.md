"""3D-03 r2: Dragonbone Blade. Bone blade with a serrated back edge and a
dark obsidian cutting edge, vertebrae relief down the center, a dragon-skull
guard with horns and red eye gems, claw pommel gripping a red orb."""
import os, sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from common import *

BONE = (230, 218, 190)
BONE_DARK = (196, 180, 148)
OBSIDIAN = (54, 46, 48)
LEATHER = (66, 44, 36)
RED = (220, 40, 36)

reset()
part('Grip', *ribbed(-0.56, 0.5, 0.125, n=10, step=0.08, depth=0.016), LEATHER, 'Fabric')
for i, y in enumerate((-0.62, -0.05, 0.54)):
    part(f'BoneRing{i + 1}', *loft([(y - 0.05, ngon(0.14, 8)), (y, ngon(0.17, 8)), (y + 0.05, ngon(0.14, 8))]), BONE, 'Marble')
talons = []
for i in range(3):
    a = i * 2 * math.pi / 3
    v, f = loft([(0, ngon(0.04, 5)), (0.12, ngon(0.03, 5))], apex_end=(0.22, 0, 0))
    v = [(math.cos(a) * (0.12 + y * 0.35) - math.sin(a) * z, -0.7 - y * 0.55 + x, math.sin(a) * (0.12 + y * 0.35) + math.cos(a) * z)
         for (x, y, z) in v]
    talons.append((v, f))
part('Talons', *merge(*talons), BONE_DARK, 'Marble')
part('Orb', *ico(0, -0.9, 0, 0.12, 2), RED, 'Glass', 0.05)
# dragon skull guard: brow block, snout down the blade, curved horns, red eyes
part('Skull', *loft([(0.55, ngon(0.22, 8, math.pi / 8, sx=1.6, sz=0.9)), (0.72, ngon(0.25, 8, math.pi / 8, sx=1.6, sz=0.95)),
                     (0.9, ngon(0.17, 8, math.pi / 8, sx=1.3, sz=0.8)), (1.08, ngon(0.09, 8, math.pi / 8, sx=1.3, sz=0.7))]),
     BONE, 'Marble')
horns = []
for s in (-1, 1):
    v, f = spike((0.3, 0.72), (1.0, 0.45), 0.7, 0.085, n=7, curl=0.45)
    v = [(s * x, y, z) for (x, y, z) in v]
    horns.append((v, f if s > 0 else [list(reversed(q)) for q in f]))
    v, f = spike((0.25, 0.6), (0.9, -0.5), 0.3, 0.04, n=5)
    v = [(s * x, y, z) for (x, y, z) in v]
    horns.append((v, f if s > 0 else [list(reversed(q)) for q in f]))
part('Horns', *merge(*horns), BONE_DARK, 'Marble')
eyes = [gem(sx, 0.76, sz * 0.21, 0.05, n=6, axis='z' if sz > 0 else '-z') for sx in (-0.17, 0.17) for sz in (-1, 1)]
part('Eyes', *merge(*eyes), RED, 'Neon')
# blade: serrated bone spine on the left, obsidian cutting edge on the right
ys = sample_ys(1.0, 4.1, 0.07)
saw = lambda y: (y * 5.5) % 1.0
wl = lambda y: (0.24 + 0.07 * saw(y) if 1.25 < y < 3.5 else 0.24) * (1 if y < 3.6 else max(0.25, 1 - (y - 3.6) * 1.4))
wr = lambda y: (0.3 if y < 3.5 else 0.3 - (y - 3.5) * 0.3)
body, el, er = blade_parts(ys, lambda y: 0.0, wl, wr, lambda y: 0.14, lambda y: 0.08, (0.05, 4.82))
part('Blade', *merge(body, el), BONE, 'Marble')
part('Edge', *er, OBSIDIAN, 'Slate')
# vertebrae relief down the center
verts = []
for i in range(8):
    y = 1.3 + i * 0.32
    hexs = [(math.cos(a) * 0.075, y + math.sin(a) * 0.1) for a in [k * math.pi / 3 + math.pi / 6 for k in range(6)]]
    verts.append(relief(hexs, 0.07, 0.03, inset=0.35))
    verts.append(relief([(-0.012, y + 0.1), (0.012, y + 0.1), (0.012, y + 0.22), (-0.012, y + 0.22)], 0.07, 0.018, inset=0.1))
part('Vertebrae', *merge(*verts), BONE_DARK, 'Marble')
finish(2, 'DragonboneSword', 'Dragonbone Blade')
