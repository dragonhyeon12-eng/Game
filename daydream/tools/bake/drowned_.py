"""13, The Drowned Baths. Everything that isn't lit by something is black; so nearly all of its light is lamps that can go out."""
from how import *

TEAL, GREY, WHITE, PALE = (0.30, 0.45, 0.44), (0.60, 0.645, 0.65), (0.84, 0.88, 0.87), (0.62, 0.68, 0.67); STEEL, IRON = (0.62, 0.64, 0.63), (0.20, 0.19, 0.18); LOW, FLOOR = -7.9, -5.3
PIERS = [(30, 14), (37.5, 14), (37.5, 21.5), (30, 21.5), (30, 6.5), (45, 6.5), (45, 14), (52.5, 6.5), (52.5, 14), (54.0, 23.5)]; TOWER = np.array([101.0, 0, 17.0])
SHELF = [9.0, 13.0, 17.0, 21.0, 25.0]; SPOTS = [(-7.6 + j * 5.4, 7.8 + i * 4.1) for i in range(5) for j in range(4)]
ROOMS = [(64.5 + 4 * i + 2, 4.0 + 4 * j + 2) for i in range(5) for j in range(6) if (i * 7 + j * 3) % 4 == 0]


def rungs(b, x, z, t, y0, y1):
    """Rungs let into a wall, up out of the water: one's gone, one's come loose at one end."""
    with at(b, (x, 0, z), t):
        n = int((y1 - y0) / 0.32)
        for k in range(n):
            if k in (3, n - 2): continue
            y = y0 + k * 0.32; s = 0.16 if k == 6 else 0.0; b.tube([(-0.19, y, 0), (-0.19, y - s * 0.3, 0.13), (0.19, y - s, 0.13), (0.19, y - s, 0.0)] if s == 0 else [(-0.19, y, 0), (-0.19, y - 0.02, 0.13), (0.15, y - 0.22, 0.16)], 0.014, STEEL, METAL, 7, 0.03)


