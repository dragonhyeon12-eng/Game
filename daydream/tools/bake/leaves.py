"""The sheet all the bigger plants are drawn with: eight sprays, each modelled leaf by leaf and photographed flat, in even light.
    python tools/bake/leaves.py            -> places/leaves.png (4 across, 2 down: a tree's, a slim-leaved tree's, a box hedge's, ivy; blossom, something that hangs, a fern, a bramble in flower)
Colour is how light or dark a leaf is of its own kind (0.5: as it comes); what colour that is, the game says. Blossom has its own."""
import math, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Matrix, Vector
OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "places")); SIDE = 512
rng = np.random.default_rng(8)


def outline(kind, t):
    """Half the width of a leaf, `t` of the way along it."""
    if kind == "broad": return 0.36 * np.sin(math.pi * t ** 0.78) ** 0.9 * (1 + 0.05 * np.abs(np.sin(t * 38)))
    if kind == "fern": return 0.10 * (1 - t) ** 0.6 * (0.8 + 0.2 * np.abs(np.sin(t * 30)))
    if kind == "slim": return 0.135 * np.sin(math.pi * t ** 0.85) ** 0.8
    if kind == "box": return 0.30 * np.sin(math.pi * np.clip(t, 0, 1) ** 1.1) ** 0.6
    if kind == "petal": return 0.42 * np.sin(math.pi * t ** 1.5) ** 0.7
    return 0.3 * np.sin(math.pi * t)


class Sheet:
    def __init__(s): s.V, s.F, s.C, s.U = [], [], [], []
    def add(s, P, F, c, U): n = sum(len(v) for v in s.V); s.V.append(np.asarray(P, float)); s.F += [tuple(int(i) + n for i in f) for f in F]; s.C.append(np.broadcast_to(np.asarray(c, float), (len(P), 3))); s.U.append(np.asarray(U, float))
    def leaf(s, at, a, l, kind, c, up=0.0, lean=0.0, curl=0.25, fold=0.35):
        """at: where it starts; a: which way it points, on the sheet; up: how far it rises off it; lean: turned about its length."""
        if kind == "ivy":
            n = 40; q = np.linspace(-math.pi, math.pi, n, endpoint=False); r = 0.30 + 0.20 * np.abs(np.cos(q * 2.5)) ** 1.6 * (1 + 0.35 * np.cos(q)); r = np.where(np.abs(q) > 2.7, 0.10 + (math.pi - np.abs(q)) * 0.3, r); P = np.stack([0.30 + r * np.cos(q), r * np.sin(q), -0.10 * r ** 2], -1); P = np.concatenate([[[0.30, 0, 0.0]], P]); F = [(0, i + 1, (i + 1) % n + 1) for i in range(n)]; U = np.stack([P[:, 0], P[:, 1]], -1)
        else:
            m = 14; t = np.linspace(0, 1, m); w = outline(kind, t); X = np.stack([t] * 5, 1); Y = np.stack([-w, -w * 0.5, 0 * w, w * 0.5, w], 1); Z = np.abs(Y) * fold - curl * X ** 2; P = np.stack([X, Y, Z], -1).reshape(-1, 3); F = [(i * 5 + j, i * 5 + j + 1, (i + 1) * 5 + j + 1, (i + 1) * 5 + j) for i in range(m - 1) for j in range(4)]; U = P[:, :2].copy()
        R = Matrix.Rotation(a, 3, "Z") @ Matrix.Rotation(-up, 3, "Y") @ Matrix.Rotation(lean, 3, "X"); s.add(P * l @ np.array(R).T + np.asarray(at, float), F, c, U if kind != "petal" else U + 9)
    def stem(s, pts, r, c):
        pts = np.asarray(pts, float); T = np.gradient(pts, axis=0); T /= np.maximum(np.linalg.norm(T, axis=1, keepdims=True), 1e-9); a = np.stack([-T[:, 1], T[:, 0], 0 * T[:, 0]], -1); r = np.linspace(r, r * 0.4, len(pts))[:, None]; b = np.array([0, 0, 1.0]); P = np.stack([pts - a * r, pts + b * r, pts + a * r], 1).reshape(-1, 3); F = [(i * 3 + j, i * 3 + j + 1, i * 3 + j + 4, i * 3 + j + 3) for i in range(len(pts) - 1) for j in range(2)]; s.add(P, F, c, np.full((len(P), 2), 20.0))


def curve(a, ang, l, bend, n=9, z=0.0):
    p = [np.array([a[0], a[1], z])]; 
    for i in range(n - 1): ang += bend / (n - 1); p.append(p[-1] + np.array([math.cos(ang), math.sin(ang), 0.0]) * l / (n - 1))
    return np.array(p), ang


