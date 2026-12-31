"""Models: what's in the first seven stops."""
from model import *
from prints import art
YELLOW = (0.93, 0.70, 0.24)


def moulding(P, m, wide=0.018, high=0.010, z=1, closed=True):
    """A raised bead along P, on something that faces z (1 or -1)."""
    P = P if z > 0 else P[::-1]; sweep([(-wide / 2, 0), (wide / 2, 0), (wide * 0.40, high * 0.5), (wide * 0.12, high), (-wide * 0.22, high * 0.82), (-wide / 2, high * 0.30)], P, m, up=(0, 0, z), closed=closed, smooth=40)


@model("dream", 420, 0.010, "")
def pull_cord():
    """Hangs from its top, 2.42 long: two strands twisted, a knot, and a turned bead in the yellow that means yes."""
    C = cloth((0.80, 0.70, 0.56), 1.0, grime=0.5); Y = painted_wood(YELLOW, wear=0.7, rough=0.35, grime=0.6, under=(0.62, 0.44, 0.28)); B = metal("brass", grime=0.7); lathe([(0, 0), (0, 0.011), (-0.006, 0.0125), (-0.022, 0.008), (-0.026, 0)][::-1], B, low=8)
    if now.hi: [tube([(math.cos(y * 230 + s) * 0.0021, -0.02 - y, math.sin(y * 230 + s) * 0.0021) for y in np.linspace(0, 2.40, 900)], 0.0023, C, n=8) for s in (0, math.pi)]
    else: tube([(0, -0.02, 0), (0, -2.42, 0)], 0.0042, C, low=5, steps=1)
    lathe([(-2.412, 0.0), (-2.413, 0.006), (-2.420, 0.0085), (-2.428, 0.0065), (-2.430, 0.0)][::-1], C, low=8); lathe([(-2.426, 0.0), (-2.426, 0.0055), (-2.429, 0.0120), (-2.434, 0.0145), (-2.438, 0.0135), (-2.443, 0.0170), (-2.452, 0.0245), (-2.466, 0.0285), (-2.482, 0.0265), (-2.496, 0.0190), (-2.504, 0.0100), (-2.507, 0.0)][::-1], Y, low=14, smooth=55); lathe([(-2.506, 0.0), (-2.505, 0.0050), (-2.511, 0.0058), (-2.516, 0.0)][::-1], B, low=6)


@model("dream", 330, 0.014, "")
def yellow_door():
    """The way out: 0.98 by 1.98, a long round window in it. Its front's +z; so is its back, turned round."""
    Y = painted_wood(YELLOW, wear=0.55, rough=0.42, grime=0.6, under=(0.70, 0.52, 0.32), brush=0.8, crack=0.45); B = metal("brass", grime=0.8); R_ = rubber((0.13, 0.12, 0.12)); W = rrect(0, 1.38, 0.50, 0.92, 0.20, 8)
    plate(rrect(0, 1.0, 0.98, 1.98, 0.012, 2), (-0.024, 0.024), Y, holes=[W], bev=0.003)
    for s in (1, -1):
        with at((0, 0, 0), 0 if s > 0 else math.pi):
            moulding([(a, b, 0.0235) for a, b in rrect(0, 1.38, 0.545, 0.965, 0.222, 8)], B, 0.034, 0.012); tube([(x, y, 0.0225) for x, y in rrect(0, 1.38, 0.497, 0.917, 0.198, 8)], 0.0055, R_, closed=True, low=4)
            for x in (-0.215, 0.215): moulding([(a, b, 0.0235) for a, b in rrect(x, 0.565, 0.34, 0.50, 0.004, 2)], Y, 0.030, 0.013); plate(rrect(x, 0.565, 0.235, 0.395, 0.004, 2), (0.0235, 0.0305), Y, bev=0.006)
            plate(rrect(0, 0.140, 0.86, 0.205, 0.004, 2), (0.0238, 0.0252), B, bev=0.0006); plate(rrect(0.385 * s, 0.965, 0.070, 0.270, 0.012, 3), (0.0238, 0.0268), B, bev=0.001)
            lathe([(0, 0.024), (0.006, 0.023), (0.010, 0.011), (0.034, 0.010), (0.040, 0.020), (0.052, 0.029), (0.066, 0.028), (0.074, 0.016), (0.076, 0)], B, (0.385 * s, 0.985, 0.0262), (0, 0, 1), low=14)
            with fine():
                [screw((x, y, 0.0254), (0, 0, 1), 0.0045, B) for x in (-0.415, 0, 0.415) for y in (0.052, 0.228)]; hole((0.385 * s, 0.892, 0.0270), (0, 0, 1), 0.0055); box((0.385 * s, 0.880, 0.0268), (0.005, 0.020, 0.0014), hole_m()); [screw((math.cos(a) * 0.262 + 0, 1.38 + math.sin(a) * 0.30 + (0.175 if math.sin(a) > 0 else -0.175), 0.0345), (0, 0, 1), 0.0032, B) for a in np.arange(12) * TAU / 12 + 0.26 if abs(math.cos(a)) > 0.9]
    for y in (0.24, 1.0, 1.76): rod((-0.494, y - 0.055, 0.020), (-0.494, y + 0.055, 0.020), 0.0085, B, low=6); box((-0.4915, y, 0.0), (0.004, 0.105, 0.040), B, 0.001)


