"""What's in the shopping district once it's shut: what the music comes out of, what it comes from, and a car somebody covered up."""
from model import *


def cream(g=0.9): return paint((0.74, 0.72, 0.64), wear=0.6, rust=0.8, chips=0.6, dirt=g, dust=0.7)
def dull(r_=0.5): return metal("dull", rust=r_, grime=0.8)


@model("closing", 420, 0.012, "")
def horn():
    """A loudspeaker on a wall: the horn kind, 0.46 across. Its mouth is about the origin, facing +z and a little down; what holds it reaches the wall at z = -0.46."""
    P = cream(); K = paint((0.10, 0.10, 0.105), wear=0.4, dirt=0.8, dust=0.8); D = dull(); d = unit((0, -0.22, 1.0)); c = np.array([0, 0.0, 0.0])
    lathe([(-0.250, 0.0), (-0.250, 0.060), (-0.236, 0.074), (-0.150, 0.076), (-0.140, 0.066), (-0.135, 0.062), (-0.100, 0.076), (-0.060, 0.104), (-0.020, 0.146), (0.010, 0.190), (0.028, 0.222), (0.034, 0.232), (0.040, 0.232), (0.040, 0.224), (0.026, 0.206), (0.0, 0.166), (-0.040, 0.118), (-0.080, 0.088), (-0.110, 0.074)], P, c, d, low=26, smooth=50)
    lathe([(-0.112, 0.076), (-0.096, 0.066), (-0.060, 0.058), (-0.030, 0.050), (-0.012, 0.030), (-0.006, 0.0)], K, c, d, low=16, smooth=50)          # (the bit in the middle that sends it back)
    with fine(): [rod(c + d * -0.085 + np.array([math.cos(a) * 0.055, math.sin(a) * 0.055, 0]), c + d * -0.095 + np.array([math.cos(a) * 0.080, math.sin(a) * 0.080, 0]), 0.004, D, low=4) for a in np.arange(3) * TAU / 3 + 0.4]; [bolt(c + d * -0.250 + np.array([math.cos(a) * 0.045, math.sin(a) * 0.045, 0]), -d, 0.006, D) for a in np.arange(4) * TAU / 4 + 0.5]
    for s in (-1, 1): tube([(s * 0.079, 0.040, -0.195), (s * 0.110, 0.040, -0.205), (s * 0.112, 0.042, -0.290), (s * 0.060, 0.044, -0.360), (0, 0.044, -0.368)], 0.0085, D, bend=0.03, low=5, flat=0.5); bolt((s * 0.084, 0.040, -0.195), (s, 0, 0), 0.011, D)
    rod((0, 0.044, -0.355), (0, 0.044, -0.460), 0.016, D, low=8); box((0, 0.044, -0.458), (0.12, 0.17, 0.010), D, 0.003); [bolt((x, y, -0.452), (0, 0, 1), 0.008, D) for x in (-0.042, 0.042) for y in (-0.020, 0.108)]
    tube([(0.02, -0.02, -0.245), (0.05, -0.12, -0.300), (0.045, -0.15, -0.400), (0.040, -0.20, -0.450), (0.045, -0.50, -0.452), (0.030, -0.86, -0.450)], 0.0055, rubber((0.09, 0.09, 0.09)), bend=0.05, low=5); [box((0.041, y, -0.449), (0.030, 0.012, 0.012), D, 0.003) for y in (-0.30, -0.62)]


@model("closing", 420, 0.010, "z")
def exit_sign():
    """The green box over a way out, 0.40 by 0.21: just the box, and what it hangs from. What it says is lit by itself (scripts/places/closing.gd). It faces +z; its face is at 0.030."""
    P = paint((0.70, 0.70, 0.66), wear=0.5, rust=0.4, dirt=0.9, dust=0.8); D = dull()
    for s in (-1, 1): box((s * 0.203, 0, 0), (0.014, 0.2035, 0.072), P, 0.002); box((0, s * 0.109, 0), (0.422, 0.014, 0.076), P, 0.003)
    box((0, 0, -0.006), (0.396, 0.206, 0.040), P, 0.0); [rod((s * 0.13, 0.112, 0), (s * 0.13, 0.36, 0), 0.0055, D, low=5) for s in (-1, 1)]; [lathe([(0, 0.020), (0.010, 0.018), (0.014, 0.007)], D, (s * 0.13, 0.112, 0), low=8) for s in (-1, 1)]; tube([(0.02, 0.112, -0.01), (0.03, 0.22, -0.012), (0.01, 0.36, -0.01)], 0.004, rubber(), bend=0.04, low=4)
    with fine(): [screw((s * 0.203, y, 0.037), (0, 0, 1), 0.0035, D) for s in (-1, 1) for y in (-0.08, 0.08)]


