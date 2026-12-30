"""Small extra pictures: the light on each floor seen from above (so plants stand in the same light), ripples, and fine grain."""
from kit import *
from mathutils.bvhtree import BVHTree
from PIL import Image

PLANS = {   # place: (x0, z0, x1, z1), from height, [(mesh, picture)], the floor's own colour (light = picture / this)
    "train": ((-1.6, -8.2, 1.6, 8.2), 0.30, [("shell", "train_shell")], (0.33, 0.36, 0.31)),
    "pool": ((-4, -19, 4, 3.5), 0.30, [("room", "pool_room")], (0.92, 0.78, 0.72)),
    "terrace": ((-8, -17, 4, 5), 0.20, [("floor", "terrace_floor")], (0.90, 0.74, 0.70)),
    "baths": ((-4, -24, 4, 4), 0.30, [("room", "baths_room")], (0.90, 0.90, 0.87)),
    "arches": ((-13, -10, 11, 10), 0.20, [("floor", "arches_floor")], (0.88, 0.80, 0.74)),
    "cloud": ((-4.6, -4.6, 4.6, 4.6), 0.30, [("room", "cloud_room")], (0.84, 0.77, 0.84)),
}


def plan(name):
    (x0, z0, x1, z1), y, parts, own = PLANS[name]; reset("plan"); bpy.ops.import_scene.gltf(filepath=os.path.join(OUT, name + ".glb"))
    k = 14 if name == "train" else 9; w, h = int((x1 - x0) * k), int((z1 - z0) * k); out = np.zeros((h, w, 3), np.float32); hit = np.zeros((h, w), bool)
    for mesh_name, pic in parts:
        o = [q for q in bpy.data.objects if q.type == "MESH" and q.name.split(".")[0] == mesh_name][0]; me = o.data; me.calc_loop_triangles(); m = o.matrix_world
        vs = [m @ v.co for v in me.vertices]; tris = [tuple(t.vertices) for t in me.loop_triangles]; loops = [tuple(t.loops) for t in me.loop_triangles]; uv = me.uv_layers[0].data
        tree = BVHTree.FromPolygons(vs, tris); img = np.asarray(Image.open(os.path.join(OUT, pic + ".png")).convert("RGB")).astype(np.float32) / 255; n = img.shape[0]
        from mathutils.geometry import barycentric_transform
        for j in range(h):
            for i in range(w):
                p, nn, idx, d = tree.ray_cast(g(x0 + (i + 0.5) / k, y, z0 + (j + 0.5) / k), Vector((0, 0, -1)), y + 0.2)
                if p is None: continue
                a, b, c = (vs[q] for q in tris[idx]); u = [Vector((*uv[q].uv, 0)) for q in loops[idx]]; t = barycentric_transform(p, a, b, c, *u)
                out[j, i] = img[int(np.clip((1 - t.y) * n, 0, n - 1)), int(np.clip(t.x * n, 0, n - 1))]; hit[j, i] = True
    # under furniture and outside: like what's next to it
    for _ in range(60):
        if hit.all(): break
        s = np.zeros_like(out); c = np.zeros((h, w, 1), np.float32)
        for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0)): s += np.roll(out * hit[..., None], (dy, dx), (0, 1)); c += np.roll(hit[..., None].astype(np.float32), (dy, dx), (0, 1))
        new = ~hit & (c[..., 0] > 0); out[new] = (s / np.maximum(c, 1))[new]; hit |= new
    srgb = lambda v: 1.055 * np.array(v) ** (1 / 2.4) - 0.055
    light = out / srgb(own); light = light / max(np.percentile(light.max(-1), 97), 1e-3) * 1.0
    if name == "train": light = 0.42 + 0.62 * light            # (grass stands up into the light of the lamps; it's never as dark as the floor)
    else: light = 0.12 + 0.92 * light
    Image.fromarray((np.clip(light, 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, name + "_plan.png")); print("plan", name, w, h, float(light.mean()), flush=True)


def wave(n, size, lo, hi, tilt, seed):
    """Noise that tiles: random waves between two sizes."""
    rng = np.random.default_rng(seed); f = np.fft.fftfreq(n) * n; fx, fy = np.meshgrid(f, f); r = np.hypot(fx, fy); a = np.where((r >= lo) & (r <= hi), 1.0 / np.maximum(r, 1) ** tilt, 0)
    v = np.fft.ifft2(np.fft.fft2(rng.normal(size=(n, n))) * a).real; return v / v.std()


def ripples():
    n = 256; h = wave(n, 1, 2, 22, 1.5, 4); gx = np.roll(h, -1, 1) - np.roll(h, 1, 1); gy = np.roll(h, -1, 0) - np.roll(h, 1, 0); s = 4.2 * max(gx.std(), gy.std())
    Image.fromarray((np.clip(np.stack([0.5 + gx / s / 1.0, 0.5 + gy / s, 0.5 + h / 8], -1), 0, 1) * 255).astype(np.uint8)).save(OUT + "/ripples.png")


def grain():
    """r: fine plaster / stone; g: grass and earth, blade-like; b: soft clumps"""
    n = 512; r = wave(n, 1, 6, 200, 0.75, 1); f = np.fft.fftfreq(n) * n; fx, fy = np.meshgrid(f, f); rng = np.random.default_rng(2)
    a = np.exp(-((np.hypot(fx, fy) - 46) / 34) ** 2); gg = np.fft.ifft2(np.fft.fft2(rng.normal(size=(n, n))) * a).real; gg = gg / gg.std() * 0.6 + wave(n, 1, 2, 60, 1.0, 5) * 0.6; b = wave(n, 1, 1, 24, 1.5, 6)
    Image.fromarray((np.clip(np.stack([0.5 + r * 0.17, 0.5 + gg * 0.20, 0.5 + b * 0.22], -1), 0, 1) * 255).astype(np.uint8)).save(OUT + "/grain.png")


if __name__ == "__main__":
    for a in sys.argv[1:]:
        if a == "tiles": ripples(); grain(); print("tiles")
        else: plan(a)
