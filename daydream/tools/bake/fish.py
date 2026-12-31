"""The fish outside the glass corridor (stop 9): seven kinds, each with a body of its own and two to four coats.
    python tools/bake/fish.py [kind ...]        (all of them if none is named; the models are always written)
Writes places/fish.glb (one mesh each, nose toward +x, 1 m from nose to tail; a ray: 1 m from wing to wing) and places/fish_<kind>.png (its coats, one
under the other; alpha: how much it shines). Both sides of a fish are painted by the same picture, seen from the side. Where a fin is is worked out from
the same shape the model's made of, so its rays run the way it does. UV2: how much of it goes with a fin's own beat, and whether it's a fin."""
from kit import *
from scipy.interpolate import PchipInterpolator
from scipy.ndimage import distance_transform_edt, gaussian_filter
from PIL import Image

BIG = 2                                            # painted this much bigger, then brought down


def curve(points): p = np.array(points, float); f = PchipInterpolator(p[:, 0], p[:, 1]); return lambda s: f(np.clip(s, p[0, 0], p[-1, 0]))
def lerp(a, b, t): return a + (b - a) * t
def smooth(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


# ---------------------------------------------------------------- what they're like. s: from the nose (0) to the end of the tail (about 1); y: up

KINDS = {
    "fusilier": dict(wide=384, lo=-0.20, hi=0.24, end=0.80, rings=9, round=8, few=True, scale=0.024, beat=1.0,
        top=[(0, 0.004), (0.02, 0.026), (0.07, 0.054), (0.16, 0.088), (0.34, 0.116), (0.55, 0.096), (0.70, 0.050), (0.80, 0.030)], bot=[(0, 0.0), (0.02, -0.020), (0.07, -0.046), (0.16, -0.080), (0.34, -0.110), (0.55, -0.084), (0.70, -0.040), (0.80, -0.026)],
        side=[(0, 0.004), (0.02, 0.016), (0.07, 0.032), (0.16, 0.050), (0.34, 0.062), (0.55, 0.048), (0.70, 0.022), (0.80, 0.010)], eye=(0.085, 0.022, 0.021), gill=0.205, mouth=(0.045, -0.010),
        up=(0.27, 0.66, [(0, 0.02), (0.10, 0.070), (0.35, 0.052), (0.8, 0.030), (1, 0.034)], 0.55), under=(0.54, 0.70, [(0, 0.012), (0.2, 0.048), (1, 0.018)], 0.6),
        tail=[(1.00, 0.150), (0.955, 0.098), (0.915, 0.052), (0.885, 0.012), (0.885, -0.012), (0.915, -0.052), (0.955, -0.098), (1.00, -0.150)], arm=(0.225, -0.030, 0.13, 0.050, 0.55), leg=(0.30, 0.075, 0.034)),
    "tang": dict(wide=384, lo=-0.34, hi=0.36, end=0.80, rings=13, round=12, scale=0.016, beat=0.55,
        top=[(0, 0.004), (0.025, 0.040), (0.08, 0.100), (0.18, 0.176), (0.36, 0.232), (0.55, 0.205), (0.70, 0.110), (0.77, 0.050), (0.80, 0.044)], bot=[(0, -0.012), (0.025, -0.046), (0.08, -0.096), (0.18, -0.165), (0.36, -0.220), (0.55, -0.190), (0.70, -0.100), (0.77, -0.046), (0.80, -0.042)],
        side=[(0, 0.004), (0.03, 0.020), (0.10, 0.044), (0.22, 0.064), (0.40, 0.066), (0.58, 0.046), (0.72, 0.020), (0.80, 0.011)], eye=(0.135, 0.070, 0.024), gill=0.235, mouth=(0.030, -0.018),
        up=(0.17, 0.765, [(0, 0.012), (0.10, 0.058), (0.5, 0.075), (0.85, 0.072), (1, 0.018)], 0.45), under=(0.40, 0.760, [(0, 0.012), (0.12, 0.052), (0.6, 0.066), (0.88, 0.060), (1, 0.016)], 0.45),
        tail=[(1.00, 0.158), (0.975, 0.105), (0.955, 0.055), (0.948, 0.015), (0.948, -0.015), (0.955, -0.055), (0.975, -0.105), (1.00, -0.158)], arm=(0.255, -0.015, 0.15, 0.070, 0.75), leg=(0.29, 0.095, 0.034)),
    "butterfly": dict(wide=384, lo=-0.44, hi=0.46, end=0.83, rings=14, round=12, scale=0.026, beat=0.45,
        top=[(0, 0.008), (0.04, 0.022), (0.09, 0.050), (0.16, 0.135), (0.28, 0.246), (0.45, 0.300), (0.62, 0.262), (0.75, 0.130), (0.80, 0.060), (0.83, 0.052)], bot=[(0, -0.012), (0.04, -0.024), (0.09, -0.052), (0.16, -0.120), (0.28, -0.222), (0.45, -0.290), (0.62, -0.250), (0.75, -0.120), (0.80, -0.056), (0.83, -0.050)],
        side=[(0, 0.006), (0.04, 0.014), (0.10, 0.030), (0.20, 0.052), (0.40, 0.060), (0.60, 0.042), (0.76, 0.018), (0.83, 0.010)], eye=(0.168, 0.042, 0.026), gill=0.262, mouth=(0.030, -0.004),
        up=(0.26, 0.785, [(0, 0.014), (0.10, 0.060), (0.35, 0.078), (0.72, 0.100), (0.90, 0.082), (1, 0.020)], 0.50), under=(0.47, 0.785, [(0, 0.014), (0.15, 0.060), (0.60, 0.092), (0.88, 0.078), (1, 0.020)], 0.50),
        tail=[(0.985, 0.112), (0.996, 0.075), (0.998, 0.040), (0.998, 0.012), (0.998, -0.012), (0.998, -0.040), (0.996, -0.075), (0.985, -0.112)], arm=(0.285, -0.040, 0.14, 0.066, 0.70), leg=(0.31, 0.150, 0.044)),
    "koi": dict(wide=640, lo=-0.20, hi=0.22, end=0.79, rings=16, round=14, scale=0.026, beat=0.9,
        top=[(0, 0.010), (0.015, 0.030), (0.06, 0.056), (0.13, 0.078), (0.25, 0.098), (0.40, 0.104), (0.58, 0.080), (0.72, 0.048), (0.79, 0.040)], bot=[(0, -0.008), (0.015, -0.026), (0.06, -0.044), (0.13, -0.062), (0.25, -0.082), (0.42, -0.088), (0.58, -0.066), (0.72, -0.040), (0.79, -0.036)],
        side=[(0, 0.010), (0.015, 0.028), (0.06, 0.050), (0.13, 0.066), (0.25, 0.080), (0.40, 0.080), (0.58, 0.056), (0.72, 0.026), (0.79, 0.014)], eye=(0.078, 0.022, 0.0130), gill=0.195, mouth=(0.026, -0.014),
        up=(0.34, 0.62, [(0, 0.012), (0.10, 0.082), (0.35, 0.070), (0.75, 0.046), (1, 0.030)], 0.60), under=(0.62, 0.70, [(0, 0.014), (0.25, 0.062), (1, 0.030)], 0.9),
        tail=[(1.00, 0.120), (1.005, 0.084), (0.965, 0.046), (0.925, 0.012), (0.925, -0.012), (0.965, -0.046), (1.005, -0.084), (0.995, -0.118)], arm=(0.205, -0.050, 0.145, 0.088, 0.95), leg=(0.40, 0.095, 0.066), whisker=True),
    "clown": dict(wide=320, lo=-0.27, hi=0.30, end=0.79, rings=12, round=12, scale=0.024, beat=1.15,
        top=[(0, 0.008), (0.02, 0.046), (0.07, 0.098), (0.16, 0.152), (0.34, 0.180), (0.55, 0.142), (0.70, 0.082), (0.79, 0.062)], bot=[(0, -0.010), (0.02, -0.042), (0.07, -0.086), (0.16, -0.136), (0.34, -0.170), (0.55, -0.134), (0.70, -0.076), (0.79, -0.058)],
        side=[(0, 0.008), (0.02, 0.030), (0.07, 0.056), (0.16, 0.078), (0.34, 0.086), (0.55, 0.062), (0.70, 0.032), (0.79, 0.018)], eye=(0.105, 0.040, 0.027), gill=0.215, mouth=(0.034, -0.022),
        up=(0.22, 0.75, [(0, 0.012), (0.12, 0.066), (0.42, 0.056), (0.52, 0.050), (0.78, 0.095), (0.93, 0.074), (1, 0.030)], 0.45), under=(0.52, 0.74, [(0, 0.014), (0.35, 0.082), (0.85, 0.070), (1, 0.026)], 0.50),
        tail=[(0.93, 0.128), (0.982, 0.092), (1.00, 0.050), (1.004, 0.016), (1.004, -0.016), (1.00, -0.050), (0.982, -0.092), (0.93, -0.128)], arm=(0.245, -0.035, 0.17, 0.115, 0.85), leg=(0.29, 0.125, 0.062)),
    "puffer": dict(wide=320, lo=-0.29, hi=0.28, end=0.80, rings=13, round=14, scale=0.0, beat=0.45,
        top=[(0, 0.012), (0.02, 0.056), (0.08, 0.116), (0.20, 0.176), (0.38, 0.190), (0.55, 0.146), (0.70, 0.078), (0.80, 0.050)], bot=[(0, -0.016), (0.02, -0.054), (0.08, -0.122), (0.20, -0.208), (0.38, -0.230), (0.55, -0.160), (0.70, -0.072), (0.80, -0.044)],
        side=[(0, 0.014), (0.02, 0.052), (0.08, 0.116), (0.20, 0.176), (0.38, 0.186), (0.55, 0.126), (0.70, 0.052), (0.80, 0.022)], eye=(0.150, 0.086, 0.036), gill=0.0, mouth=(0.016, -0.006),
        up=(0.62, 0.75, [(0, 0.020), (0.35, 0.098), (0.75, 0.090), (1, 0.030)], 0.75), under=(0.62, 0.74, [(0, 0.018), (0.35, 0.080), (0.75, 0.072), (1, 0.026)], 0.80),
        tail=[(0.965, 0.088), (0.992, 0.060), (1.00, 0.032), (1.002, 0.010), (1.002, -0.010), (1.00, -0.032), (0.992, -0.060), (0.965, -0.088)], arm=(0.330, 0.010, 0.13, 0.110, 0.85)),
}


# ---------------------------------------------------------------- the shape

class Shape:
    """Corners, faces and where each is in the picture."""
    def __init__(self): self.v = []; self.f = []; self.u = []; self.w = []; self.at = {}

    def grid(self, P, U, W=None, ring=False, name=None):
        """P: [rows][columns] places; U: the same in the picture (s, y); W: [how much it beats, is it a fin]."""
        P = np.asarray(P, float); n, m = P.shape[:2]; base = len(self.v); self.v += [tuple(p) for p in P.reshape(-1, 3)]; self.u += [tuple(p) for p in np.asarray(U, float).reshape(-1, 2)]; self.w += [tuple(p) for p in (np.zeros((n * m, 2)) if W is None else np.asarray(W, float).reshape(-1, 2))]
        for i in range(n - 1):
            for j in range(m if ring else m - 1): a, b = base + i * m + j, base + i * m + (j + 1) % m; self.f.append((a, b, b + m, a + m))
        if name: self.at[name] = (np.asarray(U, float), n, m)
        return base

    def cap(self, base, m, p, u): k = len(self.v); self.v.append(tuple(p)); self.u.append(tuple(u)); self.w.append((0.0, 0.0)); self.f += [(k, base + (j + 1) % m, base + j) for j in range(m)]


def ring(k, s, m):
    """Round the body at `s`: flatter at the sides than an egg, a bit of an edge along the back."""
    t, b, w = float(k["top_"](s)), float(k["bot_"](s)), float(k["side_"](s)); mid = (t + b) * 0.5 + (t - b) * 0.04; out = []
    for j in range(m):
        a = math.tau * j / m; c, d = math.cos(a), math.sin(a); y = mid + (t - mid if d > 0 else mid - b) * math.copysign(abs(d) ** 0.94, d); out.append((0.5 - s, y, w * math.copysign(abs(c) ** 0.90, c)))
    return out


def fin(P0, P1, nt, nr, out=0.0):
    """Between a foot and an edge (both functions of t): [t][r] -> (s, y)."""
    return np.array([[lerp(np.array(P0(t)), np.array(P1(t)), r) for r in np.linspace(0, 1, nr)] for t in np.linspace(0, 1, nt)])


def fish(name, k):
    for e in ("top", "bot", "side"): k[e + "_"] = curve(k[e])
    q = Shape(); m = k["round"]; end = k["end"]; few = k.get("few", False); S = np.concatenate([[0.012], end * (1 - np.cos(np.linspace(0.32, math.pi, k["rings"]))) * 0.5]); S = np.unique(np.round(S, 4)); P = [ring(k, s, m) for s in S]
    base = q.grid(P, [[(0.5 - p[0], p[1]) for p in r] for r in P], ring=True); q.cap(base, m, (0.5, float(k["top_"](0) + k["bot_"](0)) / 2, 0), (0.0, 0.0))
    flat = lambda G, w=0.0: ([[(0.5 - p[0], p[1], 0.0) for p in r] for r in G], G, [[(w * j / (len(r) - 1), 1.0) for j in range(len(r))] for r in G])
    def edge(a, b, h, rake, side):
        H = curve(h); T = k["top_"] if side > 0 else k["bot_"]
        def foot(t): s = lerp(a, b, t); return (s, float(T(s)) - side * 0.014)
        def far(t): s = lerp(a, b, t); hh = float(H(t)); return (s + hh * rake, float(T(s)) + side * hh)
        return foot, far
    for n, side in (("up", 1), ("under", -1)):
        if n in k: f0, f1 = edge(*k[n], side); G = fin(f0, f1, *((8, 2) if few else (13, 3) if k["wide"] > 330 else (11, 3))); p, u, w = flat(G); q.grid(p, u, w, name=n)
    tl = np.array(k["tail"]); tt = np.linspace(0, 1, len(tl)); ts, ty = PchipInterpolator(tt, tl[:, 0]), PchipInterpolator(tt, tl[:, 1]); h0, h1 = float(k["top_"](end)), float(k["bot_"](end))
    G = fin(lambda t: (end - 0.022, lerp(h0, h1, t) * 0.96), lambda t: (float(ts(t)), float(ty(t))), *((9, 3) if few else (15, 4))); p, u, w = flat(G); q.grid(p, u, w, name="tail")
    # the ones in pairs, held out from the body: painted in a strip of their own under the picture of the side
    y0 = k["lo"] - k["strip"] * 0.5
    def paddle(root, long, wide, lean, down, name, at):
        nt, nr = (5, 3) if few else (9, 4); ang = np.linspace(-1, 1, nt); L = [[None] * nr for _ in ang]; U = [[None] * nr for _ in ang]; W = [[(r / (nr - 1), 1.0) for r in range(nr)] for _ in ang]
        for i, a in enumerate(ang):
            for r in range(nr):
                e = r / (nr - 1); reach = long * (1 - 0.34 * abs(a) ** 2.2 - 0.10 * max(a, 0)); x, y = e * reach, a * wide * (0.16 + 0.84 * e ** 0.8) * 0.5; L[i][r] = (x, y); U[i][r] = (at + x, y0 + y)
        for z in (-1, 1):
            Q = []
            for row in L:
                Q.append([])
                for x, y in row:                      # out to the side by `lean`, and down by `down`; a little cupped
                    X, Y, Z = x * math.cos(lean), y, x * math.sin(lean) + 0.18 * y * y / max(wide, 1e-3); Q[-1].append((0.5 - root[0] - X * math.cos(down) - Y * 0.10, root[1] - X * math.sin(down) + Y * math.cos(down), z * (root[2] + Z)))
            q.grid(Q, U, W, name=name if z > 0 else None)
    s, y, long, wide, lean = k["arm"]; paddle((s, y, float(k["side_"](s)) * 0.90), long, wide, lean, 0.42, "arm", 0.02)
    if "leg" in k: s, long, wide = k["leg"]; paddle((s, float(k["bot_"](s)) * 0.90, float(k["side_"](s)) * 0.25), long, wide, 0.30, 0.95, "leg", 0.30)
    # eyes: they stand out a little
    s, y, r = k["eye"]; mid = ((k["top_"](s) + k["bot_"](s)) * 0.5); T, B, wd = float(k["top_"](s)), float(k["bot_"](s)), float(k["side_"](s)); h = min(abs(y - mid) / ((T - B) * 0.5), 0.95); out = wd * (1 - h ** 2.1) ** 0.5
    for z in (-1, 1):
        R = [[(0.5 - (s + math.cos(a) * r * 1.08 * e), y + math.sin(a) * r * 1.08 * e, z * (out - r * 0.30 + r * 0.72 * math.sqrt(max(1 - e * e, 0)))) for a in np.linspace(0, math.tau, 8 if few else 10, endpoint=False)] for e in ((1.0, 0.55) if few else (1.0, 0.72, 0.36))]
        b0 = q.grid(R, [[(0.5 - p[0], p[1]) for p in row] for row in R], ring=True); q.cap(b0 + (8 if few else 20), len(R[0]), (0.5 - s, y, z * (out + r * 0.42)), (s, y))
    if k.get("whisker"):
        for z in (-1, 1):
            for s0, y1, l in ((0.030, -0.018, 0.045), (0.044, -0.026, 0.030)):
                a = np.array((0.5 - s0, y1, z * 0.030)); e = a + (-0.012, -l * 0.8, z * l * 0.55); c = (a + e) / 2 + (0.012, 0, z * 0.006); n = np.array((0.0035, 0.0, 0.0)); q.grid([[a - n, a + n], [c - n * 0.8, c + n * 0.8], [e - n * 0.2, e + n * 0.2]], [[(s0, y1 + 0.012)] * 2] * 3, [[(0.0, 1.0)] * 2, [(0.3, 1.0)] * 2, [(0.6, 1.0)] * 2])
    return q


def ray():
    """Seen from above: x forward, z out along a wing. The picture: its back on the left, what's under it on the right; the tail has a strip of its own."""
    q = Shape(); lead = curve([(0, 0.300), (0.05, 0.288), (0.10, 0.232), (0.16, 0.205), (0.30, 0.130), (0.42, 0.030), (0.485, -0.060), (0.50, -0.100)]); trail = curve([(0, -0.215), (0.05, -0.205), (0.12, -0.165), (0.25, -0.120), (0.38, -0.110), (0.46, -0.112), (0.50, -0.112)])
    thick = curve([(0, 0.062), (0.05, 0.058), (0.10, 0.042), (0.20, 0.026), (0.35, 0.012), (0.50, 0.002)]); span = np.concatenate([[0.0, 0.035, 0.07], np.linspace(0.11, 0.5, 9)]); C = np.concatenate([[0.0, 0.03], np.linspace(0.10, 1.0, 8)])
    for up in (1, -1):
        rows = []; us = []; full = np.concatenate([-span[:0:-1], span])
        for z in full:
            a = abs(z); x0, x1, t = float(lead(a)), float(trail(a)), float(thick(a)); r, u = [], []
            for c in C:
                x = lerp(x0, x1, c); h = t * (math.sin(math.pi * min(c, 1) ** 0.62) ** 0.8 if 0 < c < 1 else 0.0) * (1.0 if up > 0 else 0.55); hump = 0.020 * math.exp(-((x - 0.20) / 0.06) ** 2 - (a / 0.05) ** 2) if up > 0 else 0.0
                r.append((x, up * h + hump * math.sin(math.pi * c), z)); u.append((0.31 - x + (0.0 if up > 0 else 0.56), a))
            rows.append(r); us.append(u)
        q.grid(rows if up > 0 else [r[::-1] for r in rows], us if up > 0 else [r[::-1] for r in us], [[(0.0, 0.0)] * len(C)] * len(full))
    T = np.linspace(0, 1, 9); R = [[(-0.19 - 0.85 * t, 0.012 * (1 - t) + 0.0045 * math.sin(a) * (1.8 - 1.6 * t), 0.0045 * math.cos(a) * (1.8 - 1.6 * t)) for a in np.linspace(0, math.tau, 5, endpoint=False)] for t in T]; q.grid(R, [[(0.02 + 1.05 * t, -0.012)] * 5 for t in T], ring=True)
    q.grid([[(-0.200, 0.020, 0), (-0.235, 0.018, 0), (-0.262, 0.014, 0)], [(-0.232, 0.052, 0), (-0.255, 0.050, 0), (-0.275, 0.040, 0)]], [[(0.05, -0.012)] * 3] * 2, [[(0.0, 1.0)] * 3] * 2)
    for z in (-1, 1): R = [[(0.196 + math.cos(a) * 0.017 * e, 0.034 + math.sin(a) * 0.014 * e, z * (0.062 + 0.012 * math.sqrt(1 - e * e))) for a in np.linspace(0, math.tau, 8, endpoint=False)] for e in (1.0, 0.6)]; b0 = q.grid(R, [[(1.09, -0.012)] * 8] * 2, ring=True); q.cap(b0 + 8, 8, (0.196, 0.034, z * 0.075), (1.09, -0.012))
    return q


def model(name, q, frame):
    """Into Blender: one smooth mesh, with its two maps."""
    x0, x1, y0, y1, many = frame; me = bpy.data.meshes.new(name); me.from_pydata([g(*p) for p in q.v], [], q.f); me.update(); me.uv_layers.new(name="UVMap"); me.uv_layers.new(name="fins"); U = np.array(q.u); W = np.array(q.w); li = np.zeros(len(me.loops), int); me.loops.foreach_get("vertex_index", li)
    uv = np.stack([(U[:, 0] - x0) / (x1 - x0), 1 - ((y1 - U[:, 1]) / (y1 - y0)) / many], 1)[li]; me.uv_layers[0].data.foreach_set("uv", uv.ravel()); me.uv_layers[1].data.foreach_set("uv", W[li].ravel())
    o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o); o["group"] = name; o["density"] = 1.0
    # which way's out, and round off where the rings meet
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=[v for v in bm.verts if True], dist=1e-5); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bmesh.ops.triangulate(bm, faces=bm.faces, quad_method="SHORT_EDGE"); bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth = True
    print("%s: %d triangles" % (name, len(me.polygons)), flush=True); return o


