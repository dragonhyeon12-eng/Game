"""The small things: a paper boat with a candle in it, a kite, a bird, a cup and a pot. One soft light for all; one picture."""
from kit import *

rng = np.random.default_rng(5)


def boat(m, wax, wick):
    """A folded paper boat, 0.30 m long: two sides that meet at bow and stern, and the peak in the middle."""
    L, B, Hh = 0.155, 0.062, 0.062
    v = [(-L, Hh + 0.018, 0), (L, Hh + 0.018, 0), (0, Hh * 0.72, B), (0, Hh * 0.72, -B), (-L * 0.55, 0, 0.0), (L * 0.55, 0, 0.0), (0, 0, 0.022), (0, 0, -0.022), (0, 0.135, 0)]
    f = [(0, 4, 6, 2), (2, 6, 5, 1), (1, 5, 7, 3), (3, 7, 4, 0), (4, 7, 5, 6)]
    o = mesh("boat", v, f, m, "boat", 2.0); s = o.modifiers.new("t", "SOLIDIFY"); s.thickness = 0.0022
    o = mesh("peak", [(-L * 0.52, 0.045, 0), (L * 0.52, 0.045, 0), (0, 0.145, 0.0), (0, 0.02, 0.020), (0, 0.02, -0.020)], [(0, 3, 2), (3, 1, 2), (1, 4, 2), (4, 0, 2)], m, "boat", 2.0)
    s = o.modifiers.new("t", "SOLIDIFY"); s.thickness = 0.0016
    lathe([(0.0, 0.03), (0.0125, 0.03), (0.0125, 0.070), (0.010, 0.073), (0.0, 0.071)], (-0.075, 0, 0), wax, "boat", 14, 2.5); lathe([(0, 0.07), (0.0012, 0.07), (0.0010, 0.080), (0, 0.080)], (-0.075, 0, 0), wick, "boat", 6)


