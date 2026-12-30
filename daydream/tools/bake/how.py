"""What the places' own files share (tools/bake/place.py): how each is made, its sun and sky, walls with holes in them, curtains."""
import math
import numpy as np
from real import *
from bits import *
from grow import *

HOW = {}                                   # place -> what's to be done
def place(*names):
    def f(q):
        for n in names: HOW[n] = q
        return q
    return f


def sun(L, toward, strength, col=(1.0, 0.88, 0.70), wide=0.012):
    """toward: which way it is. strength: how bright white paint is that faces it (the picture of the light holds up to 4)."""
    import bpy, math
    from mathutils import Vector
    d = bpy.data.lights.new("sun", "SUN"); d.energy = strength * math.pi; d.color = col; d.angle = wide; o = bpy.data.objects.new("sun", d); bpy.context.collection.objects.link(o); t = unit(toward); o.rotation_euler = Vector((-t[0], t[2], -t[1])).to_track_quat("-Z", "Y").to_euler()
    for q in L.lamps: q.visible_shadow = False


def sky(L, col=(0.6, 0.75, 1.0), strength=1.0, low=0.0):
    """low: how much of it there is below the horizon (nothing, or it gets in under the floors)."""
    w = L.scene.world; w.use_nodes = True; nt = w.node_tree; n = nt.nodes["Background"]; n.inputs[0].default_value = (*col, 1); n.inputs[1].default_value = strength
    if low < 1.0: g, x, m = nt.nodes.new("ShaderNodeNewGeometry"), nt.nodes.new("ShaderNodeSeparateXYZ"), nt.nodes.new("ShaderNodeMapRange"); m.inputs[1].default_value, m.inputs[2].default_value, m.inputs[3].default_value, m.inputs[4].default_value = 0.0, 0.03, strength, strength * low; nt.links.new(g.outputs["Incoming"], x.inputs[0]); nt.links.new(x.outputs[2], m.inputs[0]); nt.links.new(m.outputs[0], n.inputs[1])          # (incoming points back at the eye: up there it's negative)



def wall(b, a, c, y0, y1, thick, col, kind=PLAIN, holes=(), inside=None, kind2=PLAIN):
    """From a to c on the ground (along x or along z), with holes: [(from, to, low, high), ...] in metres along it. inside: what colour its other side is (the side that's on your right as you go from a to c, seen from above with z toward you)."""
    a, c = np.asarray(a, float), np.asarray(c, float); d = unit(c - a); long = np.linalg.norm(c - a); x = 0.0; n = np.array([-d[2], 0, d[0]]) * -1.0; cuts = sorted(holes)
    def bit(u0, u1, v0, v1):
        if u1 - u0 < 0.001 or v1 - v0 < 0.001: return
        parts = [(-0.5, 0.5, col, kind)] if inside is None else [(0.0, 0.5, col, kind), (-0.5, 0.0, inside, kind2)]
        for t0, t1, q, k in parts: p = a + d * u0 + n * thick * t0 + [0, v0, 0]; r = a + d * u1 + n * thick * t1 + [0, v1, 0]; b.span(p, r, q, k, r=0.003)
    xs = sorted({0.0, float(long)} | {float(min(max(q, 0), long)) for h in cuts for q in h[:2]}); runs = []
    for u0, u1 in zip(xs, xs[1:]):          # (upright strips, each with what's left of it; those that match go together)
        if u1 - u0 < 0.001: continue
        y = y0; left = []
        for h in sorted((h for h in cuts if h[0] < (u0 + u1) / 2 < h[1]), key=lambda h: h[2]):
            if h[2] > y: left.append((y, h[2]))
            y = max(y, h[3])
        if y < y1: left.append((y, y1))
        if runs and runs[-1][2] == left: runs[-1][1] = u1
        else: runs.append([u0, u1, left])
    for u0, u1, left in runs:
        for v0, v1 in left: bit(u0, u1, v0, v1)


def round_top(b, x, y, r, z0, z1, col, kind=PLAIN, n=14, top=None):
    """What turns the top of a square hole into a round one: x, y: the middle of the round part; z0, z1: through the wall; the hole reaches up to `top` (y + r)."""
    a = np.linspace(math.pi, 0, n + 1); X, Y = x + np.cos(a) * r, y + np.sin(a) * r; T = np.full(n + 1, top or y + r)
    for z, f in ((z1, 1), (z0, -1)): P = np.stack([np.stack([X, Y, 0 * X + z], -1), np.stack([X, T, 0 * X + z], -1)]); b.add(grid(P, np.broadcast_to([0, 0, float(f)], P.shape), P[..., :2], 2 * r, r, col, kind, 1.0, None, f < 0))
    P = np.stack([np.stack([X, Y, 0 * X + z0], -1), np.stack([X, Y, 0 * X + z1], -1)]); N = np.stack([-np.cos(a), -np.sin(a), 0 * a], -1); g = grid(P, np.stack([N, N]), np.stack([np.stack([a * r, 0 * a + z0], -1), np.stack([a * r, 0 * a + z1], -1)]), math.pi * r, abs(z1 - z0), col, kind)
    q = np.cross(g.P[g.F[0][1]] - g.P[g.F[0][0]], g.P[g.F[0][2]] - g.P[g.F[0][0]]); g.F = g.F if q @ g.N[g.F[0][0]] > 0 else g.F[:, ::-1].copy(); b.add(g)


