"""Makes the models in shelf_*.py, and lays each group side by side in one picture.
    python tools/bake/shelf.py <folder to keep them in> <group> [model ...] [look=<picture.png>] [quick]
places/m_<group>.png          colour; alpha: how much of a metal it is
places/m_<group>_relief.png   red, green: which way it slopes; blue: how rough; alpha: how open to the light
places/m_<group>.real         the meshes, once each (scripts/real.gd puts them where tools/bake/place.py says)
Each model is kept by itself in the folder, and only made again if what it's made by has changed. Four are made at once."""
import glob, hashlib, importlib, inspect, json, math, os, struct, subprocess, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
HERE = os.path.dirname(os.path.abspath(__file__)); STEP = 16; TWICE = 2          # (two texels each way for one: edges come out smooth)


def groups(): return [os.path.basename(f)[6:-3] for f in sorted(glob.glob(HERE + "/shelf_*.py"))]


def load(group):
    import model as m
    importlib.import_module("shelf_" + group); return m


def key(m, name):
    """What it's made by: its own function, and whatever that uses, and whatever that uses."""
    import prints
    f, how = m.MODELS[name]; mods = [inspect.getmodule(f), m]; src = [inspect.getsource(one), inspect.getsource(upright), repr(sorted(how.items()))]; done = set(); todo = [f]
    def names(c): return set(c.co_names) | {n for k in c.co_consts if hasattr(k, "co_names") for n in names(k)}
    def texts(c): return {k for k in c.co_consts if type(k) is str} | {n for k in c.co_consts if hasattr(k, "co_names") for n in texts(k)}
    while todo:
        q = todo.pop(); q = inspect.unwrap(q) if callable(q) else q; tag = getattr(q, "__qualname__", repr(q))
        if tag in done: continue
        done.add(tag); src.append(inspect.getsource(q)); codes = [q.__code__] if hasattr(q, "__code__") else [v.__code__ for v in vars(q).values() if hasattr(v, "__code__")]
        for c in codes:
            for n in sorted(names(c)):
                v = next((getattr(k, n) for k in mods if hasattr(k, n)), None)
                if v is prints.art: src += sorted(inspect.getsource(getattr(prints, t)) for t in texts(c) if callable(getattr(prints, t, None)))
                elif callable(v) and getattr(v, "__module__", "") in {k.__name__ for k in mods} and n not in ("model",): todo.append(v)
                elif isinstance(v, (tuple, float, int, str, list)) or (isinstance(v, dict) and n.isupper() and n not in ("MODELS", "COATS")): src.append(n + repr(v))
    return hashlib.md5("".join(sorted(src)).encode()).hexdigest()[:16]


def upright(me):
    """Each piece turned so most of its edges run along or up: a straight line that's nearly level comes out as stairs."""
    import scipy.sparse as sp; from scipy.sparse.csgraph import connected_components
    n = len(me.loops); u = np.empty(n * 2, np.float32); me.uv_layers["u"].data.foreach_get("uv", u); u = u.reshape(-1, 2).astype(float); v = np.empty(n, np.int32); me.loops.foreach_get("vertex_index", v); k = np.unique(np.concatenate([v[:, None], np.round(u * 1e5).astype(np.int64)], 1), axis=0, return_inverse=True)[1].ravel(); t = k.reshape(-1, 3); m = k.max() + 1
    c = connected_components(sp.coo_matrix((np.ones(len(t) * 2), (np.concatenate([t[:, 0], t[:, 1]]), np.concatenate([t[:, 1], t[:, 2]]))), (m, m)), directed=False)[1][k]; e = (np.roll(u.reshape(-1, 3, 2), -1, 1) - u.reshape(-1, 3, 2)).reshape(-1, 2); l = np.hypot(*e.T); a = np.degrees(np.arctan2(e[:, 1], e[:, 0])) % 90; q = c.max() + 1
    H = np.bincount(c * 180 + (a * 2).astype(int) % 180, l, q * 180).reshape(q, 180); H = H + 0.8 * (np.roll(H, 1, 1) + np.roll(H, -1, 1)); best = (H.argmax(1) + 0.5) / 2; off = (a - best[c] + 45) % 90 - 45; near = (np.abs(off) < 1.3) * l; turn = -np.radians(best + np.bincount(c, off * near, q) / np.maximum(np.bincount(c, near, q), 1e-12))[c]          # (the way most of them go; not the average: that's thrown by the diagonals)
    u = np.stack([u[:, 0] * np.cos(turn) - u[:, 1] * np.sin(turn), u[:, 0] * np.sin(turn) + u[:, 1] * np.cos(turn)], 1); me.uv_layers["u"].data.foreach_set("uv", u.astype(np.float32).ravel())


