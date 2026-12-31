"""The marble head in the drowned baths (stop 13): carved here from nothing, as a solid (how far is it from here to the stone?), then given its
curls, its cracks and its stains.   python tools/bake/colossus.py <work folder> sculpt [step]  |  look <pic.png>  |  make
One unit is from the chin to the crown; x to its left (your right), y up, z the way it faces."""
import os, sys, time
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, "..", "..", "places")
V = lambda *a: np.array(a, np.float32)


def ell(p, c, r): q = p - V(*c); r = V(*r); a = np.linalg.norm(q / r, axis=-1); b = np.linalg.norm(q / (r * r), axis=-1); return a * (a - 1.0) / np.maximum(b, 1e-6)
def ball(p, c, r): return np.linalg.norm(p - V(*c), axis=-1) - r
def limb(p, a, b, ra, rb=None):
    """A round stick from a to b, thicker at one end."""
    a, b = V(*a), V(*b); rb = ra if rb is None else rb; d = b - a; h = np.clip(((p - a) @ d) / (d @ d), 0, 1); return np.linalg.norm(p - a - h[..., None] * d, axis=-1) - (ra + (rb - ra) * h)
def path(p, pts, rs):
    d = None
    for i in range(len(pts) - 1): e = limb(p, pts[i], pts[i + 1], rs[i], rs[i + 1]); d = e if d is None else np.minimum(d, e)
    return d
def join(a, b, k): h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1); return b * (1 - h) + a * h - k * h * (1 - h)          # (run together over k)
def cut(a, b, k): return -join(-a, b, k)                    # b taken out of a


GAPE = 0.135                                               # how far the jaw has dropped
EYE = (0.1165, 0.508, 0.2440); EYE_R = 0.0700