def tone(lo=0.36, hi=0.66): v = rng.uniform(lo, hi); return np.array([v * rng.uniform(0.97, 1.07), v, v * rng.uniform(0.88, 1.0)])
WOOD = (0.30, 0.24, 0.17)


def spray(k):
    s = Sheet()
    if k in (0, 1, 4):                     # a twig with side twigs (0..1 both ways)
        kind = ["broad", "slim", None, None, "broad"][k]; size = [0.17, 0.23, 0, 0, 0.145][k]; main, _ = curve((0.5, 0.01), math.pi / 2, 0.72, rng.uniform(-0.2, 0.2), 12); s.stem(main, 0.010, WOOD); twigs = [(main, 1.0)]
        for i, t in enumerate((2, 3, 4, 5, 6, 7, 8, 9)): side = 1 if i % 2 else -1; q, _ = curve(main[t], math.pi / 2 - side * rng.uniform(0.7, 1.05), (0.44 - t * 0.026) * rng.uniform(0.85, 1.1), side * rng.uniform(0.1, 0.5), 7, 0.01 * i); s.stem(q, 0.006, WOOD); twigs.append((q, 0.95))
        for q, big in twigs:
            d = np.diff(q, axis=0); 
            for i in range(1, len(q)):
                for side in (-1, 1):
                    if rng.random() < 0.12: continue
                    a = math.atan2(d[i - 1][1], d[i - 1][0]) + side * rng.uniform(0.5, 1.15); s.leaf(q[i] + [0, 0, rng.uniform(0.0, 0.10)], a, size * big * rng.uniform(0.7, 1.15), kind, tone(), rng.uniform(-0.3, 0.6), rng.uniform(-0.5, 0.5))
            a = math.atan2(d[-1][1], d[-1][0]); s.leaf(q[-1] + [0, 0, 0.05], a, size * big, kind, tone(0.5, 0.72), 0.2)
        if k == 4:
            for i in range(26):                # five petals, and a middle
                q, _ = twigs[rng.integers(0, len(twigs))]; c = q[rng.integers(2, len(q))] + [rng.uniform(-0.05, 0.05), rng.uniform(-0.05, 0.05), 0.16 + rng.uniform(0, 0.08)]; r = rng.uniform(0.045, 0.062); a0 = rng.uniform(0, 6); pale = rng.uniform(0.88, 1.0); tilt = rng.uniform(-0.3, 0.3)
                for j in range(5): s.leaf(c, a0 + j * 1.2566, r, "petal", (2.0 + 0.98 * pale, 0.86 * pale, 0.92 * pale), 0.35 + tilt * math.cos(j), 0.0, 0.1, 0.2)
                s.leaf(c + [0, 0, 0.012], a0, r * 0.35, "box", (2.95, 0.80, 0.42), 1.2); s.leaf(c + [0, 0, 0.012], a0 + 3, r * 0.35, "box", (2.90, 0.74, 0.36), 1.2)
    elif k == 2:                           # clipped: small leaves, thick as anything
        for i in range(620):
            a, r = rng.uniform(0, 2 * math.pi), 0.46 * math.sqrt(rng.uniform(0, 1)); c = np.array([0.5 + r * math.cos(a) * rng.uniform(0.9, 1.05), 0.5 + r * math.sin(a), rng.uniform(0, 0.24) * (1 - r)]); s.leaf(c, rng.uniform(0, 6.28), rng.uniform(0.065, 0.105), "box", tone(0.30, 0.70), rng.uniform(-0.2, 1.0), rng.uniform(-0.7, 0.7))
    elif k == 3:                           # ivy, all overlapping, pointing down
        for q0 in range(9):
            q, _ = curve((rng.uniform(0.2, 0.8), 0.98), -math.pi / 2 + rng.uniform(-0.5, 0.5), rng.uniform(0.6, 0.95), rng.uniform(-0.8, 0.8), 12, 0.004 * q0); q[:, 0] = np.clip(q[:, 0], 0.16, 0.84); q[:, 1] = np.clip(q[:, 1], 0.17, 0.99); s.stem(q, 0.006, WOOD)
            for i in range(1, 12): s.leaf(q[i] + [rng.uniform(-0.05, 0.05), 0.02, rng.uniform(0.01, 0.16)], -math.pi / 2 + rng.uniform(-0.9, 0.9), rng.uniform(0.11, 0.19), "ivy", tone(0.34, 0.68), rng.uniform(-0.35, 0.35), rng.uniform(-0.3, 0.3))
    elif k == 5:                           # strands, hanging
        for q0 in range(5):
            q, _ = curve((0.14 + q0 * 0.18 + rng.uniform(-0.03, 0.03), 0.99), -math.pi / 2, rng.uniform(0.62, 0.97), rng.uniform(-0.35, 0.35), 16, 0.01 * q0); s.stem(q, 0.005, WOOD)
            for i in range(1, 16):
                for side in (-1, 1): s.leaf(q[i], -math.pi / 2 + side * rng.uniform(0.3, 1.0), rng.uniform(0.055, 0.10) * (1.15 - i * 0.035), "broad", tone(), rng.uniform(-0.2, 0.5), rng.uniform(-0.4, 0.4))
    elif k == 6:                           # a fern: one frond, with fronds
        q, _ = curve((0.5, 0.01), math.pi / 2, 0.94, 0.25, 34); s.stem(q, 0.008, (0.34, 0.36, 0.20)); d = np.gradient(q, axis=0)
        for i in range(3, 34):
            t = i / 33; l = 0.34 * math.sin(math.pi * min(t * 0.88 + 0.12, 1)) ** 0.75 + 0.015; a = math.atan2(d[i][1], d[i][0])
            for side in (-1, 1): s.leaf(q[i], a + side * (1.30 - t * 0.5), l, "fern", tone(0.42, 0.60), 0.08, side * 0.3, 0.18, 0.5)
    else:                                  # long blades, arching over, with seed heads
        for i in range(46):
            a = math.pi / 2 + rng.normal(0, 0.26); q, _ = curve((0.5 + rng.uniform(-0.09, 0.09), 0.0), a, rng.uniform(0.55, 0.95), (math.pi / 2 - a) * -1.3 + rng.uniform(-0.3, 0.3), 14, rng.uniform(0, 0.1)); q[:, 0] = 0.5 + (q[:, 0] - 0.5) * min(1.0, 0.46 / max(np.abs(q[:, 0] - 0.5).max(), 0.01)); w = np.sin(np.linspace(0.35, math.pi, 14)) * rng.uniform(0.006, 0.012); T = np.gradient(q, axis=0); T /= np.maximum(np.linalg.norm(T, axis=1, keepdims=True), 1e-9); n = np.stack([-T[:, 1], T[:, 0], 0 * T[:, 0]], -1); P = np.stack([q - n * w[:, None], q + n * w[:, None]], 1).reshape(-1, 3); s.add(P, [(j * 2, j * 2 + 1, j * 2 + 3, j * 2 + 2) for j in range(13)], tone(0.38, 0.68), np.full((28, 2), 20.0))
            if i % 6 == 0:
                for j in range(9, 14): [s.leaf(q[j], math.atan2(T[j][1], T[j][0]) + z * 0.5, 0.045, "slim", (0.74, 0.66, 0.44), 0.2) for z in (-1, 1)]
    return s


