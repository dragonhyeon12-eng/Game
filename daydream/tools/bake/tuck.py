"""Hanging strands begin somewhere. Each one (a card with the "hang" picture on it) whose top is in the air goes to the nearest thing it could be growing from.
   python tools/bake/tuck.py places/mall.real ..."""
import sys, numpy as np
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import packed

for path in [a for a in sys.argv[1:] if a != "-v"]:
    raw = bytearray(packed.read(path)); list_, at = packed.split(bytes(raw)); V = []; T = []; cards = []; n = 0
    for m in list_:
        if "boxes" in m: continue
        c = packed.counts(m); k = m["points"]; P = np.frombuffer(raw, "<f4", k * 3, at).reshape(-1, 3)
        if m.get("leaves"):
            U = np.frombuffer(raw, "<f4", k * 2, at + sum(c[:3])).reshape(-1, 2)
            if k % 4 == 0: q = U.reshape(-1, 4, 2); mid = q.mean(1); hit = (np.abs(mid - [0.375, 0.75]) < [0.06, 0.13]).all(1) & (np.ptp(q[:, :, 0], axis=1) > 0.2); cards += [(at, int(i), P[i * 4:i * 4 + 4].copy()) for i in np.flatnonzero(hit)]
        elif not m.get("part") and not m.get("glass"): I = np.frombuffer(raw, "<u4", m["corners"], at + sum(c[:5])).reshape(-1, 3); V.append(P); T.append(I + n); n += k
        at += sum(c)
    if not cards: print(path, "no strands"); continue
    V = np.concatenate(V); T = np.concatenate(T); tree = BVHTree.FromPolygons(V.tolist(), T.tolist(), all_triangles=True); far = 0; moved = []
    for at, i, p in cards:
        o = np.argsort(-p[:, 1])[:2]; top = p[o].mean(0); h = tree.find_nearest(Vector(top), 1.2)
        if h[0] is None: far += 1; print("   nothing near", np.round(top, 1)) if "-v" in sys.argv else 0; continue
        if h[3] < 0.012: continue
        d = np.array(h[0]) - top; d = d + np.array([0, 0.015, 0]) if h[1].y < -0.5 else d; raw[at + i * 48:at + i * 48 + 48] = (p + d).astype("<f4").tobytes(); moved.append(np.linalg.norm(d))
    packed.write(path, bytes(raw)); print(path, len(cards), "strands,", len(moved), "put back (up to %.2f m)," % max(moved or [0]), far, "with nothing near")
