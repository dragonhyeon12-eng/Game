"""What's in the station a minute late: gates to a platform nobody's going to, a board that's told everyone, and the inside of the clock."""
from model import *

YEL = (0.90, 0.70, 0.24)
def dull(q=0.5): return metal("dull", rust=q, grime=0.8)
def cream(g=0.9): return paint((0.76, 0.74, 0.67), wear=0.6, rust=0.7, chips=0.6, dirt=g, dust=0.7)
def works(g=0.8): return paint((0.22, 0.29, 0.27), wear=0.8, rust=0.7, chips=0.8, dirt=g, dust=0.8)
def brass(g=0.8): return metal("brass", rough=0.34, grime=g, dust=0.6)


@model("late", 260, 0.012, "y")
def ticket_gate():
    """One of a row of them: 1.80 long along x, 0.26 wide, 1.04 high, its middle on the floor at the origin. What shuts comes out of its sides at x 0."""
    P = cream(); S = metal("steel", brushed=1.0, grime=0.7, dust=0.6); K = plastic((0.05, 0.05, 0.055), 0.3, grime=0.8, dust=0.8); L, W = 0.90, 0.13; D = dull(0.6)
    plate([(-L + 0.03, 0.05), (L - 0.03, 0.05), (L - 0.03, 0.10), (L, 0.16), (L, 0.80), (L - 0.05, 0.92), (L - 0.22, 0.985), (-L + 0.22, 0.985), (-L + 0.05, 0.92), (-L, 0.80), (-L, 0.16), (-L + 0.03, 0.10)], (-W, W), P, bev=0.012, axis="z")
    box((0, 0.025, 0), (1.70, 0.05, 0.20), paint((0.10, 0.10, 0.10), wear=0.6, dirt=1.0, dust=1.0), 0.004); box((0, 0.998, 0), (1.30, 0.030, 0.250), S, 0.008, cuts=3)
    for s in (-1, 1):                       # each end's the same: where a ticket goes in, and what says no
        box((s * 0.66, 0.972, 0.02), (0.20, 0.050, 0.150), K, 0.010, tilt=(0, 0, -s * 0.30)); box((s * (L + 0.002), 0.55, 0), (0.008, 0.36, 0.17), S, 0.003); box((s * (L + 0.004), 0.70, 0), (0.012, 0.075, 0.12), K, 0.003)
        with fine():
            box((s * 0.665, 1.001, 0.055), (0.012, 0.010, 0.070), S, 0.001, tilt=(0, 0, -s * 0.30)); box((s * (L + 0.010), 0.70, 0), (0.004, 0.012, 0.075), paint((0.55, 0.10, 0.08), wear=0.2), 0.001); [screw((s * (L + 0.006), y, z), (s, 0, 0), 0.0045, D) for y in (0.39, 0.60) for z in (-0.072, 0.072)]
            for z in (-1, 1): box((s * 0.48, 0.42, z * (W + 0.001)), (0.60, 0.54, 0.004), P, 0.0015); [screw((s * 0.48 + x * 0.28, 0.42 + y * 0.25, z * (W + 0.003)), (0, 0, z), 0.0045, D) for x in (-1, 1) for y in (-1, 1)]; [box((s * 0.48, 0.24 + k * 0.022, z * (W + 0.003)), (0.24, 0.006, 0.003), K, 0) for k in range(5)]
    for z in (-1, 1): box((0, 0.62, z * (W + 0.002)), (0.075, 0.70, 0.010), K, 0.002); box((0, 0.86, z * (W + 0.001)), (1.50, 0.035, 0.006), paint(YEL, wear=0.8, chips=0.8, dirt=0.9), 0.001)
    [bolt((x, 0.052, z), (0, 1, 0), 0.010, D) for x in (-0.80, 0.80) for z in (-0.075, 0.075)] if now.hi else None


