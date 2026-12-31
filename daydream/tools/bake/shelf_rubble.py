"""Models: what's lying about. Stones, broken floor, bricks, bits of ceiling."""
from model import *


def rock(seed, z, col=(0.52, 0.50, 0.46), chips=9, rough=0.30, moss=0.0, faces=460, **k):
    q = np.random.default_rng(seed); K = [(unit(q.normal(0, 1, 3)), q.uniform(0, 6)) for _ in range(9)]
    def extra(P, O):          # (it broke in layers; and it's been out in the rain)
        lay = P @ unit(q.normal(0, 1, 3) * [0.4, 1, 0.4]) if False else P @ K[0][0]; w = sum(np.sin(P @ d * (60 + 55 * i) + p) * 0.72 ** i for i, (d, p) in enumerate(K[1:])); return 0.0030 * w * (0.6 + rough) + 0.0022 * np.tanh(np.sin(lay * 190 + w * 0.8) * 3)
    return lump((0, z[1] * 0.29, 0), z, stone(col, moss=moss, grime=0.8, second=(0.32, 0.31, 0.29), grain=1.0, **k), seed, rough, chips, 6, 40, flat=0.40, small=26, faces=faces, extra=extra)


@model("rubble", 820, 0.022, "y")
def rock1(): rock(1, (0.24, 0.17, 0.19))


@model("rubble", 820, 0.022, "y")
def rock2(): rock(4, (0.17, 0.12, 0.20), (0.58, 0.53, 0.45), 12, 0.24)


@model("rubble", 760, 0.022, "y")
def rock3(): rock(7, (0.30, 0.13, 0.21), (0.46, 0.47, 0.47), 10, 0.36)


@model("rubble", 820, 0.022, "y")
def rock_mossy(): rock(11, (0.27, 0.20, 0.23), (0.50, 0.48, 0.43), 9, 0.30, moss=0.9)


@model("rubble", 900, 0.010, "y")
def pebbles():
    """A handful, over 0.4."""
    q = np.random.default_rng(3)
    for i in range(13): a = q.uniform(0, TAU); d = 0.20 * math.sqrt(q.uniform(0, 1)); s = q.uniform(0.014, 0.042); lump((math.cos(a) * d, s * 0.29, math.sin(a) * d), (s * q.uniform(0.8, 1.3), s * 0.62, s), stone([(0.56, 0.53, 0.48), (0.44, 0.43, 0.42), (0.64, 0.60, 0.52)][i % 3], dust=0.3, grain=0.9), i + 1, 0.28, 5, 4, 50, small=8, faces=46)


def slab(seed, n, r_, high, top=(0.78, 0.76, 0.72)):
    """A piece of the floor, its top still polished."""
    q = np.random.default_rng(seed); a = np.sort((np.arange(n) + q.uniform(-0.3, 0.3, n)) / n * TAU); R = r_ * q.uniform(0.62, 1.10, n); k = []
    for i in range(n):
        p, e = np.array([math.cos(a[i]), math.sin(a[i])]) * R[i], np.array([math.cos(a[(i + 1) % n]), math.sin(a[(i + 1) % n])]) * R[(i + 1) % n]; m = 9 if now.hi else 3
        for j in range(m): t = j / m; o = (p + (e - p) * t); k.append(o + (q.normal(0, 0.0045, 2) if j else 0))
    k = np.array(k); C = concrete((0.60, 0.57, 0.53), grime=0.8); rings([[(x * s, y, z * s) for x, z in k] for s, y in ((0.90, 0.0), (0.97, high * 0.35), (1.0, high * 0.72))], C, smooth=25); rings([[(x * s, y, z * s) for x, z in k] for s, y in ((1.0, high * 0.72), (1.0, high * 0.97), (0.985, high))], stone(top, rough=0.34, second=(0.50, 0.44, 0.40), spots=1.0, veins=0.0, grime=0.8, dust=0.3, grain=1.0), smooth=25)


@model("rubble", 620, 0.014, "y")
def slab1(): slab(2, 5, 0.24, 0.050)


@model("rubble", 620, 0.014, "y")
def slab2(): slab(5, 6, 0.17, 0.045)


@model("rubble", 620, 0.014, "y")
def slab3(): slab(9, 4, 0.13, 0.055)