def kite(m, wood):
    """A diamond, 0.9 m high, bowed a little, a spar across and one down."""
    n = 10; v = []; f = []
    P = [np.array(p, float) for p in ((0, 0.42, 0), (0.36, 0.12, -0.07), (0, -0.52, 0), (-0.36, 0.12, -0.07))]; c = np.array((0, 0.12, 0.035))
    for k in range(4):
        a, b = P[k], P[(k + 1) % 4]; base = len(v)
        for i in range(n + 1):
            for j in range(n + 1 - i):
                u, w = i / n, j / n; p = c * (1 - u - w) + a * u + b * w; p = p + np.array((0, 0, 0.055)) * (u + w) * (1 - u - w); v.append(tuple(p))
        at = lambda i, j: base + sum(n + 1 - q for q in range(i)) + j
        for i in range(n):
            for j in range(n - i):
                f.append((at(i, j), at(i + 1, j), at(i, j + 1)))
                if j < n - i - 1: f.append((at(i + 1, j), at(i + 1, j + 1), at(i, j + 1)))
    for k in range(4): mesh("sail%d" % k, v, [q for q in f if q[0] // ((n + 1) * (n + 2) // 2) == k], m[k], "kite", 1.6, True)
    tube([(0, 0.43, 0.0), (0, 0.12, 0.028), (0, -0.53, 0.0)], 0.006, wood, "kite", 6); tube([(-0.37, 0.12, -0.075), (0, 0.12, 0.028), (0.37, 0.12, -0.075)], 0.006, wood, "kite", 6)


def bird(m, dark, beak, belly):
    """A sparrow-ish bird, 0.17 m, facing -z. The wings are their own meshes, hinged at the shoulder by the game."""
    # body: rings along z
    P = [(-0.075, 0.093, 0.004), (-0.068, 0.092, 0.018), (-0.050, 0.092, 0.026), (-0.030, 0.082, 0.028), (-0.008, 0.066, 0.036), (0.018, 0.058, 0.038), (0.042, 0.056, 0.028), (0.062, 0.058, 0.015), (0.078, 0.060, 0.008)]
    v = []; f = []; n = 12
    for z, y, r in P:
        for i in range(n): t = math.tau * i / n; v.append((math.cos(t) * r * 0.86, y + math.sin(t) * r, z))
    for j in range(len(P) - 1):
        for i in range(n): f.append((j * n + i, (j + 1) * n + i, (j + 1) * n + (i + 1) % n, j * n + (i + 1) % n))
    o = mesh("body", v, f, m, "bird", 2.2, True)
    o.data.materials.append(belly)
    for p in o.data.polygons:
        if p.normal.z < -0.25: p.material_index = 1
    mesh("tail", [(-0.010, 0.060, 0.066), (0.010, 0.060, 0.066), (0.020, 0.050, 0.135), (-0.020, 0.050, 0.135), (0, 0.066, 0.070), (0, 0.055, 0.135)], [(0, 4, 5, 3), (4, 1, 2, 5), (0, 3, 2, 1)], dark, "bird", 2.0)
    mesh("beak", [(-0.006, 0.093, -0.073), (0.006, 0.093, -0.073), (0, 0.099, -0.072), (0, 0.090, -0.092), (0, 0.088, -0.073)], [(0, 2, 3), (2, 1, 3), (1, 4, 3), (4, 0, 3)], beak, "bird", 2.0)
    for s in (-1, 1):
        lathe([(0, -0.003), (0.0035, 0.0), (0, 0.003)], (s * 0.0185, 0.099, -0.058), dark, "bird", 8, 2.0)
        tube([(s * 0.010, 0.032, 0.006), (s * 0.011, 0.0, 0.002)], 0.0016, beak, "bird", 5, 1.0)
    o = mesh("wing", [(0, 0, -0.030), (0, 0, 0.034), (0.055, 0.006, -0.036), (0.060, 0.004, 0.040), (0.120, 0.002, -0.010), (0.115, 0.0, 0.046), (0.150, -0.002, 0.030)], [(0, 1, 3, 2), (2, 3, 5, 4), (4, 5, 6)], dark, "wing", 2.0)
    s = o.modifiers.new("t", "SOLIDIFY"); s.thickness = 0.003


def cup(china):
    lathe([(0.0, 0.0), (0.024, 0.0), (0.036, 0.022), (0.040, 0.062), (0.036, 0.062), (0.032, 0.027), (0.0, 0.020)], (0, 0, 0), china, "cup", 22, 2.0)


def pot(china):
    lathe([(0.0, 0.0), (0.05, 0.0), (0.075, 0.043), (0.072, 0.093), (0.045, 0.128), (0.0, 0.133)], (0, 0, 0), china, "pot", 24, 1.8); lathe([(0.0, 0.13), (0.012, 0.135), (0.012, 0.152), (0.0, 0.158)], (0, 0, 0), china, "pot", 10, 1.6)
    tube([(-0.062, 0.05, 0), (-0.115, 0.07, 0), (-0.135, 0.12, 0)], 0.009, china, "pot", 8, 1.6); tube([(0.066, 0.095, 0), (0.115, 0.085, 0), (0.108, 0.035, 0), (0.066, 0.028, 0)], 0.006, china, "pot", 8, 1.6)


OFF = {"boat": -1.2, "kite": -0.2, "bird": 0.8, "wing": 1.2, "cup": 1.9, "pot": 2.4}


def build():
    paper = mat("paper", (0.95, 0.92, 0.88), 0.9, noise=0.04, noise_scale=20.0); wax = mat("wax", (0.98, 0.93, 0.80), 0.6); wick = mat("wick", (0.05, 0.04, 0.04), 0.9)
    boat(paper, wax, wick)
    kite([mat("k%d" % i, c, 0.8, noise=0.05, noise_scale=6.0) for i, c in enumerate(((0.93, 0.52, 0.52), (0.98, 0.86, 0.52), (0.55, 0.76, 0.86), (0.97, 0.93, 0.90)))], mat("wood", (0.60, 0.44, 0.30), 0.8))
    bird(mat("brown", (0.46, 0.38, 0.40), 0.9, noise=0.3, noise_scale=60.0), mat("darkb", (0.24, 0.20, 0.24), 0.9, noise=0.3, noise_scale=50.0), mat("beak", (0.80, 0.56, 0.28), 0.6), mat("belly", (0.92, 0.84, 0.78), 0.9))
    china = mat("china", (0.95, 0.92, 0.88), 0.3); cup(china); pot(china)
    sky((0.86, 0.90, 1.0), (1.0, 0.95, 0.90), (0.80, 0.76, 0.74), 0.8); sun((-0.4, -0.8, -0.5), 2.2, (1.0, 0.95, 0.86), 6.0)


if __name__ == "__main__":
    reset("props", 40); build()
    for o in bpy.data.objects:                       # apart from each other while the light falls on them
        if o.type == "MESH": o.location.x += OFF[o["group"]] * 1.0
    if "look" in sys.argv: look(sys.argv[-1], (0.6, 0.9, 2.6), (0.6, 0.05, 0), 60, (900, 360), 1.0, 40)
    else:
        for k in OFF:
            n = [o for o in bpy.data.objects if o.type == "MESH" and o["group"] == k]
            for o in n:
                for md in list(o.modifiers): bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier=md.name)
            a = join(k); unwrap(a, 0.01); bake(a, 256 if k in ("wing", "cup") else 512, OUT + "/prop_%s.png" % k, samples=64)
            a.data.transform(Matrix.Translation(-g(OFF[k], 0, 0)))
        export("props", list(OFF))
