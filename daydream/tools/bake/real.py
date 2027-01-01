"""Makes the real thing out of the plain shapes a place is built from (tools/out.gd writes them down): rounded edges, more detail, light.
    places/<place>.real        its meshes (scripts/real.gd reads them)
    places/<place>_light.png   how much light falls on every bit of it, and what colour: the square root of it over 4
    places/<place>_lean.png    red, green: how much more there'd be if that bit leant one way or the other; blue: how open it is
    places/<place>_pano<n>.png all round from the middle of a room, for shiny things to show
Everything is in the GAME's axes. tools/bake/place.py says what each place looks like."""
import json, math, os, struct, sys, time, zlib
import numpy as np
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..")); OUT = os.path.join(ROOT, "places")
PLAIN, TILE, SLAB, PLANK, BRICK, LEAF, GRASS, ROAD, SHINGLE, LIT, GLASS, METAL, TOWN, BOARD, CONCRETE, GRAVEL, MOSS, EARTH, CLOTH, MARBLE, BARK, BUMPS = range(22); SPRAY, PROBE = 23, 24          # (leaves, on see-through sheets: tools/bake/grow.py; and a speck in the middle of each, that finds out how light it is there)
LAID = {TILE, BUMPS, SLAB, PLANK, BRICK, SHINGLE, MARBLE, GRASS, ROAD, GRAVEL, TOWN}          # patterns that have to line up from one piece to the next
ROUND = {PLAIN: 0.008, TILE: 0.006, SLAB: 0.010, METAL: 0.006, BOARD: 0.006, CONCRETE: 0.016, CLOTH: 0.03, MARBLE: 0.008, BRICK: 0.006}


def rot(x=0.0, y=0.0, z=0.0):              # the same order as the game's: about y, then x, then z
    cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
    return np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]) @ np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]) @ np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])


def move(p=(0, 0, 0), r=np.eye(3)): m = np.eye(4); m[:3, :3] = r; m[:3, 3] = p; return m
def unit(v): v = np.asarray(v, float); return v / max(np.linalg.norm(v), 1e-9)
def hash3(p, k=0): v = math.sin(p[0] * 127.1 + p[1] * 311.7 + p[2] * 74.7 + k * 19.3) * 43758.5453; return v - math.floor(v)


class Patch:
    """A bit of surface that's laid flat in the light's picture. P, N: points, normals; U: the pattern's metres; S: where on the flat patch (0..1); F: triangles."""
    __slots__ = ("P", "N", "U", "S", "F", "w", "h", "col", "kind", "k", "rect", "thing", "face", "of")
    def __init__(s, P, N, U, S, F, w, h, col, kind, k=1.0):
        s.P = np.asarray(P, float).reshape(-1, 3); s.N = np.asarray(N, float).reshape(-1, 3); s.U = np.asarray(U, float).reshape(-1, 2); s.S = np.asarray(S, float).reshape(-1, 2); s.F = np.asarray(F, int).reshape(-1, 3)
        c = np.asarray(col, float); s.col = np.broadcast_to(c[..., :3], (len(s.P), 3)).copy(); s.w, s.h, s.kind, s.k, s.rect, s.thing, s.face, s.of = float(w), float(h), kind, k, None, None, False, None


class Thing:
    def __init__(s, name, at, own): s.name, s.at, s.own, s.patches, s.show, s.layer = name, [np.asarray(a, float) for a in at], own, [], 0, 0          # (layer: what's lit all by itself, as if nothing else were there)


def grid(P, N, U, w, h, col, kind, k=1.0, S=None, flip=False):
    """A sheet of points [rows][columns]."""
    P = np.asarray(P, float); r, c = P.shape[:2]; a, b = np.meshgrid(np.linspace(0, 1, c), np.linspace(0, 1, r)); S = np.stack([a, b], -1) if S is None else S; i = np.arange(r * c).reshape(r, c)
    A, B, C, D = i[:-1, :-1].ravel(), i[:-1, 1:].ravel(), i[1:, 1:].ravel(), i[1:, :-1].ravel(); F = np.concatenate([np.stack([A, B, C], 1), np.stack([A, C, D], 1)]); F = F[:, ::-1] if flip else F
    if N is None:
        du = np.gradient(P, axis=1) if c > 1 else 0; dv = np.gradient(P, axis=0); N = np.cross(du, dv); N = N / np.maximum(np.linalg.norm(N, axis=-1, keepdims=True), 1e-9) * (-1 if flip else 1)
    return Patch(P, N, U, S, F, w, h, np.asarray(col, float).reshape(r * c, -1) if np.ndim(col) == 3 else col, kind, k)


