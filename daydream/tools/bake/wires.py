"""10, The High Wires: poles as tall as buildings, in the fog."""
from how import *

WOOD, IRON, YELLOW, RUST = (0.50, 0.44, 0.44), (0.36, 0.36, 0.42), (0.96, 0.76, 0.28), (0.50, 0.36, 0.30)
HALT, RAIL, CROSS, DRAIN = (-60.0, 0, 61.5), -52.0, 30.0, (34.0, 0, -68.0); CRANKS, FACES = [(-20, 0, 38), (18, 0, 8), (40, 0, -28)], [0.5, -0.9, -1.4]
SUN = (-0.35, 0.80, -0.48); HIGH = 30.0          # the sun, and how high up the gaps in the cloud are (as in scripts/places/highwires.gd)
LANDS = [(-51.0, 57.5, 3.2, 2.2), (-31.0, 50.5, 2.6, 3.2), (-20.6, 37.0, 2.4, 2.0), (-9.0, 33.0, 1.5, 2.6), (3.0, 15.0, 2.6, 1.6), (17.6, 9.0, 2.6, 2.4), (5.0, -7.0, 1.5, 2.6), (13.0, -22.0, 2.2, 1.6), (38.6, -26.6, 2.8, 2.6), (30.0, -45.5, 2.4, 1.5), (33.4, -65.4, 2.6, 2.4), (-42.0, 40.0, 2.2, 1.4)]          # where the sun gets through the cloud: the middle of each patch on the ground, half its size
GAPS = [(x + SUN[0] / SUN[1] * HIGH, z + SUN[2] / SUN[1] * HIGH, w, d) for x, z, w, d in LANDS]


def pole(b):
    """The tall one. Everything that's at the foot of it is there to be looked at; the rest's a long way up."""
    r = np.random.default_rng(4); ys = np.array([5.94, 8, 12, 17, 23, 29, 35, 41, 46.0]); P = np.stack([0.02 * np.sin(ys * 0.35) * (ys > 6), ys, 0.03 * np.sin(ys * 0.22 + 1) * (ys > 6)], -1); R = np.interp(ys, [1.6, 46], [0.298, 0.16]); b.tube(P, R, WOOD, BOARD, 14); b.put("pole_foot")
    b.lathe((0, 46.0, 0), (0, 1, 0), [(0, 0.19), (0.04, 0.19), (0.10, 0.02)], (0.44, 0.46, 0.48), METAL, 12)
    for i in range(5, 40):                 # something to climb by
        s = 1 if i % 2 else -1; y = 2.6 + i * 0.75; q = np.interp(y, [1.6, 46], [0.298, 0.16]); b.tube([(s * (q - 0.02), y, 0), (s * (q + 0.15), y, 0), (s * (q + 0.16), y + 0.045, 0)], 0.011, IRON, METAL, 5, 0.0, caps=False)
    for a, y0 in enumerate((12.0, 25.0, 38.0)):
        for o in (0.0, -1.0):
            y = y0 + o; q = np.interp(y, [1.6, 46], [0.298, 0.16]); t = r.normal(0, 0.008)
            if a == 0: b.put("crossarm", (0, y, 0), 0.0, (0, t), (1, 1, (q + 0.02) / 0.24)); continue
            for s in (-1, 1): b.box((0, y, s * (q + 0.02)), (3.4, 0.14, 0.09), tuple(np.array(WOOD) * r.uniform(0.80, 0.95)), BOARD, tilt=(0, 0, t), r=0.008); b.tube([(s * 0.95, y - 0.05, q + 0.075), (0, y - 0.62, q + 0.02)], 0.016, IRON, METAL, 5)
            for x in (-1.5, -0.8, 0.8, 1.5): b.lathe((x, y + 0.07, 0), (0, 1, 0), [(0, 0.066), (0.05, 0.045), (0.09, 0.055), (0.16, 0.02)], (0.84, 0.88, 0.90), PLAIN, 7, caps=False)
        if a == 0: b.put("transformer", (0, y0 - 2.6, 0.62)); [b.tube([(s * 0.14, y0 - 1.42, 0.62), (s * 0.35, y0 - 1.0, 0.50), (s * 0.80, y0 - 0.78, 0.05)], 0.011, (0.16, 0.16, 0.18), CLOTH, 5, 0.12) for s in (-1, 1)]


