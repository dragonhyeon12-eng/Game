"""Models: the pool complex."""
from model import *
from prints import art
TEAL, BLUE, W_, RED_, YEL = (0.42, 0.70, 0.70), (0.20, 0.38, 0.54), (0.94, 0.95, 0.93), (0.80, 0.30, 0.24), (0.94, 0.78, 0.36)
def steel(q=0.16, g=0.5): return metal("steel", rough=q, grime=g)
def enamel(c=W_, wear=0.4, rust=0.35): return paint(c, wear=wear, rough=0.30, dirt=0.6, rust=rust)
def glaze(c=W_, g=0.5): return ceramic(c, 0.13, grime=g, craze=0.5, chips=0.35)
def grout(): return concrete((0.66, 0.67, 0.64), grime=0.8)


def tiles(xs, ys, z, col, gap=0.0035, thick=0.008, seed=1, miss=(), many=None):
    """Laid one by one, no two quite flat. xs, ys: where the joints are."""
    if not now.hi: return
    q = np.random.default_rng(seed); M = [glaze(tuple(np.clip(np.asarray(col) * k, 0, 1))) for k in (0.95, 1.0, 1.04)]
    for i in range(len(xs) - 1):
        for j in range(len(ys) - 1):
            if (i, j) in miss: continue
            box(((xs[i] + xs[i + 1]) / 2, (ys[j] + ys[j + 1]) / 2, z + thick / 2 + q.normal(0, 0.0005)), (xs[i + 1] - xs[i] - gap, ys[j + 1] - ys[j] - gap, thick), M[int(q.integers(0, 3))], 0.0016, tilt=(q.normal(0, 0.004), q.normal(0, 0.004), q.normal(0, 0.003)), faces="xXyYZ")


# ---------------------------------------------------------------- where you change

def locker_(open_):
    P = enamel((0.90, 0.90, 0.88), 0.5, 0.45); M = steel(0.22); K = paint((0.05, 0.06, 0.06), wear=0)
    if not open_: box((0, 0.98, -0.006), (0.60, 1.84, 0.576), P, 0.004, faces="xXyYZ", cuts=3)
    else:
        for x in (-0.292, 0.292): box((x, 0.98, -0.006), (0.016, 1.84, 0.576), P, 0.002, cuts=2)
        for y in (0.068, 1.892, 1.52): box((0, y, -0.006), (0.57, 0.016, 0.570), P, 0.002)
        box((0, 0.98, -0.288), (0.57, 1.80, 0.010), P, 0.001, faces="Z", cuts=2); rod((-0.28, 1.44, -0.05), (0.28, 1.44, -0.05), 0.010, M, low=6)
        T = cloth((0.55, 0.72, 0.78), 0.7, second=(0.93, 0.93, 0.90), how="stripes"); sheet(lambda u, v: ((u - 0.5) * (0.34 - 0.06 * v), 1.455 - (1 - v) * 0.62, -0.035 + 0.014 * np.sin(u * 13) * (1.3 - v)), 26, 20, T, low=(7, 5), solid=0.006, size=(0.34, 0.62)); sheet(lambda u, v: ((u - 0.5) * 0.30, 1.455 - (1 - v) * 0.38, -0.070 + 0.010 * np.sin(u * 11 + 1) * (1.3 - v)), 22, 14, T, low=(6, 4), solid=0.006, size=(0.34, 0.38))
        cushion((0.04, 0.20, -0.02), (0.42, 0.25, 0.30), cloth((0.80, 0.46, 0.36), 0.5, worn=0.4), 0.6, cloth((0.3, 0.3, 0.32)), turn=0.2); tube(spline([(-0.06, 0.31, 0.06), (-0.05, 0.42, 0.08), (0.10, 0.44, 0.08), (0.14, 0.31, 0.06)], 14), 0.010, cloth((0.3, 0.3, 0.32)), low=5); cushion((-0.05, 1.575, -0.05), (0.30, 0.09, 0.24), cloth((0.95, 0.94, 0.90), 0.6), 0.5, turn=-0.1)
    box((0, 0.03, -0.02), (0.57, 0.06, 0.53), paint((0.20, 0.21, 0.22), dirt=0.9), 0.003, faces="xXyYzZ")
    with at((-0.284, 0, 0.283) if open_ else (-0.284, 0, 0.283), -1.86 if open_ else 0.0):
        box((0.284, 0.98, 0.009), (0.568, 1.815, 0.020), P, 0.004, cuts=3)
        with fine():
            for y0 in (1.60, 0.24):
                for k in range(5): sheet(lambda u, v, y=y0 + k * 0.032: (0.284 + (u - 0.5) * 0.30, y + v * 0.017, 0.0195 + 0.0085 * np.sin(np.clip(v * 1.15, 0, 1) * math.pi) * np.clip(np.minimum(u, 1 - u) * 18, 0, 1)), 20, 8, P); box((0.284, y0 + k * 0.032 - 0.001, 0.0192), (0.28, 0.004, 0.0012), K, 0)
            sweep([(0, 0), (0.008, 0), (0.004, 0.0035)], [(0.284 + a, 0.98 + b, 0.0190) for a, b in rrect(0, 0, 0.51, 1.755, 0.012)], P, up=(0, 0, 1), closed=True)
            for y in (0.35, 1.61): rod((0.004, y - 0.045, 0.012), (0.004, y + 0.045, 0.012), 0.0075, M)
        plate(rrect(0.094, 1.33, 0.10, 0.07, 0.008), (0.019, 0.0225), enamel((0.97, 0.97, 0.94), 0.3, 0.2), bev=0.0008); [screw((0.094 + e * 0.041, 1.33, 0.0225), (0, 0, 1), 0.003) for e in (-1, 1)]
        plate(rrect(0.485, 1.0, 0.062, 0.17, 0.010), (0.019, 0.0225), M, bev=0.0008); tube([(0.485, 0.945, 0.022), (0.485, 0.945, 0.046), (0.485, 1.055, 0.046), (0.485, 1.055, 0.022)], 0.0055, M, bend=0.012, low=5, steps=3); [screw((0.485 + e * 0.022, 1.0 + f * 0.073, 0.0225), (0, 0, 1), 0.0035) for e in (-1, 1) for f in (-1, 1)]
        if not open_: box((0.533, 0.905, 0.034), (0.034, 0.030, 0.014), metal("brass", grime=0.6), 0.004); tube([(0.522, 0.918, 0.034), (0.522, 0.942, 0.034), (0.544, 0.942, 0.034), (0.544, 0.918, 0.034)], 0.0028, M, bend=0.010, low=4, steps=2)


@model("pool", 165, 0.014, "")
def locker():
    """0.60 by 1.90 by 0.60, its door at +z; white, what colour it is is said where it stands."""
    locker_(False)


@model("pool", 165, 0.014, "")
def locker_open():
    """Somebody's things are still in it."""
    locker_(True)


@model("pool", 150, 0.012, "y")
def pool_bench():
    """3.0 long, 0.49 up."""
    O = wood((0.78, 0.60, 0.40), wear=0.7, varnish=0.35, grime=0.6); P = enamel(W_, 0.6, 0.5); K = rubber()
    for k in range(5): box((jit(0.004), 0.472, -0.184 + k * 0.092), (3.0, 0.028, 0.076), O, 0.007, cuts=4, puff=wob(k + 3, 0.7, 0.0018), segs=3)
    for x in (-1.2, 0.0, 1.2):
        tube([(x, 0.012, -0.19), (x, 0.440, -0.19), (x, 0.440, 0.19), (x, 0.012, 0.19)], 0.017, P, bend=0.05, low=7, steps=3); [lathe([(0, 0.024), (0.03, 0.024), (0.034, 0.019)], K, (x, 0, z), low=8) for z in (-0.19, 0.19)]; [screw((x, 0.4862, -0.184 + k * 0.092), (0, 1, 0), 0.0055) for k in range(5)]
    tube([(-1.2, 0.16, 0), (1.2, 0.16, 0)], 0.012, P, low=6); [rod((x, 0.16, -0.19), (x, 0.16, 0.19), 0.011, P, low=6) for x in (-1.2, 0.0, 1.2)]


@model("pool", 420, 0.010, "z")
def hook():
    """Two, on a plate; the wall's at z = 0."""
    M = steel(0.14); plate(rrect(0, 0, 0.040, 0.10, 0.018), (0, 0.004), M, bev=0.001); tube(spline([(0, 0.022, 0.002), (0, 0.030, 0.045), (0, 0.062, 0.078), (0, 0.082, 0.080)], 14), [0.006, 0.0055, 0.0055, 0.006], M, low=6); lump((0, 0.086, 0.080), (0.010, 0.010, 0.010), M, 1, 0.0, n=3); tube(spline([(0, -0.020, 0.002), (0, -0.034, 0.030), (0, -0.026, 0.052), (0, -0.010, 0.056)], 12), 0.005, M, low=6); lump((0, -0.006, 0.056), (0.008, 0.008, 0.008), M, 1, 0.0, n=3); [screw((0, y, 0.004), (0, 0, 1), 0.004) for y in (0.038, -0.040)]


@model("pool", 260, 0.012, "")
def towel_hung():
    """From a hook at the origin (the wall's 0.075 behind it): 0.88 long. White; tint it."""
    C = cloth((0.94, 0.93, 0.91), 0.55, how="plain", grime=0.25, dust=0); S = cloth((0.60, 0.72, 0.76), 0.55)
    def f(u, v, off=0.0, l=0.86): t = 1 - v; w = 0.030 + 0.30 * np.clip(t * 1.9, 0, 1) ** 0.62 * (1 - 0.10 * t); a = (u - 0.5) * 2; return a * w * 0.5 + 0.012 * np.sin(t * 5), 0.006 - t * l - 0.03 * np.abs(a) * np.clip(1 - t * 3, 0, 1), off + (0.030 * np.sin(u * 15.0 + off * 40) * (0.35 + 0.65 * t) * np.exp(-0.6 * t)) + 0.012 * np.sin(u * 27 + 2) * t
    sheet(lambda u, v: f(u, v, 0.012), 60, 44, C, low=(13, 9), solid=0.007, size=(0.5, 0.86)); sheet(lambda u, v: f(u, v, -0.034, 0.66), 50, 34, C, low=(9, 6), solid=0.007, size=(0.5, 0.66))
    with fine(): [sheet(lambda u, v, t=t, h=h: tuple(p + d for p, d in zip(f(u, 1 - (t + (1 - v) * h), 0.012), (0, 0, 0.0052))), 60, 4, S) for t, h in ((0.86, 0.018), (0.895, 0.040), (0.955, 0.018))]


