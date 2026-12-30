"""What stands outside, photographed once: places/trees.png (eight things that grow or were built, each in its own square, cut out) and
places/meadow.png (a square of real grass seen from above, that repeats).      python tools/bake/outside.py [trees|meadow]"""
from kit import *
from kit import _obj
from PIL import Image
from scipy.ndimage import gaussian_filter, distance_transform_edt
rng = np.random.default_rng(12)


def leafy(name, colour, through=0.5):
    """Leaves: some light comes through, and no two are the same green."""
    m = mat(name, colour, 0.6); nt = m.node_tree; b = nt.nodes["Principled BSDF"]; col = b.inputs["Base Color"].links[0].from_socket
    info = nt.nodes.new("ShaderNodeNewGeometry"); ramp = nt.nodes.new("ShaderNodeHueSaturation"); r = nt.nodes.new("ShaderNodeMapRange"); r.inputs["To Min"].default_value = 0.62; r.inputs["To Max"].default_value = 1.35
    nt.links.new(info.outputs["Random Per Island"], r.inputs["Value"]); nt.links.new(col, ramp.inputs["Color"]); nt.links.new(r.outputs[0], ramp.inputs["Value"])
    h = nt.nodes.new("ShaderNodeMapRange"); h.inputs["To Min"].default_value = 0.475; h.inputs["To Max"].default_value = 0.515; nt.links.new(info.outputs["Random Per Island"], h.inputs["Value"]); nt.links.new(h.outputs[0], ramp.inputs["Hue"])
    nt.links.new(ramp.outputs[0], b.inputs["Base Color"]); t = nt.nodes.new("ShaderNodeBsdfTranslucent"); nt.links.new(ramp.outputs[0], t.inputs["Color"])
    mix = nt.nodes.new("ShaderNodeMixShader"); mix.inputs[0].default_value = through * 0.6; out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL"); nt.links.new(b.outputs[0], mix.inputs[1]); nt.links.new(t.outputs[0], mix.inputs[2]); nt.links.new(mix.outputs[0], out.inputs[0]); return m


def quads(c, size, m, long=1.6, up=None):
    """A leaf at each of `c`."""
    n = len(c); a = rng.normal(size=(n, 3)); a /= np.linalg.norm(a, axis=1)[:, None]
    if up is not None: a = a * 0.6 + up; a /= np.linalg.norm(a, axis=1)[:, None]
    b = rng.normal(size=(n, 3)); b -= a * (a * b).sum(1)[:, None]; b /= np.linalg.norm(b, axis=1)[:, None]; s = (size * rng.uniform(0.6, 1.3, n))[:, None]
    v = np.stack([c - a * s * long * 0.5, c + b * s * 0.5, c + a * s * long * 0.5, c - b * s * 0.5], 1).reshape(-1, 3)
    me = bpy.data.meshes.new("leaves"); me.from_pydata([g(*q) for q in v], [], [(4 * i, 4 * i + 1, 4 * i + 2, 4 * i + 3) for i in range(n)]); me.update(); return _obj("leaves", me, m, "x")