def stone(p):
    """The head without its hair: how far from here to it. Both halves alike (x is folded), but for a little."""
    q = p.copy(); q[..., 0] = np.sqrt(q[..., 0] ** 2 + 1e-7); x, y, z = q[..., 0], q[..., 1], q[..., 2]
    low = lambda *c: (c[0], c[1] - GAPE, c[2] - 0.022)          # (what goes down with the jaw)
    d = ell(q, (0, 0.645, -0.035), (0.300, 0.350, 0.375)); d = join(d, ell(q, (0, 0.66, 0.115), (0.236, 0.200, 0.232)), 0.06)          # skull, forehead
    d = join(d, ell(q, (0, 0.42, 0.13), (0.225, 0.24, 0.225)), 0.05); d = join(d, ell(q, (0.150, 0.405, 0.232), (0.080, 0.058, 0.074)), 0.055)          # the middle of the face, cheekbones
    jaw = limb(q, (0.205, 0.330, 0.03), low(0.172, 0.225, 0.060), 0.060, 0.056); jaw = join(jaw, limb(q, low(0.172, 0.225, 0.060), low(0.045, 0.078, 0.250), 0.056, 0.052), 0.05); jaw = join(jaw, ell(q, low(0, 0.075, 0.268), (0.072, 0.056, 0.058)), 0.045)
    d = join(d, jaw, 0.075); d = join(d, ell(q, (0, 0.13, 0.03), (0.165, 0.17, 0.165)), 0.05)          # and the flesh under it
    d = join(d, ell(q, (0.118, 0.300, 0.185), (0.108, 0.150, 0.112)), 0.05); d = join(d, ell(q, low(0.112, 0.235, 0.185), (0.098, 0.130, 0.098)), 0.05)          # full cheeks, pulled down with it
    # brow: one line, from the nose out over the eye, sharp underneath
    d = join(d, path(q, [(0.030, 0.572, 0.340), (0.085, 0.597, 0.333), (0.150, 0.601, 0.296), (0.208, 0.572, 0.226)], [0.026, 0.027, 0.026, 0.024]), 0.030)
    d = cut(d, ell(q, (0.113, 0.518, 0.362), (0.081, 0.050, 0.086)), 0.028); d = cut(d, ell(q, (0.046, 0.515, 0.352), (0.020, 0.036, 0.034)), 0.024)          # the sockets, deepest by the nose
    # lids: skins of stone over the eye, with an opening
    e = V(*EYE); r = np.linalg.norm(q - e, axis=-1); t = (x - e[0]) / 0.0690; up = 0.0255 * np.clip(1 - np.abs(t) ** 2.3, 0, 1) - 0.004 * t; down = -0.0215 * np.clip(1 - np.abs(t) ** 2.0, 0, 1) - 0.004 * t; v = y - e[1]
    shell = np.abs(r - (EYE_R + 0.0065)) - 0.0065; upper = np.maximum(shell, np.maximum(up - v, 0) * 0.8 + (up - v)); upper = np.maximum(np.maximum(shell, up - v), -(z - e[2]) - 0.02); lower = np.maximum(np.maximum(shell, v - down), -(z - e[2]) - 0.02)
    d = join(d, upper, 0.014); d = join(d, lower, 0.016)
    w = np.clip(1 - np.abs(t * 0.92) ** 4, 0, 1); fold = np.abs(v - (0.0400 * np.clip(1 - np.abs(t) ** 2.4, 0, 1) - 0.003)) + np.abs(r - EYE_R - 0.013) * 0.6 - 0.0075 * w; fold = np.where(z > e[2], fold, 1.0); d = cut(d, fold, 0.008)          # the crease over the upper one
    # nose: straight down from the forehead
    n = path(q, [(0, 0.590, 0.338), (0, 0.500, 0.372), (0, 0.420, 0.404)], [0.030, 0.027, 0.032]); n = join(n, ell(q, (0, 0.390, 0.408), (0.036, 0.032, 0.037)), 0.022); n = join(n, ell(q, (0.040, 0.379, 0.374), (0.025, 0.026, 0.035)), 0.016)
    n = join(n, limb(q, (0, 0.366, 0.406), (0, 0.349, 0.364), 0.013, 0.016), 0.012); d = join(d, n, 0.026); d = cut(d, ell(q, (0.0205, 0.355, 0.384), (0.0120, 0.020, 0.020)), 0.008)
    d = cut(d, path(q, [(0.070, 0.380, 0.372), (0.098, 0.325, 0.348), (0.122, 0.262, 0.315)], [0.003, 0.004, 0.001]), 0.026)          # from the nose down past the mouth
    # the mouth: a bow above, a full lip below, and the dark between them
    d = join(d, ell(q, (0, 0.290, 0.288), (0.108, 0.066, 0.078)), 0.035); d = join(d, ell(q, low(0, 0.180, 0.268), (0.112, 0.070, 0.078)), 0.035)
    d = cut(d, limb(q, (0, 0.335, 0.382), (0, 0.290, 0.392), 0.008, 0.010), 0.018)
    d = join(d, ell(q, (0.092, 0.165, 0.238), (0.062, 0.115, 0.070)), 0.05); top = path(q, [(0, 0.262, 0.366), (0.028, 0.271, 0.367), (0.070, 0.250, 0.342), (0.110, 0.196, 0.303), (0.124, 0.138, 0.284)], [0.0150, 0.0175, 0.0145, 0.0095, 0.0060]); d = join(d, top, 0.016)
    bot = path(q, [low(0, 0.207, 0.352), low(0.040, 0.208, 0.346), low(0.084, 0.226, 0.316), (0.122, 0.128, 0.284)], [0.0225, 0.0225, 0.0170, 0.0070]); d = join(d, bot, 0.018)
    d = cut(d, ell(q, low(0, 0.158, 0.336), (0.062, 0.018, 0.030)), 0.024)          # under the lower lip
    hole = (((x / 0.104) ** 2.8 + (np.abs(y - 0.172 + 2.6 * np.minimum(x, 0.11) ** 2) / 0.083) ** 2.8) ** (1 / 2.8) - 1.0) * 0.085; hole = np.maximum(hole, -(z - 0.02)); d = cut(d, hole, 0.012)          # (corners pulled down, as on a mask)
    # ears, half under the hair
    c = V(0.296, 0.470, -0.030); u = q - c; u = np.stack([u[..., 0] * 0.94 + u[..., 2] * 0.34, u[..., 1], u[..., 2] * 0.94 - u[..., 0] * 0.34], -1)          # (standing out a little)
    leaf = ell(u, (0.004, 0, 0), (0.017, 0.094, 0.056)); rim = np.sqrt(((np.sqrt((u[..., 1] / 0.088) ** 2 + ((u[..., 2] + 0.10 * np.maximum(-u[..., 1], 0)) / 0.051) ** 2) - 1.0) * 0.066) ** 2 + (u[..., 0] - 0.014) ** 2) - 0.0105; ear = join(leaf, rim, 0.008)
    fold_ = path(u, [(0.016, 0.052, 0.012), (0.018, 0.022, -0.020), (0.018, -0.022, -0.022), (0.016, -0.050, -0.002)], [0.006, 0.009, 0.009, 0.007]); ear = join(ear, fold_, 0.008); ear = cut(ear, ell(u, (0.024, -0.010, 0.014), (0.022, 0.034, 0.020)), 0.010); ear = join(ear, ell(u, (0.012, -0.094, 0.010), (0.013, 0.024, 0.020)), 0.014); d = join(d, ear, 0.014)
    # the neck, with the two cords in it, broken off lower down
    neck = limb(p, (0.0, 0.18, -0.085), (0.012, -0.52, -0.150), 0.182, 0.205); d = join(d, neck, 0.07); d = join(d, limb(q, (0.215, 0.26, -0.09), (0.050, -0.46, 0.055), 0.036, 0.030), 0.055); d = join(d, ell(p, (0, -0.10, 0.048), (0.040, 0.055, 0.036)), 0.05)
    return d


