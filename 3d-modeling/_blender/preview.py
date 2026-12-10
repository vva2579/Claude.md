"""Blender (Eevee) preview renders for a weapon built with lowpoly.py.

render_previews(out_dir, title) is called after export(): it adds an R6
character (Roblox proportions: torso 2x2x1, head, 1x2x1 limbs) holding the
weapon in its right hand in a guard pose, renders
  preview-hand.png     the character holding it (3/4 front view)
  preview-closeup.png  the weapon alone, flat-on and diagonal
and joins them into preview.png (1600x900) with a title and the length.
The pose follows Roblox's R6 joints (Right Shoulder C0/C1, the default
tool hold, RightGrip), so the hold matches Studio.
"""
import bpy
import bmesh
import math
import os
import subprocess
from mathutils import Matrix, Vector

from lowpoly import PARTS, r2b

C = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))  # Roblox -> Blender axes
CI = C.inverted()


def cf(x, y, z, *r):
    r00, r01, r02, r10, r11, r12, r20, r21, r22 = r if r else (1, 0, 0, 0, 1, 0, 0, 0, 1)
    return Matrix(((r00, r01, r02, x), (r10, r11, r12, y), (r20, r21, r22, z), (0, 0, 0, 1)))


def T(x, y, z):
    return Matrix.Translation((x, y, z))


def angles(x, y, z):  # Roblox CFrame.Angles = Rx * Ry * Rz
    return Matrix.Rotation(x, 4, 'X') @ Matrix.Rotation(y, 4, 'Y') @ Matrix.Rotation(z, 4, 'Z')


def rot_only(m):
    r = m.copy()
    r.translation = (0, 0, 0)
    return r


def look_at(pos, target, up=Vector((0, 1, 0))):
    back = (Vector(pos) - Vector(target)).normalized()
    right = up.cross(back).normalized()
    upv = back.cross(right)
    return Matrix(((right.x, upv.x, back.x, pos[0]), (right.y, upv.y, back.y, pos[1]),
                   (right.z, upv.z, back.z, pos[2]), (0, 0, 0, 1)))


def r6_pose(pose):
    """Roblox-space CFrames of the R6 parts and the weapon Handle."""
    d = {k: math.radians(pose.get(k, 0)) for k in ('sp', 'sy', 'sr', 'wp', 'wy', 'wr')}
    torso = T(0, 3, 0)
    rs_c0 = cf(1, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0)
    rs_c1 = cf(-0.5, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0)
    c0 = T(1, 0.5, 0) @ angles(d['sp'], d['sy'], d['sr']) @ rot_only(rs_c0)
    toolnone = Matrix.Rotation(math.pi / 2, 4, 'Z')  # default R6 tool hold
    arm_r = torso @ c0 @ toolnone @ rs_c1.inverted()
    grip_c0 = cf(0, -1, 0, 1, 0, 0, 0, 0, 1, 0, -1, 0) @ angles(d['wp'], d['wy'], d['wr'])
    handle = arm_r @ grip_c0
    ls_c0 = cf(-1, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0)
    ls_c1 = cf(0.5, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0)
    arm_l = torso @ ls_c0 @ ls_c1.inverted()
    rh = torso @ cf(1, -1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0) @ cf(0.5, 1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0).inverted()
    lh = torso @ cf(-1, -1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0) @ cf(-0.5, 1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0).inverted()
    head = torso @ T(0, 1.5, 0)
    return dict(torso=torso, head=head, arm_r=arm_r, arm_l=arm_l, leg_r=rh, leg_l=lh, handle=handle)