def ink(): return plastic((0.30, 0.27, 0.25), 0.9, dust=0, grime=0, scuff=0)


def hole_m(): return plastic((0.03, 0.03, 0.03), 0.9, dust=0)


@model("dream", 260, 0.014, "y")
def door_frame():
    """What that hangs in, where there's no wall to do it: 1.18 by 2.10, 0.14 deep. Painted where it stands."""
    W = painted_wood((0.94, 0.93, 0.90), wear=0.5, grime=0.7, crack=0.5); q = [(-0.590, 0), (-0.4955, 0), (-0.4955, 1.995), (0.4955, 1.995), (0.4955, 0), (0.590, 0), (0.590, 2.088), (-0.590, 2.088)]; plate(q, (-0.066, 0.066), W, bev=0.004)
    for z in (1, -1):
        P = [(-0.558, 0, 0.0655 * z), (-0.558, 2.056, 0.0655 * z), (0.558, 2.056, 0.0655 * z), (0.558, 0, 0.0655 * z)]; sweep([(-0.026, 0), (0.026, 0), (0.026, 0.004), (0.014, 0.010), (0.004, 0.0075), (-0.012, 0.014), (-0.026, 0.015)] if z > 0 else [(-0.026, 0), (0.026, 0), (0.026, 0.015), (0.012, 0.014), (-0.004, 0.0075), (-0.014, 0.010), (-0.026, 0.004)], P if z < 0 else P, W, up=(0, 0, z), smooth=35)
    for s in (-1, 1): box((s * 0.4900, 0.998, -0.034), (0.011, 1.985, 0.016), W, 0.002)
    box((0, 1.9895, -0.034), (0.99, 0.011, 0.016), W, 0.002); box((0, 0.006, 0), (0.99, 0.012, 0.13), metal("brass", grime=0.9), 0.004)
    with fine(): [box((s * 0.4952, y, 0.012), (0.004, 0.11, 0.05), metal("brass"), 0.001) for s, y in ((-1, 0.24), (-1, 1.0), (-1, 1.76), (1, 0.985))]


