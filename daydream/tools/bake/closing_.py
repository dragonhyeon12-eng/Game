"""16, the shopping district after closing: the same hall with its roof fallen in, and what was never there behind it. (scripts/places/closing.gd)
It's lit by the moon through what's left of the roof, the green boxes over the ways out, a drinks machine, and the few lamps left on for the watchman. The loudspeakers' lamps, the car's and the way out's are pictures of their own: the game puts them on."""
import json, os
from how import *
import mall
from mall import slats, slats_back, sheet, front, shelf_, shelves, counter, cafe, trolley, lamp_post, mix, soft

W, L_, F, PARK, WW, WN, TOP, SHOP, DEEP, UP = 12.0, 26.0, (0.0, 5.0, 10.0), -5.0, 18.0, -70.0, 26.0, 12.5, -104.0, 18.0; ISLE, TURN = np.array([0.0, 10.0, -50.0]), np.array([38.0, 0.0, 6.0]); LOOPS = (-78.0, -84.0, -90.0, -96.0); EAVE, RIDGE, BAY = 15.0, 20.6, 3.06
CREAM, PINK, SAGE, CON, STONE = (np.array(c) for c in ((0.78, 0.74, 0.69), (0.72, 0.56, 0.54), (0.48, 0.55, 0.50), (0.47, 0.46, 0.46), (0.62, 0.58, 0.54))); OCHRE, SLATE, CLAY = np.array((0.64, 0.57, 0.44)), np.array((0.50, 0.53, 0.60)), np.array((0.64, 0.51, 0.45))
STEEL_, DARKM, BONE, OAK, BRASS, RUST = (0.52, 0.51, 0.51), (0.17, 0.165, 0.175), (0.62, 0.60, 0.57), (0.36, 0.27, 0.20), (0.50, 0.41, 0.28), (0.30, 0.185, 0.115); BLACK = (0.018, 0.017, 0.018); T = lambda c: tuple(np.clip(np.asarray(c, float), 0, 1))
KNOWN = {(0, -1, 4): (2, 1), (0, -1, 0): (3, 2), (0, 1, 0): (1, 3), (1, 1, 1): (2, 4), (1, -1, 3): (1, 5), (0, 1, 4): (0, 6), (1, 1, 3): (1, 7)}
CLIMBS = [((4.4, 0, -6.4), 0.0, 5.0, 8.6), ((-4.4, 5, 6.4), math.pi, 5.0, 8.6), ((10.0, 7.5, -50.0), math.pi / 2, 2.5, 5.5), ((14.0, 7.5, -54.0), 0.0, 5.0, 8.6), ((-0.4, 0, -58.2), math.pi / 2, 5.0, 8.6), ((-12.0, SHOP, -62.6), math.pi, 13.6, 23.4), ((8.0, 0, -40.0), 0.0, 5.0, 8.6)]          # (closing.gd, _climbs)
SIGNS = [((-9.0, PARK + 3.3, 6.0), 0.5), ((12.2, PARK + 3.3, 6.0), -0.5), ((29.6, PARK + 3.3, 6.0), -0.5), ((26.0, 2.75, 6.0), 0.5), ((-9.0, 9.35, -25.9), 0.0), ((-13.6, 2.95, 12.0), 0.5), ((14.0, 10.6, -28.1), 1.0), ((-16.8, SHOP + 2.55, -98.0), 0.5), ((-19.0, UP + 2.7, -80.0), 0.0), ((0.0, 3.8, -26.1), 0.0)]
STUCK = 3.5; PLANTERS = [((0, 0, 4.0), 2.4), ((-9.0, 5, -20.5), 1.4), ((9.0, 5, 6.0), 1.0), ((8.5, 0, 17), 1.4), ((-5.0, 0, -15.0), 1.6), ((8.6, 10, -6.0), 1.0), ((-8.6, 10, 5.0), 1.0)]
WHO = np.array(json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "closing_who.json")))); HALF, ROUND = 12.6, 1.15; LONG = HALF * 4 + 2 * math.pi * ROUND
def rough(p, k=1.0, seed=0.0): x, y, z = (np.asarray(q, float) * k for q in p); return (np.sin(x * 1.3 + 1.7 * np.sin(z * 0.9 + seed)) * np.cos(y * 1.9 + z * 0.7 + seed * 1.3) + 0.5 * np.sin(x * 2.9 + y * 2.3 + seed * 2.1) * np.cos(z * 3.1 - x * 0.6 + seed)) / 1.5
def free(p, r=0.7): return np.min(np.linalg.norm(WHO - np.asarray(p, float), axis=1)) > r          # (nobody's standing there)
def around(f, r, y): return np.array([TURN[0] - math.cos(f) * r, y, TURN[2] + math.sin(f) * r])
def step(a, b, x): t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def grime(P, N, base, foot=0.0, wet=0.0, high=5.0):
    """A wall nobody's washed: darker at the foot and under the ceiling, water's come down it in streaks."""
    P = np.asarray(P, float); side = np.abs(np.asarray(N, float)[..., 1]) < 0.5; along = P[..., 0] + P[..., 2]; y = P[..., 1]; k, k2 = rough((P[..., 0], y, P[..., 2]), 0.7, 1.0), rough((P[..., 0], y * 1.3, P[..., 2]), 2.1, 6.0); f = 1 + 0.10 * k + 0.07 * k2; s = rough((along * 2.6, y * 0.16, along * 0.5), 1.0, 4.0 + wet)
    down = step(0.05, 0.75, s) * step(-0.6, 0.5, rough((along, 0 * y, along), 0.23, 2.0) + wet); f = f * np.where(side, 1 - 0.50 * down, 1); up = np.mod(y - foot, high); f = f * np.where(side, 1 - 0.34 * np.exp(-up / 0.35) - 0.18 * np.exp(-(high - up) / 0.5), 1); c = np.asarray(base, float) * f[..., None]
    rust = (down * step(0.4, 0.9, k2 + 0.3) * 0.5 * side)[..., None]; return np.clip(c * (1 - rust) + np.array((0.34, 0.235, 0.15)) * rust, 0.015, 1)


def trodden(P, N, base):
    """A floor: dust at the edges of things, dark where it's been wet."""
    P = np.asarray(P, float); k, k2 = rough((P[..., 0], 0 * P[..., 1], P[..., 2]), 0.55, 3.0), rough((P[..., 0], 0 * P[..., 1], P[..., 2]), 1.7, 8.0); f = 1 + 0.12 * k + 0.08 * k2 - 0.42 * step(0.35, 0.85, k + 0.25 * k2); return np.clip(np.asarray(base, float) * f[..., None], 0.015, 1)


def fringe(b, axis, at_, u0, u1, v0, v1, thick, col, rng, deep=0.42, sides="lrt", kind=PLAIN, bars=True):
    """Where a wall's been gone through: broken plaster all round the hole, brick behind it, a few ends of iron. axis 2: the wall's along x, at z = at_; axis 0: along z, at x = at_. The hole: u0..u1 along it, v0..v1 up."""
    P3 = (lambda u, v, w: np.array([u, v, at_ + w])) if axis == 2 else (lambda u, v, w: np.array([at_ + w, v, u])); h = thick / 2
    for s in sides:
        a, c = {"l": ((u0, v0), (u0, v1)), "r": ((u1, v0), (u1, v1)), "t": ((u0, v1), (u1, v1)), "b": ((u0, v0), (u1, v0))}[s]; into = {"l": (1, 0), "r": (-1, 0), "t": (0, -1), "b": (0, 1)}[s]; long = math.hypot(c[0] - a[0], c[1] - a[1]); n = max(5, int(long / 0.17)); t = np.linspace(0, 1, n + 1); d = np.abs(rng.normal(0, 1, n + 1)); d = deep * np.clip(0.10 + 0.30 * d + 0.28 * np.sin(t * long * 1.9 + rng.uniform(0, 6)) ** 2, 0.03, 1.0)
        d[[0, -1]] = np.maximum(d[[0, -1]], deep * 0.6); d2 = np.clip(d * rng.uniform(0.55, 0.95, n + 1), 0.02, None); pt = lambda i, q, w: P3(a[0] + (c[0] - a[0]) * t[i] + into[0] * q, a[1] + (c[1] - a[1]) * t[i] + into[1] * q, w)
        for w, dd, nn in ((h, d, 1.0), (-h, d2, -1.0)):          # the faces
            A = np.array([pt(i, -0.02, w * 1.004) for i in range(n + 1)]); B = np.array([pt(i, dd[i], w * 1.004) for i in range(n + 1)]); g = grid(np.stack([A, B]), None, np.stack([np.stack([t * long, 0 * t], -1), np.stack([t * long, dd], -1)]), long, deep, T(col), kind); v = np.zeros(3); v[axis] = nn; b.add(turned_(g, v))
        A, M, B = np.array([pt(i, d[i], h) for i in range(n + 1)]), np.array([pt(i, (d[i] + d2[i]) / 2 - 0.05 * (i % 2), rng.uniform(-0.4, 0.4) * h) for i in range(n + 1)]), np.array([pt(i, d2[i], -h) for i in range(n + 1)]); g = grid(np.stack([A, M, B]), None, np.stack([np.stack([t * long, 0 * t + q], -1) for q in (0, h, 2 * h)]), long, thick, T(np.array((0.36, 0.25, 0.20))), BRICK); v = np.zeros(3); v[0 if axis == 2 else 2], v[1] = into; b.add(turned_(g, v))
        if bars:
            for i in range(1, n, 3):
                q = pt(i, d2[i] * 0.7, rng.uniform(-0.5, 0.5) * h); o = np.zeros(3); o[0 if axis == 2 else 2], o[1] = into; r = np.cumsum([o * 0.12 + rng.normal(0, 0.03, 3) for _ in range(3)], axis=0); b.tube(np.concatenate([[q], q + r]), 0.007, RUST, METAL, 5)


def part_of(c):
    """Which part of it that's in: the game only draws those you can see into (closing.gd, _look_out)."""
    x, y, z = c
    if y < -0.55 and x < 30.2: return "park"
    if x > 29.9 and z > -10: return "ramp"
    if SHOP - 0.45 < y < SHOP + 4.3 and z < WN - 0.45 and x > -17.2: return "store"
    if y > UP - 0.45 and z < WN - 0.4 and x > 7.9: return "top"
    return "stair" if z < WN - 0.45 else "well" if z < -26.35 else "back" if x < -17.35 else "way" if x > 12.45 and y < 4 and 4 < z < 8 else ""


def turned_(g, way):
    """Whichever way it was made, it faces `way`."""
    way = np.asarray(way, float); a, c, d = (g.P[g.F[:, i]] for i in range(3))
    if (np.cross(c - a, d - a) @ way).sum() < 0: g.F = g.F[:, ::-1].copy()
    if (g.N @ way).sum() < 0: g.N = -g.N
    return g


def fine(b, which, cell, colour):
    from lines_ import fine as f; f(b, which, cell, colour)


# ---------------------------------------------------------------- what's in more than one part of it

def broken_rail(b, m, L, rng):
    """A glass edge, as it's left: some panes whole, some with only their corners, some gone; the wood split here and there. In m: along x."""
    n = max(1, int(round(L / 1.55))); w = L / n; was = b.here; b.here = m
    for i in range(n):
        x = i * w; k = rng.random(); b.put("rail_bay", (x, 0, 0), 0.0, big=(w / 1.55, 1, 1), tint=T(np.array((0.62, 0.60, 0.58)) * rng.uniform(0.85, 1.1))); g = (0.60, 0.68, 0.67); a, c, y0, y1 = x + 0.02, x + w - 0.02, 0.10, 1.03
        if k < 0.42 or L < 1.3: b.box((x + w / 2, 0.565, 0), (w - 0.022, 0.93, 0.014), g, GLASS)
        elif k < 0.80:                     # what's left in the shoe
            m_ = 8; X = np.linspace(a, c, m_ + 1); Y = np.clip(y0 + np.abs(rng.normal(0.10, 0.22, m_ + 1)) + 0.5 * step(0.6, 1.0, np.abs(np.linspace(-1, 1, m_ + 1) + rng.uniform(-0.3, 0.3))), y0 + 0.03, y1)
            for s in (1, -1): g_ = grid(np.stack([np.stack([X, 0 * X + y0, 0 * X + s * 0.006], -1), np.stack([X, Y, 0 * X + s * 0.006], -1)]), None, np.stack([np.stack([X, 0 * X], -1), np.stack([X, Y], -1)]), w, 0.9, (0.62, 0.72, 0.71), GLASS); b.add(turned_(g_, m[:3, 2] * 0 + [0, 0, s]))
    b.box((L - 0.012, 0.56, 0), (0.022, 1.00, 0.045), BRASS, METAL, r=0.004); b.here = was


def climb(b, foot, turn, rise, run, k, sides=False):
    """What an escalator has besides its steps and its sides: rubber, brushes, lamps that are out, the plates you step on to. sides: those too."""
    with at(b, foot, turn):
        ends = (rise + foot[1] < 25.5 and k != 6, True); side = CREAM * 0.88; tilt = math.atan2(rise, run)
        for e in (-1.05, 1.05):
            a, c = np.array([e, 0.955, 0.0]), np.array([e, rise + 0.955, -run]); lo = [a + [0, 0, 0.55]] + [np.array([e, 0.955 - 0.24 * (1 - math.cos(t)), 0.55 + 0.24 * math.sin(t)]) for t in np.linspace(0.3, math.pi, 6)]; hi = [c - [0, 0, 0.55]] + [np.array([e, rise + 0.955 - 0.24 * (1 - math.cos(t)), -run - 0.55 - 0.24 * math.sin(t)]) for t in np.linspace(0.3, math.pi, 6)]
            if not ends[0]: hi = [c + [0, -0.10, -0.25], c + [0.05, -0.55, -0.42], c + [0.03, -1.15, -0.40]] if k == 6 else []
            b.tube(lo[::-1] + [a, c] + hi, 0.042, (0.055, 0.052, 0.055), PLAIN, 9, 0.10); b.tube([a - [0, 0.05, 0], c - [0, 0.05, 0]], 0.020, STEEL_, METAL, 6); b.put("newel", (e, 0, 0), 0.0, tint=(0.62, 0.60, 0.58)); b.put("newel", (e, rise, -run), math.pi, tint=(0.62, 0.60, 0.58)) if ends[0] else None
            i_ = -np.sign(e); m = (a + c) / 2; l = np.linalg.norm(a - c)
            for h, w, col, kind in ((-0.80, 0.05, (0.06, 0.06, 0.065), CLOTH), (-0.88, 0.09, STEEL_, METAL), (-0.17, 0.02, BRASS, METAL)): b.box(m + [i_ * 0.058, h, 0], (0.022, w, l), col, kind, tilt=(tilt, 0, 0), r=0.0)
            for f in np.linspace(0.08, 0.92, max(4, int(run / 1.5))): b.box(a + (c - a) * f + [i_ * 0.054, -0.55, 0], (0.012, 0.05, 0.16), (0.50, 0.49, 0.44), PLAIN, tilt=(tilt, 0, 0))
            for s in (1, -1): b.box(m + [s * 0.056, -0.70, 0], (0.012, 0.03, l), STEEL_, METAL, tilt=(tilt, 0, 0), r=0.0)
            if sides:
                A, C = np.array([e, -0.40, 0.0]), np.array([e, rise - 0.40, -run]); h = np.array([0, 1.32, 0])
                for g in (1, -1): o = np.array([0.05 * g, 0, 0]); q = [A + o, C + o, C + h + o, A + h + o]; b.quad(*(q if g > 0 else q[::-1]), T(side), PLAIN)
        b.put("comb", (0, 0, 0), 0.0, tint=(0.6, 0.6, 0.6)); b.put("comb", (0, rise, -run), math.pi, tint=(0.6, 0.6, 0.6)) if ends[0] else None
        if sides: b.quad((1.05, -0.42, 0), (-1.05, -0.42, 0), (-1.05, rise - 0.42, -run), (1.05, rise - 0.42, -run), T(side * 0.8), PLAIN); n = round(run / 0.358); [b.put("tread", (0, rise / n * (i + 1), -run / n * (i + 0.5)), tint=(0.72, 0.72, 0.72)) for i in range(n)]
        # under it: a boarded belly, ribs
        for f in np.linspace(0.1, 0.9, max(3, int(run / 1.8))): b.box(np.array([0, rise * f - 0.46, -run * f]), (2.2, 0.07, 0.10), T(CON * 0.9), METAL, tilt=(tilt, 0, 0))


def tube_out(b, p, turn=0.0, how=0):
    """A light out of the ceiling: hanging by one end, or only its tray."""
    b.put("tube_lamp", np.asarray(p, float) - [0, 0.30, 0], turn) if how == 0 else b.put("strip", np.asarray(p, float) - [0, 0.095, 0], turn, tint=(0.55, 0.55, 0.52))


def shaft(b, a, c, w, h, col=(0.40, 0.41, 0.41), every=2.0, vents=()):
    """An air duct that goes along z (bits.duct goes along x)."""
    a, c = np.asarray(a, float), np.asarray(c, float); l = abs(c[2] - a[2])
    with at(b, (a[0], a[1], max(a[2], c[2])), math.pi / 2): duct(b, (0, 0, 0), (l, 0, 0), w, h, col, every, vents)


def dangling(b, p, l, seed, r=0.008): rng = np.random.default_rng(abs(int(seed))); q = np.cumsum(rng.normal(0, 0.05, (6, 3)) * [1, 0, 1], axis=0); b.tube([np.asarray(p, float) + q[i] * (i > 0) - [0, l * i / 5, 0] for i in range(6)], r, (0.05, 0.05, 0.055), CLOTH, 4)


