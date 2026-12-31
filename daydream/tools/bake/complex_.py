"""9, The Pool Complex: the white baths, gone on building themselves."""
from how import *

X0, X1, END, DEEP = [0.0, 32.0, 64.0], [20.0, 52.0, 92.0], [24.0, 56.0, 92.0], [-3.2, -3.2, -4.4]; TOP, Z, LANE = 8.4, 7.0, 16.0; W, TEAL, BLUE = (0.95, 0.96, 0.95), (0.52, 0.76, 0.76), (0.24, 0.42, 0.56); SUN = (-0.26, 0.60, 0.76); CHROME = (0.74, 0.76, 0.77)
R, SILL, SPRING = 0.65, 3.6, 6.8


def windows(i): return [X0[i] + 3.5 + k * 4.0 for k in range(int((END[i] - X0[i] - 3.0) / 4.0))]


def frame(b, a, c, lo, hi, z, face):
    """Round a doorway in a wall at z: rounded tiles, up its sides and over it."""
    n = max(1, round(hi - lo)); m = max(1, round(c - a + 0.28)); h = (hi - lo) / n; w = (c - a + 0.28) / m
    for x in (a - 0.07, c + 0.07): [b.put("architrave", (x, lo + k * h, z), face, big=(1, h, 1), tint=(0.62, 0.86, 0.86)) for k in range(n)]
    [b.put("architrave", (a - 0.14 + (k if face == 0.0 else k + 1) * w, hi + 0.07, z), face, (0, -math.pi / 2), (1, w, 1), tint=(0.62, 0.86, 0.86)) for k in range(m)]


def foot(b, p, q, t):
    """Where a wall meets the floor: a metre at a time, from p to q; t: which way it faces."""
    p, q = np.asarray(p, float), np.asarray(q, float); l = np.linalg.norm(q - p); n = max(1, round(l)); [b.put("cove", p + (q - p) * (k + 0.5) / n, t, big=(l / n, 1, 1)) for k in range(n)]


