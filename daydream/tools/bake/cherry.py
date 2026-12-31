"""The tree on the terrace: how its limbs go (tools/bake/shelf_dream.py makes them), and where the blossom sits on them.
    python tools/bake/cherry.py          -> places/cherry.bin (points, normals, where in places/leaves.png, colours: as in tools/bake/grow.py's Crown)"""
import math, os, struct, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
MID, HALF = np.array([0.0, 3.30, 0.0]), np.array([2.45, 1.30, 2.45])


def unit(v): v = np.asarray(v, float); return v / max(np.linalg.norm(v), 1e-9)
def turned(v, axis, a): axis = unit(axis); return v * math.cos(a) + np.cross(axis, v) * math.sin(a) + axis * (axis @ v) * (1 - math.cos(a))
def across(d): return unit(np.cross(d, [0.3, 0.2, 1.0] if abs(d[1]) > 0.7 else [0, 1, 0]))


def limbs(seed=11):
    """-> [(its points, how thick at each, how far out it branched)], [(where a twig ends, which way it points)]"""
    r = np.random.default_rng(seed); out, tips = [], []
    def grow(a, d, l, th, deep):
        n = [9, 8, 6, 5][deep]; P = [np.asarray(a, float)]; R = [th]; d = unit(d)
        for i in range(n):
            t = (i + 1) / n; d = unit(d + r.normal(0, [0.05, 0.13, 0.17, 0.2][deep], 3) + [0, [0.0, 0.035, 0.0, -0.05][deep], 0]); q = (P[-1] - MID) / HALF; far = np.linalg.norm(q)
            if deep and far > 0.86: d = unit(d - unit(q / HALF) * 0.8 * (far - 0.72))          # (it keeps to its round head)
            P.append(P[-1] + d * l / n); R.append(th * (1 - [0.30, 0.60, 0.62, 0.80][deep] * t))
        P, R = np.array(P), np.array(R); out.append((P, R, deep)); return P, R, d
    def on(P, k): j = min(int(k * (len(P) - 1)), len(P) - 2); f = k * (len(P) - 1) - j; return P[j] * (1 - f) + P[j + 1] * f, unit(P[j + 1] - P[j])
    foot = np.array([0.0, -0.10, 0.0]); lean = unit([-0.10, 1.0, 0.07]); P, R, d = grow(foot, lean, 1.80, 0.175, 0)
    big = []
    for i, (k, a, up, l, th) in enumerate(((1.0, 0.4, 0.92, 2.45, 0.118), (0.97, 2.7, 1.02, 2.35, 0.108), (0.93, 4.6, 0.86, 2.30, 0.100), (0.86, 1.6, 1.16, 2.0, 0.080), (0.80, 5.6, 1.22, 1.95, 0.074))):
        at, dd = on(P, k); side = np.array([math.cos(a), 0, math.sin(a)]); big.append(grow(at - side * th * 0.35 - [0, th * 0.5, 0], dd * math.cos(up) + side * math.sin(up), l, th, 1))
    end = lambda R, k: float(np.interp(k, np.linspace(0, 1, len(R)), R))
    def off(P, R, k, turn, g, l, th, deep): at, dd = on(P, k); s_ = turned(across(dd), dd, turn); return grow(at, dd * math.cos(g) + s_ * math.sin(g), l, th, deep)
    for i, (P1, R1, d1) in enumerate(big):
        side_ = [(0.34 + 0.15 * j, j * 2.4 + i, r.uniform(0.62, 0.95), 0.62) for j in range(5)] + [(1.0, i + 1.0, 0.42, 0.94), (1.0, i + 1.0 + math.pi, 0.55, 0.86)]          # (the last two are what it ends in: it forks, and goes on)
        for j, (k, a, g, th) in enumerate(side_):
            P2, R2, d2 = off(P1, R1, k, a + r.uniform(-0.4, 0.4), g, r.uniform(0.85, 1.15) * (1.15 - 0.35 * k), end(R1, k) * th, 2); tips += [(P2[3], d2), (P2[4], d2), (P2[5], d2)]
            for m, (k, a, g, th) in enumerate([(0.38 + 0.22 * m, m * 2.4 + j, r.uniform(0.6, 1.0), 0.62) for m in range(3)] + [(1.0, j, 0.35, 0.95), (1.0, j + math.pi, 0.5, 0.85)]):
                P3, R3, d3 = off(P2, R2, k, a + r.uniform(-0.4, 0.4), g, r.uniform(0.40, 0.62), end(R2, k) * th, 3); tips += [(P3[-1], d3), (P3[3], d3)]
    return out, tips


