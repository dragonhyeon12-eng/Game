"""What's in the street where nobody lives, at night: telephones, the lamps, a swing, bits of the road."""
from model import *


def bakelite(c=(0.030, 0.029, 0.031)): return plastic(c, 0.20, grime=0.5, dust=0.45, grainy=0.2, scuff=0.7)


@model("nobody", 900, 0.006, "y")
def old_phone():
    """The kind with a dial, on whatever's at y = 0; it faces +z. 0.235 wide, 0.20 deep. What you pick up isn't on it (receiver: its middle goes at (0, 0.142, -0.030))."""
    K = bakelite(); M = metal("steel", rough=0.24, grime=0.6, rust=0.2); W = paint((0.88, 0.86, 0.78), wear=0.4, dirt=0.6)
    # its body: wide at the foot, drawn in to the cradle
    P = []
    for y, w, d, z, q in ((0.004, 0.232, 0.196, 0.0, 0.034), (0.012, 0.236, 0.200, 0.0, 0.036), (0.022, 0.230, 0.194, 0.0, 0.036), (0.050, 0.196, 0.162, -0.008, 0.032), (0.078, 0.158, 0.120, -0.020, 0.028), (0.096, 0.128, 0.086, -0.029, 0.024), (0.104, 0.116, 0.074, -0.030, 0.022), (0.108, 0.106, 0.064, -0.030, 0.020)): P.append([(x, y, -v) for x, v in rrect(0, -z, w, d, q, 7)])
    rings(P, K, smooth=60)
    for s in (-1, 1):                      # the cradle: two horns to a side, and the pins it presses
        for e in (-1, 1): tube(spline([(s * 0.036, 0.100, -0.030 + e * 0.012), (s * 0.046, 0.116, -0.030 + e * 0.020), (s * 0.052, 0.128, -0.030 + e * 0.027), (s * 0.053, 0.140, -0.030 + e * 0.029)], 10), [0.0095, 0.0078, 0.0062, 0.0048], K, low=8)
        rod((s * 0.046, 0.106, -0.030), (s * 0.046, 0.121, -0.030), 0.0042, M, low=8)
    d = unit((0, 0.62, 0.78)); c = np.array([0, 0.058, 0.058]); x = np.array([1.0, 0, 0]); y = np.cross(d, x)          # the dial: a ring of holes over a white plate
    lathe([(-0.022, 0.050), (0.004, 0.050), (0.006, 0.047), (0.004, 0.045), (0.002, 0.0)], K, c, d, low=22); lathe([(0.0022, 0.045), (0.0026, 0.0)], W, c, d, low=22)
    if now.hi:
        f = [(math.cos(a) * 0.0425, math.sin(a) * 0.0425) for a in np.linspace(0, TAU, 73)[:-1]]; hs = [[(math.cos(b) * 0.0325 + math.cos(a) * 0.0060, math.sin(b) * 0.0325 + math.sin(a) * 0.0060) for a in np.linspace(0, TAU, 25)[:-1]] for b in [0.95 + i * 0.50 for i in range(10)]]
        was = now.here; m = np.eye(4); m[:3, 0], m[:3, 1], m[:3, 2], m[:3, 3] = x, y, d, c + d * 0.006; now.here = was @ m; plate(f, (0.0, 0.0022), M, hs, 0.0005)
        ink = paint((0.05, 0.05, 0.05), wear=0, dirt=0)
        for i in range(10): b = 0.95 + i * 0.50; words(str((i + 1) % 10), 0.0052, ink, (math.cos(b) * 0.0325, math.sin(b) * 0.0325, -0.0036), 0.0003)
        now.here = was
    else: lathe([(0.0062, 0.0425), (0.0084, 0.0420), (0.0084, 0.0)], M, c, d, low=20)
    lathe([(0.0080, 0.0165), (0.0100, 0.0155), (0.0104, 0.0)], paper((0.90, 0.88, 0.80)), c, d, low=14); tube([c + x * 0.043 - y * 0.016 + d * 0.004, c + x * 0.036 - y * 0.013 + d * 0.012, c + x * 0.029 - y * 0.010 + d * 0.011], 0.0016, M, 0.004, low=5)
    for sx in (-1, 1):
        for sz in (-1, 1): lathe([(0.0, 0.009), (0.005, 0.0085), (0.005, 0)], rubber(), (sx * 0.085, 0.0, sz * 0.068), low=8)
    tube(spline([(0.05, 0.016, -0.096), (0.07, 0.006, -0.125), (0.12, 0.005, -0.150), (0.17, 0.005, -0.140)], 14), 0.0032, cloth((0.10, 0.09, 0.09), 0.8), low=5)


