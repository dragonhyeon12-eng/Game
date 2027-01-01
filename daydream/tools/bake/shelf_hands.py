"""Models: your own hands. (The lamp you hold is the torch in shelf_night.py.) The hand's the right one, palm down, fingers along -z, its thumb at -x, the wrist at the origin; the sleeve
goes back along +z. Its bones are in scripts/hands.gd, which bends it, and makes the left one from it."""
from model import *
import meshoptimizer as mo

# where each finger bends, then its tip; how thick it is at each
FINGERS = dict(
    thumb=([(-0.022, -0.011, -0.020), (-0.0485, -0.0165, -0.050), (-0.0660, -0.0175, -0.0810), (-0.0765, -0.0160, -0.1075)], (0.0165, 0.0122, 0.0108, 0.0082)),
    index=([(-0.0260, 0.0035, -0.0880), (-0.0300, 0.0035, -0.1310), (-0.0322, 0.0025, -0.1565), (-0.0338, 0.0010, -0.1760)], (0.0108, 0.0092, 0.0081, 0.0064)),
    middle=([(-0.0045, 0.0055, -0.0915), (-0.0050, 0.0055, -0.1395), (-0.0052, 0.0045, -0.1690), (-0.0054, 0.0030, -0.1895)], (0.0111, 0.0094, 0.0083, 0.0066)),
    ring=([(0.0155, 0.0038, -0.0860), (0.0186, 0.0038, -0.1298), (0.0204, 0.0028, -0.1572), (0.0217, 0.0013, -0.1772)], (0.0105, 0.0089, 0.0079, 0.0062)),
    little=([(0.0325, -0.0008, -0.0765), (0.0382, -0.0008, -0.1105), (0.0415, -0.0015, -0.1310), (0.0440, -0.0028, -0.1490)], (0.0092, 0.0077, 0.0068, 0.0055)))
BACK = dict(thumb=(-0.50, 0.84, -0.20), index=(-0.05, 1, 0), middle=(0, 1, 0), ring=(0.05, 1, 0), little=(0.14, 0.99, 0))          # which way its back faces


def _cone(P, a, b, ra, rb, flat=1.0):
    a, b = np.asarray(a, np.float32), np.asarray(b, np.float32); d = b - a; t = np.clip(((P - a) @ d) / (d @ d), 0, 1); q = P - a - t[..., None] * d
    if flat != 1.0: q = q * np.array((1, 1 / flat, 1), np.float32)
    return (np.sqrt((q * q).sum(-1)) - (ra + t * (rb - ra))) * min(flat, 1.0)


def _egg(P, c, z): q = (P - np.asarray(c, np.float32)) / np.asarray(z, np.float32); return (np.sqrt((q * q).sum(-1)) - 1.0) * min(z)


def _join(a, b, k): h = np.maximum(k - np.abs(a - b), 0) / k; return np.minimum(a, b) - h * h * k * 0.25


