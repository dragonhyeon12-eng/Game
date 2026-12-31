"""Models: indoors."""
from model import *
from prints import art
OAK = (0.68, 0.48, 0.30)


@model("rooms", 260, 0.012, "y")
def table():
    """1.6 by 1.03, 0.725 high; a cloth over it, hanging 0.2."""
    W = wood(OAK, wear=0.5); C = cloth((0.95, 0.93, 0.88), 0.9, grime=0.3, worn=0.1, dust=0.1); w, d, h, k = 0.75, 0.475, 0.725, 0.215
    for x in (-0.64, 0.64):
        for z in (-0.375, 0.375): lathe([(0, 0.020), (0.006, 0.023), (0.10, 0.026), (0.115, 0.034), (0.135, 0.034), (0.15, 0.026), (0.40, 0.034), (0.50, 0.036), (0.52, 0.042), (0.54, 0.036)], W, (x, 0, z), low=9, smooth=40); box((x, 0.625, z), (0.075, 0.17, 0.075), W, 0.004)
    for z in (-0.39, 0.39): box((0, 0.65, z), (1.24, 0.095, 0.022), W, 0.003, faces="yYzZ")
    for x in (-0.655, 0.655): box((x, 0.65, 0), (0.022, 0.095, 0.71), W, 0.003, faces="xXyY")
    if now.hi: box((0, 0.707, 0), (1.5, 0.026, 0.95), W, 0.004)
    a, c = w + k, d + k
    def f(u, v):
        x = (u * 2 - 1) * a; z = (1 - v * 2) * c; ex = np.maximum(np.abs(x) - w, 0); ez = np.maximum(np.abs(z) - d, 0); q = np.hypot(ex, ez); t = np.where((ex > 0) & (ez > 0), np.arctan2(ez, ex), np.where(ex > 0, 0.0, math.pi / 2)); m = np.clip(q / k, 0, 1.45)
        along = np.where(ex > ez, z, x); fold = (0.012 * np.sin(along * 21 + 1.0) + 0.008 * np.sin(along * 37 + 2.0)) * np.clip(1 - np.minimum(ex, ez) / 0.03, 0, 1) + 0.045 * np.sin(np.clip(t, 0, 1.571) * 2) ** 2 * m * ((ex > 0) & (ez > 0)) - 0.035 * np.sin(np.clip(t, 0, 1.571) * 4) ** 2 * m * ((ex > 0) & (ez > 0)); out = np.where(q > 0, 0.006 + 0.030 * m + fold * m, 0.0)
        return np.sign(x) * (np.minimum(np.abs(x), w) + out * np.cos(t) * (ex > 0)), h - np.where(q > 0, np.maximum(q * 0.98 - 0.004, 0.0), 0) + 0.0012 * np.sin(x * 9 + z * 4), np.sign(z) * (np.minimum(np.abs(z), d) + out * np.sin(t) * (ez > 0))
    if now.hi: sheet(f, 150, 120, C, two=True, size=(2 * a, 2 * c))
    else:
        U = np.unique(np.concatenate([np.linspace(0, k / a / 2, 4), np.linspace(k / a / 2, 1 - k / a / 2, 17), np.linspace(1 - k / a / 2, 1, 4)])); V = np.unique(np.concatenate([np.linspace(0, k / c / 2, 4), np.linspace(k / c / 2, 1 - k / c / 2, 13), np.linspace(1 - k / c / 2, 1, 4)])); u, v = np.meshgrid(U, V); P = np.stack(f(u, v), -1).reshape(-1, 3); n = len(U); F = [(j * n + i, j * n + i + 1, j * n + n + i + 1, j * n + n + i) for j in range(len(V) - 1) for i in range(n - 1)]; L = np.stack([u * 2 * a, v * 2 * c, u * 0], -1).reshape(-1, 3)
        emit(P, F, L, C, smooth=180); under = [q for q in F if min(P[list(q)][:, 1]) < h - 0.02]; emit(P * [0.994, 1, 0.991] - [0, 0.002, 0], [q[::-1] for q in under], L, C, smooth=180)
    with fine(): tube([(np.sign(x) * min(abs(x), 9), y, z) for x, y, z in zip(*f(np.concatenate([np.linspace(0.004, 0.996, 90), np.full(60, 0.996), np.linspace(0.996, 0.004, 90), np.full(60, 0.004)]), np.concatenate([np.full(90, 0.005), np.linspace(0.005, 0.995, 60), np.full(90, 0.995), np.linspace(0.995, 0.005, 60)])))], 0.0028, cloth((0.62, 0.72, 0.74)), n=6)