@model("nobody", 700, 0.006, "")
def receiver():
    """What you'd hold to your ear: 0.215 long, along x, its two ends down. Its middle's the origin."""
    K = bakelite(); P = spline([(-0.088, -0.014, 0), (-0.074, 0.006, 0), (-0.040, 0.016, 0), (0, 0.018, 0), (0.040, 0.016, 0), (0.074, 0.006, 0), (0.088, -0.014, 0)], 26); tube(P, [0.0165, 0.0135, 0.0110, 0.0105, 0.0110, 0.0135, 0.0165], K, low=10, flat=0.86)
    for s in (-1, 1):
        d = unit((-s * 0.22, -1, 0)); c = np.array([s * 0.086, -0.008, 0]); lathe([(-0.012, 0.0), (-0.010, 0.014), (0.0, 0.0215), (0.012, 0.0250), (0.022, 0.0262), (0.027, 0.0255), (0.029, 0.0225), (0.025, 0.017), (0.0245, 0.0)], K, c, d, low=14)
        if now.hi:
            x = unit(np.cross(d, [0, 0, 1])); y = np.cross(d, x)
            for k in range(13): a, q = (0, 0) if k == 0 else (k * TAU / 6, 0.0055) if k < 7 else (k * TAU / 6 + 0.5, 0.0105); hole(c + d * 0.0250 + (x * math.cos(a) + y * math.sin(a)) * q, d, 0.0013)
    tube(spline([(-0.098, -0.020, 0), (-0.112, -0.030, 0.002), (-0.116, -0.046, 0.004)], 8), 0.0040, rubber((0.05, 0.05, 0.05)), low=6)


def galvanised(): return galv(rust=0.45, grime=0.8)


@model("nobody", 230, 0.02, "y")
def street_post():
    """A street lamp: 5.9 high, its arm out along +z to a lamp that hangs level at (0, 5.52, 1.55). The glass is put in where it's lit."""
    G = galvanised(); D = paint((0.30, 0.33, 0.32), wear=0.6, rust=0.5, dirt=0.8); lathe([(0, 0.0), (0, 0.115), (0.02, 0.118), (0.06, 0.104), (1.25, 0.098), (1.30, 0.090), (1.34, 0.066), (3.4, 0.058), (5.15, 0.050)], D, low=14)
    tube(spline([(0, 5.12, 0), (0, 5.55, 0.03), (0, 5.82, 0.34), (0, 5.86, 0.85), (0, 5.80, 1.28)], 26), [0.050, 0.046, 0.040, 0.036, 0.034], D, low=9); lathe([(0, 0.055), (0.05, 0.060), (0.09, 0.055)], G, (0, 5.09, 0), low=12)
    P = [[(x, y, z) for x, y in rrect(0, 5.66 + up, w, h, min(w, h) * 0.42, 6)][::-1] for z, w, h, up in ((1.18, 0.09, 0.09, 0.13), (1.26, 0.18, 0.13, 0.07), (1.36, 0.27, 0.17, 0.03), (1.62, 0.30, 0.18, 0.01), (1.86, 0.25, 0.15, 0.0), (1.94, 0.12, 0.08, 0.0))]; rings(P, G, smooth=55)
    box((0, 5.565, 1.56), (0.235, 0.014, 0.46), D, 0.004); box((0, 0.72, 0.098), (0.13, 0.42, 0.014), D, 0.004); screw((0.045, 0.72, 0.106), (0, 0, 1), 0.007, G)
    for k in range(4): a = k * TAU / 4 + 0.78; bolt((math.cos(a) * 0.150, 0.012, math.sin(a) * 0.150), (0, 1, 0), 0.014, G)
    box((0, 0.006, 0), (0.38, 0.012, 0.38), G, 0.003)