@model("dream", 175, 0.016, "y")
def sideboard():
    """3.40 long, 0.45 deep, 0.845 high: five doors, brass rings. Against a wall at z = 0. Painted where it stands."""
    W = painted_wood((0.93, 0.92, 0.90), wear=0.6, grime=0.7, crack=0.55); B = metal("brass", grime=0.9)
    box((0, 0.045, 0.205), (3.34, 0.090, 0.38), W, 0.004, cuts=4); box((0, 0.450, 0.210), (3.40, 0.725, 0.41), W, 0.006, cuts=8, puff=wob(3, 0.5, 0.003)); box((0, 0.829, 0.228), (3.48, 0.032, 0.484), W, 0.010, cuts=10, segs=4, puff=wob(8, 0.6, 0.004)); sweep([(0, 0), (0.016, 0), (0.012, 0.012), (0.004, 0.020), (0, 0.022)][::-1], [(-1.7005, 0.812, 0.0), (-1.7005, 0.812, 0.4155), (1.7005, 0.812, 0.4155), (1.7005, 0.812, 0.0)], W, up=(0, -1, 0)); sweep([(0, 0), (0.012, 0), (0.010, 0.012), (0, 0.020)], [(1.7005, 0.090, 0.0), (1.7005, 0.090, 0.4155), (-1.7005, 0.090, 0.4155), (-1.7005, 0.090, 0.0)], W, up=(0, 1, 0)) if now.hi else None
    for i in range(5):
        x = -1.36 + i * 0.68; o = 0.4155 + [0, 0.002, 0, 0.004, 0.001][i]
        for a, b, w, h in ((-0.268, 0, 0.074, 0.640), (0.268, 0, 0.074, 0.640), (0, 0.279, 0.464, 0.082), (0, -0.279, 0.464, 0.082)): box((x + a, 0.455 + b, o + 0.010), (w, h, 0.024), W, 0.003, cuts=2)
        box((x, 0.455, o + 0.002), (0.47, 0.48, 0.010), W, 0.0); plate(rrect(x, 0.455, 0.370, 0.384, 0.003, 1), (o + 0.005, o + 0.015), W, bev=0.007); moulding([(a, b, o + 0.007) for a, b in rrect(x, 0.455, 0.450, 0.464, 0.003, 1)], W, 0.020, 0.012); s = 1 if i % 2 else -1; e = x + s * 0.268; lathe([(0, 0.016), (0.003, 0.016), (0.006, 0.007), (0.014, 0.007), (0.017, 0.010), (0.019, 0)], B, (e, 0.520, o + 0.022), (0, 0, 1), low=10); tube([(e + math.sin(a) * 0.019, 0.503 - math.cos(a) * 0.019 + 0.0, o + 0.034 + 0.003 * math.cos(a)) for a in np.linspace(0, TAU, 25 if now.hi else 11)[:-1]], 0.0028, B, closed=True, low=4)
        for k in (-0.2, 0.2): rod((x - s * 0.309, 0.455 + k - 0.03, o + 0.016), (x - s * 0.309, 0.455 + k + 0.03, o + 0.016), 0.0062, B, low=5)


@model("dream", 210, 0.018, "y")
def lounger():
    """1.92 long, 0.68 wide: teak, a mattress, its back up, a towel rolled under your neck. Its head's at -z."""
    W = wood((0.62, 0.42, 0.26), varnish=0.3, wear=0.7, grime=0.5, grey=0.15); C = cloth((0.94, 0.91, 0.86), 1.0, grime=0.35, worn=0.3); P = cloth((0.86, 0.80, 0.72), 0.8); B = metal("brass", grime=0.7)
    for s in (-1, 1): box((s * 0.314, 0.196, 0.0), (0.036, 0.074, 1.90), W, 0.007, cuts=6, puff=wob(3 + s, 0.6, 0.003)); [box((s * 0.300, 0.098, z), (0.056, 0.196, 0.062), W, 0.007, taper=(0.86, 0.86)) for z in (-0.76, 0.78)]
    for z in (-0.932, 0.932): box((0, 0.196, z), (0.60, 0.074, 0.034), W, 0.006)
    if now.hi: [box((0, 0.226, z), (0.592, 0.018, 0.066), W, 0.004) for z in np.arange(-0.17, 0.92, 0.084)]
    else: box((0, 0.226, 0.36), (0.592, 0.018, 1.10), W, 0)
    dip = lambda Q: np.stack([np.zeros(len(Q)), -0.018 * np.exp(-((Q[:, 2] - 0.05) / 0.26) ** 2) * np.exp(-(Q[:, 0] / 0.22) ** 2) * (Q[:, 1] > 0.28), np.zeros(len(Q))], 1); w = wob(5, 0.22, 0.007); cushion((0, 0.290, 0.350), (0.62, 0.112, 1.14), C, 0.30, P, n=20, low=6, sag=lambda Q: w(Q) + dip(Q))
    with at((0, 0.250, -0.220), 0.0, (0.663, 0)):
        [box((s * 0.285, -0.010, -0.42), (0.034, 0.034, 0.86), W, 0.005) for s in (-1, 1)]; [box((0, 0.004, z), (0.56, 0.016, 0.066), W, 0.004) for z in (np.arange(-0.82, -0.02, 0.084) if now.hi else (-0.80, -0.55, -0.30, -0.06))]; cushion((0, 0.072, -0.425), (0.62, 0.112, 0.85), C, 0.32, P, n=18, low=5, sag=wob(8, 0.22, 0.007)); lathe([(0, 0.02), (0.004, 0.055), (0.44, 0.055), (0.444, 0.02)], cloth((0.70, 0.80, 0.80), 1.6, grime=0.2), (-0.222, 0.165, -0.700), (1, 0, 0), low=12, smooth=60, puff=wob(4, 0.12, 0.008))
        [tube([(s * 0.12, 0.150, -0.700), (s * 0.12, 0.10, -0.860), (s * 0.12, 0.018, -0.862)], 0.006, P, bend=0.03, low=4) for s in (-1, 1)]
    for s in (-1, 1): rod((s * 0.262, 0.215, -0.700), (s * 0.262, 0.545, -0.640), 0.013, W, low=6); [bolt((s * 0.333, 0.196, z), (s, 0, 0), 0.010, B, low=False) for z in (-0.76, -0.22, 0.78)]