@place("drowned")
def drowned(b, tape):
    rng = np.random.default_rng(13); b.tiny = 0.14
    def skip(name, q):
        return q[0] == "box" and q[5] == CONCRETE and min(q[3]) > 0.55 and max(q[3]) > 3.0          # (the fallen beams: made again, with their iron showing)
    b.read(tape, skip); main = b.now = max((t for t in b.things if not t.own), key=lambda t: len(t.patches))
    # ---- the green one
    for x, z in SPOTS: b.put("downlight", (x, 2.5, z))
    for z in SHELF: b.box((-12.3, 2.485, z), (1.76, 0.03, 0.50), (0.60, 0.62, 0.61), METAL, r=0.006)
    for z in (22.85, 18.15, 13.45, 8.75):          # black windows: a frame, two bars, a sill
        for a, c in (((14.05, 0.56, z - 1.75), (14.16, 0.64, z + 1.75)), ((14.05, 2.06, z - 1.75), (14.16, 2.15, z + 1.75))): b.span(a, c, (0.24, 0.26, 0.26), METAL)
        for e in (-1.72, -0.57, 0.57, 1.72): b.span((14.06, 0.6, z + e - 0.03), (14.14, 2.1, z + e + 0.03), (0.24, 0.26, 0.26), METAL)
        b.box((14.11, 1.35, z), (0.008, 1.45, 3.4), (0.70, 0.86, 0.84), GLASS, faces="x"); b.box((14.02, 0.52, z), (0.22, 0.05, 3.6), PALE, MARBLE, r=0.012)
    for z, y in ((8.6, -1.15), (15.2, -1.15), (22.6, -1.15)): b.put("ladder", (-9.72, 0.18, z), 0.0)
    for z in np.arange(7.5, 25.6, 1.0): 
        if not 16.9 < z < 19.5: b.box((-10.62, 0.875, z), (0.26, 0.05, 0.985), (0.70, 0.76, 0.75), TILE, r=0.018)
    b.tube([(-8.92, -1.10, 17.12), (-8.92, 0.24, 17.12), (-10.72, 1.32, 17.12), (-11.4, 1.32, 17.12), (-11.4, 0.37, 17.12)], 0.022, STEEL, METAL, 9, 0.12); b.tube([(-8.92, -1.10, 19.28), (-8.92, 0.24, 19.28), (-10.72, 1.32, 19.28), (-11.4, 1.32, 19.28), (-11.4, 0.37, 19.28)], 0.022, STEEL, METAL, 9, 0.12)
    for x, z, t in ((-14.0, 9.6, math.pi / 2), (-14.0, 15.2, math.pi / 2), (-3.4, 6.0, 0.0), (11.6, 6.0, 0.0), (-9.0, 26.0, math.pi), (9.4, 26.0, math.pi)): b.put("wall_drain", (x, -0.62 if x > -13 else 0.72, z), t)
    b.put("lifebelt", (-14.0, 1.55, 19.4), math.pi / 2); b.put("pool_sign", (-14.0, 1.62, 12.4), math.pi / 2); b.put("towel_hung", (-13.93, 1.62, 22.0), math.pi / 2, tint=(0.52, 0.50, 0.44)); b.put("hook", (-14.0, 1.625, 22.0), math.pi / 2); b.put("flipflops", (-13.0, 0.35, 23.0), 2.2)
    for x in (4.2, 8.8): b.tube([(x, 0.55, 0.6), (x, 0.55, 5.4)], 0.020, STEEL, METAL, 8); [b.tube([(x + (-0.2 if x < 6 else 0.2), 0.55, z), (x, 0.55, z)], 0.012, STEEL, METAL, 6) for z in (0.9, 3.0, 5.1)]
    for x, z, t in ((-4.0, 36.4, math.pi / 2), (4.0, 36.9, -math.pi / 2)): b.put("tall_grille" if False else "wall_drain", (x, 0.92, z), t)
    pipes(b, (-4.0, 3.0, 26.6), (-4.0, 3.0, 40.0), (0.045, 0.03, 0.02), ((0.34, 0.40, 0.39), (0.40, 0.30, 0.22), (0.34, 0.40, 0.39)), 0.05, 2.2, reach=0.12); pipes(b, (14.0, 2.5, 6.2), (14.0, 2.5, 25.8), (0.05, 0.028), ((0.28, 0.34, 0.33), (0.40, 0.30, 0.22)), 0.05, 2.4, reach=0.12)
    # ---- the hall's wall
    for x in (-34.0, -18.0, 14.0, 52.0, 72.0, 110.0): b.put("wall_drain", (x, 2.4 + 0.8 * math.sin(x), 0.0), math.pi, big=(2.2, 2.2, 1.4))
    rungs(b, 20.5, 0.0, math.pi, -7.4, 2.4); rungs(b, 93.2, 0.0, math.pi, -7.4, 1.2); rungs(b, -9.0, 0.0, math.pi, -7.4, 6.4)
    # ---- the tall one: beams, iron, ladders to nowhere, pipes
    for p, q, w in (((31.6, 1.90, 14.98), (35.9, 1.90, 14.98), 1.0), ((31.05, 1.90, 15.6), (31.05, 1.90, 19.9), 0.9), ((38.55, 5.90, 15.6), (38.55, 5.90, 19.9), 0.9), ((39.1, 5.90, 21.5), (44.9, 5.86, 21.5), 1.1), ((47.2, 12.2, 9.0), (50.8, -6.6, 21.0), 0.8), ((33.0, 11.6, 4.0), (43.0, 7.0, 11.0), 0.7), ((56.0, 12.0, 17.0), (61.5, -3.0, 26.0), 0.8), ((24.2, 5.4, 26.2), (36.0, 9.4, 27.4), 0.7), ((57.0, -8.2, 6.0), (63.8, 1.0, 9.0), 0.8)):
        p, q = np.array(p), np.array(q); d = q - p; l = np.linalg.norm(d); walk = abs(d[1]) < 0.2; mid = (p + q) / 2 - [0, 0.20 if walk else 0, 0]; h = 0.60 if walk else 0.7; t = math.atan2(d[0], d[2]); e = -math.atan2(d[1], math.hypot(d[0], d[2])); n = max(2, int(l / 1.4)); C = np.array((0.46, 0.48, 0.48))
        with at(b, mid, t):
            b.here = b.here @ move((0, 0, 0), rot(e, 0))
            for k in range(n):          # (in lengths, each with its own chipped edge)
                z = -l / 2 + (k + 0.5) * l / n; b.box((rng.normal(0, 0.004), rng.normal(0, 0.004), z), (w, h, l / n + 0.002), tuple(C * rng.uniform(0.92, 1.06)), CONCRETE, r=0.022)
            for s in (-1, 1):
                for x in (-0.36, -0.12, 0.14, 0.37):
                    for y in (-0.36, 0.36): r = rng.uniform(0.15, 0.75); b.tube([(x * w, y * h, s * l / 2 - s * 0.05), (x * w + rng.normal(0, 0.02), y * h, s * (l / 2 + r * 0.5)), (x * w + rng.normal(0, 0.10), y * h - rng.uniform(0, 0.22), s * (l / 2 + r))], 0.011, (0.36, 0.24, 0.18), METAL, 6, 0.05)
    for x, z in PIERS:
        for s, (dx, dz, t) in enumerate(((0, 2.0, 0.0), (0, -2.0, math.pi), (2.0, 0, math.pi / 2), (-2.0, 0, -math.pi / 2))):
            if rng.random() > 0.62: rungs(b, x + dx * 1.0 + (0.9 if dz else 0) * (1 if s % 2 else -1), z + dz + (0.9 if dx else 0) * (1 if s % 2 else -1), t, -7.2, rng.uniform(-3.0, 8.0))
    rungs(b, 28.0, 12.55, -math.pi / 2, -7.2, -2.1)
    pipes(b, (24.0, 9.2, 1.2), (24.0, 9.2, 29.4), (0.14, 0.09), ((0.34, 0.37, 0.37), (0.40, 0.30, 0.23)), 0.10, 3.0, reach=0.25); pipes(b, (64.0, 6.6, 1.2), (64.0, 6.6, 29.4), (0.16, 0.07), ((0.34, 0.37, 0.37), (0.40, 0.30, 0.23)), 0.10, 3.0, reach=0.25)
    for a, c in (((39.8, 11.4, 8.4), (45.5, 10.9, 15.8)), ((33.0, 11.4, 18.0), (28.4, 9.0, 24.0)), ((55.0, 11.4, 10.2), (50.0, 8.6, 17.0)), ((41.0, 11.3, 22.0), (47.6, 9.6, 25.0))): cable(b, [a, c], 0.022, DARK, 1.1)
    # ---- the rooms, and the round one
    for x, z in ROOMS: b.put("downlight", (x, -2.4, z))
    for i in range(5):
        for j in range(6):
            x, z = 64.5 + 4 * i + 2, 6.0 + 4 * j
            if (i * 5 + j * 2) % 7 == 0: b.put("wall_drain", (x + 1.1, FLOOR + 0.42, z - 1.85), 0.0)
            if (i + j * 3) % 8 == 2: b.put("inlet", (x - 1.85, FLOOR + 1.0, z + 1.2), math.pi / 2)
            if (i * 3 + j) % 9 == 4: b.put("bulkhead", (x + 1.3, -3.0, z + 1.85), math.pi)
    for x, z, t in ((85.0 - 0.15, 18.0, math.pi / 2), (118.0, 22.0, -math.pi / 2), (108.0, 34.0, math.pi), (113.0, 0.5, 0.0), (88.0, 0.5, 0.0)): b.put("wall_drain", (x, FLOOR + 2.4, z), t, big=(1.8, 1.8, 1.3))
    pipes(b, (84.85, 11.4, 1.2), (84.85, 11.4, 33.4), (0.16, 0.10), ((0.40, 0.44, 0.43), (0.42, 0.32, 0.24)), 0.10, 3.2, reach=0.25)
    b.put("ladder", (92.0 + 0.0, -3.9, 30.6), math.pi / 2) if False else None; b.put("lifebelt", (118.0, -2.9, 17.0), -math.pi / 2); b.put("pool_clock", (84.85, 2.6, 28.0), math.pi / 2); [b.put("pool_hand", (84.85 + 0.062 + 0.004 * k, 2.6, 28.0), math.pi / 2, (0, -a), (w, l, 1)) for k, (a, l, w) in enumerate((((37 / 60) * math.pi / 6, 0.62, 1.2), (37 * math.pi / 30, 0.98, 0.9)))]
    h = [(TOWER[0] - 6.96 + 0.1 + 2.4 * k / 6, FLOOR + 0.2 * (k + 1)) for k in range(6)]; [b.box((x + 0.03, y + 0.003, 17.0), (0.05, 0.008, 1.50), (0.20, 0.36, 0.38), TILE, faces="YxX", r=0.0) for x, y in h]
    for k in range(37):                    # a rail up the inside of it
        if k == 0: pts = []
        a = math.pi - 0.30 - k * 0.332; pts.append(TOWER + [math.cos(a) * 3.60, -4.1 + 0.2 * k + 0.95, math.sin(a) * 3.60])
    b.tube(pts, 0.020, STEEL, METAL, 8)
    for k in range(1, 36, 4): a = math.pi - 0.30 - k * 0.332; c = np.array([math.cos(a), 0, math.sin(a)]); y = -4.1 + 0.2 * k + 0.95; b.tube([TOWER + c * 3.70 + [0, y - 0.06, 0], TOWER + c * 3.62 + [0, y - 0.05, 0], TOWER + c * 3.60 + [0, y, 0]], 0.010, STEEL, METAL, 6)
    # what keeps the sky out of the rooms (nobody sees this)
    k = b.k; b.k = 0.0
    for p, q in (((-14.8, 2.82, 5.4), (14.8, 2.95, 26.6)), ((-4.8, 3.32, 26.2), (4.8, 3.45, 40.8)), ((3.4, 1.92, 0.45), (9.6, 2.05, 5.7)), ((-14.8, -1.9, 0.5), (14.8, -1.5, 40.8)), ((64.2, -2.08, 3.7), (84.9, -1.95, 28.3)), ((64.2, -5.9, 3.7), (84.9, -5.62, 28.3)), ((84.5, 14.32, -0.1), (118.8, 14.45, 34.6)), ((84.5, -8.5, -0.1), (118.8, -8.2, 34.6)), ((23.4, -8.6, 0.0), (64.6, -8.25, 30.6)), ((14.55, -1.6, 5.4), (14.7, 2.95, 26.6)), ((-14.6, -1.6, 5.4), (-14.45, 2.95, 26.6))): b.span(p, q, (0.05, 0.05, 0.05), PLAIN)
    b.k = k; b.boxed()
    P = np.array(PIERS, float); clear = lambda x, z: np.abs(P - [x, z]).max(1).min() > 2.3
    stand = [(x, y, z) for x in np.arange(-13, 14, 2.6) for z in np.arange(7, 26, 2.4) for y in (0.45, 1.5)] + [(x, y, z) for x in (-2.6, 0, 2.6) for z in (28, 31, 34, 37) for y in (1.4, 2.0)] + [(x, y, z) for x in (5.2, 7.8) for z in (0.8, 3, 5) for y in (0.4, -0.6)]
    stand += [(x, y, z) for x in np.arange(-40, 126, 6.0) for z in (-3.0, -12.0) for y in (0.2, -2.0, -6.2)] + [(x, y, z) for x in np.arange(25.2, 63.5, 2.9) for z in np.arange(1.8, 29, 2.9) if clear(x, z) for y in (-6.5, -2.0, 2.0, 6.0, 9.6)] + [(x, y, z) for x, z in ((30, 14), (37.5, 14)) for dx in (-0.9, 0.9) for dz in (-0.9, 0.9) for x, z in ((x + dx, z + dz),) for y in (-0.6, 1.4, 3.4, 5.4, 7.4)]
    stand += [(x, 7.5, 21.5) for x in (37, 40, 43)] + [(64.5 + 4 * i + dx, y, 4 + 4 * j + dz) for i in range(5) for j in range(6) for dx, dz in ((1.2, 1.2), (2.8, 2.8)) for y in (-3.7,)] + [(x, y, z) for x in np.arange(86, 117, 3.0) for z in np.arange(2, 33, 3.0) if math.hypot(x - 101, z - 17) > 7.6 for y in (-3.7, 1.0, 7.0)] + [(97.5, y, z) for y, z in ((-6.4, 1.0), (-6.4, 3.0), (-4.6, 6.0))]
    stand += [tuple(TOWER + [math.cos(a) * 2.7, -4.1 + 7.2 * k / 40 + 1.5, math.sin(a) * 2.7]) for k in range(41) for a in (math.pi - 0.3 - k / 40 * 36 * 0.332,)] + [tuple(TOWER + [math.cos(a) * 2.4, 4.7, math.sin(a) * 2.4]) for a in np.arange(0, 6.2, 0.8)] + [(x, -3.4, 17.0) for x in (95, 96.5, 98)]
    down = lambda l, y, w, p: [((x, y, z), w, p) for x, z in l]
    return dict(size=2048, dens=15, glow=0.0, up=1.0, stand=stand, samples=48, tries=30, near=3.2, lit=lambda p: 0.0, sky=lambda L: sky(L, (0.62, 0.80, 0.95), 0.10, 1.0),
        lamps=[down([s for s in SPOTS if s[1] > 15.9], 2.38, 0.09, 5.0), down([s for s in SPOTS if s[1] <= 15.9], 2.38, 0.09, 5.0), [((-12.3, 2.42, z), (1.5, 0.3), 9.0) for z in SHELF], [((42.0, 12.35, 6.5), (15.0, 4.4), 90.0), ((43.5, 12.35, 16.5), (26.0, 10.4), 370.0), ((50.5, 12.35, 24.0), (12.4, 3.6), 60.0)],
               down(ROOMS, -2.52, 0.08, 7.0) + [((x, 13.8, z), (1.2, 1.2), 95.0) for x, z in ((90, 17), (101, 28), (112, 6))] + [((101.0, 6.28, 17.0), (0.8, 0.8), 14.0)], [((40.0, 8.2, -34.0), (190.0, 64.0), 3400.0)]],
        shown=[0, 1, 2], eyes=[((-2.0, 1.3, 15.0), (-14.0, -1.15, 6.0), (14.0, 2.5, 26.0))], look=((-6.0, 0.9, 23.0), (0.0, 0.6, 8.0)))
