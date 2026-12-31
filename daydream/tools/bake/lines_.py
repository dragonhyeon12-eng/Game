"""15, the road with the tall poles, in a storm: a canal, the drains under it, a train that came off. (scripts/places/lines.gd)
Nothing here has a light of its own that stays on, so what's worked out is only how open each bit of it is: the game puts the torch, the red lamps and the lightning on it."""
from how import *
import wires
from wires import WOOD, IRON, RUST, pole, bank
from nobody_ import cracked, rough, facing, to

HALT, RAIL, CROSS, DRAIN, LOW = (-60.0, 0, 61.5), -52.0, 30.0, (34.0, 0, -69.0), -4.1
AWAY = np.array([-900.0, 0, 900.0]); CON = np.array((0.50, 0.49, 0.475)); TAR = (0.34, 0.34, 0.36)
MOUTHS, REAL = (-44.0, -20.0, 4.0, 28.0, 52.0), (-20.0, 4.0); SHAFTS = [(0, 0), (3, 1), (1, 3), (5, 2), (3, 4)]
WAY = [(0, 0), (1, 0), (1, 1), (2, 1), (2, 2), (1, 2), (1, 3), (2, 3), (3, 3), (4, 3), (4, 4), (3, 4), (2, 4), (1, 4)]
node = lambda c: np.array([-20.0 + 8.0 * c[0], LOW, 4.0 - 8.0 * c[1]]); near_ = lambda a, b, e=1e-3: len(a) == len(b) and np.abs(np.array(a) - np.array(b)).max() < e
soft = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def stains(P, N, base, foot=LOW):
    """Concrete that's been wet for years: dark and green where the water gets to, streaks down from the top."""
    P = np.asarray(P, float); side = np.abs(np.asarray(N, float)[..., 1]) < 0.5; along = P[..., 0] + P[..., 2]; y = P[..., 1]; k = rough((P[..., 0], y, P[..., 2]), 0.9, 1.0); k2 = rough((P[..., 0], y * 1.3, P[..., 2]), 2.3, 6.0); f = 1 + 0.12 * k + 0.09 * k2
    s = rough((along * 3.3, y * 0.22, along * 0.7), 1.0, 4.0); f = f * np.where(side, 1 - 0.42 * soft(0.10, 0.75, s), 1); c = np.asarray(base, float) * f[..., None]
    wet = soft(foot + 0.95, foot + 0.30, y + 0.16 * k)[..., None]; c = c * (1 - wet) + np.array((0.185, 0.180, 0.135)) * (1 + 0.25 * k2[..., None]) * wet; tide = np.exp(-((y - foot - 0.72 + 0.10 * k) / 0.05) ** 2)[..., None] * 0.35; c = c * (1 - tide) + np.array((0.50, 0.46, 0.36)) * tide
    green = (soft(0.15, 0.9, k + 0.4 * k2) * soft(foot + 2.4, foot + 0.6, y) * 0.55)[..., None]; return np.clip(c * (1 - green) + np.array((0.17, 0.215, 0.10)) * green, 0.02, 1)


def fine(b, which, cell, colour):
    """Flat faces cut up small, so that what colour they are can change across them."""
    for t in b.things:
        for p in t.patches:
            if not p.face or not which(p): continue
            nx, ny = max(1, round(p.w / cell)), max(1, round(p.h / cell)); a, c = np.meshgrid(np.linspace(0, 1, nx + 1), np.linspace(0, 1, ny + 1)); w = np.stack([(1 - a) * (1 - c), a * (1 - c), a * c, (1 - a) * c], -1).reshape(-1, 4); n = len(w); i = np.arange(n).reshape(ny + 1, nx + 1); A, B, C, D = i[:-1, :-1].ravel(), i[:-1, 1:].ravel(), i[1:, 1:].ravel(), i[1:, :-1].ravel(); F = np.concatenate([np.stack([A, B, C], 1), np.stack([A, C, D], 1)])
            q = p.P[p.F[0]]; m = p.P[[0, 1, 2]]
            if np.cross(q[1] - q[0], q[2] - q[0]) @ np.cross(m[1] - m[0], m[2] - m[0]) < 0: F = F[:, ::-1]
            keep = p.F[[len(set(f) - {0, 1, 2, 3}) > 0 for f in p.F.tolist()]]; swap = np.array([i[0, 0], i[0, -1], i[-1, -1], i[-1, 0]] + list(range(n, n + len(p.P) - 4)))
            for k in ("P", "N", "U", "S"): v = getattr(p, k); setattr(p, k, np.concatenate([w @ v[:4], v[4:]]))
            p.F = np.concatenate([F, swap[keep]]) if len(keep) else F; p.col = colour(p.P, p.N)


