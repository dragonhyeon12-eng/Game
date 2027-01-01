"""12, 0:37: the station, with hardly any of it left. Its ceiling's half down, there's a wood on top of it, and the sun comes in."""
from how import *
import how as H_

T, FAR, WIDE, HALF = 4.5, -8.0, 7.6, 33.0; SUN = (0.35, 0.86, 0.36); YELLOW = (0.97, 0.78, 0.32); EARTH_, ROOF_ = (0.38, 0.30, 0.22), (0.80, 0.82, 0.80); RUST = (0.52, 0.34, 0.24)
POWER, POINTS, SIGNAL = (-28.6, 0, 6.9), (-8.2, 0, 1.6), (9.6, 0, 1.5)
def h2(x, y): v = math.sin(x * 127.1 + y * 311.7) * 43758.5453; return v - math.floor(v)
def open_(i, j):                             # is this bit of the ceiling down? (as in scripts/places/last.gd)
    if not (0 <= i < 22 and 0 <= j < 8): return False
    x = -HALF + i * 3.0; return h2(i * 3.1, j * 7.7) < 0.20 or (abs(x + 1.5) < 4.0 and j in (2, 3, 4, 5) and h2(i, j) < 0.8)
def over(x, z): return not open_(int((x + HALF) // 3.0), int((z - (FAR - WIDE)) // 2.9))          # is there anything to hang from?
mix = lambda c, k: tuple(np.clip(np.array(c, float) * k, 0, 1))


def wagon(b, x, i):
    r = np.random.default_rng(i)
    with at(b, (x, 0, 0)):
        b.box((0, 1.20, 0), (7.2, 0.10, 2.1), (0.36, 0.28, 0.21), EARTH, faces="Y")
        for k in range(46): blades(b, (r.uniform(-3.4, 3.4), 1.24, r.uniform(-0.95, 0.95)), i * 100 + k, r.uniform(0.3, 0.6), 3, r.uniform(0.35, 0.6))
        for k in range(6): hang(b, (r.uniform(-3.3, 3.3), 1.33, (1 if k % 2 else -1) * 1.15), r.uniform(0.4, 0.9), i * 20 + k, 0.5, 3)
        bush(b, (-1.8 + i, 1.2, 0.2), 40 + i, (0.6, 0.8, 0.5), ["broad", "slim", "broad"][i], 0.20, 110, 0.3)


def bridge(b):
    for x in (-1.25, 0.0, 1.25): b.box((x, -0.15, -4.0), (0.10, 0.12, 7.96), (0.42, 0.42, 0.45), METAL)
    for x in (-1.42, 1.42): b.box((x, 0.015, -4.0), (0.09, 0.09, 7.96), YELLOW, METAL, r=0.012)


@place("last")
def last(b, tape):
    lit_ = lambda q: abs(q[2][1] - (T - 0.19)) < 0.002 and q[3][0] > 2.9
    b.also = lambda name, q: (q[0] == "box" and name == "d38" and ((abs(q[3][1] - 0.24) < 1e-3 and abs(q[3][2] - 2.9) < 1e-3) or lit_(q) or (abs(q[2][1] - (T - 0.13)) < 0.002 and q[3][0] > 3) or (abs(q[3][1] - 0.14) < 1e-3 and abs(q[3][2] - 0.4) < 1e-3 and q[5] == PLAIN))) or (q[0] == "lump" and name == "d38" and q[5] == LEAF) or (name[0] == "m" and q[0] != "model") or (name in ("d25", "d37") and q[0] != "model") or (q[0] == "quad" and name == "d38" and all(abs(abs(v[0]) - HALF) < 0.01 and -0.06 < v[1] < 0.01 for v in q[2:6]))
    base = H_.HOW["station0"](b, tape); off = {t["name"] for t in b.tape if any(q[0] == "model" and q[3] in ("flatcar", "post_box") for q in t["ops"])}          # (the goods train's made by itself: freight.py)
    b.things = [t for t in b.things if t.name not in off]; b.boxes = [q for q in b.boxes if q[7] in b.things]; b.models = [q for q in b.models if q[3] in b.things]; thing = {t.name: t for t in b.things}; main = b.now = max((t for t in b.things if not t.own), key=lambda t: len(t.patches)); r = np.random.default_rng(37); b.tiny = 0.12; b.cell = 16.0
    # what's many of, or moves
    for i, n in enumerate(("m0", "m1")): b.now = thing[n]; tree(b, (0, 0, 0), [5, 14][i], [4.7, 4.5][i], [2.4, 2.1][i], [0.15, 0.13][i], ["broad", "slim"][i], 0.34, hue=0.5, many=1.9, tidy=0.3, clear=0.38)
    b.now = thing["d25"]; bridge(b); b.now = thing["d37"]
    for i in range(3): wagon(b, -8.4 * i, i)
    b.now = main
    # the ceiling: panels of concrete, a rib of steel here and there, and where it's down, what it was holding up
    for i in range(22):
        for j in range(8):
            x0, z0 = -HALF + i * 3.0, FAR - WIDE + j * 2.9; xc, zc = x0 + 1.5, z0 + 1.45
            if not open_(i, j):
                b.box((xc, T + 0.12, zc), (3.0, 0.24, 2.9), mix(ROOF_, r.uniform(0.93, 1.03)), CONCRETE, faces="y", r=0.0); b.k = 0.0; b.box((xc, T + 0.42, zc), (3.02, 0.03, 2.92), EARTH_, PLAIN, faces="Y", r=0.0); b.k = 1.0; continue
            for dx, dz in ((-1, 0), (1, 0), (0, -1), (0, 1)):          # its edges: broken concrete, bars, a hand of soil, roots
                inside = 0 <= i + dx < 22 and 0 <= j + dz < 8
                if inside and open_(i + dx, j + dz): continue
                L = 2.9 if dx else 3.0; ex, ez = xc + dx * 1.5, zc + dz * 1.45; n = 13; u = np.linspace(-L / 2 - 0.02, L / 2 + 0.02, n); f = lambda k, a: r.normal(0, a, n) * 1.0 + 0.5 * a * np.sin(u * 5 + k)
                rag, rag2, rag3 = np.abs(f(1, 0.09)) + 0.04, np.abs(f(2, 0.07)) + 0.02, np.abs(f(3, 0.06)); pt = lambda off, y: np.stack([ex - dx * off + (0 if dx else 1) * u, np.broadcast_to(y, n) + 0.0, ez - dz * off + (0 if dz else 1) * u], -1)
                for A, B_, c, k in ((pt(-0.02, T), pt(rag, T + 0.012 * r.normal(0, 1, n)), mix(ROOF_, 0.98), CONCRETE), (pt(rag, T), pt(rag2, T + 0.24), mix(ROOF_, 0.86), CONCRETE), (pt(rag2, T + 0.24), pt(rag3, T + 0.66 + 0.03 * r.normal(0, 1, n)), EARTH_, EARTH)):
                    P = np.stack([A, B_]); g = grid(P, None, np.stack([np.broadcast_to(u, (2, n)), np.array([[0.0] * n, [0.35] * n])], -1), L, 0.35, c, k); m = np.array([-dx, -0.35 if k == EARTH else -0.8, -dz]); 
                    if (g.N @ m).mean() < 0: g.N = -g.N
                    q = np.cross(g.P[g.F[4][1]] - g.P[g.F[4][0]], g.P[g.F[4][2]] - g.P[g.F[4][0]]); g.F = g.F if q @ g.N[g.F[4][0]] > 0 else g.F[:, ::-1].copy(); b.add(g)
                for k in range(int(r.integers(2, 5))): p = r.uniform(-L / 2 + 0.1, L / 2 - 0.1); o = np.array([ex + (0 if dx else p), T + r.uniform(0.06, 0.18), ez + (0 if dz else p)]); d = np.array([-dx, 0, -dz]); l = r.uniform(0.25, 0.85); b.tube([o - d * 0.05, o + d * l * 0.6, o + d * l + [r.normal(0, 0.08), -r.uniform(0.05, 0.45) * l, r.normal(0, 0.08)]], 0.008, RUST, METAL, 5)
                for k in range(3): p = r.uniform(-L / 2, L / 2); o = np.array([ex - dx * 0.10 + (0 if dx else p), T + 0.55, ez - dz * 0.10 + (0 if dz else p)]); hang(b, o, r.uniform(0.5, 2.2), i * 80 + j * 9 + k + (dx + 2 * dz + 3), r.uniform(0.4, 0.8), 3, r.uniform(0.35, 0.6)); vine(b, o - [0, 0.2, 0], r.uniform(0.4, 1.3), i * 30 + j + k, 0.007, (0.42, 0.34, 0.24)) if k == 0 else None
                for k in range(5): p = r.uniform(-L / 2, L / 2); blades(b, (ex + dx * r.uniform(-0.06, 0.15) + (0 if dx else p), T + 0.66, ez + dz * r.uniform(-0.06, 0.15) + (0 if dz else p)), 3000 + i * 90 + j * 9 + k, r.uniform(0.35, 0.6), 3)
            if h2(i, j * 3.3) < 0.75 and not (-8.3 < zc < 0.3) and not (abs(xc) < 2.6):          # what fell: a heap of it, gone green
                for k in range(int(r.integers(7, 14))): a = r.uniform(0, 6.28); q = abs(r.normal(0, 0.62)); p = (xc + math.cos(a) * q, -0.03 + 0.10 * math.exp(-q * 2), zc + math.sin(a) * q); shard(b, p, r.uniform(0, 6), r.uniform(0.10, 0.36), r.uniform(0.05, 0.14), mix(ROOF_, r.uniform(0.80, 0.98)), CONCRETE, i * 100 + j * 10 + k, (r.uniform(-0.45, 0.45), r.uniform(-0.45, 0.45)))
                for k in range(5): blades(b, (xc + r.normal(0, 0.8), -0.04, zc + r.normal(0, 0.8)), 9000 + i * 60 + j * 7 + k, r.uniform(0.35, 0.7), 4)
                fern(b, (xc + r.normal(0, 0.5), -0.03, zc + r.normal(0, 0.5)), 200 + i * 9 + j, 0.55, 8)
                if k % 2: b.tube([(xc - 0.5, 0.05, zc), (xc + 0.1, 0.35, zc + 0.2), (xc + 0.5, 0.62, zc + 0.15)], 0.009, RUST, METAL, 5)
    # up there: trees, leaning over to look in
    for i, (x, z, h) in enumerate(((-5.4, -14.4, 5.4), (6.8, 1.4, 5.0), (-14.2, 2.2, 5.6), (17.2, -10.6, 5.2), (-24.4, -4.0, 5.0), (27.5, 5.0, 5.4))): tree(b, (x, T + 0.6, z), 60 + i, h, 2.7, 0.16, ["broad", "slim"][i % 2], 0.42, hue=0.5, many=1.3)
    # the lamps that are still up there (what they'd look like if they were on: scripts/places/last.gd, _tubes)
    for z in (1.7, 5.7, FAR - 1.7, FAR - 5.7):
        for i in range(14):
            x = -HALF + 2.25 + i * 4.5; on = h2(i, z) > 0.35; down = not over(x - 1.0, z) or not over(x + 1.0, z)
            if not on and down: continue
            with at(b, (x, T - 0.13, z), 0.0 if on else r.normal(0, 0.05), (0, 0) if on else (0.0, r.uniform(0.04, 0.15))): b.box((0, 0.01, 0), (3.1, 0.11, 0.42), (0.86, 0.87, 0.86), METAL, r=0.012); b.box((0, -0.050, 0), (3.0, 0.02, 0.34), (0.64, 0.65, 0.65), PLAIN, faces="yxXzZ"); [b.tube([(e, 0.05, 0), (e, 0.16, 0)], 0.010, STEEL, METAL, 5) for e in (-1.2, 1.2)]
            if down: [b.tube([(x + e, T - 0.06, z), (x + e * 1.02, T + 0.30, z)], 0.007, STEEL, METAL, 5) for e in (-1.2, 1.2)]
    # posts by the edge: a cap on each; and the machines
    for s, z in ((1, 0.14), (-1, FAR - 0.14)):
        for i in range(26):
            x = -HALF + (i + 0.5) * HALF * 2 / 26
            if abs(x) < 2.2: continue
            q = h2(i, 4.0 + (0 if s > 0 else 1))
            if q >= 0.62 and i % 2: [sliver(b, (x + r.uniform(-1.0, 1.0), 0.01, z + r.uniform(-0.05, 0.3) * s), r.uniform(0, 6), r.uniform(0.05, 0.13), 0.008, (0.72, 0.82, 0.84), PLAIN, i * 10 + k) for k in range(6)]
    machines(b, r)
    for i in range(26):                        # bushes along the walls, but not on the benches or the stairs
        x = -32.0 + i * 2.55; z = 7.1 if i % 2 else FAR - 7.1; seats = (-19.0, -5.0, 2.0, 12.5) if i % 2 else (-19.0, -12.5, 0.0, 4.5)
        if abs(x + 10.6) < 2.8 or abs(x - 10.6) < 2.8 or abs(x - POWER[0]) < 1.8 or any(abs(q - x) < 1.7 for q in seats): continue
        k = 0.8 + 0.5 * h2(i, 2.0); bush(b, (x, -0.05, z), 21 + i, tuple(k * np.array([(0.62, 0.95, 0.50), (0.78, 0.74, 0.50), (0.50, 1.15, 0.46)][i % 3])), ["broad", "slim", "broad"][i % 3], 0.20, 170, [0.0, 0.18, 0.10][i % 3], [0.5, 0.35, 0.6][i % 3])
    # ivy up the walls and pillars, reeds and lilies in the water, moss on what's flat, ferns along the foot of the walls
    for k, (x, z, s, w, h) in enumerate(((-30.5, 7.58, 1, 5.0, 4.2), (-22.6, 7.58, 1, 4.2, 3.6), (-4.4, 7.58, 1, 5.4, 4.3), (5.8, 7.58, 1, 5.0, 3.4), (19.0, 7.58, 1, 6.0, 4.3), (28.0, 7.58, 1, 4.4, 4.0), (-28.0, -15.58, -1, 5.5, 4.3), (-14.0, -15.58, -1, 4.6, 3.5), (-6.4, -15.58, -1, 3.6, 4.2), (3.6, -15.58, -1, 5.0, 3.8), (16.4, -15.58, -1, 5.4, 4.3), (25.5, -15.58, -1, 6.0, 4.0))): ivy(b, (x + (w / 2 if s > 0 else -w / 2), 0.0, z), (-s, 0, 0), (0, 1, 0), (0, 0, -s), w, h, 300 + k, int(w * h * 7), 0.40, hue=r.uniform(0.35, 0.6))
    for s in (0, 1):
        for i, x in enumerate((-24.2, -13.3, -2.7, 8.0, 18.7)):
            c = np.array([x * (1 if s == 0 else -1), 0, 4.3 if s == 0 else FAR - 4.3])
            for k, n in enumerate(((1, 0, 0), (0, 0, 1), (-1, 0, 0), (0, 0, -1))):
                if (i + k + s) % 5 == 0: continue
                n = np.array(n, float); u = np.array([n[2], 0, -n[0]]); ivy(b, c + n * 0.285 - u * 0.27, u, (0, 1, 0), n, 0.54, r.uniform(2.2, 4.3), 400 + i * 8 + k + s * 50, 26, 0.27, off=0.012, hue=r.uniform(0.4, 0.6))
            [fern(b, c + [math.cos(a) * 0.45, -0.04, math.sin(a) * 0.45], 500 + i * 7 + int(a * 3) + s * 40, 0.5, 7) for a in (0.6, 2.7, 4.4)]
    for i in range(60):
        s = i % 2; x = r.uniform(-HALF + 0.5, HALF - 0.5); z = (7.35 if s == 0 else FAR - 7.35) + r.uniform(-0.15, 0.1); fern(b, (x, -0.04, z), 700 + i, r.uniform(0.4, 0.7), 7) if i % 3 == 0 else blades(b, (x, -0.04, z), 800 + i, r.uniform(0.4, 0.8), 4)
    for i in range(52): x = 18.3 + abs(r.normal(0, 1.5)) if i % 3 else r.uniform(18, 32.6); z = r.uniform(0.7, 7.3) if i % 3 else r.choice([0.65, 7.35]); blades(b, (x, -0.03, z), 1000 + i, r.uniform(0.7, 1.35), 5, 0.4)
    for i in range(46):
        x, z = r.uniform(19.6, 32.4), r.uniform(0.9, 7.1); q = r.uniform(0.09, 0.19); a0 = r.uniform(0, 6.28); a = np.linspace(a0 + 0.22, a0 + 2 * math.pi - 0.22, 15); c = mix((0.40, 0.52, 0.24), r.uniform(0.85, 1.15))
        P = np.array([[x, 0.036, z]] + [[x + math.cos(t) * q * (1 + 0.03 * math.sin(t * 5)), 0.036 + 0.004 * math.sin(t * 3), z + math.sin(t) * q] for t in a]); b.add(Patch(P, np.tile([0, 1.0, 0], (16, 1)), P[:, [0, 2]], (P[:, [0, 2]] - P[0, [0, 2]]) / (2.2 * q) + 0.5, np.array([[0, k + 1, k] for k in range(1, 15)]), 2 * q, 2 * q, c, PLAIN))
        if i % 7 == 0:
            for t in range(9): d = np.array([math.cos(t * 0.698), 0, math.sin(t * 0.698)]); b.box(np.array([x, 0.075, z]) + d * 0.035, (0.022, 0.012, 0.075), (0.99, 0.94, 0.96), PLAIN, t * 0.698 * -1 + math.pi / 2, tilt=(-0.6, 0, 0), r=0.003)
            b.lump((x, 0.075, z), (0.018, 0.018, 0.018), (0.98, 0.84, 0.40), PLAIN, 0.0, 1, (5, 7))
    for z, d in ((0.4, 1), (FAR - 0.4, -1)):     # the edge of the platform, where the ground's a bit lower than the stone: its side, and what's growing over it
        b.box((0, -0.0215, z + d * 0.005), (2 * HALF, 0.047, 0.012), (0.66, 0.64, 0.57), CONCRETE, faces="Z" if d > 0 else "z", r=0.0)
        for i in range(150): x = r.uniform(-32.6, 32.6); blades(b, (x, -0.05, z + d * r.uniform(0.02, 0.10)), 3000 + i + (200 if d < 0 else 0), r.uniform(0.09, 0.24), 3, r.uniform(0.35, 0.65)) if abs(x) > 1.6 else None
    for t in (-1.55, -6.45):                   # and between the rails
        for i in range(90): x = r.uniform(-32, 32); blades(b, (x, -1.08, t + r.choice([r.uniform(-0.55, 0.55), r.uniform(0.9, 1.4), -r.uniform(0.9, 1.4)])), 2000 + i + int(-t * 100), r.uniform(0.3, 0.65), 3) if abs(x) > 1.8 else None
    for i in range(26): x = r.uniform(-32, 32); hang(b, (x, -0.02, r.choice([-0.02, FAR + 0.02])), r.uniform(0.4, 1.0), 1200 + i, 0.55, 3) if abs(x) > 1.9 else None
    tubes_ = [((-HALF + 2.25 + i * 4.5, T - 0.23, z), (2.9, 0.34), 11.0) for z in (1.7, 5.7, FAR - 1.7, FAR - 5.7) for i in range(14) if h2(i, z) > 0.35]
    stand = [(x, y, z) for x in np.linspace(-32, 32, 33) for z in (0.7, 2.6, 4.6, 6.8, FAR - 0.7, FAR - 2.6, FAR - 4.6, FAR - 6.8) for y in (0.9, 1.75)] + [(0, 1.6, z) for z in (-1, -3, -5, -7)] + [(-10.6 + x, 1.6 + k * 0.6, 7.6 + k * 1.03) for k in range(7) for x in (-1.3, 1.3)]
    base.update(tries=0, size=3072, dens=17, glow=5.0, up=1.25, stand=stand, samples=70, near=3.0, lit=lambda p: 0.0 if p.thing.name == "d36" else 0.22 if p.w * p.h > 9 and abs(p.N[0][2]) > 0.9 else 1.0 if p.col[0][0] > 0.9 else 0.5, sky=lambda L: (sun(L, SUN, 4.3, (1.0, 0.94, 0.83), 0.014), sky(L, (0.80, 0.90, 1.0), 2.3)), lamps=[tubes_], apart=[{"d37": move((8.4, 0, -1.55)), "d25": np.eye(4)}], eyes=[((-4.0, 1.7, 3.4), (-HALF, 0, -15.6), (HALF, 4.5, 7.6))], look=((-14, 1.6, 6.0), (6, 1.4, -4.0)))
    return base


def machines(b, r):
    """Cables and rods that go off from what you have to pull (the machines are models: scripts/places/last.gd)."""
    with at(b, POWER, math.pi): cable(b, [(0.72, 0.06, -0.1), (1.4, 0.03, 0.1), (2.4, 0.03, -0.15), (3.6, 0.03, 0.0)], 0.028, (0.20, 0.20, 0.23), 0.0)
    b.solid((POWER[0] - 0.7, 0, 6.75), (POWER[0] + 0.7, 2.0, 7.5)); q = np.array(POINTS); [b.tube([q + [e, 0.12, -0.4], q + [e, 0.10, -1.3], q + [e, -0.9, -1.75], q + [e, -0.98, -2.4]], 0.022, RUST, METAL, 7, 0.10) for e in (-0.10, 0.10)]
    with at(b, SIGNAL): b.tube([(0.36, 0.7, 0), (0.52, 0.7, 0), (0.52, -0.02, 0)], 0.022, STEEL, METAL, 7, 0.06)
