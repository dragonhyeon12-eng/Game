"""Models: the dead lines (scripts/places/lines.gd)."""
from model import *
from shelf_wires import old, dull, black, YEL


@model("lines", 210, 0.012, "z")
def drain_bars():
    """What shuts a pipe 1.15 out: a frame of flat iron, bars down, two across, and what the water left on it. Its middle's at the origin, its front +z."""
    M = iron((0.20, 0.18, 0.17), wear=0.25, rust=1.0, grime=0.9); H = cloth((0.13, 0.13, 0.09), 0.5, grime=0.9); q = 1.12
    ring_ = [(math.cos(a) * q, math.sin(a) * q, 0) for a in np.linspace(0, TAU, 33)[:-1]]; sweep([(-0.022, -0.030), (0.022, -0.030), (0.022, 0.030), (-0.022, 0.030)], ring_, M, up=(0, 0, 1), closed=True)
    for k in range(11):
        x = -0.95 + k * 0.19; h = math.sqrt(q * q - x * x) - 0.01; b_ = 0.10 if k == 7 else 0.0; rod((x, -h, 0), (x + b_, 0.1, 0.03 if b_ else 0), 0.013, M, low=5); rod((x + b_, 0.1, 0.03 if b_ else 0), (x, h, 0), 0.013, M, low=5)
    for y in (-0.42, 0.42): h = math.sqrt(q * q - y * y); box((0, y, -0.004), (h * 2, 0.05, 0.012), M, 0.002); [bolt((-0.95 + k * 0.19, y, 0.012), (0, 0, 1), 0.010, M, low=True) for k in range(1, 10, 2)]
    for k in range(16): x = -0.8 + k * 0.106 + jit(0.03); y = -0.30 + jit(0.22); l = r(0.15, 0.5); tube([(x, y, 0.02), (x + jit(0.03), y - l * 0.5, 0.032), (x + jit(0.05), y - l, 0.016)], [0.006, 0.010, 0.002], H, low=3)
    for k in range(6): rod((r(-0.8, 0.5), -0.55 + jit(0.12), 0.03), (r(-0.4, 0.8), -0.42 + jit(0.14), 0.035), 0.007, wood((0.24, 0.19, 0.14), grey=0.4), low=4)


@model("lines", 260, 0.010, "y")
def shaft_grate():
    """The iron over a shaft, 0.98 square, its top a little proud of the ground: you see it from both sides."""
    M = iron((0.18, 0.17, 0.17), wear=0.4, rust=0.8, grime=0.8); [box((s * 0.465, 0.03, 0), (0.05, 0.06, 0.98), M, 0.004) for s in (-1, 1)]; [box((0, 0.03, s * 0.465), (0.88, 0.06, 0.05), M, 0.004) for s in (-1, 1)]
    [box((-0.40 + k * 0.0889, 0.034, 0), (0.022, 0.046, 0.88), M, 0.003) for k in range(10)]; [box((0, 0.020, z), (0.88, 0.02, 0.018), M, 0) for z in (-0.22, 0.22)]; C = concrete((0.50, 0.49, 0.47)); [box((s * 0.575, 0.0, 0), (0.17, 0.05, 1.32), C, 0.012, cuts=3) for s in (-1, 1)]; [box((0, 0.0, s * 0.575), (0.98, 0.05, 0.17), C, 0.012, cuts=3) for s in (-1, 1)]


@model("lines", 90, 0.014, "")
def stair_rail():
    """A handrail up the steps from the drains: from (0, -4.1, 3.1) to (0, 0, -4.1), 0.95 over them, on five posts; the third's gone."""
    M = paint((0.30, 0.31, 0.32), wear=0.8, rust=1.0, chips=0.8, dirt=0.9); y = lambda z: -4.1 + (3.1 - z) / 7.2 * 4.1; tube([(0, y(3.1) + 0.80, 3.35), (0, y(3.1) + 0.95, 3.1), (0, y(-1.0) + 0.95, -1.0), (0.03, y(-1.6) + 0.90, -1.6), (0, y(-4.1) + 0.95, -4.1), (0, 0.95, -4.5)], 0.022, M, bend=0.12, low=6)
    for k, z in enumerate((3.0, 1.3, -0.4, -2.2, -4.0)):
        if k == 2: continue
        rod((0, y(z) - 0.02, z), (0, y(z) + 0.95, z), 0.017, M, low=5); lathe([(0, 0.045), (0.010, 0.045), (0.014, 0.018)], M, (0, y(z), z), low=8)
    tube([(0, y(3.0) + 0.5, 3.0), (0, y(1.3) + 0.5, 1.3)], 0.012, M, low=4); tube([(0, y(-2.2) + 0.5, -2.2), (0, y(-4.0) + 0.5, -4.0)], 0.012, M, low=4)