@model("nobody", 260, 0.015, "y")
def swing_frame():
    """For two swings: 2.9 along x, 2.25 high. Its bar's at y = 2.22; the swings hang from x = -0.62 and 0.62."""
    R_ = paint((0.52, 0.20, 0.17), wear=0.8, rust=0.8, dirt=0.7, peel=0.8, chips=0.9); G = galvanised(); rod((-1.42, 2.22, 0), (1.42, 2.22, 0), 0.032, R_, low=11)
    for s in (-1, 1):
        for e in (-1, 1): tube([(s * 1.30, 2.22, 0), (s * 1.44, 0.0, e * 0.92)], 0.027, R_, low=9)
        tube([(s * 1.40, 0.62, -0.665), (s * 1.40, 0.62, 0.665)], 0.017, R_, low=7); lathe([(-0.05, 0.042), (0.05, 0.042), (0.05, 0.0)], G, (s * 1.30, 2.22, 0), (1, 0, 0), low=11)
        for x in (0.40, 0.84): lathe([(-0.014, 0.036), (0.014, 0.036)], G, (s * x, 2.22, 0), (1, 0, 0), low=11); tube([(s * x, 2.19, -0.004), (s * x, 2.168, -0.012), (s * x, 2.150, 0.0), (s * x, 2.168, 0.012), (s * x, 2.19, 0.004)], 0.0055, G, low=5)


@model("nobody", 420, 0.010, "")
def swing_seat():
    """One of them: hung from y = 0; its board's at y = -1.72, 0.44 across x; its chains 0.22 to either side."""
    G = galv(rust=0.8, grime=0.8); W = wood((0.46, 0.36, 0.27), grey=0.6, wear=0.9, varnish=0.1, grime=0.8); box((0, -1.72, 0), (0.50, 0.032, 0.185), W, 0.008, cuts=6, puff=None)
    for s in (-1, 1):
        n = 34; l = 1.66 / n
        for k in range(n):
            y = -0.02 - (k + 0.5) * l; t = k * math.pi / 2; c, q = math.cos(t), math.sin(t); P = [(0.0085 * c, 0.021, 0.0085 * q), (0.0085 * c, -0.021, 0.0085 * q), (0, -0.031, 0), (-0.0085 * c, -0.021, -0.0085 * q), (-0.0085 * c, 0.021, -0.0085 * q), (0, 0.031, 0)]
            tube([(s * 0.22 + a, y + b, d) for a, b, d in P], 0.0034, G, closed=True, low=3, n=8)
        rod((s * 0.22, -1.755, 0), (s * 0.22, -1.67, 0), 0.0065, G, low=6); bolt((s * 0.22, -1.738, 0), (0, -1, 0), 0.010, G)


def tar(): return stone((0.135, 0.135, 0.142), 0.94, grime=0.5, second=(0.24, 0.24, 0.25), veins=0.2, spots=1.0, grain=1.0)
def under_(): return stone((0.40, 0.35, 0.29), 0.96, grime=0.6, second=(0.26, 0.22, 0.18), spots=0.9, grain=0.9)


def _slab(seed, w, d, h):
    """A piece of road: flat on top (y = 0), broken all round, with what it was laid on still under it."""
    q = np.random.default_rng(seed); n = 38 if now.hi else 16; a = np.linspace(0, TAU, n + 1)[:-1]; e = 1 + 0.10 * np.sin(a * 3 + seed) + 0.06 * np.sin(a * 7 + seed * 2) + (q.normal(0, 0.030, n) if now.hi else 0); s = np.maximum(np.abs(np.cos(a)) ** 4 + np.abs(np.sin(a)) ** 4, 0.01) ** -0.25; X, Z = np.cos(a) * s * e * w / 2, -np.sin(a) * s * e * d / 2
    R1 = [[(x * k + q.normal(0, j), y + q.normal(0, j * 0.5), z * k + q.normal(0, j)) for x, z in zip(X, Z)] for k, y, j in ((0.90, 0.0, 0.0), (0.985, -0.002, 0.0), (1.0, -0.012, 0.004), (0.985, -h * 0.30, 0.012), (0.96, -h * 0.42, 0.012))]; rings(R1[::-1], tar(), smooth=45)
    R2 = [[(x * k + q.normal(0, j), y + q.normal(0, j * 0.6), z * k + q.normal(0, j)) for x, z in zip(X, Z)] for k, y, j in ((0.955, -h * 0.40, 0.010), (0.98, -h * 0.60, 0.020), (0.90, -h * 0.85, 0.028), (0.70, -h, 0.030))]; rings(R2[::-1], under_(), smooth=45)
    for i in range(16 if now.hi else 5): k = int(q.integers(0, n)); z = q.uniform(0.03, 0.085); lump((X[k] * 0.95, -h * q.uniform(0.45, 0.9), Z[k] * 0.95), (z * 1.3, z, z * 1.1), stone((0.46, 0.44, 0.41), grime=0.6), int(q.integers(0, 999)), 0.2, 4, n=2)


