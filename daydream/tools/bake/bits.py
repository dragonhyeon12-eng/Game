"""Things that make a place look used: pipes, vents, boxes on walls, rails, bins, bags. Each is put where `at` says; +z is out from the wall."""
import math
import numpy as np
from real import *

STEEL, DARK, RED, YEL, WHITE, OLD = (0.62, 0.64, 0.65), (0.26, 0.27, 0.29), (0.74, 0.22, 0.18), (0.93, 0.70, 0.22), (0.93, 0.93, 0.90), (0.55, 0.53, 0.50)


class at:
    """with at(b, p, turn): ... shapes in there are measured from p, turned about y"""
    def __init__(s, b, p, turn=0.0, tilt=(0, 0), big=1.0): s.b, s.m = b, move(p, rot(tilt[0], turn, tilt[1]) * big)
    def __enter__(s): s.was = s.b.here; s.b.here = s.was @ s.m; return s.b
    def __exit__(s, *a): s.b.here = s.was


def pipes(b, a, c, rs, cols, gap=0.03, every=2.2, down=(0, -1, 0), kind=METAL, n=8, reach=0.12):
    """Several, side by side, from a to c, on brackets. down: which way they lie from what they hang on."""
    a, c = np.asarray(a, float), np.asarray(c, float); d = unit(c - a); down = np.asarray(down, float); side = unit(np.cross(d, down)); w = sum(rs) * 2 + gap * (len(rs) - 1); at_ = -w / 2; l = np.linalg.norm(c - a); where = []
    for r, col in zip(rs, cols): o = side * (at_ + r) + down * (reach + r); b.tube([a + o, c + o], r, col, kind, n); where.append(o); at_ += r * 2 + gap
    m = max(1, int(l / every))
    for i in range(m + 1):
        p = a + d * (l * (i + 0.5) / (m + 1)); deep = reach + 0.004; e = side * (w / 2 + 0.03)
        b.tube([p - e, p - e + down * deep, p + e + down * deep, p + e], 0.008, OLD, METAL, 5)
        for r, o in zip(rs, where): b.lathe(p + o - d * 0.012, d, [(0, r + 0.006), (0.024, r + 0.006)], OLD, METAL, n, caps=False)
    return where


def joint(b, p, d, r, col): p = np.asarray(p, float); d = unit(d); b.lathe(p - d * 0.05, d, [(0, r + 0.004), (0, r + 0.022), (0.03, r + 0.022), (0.03, r + 0.008), (0.07, r + 0.008), (0.07, r + 0.022), (0.10, r + 0.022), (0.10, r + 0.004)], col, METAL, 10, caps=False)


def cable(b, pts, r, col, sag=0.0, n=5, steps=6):
    """Hung from each point to the next."""
    out = []
    for a, c in zip(pts, pts[1:]):
        a, c = np.asarray(a, float), np.asarray(c, float)
        for i in range(steps): t = i / steps; out.append(a + (c - a) * t - np.array([0, sag * 4 * t * (1 - t), 0]))
    b.tube(out + [np.asarray(pts[-1], float)], r, col, CLOTH, n, caps=False)


def duct(b, a, c, w, h, col=(0.72, 0.74, 0.75), every=1.5, vents=()):
    """A square one along x, hung from above; vents: how far along there are grilles, on its -z side."""
    x0, x1 = a[0], c[0]; y, z = a[1], a[2]; b.span((x0, y - h / 2, z - w / 2), (x1, y + h / 2, z + w / 2), col, METAL, "yYzZxX", r=0.004); n = int((x1 - x0) / every)
    for i in range(n + 1): x = x0 + 0.02 + (x1 - x0 - 0.04) * i / n; b.span((x - 0.018, y - h / 2 - 0.022, z - w / 2 - 0.022), (x + 0.018, y + h / 2 + 0.022, z + w / 2 + 0.022), tuple(q * 0.94 for q in col), METAL, r=0.0)
    for v in vents:
        b.span((v - 0.33, y - h * 0.33, z - w / 2 - 0.014), (v + 0.33, y + h * 0.33, z - w / 2), tuple(q * 0.9 for q in col), METAL, "yYzxX"); b.span((v - 0.29, y - h * 0.27, z - w / 2 - 0.016), (v + 0.29, y + h * 0.27, z - w / 2 - 0.012), (0.10, 0.10, 0.11), PLAIN, "z")
        for k in range(6): b.box((v, y - h * 0.24 + k * h * 0.096, z - w / 2 - 0.022), (0.60, 0.004, 0.034), col, METAL, faces="yYz", tilt=(0.5, 0, 0))