def cap(p):
    """What the curls sit on: thicker than the skull, with an edge."""
    q = p.copy(); q[..., 0] = np.abs(q[..., 0]); d = ell(q, (0, 0.650, -0.045), (0.330, 0.380, 0.412)); d = join(d, ell(q, (0.02, 0.38, -0.20), (0.262, 0.245, 0.215)), 0.06); x, y, z = q[..., 0], q[..., 1], q[..., 2]
    # where it stops: over the forehead, down in front of the ears, round behind them to the back of the neck
    line = 0.700 + 0.030 * np.cos(x * 9.0) - 0.05 * np.clip((x - 0.16) / 0.1, 0, 1); side = 0.40 + 0.0 * x; face = np.clip((z - 0.02) / 0.16, 0, 1); edge = side + (line - side) * face ** 0.75; behind = np.clip((-0.06 - z) / 0.08, 0, 1); edge = edge * (1 - behind) + 0.165 * behind
    ear = ell(q, (0.34, 0.430, -0.020), (0.09, 0.112, 0.066)); return cut(np.maximum(d, (edge - y) * 0.8), ear, 0.02)


def curls(rng, n=330):
    """Where each curl is, which way up, how big: spread evenly over the hair, smaller and tighter along the front."""
    k = np.arange(4000) + 0.5; a = np.arccos(1 - 2 * k / 4000); b = np.pi * (1 + 5 ** 0.5) * k; d = np.stack([np.cos(b) * np.sin(a), np.cos(a), np.sin(b) * np.sin(a)], -1).astype(np.float32); c = V(0, 0.62, -0.05)
    lo, hi = np.zeros(len(d)), np.ones(len(d)) * 0.8                      # (out from the middle, to the skin of the hair)
    for _ in range(24): m = (lo + hi) / 2; ins = cap(c + d * m[:, None].astype(np.float32)) < 0; lo, hi = np.where(ins, m, lo), np.where(ins, hi, m)
    P = c + d * lo[:, None]; ok = (np.abs(cap(P)) < 0.006) & (P[:, 1] > 0.17); P = P[ok]; P = P[rng.permutation(len(P))]; keep = []; front = lambda p: np.clip((p[2] - 0.05) / 0.2, 0, 1) * np.clip((0.90 - p[1]) / 0.12, 0, 1)
    for p in P:
        r = 0.076 - 0.016 * front(p) - 0.016 * rng.random()
        if all(np.linalg.norm(p - q[0]) > (r + q[1]) * 0.62 for q in keep): keep.append((p, r))
        if len(keep) >= n: break
    return keep


def mesh(step):
    from skimage import measure
    lo, hi = V(-0.44, -0.44, -0.52), V(0.44, 1.08, 0.50); n = np.ceil((hi - lo) / step).astype(int) + 1; X, Y = np.meshgrid(lo[0] + np.arange(n[0]) * step, lo[1] + np.arange(n[1]) * step, indexing="ij"); D = np.empty(n, np.float32)
    for k in range(n[2]): p = np.stack([X, Y, np.full_like(X, lo[2] + k * step)], -1).astype(np.float32); D[:, :, k] = join(stone(p), cap(p), 0.012)
    D[:, 0] = np.maximum(D[:, 0], 0.01); P, F, _, _ = measure.marching_cubes(D, 0.0, spacing=(step,) * 3, allow_degenerate=False); P = P.astype(np.float32) + lo; P[:, 0] *= 1.06; return P, F.copy(), D, lo          # (a broader face)


def normals(P, F):
    a, b, c = P[F[:, 0]], P[F[:, 1]], P[F[:, 2]]; f = np.cross(b - a, c - a); N = np.zeros_like(P)
    for i in range(3): np.add.at(N, F[:, i], f)
    return N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-12)


def noise(p, f, seed, oct=4):
    """Lumps: a few sizes of them, smooth."""
    out = np.zeros(len(p)); rng = np.random.default_rng(seed); g = 1.0; s = 0.0
    for o in range(oct):
        G = rng.random((32, 32, 32)).astype(np.float32); q = p * f * 2 ** o + rng.random(3) * 32; i = np.floor(q).astype(int); t = q - i; t = t * t * (3 - 2 * t); v = 0.0
        for c in range(8): k = [(c >> j) & 1 for j in range(3)]; w = np.prod([t[:, j] if k[j] else 1 - t[:, j] for j in range(3)], 0); v = v + w * G[tuple(((i[:, j] + k[j]) % 32) for j in range(3))]
        out += v * g; s += g; g *= 0.5
    return out / s


def slope_of(D, lo, step, P):
    """Which way the stone faces, from the solid itself: its own triangles are too thin to say."""
    from scipy.ndimage import map_coordinates as at_
    q = (P / [1.06, 1, 1] - lo) / step; e = 1.0; N = np.stack([at_(D, (q + np.eye(3)[i] * e).T, order=1, mode="nearest") - at_(D, (q - np.eye(3)[i] * e).T, order=1, mode="nearest") for i in range(3)], -1); return (N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)).astype(np.float32)


