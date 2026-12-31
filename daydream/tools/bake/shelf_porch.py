"""Models: what's round the house on the hill, and by the line."""
from model import *
from prints import art


@model("porch", 190, 0.020, "")
def porch_hood():
    """A small roof over a door, on two brackets: against a wall at z = 0; its brackets' feet are at y = 0. 1.70 wide, 0.66 out."""
    W = painted_wood((0.95, 0.94, 0.92), wear=0.6, grime=0.8, crack=0.6); S_ = [wood(c, varnish=0.0, wear=0.7, grey=0.7, grime=0.8) for c in ((0.60, 0.60, 0.64), (0.68, 0.68, 0.71), (0.54, 0.55, 0.60))]; tilt = 0.38; c, s_ = math.cos(tilt), math.sin(tilt); on = lambda u, h: (0.60 - u * s_ + h * c, u * c + h * s_)          # u: down the slope; h: off it
    y, z = on(0.34, -0.018); box((0, y, z), (1.60, 0.022, 0.68), W, 0.003, tilt=(tilt, 0, 0), cuts=4)
    for i in range(4):
        n = 11; x = -0.83; u = 0.10 + i * 0.165
        if now.hi:
            while x < 0.82: w = min(r(0.11, 0.19), 0.84 - x); y, z = on(u + jit(0.004), 0.006 + jit(0.001)); box((x + w / 2, y, z), (w - 0.005, 0.012, 0.215), S_[int(r(0, 3))], 0.002, tilt=(tilt - 0.045, 0, 0)); x += w
        else: y, z = on(u, 0.006); box((0.0, y, z), (1.66, 0.012, 0.215), S_[1], 0, tilt=(tilt - 0.045, 0, 0))
    y, z = on(0.690, -0.022); box((0, y, z), (1.64, 0.075, 0.020), W, 0.003, tilt=(tilt * 0.0, 0, 0), cuts=4); box((0, 0.615, 0.012), (1.66, 0.05, 0.024), metal("dull", grime=0.8), 0.003)
    for s in (-1, 1):
        x = s * 0.66; box((x, 0.250, 0.028), (0.062, 0.50, 0.056), W, 0.006, cuts=2); y, z = on(0.33, -0.060); box((x, y, z), (0.056, 0.060, 0.60), W, 0.005, tilt=(tilt, 0, 0)); sweep([(-0.024, -0.022), (0.024, -0.022), (0.024, 0.022), (-0.024, 0.022)], spline([(x, 0.045, 0.050), (x, 0.10, 0.20), (x, 0.215, 0.345), (x, 0.335, 0.430)], 14 if now.hi else 5), W, up=(1, 0, 0), smooth=40); [bolt((x, k, 0.056), (0, 0, 1), 0.007, metal("dull", rust=0.5), low=False) for k in (0.06, 0.44)]


@model("porch", 210, 0.018, "y")
def stone_steps():
    """Two, worn in the middle: against a wall at z = 0. The top one's 0.20 high."""
    S = stone((0.76, 0.73, 0.71), grime=0.7, moss=0.35, dust=0.2, veins=0.2, spots=0.6)
    for y, z, w, k in ((0.10, 0.35, 1.70, 1), (-0.03, 0.70, 1.92, 2)):
        W = wob(k + 20, 0.35, 0.010); box((0, y - 0.05, z - 0.01), (w, 0.30, 0.44), S, 0.020, cuts=10, segs=4, puff=lambda Q, W=W, z=z: W(Q) - np.array([0, 1, 0]) * 0.016 * np.exp(-(Q[:, :1] / 0.36) ** 2) * (Q[:, 1:2] > 0) * np.clip((Q[:, 2:] - z + 0.25) / 0.45, 0, 1))


@model("porch", 230, 0.016, "")
def window_box():
    """1.20 long: planks, two brackets, and earth. Against a wall at z = 0; its rim's at y = 0."""
    W = wood((0.62, 0.44, 0.29), varnish=0.1, wear=0.8, grey=0.35, grime=0.8); M = iron(rust=0.4)
    for y in (-0.045, -0.140): box((0, y, 0.255), (1.20, 0.090, 0.018), W, 0.004, cuts=4, puff=wob(3, 0.3, 0.003))
    for s in (-1, 1): box((s * 0.591, -0.093, 0.140), (0.018, 0.184, 0.212), W, 0.004)
    box((0, -0.093, 0.026), (1.16, 0.184, 0.016), W, 0.003); box((0, -0.178, 0.140), (1.16, 0.016, 0.21), W, 0.003); box((0, -0.040, 0.140), (1.16, 0.02, 0.21), stone((0.22, 0.16, 0.12), 1.0, spots=1.0, grain=1.0), 0.0, cuts=14, puff=wob(9, 0.07, 0.014), faces="Y")
    for s in (-1, 1): sweep([(-0.014, -0.003), (0.014, -0.003), (0.014, 0.003), (-0.014, 0.003)], curve([(s * 0.42, -0.36, 0.005), (s * 0.42, -0.192, 0.006), (s * 0.42, -0.192, 0.262)], 0.012, 3), M, up=(1, 0, 0)); rod((s * 0.42, -0.33, 0.012), (s * 0.42, -0.197, 0.225), 0.0055, M, low=5)
    with fine(): [screw((s * 0.565, y + d, 0.2642), (0, 0, 1), 0.0045, M) for s in (-1, 1) for y in (-0.045, -0.140) for d in (-0.02, 0.02)]