def hall(b, i, rng):
    x0, x1, end, y = X0[i], X1[i], END[i], DEEP[i]; long = end - x0; at_x = windows(i)
    north = ([(8.0, 12.0, 1.0, 1.9)] if i == 0 else []) + ([(21.2, 22.8, 0.0, 2.2)] if i < 2 else [(14.2, 17.8, y, y + 2.1)]); south = ([(16.4, 18.0, y, y + 2.1)] if i < 2 else [(21.0, 25.0, -0.9, 3.0)]) + ([(1.0, 2.6, 0.0, 2.25)] if i else [])
    panes = [(x - x0 - R, x - x0 + R, SILL, SPRING + R) for x in at_x]
    wall(b, (x0, 0, -Z - 0.2), (end, 0, -Z - 0.2), y, TOP, 0.4, W, TILE, north + panes); wall(b, (x0, 0, Z + 0.2), (end, 0, Z + 0.2), y, TOP, 0.4, W, TILE, south + panes)
    for s in (-1, 1):
        for n, x in enumerate(at_x):
            z = s * Z; out = s * (Z + 0.4); round_top(b, x, SPRING, R, min(z, out), max(z, out), W, TILE); f = s * (Z + 0.30)
            hoop(b, x, SPRING, R + 0.015, 0.05, z, z - s * 0.045, W, PLAIN); hoop(b, x, SPRING, R + 0.065, 0.08, z, z - s * 0.028, W, PLAIN)
            for e in (-1, 1): b.box((x + e * (R + 0.04), (SILL + SPRING) / 2, z - s * 0.0225), (0.05, SPRING - SILL, 0.045), W, PLAIN, faces="xX" + ("z" if s > 0 else "Z"), r=0.012); b.box((x + e * (R + 0.105), (SILL + SPRING) / 2, z - s * 0.014), (0.08, SPRING - SILL, 0.028), W, PLAIN, faces="xX" + ("z" if s > 0 else "Z"), r=0.010)
            b.box((x, SPRING + R + 0.10, z - s * 0.04), (0.16, 0.24, 0.09), W, PLAIN, r=0.02); face = math.pi if s > 0 else 0.0; b.put("window_sill", (x, SILL, z), face); b.put("tall_window", (x, SILL, f), face)
            b.box((x, (SILL + SPRING) / 2, f), (1.3, SPRING - SILL, 0.006), (0.86, 0.94, 0.94), GLASS, faces="z" if s > 0 else "Z"); a = np.linspace(0, math.pi, 13); P = np.concatenate([[[x, SPRING, f]], np.stack([x + np.cos(a) * R, SPRING + np.sin(a) * R, 0 * a + f], -1)]); b.add(Patch(P, [[0, 0, -s]] * 14, P[:, :2], np.zeros((14, 2)), [[0, k + 1, k + 2] if s < 0 else [0, k + 2, k + 1] for k in range(12)], 1, 1, (0.86, 0.94, 0.94), GLASS))
            # radiators under some, a trickle of rust under others
            if (n + (s > 0)) % 2 == 0 and not (i == 0 and s < 0 and 7 < x < 13) and not (i == 2 and s > 0 and 84.5 < x < 89.5): radiator(b, (x, 2.55, z - s * 0.10), math.pi if s > 0 else 0.0)
        for k in range(len(at_x) + 1):          # flat columns between them, up to a moulding
            x = x0 + 1.5 + k * 4.0 + (0.0 if k else 0.1)
            if x > end - 0.3 or any(x0 + h[0] - 0.3 < x < x0 + h[1] + 0.3 and h[2] >= -1 and h[3] > 0.4 for h in (north if s < 0 else south)): continue
            z = s * (Z - 0.07); low = 0.0 if (x < x0 + 4.0 or x > x1) else 0.9; b.box((x, (low + 0.30 + TOP - 0.42) / 2, z), (0.46, TOP - 0.42 - low - 0.30, 0.14), W, TILE); b.box((x, low + 0.17, z - s * 0.02), (0.56, 0.34, 0.20), W, MARBLE, r=0.03); b.box((x, TOP - 0.36, z - s * 0.02), (0.58, 0.14, 0.20), W, PLAIN, r=0.02)
            if low == 0.0: [b.put("bead", (x + e * 0.23, 0.34 + k_, s * (Z - 0.14)), math.pi if s > 0 else 0.0, flip="x" if e * s > 0 else "") for e in (-1, 1) for k_ in range(3)]
            if low > 0.5: b.box((x, low - 0.05, z - s * 0.005), (0.36, 0.10, 0.14), W, MARBLE, r=0.03)
        z = s * Z; b.box(((x0 + end) / 2, TOP - 0.16, z - s * 0.11), (long, 0.14, 0.22), W, PLAIN, r=0.03); b.box(((x0 + end) / 2, TOP - 0.05, z - s * 0.17), (long, 0.10, 0.34), W, PLAIN, r=0.03); b.box(((x0 + end) / 2, TOP - 0.27, z - s * 0.05), (long, 0.06, 0.10), W, PLAIN, r=0.02)
        for (yy, hh, c) in ((3.30, 0.09, TEAL), (1.45, 0.20, TEAL), (1.62, 0.05, BLUE), (1.28, 0.05, BLUE)):          # bands of coloured tile
            xs = sorted([(x0 + h[0] - 0.02, x0 + h[1] + 0.02) for h in (north if s < 0 else south) if h[2] < yy < h[3] + 0.05]); u = x0
            for h in xs + [(end, end)]:
                if h[0] - u > 0.05: b.box(((u + h[0]) / 2, yy, z - s * 0.004), (h[0] - u, hh, 0.008), c, TILE, faces="Z" if s < 0 else "z", r=0.0)
                u = h[1]
        for h in (north if s < 0 else south):          # doorways have frames
            a, c, lo, hi = x0 + h[0], x0 + h[1], h[2], h[3]
            if i == 0 and s < 0 and h[0] == 8.0: b.box(((a + c) / 2, lo - 0.03, z), (c - a + 0.16, 0.06, 0.52), W, MARBLE, r=0.015); continue
            frame(b, a, c, lo, hi, z, math.pi if s > 0 else 0.0)
    b.here = move((0, TOP, 0), rot(0, math.pi / 2)); [(b.arch((0, 0, 0), 6.80, 7.01, a, c, W, PLAIN), b.arch((0, 0, 0), 7.0, 7.45, a, c, W, PLAIN, k=0.0)) for a, c in ((x0 - 0.02, x0 + 0.16), (end - 0.16, end + 0.02))]; [b.arch((0, 0, 0), 6.7, 7.45, a, c, W, PLAIN, k=0.0) for a, c in ((x0 - 0.32, x0 - 0.02), (end + 0.02, end + 0.32))]; b.here = np.eye(4)          # (a rib where the roof meets each end)
    for x, t, q in ((end, -math.pi / 2, -1), (x0, math.pi / 2, 1)):          # the two ends: the bands go on round, and there's an arch drawn on the plaster, with a grille in it
        gaps = [(-1.7, 1.7)] if q > 0 and i == 0 else [(-1.75, 1.75)] if False else []
        with at(b, (x, 0, 0), t):
            for yy, hh, c in ((3.30, 0.09, TEAL), (1.45, 0.20, TEAL), (1.62, 0.05, BLUE), (1.28, 0.05, BLUE)):
                for a, c1 in ([(-7.0, 7.0)] if not gaps or yy > 2.5 else [(-7.0, gaps[0][0]), (gaps[0][1], 7.0)]): b.box(((a + c1) / 2, yy, 0.004), (c1 - a, hh, 0.008), c, TILE, faces="Z", r=0.0)
            b.box((0, TOP - 0.10, 0.07), (13.7, 0.16, 0.14), W, PLAIN, r=0.03); b.box((0, TOP - 0.24, 0.03), (13.7, 0.07, 0.06), W, PLAIN, r=0.02)
            for r, w, d in ((5.55, 0.20, 0.07), (5.25, 0.09, 0.04), (2.05, 0.16, 0.06)): hoop(b, 0, TOP + 0.02, r, w, 0.0, d, W, PLAIN, n=40)
            for k in range(1, 8): a = k * math.pi / 8; b.box((math.cos(a) * 3.72, TOP + 0.02 + math.sin(a) * 3.72, 0.02), (3.02, 0.10, 0.04), W, PLAIN, tilt=(0, 0, a), r=0.012)
            for k in range(-12, 13):
                h = math.sqrt(max(0.0, 1.98 ** 2 - (k * 0.155) ** 2)); b.box((k * 0.155, TOP + 0.02 + h / 2, 0.028), (0.035, h, 0.035), (0.86, 0.89, 0.88), METAL, r=0.0) if h > 0.1 else None
            a = np.linspace(0, math.pi, 25); P = np.concatenate([[[0, TOP + 0.02, 0.006]], np.stack([np.cos(a) * 2.04, TOP + 0.02 + np.sin(a) * 2.04, 0 * a + 0.006], -1)]); b.add(Patch(P, [[0, 0, 1]] * 26, P[:, :2], P[:, :2] * [1, 1] - [0, TOP], [[0, k + 1, k + 2] for k in range(24)], 4, 2, (0.30, 0.36, 0.37), PLAIN))
    # the edge of the pool: a rounded kerb, a slot the water goes down, the depth in tiles
    pe = [(x0 + 4.0, -1)] + ([(x1, 1)] if i < 2 else [])
    for x, q in pe:
        za = -Z + 3.0 if q < 0 else -Z; n = int(round(Z - za)); [b.put("kerb", (x, 0, za + (k + 0.5) * (Z - za) / n), 0.0 if q > 0 else math.pi, big=(1, 1, (Z - za) / n)) for k in range(n)]
        for z in (-2.6, 1.0, 4.6):
            if z < za: continue
            b.box((x - q * -0.004 * -1, -0.34, z), (0.012, 0.30, 0.62), BLUE, TILE, faces="xX", r=0.0)
            with at(b, (x - q * 0.012, -0.34, z), -math.pi / 2 if q > 0 else math.pi / 2): digits(b, "%.1f" % -y, 0.17)
    b.box(((x0 + 4 + x1) / 2, -0.10, -Z + 0.004), (x1 - x0 - 4, 0.16, 0.008), BLUE, TILE, faces="Z", r=0.0); b.box(((x0 + 4 + x1) / 2, -0.10, Z - 0.004), (x1 - x0 - 4, 0.16, 0.008), BLUE, TILE, faces="z", r=0.0)
    for x, q in pe: b.box((x + -q * -0.004 * 0 + (0.004 if q < 0 else -0.004), -0.10, 0), (0.008, 0.16, 14.0), BLUE, TILE, faces="X" if q < 0 else "x", r=0.0)
    lanes = (-2.0, 1.2, 4.4)
    for z in lanes: b.box(((x0 + 5.2 + x1 - 1.2) / 2 + (0 if z > -3 else 2.6), y + 0.003, z), (x1 - x0 - 6.4, 0.006, 0.26), BLUE, TILE, faces="Y", r=0.0); [b.box((x, y + 0.003, z), (0.26, 0.006, 0.90), BLUE, TILE, faces="Y", r=0.0) for x in (x0 + 5.2, x1 - 1.2)]; b.box((x1 - 0.004, (y - 0.5) / 2, z), (0.008, abs(y) - 0.9, 0.26), BLUE, TILE, faces="x", r=0.0)
    for x, z in ((x0 + 9.5, 0.0), (x0 + 15.0, 3.0)): b.put("floor_grate", (x, y, z))
    for x in np.arange(x0 + 7.0, x1 - 1, 4.0):          # lamps under the water, and the holes it comes in by
        for s in (-1, 1):
            with at(b, (x, y + 1.35 + (0.5 if i == 2 else 0), s * Z), 0.0 if s < 0 else math.pi):
                if not (i < 2 and s > 0 and 15.5 < x - x0 < 19) and not (i == 2 and s < 0 and 13.4 < x - x0 < 18.6): b.put("pool_light")
                b.put("inlet", (1.7, -0.5, 0))
    for x, q, z in [(x0 + 4.0, -1, 5.9)] + ([(x1, 1, -5.6), (x1, 1, 5.9)] if i < 2 else [(x0 + 4.0, -1, 0.4)]): ladder(b, x, q, z, y)
    # lamps hung from the roof: globes, on long rods that aren't quite straight
    for k in range(int(long / 5) + 0):
        x = x0 + 3.0 + k * 4.9; 
        t = rng.normal(0, 0.012); b.tube([(x, TOP + Z, 0), (x + t * 6, 8.17, t * 3)], 0.014, (0.60, 0.62, 0.62), METAL, 7); b.put("globe", (x + t * 6, 7.82, t * 3)); b.put("rose", (x, TOP + Z - 0.10, 0))
    # what's on the deck
    b.put("lifebelt", (x0, 1.75, -3.4), math.pi / 2)
    with at(b, (x0, 3.05, 3.6 if i else 4.4), math.pi / 2): b.put("pool_clock"); [b.put("pool_hand", (0, 0, 0.062 + 0.004 * k), 0.0, (0, -a), (w, l, 1)) for k, (a, l, w) in enumerate((((8 + i * 1.3) * math.pi / 6, 0.62, 1.2), ((20 + i * 7) * math.pi / 30, 0.98, 0.9)))]
    b.put("pool_sign", (x0, 1.95, -5.0 if i else 2.6), math.pi / 2)
    for a0, a1, yy, zz in ([(21.2, 22.8, 0.0, -1), (16.4, 18.0, y, 1)] if i < 2 else [(14.2, 17.8, y, -1)]) + ([(1.0, 2.6, 0.0, 1)] if i else []): b.box((x0 + (a0 + a1) / 2, yy + 0.004, zz * (Z + 0.2)), (a1 - a0 - 0.004, 0.014, 0.44), (0.80, 0.82, 0.80), SLAB, faces="YzZ", r=0.0)          # (sills)
    if i == 1: b.put("lifeguard", (x0 + 3.1, 0, 1.6), 1.7); b.solid((x0 + 2.65, 0, 1.15), (x0 + 3.55, 2.0, 2.05))
    if i == 2: b.put("roller", (x0 + 1.4, 0, 3.0), 0.02); b.solid((x0 + 1.05, 0, 1.2), (x0 + 1.75, 0.9, 4.8)); b.put("floats", (x0 + 0.62, 0, -5.4), 0.2); b.put("noodles", (x0, 0, -5.0))
    if i == 0: b.put("floats", (0.62, 0, -3.9)); b.put("noodles", (0, 0, -3.5)); b.put("crook", (0.10, 1.35, 1.9))
    for k in range(3 if i < 2 else 0):          # starting blocks, on the far side
        z = lanes[k]; x = x1 + 0.62; b.put("block", (x, 0, z)); b.solid((x - 0.26, 0, z - 0.27), (x + 0.26, 0.6, z + 0.27))
        with at(b, (x - 0.268, 0.26, z), -math.pi / 2): digits(b, str(k + 1), 0.17, (0.20, 0.34, 0.42))
    b.put("duck", (x0 + 8.2 + i * 2.1, y, 3.2 - i * 2.2), 0.8 + i * 1.9, big=1.15)
    for x, z in ((x0 + 12.3, -3.2), (x0 + 14.4, 5.2)): b.put("dive_ring", (x, y, z), x, tint=(1.0, 1.25, 1.1) if i == 1 else (1, 1, 1))
    for s in (-1, 1):                      # rounded tiles, where the walls come down to the deck
        gaps = [(x0 + h[0] - 0.14, x0 + h[1] + 0.14) for h in (north if s < 0 else south) if h[2] < 0.1 < h[3]]
        for u, v in [(x0, x0 + 4.0)] + ([(x1, end)] if i < 2 else []):
            for g in sorted(gaps) + [(1e9, 1e9)]:
                if min(g[0], v) - u > 0.2: foot(b, (u, 0, s * Z), (min(g[0], v), 0, s * Z), math.pi if s > 0 else 0.0)
                u = max(u, g[1]) if g[1] < 1e8 else u
    [foot(b, (x0, 0, u), (x0, 0, v), math.pi / 2) for u, v in ([(-Z, -1.3), (1.3, Z)] if i == 0 else [(-Z, Z)])]
    if i < 2: foot(b, (end, 0, -Z), (end, 0, Z), -math.pi / 2)
    # plants have found the damp: more in each hall
    for k in range([1, 4, 8][i]):
        x = end - 0.4 - 3.2 * rng.random() if i < 2 else x0 + rng.uniform(0.3, 3.0); z = rng.choice([-1, 1]) * (Z - 0.25 - 0.25 * rng.random())
        if abs(z) > 6 and (i < 2 and z < 0 and 20.7 < x - x0 < 23.3 or i and z > 0 and 0.7 < x - x0 < 3.0): continue
        fern(b, (x, 0.0, z), 30 + k + i * 20, rng.uniform(0.35, 0.62), 7, rng.uniform(0.3, 0.7))
    if i:
        for n, x in enumerate(at_x):
            if (n + i) % (3 - i) == 0: hang(b, (x + rng.uniform(-0.3, 0.3), SILL + 0.02, -Z + 0.16), rng.uniform(0.6, 1.5) * (0.6 + 0.4 * i), 60 + n + i * 9, 0.7, 4); ivy(b, (x - 0.6, SILL - 0.02, -Z + 0.28), (1, 0, 0), (0, 0, -1), (0, 1, 0), 1.2, 0.34, 80 + n + i * 9, 9, 0.28)


