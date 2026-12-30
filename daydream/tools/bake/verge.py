"""THE WIRES: a road, a mown green slope, a concrete wall, a drain, and a telegraph pole with nothing on it. Yet."""
from kit import *

R = (-60.0, -90.0, 40.0, 40.0)
RW = 7.0                             # the road: x 0..RW
PIPE_Z = -13.0


def slope(x, z):
    d = np.clip(-x - 1.1, 0, None)
    rise = 8.5 * (1 - np.exp(-(d / 13.0) ** 1.35)) * (0.62 + 0.38 * np.clip((-z + 10) / 40.0, 0, 1)) + fbm(x, z, 17.0, 5) * 0.5 * np.clip(d / 8, 0, 1)
    right = np.clip(x - RW - 1.0, 0, None); far = -0.25 * (1 - np.exp(-right / 3.0)) + fbm(x, z, 22.0, 8) * 0.7 * np.clip(right / 14, 0, 1)
    h = np.where(x < 3, rise, far) + 0.12
    h = np.where((x > -0.32) & (x < RW + 0.32), -0.35, h)
    # behind the wall the ground comes level with its top; the drain's hollow
    behind = (z < PIPE_Z - 1.0) & (x < -0.7)
    h = np.where(behind, np.maximum(h, wall_top(z) - 0.10 + np.clip(d - 0.5, 0, None) * 0.10), h)
    h = h + 1.45 * np.exp(-((x + 3.7) / 1.45) ** 2 - ((z - (PIPE_Z + 0.1)) / 2.0) ** 2)
    hol = np.exp(-(((x + 1.0) / 1.25) ** 6 + ((z - (PIPE_Z + 0.4)) / 1.75) ** 6)); return h * (1 - hol) + (-0.34) * hol


def wall_top(z): return 1.35 + np.clip((PIPE_Z - 1.0 - z) / 26.0, 0, 1) * 2.9


def cut(o, quad):
    """Take a clean piece out of the ground: four corners (x, z), going round. The grid is far too coarse to follow a wall."""
    q = [Vector((x, -z)) for x, z in quad]; mid = sum(q, Vector((0, 0))) / 4; bm = bmesh.new(); bm.from_mesh(o.data)
    near = lambda f: (f.calc_center_median().xy - mid).length < 3.6
    for a, b in zip(q, q[1:] + q[:1]):
        d = b - a; fs = [f for f in bm.faces if near(f)]; bmesh.ops.bisect_plane(bm, geom=list({e for f in fs for e in f.edges}) + fs + list({v for f in fs for v in f.verts}), plane_co=(a.x, a.y, 0), plane_no=Vector((d.y, -d.x, 0)).normalized())
    def inside(p):
        k = [(b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x) for a, b in zip(q, q[1:] + q[:1])]; return all(v > 0 for v in k) or all(v < 0 for v in k)
    dead = [f for f in bm.faces if inside(f.calc_center_median())]; assert dead; bmesh.ops.delete(bm, geom=dead, context="FACES"); bm.to_mesh(o.data); bm.free(); print("cut", len(dead), "faces out of the ground")


def pole(at, m, metal, glassy, group, rot=0.0):
    x, y, z = at; lathe([(0.0, -0.5), (0.17, -0.5), (0.15, 2.0), (0.105, 9.4), (0.0, 9.45)], at, m, group, 12, 0.7)
    n0 = set(bpy.data.objects)
    for h, l in ((8.7, 2.5), (7.7, 2.0)):
        box((0, h, 0.10), (l, 0.13, 0.10), m, group, 0.01, 0.9)
        for s in (-1, 1):
            tube([(s * l * 0.32, h, 0.12), (0, h - 0.6, 0.10)], 0.018, metal, group, 6, 0.6)
            for k in (0.46, 0.27): lathe([(0.0, 0.06), (0.028, 0.06), (0.035, 0.12), (0.02, 0.15), (0.034, 0.18), (0.0, 0.22)], (s * l * k, h, 0.10), glassy, group, 10)
    from cloud import place
    place(set(bpy.data.objects) - n0, at, rot)


