"""Models: more of a station."""
from model import *
from prints import art
YEL = (0.93, 0.70, 0.22); DARK = (0.13, 0.13, 0.14)


def drum(rod_, both):
    K = paint((0.17, 0.18, 0.19), wear=0.35, chips=0.4, dirt=0.7, rough=0.3); lathe([(-0.100, 0.425), (-0.104, 0.440), (-0.098, 0.462), (-0.082, 0.470), (-0.07, 0.464), (0.07, 0.464), (0.082, 0.470), (0.098, 0.462), (0.104, 0.440), (0.100, 0.425)], K, (0, 0, 0), (0, 0, 1), 64, 28, smooth=50)
    for s in ((1, -1) if both else (1,)):
        with at((0, 0, 0), 0 if s > 0 else math.pi): flat(lathe([(0.090, 0.0), (0.090, 0.43)][::-1], print_(art("dial"), 0.88, 0.88, rough=0.30, grime=0.45, dust=0.2), (0, 0, 0), (0, 0, 1), 64, 28)); lathe([(0.0895, 0.424), (0.099, 0.428)], K, (0, 0, 0), (0, 0, 1), 64, 28)
    if rod_:
        rod((0, 0.45, 0), (0, 1.14, 0), 0.024, K, low=8); lathe([(0, 0.0), (0, 0.075), (0.010, 0.075), (0.022, 0.036), (0.06, 0.028)], K, (0, 1.15, 0), (0, -1, 0), low=12); lathe([(0, 0.055), (0.03, 0.045), (0.05, 0.026)], K, (0, 0.462, 0), low=10); [bolt((math.cos(a) * 0.055, 1.140, math.sin(a) * 0.055), (0, -1, 0), 0.008) for a in (0.8, 2.4, 3.9, 5.5)]


@model("platform", 330, 0.010, "")
def clock(): drum(True, True)


@model("platform", 330, 0.010, "z")
def clock_wall(): drum(False, False)


def hand(l, w, tail, col, z):
    K = paint(col, wear=0.1, chips=0.1, dirt=0.2); plate([(-w * 0.6, -tail), (w * 0.6, -tail), (w, l * 0.70), (w * 0.35, l), (-w * 0.35, l), (-w, l * 0.70)], (z, z + 0.003), K, bev=0.0006); lathe([(0, w * 1.5 + 0.004), (0.004, w * 1.5 + 0.004), (0.005, 0)], K, (0, 0, z), (0, 0, 1), low=10)


@model("platform", 260, 0.004, "")
def hand_h(): hand(0.235, 0.017, 0.05, DARK, 0.0)


@model("platform", 260, 0.004, "")
def hand_m(): hand(0.345, 0.012, 0.06, DARK, 0.0)


@model("platform", 260, 0.004, "")
def hand_s(): hand(0.355, 0.004, 0.09, (0.78, 0.22, 0.16), 0.0)


