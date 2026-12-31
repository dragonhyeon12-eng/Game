"""14, the street with the pink houses at night: tipped, sunk, stacked, turned over, and a hole where the crossing was. (scripts/places/nobody.gd)
What there's one of is lit by the street lamps, all of them on. What there are many of is lit by nothing but the sky, somewhere by itself: the game puts the lamps on it."""
from how import *
import suburb
from suburb import same, PINK, TRIM, ROOF, PAPER, W, D, EAVE, PEAK

HEAD, POWER, SODIUM = (0, 5.50, 1.56), 27 * math.pi, (1.0, 0.60, 0.26)          # (as in scripts/places/nobody.gd and shaders/common.gdshaderinc)
AWAY = np.array([-900.0, 0, 900.0]); NIGHT, OPEN = 0.018, 1.0
PIT, DOWN = np.array([112.0, 0, -50.0]), 11.0; DIRT, ROAD_, DEEP = np.array((0.30, 0.235, 0.18)), np.array((0.30, 0.30, 0.315)), (0.035, 0.032, 0.036)
def frame(x, y, z, turn=0, pitch=0, roll=0): return move((x, y, z), rot(*(math.radians(q) for q in (pitch, turn, roll))))
A, B, C, D_ = frame(30, -0.42, -13, -2, 0, -7), frame(81.5, 4.72, -35.0, -90), frame(56, 2.93, -65, 0, 0, 180), frame(106.4, -10.98, -51.6, 90, -2, 2.5)
HALVES = [(frame(123.4, -0.1, -36.6, -49, 0, 2), 1), (frame(125.2, -0.15, -57.8, 210, 2, -2), -1)]
def to(m, p): return m[:3, :3] @ np.asarray(p, float) + m[:3, 3]
def rough(p, k=1.0, seed=0.0): x, y, z = (np.asarray(q, float) * k for q in p); return (np.sin(x * 1.3 + 1.7 * np.sin(z * 0.9 + seed)) * np.cos(y * 1.9 + z * 0.7 + seed) + 0.5 * np.sin(x * 2.9 + y * 3.7 + seed * 2) * np.cos(z * 3.1 - y * 1.3) + 0.27 * np.sin(x * 6.7 - z * 5.9 + seed) * np.sin(y * 7.3 + x * 2.1)) / 1.5


def edge(): return np.array([PIT[[0, 2]] + np.array([math.cos(a), math.sin(a)]) * (14.0 + math.sin(i * 2.3) + 0.8 * math.sin(i * 5.1 + 1.0)) for i in range(26) for a in (2 * math.pi * i / 26,)])


def facing(g, way):
    """Made to face `way` (a function of a point), whichever way it was laid out. (Most of it: a lump in the middle may look anywhere.)"""
    A, B, C = (g.P[g.F[:, i]] for i in range(3)); q = np.cross(B - A, C - A); some = np.linspace(0, len(g.F) - 1, min(len(g.F), 60)).astype(int); w = np.array([np.asarray(way(p), float) for p in A[some]]); w /= np.linalg.norm(w, axis=1, keepdims=True) + 1e-9
    if (q[some] * w).sum() < 0: g.F = g.F[:, ::-1].copy()
    if (g.N[g.F[some, 0]] * w).sum() < 0: g.N = -g.N
    return g


