"""9, The Pool Complex: the white baths, gone on building themselves."""
from how import *

X0, X1, END, DEEP = [0.0, 32.0, 64.0], [20.0, 52.0, 92.0], [24.0, 56.0, 92.0], [-3.2, -3.2, -4.4]; TOP, Z, LANE = 8.4, 7.0, 16.0; W, TEAL, BLUE = (0.95, 0.96, 0.95), (0.52, 0.76, 0.76), (0.24, 0.42, 0.56); SUN = (-0.26, 0.60, 0.76); CHROME = (0.74, 0.76, 0.77)
R, SILL, SPRING = 0.65, 3.6, 6.8


def windows(i): return [X0[i] + 3.5 + k * 4.0 for k in range(int((END[i] - X0[i] - 3.0) / 4.0))]


def hall(b, i, rng):
    x0, x1, end, y = X0[i], X1[i], END[i], DEEP[i]; long = end - x0; at_x = windows(i)
    north = ([(8.0, 12.0, 1.0, 1.9)] if i == 0 else []) + ([(21.2, 22.8, 0.0, 2.2)] if i < 2 else [(14.2, 17.8, y, y + 2.1)]); south = ([(16.4, 18.0, y, y + 2.1)] if i < 2 else [(21.0, 25.0, -0.9, 3.0)]) + ([(1.0, 2.6, 0.0, 2.25)] if i else [])
    panes = [(x - x0 - R, x - x0 + R, SILL, SPRING + R) for x in at_x]
    wall(b, (x0, 0, -Z - 0.2), (end, 0, -Z - 0.2), y, TOP, 0.4, W, TILE, north + panes); wall(b, (x0, 0, Z + 0.2), (end, 0, Z + 0.2), y, TOP, 0.4, W, TILE, south + panes)
    for s in (-1, 1):
        for n, x in enumerate(at_x):
            z = s * Z; out = s * (Z + 0.4); round_top(b, x, SPRING, R, min(z, out), max(z, out), W, TILE); f = s * (Z + 0.30)
            hoop(b, x, SPRING, R + 0.015, 0.13, z, z - s * 0.045, W, PLAIN)
            for e in (-1, 1): b.box((x + e * (R + 0.08), (SILL + SPRING) / 2, z - s * 0.0225), (0.13, SPRING - SILL, 0.045), W, PLAIN, faces="xX" + ("z" if s > 0 else "Z"), r=0.004)
            b.box((x, SPRING + R + 0.10, z - s * 0.04), (0.16, 0.24, 0.09), W, PLAIN); b.box((x, SILL - 0.05, z + s * 0.10), (1.72, 0.10, 0.56), W, MARBLE, r=0.02)
            for q in (-R / 3, R / 3): h = SPRING + math.sqrt(R * R - q * q); b.box((x + q, (SILL + h) / 2, f), (0.035, h - SILL, 0.05), (0.92, 0.93, 0.92), METAL, r=0.004)
            for q in (SILL + 0.03, 4.4, 5.2, 6.0, SPRING): b.box((x, q, f), (1.3, 0.035 if q > 4 else 0.06, 0.05), (0.92, 0.93, 0.92), METAL, r=0.004)
            for e in (-1, 1): b.box((x + e * (R - 0.02), (SILL + SPRING) / 2, f), (0.04, SPRING - SILL, 0.05), (0.92, 0.93, 0.92), METAL, r=0.004)
            b.box((x, (SILL + SPRING) / 2, f), (1.3, SPRING - SILL, 0.006), (0.86, 0.94, 0.94), GLASS, faces="z" if s > 0 else "Z"); a = np.linspace(0, math.pi, 13); P = np.concatenate([[[x, SPRING, f]], np.stack([x + np.cos(a) * R, SPRING + np.sin(a) * R, 0 * a + f], -1)]); b.add(Patch(P, [[0, 0, -s]] * 14, P[:, :2], np.zeros((14, 2)), [[0, k + 1, k + 2] if s < 0 else [0, k + 2, k + 1] for k in range(12)], 1, 1, (0.86, 0.94, 0.94), GLASS))
            # radiators under some, a trickle of rust under others
            if (n + (s > 0)) % 2 == 0 and not (i == 0 and s < 0 and 7 < x < 13): radiator(b, (x, 2.55, z - s * 0.10), math.pi if s > 0 else 0.0)
        for k in range(len(at_x) + 1):          # flat columns between them, up to a moulding
            x = x0 + 1.5 + k * 4.0 + (0.0 if k else 0.1)
            if x > end - 0.3 or any(x0 + h[0] - 0.3 < x < x0 + h[1] + 0.3 and h[2] >= -1 and h[3] > 0.4 for h in (north if s < 0 else south)): continue
            z = s * (Z - 0.07); low = 0.0 if (x < x0 + 4.0 or x > x1) else 0.9; b.box((x, (low + 0.30 + TOP - 0.42) / 2, z), (0.46, TOP - 0.42 - low - 0.30, 0.14), W, TILE); b.box((x, low + 0.17, z - s * 0.02), (0.56, 0.34, 0.20), W, MARBLE); b.box((x, TOP - 0.36, z - s * 0.02), (0.58, 0.14, 0.20), W, PLAIN, r=0.02)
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
            for e, q in ((a, 1), (c, -1)): b.box((e - q * 0.05, (lo + hi) / 2 + 0.04, z - s * 0.02), (0.14, hi - lo + 0.08, 0.10), TEAL, MARBLE, r=0.012)
            b.box(((a + c) / 2, hi + 0.06, z - s * 0.02), (c - a + 0.24, 0.14, 0.10), TEAL, MARBLE, r=0.012)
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
        za = -Z + 3.0 if q < 0 else -Z; b.box((x + q * 0.19, 0.022, (za + Z) / 2), (0.40, 0.055, Z - za), (0.97, 0.97, 0.95), MARBLE, r=0.022); b.box((x + q * 0.52, 0.004, (za + Z) / 2), (0.20, 0.006, Z - za), (0.80, 0.82, 0.82), PLAIN, faces="Y", r=0.0); n = int((Z - za) / 0.075)
        for k in range(n): b.box((x + q * 0.52, 0.010, za + (k + 0.5) * (Z - za) / n), (0.19, 0.010, 0.030), (0.93, 0.94, 0.93), PLAIN, faces="xXYzZ", r=0.0)
        for z in (-2.6, 1.0, 4.6):
            if z < za: continue
            b.box((x - q * -0.004 * -1, -0.34, z), (0.012, 0.30, 0.62), BLUE, TILE, faces="xX", r=0.0)
            with at(b, (x - q * 0.012, -0.34, z), -math.pi / 2 if q > 0 else math.pi / 2): digits(b, "%.1f" % -y, 0.17)
    b.box(((x0 + 4 + x1) / 2, -0.10, -Z + 0.004), (x1 - x0 - 4, 0.16, 0.008), BLUE, TILE, faces="Z", r=0.0); b.box(((x0 + 4 + x1) / 2, -0.10, Z - 0.004), (x1 - x0 - 4, 0.16, 0.008), BLUE, TILE, faces="z", r=0.0)
    for x, q in pe: b.box((x + -q * -0.004 * 0 + (0.004 if q < 0 else -0.004), -0.10, 0), (0.008, 0.16, 14.0), BLUE, TILE, faces="X" if q < 0 else "x", r=0.0)
    lanes = (-2.0, 1.2, 4.4)
    for z in lanes: b.box(((x0 + 5.2 + x1 - 1.2) / 2 + (0 if z > -3 else 2.6), y + 0.003, z), (x1 - x0 - 6.4, 0.006, 0.26), BLUE, TILE, faces="Y", r=0.0); [b.box((x, y + 0.003, z), (0.26, 0.006, 0.90), BLUE, TILE, faces="Y", r=0.0) for x in (x0 + 5.2, x1 - 1.2)]; b.box((x1 - 0.004, (y - 0.5) / 2, z), (0.008, abs(y) - 0.9, 0.26), BLUE, TILE, faces="x", r=0.0)
    for x, z in ((x0 + 9.5, 0.0), (x0 + 15.0, 3.0)): b.box((x, y + 0.006, z), (0.44, 0.014, 0.44), CHROME, METAL, faces="xXYzZ"); [b.box((x - 0.17 + k * 0.057, y + 0.0145, z), (0.026, 0.002, 0.36), (0.06, 0.08, 0.09), PLAIN, faces="Y", r=0.0) for k in range(7)]
    for x in np.arange(x0 + 7.0, x1 - 1, 4.0):          # lamps under the water, and the holes it comes in by
        for s in (-1, 1):
            with at(b, (x, y + 1.35 + (0.5 if i == 2 else 0), s * Z), 0.0 if s < 0 else math.pi):
                if not (i < 2 and s > 0 and 15.5 < x - x0 < 19) and not (i == 2 and s < 0 and 13.4 < x - x0 < 18.6): b.lathe((0, 0, 0), (0, 0, 1), [(0, 0.19), (0.035, 0.19), (0.045, 0.17), (0.045, 0.135), (0.02, 0.13)], CHROME, METAL, 20, caps=False); b.post((0, 0, 0.0), (0, 0, 0.022), 0.13, (0.70, 0.86, 0.88), METAL, n=18); [b.post((math.cos(a) * 0.155, math.sin(a) * 0.155, 0.04), (math.cos(a) * 0.155, math.sin(a) * 0.155, 0.052), 0.010, (0.5, 0.5, 0.5), METAL, n=6) for a in (0.8, 2.4, 3.9, 5.5)]
                b.lathe((1.7, -0.5, 0), (0, 0, 1), [(0, 0.075), (0.015, 0.075), (0.020, 0.05), (0.0, 0.03)], CHROME, METAL, 12, caps=False)
    for x, q, z in [(x0 + 4.0, -1, 5.9)] + ([(x1, 1, -5.6), (x1, 1, 5.9)] if i < 2 else [(x0 + 4.0, -1, 0.4)]): ladder(b, x, q, z, y)
    # lamps hung from the roof: globes, on long rods that aren't quite straight
    for k in range(int(long / 5) + 0):
        x = x0 + 3.0 + k * 4.9; 
        for z in (0.0,): t = rng.normal(0, 0.012); b.tube([(x, TOP + Z - 0.34, z), (x + t * 6, 8.1, z + t * 3)], 0.016, (0.60, 0.62, 0.62), METAL, 7); b.lathe((x + t * 6, 8.12, z + t * 3), (0, -1, 0), [(0, 0.05), (0.03, 0.11), (0.10, 0.12)], (0.60, 0.62, 0.62), METAL, 16); b.lump((x + t * 6, 7.82, z + t * 3), (0.25, 0.24, 0.25), (0.97, 0.96, 0.92), PLAIN, 0, 1, (12, 20)); b.lathe((x, TOP + Z - 0.34, z), (0, -1, 0), [(0, 0.13), (0.05, 0.12), (0.10, 0.03)], (0.80, 0.82, 0.82), METAL, 16)
    # what's on the deck
    hang_ring(b, (x0 + 0.02 + 0.0, 1.75, -3.4), math.pi / 2); 
    with at(b, (x0, 3.05, 3.6 if i else 4.4), math.pi / 2): clock(b, 0.36, 8 + i * 1.3, 20 + i * 7)
    with at(b, (x0, 1.95, -5.0 if i else 2.6), math.pi / 2): b.box((0, 0, 0.012), (0.60, 0.80, 0.024), (0.95, 0.96, 0.95), METAL); [figure(b, (dx, dy, 0.026), k) for k, (dx, dy) in enumerate(((-0.14, 0.19), (0.14, 0.19), (-0.14, -0.17), (0.14, -0.17)))]
    for a0, a1, yy, zz in ([(21.2, 22.8, 0.0, -1), (16.4, 18.0, y, 1)] if i < 2 else [(14.2, 17.8, y, -1)]) + ([(1.0, 2.6, 0.0, 1)] if i else []): b.box((x0 + (a0 + a1) / 2, yy + 0.004, zz * (Z + 0.2)), (a1 - a0 - 0.004, 0.014, 0.44), (0.80, 0.82, 0.80), SLAB, faces="YzZ", r=0.0)          # (sills)
    if i == 1: chair_high(b, (x0 + 3.1, 0, 1.6), 1.7)
    if i == 2: roller(b, (x0 + 1.4, 0, 3.0)); boards(b, (x0 + 0.62, 0, -5.4), rng)
    if i == 0: boards(b, (0.62, 0, -3.9), rng); pole(b, (0.10, 1.35, 1.9), 3.0)
    for k in range(3 if i < 2 else 0):          # starting blocks, on the far side
        z = lanes[k]; x = x1 + 0.62; b.box((x, 0.30, z), (0.50, 0.60, 0.52), W, TILE); b.box((x - 0.05, 0.64, z), (0.62, 0.05, 0.56), TEAL, PLAIN, tilt=(0, 0, 0.12), r=0.012); b.box((x - 0.258, 0.32, z), (0.006, 0.26, 0.22), BLUE, TILE, faces="x", r=0.0)
        with at(b, (x - 0.263, 0.32, z), -math.pi / 2): digits(b, str(k + 1), 0.17)
    duck(b, (x0 + 8.2 + i * 2.1, y, 3.2 - i * 2.2), 0.8 + i * 1.9)
    for x, z in ((x0 + 12.3, -3.2), (x0 + 14.4, 5.2)): b.lathe((x, y + 0.012, z), (0, 1, 0), [(0, 0.17), (0.012, 0.185), (0.024, 0.17), (0.012, 0.155), (0, 0.17)], (0.94, 0.72, 0.52) if i == 1 else (0.86, 0.50, 0.46), PLAIN, 20, caps=False)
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