def one(m, name, folder, quick=False):
    """-> kept in <folder>/<name>.npz"""
    import bpy
    t0 = time.time(); f, how = m.MODELS[name]; bpy.ops.wm.read_factory_settings(use_empty=True); m.COATS.clear(); s = bpy.context.scene; s.render.engine = "CYCLES"; s.cycles.device = "CPU"; s.cycles.use_denoising = False; s.render.threads_mode = "FIXED"; s.render.threads = max(1, 4 // max(1, int(os.environ.get("AT_ONCE", 1))))
    s.world = bpy.data.worlds.new("w"); made = []
    for hi in (True, False):
        m.now.hi = hi; m.now.px = how["px"]; m.now.here = np.eye(4); m.now.parts = []; m.now.fine = 0; m.now.lit = []; m.now.group = m.now.many = 0; m.now.copies = []; m.now.rng = np.random.default_rng(int(hashlib.md5(name.encode()).hexdigest()[:6], 16)); f(); made.append(m.now.parts)
    high, low = made; lit = m.now.lit
    for q in bpy.data.objects: q.select_set(q in high)
    bpy.context.view_layer.objects.active = high[0]
    if len(high) > 1: bpy.ops.object.join()          # (all in one, or finding what's in front of what takes for ever)
    high = [bpy.context.view_layer.objects.active]
    for o in bpy.data.objects: o.select_set(o in low)
    bpy.context.view_layer.objects.active = low[0]
    if len(low) > 1: bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active; me = o.data
    import bmesh
    b = bmesh.new(); b.from_mesh(me); z0 = min(v.co.z for v in b.verts); y1 = max(v.co.y for v in b.verts); gone = []
    for q in b.faces:                      # what's against the wall or on the floor
        c = q.calc_center_median()
        if ("y" in how["cut"] and q.normal.z < -0.99 and c.z < z0 + 0.004) or ("z" in how["cut"] and q.normal.y > 0.99 and c.y > y1 - 0.004): gone.append(q)
    bmesh.ops.delete(b, geom=gone, context="FACES"); bmesh.ops.triangulate(b, faces=b.faces); b.to_mesh(me); b.free(); me.materials.clear(); me.materials.append(bpy.data.materials.new("low")); me.materials[0].use_nodes = True
    t1 = time.time()
    # laid flat
    while me.uv_layers: me.uv_layers.remove(me.uv_layers[0])
    me.uv_layers.new(name="u"); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.smart_project(angle_limit=math.radians(how["angle"]), island_margin=0.0, area_weight=0.0, correct_aspect=False, scale_to_bounds=False); bpy.ops.uv.seams_from_islands(); bpy.ops.uv.unwrap(method="CONFORMAL", margin=0.0); bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.average_islands_scale(); bpy.ops.object.mode_set(mode="OBJECT"); upright(me); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
    def area():
        n = len(me.loops); u = np.empty(n * 2, np.float32); me.uv_layers["u"].data.foreach_get("uv", u); u = u.reshape(-1, 3, 2); v = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get("co", v); v = v.reshape(-1, 3); i = np.empty(n, np.int32); me.loops.foreach_get("vertex_index", i); p = v[i].reshape(-1, 3, 3); d, e = u[:, 1] - u[:, 0], u[:, 2] - u[:, 0]; a = np.abs(d[:, 0] * e[:, 1] - d[:, 1] * e[:, 0]).sum(); return a, np.linalg.norm(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]), axis=1).sum()
    bpy.ops.object.mode_set(mode="OBJECT"); real = area()[1] / 2; px = how["px"] * (0.5 if quick else 1.0); guess = max(32, math.sqrt(real) * px * 1.25); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.pack_islands(rotate=True, rotate_method="CARDINAL", scale=True, margin_method="FRACTION", margin=min(0.02, 2.5 / guess), shape_method="AABB"); bpy.ops.object.mode_set(mode="OBJECT")
    a, p = area(); per = math.sqrt(a / p); size = int(np.clip(math.ceil(px / per / STEP), 2, 128)) * STEP
    t2 = time.time(); took = []
    # and painted
    bk = s.render.bake; bk.use_selected_to_active = True; bk.cage_extrusion = how["reach"]; bk.max_ray_distance = how["reach"] * 2.5; bk.margin = 0; bk.use_clear = True; bk.normal_space = "TANGENT"; pics = {}; lm = me.materials[0]; im = lm.node_tree.nodes.new("ShaderNodeTexImage"); lm.node_tree.nodes.active = im
    for q in bpy.data.objects: q.select_set(False)
    for q in high: q.select_set(True)
    o.select_set(True); bpy.context.view_layer.objects.active = o; mats = {q for h in high for q in h.data.materials if q}
    for what in ("COL", "ORM", "NOR"):
        big = size * TWICE; img = bpy.data.images.new(what, big, big, float_buffer=True, alpha=True); img.colorspace_settings.name = "Non-Color"; im.image = img
        for q in mats: nt = q.node_tree; nt.links.new(nt.nodes[what].outputs[0], next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL").inputs[0])
        s.cycles.samples = 1 if quick else {"COL": 2, "ORM": 3, "NOR": 1}[what]; bpy.ops.object.bake(type="NORMAL" if what == "NOR" else "EMIT", use_selected_to_active=True); a = np.empty(big * big * 4, np.float32); img.pixels.foreach_get(a); a = a.reshape(big, big, 4); w_ = (a[..., 3:] > 0.5).astype(np.float32); a = np.concatenate([a[..., :3] * w_, w_], -1); a = (a * 2 + np.roll(a, 1, 0) + np.roll(a, -1, 0)) / 4; a = (a * 2 + np.roll(a, 1, 1) + np.roll(a, -1, 1)) / 4; h_ = w_.reshape(size, TWICE, size, TWICE).max((1, 3)) > 0; a = a.reshape(size, TWICE, size, TWICE, 4).sum((1, 3)); pics[what] = np.concatenate([a[..., :3] / np.maximum(a[..., 3:], 1e-4), h_[..., None]], -1); bpy.data.images.remove(img); took.append(time.time())
    have = pics["COL"][..., 3] > 0.5
    # the mesh, as the game wants it
    n = len(me.loops); V = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get("co", V); V = V.reshape(-1, 3); i = np.empty(n, np.int32); me.loops.foreach_get("vertex_index", i); N = np.empty(n * 3, np.float32); me.corner_normals.foreach_get("vector", N); N = N.reshape(-1, 3); U = np.empty(n * 2, np.float32); me.uv_layers["u"].data.foreach_get("uv", U); U = U.reshape(-1, 2); P = V[i]; T = np.empty(n // 3, np.int32); me.attributes["group"].data.foreach_get("value", T)
    P = np.stack([P[:, 0], P[:, 2], -P[:, 1]], 1); N = np.stack([N[:, 0], N[:, 2], -N[:, 1]], 1); A = [[P], [N], [U]]
    for g, M in m.now.copies:              # (the others of what there's more of)
        w_ = np.repeat(T == g, 3); R = M[:3, :3]; turn = np.linalg.det(R) < 0; o_ = np.arange(w_.sum()).reshape(-1, 3); o_ = (o_[:, ::-1] if turn else o_).ravel(); q = N[w_] @ np.linalg.inv(R); A[0].append((P[w_] @ R.T + M[:3, 3])[o_]); A[1].append((q / np.maximum(np.linalg.norm(q, axis=1), 1e-9)[:, None])[o_]); A[2].append(U[w_][o_])
    P, N, U = (np.concatenate(q) for q in A); k = np.concatenate([np.round(P * 8192), np.round(N * 64), np.round(U * 8192)], 1).astype(np.int64); _, first, inv = np.unique(k, axis=0, return_index=True, return_inverse=True); F = inv.ravel().reshape(-1, 3); F = F[(F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 0] != F[:, 2])]
    import meshoptimizer as mo
    P, N, U = P[first], N[first], U[first]; less = []; last = F.size; tall = np.ptp(P, 0).max()
    for wrong in (0.004, 0.018):
        to = np.zeros(F.size, np.uint32); c = mo.simplify(to, F.astype(np.uint32).ravel(), np.ascontiguousarray(P, np.float32), target_index_count=0, target_error=min(wrong, tall * 0.06), options=mo.SIMPLIFY_ERROR_ABSOLUTE)
        if c and c < last * 0.85: less.append([wrong * 2.0, to[:c].astype(np.int32)]); last = c
    np.savez_compressed("%s/%s.npz" % (folder, name), P=P, N=N, U=U, F=F.astype(np.int32), less=np.array([q[0] for q in less]), have=have, **{"less%d" % j: q[1] for j, q in enumerate(less)}, **{w: a.astype(np.float16) for w, a in pics.items()}, lit=json.dumps([[q[0].tolist(), *q[1:]] for q in lit]), key=key(m, name) + ("q" if quick else ""))
    print("%-22s %5d triangles (finer: %d), %d px, %.0f%% used, %.0f s" % (name, len(F), sum(len(q.data.polygons) for q in high), size, 100 * have.mean(), time.time() - t0), "(made %.0f, flat %.0f, pictures %s)" % (t1 - t0, t2 - t1, " ".join("%.0f" % (b_ - a_) for a_, b_ in zip([t2] + took, took))), flush=True)


def spread(a, have):
    from scipy import ndimage as nd
    if have.all() or not have.any(): return a
    i = nd.distance_transform_edt(~have, return_distances=False, return_indices=True); return a[i[0], i[1]]


def srgb(x): x = np.clip(x, 0, 1); return np.where(x <= 0.0031308, x * 12.92, 1.055 * np.maximum(x, 1e-8) ** (1 / 2.4) - 0.055)


def pictures(q):
    """-> colour + metal, relief, as numbers 0..1, first row at the bottom"""
    h = q["have"]; c, o, n = (spread(q[w][..., :3].astype(np.float32), h) for w in ("COL", "ORM", "NOR")); v = n * 2 - 1; v /= np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-6); z = np.maximum(v[..., 2:], 0.35); s = np.clip(v[..., :2] / z, -1.2, 1.2)
    return np.concatenate([srgb(c), o[..., 1:2]], -1), np.concatenate([s / 2.4 + 0.5, o[..., :1], o[..., 2:3]], -1)


