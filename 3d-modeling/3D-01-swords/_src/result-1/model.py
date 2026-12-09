"""3D-01 r1: Classic Knight Sword (Blender, low-poly).
Run: python model.py  (needs the bpy module)  -> ../../result-1/
Roblox space: grip centered at the origin, blade along +Y, 1 unit = 1 stud."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', '..', '_blender'))
from lowpoly import *

STEEL = (198, 204, 214)
STEEL_DARK = (128, 136, 150)
GOLD = (214, 168, 72)
LEATHER = (96, 60, 40)

reset()
# grip: octagonal, slightly swollen in the middle
part('Grip', *loft([
    (-0.5, ngon(0.12, 8, math.pi / 8)),
    (0.0, ngon(0.14, 8, math.pi / 8)),
    (0.5, ngon(0.12, 8, math.pi / 8)),
]), LEATHER, 'Fabric')
# leather wrap bands
for i, y in enumerate((-0.3, 0.0, 0.3)):
    part(f'Wrap{i + 1}', *loft([
        (y - 0.035, ngon(0.152, 8, math.pi / 8)),
        (y + 0.035, ngon(0.152, 8, math.pi / 8)),
    ]), (70, 44, 30), 'Fabric')
# pommel: faceted gold knob
part('Pommel', *loft([
    (-0.72, ngon(0.19, 8, math.pi / 8)),
    (-0.58, ngon(0.19, 8, math.pi / 8)),
    (-0.5, ngon(0.1, 8, math.pi / 8)),
], apex_start=(-0.84, 0, 0)), GOLD, 'Metal')
# crossguard: tapered bar along X, tips curving slightly up
guard_rings = []
for x, h, d, dy in ((-0.8, 0.1, 0.14, 0.09), (-0.55, 0.14, 0.2, 0.03), (-0.2, 0.18, 0.26, 0.0),
                    (0.2, 0.18, 0.26, 0.0), (0.55, 0.14, 0.2, 0.03), (0.8, 0.1, 0.14, 0.09)):
    guard_rings.append((x, [(u + 0.6 + dy, w) for (u, w) in rect(h, d, chamfer=min(h, d) * 0.28)]))
part('Guard', *loft(guard_rings, axis='x'), GOLD, 'Metal')
# guard center plate (diamond facing front and back)
part('GuardBoss', *translate(loft([(-0.15, diamond(0.36, 0.36)), (0.15, diamond(0.36, 0.36))], axis='z'), dy=0.6),
     GOLD, 'Metal')
# blade: flattened-hexagon section, straight, tapering to a point
part('Blade', *loft([
    (0.66, hexblade(0.46, 0.1)),
    (2.7, hexblade(0.42, 0.1)),
    (3.05, hexblade(0.3, 0.085)),
], apex_end=(3.48, 0, 0)), STEEL, 'Metal')
# fuller: darker groove line on both faces
part('Fuller', *box(0, 1.6, 0, 0.09, 1.8, 0.104), STEEL_DARK, 'Metal')
export(os.path.join(HERE, '..', '..', 'result-1'), 'KnightSword')
