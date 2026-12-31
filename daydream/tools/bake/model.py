"""For making real models in Blender: a bench with bolts in it, a suitcase with stitching.
A model is a function that puts parts together. It's run twice: once with everything (rounded edges, screws, seams, creases: `hi`), and once
plainly, for the game. Then what the first one looks like is baked on to the second: colour and metal; which way it slopes, how rough it is and
how open to the light. tools/bake/shelf.py does that, and lays the models of a group side by side in one picture.
Everything's in the GAME's axes and metres: y up, +z toward whoever's looking. Colours are as on a screen."""
import math, os
import bpy
import bmesh
import numpy as np
from mathutils import Matrix, Vector
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..")); OUT = os.path.join(ROOT, "places")
G = np.array([[1, 0, 0, 0], [0, 0, -1, 0], [0, 1, 0, 0], [0, 0, 0, 1.0]])
MODELS = {}                                # name -> (function, how)
TAU = math.tau


def model(group, px=400, reach=0.012, cut="", name=None, angle=62):
    """px: texels to a metre; reach: how far the finer one may stick out; cut: sides nobody sees ("z": its back, "y": its underside)."""
    def f(q): MODELS[name or q.__name__.rstrip("_")] = (q, dict(group=group, px=px, reach=reach, cut=cut, angle=angle)); return q
    return f


class Now: hi = True; here = np.eye(4); parts = []; fine = 0; rng = np.random.default_rng(1); lit = []; group = 0; copies = []; many = 0; px = 400
now = Now


def rot(x=0.0, y=0.0, z=0.0):              # the same order as the game's: about y, then x, then z
    cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
    return np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]) @ np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]) @ np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])


def unit(v): v = np.asarray(v, float); return v / max(np.linalg.norm(v), 1e-9)


class at:
    """with at((x, y, z), turn, (tilt x, tilt z)): what's made in there is measured from here"""
    def __init__(s, p=(0, 0, 0), turn=0.0, tilt=(0, 0), big=1.0, flip=""):
        s.m = np.eye(4); s.m[:3, :3] = rot(tilt[0], turn, tilt[1]) @ np.diag([big * (-1 if a in flip else 1) for a in "xyz"]); s.m[:3, 3] = p
    def __enter__(s): s.was = now.here; now.here = s.was @ s.m
    def __exit__(s, *a): now.here = s.was


class fine:
    """with fine(): only on the finer one; it ends up in the picture"""
    def __enter__(s): now.fine += 1
    def __exit__(s, *a): now.fine -= 1


class part:
    """with part() as q: ... something there's more of; again(q, where) puts another, that shares its picture"""
    def __enter__(s): now.many += 1; s.id = now.many; s.was = now.group; now.group = s.id; s.here = now.here.copy(); return s
    def __exit__(s, *a): now.group = s.was


def again(q, p=(0, 0, 0), turn=0.0, tilt=(0, 0), big=1.0, flip=""): now.copies.append((q.id, now.here @ at(p, turn, tilt, big, flip).m @ np.linalg.inv(q.here)))


def r(a=0.0, b=1.0): return float(now.rng.uniform(a, b))
def jit(a): return float(now.rng.normal(0, a))


# ---------------------------------------------------------------- parts

def emit(V, F, loc, m, bevel=0.0, smooth=35, sub=0, segs=3, solid=0.0, puff=None, low_bevel=True):
    """V: points; F: faces, anticlockwise from outside; loc: where each point is on the thing itself (its grain runs along x)."""
    if now.fine and not now.hi: return None
    V = np.asarray(V, float); F = _outward(V, F); M = now.here; W = V @ M[:3, :3].T + M[:3, 3]; W = np.stack([W[:, 0], -W[:, 2], W[:, 1]], 1); me = bpy.data.meshes.new("p"); flip = np.linalg.det(M[:3, :3]) < 0
    me.from_pydata(W.tolist(), [], [list(f)[::-1] if flip else list(f) for f in F]); a = me.attributes.new("loc", "FLOAT_VECTOR", "POINT"); big = abs(np.linalg.det(M[:3, :3])) ** (1 / 3); a.data.foreach_set("vector", (np.asarray(loc, float) * big).astype(np.float32).ravel()); me.validate(); me.update()
    o = bpy.data.objects.new("p", me); bpy.context.scene.collection.objects.link(o); me.materials.append(m); me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    if solid: q = o.modifiers.new("s", "SOLIDIFY"); q.thickness = abs(solid) * big; q.offset = -1 if solid > 0 else 1; q.use_even_offset = True
    if sub: q = o.modifiers.new("u", "SUBSURF"); q.levels = q.render_levels = sub if now.hi else max(0, sub - 1); q.boundary_smooth = "PRESERVE_CORNERS"
    if bevel > 0 and (now.hi or low_bevel): q = o.modifiers.new("b", "BEVEL"); q.width = bevel * big; q.segments = segs if now.hi else 1; q.limit_method = "ANGLE"; q.angle_limit = math.radians(38); q.harden_normals = True; q.use_clamp_overlap = True; q.miter_outer = "MITER_ARC" if now.hi else "MITER_SHARP"
    dg = bpy.context.evaluated_depsgraph_get(); new = bpy.data.meshes.new_from_object(o.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg); old = o.data; o.modifiers.clear(); o.data = new; bpy.data.meshes.remove(old)
    if puff: _puff(new, puff)
    if not (bevel > 0 and (now.hi or low_bevel)): new.shade_smooth() if smooth >= 180 else _angle(new, smooth)
    k = new.attributes.new("group", "INT", "FACE"); k.data.foreach_set("value", np.full(len(new.polygons), now.group, np.int32)); now.parts.append(o); return o


def _outward(V, F):
    """If it's closed all round, its outside is outside."""
    T = np.array([(f[0], f[i], f[i + 1]) for f in F for i in range(1, len(f) - 1)]); E_ = {}
    if len(T) == 0: return F
    for f in F:
        for a, b in zip(f, tuple(f[1:]) + (f[0],)): k = (a, b) if a < b else (b, a); E_[k] = E_.get(k, 0) + 1
    if any(q != 2 for q in E_.values()): return F
    P = V[T] - V.mean(0); return [tuple(f)[::-1] for f in F] if np.einsum("ij,ij->i", P[:, 0], np.cross(P[:, 1], P[:, 2])).sum() < 0 else F


def seen_at(size):
    """How much of something this small (metres) shows in the picture: 0 if there's no room for it."""
    return float(np.clip((size * now.px - 2.0) / 2.0, 0, 1))


def _angle(me, deg):
    b = bmesh.new(); b.from_mesh(me); lim = math.radians(deg)
    for e in b.edges: e.smooth = len(e.link_faces) == 2 and e.calc_face_angle(9.0) < lim
    for f in b.faces: f.smooth = True
    b.to_mesh(me); b.free()


def _puff(me, f):
    """f(points in the game's axes, as they lie in the model) -> moved"""
    n = len(me.vertices); a = np.empty(n * 3, np.float32); me.vertices.foreach_get("co", a); a = a.reshape(-1, 3); q = np.stack([a[:, 0], a[:, 2], -a[:, 1]], 1).astype(float); q = f(q); me.vertices.foreach_set("co", np.stack([q[:, 0], -q[:, 2], q[:, 1]], 1).astype(np.float32).ravel()); me.update()


def wob(seed, size=0.3, by=0.004):
    """Nothing's quite straight: a `puff` that moves things by up to `by`, over `size`."""
    q = np.random.default_rng(seed); k = q.normal(0, 1, (5, 3)); k *= (TAU / size / np.maximum(np.linalg.norm(k, axis=1), 0.1))[:, None]; ph = q.uniform(0, TAU, 5); d = q.normal(0, 1, (5, 3)); d /= np.linalg.norm(d, axis=1)[:, None]
    return lambda P: P + (np.sin(P @ k.T + ph) @ d) * by * 0.5


def order(z): return list(np.argsort(-np.asarray(z), kind="stable"))          # (the longest way first)


def box(c, z, m, bev=0.004, turn=0.0, tilt=(0, 0, 0), taper=None, cuts=0, puff=None, faces="xXyYzZ", segs=3, along=None):
    """taper: how wide its top is (x, z), beside its bottom. cuts: how often it's divided along its length (so it can bend, or be lit bit by bit)."""
    z = np.abs(np.asarray(z, float)); h = z / 2; tx, tz = taper or (1, 1); o = order(z) if along is None else [along] + [q for q in range(3) if q != along]; ax = o[0]; n = cuts + 1; V, F = [], []; A, B = [q for q in range(3) if q != ax]
    if np.linalg.det(np.eye(3)[[ax, A, B]]) < 0: A, B = B, A
    for i in range(n + 1):
        for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            p = np.zeros(3); p[ax] = h[ax] * (2 * i / n - 1); p[A] = a * h[A]; p[B] = b * h[B]; t = (p[1] / h[1] + 1) / 2 if h[1] else 0; p[0] *= 1 + (tx - 1) * t; p[2] *= 1 + (tz - 1) * t; V.append(p)
    name = "xyz"
    if name[ax] in faces: F.append((3, 2, 1, 0))
    if name[ax].upper() in faces: F.append(tuple(n * 4 + k for k in range(4)))
    for i in range(n):
        for k, f in enumerate((name[B], name[A].upper(), name[B].upper(), name[A])):
            if f in faces: a, b = k, (k + 1) % 4; F.append((i * 4 + a, i * 4 + b, i * 4 + 4 + b, i * 4 + 4 + a))
    V = np.array(V); loc = V[:, o] + [r(0, 9), r(0, 9), r(0, 9)]; V = V @ rot(tilt[0], turn, tilt[2]).T + np.asarray(c, float); return emit(V, F, loc, m, min(bev, z.min() * 0.45), segs=segs, puff=puff)