@model("lines", 420, 0.012, "")
def switch_box():
    """An old switch on a pole: a slate board 0.46 by 0.66 in an iron case with its door hanging open, copper jaws, porcelain, fuses, and where the wires come in. Its back's at z = -0.10; the lever turns about (0, 0.02, 0.10)."""
    I = paint((0.24, 0.27, 0.26), wear=0.8, rust=0.9, chips=0.7, dirt=0.9); S_ = stone((0.17, 0.18, 0.20), 0.5, grime=0.6, veins=0.4, spots=0.2); C = metal("copper", grime=0.7); P = ceramic((0.84, 0.83, 0.78), 0.14, craze=0.6, chips=0.5, grime=0.7); K = rubber((0.05, 0.05, 0.055)); D = dull(0.6)
    box((0, 0, -0.095), (0.52, 0.74, 0.012), I, 0.003); [box((s * 0.256, 0, -0.03), (0.010, 0.74, 0.14), I, 0.003) for s in (-1, 1)]; [box((0, s * 0.366, -0.03), (0.52, 0.010, 0.14), I, 0.003) for s in (-1, 1)]; box((0, 0, -0.045), (0.46, 0.66, 0.030), S_, 0.005)
    box((0, 0.400, 0.00), (0.60, 0.014, 0.26), I, 0.004, tilt=(0.16, 0, 0))          # a bit of a roof
    with at((-0.258, 0, 0.042), -2.25, (0, 0.02)): box((0.255, 0, 0.004), (0.505, 0.72, 0.008), I, 0.003); [box((0.255, y, 0.010), (0.47, 0.018, 0.006), I, 0.002) for y in (-0.33, 0.33)]; tube([(0.47, -0.05, 0.010), (0.47, -0.05, 0.035), (0.47, 0.05, 0.035), (0.47, 0.05, 0.010)], 0.006, D, low=4); words("DANGER", 0.050, paint((0.72, 0.12, 0.09), wear=0.7), (0.255, 0.12, -0.0006), 0.0004, wide=1.0) if False else None
    for y in (-0.26, 0.26): [rod((s * 0.244, y + d, 0.036), (s * 0.244, y + d + 0.03, 0.036), 0.007, D, low=5) for s in (-1,) for d in (0,)]
    for s in (-1, 0, 1):                     # three ways in and three out: jaws above, hinges below
        x = s * 0.13
        for y in (0.20, 0.02): box((x, y, -0.022), (0.052, 0.060, 0.016), P, 0.005)
        for o in (-0.010, 0.010): box((x + o, 0.205, 0.016), (0.004, 0.050, 0.060), C, 0.001)
        for o in (-0.012, 0.012): box((x + o, 0.022, 0.050), (0.004, 0.030, 0.110), C, 0.001)
        rod((x - 0.018, 0.02, 0.10), (x + 0.018, 0.02, 0.10), 0.006, D, low=6); tube([(x, 0.23, -0.018), (x, 0.29, -0.012), (x * 1.1, 0.366, -0.010)], 0.007, C, bend=0.02, low=4)
        lathe([(0, 0.030), (0.012, 0.034), (0.020, 0.026), (0.075, 0.026), (0.083, 0.034), (0.095, 0.030)], P, (x, -0.235, 0.0), (0, 1, 0), low=9); [box((x, y, 0.0), (0.030, 0.014, 0.030), C, 0.002) for y in (-0.243, -0.133)]; tube([(x, -0.02, -0.015), (x, -0.07, -0.004), (x, -0.127, 0.0)], 0.006, C, bend=0.02, low=4); tube([(x, -0.250, 0), (x, -0.31, -0.012), (x * 1.1, -0.366, -0.010)], 0.007, C, bend=0.02, low=4)
    lathe([(0, 0.052), (0.020, 0.050), (0.026, 0.040), (0.030, 0.020), (0.070, 0.018), (0.090, 0.030)], D, (0, 0.366, -0.03), (0, 1, 0), low=9); tube([(0, 0.44, -0.03), (0.01, 0.60, -0.035), (-0.01, 0.80, -0.05)], 0.028, K, low=6); lathe([(0, 0.046), (0.05, 0.034)], D, (0, -0.366, -0.03), (0, -1, 0), low=8); tube([(0, -0.38, -0.03), (0.01, -0.60, -0.035)], 0.026, K, low=6)
    [bolt((x, y, -0.030), (0, 0, 1), 0.008, D) for x in (-0.205, 0.205) for y in (-0.30, 0.30)]; box((0.0, 0.302, -0.027), (0.16, 0.040, 0.003), metal("brass", grime=0.8), 0.001)
    for s in (-1, 1): box((0, s * 0.27, -0.115), (0.60, 0.035, 0.012), D, 0.003); [bolt((x, s * 0.27, -0.108), (0, 0, 1), 0.010, D) for x in (-0.278, 0.278)]