def bank(b, z, c, rng, col, dark=1.0, wide=3.2, high=2.5):
    """The bank on the far side of the line, as far as you can see to either side; worn into lumps, and longer grass on it."""
    for s in (-1, 1):
        u = np.concatenate([np.arange(0, 60, 1.25), np.arange(60, 221, 8.0)]); x = c + s * (wide + u); t = np.linspace(0, 1, 7); X, T = np.meshgrid(x, t); k = rough_((X, 0 * X, T * 4), 0.55, 3.0); k2 = rough_((X, 0 * X, T * 4), 1.6, 8.0); on = np.clip(u / 1.5, 0, 1)[None] * np.sin(np.pi * T); Y = high * (T + 0.10 * np.sin(2 * np.pi * T - np.pi) * -1 * np.clip(u / 2, 0, 1)[None]) + on * (0.20 * k + 0.07 * k2); Z = z + 2.4 - 3.6 * T + on * 0.22 * k2; C = np.clip(np.asarray(col, float) * dark * (1 + 0.17 * k[..., None] * np.array([1.2, 0.9, 0.6]) + 0.12 * k2[..., None]), 0, 1); P = np.stack([X, Y, Z], -1); i = 0
        while i < len(u) - 1: j = min(i + (6 if u[i] < 60 else 2), len(u) - 1); q = slice(i, j + 1); b.add(up(grid(P[:, q], None, np.stack([X, T * 4.3], -1)[:, q], abs(x[j] - x[i]), 4.3, C[:, q], GRASS))); i = j
        for n in range(190): v = rng.uniform(0.3, 56); f = rng.uniform(0.04, 0.98); a = int(np.searchsorted(u, v)) - 1; g = (v - u[a]) / (u[a + 1] - u[a]); h = min(int(f * 6), 5); w = f * 6 - h; p = (P[h, a] * (1 - g) + P[h, a + 1] * g) * (1 - w) + (P[h + 1, a] * (1 - g) + P[h + 1, a + 1] * g) * w; blades(b, p - [0, 0.03, 0], 7000 + n + (s > 0) * 500, rng.uniform(0.22, 0.62), 3, rng.uniform(0.35, 0.65))


def rough_(p, k=1.0, seed=0.0): x, y, z = (np.asarray(q, float) * k for q in p); return (np.sin(x * 1.3 + 1.7 * np.sin(z * 0.9 + seed)) * np.cos(z * 0.7 + seed) + 0.5 * np.sin(x * 2.9 + seed * 2) * np.cos(z * 3.1) + 0.27 * np.sin(x * 6.7 - z * 5.9 + seed)) / 1.5


