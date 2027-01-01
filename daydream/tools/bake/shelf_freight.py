"""Models: what the goods train brings back to the last station, and what's done with it."""
from model import *
from shelf_wires import yel, dull
from real import hash3


def under(F, D, l):
    """What a wagon stands on, `l` long: the platform's y = 0, the rails 0.92 under it."""
    for s in (-1, 1):
        box((0, -0.22, s * 1.02), (l, 0.20, 0.09), F, 0.008, cuts=4); box((0, -0.13, s * 1.07), (l, 0.03, 0.18), F, 0.004)
        for q in np.linspace(-l / 2 + 0.5, l / 2 - 0.5, 8): box((q, -0.20, s * 1.105), (0.085, 0.15, 0.055), F, 0.006); bolt((q, -0.20, s * 1.133), (0, 0, s), 0.016, D)
        for q in (-2.4, 2.4):
            box((q, -0.46, s * 0.93), (1.55, 0.13, 0.09), F, 0.008); [box((q + e * 0.5, -0.42, s * 0.96), (0.23, 0.26, 0.15), F, 0.03, segs=3) for e in (-1, 1)]; [lathe([(0, 0.07), (0.02, 0.07), (0.03, 0.045), (0.03, 0)], D, (q + e * 0.5, -0.44, s * 1.035), (0, 0, s), low=10) for e in (-1, 1)]
            for k in range(5): box((q, -0.385 - 0.016 * k, s * 0.985), (0.62 - 0.11 * k, 0.013, 0.07), D, 0.002)
            for e in (-0.5, 0.5): lathe([(-0.045, 0.0), (-0.045, 0.40), (-0.030, 0.425), (-0.012, 0.40), (0.055, 0.392), (0.060, 0.345), (0.030, 0.315), (0.022, 0.15), (0.055, 0.10), (0.060, 0)], D, (q + e, -0.52, s * 0.755), (0, 0, s), low=20)
    for s in (-1, 1):
        q = s * l / 2; box((q, -0.19, 0), (0.12, 0.26, 2.2), F, 0.01); [lathe([(0, 0.060), (0.11, 0.060), (0.11, 0.175), (0.140, 0.175), (0.155, 0.14), (0.160, 0)], D, (q, -0.16, z * 0.78), (s, 0, 0), low=13) for z in (-1, 1)]; tube([(q, -0.22, 0), (q + s * 0.14, -0.22, 0), (q + s * 0.19, -0.27, 0), (q + s * 0.15, -0.32, 0)], 0.022, D, low=6)
    for e in (-2.9, -1.9, 1.9, 2.9): rod((e, -0.52, -0.80), (e, -0.52, 0.80), 0.055, D, low=8)
    [box((-3.0 + k * 1.5, -0.26, 0), (0.09, 0.14, 2.0), F, 0) for k in range(5)]


@model("freight", 84, 0.020, "")
def flatcar():
    """A flat one, 8.1 long, 2.3 across: planks laid across it, their tops at y = 0, level with a platform."""
    F = paint((0.17, 0.19, 0.20), wear=0.7, rust=1.0, dirt=1.0); D = dull(0.8); W = wood((0.58, 0.45, 0.33), wear=1.0, varnish=0.0, grey=0.6, grime=0.9); under(F, D, 8.1); n = 36
    for k in range(n): x = (k + 0.5) * 8.1 / n - 4.05; box((x, -0.030 - 0.0035 * hash3((k, 1, 2)), 0.006 * math.sin(k * 5.1)), (8.1 / n - 0.007, 0.060, 2.27 + 0.02 * math.sin(k * 3.3)), W, 0.006, cuts=3, puff=wob(60 + k, 0.6, 0.004)); [screw((x, 0.0005, s * 1.02), (0, 1, 0), 0.010, D) for s in (-1, 1)]
    for s in (-1, 1): box((0, -0.045, s * 1.150), (8.1, 0.11, 0.028), F, 0.005, cuts=4)
    with at((-3.35, -0.19, 1.118), 0): words("037", 0.11, paint((0.88, 0.86, 0.78), wear=0.9), (0, 0, 0), 0.0008) if now.hi else None


@model("freight", 150, 0.014, "")
def dock_plate():
    """What's let down from a wagon's side on to the platform: 3.0 along x; hinged at z = 1.12, out to 1.62. Chequered."""
    M = metal("steel", rough=0.42, grime=0.9, rust=0.45); Y = yel(); sheet(lambda u, v: ((u - 0.5) * 2.96, 0.004 + 0.008 * v * (1 - v) * 4, 1.13 + v * 0.49), 24, 6, M, solid=0.008, two=True, size=(2.96, 0.49)) if False else box((0, 0.006, 1.375), (2.96, 0.010, 0.49), M, 0.003, cuts=3)
    if now.hi:
        for i in range(54):
            for j in range(8): box((-1.44 + i * 0.0545, 0.0118, 1.165 + j * 0.060), (0.030, 0.0026, 0.007), M, 0.001, turn=0.78 if (i + j) % 2 else -0.78)
    for s in (-1, 1): box((s * 1.49, 0.016, 1.375), (0.030, 0.030, 0.50), Y, 0.004)
    for k in range(6): rod((-1.3 + k * 0.52 - 0.10, 0.004, 1.128), (-1.3 + k * 0.52 + 0.10, 0.004, 1.128), 0.014, M, low=6)