SEG = {"0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd", "6": "afgedc", "7": "abc", "8": "abcdefg", "9": "abcdfg"}
def digits(b, s, h, col=(0.95, 0.96, 0.95)):
    """Numbers made of tiles, facing +z."""
    x = -(len(s) - 1) * h * 0.36
    for c in s:
        if c == ".": b.box((x, -h * 0.44, 0.003), (h * 0.13, h * 0.13, 0.004), col, PLAIN, faces="Z", r=0.0)
        else:
            for q in SEG[c]: dx, dy, w, t = {"a": (0, 0.44, 0.46, 0.13), "g": (0, 0, 0.46, 0.13), "d": (0, -0.44, 0.46, 0.13), "b": (0.2, 0.22, 0.13, 0.46), "c": (0.2, -0.22, 0.13, 0.46), "f": (-0.2, 0.22, 0.13, 0.46), "e": (-0.2, -0.22, 0.13, 0.46)}[q]; b.box((x + dx * h, dy * h, 0.003), (w * h, t * h, 0.004), col, PLAIN, faces="Z", r=0.0)
        x += h * 0.72


def radiator(b, p, t): b.put("radiator", p, t)
def ladder(b, x, q, z, y): b.put("ladder", (x, 0, z), 0.0 if q > 0 else math.pi)


