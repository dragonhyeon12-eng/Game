"""The last things done to a place's meshes.
Two faces in exactly the same plane, one over the other, flicker as you walk past. This lifts the smaller of them two millimetres.
And each mesh gets two plainer versions of itself, for further off: the same points, fewer triangles (nothing's out by more than a pixel).
   python tools/bake/apart.py places/mall.real ...        (changes the files; place.py does it to everything it makes)"""
import json, os, struct, sys
from collections import defaultdict
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import packed
LIFT = 0.002


def overlap(a, b):
    """Do two triangles in a plane cover some of the same ground? (4 mm of it at least)"""
    for P, Q in ((a, b), (b, a)):
        for k in range(3):
            e = P[(k + 1) % 3] - P[k]; m = np.array([-e[1], e[0]]); l = np.hypot(*m)
            if l < 1e-9: return False
            p, q = P @ m / l, Q @ m / l
            if min(p.max(), q.max()) - max(p.min(), q.min()) < 0.004: return False
    return True


def levels(P, F, patch):
    """P: points, F: triangles, patch: which patch each triangle's of. -> how many times each patch wants lifting, and which way it faces"""
    T = P[F].astype(float); n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); a = np.linalg.norm(n, axis=1) / 2; many = patch.max() + 1; area = np.bincount(patch, a, many); ok = np.nonzero(a > 2e-4)[0]; n = n / np.maximum(2 * a, 1e-12)[:, None]
    flat = np.ones(many, bool); first = np.zeros((many, 3)); first[patch[::-1]] = n[::-1]; np.logical_and.at(flat, patch, (n * first[patch]).sum(1) > 0.9999); ok = ok[flat[patch[ok]]]
    planes = defaultdict(list); d = (n * T[:, 0]).sum(1)
    for i in ok: planes[tuple(np.round(n[i] * 60).astype(int)) + (int(round(d[i] * 700)),)].append(i)
    over = defaultdict(set)
    for v in planes.values():
        if len({patch[i] for i in v}) < 2: continue
        v = np.array(v); m = n[v[0]]; u = np.cross(m, [0, 1, 0] if abs(m[1]) < 0.9 else [1, 0, 0]); u /= np.linalg.norm(u); w = np.cross(m, u); q = np.stack([T[v] @ u, T[v] @ w], -1); lo, hi = q.min(1), q.max(1); o = np.argsort(lo[:, 0]); reach = lo[o, 0]
        for k, i in enumerate(o):
            for j in o[k + 1:np.searchsorted(reach, hi[i, 0] - 0.004)]:
                A, B = patch[v[i]], patch[v[j]]
                if A == B or B in over[A] or lo[j, 1] > hi[i, 1] - 0.004 or lo[i, 1] > hi[j, 1] - 0.004 or not overlap(q[i], q[j]): continue
                over[A].add(B); over[B].add(A)
    up = np.zeros(many, int)
    for p in sorted(over, key=lambda p: (-round(area[p], 4), p)):
        below = [up[q] for q in over[p] if (-round(area[q], 4), q) < (-round(area[p], 4), p)]; up[p] = min(4, 1 + max(below)) if below else 0
    return up, first


def before(things, skip=()):
    """The same, before there's any light: two faces in one plane would each find the other in its way, and both come out black."""
    done = 0
    for t in things:
        l = [p for p in t.patches if p.kind not in skip and len(p.F)]
        if len(l) < 2: continue
        off = np.cumsum([0] + [len(p.P) for p in l]); up, way = levels(np.concatenate([p.P for p in l]), np.concatenate([p.F + o for p, o in zip(l, off)]), np.concatenate([np.full(len(p.F), i) for i, p in enumerate(l)]))
        for p, u, w in zip(l, up, way):
            if u: p.P = p.P + w * (u * LIFT); done += 1
    return done


