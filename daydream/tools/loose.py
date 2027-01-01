# What touches nothing: loose.py <file.tri> ... (written by tools/loose.gd). Pieces that come within a centimetre or so of each other belong together;
# whatever doesn't hang together with the ground, in the end, is in mid-air. (BOX=x0,x1,z0,z1: only that bit of a big place)
import sys, os, json, numpy as np
import bpy                                                                     # (only for mathutils)
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
NEAR, FAR = 0.018, 0.09

def load(p):
    b = open(p, "rb").read(); at = 0; T = []; O = []
    while at < len(b):
        k, n = np.frombuffer(b, "<u4", 2, at); at += 8; f = np.frombuffer(b, "<f4", int(n) * 3, at).reshape(-1, 3, 3); at += int(n) * 12; T.append(f); O.append(np.full(len(f), k))
    return np.concatenate(T).astype(np.float64), np.concatenate(O)
def tree_of(T): return BVHTree.FromPolygons(T.reshape(-1, 3).tolist(), np.arange(len(T) * 3).reshape(-1, 3).tolist(), all_triangles=True, epsilon=0.0)
# three little triangles round a point, one across each way
c, s = np.cos(np.radians([90, 210, 330])), np.sin(np.radians([90, 210, 330])); o = np.zeros(3); W = np.array([np.stack(x, 1) for x in ((c, s, o), (o, c, s), (s, o, c))]); R = np.linalg.qr(np.array([[.9, .3, .1], [-.2, .9, .35], [.1, -.3, .95]]))[0]; W = W @ R
def joined(n, a, b): d = a != b; return connected_components(coo_matrix((np.ones(d.sum()), (a[d], b[d])), (n, n)), False)[1]

for p in sys.argv[1:]:
    T, O = load(p); N = json.load(open(p[:-4] + ".names"))["names"]; ok = np.linalg.norm(np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]), axis=1) > 1e-9; T = T[ok]; O = O[ok]
    box = [float(x) for x in os.environ["BOX"].split(",")] if os.environ.get("BOX") else None
    if box: a_, b_ = T.min(1), T.max(1); ok = (b_[:, 0] > box[0]) & (a_[:, 0] < box[1]) & (b_[:, 2] > box[2]) & (a_[:, 2] < box[3]); T = T[ok]; O = O[ok]; del a_, b_
    q = np.round(T.reshape(-1, 3) / 0.0015).astype(np.int64); q -= q.min(0); q = (q[:, 0] << 42) | (q[:, 1] << 21) | q[:, 2]; _, first, V = np.unique(q, return_index=True, return_inverse=True); P = T.reshape(-1, 3)[first]; V = V.reshape(-1, 3); nv = len(P)
    _, lab = connected_components(coo_matrix((np.ones(len(V) * 2), (np.r_[V[:, 0], V[:, 0]], np.r_[V[:, 1], V[:, 2]])), (nv, nv)), False); piece = lab[V[:, 0]]; m = lab.max() + 1
    lo = np.full((m, 3), 1e9); hi = -lo; np.minimum.at(lo, piece, T.min(1)); np.maximum.at(hi, piece, T.max(1)); size = np.bincount(piece, minlength=m); tree = tree_of(T); own = np.zeros(m, np.int64); own[piece] = O
    g = np.arange(m)
    def more(pts, by, r):
        A = []; B = []
        for i in range(0, len(pts), 200000):
            w = (pts[i:i + 200000, None, None, :] + W[None] * r).reshape(-1, 3, 3); ov = np.array(tree_of(w).overlap(tree), dtype=np.int64).reshape(-1, 2); A.append(by[i:i + 200000][ov[:, 0] // 3]); B.append(piece[ov[:, 1]])
        return np.concatenate(A), np.concatenate(B)
    a1, b1 = more(P, lab, NEAR); g = joined(m, a1, b1); gs = np.bincount(g, weights=size); main = gs.argmax()
    # (what's left: edges that cross with no corner near)
    left = np.flatnonzero(g[piece] != main)
    if len(left): ov = np.array(tree_of(T[left]).overlap(tree), dtype=np.int64).reshape(-1, 2); a1 = np.r_[a1, piece[left[ov[:, 0]]]]; b1 = np.r_[b1, piece[ov[:, 1]]]; g = joined(m, a1, b1); gs = np.bincount(g, weights=size); main = gs.argmax()
    loose = g[lab] != main; near = set()
    if loose.any(): a2, b2 = more(P[loose], lab[loose], FAR); near = set(g[a2[g[a2] != g[b2]]].tolist())
    G = {}
    for i in np.flatnonzero(g != main): G.setdefault(g[i], []).append(i)
    out = []
    for k, l in G.items():
        l = np.array(l); a_, b_ = lo[l].min(0), hi[l].max(0); s_ = b_ - a_
        if s_.max() < 0.04: continue
        mid = (a_ + b_) / 2
        if box and not (box[0] + 1 < a_[0] and b_[0] < box[1] - 1 and box[2] + 1 < a_[2] and b_[2] < box[3] - 1): continue
        mine = set(l.tolist()); best = 1e9
        for x, z in [(mid[0], mid[2]), (a_[0] * .8 + b_[0] * .2, a_[2] * .8 + b_[2] * .2), (a_[0] * .2 + b_[0] * .8, a_[2] * .2 + b_[2] * .8)]:
            h = tree.ray_cast(Vector((x, a_[1] + .004, z)), Vector((0, -1, 0)), 60.0); t = 0
            while h[0] is not None and piece[h[2]] in mine and t < 20: h = tree.ray_cast(h[0] + Vector((0, -0.002, 0)), Vector((0, -1, 0)), 60.0); t += 1
            if h[0] is not None: best = min(best, a_[1] - h[0].y)
        out.append((s_.max(), k in near, best, mid, s_, N[own[l[np.argmax(size[l])]]], int(gs[k])))
    out.sort(key=lambda e: (e[1], -e[0])); print("== %s: %d triangles, %d pieces, %d things in the air" % (p.split("/")[-1][:-4], len(T), m, len(out)))
    for e in out[:400]: print("  %-9s under %-6s at %7.2f %6.2f %7.2f  size %.2f %.2f %.2f  %6d tri  %s" % ("near" if e[1] else "FAR", "%.3f" % e[2] if e[2] < 1e8 else "-", *e[3], *e[4], e[6], e[5]))