@model("rooms", 260, 0.012, "y")
def dining_chair():
    """Turned legs, spindles, a seat that's been sat on. Its back's at -z; the seat's 0.465 up."""
    W = wood((0.60, 0.40, 0.24), wear=0.75, varnish=0.4)
    def f(u, v): x = (u - 0.5) * 2; z = (v - 0.5) * 2; e = np.maximum(np.abs(x), np.abs(z)); return (x * 0.215 * (1 - 0.08 * (z > 0) * 0), 0.465 - 0.014 * np.clip(1 - (x * 1.1) ** 2, 0, 1) * np.clip(1 - (z * 1.1 + 0.1) ** 2, 0, 1), -z * 0.205)
    box((0, 0.450, 0), (0.44, 0.032, 0.42), W, 0.012, segs=5, cuts=8, puff=lambda P: P - np.stack([P[:, 0] * 0, (P[:, 1] > 0.46) * 0.014 * np.clip(1 - (P[:, 0] / 0.2) ** 2, 0, 1) * np.clip(1 - ((P[:, 2] - 0.01) / 0.19) ** 2, 0, 1), P[:, 2] * 0], 1))
    T = lambda L: [(0, 0.011), (0.02 * L, 0.014), (0.30 * L, 0.021), (0.36 * L, 0.018), (0.40 * L, 0.024), (0.44 * L, 0.018), (0.70 * L, 0.022), (L, 0.014)]
    for x in (-1, 1):
        for z in (-1, 1): a, b = np.array((x * 0.205, 0.0, z * 0.200)), np.array((x * 0.165, 0.440, z * 0.155)); lathe(T(np.linalg.norm(b - a)), W, a, b - a, low=8, smooth=50)
        a, b = np.array((x * 0.186, 0.185, 0.178)), np.array((x * 0.186, 0.185, -0.178)); lathe([(0, 0.008), (0.17, 0.014), (0.356, 0.008)], W, a, b - a, low=6)
    lathe([(0, 0.008), (0.186, 0.014), (0.372, 0.008)], W, (-0.186, 0.185, 0.0), (1, 0, 0), low=6)
    top = lambda x: np.array((x * 1.12, 0.905, -0.265 - 0.022 * (1 - (x / 0.19) ** 2))); 
    for x in (-0.175, 0.175): a = np.array((x, 0.455, -0.175)); d = top(x) - a; lathe([(0, 0.014), (0.05, 0.016), (0.09, 0.012), (0.12, 0.018), (0.15, 0.012), (0.34, 0.016), (np.linalg.norm(d), 0.011)], W, a, d, low=7)
    for x in (-0.105, -0.035, 0.035, 0.105): a = np.array((x, 0.455, -0.180)); d = top(x) - a; lathe([(0, 0.007), (0.2, 0.0095), (np.linalg.norm(d), 0.006)], W, a, d, low=5)
    sheet(lambda u, v: ((u - 0.5) * 0.46, 0.885 + v * 0.085 + 0.018 * (1 - ((u - 0.5) * 2) ** 2) * v, -0.268 - 0.026 * (1 - ((u - 0.5) * 2) ** 2) - v * 0.014), 24, 6, W, solid=0.020, low=(7, 1), smooth=60, size=(0.46, 0.085))
    with at((0, 0.470, 0.008)): cushion((0, 0.012, 0), (0.385, 0.045, 0.375), cloth((0.44, 0.58, 0.60), how="check", second=(0.92, 0.90, 0.84), worn=0.4), 0.5, cloth((0.90, 0.88, 0.82)), n=12)


