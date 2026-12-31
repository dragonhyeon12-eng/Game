"""Models that are in more than one place (they're made in shelf_station.py and shelf_pool.py)."""
from shelf_station import *
from shelf_pool import bulkhead


@model("common", 420, 0.008, "y")
def teapot():
    """Round, blue on white: 0.16 high, its spout at +x."""
    C = ceramic((0.95, 0.94, 0.90), rough=0.08, craze=0.5); K = ceramic((0.32, 0.46, 0.66), rough=0.10, craze=0.2); lathe([(0, 0), (0, 0.040), (0.006, 0.043), (0.010, 0.040), (0.030, 0.062), (0.060, 0.074), (0.090, 0.066), (0.112, 0.043), (0.117, 0.040), (0.119, 0.044), (0.123, 0.043), (0.134, 0.028), (0.140, 0.010), (0.144, 0.008), (0.150, 0.013), (0.158, 0.011), (0.161, 0)], C, low=18, smooth=70); [lathe([(y, q), (y + 0.0008, q + 0.0009), (y + d - 0.0008, q2 + 0.0009), (y + d, q2)], K, low=18) for y, d, q, q2 in ((0.0085, 0.003, 0.0405, 0.041), (0.1195, 0.0035, 0.0442, 0.0432))]
    tube(spline([(0.058, 0.040, 0), (0.092, 0.056, 0), (0.106, 0.088, 0), (0.124, 0.114, 0)], 16 if now.hi else 6), [0.021, 0.016, 0.0105, 0.0088], C, low=8); tube(spline([(-0.055, 0.100, 0), (-0.092, 0.112, 0), (-0.112, 0.082, 0), (-0.092, 0.046, 0), (-0.064, 0.038, 0)], 20 if now.hi else 8), 0.0066, C, low=6); hole((0.1255, 0.1160, 0), (0.62, 0.78, 0), 0.0062)
    with fine():
        for i in range(9): a = i * TAU / 9; [lump((math.cos(a + d) * 0.0722, 0.066 + e, math.sin(a + d) * 0.0722), (0.010, 0.012, 0.010), K, 1, 0.1, n=2) for d, e in ((0, 0.012), (0.12, -0.004), (-0.12, -0.004))]


@model("common", 420, 0.008, "y")
def teacup():
    """On its saucer, tea in it: 0.13 across."""
    C = ceramic((0.95, 0.94, 0.90), rough=0.08, craze=0.5); K = ceramic((0.32, 0.46, 0.66), rough=0.10, craze=0.2); lathe([(0, 0), (0, 0.036), (0.003, 0.038), (0.010, 0.062), (0.013, 0.063), (0.0135, 0.061), (0.006, 0.036), (0.005, 0)], C, low=18, smooth=60); lathe([(0.004, 0.020), (0.010, 0.022), (0.026, 0.036), (0.056, 0.041), (0.0585, 0.0405), (0.058, 0.0385), (0.046, 0.0375)], C, low=16, smooth=60); lathe([(0.0462, 0.0378), (0.0465, 0.0)], plastic((0.44, 0.24, 0.12), 0.05, grime=0, dust=0, scuff=0), low=14); tube(spline([(0.038, 0.050, 0), (0.056, 0.048, 0), (0.056, 0.030, 0), (0.034, 0.022, 0)], 14 if now.hi else 6), 0.0030, C, low=5)
    with fine(): lathe([(0.0125, 0.0600), (0.0134, 0.0622), (0.0140, 0.0622), (0.0138, 0.0600)], K); lathe([(0.0515, 0.0411), (0.0520, 0.0416), (0.0545, 0.0418), (0.0550, 0.0412)], K)


@model("common", 420, 0.010, "")
def bulb():
    """A big round one, 0.21 across its glass, whose middle is the origin; its screw's below, down to y -0.166. Opal, and a little dusty."""
    G = ceramic((0.96, 0.93, 0.86), rough=0.10, craze=0.0, grime=0.25, dust=0.3, chips=0.0); B = metal("brass", grime=0.9, dust=0.1); K = ceramic((0.16, 0.15, 0.15), rough=0.3, craze=0.0, chips=0.0)
    y = np.array([0.1055, 0.1035, 0.095, 0.078, 0.050, 0.015, -0.025, -0.058, -0.080, -0.092, -0.100, -0.108]); q = np.array([0.0005, 0.022, 0.046, 0.071, 0.093, 0.1045, 0.1015, 0.085, 0.062, 0.044, 0.037, 0.036]); n = 72 if now.hi else 20; k = 60 if now.hi else 11
    from scipy.interpolate import PchipInterpolator; t = np.linspace(0, 1, len(y)); u = np.linspace(0, 1, k); y, q = PchipInterpolator(t, y)(u), PchipInterpolator(t, q)(u); a = np.arange(n) / n * TAU
    rings([[(math.cos(b) * w, h, math.sin(b) * w) for b in a for w in (e * (1 + (0.016 * np.exp(-((h + 0.055) / 0.030) ** 2) * math.cos(b * 14 + h * 26) if now.hi else 0)),)][::-1] for h, e in zip(y, q)], G, smooth=180, ends=False)          # (its neck is fluted, so it can be got hold of)
    lathe([(-0.166, 0.0), (-0.166, 0.010), (-0.162, 0.013), (-0.158, 0.020)], K, low=10); lathe([(-0.158, 0.020), (-0.155, 0.026)] + ([(-0.155 + 0.0040 * i, 0.0275 if i % 2 else 0.0255) for i in range(1, 11)] if now.hi else [(-0.115, 0.027)]) + [(-0.112, 0.033), (-0.108, 0.0385), (-0.098, 0.0395), (-0.097, 0.0365)], B, low=14, smooth=50)
    with fine(): [lump((math.cos(b) * 0.0393, -0.103, math.sin(b) * 0.0393), (0.004, 0.004, 0.003), B, 1, 0, 2) for b in (0.4, 2.5, 4.6)]


@model("common", 420, 0.008, "")
def lens():
    """What's in front of a signal's lamp: a dome of pressed glass, 0.26 across, its back's middle at the origin, out toward +z. Clear: its light has the colour."""
    G = ceramic((0.94, 0.94, 0.93), rough=0.08, craze=0.0, grime=0.35, dust=0.2, chips=0.0); K = rubber((0.12, 0.12, 0.13)); q = np.linspace(0.124, 0.0, 90 if now.hi else 7); z = 0.046 * np.sqrt(np.maximum(1 - (q / 0.128) ** 2, 0)) + 0.006
    if now.hi: z = z + 0.0028 * np.abs(((q / 0.124) * 7) % 1.0 - 0.5) * 2
    lathe(list(zip(z, q)), G, d=(0, 0, 1), low=22, smooth=60); lathe([(0.0, 0.132), (0.012, 0.132), (0.016, 0.128), (0.012, 0.121), (0.0, 0.121)], K, d=(0, 0, 1), low=22)
