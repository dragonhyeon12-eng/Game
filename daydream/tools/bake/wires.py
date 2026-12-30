"""10, The High Wires: poles as tall as buildings, in the fog."""
from how import *

WOOD, IRON, YELLOW, RUST = (0.50, 0.44, 0.44), (0.36, 0.36, 0.42), (0.96, 0.76, 0.28), (0.50, 0.36, 0.30)
HALT, RAIL, CROSS, DRAIN = (-60.0, 0, 61.5), -52.0, 30.0, (34.0, 0, -68.0); CRANKS, FACES = [(-20, 0, 38), (18, 0, 8), (40, 0, -28)], [0.5, -0.9, -1.4]
SUN = (-0.35, 0.80, -0.48); HIGH = 30.0          # the sun, and how high up the gaps in the cloud are (as in scripts/places/highwires.gd)
LANDS = [(-51.0, 57.5, 3.2, 2.2), (-31.0, 50.5, 2.6, 3.2), (-20.6, 37.0, 2.4, 2.0), (-9.0, 33.0, 1.5, 2.6), (3.0, 15.0, 2.6, 1.6), (17.6, 9.0, 2.6, 2.4), (5.0, -7.0, 1.5, 2.6), (13.0, -22.0, 2.2, 1.6), (38.6, -26.6, 2.8, 2.6), (30.0, -45.5, 2.4, 1.5), (33.4, -65.4, 2.6, 2.4), (-42.0, 40.0, 2.2, 1.4)]          # where the sun gets through the cloud: the middle of each patch on the ground, half its size
GAPS = [(x + SUN[0] / SUN[1] * HIGH, z + SUN[2] / SUN[1] * HIGH, w, d) for x, z, w, d in LANDS]


def insulator(b, p, big=1.0, fine=True):
    with at(b, p, 0.0, big=big):
        b.lathe((0, 0, 0), (0, 1, 0), [(0, 0.014), (0.07, 0.014)], IRON, METAL, 6, caps=False)
        b.lathe((0, 0.05, 0), (0, 1, 0), [(0.012, 0.030), (0.0, 0.066), (0.022, 0.070), (0.050, 0.040), (0.055, 0.062), (0.074, 0.062), (0.095, 0.036), (0.105, 0.030), (0.118, 0.045), (0.150, 0.040), (0.162, 0.015)] if fine else [(0, 0.066), (0.05, 0.045), (0.09, 0.055), (0.16, 0.02)], (0.84, 0.88, 0.90), PLAIN, 12 if fine else 7, caps=False)