@model("rooms", 280, 0.012, "y")
def dresser():
    """A chest of drawers: 1.26 by 0.72, 0.82 high. Painted, a while ago."""
    P = painted_wood((0.56, 0.68, 0.68), wear=0.55, grime=0.5, crack=0.4); O = wood(OAK, wear=0.6); B = metal("brass", grime=0.7); box((0, 0.425, -0.005), (1.16, 0.75, 0.63), P, 0.004, faces="xXyzZ", cuts=4); box((0, 0.805, 0.0), (1.26, 0.032, 0.70), O, 0.010, cuts=5, segs=4); box((0, 0.782, 0.0), (1.20, 0.018, 0.66), P, 0.006)
    for x in (-0.535, 0.535): box((x, 0.425, 0.312), (0.075, 0.75, 0.020), P, 0.004); [box((x + k * 0.016, 0.44, 0.3225), (0.007, 0.60, 0.006), P, 0.003) for k in (-1, 0, 1) if now.hi]
    for y in (0.055, 0.312, 0.562, 0.765): box((0, y, 0.312), (1.02, 0.026, 0.020), P, 0.003)
    for y, h in ((0.662, 0.17), (0.437, 0.22), (0.183, 0.225)):
        for x in (-0.252, 0.252):
            box((x, y, 0.317), (0.485, h, 0.024), P, 0.006, cuts=2); [lathe([(0, 0.006), (0.010, 0.006), (0.014, 0.013), (0.022, 0.016), (0.029, 0.012), (0.031, 0)], B, (x + e * 0.13, y, 0.329), (0, 0, 1), low=9, smooth=60) for e in (-1, 1)]
            with fine(): sweep([(0, 0), (0.007, 0), (0.0035, 0.004)], [(x + p, y + q, 0.3285) for p, q in rrect(0, 0, 0.44, h - 0.045, 0.004, 2)], P, up=(0, 0, 1), closed=True); lathe([(0, 0.008), (0.0015, 0.008), (0.0015, 0.004)], B, (x, y + h / 2 - 0.03, 0.329), (0, 0, 1)); hole((x, y + h / 2 - 0.03, 0.3302), (0, 0, 1), 0.003)
    for x in (-0.52, 0.52):
        for z in (-0.26, 0.26): lathe([(0, 0.022), (0.012, 0.030), (0.035, 0.034), (0.052, 0.028), (0.06, 0.028)], O, (x, 0, z), low=9)