@model("dream", 300, 0.012, "y")
def side_table():
    """Turned: 0.38 across, 0.385 high; somebody's glass has stood on it."""
    W = wood((0.58, 0.38, 0.23), varnish=0.5, wear=0.6); lathe([(0, 0), (0, 0.135), (0.012, 0.140), (0.026, 0.132), (0.036, 0.085), (0.060, 0.044), (0.120, 0.034), (0.180, 0.046), (0.215, 0.034), (0.300, 0.036), (0.335, 0.062), (0.352, 0.110)], W, low=14, smooth=45); lathe([(0.350, 0.0), (0.350, 0.178), (0.356, 0.190), (0.374, 0.192), (0.382, 0.186), (0.384, 0.0)], W, low=22, smooth=40)
    with fine(): [lathe([(0.3838, k), (0.3846, k), (0.3846, k + 0.0016), (0.3838, k + 0.0016)][::-1], wood((0.34, 0.21, 0.13)), c, n=40) for k, c in ((0.032, (0.07, 0, 0.06)), (0.031, (0.05, 0, 0.09)))]


@model("dream", 420, 0.008, "y")
def candle_glass():
    """In a tumbler: 0.075 across, 0.095 high."""
    G = ceramic((0.95, 0.94, 0.92), rough=0.10, craze=0.0, grime=0.2, chips=0.0); lathe([(0, 0), (0, 0.030), (0.004, 0.0335), (0.090, 0.0375), (0.095, 0.0368), (0.095, 0.0345), (0.080, 0.0335), (0.066, 0.0325)], G, low=14); lathe([(0.066, 0.0), (0.0655, 0.012), (0.067, 0.026), (0.070, 0.0328)][::-1], plastic((0.96, 0.90, 0.78), 0.35), low=12, smooth=80); tube([(0, 0.063, 0), (0.001, 0.074, 0.001), (0.004, 0.081, 0.001)], 0.0011, ink(), low=3)


