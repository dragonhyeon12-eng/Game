"""What grows on the terrace, and out in the water by it: the cherry and the palm, without their leaves (tools/bake/cherry.py, palm.py)."""
from model import *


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


@model("terrace", 190, 0.020, "")
def cherry():
    """The tree on the terrace, without its blossom (tools/bake/cherry.py). Its foot's at the origin. (Third shape: say so here when it changes, or the old one's kept.)"""
    from cherry import limbs, skin
    for i, (P, R, deep) in enumerate(limbs()[0]): rings(skin(P, R, deep, [80, 40, 20, 12][deep] if now.hi else [16, 9, 6, 3][deep], now.hi, i), bark(), smooth=80)



@coat
def palm_bark(col=(0.52, 0.45, 0.38)):
    """A palm's: grey-brown, fine cracks running up it, darker in the grooves where each old leaf let go."""
    g = Graph("palm_bark"); c = lin(col); big = g.noise(4.0, 6, 0.6, v=g.pos); med = g.noise(24.0, 7, 0.66, v=g.pos); tiny = g.noise(150.0, 5, 0.7, v=g.pos); up = g.parts(g.pos)[2]
    grain = g.noise(1.0, 6, 0.62, v=g.pos, by=(46.0, 46.0, 5.0)); split = 1.0 - g.step(0.0, 0.05, g.f("ABSOLUTE", grain - 0.5)); band = g.noise(1.0, 4, 0.5, v=g.pos, by=(3.0, 3.0, 26.0))
    cc = g.mix(tuple(c * 0.55), tuple(np.minimum(c * 1.5, 1)), g.step(0.28, 0.72, big * 0.3 + med * 0.35 + band * 0.35)); cc = g.mix(cc, tuple(c * 0.24), split * 0.7); cc = g.mix(cc, tuple(lin((0.62, 0.60, 0.54))), g.step(0.56, 0.74, g.noise(8.0, 6, 0.68, v=g.pos)) * 0.55); cc = g.mix(cc, tuple(lin((0.40, 0.40, 0.20))), g.step(0.54, 0.70, g.noise(13.0, 6, 0.68, v=g.pos) + g.step(0.9, 0.0, up) * 0.12) * 0.5)
    return g.done(cc, 0.84 + (med - 0.5) * 0.2, 0.0, (med - 0.5) * 0.004 + (band - 0.5) * 0.004 - split * 0.004 + (tiny - 0.5) * 0.0014, 0.5, 0.0)