@model("late", 260, 0.012, "z")
def gate_paddle():
    """One of the two that shut: out of a gate's side at the origin, 0.43 along +z, from 0.28 to 0.96."""
    R = rubber((0.42, 0.07, 0.06), rough=0.6, dust=0.8, grime=0.8); S = metal("steel", brushed=1.0, grime=0.7)
    plate([(0.0, 0.34), (0.0, 0.92), (-0.30, 0.95), (-0.385, 0.93), (-0.425, 0.86), (-0.430, 0.40), (-0.39, 0.31), (-0.30, 0.29)], (-0.016, 0.016), R, bev=0.010, axis="x"); box((0, 0.63, 0.010), (0.046, 0.62, 0.020), S, 0.004)
    with fine(): [box((s * 0.0165, 0.62, 0.23), (0.003, 0.40 - abs(k) * 0.04, 0.012), rubber((0.86, 0.84, 0.78)), 0.001) for s in (-1, 1) for k in (0,)]; [rod((s * 0.014, 0.62 + q, 0.12), (s * 0.018, 0.62 + q, 0.12), 0.012, S) for s in (-1, 1) for q in (-0.2, 0.2)]


@model("late", 62, 0.045, "")
def flap_board():
    """All the departures: 12 wide, 3.7 high, 0.34 deep about the origin; its face is at z 0.15. Every letter on it's a card in two halves."""
    K = paint((0.055, 0.056, 0.060), wear=0.5, chips=0.5, rust=0.6, dirt=0.8, dust=0.8); C = plastic((0.030, 0.030, 0.033), 0.45, grime=0.5, dust=0.9); D = dull(0.8); X_, Y_ = 6.0, 1.85
    box((0, 0, -0.03), (2 * X_, 2 * Y_, 0.26), K, 0.02, cuts=4); 
    for s in (-1, 1): box((s * (X_ - 0.05), 0, 0.12), (0.14, 2 * Y_, 0.12), K, 0.012); box((0, s * (Y_ - 0.05), 0.12), (2 * X_, 0.14, 0.12), K, 0.012)
    for q in range(1, 6): box((0, Y_ - q * 0.6167, 0.125), (2 * X_ - 0.2, 0.055, 0.05), K, 0.006)
    if now.hi:
        for i in range(6):
            y = Y_ - (i + 0.5) * 0.6167
            for k in range(33):
                x = -5.68 + k * 0.355; out = r() < 0.07; box((x, y, 0.098), (0.330, 0.50, 0.004), rubber((0.012, 0.012, 0.012)), 0)
                if out: continue           # (a card's gone)
                a = 0.0 if r() < 0.90 else r(0.3, 1.2); box((x, y - 0.124, 0.110), (0.300, 0.236, 0.006), C, 0.002); box((x, y + 0.004 + 0.120 * math.cos(a), 0.110 + 0.120 * math.sin(a)), (0.300, 0.236, 0.006), C, 0.002, tilt=(a, 0, 0)); [box((x + s * 0.158, y, 0.112), (0.010, 0.040, 0.014), D, 0.001) for s in (-1, 1)]
    for x in (-5.2, -1.8, 1.8, 5.2): box((x, Y_ + 0.05, -0.03), (0.20, 0.12, 0.20), D, 0.01); bolt((x, Y_ + 0.115, -0.03), (0, 1, 0), 0.05, D)
    for x in np.linspace(-5, 5, 6): box((x, 0, -0.165), (0.10, 3.5, 0.03), K, 0.004)
    with fine(): [box((x, y, -0.17), (0.9, 0.30, 0.02), K, 0.004) for x in np.linspace(-4, 4, 5) for y in (-1.1, 0, 1.1)]; [bolt((s * (X_ - 0.05), y, 0.18), (0, 0, 1), 0.026, D) for s in (-1, 1) for y in np.linspace(-1.7, 1.7, 6)]


