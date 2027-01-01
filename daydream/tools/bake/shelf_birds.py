"""Models: birds. A gull, 0.42 long and a metre across, and a small brown one, 0.16. Each is made three ways: sitting, flying without its wings, and the
wings, in two parts each (the left one's the right one turned over). They face -z. The wings start at the shoulder and go out along +x; the outer part
starts where the inner one ends (gull: x 0.205, z -0.030; small: x 0.052, z -0.008)."""
from model import *


@coat
def down(col, edge, W=0.010, H=0.010, show=0.5, under=None, cap=None, streak=0.0, soft=1.0, tip=None):
    """Small feathers, each lying over the next. loc: x round it, y along it (toward the tail), z: 0 on its back to 1 underneath."""
    g = Graph("down"); x, y, z = g.parts(g.loc); w = g.noise(40.0, 3) - 0.5; u = (x + w * W * 0.5) / W; v = (y + w * H * 0.7) / H; row = g.f("FLOOR", v); u = u + g.f("FRACT", row * 0.5) ; a = g.f("FRACT", u) - 0.5; f = g.f("FRACT", v); rim = f + a * a * 1.9; end = g.step(0.72, 0.98, rim) * (1.0 - g.step(1.0, 1.25, rim)); past = g.step(0.98, 1.06, rim)
    c, e = lin(col), lin(edge); barbs = g.noise(900.0, 2, by=(1.0, 0.14, 1.0)); big = g.noise(14.0, 3); cc = g.mix(tuple(c), tuple(e), end * show); cc = g.mix(cc, g.f("MULTIPLY", cc, (0.70, 0.68, 0.68)), past * show * 0.9 + g.step(0.5, 0.8, barbs) * 0.14)
    if streak: q = g.step(0.60, 0.66, g.f("ABSOLUTE", a) * -1.0 + 0.72) * g.step(0.2, 0.5, f); cc = g.mix(cc, tuple(lin((0.16, 0.11, 0.09))), q * streak * g.step(0.35, 0.6, big))
    if under is not None: cc = g.mix(cc, tuple(lin(under)), g.step(0.42, 0.66, z + w * 0.16))
    if cap is not None: cc = g.mix(cc, tuple(lin(cap[0])), g.step(cap[1], cap[1] - cap[2], y + w * 0.012) * (1.0 - g.step(cap[3], cap[3] + 0.14, z)))
    if tip is not None: cc = g.mix(cc, tuple(lin(tip[0])), g.step(tip[1], tip[1] + tip[2], y))
    cc = g.mix(cc, g.f("MULTIPLY", cc, (0.90, 0.89, 0.88)), g.step(0.4, 0.75, big) * 0.5); return g.done(cc, 0.78 + (barbs - 0.5) * 0.14, 0.0, ((1.0 - past) * f * 0.00055 * soft + (barbs - 0.5) * 0.00016) * (H / 0.010) ** 0.5, 0.10, 0.0)


@coat
def quill(col, dark=None, pale=None, bars=0.0):
    """One long feather. loc: x across it (-1..1), y along it (0 at the root, 1 at the tip), z: which one."""
    g = Graph("quill"); x, y, z = g.parts(g.loc); ax = g.f("ABSOLUTE", x); barb = g.noise(60.0, 2, 0.5, v=g.join(x * 0.35 + 0.0, (y * 3.0 - ax * 0.55) * 6.0, z * 7.0)); split = g.step(0.70, 0.74, g.noise(9.0, 1, 0.3, v=g.join(z * 9.0, y * 3.0 - ax * 0.55, 1.0))) * g.step(0.35, 0.8, ax); c = lin(col); cc = g.mix(tuple(c * 0.80), tuple(np.minimum(c * 1.10, 1)), barb)
    if dark is not None: cc = g.mix(cc, tuple(lin(dark[0])), g.step(dark[1], dark[1] + dark[2], y + (barb - 0.5) * 0.05)); cc = g.mix(cc, tuple(lin((0.90, 0.90, 0.88))), g.step(0.955, 0.975, y) * 0.8 * (1.0 if pale is None else 0.0))
    if pale is not None: cc = g.mix(cc, tuple(lin(pale)), g.step(0.62, 0.92, ax) * 0.75)
    shaft = 1.0 - g.step(0.03, 0.09, ax); cc = g.mix(cc, tuple(np.minimum(c * 0.55 + 0.10, 1)), shaft * 0.6); return g.done(cc, 0.60, 0.0, shaft * 0.0006 + (barb - 0.5) * 0.00022 - split * 0.0004, 0.05, 0.0)