@model("nobody", 210, 0.03, "")
def road_a(): _slab(3, 2.4, 1.8, 0.34)
@model("nobody", 230, 0.03, "")
def road_b(): _slab(8, 1.3, 1.6, 0.30)
@model("nobody", 300, 0.02, "")
def road_c(): _slab(14, 0.75, 0.62, 0.24)


@model("nobody", 300, 0.02, "")
def roots():
    """What hangs out where the ground's been torn: from y = 0 down, off a wall at z = 0; 1.6 across."""
    B = wood((0.30, 0.22, 0.15), grey=0.4, varnish=0.0, wear=0.8, grime=0.9, knots=0.2); q = np.random.default_rng(5)
    for i in range(13 if now.hi else 9):
        x = q.uniform(-0.75, 0.75); l = q.uniform(0.5, 1.5) * (1.1 - abs(x) * 0.6); P = [(x, 0.05, -0.06)]; d = np.array([q.normal(0, 0.10), -1, 0.35])
        for k in range(6): P.append(tuple(np.array(P[-1]) + d * l / 6)); d = d + [q.normal(0, 0.30), 0, -0.10 + q.normal(0, 0.10)]
        w = q.uniform(0.008, 0.026); tube(spline(P, 18), [w, w * 0.8, w * 0.55, w * 0.3, 0.002], B, low=5)
        if i % 2 == 0: k = 2; e = np.array(P[k]); tube(spline([e, e + [q.normal(0, 0.10), -0.16, 0.05], e + [q.normal(0, 0.20), -0.40, 0.03]], 10), [w * 0.5, w * 0.3, 0.0015], B, low=4)


@model("nobody", 260, 0.02, "z")
def broken_main():
    """A pipe that used to go on: 0.36 across, out of a wall at z = 0 along +z for about a metre, and broken off."""
    C = clay((0.50, 0.34, 0.26), grime=0.8); q = np.random.default_rng(4); n = 40 if now.hi else 18; a = np.linspace(0, TAU, n + 1)[:-1]; end = 0.86 + 0.12 * np.sin(a * 2 + 1) + 0.05 * np.sin(a * 5) + (q.normal(0, 0.018, n) if now.hi else 0)
    R_ = [[(math.cos(t) * w, math.sin(t) * w, z if z is not None else end[i] + dz) for i, t in enumerate(a)] for w, z, dz in ((0.180, -0.05, 0), (0.180, 0.22, 0), (0.205, 0.225, 0), (0.205, 0.33, 0), (0.181, 0.335, 0), (0.180, None, 0.0), (0.158, None, 0.004), (0.156, 0.1, 0), (0.156, -0.05, 0))]; rings(R_, C, ends=False, smooth=40)
    lathe([(0.02, 0.157), (0.0201, 0.0)], paint((0.01, 0.01, 0.01), wear=0, dirt=0, rough=0.95), (0, 0, 0), (0, 0, 1), low=16); [tube(spline([(x, -0.17, 0.80), (x + 0.01, -0.30, 0.86), (x - 0.01, -0.30 - l, 0.85)], 8), [0.004, 0.006, 0.001], cloth((0.09, 0.10, 0.07), 0.4, grime=0.9), low=3) for x, l in ((-0.05, 0.3), (0.02, 0.5), (0.07, 0.2))]


@model("nobody", 420, 0.012, "z")
def nailed_boards():
    """Three boards across a window, from outside: 1.35 by 1.2, on a wall at z = 0. Whoever did it was in a hurry."""
    W = wood((0.50, 0.38, 0.27), grey=0.65, varnish=0.0, wear=0.9, grime=0.8); G = galv(rust=0.9, grime=0.7)
    for y, t, l, x, d in ((0.40, 0.07, 1.36, 0.02, 0.062), (0.02, -0.12, 1.42, -0.03, 0.080), (-0.36, 0.03, 1.30, 0.05, 0.062)):
        box((x, y, d), (l, 0.150, 0.024), W, 0.003, tilt=(0, 0, t), cuts=4)
        for s in (-1, 1):
            for e in (-1, 1): c = np.array([x + s * (l / 2 - 0.06) * math.cos(t) - e * 0.04 * math.sin(t), y + s * (l / 2 - 0.06) * math.sin(t) + e * 0.04, d + 0.012]); lathe([(0, 0.0035), (0.004, 0.0035), (0.0045, 0.0075), (0.0065, 0.007), (0.0065, 0)], G, c + [jit(0.006), 0, 0], unit((jit(0.1), jit(0.1), 1)), low=6)


