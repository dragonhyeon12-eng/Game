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



def pane_of_sky(L, at_, toward, w, h, bright, col=(0.93, 0.96, 1.0)):
    """The light of a window, just inside it: a room lit through small ones would take for ever otherwise."""
    import bpy, math
    from mathutils import Vector
    d = bpy.data.lights.new("pane", "AREA"); d.shape = "RECTANGLE"; d.size, d.size_y = w, h; d.energy = bright * w * h * math.pi; d.color = col; o = bpy.data.objects.new("pane", d); bpy.context.collection.objects.link(o); o.location = (at_[0], -at_[2], at_[1]); o.rotation_euler = Vector((toward[0], -toward[2], toward[1])).to_track_quat("-Z", "Y").to_euler(); o.visible_camera = o.visible_glossy = False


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


def halt_skip(q, o):
    """What of the little platform (scripts/plain.gd, halt) is made again here."""
    if q[0] == "box":
        c, z, k = q[2], q[3], q[5]; w = np.array([q[1][3] + c[0], q[1][7] + c[1], q[1][11] + c[2]]) - np.asarray(o, float)
        return abs(w[0] + 6.4) < 1.6 and (abs(z[2] - 120.0) < 0.01 or (k == BOARD and abs(z[0] - 2.3) < 0.01)) or np.abs(np.array(z) - [1.9, 0.06, 0.42]).max() < 1e-3 or np.abs(np.array(z) - [4.4, 0.10, 2.2]).max() < 1e-3
    return False