def radiator(b, p, t):
    with at(b, p, t):
        for k in range(13): b.box((-0.60 + k * 0.10, 0, 0.0), (0.075, 0.62, 0.09), (0.93, 0.93, 0.90), METAL, r=0.02)
        for y in (-0.27, 0.27): b.tube([(-0.68, y, 0), (0.68, y, 0)], 0.022, (0.93, 0.93, 0.90), METAL, 8)
        b.tube([(0.68, -0.27, 0), (0.80, -0.27, 0), (0.80, -0.27, -0.10)], 0.015, (0.90, 0.90, 0.87), METAL, 7, 0.04); b.lathe((0.74, -0.27, 0), (0, 1, 0), [(0.0, 0.02), (0.05, 0.02), (0.05, 0.034), (0.11, 0.030)], (0.95, 0.95, 0.93), PLAIN, 10); [b.box((s * 0.45, -0.34, -0.05), (0.03, 0.05, 0.12), (0.80, 0.80, 0.78), METAL) for s in (-1, 1)]


def ladder(b, x, q, z, y):
    """Two rails that come up out of the pool and over, and steps between them. q: which side the deck's on (from the water)."""
    for s in (-1, 1): b.tube([(x + q * 0.50, 0.0, z + s * 0.25), (x + q * 0.50, 0.60, z + s * 0.25), (x + q * 0.34, 0.86, z + s * 0.25), (x + q * 0.06, 0.86, z + s * 0.25), (x - q * 0.10, 0.62, z + s * 0.25), (x - q * 0.10, -1.55, z + s * 0.25), (x, -1.62, z + s * 0.25)], 0.021, CHROME, METAL, 9, 0.14); b.lathe((x + q * 0.50, 0.0, z + s * 0.25), (0, 1, 0), [(0, 0.05), (0.012, 0.05), (0.03, 0.024)], CHROME, METAL, 12, caps=False)
    for k in range(4): b.box((x - q * 0.10, -0.32 - k * 0.32, z), (0.09, 0.030, 0.50), CHROME, METAL, r=0.01)