class Build:
    def __init__(s, name): s.tiny = 0.0; s.where = lambda c: ""; s.hollow = lambda b: False; s.models = []; s.name, s.things, s.now, s.here, s.boxes, s.solids, s.k, s.rng = name, [], None, np.eye(4), [], [], 1.0, np.random.default_rng(5)

    # -- reading what was written down
    def read(s, path, skip=None, paint=None):
        """skip(thing's name, shape) -> True to leave a shape out (it's made better by hand). paint(colour, what it's made of) -> another colour."""
        s.tape = json.load(open(path))
        for t in s.tape:
            s.thing(t["name"], [np.vstack([np.array(a).reshape(3, 4), [0, 0, 0, 1]]) for a in t["at"]], t["own"])
            for q in t["ops"]:
                if skip and skip(t["name"], q): continue
                if paint and q[0] != "model": q = [paint(x, q[i + 1]) if type(x) is list and len(x) >= 3 and i + 1 < len(q) and type(q[i + 1]) is int and i == {"box": 4, "quad": 6, "tri": 5, "post": 6, "lump": 4, "arch": 7}[q[0]] else x for i, x in enumerate(q)]
                s.here = np.vstack([np.array(q[1]).reshape(3, 4), [0, 0, 0, 1]])
                if q[0] == "model": _, _, c, name, turn, tint, tilt, big = q; s.put(name, c, turn, tilt, big, tint)
                elif q[0] == "box": _, _, c, z, col, kind, turn, faces, tilt = q; s.box(c, z, col, kind, turn, faces, tilt)
                elif q[0] == "quad": _, _, a, b, c, d, col, kind, u = q; s.quad(a, b, c, d, col, kind, u or None, part=8.0 if kind not in (TOWN, GRASS) else 1e9)
                elif q[0] == "tri": _, _, a, b, c, col, kind, u = q; s.tri(a, b, c, col, kind, u or None)
                elif q[0] == "post": _, _, a, b, r, r2, col, kind, n, caps = q; s.post(a, b, r, col, kind, r2, caps)
                elif q[0] == "lump": _, _, c, z, col, kind, rough, seed = q; s.lump(c, z, col, kind, rough, seed)
                elif q[0] == "arch": _, _, c, r, R, z0, z1, col, kind, f, t2 = q; s.arch(c, r, R, z0, z1, col, kind, f, t2)
            s.here = np.eye(4)
        s.now = max((t for t in s.things if not t.own), key=lambda t: len(t.patches)); return s

    def thing(s, name, at=None, own=False): t = Thing(name, at or [np.eye(4)], own); s.things.append(t); s.now = t; return t
    def put(s, name, p=(0, 0, 0), turn=0.0, tilt=(0, 0), big=1.0, tint=(1, 1, 1), flip=""):
        """A real model, off the shelf (tools/bake/shelf.py)."""
        s.models.append([name, s.here @ move(p, rot(tilt[0], turn, tilt[1]) @ np.diag(np.broadcast_to(big, 3) * [-1 if a in flip else 1 for a in "xyz"])), tuple(tint), s.now])
    def solid(s, a, b): s.solids.append([float(v) for v in np.minimum(a, b)] + [float(v) for v in np.maximum(a, b)])

    def add(s, p):
        M = s.here; p.P = p.P @ M[:3, :3].T + M[:3, 3]; p.N = p.N @ np.linalg.inv(M[:3, :3]); p.N /= np.maximum(np.linalg.norm(p.N, axis=1, keepdims=True), 1e-9); p.k *= s.k; p.thing = s.now; s.now.patches.append(p); return p

    # -- shapes
    def quad(s, a, b, c, d, col, kind=PLAIN, u=None, k=1.0, part=8.0):
        """Anticlockwise from outside. Long ones are laid out in parts."""
        a, b, c, d = (np.asarray(q, float) for q in (a, b, c, d)); n = unit(np.cross(b - a, c - a)); w = max(np.linalg.norm(b - a), np.linalg.norm(c - d)); h = max(np.linalg.norm(d - a), np.linalg.norm(c - b))
        if n @ n < 0.5: n = unit(np.cross(c - a, d - a))
        u = np.array(u, float) if u is not None else np.array([[0, 0], [w, 0], [w, h], [0, h]], float); nx, ny = max(1, math.ceil(w / part - 0.01)), max(1, math.ceil(h / part - 0.01)); at = lambda q, i, j: (q[0] * (1 - i) + q[1] * i) * (1 - j) + (q[3] * (1 - i) + q[2] * i) * j
        for i in range(nx):
            for j in range(ny):
                e = [(i / nx, j / ny), ((i + 1) / nx, j / ny), ((i + 1) / nx, (j + 1) / ny), (i / nx, (j + 1) / ny)]; P = [at((a, b, c, d), *q) for q in e]
                p = s.add(Patch(P, [n] * 4, [at(u, *q) for q in e], [[0, 0], [1, 0], [1, 1], [0, 1]], [[0, 1, 2], [0, 2, 3]], w / nx, h / ny, col, kind, k)); p.face = True
        return p

    def tri(s, a, b, c, col, kind=PLAIN, u=None, k=1.0):
        a, b, c = (np.asarray(q, float) for q in (a, b, c)); n = unit(np.cross(b - a, c - a)); x = unit(b - a); y = np.cross(n, x); q = np.array([[(p - a) @ x, (p - a) @ y] for p in (a, b, c)]); lo = q.min(0); size = np.maximum(q.max(0) - lo, 1e-3)
        return s.add(Patch([a, b, c], [n] * 3, u if u is not None else [[p[0], p[1]] if abs(n[2]) > 0.5 else [p[2], p[1]] for p in (a, b, c)], (q - lo) / size, [[0, 1, 2]], size[0], size[1], col, kind, k))

    def box(s, c, z, col, kind=PLAIN, turn=0.0, faces="xXyYzZ", tilt=(0, 0, 0), r=None, k=1.0):
        s.boxes.append([s.here @ move(c, rot(tilt[0], turn, tilt[2])), np.abs(np.asarray(z, float)) * 0.5, np.asarray(col, float), kind, faces, np.asarray(c, float) if turn == 0 and not any(tilt) else np.zeros(3), r, s.now, s.k * k]); return s.boxes[-1]

    def span(s, a, b, col, kind=PLAIN, faces="xXyYzZ", r=None): a, b = np.asarray(a, float), np.asarray(b, float); return s.box((a + b) / 2, abs(b - a), col, kind, 0.0, faces, r=r)

    def boxed(s):
        """All the boxes at once: which faces and edges are inside something else, then the ones that show, with their edges worn round."""
        B = s.boxes; s.boxes = []
        if not B: return
        n = len(B); inv = np.stack([np.linalg.inv(b[0]) for b in B]); half = np.stack([b[1] for b in B]); own = np.array([id(b[7]) if b[7].own else 0 for b in B]); hard = np.array([b[3] not in (GLASS, LEAF) and not s.hollow(b) for b in B]); lo = np.zeros((n, 3)); hi = np.zeros((n, 3))
        for i, b in enumerate(B): e = np.abs(b[0][:3, :3]) @ b[1]; lo[i] = b[0][:3, 3] - e; hi[i] = b[0][:3, 3] + e
        def inside(P, i, eps=0.0004):          # is each point in some other box?
            a, b = P.min(0) - 0.001, P.max(0) + 0.001; near = np.where((lo <= b).all(1) & (hi >= a).all(1) & (own == own[i]) & hard)[0]; near = near[near != i]
            if not len(near): return np.zeros(len(P), bool)
            q = np.einsum("nij,pj->npi", inv[near, :3, :3], P) + inv[near, None, :3, 3]; return (np.abs(q) < half[near, None] - eps).all(-1).any(0)
        FACES = {"Z": (2, 1, 0, 1), "z": (2, -1, 0, 1), "X": (0, 1, 2, 1), "x": (0, -1, 2, 1), "Y": (1, 1, 0, 2), "y": (1, -1, 0, 2)}; PAIR = {(a, s_): f for f, (a, s_, _, _) in FACES.items()}
        for i, (M, h, col, kind, faces, o, r, thing, dens) in enumerate(B):
            s.now = thing; was = s.here; s.here = M; big = h.max() * 2; small = h.min() * 2; W = lambda P: P @ M[:3, :3].T + M[:3, 3]; keep = {}
            for f in faces:                  # drop what can't be seen
                a, g, u, v = FACES[f]; t = np.linspace(-0.98, 0.98, max(3, min(9, int(h[u] * 3) + 3))); w = np.linspace(-0.98, 0.98, max(3, min(9, int(h[v] * 3) + 3))); Q = np.zeros((len(t) * len(w), 3)); Q[:, u] = np.repeat(t, len(w)) * h[u]; Q[:, v] = np.tile(w, len(t)) * h[v]; Q[:, a] = g * (h[a] + 0.0012)
                if not inside(W(Q), i, -0.0002).all(): keep[f] = True
            R = 0.0 if kind not in ROUND or small < 0.010 else min(ROUND[kind] if r is None else r, small * 0.30); edge = {}
            if R > 0:
                for f in keep:
                    a, g, u, v = FACES[f]
                    for (ax, other) in ((u, v), (v, u)):
                        for sg in (-1, 1):
                            f2 = PAIR[(ax, sg)]
                            if f2 not in keep: continue
                            t = np.linspace(-0.96, 0.96, 5); Q = np.zeros((5, 3)); Q[:, other] = t * h[other]; Q[:, a] = g * (h[a] - 0.002); Q[:, ax] = sg * (h[ax] + 0.002); Q2 = Q.copy(); Q2[:, a] = g * (h[a] + 0.002); Q2[:, ax] = sg * (h[ax] - 0.002); Q3 = Q.copy(); Q3[:, a] = g * (h[a] + 0.002)
                            if not (inside(W(np.concatenate([Q, Q2, Q3])), i)).any(): edge[(f, f2)] = True
                edge = {e: True for e in edge if (e[1], e[0]) in edge}
            along = None if kind in LAID else int(np.argmax(h)); jit = np.zeros(2) if kind in LAID else np.array([hash3(M[:3, 3], 1), hash3(M[:3, 3], 2)]) * 3.0
            def uv(P, u, v):
                q = np.stack([P[:, u] + o[u], P[:, v] + o[v]], -1)
                if along == v and h[v] > h[u] * 1.02: q = q[:, ::-1]
                return q + jit
            for f in keep:
                a, g, u, v = FACES[f]; eu = [R if (f, PAIR[(u, sg)]) in edge else 0.0 for sg in (-1, 1)]; ev = [R if (f, PAIR[(v, sg)]) in edge else 0.0 for sg in (-1, 1)]; u0, u1, v0, v1 = -h[u] + eu[0], h[u] - eu[1], -h[v] + ev[0], h[v] - ev[1]
                N = np.zeros(3); N[a] = g; cross = np.cross(np.eye(3)[u], np.eye(3)[v])[a] * g > 0; nx, ny = max(1, math.ceil((u1 - u0) / 8 - 0.01)), max(1, math.ceil((v1 - v0) / 8 - 0.01))
                for ii in range(nx):
                    for jj in range(ny):
                        a0, a1 = u0 + (u1 - u0) * ii / nx, u0 + (u1 - u0) * (ii + 1) / nx; b0, b1 = v0 + (v1 - v0) * jj / ny, v0 + (v1 - v0) * (jj + 1) / ny; P = np.zeros((4, 3)); P[:, a] = g * h[a]; P[:, u] = [a0, a1, a1, a0]; P[:, v] = [b0, b0, b1, b1]; S = [[0, 0], [1, 0], [1, 1], [0, 1]]; pts = [P]; nn = [np.tile(N, (4, 1))]; ss = [np.array(S, float)]; F = [[0, 1, 2], [0, 2, 3]]; k = 4; ends = {}
                        # its rounded edges go with it: half the bend each, so the light carries on round
                        for (ax, sg, here_, c0, c1, s0, s1) in ((u, -1, ii == 0, 3, 0, 0, 0), (u, 1, ii == nx - 1, 1, 2, 1, 1), (v, -1, jj == 0, 0, 1, 0, 0), (v, 1, jj == ny - 1, 2, 3, 1, 1)):
                            if not here_ or (f, PAIR[(ax, sg)]) not in edge: continue
                            m = np.zeros(3); m[ax] = sg; q = P[[c0, c1]].copy(); q[:, ax] = sg * (h[ax] - R * 0.293); q[:, a] = g * (h[a] - R * 0.293); pts.append(q); nn.append(np.tile(unit(N + m), (2, 1))); ss.append(np.array(S, float)[[c0, c1]]); F += [[c0, k, c1], [c1, k, k + 1]]; ends[(c0, 1)] = k; ends[(c1, 0)] = k + 1; k += 2
                        for c_ in range(4):              # (and the very corner)
                            if (c_, 0) in ends and (c_, 1) in ends: sg = np.sign(P[c_]); pts.append((sg * (h - R * 0.42))[None]); nn.append(unit(sg)[None]); ss.append(np.array(S, float)[[c_]]); F += [[c_, ends[(c_, 0)], k], [c_, k, ends[(c_, 1)]]]; k += 1
                        p = s.add(Patch(np.concatenate(pts), np.concatenate(nn), uv(np.concatenate(pts), u, v), np.concatenate(ss), F if cross else np.array(F)[:, ::-1], a1 - a0, b1 - b0, col, kind, dens)); p.face = True
            s.here = was

    def lathe(s, a, d, prof, col, kind=PLAIN, n=None, k=1.0, caps=True, turn=0.0):
        """Turned round the line from `a` along `d`: prof = [(how far along, how wide), ...], from its start. Sharp where a point is given twice."""
        a = np.asarray(a, float); d = unit(d); x = unit(np.cross(d, [1, 0, 0] if abs(d[0]) < 0.8 else [0, 1, 0])); y = np.cross(d, x); big = max(q[1] for q in prof); n = n or int(np.clip(8 + big * 46, 8, 40)); an = np.linspace(0, 2 * math.pi, n + 1) + turn; ring = np.cos(an)[:, None] * x + np.sin(an)[:, None] * y; run = [[prof[0]]]
        for q in prof[1:]:
            if q == run[-1][-1]: run.append([q])
            else: run[-1].append(q)
        for part in run:
            if len(part) < 2: continue
            t = np.array(part, float); P = a + t[:, None, :1] * d + t[:, None, 1:] * ring[None]; g = np.gradient(t, axis=0); nr = g[:, 0]; nd = -g[:, 1]; l = np.maximum(np.hypot(nr, nd), 1e-9); N = (nr / l)[:, None, None] * ring[None] + (nd / l)[:, None, None] * d; long = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(t, axis=0).T))]); U = np.stack(np.broadcast_arrays((an - turn)[None] * big, long[:, None] + t[0, 0]), -1)
            s.add(grid(P, N, U, 2 * math.pi * t[:, 1].mean() + 1e-3, long[-1], col, kind, k, flip=False))
        if caps:
            for (z, r), f in ((prof[0], -1), (prof[-1], 1)):
                if r < 0.003: continue
                P = np.concatenate([[a + d * z], a + d * z + ring[:-1] * r]); q = np.concatenate([[[0, 0]], np.stack([np.cos(an[:-1]), np.sin(an[:-1])], 1)]); F = [[0, i + 1, (i + 1) % n + 1] for i in range(n)]; s.add(Patch(P, [d * f] * len(P), q * r, q * 0.5 + 0.5, F if f > 0 else np.array(F)[:, ::-1], r * 2, r * 2, col, kind, k))

    def post(s, a, b, r, col, kind=PLAIN, r2=None, caps=True, n=None, k=1.0):
        a, b = np.asarray(a, float), np.asarray(b, float); l = np.linalg.norm(b - a); r2 = r if r2 is None else r2; e = min(0.008, r * 0.3, l * 0.3) if caps and kind not in (LIT, BARK) else 0
        prof = [(0, max(r - e, 0)), (e, r), (l - e, r2), (l, max(r2 - e, 0))] if e > 0.001 else [(0, r), (l, r2)]; s.lathe(a, b - a, prof, col, kind, n, k, caps)

    def tube(s, pts, r, col, kind=METAL, n=8, bend=0.0, k=1.0, caps=True, across=None):
        """A pipe or a cable along points; bend: how round its corners are. r: a number, or one for each point."""
        pts = [np.asarray(p, float) for p in pts]
        if bend > 0:
            new = [pts[0]]
            for a, b, c in zip(pts, pts[1:], pts[2:]):
                d1 = unit(a - b) * min(bend, np.linalg.norm(a - b) * 0.49); d2 = unit(c - b) * min(bend, np.linalg.norm(c - b) * 0.49)
                for t in np.linspace(0, 1, 6): new.append((b + d1) * (1 - t) ** 2 + 2 * b * t * (1 - t) + (b + d2) * t ** 2)
            pts = new + [pts[-1]]
        P = np.array(pts); T = np.gradient(P, axis=0); T /= np.maximum(np.linalg.norm(T, axis=1, keepdims=True), 1e-9); x = unit(np.cross(T[0], [0, 1, 0] if abs(T[0][1]) < 0.9 else [1, 0, 0])); an = np.linspace(0, 2 * math.pi, n + 1); R = np.asarray(r, float); R = np.interp(np.linspace(0, 1, len(P)), np.linspace(0, 1, len(R)), R) if R.ndim and len(R) != len(P) else np.broadcast_to(R, (len(P),)); rows = []; nn = []
        for i in range(len(P)): x = unit(x - T[i] * (x @ T[i])); y = np.cross(T[i], x); q = np.cos(an)[:, None] * x + np.sin(an)[:, None] * y; nn.append(q); rows.append(P[i] + q * R[i])
        long = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]); step = max(2, int(math.ceil(len(P) / max(1, math.ceil(long[-1] / 8)))) + 1); i = 0
        while i < len(P) - 1:                 # (in lengths of 8 m or so)
            j = min(len(P), i + step); U = np.stack(np.broadcast_arrays(long[i:j, None], an[None] * R.mean()), -1); s.add(grid(np.array(rows[i:j]), np.array(nn[i:j]), U, 2 * math.pi * R.mean(), long[j - 1] - long[i], col, kind, k)); i = j - 1
        if caps:
            for i, f in ((0, -1), (len(P) - 1, 1)):
                if R[i] > 0.004: q = np.stack([np.cos(an[:-1]), np.sin(an[:-1])], 1); F = np.array([[0, a + 1, (a + 1) % n + 1] for a in range(n)]); s.add(Patch(np.concatenate([[P[i]], rows[i][:-1]]), [T[i] * f] * (n + 1), np.concatenate([[[0, 0]], q * R[i]]), np.concatenate([[[0.5, 0.5]], q * 0.5 + 0.5]), F if f > 0 else F[:, ::-1], R[i] * 2, R[i] * 2, col, kind, k))

    def lump(s, c, z, col, kind=LEAF, rough=0.0, seed=1, n=(10, 16), k=1.0):
        A, B = np.meshgrid(np.linspace(0, math.pi, n[0] + 1), np.linspace(0, 2 * math.pi, n[1] + 1), indexing="ij"); w = 1 + rough * (np.sin(B * 3 + seed * 1.7 + A * 2) * 0.5 + np.sin(A * 5 + B * 2 + seed) * 0.5) * np.sin(A); D = np.stack([np.sin(A) * np.cos(B), np.cos(A), np.sin(A) * np.sin(B)], -1); z = np.asarray(z, float); P = np.asarray(c, float) + D * w[..., None] * z; N = D / z; N /= np.linalg.norm(N, axis=-1, keepdims=True); U = np.stack([B * (z[0] + z[2]) * 0.5, -A * z[1]], -1)
        return s.add(grid(P, N, U, math.pi * (z[0] + z[2]), math.pi * z[1], col, kind, k))

    def arch(s, c, r, R, z0, z1, col, kind=PLAIN, f=0.0, t=math.pi, k=1.0):
        """The game's own arch: from r out to R, along z."""
        c = np.asarray(c, float); n = max(8, int(abs(t - f) * (6 + r * 2.2))); an = np.linspace(f, t, n + 1); d = np.stack([np.cos(an), np.sin(an), 0 * an], -1); z = np.array([0, 0, 1.0]); m = max(1, math.ceil((z1 - z0) / 8 - 0.01))
        for j in range(m):
            a, b = z0 + (z1 - z0) * j / m, z0 + (z1 - z0) * (j + 1) / m; s.add(grid([c + d * r + z * a, c + d * r + z * b], [-d, -d], np.stack([np.stack([an * r, 0 * an + a], -1), np.stack([an * r, 0 * an + b], -1)]), r * abs(t - f), b - a, col, kind, k, flip=True))
            if R > r: s.add(grid([c + d * R + z * a, c + d * R + z * b], [d, d], np.stack([np.stack([an * R, 0 * an + a], -1), np.stack([an * R, 0 * an + b], -1)]), R * abs(t - f), b - a, col, kind, k, flip=False))
        if R > r:
            for zz, g in ((z1, 1), (z0, -1)): P = np.array([c + d * r + z * zz, c + d * R + z * zz]); s.add(grid(P, np.broadcast_to(z * g, P.shape), P[..., :2], r * abs(t - f), R - r, col, kind, k, flip=g > 0))