def pipe(b, m, l, seed, rng):
    """In m: along z, its middle at y = 0. Rings of it, not quite in line; mud along the bottom; roots through the joints."""
    n = max(1, round(l / 2.4)); step = l / n; a0, a1 = -1.02, math.pi + 1.02; an = np.linspace(a0, a1, 25)
    for i in range(n):
        off = rng.normal(0, 0.010, 2) if 0 < i < n - 1 or n > 2 else (0, 0); z = np.array([0, 0.018, 0.05, 0.3, 0.9, 1.5, 2.1, 2.35, 2.382, 2.4]) / 2.4 * step + i * step; r = 1.15 + np.array([0.030, 0.028, 0, 0, 0, 0, 0, 0, 0.028, 0.030]); r[:2] -= 0.052 * (i == 0); r[-2:] -= 0.052 * (i == n - 1); Z, A = np.meshgrid(z, an, indexing="ij"); R = r[:, None] + 0.004 * np.sin(A * 7 + Z * 3 + seed); P = np.stack([np.cos(A) * R + off[0], np.sin(A) * R + off[1], Z], -1); N = np.stack([-np.cos(A), -np.sin(A), 0 * A], -1)
        W = P @ m[:3, :3].T + m[:3, 3]; c = stains(W, N * 0 + [0, 1, 0], CON * 0.94); joint = np.minimum(np.abs(Z - i * step), np.abs(Z - (i + 1) * step)); run = soft(0.2, 0.8, np.sin(A * 5.3 + seed + i) * 0.6 + 0.5 * np.sin(A * 11.7 + i * 2 + seed)); lime = (np.exp(-(joint / 0.16) ** 2) * run * soft(-0.3, 0.5, np.sin(A)))[..., None]; rust = (np.exp(-(joint / 0.10) ** 2) * (1 - run) * 0.5 * (Z > 0.3) * (Z < l - 0.3))[..., None]; dark = ((joint < 0.03) & (Z > 0.1) & (Z < l - 0.1))[..., None]
        c = c * (1 - lime * 0.55) + np.array((0.66, 0.64, 0.58)) * lime * 0.55; c = c * (1 - rust) + np.array((0.30, 0.185, 0.11)) * rust; c = np.where(dark, c * 0.32, c); was = b.here; b.here = was @ m; b.add(facing(grid(P, N, np.stack([A * 1.15, Z], -1), 1.15 * (a1 - a0), step, c, CONCRETE), lambda p: (-p[0], -p[1], 0))); b.here = was
    was = b.here; b.here = was @ m; x = np.array([-0.735, -0.62, -0.36, 0.0, 0.36, 0.62, 0.735]); k = max(3, round(l / 0.4)); X, Z = np.meshgrid(x, np.linspace(0, l, k + 1)); Y = np.array([-0.885, -0.925, -0.955, -0.965, -0.955, -0.925, -0.885]) + 0.030 * rough((X * 2, 0 * X, Z + seed), 1.7, seed); W = np.clip(np.array((0.185, 0.160, 0.120)) * (1 + 0.35 * rough((X * 2, 0 * X, Z), 2.1, seed + 3))[..., None], 0, 1); b.add(up(grid(np.stack([X, Y, Z], -1), None, np.stack([X, Z], -1), 1.47, l, W, EARTH)))
    for i in range(1, n):                  # what's grown in
        if rng.random() < 0.55:
            for j in range(rng.integers(3, 9)): a = rng.uniform(0.7, 2.44); p = np.array([math.cos(a) * 1.16, math.sin(a) * 1.16, i * step + rng.normal(0, 0.01)]); vine(b, p, rng.uniform(0.15, 0.75), int(rng.integers(1e6)), rng.uniform(0.003, 0.009), tuple(np.array((0.27, 0.20, 0.13)) * rng.uniform(0.7, 1.2)), (0, 0, rng.choice([-1, 1])), 0.12)
    for i in range(int(l * 1.6)):          # and what's come down with the water
        z = rng.uniform(0.1, l - 0.1); x = rng.uniform(0.25, 0.7) * rng.choice([-1, 1]); q = rng.uniform(0.03, 0.10); b.put(("rock1", "rock2", "rock3")[i % 3], (x, -0.93 + q * 0.2 + 0.05 * abs(x), z), rng.uniform(0, 6), (rng.normal(0, 0.3), rng.normal(0, 0.3)), q * 5.5, (0.72, 0.68, 0.60))
    b.here = was