@coat
def horn(col, spot=None, dark=None):
    g = Graph("horn"); x, y, z = g.parts(g.loc); n = g.noise(130.0, 3); cc = g.mix(tuple(lin(col) * 0.82), tuple(lin(col)), n)
    if spot is not None: cc = g.mix(cc, tuple(lin(spot)), (1.0 - g.step(0.16, 0.24, g.f("ABSOLUTE", y - 0.70))) * g.step(0.1, 0.3, z))
    if dark is not None: cc = g.mix(cc, tuple(lin(dark)), g.step(0.45, 0.9, y))
    return g.done(cc, 0.36, 0.0, (n - 0.5) * 0.0002, 0.25, 0.0)


@coat
def scaly(col):
    g = Graph("scaly"); q = g.cells(620.0, by=(1, 1, 0.6), what="DISTANCE_TO_EDGE"); t = g.step(0.0, 0.14, q); return g.done(g.mix(tuple(lin(col) * 0.55), tuple(lin(col)), t), 0.50, 0.0, t * 0.00025, 0.2, 0.0)


def _cone(P, a, b, ra, rb, flat=1.0):
    a, b = np.asarray(a, np.float32), np.asarray(b, np.float32); d = b - a; t = np.clip(((P - a) @ d) / (d @ d), 0, 1); q = P - a - t[..., None] * d; q = q * np.array((1, 1 / flat, 1), np.float32); return (np.sqrt((q * q).sum(-1)) - (ra + t * (rb - ra))) * min(flat, 1.0)
def _egg(P, c, z, lean=0.0):
    q = P - np.asarray(c, np.float32)
    if lean: s, k = math.sin(lean), math.cos(lean); q = np.stack([q[..., 0], q[..., 1] * k - q[..., 2] * s, q[..., 1] * s + q[..., 2] * k], -1)
    q = q / np.asarray(z, np.float32); return (np.sqrt((q * q).sum(-1)) - 1.0) * min(z)
def _join(a, b, k): h = np.maximum(k - np.abs(a - b), 0) / k; return np.minimum(a, b) - h * h * k * 0.25


def solid_(f, lo, hi, step, tris=None):
    from skimage.measure import marching_cubes
    import meshoptimizer as mo
    lo, hi = np.asarray(lo, np.float32), np.asarray(hi, np.float32); n = np.ceil((hi - lo) / step).astype(int) + 1; X = np.stack(np.meshgrid(*[lo[i] + np.arange(n[i]) * step for i in range(3)], indexing="ij"), -1).astype(np.float32); V, F, _, _ = marching_cubes(f(X), 0.0, spacing=(step,) * 3); V = V + lo
    if tris: to = np.zeros(F.size, np.uint32); c = mo.simplify(to, np.ascontiguousarray(F, np.uint32).ravel(), np.ascontiguousarray(V, np.float32), target_index_count=tris * 3, target_error=1.0); F = to[:c].reshape(-1, 3); u, k = np.unique(F, return_inverse=True); V, F = V[u], k.reshape(-1, 3)
    return V, F


def skinned(f, lo, hi, step, tris, m, mid=None, flip=False):
    """loc: how far round from the top, how far back, and how far under."""
    V, F = solid_(f, lo, hi, step) if now.hi else solid_(f, lo, hi, step * 2.2, tris); y = np.interp(V[:, 2], *mid); a = np.arctan2(V[:, 0], V[:, 1] - y); r_ = np.hypot(V[:, 0], V[:, 1] - y); emit(V, F.tolist(), np.stack([a * np.maximum(r_, 0.3 * r_.max()), V[:, 2], np.abs(a) / math.pi], 1), m, smooth=180)