def shoot(k):
    s = spray(k); bpy.ops.wm.read_factory_settings(use_empty=True); c = bpy.context.scene; c.render.engine = "CYCLES"; c.cycles.device = "CPU"; c.cycles.samples = 110; c.cycles.use_denoising = False; c.render.film_transparent = True; c.view_settings.view_transform = "Raw"; w = c.world = bpy.data.worlds.new("w"); w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (0.80, 0.80, 0.80, 1)
    V, C, U = (np.concatenate(q) for q in (s.V, s.C, s.U)); me = bpy.data.meshes.new("m"); me.from_pydata(V.tolist(), [], s.F); a = me.color_attributes.new("col", "FLOAT_COLOR", "POINT"); a.data.foreach_set("color", np.concatenate([C, np.ones((len(C), 1))], 1).astype(np.float32).ravel()); u = me.attributes.new("u", "FLOAT_VECTOR", "POINT"); u.data.foreach_set("vector", np.concatenate([U, np.zeros((len(U), 1))], 1).astype(np.float32).ravel())
    for p in me.polygons: p.use_smooth = True
    me.update(); o = bpy.data.objects.new("m", me); bpy.context.collection.objects.link(o)
    m = bpy.data.materials.new("m"); m.use_nodes = True; nt = m.node_tree; n = nt.nodes; b = n["Principled BSDF"]; col = n.new("ShaderNodeVertexColor"); col.layer_name = "col"; at = n.new("ShaderNodeAttribute"); at.attribute_name = "u"; sep = n.new("ShaderNodeSeparateXYZ"); nt.links.new(at.outputs["Vector"], sep.inputs[0])
    def math_(op, x, y=None, z=None):
        q = n.new("ShaderNodeMath"); q.operation = op
        for i, v in enumerate((x, y, z)):
            if v is None: continue
            if isinstance(v, (int, float)): q.inputs[i].default_value = v
            else: nt.links.new(v, q.inputs[i])
        return q.outputs[0]
    ay = math_("ABSOLUTE", sep.outputs[1]); rib = math_("SMOOTH_MIN", math_("DIVIDE", ay, 0.022), 1.0, 0.2); veins = math_("ABSOLUTE", math_("SINE", math_("MULTIPLY", math_("SUBTRACT", sep.outputs[0], math_("MULTIPLY", ay, 0.8)), 34.0))); veins = math_("MINIMUM", math_("MULTIPLY", veins, 3.0), 1.0); veins = math_("ADD", math_("MULTIPLY", veins, 0.12), 0.88); mul = math_("MULTIPLY", veins, math_("SUBTRACT", 1.22, math_("MULTIPLY", rib, 0.22)))
    # (a petal says so by being 2 brighter in red)
    sc = n.new("ShaderNodeSeparateColor"); nt.links.new(col.outputs[0], sc.inputs[0]); pet = math_("GREATER_THAN", sc.outputs[0], 1.5); red = math_("SUBTRACT", sc.outputs[0], math_("MULTIPLY", pet, 2.0)); mul = math_("ADD", math_("MULTIPLY", mul, math_("SUBTRACT", 1.0, pet)), pet); cc = n.new("ShaderNodeCombineColor")
    for i, q in enumerate((red, sc.outputs[1], sc.outputs[2])): nt.links.new(math_("MULTIPLY", q, mul), cc.inputs[i])
    nt.links.new(cc.outputs[0], b.inputs["Base Color"]); b.inputs["Roughness"].default_value = 0.7; b.inputs["Specular IOR Level"].default_value = 0.1; tr = n.new("ShaderNodeBsdfTranslucent"); nt.links.new(cc.outputs[0], tr.inputs[0]); mx = n.new("ShaderNodeMixShader"); mx.inputs[0].default_value = 0.25; nt.links.new(b.outputs[0], mx.inputs[1]); nt.links.new(tr.outputs[0], mx.inputs[2]); nt.links.new(mx.outputs[0], n["Material Output"].inputs[0]); me.materials.append(m)
    l = bpy.data.lights.new("l", "SUN"); l.energy = 1.1; l.angle = 0.6; lo = bpy.data.objects.new("l", l); lo.rotation_euler = (0.5, -0.5, 0); bpy.context.collection.objects.link(lo)
    cam = bpy.data.cameras.new("c"); cam.type = "ORTHO"; cam.ortho_scale = 1.0; co = bpy.data.objects.new("c", cam); co.location = (0.5, 0.5, 5); bpy.context.collection.objects.link(co); c.camera = co; c.render.resolution_x = c.render.resolution_y = SIDE; c.render.image_settings.file_format = "OPEN_EXR"; c.render.image_settings.color_mode = "RGBA"; f = "/tmp/spray_%d.exr" % os.getpid(); c.render.filepath = f; bpy.ops.render.render(write_still=True); img = bpy.data.images.load(f); a = np.empty(SIDE * SIDE * 4, np.float32); img.pixels.foreach_get(a); os.remove(f); return a.reshape(SIDE, SIDE, 4)[::-1].copy()