@model("closing", 700, 0.008, "y")
def turntable():
    """What they had it on: a record player on a desk, 0.47 wide, its front +z. The disc turns about (-0.06, 0.112, 0); the arm about (0.165, 0.135, -0.10)."""
    W = wood((0.34, 0.19, 0.11), wear=0.7, varnish=0.8, grime=0.7, dust=0.9); M = metal("alu", rough=0.32, grime=0.6, dust=0.7) ; K = paint((0.085, 0.085, 0.09), wear=0.4, dirt=0.6, dust=0.9); R = rubber((0.055, 0.055, 0.058)); B = plastic((0.62, 0.60, 0.55), 0.35, grime=0.8)
    box((0, 0.048, 0), (0.470, 0.072, 0.365), W, 0.004); box((0, 0.0865, 0), (0.440, 0.006, 0.335), K, 0.002); [lathe([(0, 0.020), (0.012, 0.018), (0.013, 0)], R, (x, 0.0, z), low=8) for x in (-0.19, 0.19) for z in (-0.14, 0.14)]
    c = (-0.06, 0.088, 0); lathe([(0.0, 0.150), (0.004, 0.1555), (0.016, 0.1560), (0.018, 0.1530), (0.018, 0.146), (0.0225, 0.1455), (0.0225, 0.0)], M, c, low=40); lathe([(0.0225, 0.1440), (0.0238, 0.1435), (0.0238, 0.0)], R, c, low=32); lathe([(0.0238, 0.0036), (0.036, 0.0036), (0.038, 0.0)], M, c, low=8)
    with fine(): [box((c[0] + math.cos(a) * 0.1560, 0.098, math.sin(a) * 0.1560), (0.0022, 0.0045, 0.0034), M, 0.0, turn=-a) for a in np.arange(150) * TAU / 150]; [lathe([(0.0238, q + 0.0010), (0.0246, q), (0.0238, q - 0.0010)], R, c) for q in np.linspace(0.02, 0.138, 26)]
    lathe([(0.0, 0.030), (0.006, 0.029), (0.008, 0.021), (0.030, 0.0175), (0.040, 0.0170), (0.041, 0.0)], M, (0.165, 0.0895, -0.10), low=16)          # what the arm stands on
    rod((0.196, 0.0895, 0.028), (0.196, 0.124, 0.028), 0.0035, M, low=6); box((0.183, 0.124, 0.028), (0.034, 0.007, 0.010), K, 0.002); [box((0.183 + s * 0.0075, 0.130, 0.028), (0.003, 0.010, 0.010), K, 0.001) for s in (-1, 1)]          # its rest (it isn't on it)
    for x, z, q in ((0.140, 0.128, 0.015), (0.180, 0.128, 0.015)): lathe([(0.0, q * 1.12), (0.003, q * 1.1), (0.004, q), (0.013, q * 0.9), (0.0145, q * 0.8), (0.0145, 0)], M, (x, 0.0895, z), low=14); now.hi and box((x + q * 0.45, 0.1045, z), (q * 0.7, 0.0012, 0.0016), K, 0)
    box((-0.190, 0.0905, 0.140), (0.040, 0.004, 0.012), M, 0.001); lathe([(0, 0.0045), (0.004, 0.0040), (0.005, 0.0)], plastic((0.85, 0.16, 0.08), 0.2), (0.060, 0.0895, 0.148), low=8)
    for s in (-1, 1): box((s * 0.12, 0.089, -0.176), (0.046, 0.026, 0.012), M, 0.002); rod((s * 0.12 - 0.022, 0.100, -0.184), (s * 0.12 + 0.022, 0.100, -0.184), 0.0045, M, low=6)          # (its lid's gone)
    tube([(0.10, 0.03, -0.182), (0.12, 0.012, -0.215), (0.20, 0.004, -0.235), (0.34, 0.0045, -0.215), (0.52, 0.0045, -0.225)], 0.0042, R, bend=0.03, low=5)