def halt(b, o, seed=1):
    """The small platform: what makes it one. o: as in scripts/plain.gd."""
    r = np.random.default_rng(seed); green, white, steel, wood = (0.52, 0.72, 0.70), (0.96, 0.95, 0.93), (0.45, 0.46, 0.47), (0.80, 0.62, 0.42)
    with at(b, np.asarray(o, float) + [10, 0, 0.5]):
        for i in range(8): z = -3.92 + i * 0.975; b.box((-13.86 + r.normal(0, 0.006), 0.275 + r.normal(0, 0.003), z), (0.42, 0.075, 0.965), tuple(np.array((0.90, 0.88, 0.84)) * r.uniform(0.94, 1.03)), SLAB, r.normal(0, 0.004), r=0.02)          # coping
        with at(b, (-16.36, 0, 0), math.pi / 2):
            for s in (-0.72, 0.72): rail(b, -60, 60, s, 0.10)
            bed(b, -60, 60, [(-1.75, 0.01), (-1.35, 0.075), (-0.4, 0.085), (0.4, 0.085), (1.35, 0.075), (1.75, 0.01)], (0.56, 0.52, 0.50), 0.5, 0.022, seed)
            for i in range(120): b.box((-59.7 + i * 1.0 + r.normal(0, 0.03), 0.055 + r.normal(0, 0.004), r.normal(0, 0.03)), (0.24, 0.10, 2.3), tuple(np.array((0.50, 0.42, 0.36)) * r.uniform(0.78, 1.12)), BOARD, r.normal(0, 0.02), faces="xXYzZ", r=0.012)
        # the shelter: rafters, a roof of boards with a lip and a gutter, braces, a back with a notice on it
        for i in range(7): b.box((-12.05 + i * 0.665, 2.73, 1.98), (0.06, 0.10, 2.10), tuple(q * 0.94 for q in green), BOARD, tilt=(0.035, 0, 0))
        for z in (1.15, 2.4): b.box((-10.05, 2.64, z), (4.2, 0.10, 0.08), tuple(q * 0.94 for q in green), BOARD)
        for i in range(11): b.box((-10.05, 2.815 + 0.006 * (i % 2) - (0.95 + i * 0.205 - 1.98) * 0.035, 0.95 + i * 0.205), (4.46 + r.normal(0, 0.012), 0.026, 0.20), tuple(np.array(green) * r.uniform(0.92, 1.05)), BOARD, r.normal(0, 0.003), tilt=(0.035, 0, 0))
        b.box((-10.05, 2.80, 0.83), (4.5, 0.14, 0.03), white, BOARD); b.tube([(-12.28, 2.70, 3.10), (-7.82, 2.69, 3.10)], 0.045, steel, METAL, 9); b.tube([(-7.86, 2.69, 3.10), (-7.86, 2.50, 3.08), (-7.86, 2.30, 2.52), (-7.86, 0.36, 2.50), (-7.86, 0.30, 2.62)], 0.028, steel, METAL, 8, 0.06)
        for x in (-11.5, -8.6): b.box((x, 0.31, 2.4), (0.22, 0.05, 0.22), steel, METAL); [b.box((x + s * 0.20, 2.42, 2.4), (0.045, 0.50, 0.045), green, BOARD, tilt=(0, 0, -s * 0.785)) for s in (-1, 1)]; b.box((x, 2.44, 2.20), (0.045, 0.46, 0.045), green, BOARD, tilt=(-0.785, 0, 0))
        for i in range(7): b.box((-11.36 + i * 0.44, 1.55, 2.47), (0.425, 1.85 + r.normal(0, 0.01), 0.022), tuple(np.array(white) * r.uniform(0.93, 1.0)), BOARD, faces="xXyYzZ")
        b.box((-9.2, 1.72, 2.448), (0.72, 0.92, 0.03), tuple(q * 0.7 for q in green), BOARD); b.box((-9.2, 1.72, 2.430), (0.62, 0.82, 0.004), (0.93, 0.91, 0.85), PLAIN, faces="z", r=0.0); [b.box((-9.2 + (0.13 if j % 2 else -0.13), 2.02 - (j // 2) * 0.062, 2.427), (0.17 + 0.05 * ((j * 7) % 3), 0.012, 0.002), (0.42, 0.42, 0.46), PLAIN, faces="z", r=0.0) for j in range(18)]
        for k in range(3): b.box((-10.05, 0.735 + 0.004 * k * (k - 2), 2.44 + k * 0.155), (1.90 + r.normal(0, 0.006), 0.040, 0.135), tuple(np.array(wood) * r.uniform(0.86, 1.05)), BOARD, r=0.01)
        for k in range(2): b.box((-10.05, 1.00 + k * 0.17, 2.84), (1.90, 0.13, 0.03), tuple(np.array(wood) * r.uniform(0.86, 1.05)), BOARD, tilt=(0.12, 0, 0), r=0.01) if False else None
        b.tube([(-10.05, 2.66, 1.7), (-10.05, 2.50, 1.7)], 0.008, steel, METAL, 6); b.lathe((-10.05, 2.36, 1.7), (0, 1, 0), [(0, 0.17), (0.05, 0.13), (0.12, 0.045), (0.16, 0.035)], (0.30, 0.42, 0.40), METAL, 18, caps=False); b.lathe((-10.05, 2.355, 1.7), (0, 1, 0), [(0.10, 0.045), (0.05, 0.125), (0, 0.168)], (0.95, 0.95, 0.92), METAL, 18, caps=False); b.lump((-10.05, 2.39, 1.7), (0.045, 0.055, 0.045), (0.98, 0.96, 0.88), PLAIN, 0, 1, (8, 12))
        with at(b, (-12.55, 0.28, 1.9), 0.3): bin_(b)
        # flowers in a trough, weeds in the joints, and round the foot of it
        b.box((-8.1, 0.44, -3.75), (1.2, 0.30, 0.36), tuple(np.array(wood) * 0.86), BOARD, r=0.01); b.box((-8.1, 0.585, -3.75), (1.12, 0.02, 0.28), (0.30, 0.22, 0.16), EARTH, faces="Y")
        for i in range(4): bush(b, (-8.55 + i * 0.30, 0.57, -3.75), seed * 9 + i, (0.17, 0.32, 0.16), ["broad", "slim"][i % 2], 0.17, 26, 0.5, 0.6)
        for i in range(16):
            x, z = [(r.uniform(-13.8, -6.1), -4.52), (r.uniform(-13.8, -6.1), 3.52), (-5.9, r.uniform(1.6, 3.3)), (-14.2, r.uniform(-4.2, 3.2))][i % 4]; blades(b, (x, 0.0, z), seed * 50 + i, r.uniform(0.25, 0.5), 3)
        b.tube([(-12.95, 0.28, -3.7), (-12.95, 3.35, -3.7), (-12.95, 3.62, -3.55), (-12.95, 3.66, -3.2)], 0.032, green, METAL, 9, 0.12); b.lathe((-12.95, 0.28, -3.7), (0, 1, 0), [(0, 0.09), (0.12, 0.085), (0.30, 0.05), (0.34, 0.032)], green, METAL, 12, caps=False); b.lathe((-12.95, 3.42, -3.18), (0, 1, 0), [(0, 0.20), (0.05, 0.15), (0.16, 0.06), (0.24, 0.03)], green, METAL, 18, caps=False); b.lathe((-12.95, 3.415, -3.18), (0, 1, 0), [(0.14, 0.06), (0.05, 0.145), (0, 0.198)], (0.95, 0.95, 0.92), METAL, 18, caps=False); b.lump((-12.95, 3.46, -3.18), (0.06, 0.075, 0.06), (0.98, 0.96, 0.88), PLAIN, 0, 1, (8, 12))