def litter(b, rect, y, n, rng, clear=(), glass=0.0):
    """Paper, plaster, glass: what there is on any floor in here."""
    x0, z0, x1, z1 = rect
    for i in range(n):
        x, z = rng.uniform(x0, x1), rng.uniform(z0, z1); p = np.array([x, y, z])
        if any(np.hypot(x - q[0], z - q[1]) < q[2] for q in clear): continue
        k = rng.random()
        if k < glass: b.add(turned_(Patch(*(lambda q: (q, [[0, 1, 0]] * 3, q[:, [0, 2]], [[0, 0], [1, 0], [0.5, 1]], [[0, 1, 2]], 0.1, 0.1))(p + np.stack([rng.uniform(-0.10, 0.10, 3), np.full(3, 0.006), rng.uniform(-0.10, 0.10, 3)], 1)), (0.60, 0.70, 0.69), PLAIN), (0, 1, 0)))
        elif k < glass + 0.16:
            with at(b, p + [0, 0.004, 0], rng.uniform(0, 6)): paper(b)
        elif k < glass + 0.24: b.put(("note_a", "note_b")[i % 2], p + [0, 0.004, 0], rng.uniform(0, 6), (-math.pi / 2, 0), tint=(0.62, 0.58, 0.50))
        elif k < glass + 0.60: b.put(("crumbs", "pebbles")[i % 2], p, rng.uniform(0, 6), big=rng.uniform(0.6, 1.5), tint=T(CREAM * rng.uniform(0.7, 1.0)))
        else: sliver(b, p, rng.uniform(0, 6), rng.uniform(0.05, 0.16), rng.uniform(0.010, 0.030), T(CREAM * rng.uniform(0.7, 1.05)), PLAIN, i, (rng.normal(0, 0.10), rng.normal(0, 0.10)))


def heap(b, c, r, n, rng, col=CREAM):
    """Something came down here."""
    c = np.asarray(c, float)
    for i in range(n):
        a, q = rng.uniform(0, 6.28), r * rng.uniform(0, 1) ** 0.7; p = c + [math.cos(a) * q, 0.10 * (1 - q / r) * rng.uniform(0, 3), math.sin(a) * q]; k = i % 6
        if k == 0: b.put("chunk", p, a * 2, (rng.normal(0, 0.3), rng.normal(0, 0.3)), rng.uniform(0.6, 1.5), tint=(0.62, 0.60, 0.58))
        elif k in (1, 2): b.put(("brick1", "brick2")[k % 2], p, a * 3, (rng.normal(0, 0.4), rng.normal(0, 0.4)), 1.0, tint=(0.60, 0.52, 0.50))
        else: sliver(b, p, a, rng.uniform(0.10, 0.36), rng.uniform(0.02, 0.09), T(np.asarray(col) * rng.uniform(0.7, 1.05)), PLAIN, i * 7, (rng.normal(0, 0.35), rng.normal(0, 0.35)))
    [b.put("crumbs", c + [math.cos(k) * r * 0.7, 0, math.sin(k) * r * 0.7], k, big=1.6, tint=(0.62, 0.58, 0.54)) for k in range(4)]


# ---------------------------------------------------------------- the hall

def shut_front(b, how, c, i, low, y, thin=False):
    """A shop front like mall.front, twenty years on: what hung out over it is down, or in rags."""
    r = np.random.default_rng(900 + i); t = T(np.array((0.66, 0.62, 0.58)) * r.uniform(0.85, 1.08))
    for x in (-2.85, 2.85): b.put("pier", (x, 0, 0), tint=t); b.put("shutter_rail", (x * 0.945, 0, -0.035), 0.0 if x < 0 else math.pi, tint=(0.6, 0.6, 0.6)) if not thin else None
    b.span((-2.71, 3.32, -0.14), (2.71, 4.52, 0.0), T(c), BOARD if i % 3 == 0 else PLAIN); b.span((-2.71, 4.50, -0.14), (2.71, 4.60, 0.10), T(CREAM), PLAIN)
    drop = r.normal(0, 0.05) if r.random() < 0.65 else r.choice([-1, 1]) * r.uniform(0.10, 0.22)          # (its sign: straight, or not)
    b.box((0, 3.88, 0.048), (4.32, 0.80, 0.10), (0.70, 0.67, 0.60), PLAIN, r=0.006); b.put("signframe", (0, 3.88, 0.0), tint=T([np.array(c) * 0.8, BRASS, DARKM][i % 3]))
    if i % 3 != 2 and not thin: [b.put("swan", (x, 4.42, 0.0), 0.0, (r.uniform(0, 0.7) * (r.random() < 0.4), r.normal(0, 0.1)), tint=(0.5, 0.48, 0.46)) for x in (-1.4, 0.0, 1.4) if r.random() < 0.75]
    b.put("shutter_box", (0, 3.255, 0.06), tint=(0.62, 0.60, 0.60)); b.box((0, 0.004, -0.03), (5.4, 0.012, 0.14), STEEL_, METAL)
    if how < 2:
        col = T(np.array([(0.62, 0.56, 0.39), (0.33, 0.51, 0.46), (0.59, 0.41, 0.35), (0.36, 0.44, 0.59)][(i * 5 + 1) % 4]) * r.uniform(0.85, 1.08)); slats(b, -2.67, 2.67, low + 0.10, 3.20, -0.036, col, 0.19 if thin else 0.095); b.put("shutter_foot", (0, low + 0.055, -0.03), tint=(0.60, 0.58, 0.56))
        if r.random() < 0.6 and not thin: [b.put(["note_a", "note_b", "note_c"][int(r.integers(3))], (r.uniform(-2.0, 2.0), r.uniform(1.15, 1.8), -0.0215), 0.0, (0, r.normal(0, 0.10)), tint=(0.66, 0.60, 0.48)) for _ in range(int(r.integers(1, 4)))]
    if (i * 7 + 2) % 5 < 2 and not thin: rags(b, i, r)
    elif (i * 3 + 1) % 4 == 0: b.put("blade_sign", (2.55, 2.98, 0.17), 0.0, (0, 0.0), tint=T(soft(c, 0.7)))


def rags(b, i, r):
    """An awning's arms, and what's left on them."""
    for x in (-2.3, 2.3): b.tube([(x, 2.72, 0.05), (x, 2.56, 0.98)], 0.014, STEEL_, METAL, 6); b.tube([(x, 2.30, 0.05), (x, 2.62, 0.62)], 0.010, STEEL_, METAL, 5)
    b.tube([(-2.42, 2.55, 1.0), (2.42, 2.55, 1.0)], 0.018, STEEL_, METAL, 7); x = -2.3
    while x < 2.2:
        w = r.uniform(0.25, 0.9); l = r.uniform(0.15, 1.0); n = max(3, int(w / 0.12)); X = np.linspace(x, min(x + w, 2.35), n); rows = [np.stack([X, 2.78 - 0.21 * t + 0 * X, 0.05 + 0.95 * t + 0 * X], -1) for t in np.linspace(0, 1, 5)] + [np.stack([X + 0.03 * np.sin(X * 9 + q), 2.55 - l * q * (0.7 + 0.3 * np.sin(X * 13 + i)), 1.01 + 0.04 * np.sin(X * 11 + q * 4)], -1) for q in np.linspace(0.2, 1, 5)]; stripe = np.floor(X / 0.32).astype(int) % 2
        c = np.where(stripe[None, :, None] == 0, [[[0.50, 0.22, 0.20]]], [[[0.62, 0.58, 0.50]]]) * np.ones((10, n, 1)); P = np.array(rows); P[:5, :, 1] -= 0.10 * np.sin(np.linspace(0, math.pi, 5))[:, None] * r.uniform(0.5, 1.5)
        sheet(b, P, (1, 1, 1), CLOTH, True, 1.0, np.clip(c * (0.75 + 0.2 * np.sin(P[..., 1:2] * 7 + i)), 0.02, 1)); x += w + (r.uniform(0.05, 0.6) if r.random() < 0.5 else 0.0)


def room(b, i, hole=None, dark=1.0):
    """What's behind one of them, and one door in its back wall if there is one: hole = (from, to, how high)."""
    r = np.random.default_rng(300 + i); w, fl = T(np.array((0.50, 0.44, 0.41)) * dark), (0.36, 0.28, 0.225); n = 9; D = -5.18
    for k in range(n): z0, z1 = D - D * k / n, D - D * (k + 1) / n; b.quad((-2.8, 0, z1), (2.8, 0, z1), (2.8, 0, z0), (-2.8, 0, z0), T(np.array(fl) * r.uniform(0.75, 1.1)), BOARD, u=[(0, z1 + k * 3.1), (5.6, z1 + k * 3.1), (5.6, z0 + k * 3.1), (0, z0 + k * 3.1)])
    b.box((0, -0.16, -2.6), (5.8, 0.30, 5.2), fl, PLAIN, faces="y")
    for x0, x1, y0, y1 in ([(-2.8, 2.8, 0, 3.5)] if not hole else [(-2.8, hole[0], 0, 3.5), (hole[1], 2.8, 0, 3.5), (hole[0], hole[1], hole[2], 3.5)]): b.quad((x0, y0, D), (x1, y0, D), (x1, y1, D), (x0, y1, D), w, PLAIN)
    b.quad((-2.8, 0, -0.1), (-2.8, 0, D), (-2.8, 3.5, D), (-2.8, 3.5, -0.1), w, PLAIN); b.quad((2.8, 0, D), (2.8, 0, -0.1), (2.8, 3.5, -0.1), (2.8, 3.5, D), w, PLAIN); b.quad((-2.8, 3.5, D), (2.8, 3.5, D), (2.8, 3.5, -0.1), (-2.8, 3.5, -0.1), T(np.array(w) * 0.9), PLAIN)
    b.k = 0.0; b.span((-2.95, 3.55, -5.4), (2.95, 3.7, -0.15), w, PLAIN, "y"); b.k = 1.0
    for x0, x1 in ([(-2.8, 2.8)] if not hole else [(-2.8, hole[0]), (hole[1], 2.8)]): b.box(((x0 + x1) / 2, 0.06, D + 0.01), (x1 - x0, 0.12, 0.02), T(np.array(w) * 0.8), PLAIN)
    [b.box((s * 2.79, 0.06, -2.65), (0.02, 0.12, 5.1), T(np.array(w) * 0.8), PLAIN) for s in (-1, 1)]; b.box((0, 3.42, D + 0.03), (5.6, 0.10, 0.06), T(np.array(w) * 1.05), PLAIN)
    if hole: x0, x1, h = hole; [b.box((x, h / 2, D + 0.03), (0.09, h, 0.06), OAK, BOARD, r=0.006) for x in (x0 - 0.045, x1 + 0.045)]; b.box(((x0 + x1) / 2, h + 0.045, D + 0.03), (x1 - x0 + 0.18, 0.09, 0.06), OAK, BOARD, r=0.006)
    for z in (-1.5, -3.5): tube_out(b, (r.uniform(-0.4, 0.4), 3.5, z), 0.0, int(r.random() < 0.6))
    return r


def roof(b, r):
    """Its frame, bent where the thing came through; a little glass; blinds in rags."""
    tl = math.atan2(RIDGE - EAVE, W); q = lambda s, v, z, up=0.0: np.array([s * (W * (1 - v) + up * math.sin(tl)), EAVE + (RIDGE - EAVE) * v + up * math.cos(tl), z]); hurt = lambda z: math.exp(-((z + 5.0) / 5.5) ** 2); col = lambda: T(np.array(BONE) * r.uniform(0.75, 1.05))
    def bar(s, v0, v1, z, w, h, up=0.0, c=None): SL = math.hypot(W, RIDGE - EAVE) * (v1 - v0); b.box(q(s, (v0 + v1) / 2, z, up), (SL, h, w), c or col(), METAL, tilt=(0, 0, -s * tl), r=0.010)
    for i in range(18):
        z = -L_ + i * BAY + (0.02 if i == 0 else -0.02 if i == 17 else 0)
        for s in (-1, 1):
            if hurt(z) < 0.35: bar(s, 0.0, 1.0, z, 0.085, 0.17); bar(s, 0.0, 1.0, z, 0.13, 0.025, -0.10); continue
            v = [0.28, 0.42, 0.20, 0.36, 0.50, 0.33, 0.24][(i * 2 + (s > 0)) % 7]; bar(s, 0.0, v, z, 0.085, 0.17); bar(s, 0.0, v, z, 0.13, 0.025, -0.10); e = q(s, v, z); d = unit([-s * 0.75, -0.55 - 0.25 * (i % 3), r.uniform(-0.3, 0.3)]); l = r.uniform(1.2, 2.6); b.tube([e - d * 0.1, e + d * l * 0.5, e + (d + [0, -0.35, 0]) * l], [0.075, 0.070, 0.062], col(), METAL, 6, 0.3)
        for s in (-1, 1):
            for f in (0.3333, 0.6667):
                if i < 17: z2 = z + BAY * f; k = hurt(z2); v1 = 1.0 if k < 0.35 else r.uniform(0.12, 0.5); bar(s, 0.0, v1, z2, 0.030, 0.05, 0.06)
    for s in (-1, 1):
        for j, v in enumerate((0.17, 0.34, 0.51, 0.68, 0.85)):          # along it: each stops where it was hit
            lo, hi = (-11.0 - j * 0.6, 1.2 + j * 0.9) if v > 0.2 else (0, 0); runs = [(-26.0, lo), (hi, 26.0)] if v > 0.2 else [(-26.0, 26.0)]
            for z0, z1 in runs: b.box(q(s, v, (z0 + z1) / 2, 0.02), (0.075, 0.12, z1 - z0), col(), METAL, tilt=(0, 0, -s * tl), r=0.010)
            for z0, d in (((lo, 1), (hi, -1)) if v > 0.2 else ()): p = q(s, v, z0, 0.02); b.tube([p - [0, 0, d * 0.1], p + [0, -0.4, d * 0.8], p + [0.05 * s, -r.uniform(1.0, 2.2), d * r.uniform(1.0, 1.7)]], [0.05, 0.045, 0.04], col(), METAL, 6, 0.3)
    for z0, z1 in ((-26.0, -12.5), (3.0, 26.0)): b.box((0, RIDGE - 0.02, (z0 + z1) / 2), (0.24, 0.22, z1 - z0), BONE, METAL, r=0.02); b.box((0, RIDGE + 0.14, (z0 + z1) / 2), (0.50, 0.03, z1 - z0), T(np.array(BONE) * 0.9), METAL)
    for z in (-26.0, 26.0):
        for i in (0, 3, 6): pass
    for i in (2, 5, 12, 15): z = -L_ + i * BAY; b.tube([q(-1, 0.02, z), (-4.0, 16.0, z), (4.0, 16.0, z), q(1, 0.02, z)], 0.018, DARKM, METAL, 6); [b.tube([(x, 16.0, z), q(np.sign(x), 1 - abs(x) / W, z)], 0.014, DARKM, METAL, 6) for x in (-4.0, 4.0)]
    for k in range(120):                   # what's still in it: corners, mostly
        i, j, v, s = int(r.integers(17)), int(r.integers(3)), int(r.integers(6)), int(r.choice([-1, 1])); z0 = -L_ + i * BAY + j * BAY / 3 + 0.03; z1 = z0 + BAY / 3 - 0.06
        if hurt((z0 + z1) / 2) > 0.3: continue
        a, c = v / 6 + 0.004, (v + 1) / 6 - 0.004; full = r.random() < 0.35
        if full: f = [q(s, a, z0, 0.09), q(s, a, z1, 0.09), q(s, c, z1, 0.09), q(s, c, z0, 0.09)]
        else: t = r.uniform(0.25, 0.8, 2); top = r.random() < 0.5; a2, z2 = (a, z0) if top else (c, z1); f = [q(s, a2, z2, 0.09), q(s, a2, z2 + (z1 - z0) * t[0] * (1 if z2 == z0 else -1), 0.09), q(s, a2 + (c - a) * t[1] * (1 if a2 == a else -1), z2, 0.09)]
        up = np.array([s * math.sin(tl), math.cos(tl), 0]); nn = np.cross(f[1] - f[0], f[2] - f[0]) @ up; f = f if nn > 0 else f[::-1]
        for g in (f, f[::-1]): b.quad(*g, (0.58, 0.64, 0.65), GLASS) if full else b.tri(*g, (0.58, 0.64, 0.65), GLASS)
    for i, s, v0, l in ((0, -1, 0.9, 3.6), (2, 1, 0.75, 2.2), (4, -1, 0.7, 4.6), (9, 1, 0.8, 3.2), (11, -1, 0.95, 5.4), (12, 1, 0.5, 2.4), (14, -1, 0.6, 2.8), (15, 1, 0.92, 4.4), (10, -1, 0.35, 2.0), (3, 1, 0.45, 3.0)):          # blinds, by the edge that held
        z0 = -L_ + i * BAY + 0.10; w = BAY - 0.2; n = 11; m = 14; u = np.linspace(0, 1, n); P = np.zeros((m, n, 3)); e = q(s, v0, 0, -0.14)
        for a, t in enumerate(np.linspace(0, 1, m)): wide = 1 - 0.45 * t * (1 if i % 2 else 0.5); P[a] = np.stack([e[0] + s * 0.10 * np.sin(u * 13 + t * 5 + i) * (0.3 + t), e[1] - l * t * (1 - 0.25 * np.abs(np.sin(u * 4.1 + i)) * t), z0 + w * (0.5 * (1 - wide) * (i % 3) / 1.0 + u * wide) + 0.05 * np.sin(t * 7 + u * 3)], -1)
        c = np.array((0.52, 0.45, 0.38)) * (0.65 + 0.35 * np.abs(np.sin(np.linspace(0, 1, m) * l * 3.1)))[:, None, None] * (1 + 0.12 * np.sin(u * 17 + i))[None, :, None]; sheet(b, P, (1, 1, 1), CLOTH, True, 1.0, np.clip(c, 0.02, 1)); b.box((e[0], e[1] + 0.02, z0 + w / 2), (0.03, 0.03, w), OAK, BOARD)