def build(state=0):
    grass = mat("grass", (0.47, 0.66, 0.10), 0.95, noise=0.20, noise_scale=0.35)
    tar = mat("tar", (0.36, 0.38, 0.41), 0.9, noise=0.22, noise_scale=1.3); seal = mat("seal", (0.20, 0.21, 0.24), 0.6)
    conc = mat("conc", (0.86, 0.87, 0.88), 0.85, noise=0.10, noise_scale=0.8); kerb = mat("kerb", (0.80, 0.72, 0.60), 0.9, noise=0.16, noise_scale=1.2)
    dark = mat("dark", (0.03, 0.03, 0.03), 0.9); rust = mat("rust", (0.45, 0.30, 0.20), 0.9, noise=0.3, noise_scale=5.0)
    timber = mat("timber", (0.20, 0.16, 0.14), 0.95, noise=0.25, noise_scale=4.0); metal = mat("metal", (0.35, 0.36, 0.38), 0.5); glassy = mat("ins", (0.55, 0.62, 0.62), 0.3)
    cut(terrain(slope, *R, 0.625, grass, "ground", "verge"), [(-2.10, PIPE_Z - 1.09), (-0.33, PIPE_Z - 1.09), (-0.33, PIPE_Z + 1.86), (-2.10, PIPE_Z + 1.49)])
    z0, z1 = R[1], R[3]
    box((RW * 0.5, -0.06, (z0 + z1) * 0.5), (RW, 0.1, z1 - z0), tar, "road")
    # cracks, sealed with fresh tar
    rng = np.random.default_rng(6)
    for i in range(34):
        x, z = rng.uniform(0.4, RW - 0.4), rng.uniform(-60, 20); a = rng.uniform(0, 6.28); pts = []
        for k in range(rng.integers(18, 48)): pts.append((float(np.clip(x, 0.15, RW - 0.15)), -0.008, z)); a += rng.normal() * 0.30; x += math.cos(a) * 0.13; z += math.sin(a) * 0.13
        for p, q in zip(pts, pts[1:]):
            d = np.array((q[0] - p[0], 0, q[2] - p[2])); l = np.linalg.norm(d) + 1e-6; n = np.array((-d[2], 0, d[0])) / l * (0.012 + 0.008 * math.sin(p[0] * 7.0 + p[2] * 5.0)); e = d / l * 0.010
            mesh("crack", [tuple(np.array(p) - n - e), tuple(np.array(p) + n - e), tuple(np.array(q) + n + e), tuple(np.array(q) - n + e)], [(0, 1, 2, 3)], seal, "road", 0.7)
    for i in range(int((z1 - z0) / 3)):
        z = z0 + 1.5 + i * 3.0
        for x in (-0.16, RW + 0.16): box((x, 0.0, z), (0.32, 0.30, 2.985), kerb, "road", 0.03, 0.9)
    # an iron lid, two drains by the kerb, a patch where someone dug the road up and put it back
    iron = mat("metalplate", (0.30, 0.30, 0.32), 0.6, noise=0.2, noise_scale=9.0)
    for cx, cz in ((2.0, -3.6), (4.9, -26.0)):
        lathe([(0.0, 0.0), (0.33, 0.0), (0.33, 0.004), (0.0, 0.004)], (cx, -0.0095, cz), iron, "road", 32, 1.6); lathe([(0.35, 0.0), (0.42, 0.0), (0.42, 0.005), (0.35, 0.005)], (cx, -0.0095, cz), iron, "road", 32, 1.4)
        for i in range(-3, 4):
            for j in range(-3, 4):
                if math.hypot(i, j) < 3.4: box((cx + i * 0.085, -0.004, cz + j * 0.085), (0.055, 0.006, 0.022) if (i + j) % 2 else (0.022, 0.006, 0.055), iron, "road", density=1.6)
    for cz in (-9.0, -32.0, 6.0):
        for k in range(9): box((RW - 0.22, -0.006, cz - 0.24 + k * 0.06), (0.34, 0.012, 0.030), iron, "road", 0.003, 1.4)
        box((RW - 0.22, -0.0095, cz), (0.36, 0.002, 0.54), dark, "road", density=0.6)
    box((3.1, -0.0105, -13.5), (1.7, 0.006, 3.4), mat("tar2", (0.29, 0.31, 0.34), 0.9, noise=0.2, noise_scale=3.0), "road")
    # the wall, in slabs, its top rising with the hill; the drain where it starts
    a0 = PIPE_Z - 1.0
    for i in range(18):
        za, zb = a0 - i * 3.4, a0 - (i + 1) * 3.4 + 0.02; ya, yb = float(wall_top(np.array(za))), float(wall_top(np.array(zb))); xa, xb = -0.62, -0.34
        v = [(xa, -0.3, za), (xb, -0.3, za), (xb, ya, za), (xa, ya, za), (xa, -0.3, zb), (xb, -0.3, zb), (xb, yb, zb), (xa, yb, zb)]
        tube([((xa + xb) * 0.5, ya + 0.01, za - 0.02), ((xa + xb) * 0.5, yb + 0.01, zb + 0.02)], 0.03, conc, "road", 6, 0.6)
        for u in (0.25, 0.75): box((xb, 0.45, za + (zb - za) * u), (0.012, 0.055, 0.055), dark, "road", 0.004)
        mesh("slab", v, [(0, 1, 2, 3), (4, 7, 6, 5), (1, 5, 6, 2), (0, 3, 7, 4), (3, 2, 6, 7)], conc, "road")
    # the drain faces the road: a back wall with a round hole, a sloping wing, a floor
    sheet([(-0.1, -0.3), (2.4, -0.3), (2.4, 1.05), (-0.1, 1.28)], [[(1.15 + math.cos(math.tau * k / 40) * 0.56, 0.40 + math.sin(math.tau * k / 40) * 0.56) for k in range(40)]], 0.25, (-2.1, 0, PIPE_Z - 1.0), "x", conc, "road")
    v = [(-2.0, -0.3, PIPE_Z + 1.4), (-0.34, -0.3, PIPE_Z + 1.75), (-0.34, 0.16, PIPE_Z + 1.75), (-2.0, 1.02, PIPE_Z + 1.4)]; v += [(p[0], p[1], p[2] + 0.22) for p in v]
    mesh("wing", v, [(3, 2, 1, 0), (4, 5, 6, 7), (2, 3, 7, 6), (0, 4, 7, 3), (1, 2, 6, 5)], conc, "road")
    box((-1.215, 0.42, PIPE_Z - 1.09), (1.77, 1.86, 0.24), conc, "road"); box((-1.15, -0.27, PIPE_Z + 0.42), (1.95, 0.1, 3.14), conc, "road"); box((-0.33, -0.12, PIPE_Z + 0.42), (0.06, 0.32, 3.14), conc, "road")
    n = 40; v = [(x, 0.40 + math.sin(math.tau * k / n) * 0.575, PIPE_Z + 0.15 + math.cos(math.tau * k / n) * 0.575) for x in (-2.0, -3.6) for k in range(n)]
    o = mesh("pipe", v, [(k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n)], rust, "road", 1.8, True); o.data.flip_normals()
    tube([(-1.972, 0.40 + math.sin(math.tau * k / n) * 0.585, PIPE_Z + 0.15 + math.cos(math.tau * k / n) * 0.585) for k in range(n)], 0.032, rust, "road", 8, 1.4, closed=True)       # its iron collar
    o = mesh("end", [(-3.55, -0.3, PIPE_Z - 0.6), (-3.55, -0.3, PIPE_Z + 0.9), (-3.55, 1.1, PIPE_Z + 0.9), (-3.55, 1.1, PIPE_Z - 0.6)], [(3, 2, 1, 0)], dark, "road", 0.6)
    P = [(-4.2, -34.0), (-9.5, 6.0), (-3.0, -80.0)]
    for x, z in P: pole((x, float(slope(np.array([x]), np.array([z]))[0]), z), timber, metal, glassy, "road", 0.0)
    # a bus-stop bench across the road, for sitting under the wires
    for h, d, t in ((0.45, 0.0, (0.42, 0.05, 1.7)), (0.80, 0.21, (0.04, 0.30, 1.7))): box((RW + 1.3 + d, h + 0.02, -20.0), t, mat("slat", (0.70, 0.54, 0.38), 0.8, noise=0.2, noise_scale=6.0), "road", 0.015, 1.2)
    for s in (-0.66, 0.66): box((RW + 1.32, 0.2, -20.0 + s), (0.40, 0.45, 0.06), conc, "road", 0.01)
    col((RW + 1.3, 0.3, -20.0), (0.5, 0.6, 1.7)); col((-0.48, 1.5, a0 - 31), (0.34, 6.0, 62)); col((RW * 0.5, -0.11, (z0 + z1) * 0.5), (RW + 0.7, 0.2, z1 - z0))
    col((-1.15, -0.27, PIPE_Z + 0.42), (1.95, 0.1, 3.14)); col((-2.1, 0.9, PIPE_Z + 0.2), (0.3, 1.6, 3.0)); col((-1.1, 0.3, PIPE_Z + 1.65), (1.8, 1.0, 0.3)); col((-1.2, 0.4, PIPE_Z - 1.1), (1.8, 1.8, 0.3))
    sky((0.10, 0.30, 0.84), (0.50, 0.74, 0.98), (0.44, 0.52, 0.26), 0.9); sun((-0.46, -0.78, -0.42), 6.0, (1.0, 0.96, 0.84), 0.5)


if __name__ == "__main__":
    if "look" in sys.argv:
        reset("verge", 40); build(); look(sys.argv[-1], (4.6, 1.65, 0.0), (-3.4, 2.1, -20), 68, (420, 520), 1.0, 32)
    else:
        reset("verge", 40); build(); a = join("ground"); unwrap(a, planar=R)
        eyes = [(x, 1.7, z) for x in (0.8, 3.5, 6.5, 9.0) for z in np.linspace(12, -58, 9)] + [(-1.2, 0.8, PIPE_Z + 0.4), (-10, 8, -20), (-12, 9, -45), (-6, 7, 4)]
        b = ready("road", eyes); "road" in sys.argv or bake(a, 2048, OUT + "/verge_ground.png", samples=32); bake(b, 2048, OUT + "/verge_road.png"); export("verge", ["ground", "road"])