def feather(root, d, up, l, w, m, k=0.0, bend=0.04, round_=0.55, thick=0.0007, lean=0.0):
    """A flat blade from `root` along `d`, its face to `up`, `w` half as wide as it gets, drooping at the end."""
    d = unit(d); s = unit(np.cross(d, up)); up = unit(np.cross(s, d)); nv, nu = (18, 7) if now.hi else (4, 2); P, Q, f = [], [], []
    for top in (1, 0):
        for j in range(nv):
            t = j / (nv - 1); t = t if now.hi else (0, 0.45, 0.86, 1.0)[j]; wide = w * (0.45 + 0.55 * min(1.0, t / 0.35)) * (1.0 if t < 1 - round_ * 0.5 else math.sqrt(max(0.0, 1 - ((t - (1 - round_ * 0.5)) / (round_ * 0.5)) ** 2)) * 0.94 + 0.06)
            for i in range(nu): a = i / (nu - 1) * 2 - 1; P.append(np.asarray(root, float) + d * (l * t) + s * (a * wide + lean * l * t * t) - up * (bend * l * t * t + 0.10 * wide * a * a + (0 if top else thick))); Q.append((a, t, k))
    I = lambda q, j, i: (0 if q else nu * nv) + j * nu + i
    for j in range(nv - 1):
        for i in range(nu - 1): f += [(I(1, j, i), I(1, j + 1, i), I(1, j + 1, i + 1), I(1, j, i + 1)), (I(0, j, i), I(0, j, i + 1), I(0, j + 1, i + 1), I(0, j + 1, i))]
    e = [(0, i) for i in range(nu)] + [(j, nu - 1) for j in range(1, nv)] + [(nv - 1, i) for i in range(nu - 2, -1, -1)] + [(j, 0) for j in range(nv - 2, 0, -1)]
    for a, b in zip(e, e[1:] + e[:1]): f.append((I(1, *a), I(1, *b), I(0, *b), I(0, *a)))
    emit(P, f, Q, m, smooth=60)


def leg(x, z0, y0, y1, size, m, web=True, tuck=False):
    if tuck: tube(spline([(x, y0, z0), (x * 0.9, y0 - size * 0.5, z0 + size * 1.4), (x * 0.8, y0 - size * 0.2, z0 + size * 3.0)], 8), size * 0.16, m, low=4); return
    tube(spline([(x * 0.8, y0, z0), (x, y0 * 0.55 + y1 * 0.45, z0 + size * 0.25), (x, y1 + size * 0.18, z0 - size * 0.05)], 10), size * 0.13, m, low=5); T = []
    for a, l in ((-0.50, 0.95), (0.0, 1.10), (0.50, 0.95), (math.pi, 0.45)):
        e = (x + math.sin(a) * size * l, y1 + size * 0.05, z0 - math.cos(a) * size * l); T.append(e); tube(spline([(x, y1 + size * 0.18, z0 - size * 0.05), (x + math.sin(a) * size * l * 0.5, y1 + size * 0.16, z0 - math.cos(a) * size * l * 0.5), e], 8), size * 0.085, m, low=4); lathe([(0, size * 0.05), (size * 0.22, 0)], horn((0.18, 0.15, 0.14)), e, unit((math.sin(a), -0.25, -math.cos(a))), n=8, low=3)
    if web:
        for i in (0, 1): plate([(x, -(z0 - size * 0.1)), (T[i][0], -T[i][2] - size * 0.06), ((T[i][0] + T[i + 1][0]) / 2, -(T[i][2] + T[i + 1][2]) / 2 - size * 0.20), (T[i + 1][0], -T[i + 1][2] - size * 0.06)], (-(y1 + size * 0.10), -(y1 + size * 0.05)), m, axis="y", bev=0)


def eye(p, d, q, ring_, iris, out=0.3):
    d = unit(d); p = np.asarray(p, float); lathe([(-q * 0.5, q * 1.34), (q * 0.05, q * 1.24), (q * 0.12, q * 1.0)], horn(ring_), p, d, n=24, low=8); lathe([(0, q * 1.02), (q * 0.30, q * 0.88), (q * 0.52, q * 0.50), (q * 0.60, 0)], plastic(iris, 0.06, grime=0, dust=0, scuff=0), p, d, n=24, low=8); lathe([(q * 0.40, q * 0.58), (q * 0.58, q * 0.40), (q * 0.64, 0)], plastic((0.02, 0.02, 0.025), 0.04, grime=0, dust=0, scuff=0), p, d, n=20, low=7)


