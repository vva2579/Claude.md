"""Low-poly modeling kit for Roblox assets, run with Blender's Python (bpy).

Coordinates are written in Roblox space (X right, Y up, Z back; 1 unit =
1 stud) and converted to Blender's Z-up space on creation, so the exported
FBX/GLB (Y-up) lands in Roblox with the same axes.

Each `part(...)` becomes one mesh object = one MeshPart after Studio's
Import 3D, with one Roblox Color + Material (kept in layout.json, applied by
the Luau setup script). Shading is flat for the low-poly look.
"""
import bpy
import bmesh
import json
import math
import os
from mathutils import Vector

PARTS = {}  # name -> dict(obj, color, material, transparency)

MATERIAL_LOOK = {  # Blender viewport/GLB look per Roblox material
    'Metal': dict(metallic=0.8, roughness=0.3),
    'Foil': dict(metallic=0.9, roughness=0.2),
    'SmoothPlastic': dict(metallic=0.0, roughness=0.45),
    'Plastic': dict(metallic=0.0, roughness=0.6),
    'Wood': dict(metallic=0.0, roughness=0.85),
    'WoodPlanks': dict(metallic=0.0, roughness=0.85),
    'Fabric': dict(metallic=0.0, roughness=0.95),
    'Slate': dict(metallic=0.0, roughness=0.95),
    'Marble': dict(metallic=0.0, roughness=0.4),
    'Glass': dict(metallic=0.1, roughness=0.05),
    'Neon': dict(metallic=0.0, roughness=0.5),
}


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    PARTS.clear()


def r2b(v):
    """Roblox (x, y, z) -> Blender (x, -z, y)."""
    return Vector((v[0], -v[2], v[1]))


def _material(name, rgb, mat, transparency):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get('Principled BSDF')
    c = (rgb[0] / 255, rgb[1] / 255, rgb[2] / 255, 1)
    # Blender wants linear color
    lin = tuple(((x + 0.055) / 1.055) ** 2.4 if x > 0.04045 else x / 12.92 for x in c[:3]) + (1,)
    bsdf.inputs['Base Color'].default_value = lin
    look = MATERIAL_LOOK.get(mat, MATERIAL_LOOK['Plastic'])
    bsdf.inputs['Metallic'].default_value = look['metallic']
    bsdf.inputs['Roughness'].default_value = look['roughness']
    if mat == 'Neon':
        bsdf.inputs['Emission Color'].default_value = lin
        bsdf.inputs['Emission Strength'].default_value = 0.9
    alpha = 1 - transparency
    if mat == 'Glass':
        alpha = min(alpha, 0.6)
    if alpha < 1:
        bsdf.inputs['Alpha'].default_value = alpha
    return m


def part(name, verts, faces, color, material='SmoothPlastic', transparency=0.0):
    """Create one mesh object from Roblox-space verts and polygon faces."""
    assert name not in PARTS, f'duplicate part name {name}'
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bv = [bm.verts.new(r2b(v)) for v in verts]
    for f in faces:
        try:
            bm.faces.new([bv[i] for i in f])
        except ValueError:
            pass  # duplicate face
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = False
    obj = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(obj)
    # origin at the bounding-box center (Roblox centers MeshParts the same way)
    xs = [v.co for v in me.vertices]
    lo = Vector((min(v.x for v in xs), min(v.y for v in xs), min(v.z for v in xs)))
    hi = Vector((max(v.x for v in xs), max(v.y for v in xs), max(v.z for v in xs)))
    center = (lo + hi) / 2
    for v in me.vertices:
        v.co -= center
    obj.location = center
    me.materials.append(_material(name + '_mat', color, material, transparency))
    PARTS[name] = dict(obj=obj, color=list(color), material=material, transparency=transparency)
    return obj


# ------------------------------------------------------------ shape builders
def loft(rings, cap_start=True, cap_end=True, apex_start=None, apex_end=None, axis='y'):
    """Rings: list of (a, [(u, w), ...]) with equal point counts, ordered along
    the axis. Returns (verts, faces) in Roblox space.
    axis 'y': point (u, w) -> (x=u, z=w); 'x': (u, w) -> (y=u, z=w);
    'z': (u, w) -> (x=u, y=w)."""
    def place(a, u, w):
        if axis == 'y':
            return (u, a, w)
        if axis == 'x':
            return (a, u, w)
        return (u, w, a)
    verts, faces = [], []
    n = len(rings[0][1])
    for a, pts in rings:
        assert len(pts) == n
        for (u, w) in pts:
            verts.append(place(a, u, w))
    for r in range(len(rings) - 1):
        for i in range(n):
            j = (i + 1) % n
            a, b = r * n + i, r * n + j
            c, d = (r + 1) * n + j, (r + 1) * n + i
            faces.append([a, b, c, d])
    if apex_start is not None:
        verts.append(place(*apex_start))
        k = len(verts) - 1
        for i in range(n):
            faces.append([k, (i + 1) % n, i])
    elif cap_start:
        faces.append(list(range(n))[::-1])
    if apex_end is not None:
        verts.append(place(*apex_end))
        k = len(verts) - 1
        base = (len(rings) - 1) * n
        for i in range(n):
            faces.append([base + i, base + (i + 1) % n, k])
    elif cap_end:
        base = (len(rings) - 1) * n
        faces.append([base + i for i in range(n)])
    return verts, faces