def pole(b):
    """The tall one. Everything that's at the foot of it is there to be looked at; the rest's a long way up."""
    r = np.random.default_rng(4); n = 13; ys = np.array([-0.3, 0.0, 0.4, 1.6, 4, 8, 12, 17, 23, 29, 35, 41, 46.0]); P = np.stack([0.02 * np.sin(ys * 0.35) * (ys > 2), ys, 0.03 * np.sin(ys * 0.22 + 1) * (ys > 2)], -1); R = np.interp(ys, [0, 0.4, 1.6, 46], [0.345, 0.312, 0.298, 0.16]); b.tube(P, R, WOOD, BOARD, 14)
    b.lathe((0, 46.0, 0), (0, 1, 0), [(0, 0.19), (0.04, 0.19), (0.10, 0.02)], (0.44, 0.46, 0.48), METAL, 12); b.lathe((0, -0.02, 0), (0, 1, 0), [(0.0, 0.86), (0.045, 0.62), (0.085, 0.42), (0.10, 0.31)], (0.40, 0.34, 0.27), EARTH, 16, caps=False)
    for y in (1.18, 2.30, 5.2): b.lathe((0, y, 0), (0, 1, 0), [(0, np.interp(y, [0, 46], [0.312, 0.16]) + 0.004), (0, np.interp(y, [0, 46], [0.312, 0.16]) + 0.010), (0.05, np.interp(y, [0, 46], [0.312, 0.16]) + 0.010), (0.05, np.interp(y, [0, 46], [0.312, 0.16]) + 0.004)], (0.55, 0.55, 0.56), METAL, 18, caps=False)
    # a number, a warning, the earth wire
    b.box((0, 1.92, 0.318), (0.34, 0.44, 0.010), YELLOW, METAL, r=0.008); [b.lathe((sx * 0.145, 1.92 + sy * 0.195, 0.324), (0, 0, 1), [(0, 0.012), (0.004, 0.010)], (0.5, 0.5, 0.5), METAL, 7) for sx in (-1, 1) for sy in (-1, 1)]
    with at(b, (0, 1.92, 0.3235)): bolt(b, 0.30)
    b.box((0, 1.52, 0.318), (0.22, 0.13, 0.006), (0.92, 0.92, 0.90), METAL, r=0.004)
    with at(b, (0, 1.52, 0.3215)): from complex_ import digits; digits(b, "037", 0.085, (0.20, 0.20, 0.24))
    b.tube([(-0.32, -0.1, 0.02), (-0.312, 1.5, 0.03), (-0.30, 5.0, 0.0), (-0.27, 11.8, 0.0)], 0.009, (0.44, 0.52, 0.46), METAL, 5); [b.box((-0.312 + y * 0.003, y, 0.03 if y < 3 else 0.01), (0.02, 0.02, 0.05), (0.6, 0.6, 0.6), METAL, r=0.0) for y in np.arange(0.5, 11.5, 0.9)]
    for i in range(40):                    # something to climb by
        s = 1 if i % 2 else -1; y = 2.6 + i * 0.75; q = np.interp(y, [1.6, 46], [0.298, 0.16]); b.tube([(s * (q - 0.02), y, 0), (s * (q + 0.15), y, 0), (s * (q + 0.16), y + 0.045, 0)], 0.011, IRON, METAL, 5, 0.0, caps=False)
    for a, y0 in enumerate((12.0, 25.0, 38.0)):
        for o in (0.0, -1.0):
            y = y0 + o; q = np.interp(y, [1.6, 46], [0.298, 0.16]); t = r.normal(0, 0.008)
            for s in (-1, 1): b.box((0, y, s * (q + 0.02)), (3.4, 0.14, 0.09), tuple(np.array(WOOD) * r.uniform(0.80, 0.95)), BOARD, tilt=(0, 0, t), r=0.008)
            for s in (-1, 1): b.tube([(s * 0.95, y - 0.05, q + 0.075), (0, y - 0.62, q + 0.02)], 0.016, IRON, METAL, 5); b.tube([(s * 1.35, y, -q - 0.07), (s * 1.35, y, q + 0.07)], 0.012, IRON, METAL, 5)
            for x in (-1.5, -0.8, 0.8, 1.5): insulator(b, (x, y + 0.07, 0), 1.0, a == 0); b.box((x, y + 0.068, 0), (0.09, 0.012, 2 * q + 0.10), IRON, METAL, r=0.0)
        if a == 0: b.lathe((0.0, y0 - 2.6, 0.62), (0, 1, 0), [(0, 0.10), (0.03, 0.24), (0.08, 0.26), (0.92, 0.26), (0.96, 0.27), (0.98, 0.20), (1.02, 0.05)], (0.60, 0.62, 0.62), METAL, 20); [b.box((math.sin(k * 0.45) * 0.285, y0 - 2.12, 0.62 + math.cos(k * 0.45) * 0.285), (0.012, 0.72, 0.09), (0.56, 0.58, 0.58), METAL, k * 0.45, r=0.0) for k in range(-4, 5)]; [b.box((0, y0 - y, 0.33), (0.12, 0.08, 0.30), IRON, METAL) for y in (2.35, 1.85)]; [insulator(b, (s * 0.14, y0 - 1.60, 0.62), 0.9) for s in (-1, 1)]; [b.tube([(s * 0.14, y0 - 1.42, 0.62), (s * 0.35, y0 - 1.0, 0.50), (s * 0.80, y0 - 0.78, 0.05)], 0.011, (0.16, 0.16, 0.18), CLOTH, 5, 0.12) for s in (-1, 1)]