def span(a, b, m, bev=0.004, **k): a, b = np.asarray(a, float), np.asarray(b, float); return box((a + b) / 2, b - a, m, bev, **k)


def rings(P, m, closed=False, ends=True, loc=None, smooth=40, **k):
    """P [ring][point]: rings one after another (each anticlockwise, looking back along the way they go), skinned."""
    P = np.asarray(P, float); n, c = P.shape[:2]; F = []
    for i in range(n - (0 if closed else 1)):
        for j in range(c): a, b = i * c + j, i * c + (j + 1) % c; q = (i + 1) % n * c; F.append((a, b, q + (j + 1) % c, q + j))
    if ends and not closed: F += [tuple(range(c))[::-1], tuple((n - 1) * c + j for j in range(c))]
    if loc is None:
        l = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P.mean(1), axis=0), axis=1))]); w = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P[0], axis=0), axis=1))]); o = [r(0, 9), r(0, 9), 0]; loc = np.stack([np.repeat(l, c), np.tile(w, n), np.zeros(n * c)], 1) + o
    return emit(P.reshape(-1, 3), F, loc, m, smooth=smooth, **k)


def sides(q, low=None, n=99):
    """Enough of them that what's round looks round from an arm's length. low: the fewest that's been asked for; n: how many the fine one has (six is a nut, and stays one)."""
    k = 4 + 55 * math.sqrt(max(q, 0)); return min(n, int(np.clip(k, 8, 40)) if low is None else max(low, int(min(k * 0.75, 30)) if q > 0.02 else 0))


def lathe(prof, m, p=(0, 0, 0), d=(0, 1, 0), n=48, low=None, smooth=40, part=TAU, puff=None, **k):
    """Turned: prof = [(how far along d, how wide), ...], from its start, outside, and round to where it ends. It's closed where it's nothing wide."""
    prof = [(float(a), float(b)) for a, b in prof]; d = unit(d); x = unit(np.cross(d, [1, 0, 0] if abs(d[0]) < 0.8 else [0, 1, 0])); y = np.cross(d, x); big = max(q[1] for q in prof); n = n if now.hi else sides(big, low, n); full = part > TAU - 0.01; m_ = n if full else n + 1; an = np.arange(m_) / n * part
    p = np.asarray(p, float); V, F, L, first = [], [], [], []; w = 0.0; o = [r(0, 9), r(0, 9)]
    for i, (h, q) in enumerate(prof):
        w += 0 if i == 0 else math.hypot(h - prof[i - 1][0], q - prof[i - 1][1]); first.append(len(V))
        if q < 1e-5: V.append(p + d * h); L.append((o[0], w + o[1], 0))
        else:
            for a in an: V.append(p + d * h + (x * math.cos(a) + y * math.sin(a)) * q); L.append((a * big + o[0], w + o[1], 0))
    for i in range(len(prof) - 1):
        a, b, qa, qb = first[i], first[i + 1], prof[i][1] < 1e-5, prof[i + 1][1] < 1e-5
        for j in range(n):
            k_ = (j + 1) % m_
            if qa and qb: break
            F.append((a, b + k_, b + j) if qa else (a + j, a + k_, b) if qb else (a + j, a + k_, b + k_, b + j))
    return emit(V, F, L, m, smooth=smooth, puff=puff, **k)


def rod(a, b, q, m, q2=None, edge=0.0015, n=32, low=None, **k):
    """A round bar from a to b, its ends a little rounded."""
    a, b = np.asarray(a, float), np.asarray(b, float); l = np.linalg.norm(b - a); q2 = q if q2 is None else q2; e = min(edge, q * 0.4, q2 * 0.4, l * 0.3)
    return lathe([(0, 0), (0, q - e), (e, q), (l - e, q2), (l, q2 - e), (l, 0)] if now.hi or q > 0.03 else [(0, 0), (0, q), (l, q2), (l, 0)], m, a, b - a, n, low or (None if q > 0.02 else int(np.clip(5 + q * 220, 6, 20))), **k)