@model("lines", 420, 0.010, "")
def switch_lever():
    """What you throw: three copper blades joined by a bar, and a handle worn smooth. It turns about its origin; as it's made it stands straight up."""
    C = metal("copper", grime=0.5); W = wood((0.24, 0.13, 0.08), wear=0.9, varnish=0.7, grime=0.7); D = dull(0.4)
    for s in (-1, 0, 1): box((s * 0.13, 0.092, 0), (0.0050, 0.205, 0.026), C, 0.001); lathe([(-0.010, 0.013), (0.010, 0.013)], C, (s * 0.13, 0, 0), (1, 0, 0), low=8)
    box((0, 0.150, 0.026), (0.32, 0.026, 0.026), plastic((0.09, 0.06, 0.05), 0.3), 0.005); [bolt((s * 0.13, 0.150, 0.039), (0, 0, 1), 0.006, D) for s in (-1, 0, 1)]
    lathe([(0, 0.010), (0.045, 0.010), (0.050, 0.016), (0.075, 0.021), (0.115, 0.023), (0.150, 0.019), (0.166, 0.010), (0.169, 0.0)], W, (0, 0.150, 0.038), (0, 0.35, 0.94), low=9)


@model("lines", 330, 0.012, "")
def red_lamp():
    """A warning lamp in a cage, hung from a bracket off a pole behind it (z = -0.13). Its glass is about the origin, 0.075 out; light it by itself."""
    I = paint((0.16, 0.16, 0.17), wear=0.8, rust=0.9, dirt=0.9); G = plastic((0.72, 0.035, 0.02), 0.12, grime=0.35, dust=0.3)
    lathe([(-0.105, 0.0), (-0.098, 0.030), (-0.070, 0.058), (-0.020, 0.072), (0.035, 0.066), (0.055, 0.058)], G, low=12)
    lathe([(0.052, 0.070), (0.072, 0.090), (0.082, 0.150), (0.090, 0.152), (0.108, 0.080), (0.150, 0.052), (0.175, 0.024), (0.190, 0.0)], I, low=14)
    for k in range(6): a = k / 6 * TAU; tube([(math.cos(a) * 0.088, 0.060, math.sin(a) * 0.088), (math.cos(a) * 0.092, -0.02, math.sin(a) * 0.092), (math.cos(a) * 0.066, -0.095, math.sin(a) * 0.066), (math.cos(a) * 0.012, -0.128, math.sin(a) * 0.012)], 0.0035, I, bend=0.03, low=3)
    for y, q in ((-0.02, 0.0925), (-0.082, 0.075)): tube([(math.cos(a) * q, y, math.sin(a) * q) for a in np.linspace(0, TAU, 25)[:-1]], 0.003, I, closed=True, low=3)
    tube([(0, 0.175, 0), (0, 0.245, -0.02), (0, 0.250, -0.13)], 0.013, I, bend=0.05, low=6); box((0, 0.235, -0.128), (0.07, 0.15, 0.012), I, 0.003); [bolt((0, y, -0.121), (0, 0, 1), 0.008, I) for y in (0.185, 0.29)]; tube([(0.015, 0.21, -0.12), (0.03, 0.05, -0.15), (0.02, -0.3, -0.15)], 0.006, rubber(), bend=0.05, low=4)


@model("lines", 190, 0.014, "")
def snapped_top():
    """Where a pole broke, 0.27 out at y = 0: long splinters round one side, and the pale inside of it."""
    W = old(); L = wood((0.70, 0.52, 0.33), wear=0.5, varnish=0.0, grime=0.5, grey=0.15, knots=0.3); q = np.random.default_rng(8); n = 26
    lathe([(-0.35, 0.268), (0.0, 0.262), (0.02, 0.235), (0.03, 0.0)], W, low=10); lump((0.02, 0.02, 0.0), (0.42, 0.16, 0.42), L, seed=5, rough=0.5, chips=6, low_=None) if False else None
    for k in range(n * 2):
        a = q.uniform(0, TAU); d = 0.235 * math.sqrt(q.uniform(0.05, 1)); tall = (0.25 + 0.75 * max(math.cos(a - 0.7), 0) ** 1.4) * q.uniform(0.25, 1.0); x, z = math.cos(a) * d, math.sin(a) * d; w = q.uniform(0.018, 0.045); lx, lz = q.normal(0, 0.03, 2)
        rings([[(x + c * w * s + lx * t, -0.03 + tall * t, z + e * w * 0.55 * s + lz * t) for c, e in ((-1, -1), (1, -0.8), (0.9, 1), (-0.8, 0.9))][::-1] for t, s in ((0, 1.0), (0.55, 0.75), (0.85, 0.35), (1.0, 0.05))], W if d > 0.20 else L, smooth=20)