def hang_ring(b, p, t):
    """A lifebelt on its hook, with its rope."""
    with at(b, p, t):
        n = 24; a = np.linspace(0, 2 * math.pi, n + 1)
        for k in range(8): i0, i1 = k * 3, k * 3 + 3; b.tube([(math.sin(q) * 0.27, math.cos(q) * 0.27, 0.085) for q in np.linspace(a[i0], a[i1], 5)], 0.068, (0.92, 0.40, 0.30) if k % 2 else (0.96, 0.95, 0.92), CLOTH, 10, caps=False)
        b.tube([(math.sin(q) * (0.35 + 0.02 * math.cos(q * 4)), math.cos(q) * (0.35 + 0.02 * math.cos(q * 4)) - 0.01, 0.10) for q in a], 0.009, (0.94, 0.92, 0.86), CLOTH, 5, caps=False); b.box((0, 0.24, 0.05), (0.05, 0.08, 0.10), CHROME, METAL); b.box((0, 0, 0.006), (0.80, 0.86, 0.012), (0.60, 0.76, 0.76), PLAIN)


def clock(b, r, h, m):
    b.lathe((0, 0, 0), (0, 0, 1), [(0, r), (0.06, r), (0.075, r * 0.97), (0.075, r * 0.92), (0.05, r * 0.90)], (0.30, 0.42, 0.50), METAL, 36, caps=False); b.post((0, 0, 0.0), (0, 0, 0.045), r * 0.92, (0.97, 0.97, 0.95), PLAIN, n=36)
    for k in range(12): a = k * math.pi / 6; b.box((math.sin(a) * r * 0.78, math.cos(a) * r * 0.78, 0.047), (0.014, 0.05 if k % 3 else 0.08, 0.003), DARK, PLAIN, faces="Z", tilt=(0, 0, -a), r=0.0)
    for a, l, w in ((h * math.pi / 6, 0.50, 0.026), (m * math.pi / 30, 0.74, 0.018)): b.box((math.sin(a) * r * l * 0.42, math.cos(a) * r * l * 0.42, 0.055), (w, r * l, 0.004), DARK, PLAIN, tilt=(0, 0, -a), r=0.0)