# ---------------------------------------------------------------- where each patch lies in the light's picture

def pack(patches, size, most):
    """Shelves, tallest first. -> texels to a metre. Each patch keeps two empty texels round it."""
    lit = [p for p in patches if p.kind not in (LIT, GLASS) and p.k > 0]
    def lay(d):
        items = []
        for i, p in enumerate(lit):
            w, h = (min(size - 4, 1 if q < 0.8 else int(math.ceil(q)) + 1) for q in (p.w * d * p.k, p.h * d * p.k)); t = h > w; items.append((min(w, h), max(w, h), t, i))
        items.sort(key=lambda q: (-q[0], -q[1])); x = y = row = 0; out = {}
        for h, w, t, i in items:
            if x + w + 2 > size: x = 0; y += row; row = 0
            if row == 0: row = h + 2
            if y + row > size: return None
            out[i] = (x + 1, y + 1, w, h, t); x += w + 2
        return out
    lo, hi = 0.2, most; best = lay(hi)
    if best is None:
        best = lay(lo); assert best is not None, "far too much for one picture"
        for _ in range(16):
            mid = math.sqrt(lo * hi); q = lay(mid)
            if q is None: hi = mid
            else: lo, best = mid, q
        d = lo
    else: d = hi
    for i, r in best.items(): lit[i].rect = r
    return d


