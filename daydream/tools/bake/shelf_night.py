"""What's in the last places, in the dark: a torch, a ball, chains."""
from model import *


@model("night", 900, 0.006, "")
def torch():
    """Somebody's torch: 0.215 long, lying along z with its light at +z. Rubber over tin, a chipped yellow collar."""
    K = rubber((0.055, 0.058, 0.062), 0.62, dust=0.5, grime=0.6); Y = paint((0.86, 0.62, 0.12), wear=0.7, chips=0.8, dirt=0.7); M = metal("steel", rough=0.32, grime=0.7, rust=0.15); G = plastic((0.98, 0.95, 0.84), 0.10, grime=0.2, scuff=0.4)
    lathe([(-0.108, 0.0), (-0.108, 0.010), (-0.105, 0.0150), (-0.090, 0.0165), (0.030, 0.0165), (0.046, 0.0190), (0.050, 0.0190)], K, (0, 0.0, 0), (0, 0, 1), low=16)
    lathe([(0.049, 0.0195), (0.052, 0.0215), (0.060, 0.0215), (0.063, 0.0200)], Y, (0, 0, 0), (0, 0, 1), low=16)
    lathe([(0.062, 0.0205), (0.078, 0.0265), (0.098, 0.0290), (0.106, 0.0290), (0.107, 0.0262), (0.100, 0.0255)], K, (0, 0, 0), (0, 0, 1), low=18); lathe([(0.1005, 0.0258), (0.0985, 0.020), (0.0980, 0.0)], G, (0, 0, 0), (0, 0, 1), low=18)
    box((0, 0.0175, 0.022), (0.011, 0.006, 0.024), Y, 0.002); tube([(0, 0.004, -0.106), (0.010, 0.0, -0.122), (0.004, -0.010, -0.136), (-0.012, -0.012, -0.124), (0, 0.0, -0.106)], 0.0016, cloth((0.20, 0.20, 0.21), 0.6), low=4)
    if now.hi:
        for k in range(14): a = k / 14 * TAU; rod((math.cos(a) * 0.0168, math.sin(a) * 0.0168, -0.086), (math.cos(a) * 0.0168, math.sin(a) * 0.0168, 0.004), 0.0012, K, n=8)
        for k in range(10): a = k / 10 * TAU; rod((math.cos(a) * 0.0292, math.sin(a) * 0.0292, 0.080), (math.cos(a) * 0.0296, math.sin(a) * 0.0296, 0.102), 0.0011, K, n=8)
        for k in range(3): rod((-0.004, 0.0208, 0.014 + k * 0.008), (0.004, 0.0208, 0.014 + k * 0.008), 0.0008, K, n=6)


@model("night", 260, 0.012, "")
def beach_ball():
    """Blown up a while ago: 0.60 across, blue, six pieces and a valve. Round its own middle."""
    B = plastic((0.10, 0.27, 0.62), 0.20, grime=0.5, dust=0.15, scuff=0.7); W = plastic((0.86, 0.89, 0.90), 0.24, grime=0.7, dust=0.15, scuff=0.7); q = 0.30; f = lambda a: q * (1 - 0.012 * math.cos(a * 2))
    lathe([(-math.cos(a) * f(a), math.sin(a) * f(a)) for a in np.linspace(0.0, math.pi, 25 if now.hi else 15)], B, low=22, n=64, smooth=180)
    if now.hi:
        for k in range(6): a = k / 6 * TAU; tube([(math.cos(a) * math.sin(b) * (q - 0.0002), -math.cos(b) * q, math.sin(a) * math.sin(b) * (q - 0.0002)) for b in np.linspace(0.16, math.pi - 0.16, 40)], 0.0022, B, n=6)
        for s in (-1, 1): lathe([(s * (q - 0.0065), 0.052), (s * (q - 0.0028), 0.046), (s * (q + 0.0002), 0.030), (s * (q + 0.0004), 0.0)][::s], W, low=12)
    lathe([(q - 0.002, 0.010), (q + 0.006, 0.0095), (q + 0.0085, 0.007), (q + 0.0085, 0.0)], W, low=10)