def dress(P, N, rng):
    """Hair, cracks, chips. -> the points moved; and for each: is it hair, how deep in a groove."""
    from scipy.spatial import cKDTree
    P = P.copy(); P[:, 0] /= 1.06
    hair = np.clip((0.010 - cap(P)) / 0.008, 0, 1) * np.clip((cap(P) + 0.05) / 0.02, 0, 1); hair *= (stone(P) > -0.002) | (cap(P) < 0.004); K = curls(rng); C = np.array([k[0] for k in K]); R = np.array([k[1] for k in K]); print(len(K), "curls")
    on = hair > 0.0; Q = P[on]; t = cKDTree(C); d, i = t.query(Q, k=6); high = np.zeros(len(Q)); groove = np.ones(len(Q)); r0 = rng.random((len(K), 6))
    for j in range(6):
        k = i[:, j]; c, r = C[k], R[k] * 1.24; n = normals_at(c); a = np.cross(n, V(0.13, 0.97, 0.21)); a /= np.linalg.norm(a, axis=1, keepdims=True); b = np.cross(n, a); q = Q - c; u, v = (q * a).sum(1) / r, (q * b).sum(1) / r; w = r0[k, 0] * 6.28; u, v = u * np.cos(w) - v * np.sin(w), u * np.sin(w) + v * np.cos(w); u *= 1 + 0.22 * (r0[k, 2] - 0.5); hand = np.where(r0[k, 1] > 0.5, 1.0, -1.0)
        rho = np.hypot(u, v); th = np.arctan2(v, u) * hand; turns = 1.35 + 0.5 * r0[k, 3]; ph = rho ** 0.82 * turns - th / (2 * np.pi); f = ph - np.floor(ph); lock = np.sin(np.pi * f) ** 0.62          # (a lock wound up: from outside in)
        fine = 0.5 + 0.5 * np.cos(2 * np.pi * (f * 4.0 + 0.4 * np.sin(th * 2 + r0[k, 4] * 6))); dome = np.sqrt(np.clip(1 - rho ** 2.2, 0, 1)); mid = np.clip(1 - rho * 5.5, 0, 1); h = dome * (0.030 + 0.0290 * lock + 0.0045 * fine * lock) * (r / 0.085) - 0.024 * mid ** 0.6 * (r / 0.085); g = np.clip(lock * (0.8 + 0.2 * fine) - mid * 0.8, 0, 1) * np.clip(dome * 1.6, 0, 1)
        m = h > high; high = np.where(m, h, high); groove = np.where(m, g, groove if j else g * 0 + 0.0)
    move = np.zeros(len(P)); move[on] = high * hair[on]; open_ = np.ones(len(P)); open_[on] = 1 - hair[on] * (1 - groove)
    M = N.copy(); M[on] = normals_at(Q); M[on] = M[on] * 0.92 + np.array([0, -0.10, 0]); lead = np.clip((P[:, 2] - 0.08) / 0.2, 0, 1) * np.clip((0.80 - P[:, 1]) / 0.08, 0, 1); M += lead[:, None] * hair[:, None] * np.array([0, -0.30, 0.10]); M = M.astype(np.float32); P2 = P + M * move[:, None].astype(np.float32); big = noise(P, 3.0, 5); worn = noise(P, 9.0, 6); fineN = noise(P, 60.0, 7, 3); P2 += N * ((worn - 0.5) * 0.0030 + (fineN - 0.5) * 0.0011)[:, None].astype(np.float32)
    # cracks: where two slow waves cross nought; and chips along them
    c1 = noise(P, 2.2, 11, 5) - 0.5 + 0.10 * (P[:, 0] - 0.02) ; c2 = noise(P, 2.7, 12, 5) - 0.5; keep = np.clip((noise(P, 1.7, 13, 2) - 0.50) * 9, 0, 1); keep2 = np.clip((noise(P, 1.7, 14, 2) - 0.54) * 9, 0, 1)
    crack = np.maximum(np.exp(-(c1 / 0.0045) ** 2) * keep, np.exp(-(c2 / 0.0040) ** 2) * keep2); chip = np.clip((noise(P, 5.0, 15, 3) - 0.70) * 12, 0, 1); P2 -= N * (crack * 0.0050 + chip * 0.0060)[:, None].astype(np.float32)
    P2[:, 0] *= 1.06; return P2, hair, open_, crack, chip


def normals_at(c):
    e = 1e-3; g = np.stack([cap(c + V(*(e if i == j else 0 for j in range(3)))) - cap(c - V(*(e if i == j else 0 for j in range(3)))) for i in range(3)], -1); return g / np.linalg.norm(g, axis=1, keepdims=True)


def simpler(P, F, many):
    import meshoptimizer as mo
    P = np.ascontiguousarray(P, np.float32); I = np.ascontiguousarray(F.ravel(), np.uint32); out = np.empty_like(I); n = mo.simplify(out, I, P, target_index_count=many * 3, target_error=0.05); I = out[:n].reshape(-1, 3); used, back = np.unique(I, return_inverse=True); return P[used], back.reshape(-1, 3), used


def into(P, F, name, col=None, uv=None):
    """Into Blender, whose up is z."""
    import bpy
    m = bpy.data.meshes.new(name); m.vertices.add(len(P)); m.vertices.foreach_set("co", np.stack([P[:, 0], -P[:, 2], P[:, 1]], -1).astype(np.float32).ravel()); m.loops.add(len(F) * 3); m.loops.foreach_set("vertex_index", F.ravel().astype(np.int32)); m.polygons.add(len(F)); m.polygons.foreach_set("loop_start", np.arange(len(F), dtype=np.int32) * 3); m.update(); m.polygons.foreach_set("use_smooth", np.ones(len(F), bool))
    if uv is not None: u = m.uv_layers.new(name="u"); u.data.foreach_set("uv", uv[F.ravel()].astype(np.float32).ravel())
    o = bpy.data.objects.new(name, m); bpy.context.collection.objects.link(o)
    if col is not None: a = m.color_attributes.new("c", "FLOAT_COLOR", "POINT"); a.data.foreach_set("color", np.c_[col, np.ones(len(P))].astype(np.float32).ravel())
    return o


