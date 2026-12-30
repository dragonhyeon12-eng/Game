"""Stand all over a place and look every way: thin or small openings, and surfaces seen from behind, are cracks.  cracks.py place x0 x1 z0 z1 y [y..]"""
import os, sys, math, numpy as np, bpy, bmesh
from mathutils import Vector; from mathutils.bvhtree import BVHTree
from scipy import ndimage as nd
name = sys.argv[1]; x0, x1, z0, z1 = map(float, sys.argv[2:6]); ys = [float(v) for v in sys.argv[6:]]
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "places", name + ".glb"))
V = []; F = []
for o in bpy.data.objects:
    if o.type != "MESH" or "col" in o.name: continue
    k = len(V); V += [o.matrix_world @ v.co for v in o.data.vertices]; F += [tuple(k + i for i in p.vertices) for p in o.data.polygons]
T = BVHTree.FromPolygons(V, F); W, H = 480, 240; found = {}
for y in ys:
    for x in np.linspace(x0, x1, 4):
        for z in np.linspace(z0, z1, 6):
            e = Vector((x, -z, y)); hit = np.zeros((H, W), np.uint8); far = np.zeros((H, W)); face = np.zeros((H, W))
            for j in range(H):
                p = math.pi * (j + 0.5) / H; s, c = math.sin(p), math.cos(p)
                for i in range(W):
                    a = 2 * math.pi * i / W; d = Vector((math.sin(a) * s, math.cos(a) * s, c)); q, n, f, l = T.ray_cast(e, d)
                    if q is None: hit[j, i] = 1
                    else:
                        far[j, i] = l; face[j, i] = -n.dot(d)
                        if n.dot(d) > 0.02: hit[j, i] = 2
            if (far[(far > 0)] < 0.12).mean() > 0.2: continue
            m = hit > 0; big = nd.binary_dilation(nd.binary_erosion(np.pad(m, 3, mode="wrap"), iterations=2), iterations=4)[3:-3, 3:-3]; lab, n = nd.label(m & ~big)
            for k in range(1, n + 1):
                jj, ii = np.where(lab == k)
                if len(jj) < 2: continue
                me = np.zeros((H, W), bool); me[jj, ii] = True; ring = nd.binary_dilation(me, iterations=2) & ~nd.binary_dilation(me, iterations=1) & (hit == 0)
                if ring.sum() < 6 or (hit[nd.binary_dilation(me, iterations=2) & ~me] > 0).mean() > 0.15: continue
                if (face[ring] > 0.25).mean() < 0.85 or far[ring].max() > 1.5 * far[ring].min(): continue      # a window seen from the side isn't a crack
                j, i = jj[len(jj) // 2], ii[len(ii) // 2]; near = far[max(j - 3, 0):j + 4, max(i - 3, 0):i + 4]; l = near[near > 0].max() if (near > 0).any() else 0
                if l == 0 or l > 25: continue
                p = math.pi * (j + 0.5) / H; a = 2 * math.pi * i / W; at = (x + math.sin(a) * math.sin(p) * l, y + math.cos(p) * l, z - math.cos(a) * math.sin(p) * l)
                key = tuple(round(v / 0.6) for v in at); r = found.setdefault(key, [0, at, (round(x, 1), y, round(z, 1)), hit[j, i]]); r[0] += len(jj)
print("==", name, len(found), "suspects")
for r in sorted(found.values(), key=lambda r: -r[0])[:14]: print("  %4d  at (%.2f, %.2f, %.2f)  from %s  %s" % (r[0], *r[1], tuple(float(v) for v in r[2]), ("", "open", "back")[r[3]]))