def _links(y0, n, m):
    """Links, each turned from the last; hangs down from y0. -> where it's got to"""
    for k in range(n):
        y = y0 - k * 0.050; t = k * math.pi / 2; c, s = math.cos(t), math.sin(t); P = [(0.0120 * c, 0.018, 0.0120 * s), (0.0120 * c, -0.018, 0.0120 * s), (0.0075 * c, -0.030, 0.0075 * s), (-0.0075 * c, -0.030, -0.0075 * s), (-0.0120 * c, -0.018, -0.0120 * s), (-0.0120 * c, 0.018, -0.0120 * s), (-0.0075 * c, 0.030, -0.0075 * s), (0.0075 * c, 0.030, 0.0075 * s)]
        tube([(a, y + b - 0.030, d) for a, b, d in P], 0.0046, m, closed=True, low=4, n=9)
    return y0 - n * 0.050


@model("night", 620, 0.008, "")
def drain_chain():
    """The end you pull: a metre of chain down to a ring wrapped in rag. The middle of the ring's at y = 0."""
    M = galv(rust=0.75, grime=0.8); R_ = cloth((0.62, 0.20, 0.15), 1.0, grime=0.8, worn=0.8); _links(1.0, 18, M); t = np.linspace(0, TAU, 33 if now.hi else 17)[:-1]; tube([(math.sin(a) * 0.080, math.cos(a) * 0.080, 0.0) for a in t], 0.0085, M, closed=True, low=6)
    t = np.linspace(1.9, 4.4, 30 if now.hi else 12); tube([(math.sin(a) * 0.080, math.cos(a) * 0.080, 0.0) for a in t], [0.0125 + 0.0022 * math.sin(k * 2.2) for k in range(len(t))], R_, low=7); tube([(-0.02, -0.088, 0.006), (-0.030, -0.13, 0.012), (-0.022, -0.175, 0.006)], [0.007, 0.010, 0.004], R_, low=5, flat=2.0); tube([(0, 0.080, 0), (0, 0.102, 0)], 0.008, M, low=6, steps=1)


@model("night", 420, 0.008, "")
def chain_length():
    """Half a metre more of it, from y = 0.5 down to 0."""
    _links(0.5, 10, galv(rust=0.75, grime=0.8))


@model("night", 420, 0.008, "")
def downlight():
    """Let into a ceiling at y = 0: a steel ring, a cone, a bulb you can nearly see. 0.36 across."""
    M = metal("steel", rough=0.36, grime=0.8, rust=0.35); W = paint((0.90, 0.92, 0.90), wear=0.4, dirt=0.8, rust=0.4); lathe([(0.0, 0.180), (-0.007, 0.179), (-0.010, 0.170), (-0.008, 0.146), (0.0, 0.142)][::-1], M, low=24, n=48); lathe([(0.0, 0.143), (0.060, 0.110), (0.075, 0.060), (0.075, 0.0)], W, low=20, n=48)
    lathe([(0.012, 0.0), (0.016, 0.030), (0.034, 0.045), (0.060, 0.034), (0.075, 0.018)], plastic((0.97, 0.98, 0.95), 0.2, grime=0.3), low=12); [screw((math.cos(a) * 0.160, -0.0098, math.sin(a) * 0.160), (0, -1, 0), 0.0055, M) for a in (0.4, 2.5, 4.6)]


