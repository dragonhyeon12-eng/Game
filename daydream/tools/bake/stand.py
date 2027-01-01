"""Models in a place: which stands where (Build.put), being in the way of the light, and how much light falls on each of their points.
What tools/bake/shelf.py made is in places/m_<group>.real, once; places/<place>_models.real has where they are, and their light."""
import glob, json, os, struct, sys, time
import numpy as np
import packed
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "places")
_all, _of = {}, {}


class Shape: __slots__ = ("P", "N", "U", "F", "less", "col", "group", "near", "T", "B", "name")


def shelf():
    """name -> its mesh"""
    if _all: return _all
    from PIL import Image
    import zstandard
    for f in sorted(glob.glob(OUT + "/m_*.real")):
        g = os.path.basename(f)[2:-5]; raw = zstandard.ZstdDecompressor().decompress(open(f, "rb").read()[8:]); h = struct.unpack("<I", raw[:4])[0]; list_ = json.loads(raw[4:4 + h].decode()); at = 4 + h; at += (4 - at % 4) % 4; n = sum(q["points"] for q in list_); c = sum(q["corners"] for q in list_); l = sum(w for q in list_ for _, w in q["less"]); part = []
        for size, plane in ((n * 12, 1), (n * 12, 1), (n * 8, 0), (c * 4, 1), (l * 4, 1)): q = raw[at:at + size]; at += size; part.append(packed.planes(q, True) if plane else q)
        P, N, U = np.frombuffer(part[0], "<f4").reshape(-1, 3), np.frombuffer(part[1], "<f4").reshape(-1, 3), np.frombuffer(part[2], "<f4").reshape(-1, 2); F, L = np.frombuffer(part[3], "<i4").reshape(-1, 3), np.frombuffer(part[4], "<i4").reshape(-1, 3); im = Image.open("%s/m_%s.png" % (OUT, g)).convert("RGB"); im = im.resize((im.width // 8, im.height // 8), Image.BOX); im = np.asarray(im) / 255.0; a = b = d = 0
        for q in list_:
            s = Shape(); s.name, s.group = q["name"], g; s.P, s.N, s.U = (x[a:a + q["points"]].astype(float) for x in (P, N, U)); s.F = F[b:b + q["corners"] // 3][:, ::-1]; a += q["points"]; b += q["corners"] // 3; s.less = []
            for _, w in q["less"]: s.less.append(L[d:d + w // 3][:, ::-1]); d += w // 3
            s.col = im[np.clip((s.U[:, 1] * im.shape[0]).astype(int), 0, im.shape[0] - 1), np.clip((s.U[:, 0] * im.shape[1]).astype(int), 0, im.shape[1] - 1)]; _ways(s); _all[s.name] = s
    return _all


def _ways(s):
    """Which way its picture runs at each point, and which points are next to which."""
    import scipy.sparse as sp
    P, U, F = s.P, s.U * [1, -1], s.F; e1, e2 = P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]; u1, u2 = U[F[:, 1]] - U[F[:, 0]], U[F[:, 2]] - U[F[:, 0]]; d = u1[:, 0] * u2[:, 1] - u1[:, 1] * u2[:, 0]; g = np.sign(d)[:, None]; T, B = (e1 * u2[:, 1:] - e2 * u1[:, 1:]) * g, (e2 * u1[:, :1] - e1 * u2[:, :1]) * g; t, b = np.zeros_like(P), np.zeros_like(P)
    for k in range(3): np.add.at(t, F[:, k], T); np.add.at(b, F[:, k], B)
    t -= s.N * (t * s.N).sum(1, keepdims=True); l = np.linalg.norm(t, axis=1, keepdims=True); alt = np.cross(s.N, np.where(np.abs(s.N[:, 1:2]) < 0.9, [[0, 1.0, 0]], [[1.0, 0, 0]])); t = np.where(l > 1e-9, t / np.maximum(l, 1e-12), alt / np.maximum(np.linalg.norm(alt, axis=1, keepdims=True), 1e-9)); c = np.cross(s.N, t); s.T, s.B = t, c * np.where((c * b).sum(1, keepdims=True) < 0, -1, 1)
    n = len(P); i = np.concatenate([F[:, 0], F[:, 1], F[:, 2]]); j = np.concatenate([F[:, 1], F[:, 2], F[:, 0]]); same = np.unique(np.round(P * 2048).astype(int), axis=0, return_inverse=True)[1].ravel(); o = np.argsort(same, kind="stable"); a_, b_ = o[:-1][same[o[1:]] == same[o[:-1]]], o[1:][same[o[1:]] == same[o[:-1]]]; i = np.concatenate([i, j, a_, b_]); j = np.concatenate([j, i[:len(j)], b_, a_]); w = np.clip((s.N[i] * s.N[j]).sum(1) * 1.6 - 0.5, 0.02, 1) / (np.linalg.norm(P[i] - P[j], axis=1) + 0.02); s.near = sp.csr_matrix((w, (i, j)), (n, n))


def pick(models, f): return [q for q in models if f(q[3])]


def in_the_way(L, name, items, where=None, level=0):
    """As one mesh, in their usual colours."""
    if not items: return None
    from real import Patch, PLAIN
    parts = []
    for n, m, tint, t in items: s = shelf()[n]; a = (where or {}).get(t.name, t.at[t.show]) @ m if where is not False else m; F = s.less[0] if s.less and level else s.F; p = Patch(s.P, s.N, s.U, s.U * 0, F, 1, 1, np.clip(s.col * tint, 0, 1), PLAIN); parts.append((a, p))
    return L.mesh(name, parts, False)


def dots(L, name, items, where=None):
    """A speck by every point, facing the way it does: how light it is there. -> (object, how many)"""
    if not items: return None
    bpy = L.bpy; V, M = [], []
    for n, m, tint, t in items:
        s = shelf()[n]; a = (where or {}).get(t.name, t.at[t.show]) @ m; R = a[:3, :3]; big = abs(np.linalg.det(R)) ** (1 / 3); N = s.N @ np.linalg.inv(R); N /= np.linalg.norm(N, axis=1, keepdims=True); T, B = s.T @ R.T, s.B @ R.T; T /= np.maximum(np.linalg.norm(T, axis=1, keepdims=True), 1e-9); B /= np.maximum(np.linalg.norm(B, axis=1, keepdims=True), 1e-9); c = s.P @ R.T + a[:3, 3] + N * 0.004; h = 0.0016; q = np.stack([c - T * h - B * h, c + T * h - B * h, c + T * h + B * h, c - T * h + B * h], 1); turn = (np.cross(T, B) * N).sum(1) < 0; uv = np.tile(np.array([[0, 0], [1, 0], [1, 1], [0, 1.0]]), (len(c), 1, 1)); q[turn] = q[turn][:, ::-1]; uv[turn] = uv[turn][:, ::-1]; V.append(q); M.append(uv)
    V, M = np.concatenate(V), np.concatenate(M); n = len(V); size = int(np.ceil(np.sqrt(n))); me = bpy.data.meshes.new(name); W = V.reshape(-1, 3); me.vertices.add(n * 4); me.vertices.foreach_set("co", np.stack([W[:, 0], -W[:, 2], W[:, 1]], 1).astype(np.float32).ravel()); me.loops.add(n * 4); me.loops.foreach_set("vertex_index", np.arange(n * 4, dtype=np.int32)); me.polygons.add(n); me.polygons.foreach_set("loop_start", np.arange(0, n * 4, 4, dtype=np.int32)); me.materials.append(L.mat(99))
    c = me.color_attributes.new("col", "FLOAT_COLOR", "POINT"); c.data.foreach_set("color", np.full(n * 16, 0.8, np.float32)); k = np.arange(n); at = np.stack([k % size, k // size], 1)[:, None] + 0.5 + (M - 0.5) * 0.92
    for nm, q in (("m", M), ("light", at / size)): l = me.uv_layers.new(name=nm); l.data.foreach_set("uv", q.astype(np.float32).ravel())
    me.update(); me.validate(); o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o); me.uv_layers["light"].active = True; me.uv_layers["light"].active_render = True; o.hide_render = True
    for q in ("camera", "diffuse", "glossy", "transmission", "shadow", "volume_scatter"): setattr(o, "visible_" + q, False)
    return o, n, size


def bake(L, samples, seed=0):
    """-> how much light falls on every point of every model, part by part. (Each time round is kept till all of it's done: cut off, it goes on from there.)"""
    at = getattr(L, "passes", None); out = []
    if at:
        L.nth = getattr(L, "nth", -1) + 1; at = "%s_%02d_%d_%d.npy" % (at, L.nth, samples, seed)
        if os.path.exists(at): a = np.load(at); print("pass %d: had it" % L.nth, flush=True); return a
    for i, d in enumerate(L.specks):
        if d is None: continue
        o, n, size = d; o.hide_render = False; was = L.size; L.size = size; a = L.bake(samples, seed, only=(i, o)); L.size = was; o.hide_render = True; out.append(a.reshape(-1, 3)[:n])
    out = np.concatenate(out)
    if at: np.save(at + ".new.npy", out); os.replace(at + ".new.npy", at); print("pass %d: %s" % (L.nth, time.strftime("%H:%M", time.gmtime())), flush=True)
    return out


def light(L, b, how, name):
    """Works it out, and writes places/<name>_models.real."""
    items = [q for l in L.standing for q in l]
    if not items: return
    import hashlib, glob; f = "%s/%s_.py" % (os.path.dirname(os.path.abspath(__file__)), name); key = hashlib.md5((open(f).read() if os.path.exists(f) else "").encode() + repr([(q[0], np.round(q[1], 4).tolist()) for q in items]).encode()).hexdigest()[:8]; L.passes = "%s/%s_pass_%s" % (how.get("keep", "/tmp"), name, key)
    size, allof = worked(L, items, how); np.savez_compressed("%s/%s_dots.npz" % (how.get("keep", "/tmp"), name), light=allof.astype(np.float16)); write(b, items, size, allof, how, name); [os.remove(q) for q in glob.glob(L.passes + "_*.npy")]; L.passes = None


def worked(L, items, how):
    """-> where each one's points start, and for every point: its light, which way that comes from, and what each lamp adds"""
    t = time.time(); samples = int(os.environ.get("DOTS", how.get("dots", 160))); L.lean(None); only = L.specks; full = [0]; size = np.cumsum([0] + [len(shelf()[q[0]].P) for q in items]); bad = L.buried(dots=True) > 0.30; A, B = bake(L, samples, 11), bake(L, samples, 12); E = (A + B) / 2; lean = np.zeros((len(E), 2))
    for k, a in enumerate(((1, 0), (0, 1))):
        two = []
        for d in (1, -1): L.lean((a[0] * d, a[1] * d)); two.append(bake(L, samples, 13 + k).mean(-1))
        s = two[0] + two[1]; lean[:, k] = np.where(s > 1e-4, (two[0] - two[1]) / np.maximum(s, 1e-4), 0) * 1.732
    L.lean(None); extra = []
    if "lamps" in how: extra = lamps(L, how)
    allof = np.concatenate([E, lean] + ([extra] if len(extra) else []), 1); speck = np.abs(A - B).mean(1) / 2
    for i, q in enumerate(items):          # (what's inside something else goes by what's next to it; and the speckle's evened out)
        s = shelf()[q[0]]; a, z = size[i], size[i + 1]; x = allof[a:z]; no = bad[a:z]; W = s.near; w = (~no).astype(float); cur = x * w[:, None]
        for _ in range(60):
            todo = w == 0
            if not todo.any() or not w.any(): break
            den = W @ (w > 0); num = W @ cur; hit = todo & (den > 0)
            if not hit.any(): break
            cur[hit] = num[hit] / den[hit][:, None]; w[hit] = 1
        if w.any() and (w == 0).any(): cur[w == 0] = cur[w > 0].mean(0)
        v = speck[a:z] * 1.3 + 0.012; g = cur[:, :3].mean(1); den = np.asarray(W.sum(1)).ravel() + 1e-9
        for _ in range(2): m = (W @ cur) / den[:, None]; far = np.abs(m[:, :3].mean(1) - g); k = (0.55 * np.exp(-(far / (v * 2.5)) ** 2))[:, None]; cur = cur * (1 - k) + m * k; cur[:, 3:5] = cur[:, 3:5] * 0.5 + m[:, 3:5] * 0.5; g = cur[:, :3].mean(1)
        low = 0.16 * np.median(g); cur[:, :3] += np.maximum(low - g, 0)[:, None]; allof[a:z] = cur
    print("%d models, %d points: %.0f s; about %.2f; %.1f%% inside something" % (len(items), len(E), time.time() - t, np.median(E.mean(1)), 100 * bad.mean()), flush=True); return size, allof


def more(L, b, how, name, only, tape):
    """Lamps that were thought of after everything else was worked out: only they are, and put with the rest."""
    items = [q for l in L.standing for q in l]; size = np.cumsum([0] + [len(shelf()[q[0]].P) for q in items]); allof = np.load("%s/%s_dots.npz" % (tape, name))["light"].astype(np.float32); assert len(allof) == size[-1], (len(allof), size[-1])
    L.lean(None); bad = L.buried(dots=True) > 0.30; new = lamps(L, how, only); allof = np.concatenate([allof, np.zeros((len(allof), max(0, 5 + max(only) + 1 - allof.shape[1])), np.float32)], 1)
    for i, q in enumerate(items):
        s = shelf()[q[0]]; a, z = size[i], size[i + 1]; no = bad[a:z]; W = s.near; w = (~no).astype(float); cur = new[a:z] * w[:, None]
        for _ in range(60):
            todo = w == 0
            if not todo.any() or not w.any(): break
            den = W @ (w > 0); num = W @ cur; hit = todo & (den > 0)
            if not hit.any(): break
            cur[hit] = num[hit] / den[hit][:, None]; w[hit] = 1
        if w.any() and (w == 0).any(): cur[w == 0] = cur[w > 0].mean(0)
        for _ in range(2): cur = 0.5 * cur + 0.5 * (W @ cur) / (np.asarray(W.sum(1)).ravel() + 1e-9)[:, None]
        allof[a:z, [5 + k for k in only]] = cur
    np.savez_compressed("%s/%s_dots.npz" % (tape, name), light=allof.astype(np.float16)); write(b, items, size, allof, how, name)


def lamps(L, how, only=None):
    import bpy; world, L.scene.world = L.scene.world, None; off = [o for o in bpy.data.objects if o.type == "LIGHT"] + L.lamps; out = []
    for o in off: o.hide_render = True
    for i, q in enumerate(how["lamps"]):
        if only is not None and i not in only: continue
        made = lamp_on(q); out.append(bake(L, 60, 30 + i).mean(-1)); [bpy.data.objects.remove(o) for o in made]; L.scene.world = None
    L.scene.world = world
    for o in off: o.hide_render = False
    return np.stack(out, 1)


def lamp_on(q):
    """(the same as in place.py: where, how big, how strong, and which way if it isn't down)"""
    import bpy, math
    made = []
    if callable(q): return q()
    for p, wide, power, *way in q if type(q) is list else [q]:
        d = bpy.data.lights.new("one", "AREA" if type(wide) is tuple else "POINT"); d.energy = power * math.pi
        if type(wide) is tuple: d.shape = "RECTANGLE"; d.size, d.size_y = wide
        else: d.shadow_soft_size = wide
        o = bpy.data.objects.new("one", d); bpy.context.collection.objects.link(o); o.location = (p[0], -p[2], p[1]); made.append(o)
        if way: from mathutils import Vector; w = way[0]; o.rotation_euler = Vector((w[0], -w[2], w[1])).to_track_quat("-Z", "Y").to_euler()
    return made


def write(b, items, size, light_, how, name):
    import zstandard
    cells = {}; cell = getattr(b, "cell", 24.0)
    for i, (n, m, tint, t) in enumerate(items):
        s = shelf()[n]; c = s.P.mean(0) @ m[:3, :3].T + m[:3, 3]; big = np.linalg.norm(np.ptp(s.P, 0)) * abs(np.linalg.det(m[:3, :3])) ** (1 / 3); sort = "tiny" if big < 0.42 else "small" if big < 1.5 else ""
        cells.setdefault((t.name, s.group, (0, 0) if t.own else (int(c[0] // cell), int(c[2] // cell)), sort, "" if t.own else b.where(c)), []).append(i)
    head, C, U, X = [], [], [], []; up = how["up"]; more = light_.shape[1] > 5
    for (thing, group, _, sort, part), l in cells.items():
        q = dict(name=thing, group=group, items=[[items[i][0], [round(float(v), 5) for v in items[i][1][:3].ravel()]] for i in l], points=int(sum(size[i + 1] - size[i] for i in l)))
        if sort: q[sort] = 1
        if part: q["part"] = part
        head.append(q)
        for i in l:
            v = light_[size[i]:size[i + 1]]; c = np.sqrt(np.clip(v[:, :3] * up, 0, 4) / 4); C.append(np.concatenate([np.round(c * 255) / 255, np.ones((len(c), 1))], 1)); h = np.clip(np.round(np.array(items[i][2]) * 48), 0, 63); lean = np.round((np.clip(v[:, 3:5], -1.2, 1.2) / 2.4 + 0.5) * 60 + 2) / 64; U.append(np.stack([lean[:, 0] + 2 * (h[0] + 64 * h[1]), lean[:, 1] + 2 * h[2]], 1))
            if more: X.append((np.sqrt(np.clip(v[:, 5:13], 0, 4) / 4) * 255 + 0.5).astype(np.uint8))
    h = json.dumps(dict(cells=head, lamps=2 * int(more))).encode(); raw = struct.pack("<I", len(h)) + h; raw += b"\0" * (-len(raw) % 4) + np.concatenate(C).astype("<f4").tobytes() + np.concatenate(U).astype("<f4").tobytes()
    if more: x = np.concatenate(X); x = np.concatenate([x, np.zeros((len(x), 8 - x.shape[1]), np.uint8)], 1); x = x.astype(np.float32); raw += (x[:, ::2] + 256 * x[:, 1::2]).astype("<f4").tobytes()          # (two to a number)
    f = "%s/%s_models.real" % (OUT, name); open(f, "wb").write(b"RL02" + struct.pack("<I", len(raw)) + zstandard.ZstdCompressor(level=22).compress(raw)); print("%s: %d meshes, %d triangles, %d KB" % (os.path.basename(f), len(head), sum(len(shelf()[q[0]].F) for q in items), os.path.getsize(f) // 1024), flush=True)