def bolt(b, h):
    """Danger: a zigzag in a triangle."""
    for i in range(3): a = math.pi / 2 + i * 2 * math.pi / 3; c = a + 2 * math.pi / 3; p, q = np.array([math.cos(a), math.sin(a) - 0.15]) * h * 0.52, np.array([math.cos(c), math.sin(c) - 0.15]) * h * 0.52; m, d = (p + q) / 2, q - p; b.box((m[0], m[1], 0.002), (np.linalg.norm(d) + 0.018, 0.022, 0.003), (0.14, 0.14, 0.17), PLAIN, faces="Z", tilt=(0, 0, math.atan2(d[1], d[0])), r=0.0)
    for x, y, w, l, t in ((0.012, 0.045, 0.022, 0.10, -0.35), (0.0, -0.005, 0.055, 0.020, 0.25), (-0.008, -0.055, 0.020, 0.10, -0.35)): b.box((x * h * 3.3, y * h * 3.0, 0.0025), (w * h * 3.3, l * h * 3.0, 0.003), (0.14, 0.14, 0.17), PLAIN, faces="Z", tilt=(0, 0, t), r=0.0)


def winch(b, c, f, rng):
    """At the foot of a pole that's lost its wire: a drum in a yellow frame, with gears."""
    with at(b, c, f):
        b.box((0, 0.045, 0.75), (1.20, 0.15, 1.0), (0.74, 0.72, 0.70), CONCRETE, r=0.03)
        for x in (-0.34, 0.34):
            b.box((x, 0.17, 0.75), (0.14, 0.03, 0.62), YELLOW, METAL, r=0.006); [b.lathe((x + 0.045 * s, 0.185, 0.75 + z), (0, 1, 0), [(0, 0.020), (0.022, 0.020), (0.022, 0.010), (0.045, 0.010)], (0.56, 0.54, 0.52), METAL, 6) for s in (-1, 1) for z in (-0.25, 0.25)]
            for s in (-1, 1): b.box((x, 0.52, 0.75 + s * 0.16), (0.05, 0.76, 0.07), YELLOW, METAL, tilt=(s * 0.30, 0, 0), r=0.008)
            b.lathe((x - 0.03, 0.86, 0.75), (1, 0, 0), [(0, 0.10), (0.012, 0.115), (0.048, 0.115), (0.06, 0.10)], YELLOW, METAL, 18); b.box((x, 0.36, 0.75), (0.035, 0.06, 0.36), YELLOW, METAL)
        b.lathe((-0.31, 0.86, 0.75), (1, 0, 0), [(0, 0.21), (0.018, 0.21), (0.018, 0.115), (0.50, 0.115), (0.50, 0.21), (0.518, 0.21)], (0.44, 0.44, 0.48), METAL, 26)
        for k in range(17): b.lathe((-0.285 + k * 0.0285, 0.86, 0.75), (1, 0, 0), [(0, 0.128 + 0.004 * (k % 3 == 1)), (0.0135, 0.142 + 0.004 * (k % 3 == 1)), (0.027, 0.128 + 0.004 * (k % 3 == 1))], (0.24, 0.23, 0.27), METAL, 20, caps=False)
        b.lathe((0.225, 0.86, 0.75), (1, 0, 0), [(0, 0.225), (0.035, 0.225), (0.035, 0.18), (0.012, 0.17), (0.012, 0.06), (0.05, 0.05)], (0.40, 0.40, 0.44), METAL, 32); [b.box((0.243, 0.86 + math.sin(a) * 0.236, 0.75 + math.cos(a) * 0.236), (0.034, 0.030, 0.022), (0.40, 0.40, 0.44), METAL, tilt=(-a, 0, 0), faces="xXyYzZ", r=0.0) for a in np.linspace(0, 2 * math.pi, 36, endpoint=False)]
        b.tube([(0.30, 0.60, 0.98), (0.26, 0.66, 0.97), (0.245, 0.74, 0.96)], 0.014, RUST, METAL, 6); b.box((0, 1.12, 0.70), (0.62, 0.24, 0.012), YELLOW, METAL, tilt=(-0.22, 0, 0), r=0.006); [b.box((-0.24 + k * 0.10, 1.12, 0.708), (0.035, 0.225, 0.003), (0.16, 0.16, 0.19), PLAIN, tilt=(-0.22, 0, -0.5), faces="Z", r=0.0) for k in range(6)]
        # the housing for its lamp, and a pipe to it
        b.lathe((0, 1.62, 0.31), (0, 0, 1), [(0, 0.12), (0.05, 0.13), (0.07, 0.11), (0.07, 0.095)], (0.30, 0.31, 0.35), METAL, 20, caps=False); b.tube([(0.16, 0.12, 0.42), (0.16, 1.35, 0.35), (0.10, 1.52, 0.33)], 0.014, (0.42, 0.44, 0.48), METAL, 7, 0.06); b.box((0, 1.77, 0.40), (0.26, 0.012, 0.16), (0.30, 0.31, 0.35), METAL, tilt=(0.15, 0, 0))
        for i in range(12): a = rng.uniform(0, 6.28); blades(b, (math.cos(a) * rng.uniform(0.62, 0.95), 0.0, 0.75 + math.sin(a) * rng.uniform(0.55, 0.85)), int(rng.integers(1e6)), rng.uniform(0.25, 0.55), 3, 0.45)
        b.box((-0.75, 0.06, 0.4), (0.34, 0.12, 0.20), (0.36, 0.40, 0.46), METAL, 0.4); b.box((-0.75, 0.13, 0.4), (0.35, 0.03, 0.21), (0.42, 0.46, 0.52), METAL, 0.4); b.tube([(-0.85, 0.14, 0.44), (-0.82, 0.20, 0.43), (-0.68, 0.20, 0.37), (-0.65, 0.14, 0.36)], 0.008, STEEL, METAL, 6, 0.02)          # somebody's tools


