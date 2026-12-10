import math
import os
import sys
import bpy  # noqa: F401 (loads mathutils)
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', '_blender'))
from lowpoly import *  # noqa
from preview import render_previews, render_check  # noqa


def finish(folder, model_name, title):  # folder: result-N
    out = os.path.join(HERE, '..', folder)
    export(out, model_name, glb=False)
    render_previews(out, title, hand=False)
    chk = os.environ.get('CHECK_DIR')
    if chk:
        render_check(os.path.join(chk, f'check_{model_name}.png'))


def flip(mesh):
    v, f = mesh
    return [(-x, y, z) for (x, y, z) in v], [list(reversed(q)) for q in f]


def tube(path, radius, n=8, cap=True, point_end=False):
    """Sweep an n-gon along a path of (x, y, z) points. radius: number or
    f(t) with t in 0..1. point_end closes the end in a point."""
    rf = radius if callable(radius) else (lambda t: radius)
    P = [Vector(p) for p in path]
    verts, faces = [], []
    prev_n = None
    for i, p in enumerate(P):
        t = i / (len(P) - 1)
        tan = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
        ref = Vector((0, 0, 1)) if abs(tan.z) < 0.9 else Vector((1, 0, 0))
        nrm = tan.cross(ref).normalized() if prev_n is None else (prev_n - tan * prev_n.dot(tan)).normalized()
        prev_n = nrm
        bi = tan.cross(nrm)
        r = rf(t) if not (point_end and i == len(P) - 1) else 0.0
        for k in range(n):
            a = 2 * math.pi * k / n
            q = p + (nrm * math.cos(a) + bi * math.sin(a)) * r
            verts.append((q.x, q.y, q.z))
    for i in range(len(P) - 1):
        for k in range(n):
            a, b = i * n + k, i * n + (k + 1) % n
            faces.append([a, b, b + n, a + n])
    if cap:
        faces.append(list(range(n))[::-1])
        if not point_end:
            faces.append([(len(P) - 1) * n + k for k in range(n)])
    return verts, faces


def helix(y0, y1, r, turns, cx=0.0, cz=0.0, phase=0.0, steps=40):
    return [(cx + math.cos(phase + 2 * math.pi * turns * i / steps) * r, y0 + (y1 - y0) * i / steps,
             cz + math.sin(phase + 2 * math.pi * turns * i / steps) * r) for i in range(steps + 1)]


def curve(p0, p1, bend=(0, 0, 0), steps=10):
    """Quadratic curve from p0 to p1, bent toward bend (offset of the middle)."""
    m = [(p0[i] + p1[i]) / 2 + bend[i] for i in range(3)]
    out = []
    for k in range(steps + 1):
        t = k / steps
        out.append(tuple((1 - t) ** 2 * p0[i] + 2 * (1 - t) * t * m[i] + t * t * p1[i] for i in range(3)))
    return out


def spike(base, direction, length, r, n=6, curl=0.0, flat=1.0):
    dx, dy = direction
    L = math.hypot(dx, dy); dx, dy = dx / L, dy / L
    rings = [(t * length, ngon(r * (1 - t * 0.7), n, 0, sz=flat)) for t in (0, 0.25, 0.5, 0.75, 1.0)]
    v, f = loft(rings, apex_end=(length * 1.25, 0, 0))
    out = []
    for (x, y, z) in v:
        a = curl * (y / length) ** 2
        ddx, ddy = dx * math.cos(a) - dy * math.sin(a), dx * math.sin(a) + dy * math.cos(a)
        out.append((base[0] + ddx * y - ddy * x, base[1] + ddy * y + ddx * x, z))
    return out, f


def gear(cx, cy, cz, r, teeth, thick, tooth=0.06, hole=0.0):
    """Toothed wheel facing +-Z with beveled faces."""
    out = []
    for i in range(teeth * 4):
        a = 2 * math.pi * i / (teeth * 4)
        rr = r + (tooth if (i % 4) in (1, 2) else 0)
        out.append((math.cos(a) * rr, math.sin(a) * rr))
    sc = lambda k: [(x * k, y * k) for (x, y) in out]
    v, f = loft([(-thick / 2, sc(0.9)), (-thick / 2 * 0.6, sc(1.0)), (thick / 2 * 0.6, sc(1.0)), (thick / 2, sc(0.9))], axis='z')
    return translate((v, f), cx, cy, cz)


def leaf(base, direction, length, width, thick=0.03, droop=0.0):
    rings = []
    for k in range(6):
        t = k / 5
        w = width * math.sin(math.pi * max(t, 0.06)) ** 0.8
        rings.append((t * length, diamond(w, thick)))
    v, f = loft(rings, apex_start=(-0.02, 0, 0), apex_end=(length * 1.08, 0, 0))
    dx, dy, dz = direction
    d = Vector((dx, dy, dz)).normalized()
    side = d.cross(Vector((0, 0, 1))) if abs(d.z) < 0.9 else Vector((1, 0, 0))
    side.normalize()
    up = side.cross(d)
    out = []
    for (x, y, z) in v:
        p = Vector(base) + d * y + side * x + up * (z - droop * (y / length) ** 2)
        out.append((p.x, p.y, p.z))
    return out, f


def lathe(profile, n=12, rot=0.0):
    """Round shaft from [(y, r), ...]."""
    return loft([(y, ngon(r, n, rot)) for (y, r) in profile])


def sword_width(W, taper_from, tip_y, base_y=0.8, shoulder=None, p=2.0):
    """Sword profile: full width W (half-width) held from the guard up to
    taper_from, then a full, symmetric taper (exponent p > 1 keeps the
    width longer, so the point is less needle-like). Optional shoulder
    (y, extra) widens the blade right above the guard."""
    def w(y):
        v = W
        if shoulder and y < shoulder[0]:
            v = W + shoulder[1] * (1 - (y - base_y) / (shoulder[0] - base_y))
        if y > taper_from:
            v = W * (1 - min(1.0, (y - taper_from) / (tip_y - taper_from)) ** p)
        return max(v, 0.004)
    return w


def blade_thick(w, W, t0):
    """Thickness that thins toward the point along with the width."""
    return lambda y: t0 * (0.4 + 0.6 * min(1.0, w(y) / W))


def torus(cx, cy, cz, r_out, r_in, h, n=20, tilt=0.0):
    """Flat ring of thickness h, lying in the XZ plane, then tilted about X
    by `tilt` (tilt = pi/2 stands it up facing front/back)."""
    verts, faces = [], []
    ct, st = math.cos(tilt), math.sin(tilt)
    for i in range(n):
        a = 2 * math.pi * i / n
        for (r, yy) in ((r_out, -h / 2), (r_out, h / 2), (r_in, h / 2), (r_in, -h / 2)):
            x, z = math.cos(a) * r, math.sin(a) * r
            verts.append((cx + x, cy + yy * ct - z * st, cz + yy * st + z * ct))
    for i in range(n):
        j = (i + 1) % n
        for k in range(4):
            k2 = (k + 1) % 4
            faces.append([i * 4 + k, j * 4 + k, j * 4 + k2, i * 4 + k2])
    return verts, faces