def bent(b, pts, y0=0.0, tilt=0.0):
    """A rail that isn't straight any more."""
    P = [np.asarray(p, float) for p in pts]; n = 26; t = np.linspace(0, len(P) - 1, n); Q = []          # (a curve through them)
    for v in t: i = min(int(v), len(P) - 2); f = v - i; a, c, d, e = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, len(P) - 1)]; Q.append(0.5 * (2 * c + (d - a) * f + (2 * a - 5 * c + 4 * d - e) * f * f + (3 * c - a - 3 * d + e) * f ** 3))
    Q = np.array(Q); T = np.gradient(Q, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(Q, axis=0), axis=1))]); roll = tilt * np.sin(t / t[-1] * math.pi); prof = [(-0.070, 0), (-0.070, 0.018), (-0.012, 0.030), (-0.012, 0.105), (-0.036, 0.112), (-0.036, 0.150), (0.036, 0.150), (0.036, 0.112), (0.012, 0.105), (0.012, 0.030), (0.070, 0.018), (0.070, 0)]; R = np.cross(T, [0, 1, 0]); R /= np.linalg.norm(R, axis=1, keepdims=True); U = np.cross(R, T)
    for (x0, h0), (x1, h1) in zip(prof, prof[1:]):
        at_ = lambda x, h: Q + R * (x * np.cos(roll) - h * np.sin(roll))[:, None] + U * (x * np.sin(roll) + h * np.cos(roll))[:, None]; A, B = at_(x0, h0), at_(x1, h1); w = math.hypot(x1 - x0, h1 - h0); top = h0 == h1 == 0.150; o = R * ((x0 + x1) / 2) + U * ((h0 + h1) / 2 - 0.075); g = grid(np.stack([A, B]), None, np.stack([np.stack([s, 0 * s + u], -1) for u in (0, w)]), s[-1], w, (0.50, 0.50, 0.52) if top else (0.36, 0.25, 0.19), METAL)
        nn = np.cross(B - A, T); nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9); sg = np.sign((nn * o).sum(1).mean() or 1); g.N = np.concatenate([nn, nn]) * sg; b.add(facing(g, lambda p, v=nn[n // 2 if False else 0] * sg: v))


def wheels(b, p, turn, tilt):
    """A pair of wheels, off something."""
    with at(b, p, turn, tilt):
        prof = [(-0.07, 0.10), (-0.07, 0.16), (-0.02, 0.20), (-0.02, 0.36), (-0.055, 0.40), (-0.055, 0.46), (0.055, 0.47), (0.055, 0.50), (0.080, 0.50), (0.080, 0.40), (0.02, 0.36), (0.02, 0.20), (0.07, 0.16), (0.07, 0.10)]
        for s in (-1, 1): b.lathe((s * 0.72, 0, 0), (-s, 0, 0), prof, (0.33, 0.25, 0.21), METAL, 26, caps=False); b.lathe((s * 0.72, 0, 0), (-s, 0, 0), [(-0.056, 0.462), (0.056, 0.473)], (0.56, 0.55, 0.55), METAL, 26, caps=False)
        b.lathe((-0.95, 0, 0), (1, 0, 0), [(0, 0.055), (0.16, 0.055), (0.16, 0.10), (0.32, 0.10), (0.36, 0.075), (0.95, 0.070), (1.54, 0.075), (1.58, 0.10), (1.74, 0.10), (1.74, 0.055), (1.90, 0.055)], (0.31, 0.23, 0.19), METAL, 14)


def road(b, quads, rng):
    """What's left of it: heaved, cracked through, grown over at the sides, its paint nearly gone."""
    runs = [[quads[0]]]
    for q in quads[1:]: (runs[-1].append(q) if np.linalg.norm(q[0] - runs[-1][-1][3]) < 0.05 else runs.append([q]))
    out = []
    for run in runs:
        if len(run) < 2: continue
        A = np.array([(q[0] + q[1]) / 2 for q in run] + [(run[-1][2] + run[-1][3]) / 2]); A[:, 1] = 0; D = np.gradient(A, axis=0); D /= np.linalg.norm(D, axis=1)[:, None]; Rt = np.stack([-D[:, 2], 0 * D[:, 0], D[:, 0]], -1); S = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(A, axis=0), axis=1))]); k_ = 4; s = np.linspace(0, S[-1], (len(A) - 1) * k_ + 1); C = np.stack([np.interp(s, S, A[:, i]) for i in range(3)], -1); N = np.stack([np.interp(s, S, Rt[:, i]) for i in range(3)], -1); m = len(s); wob = lambda k: np.convolve(rng.normal(0, 1, m + 2), [0.25, 0.5, 0.25], "valid") * 0.7 + np.sin(s * 0.9 + k) * 0.3 + np.sin(s * 2.3 + k * 2) * 0.3
        el, er = 2.86 + 0.20 * wob(1), 2.86 + 0.20 * wob(4); lanes = np.array([-1.0, -0.84, -0.6, -0.34, 0.0, 0.34, 0.6, 0.84, 1.0]); step = 5 * k_; bump = lambda P: 0.020 * rough((P[..., 0], 0 * P[..., 0], P[..., 2]), 0.8, 2.0) + 0.013 * rough((P[..., 0], 0 * P[..., 0], P[..., 2]), 2.2, 7.0)
        for i in range(0, m - 1, step):
            j = slice(i, min(i + step, m - 1) + 1); X = np.where(lanes[:, None] < 0, lanes[:, None] * el[j], lanes[:, None] * er[j]); P = C[j] + X[..., None] * N[j]; k = bump(P); edge = soft(0.80, 1.0, np.abs(X) / 3.05); P[..., 1] = 0.046 * (1 - (X / 3.05) ** 2) + 0.016 + k - 0.030 * edge; q = rough((P[..., 0], 0 * k, P[..., 2]), 0.55, 9.0)[..., None]; c = np.clip(np.array(TAR) * (1 + 0.22 * q + 4.0 * k[..., None]) * (1 - 0.25 * edge[..., None]), 0, 1); b.add(up(grid(P, None, np.stack([X, -np.broadcast_to(s[j], X.shape)], -1), 6, s[j][-1] - s[j][0], c, ROAD)))
            for sd, e in ((-1, el), (1, er)): o = np.stack([e[j] * sd * 0.975, (e[j] + 0.26 + 0.14 * wob(7 * sd)[j]) * sd, (e[j] + 0.70 + 0.22 * wob(3 * sd)[j]) * sd]); P = C[j] + o[..., None] * N[j]; P[..., 1] = np.array([0.006, 0.014, -0.014])[:, None] + rng.normal(0, 0.006, o.shape); b.add(up(grid(P, None, np.stack([o, -np.broadcast_to(s[j], o.shape)], -1), 0.9, s[j][-1] - s[j][0], (0.30, 0.265, 0.215), EARTH)))
            if (i // step) % 2 == 0 and rng.random() < 0.55: a = i + rng.integers(0, 6); g = np.arange(a, min(a + rng.integers(6, 13), m - 1) + 1); y = bump(C[g]); P = np.stack([C[g] + N[g] * x + np.stack([0 * y, 0.066 + y, 0 * y], -1) for x in (-0.055, 0.055)]); b.add(up(grid(P, None, np.stack([np.stack([0 * s[g] + x, -s[g]], -1) for x in (-0.055, 0.055)]), 0.11, 6, tuple(np.array((0.62, 0.61, 0.58)) * rng.uniform(0.7, 1.0)), CONCRETE)))
            if (i // step) % 3 == 1:
                for sd in (-1, 1):
                    if rng.random() < 0.45: b.put("verge_post", C[i] + N[i] * sd * 3.9, math.atan2(-N[i][2], N[i][0]) , (rng.normal(0, 0.30), rng.normal(0, 0.35)))
        for i in range(int(S[-1] * 2.2)):
            j = rng.integers(0, m); sd = rng.choice([-1, 1]); p = C[j] + N[j] * sd * rng.uniform(1.0, 3.9); h = rng.uniform(0.015, 0.055)
            if i % 9 == 1: b.put("pebbles", p + [0, 0.02, 0], rng.uniform(0, 6), big=rng.uniform(0.8, 1.6), tint=(0.8, 0.78, 0.78))
            elif i % 5 == 2: sliver(b, p + [0, 0.02, 0], rng.uniform(0, 6), rng.uniform(0.08, 0.30), rng.uniform(0.03, 0.08), tuple(np.array(TAR) * rng.uniform(0.7, 1.1)), ROAD, 300 + i, (rng.uniform(-0.15, 0.15), rng.uniform(-0.15, 0.15)))
            elif i % 3: b.put(("rock1", "rock2", "rock3")[i % 7 % 3], p + [0, 0.01, 0], rng.uniform(0, 6), (rng.normal(0, 0.3), rng.normal(0, 0.3)), h * rng.uniform(5, 8), tuple(np.array((0.8, 0.77, 0.77)) * rng.uniform(0.85, 1.1)))
            else: blades(b, C[j] + N[j] * sd * rng.uniform(2.7, 3.9), 900 + i, rng.uniform(0.28, 0.66), 3, rng.uniform(0.3, 0.6))
        out.append((C, N, D))
    return out


def canal(b, rng, fell):
    # the sloping side: slabs of it, each gone its own way
    a = math.atan2(-LOW, 4.5); mid = np.array([0, LOW / 2, 16.25]); l = math.hypot(LOW, 4.5); n = np.array([0, math.cos(a), -math.sin(a)]); d = np.array([0, math.sin(a), math.cos(a)])
    for i in range(38):
        x = -74 + i * 4.0
        for k in range(2):
            t = (k - 0.5) * l / 2; sink = max(0.0, rng.normal(0, 0.022)); b.box(mid + [x, 0, 0] + d * t - n * (0.10 + sink), (3.965, 0.20, l / 2 - 0.03), tuple(CON * rng.uniform(0.90, 1.08)), CONCRETE, 0.0, "xXYzZ", (-a + rng.normal(0, 0.006), 0, rng.normal(0, 0.006)), r=0.012)
        if rng.random() < 0.8: [blades(b, mid + [x + 2.0 + rng.normal(0, 0.03), 0, 0] + d * rng.uniform(-0.45, 0.48) * l, int(rng.integers(1e6)), rng.uniform(0.2, 0.55), 4, rng.uniform(0.35, 0.6)) for _ in range(rng.integers(1, 5))]
        if rng.random() < 0.5: [blades(b, mid + [x + rng.uniform(-1.9, 1.9), 0, 0] + d * rng.normal(0, 0.03), int(rng.integers(1e6)), rng.uniform(0.2, 0.5), 4, 0.45) for _ in range(3)]
    b.quad(*[mid + [x, 0, 0] + d * t - n * 0.16 for x, t in ((-76, l / 2), (76, l / 2), (76, -l / 2), (-76, -l / 2))], (0.10, 0.09, 0.07), EARTH)
    # its floor: mud, heaped where the water's slow
    X, Z = np.meshgrid(np.linspace(-76, 76, 305), np.linspace(8.98, 14.15, 12)); heap = np.minimum(np.abs(X[..., None] - np.array(MOUTHS)).min(-1) / 3.0, 1.0) * soft(10.2, 9.0, Z) * 0.16 + soft(12.9, 14.1, Z) * 0.14; Y = LOW - 0.035 + 0.035 * rough((X, 0 * X, Z), 0.8, 3.0) + 0.016 * rough((X, 0 * X, Z), 2.4, 8.0) + heap * (0.6 + 0.7 * rough((X, 0 * X, Z), 0.45, 5.0)); c = np.clip(np.array((0.205, 0.180, 0.135)) * (1 + 0.30 * rough((X, 0 * X, Z), 1.1, 2.0))[..., None], 0, 1)
    for i in range(0, 304, 16): s = slice(i, i + 17); b.add(up(grid(np.stack([X, Y, Z], -1)[:, s], None, np.stack([X, Z], -1)[:, s], 8, 5.2, c[:, s], EARTH)))
    # over its wall: what grows up there, hanging down; and pipes that were cut off
    for i in range(26): x = rng.uniform(-66, 68); hang(b, (x, 0.10, 9.03), rng.uniform(0.6, 2.4), int(rng.integers(1e6)), rng.uniform(0.6, 1.8), int(rng.integers(4, 9)), rng.uniform(0.35, 0.6))
    for x, w, h in ((-31.0, 3.4, 3.2), (-9.5, 2.4, 2.6), (15.0, 4.0, 3.6), (40.0, 3.0, 3.0)): ivy(b, (x - w / 2, 0.05, 9.02), (1, 0, 0), (0, -1, 0), (0, 0, 1), w, h, int(rng.integers(1e6)), int(w * h * 13), 0.34, hue=0.42)
    for x, y in ((-34.0, -1.3), (-13.2, -2.0), (12.0, -1.1), (21.5, -2.3), (36.5, -1.6)): b.lathe((x, y, 8.95), (0, 0, 1), [(0, 0.16), (0.18, 0.165), (0.19, 0.155), (0.17, 0.135), (0.0, 0.13)], RUST, METAL, 14, caps=False); b.lathe((x, y, 9.01), (0, 0, 1), [(0.0, 0.0), (0.0, 0.135)][::-1], (0.03, 0.03, 0.03), PLAIN, 14, caps=False)
    for x in REAL:                          # in the mouths you can go in by: what's collected there
        for i in range(12): s = rng.choice([-1, 1]); q = rng.uniform(0.05, 0.22); b.put(("rock1", "rock_mossy", "chunk", "rock3")[i % 4], (x + s * rng.uniform(0.85, 1.9), LOW + 0.01, rng.uniform(9.3, 10.6)), rng.uniform(0, 6), (rng.normal(0, 0.3), rng.normal(0, 0.3)), q * 4.5, tuple(np.array((0.75, 0.72, 0.66)) * rng.uniform(0.8, 1.1)))
        [blades(b, (x + s * rng.uniform(1.0, 2.2), LOW + 0.02, rng.uniform(9.1, 9.7)), int(rng.integers(1e6)), rng.uniform(0.4, 0.9), 5, 0.5) for s in (-1, 1) for _ in range(5)]
    for i in range(70):
        x = rng.uniform(-68, 68); z = rng.choice([rng.uniform(9.2, 9.9), rng.uniform(13.1, 14.3)]); q = rng.uniform(0.05, 0.30)
        if min(abs(x - m) for m in REAL) < 2.4: continue
        if i % 3 == 0: [blades(b, (x + rng.normal(0, 0.3), LOW + 0.03, z), int(rng.integers(1e6)), rng.uniform(0.35, 0.95), 5, rng.uniform(0.4, 0.6)) for _ in range(3)]
        else: b.put(("rock1", "rock2", "rock_mossy", "rock3", "chunk")[i % 5], (x, LOW - q * 0.1, z), rng.uniform(0, 6), (rng.normal(0, 0.2), rng.normal(0, 0.2)), q * 4.4, tuple(np.array((0.78, 0.75, 0.70)) * rng.uniform(0.8, 1.1)))
    b.put("log", (-27.0, LOW + 0.03, 12.0), -0.35, big=(1.1, 1.1, 1.1), tint=(0.62, 0.60, 0.56)); b.put("log", (18.0, LOW + 0.02, 10.6), 0.5, big=(0.8, 0.9, 0.9), tint=(0.62, 0.60, 0.56)); b.put("cable_reel", (31.0, LOW + 0.40, 12.7), 0.7, (1.2, 0.2), tint=(0.7, 0.68, 0.66))
    b.put("case_green", (-15.6, LOW + 0.10, 10.4), 0.8, (1.35, 0.1)); b.put("suitcase", (-24.2, LOW + 0.12, 13.0), 2.1, (-1.4, 0.2))
    # what was the bridge
    for i, (m, z) in enumerate(fell):
        was = b.here; b.here = m; w, h, d_ = z; b.box((0, -0.06, 0), (w * 0.96, h * 0.55, d_ * 0.96), tuple(CON * 0.82), CONCRETE, faces="xXyYzZ", r=0.03); [b.box((x * w, -h * 0.5 - 0.16, 0), (0.34, 0.42, d_ * 0.93), tuple(CON * 0.74), CONCRETE, faces="xXyzZ", r=0.02) for x in (-0.36, 0, 0.36)]; b.here = m @ move((0, h * 0.5 - 0.012, 0)); cracked(b, w, d_, 51 + i, 1.1, 0.12, line=True); b.here = m
        for s in (-1, 1):
            for k in range(15): x = -w * 0.46 + k * w * 0.92 / 14 + rng.normal(0, 0.03); q = np.array([x, rng.uniform(-0.12, 0.10), s * d_ * 0.47]); r = rng.uniform(0.15, 0.75); b.tube([q, q + [rng.normal(0, 0.03), rng.normal(-0.02, 0.05), s * r * 0.5], q + [rng.normal(0, 0.14), rng.normal(-0.12, 0.16), s * r]], 0.009, (0.36, 0.205, 0.13), METAL, 5, 0.06)
        b.here = was
    for i in range(34): x, z = rng.normal(4.6, 3.2), rng.uniform(9.6, 14.0); q = rng.uniform(0.10, 0.42); (sliver(b, (x, LOW + 0.03, z), rng.uniform(0, 6), q, rng.uniform(0.08, 0.2), tuple(np.array(TAR) * rng.uniform(0.7, 1.0)) if i % 2 else tuple(CON * rng.uniform(0.7, 1.0)), ROAD if i % 2 else CONCRETE, 500 + i, (rng.uniform(-0.5, 0.5), rng.uniform(-0.5, 0.5))) if abs(x - 4) > 1.3 or z > 11.2 else None)


def drains(b, rng, pipes_):
    for i, (m, l) in enumerate(pipes_): pipe(b, m, l, i * 1.7, rng)
    for x in range(6):
        for z in range(5):
            o = node((x, z)); up_ = (x, z) in SHAFTS
            X, Z = np.meshgrid(np.linspace(-1.6, 1.6, 9), np.linspace(-1.6, 1.6, 9)); r = np.maximum(np.abs(X), np.abs(Z)); Y = 0.012 + 0.03 * rough((X + o[0], 0 * X, Z + o[2]), 1.6, 2.0) + soft(1.0, 1.6, np.minimum(np.abs(X), np.abs(Z))) * 0.13; c = np.clip(np.array((0.19, 0.165, 0.125)) * (1 + 0.3 * rough((X + o[0], 0 * X, Z + o[2]), 2.0, 5.0))[..., None], 0, 1); b.add(up(grid(np.stack([X + o[0], Y + o[1], Z + o[2]], -1), None, np.stack([X, Z], -1), 3.2, 3.2, c, EARTH)))
            if up_:                        # irons, to climb out by; the last few have gone
                for k in range(7):
                    if k in (2, 3): continue
                    y = o[1] + 0.75 + k * 0.42; w = o[2] - (0.60 if y > LOW + 2.7 else 1.6); b.tube([(o[0] - 0.17, y, w), (o[0] - 0.17, y - 0.02, w + 0.13), (o[0] + 0.17, y - 0.02, w + 0.13), (o[0] + 0.17, y, w)], 0.011, RUST, METAL, 6, 0.03) if y > LOW + 2.7 or z == 4 else None
                [vine(b, (o[0] + rng.uniform(-0.42, 0.42), LOW + 3.9, o[2] + rng.choice([-1, 1]) * 0.56), rng.uniform(0.6, 2.2), int(rng.integers(1e6)), rng.uniform(0.004, 0.010), (0.24, 0.18, 0.11), (0, 0, 1), 0.10) for _ in range(7)]
            for i in range(9):
                s = rng.choice([-1, 1], 2); p = o + [s[0] * rng.uniform(1.15, 1.5), 0.07, s[1] * rng.uniform(1.15, 1.5)]; q = rng.uniform(0.05, 0.2); b.put(("rock1", "rock2", "chunk", "rock3", "brick1")[i % 5], p, rng.uniform(0, 6), (rng.normal(0, 0.3), rng.normal(0, 0.3)), q * 4.2 if i % 5 != 4 else 1.0, tuple(np.array((0.72, 0.69, 0.62)) * rng.uniform(0.8, 1.1)))
    # what the water's left in the corners: some of it was yours
    left = {(1, 0): ("suitcase", 0.10, (1.3, 0.1)), (2, 1): ("holdall", 0.02, (0.1, 0.1)), (1, 2): ("case_red", 0.12, (-1.35, 0)), (2, 3): ("fence_post", 0.06, (1.5, 0.1)), (0, 2): ("cable_reel", 0.42, (1.25, 0)), (4, 1): ("case_green", 0.12, (0.2, 0.3)), (5, 3): ("suitcase", 0.1, (0.1, 1.4)), (3, 2): ("log", 0.05, (0, 0.05)), (0, 4): ("toolbox", 0.03, (0.1, 0.0)), (5, 4): ("holdall", 0.03, (0, 0))}
    for i, (c, (n, y, t)) in enumerate(left.items()): s = ((-1, -1), (1, 1), (-1, 1), (1, -1))[i % 4]; b.put(n, node(c) + [s[0] * 1.22, y, s[1] * 1.22], 0.8 * i, t, 0.55 if n in ("log", "cable_reel", "fence_post") else 1.0, (0.62, 0.60, 0.58))
    # up the steps
    for s in (-1, 1):
        for i in range(9): z = -30.4 - i * 0.82 + rng.normal(0, 0.1); blades(b, (-12 + s * 1.46, LOW + (-30.4 - z) * 0.569 + 0.04, z), int(rng.integers(1e6)), rng.uniform(0.15, 0.40), 4, 0.5)
        hang(b, (-12 + s * 1.48, 0.36, -33.0), 1.2, int(rng.integers(1e6)), 2.6, 9, 0.45)
    for i in range(26): k = int(rng.integers(0, 22)); b.put(("crumbs", "rock1", "pebbles", "chunk")[i % 4], (-12 + rng.choice([-1, 1]) * rng.uniform(0.6, 1.4), LOW + 0.171 * (k + 1), -30.4 - (k + 0.5) * 0.30), rng.uniform(0, 6), big=rng.uniform(0.3, 0.7), tint=(0.78, 0.76, 0.70))


def line(b, rng):
    """The railway; and it's been pulled about."""
    zs = RAIL
    for x0, x1 in ((-140, -26), (23, 140)): [rail(b, x0, x1, zs + s, 0.055) for s in (-0.72, 0.72)]
    bent(b, [(-26, 0.043, zs - 0.72), (-20, 0.043, zs - 0.80), (-15, 0.10, zs - 1.9), (-11, 0.42, zs - 3.8), (-8.6, 1.05, zs - 5.6)], tilt=0.6); bent(b, [(-26, 0.043, zs + 0.72), (-21, 0.05, zs + 0.86), (-16, 0.06, zs + 0.5), (-11, 0.09, zs - 0.5), (-6.5, 0.04, zs - 1.2)], tilt=-0.7); bent(b, [(23, 0.043, zs - 0.72), (18, 0.05, zs - 0.9), (13.5, 0.55, zs - 1.7), (10.5, 1.7, zs - 2.2)], tilt=1.0); bent(b, [(23, 0.043, zs + 0.72), (19, 0.043, zs + 0.9), (15, 0.09, zs + 2.2), (12.5, 0.10, zs + 4.3)], tilt=-1.3)
    bed(b, -140, 140, [(zs - 2.7, -0.01), (zs - 2.1, 0.035), (zs - 1.4, 0.075), (zs - 0.4, 0.070), (zs + 0.4, 0.070), (zs + 1.4, 0.075), (zs + 2.1, 0.035), (zs + 2.7, -0.01)], (0.40, 0.37, 0.36), 0.5, 0.026, 9)
    for i in range(190):
        x = -95 + i * 0.86; k = max(0.0, 1 - abs(x - 2) / 24) ** 0.7
        if abs(x - CROSS) > 3.5 and rng.random() > k * 0.35: b.box((x + rng.normal(0, 0.03 + 0.3 * k), 0.03 + 0.06 * k * rng.random(), zs + rng.normal(0, 0.03 + 0.5 * k)), (0.25, 0.11, 2.45), tuple(np.array((0.33, 0.275, 0.245)) * rng.uniform(0.70, 1.10)), BOARD, rng.normal(0, 0.02 + 0.5 * k), faces="xXYzZ", tilt=(rng.normal(0, 0.10 * k + 0.001), 0, 0), r=0.012)
    for z0, z1, n in ((-2.62, -0.82, 8), (-0.62, 0.62, 6), (0.82, 2.62, 8)):
        for k in range(n):
            f = (k + 0.5) / n; z = z0 + (z1 - z0) * f; y = 0.105 if abs(z) < 1.4 else 0.105 * (1 - (abs(z) - 1.4) / 1.3) + 0.03
            if (k * 7 + n) % 11 != 3: b.put("crossing_plank", (CROSS + rng.normal(0, 0.10), y, zs + z), rng.normal(0, 0.02) + math.pi * (k % 2), (math.copysign(0.085, z) * (1 if k % 2 == 0 else -1) if abs(z) > 1.4 else 0, 0), (1, 1, ((z1 - z0) / n - 0.012) / 0.212), (rng.uniform(0.55, 0.82),) * 3)
    for x, t in ((-52, 0.05), (-17, 0.9), (58, 0.1)): b.put("relay_box", (x, 0, RAIL + 3.6), t, (0, t * 0.25), tint=(0.8, 0.8, 0.8)); b.solid((x - 0.5, 0, RAIL + 3.3), (x + 0.5, 1.3, RAIL + 3.9))
    # what was in it: other people's
    for i in range(40):
        x, z = rng.normal(4, 9), rng.choice([rng.normal(-46.8, 1.3), rng.normal(-56.5, 1.6)]); n = ("suitcase", "case_green", "case_red", "holdall")[i % 4]
        if abs(z - zs) < 2.8 or abs(x + 12) < 3 or (abs(x - 2) < 13 and -50.0 < z < -49) or -51.5 < z < -46 and 11.0 < x < 20 or z > -44.2: continue
        b.put(n, (x, (0.10, 0.12, 0.10, 0.02)[i % 4], z), rng.uniform(0, 6), (rng.choice([-1, 1]) * (1.45 if n != "holdall" else 0.05) + rng.normal(0, 0.08), rng.normal(0, 0.10)), tint=tuple(np.array((0.74, 0.72, 0.70)) * rng.uniform(0.7, 1.15)))
    for i in range(20): x, z = rng.normal(2, 9), rng.choice([rng.uniform(-48.5, -45.6), rng.uniform(-59, -55.6)]); (b.put("long_plank", (x, rng.uniform(0.02, 0.10), z), rng.uniform(0, 6), (rng.normal(0, 0.05), rng.normal(0, 0.2)), (1, 1, rng.uniform(0.35, 0.8)), tuple(np.array((0.62, 0.55, 0.52)) * rng.uniform(0.7, 1.2))) if abs(x + 12) > 3 else None)
    for p, t, k in (((-7.4, 0.42, -47.2), 0.6, (0.0, 0.18)), ((25.0, 0.36, -56.2), 1.9, (0.0, 0.62)), ((-24.2, 0.44, -48.6), -0.4, (0.0, 0.05)), ((10.6, 0.40, -57.8), 2.4, (0, -0.5))): wheels(b, p, t, k); b.solid(np.array(p) - [0.7, 0.44, 0.7], np.array(p) + [0.7, 0.4, 0.7])


@place("lines")
def lines(b, tape):
    import json; t0 = json.load(open(tape)); own = [t for t in t0 if t["own"] and t["name"][0] == "m"]; tall, snapped, stump = (max((t for t in own if lo < t["ops"][0][3][1] < hi), key=lambda t: len(t["ops"]))["name"] for lo, hi in ((40, 50), (10, 14), (2, 3))); three = (tall, snapped, stump); quads, pipes_, fell = [], [], []; b.tiny = 0.17; rng = np.random.default_rng(15)
    def skip(name, q):
        if name in three or halt_skip(q, HALT): return True
        M = np.vstack([np.array(q[1]).reshape(3, 4), [0, 0, 0, 1]])
        if q[0] == "box":
            z, k = q[3], q[5]
            if abs(z[0] - 280) < 0.1 or k == BOARD and near_(z, (0.26, 0.12, 2.4)) or k == MOSS: return True
            if k == ROAD: t = q[8]; fell.append((M @ move(q[2], rot(t[0], q[6], t[2])), z)); return True
        if q[0] == "quad" and q[7] == ROAD: quads.append(np.array(q[2:6])); return True
        if q[0] == "quad" and q[7] == GRASS and abs(q[2][1] - q[4][1]) > 0.5: return True
        if q[0] == "quad" and q[7] == CONCRETE: return True                      # (the canal's floor and side)
        if q[0] == "arch" and abs(q[4] - 1.18) < 0.001: pipes_.append((M @ move((0, 0, q[5])), q[6] - q[5])); return True
        return False
    b.read(tape, skip); main = b.now; thing = {t.name: t for t in b.things}
    for p in main.patches:
        if p.kind == GRASS and np.ptp(p.P[:, 1]) < 0.01: p.k = 0.0          # (its light's from above)
    # ---- the poles: they're all lit in one place, and the game does the rest
    b.here = np.eye(4); b.now = thing[tall]; pole(b)
    b.now = thing[snapped]; ys = np.array([5.94, 8, 10, 12.8]); r = np.interp(ys, [1.6, 46], [0.298, 0.16]); b.put("pole_foot"); b.tube(np.stack([0 * ys, ys, 0 * ys], -1), r, WOOD, BOARD, 14, caps=False); b.put("snapped_top", (0, 12.8, 0), 0.4); b.put("crossarm", (0, 12.0, 0), 0.0, (0, 0.10)); b.tube([(-1.5, 12.2, 0.02), (-1.62, 10.6, 0.25), (-1.45, 9.2, 0.20)], 0.012, (0.13, 0.13, 0.15), CLOTH, 5, 0.3)
    b.now = thing[stump]; ys = np.array([-0.2, 0.0, 0.5, 1.4, 2.6]); b.tube(np.stack([0 * ys, ys, 0 * ys], -1), np.array([0.36, 0.345, 0.312, 0.300, 0.296]), tuple(np.array(WOOD) * 0.8), BOARD, 14, caps=False); b.put("snapped_top", (0, 2.6, 0), 2.0, big=(1.12, 1.0, 1.12)); [blades(b, (math.cos(a) * 0.4, 0, math.sin(a) * 0.4), int(a * 100), 0.45, 4, 0.5) for a in np.arange(0, 6.2, 0.7)]
    for k, n in enumerate(three): t = thing[n]; t.at.append(move(AWAY - [90.0 * k, 0, 0])); t.show = len(t.at) - 1; t.layer = 1
    # ---- what holds the wire up, and the lamps: a bit of iron at the top of each
    for t in b.things:
        if t.own and t.name not in three and len(t.patches) and all(p.kind == BOARD for p in t.patches):
            P = np.concatenate([p.P for p in t.patches]); y = P[:, 1].max(); c = P[P[:, 1] > y - 0.03][:, [0, 2]].mean(0); b.now = t; b.lathe((c[0], y - 0.16, c[1]), (0, 1, 0), [(0, 0.080), (0, 0.090), (0.04, 0.090), (0.04, 0.080)], IRON, METAL, 12, caps=False)
            if c[1] > -0.1: b.lathe((c[0], y - 0.005, c[1]), (0, 1, 0), [(0, 0.020), (0.02, 0.020), (0.02, 0.052), (0.05, 0.036), (0.075, 0.050), (0.12, 0.026), (0.125, 0.0)], (0.55, 0.60, 0.62), PLAIN, 12, caps=False)
            else: foot = P[:, 1].min(); [blades(b, (c[0] + math.cos(a) * 0.18, foot, c[1] + math.sin(a) * 0.18), int(a * 77), 0.40, 4, 0.5) for a in np.arange(0, 6.2, 1.1)]
    b.now = main; b.here = np.eye(4); ways = road(b, quads, rng); canal(b, rng, fell); drains(b, rng, pipes_); line(b, rng); halt(b, HALT, 5)
    for C, N, D in ways:                   # where it stops: broken off, tipping
        for i, s in ((0, -1), (-1, 1)):
            if not 7 < C[i][2] < 21: continue
            p = C[i] + D[0 if i == 0 else -1] * s * 0.9; d = D[0 if i == 0 else -1] * s; was = b.here; b.here = move(p + [0, -0.02, 0], rot(0, math.atan2(d[0], d[2])) @ rot(0.05)); cracked(b, 6.0, 2.0, 61 + i, 1.0, 0.30, line=False); b.here = was
    # ---- the drain out of here
    z = DRAIN[2] - 1.0; bank(b, z, DRAIN[0], rng, (0.33, 0.37, 0.22))
    with at(b, (DRAIN[0], 0, z + 0.2)):
        for i in range(34): x = rng.uniform(-2.0, 2.0); q = rng.uniform(0.02, 0.11); b.put(("rock1", "rock2", "rock_mossy", "rock3")[i % 4], (x, -q * 0.3, rng.uniform(0.25, 1.5)), rng.uniform(0, 6), (rng.normal(0, 0.2), rng.normal(0, 0.2)), q * 6, tuple(np.array((0.8, 0.77, 0.76)) * rng.uniform(0.85, 1.1)))
        ivy(b, (0.75, 2.55, 0.04), (1, 0, 0), (0, -1, 0), (0, 0, 1), 2.2, 2.2, 41, 90, 0.32, hue=0.4); hang(b, (-1.5, 2.62, 0.20), 1.7, 44, 2.0, 12); hang(b, (0.2, 2.62, 0.20), 0.9, 45, 1.2, 8)
        for i in range(16): blades(b, (rng.choice([-1, 1]) * rng.uniform(0.9, 3), 0, rng.uniform(0.3, 1.6)), 1500 + i, rng.uniform(0.35, 0.9), 4, 0.5)
    for x, zz, t, l in ((-33, 39.0, 0.7, 3.4), (12.0, 33.0, -0.5, 2.8), (21, -13, 1.9, 3.8), (-40, 28, 2.6, 3.0)): d = np.array([math.cos(t), 0, math.sin(t)]); b.put("log", (x, 0, zz), -t, big=(l / 3.4, 1, 1), tint=(0.75, 0.72, 0.70)); [b.solid((x + d[0] * q - 0.2, 0, zz + d[2] * q - 0.2), (x + d[0] * q + 0.2, 0.35, zz + d[2] * q + 0.2)) for q in np.arange(0.2, l - 0.1, 0.4)]
    road_ = np.concatenate([C for C, _, _ in ways])
    for i in range(40):
        x, zz = rng.uniform(-64, 66), rng.choice([rng.uniform(21, 70), rng.uniform(-43, 6)]); q = rng.uniform(0.10, 0.44)
        if np.min(np.hypot(road_[:, 0] - x, road_[:, 2] - zz)) > 4.4 and not (abs(x + 12) < 3 and -40 < zz < -28) and np.hypot(x + 60, zz - 61.5) > 9: b.put(("rock_mossy", "rock3", "rock1", "rock_mossy", "rock2")[i % 5], (x, -q * 0.12, zz), i * 1.9, big=np.array((1.15, 1.0, 1.0)) * q * 4.6, tint=tuple(np.array((0.8, 0.77, 0.77)) * rng.uniform(0.85, 1.1)))
    for x, zz, t, k in ((-23.4, 32.2, 0.5, 0), (42.6, -20.2, 1.2, 0)): b.put("cable_reel", (x, 0.612, zz), t); b.solid((x - 0.5, 0, zz - 0.5), (x + 0.5, 1.2, zz + 0.5))
    for x, zz, t in ((-42.0, 40.0, 0.4), (24.0, 36.0, 2.0), (-6.0, 44.5, 1.1), (36.0, 12.6 + 9, 2.7)): b.put("crossarm", (x, 0.12, zz), t, (1.5, 0.05)); cable(b, [(x + math.cos(t) * q * 0.7, 0.04 + 0.02 * (q % 2), zz - math.sin(t) * q * 0.7 + 0.35 * math.sin(q * 1.3)) for q in range(-6, 8)], 0.014, (0.13, 0.13, 0.15), 0.0)
    b.boxed(); fine(b, lambda p: p.kind == CONCRETE and p.P[:, 1].min() < -0.35 and p.w * p.h > 0.5, 0.42, lambda P, N: stains(P, N, CON)); fine(b, lambda p: p.kind == SLAB and p.P[:, 2].max() < -66 and p.w * p.h > 0.5, 0.35, lambda P, N: stains(P, N, CON * 1.05, -0.2)); fine(b, lambda p: p.kind == CONCRETE and p.P[:, 1].min() > -0.3 and p.P[:, 1].max() < 1.2 and p.w > 4, 1.0, lambda P, N: stains(P, N, CON, -3.0))
    stand = [tuple(C[i] + N[i] * x + [0, 1.6, 0]) for C, N, _ in ways for i in range(0, len(C), 5) for x in (-6, -2, 2, 6)] + [(x, 1.6, z) for x in np.arange(-64, 66, 11.0) for z in list(np.arange(-44, 6, 10.0)) + list(np.arange(21, 70, 10.0))] + [(DRAIN[0] + x, 1.6, DRAIN[2] + z) for x in (-3, 0, 3) for z in (0.5, 3, 5)] + [(-60 + x, 1.9, 61.5 + z) for x in (-3.5, 0, 3) for z in (-3, 0, 2.6)]
    stand += [tuple(node((x, z)) + [dx, 1.5, dz]) for x in range(6) for z in range(5) for dx, dz in ((0, 0), (0.8, 0.8), (-0.8, -0.8))] + [tuple(to(m, (0, 0.5, l * t))) for m, l in pipes_ for t in (0.1, 0.35, 0.65, 0.9)] + [(x, LOW + 1.6, z) for x in np.arange(-66, 69, 4.0) for z in (10.2, 12.8)] + [(x, -1.0, 16.0) for x in np.arange(-64, 67, 8.0)] + [(-12, LOW + 1.6 + 4.1 * t, -29.8 - 7.4 * t) for t in np.linspace(0, 1, 6)] + [(x, y, z) for x in np.arange(-10, 12, 2.5) for y, z in ((1.7, -48.0), (5.4, -52.0), (1.7, -56.5))]
    stand += [tuple(AWAY - [90.0 * k, 0, 0] + [math.cos(a) * r, y, math.sin(a) * r]) for k in range(3) for a in np.arange(0, 6.2, 0.4) for r, y in ((1.6, 1.6), (4.0, 1.6), (9.0, 1.6), (3.0, 9.0))]
    def open_(L):
        import bpy; sky(L, (0.94, 0.97, 1.0), 1.0, low=0.25); L.posts = []
        for p, w in [(node((x, z)) + [0, 1.75, 0], 30.0) for x in range(6) for z in range(5)] + [(to(m, (0, 0.1, l / 2)), 5.0 * l) for m, l in pipes_]: d = bpy.data.lights.new("in", "POINT"); d.energy = w; d.shadow_soft_size = 0.35; d.color = (1, 1, 1); o = bpy.data.objects.new("in", d); bpy.context.collection.objects.link(o); o.location = (p[0], -p[2], p[1]); L.posts.append(o)
    return dict(size=2048, dens=34, glow=0.0, up=1.0, near=3.0, stand=stand, samples=40, tries=12, lit=lambda p: 0.0, sky=open_, above_y=0.10, above=((-78.0, -78.0, 78.0, 78.0), 1536, 1536, [(-78.0, 8.6, 78.0, 18.5), (-13.6, -37.6, -10.4, -29.4)], (0.20, 0.22, 0.13)), eyes=[((-22.0, 3.0, 41.0), None, None)], look=((-24.5, 1.7, 43.5), (-19.5, 1.2, 38.0)))
