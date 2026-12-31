"""Models: what people travel with."""
from model import *
from prints import art


@model("bags", 330, 0.010, "y")
def suitcase():
    """Brown leather, two straps, brass corners."""
    L = leather((0.42, 0.25, 0.15)); D = leather((0.24, 0.13, 0.08), wear=0.8); B = metal("brass", grime=0.8); w, h, d = 0.62, 0.42, 0.19
    with at((0, h / 2 + 0.012, 0)):
        for s in (-1, 1): box((0, 0, s * d * 0.262), (w, h, d * 0.47), L, 0.022, cuts=5, puff=wob(3 + s, 0.4, 0.004), segs=5)          # two halves, and the lip between
        box((0, 0, 0), (w - 0.012, h - 0.012, 0.016), D, 0.003)
        for s in (-1, 1): sweep([(-0.003, -0.004), (0.003, -0.004), (0.003, 0.004), (-0.003, 0.004)], [(x, y, s * (d * 0.262 + 0.036)) for x, y in rrect(0, 0, w + 0.002, h + 0.002, 0.026, 6)], D, up=(0, 0, 1), closed=True) if now.hi else None
        for x in (-0.19, 0.19):
            P = [(x, y, z) for z, y in rrect(0, 0, d + 0.012, h + 0.010, 0.030, 5)]; sweep([(-0.0025, -0.020), (0.0025, -0.020), (0.0025, 0.020), (-0.0025, 0.020)], P, D, up=(1, 0, 0), closed=True, smooth=50)
            for e in (-1, 1): stitches([(x + e * 0.0165, y, d / 2 + 0.0092) for y in np.linspace(-h / 2 + 0.03, h / 2 - 0.03, 12)], cloth((0.74, 0.62, 0.42), dust=0), up=(0, 0, 1))
            box((x, 0.075, d / 2 + 0.010), (0.056, 0.044, 0.005), B, 0.002)
            with fine(): box((x, 0.075, d / 2 + 0.0125), (0.040, 0.028, 0.004), D, 0.001); rod((x - 0.018, 0.075, d / 2 + 0.015), (x + 0.018, 0.075, d / 2 + 0.015), 0.0022, B); [hole((x, 0.02 - i * 0.028, d / 2 + 0.0095), (0, 0, 1), 0.0026) for i in range(4)]
        for x in (-1, 1):
            for y in (-1, 1):
                for z in (-1, 1): lathe([(0, 0.034), (0.010, 0.032), (0.020, 0.024), (0.027, 0.012), (0.029, 0)], D, (x * (w / 2 - 0.022), y * (h / 2 - 0.022), z * (d / 2 - 0.020)), (x, y, z), 20, 7); rivets((x * (w / 2 - 0.030), y * (h / 2 - 0.006), z * (d / 2 + 0.0035)), (x * (w / 2 - 0.006), y * (h / 2 - 0.030), z * (d / 2 + 0.0035)), 2, (0, 0, z), 0.0035, B)
        tube(spline([(-0.075, h / 2 + 0.006, 0), (-0.072, h / 2 + 0.036, 0), (-0.045, h / 2 + 0.047, 0), (0.045, h / 2 + 0.047, 0), (0.072, h / 2 + 0.036, 0), (0.075, h / 2 + 0.006, 0)], 20), [0.007, 0.008, 0.0115, 0.0125, 0.0115, 0.008, 0.007], D, low=7)
        for x in (-1, 1): box((x * 0.075, h / 2 + 0.006, 0), (0.030, 0.008, 0.026), B, 0.002)
        for x in (-0.095, 0.095): box((x, h / 2 - 0.012, d / 2 + 0.002), (0.034, 0.030, 0.006), B, 0.002)
        with fine(): [box((x, h / 2 - 0.018, d / 2 + 0.006), (0.018, 0.012, 0.006), metal("brass"), 0.002) for x in (-0.095, 0.095)]
        with fine(): box((0.02, -0.06, d / 2 + 0.0025), (0.13, 0.085, 0.0012), paper((0.86, 0.80, 0.62)), 0.0002, tilt=(0, 0, 0.16)); words("0:37", 0.030, paint((0.55, 0.16, 0.14), wear=0.2), (0.02, -0.055, d / 2 + 0.0035))
        for x in (-1, 1):
            for z in (-1, 1): lathe([(0, 0.010), (0.010, 0.012), (0.012, 0.009), (0.012, 0)], B, (x * 0.25, -h / 2 + 0.001, z * 0.055), (0, -1, 0), 20, 7)