@model("pool", 420, 0.008, "y")
def flipflops():
    for s, t, p in ((1, 0.14, (0.085, 0, 0.0)), (-1, -0.24, (-0.075, 0, 0.03))):
        with at(p, t):
            S = [(0.030, -0.128), (0.040, -0.09), (0.036, -0.02), (0.045, 0.05), (0.047, 0.09), (0.036, 0.125), (0.008, 0.138), (-0.022, 0.130), (-0.040, 0.10), (-0.044, 0.06), (-0.034, -0.02), (-0.034, -0.09), (-0.022, -0.125), (0.004, -0.136)]; S = [(x * s, -z) for x, z in S][::s]
            plate(S, (0.0, 0.007), rubber((0.90, 0.90, 0.88), dust=0.2), bev=0.002, axis="y", smooth=60); plate(S, (0.007, 0.022), rubber((0.24, 0.48, 0.60), dust=0.3), bev=0.004, axis="y", smooth=60)
            for e in (-1, 1): tube(spline([(0.004 * s, 0.022, 0.088), (e * 0.022, 0.044, 0.055), (e * 0.040, 0.042, 0.012), (e * 0.036, 0.018, -0.030)], 16), [0.0035, 0.005, 0.0055, 0.004], rubber((0.92, 0.88, 0.80), dust=0.2), low=5, flat=1.6)
            with fine(): [box((0, 0.0222, z), (0.050, 0.0010, 0.0016), rubber((0.16, 0.34, 0.44)), 0) for z in np.linspace(-0.11, 0.10, 24)]


@model("pool", 260, 0.012, "z")
def basin():
    """Hung on a wall (z = 0): its rim 0.82 up; a tap, a trap, a looking-glass over it with a shelf."""
    C = glaze((0.96, 0.96, 0.94), 0.6); M = steel(0.13); n = 40 if now.hi else 16
    def ring_(w, d, y, q, c=0.235): out = []; a = np.arange(n) / n * TAU; e = 2.6; x = np.sign(np.cos(a)) * np.abs(np.cos(a)) ** (2 / e) * w; z = np.sign(np.sin(a)) * np.abs(np.sin(a)) ** (2 / e) * d; return np.stack([x, 0 * a + y, np.maximum(c + z, 0.004)], -1)[::-1]
    rings([ring_(0.10, 0.09, 0.62, 0, 0.17), ring_(0.17, 0.15, 0.66, 0, 0.20), ring_(0.255, 0.215, 0.74, 0), ring_(0.275, 0.232, 0.80, 0), ring_(0.280, 0.236, 0.822, 0), ring_(0.272, 0.228, 0.832, 0), ring_(0.236, 0.165, 0.828, 0, 0.265), ring_(0.222, 0.152, 0.810, 0, 0.265), ring_(0.17, 0.11, 0.74, 0, 0.262), ring_(0.06, 0.04, 0.705, 0, 0.255), ring_(0.020, 0.018, 0.700, 0, 0.255)], C, smooth=60)
    lathe([(0, 0.026), (0.003, 0.026), (0.004, 0.018), (0.001, 0.016), (0.001, 0)], M, (0, 0.7015, 0.255), low=10); lathe([(0, 0.030), (0.006, 0.030), (0.012, 0.020), (0.10, 0.016), (0.11, 0.019), (0.125, 0.019), (0.130, 0.012)], M, (0, 0.828, 0.062), low=10); tube(spline([(0, 0.905, 0.066), (0, 0.935, 0.10), (0, 0.930, 0.16), (0, 0.895, 0.178)], 16), [0.012, 0.012, 0.011, 0.011], M, low=8)
    for s in (-1, 1):
        rod((0, 0.955, 0.062), (s * 0.048, 0.962, 0.062), 0.0065, M, low=6); lump((s * 0.054, 0.963, 0.062), (0.011, 0.011, 0.011), M, 1, 0, n=3)
    lathe([(0, 0.012), (0.012, 0.016), (0.016, 0.014), (0.017, 0)], M, (0, 0.957, 0.062), low=8); tube([(0, 0.64, 0.17), (0, 0.47, 0.17), (0, 0.43, 0.17), (0, 0.43, 0.10), (0, 0.50, 0.08), (0, 0.50, 0.0)], 0.0165, M, bend=0.035, low=8, steps=4); lathe([(0, 0.046), (0.004, 0.044), (0.010, 0.020)], M, (0, 0.50, 0), (0, 0, 1), low=10); [lathe([(0, 0.022), (0.026, 0.022), (0.028, 0.018)], M, (0, y, 0.17), low=8) for y in (0.60, 0.485)]
    [tube([(s * 0.10, 0.90 - 0.2, 0.05), (s * 0.10, 0.42, 0.05), (s * 0.10, 0.42, 0)], 0.007, M, bend=0.03, low=5, steps=2) for s in (-1, 1)]; [lathe([(0, 0.020), (0.004, 0.019), (0.009, 0.009)], M, (s * 0.10, 0.42, 0), (0, 0, 1), low=8) for s in (-1, 1)]
    plate(rrect(0, 1.52, 0.60, 0.80, 0.03), (0.010, 0.016), metal("steel", rough=0.035, brushed=0.0, grime=0.35, dust=0.05, col=(0.86, 0.89, 0.90)), bev=0.004); [lathe([(0, 0.013), (0.010, 0.013), (0.016, 0.009), (0.017, 0)], M, (x, y, 0.010), (0, 0, 1), low=8) for x in (-0.26, 0.26) for y in (1.16, 1.88)]
    box((0, 1.055, 0.062), (0.52, 0.007, 0.115), plastic((0.80, 0.88, 0.87), 0.08), 0.002); [tube([(x, 1.045, 0.0), (x, 1.045, 0.11), (x, 1.062, 0.118)], 0.005, M, bend=0.01, low=5, steps=2) for x in (-0.22, 0.22)]
    lathe([(0, 0.030), (0.002, 0.033), (0.085, 0.036), (0.087, 0.034), (0.004, 0.030), (0.004, 0)], glaze((0.60, 0.78, 0.80)), (-0.15, 1.059, 0.06), low=10); [tube([(-0.15 + dx * 0.2, 1.065, 0.06), (-0.15 + dx, 1.225, 0.06 + dz)], 0.0042, plastic(c, 0.3), low=4) for dx, dz, c in ((0.045, 0.01, (0.92, 0.50, 0.42)), (-0.035, 0.022, (0.94, 0.94, 0.90)))]; cushion((0.13, 1.071, 0.06), (0.085, 0.026, 0.055), plastic((0.96, 0.90, 0.78), 0.5), 0.5)


@model("pool", 150, 0.012, "z")
def pool_doors():
    """Two, of glass, in steel; 1.60 wide, 2.44 high, outside's behind them. The glass is put in where they stand."""
    P = enamel((0.90, 0.92, 0.91), 0.5, 0.5); M = steel(0.16)
    for x in (-0.86, 0.86): box((x, 1.182, 0), (0.12, 2.364, 0.13), P, 0.006, cuts=3)
    box((0, 2.43, 0), (1.84, 0.13, 0.13), P, 0.006, cuts=2); box((0, 0.012, 0), (1.62, 0.024, 0.13), metal("dull"), 0.004)
    for s in (-1, 1):
        for x in (0.036, 0.762): box((s * x, 1.20, 0.0), (0.066, 2.34, 0.046), P, 0.004, cuts=3)
        for y, h in ((0.115, 0.17), (1.02, 0.06), (2.325, 0.085)): box((s * 0.399, y, 0.0), (0.66, h, 0.046), P, 0.004, cuts=1)
        tube([(s * 0.115, 0.72, 0.022), (s * 0.115, 0.72, 0.075), (s * 0.115, 1.42, 0.075), (s * 0.115, 1.42, 0.022)], 0.014, M, bend=0.03, low=8, steps=3); [rod((s * 0.800, y - 0.05, 0.028), (s * 0.800, y + 0.05, 0.028), 0.010, M, low=6) for y in (0.25, 1.25, 2.15)]
        with fine(): sweep([(0, 0), (0.010, 0), (0.0, 0.009)], [(s * 0.399 + a, 0.60 + b, 0.0225) for a, b in rrect(0, 0, 0.652, 0.782, 0.003, 2)][::-1], rubber((0.22, 0.24, 0.25)), up=(0, 0, 1), closed=True)
        box((s * 0.38, 2.38, 0.050), (0.30, 0.045, 0.05), metal("dull"), 0.006); tube([(s * 0.26, 2.38, 0.076), (s * 0.10, 2.38, 0.16), (s * 0.30, 2.40, 0.068)], 0.006, metal("dull"), low=4)


@model("pool", 120, 0.012, "Y")
def troffer():
    """A metre of the tray the changing room's lamps are in: 0.46 by 1.006, fins across it. The light's above y = 0.055; z along it."""
    P = enamel((0.92, 0.93, 0.92), 0.3, 0.3); [box((s * 0.215, 0.05, 0), (0.030, 0.10, 1.006), P, 0.003, cuts=1) for s in (-1, 1)]; F = metal("steel", rough=0.10, grime=0.5)
    for k in range(6): sweep([(0.0, 0.0), (0.011, 0.045), (0.009, 0.045), (0.0, 0.008), (-0.009, 0.045), (-0.011, 0.045)], [(-0.20, 0.010, -0.42 + k * 0.168), (0.20, 0.010, -0.42 + k * 0.168)], F, up=(0, 1, 0), smooth=30)
    with fine(): [screw((s * 0.215, 0.0, z), (0, -1, 0), 0.004) for s in (-1, 1) for z in (-0.4, 0.4)]


# ---------------------------------------------------------------- the halls