def main():
    only = [int(q) for q in sys.argv[1:]]
    from PIL import Image; from scipy import ndimage as nd
    old = os.path.join(OUT, "leaves.png"); sheet = np.asarray(Image.open(old), np.float32) / 255 if only else np.zeros((SIDE * 2, SIDE * 4, 4), np.float32); sheet = sheet.copy()
    for k in only or range(8):
        rng.bit_generator.state = np.random.default_rng(20 + k).bit_generator.state
        a = shoot(k); al = a[..., 3]; e = 6; al[:e] *= (k in (3, 5)); al[-e:] *= (k in (0, 1, 4, 6, 7)); al[:, :e] = 0; al[:, -e:] = 0; c = a[..., :3] / np.maximum(al[..., None], 1e-3); solid = al > 0.6; i = nd.distance_transform_edt(~solid, return_distances=False, return_indices=True); c = c[i[0], i[1]]
        if k != 4: c *= 0.5 / c[solid].mean()
        else: green = solid & (c[..., 0] < c[..., 1] * 1.05); c = np.where((c[..., 0] < c[..., 1] * 1.05)[..., None], c * (0.5 / c[green].mean()), c)
        sheet[(k // 4) * SIDE:(k // 4 + 1) * SIDE, (k % 4) * SIDE:(k % 4 + 1) * SIDE] = np.concatenate([np.clip(c, 0, 1), al[..., None]], -1); print(k, "%.0f%% leaf" % (solid.mean() * 100), flush=True)
    Image.fromarray((np.clip(sheet, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(OUT, "leaves.png"), optimize=True)


if __name__ == "__main__": main()