@model("rooms", 260, 0.014, "y")
def bookcase():
    """1.06 wide, 0.32 deep, 1.62 high: three shelves, most of the books still in it."""
    W = wood((0.58, 0.39, 0.24), wear=0.5, varnish=0.5); w, d, h = 1.06, 0.32, 1.62
    for s in (-1, 1): box((s * (w / 2 - 0.014), h / 2, 0), (0.028, h, d), W, 0.004, cuts=4)
    box((0, h - 0.012, 0.005), (w + 0.04, 0.026, d + 0.03), W, 0.007); box((0, h / 2, -d / 2 + 0.006), (w - 0.05, h - 0.03, 0.008), W, 0, faces="Z", cuts=4); box((0, 0.045, d / 2 - 0.02), (w - 0.05, 0.09, 0.02), W, 0.003); Y = (0.10, 0.59, 1.08); [box((0, y, 0.004), (w - 0.05, 0.024, d - 0.02), W, 0.003, cuts=3) for y in Y]
    q = np.random.default_rng(12); C = [(0.46, 0.20, 0.18), (0.20, 0.30, 0.38), (0.24, 0.36, 0.28), (0.72, 0.62, 0.44), (0.52, 0.42, 0.30), (0.30, 0.24, 0.30), (0.78, 0.72, 0.62)]; PG = paper((0.88, 0.84, 0.74)); f = art("spines", 24, 3); f2 = art("spines", 24, 8); k = 0
    for i, y in enumerate(Y):
        x = -w / 2 + 0.032; end = [0.30, 0.44, 0.12][i]; first = x; tops = []
        while x < end:
            t, bh, bd = q.uniform(0.020, 0.044), q.uniform(0.20, 0.33 if i else 0.36), q.uniform(0.15, 0.20); tilt = 0.0; z = 0.10 - bd / 2 + q.uniform(-0.02, 0.012); c = C[int(q.integers(len(C)))]; j = k % 24; k += 1; tops.append((x, x + t, bh, z + bd / 2))
            if now.hi: box((x + t / 2, y + 0.012 + bh / 2, z), (t - 0.001, bh, bd), cloth(c, 1.0, worn=0.6, grime=0.4), 0.0025, faces="xXyzZ"); box((x + t / 2, y + 0.008 + bh / 2, z - 0.004), (t - 0.007, bh, bd - 0.006), PG, 0.0005, faces="Y"); flat(box((x + t / 2, y + 0.012 + bh / 2, z + bd / 2 + 0.0004), (t - 0.004, bh - 0.004, 0.0008), print_(f if i % 2 else f2, t - 0.004, bh - 0.004, crop=(j / 24, 0, (j + 1) / 24, 1), rough=0.6, grime=0.5), 0.0001), (x + t / 2, y + 0.012 + bh / 2, 0))
            x += t
        if not now.hi:                     # (in steps, four or five books to one)
            for a in range(0, len(tops), 3): g = tops[a:a + 3]; bh = float(np.mean([t[2] for t in g])); box(((g[0][0] + g[-1][1]) / 2, y + 0.012 + bh / 2, 0.0), (g[-1][1] - g[0][0], bh, 0.195), W, 0, faces="xXYZ")
        if i == 0: [box((0.40 + q.uniform(-0.01, 0.01), y + 0.012 + 0.018 + n * 0.036, 0.0), (0.24, 0.034, 0.17), cloth(C[n + 1], worn=0.6), 0.004, turn=0.1 * n - 0.1) for n in range(3)]
        if i == 1: pass
        if i == 2: lathe([(0, 0.045), (0.01, 0.055), (0.09, 0.075), (0.15, 0.050), (0.18, 0.030), (0.20, 0.034), (0.198, 0.026)], ceramic((0.40, 0.56, 0.62), craze=0.6), (0.36, y + 0.012, 0.02), low=14, smooth=60); box((0.24, y + 0.012 + 0.10, 0.02), (0.030, 0.23, 0.16), cloth(C[0], worn=0.6), 0.003, tilt=(0, 0, 0.22)) if False else None
    lathe([(0, 0.05), (0.006, 0.06), (0.01, 0.045), (0.02, 0.012), (0.05, 0.012), (0.06, 0.03)], metal("brass"), (-0.34, h, 0), low=10); box((0.22, h + 0.022, 0.0), (0.26, 0.042, 0.18), cloth(C[1], worn=0.7), 0.004, turn=0.25); lathe([(0.06, 0.03), (0.10, 0.085), (0.16, 0.10), (0.22, 0.085), (0.26, 0.03), (0.262, 0)], ceramic((0.30, 0.46, 0.52), grime=0.4), (-0.34, h, 0), low=14, smooth=60)


@model("rooms", 330, 0.010, "")
def shade():
    """A lamp's, hanging: pleated cloth, 0.24 round its foot. Its light goes in at (0, -0.02, 0); the flex goes up 0.8 from it."""
    C = cloth((0.95, 0.89, 0.78), 0.8, grime=0.3, worn=0.0); B = metal("brass", grime=0.5); n = 72
    if now.hi:
        for k in (0, 0.004): rings([[(math.cos(i / n * TAU) * (q - k + (0.004 if i % 2 else 0) * (q / 0.24)), y, -math.sin(i / n * TAU) * (q - k + (0.004 if i % 2 else 0) * (q / 0.24))) for i in range(n)][:: 1 if k == 0 else -1] for y, q in ((-0.02, 0.24), (0.06, 0.212), (0.14, 0.158), (0.21, 0.105))], C, smooth=30, ends=False)
    else: [lathe([(-0.02, 0.242 - k), (0.06, 0.214 - k), (0.14, 0.160 - k), (0.21, 0.107 - k)][:: 1 if k == 0 else -1], C, low=20, smooth=60) for k in (0, 0.004)]
    for y, q in ((-0.02, 0.2405), (0.21, 0.106)): tube([(math.cos(a) * q, y, math.sin(a) * q) for a in np.linspace(0, TAU, 49 if now.hi else 21)[:-1]], 0.0048, cloth((0.78, 0.60, 0.42)), closed=True, low=4)
    for a in (0, 2.1, 4.2): rod((math.cos(a) * 0.104, 0.205, math.sin(a) * 0.104), (0.0, 0.19, 0.0), 0.0022, B, low=3)
    lathe([(0.04, 0.0), (0.04, 0.019), (0.10, 0.021), (0.15, 0.019), (0.20, 0.012), (0.23, 0.005)], B, low=9); tube([(0, 0.22, 0), (0.002, 0.5, 0.001), (0, 0.82, 0)], 0.0038, cloth((0.34, 0.24, 0.18)), low=4)