def _hand(P):
    """How far outside the skin each point is."""
    palm = _cone(P, (0, 0.000, 0.012), (0.000, 0.000, -0.010), 0.0250, 0.0250, 0.68)
    for n, r in (("index", 0.0128), ("middle", 0.0135), ("ring", 0.0128), ("little", 0.0116)):
        m = FINGERS[n][0][0]; palm = _join(palm, _cone(P, (m[0] * 0.42, -0.001, -0.014), (m[0], m[1] - 0.0035, m[2]), 0.0150, r), 0.014)
    palm = _join(palm, _egg(P, (-0.0225, -0.0115, -0.0370), (0.0175, 0.0125, 0.0290)), 0.012); palm = _join(palm, _egg(P, (0.0250, -0.0090, -0.0360), (0.0130, 0.0110, 0.0330)), 0.012)          # the two cushions
    palm = _join(palm, _egg(P, (0.004, -0.0095, -0.0780), (0.0330, 0.0075, 0.0120)), 0.010)
    for n in ("index", "middle", "ring", "little"): m = FINGERS[n][0][0]; palm = _join(palm, _cone(P, (m[0] * 0.30, 0.0125, -0.022), (m[0], m[1] + 0.0075, m[2] + 0.004), 0.0021, 0.0026), 0.007)          # the cords in the back of it
    out = None
    for n, (J, r) in FINGERS.items():
        b = np.asarray(BACK[n], np.float32); b /= np.linalg.norm(b); f = None
        for i in range(3):
            q = _cone(P, J[i], J[i + 1], r[i], r[i + 1]); f = q if f is None else _join(f, q, 0.0035)
        for i, k in ((1, 1.05), (2, 1.0)): f = _join(f, _egg(P, np.asarray(J[i]) + b * r[i] * 0.22, (r[i] * 0.98 * k, r[i] * 0.90, r[i] * 1.05)), 0.004)          # knuckles
        d = np.asarray(J[3]) - np.asarray(J[2]); tip = np.asarray(J[2]) + d * 0.62; f = _join(f, _egg(P, tip - b * r[3] * 0.34, (r[3] * 1.10, r[3] * 0.92, r[3] * 1.75)), 0.004)          # and the pad of it
        for i in (0, 1): m = (np.asarray(J[i]) + np.asarray(J[i + 1])) / 2; f = _join(f, _egg(P, m - b * r[i + 1] * 0.34, (r[i + 1] * 0.95, r[i + 1] * 0.80, r[i + 1] * 1.9)), 0.005)
        out = f if out is None else np.minimum(out, f); palm = palm if n != "thumb" else palm
        palm = palm
    thumb = _cone(P, FINGERS["thumb"][0][0], FINGERS["thumb"][0][1], 0.0165, 0.0122); web = _cone(P, (-0.030, -0.004, -0.050), (-0.0365, -0.006, -0.062), 0.0085, 0.0050)
    d = _join(_join(palm, out, 0.009), _join(thumb, web, 0.016), 0.014)
    return _join(d, _cone(P, (0, 0.0, 0.0), (0, 0.001, 0.085), 0.0265, 0.0290, 0.74), 0.012)          # and the wrist


def _mesh(step, tris=None):
    from skimage.measure import marching_cubes
    lo = np.array((-0.095, -0.036, -0.204), np.float32); hi = np.array((0.060, 0.034, 0.070), np.float32); n = np.ceil((hi - lo) / step).astype(int) + 1; D = np.empty(n, np.float32); yz = np.stack(np.meshgrid(lo[1] + np.arange(n[1]) * step, lo[2] + np.arange(n[2]) * step, indexing="ij"), -1).astype(np.float32)
    for i in range(n[0]): D[i] = _hand(np.concatenate([np.full(yz.shape[:2] + (1,), lo[0] + i * step, np.float32), yz], -1))
    V, F, _, _ = marching_cubes(D, 0.0, spacing=(step,) * 3); V = V + lo
    if tris:
        to = np.zeros(F.size, np.uint32); c = mo.simplify(to, np.ascontiguousarray(F, np.uint32).ravel(), np.ascontiguousarray(V, np.float32), target_index_count=tris * 3, target_error=1.0); F = to[:c].reshape(-1, 3); u, k = np.unique(F, return_inverse=True); V, F = V[u], k.reshape(-1, 3)
    return V, F


