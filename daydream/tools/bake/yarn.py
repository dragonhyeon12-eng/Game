"""String, wire and cable, seen from the side: spun out of single fibres and photographed. For shaders/cord.gdshader.
    python tools/bake/yarn.py          -> places/yarn_relief.png: four rows, each 12 thicknesses long (it goes round and round) and 1.5 high
red, green: which way it slopes (along, across); blue: its shade; alpha: whether there's any of it there
rows: 0 wool, three-ply, with its fluff; 1 wire rope; 2 a cable in rubber; 3 a cloth tape"""
import math, os, sys, tempfile
import bpy
import numpy as np
from PIL import Image
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "places", "yarn_relief.png"); LONG, W, H = 12.0, 1024, 128; q = np.random.default_rng(37); T = np.arange(-0.75, LONG + 0.76, 0.05)


def waves(n=3, size=1.0, lowest=1):          # (comes round to itself every 12)
    k = q.integers(lowest, lowest + 9, n); a = q.uniform(0, 6.28, n); b = q.uniform(0.4, 1, n) * size / n; return lambda x: sum(b[i] * np.sin(math.tau * k[i] * x / LONG + a[i]) for i in range(n))


def strand(P, thick, tint):
    c = bpy.data.curves.new("s", "CURVE"); c.dimensions = "3D"; c.bevel_depth = 1.0; c.bevel_resolution = 1; s = c.splines.new("POLY"); s.points.add(len(P) - 1); s.points.foreach_set("co", np.concatenate([P, np.ones((len(P), 1))], 1).ravel()); s.points.foreach_set("radius", np.broadcast_to(thick, len(P)).astype(float)); s.use_smooth = True
    o = bpy.data.objects.new("s", c); o.color = (tint, tint, tint, 1); bpy.context.collection.objects.link(o)


def wool():
    def ply(k, x): a = math.tau * (x / 3.0 + k / 3); return np.stack([x, 0.262 * np.cos(a) + soft[k][0](x), 0.262 * np.sin(a) + soft[k][1](x)], -1)
    soft = [(waves(3, 0.03), waves(3, 0.03)) for _ in range(3)]
    for k in range(3):
        strand(ply(k, T), 0.19, 0.55)
        for i in range(30):
            wide = 0.205 + q.normal(0, 0.012); w = waves(3, 0.030); f = waves(3, 0.5); a = math.tau * (-T * 11 / 12 * 1.0 + i / 30) + f(T); r_ = wide + w(T); C = ply(k, T); strand(C + np.stack([T * 0, np.cos(a) * r_, np.sin(a) * r_], -1), 0.030 * (1 + waves(2, 0.3)(T)), q.uniform(0.80, 1.0))
    for i in range(430):          # its fluff
        x0 = q.uniform(0, LONG); long = q.uniform(0.25, 1.1); n = 14; t = np.linspace(0, 1, n); a0 = q.uniform(0, 6.28); out = q.uniform(0.02, 0.26) * np.sin(t * math.pi * q.uniform(0.5, 1.0)) ** 1.2; a = a0 + t * q.uniform(-1.6, 1.6); r_ = 0.45 + out; x = x0 + t * long * q.choice([-1, 1]) + 0.05 * np.sin(t * q.uniform(3, 9))
        for d in (-LONG, 0, LONG): strand(np.stack([x + d, np.cos(a) * r_, np.sin(a) * r_], -1), 0.0062, 1.0)


def wire():
    strand(np.stack([T, T * 0, T * 0], -1), 0.20, 0.4)
    for k in range(6):
        a = math.tau * (T / 6.0 + k / 6); C = np.stack([T, 0.325 * np.cos(a), 0.325 * np.sin(a)], -1); strand(C, 0.11, 0.45)
        for i in range(9): b = -math.tau * (T * 5 / 12 * 1.0 + i / 9) ; strand(C + np.stack([T * 0, np.cos(b) * 0.128, np.sin(b) * 0.128], -1), 0.046, q.uniform(0.72, 1.0))


def cable():
    X, A = np.meshgrid(np.linspace(-0.75, LONG + 0.75, 540), np.linspace(0, math.tau, 65)[:-1], indexing="ij"); w, v = waves(4, 0.010), waves(6, 0.006, 6); r_ = 0.5 + w(X) + v(X + A) - 0.02 * (np.abs(((A * 2.0 + 1.0) % math.tau) - 1.2) < 0.16); P = np.stack([X, r_ * np.cos(A), r_ * np.sin(A)], -1); n, m = X.shape
    F = [(i * m + j, i * m + (j + 1) % m, (i + 1) * m + (j + 1) % m, (i + 1) * m + j) for i in range(n - 1) for j in range(m)]; me = bpy.data.meshes.new("c"); me.from_pydata(P.reshape(-1, 3).tolist(), [], F); me.shade_smooth(); me.update(); o = bpy.data.objects.new("c", me); o.color = (0.9, 0.9, 0.9, 1); bpy.context.collection.objects.link(o)
    import bmesh; b = bmesh.new(); b.from_mesh(me); bmesh.ops.recalc_face_normals(b, faces=b.faces); b.to_mesh(me); b.free()


