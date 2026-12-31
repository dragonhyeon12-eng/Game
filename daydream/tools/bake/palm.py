"""The palm on its round in the water, by the terrace: where its trunk goes (tools/bake/shelf_dream.py makes it), and its fronds.
    python tools/bake/palm.py [sheet]          -> places/palm.bin, places/palm_low.bin (scripts/kit.gd, sprays); "sheet": places/palm_frond.png again"""
import math, os, struct, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
PLACES = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "places")
CROWN = np.array([0.0, 3.30, 0.0]); HALF = 0.215          # half a frond's width, of its length
TIP = 0.905          # (where its rib ends, in the picture: the last leaflets go on past it)
CELLS = (0.225, 0.675)                                       # the middles of the two fronds in the picture; what their ribs are drawn with is at 0.905 to 0.995


def unit(v): v = np.asarray(v, float); return v / max(np.linalg.norm(v), 1e-9)


def trunk(n=60):
    """-> its points, foot first, and how thick it is at each."""
    t = np.linspace(0, 1, n); x = 0.42 * (1 - t) ** 1.9 - 0.05 * np.sin(t * math.pi) * t; z = -0.20 * (1 - t) ** 1.6 + 0.07 * np.sin(t * math.pi * 1.1) * (1 - t); y = -0.12 + t * (CROWN[1] + 0.10)
    q = 0.108 + 0.085 * np.exp(-t * 11) + 0.016 * np.exp(-((t - 0.86) / 0.10) ** 2) + 0.006 * np.sin(t * 17) - 0.012 * t; return np.stack([x, y, z], 1), q


def fronds():
    """-> [(its rib: points, which way is up at each, how old it is 0..1, which of the two pictures, how far round it turns)]"""
    r = np.random.default_rng(5); out = []; n = 27
    for k in range(n):
        age = k / (n - 1.0); a = k * 2.39996 + r.normal(0, 0.10); d = np.array([math.cos(a), 0, math.sin(a)]); l = (2.05 + 0.75 * math.sin(math.pi * min(age * 0.8 + 0.18, 1))) * r.uniform(0.92, 1.08)
        up = math.radians(82 - 98 * age ** 1.15 + r.normal(0, 4)); bend = math.radians(62 + 26 * r.uniform(0, 1) - 22 * age); s = np.linspace(0, 1, 29); e = up - bend * s ** 1.35; side = r.normal(0, 0.16)
        if k >= n - 2: e = np.radians(-38) - np.radians(48) * s ** 0.6                          # (two that are done for, hanging down by the trunk)
        step = l / 28; P = [CROWN + d * 0.075 + [0, 0.10 - 0.30 * age, 0]]; w = np.array([-d[2], 0, d[0]])
        for i in range(28): g = d * math.cos(side * s[i] * s[i] * 2) + w * math.sin(side * s[i] * s[i] * 2); P.append(P[-1] + (g * math.cos(e[i]) + np.array([0, math.sin(e[i]), 0])) * step)
        P = np.array(P); T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); U = np.array([unit(np.cross(np.cross(q, [0, 1.0, 0]) if abs(q[1]) < 0.985 else w, q)) for q in T]); tw = r.normal(0, 0.55)
        U = np.array([u * math.cos(tw * q ** 1.4) + np.cross(t_, u) * math.sin(tw * q ** 1.4) for u, t_, q in zip(U, T, s)]); out.append((P, U, age, 1 if age > 0.72 or r.random() < 0.12 else 0))
    return out


def leaflets():
    """For the light: what the fronds shade. -> points, triangles"""
    v, f = [], []
    for P, U, age, _ in fronds():
        T = np.gradient(P, axis=0); L_ = np.linalg.norm(T, axis=1).sum(); T /= np.linalg.norm(T, axis=1, keepdims=True); s = np.linspace(0, 1, len(P))
        for q in np.linspace(0.13, 0.985, 34):
            p, u, t = (np.array([np.interp(q, s, A[:, i]) for i in range(3)]) for A in (P, U, T)); x = np.cross(t, u); w = long_(q) * L_
            for e in (-1, 1): n = len(v); tip = p + x * e * w * 0.82 + t * w * 0.50 + u * w * 0.10 - np.array([0, 0.22 * w, 0]); v += [tuple(p), tuple(p + t * 0.045), tuple(tip)]; f.append((n, n + 1, n + 2))
    return v, f


def long_(t): return HALF * 0.98 * np.clip(np.sin(math.pi * np.clip(t * 0.80 + 0.13, 0, 1)), 0, 1) ** 0.62          # (how long its leaflets are, t of the way along)