def _mat(name, rgb, rough=0.55, metal=0.0, emit=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    lin = tuple(((c / 255 + 0.055) / 1.055) ** 2.4 for c in rgb) + (1,)
    b.inputs['Base Color'].default_value = lin
    b.inputs['Roughness'].default_value = rough
    b.inputs['Metallic'].default_value = metal
    if emit:
        b.inputs['Emission Color'].default_value = lin
        b.inputs['Emission Strength'].default_value = emit
    return m


def _box(name, size, mat, bevel=0.06, segments=2):
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = r2b((v.co.x * size[0], v.co.z * size[1], -v.co.y * size[2]))
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    me.materials.append(mat)
    if bevel:
        mod = o.modifiers.new('bevel', 'BEVEL')
        mod.width = bevel
        mod.segments = segments
    return o


def _place(obj, m_rbx):
    obj.matrix_world = C @ m_rbx @ CI


def build_character(pose):
    P = r6_pose(pose)
    skin = _mat('Skin', (240, 196, 160), 0.6)
    shirt = _mat('Shirt', (46, 96, 168), 0.75)
    pants = _mat('Pants', (52, 56, 68), 0.8)
    ink = _mat('Face', (25, 22, 22), 0.4)
    objs = []
    for name, size, mat, key, bev in (
            ('Torso', (2, 2, 1), shirt, 'torso', 0.05), ('Head', (1.9, 1, 1), skin, 'head', 0.22),
            ('Right Arm', (1, 2, 1), skin, 'arm_r', 0.08), ('Left Arm', (1, 2, 1), skin, 'arm_l', 0.08),
            ('Right Leg', (1, 2, 1), pants, 'leg_r', 0.06), ('Left Leg', (1, 2, 1), pants, 'leg_l', 0.06)):
        o = _box('R6_' + name, size, mat, bev, 3 if name == 'Head' else 2)
        _place(o, P[key])
        objs.append(o)
    # face: two eyes and a smile on the front (-Z) of the head
    head = P['head']
    for x in (-0.22, 0.22):
        e = _box('R6_Eye', (0.12, 0.2, 0.04), ink, 0.04, 2)
        _place(e, head @ T(x, 0.12, -0.5))
        objs.append(e)
    for i in range(7):
        a = math.radians(-60 + i * 20)
        s = _box('R6_Smile', (0.11, 0.06, 0.04), ink, 0.02, 1)
        _place(s, head @ T(math.sin(a) * 0.26, -0.1 - math.cos(a) * 0.12, -0.5) @ angles(0, 0, a))
        objs.append(s)
    return P, objs


def _world(sky=True):
    w = bpy.data.worlds.new('World')
    bpy.context.scene.world = w
    w.use_nodes = True
    nt = w.node_tree
    bg = nt.nodes['Background']
    tc = nt.nodes.new('ShaderNodeTexCoord')
    sep = nt.nodes.new('ShaderNodeSeparateXYZ')
    ramp = nt.nodes.new('ShaderNodeValToRGB')
    nt.links.new(tc.outputs['Generated'], sep.inputs[0])
    nt.links.new(sep.outputs['Z'], ramp.inputs['Fac'])
    ramp.color_ramp.elements[0].position = 0.48
    ramp.color_ramp.elements[0].color = (0.78, 0.82, 0.88, 1)
    ramp.color_ramp.elements[1].position = 0.62
    ramp.color_ramp.elements[1].color = (0.22, 0.45, 0.85, 1)
    nt.links.new(ramp.outputs['Color'], bg.inputs['Color'])
    bg.inputs['Strength'].default_value = 1.35


def _lights():
    sun = bpy.data.objects.new('Sun', bpy.data.lights.new('Sun', 'SUN'))
    sun.data.energy = 4.2
    sun.data.angle = math.radians(3)
    sun.rotation_euler = (math.radians(50), math.radians(-18), math.radians(-35))
    bpy.context.scene.collection.objects.link(sun)
    fill = bpy.data.objects.new('Fill', bpy.data.lights.new('Fill', 'AREA'))
    fill.data.energy = 600
    fill.data.size = 8
    fill.location = r2b((7, 7, -8))
    fill.rotation_euler = (math.radians(55), 0, math.radians(40))
    bpy.context.scene.collection.objects.link(fill)
    rim = bpy.data.objects.new('Rim', bpy.data.lights.new('Rim', 'AREA'))
    rim.data.energy = 500
    rim.data.size = 6
    rim.location = r2b((-6, 8, 7))
    rim.rotation_euler = (math.radians(-50), 0, math.radians(200))
    bpy.context.scene.collection.objects.link(rim)


def _ground():
    objs = []
    grass = _mat('Grass', (98, 150, 84), 0.95)
    stone = _mat('Stone', (150, 146, 138), 0.9)
    me = bpy.data.meshes.new('Ground')
    bm = bmesh.new()
    bmesh.ops.create_circle(bm, cap_ends=True, radius=60, segments=9)
    bm.to_mesh(me)
    bm.free()
    g = bpy.data.objects.new('Ground', me)
    bpy.context.scene.collection.objects.link(g)
    me.materials.append(grass)
    g.location = (0, 0, -0.41)
    objs.append(g)
    bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=4.4, depth=0.4, location=(0, 0, -0.2))
    p = bpy.context.active_object
    p.data.materials.append(stone)
    objs.append(p)
    return objs