def picture_(i, w, h, col):
    W = wood(col, wear=0.4, varnish=0.6); sweep([(0, 0), (0, 0.020), (0.006, 0.026), (0.016, 0.026), (0.024, 0.016), (0.034, 0.013), (0.038, 0)], [(x, y, 0) for x, y in ((-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2))], W, up=(0, 0, 1), closed=True) if False else None
    for x, y, a, l in ((0, h / 2 - 0.019, 0, w), (0, -h / 2 + 0.019, math.pi, w), (w / 2 - 0.019, 0, -math.pi / 2, h), (-w / 2 + 0.019, 0, math.pi / 2, h)):
        with at((x, y, 0), 0, (0, a)): plate([(-l / 2, 0.019), (-l / 2 + 0.038, -0.019), (l / 2 - 0.038, -0.019), (l / 2, 0.019)], (0, 0.026), W, bev=0.004); 
    m = 0.055; box((0, 0, 0.010), (w - 0.07, h - 0.07, 0.004), paper((0.95, 0.94, 0.89)), 0, faces="Z")
    with fine(): flat(box((0, 0, 0.0125), (w - 0.07 - m * 2, h - 0.07 - m * 2, 0.001), print_(art("seaside", i), w - 0.07 - m * 2, h - 0.07 - m * 2, rough=0.6, grime=0.3), 0.0001)); sweep([(-0.003, 0), (0.003, 0), (0, 0.002)], [(x, y, 0.0122) for x, y in rrect(0, 0, w - 0.07 - m * 2, h - 0.07 - m * 2, 0.001, 1)], paper((0.86, 0.83, 0.74)), up=(0, 0, 1), closed=True)


@model("rooms", 480, 0.006, "z")
def picture1(): picture_(0, 0.72, 0.52, (0.56, 0.38, 0.22))


@model("rooms", 480, 0.006, "z")
def picture2(): picture_(1, 0.50, 0.70, (0.34, 0.22, 0.14))


@model("rooms", 480, 0.006, "z")
def picture3(): picture_(2, 0.42, 0.42, (0.70, 0.55, 0.32))


@model("rooms", 330, 0.010, "z")
def pegs():
    """A rail with four pegs, 0.9 long; a coat's on one, a hat on another."""
    W = wood(OAK, wear=0.5); B = metal("brass", grime=0.6); box((0, 0, 0.011), (0.90, 0.10, 0.022), W, 0.006, cuts=3)
    for i in range(4): x = -0.33 + i * 0.22; box((x, 0, 0.0235), (0.032, 0.075, 0.004), B, 0.002); tube(spline([(x, -0.01, 0.024), (x, -0.028, 0.05), (x, -0.018, 0.075), (x, 0.012, 0.078)], 12), 0.0048, B, low=5); tube(spline([(x, 0.024, 0.024), (x, 0.036, 0.055), (x, 0.062, 0.075)], 8), 0.0048, B, low=5); lathe([(0, 0.004), (0.006, 0.009), (0.013, 0.007), (0.016, 0)], B, (x, 0.062, 0.073), (0, 0.6, 0.8), low=6)
    C = cloth((0.92, 0.74, 0.28), 1.2, rough=0.55, grime=0.4); x0 = -0.11          # a raincoat
    def f(u, v): a = (u - 0.5) * TAU; s = np.clip(1 - v, 0, 1); w = 0.045 + 0.155 * np.clip(s * 3.2, 0, 1) ** 0.7 + 0.055 * s; d = 0.030 + 0.045 * s; return (x0 + np.sin(a) * w + 0.010 * np.sin(s * 9), 0.0 - s * 0.98, 0.062 + d * 0.5 + np.cos(a) * d + 0.014 * np.sin(a * 5 + s * 2.5) * s + 0.006 * np.sin(a * 11 + 1))
    sheet(f, 64, 30, C, low=(16, 7), size=(0.9, 1.0))
    for s in (-1, 1): tube(spline([(x0 + s * 0.13, -0.14, 0.085), (x0 + s * 0.205, -0.30, 0.095), (x0 + s * 0.215, -0.55, 0.10), (x0 + s * 0.195, -0.72, 0.11)], 14), [0.055, 0.052, 0.046, 0.050], C, low=8, flat=0.72); tube([(x0 + s * 0.195, -0.70, 0.11), (x0 + s * 0.194, -0.735, 0.11)], 0.053, C, low=8, flat=0.72)
    with fine(): [lathe([(0, 0.012), (0.003, 0.012), (0.004, 0)], plastic((0.24, 0.20, 0.18), 0.2), (x0 + 0.012, -0.22 - i * 0.16, 0.146 + 0.02 * i), (0, 0, 1)) for i in range(4)]; tube([(x0 + 0.03, -0.10, 0.12), (x0 + 0.035, -0.5, 0.165), (x0 + 0.03, -0.96, 0.180)], 0.003, C)
    with at((0.33, -0.010, 0.085), 0, (1.25, 0)): S_ = cloth((0.80, 0.68, 0.44), 0.3, grime=0.4, worn=0.4); lathe([(0.006, 0.17), (0.0, 0.165), (0.004, 0.10), (0.05, 0.088), (0.09, 0.072), (0.10, 0.03), (0.098, 0)], S_, low=18, smooth=60); lathe([(0.006, 0.103), (0.034, 0.096)], cloth((0.28, 0.40, 0.48)), low=18)