# ---------------------------------------------------------------- the gull

WHITE = (0.925, 0.925, 0.915); GREY = (0.60, 0.635, 0.68); BLACK = (0.10, 0.10, 0.115)
G_MID = ((-0.22, -0.10, 0.0, 0.10, 0.20), (0.056, 0.030, 0.000, 0.004, 0.012))


def gull_body(P):
    d = _egg(P, (0, 0.002, 0.012), (0.060, 0.056, 0.122), 0.05); d = _join(d, _egg(P, (0, -0.008, -0.045), (0.056, 0.058, 0.074)), 0.03); d = _join(d, _cone(P, (0, 0.018, -0.075), (0, 0.050, -0.135), 0.042, 0.031), 0.035); d = _join(d, _egg(P, (0, 0.055, -0.150), (0.0285, 0.0300, 0.0385), -0.10), 0.02); return _join(d, _cone(P, (0, 0.004, 0.085), (0, 0.014, 0.172), 0.042, 0.015, 0.72), 0.03)


def gull_head():
    Y = horn((0.90, 0.70, 0.20), (0.78, 0.20, 0.12)); S_ = [(0.0, 0.0110, 0.0100, 0.0), (0.012, 0.0092, 0.0095, 0.0003), (0.026, 0.0070, 0.0088, 0.0), (0.038, 0.0048, 0.0078, -0.0012), (0.046, 0.0026, 0.0052, -0.0042), (0.0505, 0.0008, 0.0016, -0.0085)]; n = 20 if now.hi else 8; C = np.array((0, 0.0495, -0.181)); P, Q = [], []
    for l, w, h, y in S_: P.append([(math.cos(i / n * TAU) * w, C[1] + y + math.sin(i / n * TAU) * h, C[2] - l) for i in range(n)][::-1]); Q += [(0, l / 0.0505, max(0.0, -math.sin(i / n * TAU))) for i in range(n)][::-1]
    rings(P, Y, loc=Q, smooth=50)
    with fine():
        for s in (-1, 1): tube([(s * 0.0108, C[1] + 0.0002, C[2] - 0.002), (s * 0.0075, C[1] - 0.0008, C[2] - 0.024), (s * 0.0030, C[1] - 0.0042, C[2] - 0.044)], 0.0006, horn((0.35, 0.22, 0.10))); hole((s * 0.0078, C[1] + 0.0042, C[2] - 0.018), (s, 0.4, 0), 0.0011)
    for s in (-1, 1): eye((s * 0.0248, 0.0635, -0.1635), (s, 0.10, -0.30), 0.0046, (0.86, 0.34, 0.16), (0.88, 0.80, 0.46))


def gull_tail(spread=0.030):
    for i in range(10): a = (i - 4.5) * spread; feather((a * 0.10, 0.012 - abs(i - 4.5) * 0.0007, 0.135), (math.sin(a), -0.02, math.cos(a)), (0, 1, 0), 0.120 - abs(i - 4.5) * 0.0015, 0.0135, quill(WHITE, pale=WHITE), i, bend=0.02, round_=0.30)