@model("platform", 170, 0.012, "")
def board():
    """What's coming next: 2.9 along x, both faces the same. The words are put in where it hangs."""
    K = paint((0.16, 0.17, 0.19), wear=0.3, chips=0.35, dirt=0.7, dust=0.5); M = metal("dull"); w, h, d = 2.90, 0.62, 0.13; box((0, 0, 0), (w, h, d), K, 0.012, cuts=6)
    for s in (0, math.pi):
        with at((0, 0, 0), s):
            sweep([(0, 0), (0.022, 0), (0.022, 0.008), (0.006, 0.010), (0, 0.004)][::-1], [(x, y, d / 2 - 0.001) for x, y in ((-w / 2 + 0.05, -h / 2 + 0.05), (w / 2 - 0.05, -h / 2 + 0.05), (w / 2 - 0.05, h / 2 - 0.05), (-w / 2 + 0.05, h / 2 - 0.05))], M, up=(0, 0, 1), closed=True); box((0, 0, d / 2 + 0.001), (w - 0.10, h - 0.10, 0.003), plastic((0.030, 0.030, 0.036), 0.10, dust=0.5, scuff=0.7), 0, faces="Z", cuts=5)
            with fine(): [box((x, y, d / 2 + 0.0003), (0.06, 0.004, 0.002), K, 0.001) for x in (-1.2, 1.2) for y in (-0.288, 0.288)]
    for e in (-1, 1): box((e * (w / 2 + 0.004), 0, 0), (0.012, h - 0.08, d - 0.03), M, 0.003); [box((e * (w / 2 + 0.0105), y, 0), (0.004, 0.008, d - 0.06), paint((0.03, 0.03, 0.03), wear=0), 0.002) for y in np.linspace(-0.2, 0.2, 9) if now.hi]
    for x in (-1.0, 1.0): rod((x, h / 2, 0), (x, h / 2 + 0.88, 0), 0.020, M, low=7); lathe([(0, 0.05), (0.008, 0.05), (0.02, 0.026), (0.04, 0.024)], M, (x, h / 2, 0), low=9); lathe([(0, 0.0), (0, 0.055), (0.008, 0.055), (0.018, 0.024)], M, (x, h / 2 + 0.89, 0), (0, -1, 0), low=9)
    tube(spline([(0.96, h / 2, 0.03), (0.965, h / 2 + 0.3, 0.032), (0.95, h / 2 + 0.7, 0.03), (0.97, h / 2 + 0.88, 0.03)], 10), 0.007, rubber(), low=4)


@model("platform", 150, 0.010, "z")
def nameboard():
    """Where this is. (It doesn't say.) 3.6 by 0.9."""
    w, h = 3.60, 0.90; E = ceramic((0.95, 0.95, 0.92), rough=0.16, craze=0.1, grime=0.6, dust=0.3, chips=0.9); M = metal("dull", grime=0.8); box((0, 0, 0.014), (w - 0.03, h - 0.03, 0.014), E, 0.004, faces="xXyYZ", cuts=7)
    sweep([(0, 0), (0.030, 0), (0.030, 0.026), (0.022, 0.033), (0.006, 0.033), (0, 0.022)][::-1], [(x, y, 0) for x, y in ((-w / 2 + 0.03, -h / 2 + 0.03), (w / 2 - 0.03, -h / 2 + 0.03), (w / 2 - 0.03, h / 2 - 0.03), (-w / 2 + 0.03, h / 2 - 0.03))], M, up=(0, 0, 1), closed=True)
    with fine(): box((0, -0.31, 0.0212), (w - 0.06, 0.10, 0.0012), ceramic(YEL, rough=0.18, craze=0.1, grime=0.6, chips=0.9), 0.0003); [screw((x, y, 0.021), (0, 0, 1), 0.011) for x in (-1.68, -0.56, 0.56, 1.68) for y in (-0.385, 0.385)]