def changing(b, rng):
    C = [(0.60, 0.80, 0.81), (0.95, 0.78, 0.70), (0.96, 0.89, 0.70)]
    for k in range(5): b.put("locker", (-8.4 + k * 0.62, 0, -4.68), 0.0, tint=C[k % 3])
    for k in range(6): b.put("locker_open" if k == 3 else "locker", (-0.42, 0, -4.6 + k * 0.62), -math.pi / 2, tint=C[(k + 1) % 3])
    b.put("pool_bench", (-4.5, 0, 4.0)); b.put("flipflops", (-2.0, 0, 4.6), 2.9); b.put("basin", (-9.0, 0, 3.1), math.pi / 2); b.put("pool_doors", (-8.86, 0, 0), math.pi / 2); b.put("floor_grate", (-4.5, 0, -0.4), big=(0.7, 1, 0.7))
    for i in range(5): b.put("hook", (-6.4 + i * 0.95, 1.745, 5.0), math.pi)
    for i in (0, 2, 4): b.put("towel_hung", (-6.4 + i * 0.95, 1.745, 4.925), math.pi, tint=[(0.99, 0.99, 0.97), (0.70, 0.84, 0.90), (0.98, 0.80, 0.72)][i // 2])
    for x in (-6.4, -2.8): [b.put("troffer", (x, 3.292, -2.5 + k)) for k in range(6)]
    pipes(b, (-9.0, 3.4, 4.4), (0.0, 3.4, 4.4), (0.03, 0.02), ((0.90, 0.91, 0.90), (0.76, 0.56, 0.42)), 0.03, 2.4, reach=0.10)
    b.box((-8.8, 1.2, 0), (0.012, 2.3, 1.5), (0.86, 0.94, 0.94), GLASS, faces="X")
    foot(b, (-9.0, 0, 5.0), (0, 0, 5.0), math.pi); foot(b, (-4.0, 0, -5.0), (-0.8, 0, -5.0), 0.0); foot(b, (-9.0, 0, 0.95), (-9.0, 0, 5.0), math.pi / 2); foot(b, (-9.0, 0, -4.3), (-9.0, 0, -0.95), math.pi / 2); foot(b, (0, 0, 1.2), (0, 0, 5.0), -math.pi / 2)


def service(b, rng):
    """Behind the tiles: flanges, taps, gauges, lamps in cages, drips."""
    for a, c in ((-5.6, 13.2), (20.4, 30.2), (52.4, 62.2)):
        for y, r, col in ((2.45, 0.16, (0.80, 1.0, 1.0)), (2.05, 0.10, (1.25, 0.95, 0.70)), (0.32, 0.12, (0.80, 1.0, 1.0))):
            q = r / 0.16
            for x in np.arange(a + 1.3, c, 2.9): b.put("flange", (x, y, -10.18), big=(0.5 + 0.5 * q, q, q), tint=col)
            for x in np.arange(a + 0.6, c, 2.9): b.put("pipe_strap", (x - 0.02, y, -10.18), big=(1, q, q if r > 0.15 else 1))
        for x in np.arange(a + 2.2, c - 0.5, 4.3):
            b.put("tapwheel", (x, 2.05, -10.18)); b.put("gauge", (x + 0.5, 2.05, -10.18))
            with at(b, (x + 1.2, 1.35, -10.4)): cabinet(b, 0.42, 0.56, 0.14, (0.68, 0.70, 0.68))
            b.tube([(x + 1.2, 1.62, -10.34), (x + 1.2, 1.90, -10.34)], 0.014, (0.80, 0.80, 0.78), METAL, 7)
        for x in range(int(a) + 2, int(c), 5): b.put("cage", (x, 2.90, -8.9)); b.tube([(x + 0.7, 2.885, -8.9), (min(x + 4.3, c), 2.885, -8.9)], 0.012, (0.80, 0.80, 0.78), METAL, 6)
        cable(b, [(q, 2.72, -10.36) for q in np.arange(a, c + 0.1, 1.6)], 0.014, DARK, 0.05); cable(b, [(q, 2.68, -10.36) for q in np.arange(a, c + 0.1, 1.6)], 0.011, (0.46, 0.20, 0.18), 0.07)
    for a in (20.4, 52.4):                     # the wall you come in through, on this side
        for a0, a1, v0, v1 in ((0.0, 0.8, 0.0, 2.92), (2.4, 3.62, 0.0, 2.92), (0.8, 2.4, 2.2, 2.92)): b.box((a + (a0 + a1) / 2, (v0 + v1) / 2, -7.41), (a1 - a0, v1 - v0, 0.024), (0.70, 0.74, 0.73), BRICK, faces="zxXy", r=0.0)
    for x, z, t in [(-4.9, -6.2, 0.4), (28.9, -8.0, 2.2), (60.6, -8.1, 1.2)]:
        with at(b, (x, 0, z), t): bucket(b)
    for i in range(2): b.put("rack", (32.0 * i + 29.6, 0, -8.3)); b.solid((32.0 * i + 29.1, 0, -8.55), (32.0 * i + 30.1, 1.1, -8.05))


def under(b, i):
    """The low way through: a rail, lamps in the wall."""
    x, y = 32.0 * i, DEEP[i]; z0, z1 = Z + 0.4, Z + 2.6; up, top, end = x + 26.0, x + 31.2, x + 35.2
    c = (0.88, 0.92, 0.91)                     # its own wall, over the back of the halls' (which are half out in the sun)
    for a0, a1, v0, v1 in ((15.6, 16.4, y, y + 2.45), (18.0, 24.0, y, y + 2.45), (16.4, 18.0, y + 2.1, y + 2.45), (32.0, 33.0, -0.02, 2.55), (34.6, 35.2, -0.02, 2.55), (33.0, 34.6, 2.25, 2.55)): b.box((x + (a0 + a1) / 2, (v0 + v1) / 2, z0 + 0.004), (a1 - a0, v1 - v0, 0.012), c, TILE, faces="ZxXy", r=0.0)
    for q, yy in ((19.0, y + 1.9), (24.0, y + 1.9), (33.8, 2.1)): b.put("bulkhead", (x + q, yy, z1), math.pi)
    b.tube([(x + 25.6, y + 0.95, z1 - 0.06), (up, y + 0.95, z1 - 0.06), (top, 0.95, z1 - 0.06), (top + 0.8, 0.95, z1 - 0.06)], 0.022, CHROME, METAL, 9, 0.08); n = 7
    for k in range(n): q = (k + 0.5) / n; b.put("rail_foot", (up + (top - up) * q, y - y * q + 0.95, z1 - 0.06), math.pi)
    b.box((x + 24.0, y + 1.2, z1 - 0.004), (16.6, 0.10, 0.008), TEAL, TILE, faces="z", r=0.0); steps = max(1, round(-y / 0.2)); h = -y / steps; t = (top - up) / steps
    for k in range(steps): b.box((up + k * t + 0.03, y + (k + 1) * h + 0.002, (z0 + z1) / 2), (0.045, 0.008, z1 - z0 - 0.04), TEAL, TILE, faces="YxX", r=0.0)
    for k in range(3): fern(b, (x + 32.0 + k * 1.3, 0, z1 - 0.2), 300 + k + i * 7, 0.42, 6)


def deep(b, rng):
    """Out there: ribs, bolts and panes. (The sea bed is tools/bake/reef.py.)"""
    b.here = move((0, -2.1, LANE), rot(0, math.pi / 2))
    for k in range(18):                    # the glass between the ribs
        a = np.linspace(0, math.pi, 13); d = np.stack([np.cos(a), np.sin(a), 0 * a], -1) * 2.34; z0, z1 = 20.18 + k * 3.8, 20.0 + (k + 1) * 3.8; z = np.array([0, 0, 1.0]); b.add(grid([d + z * z0, d + z * z1], [-d / 2.34, -d / 2.34], np.zeros((2, 13, 2)), 7, 3.6, (0.80, 0.92, 0.94), GLASS))
    for k in range(19): b.put("rib", (0, 0, 20.0 + k * 3.8))
    for k in range(18):
        for j in range(5): a = math.pi * (j + 1) / 6; b.put("purlin", (math.cos(a) * 2.32, math.sin(a) * 2.32, 20.18 + k * 3.8), 0.0, (0, a - math.pi / 2))
    b.here = np.eye(4)
    for s, end in ((1, 90.2), (-1, 84.7)):          # what they stand on: a sill, all along, and a foot under each rib
        t = math.pi if s > 0 else 0.0; n = int(round((end - 20.2) / 3.8)); l = (end - 20.2) / n; [b.put("sea_sill", (20.2 + (k + 0.5) * l, -2.1, LANE + s * 2.2), t, big=(l / 3.8, 1, 1)) for k in range(n)]
        [b.put("rib_foot", (20.09 + k * 3.8, -2.1, LANE + s * 2.2), t) for k in range(19) if 20.09 + k * 3.8 < end]


@place("complex")
def complex_(b, tape):
    rng = np.random.default_rng(21); b.tiny = 0.16
    def skip(name, q):
        if q[0] == "box":
            c, z, col, kind = q[2], q[3], q[4], q[5]
            if kind == TILE and abs(c[2]) < 0.01 and abs(abs(q[1][11]) - 7.2) < 0.01 and abs(z[2] - 0.4) < 0.01: return True          # (the halls' long walls)
            if kind == LIT and abs(abs(c[2]) - 6.985) < 0.01: return True
            if kind == PLAIN and (abs(z[1] - 0.12) < 1e-3 and abs(z[0] - 1.6) < 1e-3 or abs(z[1] - 3.3) < 1e-3 and abs(z[0] - 0.12) < 1e-3): return True          # (sills, frames)
            if kind == BOARD: return True
            if kind == PLAIN and (abs(z[1] - 1.9) < 1e-3 or abs(z[0] - 0.08) < 1e-3 and abs(z[1] - 0.44) < 1e-3 or abs(z[1] - 2.5) < 1e-3 and abs(z[0] - 0.10) < 1e-3): return True          # (lockers, the bench's legs, what's round the doors)
            if kind == METAL and (abs(z[2] - 0.12) < 1e-3 and abs(z[1] - 0.05) < 1e-3 or abs(z[1] - 0.14) < 1e-3): return True          # (hooks, handles)
            if kind == PLAIN and max(z) > 69: return True          # (the long bars that hold the glass)
            if abs(c[2] - 4.93) < 0.01 and abs(z[1] - 0.72) < 0.01: return True          # (towels)
            if kind == PLAIN and (min(z) < 0.021 and abs(c[1] - 1.65) < 0.01): return True
        if q[0] == "arch" and abs(q[3] - 2.22) < 1e-3: return True          # (the ribs)
        if q[0] == "tri" and q[6] == LIT: return True
        if q[0] == "quad" and q[7] == TILE and abs(q[2][2] + 6.988) < 0.01: return True          # (painted sunlight)
        return False
    b.read(tape, skip, lambda c, k: [0.90, 0.92, 0.91] if k == SLAB and c[0] > 0.94 else c); main = b.now
    changing(b, rng); [hall(b, i, rng) for i in range(3)]; service(b, rng); [under(b, i) for i in range(2)]
    # what keeps the sun off the rooms behind (nobody sees this)
    k = b.k; b.k = 0.0
    for p, q in (((-9.4, 3.62, -5.4), (0, 3.7, 5.4)), ((-6.0, 3.05, -10.7), (13.5, 3.2, -7.42)), ((-6.0, 3.05, -7.5), (0, 3.2, -5.2)), ((20.2, 3.05, -10.7), (30.5, 3.2, -7.42)), ((52.2, 3.05, -10.7), (62.5, 3.2, -7.42)), ((15.2, 2.85, 7.42), (35.6, 2.95, 9.95)), ((47.2, 2.85, 7.42), (67.6, 2.95, 9.95)), ((15.2, -3.6, 9.9), (35.6, 2.9, 9.96)), ((47.2, -3.6, 9.9), (67.6, 2.9, 9.96)), ((14.9, -3.6, 7.42), (15.29, 2.9, 9.95)), ((46.9, -3.6, 7.42), (47.29, 2.9, 9.95)), ((77.9, -4.8, -12.2), (82.1, -4.6, -7.45)), ((77.9, -2.1, -12.2), (82.1, -2.0, -7.45)), ((77.9, -4.8, -12.3), (82.1, -2.0, -12.1)), ((77.8, -4.8, -12.3), (77.95, -2.0, -7.45)), ((82.05, -4.8, -12.3), (82.2, -2.0, -7.45))): b.span(p, q, (0.5, 0.5, 0.5), CONCRETE, r=0.0)          # (a shell round the hidden room, not a block: that closed its door)
    b.k = k; b.boxed()
    # outside: trees by some of the windows (so the sun's not the same in any two), and the sky
    for x, z, k, h, w in ((9.8, 9.4, 1, 5.6, 1.9), (45.4, 9.6, 5, 6.2, 2.2), (37.4, 9.2, 9, 4.6, 1.5), (73.2, 9.5, 2, 5.8, 2.0), (81.8, 9.2, 7, 5.0, 1.8), (17.4, -9.2, 3, 5.4, 2.0), (69.6, -9.0, 6, 5.8, 2.1)): tree(b, (x, 2.9, z), k, h, min(w, 10.8 - z) if z > 0 else w, 0.10, "slim" if k % 2 else "broad", 0.50, hue=0.4 + 0.05 * k, many=1.1)
    # the sea and what's in it has its own light
    sea = b.thing(main.name); sea.layer = 1; keep = []
    for p in main.patches:
        c = p.P.mean(0); (sea.patches if (c[2] > 10.0 and 7.9 < c[0] < 116.1) or (abs(c[0] - 87.0) < 2.7 and c[2] > 7.41) else keep).append(p)
    main.patches = keep; deep(b, rng); b.boxed()
    for p in sea.patches: p.thing = sea
    for x0, x1 in ((-1.0, 25.4), (31.0, 57.4), (63.0, 93.4)): outlook(b, main, [((x0, 10.9), (x1, 10.9), [(0, 3.35), (0, 6.0), (0.1, 9.0), (1.4, 13.0), (3.3, 16.0)]), ((x1, -11.2), (x0, -11.2), [(0, 3.1), (0, 6.0), (0.1, 9.0), (1.6, 13.0), (3.6, 16.0)])])
    stand = [(x, y, z) for i in range(3) for x in np.arange(X0[i] + 0.6, X0[i] + 4, 1.1) for z in (-5, -1.5, 2, 5.5) for y in (0.9, 1.6)] + [(x, DEEP[i] + 1.6, z) for i in range(3) for x in np.arange(X0[i] + 5, X1[i], 2.2) for z in (-5, 0, 5)] + [(x, 1.6, z) for i in range(3) for x in np.arange(X0[i] + 5, X1[i], 3) for z in (-4, 0, 4)] + [(X1[i] + 1 + d, 1.6, z) for i in range(2) for d in (0, 2) for z in (-5, 0, 5)] + [(x, 1.6, z) for x in (-8, -6, -4, -2) for z in (-3, 0, 3)] + [(x, 1.6, -9.0) for a, c in ((-5, 13), (21, 30), (53, 62)) for x in np.arange(a, c, 1.6)] + [(-4.0, 1.6, -6.4), (-1.5, 1.6, -8.5)] + [(32 * i + 16.4 + k * 1.5, max(DEEP[i], DEEP[i] - DEEP[i] * (k * 1.5 - 9.6) / 5.2 if k * 1.5 > 9.6 else DEEP[i]) + 1.6, 8.6) for i in range(2) for k in range(10)] + [(x, -1.4, LANE) for x in np.arange(12, 88, 4)] + [(87, 0.8, z) for z in (7, 10, 13)] + [(80, -3.4, -9 + k) for k in range(3)]
    hidden = [((x - 0.29, 3.37, -3.10), (x + 0.29, 3.43, 3.10)) for x in (-6.4, -2.8)] + [((-0.36, 3.36, -1.3), (-0.24, 4.2, 1.3))]          # (behind the changing room's lamps, and over its ceiling)
    return dict(shut=hidden, size=2048, dens=26, glow=3.2, up=1.6, near=3.0, stand=stand, samples=26, lit=lambda p: 1.6 if p.thing is sea else 5.0 if p.w * p.h < 0.5 else 0.8, sky=lambda L: (sun(L, SUN, 5.6, (1.0, 0.90, 0.72)), sky(L, (0.74, 0.87, 1.0), 2.5)), eyes=[((12.0, 2.2, 0.0), None, None)], look=((1.2, 1.7, 5.2), (14.0, 1.0, -3.0)))