def sheet():
    """-> places/palm_frond.png: a frond in its prime, one that's getting on, and a strip of rib."""
    import leaves as L; from PIL import Image; from scipy import ndimage as nd; L.SIDE = 1024; r = np.random.default_rng(41); S = L.Sheet()
    def blade(o, a, l, w, c, bend, z, up):
        m = 16; t = np.linspace(0, 1, m); an = a + bend * t ** 1.4; q = np.stack([np.cumsum(np.cos(an)) - np.cos(an[0]), np.cumsum(np.sin(an)) - np.sin(an[0])], 1) / (m - 1) * l; n = np.stack([-np.sin(an), np.cos(an)], 1)
        h = w * (0.45 + 0.55 * np.sin(math.pi * np.minimum(t * 0.9 + 0.16, 1)) ** 0.8) * (1 - t ** 2.6) ** 0.8; P = []; U = []
        for e in (-1, -0.5, 0, 0.5, 1): P.append(np.concatenate([q + n * (h * e)[:, None], (z + up * l * t - 0.10 * l * t * t + np.abs(e) * h * 0.55)[:, None]], 1)); U.append(np.stack([t * 0.02, np.full(m, abs(e) * 0.05)], 1))
        P = np.stack(P, 1).reshape(-1, 3) + [o[0], o[1], 0]; U = np.stack(U, 1).reshape(-1, 2); dry = np.clip((t - (1 - c[1])) / max(c[1], 0.02), 0, 1) ** 0.7 if c[1] > 0 else 0 * t; col = c[0][None] * (1 - dry[:, None]) + np.array([0.66, 0.50, 0.30]) * dry[:, None]; S.add(P, [(i * 5 + j, i * 5 + j + 1, i * 5 + j + 6, i * 5 + j + 5) for i in range(m - 1) for j in range(4)], np.repeat(col, 5, 0), U)
    for k, x0 in enumerate(CELLS):
        n = 66
        for e in (-1, 1):
            for i in range(n):
                t = 0.115 + 0.875 * (i + 0.5 * (e > 0) + r.uniform(-0.25, 0.25)) / n
                if r.random() < (0.015 if k == 0 else 0.10): continue
                l = float(long_(t)) * r.uniform(0.92, 1.0) * (1.0 if k == 0 or r.random() < 0.8 else r.uniform(0.45, 0.9)); a = math.pi / 2 - e * (1.16 - 0.72 * t + r.normal(0, 0.035 if k == 0 else 0.09)); v = r.uniform(0.42, 0.60); c = np.array([v * r.uniform(0.98, 1.08), v, v * r.uniform(0.80, 0.98)]); dry = r.uniform(0, 0.10) if k == 0 else r.uniform(0.10, 0.75) if r.random() < 0.6 else 0.12
                blade((x0 + e * 0.002, t * TIP), a, l, 0.0068 * r.uniform(0.85, 1.12), (c if k == 0 else c * [1.10, 1.0, 0.72], dry), e * r.uniform(0.02, 0.22), 0.010 + 0.004 * r.uniform(0, 1), r.uniform(0.02, 0.16))
        y = np.linspace(0.0, TIP * 0.995, 40); S.stem(np.stack([np.full(40, x0), y, np.full(40, 0.022)], 1), 0.0075, (0.62, 0.58, 0.34) if k == 0 else (0.66, 0.54, 0.33))
    for i in range(12): x = 0.900 + i * 0.009; v = 0.52 + 0.10 * math.sin(i * 2.1) + r.uniform(-0.03, 0.03); S.add([(x, 0, 0), (x + 0.0092, 0, 0), (x + 0.0092, 1, 0), (x, 1, 0)], [(0, 1, 2, 3)], (v * 1.14, v * 1.04, v * 0.62), np.full((4, 2), 20.0))
    L.spray = lambda k: S; a = L.shoot(0); al = a[..., 3].copy(); al[:4, :900] = 0; c = a[..., :3] / np.maximum(al[..., None], 1e-3); solid = al > 0.6; i = nd.distance_transform_edt(~solid, return_distances=False, return_indices=True); c = c[i[0], i[1]]; c *= 0.5 / c[solid].mean(); print("%.0f%% of it leaf" % (solid.mean() * 100))
    Image.fromarray((np.concatenate([np.clip(c, 0, 1), al[..., None]], -1) * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(PLACES, "palm_frond.png"), optimize=True)


class Bit: pass


def mesh():
    """The fronds themselves: a strip, folded along its rib and drooping at the sides, and the rib, which is round."""
    from planting import Hold, keep
    h = Hold()
    for j, (P, U, age, k) in enumerate(fronds()):
        T = np.gradient(P, axis=0); L_ = np.linalg.norm(T, axis=1).sum(); T /= np.linalg.norm(T, axis=1, keepdims=True); s = np.linspace(0, 1, len(P)); X = np.cross(T, U); V, N, C, W, F = [], [], [], [], []; across = np.array([-1, -0.66, -0.33, 0, 0.33, 0.66, 1.0]); dead = age > 0.95
        shade = np.clip((0.50 + 0.50 * s ** 0.6) * (1 - 0.42 * age), 0, 1); take = range(0, len(P), 2); fold = 0.34 * (1 - age * 0.7)
        for a, i in enumerate(take):
            for e in across: w = HALF * L_ * e; p = P[i] + X[i] * w * (1 - 0.10 * abs(e)) + U[i] * abs(w) * fold * (1 - 0.55 * abs(e)) - np.array([0, 1.0, 0]) * abs(w) * abs(e) * (0.20 + 0.25 * age); V.append(p); N.append(unit(U[i] * 0.9 + X[i] * e * 0.35 + unit(P[i] - CROWN + [0, 0.4, 0]) * 0.5)); C.append((shade[i], np.clip(0.25 + 0.75 * age + 0.1 * math.sin(j * 5), 0, 1), 0.95 * s[i] ** 1.6 * (0.3 if dead else 1))); W.append((CELLS[k] + e * HALF, 1 - s[i] * 0.985))
        m = len(across); F += [(a * m + b, a * m + b + 1, a * m + m + b + 1) for a in range(len(take) - 1) for b in range(m - 1)] + [(a * m + b, a * m + m + b + 1, a * m + m + b) for a in range(len(take) - 1) for b in range(m - 1)]
        o = len(V); n = 6
        for i in range(len(P)):
            if s[i] > TIP: break
            q = 0.022 * (1 - 0.82 * s[i]) * (1.35 - 0.35 * min(s[i] * 9, 1)); flat = 1 + 1.2 * max(0.0, 1 - s[i] * 8)
            for b in range(n + 1): t = b / n * math.tau; d = X[i] * math.cos(t) * flat + U[i] * math.sin(t); V.append(P[i] + d * q - U[i] * q * 0.6); N.append(unit(d)); C.append((shade[i], 0.35 + 0.5 * age, 0.95 * s[i] ** 1.6 * (0.3 if dead else 1))); W.append((0.910 + 0.080 * b / n, 0.02 + 0.96 * s[i]))
        F += [z for i in range(int((s <= TIP).sum()) - 1) for b in range(n) for z in ((o + i * 7 + b, o + i * 7 + b + 1, o + i * 7 + b + 8), (o + i * 7 + b, o + i * 7 + b + 8, o + i * 7 + b + 7))]
        g = Bit(); g.P, g.N, g.U, g.col, g.F = np.array(V), np.array(N), np.array(W), np.array(C, float), np.array(F); h.add(g)
    keep(h, "palm.bin"); print(sum(len(g.F) for g in h.got), "triangles")


def low():
    """What's come up round its foot."""
    from grow import Crown; from planting import Hold, keep; r = np.random.default_rng(8); c = Crown(); h = Hold()
    for i in range(95):
        a = r.uniform(0, 6.28); q = 0.86 * math.sqrt(r.uniform(0.02, 1)); o = np.array([math.cos(a) * q, 0.20 + 0.05 * (1 - q), math.sin(a) * q]); y = unit([math.cos(a) * 0.55 * q + r.normal(0, 0.22), 1.0, math.sin(a) * 0.55 * q + r.normal(0, 0.22)]); b = r.uniform(0, 6.28); x = unit(np.cross(y, [math.cos(b), 0, math.sin(b)])); l = r.uniform(0.20, 0.44) * (1.15 - 0.45 * q)
        c.put(o - y * 0.03, x * l * 0.5, y * l, unit([y[0], 1.0, y[2]]), ("blades", "blades", "fern", "slim")[r.integers(0, 4)], float(np.clip(r.normal(0.55, 0.2), 0, 1)), 0.25)
    for i in range(26):
        a = r.uniform(0, 6.28); o = np.array([math.cos(a) * 0.93, 0.30, math.sin(a) * 0.93]); d = np.array([math.cos(a), 0, math.sin(a)]); l = r.uniform(0.26, 0.46); y = unit(d * 0.62 + [0, 0.25, 0]); x = unit(np.cross(y, [0, 1, 0])); c.put(o - d * 0.10, x * l * 0.42, y * l, unit(d + [0, 0.9, 0]), ("fern", "blades", "broad")[r.integers(0, 3)], float(r.uniform(0.3, 0.8)), 0.18)
    c.into(h, 0.1, dark=0.25, thick=0.35); keep(h, "palm_low.bin")


if __name__ == "__main__":
    if "sheet" in sys.argv or not os.path.exists(os.path.join(PLACES, "palm_frond.png")): sheet()
    mesh(); low()