def tree(at, high, wide, bark, leaf, n, size, bare=0.25, shape="round", clumps=46):
    """A trunk, and a limb out to each of a lot of small heaps of leaves, with sky between them."""
    x0, _, z0 = at; lean = rng.normal() * 0.025; mid = (bare + 1.0) * 0.5; heaps = []
    on = lambda t: np.array((x0 + lean * high * t + math.sin(t * 5.0 + x0) * 0.012 * high, high * t, z0 + math.sin(t * 4.0 + 1.0 + x0) * 0.01 * high))
    for i in range(clumps):
        if shape == "cone":
            t = bare + (0.985 - bare) * (i + 0.5) / clumps; r = wide * (1.0 - (t - bare) / (1.0 - bare)) ** 0.85 * rng.uniform(0.78, 1.08); a = i * 2.39996
            for k in (0.35, 0.68, 0.95): p = on(t); heaps.append((p + (math.cos(a) * r * k, -r * k * 0.30, math.sin(a) * r * k), high * 0.034 * (1.3 - k * 0.5) * (1.15 - t * 0.5), 0.55))
            continue
        d = rng.normal(size=3); d /= np.linalg.norm(d); k = rng.uniform(0.05, 1.0) ** 0.42; h = d[1] * k; low = 1.0 if h > 0 else 0.80
        rr = wide * (1.0 + 0.22 * math.sin(math.atan2(d[2], d[0]) * 3.0 + x0)) * (1.0 if shape == "round" else 1.0 - 0.35 * h); c = on(mid); r = high * rng.uniform(0.050, 0.095) * (1.25 - k * 0.45) * (1.0 if shape == "round" else 0.72)
        heaps.append((np.array((c[0] + d[0] * k * rr, high * (mid + h * (1.0 - bare) * 0.5 * low) - r * 0.3, c[2] + d[2] * k * rr)), r, 0.92))
    for i in range(8): a, b = on(i / 8 * 0.92), on((i + 1) / 8 * 0.92); tube([tuple(a), tuple(b)], high * 0.021 * (1.22 - i * 0.14) * (1.10 if i == 0 else 1.0), bark, "x", 8)
    if shape != "cone":
        for p, r, _ in heaps:
            t = max(bare * 0.8, min(0.88, p[1] / high - 0.10 - rng.random() * 0.14)); a = on(t); m = (a + p) / 2 + (0, -0.05 * high * rng.random(), 0); tube([tuple(a), tuple(m)], high * 0.0062, bark, "x", 5); tube([tuple(m), tuple(p)], high * 0.0036, bark, "x", 5)
    w = np.array([r ** 2 for _, r, _ in heaps]); which = rng.choice(len(heaps), n, p=w / w.sum()); d = rng.normal(size=(n, 3)); d /= np.linalg.norm(d, axis=1)[:, None]; k = np.abs(rng.normal(size=n)) * 0.60 if shape != "cone" else rng.random(n) ** 0.28 * (1.0 + (rng.random(n) < 0.10) * rng.random(n) * 0.40)
    c = np.array([heaps[i][0] for i in which]) + d * (k * np.array([heaps[i][1] for i in which]))[:, None] * np.array([(1.25, heaps[i][2], 1.25) for i in which]); quads(c, size, leaf)


def grass(x0, x1, z0, z1, n, high, m):
    c = np.stack([rng.uniform(x0, x1, n), np.zeros(n), rng.uniform(z0, z1, n)], 1); d = rng.normal(size=(n, 3)) * 0.33; d[:, 1] = 1; h = (high * rng.uniform(0.5, 1.2, n))[:, None]; s = rng.normal(size=(n, 3)); s[:, 1] = 0; s /= np.linalg.norm(s, axis=1)[:, None]; w = high * 0.022
    v = np.stack([c - s * w, c + s * w, c + d * h * 0.6 + s * w * 0.7, c + d * h * 0.6 - s * w * 0.7, c + d * h + s * d[:, :1] * h * 0.3], 1).reshape(-1, 3); f = []
    for i in range(n): k = 5 * i; f += [(k, k + 1, k + 2, k + 3), (k + 3, k + 2, k + 4)]
    me = bpy.data.meshes.new("grass"); me.from_pydata([g(*q) for q in v], [], f); me.update(); return _obj("grass", me, m, "x")




def shoot(path, at, up, size, wide, samples):
    s = bpy.context.scene; cd = bpy.data.cameras.new("c"); cd.type = "ORTHO"; cd.ortho_scale = wide; cd.clip_end = 45.0; c = bpy.data.objects.new("c", cd); bpy.context.collection.objects.link(c); s.camera = c; c.matrix_world = Matrix.Translation(g(*at)) @ up
    s.render.resolution_x, s.render.resolution_y = size; s.render.film_transparent = True; s.cycles.samples = samples; s.render.image_settings.file_format = "OPEN_EXR"; s.render.image_settings.color_mode = "RGBA"; s.render.filepath = path; s.view_settings.view_transform = "Raw"; bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(path); a = np.array(im.pixels[:], np.float32).reshape(size[1], size[0], 4)[::-1]; os.remove(path); return a