@model("dream", 170, 0.020, "y")
def daybed():
    """2.76 by 1.36, low: a wide mattress, two bolsters, four pillows, a throw over one end. Its front's +z."""
    W = wood((0.60, 0.40, 0.25), varnish=0.3, wear=0.7); C = cloth((0.95, 0.92, 0.88), 1.0, grime=0.3); P = cloth((0.86, 0.80, 0.72), 0.8); Q_ = cloth((0.90, 0.78, 0.72), 1.0, grime=0.25); T = cloth((0.78, 0.60, 0.50), 1.8, second=(0.90, 0.82, 0.72), how="stripes")
    box((0, 0.045, 0), (2.46, 0.09, 1.08), W, 0.004); [box((0, 0.132, s * 0.652), (2.76, 0.092, 0.050), W, 0.010, cuts=6) for s in (-1, 1)]; [box((s * 1.355, 0.132, 0), (0.050, 0.092, 1.256), W, 0.010, cuts=4) for s in (-1, 1)]; box((0, 0.160, 0), (2.66, 0.016, 1.26), W, 0, faces="Y")
    sit = wob(5, 0.35, 0.010); dent = lambda Q: np.stack([0 * Q[:, 0], -0.028 * (np.exp(-((Q[:, 0] - 0.35) / 0.30) ** 2 - ((Q[:, 2] - 0.15) / 0.28) ** 2) + 0.7 * np.exp(-((Q[:, 0] + 0.55) / 0.26) ** 2 - ((Q[:, 2] - 0.22) / 0.24) ** 2)) * (Q[:, 1] > 0.30), 0 * Q[:, 0]], 1); cushion((0, 0.290, 0.0), (2.66, 0.225, 1.27), C, 0.18, P, n=26, low=9, sag=lambda Q: sit(Q) + dent(Q))
    for s in (-1, 1):
        lathe([(0, 0.02), (0.006, 0.125), (0.02, 0.134), (0.98, 0.134), (0.994, 0.125), (1.0, 0.02)], C, (s * 1.155, 0.520, -0.565), (0, 0, 1), low=14, smooth=50, puff=wob(6 + s, 0.25, 0.010)); [tube([(s * 1.155 + math.cos(a) * 0.129, 0.520 + math.sin(a) * 0.129, z) for a in np.linspace(0, TAU, 33 if now.hi else 13)[:-1]], 0.005, P, closed=True, low=3) for z in (-0.553, 0.423)]
        cushion((s * 0.52, 0.610, -0.455), (1.00, 0.48, 0.215), C, 0.62, P, tilt=(-0.14, 0, 0), n=16, low=6, sag=wob(8 + s, 0.16, 0.012)); cushion((s * 0.800, 0.575, -0.225), (0.48, 0.42, 0.155), Q_, 0.9, P, tilt=(-0.36, 0, s * 0.10), turn=-s * 0.40, n=14, low=6, sag=wob(12 + s, 0.12, 0.010))
    n = (40, 60) if now.hi else (7, 12)          # the throw: over the front, down, and along the floor of the bed
    def f(u, v): x = -0.98 + (u - 0.5) * 0.62 + 0.03 * np.sin(v * 5 + 1); d = 0.02 + v * 1.02; top = 0.4185 - 0.0 * u; z = np.where(d < 0.62, 0.640 + 0.014 - 0.0 * d, 0) * 0 + np.where(d < 0.26, 0.652 + 0.012 * np.sin(u * 21 + d * 4) * (0.30 - d) * 4, 0.652 - (d - 0.26)); y = np.where(d < 0.26, 0.150 + d, 0.4165 + 0.006 * np.sin(u * 16 + v * 9) + 0.004 * np.sin(v * 31)); return x, y, z
    sheet(f, *n, T, low=n, two=True, solid=0.006)


@model("dream", 200, 0.016, "y")
def big_tub():
    """0.68 across, 0.44 high, glazed; earth."""
    C = ceramic((0.90, 0.87, 0.82), rough=0.35, craze=0.6, grime=0.6, chips=0.3); lathe([(0, 0), (0, 0.255), (0.012, 0.270), (0.10, 0.322), (0.24, 0.344), (0.385, 0.336), (0.400, 0.350), (0.434, 0.352), (0.442, 0.340), (0.440, 0.318), (0.400, 0.312), (0.36, 0.306)], C, low=22, smooth=45, puff=wob(3, 0.5, 0.006)); lathe([(0.375, 0.312), (0.392, 0.20), (0.398, 0.0)], stone((0.24, 0.17, 0.12), 1.0, spots=1.0), low=14, puff=wob(9, 0.08, 0.014))