def pit(b, rng):
    e = edge(); n = 5; c = PIT[[0, 2]]; rim = np.array([e[i] * (1 - k / n) + e[(i + 1) % 26] * k / n for i in range(26) for k in range(n)]); foot = np.array([c + (p - c) * (0.86 + 0.04 * math.sin(i * 3.7)) for i, p in enumerate(e)]); low = np.array([foot[i] * (1 - k / n) + foot[(i + 1) % 26] * k / n for i in range(26) for k in range(n)]); m = len(rim); out = rim - c; out /= np.linalg.norm(out, axis=1, keepdims=True)
    # down the side: tarmac and paving at the top, a lip that hangs over, then what's under every street
    ys = [0.0, -0.06, -0.30, -0.34, -0.62, -1.0, -1.5, -2.1, -2.8, -3.6, -4.5, -5.4, -6.3, -7.2, -8.1, -9.0, -9.8, -10.4, -10.8, -11.02]; rows, cols = [], []
    for j, y in enumerate(ys):
        t = -y / DOWN; p = rim * (1 - t) + low * t; k = rough((rim[:, 0], np.full(m, y * 1.4), rim[:, 1]), 0.55, 3.0); k2 = rough((rim[:, 0], np.full(m, y * 2.0), rim[:, 1]), 1.9, 9.0); shelf = 0.45 * (0.5 + 0.5 * math.sin(y * 1.9)) ** 3
        push = 0.0 if j < 1 else -0.02 + 0.05 * k2 if j < 3 else (0.32 + 0.34 * k + 0.12 * k2) if j < 7 else 0.16 + 0.42 * k + 0.16 * k2 - shelf * 0.5 * (y > -9); push = np.maximum(push, -0.30) * (1.0 if j < len(ys) - 2 else 0.25)
        q = p + out * np.reshape(push * np.ones(m), (-1, 1)); q = np.concatenate([q, q[:1]]); rows.append(np.stack([q[:, 0], np.full(m + 1, y) + (0 if j < 3 or j == len(ys) - 1 else 0.10 * np.concatenate([k2, k2[:1]])), q[:, 1]], 1))
        band = ROAD_ * 0.8 if j < 3 else np.array((0.40, 0.36, 0.30)) if y > -0.9 else np.array((0.33, 0.24, 0.17)) if y > -3 else np.array((0.40, 0.29, 0.20)) if y > -6 else np.array((0.26, 0.21, 0.175)); f = (1 + 0.22 * k2 + 0.10 * k)[:, None]; col = np.clip(band * f, 0, 1); cols.append(np.concatenate([col, col[:1]]))
    P, C_ = np.array(rows), np.array(cols); long = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P[8], axis=0), axis=1))])
    for lo, hi in ((0, 3), (2, len(ys))):          # the crust, and the earth
        for i in range(0, m, 10):          # (in pieces 5 m wide or so, each laid out by itself)
            s = slice(i, i + 11); q = P[lo:hi, s]; U = np.stack(np.broadcast_arrays(long[s][None], q[..., 1]), -1); g = grid(q, None, U, long[min(i + 10, m)] - long[i], abs(ys[hi - 1] - ys[lo]) * 1.15, C_[lo:hi, s], ROAD if lo == 0 else EARTH); b.add(facing(g, lambda p: PIT - [p[0], 0, p[2]]))
    # its floor: heaped at the sides, trodden in the middle
    lie = lambda x, z: 0.05 * rough((x, 0 * x, z), 0.9, 2.0) + 0.035 * rough((x, 0 * x, z), 2.7, 5.0) - 0.03; soil = lambda x, z: np.clip(np.array((0.27, 0.215, 0.17)) * (1 + 0.25 * rough((x, 0 * x, z), 1.3, 4.0)[..., None]), 0, 1); r = np.concatenate([[0.0], np.linspace(0.12, 1.0, 13)]); Q = np.array([np.concatenate([c + (low - c) * k * 1.02, (c + (low - c) * k * 1.02)[:1]]) for k in r]); F = np.stack([Q[..., 0], -DOWN + lie(Q[..., 0], Q[..., 1]), Q[..., 1]], -1); near_ = (D_[0, 3] - 4.4, D_[2, 3] - 4.4, D_[0, 3] + 4.4, D_[2, 3] + 4.4)
    for i in range(0, m, 26):
        for j0, j1 in ((0, 6), (6, 10), (10, 13)):
            q = F[j0:j1 + 1, i:i + 27]; g = facing(grid(q, None, q[..., [0, 2]], 0.2 * 2 * math.pi * 12.0 * r[j1], 12.0 * (r[j1] - r[j0]), soil(q[..., 0], q[..., 2]), EARTH), lambda p: (0, 1, 0)); t = g.P[g.F]; g.F = g.F[~((t[..., 0] > near_[0]) & (t[..., 0] < near_[2]) & (t[..., 2] > near_[1]) & (t[..., 2] < near_[3])).all(1)]; b.add(g)
    X, Z = np.meshgrid(np.linspace(near_[0], near_[2], 37), np.linspace(near_[1], near_[3], 37))          # (finer round the house that's down there: there's no ground in it)
    for i in range(0, 36, 18):
        for j in range(0, 36, 18): s = slice(i, i + 19), slice(j, j + 19); x, z = X[s], Z[s]; g = facing(grid(np.stack([x, -DOWN + lie(x, z) - 0.012, z], -1), None, np.stack([x, z], -1), 4.4, 4.4, soil(x, z), EARTH), lambda p: (0, 1, 0)); t = np.abs(g.P[g.F].mean(1) - D_[:3, 3]); g.F = g.F[~((t[:, 0] < 2.62) & (t[:, 2] < 3.42))]; b.add(g)
    side = lambda a, y: next(P[j, i] * (1 - t) + P[j + 1, i] * t for i in (int(a / (2 * math.pi) * m) % m,) for j in (max(0, min(len(ys) - 2, sum(1 for v in ys if v > y) - 1)),) for t in (np.clip((ys[j] - y) / (ys[j] - ys[j + 1]), 0, 1),))
    for k in range(17): a = k * 0.37 + rng.uniform(-0.1, 0.1); y = rng.uniform(-0.75, -0.40) if k % 4 else rng.uniform(-4.5, -2.0); b.put("roots", side(a, y) - np.array([math.cos(a), 0, math.sin(a)]) * 0.02, -a - math.pi / 2, (0, rng.uniform(-0.2, 0.2)), (rng.uniform(0.8, 1.3), rng.uniform(0.9, 1.7), 1.0))
    for a, y, q in ((0.55, -1.5, 1.2), (2.4, -1.9, 1.5), (3.75, -1.3, 1.0), (5.2, -2.4, 1.7), (4.4, -1.6, 0.8)): b.put("broken_main", side(a, y), -a - math.pi / 2, (rng.uniform(0.0, 0.2), 0), q)
    for i in range(60):                    # what's come down: road, stones, bricks
        a, t = rng.uniform(0, 2 * math.pi), 1 - rng.uniform(0, 0.5) ** 1.5; p = c + (low[int(a / (2 * math.pi) * m) % m] - c) * t * 0.94; p = np.array([p[0], -DOWN, p[1]])
        if abs(p[2] + 51.6) < 1.5 and p[0] > 104 or np.linalg.norm(p - D_[:3, 3]) < 4.6: continue
        if i % 5 == 0: b.put(["road_a", "road_b", "road_c"][i // 5 % 3], p + [0, rng.uniform(0.10, 0.30), 0], rng.uniform(0, 6), (rng.uniform(-0.5, 0.5), rng.uniform(-0.4, 0.4)), rng.uniform(0.6, 0.9))
        else: sliver(b, p + [0, 0.02, 0], rng.uniform(0, 6), rng.uniform(0.12, 0.42), rng.uniform(0.05, 0.16), tuple(ROAD_ * rng.uniform(0.7, 1.3)) if i % 2 else tuple(np.array((0.62, 0.34, 0.27)) * rng.uniform(0.7, 1.1)), ROAD if i % 2 else BRICK, i, (rng.uniform(-0.4, 0.4), rng.uniform(-0.4, 0.4)))
    for i in range(26):                    # and along the edge of it, what hasn't yet
        a = rng.uniform(0, 2 * math.pi); p = rim[int(a / (2 * math.pi) * m) % m] + out[int(a / (2 * math.pi) * m) % m] * rng.uniform(0.2, 1.6)
        if p[1] < -62 and p[0] > 108: continue          # (where you go down)
        sliver(b, (p[0], 0.0, p[1]), rng.uniform(0, 6), rng.uniform(0.10, 0.34), rng.uniform(0.03, 0.10), tuple(ROAD_ * rng.uniform(0.8, 1.2)), ROAD, 100 + i, (rng.uniform(-0.1, 0.1), rng.uniform(-0.1, 0.1)))
    return side


def cracked(b, wide, long, seed, cell=1.05, thick=0.26, line=True):
    """Road that's gone down in one go, more or less: its top at y = 0, along z, in pieces that have moved against each other."""
    from scipy.spatial import Voronoi
    r = np.random.default_rng(seed); nx, nz = max(2, round(wide / cell)), max(2, round(long / cell)); p = np.array([[(i + 0.5 + r.uniform(-0.36, 0.36)) / nx * wide - wide / 2, (j + 0.5 + r.uniform(-0.36, 0.36)) / nz * long - long / 2] for i in range(nx) for j in range(nz)]); m = [p]
    for a, h in ((0, wide), (1, long)):
        for s in (-1, 1): q = p.copy(); q[:, a] = s * h - q[:, a]; m.append(q)
    v = Voronoi(np.concatenate(m)); hx, hz = wide / 2, long / 2
    def worn_(q):                          # (its sides aren't straight)
        q = np.array(q); s = max(0.0, 1 - (hx - abs(q[0])) / 0.3); q[0] -= np.sign(q[0]) * s * (0.10 + 0.22 * hash3((round(q[0], 2), 0, round(q[1], 2)), seed)); return q
    for i in range(len(p)):
        poly = np.array([v.vertices[k] for k in v.regions[v.point_region[i]]]); a = np.arctan2(poly[:, 1] - p[i, 1], poly[:, 0] - p[i, 0]); poly = np.array([worn_(q) for q in poly[np.argsort(-a)]]); mid = poly.mean(0); poly = mid + (poly - mid) * (1 - r.uniform(0.008, 0.022) / 0.5); n = len(poly)
        lift = r.uniform(-0.018, 0.012); tx, tz = r.normal(0, 0.011, 2); y = lambda q: lift + tx * (q[:, 0] - mid[0]) + tz * (q[:, 1] - mid[1]); top = np.stack([poly[:, 0], y(poly), poly[:, 1]], 1); inner = mid + (poly - mid) * 0.965; t2 = np.stack([inner[:, 0], y(inner) + 0.008, inner[:, 1]], 1); c = np.array([[mid[0], lift + 0.008, mid[1]]]); size = np.ptp(poly, 0) + 1e-3; lo = poly.min(0); up_ = np.array([0, 1.0, 0]); o = np.concatenate([poly - mid, [[0, 0]]]); o3 = np.stack([o[:n, 0], 0 * o[:n, 0], o[:n, 1]], 1); o3 /= np.linalg.norm(o3, axis=1, keepdims=True); col = tuple(ROAD_ * r.uniform(0.84, 1.10))
        P = np.concatenate([c, t2, top]); N = np.concatenate([[up_], np.repeat(up_[None], n, 0), np.array([unit(up_ + q * 0.8) for q in o3])]); F = [[0, 1 + k, 1 + (k + 1) % n] for k in range(n)] + sum([[[1 + k, 1 + n + k, 1 + n + (k + 1) % n], [1 + k, 1 + n + (k + 1) % n, 1 + (k + 1) % n]] for k in range(n)], []); g = Patch(P, N, P[:, [0, 2]], (P[:, [0, 2]] - lo) / size, F, size[0], size[1], col, ROAD); b.add(facing(g, lambda q: (0, 1, 0)))
        h = thick * r.uniform(0.8, 1.35); bot = np.stack([mid[0] + (poly[:, 0] - mid[0]) * r.uniform(0.78, 0.95), np.full(n, -h), mid[1] + (poly[:, 1] - mid[1]) * r.uniform(0.78, 0.95)], 1)
        for k in range(n):
            k2 = (k + 1) % n; e = np.array([[bot[k], bot[k2]], [top[k], top[k2]]]); w = np.linalg.norm(top[k] - top[k2])
            if w < 0.02: continue
            nn = unit((o3[k] + o3[k2]) / 2 + [0, -0.15, 0]); dark = np.array([[ROAD_ * 0.55, ROAD_ * 0.55], [ROAD_ * 0.85, ROAD_ * 0.85]]); b.add(facing(grid(e, np.broadcast_to(nn, e.shape), np.stack([np.array([[0, w], [0, w]]), e[..., 1]], -1), w, h, dark, GRAVEL), lambda q, nn=nn: nn))
    if line:
        for j in range(int(long / 3.0)):
            if r.random() < 0.75: b.box((0.02 * math.sin(j), 0.012, -hz + 1.4 + j * 3.0), (0.12, 0.004, 1.35), (0.80, 0.79, 0.74), PLAIN, r.normal(0, 0.02), faces="Y", tilt=(r.normal(0, 0.008), 0, 0), r=0.0)
    sheet = [[(-hx * 0.86, -0.10, -hz), (hx * 0.86, -0.10, -hz)], [(-hx * 0.86, -0.10, hz), (hx * 0.86, -0.10, hz)]]; e = np.array(sheet); b.add(facing(grid(e, np.broadcast_to([0, 1.0, 0], e.shape), e[..., [0, 2]], wide, long, tuple(DIRT * 0.45), EARTH), lambda q: (0, 1, 0)))          # (dark, between them)


def bank(b, a, z, wide, seed, cap=False):
    """The earth under a length of it, down to the bottom."""
    a, z = np.asarray(a, float), np.asarray(z, float); d = z - a; f = unit([d[0], 0, d[2]]); s = np.array([f[2], 0, -f[0]]); n = max(6, int(np.linalg.norm(d) / 0.7)); m = 9
    for e in (-1, 1):
        rows = []
        for j in range(m):
            t = j / (m - 1); row = []
            for i in range(n + 1): u = i / n; c = a + d * u; y0 = c[1] - 0.16; y = y0 + (-DOWN - 0.05 - y0) * t; q = c + s * e * (wide / 2 * (0.90 + 0.14 * (c[1] - y))); k = rough((q[0], y * 1.3, q[2]), 0.8, seed) * 0.30 * min(1, t * 5) + rough((q[0], y, q[2]), 2.6, seed + 4) * 0.10 * min(1, t * 8); q = q + s * e * (k - 0.10); row.append((q[0], y, q[2]))
            rows.append(row)
        P = np.array(rows); k = rough((P[..., 0], P[..., 1], P[..., 2]), 1.7, seed)[..., None]; col = np.clip(np.array((0.35, 0.26, 0.19)) * (1 + 0.28 * k), 0, 1); L = np.linalg.norm(d); deep = DOWN + (a[1] + z[1]) / 2; parts = max(1, round(L / 5))
        for q in range(parts): i0, i1 = n * q // parts, n * (q + 1) // parts; x = P[:, i0:i1 + 1]; U = np.stack([np.broadcast_to(np.arange(i0, i1 + 1) / n * L, x.shape[:2]), x[..., 1]], -1); b.add(facing(grid(x, None, U, L / parts, max(deep, 0.4), col[:, i0:i1 + 1], EARTH), lambda p, e=e: s * e))
    if cap:                                # its end, where you can see it
        for e, c in ((-1, a), (1, z)):
            rows = [[c + s * x * wide / 2 * (0.90 + 0.14 * (c[1] - y)) + f * e * (0.05 + 0.12 * (c[1] - y) + 0.25 * rough((x * 3 + c[0], y, c[2]), 0.9, seed) * min(1, t * 4)) + [0, y - c[1], 0] for x in np.linspace(-1, 1, 9)] for t in np.linspace(0, 1, m) for y in (c[1] - 0.16 + (-DOWN - 0.05 - c[1] + 0.16) * t,)]; P = np.array(rows); k = rough((P[..., 0], P[..., 1], P[..., 2]), 1.7, seed)[..., None]; b.add(facing(grid(P, None, np.stack([P @ s, P[..., 1]], -1), wide * 1.3, DOWN + c[1], np.clip(np.array((0.35, 0.26, 0.19)) * (1 + 0.28 * k), 0, 1), EARTH), lambda p, e=e: f * e))


def tongue(b, a, z, wide, seed):
    a, z = np.asarray(a, float), np.asarray(z, float); d = z - a; m = move((a + z) / 2, rot(0, math.atan2(d[0], d[2])) @ rot(-math.atan2(d[1], math.hypot(d[0], d[2])))); was = b.here; b.here = m; cracked(b, wide, np.linalg.norm(d) + 0.5, seed); b.here = was; bank(b, a, z, wide, seed)


def house(b, seed, back=(), hollow=True, floor=None, mat_=False, shut=(0.40, 0.46, 0.52)):
    """One you can go into, in b.here: outside and in."""
    suburb.walls(b, True, seed, back); suburb.outside(b, seed, mat_, shut); suburb.boards(b, floor or [(-3.38, 3.38, -2.58, 2.58)], 60 + seed)
    for y, t in ((0.215, 0.11), (2.62, 0.045)):
        for s in (-1, 1): b.box((s * 3.355, y, 0), (0.025, t, 5.1), TRIM, PLAIN, faces="xXYy"); [b.box((s * 1.995, y, 2.555), (2.75, t, 0.025), TRIM, PLAIN, faces="zYyxX")] if y < 1 else None
        if back and y < 1: [b.box((s * 2.17, y, -2.555), (2.40, t, 0.025), TRIM, PLAIN, faces="ZYyxX") for s in (-1, 1)]
        else: b.box((0, y, -2.555), (6.7, t, 0.025), TRIM, PLAIN, faces="ZYy")
        if y > 1: b.box((0, y, 2.555), (6.7, t, 0.025), TRIM, PLAIN, faces="zYy")
    for q in (-1, 1): b.box((0, 0.150, q * 2.66), (7.10, 0.02, 0.18), (0.72, 0.70, 0.68), BRICK, faces="Y", r=0.0); b.box((q * 3.46, 0.150, 0), (0.18, 0.02, 5.14), (0.72, 0.70, 0.68), BRICK, faces="Y", r=0.0)


def bulb(b, p): b.lump(p, (0.045, 0.055, 0.045), (1.0, 0.86, 0.62), LIT, 0, 1, (8, 12))


def ragged(b, s, rng):
    """Where half a house was: everything that went through there, broken off at a different length. (scripts/places/nobody.gd, _halves)"""
    x = s * 0.3; out = lambda l: x - s * l / 2
    for z in (-D + 0.06, D - 0.06):
        for i in range(21): l = max(0.02, rng.uniform(-0.10, 0.62) * (0.6 + 0.4 * math.sin(i * 0.9))); y = 0.16 + (i + 0.5) * 0.1329; b.box((out(l), y, z + math.copysign(0.052, z)), (l, 0.128, 0.018), tuple(np.array(PINK) * rng.uniform(0.86, 1.02)), PLANK, faces="xXyYzZ", tilt=(0, 0, rng.normal(0, 0.03)), r=0.0)          # siding
        for y in (0.20, 2.84): l = rng.uniform(0.2, 0.7); b.box((out(l), y, z), (l, 0.09, 0.09), (0.66, 0.52, 0.36), BOARD)          # sill, plate
        for i in range(12): l = max(0.02, rng.uniform(-0.05, 0.40)); y = 0.3 + i * 0.205 + rng.uniform(-0.03, 0.03); b.box((out(l), y, z - math.copysign(0.040, z)), (l, 0.036, 0.008), (0.58, 0.46, 0.33), BOARD, tilt=(0, 0, rng.normal(0, 0.05)), r=0.0)          # laths
        b.box((x - s * 0.02, 1.5, z), (0.09, 2.6, 0.085), (0.62, 0.48, 0.33), BOARD)          # a post
    for i in range(41): l = max(0.0, rng.uniform(-0.12, 0.55) + 0.25 * math.sin(i * 0.33)); z = -2.52 + i * 0.126; [b.box((out(l), 0.152, z), (l, 0.018, 0.120), tuple(np.array((0.74, 0.55, 0.38)) * rng.uniform(0.75, 1.05)), BOARD, faces="xXyYzZ", tilt=(0, 0, rng.normal(0, 0.03)), r=0.0)] if l > 0.02 else None
    for i in range(9): z = -2.3 + i * 0.575; l = rng.uniform(0.1, 0.8); b.box((out(l), 0.06, z), (l, 0.13, 0.05), (0.56, 0.44, 0.31), BOARD); l = rng.uniform(0.1, 0.9); b.box((out(l), 2.99, z), (l, 0.13, 0.05), (0.60, 0.47, 0.33), BOARD)          # joists, under and over
    slope = math.atan2(PEAK - EAVE, W); u = np.array([-s * math.cos(slope), math.sin(slope), 0])
    for i in range(11): z = -2.95 + i * 0.59; l = rng.uniform(0.15, 0.8); p = np.array([s * 0.15, 5.36, z]) + u * l / 2; b.box(p, (l, 0.10, 0.05), (0.60, 0.47, 0.33), BOARD, tilt=(0, 0, -s * slope))          # rafters
    for i in range(19): l = max(0.03, rng.uniform(-0.1, 0.45)); z = -2.95 + i * 0.328; p = np.array([s * 0.15, 5.56, z]) + u * l / 2; b.box(p, (l, 0.030, 0.31), tuple(np.array(ROOF) * rng.uniform(0.8, 1.05)), SHINGLE, faces="xXyYzZ", tilt=(0, 0, -s * slope + rng.normal(0, 0.03)), r=0.0)
    cable(b, [(x, 2.88, 1.2), (x - s * 0.5, 2.1, 1.3)], 0.006, (0.12, 0.12, 0.12), 0.1, 5, 6); b.put("shade", (x - s * 0.52, 1.36, 1.32), 0.4, (0.1, 0.15))


def yard(b, m, i, rng):
    """What was out in front of one of them, and hasn't been picked up. m: where the house is."""
    turn = math.atan2(m[0, 2], m[2, 2]); c, s = math.cos(turn), math.sin(turn); o = m[:3, 3] * [1, 0, 1]; g = lambda x, z, y=0.0: o + np.array([x * c + z * s, y, -x * s + z * c]); road = lambda p: (round(p[2] / 26.0) * 26.0 - 5.5 < p[2] < round(p[2] / 26.0) * 26.0 + 5.5)
    for k in range(8):
        if rng.random() < 0.25: continue
        p = g(rng.uniform(-0.10, 0.10), 3.9 + k * 0.52, 0.002); b.put("paving", p, turn + rng.uniform(-0.3, 0.3), (rng.uniform(-0.09, 0.09), rng.uniform(-0.09, 0.09)), (rng.uniform(0.84, 1.08), 1, rng.uniform(0.86, 1.05)), tuple(np.array((0.86, 0.86, 0.84)) * rng.uniform(0.8, 1.0)))
    p = g(1.15, 7.0)
    with at(b, p, turn + rng.uniform(-0.5, 0.5), (rng.normal(0, 0.14), rng.normal(0, 0.16))): b.put("mailpost"); b.put("mailbox", tint=[(0.42, 0.50, 0.56), (0.80, 0.80, 0.78), (0.60, 0.26, 0.22), (0.36, 0.48, 0.38)][i % 4])
    b.solid(p - [0.10, 0, 0.10], p + [0.10, 1.1, 0.10]); q = i % 7
    if q == 0: p = g(4.6, 0.6, 0.36); b.put("wheelie", p, turn + 0.7, (math.pi / 2 - 0.05, 0), tint=(0.36, 0.50, 0.42)); b.solid(p - [0.5, 0.4, 0.5], p + [0.5, 0.3, 0.5])
    if q == 1: p = g(5.2, 3.2); b.put("trike", p + [0, 0.24, 0], 0.8 + turn, (0, 1.45)); b.put("ball", g(3.0, 4.4), 0.4, (0.7, 0.2))
    if q == 2: p = g(-5.2, 3.0); b.put("bird_bath", p, 1.0, (0.0, 0.12)); b.solid(p - [0.2, 0, 0.2], p + [0.2, 0.8, 0.2])
    if q == 3: p = g(-5.0, 2.8); b.put("slat_chair", p, turn + 2.7); b.solid(p - [0.35, 0, 0.35], p + [0.35, 0.5, 0.35]); p = g(-6.2, 4.0, 0.34); b.put("slat_chair", p, turn + 0.4, (-math.pi / 2, 0)); b.solid(p - [0.35, 0.34, 0.35], p + [0.35, 0.2, 0.35])
    if q == 4: p = g(5.6, 2.2); [b.put("wheelie", p + [k * 0.72, 0, 0], turn + rng.uniform(-0.5, 0.5), tint=[(0.36, 0.50, 0.42), (0.40, 0.43, 0.48)][k]) for k in range(2)]; b.solid(p - [0.35, 0, 0.4], p + [1.07, 1.0, 0.4])
    if q == 5: b.put("watering_can", g(2.4, 3.5), rng.uniform(0, 6), (0.0, 1.35)); b.put("lawn_sprinkler", g(-4.6, 4.6), 0.4)


def clocks(b, rng):
    """The room where they all are. In b.here."""
    s_ = lambda p, r: (b.solid(*[f(to(b.here, np.asarray(p) - r), to(b.here, np.asarray(p) + r)) for f in (np.minimum, np.maximum)]))
    for x, z, t in ((3.22, -0.75, -1.57), (3.22, -1.35, -1.55), (3.22, -2.05, -1.62), (-3.22, 0.55, 1.57), (-3.22, 1.30, 1.60), (-3.22, 2.05, 1.52), (2.72, 2.40, math.pi), (-1.35, 2.40, math.pi + 0.05), (-2.55, -2.40, 0.02), (2.55, -2.40, -0.04), (1.55, 0.35, -1.2), (2.15, -1.15, -1.0), (1.75, 1.45, -2.0)): b.put("long_case", (x, 0.165, z), t + rng.normal(0, 0.03), (rng.normal(0, 0.012), rng.normal(0, 0.012)), rng.uniform(0.94, 1.05), tuple(np.array((1, 1, 1)) * rng.uniform(0.75, 1.1))); s_((x, 1.1, z), np.array([0.22, 0.95, 0.22]))
    walls_ = [((-3.38, 0, 2.57), (1, 0, 0), 0.0, 6.76, math.pi, [(0.45, 2.15), (2.65, 4.1), (4.55, 6.25)]), ((3.38, 0, -2.57), (-1, 0, 0), 0.0, 6.76, 0.0, [(1.05, 2.45), (2.3, 4.5), (4.3, 5.7)]), ((-3.37, 0, -2.57), (0, 0, 1), 0.0, 5.1, math.pi / 2, [(0.95, 2.35)]), ((3.37, 0, 2.57), (0, 0, -1), 0.0, 5.1, -math.pi / 2, [(0.95, 2.35)])]
    for a, d, _, l, t, shut_ in walls_:
        a, d = np.array(a), np.array(d); there = []
        for k in range(260):
            u, y = rng.uniform(0.2, l - 0.2), rng.uniform(0.75, 2.45); n, q = [("round_clock", 0.19), ("square_clock", 0.15), ("sun_clock", 0.31), ("round_clock", 0.15), ("square_clock", 0.12)][k % 5]
            if any(p - q < u < r + q and (0.72 - q < y < 2.32 + q) for p, r in shut_) or any(math.hypot(u - v, y - w) < q + r + 0.02 for v, w, r in there): continue
            there.append((u, y, q)); big = {"round_clock": q / 0.18, "square_clock": q / 0.145, "sun_clock": 1.0}[n]; b.put(n, a + d * u + [0, y, 0], t, (0, rng.normal(0, 0.05)), big, [(1, 1, 1), (0.95, 0.72, 0.60), (0.72, 0.85, 0.82), (0.95, 0.88, 0.62)][k % 4] if n == "square_clock" else (1, 1, 1))
    for k, (x, z) in enumerate(((-2.35, -0.95), (-2.60, 0.10), (-2.05, 0.35), (-1.35, -1.55), (1.15, -1.80), (0.95, 1.75), (-0.85, 1.95), (2.55, 0.35), (-2.5, -1.7))): b.put("alarm" if k % 3 else "shelf_clock", (x, 0.165, z), rng.uniform(-0.8, 0.8) + (math.pi if z > 1 else 0), tint=[(1, 1, 1), (0.95, 0.55, 0.48), (0.55, 0.75, 0.80)][k % 3] if k % 3 else (1, 1, 1))


@place("nobody")
def nobody(b, tape):
    import json; b.tiny = 0.20; rng = np.random.default_rng(14); t0 = json.load(open(tape)); own = [t for t in t0 if t["own"] and t["name"][0] == "m"]; first = lambda z: next(t["name"] for t in own if t["ops"][0][0] == "box" and same(t["ops"][0][3], z)); one, far, bush_, plain = first((7.1, 0.16, 5.5)), first((7.0, 2.95, 5.4)), first((0.84, 2.7, 4.5)), first((0.78, 2.66, 4.44)); trees_ = [t["name"] for t in own if t["ops"][0][0] == "post"]; heads = [to(np.vstack([np.array(q[1]).reshape(3, 4), [0, 0, 0, 1]]), q[2]) for t in t0 for q in t["ops"] if q[0] == "box" and q[5] == LIT and same(q[3], (0.20, 0.012, 0.42))]; print("%d street lamps" % len(heads), flush=True)
    def skip(name, q):
        if halt_skip(q, suburb.HALT): return True
        if name in trees_ or name == bush_: return True
        if q[0] == "box":
            z, col, kind = q[3], q[4], q[5]
            if name == far: return kind == METAL and z[2] == 0.04          # (its windows: put in again)
            if name == plain: return False
            if kind == GLASS: return True
            if kind in (ROAD, EARTH): return True                                   # (the road that's gone down)
            if kind == BOARD and same(col, (0.48, 0.38, 0.281)): return True        # (planks)
            if kind == BOARD and same(col, (0.80, 0.62, 0.44)) and z[0] > 1.9 and abs(z[1] - 0.16) < 0.01: return abs(z[2] - 5.4) > 0.01          # (floors)
            if kind == PLANK and same(col, PINK) and min(z[0], z[2]) < 0.13 and z[1] < 2.9 and name in (one, main0): return not in_half(q)
            if kind == LIT and same(col, (0.86, 0.94, 1.0)): return True
            if same(z, (0.05, 1.15, 0.03)) or same(z, (0.92, 0.05, 0.03)): return True
            if kind == PLAIN and z[2] < 0.06 and abs(q[2][2]) < 0.001 and abs(q[2][0]) < 0.001 and min(z[0], z[1]) < 0.06: return True
        if q[0] in ("quad", "tri") and EARTH in q: return True
        if q[0] == "quad" and q[7] != TOWN and same(q[6], PAPER): return not in_half(q)
        return False
    in_half = lambda q: any(np.abs(np.array(q[1]).reshape(3, 4)[:, 3] - m[:3, 3]).max() < 0.02 for m, _ in HALVES); main0 = max((t for t in t0 if not t["own"]), key=lambda t: len(t["ops"]))["name"]
    b.hollow = lambda q: q[3] == BRICK and q[4] == "xXzZ"
    b.read(tape, skip); main = b.now; thing = {t.name: t for t in b.things}
    for t in b.things:
        for p in t.patches:
            if p.kind == TOWN: p.k = 0.0
    # ---- the ones there are many of
    b.now = thing[one]; b.here = np.eye(4); suburb.walls(b, False, 1, curtained=False); suburb.outside(b, 1, False, (0.40, 0.46, 0.52))
    for l, z in ((suburb.FRONT, 1), (suburb.BACK, -1)): [b.box((x, y, z * 2.36), (w + 0.5, h + 0.4, 0.02), DEEP, PLAIN, faces="Z" if z > 0 else "z", r=0.0) for x, y, w, h in l]
    for s in (-1, 1): b.box((s * 3.16, 1.6, 0.9 * s), (0.02, 1.5, 1.4), DEEP, PLAIN, faces="X" if s > 0 else "x", r=0.0); [b.put("curtain_l", (e * (0.46 + 0.05), 1.55 + 0.675, 2.7 - 0.232) if False else (s * 2.05 + e * 0.53, 2.225, 2.468), big=((1.0 + 0.3 * (e > 0)), 0.99, 1), flip="x" if e > 0 else "", tint=(0.86, 0.80, 0.72)) for e in (-1, 1)]
    b.now = thing[far]
    for s in (-1, 1):
        for x in (2.05, 1.6): z = 2.755 if x > 2 else -2.755; f = "Z" if z > 0 else "z"; b.box((s * x, 1.55, z * 0.998), (1.12, 1.30, 0.02), TRIM, PLAIN, faces=f, r=0.0); b.box((s * x, 1.55, z * 1.003), (0.90, 1.12, 0.02), DEEP, METAL, faces=f, r=0.0)
        b.box((s * 3.505, 1.6, 0.9 * s), (0.02, 1.2, 1.0), TRIM, PLAIN, faces="X" if s > 0 else "x", r=0.0); b.box((s * 3.52, 1.6, 0.9 * s), (0.02, 1.04, 0.84), DEEP, METAL, faces="X" if s > 0 else "x", r=0.0)
        for z in (-2.7, 2.7): b.box((s * 3.5, 1.5, z), (0.15, 2.9, 0.15), TRIM, PLAIN, faces="xXzZ", r=0.0)
        for z in (-3.12, 3.12): b.quad(*[(s * 3.92, 2.60, z), (0, 5.64, z), (0, 5.80, z), (s * 3.92, 2.76, z)][::1 if s * z < 0 else -1], TRIM, PLAIN)
    for z, f in ((2.71, "Z"), (-2.71, "z")): b.box((0, 3.95, z), (0.98, 1.02, 0.03), TRIM, PLAIN, faces=f, r=0.0); b.box((0, 3.95, z * 1.004), (0.80, 0.84, 0.03), DEEP, METAL, faces=f, r=0.0)
    b.now = thing[bush_]; hedge(b, (0.84, 2.7, 4.5), 5, (0.11, 0.145, 0.07), 0.30, 0.215, 0.09)
    for i, n in enumerate(trees_): b.now = thing[n]; tree(b, (0, 0, 0), [3, 7, 12][i], [6.2, 5.4, 6.8][i], [2.6, 2.3, 2.4][i], 0.16, "slim", 0.36, bark=(0.27, 0.235, 0.21), hue=0.95, many=0.0 if i else 0.34, clear=0.30, tidy=0.1)
    alone = [one, far, bush_, plain] + trees_
    for k, n in enumerate(alone): t = thing[n]; t.at.append(move(AWAY - [60.0 * k, 0, 0])); t.show = len(t.at) - 1; t.layer = 1
    b.now = main; b.here = np.eye(4); homes = thing[one].at[:-1]
    # ---- the four you can go into
    b.here = A; house(b, 2, shut=(0.62, 0.66, 0.70)); b.put("rug", (0.9, 0.170, 0.1), 0.35, (0.02, 0)); b.put("picture1", (0.0, 1.85, -2.57), tilt=(0, 0.35)); b.put("picture2", (3.365, 1.62, -0.2), -math.pi / 2, (0, 0.12)); b.put("picture3", (-1.0, 0.30, -2.44), 0.1, (-0.28, 0)); b.put("pegs", (-3.365, 1.72, 0.10), math.pi / 2); b.put("vase", (2.2, 0.26, 0.55), 0.3, (0, -1.5)); b.put("teacup", (1.7, 0.20, -0.35), 1.0, (0, -1.5)); b.put("dining_chair", (2.0, 0.165, 0.45), -1.2); [b.put("newspaper", (x, 0.172, z), t) for x, z, t in ((1.4, -0.9, 0.5), (0.4, 1.2, 2.2))]
    p = to(A, (0, 2.90, 0.2)); b.here = np.eye(4); b.put("shade", p - [0, 0.80, 0], 0.2); bulb(b, p - [0, 0.80, 0]); LA = p - [0, 0.86, 0]
    b.here = B; house(b, 3, [(2.55, 4.45, 0.16, 2.45)]); [b.box((s * 0.985, 1.305, -2.66), (0.07, 2.29, 0.20), TRIM, PLAIN) for s in (-1, 1)]; b.box((0, 2.485, -2.66), (2.04, 0.07, 0.20), TRIM, PLAIN); b.put("shade", (0, 2.10, 0.2)); bulb(b, (0, 2.10, 0.2)); LB = to(B, (0, 2.04, 0.2)); clocks(b, rng)
    b.here = C; house(b, 4); b.put("shade", (0.0, 2.10, 0.9)); bulb(b, (0.0, 2.10, 0.9)); LC = to(C, (0, 2.04, 0.9)); b.put("picture2", (0.42, 1.78, -2.57)); b.put("picture3", (-0.38, 1.92, -2.57)); b.put("picture1", (-3.365, 1.75, 0.8), math.pi / 2); b.put("pegs", (3.365, 1.72, 1.6), -math.pi / 2)
    b.here = D_; house(b, 5, floor=[(-3.38, -1.0, -2.58, 2.58), (1.0, 3.38, -2.58, 2.58), (-1.0, 1.0, 1.41, 2.58)], shut=(0.96, 0.76, 0.28))
    for s in (-1, 1): b.box((s * 0.995, 0.074, -0.6), (0.014, 0.20, 4.02), TRIM, PLAIN, faces="x" if s > 0 else "X", r=0.0); b.box((s * 1.03, 1.066, -0.8), (0.11, 0.035, 3.66), (0.52, 0.36, 0.22), BOARD, r=0.012)
    b.box((0, 0.0, 1.396), (2.0, 0.34, 0.012), TRIM, PLAIN, faces="z", r=0.0); b.box((0, 0.171, 1.42), (2.0, 0.012, 0.09), (0.66, 0.50, 0.35), BOARD, faces="YzZ"); b.put("shade", (0, 2.10, 0.2)); bulb(b, (0, 2.10, 0.2)); LD = to(D_, (0, 2.04, 0.2)); b.put("picture1", (0.0, 1.85, -2.57)); b.put("picture2", (3.365, 1.85, -0.9), -math.pi / 2); b.put("pegs", (-3.365, 1.72, 0.55), math.pi / 2)
    b.here = np.eye(4)
    for m, s in HALVES: b.here = m; ragged(b, s, rng)
    b.here = np.eye(4); hs = [q for q in homes if abs(q[1, 1] - 1) < 0.02 and abs(q[1, 3]) < 0.6 and -13 < q[0, 3] < 135 and -88 < q[2, 3] < 4]
    for i, m in enumerate(hs): yard(b, m, i, rng)
    # ---- planks, and boards over a window or two
    for a, z, wide in (((69.3, 2.24, -34.2), (73.95, 3.06, -34.2), 1.5), ((89.1, 2.98, -34.6), (95.4, 0.06, -34.2), 1.3)):
        a, z = np.array(a), np.array(z); d = z - a; l = np.linalg.norm(d) + 0.3; m = move((a + z) / 2, rot(0, math.atan2(d[0], d[2])) @ rot(-math.atan2(d[1], math.hypot(d[0], d[2])))); n = round(wide / 0.30)
        with at(b, (0, 0, 0)):
            b.here = m
            for i in range(n):
                x = (i - (n - 1) / 2) * 0.30; e = rng.uniform(-0.25, 0.25)
                for k in (-1, 1): b.put("long_plank", (x + rng.normal(0, 0.008), -0.002 + 0.030 * (k > 0) * (i % 2) * 0 + rng.normal(0, 0.002), k * l / 4 + e * 0.5), (0 if (i + k) % 3 else math.pi) + rng.normal(0, 0.006), big=(1, 1, (l / 2 + 0.12) / 3.1), tint=tuple(np.array((1, 1, 1)) * rng.uniform(0.75, 1.1)))
            for q in (-0.40, 0.0, 0.42): b.box((0, -0.062, q * l), (wide + 0.1, 0.045, 0.09), (0.44, 0.35, 0.26), BOARD)
    b.here = A; [b.put("nailed_boards", (x, 1.55, 2.76), 0.0, (0, t)) for x, t in ((-2.05, 0.03),)]; b.here = C; b.put("nailed_boards", (2.05, 1.55, 2.76), 0.0, (0, 0.05)); b.here = np.eye(4)
    # ---- the hole
    side = pit(b, rng); tongue(b, (113.2, 0.02, -65.4), (122.2, -4.9, -53.2), 4.0, 21); tongue(b, (122.6, -4.98, -48.6), (113.6, -10.98, -40.4), 3.6, 22)
    with at(b, (122.1, -4.95, -50.5)): cracked(b, 5.0, 6.4, 23, line=False)
    bank(b, (122.1, -5.0, -53.7), (122.1, -5.0, -47.3), 5.0, 6.0, True)
    b.put("street_post", (112.7, -10.95, -46.0), 1.95, (1.42, 0.0)) if False else None
    # ---- the road: drains, lids; the platform
    for r in range(4):
        for c in range(-1, 8):
            x, z = 20.0 * c, -26.0 * r
            if np.hypot(x + 6 - PIT[0], z - PIT[2]) < 19: continue
            if (c + r) % 3 == 1: b.put("gully", (x + 6.0, 0, z + 3.18))
            if (c * 3 + r) % 5 == 2: b.put("manhole", (x + 13.0, 0, z - 1.6), c * 0.7)
            if (c * 5 + r * 2) % 7 == 3: q = np.array((x + 3.4, 0.0, z + (4.2 if r % 2 else -4.2))); b.put("hydrant", q, 0.3 * c); b.solid(q - [0.18, 0, 0.18], q + [0.18, 0.7, 0.18])
    halt(b, suburb.HALT, 1)
    b.boxed()
    stand = [(x, 1.6, -26.0 * r + z) for x in np.linspace(-13, 134, 46) for r in range(4) for z in (-4.0, 0.0, 4.0) if np.hypot(x - PIT[0], -26.0 * r + z - PIT[2]) > 14] + [(20.0 * c + dx, 1.6, -26.0 * r - 13) for c in range(8) for r in range(3) for dx in (-1, 1) if np.hypot(20 * c - PIT[0], -26 * r - 13 - PIT[2]) > 14]
    for m in (A, B, C): stand += [tuple(to(m, (x, 1.7 if m is not C else 1.2, z))) for x in (-2.0, 0, 1.2) for z in (-1.5, 0.3, 2.0)]
    stand += [tuple(to(D_, q)) for q in ((0, 1.7, 2.0), (-1.6, 1.7, 1.0), (1.6, 1.7, 1.0), (0, 0.6, -0.4), (0, -1.3, -4), (0, -1.3, -7), (0, 1.7, 4.0))] + [tuple(PIT + [math.cos(a) * r, y, math.sin(a) * r]) for a in np.arange(0, 6.2, 0.45) for r, y in ((3.0, -9.4), (8.0, -9.4), (15.2, 1.6))] + [(113.2 + 9 * t, 1.6 - 4.9 * t, -65.4 + 12.2 * t) for t in np.linspace(0, 1, 6)] + [(122.6 - 9 * t, -3.4 - 6 * t, -48.6 + 8.2 * t) for t in np.linspace(0, 1, 6)]
    stand += [tuple(to(m, (-s * 0.9, 1.7, z))) for m, s in HALVES for z in (-1.5, 1.5)] + [(68, 4.3, -34), (71.5, 4.4, -34.2), (76, 6.2, -34), (77.5, 7.0, -35), (86, 6.6, -35), (92, 3.4, -34.4)] + [(41.0 + 2 * i, 1.6, -58.0 - 4 * j) for i in range(30) for j in range(4)]
    for k in range(len(alone)): stand += [tuple(AWAY - [60.0 * k, 0, 0] + [math.cos(a) * r, y, math.sin(a) * r]) for a in np.arange(0, 6.2, 0.35) for r, y in ((5.4, 1.6), (7.5, 5.0), (5.6, -1.5))]
    def dark(L):
        import bpy; from mathutils import Vector
        sky(L, (0.55, 0.70, 1.0), NIGHT); m = next(n for n in L.scene.world.node_tree.nodes if n.type == "MAP_RANGE")
        def skies(alone_): m.inputs[4].default_value = OPEN if alone_ else NIGHT; m.inputs[3].default_value = 0.0
        L.skies = skies; L.posts = []
        for p in heads: d = bpy.data.lights.new("post", "AREA"); d.shape = "RECTANGLE"; d.size, d.size_y = 0.22, 0.42; d.energy = POWER * math.pi; d.color = SODIUM; o = bpy.data.objects.new("post", d); bpy.context.collection.objects.link(o); o.location = (p[0], -p[2], p[1] - 0.05); L.posts.append(o)
    def mirror(L):                         # what's in the puddles: the sky, with a town's light in it (each lamp does its own)
        m = next(n for n in L.scene.world.node_tree.nodes if n.type == "MAP_RANGE"); m.inputs[4].default_value = 0.16; m.inputs[3].default_value = 0.03
        for o in L.posts: o.hide_render = True
        def undo():
            L.skies(False)
            for o in L.posts: o.hide_render = False
        return undo
    def moon():                            # (behind the cloud, over the last street: the same way as night_sky() in shaders/common.gdshaderinc. By itself, as a sixth lamp, so it isn't put out with the others)
        import bpy; from mathutils import Vector; w = bpy.data.worlds.new("moon"); bpy.context.scene.world = w; sky(type("S", (), {"scene": bpy.context.scene}), (1, 1, 1), 0.35, 0.3); d = bpy.data.lights.new("moon", "SUN"); d.energy = math.pi; d.angle = 0.16; o = bpy.data.objects.new("moon", d); bpy.context.collection.objects.link(o); o.rotation_euler = Vector((-0.392, 0.707, -0.588)).to_track_quat("-Z", "Y").to_euler(); return [o]
    foot = [(q[0, 3] - 3.4, q[2, 3] - 2.6, q[0, 3] + 3.4, q[2, 3] + 2.6) for q in homes if abs(abs(q[1, 1]) - 1) < 0.02 and abs(q[0, 2]) < 0.15 and (abs(q[1, 3]) < 0.6 or 2.8 < q[1, 3] < 3.1)] + [(52.6, -67.6, 59.4, -62.4), (26.8, -15.4, 33.4, -10.6)]
    down = lambda p, y=0.10: ((p[0], p[1], p[2]), y, 6.0)
    return dict(size=2048, dens=36, glow=0.0, up=1.0, near=3.0, stand=stand, samples=56, tries=12, lit=lambda p: 0.0, sky=dark, mirror=mirror, above=((-20.0, -92.0, 136.0, 5.0), 2048, 1274, foot, (0.115, 0.12, 0.070)),
        lamps=[[down(LA)], [down(LB)], [down(LC)], [down(LD), (tuple(to(D_, (0, -0.75, -6.4))), 0.10, 5.0)], [(tuple(to(A, (-2.45, 0.85, 1.35))), 0.16, 2.2)], moon], late=[5], dim=0.00002,
        eyes=[((40.0, 5.0, -26.0), None, None)], look=((-6.0, 1.7, -0.5), (12.0, 1.4, -6.0)))