def _camera(name, m_rbx, ortho=None, lens=50):
    cam = bpy.data.objects.new(name, bpy.data.cameras.new(name))
    bpy.context.scene.collection.objects.link(cam)
    cam.matrix_world = C @ m_rbx  # camera local axes = Roblox local axes
    if ortho:
        cam.data.type = 'ORTHO'
        cam.data.ortho_scale = ortho
    else:
        cam.data.lens = lens
    return cam


def _render(path, cam, transparent):
    sc = bpy.context.scene
    sc.camera = cam
    sc.render.film_transparent = transparent
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


def render_previews(out_dir, title, pose=None, hand_cam=None, hand=True):
    pose = pose or dict(sp=-50, sy=-12, wp=26, wr=-12)
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_EEVEE'
    sc.render.resolution_x, sc.render.resolution_y = 800, 900
    sc.render.image_settings.file_format = 'PNG'
    sc.render.image_settings.color_mode = 'RGBA'
    sc.view_settings.view_transform = 'AgX'
    sc.view_settings.look = 'AgX - Medium High Contrast'
    try:
        sc.eevee.taa_render_samples = 48
        sc.eevee.use_shadows = True
        sc.eevee.use_raytracing = True
    except Exception:
        pass
    _world()
    _lights()
    # weapon parts are modeled in Handle space: move them into the hand
    rest = {n: p['obj'].matrix_world.copy() for n, p in PARTS.items()}
    ymin = min(p['obj'].matrix_world.translation.z - p['obj'].dimensions.z / 2 for p in PARTS.values())
    ymax = max(p['obj'].matrix_world.translation.z + p['obj'].dimensions.z / 2 for p in PARTS.values())
    if not hand:
        return _render_sword_only(out_dir, title, ymin, ymax)
    P, char = build_character(pose)
    ground = _ground()
    H = C @ P['handle'] @ CI
    for n, p in PARTS.items():
        p['obj'].matrix_world = H @ rest[n]
    hc = hand_cam or dict(pos=(6.8, 5.4, -11.2), target=(0.5, 4.5, -0.9), lens=46)
    cam_a = _camera('CamHand', look_at(hc['pos'], hc['target']), lens=hc['lens'])
    hand = os.path.join(out_dir, 'preview-hand.png')
    _render(hand, cam_a, False)
    # close-up: hide the scene, weapon back at rest (Handle space), diagonal view
    for o in char + ground:
        o.hide_render = True
    for n, p in PARTS.items():
        p['obj'].matrix_world = rest[n]
    center = Vector((0, (ymin + ymax) / 2, 0))
    length = ymax - ymin
    view = look_at(center + Vector((math.sin(0.42), 0.12, -math.cos(0.42))) * 20, center) @ angles(0, 0, math.radians(-42))
    # fit the orthographic frame to the weapon
    inv = view.inverted()
    mx = my = 0
    for p in PARTS.values():
        o = p['obj']
        for corner in o.bound_box:
            wb = o.matrix_world @ Vector(corner)
            local = inv @ Vector((wb.x, wb.z, -wb.y))  # Blender -> Roblox space
            mx, my = max(mx, abs(local.x)), max(my, abs(local.y))
    cam_b = _camera('CamClose', view, ortho=max(2 * my, 2 * mx * 900 / 800) * 1.12)
    close = os.path.join(out_dir, 'preview-closeup.png')
    _render(close, cam_b, True)
    # compose: hand | close-up on a dark ground, title and length
    out = os.path.join(out_dir, 'preview.png')
    subprocess.run(['convert', '-size', '800x900', 'gradient:#2c3242-#101319', close, '-composite',
                    os.path.join(out_dir, '_close_bg.png')], check=True)
    subprocess.run([
        'convert', hand, os.path.join(out_dir, '_close_bg.png'), '+append',
        '-fill', '#0f1219c0', '-draw', f'roundrectangle 20,20 {44 + 19 * len(title)},74 12,12',
        '-font', 'DejaVu-Sans-Bold', '-pointsize', '30', '-fill', 'white', '-annotate', '+36+58', title,
        '-fill', '#ffffff1a', '-draw', 'roundrectangle 820,20 1270,62 10,10',
        '-font', 'DejaVu-Sans', '-pointsize', '20', '-fill', '#e8ecf4',
        '-annotate', '+834+48', f'Length {length:.2f} studs  |  R6 = 5 studs',
        out], check=True)
    os.remove(os.path.join(out_dir, '_close_bg.png'))
    print(f'{title}: previews -> {out}  (length {length:.2f} studs)')
    return length


