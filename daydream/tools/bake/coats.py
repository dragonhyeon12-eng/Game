"""Four coats on hangers, for the rails that go round in the department store after closing. -> places/coats.real (shaders/coat.gdshader)
A coat hangs from y = 0 (its hook on the rail), wide along z, its front +x. UV.x: 0 cloth, 1 lining, 2 buttons, 3 the hanger, 4 its hook; UV.y: how open to the light.
    python tools/bake/coats.py [look.png]"""
import math, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
CLOTH, LINING, BUTTON, WOOD, HOOK = range(5); TAU = math.tau


class Coat:
    def __init__(s, seed): s.P, s.F, s.U, s.n, s.r = [], [], [], 0, np.random.default_rng(seed)
    def add(s, P, F, part): P = np.asarray(P, float).reshape(-1, 3); s.P.append(P); s.F.append(np.asarray(F, int).reshape(-1, 3) + s.n); s.U.append(np.full(len(P), part)); s.n += len(P)
    def grid(s, G, part, close=False, flip=False):
        G = np.asarray(G, float); m, n = G.shape[:2]; F = []
        for i in range(m - 1):
            for j in range(n if close else n - 1): a, b, c, d = i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j; F += [(a, b, c), (a, c, d)] if not flip else [(a, c, b), (a, d, c)]
        s.add(G, F, part)
    def tube(s, pts, q, part, n=5, flat=1.0, side=(1, 0, 0)):
        pts = np.asarray(pts, float); q = np.broadcast_to(q, len(pts)); G = []
        for i, p in enumerate(pts): d = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]; d /= np.linalg.norm(d); x = np.asarray(side, float); x = x - d * x.dot(d); x /= np.linalg.norm(x); y = np.cross(d, x); G.append([p + x * math.cos(a) * q[i] * flat + y * math.sin(a) * q[i] for a in np.arange(n) * TAU / n])
        s.grid(G, part, True, True)
    def disc(s, c, d, q, part, n=6):
        d = np.asarray(d, float); d /= np.linalg.norm(d); x = np.cross(d, (0, 1, 0.01)); x /= np.linalg.norm(x); y = np.cross(d, x); c = np.asarray(c, float); s.add([c + d * 0.004] + [c + (x * math.cos(a) + y * math.sin(a)) * q for a in np.arange(n) * TAU / n], [(0, 1 + (k + 1) % n, 1 + k) for k in range(n)], part)

    def hanger(s):
        s.tube([(0, -0.045, 0), (0, -0.020, 0), (0, -0.004, 0.010), (0, 0.016, 0.018), (0, 0.030, 0.004), (0, 0.027, -0.014), (0, 0.010, -0.021)], 0.0026, HOOK, 4); s.tube([(0.004, -0.115, -0.205), (0.002, -0.075, -0.11), (0, -0.047, 0), (0.002, -0.075, 0.11), (0.004, -0.115, 0.205)], [0.013, 0.012, 0.010, 0.012, 0.013], WOOD, 5, 0.7)

    def body(s, long, rows, wide, deep, folds=4, gap=0.0, waist=1.0, belt=False, n=22, puff=0.0):
        """Rings from the neck down, open down the front: it starts and ends at the front edge, one side over the other. wide, deep: how far across and through at the hem."""
        ph = s.r.uniform(0, TAU, 4); a = np.linspace(0, TAU, n); G = []
        neck = [(-0.052, 0.078, 0.052), (-0.066, 0.115, 0.060), (-0.092, 0.168, 0.066), (-0.128, 0.205, 0.072)]; below = [(-0.128 - (long - 0.128) * t, 0.205 + (wide - 0.205) * (0.25 * t + 0.75 * t * t) * 1.0 - (1 - waist) * 0.05 * math.exp(-((t - 0.42) / 0.16) ** 2), 0.074 + (deep - 0.074) * t ** 0.8 - (1 - waist) * 0.02 * math.exp(-((t - 0.42) / 0.14) ** 2)) for t in np.linspace(0, 1, rows)[1:]]
        for i, (y, w, d) in enumerate(neck + below):
            t = max(0.0, (-y - 0.128) / (long - 0.128)); f = t ** 1.2 * (0.027 * np.sin(a * folds + ph[0]) + 0.015 * np.sin(a * (folds * 2 + 1) + ph[1])); q = puff * 0.012 * (1 if i % 2 else -1) * (y < -0.12); x = np.cos(a) * (d + f + q); z = np.sin(a) * (w + f * 0.6 + q); z = np.sign(z) * np.abs(z / w) ** 0.86 * w
            x = x + (0.010 + gap * t) * np.linspace(1, -1, n) * (np.abs(np.linspace(-1, 1, n)) > 0.8); z = z + gap * t * 0.8 * np.where(a < math.pi, 1, -1) * np.clip(np.cos(a), 0, 1) ** 6; G.append(np.stack([x, np.full(n, y) + 0.008 * np.sin(a * 2 + ph[2]) * t + (0.010 if i == 0 else 0) * -np.cos(a), z], -1))
        s.grid(G, CLOTH, flip=True); G = np.array(G)
        L = G[3:].copy(); c = L.mean(1, keepdims=True); L[..., [0, 2]] = c[..., [0, 2]] + (L[..., [0, 2]] - c[..., [0, 2]]) * 0.90; L = L[-3:]; s.grid(L, LINING)          # (a bit of lining, up inside the hem)
        s.G = G; return G

    def sleeves(s, long, q0=0.072, q1=0.056, cuff=True, bend=0.05, puff=0.0):
        for e in (-1, 1):
            b = bend * s.r.uniform(0.6, 1.4); pts = [(0.000, -0.152, e * 0.140), (0.002, -0.176, e * 0.204), (0.004, -0.136 - long * 0.30, e * 0.254), (0.010 + b * 0.3, -0.128 - long * 0.55, e * 0.275), (0.018 + b, -0.128 - long * 0.80, e * 0.272), (0.024 + b * 1.3, -0.128 - long, e * 0.262)]
            if puff: pts = [tuple(np.array(pts[i]) * (1 - t) + np.array(pts[min(i + 1, 5)]) * t) for i in range(5) for t in (0, 0.5)] + [pts[-1]]
            m = len(pts); q = np.linspace(q0, q1, m) * (1 + puff * 0.10 * np.where(np.arange(m) % 2, 1, -1)); q[0] *= 0.62; q[1] *= 0.92; s.tube(pts, q, CLOTH, 8, 0.80); end = np.array(pts[-1])
            if cuff: s.tube([end + (0, 0.050, 0), end + (0, 0.046, 0), end + (0, -0.004, 0)], [q1 * 1.02, q1 * 1.14, q1 * 1.14], CLOTH, 8, 0.80)
            s.tube([end + (0, 0.05, 0), end + (0, 0.001, 0)], [q1 * 0.7, q1 * 0.96], LINING, 8, 0.80)

    def collar(s, high=0.050, lapel=0.20):
        n = 13; a = np.linspace(-math.pi * 0.86, math.pi * 0.86, n) + math.pi; back = np.clip(-np.cos(a), 0, 1); G = []
        for k, (dy, out) in enumerate(((0.0, 0.0), (high * 0.9, 0.006), (high, 0.016), (high * 0.25, 0.034), (-0.012, 0.048))): G.append(np.stack([np.cos(a) * (0.050 + out) + 0.004, -0.056 + dy * (0.55 + 0.45 * back), np.sin(a) * (0.074 + out)], -1))
        s.grid(G, CLOTH, flip=True)
        if lapel > 0:
            for e in (-1, 1): s.add([(0.062, -0.052, e * 0.050), (0.080, -0.078, e * 0.108), (0.092, -0.105, e * 0.088), (0.094, -0.112, e * 0.118), (0.098, -0.052 - lapel, e * 0.012), (0.076, -0.07, e * 0.030)], [(0, 1, 2), (0, 2, 5), (5, 2, 4), (2, 3, 4)] if e < 0 else [(0, 2, 1), (0, 5, 2), (5, 4, 2), (2, 4, 3)], CLOTH)
    def buttons(s, ys, double=0.0):
        for y in ys:
            i = int(np.argmin(np.abs(s.G[:, 0, 1] - y))); x = s.G[i, 0, 0]
            for z in ((-double, double) if double else (0.016,)): s.disc((x + 0.004 - abs(z) * 0.15, y, z), (1, 0, 0), 0.011, BUTTON)
    def pocket(s, y, z, w=0.13, h=0.035, tilt=0.25):
        for e in (-1, 1): i = int(np.argmin(np.abs(s.G[:, 0, 1] - y))); f = lambda zz: 0.012 + s.G[i, 0, 0] * math.sqrt(max(0.05, 1 - (zz / (abs(s.G[i, :, 2]).max())) ** 2)); a, b = z, z + w; s.add([(f(a), y, e * a), (f(b), y + tilt * w, e * b), (f(b) + 0.004, y + tilt * w - h, e * b), (f(a) + 0.004, y - h, e * a)], [(0, 1, 2), (0, 2, 3)] if e < 0 else [(0, 2, 1), (0, 3, 2)], CLOTH)

    def done(s):
        from mathutils.bvhtree import BVHTree
        from mathutils import Vector
        P, F, U = np.concatenate(s.P), np.concatenate(s.F), np.concatenate(s.U); a, b, c = (P[F[:, k]] for k in range(3)); f = np.cross(b - a, c - a); k = np.linalg.norm(f, axis=1) > 1e-9; F, f = F[k], f[k]; N = np.zeros_like(P); [np.add.at(N, F[:, j], f) for j in range(3)]; N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
        t = BVHTree.FromPolygons(P.tolist(), F.tolist()); r = np.random.default_rng(3); d = r.normal(size=(40, 3)); d /= np.linalg.norm(d, axis=1, keepdims=True); A = np.zeros(len(P))
        for i in range(len(P)):
            best = 0.0
            for e in (1, -1):          # (cloth is seen from whichever side's outward: the more open one)
                w = d @ (N[i] * e); w = np.clip(w, 0, None); hit = [t.ray_cast(Vector(P[i] + N[i] * e * 0.004), Vector(q), 0.35)[3] if w_ > 0.05 else None for q, w_ in zip(d, w)]; o = sum(w_ * (1.0 if h is None else (h / 0.35) * 0.8) for w_, h in zip(w, hit)) / max(w.sum(), 1e-6); best = max(best, o) if e > 0 or U[i] == CLOTH else best
            A[i] = best
        A = 0.35 + 0.65 * A; A *= 0.80 + 0.20 * np.clip(1.0 + P[:, 1] * 0.2, 0, 1); return P, N, np.stack([U, A], 1), np.zeros((len(P), 2)), F