def seen(b, eyes, most=1.0, near=3.5, least=0.22, hidden=0.10, tries=0):
    """More of the picture for what you can get close to, hardly any for what can't be seen (it's still there: no holes)."""
    import bpy; from mathutils.bvhtree import BVHTree
    from mathutils import Vector
    V, F, n, alone = [], [], 0, all(t.own for t in b.things)
    for t in b.things:
        if t.own and not alone: continue
        for p in t.patches:
            if p.kind in (GLASS, SPRAY, PROBE): continue
            V.append(p.P @ t.at[t.show][:3, :3].T + t.at[t.show][:3, 3]); F.append(p.F + n); n += len(p.P)
    tree = BVHTree.FromPolygons(np.concatenate(V).tolist(), np.concatenate(F).tolist()); E = np.asarray(eyes, float); rng = np.random.default_rng(2); lost = 0
    for t in b.things:
        a = t.at[t.show]
        for p in t.patches:
            if p.kind in (LIT, GLASS, SPRAY, PROBE): continue
            P = p.P @ a[:3, :3].T + a[:3, 3]; N = p.N @ a[:3, :3].T; d = np.linalg.norm(E - P.mean(0), axis=1); o = np.argsort(d); best = None; tri = p.F[rng.integers(0, len(p.F), 7)]; w = rng.dirichlet([0.8] * 3, 7); q = np.einsum("nij,ni->nj", P[tri], w) + np.einsum("nij,ni->nj", N[tri], w) * 0.004; nn = np.einsum("nij,ni->nj", N[tri], w)
            for i in np.concatenate([o[:14], o[14::max(1, len(o) // 18)]]):
                v = E[i] - q; l = np.linalg.norm(v, axis=1)
                for j in range(7):
                    if v[j] @ nn[j] <= 0 or (best and l[j] >= best): continue
                    if (t.own and not alone) or tree.ray_cast(Vector(q[j]), Vector(v[j] / l[j]), l[j])[0] is None: best = l[j]
                if best and best < near: break
            if best is None and tries:         # (a bit of it, perhaps? Only a slit of some things shows)
                tri = p.F[rng.integers(0, len(p.F), tries)]; w = rng.dirichlet([0.8] * 3, tries); q = np.einsum("nij,ni->nj", P[tri], w) + np.einsum("nij,ni->nj", N[tri], w) * 0.004; nn = np.einsum("nij,ni->nj", N[tri], w)
                for i in o[:10]:
                    v = E[i] - q; l = np.linalg.norm(v, axis=1); s_ = next((j for j in range(tries) if v[j] @ nn[j] > 0 and tree.ray_cast(Vector(q[j]), Vector(v[j] / l[j]), l[j])[0] is None), None)
                    if s_ is not None: best = max(l[s_], near); break
            if best is None: p.k *= hidden; lost += 1
            else: p.k *= min(most, max(least, near / best))
    print("%d patches can't be seen" % lost, flush=True)


def light_uv(p, size, over=0.0):
    """The patch's corners lie on the middles of its edge texels, so two that meet have the same light where they meet. (over: a little past them, for baking; something tiny has one texel to itself)"""
    if p.rect is None: return np.zeros((len(p.P), 2))
    x, y, w, h, t = p.rect; q = p.S[:, ::-1] if t else p.S; d = np.array([w, h], float); e = d - 1 + over
    if over: e = np.where(d == 1, 0.9, e)
    q = (q - 0.5) * e + (d - 1) * 0.5; return np.stack([(x + 0.5 + q[:, 0]) / size, (y + 0.5 + q[:, 1]) / size], -1)


def save(b, size):
    """What the game loads."""
    heads, body = [], []; cell = getattr(b, "cell", 24.0)          # (one mesh to each square this wide: only the near ones are drawn in full)
    for t in b.things:
        cells = {}
        for p in t.patches:
            if p.kind == PROBE: continue
            c = p.P.mean(0); big = np.linalg.norm(np.ptp(p.P, 0)); cells.setdefault(((0, 0) if t.own else (int(c[0] // cell), int(c[2] // cell))) + ({GLASS: "glass", SPRAY: "leaves"}.get(p.kind, "tiny" if big < b.tiny else "small" if big < b.tiny * 3.5 else ""), "" if t.own else b.where(c)), []).append(p)
        for at_, ps in cells.items():
            P, N, C, U, L, F, n = [], [], [], [], [], [], 0
            for p in ps:
                P.append(p.P); N.append(p.N); C.append(np.concatenate([p.col, np.full((len(p.P), 1), p.kind / 32)], 1)); U.append(p.U); L.append(light_uv(p, size) if p.of is None else np.repeat(np.array([light_uv(q, size).mean(0) for q in p.of]), len(p.P) // len(p.of), 0)); F.append(p.F[:, ::-1] + n); n += len(p.P)
            q = lambda a, k: (np.round(np.concatenate(a) * k) / k).astype("<f4"); arr = [q(P, 2048), q(N, 128), q(C, 256), q(U, 8192 if at_[2] == "leaves" else 512), q(L, size * 16), np.concatenate(F).astype("<i4")]; heads.append({"name": t.name, "points": n, "corners": int(arr[5].size), **({at_[2]: 1} if at_[2] else {}), **({"part": at_[3]} if at_[3] else {})}); body += [a.tobytes() for a in arr]
    if b.solids: heads.append({"name": "solids", "points": 0, "corners": 0, "boxes": b.solids})
    h = json.dumps(heads).encode(); raw = struct.pack("<I", len(h)) + h; raw += b"\0" * (-len(raw) % 4) + b"".join(body); import packed; path = "%s/%s.real" % (OUT, b.name); packed.write(path, raw); z = open(path, "rb").read()
    tris = sum(len(p.F) for t in b.things for p in t.patches); print("%s: %d meshes, %d triangles, %d KB" % (b.name, len(heads), tris, len(z) // 1024), flush=True)


# ---------------------------------------------------------------- light (Blender's Cycles)

class Light:
    """`apart`: passes for things that move, each {name: where it is while its light's worked out}: the rest doesn't know they're there. `ctx`: another Build
    that's in the way of the light, but isn't in the picture."""
    def __init__(s, b, size, samples=64, apart=(), ctx=None):
        import bpy; s.bpy, s.b, s.size = bpy, b, size; bpy.ops.wm.read_factory_settings(use_empty=True); s.scene = c = bpy.context.scene; c.render.engine = "CYCLES"; c.cycles.device = "CPU"; c.cycles.samples = samples; c.cycles.max_bounces = 7; c.cycles.diffuse_bounces = 5; c.cycles.glossy_bounces = 2; c.cycles.caustics_reflective = False; c.cycles.caustics_refractive = False; c.cycles.sample_clamp_indirect = 5.0; c.cycles.use_adaptive_sampling = False; c.cycles.transparent_max_bounces = 12; c.view_settings.view_transform = "Raw"; c.world = bpy.data.worlds.new("sky"); c.render.threads_mode = "AUTO"
        s.mats = {}; off = {n for q in apart for n in q}; layers = sorted({t.layer for t in b.things} - {0}); off = type("", (), {"__contains__": lambda _, t: t.layer > 0 or t.name in names})(); names = {n for q in apart for n in q}; every = [(t, p) for t in b.things for p in t.patches]; pick = lambda f, w=None: [((w or {}).get(t.name, t.at[t.show]), p) for t, p in every if f(t, p)]; s.main = s.mesh("main", pick(lambda t, p: p.kind not in (LIT, GLASS) and t not in off and p.rect), True); s.lamp = s.mesh("lamps", pick(lambda t, p: p.kind == LIT and t not in off), False); s.mesh("unlit", pick(lambda t, p: p.kind not in (LIT, GLASS) and t not in off and not p.rect), False); s.parts = [(s.main, [])]; s.extra = []          # (the first is what stays put, even if nothing does: the models go by the same order)
        for i, q in enumerate(apart): s.parts.append((s.mesh("apart%d" % i, pick(lambda t, p: p.kind not in (LIT, GLASS) and t.name in q, q), True), [s.mesh("apart%d_lamps" % i, pick(lambda t, p: p.kind == LIT and t.name in q, q), False)]))
        for i in layers: s.parts.append((s.mesh("layer%d" % i, pick(lambda t, p: p.kind not in (LIT, GLASS) and t.layer == i and p.rect), True), [s.mesh("layer%d_lamps" % i, pick(lambda t, p: p.kind == LIT and t.layer == i), False), s.mesh("layer%d_unlit" % i, pick(lambda t, p: p.kind not in (LIT, GLASS) and t.layer == i and not p.rect), False)]))
        # models: in the way like everything else; and a speck by each of their points, to find out how light it is there
        import stand; s.standing = [stand.pick(b.models, lambda t: t not in off)] + [stand.pick(b.models, lambda t, q=q: t.name in q) for q in apart] + [stand.pick(b.models, lambda t, i=i: t.layer == i) for i in layers]; spots = [None] + list(apart) + [None] * len(layers)
        for (_, l), items, w in zip(s.parts, s.standing, spots): l.append(stand.in_the_way(s, "models", items, w))
        s.specks = [stand.dots(s, "dots", items, w) for items, w in zip(s.standing, spots)]
        s.lamps = [o for o in [s.lamp] + [q for _, l in s.parts for q in l if q and not q.name.startswith("models")] if o]
        if ctx: every2 = [(t.at[i], p) for t in ctx.things for i in range(len(t.at)) for p in t.patches]; s.mesh("around", [(a, p) for a, p in every2 if p.kind not in (LIT, GLASS, PROBE)], False); o = s.mesh("around_lamps", [(a, p) for a, p in every2 if p.kind == LIT], False); s.lamps += [o] if o else []
        s.alone = [o for o, _ in s.parts[len(s.parts) - len(layers):]] if layers else []; s.rest = [o for o in bpy.data.objects if o.name.startswith(("unlit", "lamps"))]
        for t in b.things:                   # the others of what there's many of: in the light's way, but the light on the first is everybody's
            if len(t.at) > 1:
                o = s.mesh(t.name, [(np.eye(4), p) for p in t.patches if p.kind not in (LIT, GLASS, PROBE)], False)
                if o is None: continue
                for i, a in enumerate(t.at):
                    if i == t.show: continue
                    q = o.copy(); bpy.context.collection.objects.link(q); s.rest.append(q); q.matrix_world = s.world(a)
                bpy.data.objects.remove(o)
                o = stand.in_the_way(s, t.name, [q for q in b.models if q[3] is t], False)
                if o is None: continue
                for i, a in enumerate(t.at):
                    if i != t.show: q = o.copy(); bpy.context.collection.objects.link(q); s.rest.append(q); q.matrix_world = s.world(a)
                bpy.data.objects.remove(o)
        if ctx: stand.in_the_way(s, "around_models", [[n, t.at[t.show] @ m, c, t] for n, m, c, t in ctx.models], False)
        s.plain()

    @staticmethod
    def world(a):
        from mathutils import Matrix
        G = np.array([[1, 0, 0, 0], [0, 0, -1, 0], [0, 1, 0, 0], [0, 0, 0, 1.0]]); return Matrix((G @ a @ np.linalg.inv(G)).tolist())

    def mat(s, kind):
        if kind in s.mats: return s.mats[kind]
        bpy = s.bpy; m = bpy.data.materials.new("k%d" % kind); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); out = nt.nodes.new("ShaderNodeOutputMaterial"); c = nt.nodes.new("ShaderNodeVertexColor"); c.layer_name = "col"; n = nt.nodes
        if kind == LIT: e = n.new("ShaderNodeEmission"); nt.links.new(c.outputs[0], e.inputs[0]); at = n.new("ShaderNodeAttribute"); at.attribute_name = "glow"; nt.links.new(at.outputs["Fac"], e.inputs[1]); nt.links.new(e.outputs[0], out.inputs[0])
        elif kind == SPRAY:                  # leaves let some through, and there's sky between them
            d = n.new("ShaderNodeBsdfDiffuse"); t = n.new("ShaderNodeBsdfTranslucent"); d.inputs[0].default_value = (0.13, 0.19, 0.045, 1); t.inputs[0].default_value = (0.20, 0.26, 0.04, 1); x = n.new("ShaderNodeMixShader"); x.inputs[0].default_value = 0.4; nt.links.new(d.outputs[0], x.inputs[1]); nt.links.new(t.outputs[0], x.inputs[2]); i = n.new("ShaderNodeTexImage"); i.image = bpy.data.images.load(os.path.join(OUT, "leaves.png")); uv = n.new("ShaderNodeUVMap"); uv.uv_map = "m"; f = n.new("ShaderNodeVectorMath"); f.operation = "MULTIPLY_ADD"; f.inputs[1].default_value = (1, -1, 1); f.inputs[2].default_value = (0, 1, 0); nt.links.new(uv.outputs[0], f.inputs[0]); nt.links.new(f.outputs[0], i.inputs[0]); z = n.new("ShaderNodeBsdfTransparent"); y = n.new("ShaderNodeMixShader"); g = n.new("ShaderNodeMath"); g.operation = "GREATER_THAN"; g.inputs[1].default_value = 0.45; nt.links.new(i.outputs[1], g.inputs[0]); nt.links.new(g.outputs[0], y.inputs[0]); nt.links.new(z.outputs[0], y.inputs[1]); nt.links.new(x.outputs[0], y.inputs[2]); nt.links.new(y.outputs[0], out.inputs[0])
        else:
            b = n.new("ShaderNodeBsdfPrincipled"); b.inputs["Roughness"].default_value = {METAL: 0.35, TILE: 0.25, MARBLE: 0.15}.get(kind, 0.8); b.inputs["Metallic"].default_value = 0.0; b.inputs["Specular IOR Level"].default_value = 0.3; nt.links.new(c.outputs[0], b.inputs["Base Color"]); nm = n.new("ShaderNodeNormalMap"); nm.name = "LEAN"; nm.uv_map = "m"; nt.links.new(b.outputs[0], out.inputs[0])
        s.mats[kind] = m; return m

    def mesh(s, name, parts, uv):
        if not parts: return None
        bpy = s.bpy; V, F, C, U, L, K, G, n = [], [], [], [], [], [], [], 0
        for a, p in parts:
            q = p.P @ a[:3, :3].T + a[:3, 3]; V.append(np.stack([q[:, 0], -q[:, 2], q[:, 1]], 1)); f = p.F if np.linalg.det(a[:3, :3]) > 0 else p.F[:, ::-1]; F.append(f + n); n += len(q); lin = np.where(p.col <= 0.04045, p.col / 12.92, ((np.maximum(p.col, 0) + 0.055) / 1.055) ** 2.4); C.append(np.concatenate([lin, np.ones((len(q), 1))], 1)); U.append(p.U); L.append(light_uv(p, s.size, 0.04)); K.append(np.full(len(f), p.kind)); G.append(np.full(len(q), getattr(p, "k", 1.0)))
        V, F, C, U, L, K, G = (np.concatenate(q) for q in (V, F, C, U, L, K, G)); me = bpy.data.meshes.new(name); me.vertices.add(len(V)); me.vertices.foreach_set("co", V.astype(np.float32).ravel()); me.loops.add(F.size); me.loops.foreach_set("vertex_index", F.ravel().astype(np.int32)); me.polygons.add(len(F)); me.polygons.foreach_set("loop_start", np.arange(0, F.size, 3, dtype=np.int32)); kinds = sorted(set(K.tolist()))
        for k in kinds: me.materials.append(s.mat(k))
        me.polygons.foreach_set("material_index", np.array([kinds.index(k) for k in K], dtype=np.int32)); a = me.color_attributes.new("col", "FLOAT_COLOR", "POINT"); a.data.foreach_set("color", C.astype(np.float32).ravel())
        g = me.attributes.new("glow", "FLOAT", "POINT"); g.data.foreach_set("value", G.astype(np.float32))
        for nm, q in (("m", U), ("light", L)): l = me.uv_layers.new(name=nm); l.data.foreach_set("uv", q[F.ravel()].astype(np.float32).ravel())
        me.update(); me.validate(); o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o)
        if uv: me.uv_layers["light"].active = True; me.uv_layers["light"].active_render = True
        return o

    def above(s, rect, w, h, y=0.035, samples=96, holes=()):
        """The light on open ground, from above, before anything's grown on it: rect = x0, z0, x1, z1. holes: footprints that nobody sees (filled in from outside them)."""
        bpy = s.bpy; from scipy import ndimage as nd; x0, z0, x1, z1 = rect; me = bpy.data.meshes.new("above"); me.from_pydata([(x0, -z1, y), (x1, -z1, y), (x1, -z0, y), (x0, -z0, y)], [], [(0, 1, 2, 3)]); l = me.uv_layers.new(name="light"); [setattr(l.data[i], "uv", q) for i, q in enumerate(((0, 0), (1, 0), (1, 1), (0, 1)))]; o = bpy.data.objects.new("above", me); bpy.context.collection.objects.link(o); m = s.mat(PLAIN).copy(); me.materials.append(m); q = next(q for q in m.node_tree.nodes if q.type == "BSDF_PRINCIPLED").inputs["Base Color"]; [m.node_tree.links.remove(l) for l in list(q.links)]; q.default_value = (0.5, 0.5, 0.5, 1); o.visible_shadow = o.visible_diffuse = o.visible_glossy = o.visible_transmission = False
        img = bpy.data.images.new("a", w, h, float_buffer=True, alpha=False); img.colorspace_settings.name = "Non-Color"; n = m.node_tree.nodes.new("ShaderNodeTexImage"); n.image = img; m.node_tree.nodes.active = n; keep = s.scene.cycles.samples; s.scene.cycles.samples = samples; r = s.scene.render.bake; r.margin = 0; r.use_clear = True
        for q in bpy.context.selected_objects: q.select_set(False)
        o.select_set(True); bpy.context.view_layer.objects.active = o; bpy.ops.object.bake(type="DIFFUSE", pass_filter={"DIRECT", "INDIRECT"}, uv_layer="light"); a = np.empty(w * h * 4, np.float32); img.pixels.foreach_get(a); a = a.reshape(h, w, 4)[::-1, :, :3].copy(); bpy.data.images.remove(img); bpy.data.objects.remove(o); s.scene.cycles.samples = keep          # (its top row's at z0)
        bad = np.zeros((h, w), bool)
        for q in holes: bad[max(0, int((q[1] - z0) / (z1 - z0) * h)):int(math.ceil((q[3] - z0) / (z1 - z0) * h)), max(0, int((q[0] - x0) / (x1 - x0) * w)):int(math.ceil((q[2] - x0) / (x1 - x0) * w))] = True
        i = nd.distance_transform_edt(bad, return_distances=False, return_indices=True) if bad.any() else None; a = a[i[0], i[1]] if i is not None else a; return a

    def coats(s): return [m for m in s.mats.values() if "LEAN" in m.node_tree.nodes]

    def bake(s, samples=None, seed=0, only=None):
        """How much light falls on every texel of the picture: white paint's colour."""
        bpy = s.bpy; c = s.scene; sum_ = np.zeros((s.size, s.size, 3), np.float32); keep = c.cycles.samples; c.cycles.samples = samples or keep; c.cycles.seed = seed; b = c.render.bake; b.margin = 0; b.use_clear = True
        for k, (main, with_) in enumerate(s.parts):
            if main is None if only is None else k != only[0]: continue
            for o, l in s.parts:
                for q in [o] + l:
                    if q: q.hide_render = o is not main if o is not s.main or main in s.alone else False
            for q in s.rest: q.hide_render = main in s.alone
            if hasattr(s, "skies"): s.skies(main in s.alone)          # (what's lit by itself may have a sky of its own)
            img = bpy.data.images.new("b", s.size, s.size, float_buffer=True, alpha=False); img.colorspace_settings.name = "Non-Color"
            for m in s.coats(): n = m.node_tree.nodes.new("ShaderNodeTexImage"); n.image = img; n.name = "BAKE"; m.node_tree.nodes.active = n
            for o in bpy.context.selected_objects: o.select_set(False)
            (main if only is None else only[1]).select_set(True); bpy.context.view_layer.objects.active = main if only is None else only[1]; bpy.ops.object.bake(type="DIFFUSE", pass_filter={"DIRECT", "INDIRECT"}, uv_layer="light")
            a = np.empty(s.size * s.size * 4, np.float32); img.pixels.foreach_get(a)
            for m in s.coats(): m.node_tree.nodes.remove(m.node_tree.nodes["BAKE"])
            bpy.data.images.remove(img); sum_ += a.reshape(s.size, s.size, 4)[..., :3]          # (row 0 is v = 0)
        c.cycles.samples = keep; s.plain()
        if hasattr(s, "skies"): s.skies(False)
        return sum_

    def plain(s):
        """Everything there but what's on its own."""
        for o, l in s.parts:
            for q in [o] + l:
                if q: q.hide_render = o in s.alone
        for q in s.rest: q.hide_render = False

    def lean(s, t):
        """Everything's normal tipped: 0.5 of it along the pattern (t[0]) or up it (t[1]). None: as it is."""
        for m in s.coats():
            nt = m.node_tree; n = nt.nodes["LEAN"]; b = next(q for q in nt.nodes if q.type == "BSDF_PRINCIPLED")
            for l in list(b.inputs["Normal"].links): nt.links.remove(l)
            if t: v = unit([t[0] * 0.5, t[1] * 0.5, 0.866]); n.inputs["Color"].default_value = (v[0] * 0.5 + 0.5, v[1] * 0.5 + 0.5, v[2] * 0.5 + 0.5, 1); nt.links.new(n.outputs[0], b.inputs["Normal"])

    def buried(s, dots=False):
        """How much of what each texel sees is the back of something: it's inside a wall, or under a floor."""
        bpy = s.bpy; c = s.scene; w = c.world; c.world = None; lamps = [o for o in bpy.data.objects if o.type == "LIGHT" or o in s.lamps]; add = []
        dim = [n for m in s.mats.values() for n in m.node_tree.nodes if n.type == "EMISSION"]; was = [(n, n.inputs[1].links[0].from_socket) for n in dim if n.inputs[1].links]
        for n, _ in was: n.id_data.links.remove(n.inputs[1].links[0]); n.inputs[1].default_value = 0.0
        for o in lamps:
            if o.type == "LIGHT": o.hide_render = True
        for m in bpy.data.materials:
            if "LEAN" not in m.node_tree.nodes: continue
            nt = m.node_tree; b = next(q for q in nt.nodes if q.type == "BSDF_PRINCIPLED"); g = nt.nodes.new("ShaderNodeNewGeometry"); b.inputs["Emission Color"].default_value = (1, 1, 1, 1); nt.links.new(g.outputs["Backfacing"], b.inputs["Emission Strength"]); add.append((nt, g, b))
        k = c.cycles.diffuse_bounces, c.cycles.max_bounces; c.cycles.diffuse_bounces = c.cycles.max_bounces = 1; import stand; a = stand.bake(s, 24)[..., 0] if dots else s.bake(24)[..., 0]; c.cycles.diffuse_bounces, c.cycles.max_bounces = k; c.world = w
        for n, q in was: n.id_data.links.new(q, n.inputs[1])
        for o in lamps:
            if o.type == "LIGHT": o.hide_render = False
        for nt, g, b in add: nt.nodes.remove(g); b.inputs["Emission Strength"].default_value = 0.0
        return a


def clean(a):
    """The speckle out of a picture (Intel's denoiser, by way of the compositor)."""
    import bpy
    h, w = a.shape[:2]; was = bpy.context.window.scene if bpy.context.window else bpy.context.scene; c = bpy.data.scenes.new("clean"); c.render.engine = "BLENDER_WORKBENCH"; c.render.resolution_x, c.render.resolution_y, c.render.resolution_percentage = w, h, 100; c.view_settings.view_transform = "Raw"; c.camera = bpy.data.objects.new("c", bpy.data.cameras.new("c")); c.collection.objects.link(c.camera)
    f = "/tmp/clean_%d" % os.getpid(); img = bpy.data.images.new("in", w, h, float_buffer=True, alpha=False); img.colorspace_settings.name = "Non-Color"; img.pixels.foreach_set(np.concatenate([a, np.ones((h, w, 1))], -1).astype(np.float32).ravel())
    t = bpy.data.node_groups.new("clean", "CompositorNodeTree"); t.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor"); i = t.nodes.new("CompositorNodeImage"); i.image = img; d = t.nodes.new("CompositorNodeDenoise"); o = t.nodes.new("NodeGroupOutput"); t.links.new(i.outputs[0], d.inputs[0]); t.links.new(d.outputs[0], o.inputs[0]); c.compositing_node_group = t; c.render.use_compositing = True
    c.render.image_settings.file_format = "OPEN_EXR"; c.render.image_settings.color_depth = "32"; c.render.filepath = f + ".exr"; bpy.ops.render.render(write_still=True, scene=c.name); r = bpy.data.images.load(f + ".exr"); r.colorspace_settings.name = "Non-Color"; q = np.empty(w * h * 4, np.float32); r.pixels.foreach_get(q)
    for x in (img, r): bpy.data.images.remove(x)
    os.remove(f + ".exr"); bpy.data.scenes.remove(c); return q.reshape(h, w, 4)[..., :3]


def charts(b, size):
    m = np.zeros((size, size), np.int32); k = 0
    for t in b.things:
        for p in t.patches:
            if p.rect: k += 1; x, y, w, h, _ = p.rect; m[y:y + h, x:x + w] = k
    return m


def fair(light, ids, every):
    """Leaves that ended up behind something, or right against it, would be black: none's darker than half of what's usual within a hand or two of it."""
    from scipy import ndimage as nd; from scipy.spatial import cKDTree
    l = [p for p in every if p.rect]; which = {id(p): i + 1 for i, p in enumerate(l)}; add = np.zeros(len(l) + 1, np.float32); mean = np.zeros(len(l) + 1); m = light.mean(-1); idx = np.arange(1, len(l) + 1); mean[1:] = np.nan_to_num(nd.mean(m, ids, idx))
    for p in every:
        if not p.of: continue
        k = np.array([which.get(id(q), 0) for q in p.of]); c = np.array([q.P.mean(0) for q in p.of]); ok = k > 0
        if ok.sum() < 4: continue
        k, c = k[ok], c[ok]; near = cKDTree(c).query(c, min(14, len(c)))[1]; usual = np.percentile(mean[k][near], 60, axis=1); add[k] = np.maximum(0, 0.55 * usual - mean[k])
    leafy = np.array([which[id(p)] for p in l if p.kind == PROBE] or [0]); add = np.where(np.isin(np.arange(len(add)), leafy), np.maximum(add, 0.30 * np.median(mean[leafy]) - mean), add)          # (nor ever black)
    col = light / np.maximum(m, 1e-4)[..., None]; col = np.clip(np.where(m[..., None] > 1e-3, col, 1.0), 0.5, 1.5); return light + add[ids][..., None] * col


def mend(a, bad, ids):
    """Texels that don't count take the colour of the nearest on the same patch that do; then two rings round each patch, and whatever's empty."""
    from scipy import ndimage as nd
    ok = (ids > 0) & ~bad; out = a.copy(); w = ok.astype(np.float32); cur = np.where(ok[..., None], a, 0)
    for _ in range(24):                       # (spreading, never from one patch to another)
        todo = (ids > 0) & (w == 0)
        if not todo.any(): break
        num = np.zeros_like(cur); den = np.zeros_like(w)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (-1, -1), (1, -1), (-1, 1)): same = (np.roll(ids, (dy, dx), (0, 1)) == ids) * np.roll(w, (dy, dx), (0, 1)); num += np.roll(cur, (dy, dx), (0, 1)) * same[..., None]; den += same
        fill = todo & (den > 0); cur[fill] = num[fill] / den[fill][:, None]; w = np.where(fill, 1.0, w)
    have = w > 0; i = nd.distance_transform_edt(~have, return_distances=False, return_indices=True); out = cur[i[0], i[1]]; out[buried_whole(bad, ids)] = 0.0; return out


def buried_whole(bad, ids):
    """Texels of patches with none that counts: there's no light of theirs to go by, and what's beside them in the picture is somewhere else altogether."""
    some = np.bincount(ids[(ids > 0) & ~bad], minlength=int(ids.max()) + 1) > 0; return (ids > 0) & ~some[ids]


def sift(a, b, ids, sure=2.2, rounds=4):
    """Two tries at the same light, from different throws of the dice -> the light. Where they don't agree it's speckle, and is averaged with what's round
    it: wider and wider, only within a patch, and never across a step that's bigger than the speckle."""
    e = (a + b) * 0.5; W3 = np.array([0.3, 0.59, 0.11], np.float32); d = ((a - b) @ W3) ** 2 * 0.25; K = {0: 0.375, 1: 0.25, 2: 0.0625}; ids = ids.astype(np.int32)
    def near(x, dy, dx): return np.roll(x, (dy, dx), (0, 1))
    v = d.copy(); w = np.ones_like(d)                      # how much speckle there is hereabouts
    for r in (1, 2, 3):
        for dy, dx in ((0, r), (0, -r), (r, 0), (-r, 0), (r, r), (-r, -r), (r, -r), (-r, r)): m = (near(ids, dy, dx) == ids).astype(np.float32); v += near(d, dy, dx) * m; w += m
    v /= w; e = e.astype(np.float32); v = v.astype(np.float32)
    for k in range(rounds):
        s_ = 2 ** k; l = e @ W3; lim = sure * np.sqrt(v) + 0.012 * l + 1e-4; out = e * (K[0] ** 2); W = np.full(l.shape, K[0] ** 2, np.float32); vo = v * K[0] ** 4
        for y in range(-2, 3):
            for x in range(-2, 3):
                if x == 0 and y == 0: continue
                dy, dx = y * s_, x * s_; q = K[abs(y)] * K[abs(x)] * (near(ids, dy, dx) == ids) * np.exp(-np.abs(near(l, dy, dx) - l) / lim); out += near(e, dy, dx) * q[..., None]; W += q; vo += near(v, dy, dx) * q * q
        e = out / W[..., None]; v = vo / (W * W)
    return e


def tone(x): x = np.maximum(x, 0); x = np.clip(x * (1 + x / 9) / (1 + x * 0.55), 0, 1); return np.where(x <= 0.0031308, x * 12.92, 1.055 * np.maximum(x, 1e-8) ** (1 / 2.4) - 0.055)


def png(path, a):
    from PIL import Image
    d = np.random.default_rng(1).random(a.shape[:2])[..., None] - 0.5; Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5 + d * 0.8).clip(0, 255).astype(np.uint8)).save(path); return os.path.getsize(path) // 1024