def near(col, base): return tuple(min(1.0, a / b) for a, b in zip(col, base))          # (what to paint a model with, for it to come out `col`)


def vent(b, w=0.6, h=0.4, col=(0.80, 0.80, 0.78)):
    """A grille in a wall."""
    b.put("vent", big=(w / 0.6, h / 0.4, 1.0), tint=near(col, (0.82, 0.82, 0.80)))


def cabinet(b, w=0.5, h=0.7, d=0.18, col=(0.66, 0.70, 0.68), vents=True, lock=True): b.put("cabinet", big=(w / 0.5, h / 0.7, d / 0.18), tint=near(col, (0.66, 0.70, 0.68)))


def hose(b): b.put("hose"); b.box((0, 0, 0.206), (0.64, 0.80, 0.004), (0.86, 0.92, 0.92), GLASS, faces="Z")


def extinguisher(b): b.put("extinguisher")


def speaker(b): b.put("speaker")
def camera_(b): b.put("camera")
def dome(b): b.put("dome")
def sprinkler(b): b.put("sprinkler")


def tubes(b, on=True):
    """A pair of lamps in their tray."""
    b.put("strip"); [b.tube([(-1.50, -0.022, z), (1.50, -0.022, z)], 0.019, (1.0, 0.995, 0.97) if on else (0.66, 0.67, 0.68), LIT if on else PLAIN, 8) for z in (-0.055, 0.055)]


def bin_(b, col=(1, 1, 1)): b.put("bin", tint=col)


def door(b, w=1.0, h=2.1, col=(0.60, 0.68, 0.66), window=True):
    """A steel one, shut, in a frame."""
    b.put("steel_door", big=(w, h / 2.1, 1.0), tint=near(col, (0.86, 0.86, 0.85)))


def phone(b): b.put("phone"); [b.box((s * 0.34, 0.02, 0.20), (0.012, 0.86, 0.40), (0.80, 0.88, 0.90), GLASS) for s in (-1, 1)]


def line_map(b): b.put("map_case")


def arrow(b, s=0.3, col=DARK, z=0.0, turn=0.0):
    """Flat, pointing up."""
    with at(b, (0, 0, z), 0.0, (0, turn)): b.box((0, -0.12 * s, 0), (0.16 * s, 0.72 * s, 0.003), col, PLAIN, faces="Z", r=0.0); b.tri((-0.36 * s, 0.10 * s, 0.0015), (0.36 * s, 0.10 * s, 0.0015), (0, 0.52 * s, 0.0015), col, PLAIN)


def hanging_sign(b, up=0.9): b.put("hanging_sign")


def wet_floor(b): b.put("wet_floor")


def bucket(b): b.put("bucket")


def suitcase(b): b.put("suitcase")


def umbrella(b): b.put("umbrella")


def paper(b): b.put("newspaper")


def cup(b): b.put("cup")


def rail(b, x0, x1, z, y=-1.02, big=1.0):
    """A railway line along x: its foot, its web, its head."""
    b.span((x0, y - 0.012, z - 0.070), (x1, y + 0.012, z + 0.070), (0.44, 0.36, 0.31), METAL, "YzZ", r=0.0); b.span((x0, y + 0.012, z - 0.012), (x1, y + 0.095, z + 0.012), (0.42, 0.33, 0.28), METAL, "zZ", r=0.0); b.span((x0, y + 0.092, z - 0.036), (x1, y + 0.140, z + 0.036), (0.66, 0.66, 0.67), METAL, "yYzZ", r=0.008)