@model("nobody", 300, 0.012, "")
def long_plank():
    """A plank to walk on: 3 long along z, 0.28 wide, its top at y = 0. Grey, split at one end."""
    W = wood((0.48, 0.38, 0.28), grey=0.75, varnish=0.0, wear=0.9, grime=0.7); box((0, -0.021, 0.0), (0.28, 0.042, 3.0), W, 0.005, cuts=10)
    box((0.03, -0.021, 1.56), (0.16, 0.036, 0.16), W, 0.006, turn=0.06); box((-0.09, -0.021, 1.53), (0.06, 0.036, 0.09), W, 0.006, turn=-0.08); [lathe([(0, 0.006), (0.003, 0.0058), (0.003, 0)], galv(rust=0.9), (x, 0.0, z), low=6) for x in (-0.09, 0.09) for z in (-1.40, 1.38)]


@model("nobody", 520, 0.010, "y")
def old_tv():
    """A television on four thin legs, 0.72 wide, 0.95 high, facing +z. Its screen (0.44 by 0.34) is put in at (-0.075, 0.66, 0.226)."""
    W = wood((0.36, 0.22, 0.13), varnish=0.8, wear=0.6, grime=0.6); K = plastic((0.10, 0.095, 0.09), 0.4, grime=0.6); B = metal("brass", grime=0.8); G = cloth((0.46, 0.38, 0.26), 1.0, grime=0.8)
    f = rrect(0, 0.66, 0.72, 0.52, 0.03); plate(f, (-0.22, 0.20), W, [rrect(-0.075, 0.66, 0.50, 0.40, 0.05)], 0.006); plate(rrect(0, 0.66, 0.70, 0.50, 0.03), (-0.224, -0.10), K); box((0, 0.64, -0.29), (0.40, 0.34, 0.16), K, 0.02)
    P = [[(x, y, z) for x, y in rrect(-0.075, 0.66, w, h, q, 6)] for z, w, h, q in ((0.205, 0.515, 0.415, 0.055), (0.232, 0.500, 0.400, 0.055), (0.228, 0.455, 0.355, 0.060), (0.205, 0.445, 0.345, 0.060))]; rings(P, K, ends=False, smooth=40)
    box((0.262, 0.585, 0.202), (0.12, 0.27, 0.006), G, 0.002)
    for y, q in ((0.835, 0.030), (0.760, 0.024)): lathe([(0.20, q * 1.1), (0.206, q * 1.1), (0.207, q * 0.8), (0.228, q * 0.72), (0.230, q * 0.6), (0.230, 0)], B, (0.262, y, 0), (0, 0, 1), low=12)
    for sx in (-1, 1):
        for sz in (-1, 1): rod((sx * 0.29, 0.41, sz * 0.14 - 0.01), (sx * 0.335, 0.0, sz * 0.18 - 0.01), 0.015, W, 0.008, low=7)
    for s in (-1, 1): tube([(s * 0.012, 0.925, -0.05), (s * 0.30, 1.42, -0.08)], [0.0035, 0.002], B, low=4)
    lathe([(0.0, 0.05), (0.018, 0.045), (0.026, 0.02), (0.026, 0)], K, (0, 0.918, -0.05), low=10)


# ---------------------------------------------------------------- clocks, all of them at the same minute

