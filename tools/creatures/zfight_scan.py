"""Z-fighting inside the models: two faces on the same plane, facing the same way, overlapping, in different
materials. The renderer can't tell which is in front and the overlap shimmers. Lists every model that has any.
    bpyenv/bin/python tools/creatures/zfight_scan.py [models/props/x.glb ...]
"""
import glob
import os
import sys

import bpy  # noqa: F401
from mathutils import Vector

TOL = 0.0008          # metres: closer than this is "the same plane"
MIN_AREA = 2e-5       # m2 of overlap worth reporting (5 x 4 mm)


def clip(poly, a, b):
    """Sutherland-Hodgman: keep the part of poly left of the edge a->b."""
    out = []
    def side(p):
        return (b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0])
    for i in range(len(poly)):
        p, q = poly[i], poly[(i + 1) % len(poly)]
        sp, sq = side(p), side(q)
        if sp >= 0:
            out.append(p)
        if (sp >= 0) != (sq >= 0):
            t = sp / (sp - sq)
            out.append((p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t))
    return out


def area(poly):
    return 0.5 * sum(poly[i][0] * poly[(i + 1) % len(poly)][1] - poly[(i + 1) % len(poly)][0] * poly[i][1] for i in range(len(poly)))


def ccw(poly):
    return poly if area(poly) >= 0 else poly[::-1]


def overlap(p, q):
    r = ccw(p)
    q = ccw(q)
    for i in range(len(q)):
        r = clip(r, q[i], q[(i + 1) % len(q)])
        if len(r) < 3:
            return 0.0
    return abs(area(r))


def scan(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)
    faces = {}
    ground = min((o.matrix_world @ v.co).z for o in bpy.context.scene.objects if o.type == 'MESH' for v in o.data.vertices)
    for o in bpy.context.scene.objects:
        if o.type != 'MESH':
            continue
        me = o.data
        mw = o.matrix_world
        rot = mw.to_3x3()
        for p in me.polygons:
            n = (rot @ p.normal).normalized()
            ax = max(range(3), key=lambda i: abs(n[i]))
            if abs(n[ax]) < 0.9995 or p.area < 1e-7:
                continue
            vs = [mw @ me.vertices[i].co for i in p.vertices]
            c = sum(v[ax] for v in vs) / len(vs)
            if ax == 2 and n[ax] < 0 and c < ground + 0.002:
                continue                   # resting on the ground: never seen
            u, w = (ax + 1) % 3, (ax + 2) % 3
            mat = me.materials[p.material_index].name if me.materials else "-"
            key = (ax, 1 if n[ax] > 0 else -1, round(c / TOL))
            faces.setdefault(key, []).append((mat, [(v[u], v[w]) for v in vs], c))
    hits = []
    for (ax, sg, k), lst in faces.items():
        near = lst + faces.get((ax, sg, k + 1), [])
        if len(near) < 2:
            continue
        for i in range(len(lst)):
            for j in range(i + 1, len(near)):
                a, b = lst[i], near[j]
                if a[0] == b[0] or abs(a[2] - b[2]) > TOL:
                    continue
                ar = overlap(a[1], b[1])
                if ar > MIN_AREA:
                    hits.append((ar, "xyz"[ax] + ("+" if sg > 0 else "-"), round(a[2], 4), a[0], b[0]))
    return hits


files = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else (sys.argv[1:] or sorted(glob.glob("models/props/*.glb")))
total = 0
for f in files:
    hits = scan(f)
    if not hits:
        continue
    total += 1
    pairs = {}
    for ar, face, c, m1, m2 in hits:
        k = (face, c, *sorted((m1, m2)))
        pairs[k] = pairs.get(k, 0.0) + ar
    print("%s: %d" % (os.path.basename(f), len(pairs)))
    for (face, c, m1, m2), ar in sorted(pairs.items(), key=lambda kv: -kv[1])[:8]:
        print("    %s @ %.4f  %.4f m2  %s / %s" % (face, c, ar, m1, m2))
print("MODELS WITH Z-FIGHTING: %d" % total)