def islands(q):
    """The pieces a model's picture is made of -> which piece each point's on; [(x0, y0, x1, y1, its texels)]"""
    import scipy.sparse as sp; from scipy.sparse.csgraph import connected_components
    from scipy import ndimage as nd
    from PIL import Image, ImageDraw
    U, F = q["U"].astype(float), q["F"]; k = q["have"].shape[0]; same = np.unique(np.round(U * 65536).astype(np.int64), axis=0, return_inverse=True)[1].ravel(); n = same.max() + 1; t = same[F]
    c = connected_components(sp.coo_matrix((np.ones(len(t) * 2), (np.concatenate([t[:, 0], t[:, 1]]), np.concatenate([t[:, 1], t[:, 2]]))), (n, n)), directed=False)[1][same]; im = Image.new("I", (k, k), 0); d = ImageDraw.Draw(im); P = U * k - 0.5
    for f in F: d.polygon([tuple(P[i]) for i in f], fill=int(c[f[0]]) + 1, outline=int(c[f[0]]) + 1)
    a = np.asarray(im); far, (iy, ix) = nd.distance_transform_edt(a == 0, return_indices=True); a = np.where(far < 2.6, a[iy, ix], 0); out = []
    for i, w in enumerate(nd.find_objects(a, max_label=int(c.max()) + 1)): out.append(None if w is None else (w[1].start, w[0].start, w[1].stop, w[0].stop, a[w] == i + 1))
    return c, out