def brick_(seed, bite, m):
    """0.215 by 0.066 by 0.102: a dent in its top, its corners knocked off."""
    q = np.random.default_rng(seed); K = [(unit(q.normal(0, 1, 3)), q.uniform(0, 6)) for _ in range(6)]; cuts = [(np.array(s) * [1, 1, 1], k) for s, k in (((0.8, 0.45, 0.4), 0.108), ((-0.7, 0.5, -0.5), 0.106), ((0.55, -0.5, -0.67), 0.098))]
    def f(P):
        P = P + wob(seed, 0.07, 0.003)(P) * 0 + (wob(seed, 0.07, 0.003)(P) - P)
        P[:, 1] -= 0.010 * np.clip(1 - (P[:, 0] / 0.075) ** 4, 0, 1) * np.clip(1 - (P[:, 2] / 0.034) ** 4, 0, 1) * (P[:, 1] > 0.055)
        for d, k in cuts: d = unit(d); s = (P - [0, 0.033, 0]) @ d; P = P - np.outer(np.maximum(s - k * 0.94, 0) * 0.95, d)
        if bite: e = 0.128 - 0.22 * (P[:, 1] - 0.033) - 0.12 * P[:, 2] - 0.010 * np.sin(P[:, 2] * 85 + 1) - 0.008 * np.sin(P[:, 1] * 120); P[:, 0] = -0.1075 + (P[:, 0] + 0.1075) * e / 0.215          # (broken off, about the middle)
        if now.hi: P = P + 0.0010 * np.stack([sum(np.sin(P @ d * (90 + 90 * i) + p + a) * 0.75 ** i for i, (d, p) in enumerate(K)) for a in (0, 2, 4)], 1)
        return P
    n = (30, 10, 15) if now.hi else (9, 3, 5); V, F = [], []          # a block of squares, all six sides
    key = {}
    def pt(i, j, k):
        if (i, j, k) not in key: key[i, j, k] = len(V); e = 0.004; p = np.array([(i / n[0] - 0.5) * 0.215, j / n[1] * 0.066, (k / n[2] - 0.5) * 0.102]); V.append(p)
        return key[i, j, k]
    for a in range(3):
        b, c = (a + 1) % 3, (a + 2) % 3
        for side in (0, n[a]):
            for i in range(n[b]):
                for j in range(n[c]):
                    o = [0, 0, 0]; o[a] = side; g = []
                    for di, dj in ((0, 0), (1, 0), (1, 1), (0, 1)): o[b], o[c] = i + di, j + dj; g.append(pt(*o))
                    F.append(tuple(g if side else g[::-1]))
    P = np.array(V); emit(f(P.copy()), F, P, m, smooth=38)


@model("rubble", 900, 0.012, "y")
def brick1(): brick_(4, 0, brick()); lump((0.02, 0.058, 0.004), (0.095, 0.020, 0.052), concrete((0.70, 0.68, 0.63), grime=0.9), 3, 0.8, 5, 5, 50, small=20, faces=90)


@model("rubble", 900, 0.012, "y")
def brick2(): brick_(6, 2, brick((0.52, 0.27, 0.21), lime=0.7))


@model("rubble", 620, 0.02, "y")
def chunk():
    """Concrete, with what was in it sticking out."""
    lump((0, 0.050, 0), (0.24, 0.16, 0.19), concrete((0.62, 0.60, 0.57), grime=0.7), 21, 0.34, 11, 6, 40, flat=0.35, small=40, faces=420); R = metal("dull", rust=0.95)
    for i, (a, b) in enumerate((((0.09, 0.065, 0.02), (0.36, 0.145, 0.05)), ((0.06, 0.10, -0.05), (0.30, 0.255, -0.13)), ((-0.09, 0.040, 0.04), (-0.33, 0.012, 0.13)))): tube(spline([a, (np.array(a) + b) / 2 + [0, 0.015, 0.012], b], 14), 0.0065, R, low=5)


@model("rubble", 800, 0.012, "y")
def crumbs():
    """Plaster and bits of tile that have come off a wall, over 0.5."""
    q = np.random.default_rng(8); P = concrete((0.80, 0.78, 0.73), grime=0.4); T = ceramic((0.90, 0.89, 0.85), grime=0.7, chips=0.6); C = clay((0.70, 0.46, 0.36))
    for i in range(9): a, d, s = q.uniform(0, TAU), 0.24 * math.sqrt(q.uniform(0, 1)), q.uniform(0.012, 0.045); lump((math.cos(a) * d, s * 0.23, math.sin(a) * d), (s, s * 0.5, s * 0.8), P, i + 40, 0.3, 7, 4, 45, small=10, faces=44)
    for i in range(8):
        a, d = q.uniform(0, TAU), 0.24 * math.sqrt(q.uniform(0, 1)); n = int(q.integers(3, 6)); w = q.uniform(0.025, 0.06); k = [(math.cos(t) * w * q.uniform(0.7, 1.1), math.sin(t) * w * q.uniform(0.7, 1.1)) for t in np.sort(q.uniform(0, 0.8, n) + np.arange(n)) / n * TAU]
        with at((math.cos(a) * d, 0.006 + 0.004 * (i % 3), math.sin(a) * d), q.uniform(0, 6), (q.uniform(-0.2, 0.2), q.uniform(-0.2, 0.2))): plate(k, (0.004, 0.009), T, bev=0.001, axis="y"); plate([(x * 0.98, y * 0.98) for x, y in k], (0.0, 0.004), C, bev=0.0005, axis="y")