@model("birds", 1500, 0.006, "", angle=70)
def gull_sitting():
    """Its feet are at the origin's height."""
    with at((0, 0.150, 0.010), 0, (-0.20, 0)):
        skinned(gull_body, (-0.075, -0.075, -0.205), (0.075, 0.100, 0.190), 0.0022, 420, down(WHITE, (0.80, 0.81, 0.83), 0.013, 0.012, 0.35), G_MID); gull_head(); gull_tail(0.016)
        W = down(GREY, (0.80, 0.82, 0.84), 0.019, 0.017, 0.85); mid = ((-0.10, 0.0, 0.12, 0.2), (0.006, 0.0, -0.004, 0.0))
        for s in (-1, 1):          # the wings, folded: the back of them, then what sticks out behind
            skinned(lambda P: _join(_egg(P, (s * 0.0345, 0.0135, 0.020), (0.0330, 0.0400, 0.110), 0.10), _egg(P, (s * 0.028, 0.0120, 0.085), (0.0260, 0.0300, 0.095), 0.06), 0.02), (-0.075, -0.055, -0.100), (0.075, 0.070, 0.185), 0.0022, 130, W, mid)
            for i in range(5): feather((s * (0.040 - i * 0.0030), 0.014 + i * 0.0030, 0.105), (-s * (0.12 + i * 0.012), 0.045 + i * 0.008, 1.0), (s * 0.55, 1, 0), 0.125 + i * 0.014, 0.0115, quill((0.34, 0.35, 0.38), (BLACK, 0.20, 0.30)), i, bend=0.03, round_=0.5)
            for i in range(4): feather((s * (0.046 - i * 0.006), 0.008 + i * 0.009, 0.060 + i * 0.006), (-s * 0.10, 0.0, 1.0), (s * 1.0, 0.8 + i * 0.3, 0), 0.098, 0.0165, quill(GREY, pale=(0.88, 0.89, 0.90)), i + 7, bend=0.05, round_=0.7)
    for s in (-1, 1): leg(s * 0.024, 0.012, 0.098, 0.0, 0.034, scaly((0.84, 0.58, 0.50)))


@model("birds", 1500, 0.006, "", angle=70)
def gull_flying():
    """No wings: they go on at x 0.040, y 0.020, z -0.045, either side."""
    skinned(gull_body, (-0.075, -0.075, -0.205), (0.075, 0.100, 0.190), 0.0022, 420, down(WHITE, (0.80, 0.81, 0.83), 0.013, 0.012, 0.35), G_MID); gull_head(); gull_tail(0.075)
    skinned(lambda P: _egg(P, (0, 0.012, 0.005), (0.0530, 0.0490, 0.095), 0.06), (-0.06, 0.012, -0.10), (0.06, 0.068, 0.11), 0.0022, 110, down(GREY, (0.80, 0.82, 0.84), 0.017, 0.015, 0.8), ((-0.1, 0.1), (0.0, 0.0)))
    for s in (-1, 1): leg(s * 0.018, 0.060, -0.040, 0, 0.030, scaly((0.84, 0.58, 0.50)), tuck=True)


def arm(pts, r_, m, flat=0.42):          # the front edge of a wing: a flattened tube, its loc as `down` wants it
    P = np.array(spline(pts, 30 if now.hi else 6)); n = 22 if now.hi else 6; L = []; Q = []
    for j, p in enumerate(P):
        q = np.interp(j / (len(P) - 1), np.linspace(0, 1, len(r_)), r_); L.append([(p[0], p[1] + math.sin(i / n * TAU) * q * flat, p[2] + q * 0.7 + math.cos(i / n * TAU) * q) for i in range(n)]); Q += [(p[0], math.cos(i / n * TAU) * q, 0.0 if math.sin(i / n * TAU) >= 0 else 1.0) for i in range(n)]
    rings(L, m, loc=Q, smooth=60)


def wing_inner(big, C_top, C_edge, C_under, q, k, n, chord, coverts=2):
    """big: how far out the wrist is; z where it is."""
    X, Z = big; arm([(0, 0, 0.0), (X * 0.5, chord * 0.030, Z * 0.35), (X, chord * 0.018, Z)], [chord * 0.20, chord * 0.20, chord * 0.17], down(C_top, C_edge, chord * 0.11, chord * 0.10, 0.8, under=C_under))
    for i in range(n): t = i / (n - 1); x = X * (0.02 + 0.97 * t); feather((x, chord * (0.02 - 0.012 * t), Z * t * 0.9 + chord * 0.24), (0.06 + 0.10 * t, -0.03, 1.0), (0, 1, 0), chord * (0.80 - 0.06 * t), chord * 0.105 * (X / chord / 1.5) ** 0.5, quill(*q), i, bend=0.07, round_=0.45)
    for r__ in range(coverts):
        for side in (1, -1):
            for i in range(n): t = i / (n - 1); feather((X * (0.02 + 0.96 * t), side * chord * (0.034 + 0.020 * r__) + chord * 0.014, Z * t * 0.9 + chord * (0.17 - 0.06 * r__)), (0.05 + 0.12 * t, -0.05 * side, 1.0), (0, 1, 0), chord * (0.46 - 0.16 * r__), chord * 0.095 * (X / chord / 1.5) ** 0.5, quill(C_top if side > 0 else C_under, pale=C_edge if side > 0 else C_under), i + 20 + r__ * 9, bend=0.06 * side, round_=0.7)