@model("rooms", 220, 0.014, "y")
def sofa():
    """Two seats, 1.5 wide; +z's its front."""
    C = cloth((0.42, 0.55, 0.58), 0.8, grime=0.5, worn=0.6, dust=0.3); P = cloth((0.34, 0.46, 0.50), 0.8); W = wood((0.36, 0.24, 0.16))
    [lathe([(0, 0.016), (0.09, 0.026), (0.10, 0.030)], W, (x, 0, z), low=8) for x in (-0.66, 0.66) for z in (-0.30, 0.32)]; box((0, 0.19, 0.0), (1.42, 0.18, 0.76), C, 0.03, segs=4, cuts=6, puff=wob(4, 0.3, 0.012))
    for s in (-1, 1): cushion((s * 0.68, 0.36, 0.02), (0.19, 0.50, 0.80), C, 0.28, P, n=10); lathe([(0, 0.02), (0.004, 0.10), (0.77, 0.10), (0.775, 0.02)], C, (s * 0.69, 0.565, -0.37), (0, 0, 1), low=12, smooth=60, puff=wob(3 + s, 0.2, 0.012)); cushion((s * 0.292, 0.355, 0.055), (0.585, 0.175, 0.665), C, 0.40, P, n=12); cushion((s * 0.292, 0.625, -0.235), (0.575, 0.44, 0.19), C, 0.50, P, tilt=(-0.20, 0, 0), n=12)
    box((0, 0.50, -0.345), (1.40, 0.58, 0.12), C, 0.045, segs=5, cuts=6, puff=wob(9, 0.3, 0.010)); cushion((-0.36, 0.60, 0.00), (0.40, 0.38, 0.14), cloth((0.88, 0.70, 0.36), how="stripes", second=(0.94, 0.90, 0.82), worn=0.2), 0.7, cloth((0.94, 0.90, 0.82)), tilt=(-0.42, 0, 0.25), turn=0.25, n=10)


@model("rooms", 240, 0.014, "y")
def armchair():
    """A wing-backed one, gone at the arms."""
    C = cloth((0.62, 0.36, 0.30), 0.8, grime=0.5, worn=0.9, dust=0.3); P = cloth((0.48, 0.26, 0.22)); W = wood((0.36, 0.24, 0.16)); [lathe([(0, 0.014), (0.02, 0.022), (0.10, 0.024), (0.13, 0.032)], W, (x, 0, z), low=8) for x in (-0.29, 0.29) for z in (-0.28, 0.30)]
    box((0, 0.22, 0.0), (0.66, 0.19, 0.70), C, 0.035, segs=4, cuts=5, puff=wob(3, 0.3, 0.010)); cushion((0, 0.385, 0.045), (0.52, 0.17, 0.60), C, 0.42, P, n=12); cushion((0, 0.745, -0.250), (0.56, 0.74, 0.20), C, 0.42, P, tilt=(-0.16, 0, 0), n=12); box((0, 0.66, -0.325), (0.62, 0.86, 0.10), C, 0.045, segs=5, cuts=5, tilt=(-0.13, 0, 0))
    for s in (-1, 1): cushion((s * 0.325, 0.395, 0.03), (0.15, 0.42, 0.66), C, 0.30, P, n=10); lathe([(0, 0.02), (0.004, 0.082), (0.60, 0.078), (0.605, 0.02)], C, (s * 0.335, 0.575, -0.24), (0, 0, 1), low=12, smooth=60, puff=wob(4 + s, 0.2, 0.010)); cushion((s * 0.315, 0.83, -0.18), (0.085, 0.50, 0.30), C, 0.35, P, tilt=(-0.12, 0, s * 0.10), n=8)