def sticker(i, c, z, w=0.10, turn=0.0):
    """One of the six in `stickers`."""
    if not now.hi: return
    x, y = i % 3, 1 - i // 3
    with at((c[0], c[1], z), 0, (0, turn)): flat(box((0, 0, 0), (w, w, 0.0008), print_(art("stickers"), w, w, crop=(x / 3, y / 2, (x + 1) / 3, (y + 1) / 2), rough=0.6, grime=0.6), 0.0002))


@model("bags", 330, 0.010, "y")
def case_green():
    """Pressed board, painted; wooden ribs; it's been to most of the stops."""
    P = leather((0.22, 0.36, 0.33), wear=0.7, crease=0.3); T = leather((0.36, 0.21, 0.12), wear=0.8); W = wood((0.60, 0.42, 0.25), varnish=0.5, wear=0.6); M = metal("dull", rust=0.35, grime=0.8); w, h, d = 0.70, 0.46, 0.21
    with at((0, h / 2 + 0.010, 0)):
        for s in (-1, 1): box((0, 0, s * d * 0.258), (w, h, d * 0.475), P, 0.030, cuts=5, puff=wob(9 + s, 0.5, 0.005), segs=5)
        for s in (-1, 1): sweep([(-0.009, -0.003), (0.009, -0.003), (0.009, 0.004), (-0.009, 0.004)], [(x, y, s * 0.012) for x, y in rrect(0, 0, w - 0.002, h - 0.002, 0.034, 6)][::-1], M, up=(0, 0, 1), closed=True)
        for x in (-0.22, 0.0, 0.22): sweep([(-0.004, -0.011), (0.004, -0.011), (0.004, 0.011), (-0.004, 0.011)], [(x, y, z) for z, y in rrect(0, 0, d + 0.005, h + 0.008, 0.036, 5)], W, up=(1, 0, 0), closed=True, smooth=50); [rivets((x, -h / 2 + 0.05, s * (d / 2 + 0.0068)), (x, h / 2 - 0.05, s * (d / 2 + 0.0068)), 4, (0, 0, s), 0.0035, M) for s in (-1, 1)]
        for x in (-1, 1):
            for y in (-1, 1):
                for z in (-1, 1): lump((x * (w / 2 - 0.024), y * (h / 2 - 0.024), z * (d / 2 - 0.022)), (0.034, 0.034, 0.032), T, 2, 0.0)
        tube(spline([(-0.08, h / 2 + 0.008, 0), (-0.076, h / 2 + 0.034, 0), (-0.05, h / 2 + 0.046, 0), (0.05, h / 2 + 0.046, 0), (0.076, h / 2 + 0.034, 0), (0.08, h / 2 + 0.008, 0)], 20), [0.008, 0.009, 0.0125, 0.0135, 0.0125, 0.009, 0.008], T, low=7); [box((x * 0.08, h / 2 + 0.008, 0), (0.034, 0.010, 0.030), M, 0.002) for x in (-1, 1)]
        for x in (-0.12, 0.12): box((x, h / 2 - 0.014, d / 2 + 0.003), (0.040, 0.036, 0.008), M, 0.002); box((x, h / 2 - 0.020, d / 2 + 0.008), (0.022, 0.016, 0.006), M, 0.002)
        for i, x, y, t, k in ((0, -0.11, -0.05, 0.12, 0.13), (3, 0.10, 0.05, -0.10, 0.12), (5, 0.29, -0.13, 0.2, 0.09), (2, -0.29, 0.10, -0.2, 0.10), (4, 0.12, -0.12, 0.3, 0.085)): sticker(i, (x, y), d / 2 + 0.0012, k, t)