def gear(R, deep, n, spokes, m, hub, tooth):
    """Cast, axis along z: a rim with teeth on, arms with a rib down each, a hub."""
    B = brass(); W = 0.13 * R + 0.05; k = TAU / n; shape = []
    for i in range(n): shape += [(math.cos(k * (i + q)) * e, math.sin(k * (i + q)) * e) for q, e in ((-0.27, R - tooth * 0.55), (-0.13, R + tooth * 0.50), (0.13, R + tooth * 0.50), (0.27, R - tooth * 0.55))]
    plate(shape, (-deep / 2, deep / 2), m, holes=[ring(0, 0, R - W, 72)], bev=0.004 + deep * 0.03, smooth=20)
    for s in (-1, 1): lathe([(s * deep * 0.5, R - W + 0.004), (s * deep * 0.72, R - W * 0.95), (s * deep * 0.72, R - W * 0.55), (s * deep * 0.5, R - W * 0.45)][::s], m, d=(0, 0, 1), n=72, low=24, smooth=30)
    lathe([(-deep, 0.0), (-deep, hub), (-deep * 0.85, hub * 1.12), (deep * 0.85, hub * 1.12), (deep, hub), (deep, 0.0)], m, d=(0, 0, 1), n=40, low=14, smooth=30); lathe([(-deep * 1.5, 0), (-deep * 1.5, hub * 0.42), (deep * 1.5, hub * 0.42), (deep * 1.5, 0)], B, d=(0, 0, 1), n=24, low=10)
    with part() as a:
        q0, q1 = hub * 0.9, R - W + 0.02; plate([(q0, -0.055 * R), (q1, -0.034 * R), (q1, 0.034 * R), (q0, 0.055 * R)], (-deep * 0.18, deep * 0.18), m, bev=0.004); box(((q0 + q1) / 2, 0, 0), (q1 - q0, 0.018 * R + 0.01, deep * 0.9), m, 0.004)
        if now.hi: [bolt((hub * 1.0 * 0.72, 0, s * deep), (0, 0, s), hub * 0.11) for s in (-1, 1)]
    for i in range(1, spokes):
        with at((0, 0, 0), 0.0, (0, TAU * i / spokes)): m_ = now.here
        now.copies.append((a.id, m_ @ np.linalg.inv(a.here)))


@model("late", 150, 0.02, "")
def big_gear():
    """A wheel out of the clock, 2.5 from its middle to where its teeth meet the next one's; about its own middle, facing z."""
    gear(2.5, 0.17, 72, 6, works(), 0.30, 0.150)


@model("late", 190, 0.015, "")
def small_gear():
    """What drives it: 0.92."""
    gear(0.92, 0.20, 26, 4, iron(rust=0.4, grime=0.7), 0.17, 0.150)


def hand_(l, w, tail, deep, eye):
    """Black, up the y axis from the pin at the origin, hollowed out near its end; its front's +z."""
    K = paint((0.030, 0.030, 0.034), wear=0.5, chips=0.6, rust=0.7, dirt=0.5, dust=0.6); f = l - eye * 2.3; plate([(-w * 0.45, -tail), (w * 0.45, -tail), (w * 0.55, -tail * 0.5), (w * 0.5, 0), (w * 0.34, f - eye * 0.8), (eye, f), (eye * 0.92, f + eye * 0.7), (w * 0.26, l - eye * 0.45), (0.0, l), (-w * 0.26, l - eye * 0.45), (-eye * 0.92, f + eye * 0.7), (-eye, f), (-w * 0.34, f - eye * 0.8), (-w * 0.5, 0), (-w * 0.55, -tail * 0.5)], (-deep / 2, deep / 2), K, holes=[ring(0, f + eye * 0.15, eye * 0.56, 28)], bev=0.008)
    lathe([(-deep, 0.0), (-deep, w * 0.62), (deep * 0.9, w * 0.62), (deep * 1.3, w * 0.46), (deep * 1.3, 0)], K, d=(0, 0, 1), low=14); lathe([(deep * 1.3, w * 0.26), (deep * 1.8, w * 0.22), (deep * 1.9, 0)], brass(), d=(0, 0, 1), low=8); box((0, (f - w) / 2 + w * 0.3, deep * 0.55), (0.035, f - w * 1.4, 0.03), K, 0.006); [bolt((0, y, deep * 0.5), (0, 0, 1), 0.03, dull(0.8)) for y in (-tail * 0.7, -tail * 0.45)]


@model("late", 120, 0.02, "")
def clock_hour(): hand_(3.25, 0.50, 0.95, 0.07, 0.42)


@model("late", 120, 0.02, "")
def clock_minute(): hand_(4.75, 0.38, 1.30, 0.06, 0.32)