def _face(R, W, K, c=(0, 0, 0), roman=False, plain=False):
    """A dial facing +z with its middle at c: sixty marks, twelve numbers, and 0:37."""
    c = np.asarray(c, float); lathe([(0.0, R), (0.0006, 0)], W, c, (0, 0, 1), low=22)
    with fine():
        for k in range(60):
            a = k * TAU / 60; w, l = (R * 0.022, R * 0.07) if k % 5 == 0 else (R * 0.007, R * 0.04); box(c + [math.sin(a) * R * 0.93, math.cos(a) * R * 0.93, 0.0010], (w, l, 0.0005), K, 0, tilt=(0, 0, -a))
        if not plain:
            for k in range(1, 13): a = k * TAU / 12; words(["I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII"][k - 1] if roman else str(k), R * 0.17, K, tuple(c + [math.sin(a) * R * 0.74, math.cos(a) * R * 0.74, 0.0008]), 0.0004)
    for a, l, w in ((TAU * 37 / 60, 0.86, 0.030), (TAU * 37 / 720, 0.56, 0.048)):
        u = np.array([math.sin(a), math.cos(a), 0]); v = np.array([u[1], -u[0], 0]); f = [c + u * R * q + v * R * e for q, e in ((-0.14, -w * 0.7), (-0.14, w * 0.7), (l * 0.62, w), (l * 0.70, w * 1.7), (l * 0.80, w * 0.8), (l, 0.004), (l * 0.80, -w * 0.8), (l * 0.70, -w * 1.7), (l * 0.62, -w))]; plate([(q[0], q[1]) for q in f][::-1], (c[2] + 0.0028, c[2] + 0.0040 + 0.0012 * (l > 0.7)), K, bev=0.0002)
    lathe([(0.0014, R * 0.045), (0.0066, R * 0.040), (0.0072, 0)], metal("brass", grime=0.6), c, (0, 0, 1), low=8)


@model("clocks", 520, 0.010, "y")
def long_case():
    """A tall one that stands on the floor, 0.46 wide, 1.96 high, facing +z, its back at z = -0.13."""
    W = wood((0.30, 0.17, 0.10), varnish=0.75, wear=0.5, grime=0.7); B = metal("brass", grime=0.8, rust=0.1); F = paint((0.90, 0.86, 0.74), wear=0.25, dirt=0.8); K = paint((0.05, 0.05, 0.055), wear=0.2)
    box((0, 0.03, 0), (0.46, 0.06, 0.26), W, 0.010); box((0, 0.27, 0), (0.42, 0.42, 0.235), W, 0.006); box((0, 0.27, 0.118), (0.31, 0.31, 0.014), W, 0.008); box((0, 0.495, 0), (0.44, 0.035, 0.25), W, 0.012)
    plate([(-0.155, 0.51), (0.155, 0.51), (0.155, 1.42), (-0.155, 1.42)], (-0.10, 0.095), W, [[(-0.10, 0.57), (0.10, 0.57), (0.10, 1.30)] + [(math.cos(t) * 0.10, 1.30 + math.sin(t) * 0.05) for t in np.linspace(0.3, math.pi - 0.3, 7)] + [(-0.10, 1.30)]], 0.004); box((0, 0.95, -0.085), (0.24, 0.80, 0.006), paint((0.05, 0.04, 0.035), wear=0), 0)
    rod((0.012, 1.40, -0.02), (0.030, 0.72, -0.02), 0.0035, B, low=5); lathe([(-0.008, 0.0), (-0.006, 0.045), (0.0, 0.052), (0.006, 0.045), (0.010, 0.0)], B, (0.031, 0.69, -0.02), (0, 0, 1), low=14)          # its pendulum's stopped to one side
    for x, y in ((-0.055, 1.06), (0.066, 0.86)): lathe([(0, 0.004), (0.002, 0.021), (0.13, 0.021), (0.134, 0.004), (0.15, 0.0025), (0.55 - (1.06 - y), 0.0016)], B, (x, y, 0.02), low=8)
    box((0, 1.435, 0), (0.44, 0.035, 0.25), W, 0.012); plate([(-0.205, 1.45), (0.205, 1.45), (0.205, 1.84), (-0.205, 1.84)], (-0.11, 0.105), W, [ring(0, 1.645, 0.158, 36)], 0.004); box((0, 1.645, 0.02), (0.36, 0.36, 0.01), B, 0); _face(0.150, F, K, (0, 1.645, 0.070), True)
    lathe([(0.0, 0.152), (0.034, 0.152), (0.040, 0.160), (0.036, 0.168), (0.0, 0.170)], B, (0, 1.645, 0.070), (0, 0, 1), low=22)
    for s in (-1, 1): lathe([(0, 0.020), (0.01, 0.020), (0.02, 0.013), (0.18, 0.011), (0.34, 0.013), (0.35, 0.020), (0.36, 0.020)], W, (s * 0.192, 1.462, 0.112), low=7)
    box((0, 1.855, 0.005), (0.47, 0.03, 0.27), W, 0.010); plate([(-0.215, 1.87), (0.215, 1.87), (0.19, 1.91), (0.07, 1.965), (0.035, 1.925), (-0.035, 1.925), (-0.07, 1.965), (-0.19, 1.91)], (0.085, 0.115), W, bev=0.004); lathe([(0, 0.012), (0.012, 0.012), (0.024, 0.022), (0.040, 0.016), (0.062, 0.003), (0.064, 0)], B, (0, 1.925, 0.10), low=8)