@model("rooms", 250, 0.012, "y")
def standard_lamp():
    """1.55 high. Its light's at y 1.36."""
    W = wood((0.46, 0.30, 0.18), varnish=0.6); C = cloth((0.95, 0.86, 0.70), 0.8, grime=0.3, worn=0.0); lathe([(0, 0.0), (0, 0.15), (0.012, 0.155), (0.028, 0.145), (0.04, 0.10), (0.055, 0.045), (0.09, 0.026), (0.12, 0.034), (0.15, 0.024), (0.60, 0.018), (0.64, 0.028), (0.68, 0.018), (1.14, 0.014), (1.18, 0.024), (1.20, 0.012), (1.28, 0.012)], W, low=12, smooth=50); [lathe([(1.22, 0.215 - k), (1.36, 0.176 - k), (1.52, 0.120 - k)][:: 1 if k == 0 else -1], C, n=60, low=20, smooth=60) for k in (0, 0.004)]
    for y, q in ((1.22, 0.215), (1.52, 0.120)): tube([(math.cos(a) * q, y, math.sin(a) * q) for a in np.linspace(0, TAU, 49 if now.hi else 21)[:-1]], 0.005, cloth((0.60, 0.42, 0.28)), closed=True, low=4)
    with fine(): [tube([(math.cos(a) * 0.215, 1.218, math.sin(a) * 0.215), (math.cos(a) * 0.216, 1.185, math.sin(a) * 0.216)], 0.0022, cloth((0.70, 0.50, 0.34)), n=5) for a in np.linspace(0, TAU, 70)[:-1]]
    lathe([(1.26, 0.02), (1.32, 0.02), (1.33, 0.012)], metal("brass"), low=8); tube([(0.14, 0.012, 0), (0.3, 0.006, 0.1), (0.5, 0.006, 0.05)], 0.0035, cloth((0.3, 0.22, 0.16)), low=4)


@model("rooms", 170, 0.012, "y")
def rug():
    """2.6 by 1.7, fringed, one corner turned up."""
    w, d = 2.4, 1.6; F = print_(art("rug_print"), w, d, rough=0.95, grime=0.5, dust=0.2); n = (60, 40) if now.hi else (12, 8); up = lambda u, v: 0.030 * np.clip(u + v - 1.80, 0, 1) ** 1.4 * 9
    f = lambda u, v: ((u - 0.5) * w, 0.011 + 0.0025 * np.sin(u * 17 + v * 5) * np.sin(v * 13) + up(u, 1 - v), (0.5 - v) * d); o = sheet(f, *n, F, low=n, size=(w, d)); flat(o, (0, 0, 0), (1, 0, 0), (0, 0, -1)); E_ = cloth((0.50, 0.26, 0.24))
    for z in (-1, 1): box((0, 0.006, z * d / 2), (w, 0.012, 0.012), E_, 0.004) if z < 0 else box((-0.12, 0.006, d / 2), (w - 0.24, 0.012, 0.012), E_, 0.004)
    for s in (-1, 1):
        if now.hi: [tube([(s * w / 2, 0.009, z), (s * (w / 2 + 0.05), 0.004, z + jit(0.004)), (s * (w / 2 + 0.105), 0.003, z + jit(0.010))], [0.0035, 0.003, 0.002], cloth((0.92, 0.87, 0.76), dust=0.4), n=5) for z in np.linspace(-d / 2 + 0.01, d / 2 - (0.01 if s < 0 else 0.14), 100)]
        else: box((s * (w / 2 + 0.05), 0.003, 0 if s < 0 else -0.06), (0.10, 0.006, d if s < 0 else d - 0.12), cloth((0.92, 0.87, 0.76), dust=0.4), 0, faces="Y")