@model("night", 330, 0.010, "z")
def wall_drain():
    """An iron grating in a wall at z = 0: 0.70 by 0.50, with what's hung on it since."""
    M = iron((0.20, 0.19, 0.18), wear=0.2, rust=0.85, grime=0.8); [box((x, 0, 0.012), (0.035, 0.50, 0.024), M, 0.004) for x in (-0.3325, 0.3325)]; [box((0, y, 0.012), (0.70, 0.035, 0.024), M, 0.004) for y in (-0.2325, 0.2325)]
    [box((-0.28 + k * 0.07, 0, 0.010), (0.014, 0.45, 0.014), M, 0.003, tilt=(0, 0, 0.02 * math.sin(k * 3))) for k in range(9)]; box((0, 0, -0.004), (0.64, 0.44, 0.004), rubber((0.02, 0.02, 0.02)), 0.0); [bolt((x, y, 0.024), (0, 0, 1), 0.009, M, low=True) for x in (-0.3325, 0.3325) for y in (-0.2325, 0.2325)]
    H = cloth((0.10, 0.12, 0.09), 0.5, grime=0.9)
    for k in range(7): x = -0.24 + k * 0.078 + jit(0.01); l = r(0.10, 0.34); tube([(x, -0.10 + jit(0.05), 0.022), (x + jit(0.012), -0.10 - l * 0.5, 0.026), (x + jit(0.02), -0.10 - l, 0.020)], [0.004, 0.006, 0.0015], H, low=3)


def float_(c):
    """One of a lane's floats, threaded on a line along x: 0.15 long, 0.14 across, ribbed like a wheel, chewed by years of hands."""
    M = plastic(c, 0.34, grime=0.9, dust=0.1, scuff=1.0); lathe([(-0.072, 0.012), (-0.072, 0.030), (-0.060, 0.036), (-0.056, 0.064), (-0.046, 0.071), (-0.030, 0.071), (-0.022, 0.060), (-0.013, 0.050), (0.013, 0.050), (0.022, 0.060), (0.030, 0.071), (0.046, 0.071), (0.056, 0.064), (0.060, 0.036), (0.072, 0.030), (0.072, 0.012)], M, (0, 0, 0), (1, 0, 0), low=9, n=40)
    for k in range(6):
        a = (k + 0.5) / 6 * TAU; box((0, math.cos(a) * 0.056, math.sin(a) * 0.056), (0.046, 0.020, 0.008), M, 0.002, tilt=(a, 0, 0)) if now.hi else None


@model("night", 300, 0.010, "")
def lane_float_a(): float_((0.78, 0.30, 0.12))


@model("night", 300, 0.010, "")
def lane_float_b(): float_((0.80, 0.80, 0.72))


@model("night", 300, 0.010, "")
def lane_lamp():
    """A bigger float with a lamp on it, in a little cage: the water's at y = 0, its light at y = 0.175."""
    M = plastic((0.84, 0.62, 0.16), 0.36, grime=0.9, scuff=1.0); G = plastic((1.0, 0.93, 0.74), 0.15, grime=0.3); W = galv(rust=0.6, grime=0.7)
    lathe([(-0.085, 0.0), (-0.085, 0.080), (-0.060, 0.120), (-0.010, 0.128), (0.030, 0.118), (0.052, 0.080), (0.056, 0.052), (0.090, 0.050), (0.096, 0.044), (0.096, 0.0)], M, low=14, n=48)
    lathe([(0.095, 0.036), (0.150, 0.038), (0.185, 0.030), (0.204, 0.014), (0.208, 0.0)], G, low=10, n=36)
    for k in range(4): a = k / 4 * TAU + 0.4; tube([(math.cos(a) * 0.046, 0.092, math.sin(a) * 0.046), (math.cos(a) * 0.050, 0.165, math.sin(a) * 0.050), (math.cos(a) * 0.030, 0.214, math.sin(a) * 0.030), (0, 0.226, 0)], 0.0036, W, low=4, n=10)
    tube([(math.cos(a) * 0.050, 0.150, math.sin(a) * 0.050) for a in np.linspace(0, TAU, 17)[:-1]], 0.0030, W, closed=True, low=4, n=8); tube([(-0.13, 0.0, 0), (-0.10, 0.012, 0), (0.10, 0.012, 0), (0.13, 0.0, 0)], 0.008, W, low=5, n=12)