@model("pool", 170, 0.014, "z")
def radiator():
    """Cast iron, painted every ten years: 1.36 by 0.66; its middle's at the origin, the wall 0.10 behind it."""
    P = enamel((0.93, 0.92, 0.88), 0.55, 0.7); M = metal("brass", grime=0.8); n = 13
    for k in range(n):
        x = -0.60 + k * 0.10
        with part() if k == 0 else at() as q:
            if k == 0:
                q0 = q
                for z in (-0.042, 0.0, 0.042): tube([(x, -0.265, z), (x, 0.265, z)], 0.017 if z else 0.019, P, low=4, flat=0.75, up=(1, 0, 0))
                for y in (-0.275, 0.275): cushion((x, y, 0), (0.092, 0.075, 0.150), P, 0.85, n=8) if now.hi else box((x, y, 0), (0.090, 0.070, 0.142), P, 0.022)
            else: again(q0, (k * 0.10, 0, 0))
    for y in (-0.275, 0.275): [lathe([(0, 0.030), (0.03, 0.030), (0.04, 0.022), (0.045, 0)], P, (s * 0.645, y, 0), (s, 0, 0), low=8) for s in (-1, 1)]
    for s in (-1, 1): [box((s * 0.55, -0.335, z), (0.045, 0.07, 0.030), P, 0.010) for z in (-0.045, 0.045)]; box((s * 0.45, 0.19, -0.085), (0.03, 0.05, 0.06), P, 0.004)
    tube([(0.66, -0.275, 0), (0.74, -0.275, 0), (0.74, -0.275, 0), (0.74, -0.52, 0), (0.74, -0.52, -0.10)], 0.012, P, bend=0.03, low=6, steps=2); lathe([(-0.03, 0.017), (0.02, 0.019), (0.03, 0.014), (0.045, 0.014), (0.048, 0.030), (0.085, 0.027), (0.095, 0.018), (0.096, 0)], M, (0.74, -0.275, 0), low=9); lathe([(0, 0.012), (0.014, 0.012), (0.016, 0.006)], M, (-0.69, 0.275, 0), (-1, 0, 0), low=6)


@model("pool", 200, 0.012, "")
def ladder():
    """Over the pool's edge (x = 0): the deck's toward +x, the water's toward -x. 0.50 wide, down to -1.6."""
    M = steel(0.13, 0.35); D = metal("steel", brushed=0.2, grime=0.4)
    for s in (-1, 1): tube([(0.50, 0.0, s * 0.25), (0.50, 0.58, s * 0.25), (0.34, 0.86, s * 0.25), (0.06, 0.86, s * 0.25), (-0.10, 0.62, s * 0.25), (-0.10, -1.52, s * 0.25), (-0.005, -1.62, s * 0.25)], 0.021, M, bend=0.16, low=9, steps=5); lathe([(0, 0.055), (0.006, 0.055), (0.014, 0.046), (0.024, 0.024), (0.040, 0.0235)], M, (0.50, 0, s * 0.25), low=12); lathe([(0, 0.032), (0.02, 0.032), (0.03, 0.022)], rubber((0.88, 0.88, 0.86)), (0.0, -1.62, s * 0.25), (-1, 0, 0), low=8)
    for k in range(4):
        y = -0.32 - k * 0.32; box((-0.10, y, 0), (0.085, 0.026, 0.47), M, 0.008, faces="xXyYzZ")
        with fine(): [box((-0.10 + a * 0.013, y + 0.0135, z), (0.006, 0.003, 0.016), D, 0.0012) for a in range(-2, 3) for z in np.arange(-0.205, 0.21, 0.024)]
        for s in (-1, 1): lathe([(0, 0.030), (0.012, 0.030), (0.016, 0.022)], M, (-0.10, y, s * 0.228), (0, 0, -s), low=8)


@model("pool", 250, 0.012, "z")
def lifebelt():
    """On its board: 0.80 by 0.92, the wall's at z = 0."""
    B = painted_wood((0.44, 0.68, 0.70), wear=0.5, crack=0.5); C = cloth((0.95, 0.94, 0.90), 0.5, grime=0.6, worn=0.5); R = cloth((0.90, 0.34, 0.25), 0.5, grime=0.5, worn=0.5); K = cloth((0.92, 0.88, 0.78), 0.8, grime=0.6); a = np.linspace(0, TAU, 9)
    [box((-0.30 + k * 0.20, 0, 0.012), (0.197, 0.92, 0.022), B, 0.003, cuts=2) for k in range(4)]; [box((0, y, 0.026), (0.76, 0.055, 0.010), B, 0.003) for y in (-0.40, 0.40)]
    for k in range(8): t = np.linspace(a[k], a[k + 1], 7); tube([(math.sin(q) * 0.270, math.cos(q) * 0.270, 0.105) for q in t], 0.066 + 0.0014 * (k % 2), R if k % 2 else C, low=9, flat=1.22, up=(0, 0, 1), caps=False) if False else tube([(math.sin(q) * 0.270, math.cos(q) * 0.270, 0.105) for q in t], 0.066 + 0.0014 * (k % 2), R if k % 2 else C, low=9)
    t = np.linspace(0, TAU, 97 if now.hi else 33); tube([(math.sin(q) * (0.352 + 0.022 * math.cos(q * 4 + math.pi) ** 1), math.cos(q) * (0.352 + 0.022 * math.cos(q * 4 + math.pi)), 0.108) for q in t][:-1], 0.0068, K, low=4, closed=True)
    for q in (0.785, 2.356, 3.927, 5.498): [tube([(math.sin(q + d) * (0.27 + 0.071 * math.cos(b)), math.cos(q + d) * (0.27 + 0.071 * math.cos(b)), 0.105 + 0.071 * math.sin(b)) for b in np.linspace(-1.4, 4.5, 14)], 0.005, K, n=6, low=4) for d in (-0.03, 0.0, 0.03) if now.hi or d == 0]
    M = galv(rust=0.3); [tube([(x, 0.19, 0.02), (x, 0.185, 0.155), (x, 0.235, 0.182)], 0.008, M, bend=0.02, low=6, steps=2) for x in (-0.10, 0.10)]; [screw((-0.30 + k * 0.20, y, 0.031), (0, 0, 1), 0.005) for k in range(4) for y in (-0.40, 0.40)]
    with fine(): [words("SOLAS", 0.055, paint((0.20, 0.30, 0.36), wear=0.4), (0, 0.0, 0.0245), 0.0006)]


@model("pool", 230, 0.010, "z")
def pool_clock():
    """0.74 across; its hands are put on at z = 0.062."""
    R = 0.36; F = enamel((0.97, 0.97, 0.94), 0.15, 0.2); K = paint((0.10, 0.12, 0.14), wear=0.1); lathe([(0, R + 0.012), (0.045, R + 0.012), (0.068, R + 0.004), (0.074, R - 0.010), (0.070, R - 0.022), (0.052, R - 0.026)], paint((0.24, 0.40, 0.48), wear=0.5, rust=0.4), d=(0, 0, 1), low=30, smooth=50); lathe([(0.050, R - 0.02), (0.050, 0)], F, d=(0, 0, 1), low=30)
    with fine():
        for k in range(60): a = k * TAU / 60; w, l = (0.014, 0.055) if k % 15 == 0 else (0.010, 0.040) if k % 5 == 0 else (0.0035, 0.018); box((math.sin(a) * (R * 0.86 - l / 2), math.cos(a) * (R * 0.86 - l / 2), 0.0503), (w, l, 0.0008), K, 0, tilt=(0, 0, -a))
        for k in range(1, 13): a = k * TAU / 12; words(str(k), 0.058, K, (math.sin(a) * R * 0.62, math.cos(a) * R * 0.62, 0.0502), 0.0006)


@model("pool", 230, 0.008, "")
def pool_hand():
    """Points up from the origin; 0.27 long."""
    K = paint((0.10, 0.12, 0.14), wear=0.3); plate([(-0.011, -0.055), (0.011, -0.055), (0.012, 0.0), (0.005, 0.27), (-0.005, 0.27), (-0.012, 0.0)], (0, 0.003), K, bev=0.0006); lathe([(0, 0.017), (0.006, 0.017), (0.009, 0.010), (0.009, 0)], metal("brass"), d=(0, 0, 1), low=10)


@model("pool", 210, 0.012, "z")
def pool_sign():
    """0.60 by 0.80: don't run, don't dive, wash first, breathe."""
    P = enamel((0.96, 0.97, 0.95), 0.35, 0.4); K = paint((0.12, 0.15, 0.18), wear=0.2); plate(rrect(0, 0, 0.60, 0.80, 0.03), (0.008, 0.012), P, bev=0.002); [lathe([(0, 0.011), (0.012, 0.011)], steel(), (x, y, 0), (0, 0, 1), low=6) for x in (-0.265, 0.265) for y in (-0.365, 0.365)]; [screw((x, y, 0.012), (0, 0, 1), 0.006) for x in (-0.265, 0.265) for y in (-0.365, 0.365)]
    if not now.hi: return
    z = 0.0122
    for k, (x, y) in enumerate(((-0.14, 0.215), (0.14, 0.215), (-0.14, -0.135), (0.14, -0.135))):
        C = paint(RED_ if k < 2 else BLUE, wear=0.25); lathe([(0, 0.118), (0.0009, 0.118), (0.0009, 0.100), (0, 0.100)], C, (x, y, z), (0, 0, 1)) if k < 2 else lathe([(0, 0.118), (0.0009, 0.118), (0.0009, 0.0)], C, (x, y, z), (0, 0, 1)); F = K if k < 2 else paint((0.97, 0.97, 0.95), wear=0.15)
        limb = lambda *p, q=0.0085: tube([(x + a, y + b, z + 0.0012) for a, b in p], q, F, n=10, flat=5.0, up=(0, 0, 1), bend=0.01) if False else [plate([(x + a0 + nx, y + b0 + ny), (x + a0 - nx, y + b0 - ny), (x + a1 - nx, y + b1 - ny), (x + a1 + nx, y + b1 + ny)][::-1], (z + 0.0009, z + 0.0016), F, bev=0.0002) for (a0, b0), (a1, b1) in zip(p[:-1], p[1:]) for l in [math.hypot(a1 - a0, b1 - b0)] for nx, ny in [(-(b1 - b0) / l * q, (a1 - a0) / l * q)]]
        head = lambda a, b, q=0.017: lathe([(0.0009, q), (0.0016, q), (0.0016, 0)], F, (x + a, y + b, z), (0, 0, 1), 24)
        if k == 0: head(0.030, 0.064); limb((0.020, 0.040), (-0.004, -0.008), q=0.014); limb((0.018, 0.036), (0.046, 0.016), (0.062, 0.030), q=0.006); limb((0.016, 0.036), (-0.018, 0.030), (-0.030, 0.006), q=0.006); limb((-0.002, -0.010), (0.030, -0.028), (0.022, -0.066)); limb((-0.006, -0.010), (-0.022, -0.040), (-0.058, -0.044))
        if k == 1: head(-0.034, 0.020); limb((-0.016, 0.032), (0.030, 0.058), q=0.014); limb((0.030, 0.058), (0.074, 0.058)); limb((-0.018, 0.026), (-0.052, -0.014), q=0.006); limb((-0.07, -0.044), (-0.035, -0.034), (0.0, -0.044), (0.035, -0.034), (0.07, -0.044), q=0.005); limb((0.02, 0.012), (0.075, 0.012), (0.075, -0.030), q=0.006)
        if k == 2: head(0, 0.030); limb((0, 0.008), (0, -0.038), q=0.016); limb((-0.008, -0.040), (-0.010, -0.082)); limb((0.008, -0.040), (0.010, -0.082)); limb((-0.030, 0.085), (0.030, 0.085), q=0.006); [limb((a, 0.074 - 0.006 * (j % 2)), (a * 1.25, 0.058 - 0.006 * (j % 2)), q=0.002) for j, a in enumerate((-0.026, -0.013, 0, 0.013, 0.026))]; limb((-0.018, 0.004), (-0.030, -0.036), q=0.006); limb((0.018, 0.004), (0.030, -0.036), q=0.006)
        if k == 3: head(0, 0.048); limb((0, 0.026), (0, -0.026), q=0.017); limb((-0.060, -0.044), (0.0, -0.030), (0.060, -0.044), q=0.010); limb((-0.016, 0.020), (-0.044, -0.020), (-0.050, -0.034), q=0.006); limb((0.016, 0.020), (0.044, -0.020), (0.050, -0.034), q=0.006); [limb((-0.03 + j * 0.03, 0.078), (-0.024 + j * 0.03, 0.090), q=0.002) for j in range(3)]