@model("rooms", 480, 0.008, "y")
def saucer(): C = ceramic((0.90, 0.94, 0.95), craze=0.4); lathe([(0.0, 0.0), (0.0, 0.038), (0.003, 0.040), (0.006, 0.046), (0.016, 0.076), (0.0175, 0.077), (0.0165, 0.073), (0.008, 0.042), (0.007, 0.022), (0.006, 0)], C, low=20, smooth=60); lathe([(0.0145, 0.0705), (0.0162, 0.0735)], ceramic((0.30, 0.46, 0.56)), low=20); tube([(0.050, 0.013, 0.030), (0.0, 0.012, 0.048), (-0.055, 0.0165, 0.052)], [0.0016, 0.0014, 0.0020], metal("steel"), low=4); lump((0.064, 0.0165, 0.024), (0.030, 0.006, 0.019), metal("steel"), 1, 0)


@model("rooms", 330, 0.010, "y")
def planter():
    """A glazed one, 0.35 high."""
    C = ceramic((0.42, 0.56, 0.54), rough=0.16, craze=0.8, grime=0.5); lathe([(0, 0), (0, 0.125), (0.010, 0.132), (0.15, 0.172), (0.27, 0.182), (0.31, 0.176), (0.325, 0.188), (0.345, 0.190), (0.350, 0.182), (0.345, 0.168), (0.30, 0.164)], C, low=20, smooth=50, puff=wob(6, 0.2, 0.004)); lathe([(0.300, 0.165), (0.305, 0.08), (0.310, 0)], stone((0.24, 0.17, 0.12), veins=0, spots=0.2), low=12, puff=wob(7, 0.03, 0.012)); [tube([(math.cos(a) * (0.1755), 0.21, math.sin(a) * 0.1755) for a in np.linspace(0, TAU, 60)[:-1]], 0.003, ceramic((0.90, 0.88, 0.80)), closed=True) for _ in (0,) if now.hi]


@model("rooms", 200, 0.010, "z")
def rail_():
    """A banister, a metre of it, for beside stairs: rises 0.79 over 1.0 (x)."""
    W = wood((0.52, 0.34, 0.20), wear=0.8); [rod((x, 0, 0), (x, 0.80 + x * 0.79, 0), 0.012, painted_wood((0.95, 0.94, 0.91)), low=7) for x in (0.12, 0.37, 0.62, 0.87)]; box((0.5, 0.80 + 0.5 * 0.79, 0), (1.275, 0.05, 0.062), W, 0.018, tilt=(0, 0, math.atan(0.79)), segs=5)


@model("rooms", 380, 0.008, "z")
def vase():
    """For what's been picked: 0.22 high, open at the top."""
    C = ceramic((0.94, 0.92, 0.86), craze=0.7, grime=0.3); B = ceramic((0.34, 0.50, 0.62)); K = [(0.0, 0.0), (0.0, 0.040), (0.004, 0.043), (0.05, 0.066), (0.09, 0.072), (0.13, 0.060), (0.165, 0.036), (0.185, 0.032), (0.205, 0.038), (0.216, 0.047), (0.218, 0.045), (0.205, 0.034), (0.185, 0.028), (0.12, 0.030), (0.12, 0.0)]; lathe(K, C, low=18, smooth=60)
    if now.hi: [lathe([(y, q + 0.0008), (y + h, q2 + 0.0008)], B, low=18) for y, h, q, q2 in ((0.172, 0.004, 0.0342, 0.0338), (0.012, 0.004, 0.0470, 0.0486))]; [lump((math.sin(a) * 0.0705, 0.09 + 0.012 * math.sin(a * 3), math.cos(a) * 0.0705), (0.012, 0.007, 0.003), B, 0, 1, 1, 6) if False else tube([(math.sin(a + d) * 0.0722, 0.085 + 0.022 * math.sin(d * 9), math.cos(a + d) * 0.0722) for d in np.linspace(-0.25, 0.25, 9)], 0.0014, B, low=4) for a in np.arange(7) * TAU / 7]