def fall(P, F, many=40):
    """How much light each point gets: from the lamps in the ceiling, and from all round. (The water under it gives a little back.)"""
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True); s = bpy.context.scene; s.render.engine = "CYCLES"; s.cycles.samples = many; s.cycles.max_bounces = 2; o = into(P, F, "head"); m = o.data; mt = bpy.data.materials.new("m"); mt.use_nodes = True; b = mt.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = (0.6, 0.6, 0.6, 1); b.inputs["Roughness"].default_value = 1.0; m.materials.append(mt)
    a = m.color_attributes.new("out", "FLOAT_COLOR", "POINT"); m.color_attributes.active_color = a; m.attributes.active_color = a; bpy.context.view_layer.objects.active = o; o.select_set(True); s.render.bake.target = "VERTEX_COLORS"; s.render.bake.use_pass_direct = True; s.render.bake.use_pass_indirect = True; s.render.bake.use_pass_color = False
    w = bpy.data.worlds.new("w"); s.world = w; w.use_nodes = True; out = []
    for k in range(2):
        w.node_tree.nodes["Background"].inputs[0].default_value = (0, 0, 0, 1) if k == 0 else (1, 1, 1, 1); lamp = []
        if k == 0:
            for i in range(-3, 4):
                for j in range(-3, 4): d = bpy.data.lights.new("p", "AREA"); d.size = 0.17; d.energy = 0.42; e = bpy.data.objects.new("p", d); e.location = (0.23 + i * 0.46, 0.05 + j * 0.46, 1.16); s.collection.objects.link(e); lamp.append(e)
        bpy.ops.object.bake(type="DIFFUSE", pass_filter={"DIRECT", "INDIRECT"}, target="VERTEX_COLORS"); q = np.empty(len(P) * 4, np.float32); a.data.foreach_get("color", q); out.append(q.reshape(-1, 4)[:, :3].mean(1)); [bpy.data.objects.remove(e) for e in lamp]
    return out


def paint(z, light):
    """What colour it's gone: warm white marble with grey in it; black where the damp sits; brown runs from under the hair and the eyes; a line for every height the water's stood at."""
    P, open_, hair = z["P"], z["open"], z["hair"]; n = lambda f, k, o=4, sq=(1, 1, 1): noise(P * np.array(sq), f, k, o); vein = np.exp(-((n(1.6, 21, 6) - 0.5) / 0.018) ** 2) * np.clip((n(1.3, 22, 2) - 0.42) * 5, 0, 1); cloud = n(2.4, 23, 4)
    c = np.array([0.80, 0.775, 0.725]) * (0.90 + 0.20 * cloud)[:, None]; c = c * (1 - 0.42 * vein[:, None] * np.array([1.0, 0.95, 0.88])); shut = np.clip(1.15 - light[1], 0, 1); damp = np.clip((n(3.2, 24, 5) - 0.46) * 5, 0, 1)
    dirt = np.clip(shut ** 1.5 * (0.9 + 0.8 * damp) + (1 - open_) * hair * 0.75 + z["crack"] * 0.9 + z["chip"] * 0.18, 0, 1) * 0.92; c = c * (1 - dirt[:, None]) + np.array([0.075, 0.062, 0.046]) * dirt[:, None]
    spots = np.clip((n(9.0, 25, 4) - 0.58) * 12, 0, 1) * hair * damp; c = c * (1 - 0.72 * spots[:, None]) + np.array([0.06, 0.055, 0.045]) * 0.72 * spots[:, None]
    x, y, zz = P[:, 0] / 1.06, P[:, 1], P[:, 2]; run = np.clip((noise(np.stack([P[:, 0], y * 0.045, zz], -1), 17.0, 26, 4) - 0.47) * 5, 0, 1); frontal = np.clip((zz - 0.05) / 0.12, 0, 1) * (1 - hair)
    eye = np.exp(-((np.abs(x) - 0.115) / 0.042) ** 2) * np.clip((0.485 - y) / 0.02, 0, 1) * np.clip((y - 0.05) / 0.35, 0, 1); brow = np.clip((0.72 - y) / 0.02, 0, 1) * np.clip((y - 0.60) / 0.14, 0, 1); mouth = np.clip((0.10 - y) / 0.02, 0, 1) * np.exp(-(x / 0.10) ** 2)
    r = np.clip(run * (eye * 1.0 + brow * 0.55 + mouth * 0.9 + 0.14) + eye * 0.16, 0, 0.88) * frontal; c = c * (1 - r[:, None]) + np.array([0.105, 0.072, 0.045]) * r[:, None]
    wob = (n(5.0, 27, 3) - 0.5) * 0.012 + (n(26.0, 28, 2) - 0.5) * 0.004
    for at, k in ((0.4385, 0.55), (0.269, 0.42), (0.100, 0.35)): d = y + wob - at; line = np.exp(-(d / 0.0032) ** 2) * k + np.exp(-(np.clip(-d, 0, 1) / 0.055)) * (d < 0) * k * 0.55; c = c * (1 - line[:, None]) + np.array([0.115, 0.115, 0.075]) * line[:, None]          # (0, -2.2 and -4.4 m, where it stands)
    low = np.clip((0.4385 - y) / 0.05, 0, 1); green = np.clip((n(4.0, 29, 5) - 0.47) * 6, 0, 1) * low * 0.50; c = c * (1 - green[:, None]) + np.array([0.13, 0.155, 0.075]) * green[:, None]; return np.clip(c * (0.95 + 0.10 * n(70.0, 30, 2))[:, None], 0, 1)