@place("highwires")
def highwires(b, tape):
    import json; t0 = json.load(open(tape)); own = [t for t in t0 if t["own"] and t["name"][0] == "m"]; sort = {"bush": [], "tree": []}; tall = None
    for t in own:
        f = t["ops"][0]
        if f[0] == "lump" and len(t["ops"]) < 10: sort["bush"].append(t["name"])
        elif f[0] == "post" and len(t["ops"]) < 10: sort["tree"].append(t["name"])
        elif f[0] == "post": tall = t["name"]
    soft = set(sort["bush"] + sort["tree"] + [tall]); road, col = [], (0.50, 0.49, 0.54); b.tiny = 0.17
    def skip(name, q):
        if name in soft: return True
        if halt_skip(q, HALT): return True
        if q[0] == "box":
            z, k = q[3], q[5]; w = np.array([q[1][3] + q[2][0], q[1][7] + q[2][1], q[1][11] + q[2][2]])
            if abs(z[0] - 280) < 0.1 and k == METAL: return True                     # (the lines, and what they lie on)
            if k == BOARD and np.abs(np.array(z) - [0.26, 0.12, 2.4]).max() < 1e-3: return True
            if k == BOARD and abs(z[0] - 6.8) < 1e-3: return True                    # (the crossing)
        if q[0] == "quad" and q[7] == ROAD:
            if max(abs(q[2][0] - q[4][0]), abs(q[2][2] - q[4][2])) > 100: return True
            road.append(np.array(q[2:6])); return True
        if q[0] == "quad" and q[7] == GRASS and abs(q[2][1] - q[4][1]) > 0.5: return True          # (the bank)
        if q[0] == "quad" and q[7] == PLAIN and abs(q[2][1] - q[4][1]) < 1e-3 and q[2][1] < 0.05: return True
        return False
    b.read(tape, skip); main = b.now; thing = {t.name: t for t in b.things}; rng = np.random.default_rng(31)
    for p in main.patches:
        if p.kind == GRASS and np.ptp(p.P[:, 1]) < 0.01 and p.P[0, 1] < 0.1: p.k = 0.0          # (its light's from above)
    b.now = thing[tall]; b.now.show = 12; pole(b)
    for i, n in enumerate(sort["bush"]): b.now = thing[n]; bush(b, (0, -0.02, 0), 21 + i, [(0.66, 0.92, 0.60), (0.80, 0.70, 0.66), (0.52, 1.10, 0.50)][i], ["broad", "slim", "slim"][i], 0.19, 230, [0.0, 0.10, 0.22][i], [0.45, 0.30, 0.55][i])
    for i, n in enumerate(sort["tree"]): b.now = thing[n]; tree(b, (0, 0, 0), [3, 7, 12][i], [6.6, 7.6, 5.2][i], [2.7, 2.3, 2.9][i], [0.17, 0.19, 0.15][i], ["broad", "slim", "slim"][i], 0.42, hue=[0.40, 0.30, 0.50][i], many=[2.3, 1.6, 1.2][i], tidy=0.3)
    b.now = main
    # the road: worn, cambered, crumbled along its edges
    L = np.array([(q[0] + q[3]) / 2 for q in road[:0]]) if False else None; A = np.array([(q[0] + q[1]) / 2 for q in road] + [(road[-1][2] + road[-1][3]) / 2]); keep = [0]
    for i in range(1, len(A)): keep.append(i)
    A[:, 1] = 0; D = np.gradient(A, axis=0); D /= np.linalg.norm(D, axis=1)[:, None]; Rt = np.stack([-D[:, 2], 0 * D[:, 0], D[:, 0]], -1); S = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(A, axis=0), axis=1))]); fine = 3; s = np.linspace(0, S[-1], (len(A) - 1) * fine + 1); C = np.stack([np.interp(s, S, A[:, i]) for i in range(3)], -1); N = np.stack([np.interp(s, S, Rt[:, i]) for i in range(3)], -1); m = len(s); wob = lambda k: (rng.normal(0, 1, m + 8)[:m] * 0.5 + np.sin(s * 0.9 + k) * 0.3 + np.sin(s * 2.3 + k * 2) * 0.3)
    el, er = 3.02 + 0.09 * wob(1), 3.02 + 0.09 * wob(4); lanes = np.array([-1.0, -0.72, -0.4, 0.0, 0.4, 0.72, 1.0]); step = 5 * fine
    for i in range(0, m - 1, step):
        k = slice(i, min(i + step, m - 1) + 1); X = np.where(lanes[:, None] < 0, lanes[:, None] * el[k], lanes[:, None] * er[k]); P = C[k] + X[..., None] * N[k]; P[..., 1] = 0.052 * (1 - (X / 3.05) ** 2) + 0.012 - 0.022 * np.exp(-((np.abs(X) - 1.45) / 0.35) ** 2); b.add(up(grid(P, None, np.stack([X, -np.broadcast_to(s[k], X.shape)], -1), 6, s[k][-1] - s[k][0], col, ROAD)))
        for sd, e in ((-1, el), (1, er)):          # stones and dirt, where it gives out
            o = np.stack([e[k] * sd * 0.985, (e[k] + 0.22 + 0.12 * wob(7 * sd)[k]) * sd, (e[k] + 0.62 + 0.20 * wob(3 * sd)[k]) * sd]); P = C[k] + o[..., None] * N[k]; P[..., 1] = np.array([0.016, 0.020, -0.012])[:, None] + rng.normal(0, 0.006, o.shape); b.add(up(grid(P, None, np.stack([o, -np.broadcast_to(s[k], o.shape)], -1), 0.8, s[k][-1] - s[k][0], (0.52, 0.48, 0.46), GRAVEL)))
        q = s[i]; y = lambda x: 0.056 * (1 - (x / 3.05) ** 2) + 0.016
        if (i // step) % 2 == 0 and rng.random() < 0.86:          # what's left of the paint
            j = np.arange(i, min(i + step - 4, m - 1) + 1); P = np.stack([C[j] + N[j] * x + [0, y(0) , 0] for x in (-0.055, 0.055)]); b.add(up(grid(P, None, np.stack([np.stack([0 * s[j] + x, -s[j]], -1) for x in (-0.055, 0.055)]), 0.11, 7, tuple(np.array((0.86, 0.85, 0.84)) * rng.uniform(0.86, 1.0)), CONCRETE)))
        for sd in (-1, 1):
            if rng.random() < 0.80: j = np.arange(i + rng.integers(0, 4), min(i + step - rng.integers(0, 4), m - 1) + 1); P = np.stack([C[j] + N[j] * x * sd + [0, y(x) + 0.0015, 0] for x in (2.72, 2.81)]); b.add(up(grid(P, None, np.stack([np.stack([0 * s[j] + x, -s[j]], -1) for x in (0, 0.1)]), 0.09, 7, tuple(np.array((0.84, 0.83, 0.83)) * rng.uniform(0.82, 1.0)), CONCRETE)))
        if (i // step) % 3 == 1:          # posts with reflectors, leaning any way they like
            for sd in (-1, 1):
                if rng.random() < 0.22: continue
                p = C[i] + N[i] * sd * 3.95; t = math.atan2(D[i // fine][0], D[i // fine][2])
                b.put("verge_post", p, t, (rng.normal(0, 0.07), rng.normal(0, 0.09)))
    for i in range(300):                   # loose stones along it, tufts at its edges
        j = rng.integers(0, m); sd = rng.choice([-1, 1]); x = sd * (rng.uniform(2.6, 3.9)); p = C[j] + N[j] * x; h = rng.uniform(0.015, 0.05)
        if i % 12 == 1: b.put("pebbles", p + [0, 0.004, 0], rng.uniform(0, 6), big=rng.uniform(0.8, 1.5), tint=(1.0, 0.96, 0.98))
        elif i % 3: b.put(("rock1", "rock2", "rock3")[i % 7 % 3], p - [0, h * 0.2, 0], rng.uniform(0, 6), (rng.normal(0, 0.3), rng.normal(0, 0.3)), h * rng.uniform(5, 8), tuple(np.array((1.0, 0.96, 0.98)) * rng.uniform(0.85, 1.1)))
        else: blades(b, C[j] + N[j] * sd * rng.uniform(3.2, 3.9), 900 + i, rng.uniform(0.28, 0.62), 3, rng.uniform(0.3, 0.6))
    for c, f in zip(CRANKS, FACES):
        with at(b, c, f): [blades(b, (math.cos(a) * rng.uniform(0.62, 0.95), 0.0, 0.75 + math.sin(a) * rng.uniform(0.55, 0.85)), int(rng.integers(1e6)), rng.uniform(0.25, 0.55), 3, 0.45) for a in rng.uniform(0, 6.28, 12)]
    halt(b, HALT, 5)
    # the railway
    zs = RAIL
    for sd in (-0.72, 0.72): rail(b, -140, 140, zs + sd, 0.055)
    bed(b, -140, 140, [(zs - 2.7, -0.01), (zs - 2.1, 0.035), (zs - 1.4, 0.075), (zs - 0.4, 0.070), (zs + 0.4, 0.070), (zs + 1.4, 0.075), (zs + 2.1, 0.035), (zs + 2.7, -0.01)], (0.56, 0.52, 0.52), 0.5, 0.020, 9)
    for i in range(190):
        x = -95 + i * 0.86
        if abs(x - CROSS) > 3.5: b.box((x + rng.normal(0, 0.03), 0.03, zs + rng.normal(0, 0.03)), (0.25, 0.11, 2.45), tuple(np.array((0.50, 0.42, 0.38)) * rng.uniform(0.75, 1.10)), BOARD, rng.normal(0, 0.02), faces="xXYzZ", r=0.012)
    for z0, z1, n in ((-2.62, -0.82, 8), (-0.62, 0.62, 6), (0.82, 2.62, 8)):          # boards across it for the road, with grooves for the wheels
        for k in range(n): f = (k + 0.5) / n; z = z0 + (z1 - z0) * f; y = 0.105 if abs(z) < 1.4 else 0.105 * (1 - (abs(z) - 1.4) / 1.3) + 0.03; b.put("crossing_plank", (CROSS + rng.normal(0, 0.03), y, zs + z), rng.normal(0, 0.004) + math.pi * (k % 2), (math.copysign(0.085, z) * (1 if k % 2 == 0 else -1) if abs(z) > 1.4 else 0, 0), (1, 1, ((z1 - z0) / n - 0.012) / 0.212), (rng.uniform(0.82, 1.08),) * 3)
    for x in (-52, -17, 14, 58): b.put("relay_box", (x, 0, RAIL + 3.6), rng.normal(0, 0.05), (0, rng.normal(0, 0.02))); b.solid((x - 0.5, 0, RAIL + 3.3), (x + 0.5, 1.3, RAIL + 3.9))
    cable(b, [(x, 0.09, RAIL + 2.95 + 0.06 * math.sin(x)) for x in np.arange(-90, 91, 6.0)], 0.022, (0.22, 0.22, 0.25), 0.02)
    bank(b, DRAIN[2] - 1.0, DRAIN[0], rng, (0.50, 0.60, 0.33))
    # the drain: rust under its ring, what's left of a grating, stones, moss and weeds
    z = DRAIN[2] - 1.0
    with at(b, (DRAIN[0], 0, z + 0.2)):
        for i in range(26): x = rng.uniform(-1.8, 1.8); q = rng.uniform(0.02, 0.09); b.put(("rock1", "rock2", "rock_mossy", "rock3")[i % 4], (x, -q * 0.3, rng.uniform(0.25, 1.3)), rng.uniform(0, 6), (rng.normal(0, 0.2), rng.normal(0, 0.2)), q * 6, tuple(np.array((1.0, 0.96, 0.98)) * rng.uniform(0.85, 1.1)))
        ivy(b, (0.9, 2.55, 0.04), (1, 0, 0), (0, -1, 0), (0, 0, 1), 2.0, 1.7, 41, 60, 0.30, hue=0.4); hang(b, (-1.7, 2.62, 0.20), 1.2, 44, 1.1, 7); [fern(b, (x, 0.0, 0.18), 70 + i, rng.uniform(0.4, 0.7), 7, 0.45) for i, x in enumerate((-2.6, -1.5, 1.45, 2.3, 2.8))]
        for i in range(10): blades(b, (rng.choice([-1, 1]) * rng.uniform(0.9, 3), 0, rng.uniform(0.3, 1.6)), 1500 + i, rng.uniform(0.35, 0.7), 4, 0.5)
    # here and there: a fallen trunk, big stones, the stump of a pole, a reel nobody took away
    for x, z, t, l in ((-33, 41.5, 0.7, 3.4), (9.5, 24, -0.5, 2.8), (23, -13, 1.9, 3.8)): d = np.array([math.cos(t), 0, math.sin(t)]); b.put("log", (x, 0, z), -t, big=(l / 3.4, 1, 1)); [b.solid((x + d[0] * q - 0.2, 0, z + d[2] * q - 0.2), (x + d[0] * q + 0.2, 0.35, z + d[2] * q + 0.2)) for q in np.arange(0.2, l - 0.1, 0.4)]; [blades(b, np.array([x, 0, z]) + d * rng.uniform(0, l) + [rng.normal(0, 0.25), 0, rng.normal(0, 0.25)], 1700 + int(x * 10) + k, 0.45, 3) for k in range(6)]
    for i in range(22): x, z = rng.uniform(-60, 60), rng.uniform(-40, 66); q = rng.uniform(0.12, 0.42); near = np.min(np.hypot(C[:, 0] - x, C[:, 2] - z)); b.put(("rock_mossy", "rock3", "rock1", "rock_mossy", "rock2")[i % 5], (x, -q * 0.12, z), i * 1.9, big=np.array((1.15, 1.0, 1.0)) * q * 4.6, tint=tuple(np.array((1.0, 0.97, 0.98)) * rng.uniform(0.85, 1.1))) if near > 4.6 else None
    for x, z, t in ((-23.4, 34.2, 0.5), (42.6, -24.2, 1.2)):          # a cable reel
        b.put("cable_reel", (x, 0.612, z), t)
        b.solid((x - 0.5, 0, z - 0.5), (x + 0.5, 1.2, z + 0.5))
    # props under the wires that stay up: guys with yellow sleeves
    pl = thing[tall].at
    for i, (a, l) in enumerate(((2, 5.0), (5, 5.5), (8, 5.0), (11, 5.2))):
        o = pl[a][:3, 3]; d = pl[a][:3, 0] * (1 if i % 2 else -1); g = o + d * l; b.tube([g + [0, 0.05, 0], o + [0, 11.0, 0]], 0.010, (0.46, 0.46, 0.50), METAL, 5); b.tube([g + (o + [0, 11.0, 0] - g) * f for f in (0.035, 0.20)], 0.035, YELLOW, PLAIN, 9); b.put("guy_foot", g, 0.5); b.tube([g + [0, 0.08, 0], g + (o + [0, 11.0, 0] - g) * 0.022], 0.018, RUST, METAL, 6)
    stand = [tuple(p + n * x + [0, 1.6, 0]) for p, n in zip(C[::4], N[::4]) for x in (-6, -2, 2, 6)] + [(c[0] + 2.4 * math.cos(a), 1.6, c[2] + 2.4 * math.sin(a)) for c in CRANKS for a in np.linspace(0, 6.28, 9)] + [(x, 1.6, z) for x in np.arange(-60, 61, 12) for z in np.arange(-44, 68, 12)] + [(DRAIN[0] + x, 1.6, DRAIN[2] + z) for x in (-3, 0, 3) for z in (1.5, 4)] + [(-60 + x, 1.9, 61.5 + z) for x in (-3.5, 0, 3) for z in (-3, 0, 2.6)]
    return dict(size=2048, dens=30, glow=1.0, up=1.0, near=3.0, stand=stand, samples=40, sky=lambda L: (sun(L, SUN, 0.55, (1.0, 0.84, 0.70), wide=0.10), sky(L, (0.80, 0.78, 0.92), 0.80)), above_y=0.10, gaps=(HIGH, GAPS, SUN, (1.7, 1.36, 1.05)), eyes=[((-22.0, 3.0, 41.0), None, None)], look=((-24.5, 1.7, 43.5), (-19.5, 1.2, 38.0)), above=((-78.0, -78.0, 78.0, 78.0), 1536, 1536, [], (0.44, 0.51, 0.29)))