def overcoat():          # long, two rows of buttons, a belt somebody's tied behind it
    c = Coat(1); c.hanger(); c.body(1.16, 9, 0.285, 0.150, 4, 0.02, 0.6); c.sleeves(0.62); c.collar(0.055, 0.26); c.buttons((-0.40, -0.52, -0.64), 0.052); c.pocket(-0.72, 0.085); G = c.G; i = int(np.argmin(np.abs(G[:, 0, 1] + 0.55))); r = G[i] * [1.10, 1, 1.05]; c.grid([r + (0, 0.022, 0), r + (0, -0.022, 0)], CLOTH, flip=True); c.tube([(0.10, -0.55, 0.02), (0.125, -0.60, 0.05), (0.13, -0.74, 0.045), (0.125, -0.88, 0.06)], 0.018, CLOTH, 4, 0.25); return c
def padded():            # short and quilted, a zip
    c = Coat(2); c.hanger(); c.body(0.74, 11, 0.235, 0.125, 3, 0.0, 1.0, puff=1.0); c.sleeves(0.60, 0.082, 0.062, False, puff=1.0); c.collar(0.075, 0.0); return c
def raincoat():          # with a hood hanging down its back
    c = Coat(3); c.hanger(); c.body(0.98, 8, 0.300, 0.165, 5, 0.05); c.sleeves(0.60, 0.078, 0.066); c.collar(0.035, 0.0); c.buttons((-0.22, -0.36, -0.50, -0.64)); c.pocket(-0.66, 0.10, 0.14, 0.05, 0.0)
    n = 9; c.grid([[(-0.056 - 0.020 * v - 0.085 * math.sin(v * math.pi * 0.96 + 0.12) ** 0.8 * (1 - u * u) ** 0.7, -0.052 - 0.215 * v * (1 - 0.35 * u * u), 0.098 * u * (1 - 0.30 * v)) for u in np.linspace(-1, 1, n)] for v in np.linspace(0, 1, 6)], CLOTH); return c