@coat
def skin():
    """Redder over the joints and at the tips, paler in the palm, with lines where it folds."""
    g = Graph("skin"); x, y, z = g.parts(g.loc); tone = lin((0.855, 0.655, 0.545)); pink = lin((0.830, 0.500, 0.430)); pale = lin((0.910, 0.735, 0.640)); vein = lin((0.640, 0.560, 0.520)); big = g.noise(16.0, 4, 0.55); mid = g.noise(70.0, 4, 0.6); up = g.parts(g.nor)[2]          # (upward, in Blender's axes)
    far = lambda p: (lambda d: g.f("SQRT", g.dot(d, d)))(g.loc - tuple(float(q) for q in p)); red = None; fold = None
    for n, (J, r) in FINGERS.items():
        b = unit(BACK[n])
        for i in range(1 if n == "thumb" else 0, 4):
            k = 1.0 - g.step(r[i] * 0.5, r[i] * (1.9 if i else 1.5), far(np.asarray(J[i]) + b * r[i] * (0.9 if i < 3 else 0.0))); k = k * (0.75 if i else 0.55) if i < 3 else k * 0.95; red = k if red is None else g.f("MAXIMUM", red, k)
            if 0 < i < 3:
                d = unit(np.asarray(J[i + 1]) - np.asarray(J[i - 1])); u = g.dot(g.loc - tuple(float(q) for q in J[i]), tuple(float(q) for q in d)); near = 1.0 - g.step(r[i] * 0.95, r[i] * 1.45, far(J[i])); wide = 1.0 - g.step(0.0022, 0.0062, g.f("ABSOLUTE", u)); w = g.wave((u + (mid - 0.5) * 0.0016) * 3300.0) * 0.5 + 0.5; f = near * wide * g.f("POWER", w, 3.0); fold = f if fold is None else g.f("MAXIMUM", fold, f)
    palmar = g.step(0.15, -0.35, up) if False else 1.0 - g.step(-0.35, 0.15, up); c = g.mix(tuple(tone), tuple(pale), palmar * 0.75); c = g.mix(c, tuple(pink), g.f("MINIMUM", red * 0.62 + palmar * (big - 0.35) * 0.55, 0.85)); c = g.mix(c, tuple(tone * 0.80), g.step(0.55, 0.78, mid) * 0.22)
    lines = None
    for a, b_, c_, dep in ((-0.034, -0.070, 8.0, 1.0), (-0.016, -0.062, -5.0, 0.9), (0.006, -0.050, 3.0, 0.6)): q = g.f("ABSOLUTE", z - b_ + (x - a) * 0.28 + (x - a) * (x - a) * c_ + (mid - 0.5) * 0.002); q = (1.0 - g.step(0.0, 0.0011, q)) * palmar * dep; lines = q if lines is None else g.f("MAXIMUM", lines, q)
    lines = lines * g.step(-0.088, -0.080, z) * (1.0 - g.step(-0.035, -0.025, z))
    veins = (1.0 - g.step(0.02, 0.10, g.f("ABSOLUTE", g.noise(34.0, 1, 0.4, by=(1.0, 1.0, 0.32)) - 0.5))) * g.step(0.5, 0.9, up) * g.step(-0.088, -0.060, z); c = g.mix(c, tuple(vein), veins * 0.22)
    c = g.mix(c, tuple(pink * 0.62), g.f("MINIMUM", fold * 0.34 + lines * 0.42, 1.0)); freckle = g.cells(150.0); c = g.mix(c, tuple(lin((0.60, 0.40, 0.31))), (1.0 - g.step(0.05, 0.16, freckle)) * g.step(0.62, 0.74, g.noise(30.0, 2)) * 0.45)
    cross = g.cells(1150.0, what="DISTANCE_TO_EDGE"); cross2 = g.cells(620.0, by=(1, 1, 0.6), what="DISTANCE_TO_EDGE"); h = g.step(0.0, 0.16, cross) * 0.000032 + g.step(0.0, 0.10, cross2) * 0.000040 - fold * 0.00030 - lines * 0.00042 + veins * 0.00016 + (mid - 0.5) * 0.00030
    return g.done(c, 0.52 + (mid - 0.5) * 0.20 - palmar * 0.03 + fold * 0.10, 0.0, h, 0.0, 0.0)


@coat
def nail():
    g = Graph("nail"); x, y, z = g.parts(g.loc); c = g.mix(tuple(lin((0.900, 0.690, 0.625))), tuple(lin((0.925, 0.810, 0.745))), g.step(0.82, 0.90, z)); moon = 1.0 - g.step(0.16, 0.22, z + x * x * 0.5); c = g.mix(c, tuple(lin((0.930, 0.800, 0.750))), moon * 0.6); ridges = g.noise(900.0, 2, by=(1, 1, 0.04)); return g.done(c, 0.26 + (ridges - 0.5) * 0.10, 0.0, (ridges - 0.5) * 0.00006, 0.0, 0.0)


@coat
def knitted(col=(0.335, 0.400, 0.445)):
    """Stitches in columns: x is round the arm, y along it."""
    g = Graph("knit"); x, y, z = g.parts(g.loc); W, H = 0.0052, 0.0040; u = x / W; row = y / H; side = g.f("FRACT", u) - 0.5; lean = g.f("ABSOLUTE", side); v = g.f("FRACT", row + lean * 1.25); body = (1.0 - g.step(0.10, 0.50, g.f("ABSOLUTE", lean - 0.25) * 2.0)) * (1.0 - g.step(0.18, 0.50, g.f("ABSOLUTE", v - 0.5))); big = g.noise(9.0, 4); fuzz = g.noise(620.0, 3, 0.7); c = lin(col)
    cc = g.mix(tuple(c * 0.42), tuple(c), body * 0.75 + 0.25); cc = g.mix(cc, tuple(np.minimum(c * 1.45 + 0.02, 1)), g.step(0.45, 0.80, big) * 0.35 + g.step(0.55, 0.8, fuzz) * 0.22); return g.done(cc, 0.94, 0.0, body * 0.00085 + (fuzz - 0.5) * 0.00035, 0.25, 0.0)