def figure(b, p, k):
    """Little signs: no running, no diving, take a shower, slow down (and breathe)."""
    x, y, z = p; c = [(0.80, 0.30, 0.26), (0.80, 0.30, 0.26), BLUE, BLUE][k]; b.lathe((x, y, z - 0.002), (0, 0, 1), [(0, 0.115), (0.003, 0.115), (0.003, 0.098)], c, PLAIN, 26, caps=False); b.post((x + [0.03, -0.04, 0, 0][k], y + [0.05, 0.03, 0.05, 0.045][k], z - 0.002), (x + [0.03, -0.04, 0, 0][k], y + [0.05, 0.03, 0.05, 0.045][k], z + 0.002), 0.017, DARK, PLAIN, n=10)
    for (dx, dy, w, h, t) in [[(0.0, 0.0, 0.03, 0.07, 0.3), (-0.02, -0.05, 0.016, 0.06, 0.9), (0.03, -0.045, 0.016, 0.06, -0.5)], [(0.0, 0.0, 0.025, 0.09, -0.9), (0.05, -0.03, 0.014, 0.07, -0.9)], [(0, -0.02, 0.035, 0.09, 0), (-0.05, 0.07, 0.03, 0.012, 0), (-0.05, 0.03, 0.006, 0.04, 0.2)], [(0, -0.015, 0.04, 0.07, 0), (0, -0.055, 0.12, 0.022, 0)]][k]: b.box((x + dx, y + dy, z + 0.001), (w, h, 0.002), DARK, PLAIN, faces="Z", tilt=(0, 0, t), r=0.0)
    if k < 2: b.box((x, y, z + 0.003), (0.21, 0.014, 0.002), c, PLAIN, faces="Z", tilt=(0, 0, 0.785), r=0.0)


def chair_high(b, p, t):
    with at(b, p, t):
        for sx in (-1, 1):
            for sz in (-1, 1): b.tube([(sx * 0.42, 0, sz * 0.42), (sx * 0.27, 1.62, sz * 0.26)], 0.026, (0.94, 0.95, 0.94), METAL, 9)
            b.tube([(sx * 0.27, 1.62, -0.26), (sx * 0.28, 2.42, -0.34)], 0.022, (0.94, 0.95, 0.94), METAL, 8); b.tube([(sx * 0.30, 1.92, -0.30), (sx * 0.31, 1.92, 0.24), (sx * 0.29, 1.62, 0.26)], 0.018, (0.94, 0.95, 0.94), METAL, 8, 0.06)
        for k in range(5): f = (k + 1) / 6; b.tube([(-0.42 + 0.15 * f, 1.62 * f, 0.42 - 0.16 * f), (0.42 - 0.15 * f, 1.62 * f, 0.42 - 0.16 * f)], 0.017, (0.94, 0.95, 0.94), METAL, 7)
        for k in range(5): b.box((0, 1.64, -0.20 + k * 0.105), (0.58, 0.025, 0.09), (0.86, 0.70, 0.50), BOARD); 
        for k in range(4): b.box((0, 1.86 + k * 0.15, -0.285 - k * 0.018), (0.56, 0.11, 0.022), (0.86, 0.70, 0.50), BOARD, tilt=(-0.10, 0, 0))
        b.box((0.12, 1.665, -0.02), (0.30, 0.03, 0.34), (0.96, 0.80, 0.74), CLOTH, 0.3, r=0.012)
    b.solid((p[0] - 0.45, 0, p[2] - 0.45), (p[0] + 0.45, 2.0, p[2] + 0.45))


def roller(b, p):
    """The cover for the pool, rolled up."""
    with at(b, p, 0.02): 
        for s in (-1, 1): b.tube([(-0.28, 0, s * 1.75), (-0.02, 0.62, s * 1.75), (0.28, 0, s * 1.75)], 0.022, CHROME, METAL, 8, 0.04); b.lathe((-0.02, 0.60, s * 1.75), (0, 0, s), [(0, 0.05), (0.07, 0.05)], DARK, CLOTH, 12)
        b.lathe((0, 0.58, -1.6), (0, 0, 1), [(0, 0.22), (0.02, 0.27), (1.1, 0.285), (2.2, 0.275), (3.18, 0.27), (3.2, 0.22)], (0.44, 0.68, 0.78), CLOTH, 26); b.box((0.26, 0.34, 0.1), (0.012, 0.44, 3.0), (0.44, 0.68, 0.78), CLOTH, tilt=(0, 0, 0.03))
    b.solid((p[0] - 0.35, 0, p[2] - 1.8), (p[0] + 0.35, 0.9, p[2] + 1.8))


def boards(b, p, rng):
    """Floats for learning with, in a heap, and a few long ones stood up."""
    cols = [(0.93, 0.52, 0.42), (0.96, 0.82, 0.46), (0.46, 0.70, 0.78), (0.94, 0.94, 0.92)]
    for k in range(7): b.box(np.asarray(p) + [rng.normal(0, 0.02), 0.022 + k * 0.042, rng.normal(0, 0.02)], (0.30, 0.036, 0.46), cols[k % 4], CLOTH, rng.normal(0, 0.14), r=0.016)
    for k in range(3): q = np.asarray(p) + [-0.34 + 0.02 * k, 0, 0.42 + k * 0.09]; b.tube([q + [0.16, 0.0, 0], q + [0.04, 0.8, 0.01 * k], q + [-0.05 - 0.0 * k, 1.45, 0.05 * (k - 1)]], 0.034, cols[(k + 1) % 4], CLOTH, 9, 0.3)