def jacket():            # a man's, open; one sleeve's caught inside it
    c = Coat(4); c.hanger(); c.body(0.80, 8, 0.235, 0.120, 3, 0.09, 0.8); c.sleeves(0.61, 0.068, 0.054, False, 0.03); c.collar(0.045, 0.34); c.buttons((-0.50, -0.62)); c.pocket(-0.58, 0.09, 0.12, 0.04, 0.0); return c


if __name__ == "__main__":
    import bpy, people; out = []; parts = []; COL = [(0.42, 0.33, 0.24), (0.3, 0.2, 0.2), (0.16, 0.13, 0.11), (0.44, 0.31, 0.2), (0.55, 0.55, 0.55)]
    for i, f in enumerate((overcoat, padded, raincoat, jacket)):
        P, N, U, L, F = f().done(); print(f.__name__, len(P), "points", len(F), "triangles"); out.append(("coat%d" % i, (P, N, U, L, F)))
        for t, (o, turn) in enumerate((((i * 0.75, 1.5, 0), -math.pi / 2), ((i * 0.75, 0.0, 0), 0.9))):
            m = np.array([[math.cos(turn), 0, math.sin(turn)], [0, 1, 0], [-math.sin(turn), 0, math.cos(turn)]])
            for q in range(5): k = F[U[F[:, 0], 0] == q]; len(k) and parts.append((P @ m.T, k, N @ m.T, COL[q], o))
    people.write(out, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "places", "coats.real")); pic = next((a for a in sys.argv[1:] if a.endswith(".png")), None)
    if pic: people.look(parts, pic, ((1.1, 0.75, 5.2, 1.1),), 1500, 1200, at=0.2, fov=34, samples=20)