@model("late", 330, 0.012, "")
def hand_wheel():
    """What sets the clock: 0.31 across from its middle, in the xy plane, with a knob to turn it by. Its shaft goes back along -z."""
    I = iron(wear=0.9, grime=0.5); B = brass(0.5); W = wood((0.42, 0.24, 0.13), wear=1.0, varnish=0.6, grime=0.7); R = 0.300
    tube([(math.cos(a) * R, math.sin(a) * R, 0) for a in np.arange(40) * TAU / 40], 0.017, I, closed=True, low=6); lathe([(-0.035, 0.0), (-0.035, 0.050), (0.018, 0.046), (0.030, 0.030), (0.034, 0)], I, d=(0, 0, 1), low=12); rod((0, 0, -0.24), (0, 0, -0.03), 0.022, B, low=8)
    for i in range(5): a = TAU * i / 5 + 0.3; tube(spline([(math.cos(a) * 0.04, math.sin(a) * 0.04, -0.005), (math.cos(a + 0.10) * 0.16, math.sin(a + 0.10) * 0.16, 0.012), (math.cos(a) * (R - 0.008), math.sin(a) * (R - 0.008), 0)], 8), 0.0125, I, low=5, flat=0.7)
    a = TAU * 1 / 5 + 0.3; c = np.array([math.cos(a) * R, math.sin(a) * R, 0]); lathe([(0.010, 0.0), (0.010, 0.013), (0.022, 0.018), (0.060, 0.022), (0.098, 0.018), (0.108, 0.010), (0.110, 0.0)], W, c, (0, 0, 1), low=9, smooth=60)


@model("late", 240, 0.014, "y")
def wheel_stand():
    """Cast, 1.2 high, what the wheel's shaft goes into (the wheel's middle is at y 1.02, z 0.24); a dial on it with one minute marked."""
    I = works(); B = brass(); D = dull(0.6); E = paint((0.86, 0.84, 0.76), wear=0.4, chips=0.6, rust=0.4, dirt=0.7); K = paint((0.05, 0.05, 0.055), wear=0.1)
    lathe([(0, 0.30), (0.03, 0.30), (0.05, 0.27), (0.07, 0.17), (0.16, 0.115), (0.60, 0.095), (0.84, 0.110), (0.88, 0.15), (0.90, 0.15)], I, low=16, smooth=35); box((0, 1.02, -0.01), (0.36, 0.30, 0.30), I, 0.03, segs=4); [bolt((math.cos(a) * 0.245, 0.032, math.sin(a) * 0.245), (0, 1, 0), 0.020, D) for a in np.arange(6) * TAU / 6 + 0.2]
    lathe([(0.140, 0.085), (0.165, 0.080), (0.175, 0.055), (0.175, 0.0)], B, (0, 1.02, 0), (0, 0, 1), low=14); lathe([(-0.15, 0.105), (-0.175, 0.10), (-0.18, 0.0)], B, (0, 1.02, 0), (0, 0, 1), low=12); rod((0, 1.10, -0.10), (0, 1.60, -0.10), 0.028, B, low=8); rod((0, 1.02, -0.16), (0, 1.02, -1.0), 0.035, B, low=8)
    with at((0, 1.24, 0.03), 0, (-0.55, 0)):
        lathe([(-0.03, 0.115), (0.010, 0.115), (0.016, 0.105), (0.008, 0.100)], B, d=(0, 0, 1), low=18); lathe([(0.006, 0.101), (0.0065, 0.0)], E, d=(0, 0, 1), low=18)
        with fine(): [box((math.sin(a) * 0.082, math.cos(a) * 0.082, 0.0075), (0.004, 0.020 if i % 5 == 0 else 0.010, 0.0012), K, 0, tilt=(0, 0, -a)) for i in range(31) for a in ((i - 15) / 15 * 2.2,)]; words("-1", 0.026, K, (-0.052, -0.030, 0.0075), 0.0008); words("+1", 0.026, K, (0.052, -0.030, 0.0075), 0.0008)
        plate([(-0.006, -0.02), (0.006, -0.02), (0.002, 0.086), (-0.002, 0.086)], (0.010, 0.013), paint((0.70, 0.12, 0.08), wear=0.2), bev=0.0004)


