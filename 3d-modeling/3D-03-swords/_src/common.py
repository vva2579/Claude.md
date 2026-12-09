import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', '_blender'))
from lowpoly import *  # noqa
from preview import render_previews  # noqa


def finish(n, model_name, title):
    out = os.path.join(HERE, '..', f'result-{n}')
    export(out, model_name, glb=False)
    render_previews(out, title, hand=False)


def crossbar(xs, y, dy=lambda x: 0.0):
    """Guard bar along X: xs list of (x, w, h) half-sizes -> loft of chamfered rects."""
    return loft([(x, [(u + y + dy(x), w2) for (u, w2) in rect(h, w, min(w, h) * 0.3)]) for (x, w, h) in xs], axis='x')


def spike(base, direction, length, r, n=6, curl=0.0):
    """A tapered prism from base point toward direction (2D in XY), pointed."""
    import math as m
    dx, dy = direction
    L = m.hypot(dx, dy); dx, dy = dx / L, dy / L
    rings = []
    for k in range(5):
        t = k / 4
        rings.append((t * length, ngon(r * (1 - t * 0.7), n)))
    v, f = loft(rings, apex_end=(length * 1.25, 0, 0))
    out = []
    for (x, y, z) in v:
        a = curl * (y / length) ** 2
        ddx, ddy = dx * m.cos(a) - dy * m.sin(a), dx * m.sin(a) + dy * m.cos(a)
        px, py = -ddy, ddx
        out.append((base[0] + ddx * y + px * x, base[1] + ddy * y + py * x, z))
    return out, f