@model("terrace", 150, 0.020, "")
def palm():
    """The palm on its round in the water, without its fronds (tools/bake/palm.py). Its crown's 3.30 over the origin."""
    from palm import trunk, fronds, CROWN
    n = 220 if now.hi else 20; P, q = trunk(n); T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); m = 72 if now.hi else 13; a = np.arange(m) / m * TAU; R = []; B = palm_bark(); x = unit(np.cross(T[0], (0, 0, 1.0))); rg = np.random.default_rng(4)
    s = np.linspace(0, 1, n)
    for i in range(n):
        x = unit(x - T[i] * (x @ T[i])); y = np.cross(T[i], x); w = 1 + 0.030 * np.sin(3 * a + s[i] * 4) + 0.020 * np.sin(5 * a - s[i] * 9)
        if now.hi: h = s[i] * 3.4 + 0.012 * np.sin(2 * a + s[i] * 30) + 0.006 * np.sin(5 * a + 1); f = np.mod(h / (0.088 - 0.030 * s[i]), 1.0); w = w + 0.060 * f ** 2.4 - 0.050 * np.exp(-f * 14) + 0.012 * np.sin(23 * a + 3 * np.sin(s[i] * 40)); w = w * (1 + 0.30 * math.exp(-s[i] * 26) * (1 + 0.35 * np.sin(17 * a) * np.sin(9 * a + 2)))
        else: w = w * (1 + 0.30 * math.exp(-s[i] * 26)) + 0.012
        R.append(P[i] + (x[None] * np.cos(a)[:, None] + y[None] * np.sin(a)[:, None]) * (q[i] * w)[:, None])
    rings(np.array(R), B, smooth=70)
    G = cloth((0.52, 0.50, 0.28), 0.25, grime=0.7, worn=0.4); D = cloth((0.56, 0.42, 0.28), 0.5, grime=0.8, worn=0.7)
    for k, (F, U, age, _) in enumerate(fronds()):                     # where each frond comes off: broad, hollow, clasping the trunk
        F = F[:7]; U = U[:7]; t = np.gradient(F, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True); X = np.cross(t, U); F = np.concatenate([[F[0] - unit(F[0] - CROWN + (0, 0.001, 0)) * 0.03 - (0, 0.13, 0)], F]); X = np.concatenate([X[:1], X]); U = np.concatenate([U[:1], U]); z = np.linspace(0, 1, 8); j = 14 if now.hi else 5; b = np.arange(j) / j * TAU
        rings([F[i] + (X[i][None] * np.cos(b)[:, None] * (0.085 * (1 - z[i]) ** 1.3 + 0.016) + U[i][None] * (np.sin(b) + 0.55 * np.cos(b) ** 2)[:, None] * (0.024 * (1 - z[i]) + 0.012))[::-1] for i in range(8)], G if age < 0.75 else D, smooth=70)
    for k in range(15):                                                # what's left of the last ones, cut or broken off
        c = k * 2.39996; h = 2.94 - 0.030 * k; d = np.array((math.cos(c), 0, math.sin(c))); w_ = np.array((-d[2], 0, d[0])); l = rg.uniform(0.07, 0.17); e = rg.uniform(0.75, 1.15); p0 = np.array([np.interp(h, P[:, 1], P[:, i]) for i in range(3)]) + d * 0.075; v = d * math.cos(e) + np.array((0, math.sin(e), 0)); u = np.cross(w_, v); j = 14 if now.hi else 6; b = np.arange(j) / j * TAU
        rings([p0 + v * l * f + (w_[None] * np.cos(b)[:, None] * (0.066 - 0.030 * f) + u[None] * (np.sin(b) - 0.5 * np.cos(b) ** 2)[:, None] * (0.020 - 0.005 * f)) for f in ((-0.35, 0.0, 0.5, 0.94, 1.0) if now.hi else (-0.35, 0.3, 1.0))], D, smooth=60)
    with fine():
        for k in range(70): c = rg.uniform(0, TAU); h = rg.uniform(2.72, 3.36); d = np.array((math.cos(c), 0, math.sin(c))); o = np.array([np.interp(h, P[:, 1], P[:, i]) for i in range(3)]) + d * 0.125; tube([o, o + (rg.normal(0, 0.05), rg.uniform(-0.10, 0.10), rg.normal(0, 0.05)), o + d * 0.03 + (rg.normal(0, 0.07), rg.uniform(-0.22, 0.05), rg.normal(0, 0.07))], 0.0022, D)
    S_ = cloth((0.66, 0.52, 0.26), 0.3, grime=0.5); N = [plastic((0.46, 0.50, 0.22), 0.42, 0.6, 0.3, 0.7, 0.8), plastic((0.62, 0.50, 0.24), 0.45, 0.7, 0.3, 0.8, 0.9)]
    for k in range(8):
        c = [0.3, 0.75, 1.3, 2.9, 3.4, 4.9, 5.2, 5.7][k]; d = np.array((math.cos(c), 0, math.sin(c))); y = [3.02, 2.90, 3.05, 2.98, 2.88, 3.03, 2.86, 2.96][k]; o = np.array([np.interp(y, P[:, 1], P[:, i]) for i in range(3)]) + d * (0.245 + 0.03 * (k % 3)); r_ = 0.098 + 0.012 * (k % 2)
        lathe([(-0.118, 0.0), (-0.108, 0.030), (-0.070, 0.074), (-0.010, r_ - 0.002), (0.045, r_ * 0.94), (0.085, 0.062), (0.104, 0.030), (0.108, 0.0)], N[k % 2], o, unit(d * -0.28 + (0.1 * math.sin(k * 3), 1.0, 0.1 * math.cos(k * 5))), n=30, low=9, smooth=80, puff=wob(k, 0.10, 0.006)); tube(spline([o + (0, 0.10, 0), o + (0, 0.17, 0) - d * 0.05, np.array((0, y + 0.30, 0)) + d * 0.08], 8), [0.010, 0.012, 0.016], S_, low=5)