@model("pool", 170, 0.012, "y")
def block():
    """To dive in from: the water's toward -x. 0.52 across, 0.70 up."""
    G = grout(); box((0, 0.30, 0), (0.484, 0.60, 0.504), G if now.hi else glaze(), 0.002, faces="xXyzZ", cuts=2)
    xs, ys = np.linspace(-0.25, 0.25, 6), np.linspace(0, 0.60, 7)
    for t in range(4):
        with at((0, 0, 0), t * math.pi / 2): tiles(xs * (1.04 if t % 2 == 0 else 1.0), ys, 0.252 if t % 2 == 0 else 0.242, W_, seed=t + 4)
    with at((-0.05, 0.645, 0), 0, (0, 0.13)):
        box((0, 0, 0), (0.64, 0.036, 0.56), plastic((0.44, 0.72, 0.72), 0.42, grime=0.7, scuff=1.0), 0.012, segs=5); box((0.0, 0.019, 0), (0.56, 0.006, 0.50), rubber((0.30, 0.42, 0.44), dust=0.5), 0.003)
        with fine(): [lathe([(0, 0.0052), (0.0022, 0.004), (0.0024, 0)], rubber((0.24, 0.36, 0.38)), (x, 0.022, z), n=10) for x in np.arange(-0.26, 0.27, 0.026) for z in np.arange(-0.23, 0.235, 0.026)]
    for z in (-0.17, 0.17): tube([(-0.262, 0.44, z), (-0.31, 0.44, z), (-0.31, 0.44, -z) if z < 0 else (-0.31, 0.44, 0.0)], 0.012, steel(), bend=0.03, low=7, steps=3) if z < 0 else rod((-0.31, 0.44, 0.13), (-0.262, 0.44, 0.17), 0.012, steel(), low=7)
    for z in (-0.17, 0.17): lathe([(0, 0.024), (0.004, 0.024), (0.008, 0.013)], steel(), (-0.260, 0.44, z), (-1, 0, 0), low=8)


@model("pool", 150, 0.012, "")
def lifeguard():
    """A high chair, looking toward +z."""
    P = enamel((0.94, 0.95, 0.93), 0.6, 0.6); O = wood((0.80, 0.62, 0.42), wear=0.7, varnish=0.3, grime=0.6); K = rubber()
    for sx in (-1, 1):
        for sz in (-1, 1): tube([(sx * 0.42, 0.01, sz * 0.42), (sx * 0.27, 1.62, sz * 0.26)], 0.025, P, low=8); lathe([(0, 0.034), (0.045, 0.034), (0.05, 0.026)], K, (sx * 0.42, 0, sz * 0.42), low=8)
        tube([(sx * 0.27, 1.60, -0.26), (sx * 0.28, 2.42, -0.34)], 0.021, P, low=7); lathe([(0, 0.023), (0.012, 0.022), (0.016, 0)], K, (sx * 0.28, 2.42, -0.34), (0, 1, -0.1), low=7); tube([(sx * 0.29, 1.92, -0.29), (sx * 0.31, 1.92, 0.24), (sx * 0.28, 1.60, 0.26)], 0.017, P, bend=0.07, low=7, steps=3); box((sx * 0.31, 1.945, -0.02), (0.055, 0.022, 0.40), O, 0.008)
        tube([(sx * 0.383, 0.42, 0.382), (sx * 0.383, 0.42, -0.382)], 0.014, P, low=6); tube([(sx * 0.383, 0.42, -0.382), (sx * 0.312, 1.20, 0.303)], 0.012, P, low=5)
    for k in range(5): f = (k + 1) / 6; a = 0.42 - 0.15 * f; y = 1.62 * f; tube([(-a, y, 0.42 - 0.16 * f), (a, y, 0.42 - 0.16 * f)], 0.016, P, low=6); box((0, y + 0.017, 0.42 - 0.16 * f), (a * 1.7, 0.006, 0.030), rubber((0.36, 0.56, 0.60)), 0.002) if k < 5 else None
    tube([(-0.40, 0.30, -0.392), (0.40, 0.30, -0.392)], 0.014, P, low=6)
    for k in range(5): box((0, 1.640, -0.20 + k * 0.105), (0.58, 0.024, 0.088), O, 0.007, cuts=1)
    for k in range(4): box((0, 1.86 + k * 0.15, -0.283 - k * 0.0145), (0.57, 0.11, 0.020), O, 0.007, tilt=(-0.10, 0, 0), cuts=1)
    cushion((0.03, 1.675, 0.01), (0.46, 0.050, 0.44), cloth((0.93, 0.76, 0.66), 0.6, how="stripes", second=(0.96, 0.94, 0.88), worn=0.5), 0.5, cloth((0.9, 0.88, 0.82))); tube(spline([(0.30, 2.30, -0.32), (0.345, 2.16, -0.29), (0.34, 1.98, -0.27)], 12), 0.0022, cloth((0.8, 0.25, 0.2)), low=3); cushion((0.34, 1.96, -0.27), (0.020, 0.024, 0.045), plastic((0.95, 0.55, 0.25)), 0.5)


@model("pool", 120, 0.014, "y")
def roller():
    """The cover for the pool, rolled up: 3.6 along z."""
    M = galv(rust=0.35); C = plastic((0.36, 0.62, 0.74), 0.46, grime=0.8, dust=0.6, scuff=1.0); K = rubber()
    for s in (-1, 1): tube([(-0.30, 0.10, s * 1.75), (-0.02, 0.62, s * 1.75), (0.30, 0.10, s * 1.75)], 0.021, M, bend=0.05, low=7, steps=2); [(lathe([(-0.02, 0), (-0.02, 0.055), (-0.014, 0.062), (0.014, 0.062), (0.02, 0.055), (0.02, 0)], K, (x, 0.062, s * 1.75), (0, 0, 1), low=12), box((x, 0.10, s * 1.75), (0.032, 0.085, 0.055), M, 0.003)) for x in (-0.30, 0.30)]; tube([(-0.30, 0.10, s * 1.75), (0.30, 0.10, s * 1.75)], 0.014, M, low=6); lathe([(-0.03, 0.045), (0.05, 0.045), (0.055, 0.030)], M, (0, 0.60, s * 1.75), (0, 0, s), low=10)
    tube([(0, 0.60, 1.80), (0, 0.60, 1.87), (0.0, 0.82, 1.87), (0, 0.82, 1.95)], 0.012, M, bend=0.02, low=6, steps=2); rod((0, 0.82, 1.90), (0, 0.82, 2.0), 0.017, K, low=7); n = 120 if now.hi else 22; Z_ = np.linspace(-1.62, 1.62, 60 if now.hi else 9)
    def rad(a, z): return 0.262 + 0.014 * np.sin(z * 1.3 + 0.5) + 0.006 * np.sin(a * 2 + z * 5) + 0.004 * np.sin(z * 31 + a * 3)
    rings([[(math.cos(a) * rad(a, z), 0.60 + math.sin(a) * rad(a, z), z) for a in np.arange(n) / n * TAU] for z in Z_], C, smooth=60, loc=None)
    if now.hi: [lathe([(0, 0.018 + k * 0.024), (0.004, 0.018 + k * 0.024), (0.004, 0.026 + k * 0.024), (0, 0.026 + k * 0.024)], C, (0, 0.60, s * 1.62), (0, 0, s)) for k in range(10) for s in (-1, 1)]
    sheet(lambda u, v: (0.262 + 0.012 * np.sin(v * 3) + 0.010 * np.sin(u * 12) * (1 - v), 0.14 + v * 0.46 + 0.01 * np.sin(u * 7) * (1 - v), (0.5 - u) * 3.16), 70, 14, C, solid=0.006, low=(9, 2), size=(3.2, 0.5)); [tube([(math.cos(a) * 0.288, 0.60 + math.sin(a) * 0.288, z) for a in np.linspace(0.2, TAU - 0.25, 30 if now.hi else 12)], 0.012, cloth((0.24, 0.26, 0.28), 0.5), low=4, flat=3.0) for z in (-0.9, 0.85)]


@model("pool", 200, 0.012, "y")
def floats():
    """To learn with: a heap of boards."""
    q = np.random.default_rng(5); cols = [(0.90, 0.44, 0.34), (0.95, 0.78, 0.38), (0.38, 0.64, 0.74), (0.93, 0.93, 0.90)]
    for k in range(7):
        F = rubber(cols[k % 4], 0.8, dust=0.4, grime=0.6); w, l = 0.145, 0.225; S = [(-w, -l), (w, -l), (w, l * 0.35), (w * 0.86, l * 0.72), (w * 0.45, l * 0.95), (0, l), (-w * 0.45, l * 0.95), (-w * 0.86, l * 0.72), (-w, l * 0.35)]
        with at((q.normal(0, 0.018), 0.003 + k * 0.040, q.normal(0, 0.018)), q.normal(0, 0.16) + (math.pi if k == 4 else 0), (q.normal(0, 0.006), q.normal(0, 0.01))): plate(S, (0, 0.036), F, bev=0.009, axis="y", smooth=60); (words("SOLAS", 0.035, rubber(tuple(np.asarray(cols[k % 4]) * 0.6)), (0, 0.0362, 0.03), 0.0005, axis="y") if k == 6 else None)