@model("platform", 240, 0.014, "")
def vending():
    """1.05 wide, 1.9 high, 0.76 deep; it's painted where it stands (white here). Its lamps go in at x = +-0.40, y 0.86 .. 1.70, z = 0.30."""
    P = paint((0.93, 0.93, 0.91), wear=0.4, chips=0.5, dirt=0.6, dust=0.3, rust=0.15); K = plastic((0.10, 0.10, 0.11), 0.35); M = metal("steel", grime=0.6); W = paint((0.93, 0.93, 0.90), wear=0, chips=0.05, dirt=0.5); w, h, z = 1.05, 1.90, 0.38
    box((0, 0.97, -0.05), (w, 1.86, 0.66), P, 0.012, faces="xXyYz", cuts=3); plate([(-w / 2, 0.06), (w / 2, 0.06), (w / 2, h), (-w / 2, h)], (0.28, z), P, [rrect(0, 1.28, 0.88, 0.92, 0.02), rrect(0, 0.42, 0.64, 0.19, 0.02)], 0.006)
    box((0, 1.28, 0.21), (0.92, 0.96, 0.004), W, 0, faces="Z", cuts=4)
    for y, n in ((1.28 - 0.46, (0, 1, 0)), (1.28 + 0.46, (0, -1, 0))): box((0, y - 0.004 * n[1], 0.29), (0.90, 0.008, 0.16), W, 0)
    for x in (-0.445, 0.445): box((x, 1.28, 0.29), (0.008, 0.92, 0.16), W, 0)
    with part() as q: lathe([(0, 0.0), (0, 0.024), (0.006, 0.033), (0.128, 0.033), (0.136, 0.027), (0.140, 0.027), (0.139, 0.024), (0.136, 0.0)], metal("alu", grime=0.2), (-0.33, 0.885, 0.29), low=9, smooth=50)
    T = []
    for i in range(4):
        if now.hi: a = np.linspace(-math.pi, math.pi, 33); V = [(-0.33 + 0.132 * i + math.sin(t) * 0.0334, y, 0.29 + math.cos(t) * 0.0334) for y in (0.891, 1.012) for t in a]; flat(emit(V, [(j, j + 1, j + 34, j + 33) for j in range(32)], np.zeros((66, 3)), print_(art("can", i), 0.105, 0.121, rough=0.25, grime=0.15), smooth=180), (-0.33 + 0.132 * i, 0.9515, 0))
    for i in range(1, 4):
        with part() as a: lathe([(0, 0.0), (0, 0.024), (0.006, 0.033), (0.128, 0.033), (0.136, 0.027), (0.140, 0.027), (0.139, 0.024), (0.136, 0.0)], metal("alu", grime=0.2), (-0.33 + 0.132 * i, 0.885, 0.29), low=9, smooth=50)
        T.append(a)
    T = [q] + T
    for r_ in range(3):
        y = 0.876 + r_ * 0.285; box((0, y, 0.29), (0.86, 0.014, 0.11), W, 0.003); box((0, y - 0.022, 0.349), (0.86, 0.036, 0.010), M, 0.003)
        for c in range(6):
            x = -0.33 + c * 0.132; k = (c * 3 + r_ * 5) % 4
            if not (r_ == 0 and c < 4): again(T[(c + r_) % 4 if False else k], (x - (-0.33 + 0.132 * k), r_ * 0.285, 0))
            with fine(): lathe([(0, 0.011), (0.005, 0.011), (0.006, 0.008), (0.006, 0)], plastic((0.86, 0.40, 0.30) if (c + r_) % 5 else (0.35, 0.65, 0.5), 0.25), (x, y - 0.022, 0.354), (0, 0, 1)); words("0:37", 0.010, paint((0.1, 0.1, 0.1), wear=0), (x + 0.032, y - 0.022, 0.3545))
    with fine(): sweep([(-0.010, 0), (0.010, 0), (0.010, 0.004), (-0.010, 0.004)], [(x, y, z) for x, y in rrect(0, 1.28, 0.90, 0.94, 0.03)], M, up=(0, 0, 1), closed=True)
    box((0, 0.42, 0.24), (0.66, 0.21, 0.004), K, 0, faces="Z"); box((0, 0.335, 0.30), (0.64, 0.02, 0.14), K, 0); box((0, 0.455, z - 0.028), (0.62, 0.12, 0.006), plastic((0.16, 0.17, 0.18), 0.15, scuff=1.0), 0.002, tilt=(0.14, 0, 0)); [box((x, 0.42, 0.31), (0.01, 0.2, 0.14), K, 0) for x in (-0.322, 0.322)]
    box((0.36, 0.655, z + 0.004), (0.20, 0.17, 0.012), M, 0.005); box((0.36, 0.700, z + 0.0105), (0.13, 0.036, 0.003), plastic((0.05, 0.10, 0.06), 0.1), 0.001); box((0.325, 0.635, z + 0.012), (0.012, 0.045, 0.008), K, 0.002); lathe([(0, 0.014), (0.010, 0.013), (0.012, 0)], M, (0.395, 0.635, z + 0.010), (0, 0, 1), 24, 9); box((0.36, 0.545, z + 0.010), (0.075, 0.045, 0.024), M, 0.006)
    with fine(): words("0:37", 0.026, paint((0.9, 0.55, 0.2), wear=0), (0.36, 0.700, z + 0.0122), 0.0003); flat(box((-0.12, 0.665, z + 0.0006), (0.62, 0.20, 0.0012), print_(art("drinks"), 0.62, 0.20, crop=(0, 0.30, 1, 1), rough=0.3), 0.0002), (-0.12, 0.665, 0)); flat(box((0, 1.822, z + 0.0006), (0.86, 0.085, 0.0012), print_(art("drinks"), 0.86, 0.085, crop=(0.05, 0.60, 0.95, 0.96), rough=0.3), 0.0002), (0, 1.822, 0)); rod((0.49, 1.1, z), (0.49, 1.1, z + 0.006), 0.012, M)
    for x in (-0.42, 0.42): [box((x, 0.03, q), (0.09, 0.06, 0.09), K, 0.01) for q in (-0.28, 0.28)]
    with fine(): [box((s * w / 2, 1.5 - i * 0.03, -0.1), (0.003, 0.012, 0.36), paint((0.05, 0.05, 0.05), wear=0), 0.003) for i in range(9) for s in (-1, 1)]