@model("clocks", 420, 0.010, "z")
def round_clock():
    """On a wall, 0.36 across, facing +z: dark wood, white face."""
    W = wood((0.26, 0.15, 0.09), varnish=0.7, wear=0.4); lathe([(0, 0.176), (0.012, 0.180), (0.032, 0.174), (0.044, 0.160), (0.046, 0.150), (0.034, 0.140), (0.030, 0.138)], W, d=(0, 0, 1), low=26); _face(0.140, paint((0.92, 0.89, 0.80), wear=0.3, dirt=0.8), paint((0.05, 0.05, 0.05), wear=0.2), (0, 0, 0.030), True)


@model("clocks", 420, 0.010, "z")
def square_clock():
    """On a wall, 0.27 by 0.27, facing +z: the kitchen's. Tint it."""
    P = plastic((0.88, 0.88, 0.85), 0.35, grime=0.7, scuff=0.6); f = rrect(0, 0, 0.27, 0.27, 0.045); plate(f, (0, 0.034), P, [ring(0, 0, 0.112, 40)], 0.006); _face(0.114, paint((0.93, 0.92, 0.87), wear=0.2, dirt=0.7), paint((0.07, 0.07, 0.08), wear=0.2), (0, 0, 0.018))


@model("clocks", 420, 0.010, "z")
def sun_clock():
    """On a wall, 0.62 across, facing +z: brass rays."""
    B = metal("brass", grime=0.8, rust=0.15); W = wood((0.34, 0.20, 0.12), varnish=0.6, wear=0.4)
    for k in range(24): a = k * TAU / 24; l = 0.31 if k % 2 == 0 else 0.235; u = np.array([math.sin(a), math.cos(a)]); v = np.array([u[1], -u[0]]); plate([tuple(u * 0.095 + v * 0.008), tuple(u * l + v * 0.0025), tuple(u * l - v * 0.0025), tuple(u * 0.095 - v * 0.008)], (0.010, 0.016), B if k % 2 == 0 else W, bev=0.001)
    lathe([(0.004, 0.108), (0.020, 0.112), (0.030, 0.104), (0.030, 0.094), (0.024, 0.090)], B, d=(0, 0, 1), low=22); _face(0.092, paint((0.90, 0.85, 0.72), wear=0.3, dirt=0.8), paint((0.10, 0.07, 0.05), wear=0.2), (0, 0, 0.024), plain=True)


@model("clocks", 460, 0.008, "")
def alarm():
    """0.15 high, two bells on top, standing on y = 0, facing +z. Tint it."""
    P = paint((0.88, 0.90, 0.88), wear=0.7, chips=0.8, rust=0.3); M = metal("steel", rough=0.25, grime=0.6, rust=0.2); c = (0, 0.066, 0); lathe([(-0.026, 0.0), (-0.026, 0.040), (-0.020, 0.052), (0.020, 0.054), (0.024, 0.052), (0.024, 0.048), (0.020, 0.047)], P, c, (0, 0, 1), low=18); _face(0.047, paint((0.93, 0.91, 0.84), wear=0.2, dirt=0.6), paint((0.05, 0.05, 0.05), wear=0.2), (0, 0.066, 0.020))
    for s in (-1, 1):
        rod((s * 0.030, 0.030, -0.004), (s * 0.042, 0.0, -0.004), 0.0045, M, 0.0035, low=6); d = unit((s * 0.55, 0.84, 0)); q = np.array([0, 0.066, 0]) + d * 0.055; rod(q, q + d * 0.012, 0.002, M, low=5); lathe([(0.0, 0.025), (0.004, 0.0245), (0.012, 0.019), (0.017, 0.008), (0.018, 0)], M, q + d * 0.008, d, low=12)
    rod((0, 0.118, 0), (0, 0.140, 0), 0.0016, M, low=4); box((0, 0.141, 0), (0.016, 0.007, 0.006), M, 0.001); tube([(-0.034, 0.128, 0), (-0.030, 0.150, 0), (0.030, 0.150, 0), (0.034, 0.128, 0)], 0.0022, M, 0.008, low=4)