@model("dream", 230, 0.014, "y")
def rib_lantern():
    """Ribs of glass between two brass rounds, a candle inside: 0.45 across, 0.62 high."""
    G = ceramic((0.93, 0.94, 0.93), rough=0.08, craze=0.0, grime=0.3, chips=0.0); B = metal("brass", grime=0.6); n = 26
    for y in (0.004, 0.594): lathe([(y, 0.150), (y, 0.226), (y + 0.004, 0.230), (y + 0.018, 0.230), (y + 0.022, 0.226), (y + 0.022, 0.150)], B, low=26, smooth=30)
    lathe([(0.006, 0), (0.006, 0.16)][::-1], B, low=14); lathe([(0.020, 0.16), (0.020, 0)], B, low=14)
    for a in np.arange(n) / n * TAU: rod((math.cos(a) * 0.204, 0.024, math.sin(a) * 0.204), (math.cos(a) * 0.204, 0.596, math.sin(a) * 0.204), 0.0125, G, low=5, n=14)
    lathe([(0.020, 0.052), (0.262, 0.050), (0.272, 0.044), (0.270, 0.030), (0.262, 0)], plastic((0.95, 0.90, 0.80), 0.4), low=12, smooth=50, puff=wob(3, 0.08, 0.004)); tube([(0, 0.26, 0), (0.002, 0.285, 0)], 0.0016, ink(), low=3)
    [rod((math.cos(a) * 0.218, 0.010, math.sin(a) * 0.218), (math.cos(a) * 0.218, -0.002, math.sin(a) * 0.218), 0.012, B, low=6) for a in (0.4, 2.5, 4.6)]; tube(spline([(-0.2, 0.612, 0), (-0.19, 0.70, 0), (0, 0.775, 0), (0.19, 0.70, 0), (0.2, 0.612, 0)], 18 if now.hi else 9), 0.005, B, low=5)


@model("dream", 330, 0.012, "")
def steel_chair():
    """From a waiting room: bent tube, green seat and back, arms. Its front's +z."""
    M = metal("steel", grime=0.7, rust=0.15); G = leather((0.09, 0.34, 0.28), wear=0.6, rough=0.38, crease=0.5, fine_=0.7); K = rubber()
    cushion((0, 0.445, 0.0), (0.50, 0.090, 0.48), G, 0.32, G, n=14, low=5, sag=lambda Q, w=wob(3, 0.14, 0.004): w(Q) + np.stack([0 * Q[:, 0], -0.012 * np.exp(-(Q[:, 0] / 0.13) ** 2 - ((Q[:, 2]) / 0.13) ** 2) * (Q[:, 1] > 0.45), 0 * Q[:, 0]], 1)); cushion((0, 0.805, -0.238), (0.46, 0.36, 0.065), G, 0.35, G, tilt=(-0.10, 0, 0), n=12, low=5, sag=wob(5, 0.14, 0.004)); box((0, 0.392, 0), (0.46, 0.014, 0.44), wood((0.55, 0.42, 0.30)), 0.003)
    for s in (-1, 1):
        x = s * 0.275; tube([(x, 0.012, 0.230), (x, 0.655, 0.200), (x, 0.665, -0.100), (x * 0.93, 0.620, -0.240)], 0.0125, M, bend=0.07, low=8); tube([(x * 0.9, 0.012, -0.300), (x * 0.9, 0.420, -0.215), (x * 0.86, 0.970, -0.275)], 0.0125, M, bend=0.10, low=8); box((x, 0.681, 0.050), (0.050, 0.024, 0.260), plastic((0.12, 0.11, 0.12), 0.5, scuff=1.0), 0.010, segs=4); tube([(x, 0.385, 0.214), (x * 0.9, 0.385, -0.218)], 0.0095, M, low=6)
        for z, e in ((0.231, x), (-0.303, x * 0.9)): lathe([(0, 0.0), (0, 0.019), (0.014, 0.018), (0.032, 0.0145), (0.034, 0.0125)], K, (e, 0, z), low=8)
        with fine(): [bolt((x * 0.80, 0.80 + d, -0.276), (0, 0.1, -1), 0.007) for d in (-0.08, 0.08)]
    for z, e in ((0.214, 0.275), (-0.218, 0.250)): tube([(-e, 0.385, z), (e, 0.385, z)], 0.0095, M, low=6)