@model("platform", 300, 0.010, "y")
def gate_post():
    """Beside a gate on the platform's edge: 1.24 high. +z is where people wait."""
    Y = paint(YEL, wear=0.45, chips=0.6, dirt=0.7, rust=0.3, rough=0.3); M = metal("steel", grime=0.8); K = plastic((0.05, 0.05, 0.06), 0.12); box((0, 0.61, 0), (0.105, 1.22, 0.165), Y, 0.018, segs=5, cuts=5); box((0, 1.225, 0), (0.115, 0.030, 0.175), M, 0.010, segs=4); box((0, 0.045, 0), (0.125, 0.09, 0.185), M, 0.006); [bolt((x * 0.045, 0.05, 0.0925), (0, 0, 1), 0.008) for x in (-1, 1)]
    box((0, 1.05, 0.082), (0.058, 0.13, 0.006), K, 0.004)
    for s in (-1, 1): box((s * 0.052, 0.72, 0), (0.004, 0.42, 0.030), K, 0.002); 
    with fine():
        for i in range(6): plate([(-0.036, 0.0), (0.036, 0.042), (0.036, 0.062), (-0.036, 0.020)], (0, 0.0008), paint(DARK, wear=0.5), bev=0.0001, at_=(0, 0.25 + i * 0.042, 0.0825))
        flat(box((0, 0.86, 0.0828), (0.066, 0.066, 0.0008), print_(art("label", ("WAIT", "it will come"), (0.95, 0.94, 0.90), (0.20, 0.20, 0.22), 260, 260), 0.066, 0.066), 0.0002), (0, 0.86, 0)); [lathe([(0, 0.006), (0.002, 0)], plastic(c, 0.1), (0, y, 0.085), (0, 0, 1)) for c, y in (((0.7, 0.1, 0.08), 1.085), ((0.2, 0.6, 0.35), 1.055))]


@model("platform", 230, 0.008, "")
def gate_leaf():
    """One half of a gate: 0.71 by 1.14; the edge that meets the other at x = 0.355. The glass goes in where it stands."""
    Y = paint(YEL, wear=0.4, chips=0.5, dirt=0.6, rough=0.3); M = metal("steel", grime=0.7); box((0, 1.125, 0), (0.71, 0.052, 0.054), Y, 0.014, segs=5); box((0, 0.075, 0), (0.71, 0.07, 0.042), M, 0.006); box((-0.345, 0.60, 0), (0.022, 1.02, 0.036), M, 0.004); box((0.340, 0.60, 0), (0.024, 1.02, 0.036), M, 0.004); box((0.354, 0.60, 0), (0.008, 1.02, 0.026), rubber(), 0.003)
    for s in (-1, 1): tube([(0.27, 0.78, s * 0.018), (0.27, 0.78, s * 0.050), (0.27, 0.98, s * 0.050), (0.27, 0.98, s * 0.018)], 0.008, M, bend=0.02, low=6, steps=3)
    with fine(): [bolt((x, 0.075, s * 0.021), (0, 0, s), 0.008) for x in (-0.25, 0, 0.25) for s in (-1, 1)]