def skin(P, R, deep, n, fine_, seed):
    """Rings round it: it bulges where it branches, has ridges running up, and spreads into roots at the foot. [ring][point]"""
    rng = np.random.default_rng(100 + seed); k = 26 if fine_ and deep == 0 else 14 if deep == 0 else ((4 if fine_ else 2) * (len(P) - 1) // (1 if deep < 2 else 2) if deep < 3 else 6 if fine_ else 2) + 1; t = np.linspace(0, 1, k) ** (1.25 if deep == 0 else 1.0); s = np.linspace(0, 1, len(P)); from scipy.interpolate import CubicSpline
    C = CubicSpline(s, P)(t); q = np.interp(t, s, R); T = np.gradient(C, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); x = across(T[0]); rings = []; ph = rng.uniform(0, 6.28, 6); a = np.arange(n) / n * math.tau
    for i in range(k):
        x = unit(x - T[i] * (x @ T[i])); y = np.cross(T[i], x); w = 1 + 0.045 * np.sin(3 * a + ph[0] + t[i] * 3) + 0.035 * np.sin(5 * a + ph[1] - t[i] * 5) + 0.05 * math.sin(t[i] * 11 + ph[2])
        if fine_: w = w + 0.012 * np.sin(11 * a + ph[3] + 2 * np.sin(t[i] * 9)) + 0.008 * np.sin(17 * a + ph[4] - t[i] * 14)
        if deep == 0: h = C[i][1]; f = max(0.0, 1 - (h + 0.10) / 0.62) ** 2.2; w = w * (1 + f * (0.42 + 0.52 * np.maximum(np.cos(a * 5 + ph[5] + 0.4 * np.sin(a * 2)), -0.15))) + 0.16 * math.exp(-((t[i] - 0.94) / 0.10) ** 2)
        elif t[i] < 0.12: w = w * (1 + 0.28 * (1 - t[i] / 0.12) ** 2)
        rings.append(C[i] + (x[None] * np.cos(a)[:, None] + y[None] * np.sin(a)[:, None]) * (q[i] * w)[:, None])
    return np.array(rings)


def spray(k):
    """A twig in full flower, modelled petal by petal, flat (0..1 both ways): the way tools/bake/leaves.py's are."""
    import leaves as L; r = L.rng; s = L.Sheet(); main, _ = L.curve((0.5, 0.01), math.pi / 2, 0.80, r.uniform(-0.3, 0.3), 14); s.stem(main, 0.011, (0.26, 0.19, 0.17)); twigs = [main]
    for i, t in enumerate((3, 5, 6, 8, 9, 11)): side = 1 if (i + k) % 2 else -1; q, _ = L.curve(main[t], math.pi / 2 - side * r.uniform(0.6, 1.05), (0.42 - t * 0.022) * r.uniform(0.85, 1.12), side * r.uniform(-0.1, 0.5), 9); s.stem(q, 0.006, (0.28, 0.20, 0.18)); twigs.append(q)
    def flower(c, q, face, deep):
        a0 = r.uniform(0, 6.28); pale = r.uniform(0.90, 1.0); c = np.asarray(c, float)
        for ring_, (big, up, n) in enumerate(((1.0, 0.18, 5), (0.80, 0.55, 5)) if r.random() < 0.65 else ((1.0, 0.24, 5),)):
            for j in range(n): t = a0 + ring_ * 0.63 + j * math.tau / n + r.uniform(-0.08, 0.08); s.leaf(c + [0, 0, ring_ * 0.004], t, q * big * r.uniform(0.92, 1.08), "petal", (2.0 + 0.97 * pale, (0.80 - 0.16 * deep - 0.05 * ring_) * pale, (0.85 - 0.10 * deep - 0.03 * ring_) * pale), up + 0.45 * math.cos(t - face) * r.uniform(0.6, 1.0), r.uniform(-0.15, 0.15), 0.12, 0.25)
        for j in range(5): s.leaf(c + [0, 0, 0.006], a0 + j * 1.2566 + 0.4, q * 0.30, "slim", (2.86, 0.52, 0.44), 0.9)
    nodes = [(q, i) for q in twigs for i in range(3 if q is main else 1, len(q))]; r.shuffle(nodes)
    for q, i in nodes:
        if r.random() < 0.12: continue
        o = q[i]
        for j in range(r.integers(1, 5)):                         # (they come in bunches, each on a stalk of its own)
            a = r.uniform(0, 6.28); l = r.uniform(0.018, 0.062); c = o + [math.cos(a) * l, math.sin(a) * l * 0.8 - 0.012, r.uniform(0.05, 0.15)]; c[:2] = np.clip(c[:2], 0.05, 0.95); s.stem([o, (o + c) / 2 + [0, 0.008, 0], c], 0.0022, (0.42, 0.40, 0.24))
            if r.random() < 0.13: [s.leaf(c, a + z, 0.030, "box", (2.90, 0.42, 0.52), 0.3) for z in (0, 0.9, -0.9)]
            else: flower(c, r.uniform(0.031, 0.043), a, r.uniform(0, 1))
        if r.random() < 0.30: a = r.uniform(0.2, 2.9); s.leaf(o + [0, 0, 0.03], a, r.uniform(0.07, 0.12), "broad", L.tone(), 0.25, r.uniform(-0.4, 0.4))
    return s


def sheet():
    """-> places/cherry_spray.png: two sprays, side by side."""
    import leaves as L; from PIL import Image; from scipy import ndimage as nd; L.spray = spray; out = []
    for k in (0, 1):
        L.rng.bit_generator.state = np.random.default_rng(60 + k).bit_generator.state; a = L.shoot(k); al = a[..., 3]; al[:5] = 0; al[:, :5] = 0; al[:, -5:] = 0; c = a[..., :3] / np.maximum(al[..., None], 1e-3); solid = al > 0.6; i = nd.distance_transform_edt(~solid, return_distances=False, return_indices=True); c = c[i[0], i[1]]
        green = c[..., 0] < c[..., 1] * 1.10; c = np.where(green[..., None], c * (0.5 / c[solid & green].mean()), c); out.append(np.concatenate([np.clip(c, 0, 1), al[..., None]], -1)); print("spray %d: %.0f%% of it" % (k, solid.mean() * 100), flush=True)
    Image.fromarray((np.concatenate(out, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(PLACES, "cherry_spray.png"), optimize=True)


PLACES = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "places")
if __name__ == "__main__":
    if "sheet" in sys.argv or not os.path.exists(os.path.join(PLACES, "cherry_spray.png")): sheet()
    from grow import Crown; from planting import Hold, keep
    r = np.random.default_rng(3); _, tips = limbs(); c = Crown(); hold = Hold()
    for p, d in tips:
        for i in range(1 if r.random() < 0.55 else 2):
            y = unit(d * 0.75 + r.normal(0, 0.62, 3) + [0, 0.0, 0]); x = turned(across(y), y, r.uniform(0, 6.28)); s = r.uniform(0.44, 0.72); o = p - y * s * 0.30 + r.normal(0, 0.05, 3); n = unit((o + y * s * 0.5 - MID) / HALF + r.normal(0, 0.25, 3)); c.put(o, x * s * 0.5, y * s, n + [0, 0.25, 0], ("broad", "slim")[r.integers(0, 2)], float(np.clip(r.normal(0.5, 0.2), 0, 1)), 0.42)
    c.into(hold, 0.0, dark=0.42, thick=0.22); keep(hold, "cherry.bin", 2.0)