@model("pool", 190, 0.012, "")
def noodles():
    """Three long ones, stood up against the wall (x = 0 behind them; they lean on it at 1.45)."""
    for k, c in enumerate(((0.95, 0.78, 0.38), (0.38, 0.64, 0.74), (0.90, 0.44, 0.34))): F = rubber(c, 0.85, dust=0.4, grime=0.5); P = spline([(0.30 - 0.03 * k, 0.0, k * 0.10), (0.20, 0.55, k * 0.10 + 0.01), (0.075, 1.15, k * 0.095), (0.036, 1.50 + 0.03 * k, k * 0.085 - 0.02)], 26); tube(P, 0.034, F, low=8); [lathe([(0, 0.011), (0.0004, 0)], paint((0.05, 0.05, 0.05), wear=0), P[e], P[e] - P[e + (1 if e == 0 else -1)], 16) for e in (0, -1) if now.hi]


@model("pool", 190, 0.012, "")
def crook():
    """A pole with a crook, on two hooks, 3 m along z. The wall's at x = -0.10."""
    M = metal("dull", grime=0.6); S = steel(); rod((0, 0, 0), (0, 0, 3.0), 0.016, M, low=7); tube([(0, 0, 2.94), (0, 0.0, 3.06), (0, 0.10, 3.16), (0, 0.26, 3.12), (0, 0.30, 2.95)], 0.010, S, bend=0.07, low=6, steps=4); lathe([(0, 0.022), (0.10, 0.021), (0.105, 0.017)], rubber((0.75, 0.30, 0.25)), (0, 0, 2.88), (0, 0, 1), low=8); [lathe([(0, 0.0185), (0.30, 0.0185)], rubber(), (0, 0, z), (0, 0, 1), low=8) for z in (0.10, 1.2)]
    for z in (0.5, 2.4): plate(rrect(0, 0, 0.05, 0.11, 0.01), (-0.10, -0.095), M, bev=0.001, axis="x", at_=(0, 0, 0)) if False else box((-0.096, 0.0, z), (0.008, 0.11, 0.05), M, 0.003); tube([(-0.096, -0.02, z), (-0.03, -0.024, z), (0.0, -0.030, z), (0.028, -0.010, z), (0.030, 0.02, z)], 0.008, M, bend=0.012, low=6, steps=2)


@model("pool", 520, 0.008, "y")
def duck():
    """Rubber; 0.17 long, looks toward +z."""
    Y = plastic((0.96, 0.76, 0.20), 0.30, grime=0.5, dust=0.3, scuff=0.6); O = plastic((0.92, 0.44, 0.16), 0.3); K = plastic((0.06, 0.06, 0.07), 0.12); n = 40 if now.hi else 14
    prof = [(-0.098, 0.066, 0.004, 0.004), (-0.090, 0.066, 0.018, 0.014), (-0.070, 0.052, 0.040, 0.030), (-0.035, 0.044, 0.058, 0.043), (0.0, 0.043, 0.063, 0.045), (0.035, 0.046, 0.057, 0.045), (0.060, 0.050, 0.040, 0.036), (0.074, 0.054, 0.018, 0.018), (0.078, 0.056, 0.003, 0.003)]
    rings([[(math.cos(a) * w, max(0.001, y + math.sin(a) * h), z) for a in np.arange(n) / n * TAU] for z, y, w, h in prof], Y, smooth=80); lathe([(0, 0.044), (0.010, 0.034), (0.019, 0.0305), (0.027, 0.034), (0.042, 0.0390), (0.056, 0.0385), (0.070, 0.031), (0.079, 0.017), (0.082, 0)], Y, (0, 0.070, 0.036), low=14, smooth=80)
    for y, h in ((0.107, 0.006), (0.099, 0.005)): lump((0, y, 0.080), (0.020, h, 0.019), O, 2, 0.0, n=3, smooth=80)
    for s in (-1, 1): lump((s * 0.056, 0.056, -0.012), (0.014, 0.024, 0.044), Y, 3, 0.05, n=4, smooth=80); lump((s * 0.0185, 0.127, 0.0692), (0.0066, 0.0082, 0.0062), K, 1, 0, n=3, smooth=80)


@model("pool", 330, 0.008, "")
def dive_ring(): lathe([(math.sin(a) * 0.012 + 0.012, 0.170 + math.cos(a) * 0.015) for a in np.linspace(-math.pi, math.pi, 15)], rubber((0.90, 0.46, 0.36), 0.6, dust=0.1, grime=0.6), low=20, smooth=80)


@model("pool", 230, 0.010, "z")
def pool_light():
    """Under the water, in the wall (z = 0)."""
    M = steel(0.14, 0.7); lathe([(0, 0.192), (0.020, 0.192), (0.036, 0.186), (0.044, 0.170), (0.044, 0.146), (0.030, 0.136), (0.022, 0.134)], M, d=(0, 0, 1), low=22, smooth=45); n = 0
    lathe([(0.022, 0.136), (0.030, 0.11), (0.036, 0.06), (0.038, 0)], plastic((0.78, 0.90, 0.92), 0.06, grime=0.3), d=(0, 0, 1), low=22, smooth=80); [screw((math.cos(a) * 0.158, math.sin(a) * 0.158, 0.044), (0, 0, 1), 0.0075) for a in np.arange(6) * TAU / 6]
    with fine(): [box((0, 0.0085 * (k - 10) * 1.25, 0.0372 - abs(k - 10) * 0.0011), (math.sqrt(max(0, 0.128 ** 2 - (0.0106 * (k - 10)) ** 2)) * 2, 0.004, 0.0024), plastic((0.86, 0.95, 0.96), 0.06), 0.0011) for k in range(21)]


@model("pool", 330, 0.008, "z")
def inlet(): M = steel(0.15, 0.7); lathe([(0, 0.078), (0.008, 0.078), (0.016, 0.070), (0.020, 0.050), (0.018, 0.034), (0.002, 0.030), (0.002, 0)], M, d=(0, 0, 1), low=14, smooth=45); lathe([(0.004, 0.028), (0.016, 0.022), (0.020, 0.012), (0.012, 0.009), (0.010, 0)], plastic((0.90, 0.92, 0.92)), d=(0, 0, 1), low=10, smooth=60)


@model("pool", 200, 0.012, "")
def globe():
    """0.5 across, its middle at the origin; what it hangs by comes in at (0, 0.36, 0)."""
    lathe([(-0.245 * math.cos(a), max(0.0, 0.250 * math.sin(a))) for a in np.linspace(0, 2.72, 24 if now.hi else 11)], ceramic((0.97, 0.96, 0.92), 0.09, craze=0.0, grime=0.35, dust=0.6, chips=0.0), low=18, smooth=80); M = steel(0.20, 0.7)
    lathe([(0.205, 0.128), (0.222, 0.134), (0.240, 0.132), (0.262, 0.112), (0.290, 0.060), (0.305, 0.032), (0.350, 0.026), (0.360, 0.018), (0.361, 0)], M, low=18, smooth=45); [lathe([(0, 0.006), (0.016, 0.006), (0.018, 0.010), (0.030, 0.010), (0.032, 0)], M, (math.cos(a) * 0.132, 0.232, math.sin(a) * 0.132), (math.cos(a), 0, math.sin(a)), low=6) for a in (0.3, 2.394, 4.489)]


@model("pool", 200, 0.010, "Y")
def rose(): lathe([(0, 0), (0, 0.020), (0.03, 0.026), (0.05, 0.060), (0.085, 0.120), (0.10, 0.132), (0.108, 0.132)][0:], steel(0.24, 0.7), low=16, smooth=50)


@model("pool", 220, 0.010, "y")
def floor_grate():
    """0.44 square."""
    M = metal("steel", grime=0.9, rust=0.15); plate(rrect(0, 0, 0.44, 0.44, 0.02), (0.0, 0.012), M, [rrect(-0.165 + k * 0.055, j * 0.10, 0.024, 0.17, 0.011) for k in range(7) for j in (-1, 1)] if now.hi else [], 0.0025, axis="y"); [screw((x, 0.012, z), (0, 1, 0), 0.006) for x in (-0.20, 0.20) for z in (-0.20, 0.20)]
    if now.hi: box((0, 0.0025, 0), (0.42, 0.001, 0.42), paint((0.02, 0.03, 0.03), wear=0), 0, faces="Y")


@model("pool", 170, 0.012, "y")
def kerb():
    """A metre of the pool's edge, along z: the water's at x = 0 and beyond; a lip to hold, a slope, and a grating the water goes down. The deck's at y = 0."""
    G = grout(); S = [(0.0, -0.085), (-0.012, -0.030), (-0.020, 0.012), (-0.012, 0.036), (0.010, 0.046), (0.040, 0.040), (0.10, 0.020), (0.24, 0.022), (0.36, 0.024), (0.392, 0.018), (0.400, 0.0)]
    if now.hi:
        rings([[(x + 0.002, y - 0.004, z) for x, y in S] + [(0.40, -0.085, z)] for z in (-0.5, 0.5)], G)
        for a, b in zip(np.arange(-0.5, 0.49, 0.25), np.arange(-0.25, 0.51, 0.25)): rings([[(x, y + jit(0.0003), z) for x, y in S] + [(0.40, -0.085, z)] for z in (a + 0.002, a + 0.004, b - 0.004, b - 0.002)], glaze((0.95, 0.95, 0.92), 0.7), smooth=60); [box((0.13 + k * 0.022, 0.0235, (a + b) / 2), (0.006, 0.004, 0.225), glaze((0.93, 0.93, 0.90), 0.9), 0.0018) for k in range(10)]
    else: rings([[(x, y, z) for x, y in S] for z in (-0.5, 0.5)], glaze(), smooth=60, ends=False, closed=False) if False else emit([(x, y, z) for z in (0.5, -0.5) for x, y in S], [(i, i + len(S), i + len(S) + 1, i + 1)[::-1] for i in range(len(S) - 1)], [(z, y, x) for z in (0.5, -0.5) for x, y in S], glaze(), smooth=70)
    P = plastic((0.92, 0.92, 0.88), 0.45, grime=1.0, scuff=0.8)
    if now.hi: box((0.515, -0.012, 0), (0.22, 0.002, 1.0), paint((0.05, 0.07, 0.07), wear=0), 0, faces="Y"); [box((0.515, 0.004, -0.5 + (k + 0.5) / 26), (0.196, 0.012, 0.022), P, 0.004) for k in range(26)]; [box((x, 0.001, 0), (0.012, 0.014, 1.0), P, 0.002) for x in (0.46, 0.57)]; [box((x, 0.004, 0), (0.009, 0.014, 1.0), steel(0.3, 0.9), 0.002) for x in (0.409, 0.621)]
    else: box((0.515, 0.0, 0), (0.22, 0.020, 1.0), P, 0, faces="xXY")