@model("bags", 420, 0.008, "y")
def case_red():
    """A small one, round-cornered; on top of another, mostly."""
    L = leather((0.52, 0.16, 0.14), wear=0.5, rough=0.36); D = leather((0.30, 0.09, 0.08), wear=0.7); B = metal("brass", grime=0.6); w, h, d = 0.40, 0.28, 0.15; O = lambda q: [(x, y) for x, y in rrect(0, 0, w * q, h * q, 0.055, 7)]
    with at((0, h / 2 + 0.006, 0)):
        for s in (-1, 1): rings([[(x * k, y * k, s * z) for x, y in O(1)][::-1] for z, k in ((0.004, 1.0), (d / 2 - 0.022, 1.0), (d / 2 - 0.009, 0.985), (d / 2 - 0.002, 0.95), (d / 2, 0.90))], L, smooth=60); tube([(x, y, s * (d / 2 - 0.006)) for x, y in O(0.985)], 0.0042, D, closed=True, low=4); stitches([(x, y, s * (d / 2 + 0.0006)) for x, y in O(0.905)], cloth((0.85, 0.70, 0.55), dust=0), up=(0, 0, s))
        rings([[(x * 0.99, y * 0.99, z) for x, y in O(1)][::-1] for z in (-0.005, 0.005)], D, smooth=60)
        tube(spline([(-0.06, h / 2 + 0.002, 0), (-0.056, h / 2 + 0.026, 0), (0, h / 2 + 0.036, 0), (0.056, h / 2 + 0.026, 0), (0.06, h / 2 + 0.002, 0)], 18), [0.006, 0.007, 0.0105, 0.007, 0.006], D, low=6); [box((x * 0.06, h / 2 + 0.003, 0), (0.024, 0.007, 0.022), B, 0.002) for x in (-1, 1)]
        for x in (-0.115, 0.115): box((x, h / 2 - 0.016, d / 2 + 0.001), (0.026, 0.028, 0.006), B, 0.002); rod((x - 0.009, h / 2 - 0.010, d / 2 + 0.005), (x + 0.009, h / 2 - 0.010, d / 2 + 0.005), 0.0035, B, low=5)
        sticker(1, (0.09, -0.05), d / 2 + 0.0008, 0.075, 0.15)


@model("bags", 360, 0.012, "y")
def holdall():
    """Canvas, with leather ends to it; it's got a jumper in it."""
    C = cloth((0.36, 0.38, 0.30), 0.6, grime=0.8, dust=0.4, worn=0.7); T = leather((0.38, 0.22, 0.13), wear=0.7); B = metal("brass", grime=0.7); L = 0.54
    def f(u, v): a = u * TAU; x = (v - 0.5) * L; e = 1 - 0.16 * np.abs(v * 2 - 1) ** 3; sag = 0.022 * np.sin(v * 9.0 + 0.7) + 0.010 * np.sin(v * 23 + a * 2); y = np.sin(a) * 0.135 * e + 0.135; z = np.cos(a) * (0.125 + 0.02 * np.clip(-np.sin(a), 0, 1)) * e; y = np.maximum(y + np.clip(np.sin(a), 0, 1) ** 3 * (sag - 0.012), 0.002 + 0.0 * a); return x, y, -z
    sheet(lambda u, v: f(1 - v, u), 40, 36, C, low=(8, 14), smooth=70, size=(L, 0.82))
    for s in (-1, 1): rings([[(s * (L / 2 + k), 0.135 + math.sin(a) * 0.113 * q, -math.cos(a) * 0.107 * q) for a in np.linspace(0, TAU, 25 if now.hi else 15)[:-1]] for k, q in ((-0.03, 1.09), (0.002, 1.02), (0.010, 0.94), (0.012, 0.5), (0.013, 0.05))], T, smooth=50); tube([(s * (L / 2 + 0.004), 0.135 + math.sin(a) * 0.113, -math.cos(a) * 0.107) for a in np.linspace(0, TAU, 25)[:-1]], 0.005, T, closed=True, low=4)
    for x in (-0.12, 0.12):
        P = [(x, 0.135 + math.sin(a) * 0.142, math.cos(a) * 0.140) for a in np.linspace(-0.5, math.pi + 0.5, 22)]; sweep([(-0.002, -0.017), (0.003, -0.017), (0.003, 0.017), (-0.002, 0.017)], P, T, up=(1, 0, 0), smooth=50); [stitches([(x + e * 0.013, 0.135 + math.sin(a) * 0.1452, math.cos(a) * 0.1432) for a in np.linspace(0.1, 1.2, 6)], cloth((0.8, 0.7, 0.5), dust=0), up=(0, 0.5, 1)) for e in (-1, 1)]
    for s in (-1, 1): tube(spline([(-0.12, 0.225, s * 0.095), (-0.105, 0.29, s * 0.085), (0, 0.335 - 0.05 * (s > 0), s * (0.05 + 0.04 * (s > 0))), (0.105, 0.29, s * 0.085), (0.12, 0.225, s * 0.095)], 20), [0.006, 0.0075, 0.0095, 0.0075, 0.006], T, low=6)
    with fine(): tube([(x, 0.2690 + 0.022 * math.sin((x / L + 0.5) * 9.0 + 0.7) - 0.012 + 0.0, 0) for x in np.linspace(-0.24, 0.24, 30)], 0.004, B)
