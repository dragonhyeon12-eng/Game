"""Torn cables that hang down hang from something. Each thin one whose upper end stops short of what's over it gets drawn out to reach.
   python tools/bake/reach.py places/late.real [how far, metres]"""
import sys, numpy as np
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
import packed
path = sys.argv[1]; most = float(sys.argv[2]) if len(sys.argv) > 2 else 0.6
raw = bytearray(packed.read(path)); list_, at = packed.split(bytes(raw)); V = []; T = []; strands = []; n = 0
for m in list_:
    if "boxes" in m: continue
    c = packed.counts(m); k = m["points"]; P = np.frombuffer(raw, "<f4", k * 3, at).reshape(-1, 3).copy(); I = np.frombuffer(raw, "<u4", m["corners"], at + sum(c[:5])).reshape(-1, 3)
    if not (m.get("part") or m.get("glass") or m.get("leaves")):
        V.append(P); T.append(I + n); n += k; _, same = np.unique(np.round(P, 3), axis=0, return_inverse=True); same = same.ravel(); J = same[I]; q = same.max() + 1          # (the same point, whichever way it faces)
        lab = connected_components(coo_matrix((np.ones(len(J) * 2), (np.r_[J[:, 0], J[:, 0]], np.r_[J[:, 1], J[:, 2]])), (q, q)), False)[1][same]; tris = np.bincount(lab[I[:, 0]], minlength=lab.max() + 1)
        for g in np.flatnonzero((tris >= 24) & (tris <= 64)):
            i = np.flatnonzero(lab == g); p = P[i]; s = np.ptp(p, axis=0)
            if s[1] > 0.5 and max(s[0], s[2]) < s[1] * 0.5: up = i[p[:, 1] > p[:, 1].max() - 0.04]; strands.append((at, up, P[up], i, P[i])) if np.ptp(P[up], axis=0).max() < 0.12 else 0
    at += sum(c)
V = np.concatenate(V); T = np.concatenate(T); tree = BVHTree.FromPolygons(V.tolist(), T.tolist(), all_triangles=True); done = []; lost = []; moved = []
for at, up, p, every, whole in strands:
    top = p.mean(0); top[1] = p[:, 1].max(); h = tree.ray_cast(Vector(top + [0, 0.004, 0]), Vector((0, 1, 0)), 30.0)
    if h[0] is None or h[3] > most:          # nothing over it: it goes to the nearest edge of something
        over = [q for q in (tree.find_nearest(Vector(top + [0, u, 0]), r) for u, r in ((0.8, 1.2), (1.5, 2.5), (1.6, 5.5))) if q[0] is not None and q[0].y > top[1] + 0.05]
        if not over: lost.append((*top, 99 if h[0] is None else h[3])); continue
        d = np.array(over[0][0]) - top + [0, 0.015, 0]; moved.append(np.linalg.norm(d)); [raw.__setitem__(slice(at + int(i) * 12, at + int(i) * 12 + 12), (q + d).astype("<f4").tobytes()) for i, q in zip(every, whole)]; continue
    if h[3] < 0.012: continue
    for i, q in zip(up, p): raw[at + int(i) * 12:at + int(i) * 12 + 12] = np.array([q[0], h[0].y + 0.01, q[2]], "<f4").tobytes()
    done.append(h[3])
packed.write(path, bytes(raw)); print(path, len(strands), "strands,", len(done), "drawn out (up to %.2f m);" % max(done or [0]), len(moved), "moved to an edge (up to %.1f m);" % max(moved or [0]), len(lost), "with nothing over them that near"); [print("   %.1f %.2f %.1f  %.1f m" % q) for q in lost[:12]]