def patches(F, points):
    """Triangles that share corners are one patch."""
    root = np.arange(points)
    for _ in range(64):
        low = np.minimum.reduce([root[F[:, 0]], root[F[:, 1]], root[F[:, 2]]]); new = root.copy(); [np.minimum.at(new, F[:, k], low) for k in range(3)]
        if (new == root).all(): break
        root = new
    return root


def plainer(P, F, least=300):
    """-> [[how far off it can be, triangles], ...]"""
    import meshoptimizer as mo
    out, last = [], F.size
    if F.size < least: return out
    P = np.ascontiguousarray(P, np.float32)
    for wrong in (0.007, 0.028):
        to = np.zeros(F.size, np.uint32); n = mo.simplify(to, F.astype(np.uint32).ravel(), P, target_index_count=0, target_error=wrong, options=mo.SIMPLIFY_ERROR_ABSOLUTE)
        if n and n < last * 0.85: out.append([wrong * 2.0, to[:n].astype(np.int32)]); last = n
    return out


def mend(path):
    all_ = packed.read(path); h = struct.unpack("<I", all_[:4])[0]; list_ = json.loads(all_[4:4 + h].decode()); at = 4 + h; at += (4 - at % 4) % 4; by = defaultdict(list); parts = []
    for m in list_:
        if "boxes" in m: parts.append(None); continue
        n, t = m["points"], m["corners"]; P = np.frombuffer(all_, np.float32, n * 3, at).reshape(-1, 3).copy(); rest = all_[at + n * 12:at + n * 56]; at += n * 56; F = np.frombuffer(all_, np.int32, t, at).reshape(-1, 3).copy(); at += t * 4 + 4 * sum(q[1] for q in m.pop("less", [])); parts.append([P, rest, F])
        if not m.get("leaves") and not m.get("glass"): by[m["name"]].append(parts[-1])
    done = 0
    for name, l in by.items():
        P = np.concatenate([q[0] for q in l]); off = np.cumsum([0] + [len(q[0]) for q in l]); F = np.concatenate([q[2] + o for q, o in zip(l, off)]); which = np.unique(patches(F, len(P)), return_inverse=True)[1].ravel()
        T = P[F].astype(float); g = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); g /= np.maximum(np.linalg.norm(g, axis=1), 1e-12)[:, None]; key = np.concatenate([which[F[:, 0]][:, None], np.round(g * 60).astype(int), np.round((g * T[:, 0]).sum(1) * 200).astype(int)[:, None]], 1); face = np.unique(key, axis=0, return_inverse=True)[1].ravel()
        up, way = levels(P, F, face); done += int((up > 0).sum()); lift = np.zeros(len(P)); to = np.zeros((len(P), 3))
        for k in range(3): v = F[:, k]; more = up[face] > lift[v]; lift[v[more]] = up[face][more]; to[v[more]] = way[face][more]
        P += (to * (lift * LIFT)[:, None]).astype(np.float32)
        for q, o in zip(l, off): q[0] = P[o:o + len(q[0])]
    body = []; count = [0, 0]
    for m, q in zip(list_, parts):
        if q is None: continue
        body += [q[0].astype("<f4").tobytes(), q[1], q[2].astype("<i4").tobytes()]; less = plainer(q[0], q[2]) if not m.get("leaves") and not m.get("glass") else []
        if less: m["less"] = [[w, int(f.size)] for w, f in less]; body += [f.astype("<i4").tobytes() for _, f in less]
        count[0] += q[2].size // 3; count[1] += (less[-1][1].size if less else q[2].size) // 3
    head = json.dumps(list_).encode(); new = struct.pack("<I", len(head)) + head; new += b"\0" * (-len(new) % 4) + b"".join(body); packed.write(path, new); print("%s: %d triangles, %d from far off, %d KB" % (path.split("/")[-1], *count, len(zlib.compress(new, 9)) // 1024))
    return done


if __name__ == "__main__":
    for p in sys.argv[1:]: print(p, "%d lifted" % mend(p), flush=True)