@model("freight", 210, 0.012, "")
def post_box():
    """For letters: cast iron, red, 1.50 high, 0.46 across. The slot looks toward +z, at y = 1.16."""
    R = paint((0.72, 0.13, 0.10), wear=0.5, chips=0.5, dirt=0.7, rust=0.25, fade=0.4); K = paint((0.09, 0.09, 0.10), wear=0.6, dirt=0.8); D = plastic((0.015, 0.015, 0.02), 0.9, dust=0.2); W = paint((0.92, 0.90, 0.84), wear=0.3, dirt=0.5); B = metal("brass", grime=0.8)
    lathe([(0, 0.0), (0, 0.252), (0.05, 0.256), (0.20, 0.250), (0.215, 0.240), (0.222, 0.0)], K, low=18); lathe([(0.20, 0.0), (0.20, 0.236), (0.215, 0.240), (0.23, 0.232), (0.245, 0.222), (1.27, 0.220), (1.285, 0.226), (1.300, 0.240), (1.318, 0.262), (1.345, 0.266), (1.362, 0.258), (1.374, 0.240), (1.42, 0.200), (1.455, 0.145), (1.475, 0.070), (1.480, 0.035), (1.505, 0.030), (1.512, 0.0)], R, low=20, n=56)
    for k in range(2): box((0, 1.16 + 0.040 * (k * 2 - 1) * 0.95, 0.222), (0.245, 0.018, 0.036), R, 0.006, segs=3); box(((k * 2 - 1) * 0.128, 1.16, 0.221), (0.018, 0.094, 0.034), R, 0.006, segs=3)
    box((0, 1.16, 0.210), (0.236, 0.058, 0.022), D, 0.0); box((0, 1.206, 0.240), (0.262, 0.010, 0.050), R, 0.004, tilt=(0.30, 0, 0))
    a = np.linspace(-0.62, 0.62, 13)
    for y0, y1 in ((0.34, 0.35), (1.02, 1.03)): tube([(math.sin(t) * 0.2225, (y0 + y1) / 2, math.cos(t) * 0.2225) for t in a], 0.006, R, low=4)
    for t in (-0.62, 0.62): tube([(math.sin(t) * 0.2225, 0.345, math.cos(t) * 0.2225), (math.sin(t) * 0.2225, 1.025, math.cos(t) * 0.2225)], 0.006, R, low=4, steps=1)
    box((0, 0.80, 0.2235), (0.150, 0.200, 0.010), W, 0.003); words("0:37", 0.052, K, (0, 0.845, 0.2290), 0.0006) if now.hi else None
    [box((0, 0.800 - k * 0.022, 0.2288), (0.105 - 0.02 * (k % 2), 0.005, 0.0004), K, 0) for k in range(4)] if now.hi else None
    lathe([(0, 0.020), (0.008, 0.020), (0.011, 0.012), (0.011, 0.0)], B, (0.105, 0.63, 0.196), (0.47, 0, 0.88), low=9)
    for s in (-1, 1): [rod((-0.143, y - 0.045, 0.172), (-0.143, y + 0.045, 0.172), 0.011, R, low=6) for y in (0.45, 0.92)] if s > 0 else None


@model("freight", 900, 0.004, "")
def letter():
    """0.215 by 0.115, its back at z = 0: yellowed, a red stamp, a few words. Nobody's signed it."""
    P = paper((0.94, 0.90, 0.80), age=0.7, grime=0.4); I = plastic((0.13, 0.15, 0.30), 0.9, dust=0, grime=0, scuff=0); R = plastic((0.78, 0.22, 0.17), 0.8, dust=0, grime=0.2, scuff=0.2); box((0, 0, 0.002), (0.215, 0.115, 0.0036), P, 0.0008, cuts=3, puff=wob(3, 0.05, 0.0009))
    box((0.083, 0.033, 0.0043), (0.027, 0.033, 0.0004), R, 0.0); words("0:37", 0.014, I, (-0.005, -0.004, 0.0044), 0.0003) if now.hi else None
    for k in range(3): tube([(-0.050 + j * 0.0052, -0.021 - k * 0.012 + 0.0020 * math.sin(j * 2.3 + k), 0.0042) for j in range(20 - k * 4)], 0.0006, I, low=3, n=5) if now.hi else None
    for s in (-1, 1): tube([(s * 0.106, 0.056, 0.0001), (0, -0.012, -0.0003)], 0.0005, paper((0.72, 0.66, 0.54), age=1.0), low=3, n=5, steps=1)