@model("closing", 1300, 0.004, "y")
def record():
    """Twelve inches of it, on nothing: its middle's at the origin. A crack comes in from the edge."""
    V = plastic((0.020, 0.020, 0.022), 0.14, grime=0.10, dust=0.10, grainy=0.0, scuff=0.7); L = paper((0.56, 0.13, 0.11), grime=0.25, age=0.4); ink = paint((0.90, 0.84, 0.70), wear=0.3, dirt=0.3)
    lathe([(-0.0014, 0.0), (-0.0014, 0.1490), (0.0, 0.1510), (0.0014, 0.1490), (0.0012, 0.1440), (0.0012, 0.0610), (0.0008, 0.0560), (0.0012, 0.0505)], V, low=44); lathe([(0.0012, 0.0505), (0.0016, 0.0500), (0.0016, 0.0037)], L, low=28); lathe([(0.0016, 0.0037), (-0.0010, 0.0036), (-0.0010, 0.0)], paint((0.02, 0.02, 0.02), wear=0), low=8)
    if now.hi:
        gap = plastic((0.012, 0.012, 0.013), 0.05, grime=0.05, dust=0.05, grainy=0.0, scuff=0.2)
        for q in (0.0650, 0.0790, 0.0965, 0.1095, 0.1255, 0.1420): lathe([(0.0012, q + 0.0011), (0.00135, q + 0.0006), (0.00135, q - 0.0006), (0.0012, q - 0.0011)], gap, n=96)          # (between one song and the next)
        box((0.120, 0.0015, 0.020), (0.062, 0.0004, 0.0007), paint((0.5, 0.5, 0.5), wear=0), 0, turn=-0.22); now_ = now.here
        for s, h, y in (("ARCHES", 0.0085, 0.028), ("0:37", 0.0120, -0.024), ("SIDE A", 0.0045, 0.0155), ("33", 0.0050, -0.0400)): words(s, h, ink, (0, 0.0017, y), 0.0002, axis="y")
        for q in (0.0475, 0.0465): lathe([(0.0016, q + 0.0003), (0.0018, q), (0.0016, q - 0.0003)], ink)