@model("pool", 130, 0.012, "z")
def tall_window():
    """Steel, in an opening 1.30 wide with a round top: 3.6 up to 6.8 where the round begins; the middle of its foot's at the origin (3.2 up it begins). It faces +z. Its glass is put in where it stands."""
    P = enamel((0.90, 0.92, 0.91), 0.5, 0.65); R, H = 0.65, 3.2; a = np.linspace(0, math.pi, 24 if now.hi else 9); prof = [(-0.02, -0.03), (0.022, -0.03), (0.022, 0.012), (0.006, 0.030), (-0.02, 0.030)]
    sweep(prof, [(R - 0.022, 0.0, 0), (R - 0.022, H * 0.5, 0)] + [(math.cos(q) * (R - 0.022), H + math.sin(q) * (R - 0.022), 0) for q in a] + [(-R + 0.022, H * 0.5, 0), (-R + 0.022, 0.0, 0)], P, up=(0, 0, 1), smooth=40) if False else tube([(R - 0.022, 0.0, 0), (R - 0.022, H * 0.5, 0)] + [(math.cos(q) * (R - 0.022), H + math.sin(q) * (R - 0.022), 0) for q in a] + [(-R + 0.022, H * 0.5, 0), (-R + 0.022, 0.0, 0)], 0.024, P, n=8, low=4, up=(0, 0, 1))
    for q in (-R / 3, R / 3): h = H + math.sqrt(R * R - q * q); sweep([(-0.015, -0.026), (0.015, -0.026), (0.015, 0.004), (0.004, 0.030), (-0.004, 0.030), (-0.015, 0.004)], [(q, 0, 0), (q, h * 0.5, 0), (q, h - 0.02, 0)], P, up=(0, 0, 1), smooth=30)
    for y in (0.03, 0.8, 1.6, 2.4, H): sweep([(-0.015, -0.026), (0.015, -0.026), (0.015, 0.004), (0.004, 0.028), (-0.004, 0.028), (-0.015, 0.004)] if y > 0.1 else [(-0.03, -0.03), (0.03, -0.03), (0.03, 0.02), (-0.03, 0.05)], [(-R + 0.03, y, 0), (R - 0.03, y, 0)], P, up=(0, 0, 1), smooth=30)
    box((0, 1.20, 0.022), (0.44, 0.80, 0.030), P, 0.004, faces="") if False else sweep([(-0.016, -0.004), (0.016, -0.004), (0.016, 0.020), (-0.016, 0.026)], [(x, y, 0.024) for x, y in ((-0.20, 0.83), (0.20, 0.83), (0.20, 1.57), (-0.20, 1.57))][::-1], P, up=(0, 0, 1), closed=True); M = metal("brass", grime=0.8); tube([(0, 0.835, 0.045), (0, 0.80, 0.075), (0.0, 0.66, 0.062)], 0.006, M, bend=0.02, low=5, steps=2); lathe([(0, 0.014), (0.010, 0.013), (0.012, 0.006)], M, (0, 0.835, 0.044), (0, 0, 1), low=7); [rod((x, 1.575, 0.052), (x + 0.05, 1.575, 0.052), 0.007, M, low=5) for x in (-0.16, 0.11)]


@model("pool", 150, 0.012, "")
def window_sill():
    """1.76 by 0.60, its front toward +z, 0.12 out from the wall (z = 0); its top's at y = 0."""
    box((0, -0.025, -0.18), (1.74, 0.05, 0.62), stone((0.93, 0.93, 0.91), 0.28, grime=0.7, veins=0.6, spots=0.1), 0.016, segs=5, cuts=2); box((0, -0.072, 0.02), (1.60, 0.05, 0.07), stone((0.90, 0.90, 0.88), 0.4, grime=0.8), 0.016, segs=4)


# ---------------------------------------------------------------- tiles that turn a corner

@model("pool", 200, 0.010, "")
def bead():
    """A metre up an outside corner (at the origin; the walls go off toward -x and -z): rounded tiles, one on another."""
    if not now.hi: a = np.linspace(0, math.pi / 2, 4); q = 0.022; S = [(-0.10, 0.006)] + [(-q + math.sin(t) * (q + 0.006), -q + math.cos(t) * (q + 0.006)) for t in a] + [(0.006, -0.10)]; emit([(x, y, z) for y in (0.0, 1.0) for x, z in S], [(i, i + 1, i + 1 + len(S), i + len(S)) for i in range(len(S) - 1)], [(y, i * 0.03, 0) for y in (0.0, 1.0) for i in range(len(S))], glaze(), smooth=80); return
    a = np.linspace(0, math.pi / 2, 9); q = 0.022
    for k in range(7):
        y0, y1 = k / 7 + 0.002, (k + 1) / 7 - 0.002; S = [(-0.10, 0.007)] + [(-q + math.sin(t) * (q + 0.007), -q + math.cos(t) * (q + 0.007)) for t in a] + [(0.007, -0.10), (0.0, -0.10), (0.0, 0.0), (-0.10, 0.0)]; o = jit(0.0004); rings([[(x * (1 - e), y, z * (1 - e)) for x, z in S] for y, e in ((y0, 0.012), (y0 + 0.002, 0), (y1 - 0.002, 0), (y1, 0.012))], glaze(tuple(np.asarray(W_) * (0.97 + 0.03 * (k % 2))), 0.6), smooth=70)
    box((-0.049, 0.5, 0.001), (0.10, 1.0, 0.006), grout(), 0, faces="Z"); box((0.001, 0.5, -0.049), (0.006, 1.0, 0.10), grout(), 0, faces="X")


@model("pool", 200, 0.010, "")
def cove():
    """A metre along the foot of a wall (z = 0, along x): tiles that curve out onto the floor (y = 0)."""
    a = np.linspace(0, math.pi / 2, 8 if now.hi else 4); q = 0.045; C = [(0.0, 0.008)] if False else []; S = [(0.150, 0.004), (0.146, 0.009)] + [(q + 0.009 - math.sin(t) * q, q + 0.007 - math.cos(t) * q) for t in a[::-1]][::-1]; S = [(z, y) for z, y in ((0.004, 0.150), (0.009, 0.146))] + [(0.009 + q - math.cos(t) * q, 0.008 + q - math.sin(t) * q) for t in a] + [(0.105, 0.007), (0.108, 0.0)]
    if not now.hi: emit([(x, y, z) for x in (-0.5, 0.5) for z, y in S], [(i, i + 1, i + 1 + len(S), i + len(S)) for i in range(len(S) - 1)], [(x, i * 0.02, 0) for x in (-0.5, 0.5) for i in range(len(S))], glaze(), smooth=80); return
    for k in range(5): x0, x1 = -0.5 + k * 0.2 + 0.002, -0.3 + k * 0.2 - 0.002; rings([[(x, y - e, z - e) for z, y in S] + [(x, 0.0, 0.0)] for x, e in ((x0, 0.0014), (x0 + 0.002, 0), (x1 - 0.002, 0), (x1, 0.0014))][::1], glaze(tuple(np.asarray(TEAL) * (0.96 + 0.05 * (k % 2))), 0.9), smooth=70)
    rings([[(x, y - 0.004, z - 0.004) for z, y in S] + [(x, -0.002, -0.002)] for x in (-0.5, 0.5)], grout(), smooth=60)


@model("pool", 170, 0.010, "z")
def architrave():
    """A metre up the side of a doorway, or along its top: 0.14 wide, out from a wall at z = 0; rounded tiles."""
    S = [(-0.07, 0.0), (-0.07, 0.030), (-0.055, 0.046), (-0.030, 0.052), (0.030, 0.052), (0.055, 0.046), (0.07, 0.030), (0.07, 0.0)]
    if not now.hi: sweep(S[::-1], [(0, 0, 0), (0, 1.0, 0)], glaze(TEAL), up=(0, 0, 1), smooth=70); return
    sweep([(x * 0.96, z - 0.004) for x, z in S][::-1], [(0, 0, 0), (0, 1.0, 0)], grout(), up=(0, 0, 1)); [sweep(S[::-1], [(0, k / 5 + 0.002, 0), (0, (k + 1) / 5 - 0.002, 0)], glaze(tuple(np.asarray(TEAL) * (0.95 + 0.04 * (k % 3))), 0.7), up=(0, 0, 1), smooth=70, bevel=0.002) for k in range(5)]


@model("pool", 150, 0.014, "")
def panel():
    """The bit of wall that comes away: 1.18 by 2.08, tiles on a board, some of them gone. Its foot's at the origin, its face at z = 0.07."""
    nx, ny = 8, 14; xs, ys = np.linspace(-0.59, 0.59, nx + 1), np.linspace(0.01, 2.09, ny + 1); B = wood((0.70, 0.56, 0.40), varnish=0.0, wear=0.6, grime=0.9, dark=0.6); box((0, 1.05, 0.0), (1.18, 2.08, 0.022), B, 0.003, along=1, cuts=2); box((0, 1.05, 0.034), (1.165, 2.065, 0.046 if now.hi else 0.056), concrete((0.60, 0.58, 0.54), grime=0.9), 0.006 if now.hi else 0.002, cuts=3, puff=wob(4, 0.12, 0.004) if now.hi else None)
    if now.hi:
        q = np.random.default_rng(3); miss = {(0, 13), (1, 13), (0, 12), (7, 0), (6, 0), (7, 1), (7, 7), (3, 0)}
        for lo, hi, c in ((0, 7, W_), (7, 9, (0.44, 0.72, 0.72)), (9, 14, W_)): tiles(xs, ys[lo:hi + 1], 0.0585, c, seed=lo + 2, miss={(i, j - lo) for i, j in miss})
        for i, j, a in ((1, 12, 0.3), (6, 1, -0.4), (2, 13, 0.5)): lump(((xs[i] + xs[i + 1]) / 2 + 0.02 * a, (ys[j] + ys[j + 1]) / 2, 0.057), (0.05, 0.06, 0.008), concrete((0.64, 0.61, 0.56)), i, 0.5, chips=3)
    for y in (0.18, 1.05, 1.92): box((0, y, -0.030), (1.12, 0.075, 0.038), B, 0.004)
    for x in (-0.52, 0.52): box((x, 1.05, -0.030), (0.075, 1.70, 0.036), B, 0.004)
    [screw((x, y, -0.0495), (0, 0, -1), 0.005) for x in (-0.5, 0, 0.5) for y in (0.18, 1.05, 1.92)]


# ---------------------------------------------------------------- behind the tiles