@model("platform", 420, 0.006, "")
def clamp():
    """Holds a pane 0.04 thick to the foot it stands in, and the rail to its top (at y 1.0 above it)."""
    M = metal("steel", grime=0.6)
    for s in (-1, 1): box((0, 0.045, s * 0.028), (0.070, 0.110, 0.016), M, 0.004); [bolt((0, y, s * 0.036), (0, 0, s), 0.010, low=False) for y in (0.020, 0.070)]
    box((0, 1.005, 0), (0.05, 0.035, 0.052), M, 0.005)


@model("platform", 150, 0.014, "y")
def street_doors():
    """At the top of the stairs: four of them, with lights over. 4.0 by 3.3, its middle at x = 0. Glass goes in where it stands."""
    K = metal("dark", brushed=0.8, grime=0.8, rough=0.38); M = metal("steel", rough=0.24, grime=0.6); d = 0.09
    for i in range(5): box((-2.0 + i, 1.65, 0), (0.10 if i % 4 == 0 else 0.055, 3.30, d), K, 0.006, cuts=3)
    for y, h in ((2.235, 0.075), (3.26, 0.08)): box((0, y, 0), (4.0, h, d), K, 0.006, cuts=5)
    box((0, 0.008, 0), (4.0, 0.016, d + 0.05), M, 0.004, cuts=5)
    for i in range(4):
        c = -1.5 + i; e = 1 if i % 2 == 0 else -1; w = 0.93
        with at((c, 0, 0)):
            for s in (-1, 1): box((s * (w / 2 - 0.035), 1.11, 0), (0.07, 2.17, 0.045), K, 0.005, cuts=3)
            box((0, 2.150, 0), (w, 0.085, 0.045), K, 0.005); box((0, 0.140, 0), (w, 0.23, 0.045), K, 0.005); box((0, 0.145, -0.024), (w - 0.10, 0.17, 0.003), M, 0.001); tube([(e * 0.36, 0.86, -0.022), (e * 0.36, 0.86, -0.085), (e * 0.36, 1.42, -0.085), (e * 0.36, 1.42, -0.022)], 0.0145, M, bend=0.03, low=8, steps=4)
            box((-e * 0.25, 2.150, -0.045), (0.24, 0.055, 0.045), M, 0.006); tube([(-e * 0.18, 2.182, -0.050), (-e * 0.02, 2.200, -0.110), (-e * 0.12, 2.232, -0.050)], 0.0065, M, low=4); [rod((-e * (w / 2 + 0.004), y - 0.05, -0.028), (-e * (w / 2 + 0.004), y + 0.05, -0.028), 0.010, M, low=6) for y in (0.35, 1.1, 1.85)]


@model("platform", 330, 0.010, "")
def hatch():
    """In a ceiling, 0.62 square, facing down."""
    P = paint((0.84, 0.84, 0.83), wear=0.2, chips=0.2, dirt=0.8, rust=0.15); plate(rrect(0, 0, 0.64, 0.64, 0.006), (0.0, 0.010), P, [rrect(0, 0, 0.56, 0.56, 0.004)], 0.002, axis="y", at_=(0, -0.010, 0)); box((0, -0.003, 0), (0.550, 0.006, 0.550), P, 0.002)
    for x in (-0.20, 0.20): lathe([(0, 0.016), (0.003, 0.016), (0.004, 0.010), (0.002, 0)], metal("steel"), (x, -0.006, 0.24), (0, -1, 0), low=9)