@model("dream", 150, 0.014, "")
def tube_light():
    """A batten and its bare tube, against a ceiling at y = 0: 2.44 along x."""
    P = paint((0.92, 0.91, 0.89), wear=0.3, dirt=0.7, dust=0.4); box((0, -0.026, 0), (2.44, 0.052, 0.072), P, 0.004, cuts=6, taper=None); [box((s * 1.196, -0.066, 0), (0.032, 0.084, 0.044), plastic((0.90, 0.88, 0.82), 0.4), 0.005) for s in (-1, 1)]; rod((-1.180, -0.086, 0), (1.180, -0.086, 0), 0.0185, ceramic((0.96, 0.96, 0.94), rough=0.2, craze=0.0, grime=0.2, chips=0.0), low=10); [rod((s * 1.150, -0.086, 0), (s * 1.182, -0.086, 0), 0.0192, metal("steel"), low=10) for s in (-1, 1)]
    with fine(): [screw((x, -0.0525, 0), (0, -1, 0), 0.005) for x in (-0.8, 0.0, 0.8)]; box((0.35, -0.0525, 0), (0.12, 0.001, 0.03), card((0.86, 0.84, 0.78)), 0.0002)


@model("dream", 170, 0.018, "")
def long_radiator():
    """2.0 long, twenty-two ribs, on feet: against a wall at z = 0. Its pipe goes down at +x."""
    P = paint((0.93, 0.92, 0.89), wear=0.5, chips=0.6, dirt=0.8, rust=0.5); B = metal("brass", grime=0.8)
    for k in range(22):
        x = -0.945 + k * 0.090
        for z in (0.080, 0.160): lathe([(0.205, 0.012), (0.215, 0.026), (0.250, 0.030), (0.300, 0.024), (0.700, 0.024), (0.750, 0.030), (0.785, 0.027), (0.798, 0.012)], P, (x, 0, z), low=7, n=20, smooth=60)
        for y in (0.245, 0.755): box((x, y, 0.120), (0.052, 0.074, 0.13), P, 0.024, segs=4)
    for y in (0.245, 0.755): rod((-0.985, y, 0.120), (0.985, y, 0.120), 0.029, P, low=8, n=20); [lathe([(0, 0.034), (0.010, 0.034), (0.013, 0.018), (0.026, 0.018)], P, (s * 0.975, y, 0.120), (s, 0, 0), low=6, n=6) for s in (-1, 1)]
    for x in (-0.675, 0.675): box((x, 0.105, 0.120), (0.046, 0.21, 0.150), P, 0.012, taper=None, puff=lambda Q: np.stack([0 * Q[:, 0], 0 * Q[:, 0], (Q[:, 2] - 0.12) * 0.25 * np.clip(1 - Q[:, 1] / 0.09, 0, 1)], 1), cuts=4)
    tube([(0.985, 0.245, 0.120), (1.075, 0.245, 0.120), (1.075, 0.0, 0.120)], 0.013, P, bend=0.02, low=7); lathe([(0, 0.022), (0.04, 0.022), (0.044, 0.014), (0.060, 0.014), (0.062, 0.027), (0.090, 0.025), (0.094, 0)], B, (1.075, 0.225, 0.120), low=8, n=24); lathe([(0, 0.030), (0.006, 0.028), (0.010, 0.014)], P, (1.075, 0, 0.120), low=10); lathe([(0, 0.008), (0.018, 0.008), (0.020, 0.005)], B, (-0.990, 0.755, 0.120), (-1, 0, 0), low=6)
    [box((x, 0.66, 0.030), (0.03, 0.05, 0.060), P, 0.004) for x in (-0.675, 0.675)]


@model("dream", 420, 0.008, "z")
def socket():
    """On a wall at z = 0: 0.09 by 0.14."""
    P = plastic((0.93, 0.91, 0.86), 0.3, grime=0.6); box((0, 0, 0.005), (0.088, 0.136, 0.010), P, 0.004); [plate(ring(0, y, 0.0215, 24), (0.009, 0.0125), P, bev=0.001) for y in (-0.030, 0.030)]
    with fine(): [box((x, y + 0.004, 0.0127), (0.0032, 0.011, 0.0006), hole_m(), 0) for x in (-0.0075, 0.0075) for y in (-0.030, 0.030)]; [hole((0, y - 0.011, 0.0126), (0, 0, 1), 0.0030) for y in (-0.030, 0.030)]; screw((0, 0, 0.0102), (0, 0, 1), 0.0036)