# ---------------------------------------------------------------- the paint

def fill_tris(size, P, F, A):
    """Paint triangles: P in pixels, A at the corners (any number of things) -> (how much of a pixel's inside, the things)."""
    w, h = size; out = np.zeros((h, w, A.shape[1]), np.float32); on = np.zeros((h, w), bool)
    for f in F:
        a, b, c = P[f[0]], P[f[1]], P[f[2]]; x0, x1 = int(max(min(a[0], b[0], c[0]) - 1, 0)), int(min(max(a[0], b[0], c[0]) + 2, w)); y0, y1 = int(max(min(a[1], b[1], c[1]) - 1, 0)), int(min(max(a[1], b[1], c[1]) + 2, h)); d = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if x1 <= x0 or y1 <= y0 or abs(d) < 1e-9: continue
        X, Y = np.meshgrid(np.arange(x0, x1) + 0.5, np.arange(y0, y1) + 0.5); u = ((X - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (Y - a[1])) / d; v = ((b[0] - a[0]) * (Y - a[1]) - (X - a[0]) * (b[1] - a[1])) / d; k = (u >= -1e-4) & (v >= -1e-4) & (u + v <= 1 + 1e-4)
        out[y0:y1, x0:x1][k] = (A[f[0]] * (1 - u - v)[k][:, None] + A[f[1]] * u[k][:, None] + A[f[2]] * v[k][:, None]); on[y0:y1, x0:x1] |= k
    return on, out


def noise(shape, size, seed, octaves=3):
    r = np.random.default_rng(seed); out = np.zeros(shape); total = 0.0
    for o in range(octaves):
        s = max(size / 2 ** o, 1.0); n = gaussian_filter(r.standard_normal((int(shape[0] / s) + 6, int(shape[1] / s) + 6)), 0.8); n /= n.std(); im = Image.fromarray(n.astype(np.float32)).resize((int((shape[1] / s + 6) * s), int((shape[0] / s + 6) * s)), Image.BICUBIC); a = np.asarray(im); i = int(2 * s); out += a[i:i + shape[0], i:i + shape[1]] * 0.5 ** o; total += 0.25 ** o
    return out / math.sqrt(total)


class Side:
    """The side of a fish, pixel by pixel: S, Y where it is; H from its belly (-1) to its back (1); fins: {name: (on, along it, out from the body)}."""
    def __init__(self, k, q, frame):
        x0, x1, y0, y1, _ = frame; self.k = k; w = k["wide"] * BIG; self.px = w / (x1 - x0); h = int(round(k["tall"] * BIG)); self.shape = (h, w); self.S, self.Y = np.meshgrid(x0 + (np.arange(w) + 0.5) / self.px, y1 - (np.arange(h) + 0.5) / self.px)
        t, b = k["top_"](self.S), k["bot_"](self.S); self.t, self.b = t, b; self.H = np.clip((self.Y - (t + b) / 2) / np.maximum((t - b) / 2, 1e-4), -1.4, 1.4); self.body = (self.S >= 0) & (self.S <= k["end"]) & (self.Y <= t) & (self.Y >= b); self.fins = {}
        for n, (U, a, m) in q.at.items():
            P = np.stack([(U[..., 0] - x0) * self.px, (y1 - U[..., 1]) * self.px], -1).reshape(-1, 2); A = np.array([(i / (a - 1), j / (m - 1)) for i in range(a) for j in range(m)]); F = []
            for i in range(a - 1):
                for j in range(m - 1): o = i * m + j; F += [(o, o + 1, o + m + 1), (o, o + m + 1, o + m)]
            on, out = fill_tris((w, h), P, F, A); self.fins[n] = (on, out[..., 0], out[..., 1])
        self.c = np.zeros((h, w, 3)); self.shine = np.full((h, w), 0.35)

    def put(self, colour, how): how = np.clip(np.asarray(how, float), 0, 1)[..., None]; self.c = self.c * (1 - how) + np.asarray(colour, float) * how
    def on(self, n): return self.fins[n][0] if n in self.fins else np.zeros(self.shape, bool)
    def noise(self, size, seed, octaves=3): return noise(self.shape, size * self.px, seed, octaves)
    def bar(self, s, half, bow=0.0, soft=0.006): return smooth(half + soft, half - soft, np.abs(self.S - (s + bow * self.H * self.H)))

    def finish(self, eye, rays=(0.80, 1.10), scales=0.30, net=0.0, dark_eye=False, lip=0.75):
        """What every fish has: scales, a gill cover, a mouth, an eye, rays in its fins."""
        k = self.k; S, Y, H = self.S, self.Y, self.H; c = self.c; px = self.px; relief = np.ones(self.shape)
        if k["scale"] > 0:                             # scales lie over the ones behind them
            q = k["scale"]; best = np.full(self.shape, 1e9); rho = np.ones(self.shape); lit = np.zeros(self.shape)
            for di in (-1, 0, 1, 2):
                for dj in (-1, 0, 1):
                    j = np.floor(Y / (q * 0.52)) + dj; i = np.floor(S / q - 0.5 * (j % 2)) + di; cs = (i + 0.5 * (j % 2)) * q; cy = (j + 0.5) * q * 0.52; d = np.hypot(S - cs, (Y - cy) * 1.02) / (q * 0.64); hit = (d < 1) & (cs < best); best = np.where(hit, cs, best); rho = np.where(hit, d, rho); lit = np.where(hit, (Y - cy) / q, lit)
            far = smooth(k["gill"] + 0.005, k["gill"] + 0.05, S) * smooth(k["end"] + 0.01, k["end"] - 0.06, S) * smooth(1.02, 0.80, np.abs(H)); edge = smooth(0.70, 1.0, rho); relief *= 1 - far * scales * edge + far * scales * 0.42 * np.exp(-((rho - 0.55) / 0.22) ** 2) * (0.6 + lit); self.shine = np.where(self.body, 0.45 + 0.4 * far * (1 - edge), self.shine)
            if net: self.put(c * 0.45, far * edge * net * self.body)
        c = self.c
        if k["gill"] > 0:
            g_, h = k["gill"], (self.t - self.b) / 2; mid = (self.t + self.b) / 2; e = S - (g_ - 0.055 * np.abs((Y - mid + h * 0.12) / np.maximum(h, 1e-3)) ** 2.0); reach = smooth(0.95, 0.70, np.abs(H + 0.06)); relief *= 1 - 0.34 * reach * np.exp(-(e / 0.0055) ** 2) + 0.12 * reach * np.exp(-((e + 0.013) / 0.010) ** 2)
            e2 = S - (g_ * 0.74 - 0.03 * (H + 0.25) ** 2); relief *= 1 - 0.13 * smooth(0.35, 0.15, np.abs(H + 0.30)) * np.exp(-(e2 / 0.006) ** 2)
        ms, my = k["mouth"]; d = np.abs(Y - (my * S / ms)) ; relief *= 1 - lip * 0.60 * smooth(ms, ms - 0.012, S) * np.exp(-(d / 0.0040) ** 2); relief *= 1 - 0.35 * np.exp(-(((S - k["eye"][0] * 0.52) / 0.0042) ** 2 + ((Y - k["eye"][1] * 0.85) / 0.0042) ** 2))
        if k["scale"] > 0: lat = self.b + (self.t - self.b) * (0.64 + 0.03 * np.sin(S * 7)); relief *= 1 - 0.16 * smooth(k["gill"], k["gill"] + 0.03, S) * np.exp(-((Y - lat) / 0.0028) ** 2) * (0.6 + 0.4 * np.sign(np.sin(S / max(k["scale"], 0.01) * math.tau)))
        for n, (on, t, r) in self.fins.items():        # rays: closer together toward the foot, since they fan
            many = {"up": 19, "under": 11, "tail": 17, "arm": 11, "leg": 6}[n]; w = 0.5 + 0.5 * np.cos(t * many * math.tau); thin = lerp(rays[1], 1.0, 1 - r * 0.8) * lerp(rays[0], 1.0, w ** 0.7); thin *= 1 + 0.10 * smooth(0.86, 1.0, r) - 0.14 * smooth(0.18, 0.0, r); joint = 1 - 0.05 * (np.sin(r * 60 + t * 40) > 0.6) * smooth(0.3, 0.6, r); show = on & (~self.body if n in ("up", "under", "tail") else on); relief = np.where(show, thin * joint, relief); self.shine = np.where(show, 0.22, self.shine)
        c = np.clip(c * relief[..., None], 0, 1)
        s, y, r = k["eye"]; d = np.hypot(S - s, Y - y) / r; put = lambda col, how: c * (1 - np.clip(how, 0, 1)[..., None]) + np.asarray(col, float) * np.clip(how, 0, 1)[..., None]; aa = 1.2 / (r * px)
        c = put(np.array(c * 0.62), smooth(1.30, 0.98, d) * 0.7); c = put(eye, smooth(1.0 + aa, 1.0 - aa, d)); c = put(np.array(eye) * 0.55, smooth(0.90 - aa, 0.90 + aa, d) * smooth(1.0 + aa, 1.0 - aa, d)); c = put(np.array(eye) * 1.15, np.exp(-((d - 0.72) / 0.08) ** 2) * 0.6); c = put((0.03, 0.03, 0.05), smooth(0.60 + aa, 0.60 - aa, d)); c = put((1, 1, 1), smooth(0.20 + aa, 0.20 - aa, np.hypot(S - s + r * 0.26, Y - y - r * 0.34) / r) * 0.95); self.shine = np.where(d < 1, 0.95, self.shine)
        # the colours run on past the edges, so nothing else gets in as it's seen from further off
        inside = self.body | np.any([f[0] for f in self.fins.values()], 0); i = distance_transform_edt(~inside, return_distances=False, return_indices=True); c = c[i[0], i[1]]; a = self.shine[i[0], i[1]]
        out = np.concatenate([np.clip(c, 0, 1), np.clip(a, 0.18, 1)[..., None]], -1); return np.asarray(Image.fromarray((out * 255 + 0.5).astype(np.uint8), "RGBA").resize((self.shape[1] // BIG, self.shape[0] // BIG), Image.LANCZOS))


def ramp(H, stops):
    """Colour from belly to back."""
    x = np.array([s[0] for s in stops]); return np.stack([np.interp(H, x, [s[1][i] for s in stops]) for i in range(3)], -1)


def coats(name, new):
    """Every coat this kind comes in."""
    W = (0.97, 0.97, 0.95); K = (0.08, 0.08, 0.12); out = []
    if name == "fusilier":
        for back, flank, belly, line, tip in (((0.16, 0.36, 0.60), (0.50, 0.74, 0.90), (0.95, 0.96, 0.96), (0.98, 0.84, 0.30), (0.12, 0.18, 0.34)), ((0.20, 0.42, 0.44), (0.66, 0.84, 0.84), (0.98, 0.95, 0.92), (0.97, 0.56, 0.48), (0.80, 0.34, 0.32)), ((0.34, 0.34, 0.52), (0.80, 0.78, 0.88), (0.98, 0.96, 0.96), (0.99, 0.90, 0.62), (0.94, 0.80, 0.42))):
            p = new(); p.c = ramp(p.H + 0.05 * p.noise(0.10, 3), [(-1, belly), (-0.35, belly), (0.15, flank), (0.75, back), (1, np.array(back) * 0.8)]); y = p.b + (p.t - p.b) * 0.70; p.put(line, np.exp(-((p.Y - y) / 0.011) ** 4) * smooth(0.13, 0.20, p.S) * 0.92)
            for n in ("up", "under", "arm", "leg"): p.put(lerp(np.array(flank), 1.0, 0.45), p.on(n) & ~p.body)
            on, t, r = p.fins["tail"]; p.put(lerp(np.array(flank), 1.0, 0.2), on & ~p.body); p.put(line, on * smooth(0.35, 0.10, np.minimum(t, 1 - t)) * 0.7 * (~p.body)); p.put(tip, on * smooth(0.62, 0.95, r) * smooth(0.30, 0.05, np.minimum(t, 1 - t))); out.append(p.finish((0.95, 0.93, 0.80)))
    if name == "tang":
        p = new(); blue = np.array((0.12, 0.30, 0.86)); p.c = ramp(p.H, [(-1, blue * 1.25), (0.2, blue * 1.05), (1, blue * 0.85)]) * (1 + 0.05 * p.noise(0.05, 4))[..., None]          # the one with a palette on its side
        a = p.S; mark = np.maximum(smooth(0.018, -0.018, np.abs(p.H - (0.62 - 0.10 * np.sin(a * 8))) - 0.24) * smooth(0.10, 0.20, a), smooth(0.022, -0.022, np.abs(p.H + 0.05 - (a - 0.55) * 1.0) - 0.20) * smooth(0.33, 0.42, a)); hole = np.hypot((a - 0.36) / 0.10, (p.H - 0.22) / 0.26); mark *= smooth(0.85, 1.05, hole); p.put((0.05, 0.07, 0.20), mark * p.body); p.put((0.10, 0.22, 0.70), (p.on("up") | p.on("under")) & ~p.body)
        for n in ("up", "under"): on, t, r = p.fins[n]; p.put((0.04, 0.06, 0.18), on * smooth(0.72, 0.90, r) * (~p.body))
        yel = (0.99, 0.82, 0.16); on, t, r = p.fins["tail"]; p.put(yel, on); p.put((0.05, 0.07, 0.20), on * smooth(0.16, 0.08, np.minimum(t, 1 - t))); p.put(yel, p.body * smooth(0.10, 0.0, np.abs(p.H) - 0.16 + (0.80 - p.S) * 4.2) * smooth(0.70, 0.76, p.S)); p.put(yel, p.on("arm") * smooth(0.2, 0.8, p.fins["arm"][2])); out.append(p.finish((0.96, 0.90, 0.70), scales=0.16))
        p = new(); yel = np.array((0.99, 0.83, 0.18)); p.c = ramp(p.H + 0.04 * p.noise(0.08, 5), [(-1, (1.0, 0.92, 0.42)), (0.1, yel), (1, yel * (0.93, 0.84, 0.8))])          # yellow all over, with one white thorn
        p.put((1.0, 1.0, 0.97), np.exp(-((p.S - 0.735) / 0.024) ** 4 - ((p.Y - 0.002) / 0.008) ** 2) * p.body); [p.put(lerp(yel, 1.0, 0.18), p.on(n) & ~p.body) for n in ("up", "under", "tail", "arm", "leg")]; out.append(p.finish((0.88, 0.70, 0.30), scales=0.16))
        p = new(); sky_ = np.array((0.46, 0.72, 0.94)); p.c = ramp(p.H, [(-1, (0.72, 0.88, 0.98)), (0.2, sky_), (1, sky_ * 0.82)]) * (1 + 0.04 * p.noise(0.05, 6))[..., None]; face = smooth(0.012, -0.012, p.S - (0.205 - 0.05 * p.H ** 2)); p.put((0.06, 0.07, 0.13), face * p.body); p.put(W, smooth(0.010, -0.010, np.hypot((p.S - 0.075) / 1.6, p.Y + 0.085) - 0.034) * p.body)          # a black face, and a white chin
        on, t, r = p.fins["up"]; p.put((0.99, 0.84, 0.26), on & ~p.body); p.put(W, on * smooth(0.86, 0.95, r) * (~p.body)); p.put(lerp(sky_, 1, 0.6), p.on("under") & ~p.body); on, t, r = p.fins["tail"]; p.put((0.96, 0.98, 1.0), on); p.put((0.08, 0.10, 0.18), on * np.exp(-((r - 0.84) / 0.07) ** 2)); p.put((0.99, 0.86, 0.36), p.on("arm")); out.append(p.finish((0.80, 0.66, 0.40), scales=0.16))
    if name == "butterfly":
        yel = np.array((0.99, 0.82, 0.20))
        for i in range(3):
            p = new(); fins = [n for n in ("up", "under")]
            if i == 0: p.c = ramp(p.H, [(-1, W), (-0.1, W), (0.5, lerp(np.array(W), yel, 0.5)), (1, yel)]); p.put(yel, smooth(0.42, 0.70, p.S + 0.10 * p.H)); [p.put((0.50, 0.50, 0.56), smooth(0.30, 0.8, np.sin((p.S + p.H * 0.11 * (1 if j == 0 else -1)) * 150)) * 0.45 * p.body * smooth(0.26, 0.32, p.S) * smooth(0.66, 0.56, p.S) * (p.H * (1 if j == 0 else -1) > 0)) for j in (0, 1)]; [p.put(yel, p.on(n) & ~p.body) for n in fins]; p.put(yel, p.on("tail")); on, t, r = p.fins["up"]; p.put(K, on * np.exp(-(((t - 0.80) / 0.07) ** 2 + ((r - 0.45) / 0.35) ** 2) ** 1.5) * (~p.body))
            if i == 1:
                p.c = ramp(p.H, [(-1, W), (1, (0.93, 0.94, 0.94))])
                for s in np.arange(0.31, 0.74, 0.060): p.put(K, smooth(0.009, 0.004, np.abs(p.S - s + 0.075 * np.abs(p.H + 0.05) - 0.03)) * p.body * smooth(0.98, 0.86, np.abs(p.H)) * 0.92)
                [p.put(lerp(yel, 1, 0.1), p.on(n) & ~p.body) for n in fins]; p.put(yel, smooth(0.70, 0.76, p.S)); p.put(yel, p.on("tail")); on, t, r = p.fins["tail"]; p.put(K, on * np.exp(-((r - 0.70) / 0.07) ** 2))
            if i == 2:
                p.c = ramp(p.H, [(-1, (0.97, 0.95, 0.90)), (0.3, (0.95, 0.95, 0.93)), (1, (0.86, 0.90, 0.92))]); cop = (0.97, 0.56, 0.16)
                for s, h in ((0.315, 0.026), (0.475, 0.030), (0.635, 0.030)): b_ = p.bar(s, h, 0.02); p.put(cop, b_); p.put((0.50, 0.24, 0.06), np.clip(p.bar(s, h, 0.02) - p.bar(s, h - 0.006, 0.02), 0, 1) * 0.8)
                [p.put(lerp(np.array(cop), 1, 0.25), p.on(n) & ~p.body) for n in fins]; d = np.hypot(p.S - 0.655, (p.Y - 0.245)) / 0.030; p.put(W, smooth(1.35, 1.2, d)); p.put(K, smooth(1.05, 0.95, d)); p.put(cop, np.exp(-((p.S - 0.785) / 0.010) ** 2)); p.put((0.94, 0.96, 0.96), p.on("tail") * smooth(0.80, 0.83, p.S))
            p.put(K if i < 2 else (0.97, 0.56, 0.16), p.bar(0.168, 0.021, -0.012) * p.body * smooth(0.97, 0.9, np.abs(p.H))); [p.put((0.97, 0.95, 0.86), p.on(n) & ~(p.body if n == "leg" else p.on("tail"))) for n in ("arm", "leg")]; out.append(p.finish((0.90, 0.86, 0.72) if i else (0.55, 0.50, 0.44), scales=0.22))
    if name == "koi":
        def patches(p, seed, more, size=0.15, soft=0.035): n = p.noise(size, seed, 2) + 0.55 * p.H - 0.25; return smooth(more - soft, more + soft, n)
        def fins(p, c, foot=None, how=0.7):
            for n in ("up", "under", "tail", "arm", "leg"):
                on, t, r = p.fins[n]; e = on & (~p.body if n in ("up", "under", "tail") else on); p.put(c, e)
                if foot is not None: p.put(foot, e * smooth(0.65, 0.05, r + 0.12 * np.sin(t * 23)) * how)
        red, white = np.array((0.93, 0.30, 0.13)), np.array((0.985, 0.965, 0.945))
        p = new(); p.c = ramp(p.H, [(-1, white), (1, white * 0.97)]); m_ = patches(p, 21, 0.10) * smooth(-0.55, -0.25, p.H) * smooth(0.055, 0.085, p.S); fins(p, white); p.put(red, m_); p.put(red * 1.05, np.hypot((p.S - 0.11) / 0.055, (p.H - 0.75) / 0.6) < 0.9); out.append(p.finish((0.88, 0.84, 0.76), scales=0.20))          # white, with red clouds on its back
        p = new(); p.c = ramp(p.H, [(-1, white), (1, white * 0.96)]); fins(p, white, K, 0.85); p.put(red, patches(p, 31, -0.10) * smooth(-0.75, -0.4, p.H)); p.put(K, patches(p, 47, 0.28, 0.12, 0.03)); p.put(K, smooth(0.35, 0.6, p.noise(0.05, 8)) * smooth(0.21, 0.17, p.S) * 0.9); out.append(p.finish((0.80, 0.74, 0.62), scales=0.22))          # black, red and white
        p = new(); gold = np.array((0.96, 0.72, 0.28)); p.c = ramp(p.H + 0.05 * p.noise(0.05, 9), [(-1, (0.99, 0.92, 0.70)), (0.1, (0.99, 0.82, 0.42)), (1, gold * 0.92)]); fins(p, (0.99, 0.88, 0.58)); out.append(p.finish((0.72, 0.56, 0.30), scales=0.36, net=0.10))          # gold
        p = new(); p.c = ramp(p.H, [(-1, (0.96, 0.60, 0.34)), (-0.55, (0.95, 0.66, 0.44)), (-0.25, (0.84, 0.88, 0.90)), (0.2, (0.52, 0.68, 0.80)), (1, (0.26, 0.42, 0.58))]); fins(p, (0.93, 0.93, 0.92), (0.94, 0.56, 0.30), 0.8); p.put((0.90, 0.92, 0.93), smooth(0.20, 0.13, p.S) * smooth(-0.2, 0.2, p.H) * 0.8); out.append(p.finish((0.84, 0.80, 0.70), scales=0.24, net=0.55))          # a blue net over orange
    if name == "clown":
        for body, rim, bars in (((0.98, 0.46, 0.10), K, W), ((0.12, 0.11, 0.15), (0.06, 0.06, 0.10), W), ((0.95, 0.40, 0.42), (0.55, 0.16, 0.20), (1.0, 0.95, 0.92))):
            p = new(); body = np.array(body); p.c = ramp(p.H + 0.05 * p.noise(0.08, 12), [(-1, np.minimum(body * 1.10 + 0.03, 1)), (0.2, body), (1, body * 0.80)])
            for n in ("up", "under", "tail", "arm", "leg"): on, t, r = p.fins[n]; e = on & (~p.body if n in ("up", "under", "tail") else on); p.put(body * 0.98, e); p.put(rim, e * smooth(0.70, 0.86, r)); p.put(lerp(np.array(bars), body, 0.25), e * smooth(0.94, 1.0, r) * 0.8)
            for s, h, bow in ((0.205, 0.034, -0.045), (0.455, 0.036, 0.0), (0.735, 0.022, 0.0)):
                bulge = -0.055 * np.exp(-(p.H / 0.35) ** 2) if s == 0.455 else 0.0; d = np.abs(p.S - (s + bow * p.H ** 2 + bulge * 0.6)) - h + bulge * 0.35; p.put(rim, smooth(0.016, 0.010, d) * (p.body | p.on("up")) * smooth(1.35, 1.2, np.abs(p.H))); p.put(bars, smooth(0.003, -0.003, d) * p.body)
            out.append(p.finish((0.92, 0.62, 0.30) if body[0] > 0.5 else (0.75, 0.70, 0.62), scales=0.15))
    if name == "puffer":
        for back, side, belly, spot in (((0.62, 0.50, 0.26), (0.90, 0.78, 0.46), (0.99, 0.97, 0.92), (0.36, 0.26, 0.16)), ((0.24, 0.36, 0.48), (0.50, 0.66, 0.76), (0.98, 0.98, 0.97), (0.94, 0.97, 0.98))):
            p = new(); p.c = ramp(p.H + 0.07 * p.noise(0.10, 14), [(-1, belly), (-0.30, belly), (0.0, side), (1, back)]); r = np.random.default_rng(5); spots = np.zeros(p.shape)
            for x, y, q in zip(r.uniform(0.04, 0.80, 90), r.uniform(-0.12, 0.20, 90), r.uniform(0.006, 0.017, 90)): spots = np.maximum(spots, smooth(1.15, 0.85, np.hypot(p.S - x, p.Y - y) / q))
            p.put(spot, spots * smooth(-0.20, 0.15, p.H) * p.body * 0.9); p.put(lerp(np.array(side), 1, 0.35), (p.on("up") | p.on("under") | p.on("tail")) & ~p.body); p.put(lerp(np.array(side), 1, 0.45), p.on("arm")); p.put((0.96, 0.84, 0.76), smooth(0.040, 0.020, np.hypot(p.S, p.Y + 0.004)) * 0.8); p.shine[:] = 0.5; prick = np.abs(p.noise(0.012, 15, 1)); p.c = p.c * (1 - 0.05 * prick[..., None]); out.append(p.finish((0.55, 0.78, 0.72), lip=0.9))
    return out


def ray_coats(w, h, px):
    out = []; X, Z = np.meshgrid((np.arange(w * BIG) + 0.5) / px / BIG, 0.52 - (np.arange(h * BIG) + 0.5) / px / BIG); r = np.random.default_rng(8)
    for back, dots, belly in (((0.10, 0.20, 0.36), (0.88, 0.95, 0.99), (0.96, 0.97, 0.97)), ((0.50, 0.40, 0.32), (0.45, 0.78, 0.92), (0.98, 0.95, 0.91)), ((0.30, 0.34, 0.42), (0.52, 0.58, 0.66), (0.95, 0.96, 0.98))):
        back, dots, belly = map(np.array, (back, dots, belly)); n = noise(X.shape, 0.08 * px * BIG, 17); under = X >= 0.555; c = back * (1 + 0.10 * n)[..., None] * (1.12 - 0.35 * np.exp(-(Z / 0.10) ** 2))[..., None]; spots = np.zeros(X.shape); P = []
        while len(P) < 95:
            x, z = r.uniform(0.02, 0.52), r.uniform(0.015, 0.47)
            if all(math.hypot(x - a, z - b_) > 0.028 for a, b_ in P): P.append((x, z)); q = r.uniform(0.006, 0.0115); d = np.hypot(X - x, Z - z) / q; spots = np.maximum(spots, smooth(1.2, 0.85, d) * (1 - 0.8 * smooth(0.55, 0.35, d) * (r.random() < 0.45)))
        c = c * (1 - spots[..., None] * 0.92) + dots * spots[..., None] * 0.92; lo = belly * (1 + 0.025 * n)[..., None]; x = X - 0.56
        for i in range(5): d = np.hypot((x - (0.115 + i * 0.022)) / 0.0035, (Z - (0.052 - i * 0.003)) / 0.013); lo = lo * (1 - 0.45 * smooth(1.2, 0.7, d))[..., None]          # gills, and a mouth
        lo = lo * (1 - 0.5 * np.exp(-((x - 0.055) / 0.004) ** 2) * smooth(0.036, 0.028, Z))[..., None]; lo = lerp(lo, back * 1.2, (smooth(0.36, 0.52, Z + 0.35 * np.maximum(x - 0.30, 0)) * 0.55)[..., None]); c = np.where(under[..., None], lo, c); low = Z < 0; c = np.where(low[..., None], back * 0.75, c); c = np.where((low & (X > 1.075))[..., None], np.array((0.05, 0.05, 0.07)), c)
        a = np.where(low & (X > 1.075), 0.95, 0.42); im = np.concatenate([np.clip(c, 0, 1), a[..., None]], -1); out.append(np.asarray(Image.fromarray((im * 255 + 0.5).astype(np.uint8), "RGBA").resize((w, h), Image.LANCZOS)))
    return out


if __name__ == "__main__":
    reset("fish", 1); want = [a for a in sys.argv[1:] if a in KINDS or a == "ray"]
    for name, k in KINDS.items():
        k["strip"] = max(k["arm"][3], k.get("leg", (0, 0, 0))[2]) + 0.03; x0, x1 = -0.025, 1.025; px = k["wide"] / (x1 - x0); y1, y0 = k["hi"], k["lo"] - k["strip"]; k["tall"] = int(math.ceil((y1 - y0) * px / 4) * 4); y0 = y1 - k["tall"] / px
        q = fish(name, k); many = {"fusilier": 3, "tang": 3, "butterfly": 3, "koi": 4, "clown": 3, "puffer": 2}[name]; model(name, q, (x0, x1, y0, y1, many))
        if not want or name in want: c = coats(name, lambda: Side(k, q, (x0, x1, y0, y1, many))); assert len(c) == many; Image.fromarray(np.concatenate(c, 0), "RGBA").save(OUT + "/fish_%s.png" % name, optimize=True); print(name, c[0].shape, many, os.path.getsize(OUT + "/fish_%s.png" % name) // 1024, "KB", flush=True)
    w = 640; px = w / 1.12; h = int(math.ceil((0.52 + 0.025) * px / 4) * 4); model("ray", ray(), (0.0, 1.12, 0.52 - h / px, 0.52, 3))
    if not want or "ray" in want: Image.fromarray(np.concatenate(ray_coats(w, h, px), 0), "RGBA").save(OUT + "/fish_ray.png", optimize=True)
    export("fish", list(KINDS) + ["ray"])