def eyelid(sx):
    """The one that's down when you first see it."""
    t = np.linspace(-1.04, 1.04, 61); s = np.linspace(-0.04, 1.06, 34); T, W = np.meshgrid(t, s); up = 0.0255 * np.clip(1 - np.abs(T) ** 2.3, 0, 1) + 0.0035; down = -0.0215 * np.clip(1 - np.abs(T) ** 2.0, 0, 1) - 0.0035; x = T * 0.0690; y = down + (up - down) * W - 0.004 * T; r = EYE_R + 0.0045 + 0.0030 * np.sin(np.clip(W, 0, 1) * np.pi) ** 0.5; r = r - 0.0050 * np.exp(-((W - 0.10) / 0.035) ** 2) + 0.0012 * np.exp(-((W - 0.17) / 0.03) ** 2)
    zz = np.sqrt(np.maximum(r ** 2 - x ** 2 - y ** 2, 1e-6)); P = np.stack([(x + EYE[0]) * sx * 1.06, y + EYE[1], zz + EYE[2]], -1).reshape(-1, 3); k = np.arange(33 * 61).reshape(33, 61)[:, :-1].ravel(); F = np.concatenate([np.stack([k, k + 1, k + 62], -1), np.stack([k, k + 62, k + 61], -1)]); F = F if sx > 0 else F[:, ::-1]; G = np.exp(-((W - 0.10) / 0.03) ** 2).ravel(); return P, F, G


def eyeball():
    """Blank behind, and in front the ring and the drilled dark of an eye that's been finished. Round its own middle, looking along +z."""
    a = np.r_[np.linspace(0, 0.60, 44), np.linspace(0.64, np.pi, 34)]; b = np.linspace(0, 2 * np.pi, 65)[:-1]; A, B = np.meshgrid(a, b, indexing="ij"); R = np.full_like(A, EYE_R)
    R -= 0.0032 * np.exp(-((A - 0.40) / 0.030) ** 2); px, py = A * np.cos(B), A * np.sin(B); pit = np.clip((0.205 - np.hypot(px, py)) / 0.05, 0, 1); nub = np.clip((0.085 - np.hypot(px + 0.075, py - 0.105)) / 0.04, 0, 1); hole = np.clip(pit - nub, 0, 1); R -= 0.0170 * hole
    P = np.stack([np.sin(A) * np.cos(B) * R, np.sin(A) * np.sin(B) * R, np.cos(A) * R], -1).reshape(-1, 3); n = 64; m = len(a); i, j = np.meshgrid(np.arange(m - 1), np.arange(n), indexing="ij"); q = lambda i, j: i * n + j % n; F = np.concatenate([np.stack([q(i, j), q(i + 1, j), q(i + 1, j + 1)], -1).reshape(-1, 3), np.stack([q(i, j), q(i + 1, j + 1), q(i, j + 1)], -1).reshape(-1, 3)]); return P, F, np.clip(hole + 0.75 * np.exp(-((A - 0.40) / 0.028) ** 2), 0, 1).ravel()