def fit(parts, w, h, C=4):
    """Lays pieces side by side as tight as they'll go -> where each is, or None. (In squares of C texels: the first place each is clear of the rest.)"""
    from scipy import fft
    W, H = w // C, h // C; full = np.zeros((H, W), np.float32); where = [None] * len(parts); cells = []
    for p in parts:
        m = p[4]; y, x = m.shape; m = np.pad(m, ((0, -y % C), (0, -x % C))); cells.append(m.reshape(m.shape[0] // C, C, m.shape[1] // C, C).any((1, 3)))
    low = 0
    for i in sorted(range(len(parts)), key=lambda i: (-max(cells[i].shape) * min(cells[i].shape) ** 0.5, i)):
        m = cells[i]; b, a = m.shape
        if a > W or b > H: return None
        if m.size <= 40:
            t = np.pad(full.cumsum(0).cumsum(1), ((1, 0), (1, 0))); free = (t[b:, a:] - t[:-b, a:] - t[b:, :-a] + t[:-b, :-a]) < 0.5
        else: s_ = (fft.next_fast_len(H + b), fft.next_fast_len(W + a)); free = fft.irfft2(fft.rfft2(full, s_, workers=4) * np.conj(fft.rfft2(m.astype(np.float32), s_, workers=4)), s_, workers=4)[:H - b + 1, :W - a + 1] < 0.5
        k = int(free.argmax())
        if not free.ravel()[k]: return None
        y, x = divmod(k, free.shape[1]); full[y:y + b, x:x + a] += m; where[i] = (x * C, y * C)
    return where


SIZES = ((512, 512), (1024, 512), (1024, 1024), (1536, 1024), (2048, 1024), (1536, 1536), (2048, 1536), (2048, 2048), (2560, 2048), (3072, 2048), (4096, 2048))


def gather(m, group, folder):
    """All of a group's into one picture, one file of meshes."""
    from PIL import Image
    import zstandard
    names = [n for n, (_, h) in m.MODELS.items() if h["group"] == group]; Q = {n: np.load("%s/%s.npz" % (folder, n), allow_pickle=False) for n in names}; got = {n: islands(Q[n]) for n in names}; parts = [(n, i, *p) for n in names for i, p in enumerate(got[n][1]) if p]; total = sum(p[6].sum() for p in parts); where = None
    for w, h in SIZES:
        if total > w * h * 0.94: continue
        where = fit([p[2:] for p in parts], w, h)
        if where: break
    A = np.zeros((h, w, 4), np.float32); B = np.zeros((h, w, 4), np.float32); full = np.zeros((h, w), bool); move = {n: np.zeros((len(got[n][1]), 2)) for n in names}; last = None; print("%s: %d models, %d x %d, %.0f%% full" % (group, len(names), w, h, 100 * total / (w * h)))
    for p, (x, y) in zip(parts, where):
        if p[0] != last: last = p[0]; a, b = pictures(Q[last])
        x0, y0, x1, y1, k = p[2:]; s_ = np.s_[y:y + y1 - y0, x:x + x1 - x0]; A[s_][k] = a[y0:y1, x0:x1][k]; B[s_][k] = b[y0:y1, x0:x1][k]; full[s_] |= k; move[p[0]][p[1]] = (x - x0, y - y0)
    A, B = spread(A, full), spread(B, full)
    list_, body = [], [[] for _ in range(5)]
    for n in names:
        q = Q[n]; U = (q["U"] * q["have"].shape[0] + move[n][got[n][0]]) / [w, h]; U[:, 1] = 1 - U[:, 1]; F = q["F"][:, ::-1]
        less = [[float(q["less"][j]), int(q["less%d" % j].size)] for j in range(len(q["less"]))]; list_.append(dict(name=n, points=len(q["P"]), corners=int(F.size), less=less)); body[0].append((np.round(q["P"] * 4096) / 4096).astype("<f4").tobytes()); body[1].append((np.round(q["N"] * 64) / 64).astype("<f4").tobytes()); body[2].append((np.round(U * 16384) / 16384).astype("<f4").tobytes()); body[3].append(F.astype("<i4").tobytes()); body[4] += [q["less%d" % j].reshape(-1, 3)[:, ::-1].astype("<i4").tobytes() for j in range(len(less))]
    out = os.path.join(os.path.abspath(os.path.join(HERE, "..", "..")), "places"); head = json.dumps(list_).encode(); import packed
    raw = struct.pack("<I", len(head)) + head; raw += b"\0" * (-len(raw) % 4) + packed.planes(b"".join(body[0])) + packed.planes(b"".join(body[1])) + b"".join(body[2]) + packed.planes(b"".join(body[3])) + packed.planes(b"".join(body[4])); open("%s/m_%s.real" % (out, group), "wb").write(b"RL02" + struct.pack("<I", len(raw)) + zstandard.ZstdCompressor(level=22).compress(raw))
    A[..., 3] = 1 - np.clip(A[..., 3], 0, 1) * 0.5; B[..., 3] = 0.25 + 0.75 * np.clip(B[..., 3], 0, 1)          # (never see-through: what's see-through gets its colour painted over)
    for nm, a in (("", A), ("_relief", B)): Image.fromarray((np.clip(a[::-1], 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save("%s/m_%s%s.png" % (out, group, nm))
    from lighter import lighter; lighter(out, group)
    print("%d triangles, %d KB of meshes, %d + %d KB of pictures" % (sum(q["corners"] for q in list_) // 3, *(os.path.getsize("%s/m_%s%s" % (out, group, e)) // 1024 for e in (".real", ".png", "_relief.png"))))


def look(names, folder, path, turn=0.6, w=400, cols=5, samples=24, eye=None):
    """The plain ones, with their pictures on, as the game will have them: photographed one by one."""
    import bpy; from mathutils import Vector
    from PIL import Image
    shots = []
    for n in names:
        q = np.load("%s/%s.npz" % (folder, n), allow_pickle=False); a, b = pictures(q); k = a.shape[0]; bpy.ops.wm.read_factory_settings(use_empty=True); s = bpy.context.scene; s.render.engine = "CYCLES"; s.cycles.device = "CPU"; s.cycles.samples = samples; s.cycles.use_denoising = True; s.render.threads_mode = "FIXED"; s.render.threads = max(1, 4 // max(1, int(os.environ.get("AT_ONCE", 1))))
        P = q["P"]; me = bpy.data.meshes.new("m"); me.from_pydata(np.stack([P[:, 0], -P[:, 2], P[:, 1]], 1).tolist(), [], q["F"].tolist()); l = me.uv_layers.new(name="u"); l.data.foreach_set("uv", q["U"][q["F"].ravel()].astype(np.float32).ravel()); N = q["N"]; me.polygons.foreach_set("use_smooth", [True] * len(me.polygons)); me.normals_split_custom_set_from_vertices(np.stack([N[:, 0], -N[:, 2], N[:, 1]], 1).tolist()); o = bpy.data.objects.new("m", me); s.collection.objects.link(o)
        def pic(x, col=False): i = bpy.data.images.new("i", k, k, float_buffer=True); i.colorspace_settings.name = "Non-Color"; i.pixels.foreach_set(np.concatenate([x, np.ones((k, k, 1))], -1).astype(np.float32).ravel()); return i
        mt = bpy.data.materials.new("m"); mt.use_nodes = True; nt = mt.node_tree; p = nt.nodes["Principled BSDF"]; me.materials.append(mt); lin = lambda c: np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4); T = lambda x: (lambda t: (setattr(t, "image", pic(x)), t)[1])(nt.nodes.new("ShaderNodeTexImage"))
        nt.links.new(T(lin(a[..., :3]) * b[..., 3:4] ** 0.8).outputs[0], p.inputs["Base Color"]); nt.links.new(T(a[..., 3:].repeat(3, -1)).outputs[0], p.inputs["Metallic"]); nt.links.new(T(b[..., 2:3].repeat(3, -1)).outputs[0], p.inputs["Roughness"]); sl = (b[..., :2] - 0.5) * 2.4; v = np.concatenate([sl, np.ones((k, k, 1))], -1); v /= np.linalg.norm(v, axis=-1, keepdims=True); nm = nt.nodes.new("ShaderNodeNormalMap"); nt.links.new(T(v * 0.5 + 0.5).outputs[0], nm.inputs["Color"]); nt.links.new(nm.outputs[0], p.inputs["Normal"])
        lo, hi = P.min(0), P.max(0); c = (lo + hi) / 2; big = np.linalg.norm(hi - lo)
        for m4, kind, c0, z, col in json.loads(str(q["lit"])): m4 = np.array(m4); (bpy.ops.mesh.primitive_cube_add(size=1) if kind == "box" else bpy.ops.mesh.primitive_uv_sphere_add(radius=0.5)); x = bpy.context.object; g = np.array([[1, 0, 0, 0], [0, 0, -1, 0], [0, 1, 0, 0], [0, 0, 0, 1.0]]); w4 = np.eye(4); w4[:3, 3] = c0; w4[:3, :3] = np.diag(z if len(z) == 3 else [z[0] * 2] * 3); from mathutils import Matrix; x.matrix_world = Matrix((g @ m4 @ w4 @ np.linalg.inv(g)).tolist()); e = bpy.data.materials.new("e"); e.use_nodes = True; e.node_tree.nodes["Principled BSDF"].inputs["Emission Color"].default_value = (*col, 1); e.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 2.0; x.data.materials.append(e)
        bpy.ops.mesh.primitive_plane_add(size=big * 40, location=(0, 0, lo[1] - 0.0005)); fl = bpy.context.object; fm = bpy.data.materials.new("f"); fm.use_nodes = True; fm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.35, 0.34, 0.33, 1); fm.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.6; fl.data.materials.append(fm)
        s.world = bpy.data.worlds.new("w"); s.world.use_nodes = True; s.world.node_tree.nodes["Background"].inputs[0].default_value = (0.75, 0.82, 0.95, 1); s.world.node_tree.nodes["Background"].inputs[1].default_value = 0.55
        for d, e, cl, sz in (((0.7, 0.8, 0.55), 5.0, (1.0, 0.92, 0.80), 0.5), ((-0.9, 0.35, 0.5), 2.0, (0.8, 0.9, 1.0), 1.4)): ld = bpy.data.lights.new("l", "AREA"); ld.energy = e * big * big * 6; ld.color = cl; ld.size = big * sz; lo_ = bpy.data.objects.new("l", ld); s.collection.objects.link(lo_); p_ = c + np.array(d) * big * 1.8; lo_.location = (p_[0], -p_[2], p_[1]); lo_.rotation_euler = (Vector((c[0], -c[2], c[1])) - lo_.location).to_track_quat("-Z", "Y").to_euler()
        cam = bpy.data.cameras.new("c"); cam.lens_unit = "FOV"; cam.angle = math.radians(32); co = bpy.data.objects.new("c", cam); s.collection.objects.link(co); s.camera = co; cam.clip_start = 0.005; d = np.array(eye or (math.sin(turn), 0.42, math.cos(turn))); e = c + d / np.linalg.norm(d) * big * 1.62; co.location = (e[0], -e[2], e[1]); co.rotation_euler = (Vector((c[0], -c[2], c[1])) - co.location).to_track_quat("-Z", "Y").to_euler()
        s.render.resolution_x = s.render.resolution_y = w; s.render.resolution_percentage = 100; s.view_settings.view_transform = "AgX"; s.view_settings.exposure = 0.3; s.render.image_settings.file_format = "PNG"; f = "%s/_shot_%d.png" % (folder, os.getpid()); s.render.filepath = f; bpy.ops.render.render(write_still=True); shots.append(np.asarray(Image.open(f).convert("RGB")).copy()); os.remove(f)
    while len(shots) % cols and len(shots) > cols: shots.append(shots[-1] * 0)
    cols = min(cols, len(shots)); Image.fromarray(np.concatenate([np.concatenate(shots[i:i + cols], 1) for i in range(0, len(shots), cols)])).save(path)


if __name__ == "__main__":
    a = sys.argv[1:]; folder, group = a[0], a[1]; opt = dict(q.split("=", 1) for q in a[2:] if "=" in q); want = [q for q in a[2:] if "=" not in q and q != "quick"]; quick = "quick" in a; os.makedirs(folder, exist_ok=True); m = load(group); every = [n for n, (_, h) in m.MODELS.items() if h["group"] == group]
    if "only" in opt:
        import traceback; bad = 0
        for n in opt["only"].split(","):
            try: one(m, n, folder, quick)
            except Exception: bad = 1; print("!!", n, traceback.format_exc()[-700:], flush=True)
        sys.exit(bad)
    if "shots" in opt: look(opt["shots"].split(","), folder, opt["to"], float(opt.get("turn", 0.6)), int(opt.get("w", 400)), 99, eye=tuple(map(float, opt["eye"].split(","))) if "eye" in opt else None); sys.exit()
    def fresh(n):
        f = "%s/%s.npz" % (folder, n)
        try: return os.path.exists(f) and str(np.load(f)["key"]) == key(m, n) + ("q" if quick else "")
        except Exception: return False
    names = [n for n in every if not want or n in want]; todo = [n for n in names if not fresh(n)]; at_once = min(4, max(1, len(todo))); run = lambda *x: subprocess.Popen([sys.executable, "-W", "ignore", __file__, folder, group, *x] + (["quick"] if quick else []), env={**os.environ, "AT_ONCE": str(at_once)}, stderr=subprocess.STDOUT)
    if todo: bad = [p for p in [run("only=" + ",".join(todo[i::at_once])) for i in range(at_once)] if p.wait()]; print("!! something went wrong") if bad else None
    if "look" in opt:
        from PIL import Image
        at_once = min(4, len(names)); cols = int(opt.get("cols", 5)); more = [q for q in a[2:] if q.split("=")[0] in ("turn", "w", "eye")]; ps = [run("shots=" + ",".join(names[i::at_once]), "to=%s/_part%d.png" % (folder, i), *more) for i in range(at_once)]; [p.wait() for p in ps]; got = [None] * len(names)
        for i in range(at_once): im = np.asarray(Image.open("%s/_part%d.png" % (folder, i))); w = im.shape[0]; [got.__setitem__(i + j * at_once, im[:, j * w:(j + 1) * w]) for j in range(im.shape[1] // w)]
        while len(got) % cols and len(got) > cols: got.append(got[0] * 0)
        cols = min(cols, len(got)); Image.fromarray(np.concatenate([np.concatenate(got[i:i + cols], 1) for i in range(0, len(got), cols)])).save(opt["look"])
    if not want and not quick and not [n for n in every if not fresh(n)]: gather(m, group, folder)