@model("dream", 300, 0.012, "y")
def tea_table():
    """Three legs, a round top with a lip: 0.55 across, 0.445 high."""
    W = wood((0.58, 0.40, 0.26), varnish=0.45, wear=0.6); lathe([(0.412, 0), (0.412, 0.255), (0.420, 0.270), (0.438, 0.276), (0.446, 0.272), (0.447, 0.258), (0.4425, 0.254), (0.4425, 0)], W, low=26, smooth=40)
    for k in range(3): t = TAU * k / 3 + 0.5; c, s = math.cos(t), math.sin(t); rod((c * 0.12, 0.418, s * 0.12), (c * 0.24, 0.0, s * 0.24), 0.0165, W, 0.0115, low=8); u = t + TAU / 3; rod((c * 0.180, 0.21, s * 0.180), (math.cos(u) * 0.180, 0.21, math.sin(u) * 0.180), 0.0075, W, low=6)
    lathe([(0.398, 0.0), (0.398, 0.150), (0.414, 0.155)], W, low=12)


@coat
def bark(col=(0.40, 0.29, 0.25)):
    """A cherry's: a dark satin red-brown, with pale short lines across it, splitting into plates low down."""
    g = Graph("bark"); c = lin(col); big = g.noise(3.0, 6, 0.6, v=g.pos); med = g.noise(22.0, 7, 0.66, v=g.pos); tiny = g.noise(140.0, 5, 0.7, v=g.pos); up = g.parts(g.pos)[2]
    line = g.step(0.60, 0.70, g.noise(1.0, 4, 0.55, v=g.loc, by=(64.0, 9.0, 1.0))) * g.step(0.40, 0.56, g.noise(1.0, 3, 0.5, v=g.loc, by=(9.0, 5.0, 1.0))); band = g.noise(1.0, 5, 0.6, v=g.loc, by=(30.0, 2.2, 1.0))
    old = g.step(1.25, 0.15, up); split = (1.0 - g.step(0.0, 0.055, g.f("ABSOLUTE", g.noise(1.0, 7, 0.66, v=g.loc, by=(5.0, 17.0, 1.0), bend=0.8) - 0.5))) * (0.35 + old * 0.65)
    cc = g.mix(tuple(c * 0.62), tuple(np.minimum(c * 1.45, 1)), g.step(0.30, 0.72, big * 0.4 + med * 0.35 + band * 0.25)); cc = g.mix(cc, tuple(lin((0.63, 0.53, 0.46))), line * 0.75); cc = g.mix(cc, tuple(c * 0.20), split * 0.85); cc = g.mix(cc, tuple(lin((0.52, 0.51, 0.47))), g.step(0.56, 0.72, g.noise(9.0, 6, 0.66, v=g.pos)) * 0.5)
    green = g.step(0.50, 0.66, g.noise(12.0, 6, 0.68, v=g.pos) * 0.7 + old * 0.24); cc = g.mix(cc, tuple(lin((0.36, 0.38, 0.17))), green * 0.55)
    h = (med - 0.5) * 0.005 + (band - 0.5) * 0.004 + line * 0.0016 - split * 0.0075 + (tiny - 0.5) * 0.0014
    return g.done(cc, 0.72 + (med - 0.5) * 0.3 + split * 0.15, 0.0, h, 0.35, 0.0)


@model("dream", 190, 0.020, "")
def cherry():
    """The tree on the terrace, without its blossom (tools/bake/cherry.py). Its foot's at the origin. (Third shape: say so here when it changes, or the old one's kept.)"""
    from cherry import limbs, skin
    for i, (P, R, deep) in enumerate(limbs()[0]): rings(skin(P, R, deep, [80, 40, 20, 12][deep] if now.hi else [16, 9, 6, 3][deep], now.hi, i), bark(), smooth=80)