@model("hands", 2300, 0.0035, "", angle=74)
def hand():
    V, F = _mesh(0.00075) if now.hi else _mesh(0.0016, 2300); K = V[F].mean(1)[:, 2] < 0.062; emit(V, F[K].tolist(), V, skin(), smooth=180)
    for n, (J, r) in FINGERS.items():          # nails
        b = unit(BACK[n]); d = unit(np.asarray(J[3]) - np.asarray(J[2])); s = unit(np.cross(d, b)); b = np.cross(s, d); L = np.linalg.norm(np.asarray(J[3]) - np.asarray(J[2])); k = 1.18 if n == "thumb" else 1.0; w = r[3] * 0.90 * k; l = r[3] * (1.95 if n != "thumb" else 1.75); o = np.asarray(J[2]) + d * (L * 0.56 + r[3] * 0.10); nu, nv = (15, 17) if now.hi else (5, 4); P, Q = [], []
        for top in (1, 0):
            for j in range(nv):
                t = j / (nv - 1); out = 1.0 - 0.30 * max(0.0, (t - 0.72) / 0.28) ** 2 - 0.12 * max(0.0, (0.25 - t) / 0.25) ** 2
                for i in range(nu): a = (i / (nu - 1) * 2 - 1); q = a * w * out; R = r[3] * 1.22 * k; h = math.sqrt(max(R * R - q * q, 0)) - R; P.append(o + s * q + d * (t * l) + b * (r[2] * (1 - t) * 0.93 + r[3] * t * 1.02 + h + 0.0009 * math.sin(t * math.pi) - (0 if top else 0.0011))); Q.append((a, top, t))
        I = lambda top, j, i: (0 if top else nu * nv) + j * nu + i; f = []
        for j in range(nv - 1):
            for i in range(nu - 1): f += [(I(1, j, i), I(1, j, i + 1), I(1, j + 1, i + 1), I(1, j + 1, i)), (I(0, j, i), I(0, j + 1, i), I(0, j + 1, i + 1), I(0, j, i + 1))]
        e = [(0, i) for i in range(nu)] + [(j, nu - 1) for j in range(1, nv)] + [(nv - 1, i) for i in range(nu - 2, -1, -1)] + [(j, 0) for j in range(nv - 2, 0, -1)]
        for q0, q1 in zip(e, e[1:] + e[:1]): f.append((I(1, *q0), I(0, *q0), I(0, *q1), I(1, *q1)))
        emit(P, f, Q, nail(), smooth=50)
    # the sleeve
    C = knitted(); n, m = (168, 150) if now.hi else (18, 15); rng = np.random.default_rng(4); fo = rng.uniform(0, TAU, 6); P, Q, f = [], [], []; prof = [(0.046, -0.0045), (0.040, -0.0016), (0.0385, 0.0006)] + [(z, 0.0) for z in np.linspace(0.042, 0.345, m - 3)]
    for j, (z, more) in enumerate(prof):
        cuff = 1.0 - float(np.clip((z - 0.082) / 0.012, 0, 1)); grow = float(np.clip((z - 0.085) / 0.20, 0, 1))
        for i in range(n):
            a = i / n * TAU; q = 0.0335 + 0.0135 * grow + more + 0.0038 * (1 - cuff) * math.sin(min(1.0, max(0.0, (z - 0.090) / 0.035)) * math.pi) ; q += 0.0011 * cuff * math.sin(a * 26) * (1 if now.hi else 0); q += (1 - cuff) * 0.0024 * (math.sin(z * 88 + fo[0] + 1.1 * math.sin(a + fo[1])) + 0.7 * math.sin(z * 143 + fo[2] + 1.7 * math.sin(a + fo[3]))); P.append((math.cos(a) * q * 1.06, math.sin(a) * q * 0.86, z)); Q.append((a * 0.036, z, 0))
    for j in range(m - 1):
        for i in range(n): f.append((j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i))
    emit(P, f, Q, C, smooth=180)