def wing_outer(tip, chord, n, C_top, C_edge, C_under, q, long):
    """From the wrist out: the long ones, fanned from straight back to straight out."""
    X, Z = tip; arm([(0, 0, 0), (X * 0.45, chord * 0.01, Z * 0.15), (X * 0.80, 0, Z * 0.55)], [chord * 0.17, chord * 0.11, chord * 0.03], down(C_top, C_edge, chord * 0.10, chord * 0.09, 0.7, under=C_under))
    for i in range(n):
        t = i / (n - 1); a = 0.14 + 1.06 * t ** 0.92; x = X * (0.01 + 0.44 * t); feather((x, chord * (0.018 - 0.022 * t) - i * 0.0003, Z * 0.18 * t + chord * (0.22 - 0.16 * t)), (math.sin(a), -0.03, math.cos(a)), (0, 1, 0), np.interp(t, (0, 0.5, 0.85, 1.0), long), chord * (0.110 - 0.030 * t), quill(*q), i, bend=0.06, round_=0.40 + 0.35 * t, lean=-0.03)
    for side in (1, -1):
        for i in range(n): t = i / (n - 1); a = 0.14 + 0.95 * t; feather((X * (0.01 + 0.42 * t), side * chord * 0.026 + chord * 0.012, Z * 0.16 * t + chord * (0.18 - 0.14 * t)), (math.sin(a), -0.04 * side, math.cos(a)), (0, 1, 0), chord * (0.42 - 0.06 * t), chord * 0.085, quill(C_top if side > 0 else C_under, pale=C_edge if side > 0 else C_under), i + 40, bend=0.05 * side, round_=0.7)


@model("birds", 1300, 0.004, "", angle=70)
def gull_wing_in(): wing_inner((0.205, -0.030), GREY, (0.80, 0.82, 0.84), WHITE, (GREY, None, (0.90, 0.90, 0.90)), 0, 10, 0.135)
@model("birds", 1300, 0.004, "", angle=70)
def gull_wing_out(): wing_outer((0.330, 0.075), 0.120, 10, GREY, (0.80, 0.82, 0.84), WHITE, ((0.56, 0.59, 0.63), (BLACK, 0.48, 0.10)), (0.112, 0.165, 0.222, 0.235))


# ---------------------------------------------------------------- the small one

BROWN = (0.47, 0.335, 0.235); PALE = (0.76, 0.66, 0.54); BUFF = (0.82, 0.765, 0.69); DARK = (0.235, 0.175, 0.145)
S_MID = ((-0.075, -0.03, 0.02, 0.07), (0.030, 0.012, 0.000, 0.004))


def small_body(P):
    d = _egg(P, (0, 0.000, 0.006), (0.0285, 0.0275, 0.0430), 0.10); d = _join(d, _egg(P, (0, -0.003, -0.014), (0.0275, 0.0285, 0.0310)), 0.012); d = _join(d, _cone(P, (0, 0.012, -0.026), (0, 0.027, -0.040), 0.0235, 0.0185), 0.012); d = _join(d, _egg(P, (0, 0.0300, -0.0430), (0.0172, 0.0168, 0.0200)), 0.008); return _join(d, _cone(P, (0, 0.002, 0.034), (0, 0.007, 0.064), 0.0180, 0.0065, 0.8), 0.014)


def small_head():
    H = horn((0.34, 0.28, 0.25), dark=(0.20, 0.17, 0.16)); n = 16 if now.hi else 6; C = (0.0280, -0.0605)
    for up, h in ((1, 0.0052), (-1, 0.0040)):
        P, Q = [], []
        for l, k in ((0, 1.0), (0.004, 0.82), (0.008, 0.50), (0.0115, 0.16), (0.0124, 0.03)): P.append([(math.cos(i / n * TAU) * 0.0052 * k, C[0] + (max(0.0, math.sin(i / n * TAU)) if up > 0 else min(0.0, math.sin(i / n * TAU))) * h * k - l * 0.08, C[1] - l) for i in range(n)][::-1]); Q += [(0, l / 0.0124, 0)] * n
        rings(P, H, loc=Q, smooth=50)
    for s in (-1, 1): eye((s * 0.0152, 0.0335, -0.0505), (s, 0.06, -0.35), 0.0021, (0.16, 0.12, 0.10), (0.10, 0.06, 0.05))