@model("pool", 210, 0.014, "")
def valve():
    """On an upright pipe at (0, .., -0.02): a body with a bonnet; the wheel goes on at z = 0.17. A plate over it for its number."""
    I = paint((0.42, 0.62, 0.66), wear=0.6, dirt=0.9, rust=0.7); M = steel(0.25, 0.8); B = metal("brass", grime=0.8)
    lathe([(-1.0, 0.088), (-0.20, 0.088), (-0.20, 0.135), (-0.165, 0.135), (-0.165, 0.10), (-0.11, 0.10), (-0.07, 0.125), (0.07, 0.125), (0.11, 0.10), (0.165, 0.10), (0.165, 0.135), (0.20, 0.135), (0.20, 0.088), (0.21, 0.088)], I, (0, 0, -0.02), low=14, smooth=35); [bolt((math.cos(a) * 0.115, y, -0.02 + math.sin(a) * 0.115), (0, s, 0), 0.012, M) for y, s in ((0.20, 1), (0.165, -1), (-0.165, 1), (-0.20, -1)) for a in np.arange(8) * TAU / 8]
    lathe([(0.08, 0.075), (0.10, 0.075), (0.10, 0.090), (0.115, 0.090), (0.115, 0.050), (0.135, 0.040), (0.150, 0.030), (0.150, 0.014), (0.185, 0.014)], I, (0, 0, -0.02), (0, 0, 1), low=12); [bolt((math.cos(a) * 0.076, math.sin(a) * 0.076, 0.095), (0, 0, 1), 0.009, M) for a in np.arange(6) * TAU / 6 + 0.3]; lathe([(-0.02, 0.21), (-0.01, 0.105)], I, (0, -0.98, -0.02), low=14) if False else lathe([(0, 0.150), (0.03, 0.150), (0.036, 0.142), (0.036, 0.088)], I, (0, -1.02, -0.02), low=14)
    plate(rrect(0, 0.62, 0.78, 0.42, 0.03), (-0.030, -0.018), enamel((0.97, 0.98, 0.96), 0.4, 0.5), bev=0.002); [screw((x, y, -0.018), (0, 0, 1), 0.007) for x in (-0.35, 0.35) for y in (0.45, 0.79)]; [box((x, 0.36, -0.045), (0.035, 0.34, 0.016), galv(rust=0.3), 0.003) for x in (-0.30, 0.30)] if False else None
    if now.hi: sweep([(0, 0), (0.010, 0), (0.010, 0.0012), (0, 0.0012)], [(x, y + 0.62, -0.0182) for x, y in rrect(0, 0, 0.72, 0.36, 0.02)], paint(BLUE, wear=0.4), up=(0, 0, 1), closed=True)


@model("pool", 300, 0.010, "")
def wheel():
    """0.54 across, faces +z."""
    P = paint((0.78, 0.24, 0.19), wear=0.75, dirt=0.7, rust=0.5); a = np.arange(48 if now.hi else 18) / (48 if now.hi else 18) * TAU; tube([(math.cos(q) * 0.250, math.sin(q) * 0.250, 0) for q in a], 0.0215, P, low=7, closed=True); lathe([(-0.045, 0.030), (-0.040, 0.044), (0.022, 0.044), (0.030, 0.036), (0.030, 0.0)], P, d=(0, 0, 1), low=12); [lump((math.cos(q) * 0.250, math.sin(q) * 0.250, 0), (0.030, 0.030, 0.026), P, 1, 0, n=3, smooth=70) for q in np.arange(10) * TAU / 10 + 0.31 if now.hi]
    for k in range(5): q = k * TAU / 5; d = np.array((math.cos(q), math.sin(q), 0)); tube(spline([d * 0.03 + (0, 0, -0.012), d * 0.13 + (0, 0, -0.030), d * 0.245], 10), [0.019, 0.013, 0.014], P, low=6, flat=0.8)
    lathe([(0.030, 0.021), (0.036, 0.021), (0.046, 0.0105), (0.056, 0.010), (0.057, 0)], metal("brass", grime=0.7), d=(0, 0, 1), low=8); bolt((0, 0, 0.034), (0, 0, 1), 0.017, metal("steel", rust=0.3))


@model("pool", 190, 0.012, "")
def flange():
    """Where two pipes meet, along x: for one 0.16 thick (scale it)."""
    I = paint((0.86, 0.87, 0.86), wear=0.6, dirt=0.9, rust=0.7); M = metal("dull", rust=0.5, grime=0.8); lathe([(-0.10, 0.163), (-0.095, 0.176), (-0.040, 0.180), (-0.036, 0.232), (-0.004, 0.235), (-0.004, 0.222), (0.004, 0.222), (0.004, 0.235), (0.036, 0.232), (0.040, 0.180), (0.095, 0.176), (0.10, 0.163)], I, d=(1, 0, 0), low=24, smooth=30)
    for a in np.arange(8) * TAU / 8 + 0.2: p = np.array((0, math.cos(a) * 0.206, math.sin(a) * 0.206)); [bolt(p + (s * 0.036, 0, 0), (s, 0, 0), 0.015, M, low=False) for s in (-1, 1)]; rod(p + (-0.052, 0, 0), p + (0.052, 0, 0), 0.0105, M, low=5)


@model("pool", 190, 0.012, "")
def pipe_strap():
    """Holds a pipe (along x, 0.16 thick, its middle at the origin) off the wall at z = -0.22."""
    M = galv(rust=0.55); t = np.linspace(-1.25, 1.25, 24 if now.hi else 9); rings([[(x, math.sin(a) * q, math.cos(a) * q) for x, q in ((-0.022, 0.163), (-0.022, 0.170), (0.022, 0.170), (0.022, 0.163))] for a in t][::-1], M, smooth=60)
    for s in (-1, 1): box((0, s * 0.178, -0.075), (0.044, 0.008, 0.27), M, 0.002) if False else box((0, s * 0.166, -0.084), (0.044, 0.008, 0.27), M, 0.002); box((0, s * 0.195, -0.216), (0.044, 0.066, 0.008), M, 0.002); bolt((0, s * 0.205, -0.212), (0, 0, 1), 0.012, metal("dull", rust=0.4)); bolt((0, s * 0.171, 0.0), (0, s, 0), 0.010, metal("dull", rust=0.4))


@model("pool", 320, 0.010, "")
def tapwheel():
    """A small valve on a pipe 0.10 thick, along x; it's toward +z."""
    I = paint((0.80, 0.62, 0.42), wear=0.6, dirt=0.9, rust=0.6); M = metal("brass", grime=0.8); lathe([(-0.11, 0.101), (-0.105, 0.122), (-0.07, 0.124), (-0.04, 0.115), (0.04, 0.115), (0.07, 0.124), (0.105, 0.122), (0.11, 0.101)], I, d=(1, 0, 0), low=14, smooth=40); lathe([(0.08, 0.050), (0.13, 0.046), (0.135, 0.056), (0.15, 0.056), (0.155, 0.030), (0.185, 0.024), (0.19, 0.010), (0.235, 0.010)], M, d=(0, 0, 1), low=9)
    R = paint((0.72, 0.24, 0.19), wear=0.7, rust=0.4); a = np.arange(32 if now.hi else 12) / (32 if now.hi else 12) * TAU; tube([(math.cos(q) * 0.082 * (1 + 0.04 * math.cos(q * 6)), math.sin(q) * 0.082 * (1 + 0.04 * math.cos(q * 6)), 0.222) for q in a], 0.0095, R, low=5, closed=True); [rod((0, 0, 0.222), (math.cos(q) * 0.080, math.sin(q) * 0.080, 0.222), 0.0075, R, low=5) for q in (0.4, 2.494, 4.589)]; lathe([(0.212, 0.018), (0.232, 0.018), (0.236, 0.010), (0.240, 0.010), (0.241, 0)], R, d=(0, 0, 1), low=8)


@model("pool", 420, 0.008, "")
def gauge():
    """On a pipe 0.10 thick, along x, that it comes out of toward +z; it hangs in front of it."""
    B = metal("brass", grime=0.6); K = paint((0.10, 0.10, 0.11), wear=0); tube([(0, 0, 0.09), (0, 0, 0.17), (0, -0.09, 0.17)], 0.010, B, bend=0.03, low=6, steps=2); lathe([(0, 0.017), (0.02, 0.017), (0.022, 0.012)], B, (0, 0, 0.10), (0, 0, 1), low=6); c = (0, -0.155, 0.145); lathe([(0, 0), (0, 0.060), (0.006, 0.066), (0.034, 0.066), (0.040, 0.063), (0.040, 0.056), (0.034, 0.054)], B, c, (0, 0, 1), low=16); lathe([(0.032, 0.056), (0.032, 0)], paper((0.96, 0.95, 0.89)), c, (0, 0, 1), low=16)
    with fine():
        for k in range(28): a = -2.3 + k * 4.6 / 27; l = 0.010 if k % 3 == 0 else 0.005; box((math.sin(a) * (0.047 - l / 2), c[1] + math.cos(a) * (0.047 - l / 2), c[2] + 0.0323), (0.0012, l, 0.0005), K if k < 20 else paint(RED_, wear=0), 0, tilt=(0, 0, -a))
        words("BAR", 0.008, K, (0, c[1] - 0.022, c[2] + 0.0322), 0.0003); box((0.010, c[1] + 0.014, c[2] + 0.036), (0.0022, 0.046, 0.001), paint(RED_, wear=0), 0, tilt=(0, 0, -0.6)); lathe([(0, 0.006), (0.004, 0.005), (0.005, 0)], B, (0, c[1], c[2] + 0.033), (0, 0, 1), n=16)


@model("pool", 170, 0.012, "Y")
def cage():
    """Round a long lamp under a ceiling (y = 0): 1.36 by 0.27, wires; its ends are cast. The lamp's put in."""
    I = paint((0.60, 0.62, 0.62), wear=0.6, dirt=1.0, rust=0.6); M = galv(rust=0.5); [box((s * 0.655, -0.045, 0), (0.06, 0.09, 0.19), I, 0.016, segs=4) for s in (-1, 1)]; box((0, -0.010, 0), (1.27, 0.018, 0.22), I, 0.004)
    for z in (-0.105, -0.035, 0.035, 0.105): tube([(-0.65, -0.03, z), (-0.62, -0.112, z * 0.8), (0.62, -0.112, z * 0.8), (0.65, -0.03, z)], 0.0042, M, bend=0.03, low=4, n=8, steps=2)
    for x in np.linspace(-0.5, 0.5, 6): tube([(x, -0.012, -0.120), (x, -0.090, -0.108), (x, -0.112, -0.080), (x, -0.112, 0.080), (x, -0.090, 0.108), (x, -0.012, 0.120)], 0.0042, M, bend=0.02, low=4, n=8, steps=2)
    [bolt((s * 0.655, -0.045, z), (s, 0, 0), 0.010, M) for s in (-1, 1) for z in (-0.06, 0.06)]; lathe([(0, 0.020), (0.03, 0.020), (0.034, 0.012), (0.05, 0.012)], M, (0.685, -0.030, 0), (1, 0, 0), low=8)