@model("platform", 330, 0.010, "")
def towel():
    """Rolled up: 0.36 along z, 0.082 round its middle."""
    C = cloth((0.93, 0.92, 0.88), 0.35, grime=0.3, worn=0.1, fold=0.002); a = np.linspace(0, TAU * 3.4, 110 if now.hi else 44); q = 0.018 + (a / a[-1]) * 0.062; X, Y = np.cos(a) * q, np.sin(a) * q * 0.96; n = 7 if now.hi else 3; Z_ = np.linspace(-0.18, 0.18, n)
    for w_ in (0.0046,): rings([[(x * (1 + 0.012 * math.sin(z * 40)), y, z + 0.003 * math.sin(k)) for x, y, k in zip(np.concatenate([X, (X - np.cos(a) * w_)[::-1]]), np.concatenate([Y, (Y - np.sin(a) * w_)[::-1]]), np.concatenate([a, a[::-1]]))] for z in Z_], C, smooth=50, ends=False); sheet(lambda u, v: ((0.024 + v * 0.054) * np.cos(-u * TAU), (0.024 + v * 0.052) * np.sin(-u * TAU), 0.176 + 0 * u), 32, 4, C, low=(16, 1)); sheet(lambda u, v: ((0.024 + v * 0.054) * np.cos(u * TAU), (0.024 + v * 0.052) * np.sin(u * TAU), -0.176 + 0 * u), 32, 4, C, low=(16, 1))
    with fine(): [tube([(math.cos(t) * 0.0806, math.sin(t) * 0.0776, z) for t in np.linspace(0, TAU, 40)[:-1]], 0.0016, cloth((0.45, 0.62, 0.66)), closed=True) for z in (-0.13, -0.122, 0.13, 0.122)]


@model("platform", 330, 0.008, "")
def lantern():
    """The wires of a paper one, 0.42 across, round where its light is; and what it hangs by."""
    W = metal("dark", rough=0.6); K = wood((0.24, 0.17, 0.13)); 
    for i in range(1, 10): a = i / 10 * math.pi; tube([(math.sin(a) * 0.2115 * math.cos(t), math.cos(a) * 0.1915, math.sin(a) * 0.2115 * math.sin(t)) for t in np.linspace(0, TAU, 37 if now.hi else 15)[:-1]], 0.0016, W, closed=True, n=6, low=3)
    for s in (-1, 1): lathe([(0, 0.062), (0.022, 0.060), (0.026, 0.050), (0.026, 0.0)], K, (0, s * 0.176, 0), (0, s, 0), low=12)
    tube([(0, -0.20, 0), (0.002, -0.30, 0.001)], [0.003, 0.010, 0.012, 0.006], cloth((0.62, 0.24, 0.20)), low=5)


@model("platform", 300, 0.012, "y")
def chair():
    """Bent plywood on tubes: a school's."""
    W = wood((0.72, 0.53, 0.33), varnish=0.6, wear=0.6); T = paint((0.36, 0.46, 0.46), wear=0.5, chips=0.6, rust=0.3); K = rubber()
    sheet(lambda u, v: ((u - 0.5) * 0.40, 0.455 + 0.020 * np.cos((u - 0.5) * 4) * -1 + 0.018 * np.abs(v - 0.5) ** 2 * -4 * (v < 0.5) + 0.010, (0.5 - v) * 0.40), 18, 14, W, solid=0.011, low=(5, 4), smooth=60, size=(0.4, 0.4))
    with at((0, 0.80, -0.205), 0, (-0.16, 0)): sheet(lambda u, v: ((u - 0.5) * 0.40, (v - 0.5) * 0.20, 0.035 * ((u - 0.5) * 2) ** 2), 16, 8, W, solid=0.011, low=(6, 2), smooth=60, size=(0.4, 0.2))
    for s in (-1, 1):
        tube([(s * 0.185, 0.012, 0.215), (s * 0.165, 0.435, 0.175), (s * 0.165, 0.435, -0.165), (s * 0.168, 0.89, -0.240)], 0.0112, T, bend=0.05, low=7, steps=4); tube([(s * 0.185, 0.012, -0.235), (s * 0.166, 0.430, -0.06)], 0.0112, T, low=7); [lathe([(0, 0.0), (0, 0.016), (0.024, 0.0135), (0.026, 0.010)], K, (s * 0.185, 0, z), low=7) for z in (0.216, -0.236)]
    for z in (0.14, -0.12): rod((-0.166, 0.428, z), (0.166, 0.428, z), 0.009, T, low=6)
    with fine(): [lathe([(0, 0.006), (0.002, 0.004), (0.002, 0)], metal("steel"), (x, 0.80, -0.196 + 0.035 * (x / 0.2) ** 2), (0, 0, 1)) for x in (-0.165, 0.165)]
