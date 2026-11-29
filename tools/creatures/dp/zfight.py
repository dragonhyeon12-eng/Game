"""Z-fighting inside a model, fixed as it's exported (see unfight)."""
import math

import bmesh


# ------------------------------------------------------------------ z-fighting
# Two faces on one plane, facing the same way, overlapping, in different materials: the renderer can't tell which
# is in front and the overlap shimmers in stripes (a plinth flush with its cabinet, glass flush with its frame, a
# sign's plate flush with its border). Every model is checked as it's exported: the smaller piece of each such
# pair stands off its neighbour - out along the face if only one side touches, grown a little if both opposite
# sides do (a plinth flush on both ends) - by 1.5 mm, more on big things (they're seen from further away).
# Faces resting on the ground under the model don't count: nobody sees them.

def _clip(poly, a, b):
    out_ = []
    side = lambda p: (b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0])
    for i in range(len(poly)):
        p, q = poly[i], poly[(i + 1) % len(poly)]
        sp, sq = side(p), side(q)
        if sp >= 0:
            out_.append(p)
        if (sp >= 0) != (sq >= 0):
            t = sp / (sp - sq)
            out_.append((p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t))
    return out_


def _area2(poly):
    return 0.5 * sum(poly[i][0] * poly[(i + 1) % len(poly)][1] - poly[(i + 1) % len(poly)][0] * poly[i][1] for i in range(len(poly)))


def _overlap(p, q):
    r = p if _area2(p) >= 0 else p[::-1]
    q = q if _area2(q) >= 0 else q[::-1]
    for i in range(len(q)):
        r = _clip(r, q[i], q[(i + 1) % len(q)])
        if len(r) < 3:
            return 0.0
    return abs(_area2(r))


def unfight(me, tol=0.0008, min_area=2e-5):
    """Stand flush pieces off each other (see above). Returns how many pieces moved."""
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.faces.ensure_lookup_table()
    island = {}
    n_isl = 0
    for f in bm.faces:
        if f.index in island:
            continue
        island[f.index] = n_isl
        stack = [f]
        while stack:
            g = stack.pop()
            for e in g.edges:
                for h in e.link_faces:
                    if h.index not in island:
                        island[h.index] = n_isl
                        stack.append(h)
        n_isl += 1
    lo = [[1e9] * 3 for _ in range(n_isl)]
    hi = [[-1e9] * 3 for _ in range(n_isl)]
    verts = [set() for _ in range(n_isl)]
    for f in bm.faces:
        k = island[f.index]
        for v in f.verts:
            verts[k].add(v)
            for i in range(3):
                lo[k][i] = min(lo[k][i], v.co[i])
                hi[k][i] = max(hi[k][i], v.co[i])
    if n_isl < 2:
        bm.free()
        return 0
    ground = min(l[2] for l in lo)
    diag = [math.dist(lo[k], hi[k]) for k in range(n_isl)]
    planes = {}
    for f in bm.faces:
        n = f.normal
        ax = max(range(3), key=lambda i: abs(n[i]))
        if abs(n[ax]) < 0.9995 or f.calc_area() < 1e-7:
            continue
        sg = 1 if n[ax] > 0 else -1
        c = sum(v.co[ax] for v in f.verts) / len(f.verts)
        if ax == 2 and sg < 0 and c < ground + 0.002:
            continue                       # on the ground
        u, w = (ax + 1) % 3, (ax + 2) % 3
        planes.setdefault((ax, sg, round(c / tol)), []).append((island[f.index], f.material_index, c, [(v.co[u], v.co[w]) for v in f.verts]))
    push = {}                              # island -> {(axis, sign): offset}
    for (ax, sg, k), lst in planes.items():
        near = lst + planes.get((ax, sg, k + 1), [])
        for i in range(len(lst)):
            for j in range(i + 1, len(near)):
                a, b = lst[i], near[j]
                if a[0] == b[0] or a[1] == b[1] or abs(a[2] - b[2]) > tol:
                    continue
                if _overlap(a[3], b[3]) < min_area:
                    continue
                small, big = (a[0], b[0]) if (diag[a[0]], a[0]) < (diag[b[0]], b[0]) else (b[0], a[0])
                off = min(max(0.0015, 0.0015 * diag[big]), 0.012)
                d = push.setdefault(small, {})
                d[(ax, sg)] = max(d.get((ax, sg), 0.0), off)
    for k, d in push.items():
        for ax in range(3):
            p, m = d.get((ax, 1), 0.0), d.get((ax, -1), 0.0)
            size = hi[k][ax] - lo[k][ax]
            if p and m and size > 1e-4:     # flush on both sides: grow it a little that way
                mid = (hi[k][ax] + lo[k][ax]) * 0.5
                f = 1.0 + 2.0 * max(p, m) / size
                for v in verts[k]:
                    v.co[ax] = mid + (v.co[ax] - mid) * f
            elif p or m:
                t = p if p else -m
                for v in verts[k]:
                    v.co[ax] += t
    bm.to_mesh(me)
    bm.free()
    return len(push)