def hoop(b, x, y, r, w, z0, z1, col, kind=PLAIN, a0=0.0, a1=math.pi, n=16):
    """A moulding round an arch, `w` wide: its face at z1 (toward z1 from z0), and its edges."""
    a = np.linspace(a0, a1, n + 1); d = np.stack([np.cos(a), np.sin(a), 0 * a], -1); c = np.array([x, y, 0.0]); s = 1 if z1 > z0 else -1; Z = np.array([0, 0, 1.0])
    for P, N in (([c + d * r + Z * z1, c + d * (r + w) + Z * z1], np.broadcast_to(Z * s, (2, n + 1, 3))), ([c + d * r + Z * z0, c + d * r + Z * z1], np.stack([-d, -d])), ([c + d * (r + w) + Z * z0, c + d * (r + w) + Z * z1], np.stack([d, d]))):
        g = grid(np.array(P), N, np.array(P)[..., :2], (a1 - a0) * r, w, col, kind); q = np.cross(g.P[g.F[0][1]] - g.P[g.F[0][0]], g.P[g.F[0][2]] - g.P[g.F[0][0]]); g.F = g.F if q @ g.N[g.F[0][0]] > 0 else g.F[:, ::-1].copy(); b.add(g)


def curtain(b, w, h, col=(0.95, 0.92, 0.86), folds=6, deep=0.035, seed=1, tied=0.0):
    """Hung from (0, 0, 0), along x, down. tied: gathered at the waist, to one side."""
    r = np.random.default_rng(seed); n = folds * 8 + 1; m = 10; u = np.linspace(0, 1, n); v = np.linspace(0, 1, m); X = np.zeros((m, n)); Z = np.zeros((m, n))
    for i, y in enumerate(v): pull = tied * math.exp(-((y - 0.62) / 0.22) ** 2) * 0.75 + tied * 0.35 * max(0, y - 0.62); X[i] = (u * (1 - pull)) * w; Z[i] = np.sin(u * folds * 2 * math.pi + 0.7 * math.sin(y * 3 + seed)) * deep * (0.55 + 0.45 * y) * (1 - pull * 0.5) + 0.012 * np.sin(u * 17 + y * 4 + seed)
    P = np.stack([X, np.repeat(-v[:, None] * h, n, 1), Z], -1); g = grid(P, None, np.stack([u[None].repeat(m, 0) * w * 1.4, -v[:, None].repeat(n, 1) * h], -1), w, h, col, CLOTH)
    if g.N[:, 2].mean() < 0: g.N = -g.N; g.F = g.F[:, ::-1].copy()
    b.add(g); q = Patch(g.P - g.N * 0 - np.array([0, 0, 0.003]) @ b.here[:3, :3].T * 0, -g.N, g.U, g.S, g.F[:, ::-1].copy(), w, h, col, CLOTH); q.P = q.P - q.N * -0.003; q.k = b.k; q.thing = b.now; b.now.patches.append(q)


def outlook(b, main, sides, low=(0.96, 0.985, 1.0), high=(0.70, 0.86, 1.0), layer=9, seed=3):
    """The sky you see out of windows: not in the light's way, nor in its picture. sides: [(a, c, profile), ...]: from a to c (x, z) and up, profile: [(how much further in, y), ...]. It faces the side that's on the left as you go."""
    t = b.thing(main.name); t.layer = layer; was = b.now; b.now = t; r = np.random.default_rng(seed)
    for a, c, prof in sides:
        a, c = np.array([a[0], 0, a[1]], float), np.array([c[0], 0, c[1]], float); d = unit(c - a); n = np.array([d[2], 0, -d[0]]); L = np.linalg.norm(c - a); m = max(4, int(L / 1.5)); y0, y1 = prof[0][1], prof[-1][1]; P, C = [], []; cloud = r.normal(0, 1, (len(prof) * 2, m + 1))
        from scipy import ndimage as nd
        cloud = nd.gaussian_filter(cloud, (0.8, 1.6)); cloud /= np.abs(cloud).max()
        for i, (q, y) in enumerate(prof): P.append([a + d * L * j / m + n * q + [0, y, 0] for j in range(m + 1)]); f = (y - y0) / max(y1 - y0, 0.01); C.append([np.clip(np.array(low) * (1 - f) + np.array(high) * f + max(0, cloud[i, j]) * 0.22, 0, 1.0) for j in range(m + 1)])
        P = np.array(P); g = grid(P, np.broadcast_to(n, P.shape), P[..., :2] * 0, L, 6, (1, 1, 1), LIT); g.col = np.array(C).reshape(-1, 3); q = np.cross(g.P[g.F[0][1]] - g.P[g.F[0][0]], g.P[g.F[0][2]] - g.P[g.F[0][0]]); g.F = g.F if q @ n > 0 else g.F[:, ::-1].copy(); b.add(g)
    b.now = was