def pole(b, p, l):
    p = np.asarray(p, float); b.tube([p, p + [0, 0, l]], 0.016, CHROME, METAL, 8); b.tube([p + [0, 0, l], p + [0, 0.06, l + 0.12], p + [0, 0.24, l + 0.12], p + [0, 0.26, l - 0.02]], 0.011, CHROME, METAL, 7, 0.08); [b.box(p + [-0.05, 0, q], (0.10, 0.04, 0.05), (0.92, 0.93, 0.92), PLAIN) for q in (0.5, l - 0.6)]


def duck(b, p, t):
    with at(b, p, t, big=1.15): b.lump((0, 0.045, 0), (0.055, 0.045, 0.075), (0.97, 0.80, 0.28), PLAIN, 0, 1, (10, 16)); b.lump((0, 0.105, 0.035), (0.036, 0.036, 0.036), (0.97, 0.80, 0.28), PLAIN, 0, 1, (9, 14)); b.lump((0, 0.10, 0.076), (0.020, 0.008, 0.016), (0.93, 0.50, 0.22), PLAIN, 0, 1, (6, 10)); b.lump((0, 0.075, -0.072), (0.022, 0.024, 0.022), (0.97, 0.80, 0.28), PLAIN, 0, 1, (6, 10)); [b.lump((s * 0.017, 0.118, 0.064), (0.006, 0.006, 0.006), (0.08, 0.08, 0.08), PLAIN, 0, 1, (5, 8)) for s in (-1, 1)]; [b.lump((s * 0.05, 0.05, -0.012), (0.014, 0.026, 0.045), (0.94, 0.76, 0.24), PLAIN, 0, 1, (7, 10)) for s in (-1, 1)]


