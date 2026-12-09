import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', '_blender'))
from lowpoly import *  # noqa
from preview import render_previews  # noqa


def finish(n, model_name, title, pose=None):
    out = os.path.join(HERE, '..', f'result-{n}')
    layout = export(out, model_name, glb=False)
    tris = sum(v['tris'] for v in layout.values())
    render_previews(out, title, pose)
    return tris