def make(work, size=2048, many=46000):
    """What the game draws: a few triangles, and three pictures of what the carving's really like."""
    import bpy, xatlas
    from scipy.spatial import cKDTree
    from scipy import ndimage as nd
    from PIL import Image, ImageDraw
    t0 = time.time(); z = dict(np.load(work + "/head.npz")); P, F = z["P"], z["F"]; F = F if np.einsum("ij,ij->i", P[F[:, 0]], np.cross(P[F[:, 1]], P[F[:, 2]])).sum() > 0 else F[:, ::-1].copy(); f = work + "/fall.npy"
    if not os.path.exists(f):                 # (worked out on a rougher one, and carried over: four points round each)
        a, b, _ = simpler(P, F, 130000); got = np.stack(fall(a, b)); d, i = cKDTree(a).query(P, k=4, workers=3); w = 1 / (d + 1e-3); w /= w.sum(1, keepdims=True); np.save(f, (got[:, i] * w).sum(-1))
    light = np.load(f); print("light: %.0f s; ceiling %.2f, round %.2f" % (time.time() - t0, np.median(light[0]), np.median(light[1])), flush=True); col = paint(z, light); N = normals(P, F)
    keep = P[:, 1] > -0.30; l, k, used = simpler(P, F, many); print("%d triangles" % len(k), flush=True); at_, idx, uv = xatlas.parametrize(l, k.astype(np.uint32)); l = l[at_]; k = idx.astype(np.int64); print("%d points, %.0f s" % (len(l), time.time() - t0), flush=True)
    # every dot of the picture: where on the simple one is it, and what's the carving like there?
    where = np.full((size, size, 3), np.nan, np.float32); T = uv[k] * size
    for t, q in zip(T, l[k]):
        lo = np.maximum(np.floor(t.min(0) - 0.5).astype(int), 0); hi = np.minimum(np.ceil(t.max(0) + 0.5).astype(int), size); X, Y = np.meshgrid(np.arange(lo[0], hi[0]) + 0.5, np.arange(lo[1], hi[1]) + 0.5); d = (t[1, 1] - t[2, 1]) * (t[0, 0] - t[2, 0]) + (t[2, 0] - t[1, 0]) * (t[0, 1] - t[2, 1])
        if abs(d) < 1e-9: continue
        a = ((t[1, 1] - t[2, 1]) * (X - t[2, 0]) + (t[2, 0] - t[1, 0]) * (Y - t[2, 1])) / d; b = ((t[2, 1] - t[0, 1]) * (X - t[2, 0]) + (t[0, 0] - t[2, 0]) * (Y - t[2, 1])) / d; c = 1 - a - b; m = (a > -0.02) & (b > -0.02) & (c > -0.02)
        if m.any(): where[Y[m].astype(int), X[m].astype(int)] = a[m][:, None] * q[0] + b[m][:, None] * q[1] + c[m][:, None] * q[2]
    has = ~np.isnan(where[..., 0]); tree = cKDTree(P); d, i = tree.query(where[has], k=4, workers=3); w = 1 / (d + 1e-4) ** 2; w /= w.sum(1, keepdims=True); pull = lambda a: (a[i] * w.reshape(w.shape + (1,) * (a.ndim - 1))).sum(1); near = nd.distance_transform_edt(~has, return_distances=False, return_indices=True)
    def picture(v, name): a = np.zeros((size, size, v.shape[-1]), np.float32); a[has] = v; a = a[near[0], near[1]]; Image.fromarray(np.clip(a * 255 + 0.5, 0, 255).astype(np.uint8)).save("%s/colossus_%s.png" % (OUT, name), optimize=True)
    n = pull(N); n /= np.linalg.norm(n, axis=1, keepdims=True); screen = lambda a: np.where(a < 0.0031308, a * 12.92, 1.055 * np.maximum(a, 1e-6) ** (1 / 2.4) - 0.055); picture(n * 0.5 + 0.5, "bent"); picture(screen(pull(col)), "coat"); lt = np.stack([np.sqrt(np.clip(light[0] / 2.0, 0, 1)), np.clip(light[1], 0, 1), z["open"] * (1 - 0.8 * z["crack"])], -1); picture(pull(lt), "light"); print("%.0f%% of the picture used, %.0f s" % (100 * has.mean(), time.time() - t0), flush=True)
    bpy.ops.wm.read_factory_settings(use_empty=True); uv2 = uv.copy(); uv2[:, 1] = 1 - uv2[:, 1]; into(l, k, "head", uv=uv2)
    h, hk, _ = simpler(P, F, 3200); into(h + normals(h, hk) * 0.016, hk, "hull");          # (a hand's breadth out: curls stand proud of it)
    lid = [eyelid(s_) for s_ in (1, -1)]; LP = np.concatenate([a[0] for a in lid]); LF = np.concatenate([lid[0][1], lid[1][1] + len(lid[0][0])]); g = np.concatenate([a[2] for a in lid]); into(LP, LF, "lids", np.repeat(1 - 0.85 * g[:, None], 3, 1)); e, ek, g = eyeball(); into(e, ek, "eye", np.repeat(1 - 0.94 * g[:, None], 3, 1))
    bpy.ops.export_scene.gltf(filepath=OUT + "/colossus.glb", export_format="GLB", export_yup=True, export_apply=True, export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_materials="NONE"); print("done, %.0f s" % (time.time() - t0))