@model("porch", 300, 0.010, "", angle=120)
def geraniums():
    """What grows in that: 1.1 long, 0.3 high."""
    G = [cloth(c, 0.3, rough=0.62, grime=0.2, second=(0.40, 0.52, 0.24), worn=0.0) for c in ((0.24, 0.40, 0.15), (0.30, 0.47, 0.18), (0.20, 0.34, 0.14))]; P = [cloth(c, 0.2, rough=0.7, grime=0.05, worn=0.0) for c in ((0.95, 0.52, 0.62), (0.97, 0.70, 0.76), (0.88, 0.32, 0.42))]; q = np.random.default_rng(5)
    def leaf(c, size, turn, lean, m):          # (round, a notch where its stalk is, its edge scalloped)
        k = 14 if now.hi else 7
        def f(u, v): a = (u - 0.5) * (TAU - 0.7); e = size * (1 + 0.07 * np.cos(a * 7)) * v; return np.sin(a) * e, 0.22 * e * v + 0.10 * size * np.cos(a * 3.5) * v ** 2, np.cos(a) * e
        with at(c, turn, (lean, 0)): sheet(f, k, 3 if now.hi else 1, m, solid=0.0, low=(7, 1), two=True)
    for i in range(46):
        x = q.uniform(-0.54, 0.54); h = q.uniform(0.02, 0.20); out = q.uniform(-0.09, 0.10) + 0.05 * (h < 0.08); leaf((x, h, 0.14 + out), q.uniform(0.030, 0.052), q.uniform(0, 6.28) if out < 0.02 else q.normal(0, 0.7), q.uniform(0.1, 0.9), G[i % 3])
    for i in range(13):
        x = -0.52 + i * 0.087 + q.normal(0, 0.015); h = q.uniform(0.16, 0.29); z = 0.14 + q.uniform(-0.05, 0.11); m = P[[0, 0, 1, 0, 2][i % 5]]; tube(spline([(x + q.normal(0, 0.02), -0.03, 0.14), (x + q.normal(0, 0.01), h * 0.5, 0.14 + (z - 0.14) * 0.4), (x, h, z)], 8 if now.hi else 3), 0.0028, G[1], n=6, low=3)
        if now.hi:
            for j in range(22):
                d = unit(q.normal(0, 1, 3) + [0, 0.45, 0.25]); a = q.uniform(0, 6.28); c = np.array((x, h + 0.012, z)) + d * 0.030; t = unit(np.cross(d, [0.3, 0.2, 1.0])); b = np.cross(d, t)
                for k in range(5): e = a + k * TAU / 5; w = t * math.cos(e) + b * math.sin(e); lump(c + w * 0.0068 + d * 0.002, (0.0125, 0.006, 0.0125), m, 1, 0.0, n=1, smooth=180)
        else: lump((x, h + 0.012, z), (0.078, 0.070, 0.078), m, i, 0.25, n=1, smooth=180)


