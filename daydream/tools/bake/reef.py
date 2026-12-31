"""The bottom of the sea outside the glass corridor (stop 9): sand and old reef, and what grows on it.
    python tools/bake/reef.py [look <picture>]
Writes places/reef.glb (the ground, and one mesh for each thing that grows, about a metre wide), places/reef_coat.png (what they look like: colour and light
from above), places/reef_light.png (how much light gets to the ground between them) and places/reef.bin (where they all are: JSON).
UV2.x: how much it gives when the water moves."""
import json
from kit import *

X0, X1, Z0, Z1 = 8.1, 115.9, 11.35, 73.9
SUN = (-0.24, -0.90, -0.36)
KINDS = {}; GAP = 1.75 if "look" in sys.argv else 7.0


# ---------------------------------------------------------------- how high the ground is

def smooth(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def high(x, z):
    x, z = np.asarray(x, float), np.asarray(z, float); n = fbm(x + 40, z + 11, 17.0, 4, 4); m = fbm(x, z + 60, 6.0, 7, 4); r = 1 - np.abs(fbm(x + 9, z, 11.0, 9, 3)) * 2.4
    band = smooth(22.5, 27, z) * (1 - smooth(33, 39, z)); far = smooth(45, 60, z); y = -5.5 - 1.7 * smooth(30, 42, z) + n * 0.7 + m * 0.25
    y = y + band * (0.5 + 1.5 * np.clip(r, 0, 1)) + far * (2.2 + 3.4 * np.clip(r * 0.7 + n * 0.8, 0, 1.4)); ends = np.maximum(smooth(98, 112, x), 1 - smooth(9, 17, x)); y = y + ends * (1.6 + n)
    shelf = 1 - smooth(13.1, 13.7, z); y = y * (1 - shelf) + shelf * (-2.72 + m * 0.50 + n * 0.30 - 0.9 * (1 - smooth(11.35, 11.75, z)) - 0.55 * smooth(12.6, 13.4, z)); under = smooth(13.1, 13.7, z) * (1 - smooth(18.6, 19.4, z)); return np.where(under > 0.5, np.minimum(y, -5.0), y)


def rocky(x, z): r = 1 - np.abs(fbm(np.asarray(x, float) + 9, np.asarray(z, float), 11.0, 9, 3)) * 2.4; return np.clip(smooth(0.25, 0.75, r) * smooth(22, 26, z) + (1 - smooth(13.1, 13.9, z)), 0, 1)


# ---------------------------------------------------------------- what it's all made of

def living(name, sort, rough=0.9):
    """Its own colour (`paint`, corner by corner), with little cups, winding valleys or grit laid over it."""
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; b = nt.nodes["Principled BSDF"]; b.inputs["Roughness"].default_value = rough; N = nt.nodes.new; K = nt.links.new
    a = N("ShaderNodeAttribute"); a.attribute_name = "paint"; geo = N("ShaderNodeNewGeometry")
    def calc(op, x, y=None):
        n = N("ShaderNodeMath"); n.operation = op; [K(v, n.inputs[i]) if hasattr(v, "links") else setattr(n.inputs[i], "default_value", v) for i, v in enumerate((x, y)) if v is not None]; return n.outputs[0]
    def noise(scale, detail=4.0): n = N("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = scale; n.inputs["Detail"].default_value = detail; K(geo.outputs["Position"], n.inputs["Vector"]); return n.outputs[0]
    def within(x, lo, hi, a_, b_): r = N("ShaderNodeMapRange"); K(x, r.inputs["Value"]); [setattr(r.inputs[k], "default_value", v) for k, v in (("From Min", lo), ("From Max", hi), ("To Min", a_), ("To Max", b_))]; return r.outputs[0]
    if sort == "cups": v = N("ShaderNodeTexVoronoi"); v.inputs["Scale"].default_value = 34.0; K(geo.outputs["Position"], v.inputs["Vector"]); h = within(v.outputs["Distance"], 0.10, 0.62, 1.0, 0.0); f = within(h, 0.0, 1.0, 0.70, 1.16); deep = 0.012
    elif sort == "maze": w = calc("SINE", calc("MULTIPLY", noise(11.0, 0.6), 27.0)); h = within(w, -0.75, 0.55, 0.0, 1.0); f = within(h, 0.0, 1.0, 0.46, 1.14); deep = 0.030
    elif sort == "grit": h = noise(13.0, 9.0); f = within(h, 0.32, 0.68, 0.62, 1.22); deep = 0.050
    else: h = noise(9.0, 3.0); f = within(h, 0.35, 0.65, 0.88, 1.08); deep = 0.004
    big = within(noise(2.6, 3.0), 0.35, 0.65, 0.84, 1.12); mul = N("ShaderNodeVectorMath"); mul.operation = "SCALE"; K(a.outputs["Color"], mul.inputs[0]); K(calc("MULTIPLY", f, big), mul.inputs["Scale"]); K(mul.outputs[0], b.inputs["Base Color"])
    bump = N("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.8; bump.inputs["Distance"].default_value = deep; K(h, bump.inputs["Height"]); K(bump.outputs[0], b.inputs["Normal"]); return m


class Made:
    """Corners, their colours and how much they give, faces."""
    def __init__(self, seed): self.v, self.c, self.w, self.f = [], [], [], []; self.r = np.random.default_rng(seed)

    def grid(self, P, C, W=0.0, ring=False):
        P = np.asarray(P, float); n, m = P.shape[:2]; at = len(self.v); self.v += [tuple(p) for p in P.reshape(-1, 3)]; C = np.asarray(C, float); C = np.broadcast_to(C if C.ndim == 3 else C.reshape((-1, 1, 3)) if C.ndim == 2 else C.reshape(1, 1, 3), (n, m, 3)); self.c += [tuple(c) for c in C.reshape(-1, 3)]
        W = np.asarray(W, float); self.w += list(np.broadcast_to(W.reshape(-1, 1) if W.ndim == 1 else W, (n, m)).ravel()); self.f += [(at + i * m + j, at + i * m + (j + 1) % m, at + (i + 1) * m + (j + 1) % m, at + (i + 1) * m + j) for i in range(n - 1) for j in range(m if ring else m - 1)]; return at

    def tube(self, pts, r, c, w=0.0, k=6, tip=0.5):
        """Along `pts`, as thick as `r`, closed with a point."""
        pts = np.asarray(pts, float); n = len(pts); r = np.broadcast_to(r, n); d = np.gradient(pts, axis=0); d /= np.linalg.norm(d, axis=1)[:, None] + 1e-9; u = np.cross(d, (0.31, 0.12, 0.94)); u /= np.linalg.norm(u, axis=1)[:, None] + 1e-9; v = np.cross(d, u); a = np.linspace(0, math.tau, k, endpoint=False)
        at = self.grid(pts[:, None] + (u[:, None] * np.cos(a)[None, :, None] + v[:, None] * np.sin(a)[None, :, None]) * r[:, None, None], c, w, True); c = np.asarray(c, float); W = np.broadcast_to(np.asarray(w, float), n) if np.ndim(w) < 2 else w
        e = len(self.v); self.v.append(tuple(pts[-1] + d[-1] * r[-1] * tip)); self.c.append(tuple(c[-1] if c.ndim == 2 else c)); self.w.append(float(W[-1])); self.f += [(at + (n - 1) * k + j, at + (n - 1) * k + (j + 1) % k, e) for j in range(k)]

    def strip(self, pts, wide, across, c, w): pts = np.asarray(pts, float); wide = np.broadcast_to(wide, len(pts)); across = np.asarray(across, float); across = np.broadcast_to(across, pts.shape); self.grid(np.stack([pts - across * wide[:, None], pts + across * wide[:, None]], 1), c, w)

    def done(self, name, sort, density=1.0, up=False):
        k = len(KINDS); at = np.array((k * GAP, 0, 0)); me = bpy.data.meshes.new(name); me.from_pydata([g(*(np.array(p) + at)) for p in self.v], [], self.f); me.update()
        if up and np.mean([p.normal.z * p.area for p in me.polygons]) < 0: me.flip_normals()
        if not up: bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
        for p in me.polygons: p.use_smooth = True
        C = np.concatenate([np.array([srgb(np.clip(c, 0, 1))[:3] for c in self.c]), np.ones((len(self.c), 1))], 1); a = me.attributes.new("paint", "FLOAT_COLOR", "POINT"); a.data.foreach_set("color", C.astype(np.float32).ravel()); a = me.attributes.new("gives", "FLOAT", "POINT"); a.data.foreach_set("value", np.array(self.w, np.float32)); a = me.attributes.new("kind", "INT", "FACE"); a.data.foreach_set("value", [k] * len(me.polygons))
        KINDS[name] = dict(k=k, tris=sum(len(p.vertices) - 2 for p in me.polygons)); _obj_(name, me, living(name, sort), density)


def _obj_(name, me, m, density): from kit import _obj; return _obj(name, me, m, "reef", density)
def lerp(a, b, t): a, b = np.asarray(a, float), np.asarray(b, float); return a + (b - a) * np.asarray(t)[..., None]


# ---------------------------------------------------------------- what grows there. Mostly pale: each one's own colour is laid on in the game

def boulder(name, seed, wide, up):
    q = Made(seed); a = np.linspace(0, math.tau, 18, endpoint=False); rows, cols = [], []; X = lambda p, s, k: float(fbm(np.array([p[0] + p[1] * 0.7]), np.array([p[2] - p[1] * 0.6]), s, k, 3)[0])
    for i, h in enumerate(np.linspace(-0.15, 1, 9)):
        R = (1 - max(h, 0) ** 2.6) ** 0.5 if h < 1 else 0.0004; row, c = [], []
        for t in a: p = np.array((math.cos(t) * R, h * up, math.sin(t) * R)); k = 1 + 0.42 * X(p, 0.75, seed) + 0.16 * X(p, 0.27, seed + 1); p = p * np.array((k * wide, 1 + 0.25 * (k - 1), k)); row.append(p); f = X(p * 1.0, 0.42, seed + 2); c.append(lerp((0.56, 0.53, 0.48), (0.78, 0.56, 0.62) if f > 0 else (0.52, 0.60, 0.44), min(abs(f) * 2.4, 1.0)))
        rows.append(row); cols.append(c)
    q.grid(rows, cols, 0.0, True); q.done(name, "grit", 0.9)


def brain():
    q = Made(3); a = np.linspace(0, math.tau, 16, endpoint=False); rows = []
    for h in (-0.10, 0.12, 0.36, 0.60, 0.80, 0.93, 1.0): R = max(1 - max(h, 0) ** 2.2, 0) ** 0.5 * 0.5 + 0.0004; rows.append([(math.cos(t) * R * (1.08 + 0.05 * math.sin(t * 3 + 1)), h * 0.44 + 0.02 * math.sin(t * 2), math.sin(t) * R * (0.98 + 0.05 * math.sin(t * 2))) for t in a])
    q.grid(rows, (0.86, 0.84, 0.74), 0.0, True); q.done("brain", "maze", 1.25)


def staghorn():
    q = Made(5); r = q.r
    def grow(p, d, l, w, n):
        d = d / np.linalg.norm(d); mid = p + d * l * 0.5 + r.normal(0, 0.012, 3); e = p + (d + np.array((0, 0.18, 0))) * l; P = [p, mid, e] if n == 2 else [p, e]; q.tube(P, np.linspace(w, w * 0.56, len(P)), [lerp((0.66, 0.60, 0.50), (0.99, 0.99, 0.97), min((x[1] / 0.75) ** 1.4 if x[1] > 0 else 0, 1)) for x in P], 0.0, 4, 1.4)
        if n:
            for k in range(2 if r.random() < 0.75 else 3): t = 0.45 + 0.5 * r.random(); s = r.normal(0, 1, 3); s -= d * s.dot(d); s /= np.linalg.norm(s) + 1e-9; grow(p + (e - p) * t, d * 0.72 + s * 0.75 + np.array((0, 0.28, 0)), l * r.uniform(0.55, 0.8), w * 0.72, n - 1)
    for k in range(7): a = k / 7 * math.tau + r.normal(0, 0.25); o = r.uniform(0.35, 0.95); grow(np.array((math.cos(a) * 0.07, -0.05, math.sin(a) * 0.07)), np.array((math.cos(a) * o, 1.0, math.sin(a) * o)), r.uniform(0.28, 0.42), 0.038, 2)
    q.done("staghorn", "cups", 0.8)


def fingers():
    q = Made(7); r = q.r; pts = [(math.cos(k * 2.4) * 0.40 * math.sqrt(k / 22), math.sin(k * 2.4) * 0.40 * math.sqrt(k / 22)) for k in range(22)]
    for x, z in pts: o = math.hypot(x, z); h = (0.46 - o * 0.55) * r.uniform(0.75, 1.25); w = r.uniform(0.045, 0.065); b = np.array((x, -0.04, z)); e = np.array((x * 1.35 + r.normal(0, 0.03), h, z * 1.35 + r.normal(0, 0.03))); q.tube([b, b + (e - b) * 0.72, e], [w * 0.8, w * 1.1, w * 0.72], [(0.50, 0.47, 0.42), (0.86, 0.84, 0.78), (1.0, 1.0, 0.98)], 0.0, 6, 0.45)
    q.done("fingers", "cups", 0.85)


def table():
    q = Made(9); r = q.r; k = 18; a = np.linspace(0, math.tau, k, endpoint=False)
    for y0, R, dx, dz in ((0.42, 0.62, 0.0, 0.0), (0.24, 0.40, 0.30, 0.22)):
        edge = 1 + 0.10 * np.sin(a * 3 + dx * 9) + 0.07 * np.sin(a * 7 + 1) + r.normal(0, 0.03, k); rows, cols = [], []
        for f, y, c in ((0.10, -0.42 * y0 / 0.42 + 0.0, 0.50), (0.12, -0.12, 0.52), (0.97, -0.012, 0.72), (1.0, 0.012, 0.98), (0.74, 0.020, 0.86), (0.40, 0.012, 0.80), (0.0004, 0.020, 0.78)): rows.append(np.stack([dx + np.cos(a) * R * f * (edge if f > 0.3 else 1), y0 + y + 0.03 * f * np.sin(a * 2 + 0.6) + r.normal(0, 0.006 if f > 0.3 else 0, k), dz + np.sin(a) * R * f * (edge if f > 0.3 else 1)], -1)); cols.append((c, c * 0.97, c * 0.90))
        q.grid(rows, cols, 0.0, True)
    q.done("table", "cups", 0.9)


def tubes():
    q = Made(11); r = q.r; k = 8; a = np.linspace(0, math.tau, k, endpoint=False)
    for i in range(7):
        t = i * 2.4; o = 0.16 * math.sqrt(i); h = r.uniform(0.42, 0.95) * (1.1 - o); w = r.uniform(0.055, 0.085); lean = np.array((math.cos(t) * 0.22, 1, math.sin(t) * 0.22)); b = np.array((math.cos(t) * o, -0.04, math.sin(t) * o)); rows, cols, give = [], [], []
        for y, f, c in ((0, 0.75, 0.52), (0.55, 1.04, 0.80), (0.985, 1.16, 0.97), (1.0, 0.98, 1.0), (0.94, 0.80, 0.42), (0.72, 0.62, 0.12)): p = b + lean * h * y; rows.append([p + np.array((math.cos(u), 0, math.sin(u))) * w * f * (1 + 0.06 * math.sin(u * 4 + i)) for u in a]); cols.append((c, c * 0.95, c * 0.86)); give.append(0.03 * y * y)
        q.grid(rows, cols, give, True)
    q.done("tubes", "cups", 0.8)


def fan():
    q = Made(13); r = q.r; put = lambda x, y: np.array((x, y, 0.16 * x * x - 0.05 * x))
    def grow(x, y, a, l, w, n):
        X, Y = x + math.sin(a) * l, y + math.cos(a) * l; P = [put(x, y), put(X, Y)]; d = np.array((math.cos(a), -math.sin(a), 0)); q.strip(P, [w, w * 0.78], d, lerp((0.62, 0.60, 0.60), (0.98, 0.96, 0.96), [min(p[1], 1) for p in P]), [0.10 * p[1] ** 1.5 for p in P])
        if n == 0 or l < 0.03: return
        for s in ((-1, 1) if r.random() < 0.92 else (-1, 0, 1)): b = a + s * r.uniform(0.26, 0.50); b = np.clip(b, -1.35, 1.35); grow(X, Y, b, l * r.uniform(0.76, 0.93), max(w * 0.74, 0.0060), n - 1)
    grow(0, -0.05, 0.0, 0.17, 0.024, 7); q.done("fan", "plain", 0.75, True)


def plates():
    q = Made(17); r = q.r
    for i in range(6):
        t0 = i * 1.35; R = 0.30 + 0.055 * i; y = 0.42 - 0.055 * i; T = np.linspace(0, 3.6, 13); rows, cols = [], []
        for f, c in ((0.08, 0.55), (0.45, 0.74), (0.80, 0.86), (1.0, 1.0)): rows.append([(math.cos(t0 + t) * R * f * (1 + 0.07 * math.sin(t * 5 + i)), y - 0.30 * (1 - f) ** 1.3 + 0.10 * f * f + 0.028 * f * math.sin(t * 6 + i * 2), math.sin(t0 + t) * R * f * (1 + 0.07 * math.sin(t * 5 + i))) for t in T]); cols.append((c, c * 0.96, c * 0.92))
        q.grid(rows, cols, 0.0)
    q.done("plates", "cups", 0.9, True)


def anemone():
    q = Made(19); r = q.r; k = 12; a = np.linspace(0, math.tau, k, endpoint=False); q.grid([[(math.cos(t) * R, y, math.sin(t) * R) for t in a] for R, y in ((0.20, -0.08), (0.24, 0.05), (0.27, 0.14), (0.20, 0.19), (0.0004, 0.17))], [(0.62, 0.42, 0.44), (0.72, 0.48, 0.48), (0.78, 0.60, 0.52), (0.66, 0.56, 0.44), (0.60, 0.50, 0.40)], 0.0, True)
    for i in range(38):
        t = i * 2.39996; o = 0.255 * math.sqrt((i + 0.5) / 38); b = np.array((math.cos(t) * o, 0.155, math.sin(t) * o)); out = np.array((math.cos(t), 0, math.sin(t))) * (0.25 + o * 3.0); l = r.uniform(0.22, 0.33); s = r.normal(0, 0.10, 3); P = [b + (out * u ** 1.1 * 0.55 + np.array((0, 1.0, 0)) * (u - 0.22 * u * u * (1 + o * 5)) + s * u) * l for u in (0, 0.5, 1.0)]
        q.tube(P, [0.0180, 0.0155, 0.0195], [(0.56, 0.49, 0.35), (0.86, 0.80, 0.62), (0.98, 0.62, 0.80)], [0, 0.05, 0.13], 4, 0.9)
    q.done("anemone", "plain", 1.35)


def kelp():                                # nine metres of it
    q = Made(23); r = q.r; H = 9.0; Y = np.linspace(-0.2, H, 14); at = lambda y: np.array((0.16 * math.sin(y * 0.9), y, 0.16 * math.cos(y * 0.7) - 0.16)); give = lambda y: 0.10 * max(y / H, 0) ** 1.5 * H * 0.9; P = [at(y) for y in Y]
    for d in ((1, 0, 0), (0, 0, 1)): q.strip(P, 0.035, d, (0.44, 0.40, 0.18), [give(y) for y in Y])
    for i in range(46):
        y = 0.5 + (H - 0.5) * (i / 45) ** 0.9; t = i * 2.4; d = np.array((math.cos(t), 0, math.sin(t))); l = r.uniform(1.0, 1.6) * (1 - 0.25 * y / H); b = at(y); side = np.array((-math.sin(t), 0.25, math.cos(t))); pts = [b + d * l * u * 0.82 + np.array((0, l * (0.55 * u - 0.75 * u * u), 0)) for u in (0, 0.22, 0.6, 1.0)]
        q.strip(pts, [0.02, 0.135, 0.120, 0.014], side, lerp((0.46, 0.44, 0.18), (0.72, 0.68, 0.30), [0, 0.4, 0.8, 1.0]), [give(y) + u * 0.10 for u in (0, 0.22, 0.6, 1.0)])
    q.done("kelp", "plain", 0.24, True)


def grass():
    q = Made(29); r = q.r
    for i in range(20): t = r.uniform(0, math.tau); o = 0.26 * math.sqrt(r.random()); b = np.array((math.cos(t) * o, -0.05, math.sin(t) * o)); h = r.uniform(0.55, 1.05); lean = r.normal(0, 0.16, 2); u = np.array((0, 0.34, 0.68, 1.0)); s = r.uniform(0, math.pi); q.strip([b + np.array((lean[0] * v * v, h * v, lean[1] * v * v)) for v in u], [0.013, 0.016, 0.013, 0.003], (math.cos(s), 0, math.sin(s)), lerp((0.30, 0.42, 0.20), (0.62, 0.76, 0.40), u), 0.16 * h * u ** 1.6)
    q.done("grass", "plain", 0.6, True)


# ---------------------------------------------------------------- and where

TINT = {"boulder": [(1, 1, 1), (0.92, 1.0, 0.98), (1.05, 0.96, 0.92)], "rubble": [(1, 1, 1), (1.05, 0.98, 0.94)], "brain": [(0.98, 0.92, 0.62), (0.72, 0.92, 0.70), (1.0, 0.78, 0.66)], "staghorn": [(1.0, 0.90, 0.62), (0.76, 0.82, 1.08), (1.02, 0.80, 0.84), (0.96, 1.0, 0.92)],
    "fingers": [(1.05, 0.72, 0.62), (0.92, 0.80, 1.05), (1.0, 0.95, 0.60)], "table": [(0.92, 0.84, 0.66), (0.74, 0.88, 0.84), (0.86, 0.76, 0.92)], "tubes": [(1.10, 0.84, 0.36), (0.94, 0.62, 0.95), (1.05, 0.60, 0.46)], "fan": [(0.98, 0.46, 0.62), (0.88, 0.52, 0.98), (1.05, 0.76, 0.38)], "plates": [(0.98, 0.70, 0.60), (0.70, 0.90, 0.72), (0.86, 0.72, 0.98)],
    "anemone": [(1.02, 0.98, 0.90), (0.88, 1.04, 0.86), (1.05, 0.88, 0.98)], "kelp": [(1, 1, 1), (0.88, 1.0, 0.82)], "grass": [(1, 1, 1), (0.86, 1.02, 0.94), (1.06, 1.0, 0.74)]}


def places():
    r = np.random.default_rng(77); out = {k: [] for k in KINDS}; taken = []; H = lambda x, z: float(high(x, z))
    def put(k, x, z, s, sy=1.0, y=None, turn=None):
        t = TINT[k][r.integers(len(TINT[k]))]; j = r.uniform(0.90, 1.08); out[k].append([round(float(v), 3) for v in (x, H(x, z) - (0.16 if k in ("boulder", "rubble") else 0.05) * s if y is None else y, z, r.uniform(0, math.tau) if turn is None else turn, s, s * sy, t[0] * j, t[1] * j, t[2] * j)])
    def free(x, z, d):
        if any((x - a) ** 2 + (z - b) ** 2 < (d + c) ** 2 for a, b, c in taken): return False
        taken.append((x, z, d)); return True
    # stacks of old reef right by the glass, with something living on top of each
    for i, x in enumerate((27.0, 35.6, 43.9, 53.2, 61.3, 70.6, 79.2)):
        z = 21.35 + 0.4 * math.sin(i * 2.1); s = 1.12 + 0.14 * math.sin(i * 1.7); base = H(x, z) - 0.3; top = (-2.75, -2.45, -2.95, -2.35, -2.8, -2.5, -2.9)[i]; sy = (top - base) / (0.98 * s); put("boulder", x, z, s, sy, base); taken.append((x, z, s)); put("rubble", x + 1.2, z + 0.5, 0.75); put("rubble", x - 1.1, z + 0.2, 0.6)
        put("anemone" if i % 2 == 0 else "brain", x + 0.1, z - 0.15, (0.95, 0.8)[i % 2], 1.0, top - 0.07); put(("staghorn", "tubes", "fan", "plates", "fingers", "table", "staghorn")[i], x + 0.55 * (-1) ** i, z + 0.5, 0.75, 1.0, top - 0.28); put("fan" if i % 3 else "tubes", x - 1.45, z + 0.3, 1.5, 1.0, None, 0.3 * (-1) ** i)
        if i % 2: put("anemone", x - 0.55 * (-1) ** i, z - 0.05, 0.7, 1.0, top - 0.14)
    # the ledge on the near side, two metres off
    for i, x in enumerate(np.arange(21.5, 84.0, 1.25)):
        x += r.uniform(-0.4, 0.4); z = r.uniform(11.95, 12.75); k = ("brain", "staghorn", "grass", "fan", "fingers", "rubble", "plates", "tubes", "grass", "table", "anemone")[r.integers(11)]; s = {"grass": 1.2, "fan": 1.35, "tubes": 1.15, "rubble": 0.6, "table": 0.75}.get(k, 0.9) * r.uniform(0.75, 1.1)
        z = min(z, 13.30 - 0.55 * s)
        if z > 11.7: put(k, x, z, s, 1.0, None, r.normal(0, 0.4) if k == "fan" else None)
    # the reef proper: thick where it's rock, and bare sand between
    for n, z0, z1, lo, hi, want in ((3000, 22.5, 39.0, 0.8, 1.9, 104), (1500, 40.0, 66.0, 2.0, 4.2, 40)):
        got = 0
        for _ in range(n):
            x, z = r.uniform(14, 108), r.uniform(z0, z1); f = float(rocky(x, z)) if z < 41 else 0.7
            if r.random() > f * f + 0.02: continue
            s = lo + (hi - lo) * r.random() ** 1.8; k = r.choice(["boulder", "brain", "staghorn", "fingers", "table", "tubes", "fan", "plates", "rubble"], p=[0.13, 0.12, 0.17, 0.12, 0.13, 0.08, 0.10, 0.10, 0.05])
            if not free(x, z, 0.48 * s): continue
            put(k, x, z, s * (0.8 if k == "boulder" else 1.0), 1.0, None, r.normal(0, 0.5) if k == "fan" else None); got += 1
            if got >= want: break
    for _ in range(900):                   # grass, in the sand
        x, z = r.uniform(16, 104), r.uniform(20.5, 40)
        if fbm(np.array([x]), np.array([z]), 7.0, 21, 2)[0] < 0.12 or float(rocky(x, z)) > 0.3 or not free(x, z, 0.30): continue
        put("grass", x, z, r.uniform(1.0, 1.7), r.uniform(0.8, 1.2))
        if len(out["grass"]) > 80: break
    for x, z, n in ((22.5, 31, 5), (45, 41, 5), (63.5, 38, 4), (88, 33, 5), (99, 24, 5), (30, 47, 4), (76, 48, 4)):          # kelp stands together
        for _ in range(n): put("kelp", x + r.normal(0, 2.2), max(z + r.normal(0, 1.8), 21.5), r.uniform(0.72, 1.12))
    return out


if __name__ == "__main__":
    reset("reef", 64); boulder("boulder", 31, 1.0, 1.0); boulder("rubble", 37, 1.35, 0.62); brain(); staghorn(); fingers(); table(); tubes(); fan(); plates(); anemone(); kelp(); grass(); print({k: v["tris"] for k, v in KINDS.items()})
    sky((0.86, 0.97, 1.0), (0.50, 0.66, 0.74), (0.20, 0.27, 0.32), 1.05); sun(SUN, 2.1, (1.0, 0.98, 0.92), 16.0); floor = mesh("under", [(-9, -0.16, -9), (99, -0.16, -9), (99, -0.16, 9), (-9, -0.16, 9)], [(0, 1, 2, 3)], mat("under", (0.62, 0.60, 0.54)), "under"); names = list(KINDS)
    if "look" in sys.argv: p = sys.argv[-1]; [look(p.replace(".", "%d." % i), (c, 1.3, 3.0), (c, 0.35, 0), 62, (1500, 620), 1.0, 20) for i, c in enumerate((2.6, 8.9, 16.5))]; sys.exit()
    a = join("reef"); unwrap(a, 0.003); bake(a, 2048, OUT + "/reef_coat.png", samples=32); me = a.data; me.calc_loop_triangles(); V = np.array([v.co for v in me.vertices]); G = np.array([d.value for d in me.attributes["gives"].data]); K = np.array([d.value for d in me.attributes["kind"].data]); uv = me.uv_layers[0].data; parts = {}
    for n in names:                        # one picture, but each its own mesh again
        k = KINDS[n]["k"]; F = [p for p in me.polygons if K[p.index] == k]; ids = sorted({v for p in F for v in p.vertices}); to = {v: i for i, v in enumerate(ids)}; m = bpy.data.meshes.new(n); m.from_pydata([tuple(V[v] - (k * GAP, 0, 0)) for v in ids], [], [tuple(to[v] for v in p.vertices) for p in F]); m.update()
        for l in ("UVMap", "gives"): m.uv_layers.new(name=l)
        li = [i for p in F for i in p.loop_indices]; m.uv_layers[0].data.foreach_set("uv", np.array([uv[i].uv[:] for i in li], np.float32).ravel()); m.uv_layers[1].data.foreach_set("uv", np.array([(G[me.loops[i].vertex_index], 0.0) for i in li], np.float32).ravel())
        for p in m.polygons: p.use_smooth = True
        o = bpy.data.objects.new(n, m); bpy.context.collection.objects.link(o); o["group"] = "things"; o.hide_render = True; m.materials.append(mat("pale", (0.72, 0.72, 0.68))); parts[n] = m
    bpy.data.objects.remove(a); bpy.data.objects.remove(floor); where = places(); print({k: len(v) for k, v in where.items()}, sum(len(v) * KINDS[k]["tris"] for k, v in where.items()), "triangles")
    for k, l in where.items():             # stood where they'll be, for their shade
        for q in l: o = bpy.data.objects.new("s", parts[k]); bpy.context.collection.objects.link(o); o.location = g(*q[:3]); o.rotation_euler = (0, 0, q[3]); o.scale = (q[4], q[4], q[5])
    f = terrain(high, X0, Z0, X1, Z1, 1.1, mat("sand", (0.80, 0.80, 0.80)), "ground"); f.name = "ground"; f.data.name = "ground"; f["density"] = 1.0; print(len(f.data.polygons) * 2, "triangles of ground"); unwrap(f, planar=(X0, Z0, X1, Z1)); bake(f, 1024, OUT + "/reef_light.png", samples=48)
    Image_ = __import__("PIL.Image", fromlist=["Image"]); p = OUT + "/reef_light.png"; Image_.open(p).convert("L").save(p, optimize=True); json.dump({k: v for k, v in where.items()}, open(OUT + "/reef.bin", "w"), separators=(",", ":")); f["group"] = "things"
    for o in list(bpy.data.objects):
        if o.name.startswith("s") and o.data and o.data.name in names and o.name not in names: bpy.data.objects.remove(o)
    export("reef", ["things"])