KITE = (np.array([-0.5, 4.9, -0.6]), np.array([-1.7, 19.6, -6.6]))          # its nose, and its foot. (The one from the hill, first stop: 0.96 long there.)
def big_kite(b, r):
    nose, foot = KITE; up = unit(nose - foot); s = np.linalg.norm(nose - foot) / 0.96; x = unit(np.cross([0, 0, 1.0], up)); x = unit(x * math.cos(0.13) + np.cross(up, x) * math.sin(0.13)); out = np.cross(x, up); o = foot + up * 0.53 * s; to = lambda u, v, w=0.0: o + x * u * s + up * v * s + out * w * s
    C = [np.array(c) for c in ((0.62, 0.30, 0.30), (0.66, 0.54, 0.28), (0.30, 0.45, 0.52), (0.62, 0.58, 0.52))]; mid, tip, end, L, R = (0, 0.12, 0.028), (0, 0.43, 0), (0, -0.53, 0), (-0.37, 0.12, -0.075), (0.37, 0.12, -0.075)
    for i, (a, c) in enumerate(((tip, R), (R, end), (end, L), (L, tip))):
        n = 16; a, c, m = (np.array(q) for q in (a, c, mid)); P, U, keep = [], [], []
        for j in range(n + 1):
            for k in range(n + 1): u, v = j / n, k / n; q = m + (a * (1 - v) + c * v - m) * u; belly = -0.030 * math.sin(math.pi * u) * math.sin(math.pi * v) * (1 + 0.5 * math.sin(k * 1.3 + i)) - 0.006 * math.sin(j * 1.7 + k * 2.3 + i) * u; P.append(to(q[0], q[1], q[2] + belly)); U.append((q[0] * s, q[1] * s))
        P, U = np.array(P).reshape(n + 1, n + 1, 3), np.array(U).reshape(n + 1, n + 1, 2); k = rough((U[..., 0] + i * 5, 0 * U[..., 0], U[..., 1]), 0.8, i); k2 = rough((U[..., 0], 0 * U[..., 0], U[..., 1]), 2.2, i + 3.0); col = np.clip(C[i] * (1 + 0.16 * k + 0.10 * k2)[..., None] * (1 - 0.35 * step(0.3, 0.9, k2))[..., None], 0.02, 1)
        g = grid(P, None, U, 7.0, 7.0, col, CLOTH); t = g.F; cu, cv = (np.arange((n + 1) ** 2) // (n + 1))[t].mean(1) / n, (np.arange((n + 1) ** 2) % (n + 1))[t].mean(1) / n
        torn = np.zeros(len(t), bool)
        for a0, b0, ra, rb in ((0.95, 0.35, 0.24, 0.10), (0.62, 0.70, 0.16, 0.13), (1.0, 0.85, 0.35, 0.07), (0.40, 0.30, 0.05, 0.20)): torn |= ((cu - a0 + 0.07 * i % 0.13) / ra) ** 2 + ((cv - b0 - 0.05 * i % 0.17) / rb) ** 2 < 1 + 0.5 * np.sin(cu * 40 + cv * 33 + i)
        g.F = t[~torn]; g = turned_(g, out); h = Patch(g.P - g.N * 0.012, -g.N, g.U, g.S, g.F[:, ::-1].copy(), g.w, g.h, g.col * 0.8, CLOTH); b.add(g); b.add(h)
    wood = (0.40, 0.28, 0.18); ln = lambda a, c, n=7: [to(*(np.array(a) * (1 - t) + np.array(c) * t)) for t in np.linspace(0, 1, n)]
    b.tube([to(0, 0.445, 0), to(*mid), to(0, -0.55, 0)], 0.105, wood, BOARD, 10); b.tube([to(-0.385, 0.12, -0.075), to(*mid), to(0.16, 0.121, 0.016)], 0.095, wood, BOARD, 10); b.tube([to(0.15, 0.128, 0.012), to(0.30, 0.10, -0.075), to(0.385, 0.12, -0.082)], 0.095, wood, BOARD, 10)          # (that one's snapped)
    [b.tube(ln(a, c), 0.028, (0.50, 0.46, 0.38), CLOTH, 5) for a, c in ((tip, R), (R, end), (end, L), (L, tip))]; b.lathe(to(*mid) - out * 0.10, out, [(0, 0.20), (0.04, 0.24), (0.16, 0.24), (0.20, 0.18)], (0.34, 0.25, 0.17), BOARD, 14)
    # its tail, over the edge of the roof and down; its string, down to the floor and away over it
    tail = [to(0, -0.55, 0), foot + [-1.6, 0.5, -2.0], foot + [-3.4, -1.4, -3.4], foot + [-4.0, -5.0, -3.6], foot + [-3.8, -9.0, -3.2], foot + [-4.0, -12.6, -3.5]]; b.tube(tail, 0.035, (0.50, 0.46, 0.38), CLOTH, 6, 0.8)
    for k, (i, f) in enumerate(((1, 0.6), (2, 0.55), (3, 0.1), (3, 0.62), (4, 0.15), (4, 0.7))):
        p = tail[i] * (1 - f) + tail[i + 1] * f; c = C[k % 4] * 0.9; a = r.uniform(0, 3); d = np.array([math.cos(a), 0, math.sin(a)])
        for sg in (-1, 1): u = np.linspace(0, 1, 6); half = 0.05 + 0.28 * u; P = np.stack([p + d * sg * (0.03 + 0.62 * uu) + [0, -0.12 * uu * uu * 2, 0] + np.array([0, 1, 0]) * h * v + np.cross(d, [0, 1, 0]) * 0.05 * math.sin(uu * 7 + v * 3) for v in np.linspace(-1, 1, 5) for uu, h in zip(u, half)]).reshape(5, 6, 3); sheet(b, P, T(c), CLOTH)
    rope = [to(0.0, 0.12, 0.03), np.array([1.6, 7.0, 1.6]), np.array([2.2, 2.4, 1.4]), np.array([2.4, 0.10, 0.4]), np.array([1.7, 0.03, -1.0]), np.array([2.7, 0.03, -2.0]), np.array([3.0, 0.03, -0.4]), np.array([2.0, 0.05, 0.1]), np.array([1.2, 0.03, -2.4]), np.array([-1.0, 0.03, -6.4]), np.array([-2.8, 0.03, -9.6]), np.array([-2.0, 0.03, -14.0]), np.array([-0.6, 0.03, -19.0]), np.array([-0.4, 0.03, -23.0])]; b.tube(rope, 0.030, (0.52, 0.12, 0.10), CLOTH, 7, 0.9)


def dead(b, c, rad, i):
    c = np.asarray(c, float); s = np.random.default_rng(40 + i); b.put("bowl", c, i * 1.1, big=(rad, 1, rad), tint=(0.66, 0.62, 0.58)); b.lathe(c + [0, 0.455, 0], (0, 1, 0), [(0, rad * 0.95), (0.03, rad * 0.6), (0.06, rad * 0.25), (0.065, 0.0)], (0.20, 0.165, 0.135), EARTH, 24, caps=False)
    for k in range(int(3 + rad * 5)):      # stalks, and nothing on them
        a, q = s.uniform(0, 6.28), rad * 0.85 * math.sqrt(s.uniform(0.05, 1)); p = c + [math.cos(a) * q, 0.46, math.sin(a) * q]; l = s.uniform(0.5, 1.5) * (1.6 if i == 0 else 1.0); d = np.array([s.normal(0, 0.22), 1, s.normal(0, 0.22)]); m = p + d * l * 0.5; e = m + (d + s.normal(0, 0.35, 3) * [1, 0.2, 1]) * l * 0.5; b.tube([p, m, e], [0.013, 0.009, 0.004], (0.19, 0.145, 0.105), BARK, 5, 0.3, caps=False)
        for j in range(3): f = s.uniform(0.35, 0.95); g = p + (e - p) * f; b.tube([g, g + unit(s.normal(0, 1, 3) + [0, 0.8, 0]) * l * 0.3], [0.006, 0.002], (0.19, 0.145, 0.105), BARK, 4, caps=False)
    if i == 0:                             # there was a tree in this one
        r = np.random.default_rng(3); o = c + [0, 0.42, 0]; trunk = [o, o + [0.05, 1.0, 0.02], o + [-0.06, 2.1, 0.10], o + [0.10, 3.0, 0.05]]; b.tube(trunk, [0.20, 0.155, 0.125, 0.09], (0.21, 0.165, 0.125), BARK, 12, 0.6)
        for k in range(8): a = k * 2.4; q = trunk[2] * (1 - (k % 3) / 2.5) + trunk[3] * ((k % 3) / 2.5); d = unit([math.cos(a), 0.8, math.sin(a)]); e = q + d * r.uniform(0.7, 1.4); b.tube([q, q + d * 0.45, e], [0.055, 0.035, 0.014], (0.21, 0.165, 0.125), BARK, 7, 0.3); [b.tube([e - d * 0.35 * j, e - d * 0.35 * j + unit(d + r.normal(0, 0.8, 3)) * r.uniform(0.3, 0.7)], [0.014, 0.003], (0.21, 0.165, 0.125), BARK, 5, caps=False) for j in range(3)]


def hall(b, r):
    tones = [PINK, SAGE, OCHRE, SLATE, CLAY]; i = 0; inn = lambda y, s, z: at(b, (s * W, y, z), -s * math.pi / 2)
    for f in range(3):
        for s in (-1, 1):
            for u in range(5):
                if f == 0 and (s < 0 and u == 2 or s > 0 and u == 3): continue
                how, _ = KNOWN.get((f, s, u), (1 if (f * 5 + u * 3 + s) % 4 == 1 and f < 2 else 0, 0)); y, z = F[f], -12.0 + u * 6.0; low = [0.0, 0.70 + 0.5 * abs(math.sin(z * 3.0 + y)), 2.75, 2.75][how]
                with inn(y, s, z):
                    shut_front(b, how, tones[(i * 2 + f) % 5], i, low, y)
                    if how: q = room(b, i, (-0.6, 0.6, 2.2) if (f, s) == (0, -1) else None); inside(b, (f, s, u), q)
                i += 1
    # between the floors; the plain ends; columns; what the floors look like from below
    for f in (1, 2):
        for s in (-1, 1): b.span((s * 11.90, F[f] - 0.42, -15.0), (s * 12.3, F[f] - 0.002, 15.0), T(CREAM), PLAIN); b.span((s * 11.84, F[f] - 0.16, -15.0), (s * 11.92, F[f] - 0.06, 15.0), T(CREAM * 0.95), PLAIN)
    for s in (-1, 1): b.span((s * 11.90, 14.6, -L_), (s * 12.35, 15.10, L_), T(CREAM), PLAIN); b.span((s * 11.72, 14.86, -L_), (s * 11.95, 15.02, L_), (0.40, 0.35, 0.34), METAL)
    for s in (-1, 1):
        for f in range(3):
            for z0, z1 in ((-25.9, -15.35), (15.35, 25.9)):
                if s > 0 and f == 1 and z0 < 0: z1 = -21.4 if False else z1
                x = s * W; o = -s; w = 2.9; b.box((x + o * 0.015, F[f] + 0.10, (z0 + z1) / 2), (0.03, 0.20, z1 - z0), (0.36, 0.29, 0.27), MARBLE, r=0.006)
                for k in range(3):
                    zc = z0 + (k + 0.5) * (z1 - z0) / 3; [b.box((x + o * 0.012, y, zc), (0.024, 0.045, w), T(CREAM), PLAIN, r=0.010) for y in (F[f] + 0.75, F[f] + 3.9)]; [b.box((x + o * 0.012, F[f] + 2.325, zc + e * w / 2), (0.024, 3.195, 0.045), T(CREAM), PLAIN, r=0.010) for e in (-1, 1)]; b.box((x + o * 0.004, F[f] + 2.325, zc), (0.008, 3.06, w - 0.1), T([PINK, SAGE][(k + f) % 2]), PLAIN, r=0.002)
                    if r.random() < 0.45: peel(b, (x + o * 0.010, F[f] + 3.7, zc + r.uniform(-1, 1)), s, r)
                b.box((x + o * 0.03, F[f] + 1.02, (z0 + z1) / 2), (0.06, 0.05, z1 - z0), OAK, BOARD, r=0.014)
    for x, z in mall.POSTS:
        for f in range(3): y = F[f]; b.put("col_base", (x, y, z), tint=(0.64, 0.60, 0.57)); b.lathe((x, y + 0.20, z), (0, 1, 0), [(0, 0.21), (3.95, 0.195)], T(CREAM * 0.95), PLAIN, 26, caps=False); b.put("col_head", (x, y + 4.12, z), tint=(0.64, 0.60, 0.57)); b.lathe((x, y + 0.98, z), (0, 1, 0), [(0, 0.208), (0.01, 0.216), (0.05, 0.216), (0.06, 0.206)], BRASS, METAL, 26, caps=False); b.solid((x - 0.21, y, z - 0.21), (x + 0.21, y + 4.6, z + 0.21))
        for dx, dz in ((-1, -1.2), (1, -1.2), (-1, 1.2), (1, 1.2)):
            q = np.array([x + dx * 2.0, 0, z + dz * 1.27]); q[1] = EAVE + (RIDGE - EAVE) * (1 - abs(q[0]) / W) - 0.12
            if abs(q[2]) < 25.8: b.tube([(x, 14.5, z), (x + dx * 0.35, 15.5, z + dz * 0.25), q if abs(q[2] + 5) > 5 or abs(q[0]) > 7 else [q[0] + 0.3 * dx, q[1] - 1.3, q[2] + 0.4]], [0.075, 0.06, 0.045], BONE, METAL, 8)
        b.lathe((x, 14.4, z), (0, 1, 0), [(0, 0.20), (0.25, 0.10), (0.35, 0.0)], BONE, METAL, 16, caps=False)
    roof(b, r); big_kite(b, r); [dead(b, c, q, i) for i, (c, q) in enumerate(PLANTERS)]
    rose, sage, deep = (0.46, 0.35, 0.33), (0.35, 0.40, 0.36), (0.27, 0.22, 0.22); band = lambda x0, z0, x1, z1, y, c: b.span((x0, y - 0.01, z0), (x1, y + 0.0035, z1), c, MARBLE, "Y", r=0.0)
    for f in range(3):
        y = F[f]
        for s in (-1, 1):
            band(min(s * 11.35, s * 11.05), -15, max(s * 11.35, s * 11.05), 15, y, rose); band(min(s * 6.75, s * 6.45), -15, max(s * 6.75, s * 6.45), 15, y, rose)
            for k in range(6): zc = -15 + k * 6.0; band(min(s * 11.05, s * 6.75), zc - 0.10, max(s * 11.05, s * 6.75), zc + 0.10, y, sage if k % 2 else rose)
        for z0, z1 in ((-25.3, -25.0), (-16.0, -15.7), (15.7, 16.0), (25.0, 25.3)): band(-11.05, z0, 11.05, z1, y, rose)
        if f:
            for s in (-1, 1): b.span((s * 5.985, y - 0.42, -15.02), (s * 5.93, y + 0.0, 15.02) if not (f == 1 and s < 0) else (s * 5.93, y, 0.0), T(CREAM), PLAIN); b.span((s * 5.94, y - 0.12, -15), (s * 5.915, y - 0.08, 15) if not (f == 1 and s < 0) else (s * 5.915, y - 0.08, 0.0), BRASS, METAL)
            for zz in (-15.0, 15.0): s = np.sign(zz); b.span((-6.0, y - 0.42, zz - s * 0.015), (6.0, y, zz - s * 0.07), T(CREAM), PLAIN)
            if f == 1: b.span((-5.985, y - 0.42, 6.4), (-5.93, y, 15.0), T(CREAM), PLAIN)
    c0 = np.array([0, -0.004, 4.0]); b.lathe(c0, (0, 1, 0), [(0.0075, 4.6), (0.0075, 4.35)], rose, MARBLE, 64, caps=False); b.lathe(c0, (0, 1, 0), [(0.0075, 3.2), (0.0075, 3.05)], deep, MARBLE, 56, caps=False)
    for f in (1, 2):
        y = F[f] - 0.4
        for s in (-1, 1):
            [b.put("downlight", (s * 9.0, y, z), z, tint=(0.6, 0.58, 0.55)) for z in np.arange(-13.5, 14, 3.0)]; b.tube([(s * 11.4, y - 0.09, -14.8), (s * 11.4, y - 0.09, 14.8)], 0.030, (0.38, 0.17, 0.15), METAL, 8)
            for z in np.arange(-12.0, 13, 6.0):
                with at(b, (s * 7.6, y, z)): sprinkler(b)
            [dangling(b, (s * r.uniform(7, 11), y, r.uniform(-14, 14)), r.uniform(0.5, 1.8), 60 + k + f * 9 + s) for k in range(3)]
        for z in (-10.5, 10.5):
            with at(b, (8.2 if z < 0 else -8.2, y, z)): dome(b)
        b.put("vent", (0, y, -20.0 if f == 1 else 20.5), 0.0, (math.pi / 2, 0), (2.0, 3.0, 1.0), tint=(0.6, 0.6, 0.58))
    for (x, y, z), t, q in (((9.0, 4.6, -11.0), 0.0, 0.0), ((-9.0, 9.6, -2.0), 0.0, 0.32), ((0.0, 4.6, 18.5), math.pi / 2, 0.0)): b.put("way_sign", (x, y - 0.95, z), t, (0, q), tint=(0.62, 0.60, 0.58))
    for x, z, y0, l, k in ((2.6, 9.4, 15.9, 4.4, 0), (-2.4, 12.0, 15.8, 5.2, 1), (2.4, -14.0, 16.0, 6.0, 2)): b.put("banner_a" if k % 2 else "banner_b", (x, y0, z), 0.12 * (k - 1), (0, [0.0, 0.10, -0.06][k]), big=(1, l / 5.0, 1), tint=T([PINK, OCHRE, SAGE][k])); [b.tube([(x + e * 0.62, y0, z), (x + e * 0.3, EAVE + (RIDGE - EAVE) * (1 - abs(x + e * 0.3) / W) - 0.05, z)], 0.005, DARKM, METAL, 4) for e in (-1, 1)]
    # the clock came down; it still has the time
    c = np.array([-1.9, 0.0, -10.6]); b.put("big_clock", c + [0, 0.62, 0], 0.5, (-0.42, 0.20), tint=(0.66, 0.64, 0.62)); b.solid(c - [0.75, 0, 0.45], c + [0.75, 1.2, 0.45]); b.tube([c + [0.2, 1.36, -0.25], c + [0.7, 0.9, -0.7], c + [1.1, 0.06, -0.6], c + [1.7, 0.02, -1.3]], 0.022, DARKM, METAL, 7, 0.2); heap(b, c + [0.2, 0, -0.5], 1.0, 9, r)
    # the far wall: three arches that were painted, and what's gone through two of them. The near wall
    for x, w_ in ((7.4, 2.3), (-7.4, 2.3), (0.0, 3.2)):
        y = 6.2 if x else 8.2; hoop(b, x, y, w_, 0.28, -L_, -L_ + 0.14, T(CREAM), PLAIN, a0=0.95 if x == 0 else 0.0, n=26) if x > -1 else hoop(b, x, y, w_, 0.28, -L_, -L_ + 0.14, T(CREAM), PLAIN, a0=0.0, a1=1.0, n=10); [b.box((x + s * (w_ + 0.14), y / 2 if x else (4.35 + y) / 2, -L_ + 0.07), (0.28, y if x else y - 4.35, 0.14), T(CREAM), PLAIN, r=0.01) for s in ((-1, 1) if x >= 0 else (1,)) if not (x == 0 and s < 0)]
        if x > 0: a = np.linspace(0, math.pi, 25); P = np.array([[(x, y, -L_ + 0.012)] * 25, [(x + math.cos(t) * w_, y + math.sin(t) * w_, -L_ + 0.012) for t in a]]); [strip(b, x + w_ * u0, x + w_ * u1, y, w_, x, -L_ + 0.012, T(PINK * 0.85)) for u0, u1 in zip(np.linspace(-1, 1, 11)[:-1], np.linspace(-1, 1, 11)[1:])]; b.box((x, y / 2, -L_ + 0.006), (2 * w_, y, 0.012), T(PINK * 0.85), PLAIN, faces="Z", r=0.0); [b.put("arch_head", (x + s * (w_ + 0.14), y, -L_ + 0.05), big=(0.95, 1.2, 0.8), tint=(0.62, 0.60, 0.57)) for s in (-1, 1)]; b.put("keystone", (x, y + w_ + 0.10, -L_ + 0.09), big=(1.4, 1.2, 1.0), tint=(0.62, 0.60, 0.57))
    fringe(b, 2, -L_ - 0.2, -11.3, -6.4, 5.0, 9.1, 0.4, CREAM, r, 0.55, "lrt"); fringe(b, 2, -L_ - 0.2, -3.4, 3.8, 0.0, 4.1, 0.4, CREAM, r, 0.62, "lrt")
    for x, y, z, q, n in ((-6.9, 5, -25.0, 0.9, 13), (-10.9, 5, -25.3, 0.5, 6), (3.3, 0, -25.2, 0.8, 11), (-3.2, 0, -24.7, 0.9, 12), (3.0, 0, -27.6, 1.0, 12), (-3.4, 0, -28.0, 0.8, 9), (-1.2, 0, -2.4, 1.3, 12), (4.9, 0, 2.6, 0.6, 7), (-6.6, 5, -27.5, 0.6, 6)): heap(b, (x, y, z), q, n, r) if free((x, y, z), 0.75) else None
    for i in range(170): x, z = r.normal(-0.6, 3.2), r.normal(-3.6, 5.0); q = np.array([x, 0.004, z]); b.put("crumbs" if i % 5 == 0 else "pebbles", q, i, big=r.uniform(0.5, 1.1), tint=(0.60, 0.60, 0.58)) if i % 5 < 2 else sliver(b, q, i, r.uniform(0.06, 0.22), 0.007, (0.55, 0.64, 0.63), GLASS if False else PLAIN, i, (r.normal(0, 0.05), r.normal(0, 0.05)))          # what was the roof
    for k in range(9): a = r.uniform(0, 6.28); x, z = r.uniform(-4.6, 2.4), r.uniform(-9.5, 1.2); d = np.array([math.cos(a), 0, math.sin(a)]) * r.uniform(0.5, 1.6); p = np.array([x, 0.05, z]); b.tube([p - d, p + [0, r.uniform(0, 0.12), 0], p + d + [0, r.uniform(0, 0.4), 0]], 0.040, BONE, METAL, 6, 0.4) if np.hypot(x, z - 4) > 3.4 and abs(x - 4.4) > 1.8 and free(p, 0.9) else None
    litter(b, (-11, -25, 11, 25), 0.0, 150, r, [(0, 4, 2.6)], 0.12); litter(b, (-11, -25, 11, -15.6), 5.0, 50, r, [(-9, -20.5, 1.6)]); litter(b, (-11, 15.6, 11, 25), 5.0, 25, r)
    for x, y, z in ((7.2, 0, 11.4), (-7.1, 5, 13.6), (10.9, 0, -17.0)): b.put("bin", (x, y, z), x + z, (0, 0) if x > 0 else (0, 0.0), tint=(0.6, 0.58, 0.56)) if free((x, y, z)) else None
    b.put("directory", (10.4, 5, -1.2), -math.pi / 2, (0, 0.05), tint=(0.62, 0.6, 0.58))
    k = np.array([7.6, 0, -19.6]); b.put("kiosk", k + [0, 0.63, 0], 0.7, (-1.50, 0.0), tint=(0.58, 0.55, 0.52)); b.solid(k - [1.0, 0, 0.9], k + [1.0, 1.2, 0.9]); trolley(b, (3.9, 0, 19.5), 0.6) if free((3.9, 0, 19.5)) else None; trolley(b, (-8.9, 0.32, -9.4), 2.0, (0.0, 1.45)) if free((-8.9, 0, -9.4)) else None
    for i, (x, z, t) in enumerate(((-3.6, 19.0, 0.2), (-6.4, 21.6, 1.4), (-2.4, 23.0, 2.5))):
        if free((x, 0, z), 1.2): cafe(b, (x, 0, z), t, i + 2)
    b.put("lever_post", (-8.6, 5, -17.4), 0.6, (0, 1.44), tint=(0.5, 0.5, 0.5)) if False else None
    peel_far = [(-5.2, 13.4), (4.2, 12.6), (9.6, 11.2)]; [peel(b, (x, y, -L_ + 0.01), 0, r) for x, y in peel_far]


def strip(b, x0, x1, y, w, xc, z, col): h = lambda x: y + math.sqrt(max(w * w - (x - xc) ** 2, 0)); b.quad((x0, y, z), (x1, y, z), (x1, h(x1), z), (x0, h(x0), z), col, PLAIN)


def peel(b, p, s, r):
    """Paper coming off a wall, in a tongue. s: which side wall (0: the far one)."""
    w, l = r.uniform(0.35, 0.9), r.uniform(0.6, 1.9); n, m = 6, 10; u, v = np.linspace(0, 1, n), np.linspace(0, 1, m); P = np.zeros((m, n, 3))
    for a, t in enumerate(v): off = 0.012 + 0.45 * t ** 2.2 + 0.03 * np.sin(u * 5 + t * 4); y = -l * (t - 0.18 * t ** 3); half = (u - 0.5) * w * (1 - 0.55 * t); P[a] = np.stack([half, 0 * u + y, off], -1)
    with at(b, p, -s * math.pi / 2 if s else 0.0): sheet(b, P, T(PINK * 0.8 if r.random() < 0.5 else np.array((0.52, 0.47, 0.40))), CLOTH)


def inside(b, which, r):
    """The rooms you can see into. x along the front, z = 0 at the front and less the further in."""
    face = lambda s: -s * math.pi / 2
    if which == (0, -1, 4):                # umbrellas: they've all been put up, under the ceiling
        for k in range(17):
            x, z = -2.2 + (k % 5) * 1.1 + r.uniform(-0.12, 0.12), -0.7 - (k // 5) * 1.12 + r.uniform(-0.12, 0.12); y = r.uniform(2.55, 2.85); b.put(("umbrella_a", "umbrella_b")[k % 2], (x, y, z), r.uniform(0, 6), (r.normal(0, 0.10), r.normal(0, 0.10)), r.uniform(0.62, 0.72), tint=T(np.array([(0.10, 0.10, 0.11), (0.16, 0.13, 0.13), (0.34, 0.09, 0.08)][0 if k % 7 else 2]) * r.uniform(0.9, 1.3))); b.tube([(x, y + 0.36, z), (x, 3.5, z)], 0.003, DARKM, METAL, 4)
        for s in (-1, 1): shelf_(b, (s * 2.79, 1.0, -2.6), face(s), 3.0); shelf_(b, (s * 2.79, 1.6, -2.6), face(s), 3.0)
        b.put("umbrella_tub", (2.35, 0, -0.75), 0.4, tint=(0.6, 0.56, 0.52)); b.put("umbrella_tub", (-2.3, 0.24, -4.4), 1.2, (0, 1.5), tint=(0.6, 0.56, 0.52)); [b.put("umbrella", (-1.9 + 0.25 * k, 0.03, -3.6 - 0.2 * k), 1.0 + k * 0.5, (1.52, 0), tint=(0.5, 0.45, 0.45)) for k in range(3)]
    elif which == (0, -1, 0):              # lamps, and none of them on
        for s in (-1, 1):
            for y in (0.55, 1.12, 1.69):
                shelf_(b, (s * 2.79, y, -3.1), face(s), 3.0); z = -1.75
                while z > -4.45:
                    if r.random() < 0.72: k = int(r.integers(4)); b.put(("table_lamp_a", "table_lamp_b", "table_lamp_c", "shelf_clock")[k], (s * 2.62, y, z), r.uniform(0, 6), (0, 0) if r.random() < 0.8 else (0.0, r.uniform(-0.3, 0.3)), 0.72, tint=T(np.array((0.62, 0.57, 0.50)) * r.uniform(0.8, 1.1)))
                    z -= r.uniform(0.30, 0.5)
        b.put("standing_lamp", (2.2, 0, -0.8), 1.0, tint=(0.6, 0.55, 0.5)); b.put("standing_lamp", (-1.6, 0.22, -0.95), 0.4, (1.40, 0.0), tint=(0.6, 0.55, 0.5)); b.put("standing_lamp", (2.25, 0, -4.8), 2.0, tint=(0.6, 0.55, 0.5))
        [(b.put("tin_shade", (x, y, z), x, (r.normal(0, 0.1), r.normal(0, 0.1)), tint=(0.42, 0.42, 0.40)), b.tube([(x, y + 0.22, z), (x, 3.5, z)], 0.005, BLACK, CLOTH, 4)) for x, y, z in ((-1.4, 2.5, -1.4), (0.3, 2.3, -1.2), (1.6, 2.6, -1.9), (-1.5, 2.6, -4.3), (1.7, 2.4, -4.2))]
    elif which == (1, 1, 1):               # pillows: up to your knees
        for k in range(46): x, z = r.uniform(-2.3, 2.3), r.uniform(-4.7, -0.7); b.put(("pillow_plain", "pillow_blue")[k % 3 == 0], (x, 0.20 + 0.28 * (k // 16) * r.uniform(0.5, 1), z), r.uniform(0, 6), (r.normal(-1.3, 0.3), r.normal(0, 0.4)), r.uniform(0.9, 1.15), tint=T(np.array((0.60, 0.57, 0.53)) * r.uniform(0.8, 1.05)))
        b.put("soft_cloud", (0.6, 2.4, -2.4), 0.4, (0.2, 0.1), 1.6, tint=(0.5, 0.49, 0.48)); b.tube([(0.6, 2.6, -2.4), (0.6, 3.5, -2.4)], 0.003, DARKM, METAL, 4)
    else:
        for k in range(3): shelf_(b, (-1.6, 0.62 + 0.58 * k, -5.17), 0.0, 1.8); [b.put("carton_b", (-2.25 + 0.44 * j, 0.625 + 0.58 * k, -5.0), r.normal(0, 0.1), tint=(0.58, 0.54, 0.50)) for j in range(4) if r.random() < 0.6]
        for j in range(5): x, z = r.uniform(-0.2, 2.2), r.uniform(-4.7, -1.2); t = r.uniform(0, 3); q = r.uniform(0.8, 1.15); b.put("carton_a", (x, 0, z), t, big=q, tint=(0.56, 0.52, 0.48)); b.put("carton_b", (x + 0.02, 0.342 * q, z), t + r.normal(0, 0.3), tint=(0.56, 0.52, 0.48)) if j % 2 else None


# ---------------------------------------------------------------- behind the shops

def lined(b, x, d, z0, z1, y0, holes, col, band, high=1.15):
    """A painted band along the foot of a wall at x (d: which way it faces), with the doors left out; a line over it; a skirting."""
    cuts = sorted(holes); z = z0
    for a, c in cuts + [(z1, z1)]:
        if a - z > 0.05:
            n = max(1, int(round((a - z) / 3.0)))
            for k in range(n): za, zc = z + (a - z) * k / n, z + (a - z) * (k + 1) / n; q = [(x + d * 0.004, y0, za), (x + d * 0.004, y0, zc), (x + d * 0.004, y0 + high, zc), (x + d * 0.004, y0 + high, za)]; b.quad(*(q if d < 0 else q[::-1]), T(band), PLAIN) if False else b.quad(*(q[::-1] if d > 0 else q), T(band), PLAIN)
            b.box((x + d * 0.006, y0 + high + 0.02, (z + a) / 2), (0.012, 0.045, a - z), T(np.array(band) * 0.55), PLAIN, r=0.0); b.box((x + d * 0.012, y0 + 0.06, (z + a) / 2), (0.024, 0.12, a - z), T(np.array(band) * 0.45), PLAIN, r=0.004)
        z = c


def frame_(b, p, turn, w, h, col=OAK, kind=BOARD, deep=0.26):
    """Round a doorway in a wall: p is the middle of its foot."""
    with at(b, p, turn): [b.box((s * (w / 2 + 0.045), h / 2, 0), (0.09, h, deep), col, kind, r=0.006) for s in (-1, 1)]; b.box((0, h + 0.045, 0), (w + 0.18, 0.09, deep), col, kind, r=0.006)


def behind(b, r):
    g, band = np.array((0.46, 0.47, 0.44)), (0.19, 0.25, 0.225); x0, x1 = -20.1, -17.5
    lined(b, x0, 1, -17.9, 15.1, 0.0, [(-3.6, -1.6)], g, band); lined(b, x1, -1, -17.9, 15.1, 0.0, [(-12.4, -11.2), (11.4, 12.6)], g, band); lined(b, -29.99, 1, -9.0, 4.0, 0.0, [], g, band); lined(b, -20.3, -1, -9.0, 4.0, 0.0, [(-3.6, -1.6)], g, band)
    frame_(b, (-17.4, 0, 12.0), math.pi / 2, 1.2, 2.2); frame_(b, (-17.4, 0, -11.8), math.pi / 2, 1.2, 2.2); frame_(b, (-20.2, 0, -2.6), math.pi / 2, 2.0, 2.4, STEEL_, METAL)
    pipes(b, (-19.85, 3.3, -17.8), (-19.85, 3.3, 15.0), (0.07, 0.045, 0.03), ((0.40, 0.17, 0.14), (0.42, 0.42, 0.40), (0.26, 0.33, 0.37)), 0.05, 2.4, reach=0.16); shaft(b, (-18.35, 3.02, -17.6), (-18.35, 3.02, 14.8), 0.55, 0.34, (0.42, 0.43, 0.43), 1.8, (2, 7, 12))
    for z in (-15.0, -8.4, -1.0, 5.2, 9.6): b.put("cage_lamp", (x1, 2.45, z), -math.pi / 2, tint=(0.6, 0.6, 0.58)); b.tube([(x1 - 0.02, 2.63, z), (x1 - 0.02, 3.3, z)], 0.011, STEEL_, METAL, 6)
    for z, d in ((-6.8, 0), (2.6, 1), (13.6, 0)):
        with at(b, (x0 + 0.01, 0, z), math.pi / 2): door(b, 0.95, 2.05, (0.30, 0.34, 0.33))
    with at(b, (x0 + 0.005, 1.45, 4.6), math.pi / 2): cabinet(b, 0.7, 1.0, 0.2, (0.36, 0.38, 0.36))
    with at(b, (x0 + 0.01, 0.92, 9.4), math.pi / 2): hose(b)
    [b.put(("note_a", "note_b", "note_c")[k % 3], (x0 + 0.006, y, z), math.pi / 2, (0, t), tint=(0.62, 0.57, 0.46)) for k, (y, z, t) in enumerate(((1.55, 7.0, 0.05), (1.48, 6.66, -0.1), (1.62, 0.2, 0.02), (1.40, -9.6, 0.07), (1.50, -10.0, -0.03)))]
    b.put("broom", (x0 + 0.10, 0, 11.4), 1.2, (0.0, 0.10), tint=(0.6, 0.55, 0.5)); b.put("bucket", (x0 + 0.3, 0, 10.8), 0.4, tint=(0.6, 0.6, 0.58)); b.put("trolley", (-19.55, 0, -15.6), 0.1, tint=(0.62, 0.62, 0.62)); litter(b, (-20.0, -17.6, -17.6, 14.8), 0.0, 60, r)
    # where they keep the spare ones: racks, dust sheets, crates, a chain hoist
    for z in (-8.85, 3.85):
        s = np.sign(z)
        for x in np.arange(-28.6, -21.5, 2.3):
            [b.box((x + e * 1.1, 1.3, z - s * d), (0.05, 2.6, 0.05), (0.26, 0.30, 0.32), METAL, r=0.004) for e in (-1, 1) for d in (0.02, 0.42)]; [b.box((x, y, z - s * 0.22), (2.2, 0.035, 0.46), (0.34, 0.27, 0.20), BOARD) for y in (0.5, 1.2, 1.9, 2.58)]
            for y in (0.52, 1.22, 1.92, 2.60):
                u = -0.85
                while u < 0.85: k = r.random(); (b.put("carton_a", (x + u, y, z - s * 0.22), r.normal(0, 0.12), tint=(0.52, 0.47, 0.42)) if k < 0.38 else b.put("carton_b", (x + u, y, z - s * 0.24), r.normal(0, 0.2), tint=(0.52, 0.47, 0.42)) if k < 0.62 else b.put("cloth_roll", (x + u, y, z - s * 0.24), r.normal(0, 0.2), tint=T(np.array((0.42, 0.34, 0.33)) * r.uniform(0.7, 1.3))) if k < 0.74 else None); u += r.uniform(0.45, 0.62)
    for x in (-27.5, -23.5): b.span((x - 0.09, 3.60, -9.0), (x + 0.09, 3.80, 4.0), (0.28, 0.24, 0.22), METAL)
    for p, k in (((-27.0, 3.8, -6.0), 0), ((-23.0, 3.8, -5.0), 0), ((-26.0, 3.8, 1.0), 1), ((-22.6, 3.8, 0.4), 0)): tube_out(b, p, math.pi / 2, k)
    pipes(b, (-29.8, 3.8, -8.4), (-20.4, 3.8, -8.4), (0.06, 0.09), ((0.36, 0.36, 0.34), (0.30, 0.16, 0.13)), 0.05, 2.0, reach=0.2); litter(b, (-29.6, -8.0, -20.6, 3.4), 0.0, 34, r)


# ---------------------------------------------------------------- the well

def well(b, r):
    tones = [SAGE, PINK, OCHRE, SLATE]; i = 0
    for s in (-1, 1):
        for y in ((0.0, 5.0, 12.0) if s < 0 else (2.2, 7.5, 13.4)):
            for u in range(5):
                i += 1
                with at(b, (s * (WW - 0.15), y, -58.0 + u * 6.6), -s * math.pi / 2): shut_front(b, 0, tones[i % 4], 40 + i, 0.0, y, True)
            b.box((s * (WW - 0.05), y + 4.72, -48.2), (0.10, 0.22, 43.4), T(CREAM * 0.96), PLAIN, r=0.02); b.box((s * (WW - 0.09), y + 4.86, -48.2), (0.18, 0.07, 43.4), T(CREAM * 0.9), PLAIN, r=0.02)
        for u in range(6): z = -61.3 + u * 6.6; b.box((s * (WW - 0.07), 13.0, z), (0.14, 26.0, 0.42), T(CREAM * 0.94), PLAIN, r=0.02) if z > WN + 1 else None
    # floors: the edge of each, what's under it
    def edge(a, e, y, out, l=0.42): a, e = np.array([a[0], y, a[1]], float), np.array([e[0], y, e[1]], float); o = np.array([out[0], 0, out[1]], float); lo, hi = np.minimum(a, e) + np.minimum(o * 0.012, o * 0.07), np.maximum(a, e) + np.maximum(o * 0.012, o * 0.07); b.span(lo - [0, l, 0], hi, T(CREAM), PLAIN); lo, hi = np.minimum(a, e) + np.minimum(o * 0.07, o * 0.085), np.maximum(a, e) + np.maximum(o * 0.07, o * 0.085); b.span(lo - [0, 0.12, 0], hi - [0, 0.08, 0], BRASS, METAL)
    edge((-9.0, -66.0), (-9.0, -26.6), 5.0, (1, 0)); edge((10.0, -62.0), (10.0, -28.0), 7.5, (-1, 0)); edge((-WW, -62.6), (WW, -62.6), SHOP, (0, 1))
    for x0, x1, z0, z1, y in ((-17.5, -9.5, -65, -27.5, 4.6), (10.5, 17.5, -61, -29, 7.1), (-17, 17, -69.4, -63.2, SHOP - 0.4)):
        for x in np.arange(x0 + 1.5, x1, 3.6):
            for z in np.arange(z0 + 1.5, z1, 4.4): b.put("downlight", (x, y, z), z, tint=(0.55, 0.53, 0.5)) if r.random() < 0.7 else dangling(b, (x, y, z), r.uniform(0.4, 1.4), int(x * 9 + z))
        if x1 - x0 < 10: pipes(b, (x0 + 0.6, y, z0), (x0 + 0.6, y, z1), (0.07, 0.04), ((0.36, 0.17, 0.14), (0.40, 0.40, 0.38)), 0.05, 2.6, reach=0.12); shaft(b, (x1 - 1.6, y - 0.24, z0 + 0.4), (x1 - 1.6, y - 0.24, z1 - 0.4), 0.7, 0.36, (0.40, 0.41, 0.41), 2.0, (3, 8, 13))
    # the round one, and what it's held up by
    b.lathe(ISLE - [0, 0.47, 0], (0, 1, 0), [(0.0, 4.61), (0.05, 4.70), (0.34, 4.70), (0.40, 4.64), (0.47, 4.62)], T(CREAM), PLAIN, 64, caps=False); b.lathe(ISLE - [0, 1.5, 0], (0, 1, 0), [(0, 0.92), (0.2, 1.05), (0.5, 1.6), (0.85, 2.7), (1.04, 3.3)], T(CREAM * 0.92), PLAIN, 40, caps=False)
    for y in (0.0, 10.0): b.lathe((0, y, ISLE[2]), (0, 1, 0), [(0, 1.16), (0.16, 1.16), (0.20, 1.10), (0.28, 1.10), (0.34, 0.98), (0.40, 0.905)], (0.34, 0.28, 0.26), MARBLE, 40, caps=False)
    for y in (4.4, 14.0, 18.5, 23.0): b.lathe((0, y, ISLE[2]), (0, 1, 0), [(0, 0.90), (0.04, 0.97), (0.14, 0.97), (0.18, 0.90)], T(CREAM * 0.9), PLAIN, 40, caps=False)
    b.lathe((0, 25.2, ISLE[2]), (0, 1, 0), [(0, 0.90), (0.3, 1.0), (0.6, 1.4), (0.8, 2.0)], T(CREAM * 0.9), PLAIN, 40, caps=False); b.lathe(ISLE + [0, 0.002, 0], (0, 1, 0), [(0.0, 4.3), (0.0, 4.05)], (0.42, 0.33, 0.31), MARBLE, 56, caps=False); b.lathe(ISLE + [0, 0.002, 0], (0, 1, 0), [(0.0, 2.4), (0.0, 2.25)], (0.27, 0.22, 0.22), MARBLE, 48, caps=False)
    for a in np.arange(4) * math.pi / 2 + 0.6: d = np.array([math.cos(a), 0, math.sin(a)]); p = ISLE + d * 0.90 + [0, 3.55, 0]; b.put("cage_lamp", p, math.atan2(d[0], d[2]), tint=(0.62, 0.62, 0.60)); b.tube([p + [0, 0.18, 0], p + [0, 0.43, 0]], 0.012, STEEL_, METAL, 6)
    for k, a in enumerate((0.75, 1.75, 5.2)): q = ISLE + [math.cos(a) * 2.9, 0, math.sin(a) * 2.9]; b.put("mall_bench", q, -a - math.pi / 2, (0, 0), tint=(0.58, 0.55, 0.52)) if free(q, 1.1) else None
    for p in ((-1.02, 11.55, -50.0),): b.tube([np.array(p) + [0.10, 0.25, 0], np.array(p) + [0.13, 1.3, 0]], 0.014, STEEL_, METAL, 6)
    # the bridge: girders, and it isn't quite whole
    p, q = np.array([-9.0, 5.0, -38.0]), np.array([10.0, 7.5, -38.0]); d = unit(q - p); t = math.atan2(2.5, 19.0); l = np.linalg.norm(q - p); m = (p + q) / 2
    for s in (-1, 1): b.box(m + [0, -0.58, s * 1.12], (l - 0.3, 0.30, 0.10), DARKM, METAL, tilt=(0, 0, t)); [b.box(m + [0, h, s * 1.12], (l - 0.3, 0.025, 0.22), DARKM, METAL, tilt=(0, 0, t)) for h in (-0.73, -0.43)]
    for k in range(9): c = p + (q - p) * (k + 0.5) / 9; b.box(c - [0, 0.56, 0], (0.08, 0.16, 2.2), DARKM, METAL, tilt=(0, 0, t)); b.tube([c + [0.9, -0.5, 1.05], c + [-0.9, -0.62, -1.05]], 0.022, RUST, METAL, 5)
    for k in range(5): c = p + d * (2.2 + k * 3.7 + r.uniform(-0.4, 0.4)); s = (-1) ** k; [b.box(c + d * (j * 0.32) + [0, 0.012, s * r.uniform(0.85, 1.18)], (0.30, 0.004, r.uniform(0.1, 0.4)), (0.22, 0.20, 0.19), CONCRETE, tilt=(0, 0, t), r=0.0) for j in range(3)]
    for s in (-1, 1): [b.tube([p + (q - p) * f + [0, 1.1, s * 1.27], (p + (q - p) * f) + [0, 9.0, s * 1.27], np.array([-0.5 + 13 * (f - 0.5), TOP, -38.0 + s * 1.27])], 0.016, DARKM, METAL, 5) for f in (0.2, 0.5, 0.8)]          # what it hangs from
    # the end of the one that doesn't get there
    e = np.array([8.0, 5.0, -48.6]); [b.tube([e + [x, -0.35, 0.1], e + [x + 0.05, -0.38, -0.4], e + [x * 1.05, -0.8 - 0.3 * k % 0.5, -0.8]], 0.020, RUST, METAL, 5, 0.1) for k, x in enumerate((-0.9, -0.3, 0.2, 0.85))]; b.put("tread", e + [0.25, -1.05, -0.62], 0.5, (0.9, 0.5), tint=(0.6, 0.6, 0.6)); b.tube([e + [0.25, -0.3, 0], e + [0.25, -0.9, -0.55]], 0.015, DARKM, METAL, 5); heap(b, (8.0, 0, -50.8), 0.8, 9, r) if free((8, 0, -50.8), 0.9) else None; b.put("tread", (8.6, 0.12, -51.9), 1.4, (0.5, 0.1), tint=(0.6, 0.6, 0.6))
    # what's over you: beams, lamps, one more escalator and a café, the wrong way up
    for z in np.arange(-66.5, -27, 5.5): b.span((-WW, TOP - 0.75, z - 0.22), (WW, TOP, z + 0.22), T(CON * 0.75), CONCRETE)
    for x in (-10.0, 6.0): b.span((x - 0.18, TOP - 0.5, WN), (x + 0.18, TOP, -26.6), T(CON * 0.75), CONCRETE)
    with at(b, (3.4, TOP - 0.02, -30.4), 0.0, (0, math.pi)): climb(b, (0, 0, 0), 0.0, 5.0, 8.6, 9, True); [b.box((e * 1.22, 0.12, -9.4), (0.05, 0.24, 1.8), STEEL_, METAL) for e in (-1, 1)]
    for k, (x, z) in enumerate(((-3.2, -31.6), (-5.8, -34.4), (-2.2, -42.2), (11.4, -36.2), (12.6, -44.6))):
        with at(b, (x, TOP - 0.005, z), k * 1.1, (0, math.pi)): cafe(b, (0, 0, 0), 0.0, 3 + k * 2)
    c = np.array([-6.2, 17.6, -44.2]); b.put("big_clock", c, 0.35, (0.10, 0.17), 4.0, tint=(0.58, 0.56, 0.54)); b.tube([c + [0.8, 3.0, 0.2], (-4.6, TOP, -44.0)], 0.05, DARKM, METAL, 8); b.tube([c + [-1.6, 2.3, 0.3], c + [-2.4, 0.2, 0.7], c + [-2.2, -1.2, 0.6]], 0.03, DARKM, METAL, 6, 0.3)
    for k, (a, e, sag) in enumerate((((-WW, 19.5, -33.0), (WW, 21.0, -41.0), 3.2), ((-WW, 22.0, -55.0), (WW, 18.6, -46.0), 4.0), ((-WW, 10.6, -60.0), (WW, 12.2, -58.5), 2.4), ((-6.0, TOP, -61.0), (WW, 16.5, -33.0), 2.8))):
        a, e = np.array(a, float), np.array(e, float); u = np.linspace(0, 1, 28); P = [a + (e - a) * v - [0, sag * 4 * v * (1 - v), 0] for v in u]; b.tube(P, 0.011, (0.05, 0.05, 0.055), CLOTH, 5)
        for j in range(2, 27, 2): b.put("bulb_cap", P[j], tint=(0.5, 0.5, 0.5)); b.lathe(P[j] - [0, 0.04, 0], (0, -1, 0), [(0, 0.012), (0.03, 0.030), (0.055, 0.028), (0.075, 0.0)], (0.33, 0.31, 0.27), PLAIN, 8, caps=False) if (j + k) % 6 else None
    for x, z, y0, l, k in ((-7.6, -31.5, 24.8, 9.0, 0), (6.6, -58.4, 25.2, 11.0, 1), (12.6, -52.0, 25.4, 7.0, 2)): b.put("banner_a" if k % 2 else "banner_b", (x, y0, z), 0.3 * k, (0, [0.05, 0.0, -0.10][k]), big=(1.6, l / 5.0, 1.6), tint=T([OCHRE, PINK, SLATE][k] * 0.9)); [b.tube([(x + e, y0, z), (x + e * 0.6, TOP, z)], 0.008, DARKM, METAL, 4) for e in (-0.9, 0.9)]
    for k, (x, z) in enumerate(((-13.6, -30.6), (-13.0, -48.0), (15.6, -33.2), (2.0, -66.0), (-8.0, -67.0), (9.6, -66.4), (14.8, -57.4))): y = 26.0; p = (x, y, z); dangling(b, p, r.uniform(2.0, 6.0), 700 + k, 0.012)
    for p, tt in (((-13.5, 4.6, -44.0), 0.0), ((13.6, 7.1, -42.0), math.pi / 2), ((-6.0, SHOP - 0.4, -65.4), 0.0), ((5.4, SHOP - 0.4, -66.4), 0.0)): tube_out(b, p, tt)
    # its near wall, from behind: the same holes
    # on its floors
    for x, y, z, q, n in ((-7.6, 0, -33.0, 1.1, 14), (12.6, 0, -39.4, 1.0, 11), (-11.6, 5, -61.6, 0.9, 10), (16.4, 7.5, -33.0, 0.8, 8), (-15.6, SHOP, -64.0, 0.7, 8), (4.0, 0, -64.4, 1.1, 12), (-13.6, 0, -57.0, 1.2, 12), (15.4, 0, -62.0, 1.0, 9), (-14.6, 0, -44.0, 1.1, 10)): heap(b, (x, y, z), q, n, r) if free((x, y, z), q + 0.1) else None
    for p, t, tl in (((-10.6, 0, -47.4), 0.4, (0, 0)), ((-11.0, 0, -46.7), 0.7, (0, 0)), ((16.4, 0, -30.6), 2.2, (0, 1.45)), ((-16.6, 5, -40.6), 1.2, (0, 0)), ((16.6, 7.5, -57.8), 0.5, (0, 0))): trolley(b, np.array(p) + [0, 0.32 if tl[1] else 0, 0], t, tl) if free(p) else None
    for i, (x, z) in enumerate(((-11.6, -36.6), (-13.8, -39.4), (-12.4, -52.6))): cafe(b, (x, 0, z), i * 1.3, i + 1)
    litter(b, (-17.4, -69.4, 17.4, -27), 0.0, 170, r); litter(b, (-17.4, -65.6, -9.4, -27), 5.0, 60, r); litter(b, (10.4, -61.6, 17.4, -28.6), 7.5, 45, r); litter(b, (-17.4, -69.6, 17.4, -63), SHOP, 55, r)
    b.put("directory", (-15.4, SHOP, -69.2), 0.2, tint=(0.62, 0.6, 0.58)); [b.put("bin", p, 1.0, tint=(0.6, 0.58, 0.56)) for p in ((8.6, SHOP, -69.3), (-16.6, 5, -29.0)) if free(p)]
    # the way in to the store: a surround, its name's over it
    for s in (-1, 1): b.box((s * 3.76, SHOP + 1.7, WN + 0.05), (0.32, 3.4, 0.14), (0.34, 0.28, 0.26), MARBLE, r=0.02); b.box((s * 3.76, SHOP + 0.10, WN + 0.07), (0.40, 0.20, 0.20), (0.28, 0.22, 0.21), MARBLE, r=0.02)
    b.box((0, SHOP + 3.52, WN + 0.06), (8.2, 0.24, 0.22), (0.34, 0.28, 0.26), MARBLE, r=0.03); b.box((0, SHOP + 4.55, WN + 0.008), (9.8, 1.25, 0.016), (0.15, 0.125, 0.12), PLAIN, r=0.004); [b.box((0, SHOP + 4.55 + s * 0.66, WN + 0.02), (9.9, 0.05, 0.05), BRASS, METAL) for s in (-1, 1)]
    for x0, x1, y0, y1 in ((-4.6, 4.6, UP + 0.85, UP + 2.7),): [b.box((x, (y0 + y1) / 2, WN - 0.2), (0.09, y1 - y0 + 0.18, 0.46), DARKM, METAL, r=0.008) for x in (x0 - 0.02, -1.55, 1.55, x1 + 0.02)]; [b.box((0, y, WN - 0.2), (x1 - x0 + 0.2, 0.09, 0.46), DARKM, METAL, r=0.008) for y in (y0 - 0.02, y1 + 0.02)]


# ---------------------------------------------------------------- the store

def loop(z, s, y):
    s = s % LONG
    if s < HALF * 2: return np.array([-HALF + s, y, z + ROUND])
    s -= HALF * 2
    if s < math.pi * ROUND: return np.array([HALF + math.sin(s / ROUND) * ROUND, y, z + math.cos(s / ROUND) * ROUND])
    s -= math.pi * ROUND
    if s < HALF * 2: return np.array([HALF - s, y, z - ROUND])
    s -= HALF * 2; return np.array([-HALF - math.sin(s / ROUND) * ROUND, y, z - math.cos(s / ROUND) * ROUND])


def store(b, r):
    y, x1 = SHOP, 17.0; c = CREAM * 0.92; carpet, aisle = np.array((0.36, 0.27, 0.27)), (0.30, 0.255, 0.215)
    for z in LOOPS:                        # what the coats go round on, and how it's hung
        for z2 in (z - ROUND, z + ROUND): b.tube([(-HALF, y + 2.02, z2), (HALF, y + 2.02, z2)], 0.021, (0.44, 0.44, 0.45), METAL, 7, caps=False); b.box((0, y + 2.052, z2), (2 * HALF, 0.030, 0.014), DARKM, METAL, faces="yYzZ", r=0.0)
        for s0 in (HALF * 2, HALF * 4 + math.pi * ROUND): P = [loop(z, s0 + math.pi * ROUND * k / 14, y + 2.02) for k in range(15)]; b.tube(P, 0.021, (0.44, 0.44, 0.45), METAL, 7, caps=False); b.tube([p + [0, 0.034, 0] for p in P], 0.012, DARKM, METAL, 4, caps=False)
        for k in range(14): p = loop(z, LONG * k / 14.0, y); b.tube([p + [0, 2.05, 0], p + [0, 4.0, 0]], 0.009, (0.44, 0.44, 0.45), METAL, 6); b.lathe(p + [0, 4.0, 0], (0, -1, 0), [(0, 0.055), (0.012, 0.05), (0.02, 0.012)], (0.44, 0.44, 0.45), METAL, 10, caps=False)
        q = loop(z, HALF, y); b.box(q + [0, 2.30, 0], (0.50, 0.30, 0.24), (0.30, 0.31, 0.32), METAL, r=0.02); b.lathe(q + [0.1, 2.14, 0], (0, -1, 0), [(0, 0.07), (0.05, 0.07), (0.05, 0.0)], DARKM, METAL, 14)          # what turns it
    # ceiling: a grid, with tiles gone out of it
    for k in range(28): u = -16.4 + k * 1.214; b.box((u, y + 3.985, -87.2), (0.030, 0.022, 33.4), (0.46, 0.45, 0.43), METAL, faces="yxX", r=0.0)
    for k in range(28): z = -103.6 + k * 1.214; b.box((0, y + 3.987, z), (33.8, 0.018, 0.030), (0.46, 0.45, 0.43), METAL, faces="yzZ", r=0.0)
    for k in range(34):
        i, j = int(r.integers(27)), int(r.integers(27)); x, z = -16.4 + (i + 0.5) * 1.214, -103.6 + (j + 0.5) * 1.214; q = [(x - 0.59, y + 3.992, z - 0.59), (x + 0.59, y + 3.992, z - 0.59), (x + 0.59, y + 3.992, z + 0.59), (x - 0.59, y + 3.992, z + 0.59)]; b.quad(*q, BLACK, PLAIN)
        if k % 3 == 0: b.box((x + 0.1, y + 3.72, z), (1.16, 0.022, 1.16), T(c * 0.85), PLAIN, tilt=(r.uniform(-0.2, 0.2), 0, r.choice([-1, 1]) * r.uniform(0.40, 0.55)), r=0.0)
        elif k % 3 == 1: dangling(b, (x, y + 3.98, z), r.uniform(0.3, 1.3), 300 + k)
    for x in (-12.2, -7.0, 0.0, 7.0, 12.2):
        for z in (-72.4, -81.0, -87.0, -93.0, -101.6): tube_out(b, (x, y + 3.98, z), 0.0, int(r.random() < 0.7))
    # columns in looking glass, with a foot and a head
    for x in (-10.5, -3.5, 3.5, 10.5):
        for z in (-74.0, -81.0, -87.0, -93.0, -100.0):
            b.box((x, y + 0.14, z), (0.62, 0.28, 0.62), (0.26, 0.21, 0.20), MARBLE, r=0.02); b.box((x, y + 3.80, z), (0.64, 0.12, 0.64), T(c), PLAIN, r=0.02); b.box((x, y + 3.92, z), (0.80, 0.16, 0.80), T(c), PLAIN, r=0.03); b.box((x, y + 1.15, z), (0.56, 0.05, 0.56), BRASS, METAL, r=0.01); b.box((x, y + 2.35, z), (0.56, 0.05, 0.56), BRASS, METAL, r=0.01)
            for a in range(4):
                with at(b, (x, y, z), a * math.pi / 2): b.box((0, 1.75, 0.254), (0.46, 1.10, 0.008), (0.20, 0.22, 0.225), METAL, faces="Z", r=0.0)
    # the aisle: another carpet, held down with brass
    for x0, x2, z0, z1 in ((-1.7, 1.7, -103.6, -70.8), (-16.4, -1.7, -99.2, -97.0)): b.span((x0, y - 0.004, z0), (x2, y + 0.006, z1), aisle, CLOTH, "Y", r=0.0)
    for s in (-1, 1): b.box((s * 1.7, y + 0.006, -87.2), (0.045, 0.012, 32.8), BRASS, METAL, r=0.003)
    # walls: panels under a rail; shelves of folded things; curtains you can't see behind
    for s in (-1, 1):
        for k in range(8): z = -72.0 - k * 4.0; (b.box((s * (x1 - 0.165), y + 0.62, z - 0.2), (0.03, 0.92, 3.7), T(c * 0.82), PLAIN, r=0.02) if not (s < 0 and -100.2 < z < -95.5) else None)
        for z0, z1 in ([(-103.9, -98.75), (-97.25, -70.5)] if s < 0 else [(-103.9, -70.5)]): b.box((s * (x1 - 0.17), y + 0.08, (z0 + z1) / 2), (0.05, 0.16, z1 - z0), (0.24, 0.18, 0.17), MARBLE, r=0.004); b.box((s * (x1 - 0.18), y + 1.14, (z0 + z1) / 2), (0.07, 0.06, z1 - z0), OAK, BOARD, r=0.014)
    b.box((0, y + 0.08, DEEP + 0.02), (33.8, 0.16, 0.05), (0.24, 0.18, 0.17), MARBLE, r=0.004); b.box((0, y + 1.14, DEEP + 0.03), (33.8, 0.06, 0.07), OAK, BOARD, r=0.014)
    fold = lambda q, k: [b.box(np.array(q) + [0, 0.035 + 0.055 * j, 0], (0.30, 0.050, 0.34), T(np.array([(0.30, 0.24, 0.26), (0.24, 0.28, 0.32), (0.40, 0.35, 0.28), (0.20, 0.19, 0.20)][(k + j) % 4]) * r.uniform(0.8, 1.2)), CLOTH, r.normal(0, 0.08), r=0.020) for j in range(int(r.integers(1, 5)))]
    for s, z0, z1 in ((-1, -94.6, -88.4), (-1, -86.0, -79.6), (1, -103.2, -99.4)): shelves(b, x1 - 0.15, z0, z1, s, int(abs(z0)), lambda q, k: fold((q[0], q[1] - 0.005, q[2]), k) if k % 2 == 0 else None, rows=(y + 1.55, y + 2.10, y + 2.65))
    for k in range(6):                     # where you'd try them on
        z = -96.4 + k * 3.6; b.box((x1 - 0.75, y + 1.1, z), (1.2, 2.2, 0.05), OAK, BOARD, r=0.006); b.solid((x1 - 1.35, y, z - 0.04), (x1 - 0.15, y + 2.2, z + 0.04))
        if k < 5:
            b.tube([(x1 - 1.35, y + 2.14, z), (x1 - 1.35, y + 2.14, z + 3.6)], 0.014, BRASS, METAL, 7)
            for j, (w, tied) in enumerate(((1.75, 0.0), (1.75, 0.0))):
                if (k * 2 + j) % 5 == 3: w = 0.6          # (that one's open)
                with at(b, (x1 - 1.35, y + 2.12, z + 0.04 + (j * 1.78 if w > 1 else 3.5 - w)), -math.pi / 2, (0, 0)):
                    with at(b, (0, 0, 0), 0.0): curtain(b, w, 2.02, T(np.array((0.34, 0.12, 0.12)) * r.uniform(0.8, 1.1)), 9 if w > 1 else 6, 0.045, 40 + k * 2 + j)
            b.box((x1 - 0.17, y + 1.45, z + 1.8), (0.02, 1.7, 0.8), (0.20, 0.22, 0.225), METAL, r=0.004); b.put("stool", (x1 - 0.6, y, z + 0.6), 0.4, tint=(0.55, 0.5, 0.46))
    # by the door: where you'd pay; a table of gloves; a scale; plinths
    b.put("shop_counter", (-7.25, y, -72.6), 0.0, big=(1.04, 1.0, 1.0), tint=(0.60, 0.55, 0.50)); b.put("shop_counter", (-6.0, y, -72.6), 0.0, big=(1.04, 1.0, 1.0), tint=(0.60, 0.55, 0.50)); b.solid((-7.9, y, -73.0), (-5.35, y + 0.92, -72.2)); b.put("stool", (-6.6, y, -73.5), 1.0, tint=(0.55, 0.5, 0.46)); [b.put("paper_bag", (-7.4 + 0.3 * k, y + 0.91, -72.55), k, tint=(0.55, 0.50, 0.42)) for k in range(2)]
    for x, z in ((6.6, -72.6), (12.6, -72.8), (-12.4, -72.8)): b.lathe((x, y, z), (0, 1, 0), [(0, 0.62), (0.20, 0.62), (0.22, 0.60), (0.22, 0.0)], (0.30, 0.24, 0.23), MARBLE, 30); b.solid((x - 0.55, y, z - 0.55), (x + 0.55, y + 0.22, z + 0.55)); [b.put("gift_box", (x + math.cos(a) * 0.3, y + 0.22, z + math.sin(a) * 0.3), a, tint=(0.52, 0.42, 0.40)) for a in (0.4, 2.2, 4.4)]
    litter(b, (-16.4, -103.4, 16.0, -71), y, 90, r)


# ---------------------------------------------------------------- upstairs

def upstairs(b, r):
    x0, x1 = -20.6, -17.4; band = (0.20, 0.25, 0.22); g = lambda z: SHOP + (-84.4 - z) * -1 * 0 + SHOP * 0 + (0 if z < -96.4 else (z + 96.4) / 12.0 * (UP - SHOP) if z < -84.4 else UP - SHOP); lined(b, x0, 1, -84.3, -72.1, UP, [], None, band); lined(b, x1, -1, -84.3, -76.2, UP, [], None, band); lined(b, x0, 1, -101.9, -96.5, SHOP, [], None, band)
    for x, d in ((x0, 1), (x1, -1)):         # up the stairs: the band, a rail
        for k in range(6): za, zc = -96.4 + 2.0 * k, -96.4 + 2.0 * (k + 1); q = [np.array([x + d * 0.004, g(z) + e, z]) for z, e in ((za, 0.0), (zc, 0.0), (zc, 1.15), (za, 1.15))]; b.quad(*(q if d < 0 else q[::-1]), band, PLAIN)
        P = [np.array([x + d * 0.07, g(z) + 0.95, z]) for z in (-96.2, -84.6)]; b.tube([P[0] - [d * 0.07, 0, 0], *P, P[1] - [d * 0.07, 0, 0]], 0.021, OAK, PLANK, 9, 0.04); [b.tube([(x, g(z) + 0.85, z), (x + d * 0.07, g(z) + 0.87, z), (x + d * 0.07, g(z) + 0.93, z)], 0.008, STEEL_, METAL, 6, 0.02) for z in np.linspace(-95.6, -85.2, 5)]
    pipes(b, (-20.35, UP + 3.4, -101.8), (-20.35, UP + 3.4, -72.2), (0.06, 0.035), ((0.36, 0.17, 0.14), (0.40, 0.40, 0.38)), 0.05, 2.6, reach=0.14)
    for z, y in ((-99.4, SHOP + 2.7), (-90.4, SHOP + 5.4), (-82.0, UP + 2.4), (-75.6, UP + 2.4)): b.put("cage_lamp", (x0, y, z), math.pi / 2, tint=(0.6, 0.6, 0.58)); b.tube([(x0 + 0.02, y + 0.18, z), (x0 + 0.02, UP + 3.4, z)], 0.011, STEEL_, METAL, 6)
    b.box((x1 + 0.135, SHOP + 4.0, -89.0), (0.33, 0.16, 26.0), T(CREAM * 0.8), PLAIN, r=0.01)
    lined_x = lambda z, d, xa, xb: [b.quad(*(q if d > 0 else q[::-1]), band, PLAIN) for k in range(3) for u, v in ((xa + (xb - xa) * k / 3, xa + (xb - xa) * (k + 1) / 3),) for q in ([(u, UP, z + d * 0.004), (v, UP, z + d * 0.004), (v, UP + 1.15, z + d * 0.004), (u, UP + 1.15, z + d * 0.004)],)]
    lined_x(-76.0, 1, x1, -5.3); lined_x(-72.0, -1, x1 - 3.0, -5.3); lined_x(-76.0, 1, 5.3, 7.8); lined_x(-72.0, -1, 5.3, 7.8)
    for x in (-15.0, -10.6): tube_out(b, (x, UP + 3.4, -74.0), 0.0, int(x > -12))
    with at(b, (-13.6, UP, -76.0)): door(b, 0.95, 2.05, (0.30, 0.34, 0.33))
    [b.put(("note_a", "note_c", "note_b")[k % 3], (-9.6 + 0.45 * k, UP + 1.6, -75.994), 0.0, (0, 0.05 * (k - 1)), tint=(0.62, 0.57, 0.46)) for k in range(4)]; b.put("carton_a", (-16.8, UP, -72.5), 0.3, tint=(0.56, 0.5, 0.45)); b.put("carton_b", (-16.8, UP + 0.342, -72.5), 0.6, tint=(0.56, 0.5, 0.45)); litter(b, (-20.2, -83.8, -17.8, -72.4), UP, 14, r); litter(b, (-17, -75.6, 7.6, -72.4), UP, 24, r)
    # the room with the window. Everything that's played here's played from here
    y = UP; lo, hi = -5.1, 5.1; tile, wood = np.array((0.44, 0.39, 0.31)), (0.31, 0.225, 0.165)
    for x, d in ((lo, 1), (hi, -1)): frame_(b, (x - d * 0.1, y, -73.95), math.pi / 2, 1.3, 2.2)
    for i in range(8):                     # quiet walls: squares of something soft
        for j in range(3):
            q = (-4.55 + i * 1.3, y + 0.72 + j * 0.98, -75.985); b.box(q, (1.20, 0.90, 0.05), T(tile * r.uniform(0.85, 1.08)), CLOTH, r=0.05) if not (i == 5 and j == 2) else sliver(b, (q[0], y, -75.3), 0.3, 0.4, 0.04, T(tile), CLOTH, 5)
    for x, d in ((lo, 1), (hi, -1)):
        for j in range(3): b.box((x + d * 0.025, y + 0.72 + j * 0.98, -75.5), (0.05, 0.90, 0.80), T(tile * r.uniform(0.85, 1.08)), CLOTH, r=0.05); b.box((x + d * 0.025, y + 0.72 + j * 0.98, -71.5), (0.05, 0.90, 1.6), T(tile * r.uniform(0.85, 1.08)), CLOTH, r=0.05)
    for k in range(11): za, zc = -76.0 + 0.5 * k, -76.0 + 0.5 * (k + 1); b.quad((lo, y + 0.004, zc), (hi, y + 0.004, zc), (hi, y + 0.004, za), (lo, y + 0.004, za), T(np.array((0.36, 0.265, 0.20)) * r.uniform(0.78, 1.08)), BOARD, u=[(0, zc + k * 3.1), (hi - lo, zc + k * 3.1), (hi - lo, za + k * 3.1), (0, za + k * 3.1)])
    z = -71.0; b.box((0.4, y + 0.88, z), (6.2, 0.045, 0.95), wood, BOARD, r=0.010); b.box((0.4, y + 0.80, z - 0.44), (6.1, 0.12, 0.03), wood, BOARD, r=0.006); [b.box((x, y + 0.43, z + 0.02), (0.05, 0.86, 0.82), T(np.array(wood) * 0.85), BOARD, r=0.006) for x in (-2.62, -0.7, 2.1, 3.42)]; b.box((0.4, y + 0.45, z + 0.42), (6.0, 0.7, 0.025), T(np.array(wood) * 0.8), BOARD, r=0.004)
    for k in range(3): b.box((-1.66, y + 0.15 + k * 0.25, z - 0.38), (1.8, 0.23, 0.03), T(np.array(wood) * 1.05), BOARD, r=0.008); b.lathe((-1.66, y + 0.15 + k * 0.25, z - 0.40), (0, 0, -1), [(0, 0.010), (0.016, 0.010), (0.022, 0.020), (0.032, 0.018), (0.036, 0.0)], BRASS, METAL, 12)
    m = np.array([0.25, y + 0.90, -70.86]); b.lathe(m, (0, 1, 0), [(0, 0.085), (0.012, 0.085), (0.024, 0.06), (0.030, 0.012)], DARKM, METAL, 20); b.tube([m + [0, 0.02, 0], m + [0, 0.20, 0], m + [0.02, 0.32, -0.06], m + [0.03, 0.36, -0.13]], 0.007, STEEL_, METAL, 7, 0.06); b.lathe(m + [0.03, 0.355, -0.115], unit((0.05, 0.12, -1.0)), [(0, 0.014), (0.02, 0.026), (0.07, 0.030), (0.10, 0.028), (0.12, 0.014), (0.124, 0.0)], (0.25, 0.25, 0.26), METAL, 18)          # what they said it into
    a = np.array([2.35, y + 0.90, -70.95])          # what makes it loud
    b.box(a + [0.25, 0.16, 0], (0.95, 0.32, 0.42), (0.25, 0.265, 0.25), METAL, r=0.012); b.box(a + [0.25, 0.16, -0.214], (0.90, 0.27, 0.006), (0.36, 0.35, 0.31), PLAIN, r=0.002)
    for k in range(5): p = a + [-0.10 + k * 0.17, 0.09, -0.217]; b.lathe(p, (0, 0, -1), [(0, 0.026), (0.004, 0.026), (0.006, 0.020), (0.022, 0.018), (0.024, 0.0)], (0.07, 0.065, 0.065), PLAIN, 14); b.box(p + [0, 0.105, 0], (0.10, 0.06, 0.006), (0.58, 0.54, 0.42), PLAIN, r=0.002); b.box(p + [0.01, 0.10, -0.004], (0.003, 0.045, 0.002), BLACK, PLAIN, tilt=(0, 0, 0.5 - 0.2 * k), r=0.0)
    cable(b, [a + [0.6, 0.02, 0.2], a + [0.5, -0.02, 0.35], np.array([3.3, y + 0.3, -70.5]), np.array([4.4, y + 0.02, -70.7]), np.array([5.06, y + 0.3, -70.9]), np.array([5.06, y + 3.3, -70.9])], 0.012, BLACK, 0.02); cable(b, [m + [0, 0.02, 0.05], m + [-0.4, 0.01, 0.25], a + [-0.4, 0.01, 0.15]], 0.006, BLACK, 0.0)
    b.put("table_lamp_c", (0.62, y + 0.902, -71.25), 0.5, tint=(0.50, 0.50, 0.46)); b.put("cup", (-0.35, y + 0.902, -71.1), 0.6, tint=(0.62, 0.58, 0.52)); b.put("newspaper", (-1.2, y + 0.902, -71.0), 0.3, tint=(0.62, 0.58, 0.5)); [b.put("note_b", (-0.7 + 0.12 * k, y + 0.906 + 0.001 * k, -71.18), 0.2 * k, (-math.pi / 2, 0), tint=(0.66, 0.62, 0.54)) for k in range(3)]
    for p, t in (((-4.72, y, -72.2), math.pi / 2), ((4.72, y, -75.4), -math.pi / 2)):          # records, edge on
        b.put("bookcase", p, t, tint=(0.52, 0.46, 0.42)); b.solid(np.array(p) - [0.22, 0, 0.56], np.array(p) + [0.22, 1.9, 0.56])
    for k in range(7): b.box((-3.4 + 0.03 * k, y + 0.155, -72.05), (0.004, 0.31, 0.31), T(np.array([(0.40, 0.34, 0.27), (0.27, 0.16, 0.15), (0.22, 0.25, 0.28)][k % 3])), PLAIN, tilt=(0, 0, 0.10 + 0.02 * k), r=0.0)
    b.box((-3.3, y + 0.02, -72.05), (0.5, 0.02, 0.36), wood, BOARD); tube_out(b, (-2.6, y + 3.4, -73.8), 0.0, 1); tube_out(b, (2.4, y + 3.4, -73.8), 0.0, 1); [b.box((x, y + 3.36, -73.2), (0.02, 0.03, 5.4), T(tile * 0.8), PLAIN) for x in np.arange(-4.4, 4.5, 1.1)]; b.put("rug", (0.9, y + 0.002, -73.4), 0.05, big=(1.15, 1, 1.2), tint=(0.40, 0.33, 0.31))
    frame_(b, (8.0, y, -73.8), math.pi / 2, 1.6, 2.3, STEEL_, METAL, 0.36); b.put("back_door", (8.12, y, -74.56), math.pi * 0.06, big=(1.3, 1.08, 1), tint=(0.5, 0.52, 0.5))


def top(b, r):
    """The roof, and the arches again: from the outside this time."""
    y, x0, x1, z0, z1 = UP, 8.0, 30.0, -96.0, -71.0; pale = (0.62, 0.59, 0.56)
    for k in range(11): b.put("coping", (x0 + 1.0 + (k + 0.5) * 21.0 / 11 * 1.0, y + 1.205, z1), math.pi / 2, big=(1, 1, 21.0 / 22), tint=pale)
    for k in range(13): b.put("coping", (x1, y + 1.205, z0 + (k + 0.5) * 25.0 / 13), 0.0, big=(1, 1, 25.0 / 26), tint=pale)
    b.box((x1 - 0.215, y + 0.09, (z0 + z1) / 2), (0.05, 0.18, z1 - z0 - 0.5), (0.44, 0.37, 0.34), PLAIN, r=0.01); b.box(((x0 + x1) / 2, y + 0.09, z1 - 0.215), (x1 - x0 - 0.4, 0.18, 0.05), (0.44, 0.37, 0.34), PLAIN, r=0.01); b.box((19.0, y + 6.06, z0 - 0.02), (22.3, 0.14, 0.56), T(CREAM), PLAIN, r=0.02); b.box((19.0, y + 5.7, z0 + 0.22 - 0.2), (22.0, 0.10, 0.06), T(CREAM), PLAIN, r=0.02); [b.box(((a + c) / 2, y + 0.09, z0 + 0.02), (c - a, 0.18, 0.05), (0.44, 0.37, 0.34), PLAIN, r=0.01) for a, c in ((8.1, 11.1), (14.9, 17.1), (20.9, 23.1), (26.9, 29.8))]
    for x in (13.0, 19.0, 25.0):
        for s in (-1, 1): b.put("arch_foot", (x + s * 1.68, y, z0 + 0.16), tint=pale); b.put("arch_head", (x + s * 1.68, y + 1.70, z0 + 0.16), tint=pale)
        b.put("keystone", (x, y + 3.40, z0 + 0.20), tint=pale)
    for i, (x, z, h) in enumerate(((16.4, -94.9, 0.7), (21.6, -94.9, 0.7), (9.0, -94.8, 0.8), (28.8, -72.3, 0.74))): q = np.array([x, y, z]); t = (0, 0) if i != 1 else (0, 1.45); b.put("urn", q + [0, 0.30 if i == 1 else 0, 0], i * 1.3, t, h / 0.70, tint=pale); [b.tube([q + [0, h * 0.8, 0], q + [r.normal(0, 0.2), h + 0.4, r.normal(0, 0.2)], q + [r.normal(0, 0.4), h + r.uniform(0.5, 0.9), r.normal(0, 0.4)]], [0.010, 0.007, 0.002], (0.18, 0.14, 0.10), BARK, 5, 0.2) for _ in range(5)] if i != 1 else heap(b, q + [0.5, 0, 0], 0.4, 5, r, (0.26, 0.21, 0.17))
    c = np.array([11.0, y + 0.62, -84.0]); b.box(c, (1.38, 0.06, 4.78), (0.20, 0.165, 0.135), EARTH, faces="Y"); [b.tube([p, p + [r.normal(0, 0.12), h / 2, r.normal(0, 0.12)], p + [r.normal(0, 0.3), h, r.normal(0, 0.3)]], [0.012, 0.008, 0.002], (0.18, 0.14, 0.10), BARK, 5, 0.2) for _ in range(26) for h in (r.uniform(0.3, 0.9),) for p in (c + [r.uniform(-0.6, 0.6), 0, r.uniform(-2.2, 2.2)],)]
    poles = [np.array(p) for p in ((8.2, y + 3.4, -76.0), (17.0, y + 2.9, -80.5), (23.0, y + 2.9, -86.0), (29.9, y + 1.3, -92.0))]
    for p in poles[1:3]: b.lathe((p[0], y, p[2]), (0, 1, 0), [(0, 0.16), (0.03, 0.16), (0.05, 0.03), (2.9, 0.022)], DARKM, METAL, 12); b.solid((p[0] - 0.10, y, p[2] - 0.10), (p[0] + 0.10, y + 2, p[2] + 0.10))
    for a, e in zip(poles, poles[1:]):
        u = np.linspace(0, 1, 14); P = [a + (e - a) * v - [0, 2.4 * v * (1 - v), 0] for v in u]; b.tube(P, 0.007, (0.06, 0.06, 0.065), CLOTH, 4); [(b.put("bulb_cap", p, tint=(0.5, 0.5, 0.5)), b.lathe(p - [0, 0.04, 0], (0, -1, 0), [(0, 0.012), (0.03, 0.030), (0.055, 0.028), (0.075, 0.0)], (0.33, 0.31, 0.27), PLAIN, 8, caps=False)) for k, p in enumerate(P) if 0 < k < 13]
    for i, (x, z) in enumerate(((21.0, -78.4), (26.0, -82.4), (13.6, -88.4))): cafe(b, (x, y, z), i * 1.7, i + 1) if free((x, y, z), 1.0) else None
    b.tube([(8.7, y + 6.0, z0 + 0.12), (8.7, y + 0.25, z0 + 0.12), (8.7, y + 0.06, z0 + 0.32)], 0.045, (0.42, 0.36, 0.33), METAL, 9, 0.08); litter(b, (8.6, -95.4, 29.4, -71.6), y, 80, r, [(11, -84, 2.4)])


# ---------------------------------------------------------------- where the cars are

def below(b, r):
    P = PARK; paint = (0.52, 0.51, 0.47)
    for x in (-14.0, -6.0, 2.0, 10.0, 18.0, 26.0):
        for z in (-14.0, -5.0, 2.4, 9.6, 18.0): b.box((x, P + 0.06, z), (0.74, 0.12, 0.74), T(CON * 0.95), CONCRETE, r=0.02); b.box((x, P + 1.62, z), (0.612, 0.50, 0.612), [(0.42, 0.20, 0.16), (0.24, 0.31, 0.36), (0.42, 0.37, 0.20)][int(x + 14) // 8 % 3], PLAIN, faces="xXzZ", r=0.0)
    for z in np.arange(-18, 26, 6.0): b.box((0, -0.66, z), (60.0, 0.12, 0.30), T(CON * 0.9), CONCRETE)
    for z0, z1, y in ((-12.9, -7.9, 0), (11.4, 16.6, 0)):
        for x in np.arange(-26.0, 29, 2.95): b.span((x - 0.05, P - 0.01, z0), (x + 0.05, P + 0.004, z1), paint, PLAIN, "Y", r=0.0) if r.random() < 0.9 else None
    for z, q, c in ((-6.6, 0.055, (0.36, 0.15, 0.13)), (-6.95, 0.035, (0.40, 0.40, 0.39)), (11.0, 0.085, (0.36, 0.37, 0.37)), (11.35, 0.045, (0.24, 0.31, 0.36))): b.tube([(-30, -1.12, z), (30, -1.12, z)], q, c, METAL, 10); [b.box((x, -0.92, z), (0.03, 0.34, 0.03), STEEL_, METAL) for x in np.arange(-28, 30, 4.0)]; [b.lathe((x, -1.12, z), (1, 0, 0), [(-0.05, q + 0.004), (-0.05, q + 0.018), (0.05, q + 0.018), (0.05, q + 0.004)], T(np.array(c) * 0.9), METAL, 12, caps=False) for x in np.arange(-26, 30, 6.0)]
    duct(b, (-29.5, -1.20, -16.4), (29.5, -1.20, -16.4), 0.9, 0.44, (0.40, 0.41, 0.41), 2.0, (4, 11, 19, 26)); duct(b, (-29.5, -1.20, 21.6), (29.5, -1.20, 21.6), 0.9, 0.44, (0.40, 0.41, 0.41), 2.0, (6, 14, 22))
    for x in np.arange(-22.0, 27, 8.0):
        for z in (-10.4, 0.2, 5.6, 14.0): b.put("park_lamp", (x, -1.02, z), math.pi * (int(x) // 8 % 2), (0, 0) if (x * 3 + z) % 5 > 1.2 else (0.0, 0.16), tint=(0.58, 0.58, 0.56)); [b.tube([(x + e, -0.72, z), (x + e, -0.6, z)], 0.006, DARKM, METAL, 4) for e in (-1.0, 1.0)]
    for x in np.arange(-24, 29, 8.0):
        with at(b, (x, -1.17, -6.6)): sprinkler(b)
    for x in (-18.0, -3.0, 6.0, 15.0, 24.0): b.put("drain", (x, P, 0.95), tint=(0.6, 0.6, 0.6))
    for z, turn, x in ((3.4, -math.pi / 2, 29.84), (8.8, -math.pi / 2, 29.84)):
        with at(b, (x, P + 0.92, z - 3.2 if z < 5 else z + 1.2), turn): (hose if z < 5 else cabinet)(b)
    with at(b, (29.84, P + 0.02, 11.4), -math.pi / 2): extinguisher(b)
    for x, z, k in ((-8.0, -10.2, 0), (-2.4, -9.4, 1), (4.4, -10.0, 2), (13.6, -9.6, 0), (21.8, -10.6, 1), (-10.2, 14.2, 1), (-1.6, 13.6, 0), (6.4, 14.6, 2), (14.2, 14.0, 0), (22.4, 13.4, 1)): b.put("wheel_stop", (x, P, z + math.copysign(2.75, z)), tint=(0.6, 0.6, 0.6))
    def panes(p, turn, tilt=(0, 0)):      # the glass in a car (as mall.car)
        with at(b, p, turn, tilt):
            zc = [(-0.76, 0.805), (-0.22, 1.235), (0.98, 1.255), (1.40, 0.83)]; xs = (0.77, 0.60, 0.61, 0.76); g = (0.36, 0.42, 0.42)
            for s in (-1, 1): A = [np.array([s * xs[k] * 0.995, zc[k][1], zc[k][0]]) for k in range(4)]; q = [A[0], A[3], A[2], A[1]]; b.quad(*(q if s < 0 else q[::-1]), g, GLASS)
            for k, (u, v) in enumerate(((0, 1), (3, 2))): q = [(-xs[u] * 0.97, zc[u][1], zc[u][0]), (xs[u] * 0.97, zc[u][1], zc[u][0]), (xs[v] * 0.97, zc[v][1], zc[v][0]), (-xs[v] * 0.97, zc[v][1], zc[v][0])]; b.quad(*(q[::-1] if k == 0 else q), g, GLASS)
    for x, z, t, how in ((-8.0, -10.2, 0.0, 0), (4.4, -10.0, -0.06, 2), (13.6, -9.6, 0.5, 0), (-1.6, 13.6, math.pi - 0.1, 0), (6.4, 14.6, math.pi + 0.3, 2), (14.2, 14.0, math.pi, 0)): panes((x, P, z), t)
    f = STUCK; k = (f - 0.36) / (2 * math.pi - 0.72); c = around(f, 5.9, P + 5.0 * k); panes(c, -f + 0.55, (0.06, -0.15))
    with at(b, c, -f + 0.55, (0.06, -0.15)): [b.box((x, 0.62, z), (0.22, 0.07, 0.02), (1.0, 0.52, 0.12), LIT, r=0.004) for x in (-0.72, 0.72) for z in (-2.115, 2.115)]          # (its four corners go on and off)
    for x, z, q, n in ((-17.4, 9.0, 0.9, 10), (8.0, -14.0, 0.8, 8), (20.6, 9.6, 0.7, 7)): heap(b, (x, P, z), q, n, r, CON) if free((x, P, z), q) else None
    trolley(b, (27.6, P, 1.0), 2.6, ); trolley(b, (27.2, P, 1.7), 2.4); trolley(b, (-3.4, P + 0.32, 4.2), 0.8, (0, 1.45)) if free((-3.4, P, 4.2)) else None; litter(b, (-29, -19, 29, 25), P, 150, r)
    # up the ramp: a kerb each side, striped; arrows; a rail of lamps round the middle
    a0, a1 = 0.36, 2 * math.pi - 0.36; n = 72
    for r0, r1, s in ((2.92, 3.14, 1), (7.70, 7.98, -1)):
        for i in range(n):
            if s < 0 and (i < 0 or i > n): continue
            u, v = a0 + (a1 - a0) * i / n, a0 + (a1 - a0) * (i + 1) / n; ya, yc = P + 5.0 * i / n, P + 5.0 * (i + 1) / n; h = np.array([0, 0.15, 0]); A, B, C, D = around(u, r0, ya), around(u, r1, ya), around(v, r1, yc), around(v, r0, yc); col = (0.50, 0.40, 0.13) if i // 3 % 2 else (0.10, 0.10, 0.10)
            for q, way in (([A + h, B + h, C + h, D + h], (0, 1, 0)), ([B, C, C + h, B + h] if s > 0 else [A, D, D + h, A + h], None)):
                w = np.array(way) if way else (around(u, 1.0, 0) - around(u, 0.0, 0)) * (1 if s > 0 else -1); q = q if np.cross(q[1] - q[0], q[2] - q[0]) @ w > 0 else q[::-1]; b.quad(*q, col, PLAIN)
    for a in np.arange(0.9, 5.9, 0.7): p = around(a, 2.90, P + 5.0 * (a - a0) / (a1 - a0) + 2.1); d = unit(around(a, 1.0, 0) - around(a, 0.0, 0)); b.put("cage_lamp", p, math.atan2(d[0], d[2]), tint=(0.58, 0.58, 0.56))
    for a in np.arange(1.1, 5.9, 0.42): p = around(a, 7.86, P + 5.0 * (a - a0) / (a1 - a0)); d = -unit(around(a, 1.0, 0) - around(a, 0.0, 0)); [b.box(p + [0, h, 0], (0.42 * 7.86 - 0.02, 0.06, 0.10), (0.34, 0.30, 0.26), BOARD, math.atan2(d[0], d[2]), r=0.012) for h in (0.62,)]
    # the way in from there: skirting, a band, pipes
    for z, d in ((4.4, 1), (7.6, -1)):
        for k in range(6): xa, xb = 12.2 + 17.6 * k / 6, 12.2 + 17.6 * (k + 1) / 6; q = [(xa, 0, z + d * 0.004), (xb, 0, z + d * 0.004), (xb, 1.15, z + d * 0.004), (xa, 1.15, z + d * 0.004)]; b.quad(*(q if d > 0 else q[::-1]), (0.20, 0.25, 0.225), PLAIN)
        b.box((21.0, 1.17, z + d * 0.006), (17.6, 0.045, 0.012), (0.11, 0.14, 0.125), PLAIN, r=0.0); b.box((21.0, 0.06, z + d * 0.012), (17.6, 0.12, 0.024), (0.09, 0.115, 0.10), PLAIN, r=0.004)
    pipes(b, (12.4, 3.0, 4.75), (29.6, 3.0, 4.75), (0.05, 0.075), ((0.36, 0.17, 0.14), (0.40, 0.40, 0.38)), 0.05, 2.4, reach=0.14); [tube_out(b, (x, 3.0, 6.0), 0.0, k) for x, k in ((15.4, 1), (20.0, 0), (24.6, 1))]; litter(b, (12.6, 4.7, 29.4, 7.4), 0.0, 26, r)


# ---------------------------------------------------------------- the lamps that are on

ONE = [(-16.5, 2.72, -11.0), (-13.6, 2.72, -13.4)]; RING = [ISLE + [math.cos(a) * 1.04, 3.50, math.sin(a) * 1.04] for a in np.arange(4) * math.pi / 2 + 0.6]; ROUND_ = [(0.0, -102.4), (-8.0, -90.0), (8.0, -84.0), (0.0, -72.4)]; DESK = np.array([0.74, UP + 1.36, -71.04])
def bulbs(b):
    for p in ONE: p = np.array(p); b.put("tin_shade", p, 0.0, tint=(0.42, 0.42, 0.40)); b.lump(p - [0, 0.01, 0], (0.045, 0.055, 0.045), (1.0, 0.94, 0.82), LIT, 0, 1, (8, 12)); b.tube([p + [0, 0.22, 0], (p[0], 3.5, p[2])], 0.005, BLACK, CLOTH, 4)
    for p in RING: b.lump(p, (0.060, 0.075, 0.060), (1.0, 0.94, 0.80), LIT, 0, 1, (8, 12))
    for x, z in ROUND_: b.lathe((x, SHOP + 4.0, z), (0, -1, 0), [(0, 0.16), (0.04, 0.16), (0.05, 0.12)], STEEL_, METAL, 20, caps=False); b.lathe((x, SHOP + 3.955, z), (0, -1, 0), [(0, 0.12), (0.04, 0.19), (0.12, 0.22), (0.20, 0.19), (0.26, 0.10), (0.275, 0.0)], (0.94, 1.0, 1.0), LIT, 22, caps=False)


# ---------------------------------------------------------------- all of it

COLD, WARM, WHITE, AMBER = (0.70, 1.0, 0.84), (1.0, 0.79, 0.52), (0.84, 0.95, 1.0), (1.0, 0.62, 0.28)


def watch(b, puts):
    """What's left on for the night watchman: about one in five of what hangs there, and no more than that. Each part has its own colour, so you can tell where you are. Not where the music is: that has lamps of its own, and they go out."""
    on, seen, was = [], {}, b.here
    for name, M, p, t in puts:
        kind = {"park_lamp": "park", "strip": "strip", "tube_lamp": None, "downlight": "down", "cage_lamp": "cage"}.get(name)
        if kind is None: continue
        q = (M @ np.append(p, 1.0))[:3]; x, y, z = q; area = (kind, int(y // 5), z < -27); i = seen[area] = seen.get(area, -1) + 1
        if x < -12 and -15.5 < z < -9 and 0 < y < 4 or np.hypot(x, z + 50) < 6 or -16 < x < 17 and z < -99 or -6 < x < 6 and z < -70 and y > 18: continue          # (the loudspeakers' rooms)
        if not {"park": i * 5 % 7 in (0, 3), "strip": i * 5 % 6 == 1, "down": i * 7 % 11 in ((0, 4, 8) if z < -27 else (0, 4)), "cage": i % 3 == 1}[kind]: continue
        b.here = M
        with at(b, p, t):
            to = lambda v: (b.here @ np.append(v, 1.0))[:3]; n = b.here[:3, :3] @ np.array([0.0, 0.0, 1.0])
            if kind == "down": b.lathe((0, 0.004, 0), (0, -1, 0), [(0, 0.060), (0.010, 0.050), (0.016, 0)], WARM, LIT, 16, caps=False); on.append((to((0, -0.03, 0)), (0, -1, 0), 0.20, 0.20, 900.0 if z < -27 else 620.0, WARM))
            elif kind == "cage": b.lump((0, 0, 0.055), (0.050, 0.085, 0.050), (1.0, 0.72, 0.40), LIT, 0, 1, (8, 12)); on.append((to((0, 0, 0.17)), n + [0, -0.35, 0], 0.16, 0.20, 110.0, AMBER))
            else:
                col = COLD if kind == "park" else WHITE; l, y0, zs = (1.15, -0.030, (-0.055, 0.055)) if kind == "park" else (1.50, -0.022, (-0.055, 0.055)); [b.tube([(-l, y0, e), (l, y0, e)], 0.019, tuple(np.array(col) * 0.96), LIT, 7) for e in zs]
                f = (to((0, y0 - 0.07, 0)), to((1, y0 - 0.07, 0))); along = abs((f[1] - f[0])[0]) > 0.7; on.append((f[0], (0, -1, 0), *((2 * l, 0.16) if along else (0.16, 2 * l)), 72.0 if kind == "park" else 48.0, col))
    b.here = was; print("%d of them left on" % len(on), flush=True); return on


@place("closing")
def closing(b, tape):
    puts, real_put = [], b.put
    def put(name, p=(0, 0, 0), turn=0.0, *a, **k): puts.append((name, b.here.copy(), np.asarray(p, float), turn)); return real_put(name, p, turn, *a, **k)
    b.put = put
    b.tiny = 0.14; b.cell = 12.0; r = np.random.default_rng(16); rails = []; feet = [np.array(q[0]) for q in CLIMBS]; hot = lambda c, k: np.allclose(c, k, atol=0.02)
    def skip(name, q):
        if name != "d3": return name == "d4" or name == "d5"
        M = np.vstack([np.array(q[1]).reshape(3, 4), [0, 0, 0, 1]]); o = M[:3, 3]; w = lambda p: (M @ np.array([*p, 1.0]))[:3]; turned = abs(M[0, 0]) < 0.5
        if turned and abs(abs(o[0]) - 12.0) < 0.01 and abs(o[2]) < 12.1 and min(abs(o[1] - f) for f in F) < 0.01 and q[0] == "box": return True          # (a shop: made again)
        if turned and abs(abs(o[0]) - 18.0) < 0.01 and o[2] < -31 and q[0] == "box": return True
        if q[0] == "box":
            c, z, k = w(q[2]), q[3], q[5]
            if k == GLASS and abs(z[1] - 0.96) < 1e-3: rails.append((M @ move(np.array(q[2]) - [z[0] / 2, 0.54, 0]), z[0])); return True
            if k == BOARD and abs(z[1] - 0.08) < 1e-3 and abs(z[2] - 0.08) < 1e-3: return True
            if k == PLAIN and hot(z, (0.5, 4.0, 0.5)): return False
            if k == BOARD and (hot(z, (6.2, 0.9, 0.95)) or hot(z, (2.4, 0.9, 0.7))): return True
            if k == PLANK and abs(z[1] - 2.7) < 0.01 and abs(z[2] - 0.06) < 0.01: return True          # (the shutter over the first floor's escalator)
            if k == BOARD and abs(c[1] + 0.15) < 0.01 and -17.5 < c[0] < -12 and c[2] < -9: return True          # (the lamp shop's floor and walls: `room`)
            if k == PLAIN and -17.4 < c[0] < -12 and -15.1 < c[2] < -9.0 and c[1] < 3.7: return True
        if q[0] == "post":
            a, e = w(q[2]), w(q[3])
            if q[6] is not None and min(a[1], e[1]) > 14.95 and max(abs(a[0]), abs(e[0])) < 12.1 and max(a[2], e[2]) > -26.5 and min(a[2], e[2]) > -26.5: return True          # (the roof)
            if abs(q[4] - 0.055) < 1e-3: return True          # (rubber)
            if abs(q[4] - 0.028) < 1e-3 or abs(q[4] - 0.018) < 1e-3: return True          # (what the coats go round on)
            if abs(abs(e[1] - a[1]) - 0.52) < 0.01 and abs(a[0] - e[0]) < 0.01: return True          # (planters)
        if q[0] == "box" and k == GLASS and False: return True
        return False
    b.read(tape, skip); main = b.now; b.where = part_of; thing = {t.name: t for t in b.things}
    b.now = thing["d4"]; slats(b, 0.0, 5.4, 0.12, 2.75, 0.0, (0.34, 0.52, 0.47)); slats_back(b, 5.4, 2.75); b.now.patches[-1].col[:] = (0.34, 0.52, 0.47); [b.put("shutter_foot", (2.7, 0.056, e * 0.004), t, big=(5.4 / 5.34, 1, 1.1), tint=(0.6, 0.55, 0.40)) for e, t in ((1, 0.0), (-1, math.pi))]
    b.now = thing["d5"]; b.put("back_door", (0, 0, 0), 0.0, tint=(0.50, 0.53, 0.48)); b.now = main; b.here = np.eye(4)
    fine(b, lambda p: p.kind == PLAIN and abs(p.N[0][1]) < 0.5 and p.w * p.h > 9.0 and p.P[:, 1].min() > -0.6, 1.0, lambda P, N: grime(P, N, CREAM))          # (before anything small's put on them)
    fine(b, lambda p: p.kind == CONCRETE and p.w * p.h > 9.0, 1.2, lambda P, N: grime(P, N, CON, -5.0, 0.35)); fine(b, lambda p: p.kind in (SLAB, ROAD) and p.N[0][1] > 0.9 and p.w * p.h > 9.0, 1.3, lambda P, N: trodden(P, N, STONE * 0.92 if P[:, 1].min() > -0.5 else np.array((0.34, 0.34, 0.35)))); fine(b, lambda p: p.kind == CLOTH and p.N[0][1] > 0.9 and p.w * p.h > 9.0, 1.2, lambda P, N: trodden(P, N, (0.30, 0.215, 0.215)))
    for m, l in rails: broken_rail(b, m, l, r)
    b.here = np.eye(4); [climb(b, *q, k) for k, q in enumerate(CLIMBS)]
    with at(b, (-4.4, 10.0, 15.13)): slats(b, -1.2, 1.2, 0.0, 2.7, 0.0, (0.62, 0.56, 0.39));
    with at(b, (-4.4, 10.0, 15.13), math.pi): slats(b, -1.2, 1.2, 0.0, 2.7, 0.0, (0.62, 0.56, 0.39)); b.box((0, 2.78, 0), (2.7, 0.24, 0.26), STEEL_, METAL, r=0.01)
    hall(b, r); behind(b, r); well(b, r); store(b, r); upstairs(b, r); top(b, r); below(b, r); bulbs(b); b.put = real_put; on = watch(b, puts); halt(b, (-21.0, PARK, 6.0), 1); b.here = np.eye(4); b.boxed()
    way = lambda pts, h=1.6, n=1.6: [tuple(np.array(a) + (np.array(c) - np.array(a)) * t + [0, h, 0]) for a, c in zip(pts, pts[1:]) for t in np.linspace(0, 1, max(2, int(np.linalg.norm(np.array(c) - np.array(a)) / n)))]
    stand = [(x, PARK + 1.6, z) for x in np.arange(-28, 30, 4.0) for z in (-16, -6.5, -2, 2, 6, 11, 18, 24)] + way([around(a, 5.4, PARK + 5.0 * (a - 0.36) / 5.563) for a in np.linspace(0.3, 5.98, 30)]) + way([(30, 0, 6), (12.4, 0, 6)]) + [(x, f + 1.6, z) for f in F[:2] for x in (-10.5, -8.6, -7.0, 7.0, 8.6, 10.5) for z in range(-24, 25, 4)] + [(x, 1.6, z) for x in (-4, -1.5, 2.5, 5) for z in range(-24, 25, 4) if not (abs(x) < 3 and 1 < z < 7)] + [(x, 6.6, z) for x in (-4, 0, 4) for z in (-24, -20, -17, 17, 20, 23)]
    stand += way([(-10, 0, 12), (-19, 0, 12), (-19, 0, 14.5)]) + way([(-19, 0, 14), (-18.9, 0, -17.4)]) + way([(-19, 0, -11.8), (-15, 0, -11.8), (-13, 0, -13.6), (-13, 0, -10.2)]) + [(x, 1.6, z) for x in (-28.5, -26, -23.5, -21.3) for z in (-7, -4.5, -2, 0.5, 3)] + [(x, 1.6, z) for x in np.arange(-16, 17, 4.0) for z in np.arange(-68, -27, 4.0)] + [(x, 6.6, z) for x in (-16, -13, -10) for z in np.arange(-65, -27, 4.0)] + [(x, 9.1, z) for x in (11, 14, 17) for z in np.arange(-61, -28, 4.0)] + [(x, SHOP + 1.6, z) for x in np.arange(-16.5, 17, 3.0) for z in (-64, -67, -69.4)] + [tuple(ISLE + [math.cos(a) * q, 1.6, math.sin(a) * q]) for a in np.arange(0, 6.2, 0.6) for q in (1.8, 3.9)]
    for f, t, h, l in CLIMBS: d = np.array([-math.sin(t), 0, -math.cos(t)]) * l; stand += [tuple(np.array(f) + d * k + [0, h * k + 1.6, 0]) for k in np.linspace(0, 1, 6) if f[1] + h * k < 23.5]
    stand += [(-9 + 19 * k, 6.6 + 2.5 * k, -38.0) for k in np.linspace(0, 1, 9)] + [(x, SHOP + 1.6, z) for x in np.arange(-15.5, 16, 3.1) for z in np.arange(-103, -70.8, 2.9)] + [(16.2, SHOP + 1.5, z) for z in np.arange(-95, -78, 3.6)] + [(-19, SHOP + 1.6 + (UP - SHOP) * k, -96.4 + 12 * k) for k in np.linspace(0, 1, 8)] + [(-19, SHOP + 1.6, -99.5), (-19, UP + 1.6, -80), (-19, UP + 1.6, -74)] + way([(-19, UP, -74), (7.4, UP, -74)]) + [(x, UP + 1.6, z) for x in (-4.2, -2, 0.5, 2.6, 4.4) for z in (-75.2, -73.4, -71.8)] + [(x, UP + 1.6, z) for x in np.arange(9.5, 30, 3.2) for z in np.arange(-94.6, -71.5, 3.2)] + way([(19, UP, -96), (19, UP, -100)], 1.6, 0.8)
    green = (0.24, 1.0, 0.46)
    def night(L):
        import bpy
        sky(L, (0.42, 0.56, 0.85), 0.13); sun(L, (0.34, 0.80, -0.30), 0.85, (0.58, 0.72, 1.0), 0.02)
        for q in on: pane_of_sky(L, *q)
        for x0, x1, z0, z1, y in ((-20.6, -17.0, -18.3, 15.5, 3.62), (-30.4, -20.0, -9.3, 4.3, 4.03), (-17.6, -12.0, -15.1, -8.9, 3.62), (-17.4, 17.4, DEEP - 0.3, WN - 0.3, SHOP + 4.22), (-21.0, -17.0, DEEP + 1.6, -71.7, UP + 3.62), (-17.6, 8.2, -76.4, WN - 0.2, UP + 3.62), (12.0, 30.6, 4.1, 7.9, 3.22)):          # (lids: walls stick out over their ceilings, and nobody'd see that, but there's a sky up there)
            me = bpy.data.meshes.new("lid"); me.from_pydata([(x0, -z0, y), (x1, -z0, y), (x1, -z1, y), (x0, -z1, y)], [], [(0, 1, 2, 3)]); bpy.context.collection.objects.link(bpy.data.objects.new("lid", me))
        for p, t in SIGNS: n = np.array([math.sin(t * math.pi), 0, math.cos(t * math.pi)]); pane_of_sky(L, np.array(p) + n * 0.05, n - [0, 0.25, 0], 0.38, 0.19, 11.0, green)
        pane_of_sky(L, (11.02, 6.15, -20.5), (-1, 0, 0), 1.05, 1.5, 0.75, (0.80, 0.93, 1.0))
    c = around(STUCK, 5.9, PARK + 5.0 * (STUCK - 0.36) / 5.563); t = -STUCK + 0.55; ends = [c + rot(0, t, 0) @ np.array([x, 0.70, z]) for x in (-0.8, 0.8) for z in (-2.3, 2.3)]
    lit = lambda p: 1.0
    hidden = [((s * 12 - 0.12, y - 0.44, -26.1), (s * 12 + 0.12, y - 0.01, 26.1)) for s in (-1, 1) for y in (5.0, 10.0)] + [((-12.1, y - 0.44, s * 26 - 0.12), (12.1, y - 0.01, s * 26 + 0.12)) for s in (-1, 1) for y in (5.0, 10.0)]
    return dict(dim=0.00002, shut=hidden, size=2048, dens=20, glow=1.0, up=1.0, near=3.2, stand=stand, samples=56, tries=24, lit=lit, sky=night,
        lamps=[[(tuple(np.array(ONE[0]) - [0, 0.12, 0]), 0.05, 5.5), (tuple(np.array(ONE[1]) - [0, 0.12, 0]), 0.05, 3.5)], [(tuple(ISLE + (q - ISLE) * [1.25, 1, 1.25]), 0.07, 11.0) for q in RING], [((x, SHOP + 3.55, z), 0.10, q) for (x, z), q in zip(ROUND_, (12.0, 7.0, 7.0, 6.0))],
               [(tuple(DESK - [0, 0.05, 0]), 0.05, 4.2), ((-2.6, UP + 3.1, -73.8), 0.10, 1.2)], [(tuple(q), 0.05, 2.6) for q in ends], [((19.0, UP + 2.2, -98.6), 0.35, 26.0)]],
        eyes=[((0.0, 7.4, -2.0), None, None)], look=((8.0, 1.7, 14.0), (-3.0, 6.0, -8.0)))