@model("late", 170, 0.02, "")
def buffer_stop():
    """The end of a line: two posts of old rail with a beam across, 2.3 wide along x, 1.25 high; its front's +z."""
    T = metal("dull", rust=1.0, grime=0.9); W = wood((0.34, 0.27, 0.22), grey=0.6, varnish=0.0, wear=0.9, grime=0.9); R = paint((0.62, 0.13, 0.10), wear=1.0, chips=1.0, rust=0.9, dirt=0.9); C = paint((0.80, 0.78, 0.72), wear=1.0, chips=1.0, rust=0.9, dirt=1.0)
    for s in (-1, 1):
        I_ = [(-0.055, -0.06), (0.055, -0.06), (0.055, -0.045), (0.010, -0.035), (0.010, 0.03), (0.032, 0.04), (0.032, 0.07), (-0.032, 0.07), (-0.032, 0.04), (-0.010, 0.03), (-0.010, -0.035), (-0.055, -0.045)]; sweep(I_, [(s * 0.72, 0.0, 0.0), (s * 0.72, 1.18, 0.0)], T, up=(0, 0, 1)); sweep(I_, [(s * 0.72, 0.0, -1.10), (s * 0.72, 0.96, -0.02)], T, up=(0, 0.5, 1)); box((s * 0.72, 0.95, 0.055), (0.20, 0.30, 0.02), T, 0.003); [bolt((s * 0.72 + x, 0.95 + y, 0.065), (0, 0, 1), 0.018) for x in (-0.065, 0.065) for y in (-0.10, 0.10)]
        lathe([(0.17, 0.10), (0.21, 0.19), (0.25, 0.20), (0.26, 0.16), (0.275, 0.0)], T, (s * 0.72, 0.95, 0.0), (0, 0, 1), low=14)
    box((0, 0.95, 0.12), (2.30, 0.34, 0.11), W, 0.012, cuts=7, puff=wob(4, 0.6, 0.006)); [box((-0.93 + k * 0.465, 0.95, 0.1765), (0.23, 0.335, 0.004), [R, C][k % 2], 0.001) for k in range(5)]; box((0, 0.10, -0.05), (2.2, 0.20, 0.26), W, 0.012, cuts=5)


@model("late", 70, 0.03, "y")
def long_fitting():
    """A light for a ceiling twenty-eight metres up: 9.4 by 1.3, hung from two eyes. Its tubes are dead; one's gone."""
    P = cream(1.0); G = paint((0.70, 0.71, 0.70), wear=0.5, dirt=1.0, dust=1.0); T = plastic((0.60, 0.60, 0.57), 0.25, grime=0.9, dust=1.0); D = dull(0.8)
    rings([[(x, y, sz * w) for x, sz in ((-4.7 * k, -1), (4.7 * k, -1), (4.7 * k, 1), (-4.7 * k, 1))][::-1] for y, w, k in ((-0.20, 0.65, 1.0), (-0.16, 0.65, 1.0), (0.10, 0.34, 0.985), (0.20, 0.26, 0.98))], P, smooth=20); box((0, -0.10, 0), (9.2, 0.02, 1.22), G, 0.0) if now.hi else None
    for i, z in enumerate((-0.45, -0.15, 0.15, 0.45)):
        for k in range(3):
            if (i, k) in ((1, 2), (3, 0)): continue
            rod((-4.45 + k * 3.0, -0.235, z), (-1.60 + k * 3.0, -0.235, z), 0.045, T, low=6)
        for x in (-4.5, -1.52, 1.48, 4.5): box((x, -0.225, z), (0.09, 0.10, 0.11), G, 0.006)
    for s in (-1, 1): lathe([(0.19, 0.07), (0.24, 0.06), (0.26, 0.0)], D, (s * 3.6, 0, 0), low=8)
    with fine(): [box((x, 0.0, s * 0.475), (0.03, 0.30, 0.02), P, 0.003, tilt=(-s * 0.87, 0, 0)) for x in np.linspace(-4.2, 4.2, 8) for s in (-1, 1)]