@model("terrace", 128, 0.020, "")
def palm_round():
    """What the palm stands on: 14 cut stones, a coping, and sandy earth. 1.24 out from its middle; from 0.62 under to 0.30 over."""
    S_ = [stone((0.90, 0.77, 0.66), 0.86, 0.6, 0.1, moss=0.25, veins=0.2, spots=0.4, grain=0.7), stone((0.86, 0.72, 0.62), 0.86, 0.7, 0.1, moss=0.35, veins=0.2, spots=0.4, grain=0.7)]; rg = np.random.default_rng(6); M = concrete((0.66, 0.60, 0.54), grime=0.9)
    lathe([(0.24, 0.985), (0.14, 1.075), (-0.62, 1.155)][::-1], M, low=28); lathe([(0.10, 0.985), (0.24, 0.985)][::-1], M, low=28)
    def block(a0, a1, r0, r1, y0, y1, m, seed):
        n = 9 if now.hi else 3; g = rg.normal(0, 0.006, 3); out = []
        for i, a in enumerate(np.linspace(a0, a1, n)):
            k = 0.94 if now.hi and i in (0, n - 1) else 1.0; X = rrect((r0 + r1) / 2 + g[0], (y0 + y1) / 2 + g[1], (r1 - r0) * k, (y1 - y0) * k, 0.022, 4) if now.hi else [((r0 if u < 0 else r1) + g[0], (y0 if v < 0 else y1) + g[1]) for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            out.append([(math.cos(a) * u, v, math.sin(a) * u) for u, v in X])
        rings(out, m, smooth=40, puff=wob(seed, 0.12, 0.010) if now.hi else None)
    for k in range(14):
        a = k * TAU / 14
        for c, (y0, y1, off) in enumerate(((-0.62, -0.235, 0.0), (-0.225, 0.135, 0.5))): e = a + off * TAU / 14; block(e + 0.006, e + TAU / 14 - 0.006, 1.02, 1.19, y0, y1, S_[(k * 3 + c) % 2], k * 7 + c)
    for k in range(11): a = k * TAU / 11 + 0.13; block(a + 0.005, a + TAU / 11 - 0.005, 0.955, 1.245, 0.145, 0.285 + 0.004 * (k % 3), S_[(k * 5) % 3 % 2], 60 + k)
    E = stone((0.66, 0.55, 0.42), 0.96, 0.5, 0.2, moss=0.3, veins=0.0, spots=0.6, grain=1.0); lathe([(0.205, 0.98), (0.215, 0.80), (0.245, 0.45), (0.255, 0.20), (0.255, 0.0)], E, low=20, puff=wob(5, 0.22, 0.03), smooth=80)
    for k in range(16 if now.hi else 7): a = rg.uniform(0, TAU); q = rg.uniform(0.35, 0.88); lump((math.cos(a) * q, 0.225 + 0.02 * (1 - q), math.sin(a) * q), rg.uniform(0.03, 0.075, 3) * (1, 0.6, 1), S_[k % 2], k, 0.3, 4)
    H = plastic((0.50, 0.38, 0.24), 0.6, 0.8, 0.5, 0.9, 0.9); lathe([(-0.112, 0.0), (-0.10, 0.034), (-0.06, 0.076), (0.0, 0.098), (0.05, 0.090), (0.09, 0.056), (0.108, 0.022), (0.110, 0.0)], H, (0.52, 0.315, 0.42), unit((0.8, 0.12, 0.5)), low=9, smooth=80, puff=wob(9, 0.10, 0.007))