def small_tail(spread):
    for i in range(8): a = (i - 3.5) * spread; feather((a * 0.012, 0.0065 - abs(i - 3.5) * 0.0004, 0.052), (math.sin(a), 0.02, math.cos(a)), (0, 1, 0), 0.052 - abs(3.2 - abs(i - 3.5)) * 0.0012, 0.0052, quill(DARK, pale=PALE), i, bend=0.02, round_=0.30, thick=0.0004)


_COAT = dict(W=0.0062, H=0.0060, show=0.75, under=BUFF, streak=0.85, cap=((0.40, 0.255, 0.185), -0.034, 0.008, 0.40))


@model("birds", 2600, 0.003, "", angle=70)
def small_sitting():
    """Its feet are at the origin's height."""
    with at((0, 0.0475, 0.004), 0, (-0.34, 0)):
        skinned(small_body, (-0.035, -0.037, -0.068), (0.035, 0.052, 0.072), 0.0011, 380, down(BROWN, PALE, **_COAT), S_MID); small_head(); small_tail(0.05)
        for s in (-1, 1):
            skinned(lambda P: _join(_egg(P, (s * 0.0165, 0.0050, 0.006), (0.0150, 0.0180, 0.0370), 0.12), _egg(P, (s * 0.0135, 0.0050, 0.028), (0.0115, 0.0130, 0.0300), 0.08), 0.008), (-0.036, -0.024, -0.034), (0.036, 0.030, 0.062), 0.0011, 110, down((0.43, 0.29, 0.20), PALE, 0.0078, 0.0080, 0.95, streak=0.9), ((-0.04, 0.06), (0.0, 0.0)))
            for i in range(5): feather((s * (0.0185 - i * 0.0014), 0.0055 + i * 0.0014, 0.030), (-s * (0.14 + i * 0.01), 0.04, 1.0), (s * 0.6, 1, 0), 0.040 + i * 0.0035, 0.0042, quill(DARK, pale=PALE), i, bend=0.03, round_=0.5, thick=0.0004)
            for i in range(4): feather((s * (0.0215 - i * 0.0026), 0.0015 + i * 0.0042, 0.016 + i * 0.002), (-s * 0.10, 0.0, 1.0), (s, 0.8 + i * 0.3, 0), 0.033, 0.0058, quill((0.36, 0.24, 0.17), pale=(0.80, 0.70, 0.58)), i + 7, bend=0.05, round_=0.7, thick=0.0004)
    for s in (-1, 1): leg(s * 0.0095, 0.004, 0.024, 0.0, 0.0125, scaly((0.66, 0.46, 0.38)), web=False)


@model("birds", 2600, 0.003, "", angle=70)
def small_flying():
    """No wings: they go on at x 0.018, y 0.010, z -0.018, either side."""
    skinned(small_body, (-0.035, -0.037, -0.068), (0.035, 0.052, 0.072), 0.0011, 420, down(BROWN, PALE, **_COAT), S_MID); small_head(); small_tail(0.13)
    for s in (-1, 1): leg(s * 0.007, 0.018, -0.022, 0, 0.010, scaly((0.66, 0.46, 0.38)), tuck=True)


@model("birds", 2200, 0.002, "", angle=70)
def small_wing_in(): wing_inner((0.052, -0.008), (0.43, 0.29, 0.20), PALE, BUFF, ((0.34, 0.245, 0.185), None, PALE), 0, 8, 0.052)
@model("birds", 2200, 0.002, "", angle=70)
def small_wing_out(): wing_outer((0.085, 0.022), 0.048, 9, (0.43, 0.29, 0.20), PALE, BUFF, (DARK, None, PALE), (0.046, 0.058, 0.066, 0.062))