def trees():
    """Side by side, 12 m to a square, the sun from the left and in front, and photographed straight on."""
    reset("trees", 96); S = 12.0; X = lambda k: (k + 0.5) * S
    bark = mat("bark", (0.42, 0.35, 0.29), 0.9, noise=0.35, noise_scale=6.0); pale = mat("birch", (0.80, 0.77, 0.72), 0.8, noise=0.5, noise_scale=5.0)
    g1 = leafy("g1", (0.40, 0.52, 0.18)); g2 = leafy("g2", (0.47, 0.57, 0.20)); g3 = leafy("g3", (0.28, 0.40, 0.18), 0.2); g4 = leafy("g4", (0.54, 0.62, 0.26)); straw = leafy("straw", (0.62, 0.62, 0.32))
    row = lambda r: r * 60.0                                              # (the second row stands well behind and is photographed by itself)
    tree((X(0), 0, row(0)), 11.0, 4.2, bark, g1, 96000, 0.115, 0.20, "round", 130); tree((X(1), 0, row(0)), 8.6, 3.5, bark, g2, 76000, 0.105, 0.16, "round", 105)
    tree((X(2), 0, row(0)), 11.6, 1.15, bark, g2, 64000, 0.095, 0.07, "tall", 130); tree((X(3), 0, row(0)), 11.7, 2.7, bark, g3, 95000, 0.075, 0.06, "cone", 95)
    for i in range(11): x = X(0) - 5.4 + i * 1.08 + rng.normal() * 0.2; h = rng.uniform(1.5, 3.1); c = rng.normal(size=(3600, 3)); c /= np.linalg.norm(c, axis=1)[:, None]; c *= (rng.random(3600) ** 0.35)[:, None]; quads(c * (0.95, h * 0.5, 0.8) + (x, h * 0.48, row(1) + rng.normal() * 0.4), 0.13, (g1, g3, g2)[i % 3])
    grass(X(0) - 5.9, X(0) + 5.9, row(1) + 0.4, row(1) + 1.6, 2600, 0.55, straw)
    for i, x in enumerate((-3.4, -0.4, 2.9)): tree((X(1) + x, 0, row(1) + i * 0.6), (5.0, 6.4, 4.3)[i], (1.6, 2.0, 1.5)[i], bark, (g4, g1, g2)[i], 32000, 0.10, 0.14, "round", 60)
    # a farmhouse with a barn, some way off
    wall = mat("farm", (0.90, 0.86, 0.78), 0.8, noise=0.08); red = mat("tile", (0.66, 0.38, 0.30), 0.8, noise=0.2, noise_scale=3.0); dark = mat("dk", (0.22, 0.24, 0.28), 0.4); wood = mat("barn", (0.56, 0.40, 0.32), 0.9, noise=0.2, noise_scale=3.0)
    for x, w, h, d, m, e in ((-2.6, 4.6, 2.5, 3.6, wall, 1.7), (2.9, 4.0, 2.0, 3.4, wood, 1.9)):
        cx, z = X(2) + x, row(1); box((cx, h * 0.5, z), (w, h, d), m, "x"); mesh("r", [(cx - w / 2 - .25, h - .1, z + d / 2 + .3), (cx + w / 2 + .25, h - .1, z + d / 2 + .3), (cx + w / 2 + .25, h + e, z), (cx - w / 2 - .25, h + e, z), (cx - w / 2 - .25, h - .1, z - d / 2 - .3), (cx + w / 2 + .25, h - .1, z - d / 2 - .3)], [(0, 1, 2, 3), (3, 2, 5, 4)], red, "x")
        for i in range(3): box((cx - w * 0.3 + i * w * 0.3, h * 0.52, z + d / 2 + 0.01), (0.55, 0.95 if i != 1 else 1.7, 0.05), dark, "x")
    box((X(2) - 3.4, 4.3, row(1) - 0.3), (0.5, 1.3, 0.5), red, "x"); quads(rng.normal(size=(5000, 3)) * (0.9, 0.42, 0.4) + (X(2) + 0.3, 0.7, row(1) + 2.3), 0.13, g1); grass(X(2) - 5.8, X(2) + 5.8, row(1) + 2.4, row(1) + 3.4, 2600, 0.5, straw)
    tree((X(3), 0, row(1)), 10.6, 2.5, pale, g4, 40000, 0.09, 0.20, "round", 100)
    sky((0.50, 0.66, 0.92), (0.86, 0.90, 0.96), (0.42, 0.46, 0.28), 1.0); sun((0.62, -0.60, -0.52), 5.0, (1.0, 0.91, 0.74), 1.0)
    out = np.zeros((1024, 2048, 4), np.float32)
    for r in range(2): out[r * 512:(r + 1) * 512] = shoot("/tmp/claude-0/s/097019246255/scratchpad/dd/trees_%d.exr" % r, (2 * S, 6.0 - 0.10, row(r) + 25.0), Matrix.Rotation(math.radians(90), 4, "X"), (2048, 512), 4 * S, 24 if "try" in sys.argv else 80)
    a = np.clip(out[..., 3], 0, 1); c = tone(out[..., :3] / np.maximum(a, 1e-3)[..., None], 1.15); i = distance_transform_edt(a < 0.5, return_distances=False, return_indices=True); near = c[i[0], i[1]]; c = np.where((a < 0.5)[..., None], near, c)      # (no dark edge when it's made smaller)
    Image.fromarray((np.dstack([c, a]).clip(0, 1) * 255 + 0.5).astype(np.uint8)).save(OUT + "/trees.png" if "try" not in sys.argv else sys.argv[-1], optimize=True); print("trees", os.path.getsize(OUT + "/trees.png") // 1024, "KB", flush=True)


def meadow():
    """Two metres by two, from above; what sticks out on one side comes in again on the other."""
    reset("meadow", 96); S = 2.0; soil = mat("soil", (0.24, 0.25, 0.12), 0.95, noise=0.3, noise_scale=9.0); box((0, -0.02, 0), (6, 0.02, 6), soil, "x")
    ms = [leafy("m%d" % i, c, 0.35) for i, c in enumerate(((0.36, 0.50, 0.15), (0.45, 0.57, 0.20), (0.30, 0.44, 0.16), (0.60, 0.60, 0.32)))]; objs = []
    for m, n, h in zip(ms, (30000, 17000, 14000, 3400), (0.13, 0.17, 0.09, 0.20)): objs.append(grass(-1, 1, -1, 1, n, h, m))
    c = np.stack([rng.uniform(-1, 1, 5200), rng.uniform(0.03, 0.10, 5200), rng.uniform(-1, 1, 5200)], 1); objs.append(quads(c + np.sin(c[:, [2, 0, 0]] * 9) * (0.05, 0, 0.05), 0.026, ms[2], 1.0, np.array((0.0, 0.0, 0.0))))
    for o in list(objs):
        for i in (-1, 0, 1):
            for j in (-1, 0, 1):
                if i or j: q = o.copy(); q.location = (i * S, j * S, 0); bpy.context.collection.objects.link(q)
    sky((0.60, 0.72, 0.95), (0.90, 0.92, 0.96), (0.3, 0.3, 0.2), 1.2); sun((-0.55, -0.72, -0.42), 4.0, (1.0, 0.92, 0.76), 1.0)
    a = tone(shoot("/tmp/claude-0/s/097019246255/scratchpad/dd/meadow.exr", (0, 4, 0), Matrix.Identity(4), (1024, 1024), S, 128)[..., :3], 1.3)
    a = a / np.stack([gaussian_filter(a[..., k], 150, mode="wrap") for k in range(3)], -1) * a.mean((0, 1)); m = a.mean((0, 1)); g_ = a.mean(-1, keepdims=True); a = g_ + (a - g_) * 0.6; a = 0.5 + (a / a.mean((0, 1)) * 0.5 - 0.5) * 0.46                    # (its mean is the middle grey, so that it can be laid over any colour)
    Image.fromarray((a.clip(0, 1) * 255 + 0.5).astype(np.uint8)).save(OUT + "/meadow.png", optimize=True); print("meadow", m.round(3), a.std((0, 1)).round(3), os.path.getsize(OUT + "/meadow.png") // 1024, "KB", flush=True)


if __name__ == "__main__":
    if "meadow" not in sys.argv: trees()
    if "trees" not in sys.argv: meadow()