def curve(pts, bend=0.0, steps=6):
    """Points with their corners rounded."""
    pts = [np.asarray(p, float) for p in pts]
    if bend <= 0: return np.array(pts)
    new = [pts[0]]
    for a, b, c in zip(pts, pts[1:], pts[2:]):
        d1 = unit(a - b) * min(bend, np.linalg.norm(a - b) * 0.49); d2 = unit(c - b) * min(bend, np.linalg.norm(c - b) * 0.49)
        for t in np.linspace(0, 1, steps if now.hi else max(3, steps // 2)): new.append((b + d1) * (1 - t) ** 2 + 2 * b * t * (1 - t) + (b + d2) * t ** 2)
    return np.array(new + [pts[-1]])


def spline(pts, n=24):
    """A smooth line through points."""
    P = np.asarray(pts, float); Q = np.concatenate([[2 * P[0] - P[1]], P, [2 * P[-1] - P[-2]]]); out = []; n = n if now.hi else max(len(P) * 2, n // 2); T = np.linspace(0, len(P) - 1, n + 1)
    for t in T: i = min(int(t), len(P) - 2); u = t - i; a, b, c, d = Q[i:i + 4]; out.append(0.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u * u + (3 * b - a - 3 * c + d) * u ** 3))
    return np.array(out)


def frames(P, up=None, closed=False):
    T = np.gradient(P, axis=0) if not closed else np.roll(P, -1, 0) - np.roll(P, 1, 0); T /= np.maximum(np.linalg.norm(T, axis=1, keepdims=True), 1e-9); x = np.asarray(up, float) if up is not None else np.array([0, 1, 0.0] if abs(T[0][1]) < 0.9 else [1, 0, 0.0]); X, Y = [], []
    for t in T: x = unit(np.asarray(up, float) - t * (np.asarray(up, float) @ t)) if up is not None else unit(x - t * (x @ t)); X.append(x); Y.append(np.cross(t, x))
    return np.array(X), np.array(Y)


def tube(pts, q, m, bend=0.0, n=16, low=None, closed=False, steps=6, flat=1.0, up=None, **k):
    """A pipe, a wire. q: how thick, or one for each point; flat: how much thinner one way."""
    P = curve(pts, bend, steps); R = np.interp(np.linspace(0, 1, len(P)), np.linspace(0, 1, len(np.atleast_1d(q))), np.atleast_1d(q)); X, Y = frames(P, up, closed); n = n if now.hi else (sides(R.max(), low, n) if R.max() > 0.03 else min(n, low or int(np.clip(4.5 + R.max() * 200, 6, 11)))); a = np.arange(n) / n * TAU; Q = P[:, None] + (X[:, None] * np.cos(a)[:, None] * flat + Y[:, None] * np.sin(a)[:, None]) * R[:, None, None]
    return rings(Q, m, closed, True, **{"smooth": 70, **k})


def sweep(prof, pts, m, up=(0, 1, 0), closed=False, bend=0.0, smooth=30, bevel=0.0, **k):
    """A shape (points, anticlockwise: across, up) drawn along a line: a frame, a moulding, a rail. Its corners are mitred."""
    P = curve(pts, bend) if bend else np.asarray(pts, float); n = len(P); up = np.asarray(up, float); Q = []; prof = np.asarray(prof, float)
    for i in range(n):
        a = P[i] - P[i - 1] if (i or closed) else P[1] - P[0]; b = P[(i + 1) % n] - P[i] if (i < n - 1 or closed) else P[-1] - P[-2]; a, b = unit(a), unit(b); t = unit(a + b); side = unit(np.cross(t, up)); u = unit(np.cross(side, t)); w = 1 / max(math.sqrt(max((1 + a @ b) / 2, 0.05)), 0.3); w = w if abs(np.cross(a, b) @ up) > 1e-6 else 1.0
        Q.append([P[i] + side * s * w + u * v for s, v in prof])
    Q = np.array(Q)[:, ::-1]; return rings(Q, m, closed, not closed, smooth=smooth, bevel=bevel, **k)


def plate(shape, z, m, holes=(), bev=0.0015, axis="z", at_=(0, 0, 0), smooth=30):
    """A flat piece cut out: `shape` [(x, y), ...] and what's cut out of it, from z[0] to z[1]. axis: which way it faces."""
    if now.fine and not now.hi: return None
    c = bpy.data.curves.new("c", "CURVE"); c.dimensions = "2D"; c.fill_mode = "BOTH"; bev = min(bev, (z[1] - z[0]) * 0.4); c.extrude = (z[1] - z[0]) / 2 - bev; c.bevel_depth = bev; c.bevel_resolution = 1 if now.hi else 0; c.offset = -bev
    for s in [shape] + list(holes):
        q = c.splines.new("POLY"); q.points.add(len(s) - 1); q.use_cyclic_u = True
        for i, p in enumerate(s): q.points[i].co = (p[0], p[1], 0, 1)
    o = bpy.data.objects.new("c", c); bpy.context.scene.collection.objects.link(o); dg = bpy.context.evaluated_depsgraph_get(); me = bpy.data.meshes.new_from_object(o.evaluated_get(dg)); V = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get("co", V); V = V.reshape(-1, 3).astype(float); F = [list(p.vertices) for p in me.polygons]
    bpy.data.objects.remove(o); bpy.data.curves.remove(c); bpy.data.meshes.remove(me); V[:, 2] += (z[0] + z[1]) / 2; key = np.round(V, 6); _, i, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); inv = inv.ravel(); V = V[i]; F = [tuple(int(inv[v]) for v in f) for f in F]; F = [f for f in F if len(set(f)) == len(f)]
    # whichever way they came out, they face out
    b = bmesh.new(); vs = [b.verts.new(v) for v in V]
    for f in F:
        try: b.faces.new([vs[k] for k in f])
        except ValueError: pass
    bmesh.ops.recalc_face_normals(b, faces=b.faces); b.verts.index_update(); F = [tuple(v.index for v in f.verts) for f in b.faces]; b.free(); e = np.ptp(V, 0); loc = (V if e[0] >= e[1] else V[:, [1, 0, 2]]) + [r(0, 9), r(0, 9), 0]
    if axis == "y": V = V[:, [0, 2, 1]] * [1, 1, -1]
    elif axis == "x": V = V[:, [2, 1, 0]] * [1, 1, -1]
    return emit(V + np.asarray(at_, float), F, loc, m, smooth=smooth)


def rrect(x, y, w, h, q, n=5):
    n = n if now.hi else max(2, n // 2); q = min(q, w / 2 - 1e-4, h / 2 - 1e-4); out = []
    for cx, cy, a in ((x + w / 2 - q, y - h / 2 + q, -math.pi / 2), (x + w / 2 - q, y + h / 2 - q, 0), (x - w / 2 + q, y + h / 2 - q, math.pi / 2), (x - w / 2 + q, y - h / 2 + q, math.pi)): out += [(cx + math.cos(a + t) * q, cy + math.sin(a + t) * q) for t in np.linspace(0, math.pi / 2, n + 1)]
    return out


def ring(x, y, q, n=40): n = n if now.hi else sides(q); return [(x + math.cos(i / n * TAU) * q, y + math.sin(i / n * TAU) * q) for i in range(n)]


def sheet(f, nu, nv, m, solid=0.0, low=(None, None), smooth=180, two=False, size=(1, 1), **k):
    """f(u, v) -> points, for arrays u, v in 0..1 (u across, v up; it faces +z if x goes with u and y with v): cloth, anything bent. two: seen from both sides."""
    if not now.hi: nu, nv = low[0] or max(2, nu // 3), low[1] or max(2, nv // 3)
    U, V = np.meshgrid(np.linspace(0, 1, nu + 1), np.linspace(0, 1, nv + 1)); P = np.stack(f(U, V), -1).reshape(-1, 3); w = nu + 1; F = [(j * w + i, j * w + i + 1, j * w + w + i + 1, j * w + w + i) for j in range(nv) for i in range(nu)]
    loc = np.stack([U * size[0], V * size[1], U * 0], -1).reshape(-1, 3) + [r(0, 9), r(0, 9), 0]; solid = 0.002 if two and not solid and now.hi else solid; o = emit(P, F, loc, m, smooth=smooth, solid=solid, **k)          # (two faces in the one place would shade each other)
    if two and not solid: emit(P, [q[::-1] for q in F], loc, m, smooth=smooth, **k)
    return o


def cushion(c, z, m, full=0.35, seam=None, bev=0.02, turn=0.0, tilt=(0, 0, 0), n=10, sag=None, low=4):
    """Something stuffed: full: how round it's grown. seam: the cord round its edge. sag: f(points) -> moved."""
    z = np.asarray(z, float); h = z / 2; n = n if now.hi else low; F, V, L, key = [], [], [], {}
    def put(p):
        k = tuple(np.round(p, 5))
        if k not in key: key[k] = len(V); V.append(p)
        return key[k]
    t = np.linspace(-1, 1, n + 1); t = np.sign(t) * np.abs(t) ** 0.75; ax = int(np.argmin(z))
    for a in range(3):
        for s in (-1, 1):
            u, v = [q for q in range(3) if q != a]
            for i in range(n):
                for j in range(n):
                    q = []
                    for x, y in ((t[i], t[j]), (t[i + 1], t[j]), (t[i + 1], t[j + 1]), (t[i], t[j + 1])): p = np.zeros(3); p[a], p[u], p[v] = s, x, y; q.append(put(p))
                    F.append(tuple(q if (np.cross(np.eye(3)[u], np.eye(3)[v])[a] > 0) == (s > 0) else q[::-1]))
    V = np.array(V); u, v = [q for q in range(3) if q != ax]; hill = np.sqrt(np.clip((1 - np.abs(V[:, u]) ** 2.6) * (1 - np.abs(V[:, v]) ** 2.6), 0, 1)); P = V * h; P[:, ax] = V[:, ax] * h[ax] * ((1 - full) + full * 1.6 * hill); corner = np.abs(V[:, u] * V[:, v]) ** 6; edge = 1 + 0.02 * corner; P[:, u] *= edge * (1 - 0.035 * (1 - np.abs(V[:, v]) ** 2)); P[:, v] *= edge * (1 - 0.035 * (1 - np.abs(V[:, u]) ** 2))
    if sag: P = sag(P)
    R = rot(tilt[0], turn, tilt[2]); loc = P[:, [u, v, ax]] + [r(0, 9), r(0, 9), 0]; emit(P @ R.T + np.asarray(c, float), F, loc, m, sub=1, smooth=180)
    if seam is not None:
        e = []
        for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)): e.append((a, b))
        line = []
        for k in range(4):
            for q in np.linspace(0, 1, 9)[:-1]: x = e[k][0] * (1 - q) + e[(k + 1) % 4][0] * q; y = e[k][1] * (1 - q) + e[(k + 1) % 4][1] * q; p = np.zeros(3); w = 1 + 0.02 * abs(x * y) ** 6; p[u] = x * h[u] * w * (1 - 0.035 * (1 - y * y)) * 1.004; p[v] = y * h[v] * w * (1 - 0.035 * (1 - x * x)) * 1.004; line.append(p)
        line = np.array(line); line = sag(line) if sag else line; tube(line @ R.T + np.asarray(c, float), 0.0042, seam, closed=True, n=8, low=4)


def lump(c, z, m, seed=1, rough=0.25, chips=0, n=4, smooth=30, flat=0.0, turn=0.0, small=0, faces=0, extra=None):
    """A stone: rough: how uneven; chips: how many flat faces it's broken to; small: how many little ones after that; flat: how much of its bottom's cut off.
    faces: the coarser one is the finer one, thinned out to so many (so its outline's as broken). extra: f(points on it, 1 long, way out) -> how far out they go (finer one only)."""
    b = bmesh.new(); bmesh.ops.create_icosphere(b, subdivisions=n if now.hi or faces else 2, radius=1.0); V = np.array([v.co[:] for v in b.verts]); F = [tuple(v.index for v in f.verts) for f in b.faces]; b.free(); q = np.random.default_rng(seed); O = V.copy()
    for _ in range(chips):
        d = unit(q.normal(0, 1, 3)); k = q.uniform(0.50, 0.86); s = V @ d; V = V - np.outer(np.maximum(s - k, 0) * 0.94, d)
    w = np.zeros(len(V));
    for o in range(4 if now.hi or faces else 2): k = q.normal(0, 1, (4, 3)) * 1.6 * 2 ** o; w += np.sin(V @ k.T + q.uniform(0, 6, 4)).mean(1) * 0.55 ** o
    q2 = np.random.default_rng(seed + 900)
    for _ in range(small):
        d = unit(q2.normal(0, 1, 3)); s = V @ d; k = s.max() - q2.uniform(0.02, 0.09); V = V - np.outer(np.maximum(s - k, 0) * 0.9, d)
    P = V * (1 + rough * w * 0.6)[:, None] * np.asarray(z, float) / 2
    if extra and now.hi: P = P + O * extra(P, O)[:, None]
    if flat: P[:, 1] = np.maximum(P[:, 1], -(z[1] / 2) * (1 - flat))
    if faces and not now.hi:
        import meshoptimizer as mo
        I = np.asarray(F, np.uint32).ravel(); v = np.ascontiguousarray(P.astype(np.float32)); to = np.zeros(len(I), np.uint32); k = mo.simplify(to, I, v, target_index_count=faces * 3, target_error=0.2); I = to[:k]; used, I = np.unique(I, return_inverse=True); P = P[used]; F = [tuple(int(x) for x in t) for t in I.reshape(-1, 3)]
    P = P @ rot(0, turn, 0).T; return emit(P + np.asarray(c, float), F, P + [r(0, 9), r(0, 9), 0], m, smooth=smooth)


def words(s, high, m, p=(0, 0, 0), deep=0.0006, axis="z", font="bold", wide=1.0, middle=True):
    """Raised letters. (Only on the finer one.)"""
    if not now.hi: return None
    c = bpy.data.curves.new("t", "FONT"); c.body = s; c.size = high * 1.38; c.extrude = deep / 2; c.align_x = "CENTER" if middle else "LEFT"; c.align_y = "CENTER"; c.resolution_u = 3; f = {"bold": "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "plain": "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"}[font]
    if os.path.exists(f): c.font = bpy.data.fonts.load(f, check_existing=True)
    o = bpy.data.objects.new("t", c); bpy.context.scene.collection.objects.link(o); dg = bpy.context.evaluated_depsgraph_get(); me = bpy.data.meshes.new_from_object(o.evaluated_get(dg)); V = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get("co", V); V = V.reshape(-1, 3).astype(float) * [wide, 1, 1]; F = [list(q.vertices) for q in me.polygons]; bpy.data.objects.remove(o); bpy.data.curves.remove(c); bpy.data.meshes.remove(me); loc = V.copy()
    if axis == "y": V = V[:, [0, 2, 1]] * [1, 1, -1]
    elif axis == "x": V = V[:, [2, 1, 0]] * [1, 1, -1]
    return emit(V + np.asarray(p, float), F, loc, m, smooth=20)


# ---------------------------------------------------------------- small things that hold the others together (only on the finer one)

def screw(p, d=(0, 0, 1), q=0.004, m=None, turn=None):
    with fine():
        d = unit(d); lathe([(-0.001, 0), (-0.001, q * 1.12), (0, q * 1.12), (q * 0.25, q), (q * 0.5, q * 0.62), (q * 0.55, 0)], m or metal("steel"), p, d, 20); x = unit(np.cross(d, [0.3, 1, 0.2])); a = r(0, 3) if turn is None else turn; x = x * math.cos(a) + np.cross(d, x) * math.sin(a); y = np.cross(d, x); c = np.asarray(p, float) + d * q * 0.50
        for u, v in ((x, y), (y, x)): V = [c + u * s * q * 0.62 + v * t * q * 0.11 + d * h for h in (0, q * 0.10) for s, t in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; emit(V, [(4, 5, 6, 7)] if np.cross(u, v) @ d > 0 else [(7, 6, 5, 4)], V, paint((0.05, 0.05, 0.05), wear=0, dirt=0))


def bolt(p, d=(0, 0, 1), q=0.009, m=None, washer=True, low=False):
    """A six-sided head."""
    with (at() if low else fine()):
        d = unit(d); m = m or metal("steel"); p = np.asarray(p, float)
        if washer: lathe([(0, 0), (0, q * 1.55), (q * 0.18, q * 1.55), (q * 0.18, 0)], m, p, d, 24, 10)
        h0 = q * 0.18 if washer else 0; a = r(0, 1); n = now.hi; lathe([(h0, 0), (h0, q), (h0 + q * 0.62, q), (h0 + q * 0.74, q * 0.84), (h0 + q * 0.74, 0)], m, p, d, 6, 6, smooth=20)


def rivets(a, b, n, d=(0, 0, 1), q=0.004, m=None):
    with fine():
        a, b = np.asarray(a, float), np.asarray(b, float)
        for i in range(n): lathe([(-0.001, q), (0, q), (q * 0.4, q * 0.78), (q * 0.58, q * 0.4), (q * 0.62, 0)], m or metal("steel"), a + (b - a) * (i / max(n - 1, 1)), d, 14)


def stitches(P, m, long=0.006, gap=0.004, q=0.0007, lift=0.0006, up=(0, 1, 0)):
    """A line of thread through points."""
    if not now.hi: return
    P = np.asarray(P, float); l = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]); n = int(l[-1] / (long + gap)); f = lambda t: np.array([np.interp(t, l, P[:, k]) for k in range(3)]); up = unit(up)
    with fine():
        for i in range(n): a = i * (long + gap); tube([f(a) - up * q, f(a + long * 0.25) + up * lift, f(a + long * 0.75) + up * lift, f(a + long) - up * q], q, m, n=6)


def hole(p, d, q):
    """Dark, so it looks like one."""
    with fine(): lathe([(0.0002, 0), (0.0002, q)][::-1], paint((0.03, 0.03, 0.03), wear=0, dirt=0, rough=0.9), p, -np.asarray(d, float), 20)


# ---------------------------------------------------------------- what they're made of

def lin(c): c = np.asarray(c, float); return np.where(c <= 0.04045, c / 12.92, ((np.maximum(c, 0) + 0.055) / 1.055) ** 2.4)


class X:
    """A wire in a material: numbers and colours that can be worked with."""
    def __init__(s, g, o, vec=False): s.g, s.o, s.vec = g, o, vec
    def __add__(a, b): return a.g.math("ADD", a, b)
    def __radd__(a, b): return a.g.math("ADD", b, a)
    def __sub__(a, b): return a.g.math("SUBTRACT", a, b)
    def __rsub__(a, b): return a.g.math("SUBTRACT", b, a)
    def __mul__(a, b): return a.g.math("MULTIPLY", a, b)
    def __rmul__(a, b): return a.g.math("MULTIPLY", b, a)
    def __truediv__(a, b): return a.g.math("DIVIDE", a, b)
    def __pow__(a, b): return a.g.math("POWER", a, b)
    def __neg__(a): return a.g.math("MULTIPLY", a, -1.0)


class Graph:
    def __init__(s, name):
        s.m = bpy.data.materials.new(name); s.m.use_nodes = True; s.nt = s.m.node_tree; s.nt.nodes.clear(); s.loc = s.node("ShaderNodeAttribute", attribute_name="loc", out="Vector", vec=True); g = s.node("ShaderNodeNewGeometry", out=None); s.pos = X(s, g.outputs["Position"], True); s.nor = X(s, g.outputs["Normal"], True)
    def put(s, sock, v):
        if isinstance(v, X): s.nt.links.new(v.o, sock)
        elif v is not None:
            if sock.type == "RGBA": sock.default_value = (*v[:3], 1) if np.ndim(v) else (v, v, v, 1)
            elif sock.type == "VECTOR": sock.default_value = tuple(v[:3]) if np.ndim(v) else (v, v, v)
            else: sock.default_value = v
    def node(s, kind, out=0, vec=False, ins=None, **props):
        n = s.nt.nodes.new(kind)
        for k, v in props.items(): setattr(n, k, v)
        for k, v in (ins or {}).items(): s.put(n.inputs[k], v)
        return n if out is None else X(s, n.outputs[out], vec)
    def math(s, op, a, b=0.0):
        if (isinstance(a, X) and a.vec) or (isinstance(b, X) and b.vec) or np.ndim(a if not isinstance(a, X) else 0) or np.ndim(b if not isinstance(b, X) else 0): n = s.nt.nodes.new("ShaderNodeVectorMath"); n.operation = op; s.put(n.inputs[0], a); s.put(n.inputs[1], b); return X(s, n.outputs[0], True)
        n = s.nt.nodes.new("ShaderNodeMath"); n.operation = op; s.put(n.inputs[0], a); s.put(n.inputs[1], b); return X(s, n.outputs[0])
    def f(s, op, a, b=0.0): return s.math(op, a, b)
    def dot(s, a, b): n = s.nt.nodes.new("ShaderNodeVectorMath"); n.operation = "DOT_PRODUCT"; s.put(n.inputs[0], a); s.put(n.inputs[1], b); return X(s, n.outputs["Value"])
    def parts(s, v): n = s.node("ShaderNodeSeparateXYZ", out=None, ins={0: v}); return [X(s, n.outputs[i]) for i in range(3)]
    def join(s, x, y, z=0.0): return s.node("ShaderNodeCombineXYZ", vec=True, ins={0: x, 1: y, 2: z})
    def step(s, a, b, x): return s.node("ShaderNodeMapRange", interpolation_type="SMOOTHSTEP", ins={0: x, 1: a, 2: b, 3: 0.0, 4: 1.0})
    def mix(s, a, b, t):
        n = s.nt.nodes.new("ShaderNodeMix"); vec = any((isinstance(q, X) and q.vec) or (not isinstance(q, X) and np.ndim(q)) for q in (a, b)); n.data_type = "RGBA" if vec else "FLOAT"; i = {"RGBA": (6, 7, 2), "FLOAT": (2, 3, 0)}[n.data_type]; s.put(n.inputs[0], t); s.put(n.inputs[i[0]], a); s.put(n.inputs[i[1]], b); return X(s, n.outputs[i[2]], vec)
    def noise(s, scale=5.0, detail=4.0, rough=0.55, v=None, by=(1, 1, 1), bend=0.0, out=0):
        v = s.loc if v is None else v; v = v * by if tuple(by) != (1, 1, 1) else v; return s.node("ShaderNodeTexNoise", out=out, vec=out == 1, ins={"Vector": v, "Scale": scale, "Detail": detail, "Roughness": rough, "Distortion": bend}, noise_dimensions="3D")
    def cells(s, scale=5.0, v=None, by=(1, 1, 1), what="F1", out=0, rand=1.0): v = s.loc if v is None else v; v = v * by if tuple(by) != (1, 1, 1) else v; return s.node("ShaderNodeTexVoronoi", out=out, vec=out == 1, ins={"Vector": v, "Scale": scale, "Randomness": rand}, feature=what)
    def wave(s, x): return s.math("SINE", x)
    def ao(s, far=0.06, inside=False, n=4): return s.node("ShaderNodeAmbientOcclusion", out="AO", samples=n, inside=inside, only_local=True, ins={"Distance": far})
    def edges(s, wide=0.004):
        """Where it turns a corner outward."""
        b = s.node("ShaderNodeBevel", vec=True, samples=4, ins={"Radius": wide}); d = 1.0 - s.dot(b, s.nor); return d * s.step(0.25, 0.75, s.ao(wide * 5, n=2))
    def done(s, col, rough, metal=0.0, high=None, grime=0.0, dust=0.0, glow=0.0):
        """high: how high it stands, in metres. grime: what's gathered in the corners. dust: what's settled on top."""
        n1 = s.noise(7.0, 5, 0.6, v=s.pos); n2 = s.noise(38.0, 3, 0.6, v=s.pos)
        if grime > 0:
            shut = 1.0 - s.ao(0.045); t = s.step(0.18, 0.85, shut * 0.95 + (n1 - 0.45) * 0.9) * grime; col = s.mix(col, s.math("MULTIPLY", col, (0.30, 0.25, 0.19)) if isinstance(col, X) else tuple(np.asarray(col[:3]) * (0.30, 0.25, 0.19)), t); rough = s.mix(rough, 0.88, t); metal = s.mix(metal, 0.0, t * 0.8)
            film = s.step(0.42, 0.74, n1 * 0.7 + n2 * 0.3) * grime * 0.55; runs = s.step(0.54, 0.74, s.noise(26.0, 3, 0.6, v=s.pos, by=(1, 1, 0.045)) * 0.75 + n1 * 0.25) * (1.0 - s.step(0.2, 0.6, s.f("ABSOLUTE", s.parts(s.nor)[2]))); film = s.f("MAXIMUM", film, runs * grime * 0.75); col = s.mix(col, s.math("MULTIPLY", col, (0.66, 0.60, 0.50)) if isinstance(col, X) else tuple(np.asarray(col[:3]) * (0.66, 0.60, 0.50)), film); rough = s.mix(rough, 0.78, film)
        if dust > 0: up = s.step(0.55, 0.95, s.parts(s.nor)[2]) * s.step(0.30, 0.65, n1 * 0.6 + n2 * 0.4) * dust; col = s.mix(col, tuple(lin((0.62, 0.59, 0.54))), up * 0.55); rough = s.mix(rough, 0.92, up); metal = s.mix(metal, 0.0, up * 0.7)
        out = s.nt.nodes.new("ShaderNodeOutputMaterial"); b = s.nt.nodes.new("ShaderNodeBsdfPrincipled"); s.put(b.inputs["Base Color"], col); s.put(b.inputs["Roughness"], rough); s.put(b.inputs["Metallic"], metal); s.nt.links.new(b.outputs[0], out.inputs[0]); w = s.nt.nodes.new("ShaderNodeBsdfDiffuse"); w.name = "NOR"
        if high is not None: u = s.node("ShaderNodeBump", vec=True, ins={"Height": high, "Distance": 1.0, "Strength": 1.0}); s.put(b.inputs["Normal"], u); s.put(w.inputs["Normal"], u)
        e = s.nt.nodes.new("ShaderNodeEmission"); e.name = "COL"; s.put(e.inputs[0], col); k = s.nt.nodes.new("ShaderNodeEmission"); k.name = "ORM"; s.put(k.inputs[0], s.join(rough, metal, s.ao(0.10, n=6))); return s.m


COATS = {}
def coat(f):
    """Made once for each way it's asked for."""
    def g(*a, **k):
        key = repr((f.__name__, a, sorted(k.items())))
        if key not in COATS or COATS[key].name not in bpy.data.materials: COATS[key] = f(*a, **k)
        return COATS[key]
    g.__name__ = f.__name__; g.__wrapped__ = f; g.__module__ = f.__module__; return g


TONES = dict(steel=((0.70, 0.71, 0.72), 0.34), chrome=((0.84, 0.85, 0.86), 0.10), dull=((0.52, 0.53, 0.54), 0.52), dark=((0.24, 0.24, 0.26), 0.45), brass=((0.84, 0.66, 0.34), 0.32), copper=((0.80, 0.50, 0.36), 0.35), gold=((0.93, 0.76, 0.40), 0.25), alu=((0.80, 0.81, 0.82), 0.40))


def scratched(g, scale=26.0, thin=0.012):
    """Fine lines every way."""
    out = None
    for i, a in enumerate((0.4, 1.7, 2.6)):
        c, s = math.cos(a), math.sin(a); x, y, z = g.parts(g.loc); u = x * c + y * s + z * 0.7; v = y * c - x * s + z * 0.4; q = g.noise(scale, 1.0, 0.3, v=g.join(u * 0.05, v * 1.0, i * 7.0)); l = 1.0 - g.step(0.0, thin, g.f("ABSOLUTE", q - 0.5)); l = l * g.step(0.52, 0.62, g.noise(5.0, 2, v=g.join(u, v, i * 3.0))); out = l if out is None else g.f("MAXIMUM", out, l)
    return out


@coat
def metal(tone="steel", rough=None, brushed=0.6, rust=0.0, grime=0.5, dust=0.2, col=None):
    """Bare: brushed along its length, dulled where it's been handled."""
    g = Graph("metal"); c, q = TONES[tone]; c = lin(col or c); q = rough or q; big = g.noise(6.0, 4); hair = g.noise(220.0, 2, 0.6, by=(0.03, 1, 1)); s = scratched(g); cc = g.mix(tuple(c * 0.86), tuple(np.minimum(c * 1.08, 1)), big); cc = g.mix(cc, tuple(np.minimum(c * 1.25, 1)), s * 0.5); ro = q + (big - 0.5) * 0.24 + (hair - 0.5) * 0.30 * brushed + s * 0.12; me = 1.0; h = (hair - 0.5) * 0.00012 * brushed - s * 0.00005 + (g.noise(9.0, 2) - 0.5) * 0.0006
    if rust > 0: t = g.step(0.62 - rust * 0.34, 0.74 - rust * 0.30, g.noise(9.0, 8, 0.68, v=g.pos) + (1.0 - g.ao(0.03)) * 0.22); f = g.noise(60.0, 5, 0.7); cc = g.mix(cc, g.mix(tuple(lin((0.30, 0.16, 0.10))), tuple(lin((0.62, 0.33, 0.17))), f), t); ro = g.mix(ro, 0.92, t); me = g.mix(me, 0.0, t); h = h + t * (f - 0.2) * 0.0009
    return g.done(cc, ro, me, h, grime, dust)


@coat
def paint(col, wear=0.35, rough=0.42, dirt=0.5, dust=0.25, under="steel", chips=0.4, rust=0.0, peel=0.5, fade=0.25):
    """Painted metal: worn through at the edges, chipped here and there."""
    g = Graph("paint"); c = lin(col); big = g.noise(4.0, 5, v=g.pos); cc = g.mix(tuple(c * (1 - fade * 0.55)), tuple(np.minimum(c * (1 + fade * 0.55) + fade * 0.012, 1)), g.step(0.25, 0.75, big)); s = scratched(g, 18.0); ro = rough + (big - 0.5) * 0.22 + s * 0.15 + (g.noise(70.0, 3) - 0.5) * 0.10; h = (g.noise(420.0, 2) - 0.5) * 0.00012 * peel + (g.noise(7.0, 2) - 0.5) * 0.0010; me = 0.0
    if wear > 0 or chips > 0:
        n = g.noise(55.0, 6, 0.65, v=g.pos); e = g.edges(0.005); t = g.step(0.42, 0.50, e * 1.3 * min(wear * 2.2, 1.6) + (n - 0.5) * 1.25 * min(1, wear * 3 + 0.1) + (big - 0.5) * 0.7); k = g.step(0.735 - chips * 0.10, 0.75 - chips * 0.10, g.noise(24.0, 5, 0.6, v=g.pos) * 0.72 + big * 0.34) if chips > 0 else 0.0
        t = g.f("MAXIMUM", t, k) if chips > 0 else t; hair = g.noise(160.0, 2, by=(0.05, 1, 1)); low = {"steel": (0.60, 0.61, 0.62), "iron": (0.22, 0.21, 0.21), "wood": (0.62, 0.48, 0.33), "primer": (0.62, 0.62, 0.60)}[under]; bare = g.mix(tuple(lin(low) * 0.8), tuple(lin(low)), hair); mm = 1.0 if under in ("steel", "iron") else 0.0; br = 0.42 if under == "steel" else 0.7
        if rust > 0: f = g.noise(48.0, 6, 0.7, v=g.pos); q = g.step(0.62 - rust * 0.4, 0.70 - rust * 0.3, f * 0.6 + big * 0.5); bare = g.mix(bare, g.mix(tuple(lin((0.26, 0.13, 0.08))), tuple(lin((0.60, 0.32, 0.17))), f), q); mm = mm * (1.0 - q); br = g.mix(br, 0.95, q); stain = g.step(0.30, 0.95, g.noise(9.0, 3, v=g.pos, by=(1, 1, 0.12))) * rust * 0.35; cc = g.mix(cc, g.f("MULTIPLY", cc, (0.70, 0.45, 0.28)), stain)
        cc = g.mix(cc, tuple(np.minimum(c * 1.35 + 0.02, 1)), g.step(0.30, 0.42, e * 1.3 * min(wear * 2.2, 1.6) + (n - 0.5) * 1.25 * min(1, wear * 3 + 0.1) + (big - 0.5) * 0.7) * 0.35); cc = g.mix(cc, bare, t); ro = g.mix(ro, br, t); me = t * mm; h = h - t * 0.00022
    return g.done(cc, ro, me, h, dirt, dust)


@coat
def iron(col=(0.17, 0.18, 0.19), wear=0.4, rust=0.15, grime=0.4, dust=0.35):
    """Cast: rough, black, shiny only where it's rubbed."""
    g = Graph("iron"); c = lin(col); big = g.noise(5.0, 5, v=g.pos); sand = g.noise(190.0, 4, 0.7); pit = g.cells(90.0); cc = g.mix(tuple(c * 0.75), tuple(c * 1.3), sand); e = g.edges(0.006); t = g.step(0.30, 0.55, e * 1.4 * wear * 2 + (big - 0.5) * 0.9 + (sand - 0.5) * 0.35); cc = g.mix(cc, tuple(lin((0.50, 0.50, 0.50))), t * 0.7); ro = g.mix(0.66 + (sand - 0.5) * 0.3, 0.36, t); me = t * 0.9 + 0.1; h = (sand - 0.5) * 0.00055 + (g.noise(16.0, 3) - 0.5) * 0.0012 - g.step(0.16, 0.05, pit) * 0.0004
    if rust > 0: q = g.step(0.64 - rust * 0.3, 0.76 - rust * 0.3, g.noise(12.0, 7, 0.68, v=g.pos) + (1.0 - g.ao(0.03)) * 0.18); cc = g.mix(cc, g.mix(tuple(lin((0.27, 0.15, 0.10))), tuple(lin((0.52, 0.29, 0.17))), sand), q); ro = g.mix(ro, 0.95, q); me = me * (1.0 - q)
    return g.done(cc, ro, me, h, grime, dust)


@coat
def galv(rust=0.0, grime=0.5, dust=0.3, col=(0.66, 0.68, 0.69)):
    """Zinc-dipped: frost flowers."""
    g = Graph("galv"); c = lin(col); f = g.parts(g.cells(34.0, out=1))[0]; f2 = g.parts(g.cells(90.0, out=1))[1]; big = g.noise(5.0, 5, v=g.pos); t = f * 0.7 + f2 * 0.3; cc = g.mix(tuple(c * 0.74), tuple(np.minimum(c * 1.12, 1)), t); white = g.step(0.56, 0.72, big + (f2 - 0.5) * 0.2); cc = g.mix(cc, tuple(lin((0.80, 0.81, 0.80))), white * 0.45); ro = 0.40 + t * 0.20 + white * 0.25; h = (f - 0.5) * 0.00006 + (g.noise(8.0, 2) - 0.5) * 0.0008; me = 1.0 - white * 0.5
    if rust > 0: q = g.step(0.66 - rust * 0.3, 0.78 - rust * 0.3, g.noise(10.0, 7, 0.68, v=g.pos) + (1.0 - g.ao(0.03)) * 0.2); cc = g.mix(cc, tuple(lin((0.50, 0.28, 0.16))), q); ro = g.mix(ro, 0.95, q); me = me * (1.0 - q)
    return g.done(cc, ro, me, h, grime, dust)


@coat
def wood(col=(0.66, 0.46, 0.28), dark=0.55, varnish=0.45, wear=0.4, grime=0.5, dust=0.2, grain=1.0, grey=0.0, knots=0.5):
    """Along x. Rings, fibres, pores, a knot here and there; the varnish gone from the edges."""
    g = Graph("wood"); c = lin(col); d = tuple(c * (dark ** 1.5)); x, y, z = g.parts(g.loc); bend = g.noise(1.4, 2, by=(0.7, 3, 3)); kn = g.cells(1.0, by=(1.5, 5.5, 5.5)); knot = (1.0 - g.step(0.0, 0.16, kn)) * knots; flow = g.join(x * 0.55, y * 11.0 + (bend - 0.5) * 2.4 + knot * 0.9, z * 11.0 + (bend - 0.5) * 1.6 + knot * 0.9); ringy = g.noise(1.25 * grain, 3, 0.55, v=flow); lines = g.wave((ringy * 34.0 + knot * 6.0)) * 0.5 + 0.5; fib = g.noise(9.0, 4, 0.7, v=g.join(x * 1.2, y * 42.0, z * 42.0)); pores = g.step(0.62, 0.72, g.noise(16.0, 2, 0.6, v=g.join(x * 0.8, y * 34.0, z * 34.0))); big = g.noise(2.2, 3, v=g.pos)
    t = lines * 0.52 + (fib - 0.35) * 0.65 + (big - 0.5) * 0.5; cc = g.mix(tuple(np.minimum(c * 1.18, 1)), d, g.step(0.05, 1.0, t)); cc = g.mix(cc, tuple(np.array(d) * 0.55), pores * 0.55); cc = g.mix(cc, tuple(np.array(d) * 0.30), g.step(0.25, 0.9, knot))
    ro = varnish + (fib - 0.5) * 0.22 + (big - 0.5) * 0.25; h = (fib - 0.5) * 0.00030 - pores * 0.00016 - lines * 0.00006 + (g.noise(5.0, 2) - 0.5) * 0.0008; s = scratched(g, 12.0); cc = g.mix(cc, tuple(np.minimum(c * 1.35, 1)), s * 0.30); h = h - s * 0.00008
    if wear > 0: e = g.edges(0.007); w = g.step(0.30, 0.62, e * 1.4 * wear * 2 + (g.noise(20.0, 5, v=g.pos) - 0.5) * 1.1 + (big - 0.45) * 0.9 * wear); pale = tuple(np.minimum(lin((0.74, 0.62, 0.48)) * 0.55 + c * 0.45, 1)); cc = g.mix(cc, g.mix(pale, tuple(np.array(pale) * 0.62), g.step(0.2, 0.9, t)), w * 0.65); ro = g.mix(ro, 0.82, w)
    if grey > 0: q = g.step(0.62 - grey * 0.6, 1.0 - grey * 0.5, big * 0.6 + fib * 0.5); cc = g.mix(cc, g.mix(tuple(lin((0.62, 0.60, 0.56))), tuple(lin((0.34, 0.32, 0.30))), g.step(0.2, 0.9, t)), q * min(1.0, grey * 1.2)); ro = g.mix(ro, 0.9, q)
    return g.done(cc, ro, 0.0, h, grime, dust)


@coat
def painted_wood(col, wear=0.4, rough=0.55, grime=0.5, dust=0.2, under=(0.62, 0.48, 0.34), brush=1.0, crack=0.3):
    """Brush marks along the grain; bare at the edges, and flaking."""
    g = Graph("pwood"); c = lin(col); x, y, z = g.parts(g.loc); big = g.noise(3.0, 5, v=g.pos); br = g.noise(20.0, 3, 0.7, v=g.join(x * 0.35, y * 6.0, z * 6.0)); fib = g.noise(9.0, 4, 0.7, v=g.join(x * 1.2, y * 42.0, z * 42.0)); cc = g.mix(tuple(c * 0.80), tuple(np.minimum(c * 1.10, 1)), big * 0.6 + br * 0.4); e = g.edges(0.006); n = g.noise(30.0, 6, 0.66, v=g.join(x * 0.5, y * 1.6, z * 1.6)); t = g.step(0.40, 0.47, e * 1.4 * wear * 2 + (n - 0.5) * 1.5 * min(1, wear * 2.0) + (big - 0.5) * 0.9 * wear); bare = g.mix(tuple(lin(under)), tuple(lin(under) * 0.4), fib)
    split = (1.0 - g.step(0.0, 0.05, g.f("ABSOLUTE", g.noise(5.0, 3, 0.6, v=g.join(x * 0.4, y * 8.0, z * 8.0)) - 0.5))) * g.step(0.5, 0.7, big) * crack; cc = g.mix(cc, tuple(c * 0.35), split * 0.7); cc = g.mix(cc, bare, t); ro = g.mix(rough + (br - 0.5) * 0.25, 0.88, t); h = (br - 0.5) * 0.00030 * brush - t * 0.00030 + (fib - 0.5) * 0.00022 - split * 0.0004 + (g.noise(6.0, 2) - 0.5) * 0.0006
    return g.done(cc, ro, 0.0, h, grime, dust)


@coat
def plastic(col, rough=0.38, grime=0.4, dust=0.25, grainy=0.4, scuff=0.5):
    g = Graph("plastic"); c = lin(col); big = g.noise(5.0, 4, v=g.pos); s = scratched(g, 22.0) * scuff; tex = g.cells(600.0); cc = g.mix(tuple(c * 0.86), tuple(np.minimum(c * 1.08, 1)), big); cc = g.mix(cc, tuple(np.minimum(c * 1.2 + 0.03, 1)), s * 0.45); e = g.edges(0.004); cc = g.mix(cc, tuple(np.minimum(c * 1.25 + 0.02, 1)), g.step(0.2, 0.6, e + (big - 0.5) * 0.6) * 0.35 * scuff); return g.done(cc, rough + (big - 0.5) * 0.22 + s * 0.25, 0.0, (tex - 0.3) * 0.00010 * grainy + (g.noise(8.0, 2) - 0.5) * 0.0005 - s * 0.00004, grime, dust)


@coat
def rubber(col=(0.10, 0.10, 0.11), rough=0.72, dust=0.5, grime=0.3):
    g = Graph("rubber"); c = lin(col); big = g.noise(6.0, 5, v=g.pos); cc = g.mix(tuple(c * 0.8), tuple(c * 1.5 + 0.004), big); s = scratched(g, 16.0); cc = g.mix(cc, tuple(c * 3 + 0.02), s * 0.4); return g.done(cc, rough + (big - 0.5) * 0.25, 0.0, (g.noise(260.0, 2) - 0.5) * 0.00012 + (g.noise(12.0, 3) - 0.5) * 0.0008, grime, dust)


@coat
def leather(col=(0.38, 0.22, 0.13), wear=0.6, rough=0.46, grime=0.5, dust=0.15, crease=0.6, fine_=1.0):
    """Grain, creases, and pale where it's knocked."""
    g = Graph("leather"); c = lin(col); big = g.noise(4.5, 6, 0.6, v=g.pos); g1 = g.cells(330.0 * fine_, what="DISTANCE_TO_EDGE"); g2 = g.cells(150.0 * fine_, what="DISTANCE_TO_EDGE"); lines = g.cells(17.0, by=(1, 1.9, 1), what="DISTANCE_TO_EDGE"); lines = (1.0 - g.step(0.0, 0.035, lines)) * g.step(0.48, 0.66, big) * crease; cc = g.mix(tuple(c * 0.55), tuple(np.minimum(c * 1.32, 1)), g.step(0.25, 0.78, big)); grainy = g.step(0.0, 0.13, g1); cc = g.mix(tuple(c * 0.40), cc, grainy * 0.45 + 0.55)
    e = g.edges(0.008); n = g.noise(45.0, 6, 0.66, v=g.pos); t = g.step(0.34, 0.62, e * 1.5 * wear * 1.6 + (n - 0.5) * 1.1 * wear + (big - 0.5) * 0.5); pale = tuple(np.minimum(c * 2.1 + lin((0.30, 0.22, 0.15)), 1)); cc = g.mix(cc, pale, t * 0.72); s = scratched(g, 11.0, 0.016); cc = g.mix(cc, pale, s * 0.55 * wear); ro = g.mix(rough + (big - 0.5) * 0.3, 0.80, t * 0.8); h = grainy * 0.00016 + g.step(0.0, 0.10, g2) * 0.00010 - lines * 0.0006 + (g.noise(6.0, 3, v=g.pos) - 0.5) * 0.0026 - s * 0.00012
    return g.done(cc, ro, 0.0, h, grime, dust)


@coat
def cloth(col, weave=1.0, rough=0.92, grime=0.35, dust=0.0, second=None, how="plain", worn=0.3, fold=0.0):
    """Threads over and under. how: plain, stripes, check, moquette (the hard-wearing sort on trains), rug."""
    g = Graph("cloth"); c = lin(col); c2 = lin(second) if second else c * 0.7; x, y, z = g.parts(g.loc); k = 1500.0 * weave; a = g.wave(x * k) * g.wave(y * k); th = g.f("ABSOLUTE", a); big = g.noise(3.5, 5, v=g.pos); fuzz = g.noise(500.0, 3, 0.7); base = tuple(c)
    if how == "stripes": base = g.mix(tuple(c), tuple(c2), g.step(0.35, 0.45, g.wave(y * 130.0) * 0.5 + 0.5))
    elif how == "check": base = g.mix(g.mix(tuple(c), tuple(c2), g.step(0.45, 0.55, g.wave(x * 95.0) * 0.5 + 0.5) * 0.5), tuple(c2), g.step(0.45, 0.55, g.wave(y * 95.0) * 0.5 + 0.5) * 0.5)
    elif how == "moquette": q = g.cells(46.0, by=(1, 1.7, 1), out=1); q1, q2, _ = g.parts(q); base = g.mix(g.mix(tuple(c), tuple(c2), g.step(0.60, 0.66, q1)), tuple(np.minimum(c * 1.7 + 0.03, 1)), g.step(0.80, 0.86, q2))
    elif how == "rug": q = g.cells(9.0, by=(1, 1, 0), what="DISTANCE_TO_EDGE", rand=0.0); base = g.mix(tuple(c2), tuple(c), g.step(0.05, 0.09, q))
    show = seen_at(0.0021 / weave); slub = g.noise(min(420.0, now.px * 0.45), 2, 0.6, by=(0.25, 1, 1)) * 0.5 + g.noise(min(420.0, now.px * 0.45), 2, 0.6, by=(1, 0.25, 1)) * 0.5; th = g.step(0.0, 0.5, th) * show + g.step(0.30, 0.62, slub) * (1.0 - show)
    cc = g.mix(g.f("MULTIPLY", base, (0.62, 0.62, 0.62)) if isinstance(base, X) else tuple(np.asarray(base) * 0.62), base, th * 0.5 + 0.5); cc = g.mix(cc, g.f("MULTIPLY", cc, (1.28, 1.26, 1.22)), g.step(0.4, 0.8, big) * 0.5); cc = g.mix(cc, tuple(np.minimum(c * 0.6 + 0.28, 1)), g.step(0.35, 0.8, g.edges(0.008) * 1.2 + (big - 0.5) * 0.9) * worn * 0.4)
    h = th * 0.00022 / max(weave, 0.2) ** 0.5 + (fuzz - 0.5) * 0.00012 + (g.noise(9.0, 3, v=g.pos) - 0.5) * (0.0016 + fold); return g.done(cc, rough + (fuzz - 0.5) * 0.1, 0.0, h, grime, dust)


@coat
def ceramic(col=(0.92, 0.92, 0.89), rough=0.12, craze=0.4, grime=0.35, dust=0.1, chips=0.2):
    g = Graph("ceramic"); c = lin(col); big = g.noise(5.0, 4, v=g.pos); cr = (1.0 - g.step(0.0, 0.012, g.cells(55.0, what="DISTANCE_TO_EDGE"))) * g.step(0.45, 0.6, big) * craze; cc = g.mix(tuple(c * 0.90), tuple(np.minimum(c * 1.04, 1)), big); cc = g.mix(cc, tuple(c * 0.55), cr * 0.7); e = g.edges(0.004); t = g.step(0.60, 0.64, e * 1.5 + (g.noise(40.0, 5, v=g.pos) - 0.5) * 1.3) * chips * 2.0; t = g.f("MINIMUM", t, 1.0); cc = g.mix(cc, tuple(lin((0.66, 0.60, 0.52))), t); return g.done(cc, g.mix(rough + (big - 0.5) * 0.12, 0.9, t), 0.0, (g.noise(14.0, 2) - 0.5) * 0.0005 - t * 0.0005, grime, dust)


@coat
def stone(col=(0.60, 0.58, 0.55), rough=0.86, grime=0.4, dust=0.0, moss=0.0, second=None, veins=0.3, spots=0.5, grain=0.6):
    g = Graph("stone"); c = lin(col); c2 = lin(second) if second else c * 0.55; big = g.noise(4.0, 8, 0.62, v=g.pos); med = g.noise(26.0, 8, 0.66, v=g.pos); tiny = g.noise(170.0, 5, 0.72, v=g.pos); fleck = g.cells(420.0, v=g.pos, out=1); sp = g.cells(150.0, v=g.pos); spot = g.step(0.30, 0.18, sp) * g.step(0.5, 0.6, g.parts(g.cells(150.0, v=g.pos, out=1))[0]); cc = g.mix(tuple(c2), tuple(np.minimum(c * 1.22, 1)), g.step(0.25, 0.75, big * 0.55 + med * 0.45)); cc = g.mix(cc, tuple(c * 0.28), spot * spots * 0.7)
    f = g.parts(fleck)[0]; cc = g.mix(cc, tuple(c * 0.34), g.step(0.60, 0.92, f * 0.6 + (1.0 - tiny) * 0.55) * grain * 0.75); cc = g.mix(cc, tuple(np.minimum(c * 1.75 + 0.03, 1)), g.step(0.62, 0.90, g.parts(fleck)[1] * 0.6 + tiny * 0.55) * grain * 0.55)
    v = 1.0 - g.step(0.0, 0.03, g.f("ABSOLUTE", g.noise(3.0, 6, 0.6, v=g.pos, bend=1.0) - 0.5)); cc = g.mix(cc, tuple(np.minimum(c * 1.6 + 0.05, 1)), v * veins * 0.6); e = g.edges(0.008); cc = g.mix(cc, tuple(np.minimum(c * 1.5 + 0.04, 1)), g.step(0.25, 0.8, e * 1.3 + (med - 0.5) * 0.7) * 0.55); crack = (1.0 - g.step(0.0, 0.020, g.f("ABSOLUTE", g.noise(9.0, 7, 0.68, v=g.pos, bend=0.6) - 0.47))) * g.step(0.45, 0.6, big); cc = g.mix(cc, tuple(c * 0.22), crack * 0.7 * grain); ro = rough + (med - 0.5) * 0.2; h = (med - 0.5) * 0.0026 + (big - 0.5) * 0.004 + (tiny - 0.5) * 0.0016 * (0.4 + grain) - spot * 0.0003 - crack * 0.0012 * grain
    if moss > 0:          # (it starts where the wet stays: on top, in the cracks; and it's not all one green)
        up = g.parts(g.nor)[2]; clump = g.noise(34.0, 6, 0.7, v=g.pos); q = g.step(0.46, 0.60, g.noise(10.0, 7, 0.68, v=g.pos) * 0.62 + clump * 0.38 + up * 0.20 * moss + (moss - 1.0) * 0.24 + (0.5 - med) * 0.25); f = g.noise(300.0, 5, 0.75, v=g.pos); t = g.step(0.30, 0.72, f * 0.55 + clump * 0.45); green = g.mix(tuple(lin((0.13, 0.17, 0.06))), g.mix(tuple(lin((0.30, 0.38, 0.13))), tuple(lin((0.46, 0.49, 0.20))), g.step(0.45, 0.65, big)), t); cc = g.mix(cc, green, q); ro = g.mix(ro, 0.98, q); h = h + q * (0.0016 + (f - 0.5) * 0.0036 + (clump - 0.5) * 0.004)
        lichen = g.step(0.62, 0.66, g.noise(13.0, 5, 0.6, v=g.pos * 1.7)) * (1.0 - q); cc = g.mix(cc, tuple(lin((0.70, 0.71, 0.60))), lichen * 0.6)
    return g.done(cc, ro, 0.0, h, grime, dust)


@coat
def brick(col=(0.58, 0.29, 0.21), burnt=(0.26, 0.17, 0.16), grime=0.5, dust=0.35, lime=0.4):
    """Fired: sand on its faces, darker where it was hottest, creased; lime from the wall it was in."""
    g = Graph("brick"); c = lin(col); big = g.noise(9.0, 6, 0.62, v=g.pos); med = g.noise(48.0, 7, 0.7, v=g.pos); tiny = g.noise(260.0, 5, 0.75, v=g.pos); fl = g.parts(g.cells(520.0, v=g.pos, out=1)); cc = g.mix(tuple(c * 0.72), tuple(np.minimum(c * 1.35, 1)), g.step(0.25, 0.75, big * 0.45 + med * 0.35 + tiny * 0.20)); cc = g.mix(cc, tuple(lin(burnt)), g.step(0.55, 0.78, big * 0.7 + med * 0.3) * 0.75); cc = g.mix(cc, tuple(np.minimum(c * 2.1 + 0.05, 1)), g.step(0.80, 0.95, fl[0]) * 0.5); cc = g.mix(cc, tuple(c * 0.25), g.step(0.84, 0.96, fl[1]) * 0.7); cr = (1.0 - g.step(0.0, 0.022, g.f("ABSOLUTE", g.noise(16.0, 7, 0.68, v=g.pos, by=(0.5, 1, 1), bend=0.5) - 0.5))); pit = g.step(0.16, 0.08, g.cells(75.0, v=g.pos)); cc = g.mix(cc, tuple(c * 0.22), g.f("MAXIMUM", cr * 0.7, pit * 0.8))
    e = g.edges(0.007); cc = g.mix(cc, tuple(np.minimum(c * 1.5 + 0.02, 1)), g.step(0.3, 0.8, e * 1.3 + (med - 0.5) * 0.9) * 0.6); l = g.step(0.56, 0.72, g.noise(14.0, 7, 0.72, v=g.pos * 1.3) * 0.7 + tiny * 0.3) * lime; cc = g.mix(cc, tuple(lin((0.78, 0.75, 0.70))), l); return g.done(cc, 0.93 + (tiny - 0.5) * 0.1, 0.0, (med - 0.5) * 0.0022 + (tiny - 0.5) * 0.0016 - cr * 0.0014 - pit * 0.0022 + l * 0.0006, grime, dust)


@coat
def concrete(col=(0.62, 0.61, 0.58), rough=0.90, grime=0.55, dust=0.2):
    g = Graph("concrete"); c = lin(col); big = g.noise(3.0, 7, 0.6, v=g.pos); med = g.noise(40.0, 6, 0.68, v=g.pos); pit = g.step(0.17, 0.10, g.cells(52.0, v=g.pos)) * g.step(0.55, 0.65, g.parts(g.cells(52.0, v=g.pos, out=1))[1]); cc = g.mix(tuple(c * 0.70), tuple(np.minimum(c * 1.18, 1)), big * 0.55 + med * 0.45); cc = g.mix(cc, tuple(c * 0.35), pit * 0.8); e = g.edges(0.010); t = g.step(0.42, 0.55, e * 1.3 + (med - 0.5) * 1.1); cc = g.mix(cc, tuple(np.minimum(c * 1.35, 1)), t * 0.5); return g.done(cc, rough + (med - 0.5) * 0.15, 0.0, (med - 0.5) * 0.0014 - pit * 0.0018 + (big - 0.5) * 0.002 - t * 0.0012, grime, dust)


@coat
def clay(col=(0.72, 0.42, 0.30), grime=0.4, dust=0.3): return stone(col, 0.9, grime, dust, veins=0.0, spots=0.2)


@coat
def paper(col=(0.93, 0.91, 0.85), rough=0.86, grime=0.25, age=0.3):
    g = Graph("paper"); c = lin(col); big = g.noise(5.0, 5, v=g.pos); f = g.noise(300.0, 4, 0.7); cc = g.mix(tuple(c * (1 - age * 0.35) * np.array([1.0, 0.95, 0.84])), tuple(np.minimum(c * 1.04, 1)), g.step(0.25, 0.7, big)); return g.done(cc, rough, 0.0, (f - 0.5) * 0.00008 + (g.noise(12.0, 3) - 0.5) * 0.0014, grime, 0.0)


@coat
def card(col=(0.72, 0.55, 0.37), grime=0.45, dust=0.35):
    """Corrugated: you can just see the ribs."""
    g = Graph("card"); c = lin(col); x, y, z = g.parts(g.loc); big = g.noise(4.0, 5, v=g.pos); f = g.noise(240.0, 4, 0.7); rib = g.wave(x * 900.0) * seen_at(0.007); cc = g.mix(tuple(c * 0.80), tuple(np.minimum(c * 1.10, 1)), big * 0.6 + f * 0.4); cc = g.mix(cc, tuple(c * 0.88), rib * 0.18 + 0.18); e = g.edges(0.006); cc = g.mix(cc, tuple(np.minimum(c * 1.4 + 0.04, 1)), g.step(0.3, 0.8, e + (big - 0.5) * 0.8) * 0.5); return g.done(cc, 0.88, 0.0, rib * 0.00010 + (f - 0.5) * 0.00012 + (g.noise(7.0, 3) - 0.5) * 0.0024, grime, dust)


@coat
def print_(path, w, h, rough=0.5, grime=0.25, dust=0.0, gloss=0.0, x0=None, crop=None):
    """A picture, on something `w` by `h` that was made round (0, 0): laid by where each point is, not by the grain. crop: which part of it (0..1: left, bottom, right, top)."""
    g = Graph("print"); a = g.node("ShaderNodeAttribute", attribute_name="flat", out="Vector", vec=True); x, y, _ = g.parts(a); u0, v0, u1, v1 = crop or (0, 0, 1, 1); img = bpy.data.images.load(path if os.path.isabs(path) else os.path.join(OUT, path), check_existing=True); t = g.node("ShaderNodeTexImage", image=img, vec=True, extension="EXTEND", ins={"Vector": g.join((x / w + 0.5) * (u1 - u0) + u0, (y / h + 0.5) * (v1 - v0) + v0)}); big = g.noise(5.0, 4, v=g.pos); return g.done(g.f("MULTIPLY", t, (0.94, 0.94, 0.94)), rough + (big - 0.5) * 0.15, 0.0, (g.noise(9.0, 3) - 0.5) * 0.0008, grime, dust)


def flat(o, c=(0, 0, 0), x=(1, 0, 0), y=(0, 1, 0)):
    """Says where on a picture each point of `o` is: from c, along x and y."""
    if o is None: return
    M = now.here; me = o.data; n = len(me.vertices); a = np.empty(n * 3, np.float32); me.vertices.foreach_get("co", a); a = a.reshape(-1, 3); q = np.stack([a[:, 0], a[:, 2], -a[:, 1]], 1).astype(float); q = (q - M[:3, 3]) @ np.linalg.inv(M[:3, :3]).T - np.asarray(c, float); k = me.attributes.new("flat", "FLOAT_VECTOR", "POINT"); k.data.foreach_set("vector", np.stack([q @ unit(x), q @ unit(y), 0 * q[:, 0]], 1).astype(np.float32).ravel()); return o


def lamp(c, z, col=(1.0, 0.96, 0.88), kind="box"):
    """Something that gives light: it's drawn by itself (tools/bake/real.py), and only shows in the pictures of models."""
    now.lit.append((now.here.copy(), kind, tuple(map(float, c)), tuple(map(float, np.atleast_1d(z))), tuple(col)))