def bed(b, x0, x1, prof, col=(0.50, 0.47, 0.45), step=0.55, rough=0.030, seed=4):
    """Stones between the lines: prof = [(z, y), ...]."""
    rng = np.random.default_rng(seed); zs = np.concatenate([np.linspace(prof[i][0], prof[i + 1][0], max(2, int(abs(prof[i + 1][0] - prof[i][0]) / 0.30) + 1))[:-1] for i in range(len(prof) - 1)] + [[prof[-1][0]]]); ys = np.interp(zs, [p[0] for p in prof], [p[1] for p in prof]) if prof[-1][0] > prof[0][0] else np.interp(-zs, [-p[0] for p in prof], [p[1] for p in prof]); n = max(1, int(round((x1 - x0) / 8))); c = int(8 / step) + 1; rows = (c - 1) * n + 1; xs = np.linspace(x0, x1, rows); j = rng.normal(0, 1, (len(zs), rows)); j = (j + np.roll(j, 1, 1)) * 0.5; j[0] = j[-1] = 0
    for i in range(n):
        s = slice(i * (c - 1), (i + 1) * (c - 1) + 1); X, Z = np.meshgrid(xs[s], zs); P = np.stack([X, ys[:, None] + j[:, s] * rough, Z], -1); b.add(up(grid(P, None, np.stack([X, -Z], -1), 8, abs(zs[-1] - zs[0]), col, GRAVEL)))


def up(g):
    """Whichever way it was made, it faces up."""
    a, c, d = (g.P[g.F[:, i]] for i in range(3))
    if np.cross(c - a, d - a)[:, 1].mean() < 0: g.F = g.F[:, ::-1].copy()
    if g.N[:, 1].mean() < 0: g.N = -g.N
    return g


def sliver(b, p, turn, r=0.3, high=0.05, col=(0.80, 0.78, 0.75), kind=SLAB, seed=0, tilt=(0, 0)):
    """Something thin that's broken: glass, a ceiling tile."""
    rng = np.random.default_rng(seed); n = rng.integers(5, 8); a = np.sort(rng.uniform(0, 2 * math.pi, n)); 
    if np.max(np.diff(np.append(a, a[0] + 2 * math.pi))) > 2.4: a = np.linspace(0, 2 * math.pi, n, endpoint=False) + rng.uniform(0, 0.5, n)
    q = np.stack([np.cos(a), np.sin(a)], 1) * r * rng.uniform(0.6, 1.1, (n, 1))
    with at(b, p, turn, tilt):
        top = [(x, high, -z) for x, z in q]; b.add(Patch(top, [[0, 1, 0]] * n, q, (q - q.min(0)) / np.ptp(q, 0), [[0, i, i + 1] for i in range(1, n - 1)], *np.ptp(q, 0), col, kind))
        for i in range(n): u, v = q[i], q[(i + 1) % n]; b.quad((u[0], 0, -u[1]), (v[0], 0, -v[1]), (v[0], high, -v[1]), (u[0], high, -u[1]), (0.62, 0.60, 0.57), CONCRETE)


def shard(b, p, turn, r=0.3, high=0.05, col=(1, 1, 1), kind=None, seed=0, tilt=(0, 0)):
    """A broken piece of floor; and the small stuff that came off with it, now and then."""
    if kind == CONCRETE and seed % 4 == 1: b.put("chunk", p, turn, (tilt[0] * 0.4, tilt[1] * 0.4), min(1.3, r / 0.20), tint=(0.95, 0.94, 0.92)); return
    k = "slab%d" % (seed % 3 + 1); b.put(k, p, turn, tilt, (r / (0.24, 0.17, 0.13)[seed % 3], high / 0.05, r / (0.24, 0.17, 0.13)[seed % 3]), tuple(np.clip(np.asarray(col[:3], float) / 0.80, 0, 1)) if kind else col)
    if seed % 4 == 0: b.put("crumbs" if seed % 8 else "pebbles", (p[0] + 0.1, p[1], p[2] + 0.05), turn * 1.7, (0, 0), 0.7 + r)


def vine(b, a, l, seed=0, r=0.010, col=(0.40, 0.33, 0.22), away=(0, 0, 1), sway=0.10):
    """Hanging down, or climbing (l < 0). -> its points, for leaves."""
    rng = np.random.default_rng(seed); n = max(4, int(abs(l) / 0.22)); p = np.asarray(a, float); out = [p.copy()]; d = np.zeros(3); away = np.asarray(away, float); side = np.cross(away, [0, 1, 0])
    for i in range(n): d = d * 0.7 + side * rng.normal(0, sway * 0.4) + away * rng.normal(0, sway * 0.12); p = p + np.array([0, -l / n, 0]) + d; out.append(p.copy())
    b.tube(out, np.linspace(r, r * 0.35, len(out)), col, BARK, 5, caps=False); return out