def changing(b, rng):
    for k in range(6):                     # the lockers' doors: numbers, slots, one that's open
        x = -8.4 + k * 0.62
        if x > -5.4: break
        for y in range(5): b.box((x, 1.72 - y * 0.03 + 0.06, -4.377), (0.30, 0.010, 0.006), (0.24, 0.30, 0.31), PLAIN, faces="xXyYZ", r=0.0)
        b.box((x, 0.95, -4.375), (0.565, 1.84, 0.012), [(0.62, 0.80, 0.80), (0.94, 0.80, 0.72), (0.95, 0.90, 0.74)][k % 3], METAL, faces="xXyYZ"); b.box((x - 0.19, 1.30, -4.367), (0.10, 0.07, 0.008), (0.95, 0.95, 0.92), METAL)
        with at(b, (x - 0.19, 1.30, -4.363)): digits(b, str(k + 1), 0.045, DARK)
        b.box((x + 0.2, 1.0, -4.36), (0.03, 0.14, 0.04), CHROME, METAL); b.tube([(x + 0.235, 0.93, -4.362), (x + 0.235, 0.88, -4.35)], 0.006, CHROME, METAL, 5)
    for i in range(6):
        z = -4.6 + i * 0.62; b.box((-0.727, 0.95, z), (0.012, 1.84, 0.565), [(0.94, 0.80, 0.72), (0.62, 0.80, 0.80), (0.95, 0.90, 0.74)][i % 3], METAL, faces="xyYzZ"); [b.box((-0.735, 1.78 - y * 0.03, z), (0.006, 0.010, 0.30), (0.24, 0.30, 0.31), PLAIN, faces="xyYzZ", r=0.0) for y in range(5)]; b.box((-0.74, 1.0, z + 0.2), (0.04, 0.14, 0.03), CHROME, METAL)
    for x in (-5.4 + 0.02 - 3.0, ): pass
    for k in range(5): b.box((-4.5, 0.475, 3.82 + k * 0.09), (3.0, 0.022, 0.075), (0.82, 0.66, 0.48), BOARD)
    for i in (0, 2, 4):                    # towels, on their hooks
        x = -6.4 + i * 0.95
        with at(b, (x - 0.16, 1.745, 4.90), 0.0): curtain(b, 0.32, 0.86, [(0.96, 0.96, 0.94), (0.72, 0.84, 0.88), (0.96, 0.82, 0.76)][i // 2], 2, 0.022, i + 3, 0.25)
    b.box((-6.45, 1.10, 4.985), (0.02, 0.02, 0.02), W, PLAIN)
    with at(b, (-2.0, 0, 4.6), 2.9): [b.box((s * 0.09, 0.012, 0.0), (0.09, 0.022, 0.24), (0.42, 0.66, 0.74), CLOTH, 0.12 * s, r=0.01) for s in (-1, 1)]; [b.tube([(s * 0.09 - 0.035, 0.022, 0.0), (s * 0.09, 0.055, 0.05), (s * 0.09 + 0.035, 0.022, 0.0)], 0.007, (0.96, 0.94, 0.90), CLOTH, 5, 0.03) for s in (-1, 1)]
    with at(b, (-9.0, 0, 3.1), math.pi / 2):          # a basin, a glass over it
        b.lathe((0, 0.80, 0.24), (0, 1, 0), [(-0.12, 0.06), (-0.08, 0.16), (0.0, 0.25), (0.02, 0.265), (0.025, 0.25), (-0.02, 0.21), (-0.09, 0.10), (-0.095, 0.02)], (0.97, 0.97, 0.96), PLAIN, 30, caps=False); b.box((0, 0.76, 0.05), (0.30, 0.12, 0.12), (0.97, 0.97, 0.96), PLAIN, r=0.02); b.tube([(0, 0.82, 0.06), (0, 1.00, 0.06), (0, 1.02, 0.13), (0, 0.97, 0.19)], 0.012, CHROME, METAL, 9, 0.05); b.tube([(0, 0.70, 0.24), (0, 0.48, 0.24), (0, 0.44, 0.12), (0, 0.44, 0.0)], 0.02, CHROME, METAL, 9, 0.06); b.box((0, 1.50, 0.010), (0.60, 0.78, 0.020), CHROME, METAL); b.box((0, 1.50, 0.021), (0.56, 0.74, 0.003), (0.72, 0.80, 0.82), METAL, faces="Z", r=0.0)
    for x in (-6.4, -2.8):
        for s in (-1, 1): b.box((x + s * 0.215, 3.35, 0), (0.03, 0.10, 6.04), (0.90, 0.91, 0.91), METAL); b.box((x, 3.35, s * 3.015), (0.46, 0.10, 0.03), (0.90, 0.91, 0.91), METAL)
        [b.box((x, 3.325, z), (0.40, 0.035, 0.008), (0.92, 0.93, 0.93), METAL, r=0.0) for z in np.linspace(-2.8, 2.8, 15)]
    pipes(b, (-9.0, 3.4, 4.4), (0.0, 3.4, 4.4), (0.03, 0.02), ((0.90, 0.91, 0.90), (0.76, 0.56, 0.42)), 0.03, 2.4, reach=0.10)
    with at(b, (-4.5, 0, -0.4)): b.box((0, 0.004, 0), (0.30, 0.008, 0.30), CHROME, METAL, faces="xXYzZ", r=0.0); [b.box((-0.10 + k * 0.05, 0.0085, 0), (0.022, 0.001, 0.22), (0.06, 0.07, 0.07), PLAIN, faces="Y", r=0.0) for k in range(5)]
    b.box((-8.8, 1.2, 0), (0.03, 2.4, 1.56), (0.86, 0.94, 0.94), GLASS, faces="X"); [b.box((-8.80, 1.2, z), (0.05, 2.4, 0.05), CHROME, METAL) for z in (-0.78, 0.0, 0.78)]; [b.tube([(-8.76, 0.9, z), (-8.70, 0.9, z), (-8.70, 1.4, z), (-8.76, 1.4, z)], 0.012, CHROME, METAL, 7, 0.03) for z in (-0.10, 0.10)]


def service(b, rng):
    """Behind the tiles: flanges, taps, gauges, lamps in cages, drips."""
    for a, c in ((-5.6, 13.2), (20.4, 30.2), (52.4, 62.2)):
        for y, r, col in ((2.45, 0.16, (0.52, 0.70, 0.74)), (2.05, 0.10, (0.86, 0.66, 0.44)), (0.32, 0.12, (0.52, 0.70, 0.74))):
            for x in np.arange(a + 1.3, c, 2.9): joint(b, (x, y, -10.18), (1, 0, 0), r, col); 
            for x in np.arange(a + 0.6, c, 2.9): b.lathe((x - 0.02, y, -10.18), (1, 0, 0), [(0, r + 0.01), (0.04, r + 0.01)], OLD, METAL, 18, caps=False); b.box((x, y - r - 0.02 if y < 1 else y + r + 0.02, -10.30), (0.05, 0.05, 0.20), OLD, METAL)
        for x in np.arange(a + 2.2, c - 0.5, 4.3):
            b.lathe((x, 2.05, -10.18), (0, 0, 1), [(0.08, 0.05), (0.20, 0.03), (0.20, 0.09), (0.225, 0.09)], (0.70, 0.30, 0.24), METAL, 14); b.tube([(x + 0.5, 2.05, -10.10), (x + 0.5, 2.05, -9.98), (x + 0.5, 1.92, -9.96)], 0.012, (0.80, 0.68, 0.42), METAL, 7, 0.03); b.lathe((x + 0.5, 1.86, -9.99), (0, 0, 1), [(0, 0.065), (0.035, 0.065), (0.04, 0.055)], (0.80, 0.68, 0.42), METAL, 16); b.post((x + 0.5, 1.86, -9.96), (x + 0.5, 1.86, -9.952), 0.052, (0.97, 0.97, 0.94), PLAIN, n=16); b.box((x + 0.51, 1.875, -9.949), (0.005, 0.05, 0.002), RED, PLAIN, tilt=(0, 0, -0.6), r=0.0)
            b.box((x + 1.2, 1.35, -10.36), (0.42, 0.56, 0.16), (0.68, 0.70, 0.68), METAL); b.box((x + 1.2, 1.35, -10.275), (0.38, 0.52, 0.012), (0.72, 0.74, 0.72), METAL); b.tube([(x + 1.2, 1.62, -10.32), (x + 1.2, 1.88, -10.32)], 0.014, (0.80, 0.80, 0.78), METAL, 7)
        for x in range(int(a) + 2, int(c), 5):          # cages round the lamps
            for z in (-9.02, -8.90, -8.78): b.tube([(x - 0.64, 2.90, z), (x - 0.62, 2.79, z), (x + 0.62, 2.79, z), (x + 0.64, 2.90, z)], 0.005, OLD, METAL, 5, 0.03)
            for q in np.linspace(-0.5, 0.5, 6): b.tube([(x + q, 2.90, -9.04), (x + q, 2.79, -9.02), (x + q, 2.79, -8.78), (x + q, 2.90, -8.76)], 0.005, OLD, METAL, 5, 0.03)
            b.tube([(x + 0.7, 2.885, -8.9), (min(x + 4.3, c), 2.885, -8.9)], 0.012, (0.80, 0.80, 0.78), METAL, 6)
        cable(b, [(q, 2.72, -10.36) for q in np.arange(a, c + 0.1, 1.6)], 0.014, DARK, 0.05); cable(b, [(q, 2.68, -10.36) for q in np.arange(a, c + 0.1, 1.6)], 0.011, (0.46, 0.20, 0.18), 0.07)
        for x in np.arange(a + 1.0, c - 0.5, 2.6):
            b.lathe((x, 0.0, -9.0 + rng.uniform(-0.4, 0.6)), (0, 1, 0), [(0.004, 0.10), (0.006, 0.0)], (0.40, 0.42, 0.42), METAL, 12, caps=False) if False else None
    for a in (20.4, 52.4):                     # the wall you come in through, on this side
        for a0, a1, v0, v1 in ((0.0, 0.8, 0.0, 2.92), (2.4, 3.62, 0.0, 2.92), (0.8, 2.4, 2.2, 2.92)): b.box((a + (a0 + a1) / 2, (v0 + v1) / 2, -7.41), (a1 - a0, v1 - v0, 0.024), (0.70, 0.74, 0.73), BRICK, faces="zxXy", r=0.0)
    bucket_at = [(-4.9, -6.2, 0.4), (28.9, -8.0, 2.2), (60.6, -8.1, 1.2)]
    for x, z, t in bucket_at:
        with at(b, (x, 0, z), t): bucket(b)
    for i in range(2):
        x = 32.0 * i + 20.4; b.box((x + 9.2, 0.55, -8.3), (0.9, 1.1, 0.42), (0.62, 0.64, 0.64), METAL); [b.box((x + 9.2, 0.02 + k * 0.36, -8.3), (0.92, 0.02, 0.44), OLD, METAL) for k in range(4)]


def under(b, i):
    """The low way through: a rail, lamps in the wall."""
    x, y = 32.0 * i, DEEP[i]; z0, z1 = Z + 0.4, Z + 2.6; up, top, end = x + 26.0, x + 31.2, x + 35.2
    c = (0.88, 0.92, 0.91)                     # its own wall, over the back of the halls' (which are half out in the sun)
    for a0, a1, v0, v1 in ((15.6, 16.4, y, y + 2.45), (18.0, 24.0, y, y + 2.45), (16.4, 18.0, y + 2.1, y + 2.45), (32.0, 33.0, -0.02, 2.55), (34.6, 35.2, -0.02, 2.55), (33.0, 34.6, 2.25, 2.55)): b.box((x + (a0 + a1) / 2, (v0 + v1) / 2, z0 + 0.004), (a1 - a0, v1 - v0, 0.012), c, TILE, faces="ZxXy", r=0.0)
    for q, yy in ((19.0, y + 1.9), (24.0, y + 1.9), (33.8, 2.1)): b.lathe((x + q, yy, z1), (0, 0, -1), [(0, 0.20), (0.03, 0.20), (0.05, 0.185), (0.05, 0.165)], CHROME, METAL, 20, caps=False)
    b.tube([(x + 25.6, y + 0.95, z1 - 0.06), (up, y + 0.95, z1 - 0.06), (top, 0.95, z1 - 0.06), (top + 0.8, 0.95, z1 - 0.06)], 0.022, CHROME, METAL, 9, 0.08); n = 7
    for k in range(n): q = (k + 0.5) / n; b.tube([(up + (top - up) * q, y - y * q + 0.93, z1 - 0.06), (up + (top - up) * q, y - y * q + 0.86, z1 - 0.05), (up + (top - up) * q, y - y * q + 0.86, z1)], 0.010, CHROME, METAL, 6, 0.02)
    b.box((x + 24.0, y + 1.2, z1 - 0.004), (16.6, 0.10, 0.008), TEAL, TILE, faces="z", r=0.0); steps = max(1, round(-y / 0.2)); h = -y / steps; t = (top - up) / steps
    for k in range(steps): b.box((up + k * t + 0.03, y + (k + 1) * h + 0.002, (z0 + z1) / 2), (0.045, 0.008, z1 - z0 - 0.04), TEAL, TILE, faces="YxX", r=0.0)
    for k in range(3): fern(b, (x + 32.0 + k * 1.3, 0, z1 - 0.2), 300 + k + i * 7, 0.42, 6)


def deep(b, rng):
    """Out there: ribs, bolts, panes, and a sea floor a long way down."""
    b.here = move((0, -2.1, LANE), rot(0, math.pi / 2))
    for k in range(18):                    # the glass between the ribs
        a = np.linspace(0, math.pi, 13); d = np.stack([np.cos(a), np.sin(a), 0 * a], -1) * 2.34; z0, z1 = 20.18 + k * 3.8, 20.0 + (k + 1) * 3.8; z = np.array([0, 0, 1.0]); b.add(grid([d + z * z0, d + z * z1], [-d / 2.34, -d / 2.34], np.zeros((2, 13, 2)), 7, 3.6, (0.80, 0.92, 0.94), GLASS))
    for k in range(19):
        for q in np.linspace(0.12, math.pi - 0.12, 9): p = np.array([math.cos(q), math.sin(q), 0]); [b.post(p * 2.225 + [0, 0, 20.0 + k * 3.8 + e], p * 2.20 + [0, 0, 20.0 + k * 3.8 + e], 0.014, (0.70, 0.74, 0.75), METAL, n=7) for e in (0.04, 0.14)]
    b.here = np.eye(4)
    for k in range(26):                    # rocks, and weed as tall as houses
        x, z = rng.uniform(16, 108), rng.uniform(20, 66); h = rng.uniform(-30, -17); r = rng.uniform(3, 7); b.lump((x, -34, z), (r, h + 34, r * rng.uniform(0.7, 1.2)), (0.34, 0.48, 0.52), MOSS, 0.32, k, (10, 16))
        crown = Crown()
        for j in range(5): p = np.array([x + rng.normal(0, r * 0.4), h - 1.5, z + rng.normal(0, r * 0.4)]); a = rng.uniform(0, 3.1); s = rng.uniform(7, 13); crown.put(p, np.array([math.cos(a), 0, math.sin(a)]) * s * 0.32, np.array([rng.normal(0, 0.1), 1, rng.normal(0, 0.1)]) * s, (0, 1, 0), "blades", rng.uniform(0.2, 0.6), 1.0)
        crown.into(b)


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
            if abs(c[2] - 4.93) < 0.01 and abs(z[1] - 0.72) < 0.01: return True          # (towels)
            if kind == PLAIN and (min(z) < 0.021 and abs(c[1] - 1.65) < 0.01): return True
        if q[0] == "tri" and q[6] == LIT: return True
        if q[0] == "quad" and q[7] == TILE and abs(q[2][2] + 6.988) < 0.01: return True          # (painted sunlight)
        return False
    b.read(tape, skip, lambda c, k: [0.90, 0.92, 0.91] if k == SLAB and c[0] > 0.94 else c); main = b.now
    changing(b, rng); [hall(b, i, rng) for i in range(3)]; service(b, rng); [under(b, i) for i in range(2)]
    # what keeps the sun off the rooms behind (nobody sees this)
    k = b.k; b.k = 0.0
    for p, q in (((-9.4, 3.62, -5.4), (0, 3.7, 5.4)), ((-6.0, 3.05, -10.7), (13.5, 3.2, -7.42)), ((-6.0, 3.05, -7.5), (0, 3.2, -5.2)), ((20.2, 3.05, -10.7), (30.5, 3.2, -7.42)), ((52.2, 3.05, -10.7), (62.5, 3.2, -7.42)), ((15.2, 2.85, 7.42), (35.6, 2.95, 9.95)), ((47.2, 2.85, 7.42), (67.6, 2.95, 9.95)), ((15.2, -3.6, 9.9), (35.6, 2.9, 9.96)), ((47.2, -3.6, 9.9), (67.6, 2.9, 9.96)), ((14.9, -3.6, 7.42), (15.29, 2.9, 9.95)), ((46.9, -3.6, 7.42), (47.29, 2.9, 9.95)), ((78.0, -4.8, -12.2), (82.0, -2.0, -7.45))): b.span(p, q, (0.5, 0.5, 0.5), CONCRETE, r=0.0)
    b.k = k; b.boxed()
    # outside: trees by some of the windows (so the sun's not the same in any two), and the sky
    for x, z, k, h, w in ((9.8, 9.4, 1, 5.6, 1.9), (45.4, 9.6, 5, 6.2, 2.2), (37.4, 9.2, 9, 4.6, 1.5), (73.2, 9.5, 2, 5.8, 2.0), (81.8, 9.2, 7, 5.0, 1.8), (17.4, -9.2, 3, 5.4, 2.0), (69.6, -9.0, 6, 5.8, 2.1)): tree(b, (x, 2.9, z), k, h, w, 0.10, "slim" if k % 2 else "broad", 0.50, hue=0.4 + 0.05 * k, many=1.1)
    # the sea and what's in it has its own light
    sea = b.thing(main.name); sea.layer = 1; keep = []
    for p in main.patches:
        c = p.P.mean(0); (sea.patches if (c[2] > 10.0 and 7.9 < c[0] < 116.1) or (abs(c[0] - 87.0) < 2.7 and c[2] > 7.41) else keep).append(p)
    main.patches = keep; deep(b, rng); b.boxed()
    for p in sea.patches: p.thing = sea
    for x0, x1 in ((-1.0, 25.4), (31.0, 57.4), (63.0, 93.4)): outlook(b, main, [((x0, 10.9), (x1, 10.9), [(0, 3.35), (0, 6.0), (0.1, 9.0), (1.4, 13.0), (3.3, 16.0)]), ((x1, -11.2), (x0, -11.2), [(0, 3.1), (0, 6.0), (0.1, 9.0), (1.6, 13.0), (3.6, 16.0)])])
    for t in b.things:
        if t.name[0] == "m": t.layer = 1; t.at = [move((40.0, -3.0, 34.0))]          # (fish)
    stand = [(x, y, z) for i in range(3) for x in np.arange(X0[i] + 0.6, X0[i] + 4, 1.1) for z in (-5, -1.5, 2, 5.5) for y in (0.9, 1.6)] + [(x, DEEP[i] + 1.6, z) for i in range(3) for x in np.arange(X0[i] + 5, X1[i], 2.2) for z in (-5, 0, 5)] + [(x, 1.6, z) for i in range(3) for x in np.arange(X0[i] + 5, X1[i], 3) for z in (-4, 0, 4)] + [(X1[i] + 1 + d, 1.6, z) for i in range(2) for d in (0, 2) for z in (-5, 0, 5)] + [(x, 1.6, z) for x in (-8, -6, -4, -2) for z in (-3, 0, 3)] + [(x, 1.6, -9.0) for a, c in ((-5, 13), (21, 30), (53, 62)) for x in np.arange(a, c, 1.6)] + [(-4.0, 1.6, -6.4), (-1.5, 1.6, -8.5)] + [(32 * i + 16.4 + k * 1.5, max(DEEP[i], DEEP[i] - DEEP[i] * (k * 1.5 - 9.6) / 5.2 if k * 1.5 > 9.6 else DEEP[i]) + 1.6, 8.6) for i in range(2) for k in range(10)] + [(x, -1.4, LANE) for x in np.arange(12, 88, 4)] + [(87, 0.8, z) for z in (7, 10, 13)] + [(80, -3.4, -9 + k) for k in range(3)]
    hidden = [((x - 0.29, 3.37, -3.10), (x + 0.29, 3.43, 3.10)) for x in (-6.4, -2.8)] + [((-0.36, 3.36, -1.3), (-0.24, 4.2, 1.3))]          # (behind the changing room's lamps, and over its ceiling)
    return dict(shut=hidden, size=2048, dens=26, glow=3.2, up=1.6, near=3.0, stand=stand, samples=26, lit=lambda p: 1.6 if p.thing is sea else 5.0 if p.w * p.h < 0.5 else 0.8, sky=lambda L: (sun(L, SUN, 5.6, (1.0, 0.90, 0.72)), sky(L, (0.74, 0.87, 1.0), 2.5)), eyes=[((12.0, 2.2, 0.0), None, None)], look=((1.2, 1.7, 5.2), (14.0, 1.0, -3.0)))