def tape():
    n = 12; k = 14
    for i in range(n * k): x = np.linspace(-0.5, 0.5, 60); s = 1 if i % 2 else -1; strand(np.stack([x * 0 + (i + 0.5) / k + 0.004 * np.sin(x * 30 + i), x * (1 + 0.004 * np.sin(i * 1.7)), 0.020 * s * np.cos((x + 0.5) * 15 * math.pi)], -1), 0.034, q.uniform(0.86, 1.0))
    for j in range(16): y = -0.5 + (j + 0.0) / 15; s = 1 if j % 2 else -1; strand(np.stack([T, T * 0 + y, 0.020 * s * np.cos(T * k * math.pi)], -1), 0.032, q.uniform(0.86, 1.0))


def material(which):
    m = bpy.data.materials.new(which); m.use_nodes = True; t = m.node_tree; t.nodes.clear(); e = t.nodes.new("ShaderNodeEmission"); o = t.nodes.new("ShaderNodeOutputMaterial"); t.links.new(e.outputs[0], o.inputs[0])
    if which == "slope": g = t.nodes.new("ShaderNodeNewGeometry"); a = t.nodes.new("ShaderNodeVectorMath"); a.operation = "MULTIPLY_ADD"; a.inputs[1].default_value = a.inputs[2].default_value = (0.5, 0.5, 0.5); t.links.new(g.outputs["Normal"], a.inputs[0]); t.links.new(a.outputs[0], e.inputs[0])
    else: a = t.nodes.new("ShaderNodeAmbientOcclusion"); a.inputs["Distance"].default_value = 0.30; a.samples = 12; c = t.nodes.new("ShaderNodeObjectInfo"); t.links.new(c.outputs["Color"], a.inputs["Color"]); t.links.new(a.outputs["Color"], e.inputs[0])
    return m


rows = []
for make in (wool, wire, cable, tape):
    bpy.ops.wm.read_factory_settings(use_empty=True); s = bpy.context.scene; s.render.engine = "CYCLES"; s.cycles.device = "CPU"; s.cycles.use_denoising = False; s.render.film_transparent = True; s.render.resolution_x, s.render.resolution_y = W, H; s.view_settings.view_transform = "Raw"; s.render.image_settings.file_format = "PNG"; s.render.image_settings.color_depth = "16"; s.render.image_settings.color_mode = "RGBA"; s.cycles.max_bounces = 0; make()
    c = bpy.data.cameras.new("c"); c.type = "ORTHO"; c.ortho_scale = LONG; o = bpy.data.objects.new("c", c); o.location = (LONG / 2, 0, 5); bpy.context.collection.objects.link(o); s.camera = o; got = []
    for which, n in (("slope", 48), ("shade", 64)):
        m = material(which); s.cycles.samples = n; f = os.path.join(tempfile.gettempdir(), "yarn_%d.png" % os.getpid()); s.render.filepath = f
        for b in bpy.data.objects:
            if b.type in ("CURVE", "MESH"): b.data.materials.clear(); b.data.materials.append(m)
        bpy.ops.render.render(write_still=True); im = bpy.data.images.load(f); im.colorspace_settings.name = "Non-Color"; got.append(np.array(im.pixels[:], np.float32).reshape(H, W, 4)[::-1]); os.remove(f)
    a = got[0][..., 3]; n = got[0][..., :3] * 2 - 1; n /= np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-4); sh = got[1][..., 0]; body = a > 0.9; sh = sh / sh[body].mean() * 0.62; print(make.__name__, "%.2f of it there; shade %.2f..%.2f" % (body.mean(), np.percentile(sh[body], 2), np.percentile(sh[body], 98)), flush=True)
    d = np.stack([n[..., 0], n[..., 1], sh], 2); import scipy.ndimage as nd; i = nd.distance_transform_edt(a < 0.05, return_indices=True, return_distances=False); d = d[i[0], i[1]]          # (what's behind the edges goes on past them)
    rows.append(np.concatenate([d[..., :2] * 0.5 + 0.5, np.clip(d[..., 2:], 0, 1), a[..., None]], 2))
Image.fromarray((np.clip(np.concatenate(rows), 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(OUT); print(os.path.getsize(OUT) // 1024, "KB")