@model("porch", 200, 0.014, "")
def garden_bench():
    """1.50 long, cast ends, oak slats; its front's +z."""
    W = wood((0.60, 0.43, 0.28), varnish=0.15, wear=0.8, grey=0.35, grime=0.7); I = iron((0.16, 0.20, 0.18), wear=0.6, rust=0.3)
    for i in range(4): z = 0.200 - i * 0.108; box((0, 0.452 - 0.020 * i + 0.018 * (i == 3), z), (1.50, 0.026, 0.094), W, 0.007, cuts=6, tilt=(0.05 * i, 0, 0), puff=wob(i + 4, 0.4, 0.003))
    for i in range(3): k = i * 0.125; box((0, 0.575 + k, -0.205 - k * 0.24), (1.50, 0.098, 0.024), W, 0.007, cuts=6, tilt=(-0.23, 0, 0), puff=wob(i + 14, 0.4, 0.003))
    F = [(-0.022, -0.012), (0.022, -0.012), (0.022, 0.012), (-0.022, 0.012)]; n = 16 if now.hi else 6
    for s in (-1, 1):
        x = s * 0.62; sweep(F, spline([(x, 0.0, 0.250), (x, 0.13, 0.205), (x, 0.32, 0.225), (x, 0.428, 0.255)], n), I, up=(1, 0, 0)); sweep(F, spline([(x, 0.0, -0.285), (x, 0.14, -0.200), (x, 0.36, -0.195), (x, 0.60, -0.232), (x, 0.885, -0.300)], n + 2), I, up=(1, 0, 0)); sweep(F, [(x, 0.432, 0.250), (x, 0.375, -0.195)], I, up=(1, 0, 0)); sweep(F, spline([(x, 0.425, 0.235), (x, 0.56, 0.225), (x, 0.635, 0.170), (x, 0.640, 0.0), (x, 0.655, -0.235)], n), I, up=(1, 0, 0)); sweep([(-0.012, -0.007), (0.012, -0.007), (0.012, 0.007), (-0.012, 0.007)], spline([(x, 0.13, 0.205), (x, 0.225, 0.08), (x, 0.235, -0.07), (x, 0.14, -0.200)], n), I, up=(1, 0, 0)); [box((x, 0.006, z), (0.07, 0.012, 0.06), I, 0.004) for z in (0.252, -0.287)]
        with fine(): [bolt((x, 0.4665 - 0.020 * i + 0.018 * (i == 3), 0.200 - i * 0.108), (0, 1, 0), 0.007, metal("dull", rust=0.4)) for i in range(4)]; [bolt((x, 0.578 + i * 0.125, -0.190 - i * 0.030), (0, 0.23, 1), 0.007, metal("dull", rust=0.4)) for i in range(3)]


@model("porch", 210, 0.014, "")
def picket_post():
    """For a garden gate that's gone: 1.06 high."""
    W = painted_wood((0.95, 0.94, 0.91), wear=0.8, grime=0.9, crack=0.8); box((0, 0.46, 0), (0.110, 0.98, 0.110), W, 0.008, cuts=6, puff=wob(3, 0.25, 0.005)); box((0, 0.962, 0), (0.150, 0.030, 0.150), W, 0.008); box((0, 0.990, 0), (0.118, 0.028, 0.118), W, 0.006, taper=(0.5, 0.5)); box((0, 0.10, 0), (0.128, 0.20, 0.128), W, 0.006)
    with fine(): [rod((s * 0.055, y, 0.0), (s * 0.063, y, 0.0), 0.006, metal("dull", rust=0.8)) for s in (-1, 1) for y in (0.25, 0.62)]


@model("porch", 210, 0.014, "")
def pickets():
    """1.44 of a low fence, along x: four, on two rails."""
    W = painted_wood((0.95, 0.94, 0.91), wear=0.8, grime=0.9, crack=0.8); [box((0, y, -0.026), (1.44, 0.062, 0.030), W, 0.004, cuts=5, puff=wob(k, 0.5, 0.004)) for k, y in ((3, 0.25), (5, 0.62))]
    for i in range(4):
        x = -0.54 + i * 0.36; h = 0.80 + 0.02 * math.sin(i * 2.6 + 1); lean = [0.012, -0.018, 0.006, 0.028][i]; f = wob(i + 9, 0.3, 0.004); o = None
        with at((x, 0, 0), 0.0, (0, lean)): plate([(-0.036, -0.04), (0.036, -0.04), (0.036, h), (0.020, h + 0.035), (0, h + 0.072), (-0.020, h + 0.035), (-0.036, h)], (-0.011, 0.012), W, bev=0.003)
        with fine(): [screw((x + d, y, 0.0125), (0, 0, 1), 0.0042, metal("dull", rust=0.9)) for y in (0.245, 0.615) for d in (-0.012, 0.014)]


@model("porch", 170, 0.020, "")
def pipe_mouth():
    """The end of a big old pipe, in a wall at x = 0, looking along +x: 1.15 across inside, eight bolts, bars hinged open."""
    I = iron((0.30, 0.22, 0.18), wear=0.3, rust=0.9, grime=0.7); lathe([(-0.10, 0.575), (0.055, 0.575), (0.062, 0.582), (0.062, 0.628), (0.050, 0.640), (0.020, 0.642), (0.014, 0.706), (0.0, 0.712)], I, d=(1, 0, 0), low=36, smooth=35, puff=wob(3, 0.3, 0.004))
    for a in np.arange(10) * TAU / 10 + 0.3: bolt((0.0145, math.cos(a) * 0.674, math.sin(a) * 0.674), (1, 0, 0), 0.020, metal("dull", rust=0.9), low=False)
    if now.hi: [box((0.0635, math.cos(a) * 0.604, math.sin(a) * 0.604), (0.002, 0.010, 0.03), I, 0.001, tilt=(-a, 0, 0)) for a in np.linspace(0, TAU, 40)[:-1]]