if __name__ == "__main__":
    work, what = sys.argv[1], sys.argv[2]; t0 = time.time()
    if what == "sculpt":
        step = float(sys.argv[3]) if len(sys.argv) > 3 else 0.004; P, F, D, lo = mesh(step); N = slope_of(D, lo, step, P); del D; print(len(P), "points, %.0f s" % (time.time() - t0)); P, hair, open_, crack, chip = dress(P, N, np.random.default_rng(8)); np.savez(work + "/head.npz", P=P.astype(np.float32), F=F.astype(np.int32), hair=hair.astype(np.float32), open=open_.astype(np.float32), crack=crack.astype(np.float32), chip=chip.astype(np.float32)); print("carved, %.0f s" % (time.time() - t0))
    if what == "make": make(work)
    if what == "look":
        import bpy, mathutils, math
        z = np.load(work + "/head.npz"); bpy.ops.wm.read_factory_settings(use_empty=True); s = bpy.context.scene; to = lambda a: np.stack([a[:, 0], -a[:, 2], a[:, 1]], -1)
        def add(P, F, name, col):
            m = bpy.data.meshes.new(name); m.from_pydata([], [], []); m.vertices.add(len(P)); m.vertices.foreach_set("co", to(P).ravel()); m.loops.add(len(F) * 3); m.loops.foreach_set("vertex_index", F.ravel()); m.polygons.add(len(F)); m.polygons.foreach_set("loop_start", np.arange(len(F)) * 3); m.update(); m.polygons.foreach_set("use_smooth", np.ones(len(F), bool)); o = bpy.data.objects.new(name, m); s.collection.objects.link(o)
            a = m.color_attributes.new("c", "FLOAT_COLOR", "POINT"); a.data.foreach_set("color", np.c_[np.repeat(col[:, None], 3, 1) if col.ndim == 1 else col, np.ones(len(P))].astype(np.float32).ravel()); mt = bpy.data.materials.new(name); mt.use_nodes = True; b = mt.node_tree.nodes["Principled BSDF"]; b.inputs["Roughness"].default_value = 0.55; q = mt.node_tree.nodes.new("ShaderNodeVertexColor"); q.layer_name = "c"; mt.node_tree.links.new(q.outputs[0], b.inputs["Base Color"]); m.materials.append(mt); return o
        c = 0.72 * (0.45 + 0.55 * z["open"]) * (1 - 0.6 * z["crack"]) * (1 - 0.15 * z["chip"]); add(z["P"], z["F"], "head", c)
        for sx in (-1, 1): bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=24, radius=EYE_R, location=(sx * EYE[0] * 1.06, -EYE[2], EYE[1])); bpy.ops.object.shade_smooth()
        w = bpy.data.worlds.new("w"); s.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (0.75, 0.85, 1, 1); w.node_tree.nodes["Background"].inputs[1].default_value = 0.35
        l = bpy.data.lights.new("k", "AREA"); l.energy = 60; l.size = 2.0; o = bpy.data.objects.new("k", l); o.location = (-1.2, -1.6, 2.6); o.rotation_euler = (mathutils.Vector((0, 0, 0.5)) - o.location).to_track_quat("-Z", "Y").to_euler(); s.collection.objects.link(o)
        s.render.engine = "CYCLES"; s.cycles.samples = 20; s.cycles.use_denoising = True; s.view_settings.view_transform = "Standard"; s.render.resolution_x, s.render.resolution_y = 620, 760; out = []
        for k, (yaw, pit) in enumerate(((0, 0), (0.75, 0.05), (1.5, 0.0), (0.0, 0.0))):
            cam = bpy.data.cameras.new("c"); cam.lens = 70; co = bpy.data.objects.new("c", cam); s.collection.objects.link(co); e = mathutils.Vector((math.sin(yaw) * math.cos(pit) * 3.3, -math.cos(yaw) * math.cos(pit) * 3.3, 0.38 + math.sin(pit) * 3.3)); co.location = e; co.rotation_euler = (mathutils.Vector((0, 0, 0.36)) - e).to_track_quat("-Z", "Y").to_euler(); s.camera = co; cam.lens = 70 if k < 3 else 210; co.location.z += 0 if k < 3 else 0.12; s.render.filepath = "%s/v%d.png" % (work, k); bpy.ops.render.render(write_still=True); out.append(s.render.filepath)          # (the last: the eyes, close)
        from PIL import Image
        im = [Image.open(f).convert("RGB") for f in out]; sh = Image.new("RGB", (1240, 1520)); [sh.paste(m, ((k % 2) * 620, (k // 2) * 760)) for k, m in enumerate(im)]; sh.save(sys.argv[3], quality=90); print("%.0f s" % (time.time() - t0))
    if what == "views":                       # what it looks like from eight sides, for its reflection
        from PIL import Image
        z = dict(np.load(work + "/head.npz")); light = np.load(work + "/fall.npy"); P = z["P"]; N = normals(P, z["F"]); N = N if (N * (P - P.mean(0))).sum() > 0 else -N; c = np.maximum(paint(z, light) - 0.03, 0) * 1.05 * (light[0] * 4.5 * np.array([0.9, 1.0, 1.06])[:, None] + 0.05 * light[1]).T; c = np.where(c < 0.0031308, c * 12.92, 1.055 * np.maximum(c, 1e-6) ** (1 / 2.4) - 0.055); W, H = 256, 392; out = np.zeros((H, W * 8, 4), np.float32)
        for k in range(8):
            a = k * np.pi / 4; right = np.array([np.cos(a), 0, -np.sin(a)]); to = np.array([np.sin(a), 0, np.cos(a)]); front = N @ to > 0; p = P[front]; q = c[front]; u, d = p @ right, p @ to; x = ((u + 0.5) * W).astype(int); y = ((1 - (p[:, 1] + 0.45) / 1.53) * H).astype(int); ok = (x >= 0) & (x < W) & (y >= 0) & (y < H); order = np.argsort(d[ok]); x, y, q = x[ok][order], y[ok][order], q[ok][order]; im = np.zeros((H, W, 4), np.float32)
            for dx in (0, 1): im[np.minimum(y, H - 1), np.minimum(x + dx, W - 1)] = np.c_[q, np.ones(len(q))]
            out[:, k * W:(k + 1) * W] = im
        Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8)).save(OUT + "/colossus_views.png", optimize=True)