@model("closing", 900, 0.005, "")
def tone_arm():
    """What the needle's on. It turns about its origin; as it's made it points to +z, and the needle's 0.215 out and 0.020 down."""
    M = metal("steel", rough=0.18, grime=0.4); K = paint((0.05, 0.05, 0.055), wear=0.5, dirt=0.4); R = plastic((0.55, 0.10, 0.07), 0.25)
    lathe([(-0.030, 0.0125), (-0.004, 0.0125), (0.0, 0.0150), (0.010, 0.0150), (0.013, 0.0120), (0.014, 0.0)], M, low=12); [box((s * 0.0155, 0.004, 0.0), (0.004, 0.020, 0.014), M, 0.001) for s in (-1, 1)]
    tube(spline([(0, 0.004, -0.030), (0, 0.004, 0.045), (0.010, 0.004, 0.090), (0.006, 0.003, 0.140), (-0.004, -0.001, 0.182)], 18), 0.0036, M, low=6); lathe([(0.0, 0.0), (0.0, 0.0125), (0.004, 0.0145), (0.026, 0.0145), (0.030, 0.0120), (0.030, 0.0)], K, (0, 0.004, -0.030), (0, 0, -1), low=12)
    with at((-0.004, -0.001, 0.182), -0.30, (0.06, 0)): rings([[(sx * w, y + sy * h, z) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for z, w, h, y in ((-0.004, 0.0048, 0.0040, 0), (0.006, 0.0085, 0.0022, 0.001), (0.036, 0.0085, 0.0020, 0.000), (0.042, 0.0070, 0.0018, 0.000))], K, smooth=20); box((0, -0.0085, 0.028), (0.0125, 0.013, 0.018), R, 0.001); rod((0, -0.014, 0.034), (0, -0.0190, 0.037), 0.0007, M, low=4); tube([(0.008, 0.001, 0.036), (0.014, 0.003, 0.043), (0.019, 0.006, 0.045)], 0.0011, M, low=4)


@model("closing", 230, 0.030, "y")
def car_sheet():
    """A car under a dust sheet, tied nowhere: 4.3 long, its nose at -z like the other's. Somebody meant to come back for it."""
    C = cloth((0.60, 0.58, 0.53), 0.5, grime=0.8, dust=0.5, worn=0.6)
    zz = [-2.10, -2.0, -1.86, -1.0, -0.66, -0.10, 0.22, 0.75, 1.02, 1.56, 1.90, 2.04, 2.12]; yy = [0.52, 0.68, 0.79, 0.88, 0.93, 1.36, 1.44, 1.42, 1.33, 0.93, 0.88, 0.70, 0.54]
    def f(u, v):
        p, q = 2 * u - 1, 2 * v - 1; R = np.maximum(np.maximum(np.abs(p), np.abs(q)), 1e-6); a = np.arctan2(q, p); cx, cz = p / R, q / R; n = 5.0; k = (np.abs(cx) ** n + np.abs(cz) ** n) ** (-1 / n); cx, cz = cx * k, cz * k
        t = np.clip(R / 0.62, 0, 1); w = np.clip((R - 0.62) / 0.38, 0, 1); hx, hz = 0.88, 2.05; x0, z0 = cx * hx * t, cz * hz * t; top = np.interp(z0, zz, yy); cab = np.clip((top - 0.92) / 0.46, 0, 1); x0 = x0 * (1 - 0.17 * cab * t ** 2)
        along = np.where(np.abs(p) > np.abs(q), 2.05 * cz * np.sign(cx), -0.88 * cx * np.sign(cz) + 3.0 * np.sign(cz)); sag = np.abs(np.sin(z0 * 2.2 + 0.5)) * (1 - t) * (1 - t); top = top - 0.09 * t ** 8 - 0.03 * sag - 0.028 * cab * t ** 2
        pull = np.sin(along * 7.0 + 0.8 * np.sin(along * 2.3)); small = np.sin(along * 15.0 + 1.7 * np.sin(along * 3.1 + 1.0)); fold = 0.62 * np.sign(pull) * np.abs(pull) ** 0.7 + 0.38 * small; ex, ez = cx * 0.9, cz * 0.9; m = np.maximum(np.hypot(ex, ez), 1e-6)
        out = w ** 1.2 * (0.055 + 0.062 * fold) + 0.075 * np.clip((w - 0.84) / 0.16, 0, 1) ** 2 * (1.2 + fold); y = np.where(w > 0, 0.016 + (top - 0.016) * (1 - np.sin(np.clip(w / 0.90, 0, 1) * np.pi / 2) ** 1.05), top) + 0.035 * np.clip(fold, 0, 1) * np.clip((w - 0.86) / 0.14, 0, 1)
        y = y - 0.020 * np.clip(-fold, 0, 1) * np.clip((t - 0.72) / 0.28, 0, 1) * (w <= 0) + 0.035 * np.exp(-(((np.abs(x0) - 0.72) / 0.09) ** 2 + ((z0 + 0.50) / 0.08) ** 2)); drag = 0.012 * np.sin((x0 * 0.6 + np.abs(z0 + 0.4)) * 17) * np.exp(-((z0 + 0.35) / 0.45) ** 2) * (1 - t ** 4)          # (a mirror under it; what it's hung up on)
        return x0 + ex / m * out, y + drag, z0 + ez / m * out
    sheet(lambda u, v: f(u, 1 - v), 130, 130, C, low=(44, 44), size=(5, 5), smooth=70)


@model("closing", 260, 0.014, "")
def tube_lamp():
    """A light out of a ceiling, hanging by the end that held: a tray for two tubes, 1.24 long, along x; one tube left, broken. The ceiling's 0.30 over its middle."""
    P = paint((0.76, 0.76, 0.72), wear=0.5, rust=0.6, dirt=0.9, dust=0.6); G = plastic((0.86, 0.88, 0.86), 0.12, grime=0.5, dust=0.6); D = dull(); q = at((0, 0, 0), 0.0, (0, 0.36))
    with q:
        sweep([(-0.105, -0.030), (-0.060, 0.022), (0.060, 0.022), (0.105, -0.030), (0.100, -0.030), (0.058, 0.017), (-0.058, 0.017), (-0.100, -0.030)][::-1], [(-0.62, 0, 0), (0.62, 0, 0)], P); box((0, 0.034, 0), (1.10, 0.026, 0.060), P, 0.003)
        for s in (-1, 1): [box((s * 0.595, -0.010, z), (0.018, 0.040, 0.026), G, 0.003) for z in (-0.038, 0.038)]
        rod((-0.588, -0.022, -0.038), (0.10, -0.022, -0.038), 0.0125, G, low=8); rod((-0.588, -0.022, 0.038), (-0.40, -0.022, 0.038), 0.0125, G, low=8)
    tube([(-0.50, -0.14, 0.0), (-0.50, 0.10, 0.004), (-0.49, 0.30, 0.0)], 0.0035, D, low=4); tube([(0.42, 0.21, 0.02), (0.44, 0.27, 0.05), (0.38, 0.30, 0.03)], 0.0035, D, low=4); tube([(0.10, 0.09, 0.0), (0.20, 0.02, 0.04), (0.33, 0.20, 0.03), (0.30, 0.30, 0.0)], 0.005, rubber(), bend=0.05, low=4)


@model("closing", 200, 0.02, "")
def rail_bar():
    """What the coats go round on: 1.0 of it, along x, its middle at the origin: a tube, the slot along the top of it, and a chain in the slot. Put end to end."""
    M = metal("steel", rough=0.3, grime=0.6, rust=0.3); K = dull(0.4); rod((-0.5, 0, 0), (0.5, 0, 0), 0.020, M, low=8); box((0, 0.026, 0), (1.0, 0.018, 0.012), K, 0.002, faces="yYzZ"); [box((-0.475 + k * 0.05, 0.036, 0), (0.030, 0.006, 0.010), K, 0.001) for k in range(20) if now.hi]