def _render_sword_only(out_dir, title, ymin, ymax):
    """One 1600x900 image of the weapon alone, diagonal, on a dark ground."""
    sc = bpy.context.scene
    sc.render.resolution_x, sc.render.resolution_y = 1600, 900
    center = Vector((0, (ymin + ymax) / 2, 0))
    length = ymax - ymin
    view = look_at(center + Vector((math.sin(0.38), 0.1, -math.cos(0.38))) * 20, center) @ angles(0, 0, math.radians(-58))
    inv = view.inverted()
    mx = my = 0
    for p in PARTS.values():
        o = p['obj']
        for corner in o.bound_box:
            wb = o.matrix_world @ Vector(corner)
            local = inv @ Vector((wb.x, wb.z, -wb.y))
            mx, my = max(mx, abs(local.x)), max(my, abs(local.y))
    cam = _camera('CamSword', view, ortho=max(2 * mx, 2 * my * 1600 / 900) * 1.16)
    raw = os.path.join(out_dir, '_sword.png')
    _render(raw, cam, True)
    out = os.path.join(out_dir, 'preview.png')
    subprocess.run([
        'convert', '-size', '1600x900', 'radial-gradient:#3a4152-#0e1016', raw, '-composite',
        '-fill', '#0f1219c0', '-draw', f'roundrectangle 20,20 {44 + 19 * len(title)},74 12,12',
        '-font', 'DejaVu-Sans-Bold', '-pointsize', '30', '-fill', 'white', '-annotate', '+36+58', title,
        '-fill', '#ffffff1a', '-draw', 'roundrectangle 20,830 470,876 10,10',
        '-font', 'DejaVu-Sans', '-pointsize', '20', '-fill', '#e8ecf4',
        '-annotate', '+34+860', f'Length {length:.2f} studs  |  R6 = 5 studs', out], check=True)
    os.remove(raw)
    print(f'{title}: preview -> {out}  (length {length:.2f} studs)')
    return length


def render_check(path, y_ranges=((-1.35, 1.45), (3.4, 5.05))):
    """Inspection sheet (not a deliverable): orthographic close-ups of each y
    range (hilt, tip) from the front, the side and 3/4, to spot gaps."""
    sc = bpy.context.scene
    sc.render.resolution_x, sc.render.resolution_y = 520, 520
    shots = []
    for (y0, y1) in y_ranges:
        cy = (y0 + y1) / 2
        for k, (yaw, pitch) in enumerate(((0.0, 0.0), (math.pi / 2, 0.0), (0.7, 0.35))):
            pos = Vector((math.sin(yaw) * math.cos(pitch), cy + math.sin(pitch) * 20, -math.cos(yaw) * math.cos(pitch)))
            pos = Vector((pos.x * 20, pos.y if pitch else cy, pos.z * 20))
            cam = _camera(f'Chk{y0}{k}', look_at(pos, Vector((0, cy, 0))), ortho=(y1 - y0) * 1.05)
            f = path.replace('.png', f'_{len(shots)}.png')
            _render(f, cam, True)
            shots.append(f)
    subprocess.run(['montage', '-background', '#20242c', '-geometry', '+4+4', '-tile', '3x'] + shots + [path], check=True)
    for f in shots:
        os.remove(f)