def ngon(r, n, rot=0.0, sx=1.0, sz=1.0):
    return [(math.cos(rot + 2 * math.pi * i / n) * r * sx, math.sin(rot + 2 * math.pi * i / n) * r * sz) for i in range(n)]


def hexblade(w, t, flat=0.35):
    """Flattened hexagon blade cross-section: sharp edges at +-w/2, a flat
    spine band of width flat*w on both faces, thickness t."""
    f = w * flat / 2
    return [(w / 2, 0), (f, t / 2), (-f, t / 2), (-w / 2, 0), (-f, -t / 2), (f, -t / 2)]


def bladesec(w, t, fw=0.0, fd=0.0, bevel=0.07):
    """Blade cross-section (14 points): sharp edges at +-w/2, a secondary
    edge bevel `bevel` wide, flat faces, and a fuller groove fw wide and fd
    deep on both faces (fd=0: no fuller)."""
    h = t / 2
    b = min(bevel, w * 0.3)
    fw = min(fw, w - 2 * b - 0.02)
    top = [(w / 2, 0), (w / 2 - b, h)]
    if fw > 0:
        top += [(fw / 2 + fd * 0.8, h), (fw / 2, h - fd), (-fw / 2, h - fd), (-fw / 2 - fd * 0.8, h)]
    else:
        top += [(w * 0.12, h), (w * 0.04, h), (-w * 0.04, h), (-w * 0.12, h)]
    top += [(-w / 2 + b, h)]
    bottom = [(x, -z) for (x, z) in reversed(top[1:])]
    return top + [(-w / 2, 0)] + bottom


def blade(profile, t, tip_y, fuller=None, bevel=0.07, step=0.22):
    """Straight blade from a width profile [(y, w), ...] (interpolated every
    `step` studs) to a sharp point at tip_y. fuller=(y0, y1, width, depth)
    cuts a groove on both faces, easing in and out over 0.2 studs."""
    ys = []
    y = profile[0][0]
    while y < profile[-1][0] - 1e-6:
        ys.append(y)
        y += step
    ys.append(profile[-1][0])
    if fuller:
        ys = sorted(set(ys + [fuller[0], fuller[0] + 0.2, fuller[1] - 0.2, fuller[1]]))

    def width(y):
        for (a, wa), (b, wb) in zip(profile, profile[1:]):
            if a <= y <= b:
                return wa + (wb - wa) * (y - a) / max(b - a, 1e-6)
        return profile[-1][1]

    rings = []
    for y in ys:
        fw = fd = 0.0
        if fuller and fuller[0] <= y <= fuller[1]:
            k = min(1.0, (y - fuller[0]) / 0.2, (fuller[1] - y) / 0.2)
            fw, fd = fuller[2], fuller[3] * max(k, 0.0)
        rings.append((y, bladesec(width(y), t, fw if fd > 0 else 0, fd, bevel)))
    return loft(rings, apex_end=(tip_y, 0, 0))


def diamond(w, t):
    return [(w / 2, 0), (0, t / 2), (-w / 2, 0), (0, -t / 2)]


def rect(w, t, chamfer=0.0):
    if chamfer <= 0:
        return [(w / 2, t / 2), (-w / 2, t / 2), (-w / 2, -t / 2), (w / 2, -t / 2)]
    c = chamfer
    return [(w / 2, t / 2 - c), (w / 2 - c, t / 2), (-w / 2 + c, t / 2), (-w / 2, t / 2 - c),
            (-w / 2, -t / 2 + c), (-w / 2 + c, -t / 2), (w / 2 - c, -t / 2), (w / 2, -t / 2 + c)]


def ribbed(y0, y1, r, n=12, step=0.075, depth=0.014):
    """Wrapped grip: an n-gon tube whose radius steps in and out every
    `step` studs, like leather or cord windings."""
    rings = []
    k = 0
    y = y0
    while y < y1 - 1e-6:
        rr = r if k % 2 == 0 else r - depth
        rings.append((y, ngon(rr, n, math.pi / n)))
        rings.append((min(y + step * 0.5, y1), ngon(rr, n, math.pi / n)))
        y += step * 0.5
        k += 1
    return loft(rings)


def box(cx, cy, cz, sx, sy, sz):
    xs, ys, zs = sx / 2, sy / 2, sz / 2
    v = [(cx + x, cy + y, cz + z) for x in (-xs, xs) for y in (-ys, ys) for z in (-zs, zs)]
    f = [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]
    return v, f