@model("common", 260, 0.010, "z")
def bulkhead():
    """Round a lamp in a wall (z = 0): a cast ring, bars."""
    I = paint((0.84, 0.86, 0.85), wear=0.6, dirt=0.8, rust=0.6); lathe([(0, 0.215), (0.022, 0.212), (0.045, 0.195), (0.062, 0.182), (0.062, 0.165), (0.040, 0.158), (0.004, 0.156)], I, d=(0, 0, 1), low=20, smooth=45); [tube(spline([(s * 0.06, -0.170, 0.050), (s * 0.06, -0.10, 0.104), (s * 0.06, 0.10, 0.104), (s * 0.06, 0.170, 0.050)], 14), 0.0065, I, low=5) for s in (-1, 1)]; tube(spline([(-0.170, 0, 0.050), (-0.10, 0, 0.110), (0.10, 0, 0.110), (0.170, 0, 0.050)], 14), 0.0065, I, low=5); [bolt((math.cos(a) * 0.186, math.sin(a) * 0.186, 0.056), (0, 0, 1), 0.009) for a in (0.785, 2.356, 3.927, 5.498)]


@model("pool", 130, 0.014, "")
def rack():
    """Shelves of bolted angle: 0.92 by 1.10 by 0.44, what they clean with on them."""
    G = galv(rust=0.35); [box((x, 0.55, z), (0.036, 1.10, 0.036), G, 0.002, cuts=1) for x in (-0.44, 0.44) for z in (-0.20, 0.20)]
    with fine(): [hole((x, y, z), (0, 0, 1 if z > 0 else -1), 0.0055) for x in (-0.44, 0.44) for z in (-0.2182, 0.2182) for y in np.arange(0.05, 1.08, 0.05)]
    for y in (0.10, 0.46, 0.82, 1.08): box((0, y, 0), (0.88, 0.028, 0.42), G, 0.003)
    B = plastic((0.86, 0.90, 0.92), 0.35, grime=0.8); C = plastic((0.24, 0.46, 0.64), 0.4, grime=0.7)
    for x, y, t in ((-0.26, 0.474, 0.1), (-0.02, 0.474, -0.12), (0.24, 0.114, 0.2)):          # drums, with handles
        with at((x, y, 0.0), t): cushion((0, 0.125, 0), (0.19, 0.25, 0.17), B, 0.35, n=8); lathe([(0, 0.030), (0.03, 0.030), (0.034, 0.026), (0.035, 0)], C, (0.05, 0.25, 0), low=9); tube([(-0.07, 0.235, 0), (-0.07, 0.29, 0), (0.015, 0.29, 0), (0.015, 0.24, 0)], 0.010, B, bend=0.02, low=5, steps=2); flat(box((0, 0.12, 0.0855), (0.12, 0.12, 0.001), print_(art("label", ("CHLORINE", "keep it shut"), (0.95, 0.80, 0.30), (0.12, 0.12, 0.14), 260, 260), 0.12, 0.12), 0), (0, 0.12, 0)) if now.hi else None
    with at((-0.20, 0.114, 0.0), 0.05): box((0, 0.13, 0), (0.36, 0.26, 0.30), plastic((0.80, 0.42, 0.34), 0.5, grime=0.7), 0.012, taper=(1.05, 1.05)); [box((0, 0.05 + k * 0.05, 0.151), (0.30, 0.018, 0.004), paint((0.10, 0.06, 0.05), wear=0), 0.002) for k in range(4) if now.hi]
    cushion((0.24, 0.52, 0.02), (0.28, 0.09, 0.22), cloth((0.90, 0.88, 0.80), 0.5, worn=0.6), 0.6, turn=0.1); cushion((0.25, 0.60, 0.01), (0.26, 0.08, 0.22), cloth((0.60, 0.74, 0.78), 0.5, worn=0.6), 0.6, turn=-0.1); [lathe([(0, 0.038), (0.13, 0.040), (0.15, 0.030), (0.165, 0.014), (0.20, 0.013), (0.201, 0)], plastic(c, 0.3), (x, 0.834, z), low=9) for x, z, c in ((-0.32, 0.03, (0.94, 0.80, 0.36)), (-0.22, -0.05, (0.44, 0.66, 0.50)), (-0.12, 0.04, (0.92, 0.92, 0.88)))]; tube(spline([(0.05, 0.85, 0.0), (0.20, 0.86, 0.14), (0.36, 0.855, 0.02), (0.24, 0.87, -0.13), (0.10, 0.875, -0.02), (0.22, 0.885, 0.11), (0.34, 0.88, 0.0), (0.23, 0.90, -0.10)], 48), 0.014, rubber((0.30, 0.52, 0.42)), low=5)


@model("pool", 330, 0.010, "")
def rail_foot():
    """Holds a rail (along x, at the origin) off a wall at z = 0.06."""
    M = steel(0.16, 0.7); tube(spline([(0, -0.020, 0), (0, -0.060, 0.004), (0, -0.074, 0.030), (0, -0.074, 0.058)], 12), 0.009, M, low=6); lathe([(0, 0), (0, 0.030), (0.004, 0.029), (0.010, 0.012), (0.012, 0.009)], M, (0, -0.074, 0.060), (0, 0, -1), low=16)


# ---------------------------------------------------------------- out there

@model("pool", 95, 0.016, "")
def rib():
    """Half a hoop, 2.22 to 2.44 out, 0.18 deep along z (0 .. 0.18): cast, a flange either side that holds the glass, bolts, what's grown on it."""
    P = paint((0.80, 0.87, 0.87), wear=0.45, rough=0.5, dirt=0.9, rust=0.35, chips=0.6); K = rubber((0.13, 0.16, 0.17), dust=0.2); a = np.linspace(0, math.pi, 60 if now.hi else 19); S = [(2.205, 0.045), (2.205, 0.135), (2.260, 0.140), (2.275, 0.185), (2.330, 0.190), (2.335, 0.150), (2.440, 0.130), (2.440, 0.050), (2.335, 0.030), (2.330, -0.010), (2.275, -0.005), (2.260, 0.040)]
    rings([[(math.cos(t) * q, math.sin(t) * q, z) for q, z in S] for t in a][::-1], P, smooth=40)
    with fine():
        for z in (-0.008, 0.188): sweep([(-0.016, -0.004), (0.016, -0.004), (0.012, 0.006), (-0.012, 0.006)], [(math.cos(t) * 2.345, math.sin(t) * 2.345, z) for t in a], K, up=(0, 0, 1)) if False else None
    for t in np.linspace(0.10, math.pi - 0.10, 17): d = np.array((math.cos(t), math.sin(t), 0)); [bolt(d * 2.268 + (0, 0, z), -d, 0.016, metal("steel", rust=0.2, grime=0.7)) for z in (0.020, 0.160)]
    with fine(): q = np.random.default_rng(8); [lump((math.cos(t) * 2.206, math.sin(t) * 2.206, z), (0.012 * k, 0.012 * k, 0.012 * k), stone((0.86, 0.84, 0.76), 0.9, moss=0.4), int(j), 0.5, chips=2, n=2) for j, (t, z, k) in enumerate(zip(q.choice([0.0, math.pi], 60) + q.choice([1, -1], 60) * 0 + q.uniform(-0.30, 0.30, 60) * 1.0, q.uniform(0.05, 0.13, 60), q.uniform(0.6, 1.4, 60))) if 0 < t < math.pi]


@model("pool", 110, 0.016, "")
def purlin():
    """Between two ribs, along z, 3.62 long (0 .. 3.62): a T, its foot inward (-y), plates at its ends."""
    P = paint((0.80, 0.87, 0.87), wear=0.45, rough=0.5, dirt=0.9, rust=0.35); rings([[(x, y, z) for x, y in ((-0.030, 0.020), (-0.030, 0.006), (-0.008, 0.000), (-0.008, -0.045), (0.008, -0.045), (0.008, 0.000), (0.030, 0.006), (0.030, 0.020))][::-1] for z in np.linspace(0.0, 3.62, 3)], P, smooth=25)
    for z, s in ((0.004, 1), (3.616, -1)): box((0, -0.018, z), (0.11, 0.085, 0.010), P, 0.003); [bolt((x, -0.02, z + s * 0.005), (0, 0, s), 0.009) for x in (-0.036, 0.036)]


@model("pool", 110, 0.016, "")
def sea_sill():
    """3.8 along x, on the corridor's wall (which is from z = 0 to -0.25 and ends at y = 0): what the glass stands in. Inside's +z."""
    P = paint((0.80, 0.87, 0.87), wear=0.45, rough=0.5, dirt=0.9, rust=0.4); rings([[(x, y, z) for z, y in ((0.055, -0.055), (0.070, -0.040), (0.070, -0.010), (0.045, 0.012), (-0.020, 0.030), (-0.050, 0.055), (-0.060, 0.110), (-0.135, 0.110), (-0.140, 0.04), (-0.27, 0.02), (-0.28, -0.05))] for x in np.linspace(-1.9, 1.9, 5)], P, smooth=30)
    box((0, 0.114, -0.098), (3.8, 0.016, 0.050), rubber((0.13, 0.16, 0.17), dust=0.2), 0.004); [bolt((x, 0.034, -0.020), (0, 0.9, 0.42), 0.012, metal("steel", rust=0.25, grime=0.8)) for x in np.arange(-1.75, 1.8, 0.25)]


@model("pool", 120, 0.016, "z")
def rib_foot():
    """What a rib stands on, against the wall (z = 0, inside's +z): 0.34 wide, 2.3 high, its top at y = 0."""
    P = paint((0.80, 0.87, 0.87), wear=0.45, rough=0.5, dirt=0.9, rust=0.4); box((0, -1.15, 0.030), (0.30, 2.30, 0.060), P, 0.010, cuts=3); [rings([[(x + s * 0.012, y, z) for x, z in ()]], P) for s in ()]; box((0, -1.12, 0.085), (0.035, 2.10, 0.080), P, 0.008, cuts=3, taper=(1.0, 1.0)); box((0, -0.10, 0.055), (0.36, 0.20, 0.11), P, 0.014); box((0, -2.24, 0.060), (0.38, 0.12, 0.12), P, 0.014); [bolt((x, y, 0.060), (0, 0, 1), 0.017, metal("steel", rust=0.3, grime=0.8)) for x in (-0.10, 0.10) for y in np.linspace(-0.35, -2.05, 6)]; [bolt((x, -0.10, 0.110), (0, 0, 1), 0.019, metal("steel", rust=0.3, grime=0.8)) for x in (-0.12, 0.12)]