def signal(b, p):
    """The lamps by the line: hoods, a ladder, a box with a button in it."""
    with at(b, p):
        b.lathe((0, 0, 0), (0, 1, 0), [(0, 0.20), (0.05, 0.20), (0.06, 0.12), (0.22, 0.10), (0.24, 0.07)], (0.42, 0.44, 0.48), METAL, 16, caps=False); b.lathe((0, 3.6, 0), (0, 1, 0), [(0, 0.08), (0.03, 0.08), (0.10, 0.015)], (0.42, 0.44, 0.48), METAL, 12)
        for y in (3.42, 3.0, 2.58): 
            a = np.linspace(-0.35, math.pi + 0.35, 13); g = grid([[(math.cos(t) * 0.165, y + math.sin(t) * 0.165, z) for t in a] for z in (0.14, 0.38)], None, np.zeros((2, 13, 2)) + np.stack(np.meshgrid(np.linspace(0, 0.6, 13), [0, 0.24]), -1), 0.6, 0.24, (0.17, 0.17, 0.21), METAL); b.add(g); b.add(Patch(g.P, -g.N, g.U, g.S, g.F[:, ::-1].copy(), g.w, g.h, (0.14, 0.14, 0.17), METAL)); b.lathe((0, y, 0.14), (0, 0, 1), [(0, 0.165), (0.012, 0.165), (0.012, 0.13)], (0.17, 0.17, 0.21), METAL, 20, caps=False)
        for s in (-1, 1): b.tube([(s * 0.16, 0.0, -0.32), (s * 0.16, 3.2, -0.12)], 0.013, (0.50, 0.51, 0.54), METAL, 6)
        for i in range(10): f = (i + 1) / 11; b.tube([(-0.16, 3.2 * f, -0.32 + 0.20 * f), (0.16, 3.2 * f, -0.32 + 0.20 * f)], 0.010, (0.50, 0.51, 0.54), METAL, 5)
        b.box((0, 1.43, 0.14), (0.40, 0.03, 0.24), tuple(q * 0.9 for q in YELLOW), METAL, tilt=(0.12, 0, 0)); b.box((0, 1.33, 0.204), (0.24, 0.07, 0.004), (0.94, 0.94, 0.90), METAL, faces="Z"); [b.box((-0.07 + 0.07 * i, 1.33, 0.2065), (0.045, 0.014, 0.002), (0.3, 0.3, 0.34), PLAIN, faces="Z", r=0.0) for i in range(3)]; b.lathe((0, 1.20, 0.20), (0, 0, 1), [(0, 0.105), (0.018, 0.10), (0.018, 0.085)], (0.32, 0.33, 0.36), METAL, 22, caps=False); b.tube([(0.10, 0.96, 0.10), (0.10, 0.4, 0.08), (0.10, -0.05, 0.12)], 0.016, (0.40, 0.42, 0.45), METAL, 7, 0.05)
        for s in (-1, 1): b.box((0, 2.0, 0.117), (1.24, 0.03, 0.006), (0.86, 0.36, 0.32), PLAIN, tilt=(0, 0, s * 0.62), faces="Z", r=0.0) if False else None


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
            if any(np.hypot(w[0] - c[0], w[2] - c[2]) < 0.05 for c in CRANKS): return True          # (the winches: they're turned, so their boxes stand at the pole)
        if q[0] == "post" and any(np.hypot(q[1][3] - c[0], q[1][11] - c[2]) < 0.05 for c in CRANKS): return True
        if q[0] == "quad" and q[7] == ROAD:
            if max(abs(q[2][0] - q[4][0]), abs(q[2][2] - q[4][2])) > 100: return True
            road.append(np.array(q[2:6])); return True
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
                with at(b, p, t, (rng.normal(0, 0.07), rng.normal(0, 0.09))): b.box((0, 0.42, 0), (0.12, 0.96, 0.05), (0.92, 0.91, 0.92), PLAIN, r=0.018); b.box((0, 0.74, 0), (0.123, 0.16, 0.053), (0.20, 0.20, 0.24), PLAIN); [b.box((0, 0.74, z * 0.028), (0.05, 0.10, 0.004), (0.96, 0.52, 0.30), METAL, faces="Z" if z > 0 else "z") for z in (-1, 1)]
    for i in range(300):                   # loose stones along it, tufts at its edges
        j = rng.integers(0, m); sd = rng.choice([-1, 1]); x = sd * (rng.uniform(2.6, 3.9)); p = C[j] + N[j] * x; h = rng.uniform(0.015, 0.05)
        if i % 3: b.lump(p + [0, 0.01, 0], (h * rng.uniform(1, 1.6), h, h * rng.uniform(1, 1.5)), tuple(np.array((0.60, 0.57, 0.57)) * rng.uniform(0.75, 1.15)), CONCRETE, 0.15, i, (4, 6))
        else: blades(b, C[j] + N[j] * sd * rng.uniform(3.2, 3.9), 900 + i, rng.uniform(0.28, 0.62), 3, rng.uniform(0.3, 0.6))
    for i in range(3): winch(b, CRANKS[i], FACES[i], rng)
    halt(b, HALT, 5)
    # the railway
    zs = RAIL
    for sd in (-0.72, 0.72): rail(b, -140, 140, zs + sd, 0.055)
    bed(b, -140, 140, [(zs - 2.7, -0.01), (zs - 2.1, 0.035), (zs - 1.4, 0.075), (zs - 0.4, 0.070), (zs + 0.4, 0.070), (zs + 1.4, 0.075), (zs + 2.1, 0.035), (zs + 2.7, -0.01)], (0.56, 0.52, 0.52), 0.5, 0.020, 9)
    for i in range(190):
        x = -95 + i * 0.86
        if abs(x - CROSS) > 3.5: b.box((x + rng.normal(0, 0.03), 0.03, zs + rng.normal(0, 0.03)), (0.25, 0.11, 2.45), tuple(np.array((0.50, 0.42, 0.38)) * rng.uniform(0.75, 1.10)), BOARD, rng.normal(0, 0.02), faces="xXYzZ", r=0.012)
    for z0, z1, n in ((-2.62, -0.82, 8), (-0.62, 0.62, 6), (0.82, 2.62, 8)):          # boards across it for the road, with grooves for the wheels
        for k in range(n): f = (k + 0.5) / n; z = z0 + (z1 - z0) * f; y = 0.105 if abs(z) < 1.4 else 0.105 * (1 - (abs(z) - 1.4) / 1.3) + 0.03; b.box((CROSS + rng.normal(0, 0.03), y, zs + z), (7.0 + rng.normal(0, 0.05), 0.09, (z1 - z0) / n - 0.012), tuple(np.array((0.52, 0.45, 0.42)) * rng.uniform(0.78, 1.10)), BOARD, rng.normal(0, 0.004), tilt=(math.copysign(0.085, z) if abs(z) > 1.4 else 0, 0, 0), r=0.012); [b.lathe((CROSS + x, y + 0.045, zs + z), (0, 1, 0), [(0, 0.016), (0.004, 0.012)], RUST, METAL, 6) for x in (-3.2, -1.1, 1.1, 3.2)]
    signal(b, (CROSS + 4.3, 0, RAIL + 6.4))
    for z, t in ((RAIL + 5.4, 0.0), (RAIL - 5.4, math.pi)):          # the boxes the barriers turn on
        with at(b, (CROSS - 3.9, 0, z), t): b.box((0, 0.03, 0), (0.72, 0.14, 0.72), (0.74, 0.72, 0.70), CONCRETE, r=0.02); b.box((0, 0.62, 0.252), (0.40, 0.70, 0.012), (0.88, 0.87, 0.87), METAL); b.box((0.14, 0.66, 0.262), (0.03, 0.10, 0.02), (0.4, 0.4, 0.43), METAL); [b.box((-0.05, 0.40 + k * 0.03, 0.260), (0.20, 0.008, 0.006), (0.3, 0.3, 0.33), PLAIN, faces="Z", r=0.0) for k in range(5)]; b.box((0, 1.115, 0), (0.56, 0.035, 0.56), (0.80, 0.79, 0.80), METAL); b.lathe((0.2 if t == 0 else -0.2, 1.02, 0.25), (0, 0, 1), [(0, 0.09), (0.05, 0.09), (0.06, 0.03)], (0.42, 0.44, 0.48), METAL, 16)
    for x in (-52, -17, 14, 58): cabinet_at(b, (x, 0, RAIL + 3.6), rng); 
    cable(b, [(x, 0.09, RAIL + 2.95 + 0.06 * math.sin(x)) for x in np.arange(-90, 91, 6.0)], 0.022, (0.22, 0.22, 0.25), 0.02)
    # the drain: rust under its ring, what's left of a grating, stones, moss and weeds
    z = DRAIN[2] - 1.0
    with at(b, (DRAIN[0], 0, z + 0.2)):
        for i in range(5):
            if i == 2: continue
            x = -0.5 + i * 0.25; b.tube([(x, 0.64 + math.sqrt(max(0, 0.36 - x * x)), 0.17), (x + 0.01 * i, 0.98 if i != 3 else 0.80, 0.18), (x + 0.03 * (i - 2), 0.86 if i != 3 else 0.66, 0.24)], 0.014, RUST, METAL, 6)
        for i in range(26): x = rng.uniform(-1.8, 1.8); q = rng.uniform(0.02, 0.09); b.lump((x, 0.0, rng.uniform(0.25, 1.3)), (q * 1.4, q, q * 1.2), tuple(np.array((0.58, 0.55, 0.54)) * rng.uniform(0.75, 1.15)), CONCRETE, 0.2, i, (5, 8))
        ivy(b, (0.9, 2.55, 0.04), (1, 0, 0), (0, -1, 0), (0, 0, 1), 2.0, 1.7, 41, 60, 0.30, hue=0.4); hang(b, (-1.7, 2.62, 0.20), 1.2, 44, 1.1, 7); [fern(b, (x, 0.0, 0.18), 70 + i, rng.uniform(0.4, 0.7), 7, 0.45) for i, x in enumerate((-2.6, -1.5, 1.45, 2.3, 2.8))]
        for i in range(10): blades(b, (rng.choice([-1, 1]) * rng.uniform(0.9, 3), 0, rng.uniform(0.3, 1.6)), 1500 + i, rng.uniform(0.35, 0.7), 4, 0.5)
        b.box((0, 2.2, 0.006), (1.1, 0.30, 0.012), (0.90, 0.89, 0.88), METAL, r=0.006)
    # here and there: a fallen trunk, big stones, the stump of a pole, a reel nobody took away
    for x, z, t, l in ((-33, 41.5, 0.7, 3.4), (9.5, 24, -0.5, 2.8), (23, -13, 1.9, 3.8)): d = np.array([math.cos(t), 0, math.sin(t)]); b.tube([np.array([x, 0.17, z]) + d * q + [0, 0.02 * math.sin(q * 3), 0.05 * math.sin(q * 2)] for q in np.linspace(0, l, 7)], np.linspace(0.20, 0.13, 7), (0.42, 0.36, 0.32), BARK, 11); b.tube([np.array([x, 0.25, z]) + d * l * 0.6, np.array([x, 0.65, z]) + d * l * 0.72 + [0.1, 0, 0.12]], [0.05, 0.02], (0.42, 0.36, 0.32), BARK, 6); b.solid((min(x, x + d[0] * l) - 0.1, 0, min(z, z + d[2] * l) - 0.1), (max(x, x + d[0] * l) + 0.1, 0.35, max(z, z + d[2] * l) + 0.1)) if False else None; [blades(b, np.array([x, 0, z]) + d * rng.uniform(0, l) + [rng.normal(0, 0.25), 0, rng.normal(0, 0.25)], 1700 + int(x * 10) + k, 0.45, 3) for k in range(6)]
    for i in range(22): x, z = rng.uniform(-60, 60), rng.uniform(-40, 66); q = rng.uniform(0.12, 0.42); near = np.min(np.hypot(C[:, 0] - x, C[:, 2] - z)); b.lump((x, q * 0.15, z), (q * 1.3, q, q), tuple(np.array((0.58, 0.56, 0.57)) * rng.uniform(0.8, 1.1)), CONCRETE, 0.22, 50 + i, (9, 14)) if near > 4.6 else None
    for x, z, t in ((-23.4, 34.2, 0.5), (42.6, -24.2, 1.2)):          # a cable reel
        with at(b, (x, 0.62, z), t):
            for s in (-1, 1):
                for k in range(6): h = 0.205; y = (k - 2.5) * h; w = 2 * math.sqrt(max(0.05, 0.62 ** 2 - (abs(y) - 0.04) ** 2)); b.box((0, y, s * 0.40), (w, h - 0.008, 0.05), tuple(np.array((0.62, 0.52, 0.42)) * rng.uniform(0.8, 1.1)), BOARD)
                b.box((0, 0, s * 0.43), (0.12, 1.0, 0.02), (0.56, 0.46, 0.38), BOARD, tilt=(0, 0, 0.4)); b.lathe((0, 0, s * 0.425), (0, 0, s), [(0, 0.09), (0.02, 0.09), (0.02, 0.05)], RUST, METAL, 14, caps=False)
            for k in range(12): b.lathe((0, 0, -0.37 + k * 0.062), (0, 0, 1), [(0, 0.36 + 0.012 * (k % 2)), (0.031, 0.392 + 0.012 * (k % 2)), (0.062, 0.36 + 0.012 * (k % 2))], (0.22, 0.22, 0.26), CLOTH, 22, caps=False)
        b.solid((x - 0.5, 0, z - 0.5), (x + 0.5, 1.2, z + 0.5))
    # props under the wires that stay up: guys with yellow sleeves
    pl = thing[tall].at
    for i, (a, l) in enumerate(((2, 5.0), (5, 5.5), (8, 5.0), (11, 5.2))):
        o = pl[a][:3, 3]; d = pl[a][:3, 0] * (1 if i % 2 else -1); g = o + d * l; b.tube([g + [0, 0.05, 0], o + [0, 11.0, 0]], 0.010, (0.46, 0.46, 0.50), METAL, 5); b.tube([g + (o + [0, 11.0, 0] - g) * f for f in (0.035, 0.20)], 0.035, YELLOW, PLAIN, 9); b.box(g + [0, 0.02, 0], (0.34, 0.16, 0.34), (0.72, 0.70, 0.69), CONCRETE, 0.5, r=0.02); b.tube([g + [0, 0.08, 0], g + (o + [0, 11.0, 0] - g) * 0.022], 0.018, RUST, METAL, 6)
    stand = [tuple(p + n * x + [0, 1.6, 0]) for p, n in zip(C[::4], N[::4]) for x in (-6, -2, 2, 6)] + [(c[0] + 2.4 * math.cos(a), 1.6, c[2] + 2.4 * math.sin(a)) for c in CRANKS for a in np.linspace(0, 6.28, 9)] + [(x, 1.6, z) for x in np.arange(-60, 61, 12) for z in np.arange(-44, 68, 12)] + [(DRAIN[0] + x, 1.6, DRAIN[2] + z) for x in (-3, 0, 3) for z in (1.5, 4)] + [(-60 + x, 1.9, 61.5 + z) for x in (-3.5, 0, 3) for z in (-3, 0, 2.6)]
    return dict(size=2048, dens=30, glow=1.0, up=1.0, near=3.0, stand=stand, samples=40, sky=lambda L: (sun(L, SUN, 0.55, (1.0, 0.84, 0.70), wide=0.10), sky(L, (0.80, 0.78, 0.92), 0.80)), above_y=0.10, gaps=(HIGH, GAPS, SUN, (1.7, 1.36, 1.05)), eyes=[((-22.0, 3.0, 41.0), None, None)], look=((-24.5, 1.7, 43.5), (-19.5, 1.2, 38.0)), above=((-78.0, -78.0, 78.0, 78.0), 1536, 1536, [], (0.44, 0.51, 0.29)))


def cabinet_at(b, p, rng):
    with at(b, p, rng.normal(0, 0.05), (0, rng.normal(0, 0.02))): b.box((0, 0.05, 0), (1.05, 0.12, 0.62), (0.72, 0.70, 0.69), CONCRETE, r=0.02); b.box((0, 0.68, 0), (0.92, 1.12, 0.48), (0.62, 0.66, 0.66), METAL, r=0.01); [b.box((s * 0.225, 0.67, -0.246), (0.43, 1.02, 0.012), (0.65, 0.69, 0.69), METAL) for s in (-1, 1)]; b.box((0, 1.27, 0), (1.0, 0.05, 0.58), (0.56, 0.60, 0.60), METAL); b.box((0.05, 0.72, -0.256), (0.025, 0.12, 0.02), (0.3, 0.3, 0.33), METAL); [b.box((s * 0.225, 1.02 + 0.03 * k, -0.254), (0.22, 0.008, 0.006), (0.3, 0.33, 0.33), PLAIN, faces="z", r=0.0) for s in (-1, 1) for k in range(4)]
    b.solid((p[0] - 0.5, 0, p[2] - 0.3), (p[0] + 0.5, 1.3, p[2] + 0.3))