def ico(cx, cy, cz, r, subdiv=1, sx=1.0, sy=1.0, sz=1.0):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=r)
    verts = [(cx + v.co.x * sx, cy + v.co.z * sy, cz - v.co.y * sz) for v in bm.verts]
    faces = [[v.index for v in f.verts] for f in bm.faces]
    bm.free()
    return verts, faces


def gem(cx, cy, cz, r, n=8, crown=0.55, crown_h=0.35, pav_h=0.8, axis='z', sy=1.0):
    """Faceted gem: table on top, crown, girdle, pavilion to a point. Its
    'up' points along +axis (z = toward the viewer's back side? use -z to face
    the front)."""
    rings = [
        (0.0, ngon(r, n, math.pi / n)),
        (crown_h * r, ngon(r * crown, n, math.pi / n)),
    ]
    v, f = loft(rings, cap_start=False, cap_end=True, apex_start=(-pav_h * r, 0, 0), axis='y')
    out = []
    for (x, y, z) in v:
        y *= sy
        if axis == 'z':      # gem faces +Z (back)
            out.append((cx + x, cy + z, cz + y))
        elif axis == '-z':   # gem faces -Z (front)
            out.append((cx + x, cy + z, cz - y))
        else:
            out.append((cx + x, cy + y, cz + z))
    if axis == '-z':
        f = [list(reversed(face)) for face in f]
    return out, f


def merge(*meshes):
    verts, faces = [], []
    for v, f in meshes:
        o = len(verts)
        verts += list(v)
        faces += [[i + o for i in face] for face in f]
    return verts, faces


def xform(mesh, fn):
    v, f = mesh
    return [fn(*p) for p in v], f


def rot_y(mesh, ang, cx=0.0, cz=0.0):
    c, s = math.cos(ang), math.sin(ang)
    return xform(mesh, lambda x, y, z: (cx + (x - cx) * c + (z - cz) * s, y, cz - (x - cx) * s + (z - cz) * c))


def rot_z(mesh, ang, cx=0.0, cy=0.0):
    c, s = math.cos(ang), math.sin(ang)
    return xform(mesh, lambda x, y, z: (cx + (x - cx) * c - (y - cy) * s, cy + (x - cx) * s + (y - cy) * c, z))


def mirror_x(mesh):
    v, f = mesh
    return [(-x, y, z) for (x, y, z) in v], [list(reversed(face)) for face in f]


def translate(mesh, dx=0.0, dy=0.0, dz=0.0):
    return xform(mesh, lambda x, y, z: (x + dx, y + dy, z + dz))


# ------------------------------------------------------------ export
def export(out_dir, model_name, blend=True, glb=True):
    """Writes <model_name>.fbx (Studio Import 3D), sword.glb (preview),
    <model_name>.blend and layout.json (sizes/positions/colors per part)."""
    os.makedirs(out_dir, exist_ok=True)
    bpy.context.view_layer.update()  # refresh matrix_world after moving origins
    layout = {}
    for name, p in PARTS.items():
        obj = p['obj']
        me = obj.data
        xs = [obj.matrix_world @ v.co for v in me.vertices]
        lo = [min(v[i] for v in xs) for i in range(3)]
        hi = [max(v[i] for v in xs) for i in range(3)]
        # Blender -> Roblox: (x, y, z)_rbx = (x, z, -y)_bl
        size = [hi[0] - lo[0], hi[2] - lo[2], hi[1] - lo[1]]
        center = [(hi[0] + lo[0]) / 2, (hi[2] + lo[2]) / 2, -(hi[1] + lo[1]) / 2]
        layout[name] = dict(
            size=[round(s, 4) for s in size], pos=[round(c, 4) for c in center],
            color=p['color'], material=p['material'], transparency=p['transparency'],
            tris=sum(len(poly.vertices) - 2 for poly in me.polygons),
        )
    with open(os.path.join(out_dir, 'layout.json'), 'w') as fh:
        json.dump(dict(model=model_name, parts=layout), fh, indent=1)
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.export_scene.fbx(
        filepath=os.path.join(out_dir, model_name + '.fbx'), use_selection=True,
        object_types={'MESH'}, axis_forward='-Z', axis_up='Y', apply_unit_scale=True,
        apply_scale_options='FBX_SCALE_ALL', mesh_smooth_type='FACE', bake_space_transform=False,
        add_leaf_bones=False, path_mode='STRIP')
    if glb:
        bpy.ops.export_scene.gltf(
            filepath=os.path.join(out_dir, 'sword.glb'), export_format='GLB', export_yup=True,
            export_apply=True, use_selection=True, export_normals=True)
    if blend:
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(out_dir, model_name + '.blend'), compress=True)
    tris = sum(v['tris'] for v in layout.values())
    print(f'{model_name}: {len(layout)} parts, {tris} triangles -> {out_dir}')
    return layout
