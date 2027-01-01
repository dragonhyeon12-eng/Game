"""17, 0:38: the station a minute late, wrecked, and as big as it felt. (scripts/places/late.gd)
Nothing's lit but by what comes down through the roof. The lamps in the train that fell, the signals, the trains going by, the clock, the last platform and one tube that's dying are pictures of their own: the game puts them on."""
from closing_ import *
from closing_ import grime, trodden, fringe, turned_, fine, tube_out, dangling, step, rough, T
from grow import blades, fern

X0, X1, T1, X2, Z0, Z1 = -46.0, 22.0, 64.0, 140.0, -44.0, 30.0; BED, LOW, HIGH, GAL, TOP, WIDE, EDGE, NORTH = -1.15, -12.0, 16.0, -4.0, 4.5, 7.6, 0.4, -10.6
FACE, R, CAB, FOOT, DOWN, STAIR = np.array([X2, 5.0, -2.0]), 5.5, np.array([90.0, -6.4, 20.0]), np.array([118.8, LOW, 4.0]), 0.5341, -10.6
TILE_, CONC, STONE_, GREEN_, YELL, RUSTY, DARKB = (np.array(c) for c in ((0.80, 0.78, 0.73), (0.50, 0.49, 0.48), (0.60, 0.58, 0.55), (0.50, 0.62, 0.56), (0.86, 0.68, 0.28), (0.33, 0.215, 0.145), (0.40, 0.38, 0.37)))
HOLES = {(4, 1), (5, 1), (5, 0), (4, 0), (5, 2), (2, 5), (7, 6)}; PILLARS_ = [(74.0, -26.0), (74.0, 13.0), (91.0, -29.0), (108.0, 13.6), (108.0, -27.0), (125.0, -28.0), (125.0, 14.0), (108.0, -4.6)]
WALK = [[(-12, 3.4), (-16, 3.4), (-20.6, 2.4)], [(-20.6, 2.6), (-10, 3.0), (6, 2.6), (17.8, 1.8), (21.6, 1.7), (21.7, -1.8), (68.6, -1.8)], [(70, -1.8), (86, -2.0), (93, -0.4), (99.6, 1.2), (102, 2.2), (102.4, 10), (102.2, 20), (92, 20)], [(101, 20), (103.4, 10), (104, 3.4), (109, 3.4), (116, 4), (119.6, 4), (132, 4), (136.4, 7), (138.4, 10), (141.2, 10), (145, 8), (145.2, 1), (144.8, -1.6)], [(145.4, 2), (146.4, 5.6), (150, 6), (160.6, 6), (163, 4.4), (175, 2.4), (186, 1.6)]]
def h3(x, y): v = math.sin(x * 127.1 + y * 311.7) * 43758.5453; return v - math.floor(v)
def off(x, z):                               # how far from where you'd walk
    best = 1e9; p = np.array([x, z], float)
    for l in WALK:
        for a, c in zip(l, l[1:]): a, c = np.array(a, float), np.array(c, float); t = np.clip((p - a) @ (c - a) / max((c - a) @ (c - a), 1e-9), 0, 1); best = min(best, np.linalg.norm(p - a - (c - a) * t))
    return best
def part_of(c):
    """The same as in late.gd: the game only draws the parts you can see into."""
    x, y, z = c
    if x < X1 + 0.25: return "plat"
    if x < T1 - 0.25: return "tun"
    if x < X2 + 0.3: return ""
    return "clock" if x < 147.75 and y > GAL - 0.45 else "end"
def tipped(p, yaw, pitch, roll=0.0): q = rot(0, yaw, 0) @ rot(0, 0, pitch) @ rot(roll, 0, 0); return move(np.asarray(p, float) + q @ np.array([7.85, 0, 0]), q)
C1, C2 = tipped((70.35, BED + 0.04, -1.75), -0.013, -0.2965), tipped((86.1, -5.86, -1.95), -0.245, -0.3965); C3 = move((98.0, LOW + 1.42, -21.0), rot(0, 0.62, 0) @ rot(1.45, 0, 0)); LANDED = move(FOOT, rot(0, 0, DOWN))


def bits_of(b, c, r, n, rng, kinds="abc", tint=CONC):
    """What came down, in the order it came: big flat pieces, then blocks, then what's left of it."""
    c = np.asarray(c, float)
    for i in range(n):
        a, q = rng.uniform(0, 6.28), r * math.sqrt(rng.uniform(0, 1)); p = c + [math.cos(a) * q, 0.30 * max(0, 1 - q / r) * rng.uniform(0, 1.4), math.sin(a) * q]; big = (1.6 - q / r) * rng.uniform(0.5, 1.25)
        if off(p[0], p[2]) < 0.75 + big * 0.35 and -13 < p[1] < 0.5 and not (70 < p[0] < 88): continue
        k = rng.random()
        if k < 0.40: shard(b, p, a * 3, 0.22 * big + 0.12, 0.05 + 0.09 * big, T(tint * rng.uniform(1.0, 1.35)), CONCRETE, int(rng.integers(0, 9999)), (rng.normal(0, 0.28), rng.normal(0, 0.28)))
        elif k < 0.62: b.put("chunk", p, a * 2, (rng.normal(0, 0.3), rng.normal(0, 0.3)), rng.uniform(0.6, 1.5) * big, tint=T(tint * 1.25))
        elif k < 0.80: b.put(("brick1", "brick2")[i % 2], p, a * 3, (rng.normal(0, 0.4), rng.normal(0, 0.4)), 1.0, tint=(0.62, 0.55, 0.52))
        else: b.put(("crumbs", "pebbles")[i % 2], p * [1, 0, 1] + [0, c[1], 0], a, big=rng.uniform(1.0, 2.2), tint=T(tint * 1.2))


def iron(b, p, d, n, rng, l=0.9):
    """Ends of the iron that was in it."""
    for _ in range(n): q = np.asarray(p, float) + rng.normal(0, 0.25, 3) * [1, 0.2, 1]; w = np.cumsum([np.asarray(d, float) * l * rng.uniform(0.2, 0.5) + rng.normal(0, 0.12, 3) for _ in range(4)], axis=0); b.tube(np.concatenate([[q], q + w]), 0.011, T(RUSTY), METAL, 5)


def ragged(b, a, c, into, y0, y1, rng, deep=0.7, col=CONC):
    """The edge of a hole in a slab: a to c along it, `into` the hole. Broken concrete, below and on its side, and bars."""
    a, c, into = (np.asarray(q, float) for q in (a, c, into)); L = np.linalg.norm(c - a); n = max(6, int(L / 0.35)); t = np.linspace(0, 1, n + 1); d = deep * np.clip(0.18 + 0.30 * np.abs(rng.normal(0, 1, n + 1)) + 0.25 * np.sin(t * L * 1.3 + rng.uniform(0, 6)), 0.04, 1.2); e = np.clip(d * rng.uniform(0.4, 0.9, n + 1), 0.02, None); pt = lambda q, y: a + (c - a) * t[:, None] + into * np.broadcast_to(q, n + 1)[:, None] + np.array([0, 1.0, 0]) * y
    g = grid(np.stack([pt(-0.03, y0), pt(d, y0 + 0.02)]), None, np.stack([np.stack([t * L, 0 * t], -1), np.stack([t * L, d], -1)]), L, deep, T(col * 0.95), CONCRETE); b.add(turned_(g, (0, -1, 0))); g = grid(np.stack([pt(d, y0 + 0.02), pt(e, y1)]), None, np.stack([np.stack([t * L, 0 * t], -1), np.stack([t * L, 0 * t + y1 - y0], -1)]), L, y1 - y0, T(col * 0.8), CONCRETE); b.add(turned_(g, into + [0, -0.3, 0]))
    for i in range(1, n, 3): iron(b, pt(d * 0.8, y0 + 0.1 + 0.2 * rng.random())[i], into * 0.9 + [0, -0.55, 0], 1, rng, 1.1)


# ---------------------------------------------------------------- other people's things

BAGS = [("suitcase", 0.34, 0.24, 0.49), ("case_green", 0.38, 0.26, 0.53), ("case_red", 0.22, 0.20, 0.33), ("holdall", 0.30, 0.26, 0.30), ("trunk", 0.50, 0.38, 0.47)]
def bag(b, p, turn, rng, which=None, over=0.12):
    """Somebody's: standing where they stood. Now and then it's gone over, or there's another on top."""
    n, w, d, h = BAGS[int(rng.choice(5, p=[0.32, 0.26, 0.18, 0.16, 0.08])) if which is None else which]; p = np.asarray(p, float); t = T(np.array((0.95, 0.93, 0.90)) * rng.uniform(0.75, 1.05))
    if rng.random() < over and n in ("suitcase", "case_green", "case_red"): b.put(n, p + [0, 0.11, 0], turn, (math.pi / 2, 0), tint=t); b.solid(p - [w, 0, w], p + [w, 0.24, w]); return
    b.put(n, p, turn, (0, 0), tint=t); m = max(w, d) if abs(math.sin(turn * 2)) > 0.5 else None; X, Z = (m * 0.85, m * 0.85) if m else (w, d) if abs(math.cos(turn)) > 0.7 else (d, w); b.solid(p - [X, 0, Z], p + [X, h, Z])
    k = rng.random()
    if n == "trunk" and k < 0.6: b.put(["hat_box", "case_red"][int(k < 0.3)], p + [0.05, 0.472, 0], turn + rng.normal(0, 0.3), tint=t)
    elif k < 0.10: b.put("umbrella", p + [math.cos(turn) * (w + 0.05), 0, -math.sin(turn) * (w + 0.05)], turn, (0.10, 0.12), tint=t)
    elif k < 0.16: b.put("paper_bag", p + [math.sin(turn) * 0.34, 0, math.cos(turn) * 0.34], turn + 0.5, tint=(0.72, 0.66, 0.56))
    elif k < 0.21: b.put("newspaper", p + [math.sin(turn) * 0.42, 0.005, math.cos(turn) * 0.42], turn + rng.normal(0, 0.8), tint=(0.70, 0.67, 0.60))


def queue(b, pts, y, rng, every=0.95, most=99, face=None):
    """They're still in line."""
    pts = [np.array([q[0], y, q[1]], float) for q in pts]; far = np.cumsum([0] + [np.linalg.norm(c - a) for a, c in zip(pts, pts[1:])]); s = 0.3; n = 0
    while s < far[-1] and n < most:
        i = int(np.searchsorted(far, s, side="right")) - 1; i = min(i, len(pts) - 2); d = unit(pts[i + 1] - pts[i]); p = pts[i] + d * (s - far[i]) + np.array([-d[2], 0, d[0]]) * rng.normal(0, 0.13); s += every * rng.uniform(0.75, 1.35); n += 1
        if off(p[0], p[2]) < 0.85 or rng.random() < 0.06: continue
        bag(b, p, (math.atan2(d[0], d[2]) if face is None else face) + rng.normal(0, 0.22), rng)


# ---------------------------------------------------------------- the platform, and the tunnel

def lines_of(b, r):
    """The rails and what they lie on, everywhere."""
    def row(x0, x1, z, y=0.0, seed=0, gone=()):
        n = int(round((x1 - x0) / 3.6))
        for k in range(n):
            if k in gone: continue
            b.put("track", (x0 + 1.8 + k * 3.6, y - 0.88, z), math.pi * ((k + seed) % 2), tint=(0.80 + 0.10 * h3(k, z),) * 3)
    row(X0 - 32.4, 69.2, -1.55); row(X0, 57.0, -6.45, 0.0, 1); row(X1, X2 + 14.0, NORTH, 0.0, 1); row(140.6, 239.0, -1.55, LOW); st = (0.36, 0.34, 0.325); n = lambda: len(b.things) + int(r.integers(99))
    bed(b, X0 - 32, T1, [(0.0, -1.12), (-0.35, -1.10), (-0.5, -1.068), (-2.6, -1.068), (-3.2, -1.14), (-4.0, -1.20)], st, seed=n()); bed(b, X0, T1, [(-4.3, -1.20), (-4.8, -1.14), (-5.4, -1.068), (-7.5, -1.068), (-8.0, -1.12)], st, seed=n()); bed(b, X1, T1, [(-8.2, -1.12), (-9.2, -1.10), (-9.6, -1.068), (-11.6, -1.068), (-12.6, -1.10)], st, seed=n()); bed(b, T1, X2 + 14, [(-8.52, -1.12), (-9.3, -1.10), (-9.6, -1.068), (-11.6, -1.068), (-12.40, -1.10)], st, seed=n()); bed(b, X2 + 0.3, 239.0, [(0.0, LOW - 1.12), (-0.5, LOW - 1.068), (-2.6, LOW - 1.068), (-3.6, LOW - 1.12)], (0.50, 0.47, 0.45), seed=n())
    b.span((X0, BED - 0.30, -4.32), (T1, BED - 0.16, -3.98), T(CONC * 0.55), CONCRETE, "Y"); b.span((X1, BED - 0.12, -8.6), (T1, BED + 0.02, -7.95), T(CONC * 0.6), CONCRETE, "YzZ"); [b.box((x, BED - 0.10, z), (3.78, 0.16, 0.05), T(CONC * r.uniform(0.7, 0.85)), CONCRETE, r=0.004) for x in np.arange(X1 + 1.9, T1, 3.8) for z in (-3.97, -4.33)]          # (a drain between the two)
    # where the south line stops: rails out over nothing, bent down
    for z in (-2.27, -0.83):
        b.tube([(67.6, BED + 0.20, z), (69.8, BED + 0.20, z), (71.3, BED + 0.02 - 0.3 * (z > -1), z - 0.10), (72.5, BED - 0.85 - 0.8 * (z > -1), z - 0.30 + 0.9 * (z > -1)), (73.0, BED - 1.75 - 0.9 * (z > -1), z - 0.55 + 1.3 * (z > -1))], 0.045, T(RUSTY), METAL, 6, 0.3)
    for i in range(5): b.box((69.7 + i * 0.75, BED + 0.04 - 0.17 * i ** 1.6, -1.55 + r.normal(0, 0.25)), (0.24, 0.13, 2.2), (0.26, 0.22, 0.19), BOARD, r.normal(0, 0.25), tilt=(r.normal(0, 0.15), 0, -0.15 * i)) if i != 2 else None


def tunnels(b, r):
    c = np.array((0.34, 0.33, 0.33))
    # west of the platform: where your train went
    for z, f in ((0.15, "z"), (-4.15, "Z")): b.span((X0 - 34, BED, z - 0.15), (X0 - 0.3, 3.5, z + 0.15), T(DARKB * 0.8), BRICK, f)
    b.span((X0 - 34, 3.5, -4.3), (X0 - 0.3, 3.7, 0.3), T(CONC * 0.7), CONCRETE, "y"); b.span((X0 - 34.2, BED, -4.3), (X0 - 34, 3.7, 0.3), BLACK, PLAIN, "X")
    for i in range(8):
        x = X0 - 2.0 - i * 4.0; [b.box((x, 1.2, z), (0.34, 4.7, 0.16), T(c), CONCRETE, faces="xXzZ") for z in (-0.08, -3.92)]; b.box((x, 3.42, -2.0), (0.34, 0.16, 4.0), T(c), CONCRETE, faces="xXy")
    # east: along the line you walk, and the one that's still going
    for i in range(11):
        x = X1 + 2.4 + i * 3.8 + r.normal(0, 0.1); b.solid((x - 0.18, BED, -0.22), (x + 0.18, 3.4, 0.0)); b.box((x, 1.25, -0.10), (0.34, 4.8, 0.20), T(c), CONCRETE, faces="xXzZ"); b.box((x, 3.38, -3.9), (0.34, 0.24, 7.8), T(c), CONCRETE, faces="xXyzZ"); b.box((x + 1.2, 1.25, -12.50), (0.34, 4.8, 0.20), T(c), CONCRETE, faces="xXzZ"); b.box((x + 1.2, 3.38, -10.4), (0.34, 0.24, 4.2), T(c), CONCRETE, faces="xXy")
    for k, (y, q, col) in enumerate(((0.75, 0.024, (0.10, 0.10, 0.11)), (0.93, 0.036, (0.13, 0.12, 0.12)), (1.12, 0.020, (0.24, 0.10, 0.08)), (2.75, 0.030, (0.10, 0.10, 0.11)))):
        pts = [(X1 + 0.6 + i * 3.8 + 0.0, y, -0.24) for i in range(12)]; k == 2 and pts.__setitem__(5, (pts[5][0], 0.15, -0.55)); cable(b, pts, q, col, 0.05 + 0.03 * k, 5, 5); cable(b, [(p[0], p[1], -12.36) for p in pts], q, col, 0.05, 4, 3)
    for i in range(11): b.box((X1 + 0.6 + i * 3.8, 0.93, -0.16), (0.05, 0.62, 0.16), T(RUSTY * 1.1), METAL, faces="xXyYz")
    for x, k in ((X1 + 6.3, 0), (X1 + 17.7, 1), (X1 + 29.1, 0), (T1 - 2.4, 1)):          # lamps on the wall, out; and one signal
        with at(b, (x, 2.35, -0.20), math.pi): b.put("bulkhead", tint=(0.72, 0.70, 0.66))
        b.tube([(x + 0.05, 2.55, -0.05), (x + 0.05, 3.3, -0.05)], 0.012, STEEL_, METAL, 5)
    b.put("signal", (43.6, BED + 0.05, -0.62), -math.pi / 2, tint=(0.62, 0.62, 0.60)); b.solid((43.4, BED, -0.85), (43.8, 1.6, -0.3))
    b.put("buffer_stop", (54.9, BED, -6.45), -math.pi / 2, tint=(0.85, 0.85, 0.85)); b.solid((54.6, BED, -7.7), (56.2, 0.2, -5.2))
    for x in (30.0, 41.0, 52.0): b.box((x, 0.0, 0.012), (1.52, 2.3, 0.03), T(CONC * 0.8), CONCRETE, faces="z"); b.span((x - 0.72, BED, -0.03), (x + 0.72, 1.10, -0.005), (0.012, 0.012, 0.013), PLAIN, "z")          # somewhere to stand while one goes by
    for i in range(34):                       # along the bottom of it
        x, z = r.uniform(X1 + 1, T1 - 1), r.choice([r.uniform(-0.55, -0.2), r.uniform(-3.7, -3.2), r.uniform(-7.7, -4.6)])
        if off(x, z) < 0.6: continue
        k = i % 5; b.put(("chunk", "newspaper", "brick1", "crumbs", "can_a" if False else "pebbles")[k], (x, BED + 0.05, z), r.uniform(0, 6), big=1.0 if k == 1 else r.uniform(0.6, 1.2), tint=(0.62, 0.60, 0.56))
    for x in (27.0, 38.5, 49.7): b.put("drain", (x, BED + 0.075, -3.95), 0.1, tint=(0.5, 0.5, 0.5))
    fringe(b, 0, X1 + 0.25, -3.90, 0.0, BED + 0.02, 3.5, 0.34, TILE_ * 0.85, r, 0.62, "lrt", BRICK, False)


def platform_(b, r):
    """Where it puts you down. It's been a good deal longer than a minute."""
    up = lambda i, j: h3b(i * 3.7, j * 5.3) > 0.30
    for i in range(22):                       # the holes in its ceiling
        for j in range(5):
            if up(i, j): continue
            x0, z0 = X0 + i * 3.09, -8.0 + j * 3.15; xc, zc = x0 + 1.545, z0 + 1.575
            for dx, dz in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                if not (0 <= i + dx < 22 and 0 <= j + dz < 5) or not up(i + dx, j + dz): continue
                a = np.array([xc + dx * 1.545, 0, zc + dz * 1.575]); s = np.array([abs(dz) * 1.545, 0, abs(dx) * 1.575]); ragged(b, a - s, a + s, (-dx, 0, -dz), TOP, TOP + 0.2, r, 0.42, CONC * 1.12)
            for k in range(int(r.integers(1, 4))): dangling(b, (xc + r.normal(0, 0.8), TOP + 1.2, zc + r.normal(0, 0.8)), r.uniform(1.4, 3.0), r.integers(1e6), 0.009)
            if zc > 0.6 and zc < 7.2 and r.random() < 0.75: bits_of(b, (xc, 0.0, zc), 1.25, int(r.integers(7, 16)), r)
            elif zc < -4.4 and r.random() < 0.7: bits_of(b, (xc, BED + 0.08, zc), 1.4, 14, r)
    for x0, x1, z in ((-45.0, -33.0, 6.95), (-31.5, -24.0, 6.95), (-7.6, 1.0, 6.95), (4.0, 18.0, 6.95)):          # a duct along the back, in lengths; two pipes; what's left of the sprinklers
        t = 0.05 if x0 in (-31.5, 4.0) else 0.0
        with at(b, (x0, TOP - 0.44, z), 0.0, (0.0, -t)): duct(b, (0, 0, 0), (x1 - x0, 0, 0), 0.55, 0.34, (0.56, 0.53, 0.44), 1.5)
    pipes(b, (X0, TOP, 3.7), (X1, TOP, 3.7), (0.026, 0.020, 0.030), ((0.42, 0.41, 0.40), (0.42, 0.24, 0.16), (0.40, 0.40, 0.40)), 0.03, 3.0, reach=0.40); pipes(b, (X0, TOP, 2.6), (-14.0, TOP, 2.6), (0.032,), ((0.42, 0.14, 0.11),), 0.02, 3.4, reach=0.40)
    for i in range(14):                       # lamps: out; hanging by one end; on the floor; and one that's going
        for z in (1.75, 5.6):
            x = X0 + 2.6 + i * 4.6; q = h3(i * 2.3, z); jx = int((x - X0) / 3.09); jz = int((z + 8.0) / 3.15)
            if abs(x - TUBE[0]) < 2.4 and z == 5.6:
                if abs(x - TUBE[0]) < 0.01 or i == IT: tubes_at(b, (TUBE[0], TOP - 0.094, z), True)
                continue
            if not up(min(jx, 21), min(jz, 4)): 
                if q < 0.5 and off(x, z) > 1.8: b.put("strip", (x, 0.12, z), q * 9, (0.0, 0.06), tint=(0.66, 0.66, 0.64)); b.solid((x - 0.6, 0, z - 0.6), (x + 0.6, 0.25, z + 0.6))
                continue
            if q < 0.24: b.put("strip", (x, TOP - 0.62, z), 0.05, (0.0, 0.30 * (1 if i % 2 else -1)), tint=(0.70, 0.70, 0.68)); dangling(b, (x + (1.4 if i % 2 else -1.4), TOP, z), 1.3, i * 7 + 3, 0.007)
            else: tubes_at(b, (x, TOP - 0.094, z), (round(x, 1), z) in LEFT)
    for i, x in enumerate((-37.0, -28.2, -13.3, -2.7, 8.0)):
        for u in (-1, 1):
            for v in (-1, 1): b.put("corner", (x + u * 0.28, 0, 4.9 + v * 0.28), 0.0, big=(u, 1, v), tint=(0.62, 0.60, 0.52)) if (i + u + 2 * v) % 4 else None
        if i % 2: b.put("callbox", (x, 1.52, 4.62), math.pi, tint=(0.8, 0.8, 0.8))
        else: b.put("map_case", (x, 1.75, 4.61), math.pi, (0, 0.06 * (i - 1)), big=(0.40, 0.7, 1.0), tint=(0.75, 0.74, 0.70))
    W = WIDE; f = math.pi
    for x in (-42.5, -34.6, -20.2, -4.0, 6.4, 17.2): b.put("vent", (x, 3.35, W), f, (0, 0.10 * (h3(x, 1) - 0.5)), tint=(0.68, 0.66, 0.62))
    for x, n, y, q in ((-30.0, "phone", 1.35, 1), (-23.4, "map_case", 1.78, 1), (-0.8, "hose", 1.30, 1), (0.2, "extinguisher", 0.62, 1), (9.0, "map_case", 1.62, 1), (15.8, "cabinet", 1.30, 1)): b.put(n, (x, y, W), f, (0, {9.0: 0.13}.get(x, 0.0)), tint=(0.80, 0.79, 0.75))
    b.solid((15.4, 0.8, W - 0.35), (16.2, 1.9, W)); b.solid((-30.4, 0.9, W - 0.45), (-29.6, 1.9, W)); b.put("nameboard", (-36.6, 2.55, W - 0.01), f, tint=(0.80, 0.78, 0.72)); b.put("nameboard", (5.0, 2.40, W - 0.04), f, (0.0, 0.17), tint=(0.80, 0.78, 0.72))
    b.put("vending", (-16.2, 0, W - 0.42), f + 0.06, tint=(0.70, 0.68, 0.66)); b.solid((-16.8, 0, W - 0.85), (-15.6, 1.95, W)); b.put("vending", (-17.6, 0.40, W - 1.45), 2.0, (-math.pi / 2, 0), tint=(0.62, 0.62, 0.64)); b.solid((-18.7, 0, W - 2.4), (-16.6, 0.85, W - 0.5))
    for x, t in ((-40.0, 0.2), (3.7, 1.2), (14.4, 0.4)): b.put("bin", (x, 0, 7.10), t, (0, 0.03), tint=(0.75, 0.75, 0.75)); b.solid((x - 0.24, 0, 6.86), (x + 0.24, 0.82, 7.34))
    b.put("bin", (-25.0, 0.22, 5.9), 0.7, (math.pi / 2, 0.4), tint=(0.7, 0.7, 0.7)); b.solid((-25.6, 0, 5.5), (-24.4, 0.45, 6.5))
    b.put("hanging_sign", (-24.6, 3.02, 3.4), math.pi / 2, tint=(0.75, 0.74, 0.70)); b.put("hanging_sign", (2.6, 2.72, 3.4), math.pi / 2, (0.0, 0.20), tint=(0.75, 0.74, 0.70)); dangling(b, (2.6, TOP, 4.2), 1.1, 77)
    for x in np.arange(X0 + 1.3, 18.5, 2.6):          # the gates along the edge: a post here and there
        q = h3(x, 5.0); 
        if q < 0.42: b.put("gate_post", (x, 0, 0.17), 0.0, (0.14 * (q - 0.2), 0.3 * (q - 0.2)), tint=(0.72, 0.71, 0.66))
        if q < 0.16: b.put("gate_leaf", (x + 0.40, 0, 0.17), 0.0, (0.0, 0.0), tint=(0.75, 0.75, 0.72))
    for x, z, t in ((-34.4, 1.3, 0.6), (7.4, 1.9, 2.2)): b.put("gate_leaf", (x, 0.05, z), t, (math.pi / 2, 0), tint=(0.7, 0.7, 0.7)) if off(x, z) > 0.8 else None
    # where they stood: a line at each door, and round the walls
    for x, n in ((-42.2, 4), (-36.8, 6), (-31.6, 5), (-26.2, 3), (-9.0, 4), (-5.4, 5), (0.0, 7), (5.4, 5), (10.6, 6), (15.0, 4)): queue(b, [(x, 0.95), (x + r.normal(0, 0.25), 6.4)], 0.0, r, 0.92, n)
    for x in (-38.6, -29.0, -8.2, -1.6, 11.0): bag(b, (x, 0, 6.9), r.normal(0, 0.3), r)
    litter(b, (X0 + 0.5, 0.6, 18.8, 7.3), 0.0, 90, r, [], 0.05)
    for x in range(-44, 18, 3): x += r.uniform(-1, 1); b.put(("chunk", "crumbs", "brick2")[int(r.integers(3))], (x, BED + 0.10, r.uniform(-7.6, -0.4)), r.uniform(0, 6), tint=(0.66, 0.64, 0.60))
    # the stairs up: full of what was over them
    for i in range(26): x, k = r.uniform(-1.7, 1.7), r.uniform(0, 1) ** 1.4; shard(b, (STAIR + x, 0.05 + k * 1.7 + r.uniform(0, 0.25), WIDE + 0.25 + k * 2.7), r.uniform(0, 6), r.uniform(0.16, 0.45), r.uniform(0.06, 0.16), T(CONC * r.uniform(1.0, 1.3)), CONCRETE, int(r.integers(0, 9999)), (r.normal(0, 0.35), r.normal(0, 0.35)))
    bits_of(b, (STAIR, 0.0, WIDE - 0.4), 1.3, 14, r); iron(b, (STAIR + 0.8, 3.3, WIDE + 0.8), (0, -0.7, -0.5), 5, r); iron(b, (STAIR - 1.1, 3.4, WIDE + 1.0), (0, -0.7, -0.5), 4, r); b.solid((STAIR - 2.0, 0.0, WIDE + 0.6), (STAIR + 2.0, 3.4, WIDE + 1.2))
    # the far side: it's come down altogether
    for x in np.arange(X0 + 2, X1 - 1, 3.2): bits_of(b, (x + r.normal(0, 0.6), BED + 0.05, -7.2), 1.5, 9, r)
    for i in range(9): x = r.uniform(X0 + 3, X1 - 3); b.box((x, BED + 0.9 + r.uniform(0, 0.7), -7.0 + r.normal(0, 0.3)), (r.uniform(2.0, 3.0), 0.20, r.uniform(1.6, 2.8)), T(CONC * r.uniform(0.95, 1.2)), CONCRETE, r.normal(0, 0.25), tilt=(r.uniform(0.5, 1.0), 0, r.normal(0, 0.2)))
    for s in (0.0,): fringe(b, 2, WIDE + 0.15, STAIR - 2.0, STAIR + 2.0, 0.0, 3.5, 0.28, TILE_ * 0.92, r, 0.34, "lrt")


def h3b(x, y): v = math.sin(x * 12.9898 + y * 78.233) * 43758.5453; return v - math.floor(v)          # (replaced by the game's own: see late())
TUBE, IT = (-13.8, 5.6), 7
LEFT = {(-38.8, 5.6), (-29.6, 1.75), (-11.2, 5.6), (11.8, 1.75)}          # four on the platform that still work, three in the hall, two in the tunnel
HIGH_ON, BULK_ON = ((68.2, 2.0), (102.0, 19.0), (118.9, -26.0)), (X1 + 17.7, T1 - 2.4)
def tubes_at(b, p, on):
    with at(b, p): b.put("strip", tint=(0.74, 0.73, 0.70)); [b.tube([(-1.50, -0.022, z), (1.50, -0.022, z)], 0.019, (0.80, 1.0, 0.86) if on else (0.40, 0.40, 0.39), LIT if on else PLAIN, 7) for z in (-0.055, 0.055)]


# ---------------------------------------------------------------- the hall

def hall_(b, r):
    b.k = 0.6
    for i in range(9):                        # the edges of what's left of the roof
        for j in range(8):
            if (i, j) not in HOLES: continue
            x0, z0 = T1 + i * 8.45, Z0 + j * 9.25; xc, zc = x0 + 4.225, z0 + 4.625
            for dx, dz in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                if (i + dx, j + dz) in HOLES or not (0 <= i + dx < 9 and 0 <= j + dz < 8): continue
                a = np.array([xc + dx * 4.225, 0, zc + dz * 4.625]); s = np.array([abs(dz) * 4.225, 0, abs(dx) * 4.625]); ragged(b, a - s, a + s, (-dx, 0, -dz), HIGH, HIGH + 0.4, r, 1.3, CONC * 0.95)
            for _ in range(3): dangling(b, (xc + r.normal(0, 2), HIGH - 1.4, zc + r.normal(0, 2)), r.uniform(3, 9), r.integers(1e6), 0.022)
    b.k = 1.0
    for a, c, y in (((T1 + 25.0, -30), (T1 + 33.0, -24), 13.6), ((T1 + 41.5, -40), (T1 + 45.0, -27.0), 12.2), ((T1 + 20.0, 6.0), (T1 + 26.5, 3.0), 13.4)):          # beams that let go at one end
        a, c = np.array([a[0], HIGH - 0.6, a[1]], float), np.array([c[0], y - 6.0, c[1]], float); d = c - a; l = np.linalg.norm(d); t = math.atan2(-d[2], d[0]); p = math.asin(d[1] / l)
        for o, w, h in (((0, 0.22, 0), 0.34, 0.045), ((0, -0.22, 0), 0.34, 0.045), ((0, 0, 0), 0.03, 0.44)):
            with at(b, (a + c) / 2, t, (0, p)): b.box(o, (l, h, w), T(RUSTY * 1.2), METAL)
        cable(b, [c, c + [0.3, -2.6, 0.2]], 0.02, BLACK, 0.0)
    for i in range(5):                        # what the light was in
        for z in (-26.0, 2.0, 19.0):
            if i == 2 and z < 0 or i == 3 and z == 19.0: continue
            t = 0.0 if (i + int(z)) % 4 else 0.10; b.put("long_fitting", (T1 + 4.2 + i * 16.9, HIGH - 3.0, z), 0.0, (0, t), tint=(0.62, 0.61, 0.57))
    b.put("long_fitting", (128.0, LOW + 1.4, 21.4), 0.5, (0.0, 0.26), tint=(0.62, 0.61, 0.57)); bits_of(b, (127.0, LOW, 21.0), 3.0, 26, r)
    for pts, q, s in (((( 74, 9, 13), (91, 8, -3), (108, 11, -4.6)), 0.030, 2.6), (((108, 10, 13.6), (125, 11.5, 14.0), (139.8, 9, 16.0)), 0.034, 3.4), (((64.2, 11, 9), (74, 12, 13), (90, 13, 29.8)), 0.026, 2.0), (((91, 7, -29), (108, 9, -27), (125, 7.4, -28)), 0.034, 4.2), (((74, 12, -26), (74, 11, 13)), 0.024, 3.6)): cable(b, pts, q, (0.05, 0.05, 0.055), s, 5, 12)
    # pipes and ducts on the walls: the same ones, for somebody bigger
    for z, y in ((Z1 - 0.02, 1.8),): pipes(b, (T1, y, z), (X2, y, z), (0.26, 0.15, 0.10), ((0.46, 0.43, 0.34), (0.40, 0.235, 0.16), (0.30, 0.38, 0.36)), 0.14, 6.0, down=(0, 0, -1), reach=0.35, n=12)
    pipes(b, (X2 - 5.4, HIGH, Z1 - 1.4), (X2 - 5.4, HIGH - 14, Z1 - 1.4), (0.22, 0.12), ((0.46, 0.43, 0.34), (0.30, 0.38, 0.36)), 0.1, 5.0, down=(0, 0, 1), reach=0.6, n=10); duct(b, (T1 + 0.3, 10.4, Z0 + 2.0), (104.0, 10.4, Z0 + 2.0), 2.4, 1.5, (0.47, 0.44, 0.35), 5.0)
    for i, (x, z, t, s, y) in enumerate(((78.0, Z1, 1.0, 5.0, 4.4), (104.0, Z1, 1.0, 4.0, 6.0), (128.0, Z1, 1.0, 5.0, -2.2), (72.0, Z0, 0.0, 5.0, 3.0), (124.0, Z0, 0.0, 6.0, 5.0), (T1, 20.0, 0.5, 5.0, 9.0), (T1, -30.0, 0.5, 5.0, 2.0))): b.put("vent", (x, y, z), t * math.pi, (0, 0.05 * (i % 3 - 1)), big=(s, s, 2.0), tint=(0.60, 0.58, 0.53))
    for x, z, t, y, q in ((112.0, Z1 - 0.05, 1.0, -1.0, 0.0), (T1 + 0.06, 17.0, 0.5, -3.0, 0.06), (92.0, Z0 + 0.05, 0.0, -4.2, -0.05)): b.put("nameboard", (x, y, z), t * math.pi, (0, q), big=(4.6, 4.6, 3.0), tint=(0.72, 0.70, 0.64))
    for x, z, y, t, q in ((96.0, 3.0, 9.4, math.pi / 2, 0.0), (117.0, 9.0, 8.6, math.pi / 2, 0.13), (82.0, -20.0, 9.8, math.pi / 2, 0.0)): b.put("hanging_sign", (x, y, z), t, (0, q), big=(4.2, 4.2, 3.0), tint=(0.70, 0.69, 0.64)); [b.tube([(x, y + 4.4, z + s * 3.2), (x, HIGH, z + s * 3.2)], 0.03, STEEL_, METAL, 5) for s in (-1, 1)]
    for i, (x, z) in enumerate(PILLARS_):          # on the pillars: brass at the corners, a telephone nobody could reach, posters
        for u in (-1, 1):
            for v in (-1, 1): b.put("corner", (x + u * 1.1, LOW - 0.35, z + v * 1.1), 0.0, big=(u * 3.0, 2.6, v * 3.0), tint=(0.58, 0.55, 0.46)) if (i * 3 + u + 2 * v) % 5 else None
        if i % 2 == 0: b.put("callbox", (x, LOW + 1.5, z - 1.10), math.pi, tint=(0.75, 0.75, 0.73))
        f = (0, 1, 2, 3)[i % 4] * math.pi / 2; n = np.array([math.sin(f), 0, math.cos(f)]); b.put("map_case", np.array([x, LOW + 1.85, z]) + n * 1.105, f, (0, r.normal(0, 0.03)), big=(0.7, 1.3, 1.0), tint=(0.74, 0.72, 0.68))
        if i in (1, 3, 4, 6): bits_of(b, (x + 1.2 * n[0] + 0.6, LOW, z + 1.2 * n[2] + 0.8), 1.7, 10, r)
        for k in range(2): q = np.array([x + (1 if k else -1) * 1.14, 0, z + r.uniform(-0.8, 0.8)]); b.tube([q + [0, HIGH - 0.5, 0], q + [0, LOW + 3.0 + 6 * r.random(), 0]], 0.03, (0.34, 0.33, 0.32), METAL, 6)
    # the floor: who was here
    queue(b, [(80.0, 7.0), (86.0, 8.6), (92.0, 7.4), (98.5, 9.4), (101.0, 14.0), (104.6, 17.35)], LOW, r, 0.86); queue(b, [(108.6, 17.35), (113.0, 16.8), (118.0, 19.0), (124.0, 18.2)], LOW, r, 1.0); queue(b, [(74.6, 22.0), (81.0, 24.4)], LOW, r, 0.9); queue(b, [(117.6, -39.4), (112.0, -38.6), (110.4, -36.0)], LOW, r, 0.9); queue(b, [(104.2, -2.1), (99.0, -4.0), (93.6, -5.4)], LOW, r, 1.0)
    for _ in range(26):
        p = np.array([r.uniform(T1 + 2, X2 - 9), LOW, r.uniform(Z0 + 2, Z1 - 2)])
        if off(p[0], p[2]) < 1.3 or any(np.hypot(p[0] - x, p[2] - z) < 2.2 for x, z in PILLARS_) or -23 < p[2] + 6 < 0 and p[0] > 92 or p[2] < -24 and 88 < p[0] < 113 or abs(p[2] + 10.4) < 3.0: continue
        bag(b, p, r.uniform(0, 6), r, None, 0.5)
    litter(b, (T1 + 1, Z0 + 1, X2 - 1, Z1 - 1), LOW, 420, r, [(x, z, 1.5) for x, z in PILLARS_], 0.03)
    for p, q, n in (((79.0, LOW, -2.4), 5.2, 70), ((74.6, LOW, 0.6), 3.0, 34), ((104.0, LOW, -20.6), 3.4, 34), ((104.0, LOW, -29.0), 8.5, 80), ((95.0, LOW, -38.0), 4.0, 30), ((87.0, LOW, 3.4), 3.0, 26), ((123.0, LOW, 9.4), 2.4, 16)): bits_of(b, p, q, n, r)
    for i in range(60): x, z = r.uniform(T1 + 1, X2 - 8), r.uniform(Z0 + 1, Z1 - 1); (off(x, z) > 0.8) and shard(b, (x, LOW - 0.004, z), r.uniform(0, 6), r.uniform(0.10, 0.34), r.uniform(0.02, 0.06), T(STONE_ * r.uniform(0.8, 1.1)), SLAB, int(r.integers(0, 9999)), (r.normal(0, 0.05), r.normal(0, 0.05)))
    for i in range(9): b.box((76.4 + r.normal(0, 1.8), LOW + 0.5 + 0.35 * i % 1.6, -3.0 + r.normal(0, 1.5)), (r.uniform(0.9, 2.4), r.uniform(0.3, 0.7), r.uniform(0.7, 1.6)), T(np.array((0.46, 0.42, 0.39)) * r.uniform(0.9, 1.2)), [CONCRETE, BRICK][i % 2], r.uniform(0, 3), tilt=(r.normal(0, 0.35), 0, r.normal(0, 0.35)))
    b.solid((74.0, LOW, -5.0), (79.9, LOW + 1.5, -0.6))
    for k in range(26):                       # flaps that came off the board
        x, z = 103.2 + r.normal(0, 1.0), 11.0 + r.normal(0, 3.0); (off(x, z) > 0.5) and b.box((x, LOW + 0.008, z), (0.30, 0.006, 0.236), (0.05, 0.05, 0.055), PLAIN, r.uniform(0, 6), tilt=(r.normal(0, 0.04), 0, 0))


def stumps(b, r):
    """The two flights that used to go somewhere: tiled down their sides, rails on them, and nothing at the top."""
    for (x0, y1, z, way, L) in ((131.0, 4.6, 25.4, -1, 7.0), (123.0, 5.7, -37.0, 1, 8.6)):
        xe = x0 + way * L; top = LOW + y1
        for s in (-1, 1):                     # its sides
            zs = z + s * 2.02; n = 8
            for i in range(n):
                a, c = i / n, (i + 1) / n; q = [(x0 + way * L * a, LOW, zs), (x0 + way * L * c, LOW, zs), (x0 + way * L * c, LOW + y1 * c + 0.10, zs), (x0 + way * L * a, LOW + y1 * a + 0.10, zs)]; q = q if (way > 0) == (s > 0) else q[::-1]; w = grime(np.array(q), np.array([[0, 0, s]] * 4, float), TILE_ * 0.86, LOW, 0.4, 6.0); b.quad(*q, T(w.mean(0)), TILE, [(p[0] / 1.4, p[1] / 1.4) for p in q])
            p, e = np.array([x0, LOW, zs - s * 0.10]), np.array([xe, top, zs - s * 0.10]); m = 7; keep = [r.random() < 0.72 for _ in range(m)]
            for i in range(m):                 # rails
                a, c = p + (e - p) * i / m, p + (e - p) * (i + 1) / m; b.tube([a, a + [r.normal(0, 0.03), 1.0, r.normal(0, 0.04)]], 0.026, T(YELL * 0.8), METAL, 6)
                if keep[i]: b.tube([a + [0, 1.0, 0], c + [0, 1.0, 0]], 0.032, T(YELL * 0.85), METAL, 7); b.tube([a + [0, 0.52, 0], c + [0, 0.52, 0]], 0.018, T(YELL * 0.8), METAL, 5)
                else: b.tube([a + [0, 1.0, 0], a + [way * 0.35, 1.0 + r.normal(0, 0.1), s * 0.15], a + [way * 0.5, 0.7, s * 0.45]], 0.030, T(YELL * 0.75), METAL, 6, 0.08)
        ragged(b, (xe, 0, z - 2.0), (xe, 0, z + 2.0), (way, 0, 0), top - 0.42, top, r, 1.2, CONC); n = 12; t = np.linspace(z - 2, z + 2, n); d = 1.2 * np.clip(0.2 + 0.3 * np.abs(r.normal(0, 1, n)), 0.05, 1.0)
        g = grid(np.stack([np.stack([0 * t + xe - way * 0.05, 0 * t + top - 0.006, t], -1), np.stack([xe + way * d * 0.7, 0 * t + top - 0.01, t], -1)]), None, np.stack([np.stack([t, 0 * t], -1), np.stack([t, d], -1)]), 4.0, 1.0, T(STONE_ * 0.85), SLAB); b.add(turned_(g, (0, 1, 0)))
        q = [(xe + way * 0.02, LOW, z - 2.02), (xe + way * 0.02, LOW, z + 2.02), (xe + way * 0.02, top - 0.42, z + 2.02), (xe + way * 0.02, top - 0.42, z - 2.02)]; q = q[::-1] if way > 0 else q; b.quad(*q, T(CONC * 0.85), CONCRETE); b.put("vent", (xe + way * 0.03, LOW + 1.9, z - 0.9), way * math.pi / 2, big=(2.0, 2.0, 1.0), tint=(0.62, 0.60, 0.55)); b.put("map_case", (xe + way * 0.03, LOW + 1.7, z + 0.8), way * math.pi / 2, (0, 0.07), big=(0.7, 1.0, 1.0), tint=(0.74, 0.72, 0.68))
        bits_of(b, (xe + way * 1.6, LOW, z), 2.6, 34, r)


def bridge_(b, r):
    """Where the line across it's gone."""
    y1 = BED - 0.75; st = np.array((0.46, 0.42, 0.39))
    for x, z0, z1 in ((78.0, -8.3, -3.6), (70.2, -3.6, 0.0)):
        n = 9; t = np.linspace(z0, z1, n); d0, d1, d2 = (np.abs(r.normal(0.05, 0.35, n)) for _ in range(3)); g = grid(np.stack([np.stack([x + d0, 0 * t + BED - 0.01, t], -1), np.stack([x + d1 + 0.15, 0 * t + BED - 0.38, t], -1), np.stack([x + d2 - 0.1, 0 * t + y1, t], -1)]), None, np.stack([np.stack([t, 0 * t + k * 0.38], -1) for k in range(3)]), z1 - z0, 0.75, T(CONC * 0.85), CONCRETE); b.add(turned_(g, (1, 0, 0)))
        for q, y, w in ((d0, BED - 0.008, 1), (d2 - 0.1, y1, -1)): g = grid(np.stack([np.stack([0 * t + x - 0.02, 0 * t + y, t], -1), np.stack([x + q, 0 * t + y, t], -1)]), None, np.stack([np.stack([t, 0 * t], -1), np.stack([t, q], -1)]), z1 - z0, 0.6, T(CONC * 0.95), CONCRETE); b.add(turned_(g, (0, w, 0)))
        for z in np.arange(z0 + 0.5, z1, 0.7): iron(b, (x + 0.2, BED - 0.4, z), (0.75, -0.45, 0), 2, r, 1.3)
    n = 12; t = np.linspace(LOW + 5.2, y1, n)          # the arch that's half gone, seen from the end
    for i in range(3): p = np.array([75.0 + i * 0.9, y1 - 0.5 - i * 0.5, -5.8 + r.normal(0, 0.8)]); iron(b, p, (0.5, -0.8, 0), 3, r, 1.2)
    for i in range(5): x = T1 + 9.5 + i * 15.2; b.box((x, LOW + 0.30, -10.45), (3.0, 0.60, 4.3), T(st * 0.9), CONCRETE); b.box((x, y1 - 5.6 if i else y1 - 4.4, -10.45), (2.9, 0.30, 4.2), T(st * 1.05), CONCRETE)
    b.box((73.5, LOW + 0.30, -6.2), (3.0, 0.60, 5.0), T(st * 0.9), CONCRETE)
    b.put("signal", (100.2, BED + 0.55, -8.42), math.pi, big=0.8, tint=(0.60, 0.60, 0.58)); b.put("signal", (66.0, BED + 0.52, -0.14), -math.pi / 2, big=0.8, tint=(0.60, 0.60, 0.58))
    for i in range(18): dangling(b, (T1 + 1 + r.uniform(0, 74), y1, r.choice([-12.42, -8.48])), r.uniform(0.6, 2.4), r.integers(1e6), 0.012)


def inside_(b, M, r, lit=True, n=15):
    """A carriage that's been through it: glass, or what's left of it, and things that slid."""
    was = b.here; b.here = M
    for s in (-1, 1):
        for w, k in ((-6.85, 1.0), (-3.605, 1.67), (-1.795, 1.67), (1.795, 1.67), (3.605, 1.67), (6.85, 1.0)):
            if r.random() < 0.45: b.box((w, 1.40, s * 1.405), (k, 1.0, 0.006), (0.60, 0.68, 0.68), GLASS, faces="zZ")
            elif r.random() < 0.6:
                X = np.linspace(w - k / 2, w + k / 2, 9); Y = 0.90 + np.abs(r.normal(0.06, 0.20, 9)); 
                for q in (1, -1): b.add(turned_(grid(np.stack([np.stack([X, 0 * X + 0.90, 0 * X + s * 1.405 + q * 0.003], -1), np.stack([X, np.clip(Y, 0.92, 1.9), 0 * X + s * 1.405 + q * 0.003], -1)]), None, np.stack([np.stack([X, 0 * X], -1), np.stack([X, Y], -1)]), k, 0.5, (0.60, 0.70, 0.70), GLASS), (0, 0, q)))
        b.tube([(-7.5, 1.96, s * 0.62), (7.5, 1.96, s * 0.62)], 0.0155, (0.55, 0.55, 0.55), METAL, 7, caps=False); [b.tube([(q, 1.96, s * 0.62), (q, 2.28, s * 0.62)], 0.012, (0.55, 0.55, 0.55), METAL, 5, caps=False) for q in (-6.4, -2.2, 2.2, 6.4)]
    for e in (-1, 1):                         # where the next one was joined on: a rubber frame, what's left of the bellows, a rail to hold
        x = e * 7.89; b.tube([(x, 0.03, -0.60), (x, 2.02, -0.60), (x, 2.12, -0.50), (x, 2.12, 0.50), (x, 2.02, 0.60), (x, 0.03, 0.60)], 0.055, (0.045, 0.045, 0.05), PLAIN, 8, 0.05); [b.tube([(x + e * 0.02, 0.55, z), (x + e * 0.09, 0.60, z), (x + e * 0.09, 1.55, z), (x + e * 0.02, 1.60, z)], 0.014, (0.55, 0.55, 0.54), METAL, 6, 0.04) for z in (-0.86, 0.86)]
        for z in (-1, 1): X = np.linspace(0.05, 2.0, 9); q = 0.10 + 0.22 * np.abs(r.normal(0.3, 0.6, 9)); [b.add(turned_(grid(np.stack([np.stack([0 * X + x, X, 0 * X + z * 0.62], -1), np.stack([x + e * q, X, 0 * X + z * (0.60 + 0.05 * np.sin(X * 9))], -1)]), None, np.stack([np.stack([X, 0 * X], -1), np.stack([X, q], -1)]), 1.95, 0.3, (0.07, 0.07, 0.075), CLOTH), (0, 0, f))) for f in (1, -1)]
        b.box((x + e * 0.02, 2.36, 0), (0.05, 0.20, 1.10), (0.30, 0.29, 0.26), METAL); b.box((x + e * 0.045, 2.36, 0), (0.02, 0.13, 0.9), (0.05, 0.05, 0.055), PLAIN)
        for z in (-1.0, 1.0): b.box((e * 7.79, 1.35, z), (0.012, 0.5, 0.42), (0.62, 0.58, 0.48), PLAIN); b.put("note_a", (e * 7.782, 1.36, z), -e * math.pi / 2, tint=(0.72, 0.70, 0.66))
    b.here = was


def slid(b, M, r):
    was = b.here; b.here = M
    for i in range(9): b.put(("suitcase", "case_red", "holdall", "umbrella", "newspaper", "case_green", "crumbs", "paper_bag", "hat_box")[i], (7.0 - i * 0.62 + r.normal(0, 0.2), 0.012 if i in (4, 6) else 0.12, (-1) ** i * 0.62 + r.normal(0, 0.05)), r.uniform(0, 6), (math.pi / 2, 0) if i in (0, 1, 5, 3) else (0, 0), tint=(0.85, 0.83, 0.80))
    b.here = was


def cabin_(b, r):
    c = CAB; w, d = 3.0, 2.2; g = GREEN_ * 0.9
    for x0, z0, x1, z1 in ((-w, -d, w, -d), (-w, d, w, d), (-w, -d, -w, d), (w, -d, w, d)):
        a, e = c + [x0, 0, z0], c + [x1, 0, z1]; L = np.linalg.norm(e - a); n = int(round(L / 1.1)); ax = 0 if abs(x1 - x0) > 0.1 else 2
        for y in (0.97, 2.23, 1.6): b.box((a + e) / 2 + [0, y, 0], (L if ax == 0 else 0.07, 0.05 if y == 1.6 else 0.07, L if ax == 2 else 0.07), T(g * 1.05), BOARD)
        for i in range(n):
            if x1 == w and x0 == w and i >= 2 and False: continue
            m = a + (e - a) * (i + 0.5) / n; k = r.random(); z = np.array([L / n - 0.07, 1.20, 0.006]) if ax == 0 else np.array([0.006, 1.20, L / n - 0.07])
            if k < 0.42 and not (x0 == w and m[2] > c[2] - 0.7 and m[2] < c[2] + 0.7): b.box(m + [0, 1.6, 0], z, (0.60, 0.68, 0.67), GLASS, faces="zZ" if ax == 0 else "xX")
    for x in (-w - 0.05, w + 0.05): b.box(c + [x, -0.12, 0], (0.10, 0.30, 2 * d + 0.2), T(g * 0.8), BOARD)
    for s in (-1, 1): b.box(c + [0, -0.12, s * (d + 0.05)], (2 * w + 0.2, 0.30, 0.10), T(g * 0.8), BOARD); b.box(c + [0, 2.80, s * (d + 0.34)], (2 * w + 0.8, 0.14, 0.05), T(g), BOARD)
    lo = lambda x, z: np.array([c[0] + x, LOW, c[2] + z])          # its legs, braced
    for s in (-1, 1):
        for a, e in (((-w + 0.15, s * (d - 0.15)), (w - 0.15, s * (d - 0.15))),): p, q = lo(*a), lo(*e); [b.tube([p + [0, y0, 0], q + [0, y1, 0]], 0.022, T(RUSTY * 1.2), METAL, 6) for y0, y1 in ((0.3, 5.0), (5.0, 0.3))]
        for a, e in (((s * (w - 0.15), -d + 0.15), (s * (w - 0.15), d - 0.15)),): p, q = lo(*a), lo(*e); [b.tube([p + [0, y0, 0], q + [0, y1, 0]], 0.022, T(RUSTY * 1.2), METAL, 6) for y0, y1 in ((0.3, 5.0), (5.0, 0.3))]
    for i in range(8): b.tube([c + [-1.9 + i * 0.52, -0.25, -1.1], c + [-1.9 + i * 0.52, -5.5, -1.1], c + [-1.9 + i * 0.52, -5.58, -2.6 - 0.15 * i]], 0.014, T(RUSTY * 1.3), METAL, 5, 0.12)          # the rods, going down and away
    b.put("signal_desk", c + [-2.35, 0, 1.35], math.pi / 2, tint=(0.72, 0.72, 0.70)); b.solid(c + [-2.7, 0, 0.9], c + [-2.05, 1.3, 1.8]); b.put("stool", c + [-1.3, 0, 0.75], 0.3, tint=(0.7, 0.68, 0.64)); b.solid(c + [-1.5, 0, 0.55], c + [-1.1, 0.5, 0.95]); b.put("map_case", c + [0.3, 2.49, -d + 0.07], 0.0, big=(1.3, 0.45, 1.0), tint=(0.75, 0.73, 0.66))
    b.put("shelf_clock" if False else "note_a", c + [0.9, 1.0, d - 0.10], math.pi, tint=(0.70, 0.66, 0.55)); b.put("newspaper", c + [0.7, 0.01, 1.2], 0.8, tint=(0.66, 0.62, 0.54)); b.put("cup", c + [-2.2, 1.36, 1.20], 0.3); b.put("cage_lamp", c + [-2.2, 1.9, -1.6 - 0.12], 0.0, big=1.3, tint=(0.8, 0.5, 0.45)); b.box(c + [-2.2, 2.35, -1.62], (0.03, 0.8, 0.03), STEEL_, METAL)
    litter(b, (c[0] - 2.6, c[2] - 0.3, c[0] + 2.6, c[2] + 1.9), c[1], 14, r, [(c[0], c[2] + 0.2, 0.6)], 0.4)


def booths(b, r):
    for i, (p, t) in enumerate((((80.0, LOW, 27.8), 1.0), ((66.6, LOW, 14.0), 0.5), ((116.0, LOW, -41.6), 0.0))):
        front = 1.0 if i != 0 else 1.0
        with at(b, p, t * math.pi):
            g = GREEN_ * 0.78
            for x in (-1.6, 1.6): b.box((x, 1.4, 1.0), (0.12, 2.8, 0.12), T(g), BOARD)
            b.box((0, 0.55, 1.012), (2.9, 0.9, 0.03), T(g * 0.9), PLANK); [b.box((x, 1.62, 1.03), (0.045, 1.14, 0.045), T(g * 1.1), BOARD) for x in (-1.2, -0.4, 0.4, 1.2)]; [b.box((0, y, 1.03), (2.5, 0.06, 0.05), T(g * 1.1), BOARD) for y in (1.06, 1.62, 2.18)]
            for x in (-1.05, -0.8, -0.55, 0.55, 0.8, 1.05): b.tube([(x, 1.09, 1.05), (x, 1.60, 1.05)], 0.010, T(BRASS), METAL, 6)
            b.box((0, 2.52, 1.04), (2.2, 0.34, 0.06), T(np.array((0.62, 0.58, 0.48))), PLAIN); b.box((0, 2.75, 0.02), (3.44, 0.08, 2.24), T(g), BOARD)
            b.put("note_b", (0.95, 1.95, 1.062), 0.0, (0, 0.06), tint=(0.68, 0.62, 0.50)); b.put("note_a", (-0.9, 1.9, 1.062), 0.0, (0, -0.1), tint=(0.68, 0.62, 0.50))


def gallery_(b, r):
    e = 132.0
    for z in np.arange(Z0 + 2.0, Z1, 4.0): b.box((e + 4.0, GAL - 0.62, z), (8.0, 0.46, 0.36), T(CONC * 0.9), CONCRETE, faces="xyzZ")
    b.box((e + 0.05, GAL - 0.30, -20.8), (0.14, 0.50, 46.4), T(CONC * 1.05), CONCRETE); b.box((e + 0.05, GAL - 0.30, 17.8), (0.14, 0.50, 24.4), T(CONC * 1.05), CONCRETE)
    for i in range(12):                       # iron in the clock's face, and what it's bolted to
        a = i * math.pi / 6 + math.pi / 12; p = FACE + [-0.14, math.cos(a) * 1.0, math.sin(a) * 1.0]; q = FACE + [-0.14, math.cos(a) * (R - 0.1), math.sin(a) * (R - 0.1)]; b.tube([p, q], 0.030, (0.07, 0.07, 0.075), METAL, 5)
    for q in (1.0, 3.1): b.tube([FACE + [-0.14, math.cos(a) * q, math.sin(a) * q] for a in np.linspace(0, 2 * math.pi, 41)], 0.034, (0.07, 0.07, 0.075), METAL, 6, caps=False)
    for i in range(20): a = i * math.pi / 10 + 0.05; b.lathe(FACE + [-0.27, math.cos(a) * (R + 0.17), math.sin(a) * (R + 0.17)], (-1, 0, 0), [(0, 0.085), (0.05, 0.075), (0.06, 0.0)], T(np.array((0.30, 0.28, 0.25))), METAL, 8)
    for z in (-7.8, 3.8): b.box((X2 - 0.14, 5.0 - 0.6, z), (0.28, 13.8, 0.7), T(TILE_ * 0.70), CONCRETE)
    b.box((X2 - 0.22, 11.6, -2.0), (0.44, 0.8, 12.6), T(TILE_ * 0.74), CONCRETE); b.box((X2 - 0.16, 12.15, -2.0), (0.32, 0.3, 13.2), T(TILE_ * 0.78), CONCRETE); b.box((X2 - 0.22, -1.9, -2.0), (0.44, 0.6, 12.6), T(TILE_ * 0.74), CONCRETE)
    b.solid((132.38, GAL, -12.55), (132.62, GAL + 1.1, -12.25))
    for z in (9.1, 10.9): b.box((X2 - 0.03, GAL + 1.3, z), (0.12, 2.6, 0.14), T(GREEN_ * 0.7), METAL)
    b.box((X2 - 0.03, GAL + 2.66, 10.0), (0.12, 0.14, 1.94), T(GREEN_ * 0.7), METAL); b.put("steel_door", (X2 - 0.02, GAL, 11.6), -math.pi / 2 + 0.9, big=(1.7, 1.2, 1.0), tint=(0.42, 0.48, 0.44)) if False else None
    litter(b, (e + 0.6, Z0 + 1, X2 - 0.5, Z1 - 1), GAL, 60, r); [bits_of(b, p, 1.5, 12, r) for p in ((134.0, GAL, -7.0), (137.0, GAL, 19.0), (133.4, GAL, 7.6))]; queue(b, [(138.4, 13.0), (138.6, 24.0)], GAL, r, 1.1)
    for z, t in ((15.5, -math.pi / 2), (22.5, -math.pi / 2)): b.put("bench", (X2 - 0.42, GAL, z), t, tint=(0.66, 0.65, 0.62)); b.solid((X2 - 0.75, GAL, z - 0.95), (X2, GAL + 0.85, z + 0.95))


def clockroom(b, r):
    x0, x1 = X2 + 0.5, 147.6; I = T(np.array((0.21, 0.22, 0.22)))
    for z in (-7.4, 3.6):
        for y in np.arange(GAL + 0.6, 12.2, 1.6): b.box((142.25, y, z), (0.36, 0.05, 0.30), I, METAL)
    b.box((142.2, 5.0, -2.0), (0.10, 0.44, 11.0), I, METAL); b.box((142.2, 5.0 - 3.55, -2.0), (0.14, 0.24, 11.0), I, METAL); b.box((142.2, 8.4, -2.0), (0.14, 0.24, 11.0), I, METAL)
    for q, y, z in ((0.05, 1.45, 0.3), (0.04, 2.9, -4.7), (0.04, 8.4, -5.3)): b.tube([(141.6, y, z), (143.6, y, z)], q, T(BRASS), METAL, 8)
    for x, z, y0 in ((144.6, -7.2, 1.6), (145.4, -7.4, -0.6), (146.4, 11.0, 2.4)):          # its weights, on their chains
        b.lathe((x, y0, z), (0, 1, 0), [(0, 0.0), (0, 0.20), (0.05, 0.24), (1.15, 0.24), (1.22, 0.18), (1.26, 0.04)], T(np.array((0.24, 0.23, 0.21))), METAL, 16); b.tube([(x, y0 + 1.24, z), (x, 12.6, z)], 0.018, T(RUSTY * 1.2), METAL, 5)
    b.tube([(141.3, 1.0, 1.9), (141.35, -2.7, 2.6)], 0.025, T(BRASS), METAL, 8); b.lathe((141.35, -2.9, 2.62), (1, 0, 0), [(-0.05, 0.0), (-0.05, 0.34), (0.0, 0.40), (0.05, 0.34), (0.05, 0)], T(BRASS), METAL, 24)          # what swung
    for i in range(8): z = -8.0 + i * 2.6; b.box((144.0, 12.35, z), (7.2, 0.5, 0.24), (0.30, 0.245, 0.195), BOARD)
    for i in range(3): b.put("cabinet", (x1 + 0.0, GAL + 1.4, -6.6 + i * 1.1), -math.pi / 2, tint=(0.58, 0.60, 0.58)); b.tube([(x1 - 0.06, GAL + 1.9, -6.6 + i * 1.1), (x1 - 0.06, 6.0 + i, -6.6 + i * 1.1)], 0.018, STEEL_, METAL, 6)
    b.put("toolbox", (146.9, GAL, -3.2), 1.7, tint=(0.8, 0.75, 0.72)); b.solid((146.7, GAL, -3.45), (147.1, GAL + 0.25, -2.95)); b.put("old_phone" if False else "stool", (146.6, GAL, -4.3), 0.4, tint=(0.75, 0.72, 0.68)); b.solid((146.4, GAL, -4.5), (146.8, GAL + 0.5, -4.1)); b.put("lantern", (146.6, GAL + 0.80, -4.3), 0.4, tint=(0.8, 0.8, 0.8)); b.put("newspaper", (146.0, GAL + 0.006, -4.9), 2.0, tint=(0.70, 0.66, 0.56))
    b.box((x1 - 0.01, GAL + 1.1, 6.0 - 0.80), (0.10, 2.3, 0.14), T(np.array((0.62, 0.48, 0.20))), BOARD); b.box((x1 - 0.01, GAL + 1.1, 6.0 + 0.80), (0.10, 2.3, 0.14), T(np.array((0.62, 0.48, 0.20))), BOARD); b.box((x1 - 0.01, GAL + 2.29, 6.0), (0.10, 0.16, 1.74), T(np.array((0.62, 0.48, 0.20))), BOARD)
    for k in range(4): b.box((x1 - 0.02, 1.0 + k * 2.4, 1.0), (0.05, 0.05, 11.0), I, METAL)
    b.solid((x1 - 0.3, GAL + 0.8, -7.1), (x1, GAL + 2.0, -3.9)); b.solid((x1 + 0.6, GAL, 4.95), (x1 + 1.3, GAL + 2.4, 5.35)); b.solid((141.1, GAL, 2.2), (141.7, GAL + 1.5, 3.0))
    litter(b, (x0 + 3.0, -8.6, x1 - 0.3, 11.6), GAL, 20, r)


# ---------------------------------------------------------------- where it's still 0:37

def home_(b, r):
    """The platform it all started on, as it was: clean, warm, somebody's mopped."""
    xa, xb, y = 161.0, 209.0, LOW; top = y + TOP; f = math.pi; W = WIDE
    for i in range(10):
        for z in (1.7, 5.7):
            with at(b, (xa + 3.75 + i * 4.5, top - 0.094, z), 0.0 if (i + int(z)) % 2 else math.pi): tubes(b, True)
    pipes(b, (xa, top, 7.05), (186.0, top, 7.05), (0.055, 0.034, 0.024), ((0.80, 0.80, 0.77), (0.60, 0.42, 0.30), (0.72, 0.73, 0.73)), reach=0.36, every=3.0); duct(b, (187.0, top - 0.53, 6.95), (xb, top - 0.53, 6.95), 0.55, 0.34); pipes(b, (xa, top, 3.7), (xb, top, 3.7), (0.020, 0.020, 0.028, 0.016), ((0.74, 0.75, 0.75),) * 4, 0.02, 3.0, reach=0.36)
    for x in (168.0, 179.0, 190.6, 201.5):
        with at(b, (x, top - 0.38, 4.9), math.pi, (0.35, 0)): speaker(b)
    for i, x in enumerate((170.7, 181.3, 192.0, 202.7)):
        for u in (-1, 1):
            for v in (-1, 1): b.put("corner", (x + u * 0.28, y, 4.3 + v * 0.28), 0.0, big=(u, 1, v))
        with at(b, (x + 0.1 * (-1) ** i, y + 1.52, 4.3 + 0.28)): b.put("callbox")
        b.tube([(x + 0.1 * (-1) ** i, top - 0.3, 4.60), (x + 0.1 * (-1) ** i, y + 1.62, 4.60)], 0.013, (0.72, 0.73, 0.73), METAL, 7)
    for x in (166.0, 177.4, 188.8, 199.8, 206.2): b.put("vent", (x, y + 3.25, W), f)
    for x, n, h in ((169.4, "map_case", 1.78), (183.0, "hose", 1.30), (183.75, "extinguisher", 0.62), (190.6, "map_case", 1.78), (194.0, "phone", 1.35), (204.6, "cabinet", 1.30)): b.put(n, (x, y + h, W), f)
    b.solid((193.6, y + 0.9, W - 0.45), (194.4, y + 1.9, W)); b.put("nameboard", (179.0, y + 2.45, W - 0.01), f); b.put("nameboard", (201.0, y + 2.45, W - 0.01), f); b.put("vending", (176.8 - 6.0, y, W - 0.42), f); b.solid((170.2, y, W - 0.85), (171.4, y + 1.95, W)); b.put("hanging_sign", (165.0, y + 3.05, 3.4), math.pi / 2)
    for x, t in ((172.3, 0.0), (189.2, 1.3)): b.put("bin", (x, y, 7.12), t); b.solid((x - 0.24, y, 6.88), (x + 0.24, y + 0.82, 7.36))
    b.put("bucket", (164.6, y, 6.9), 0.7); b.put("wet_floor", (165.4, y, 6.2), 0.4); b.solid((164.3, y, 6.6), (164.95, y + 1.0, 7.2)); b.solid((165.2, y, 6.0), (165.6, y + 0.6, 6.4))
    with at(b, (xb, y, 5.4), -math.pi / 2): door(b, col=(0.58, 0.67, 0.65))
    for x in (178.6, 184.0, 189.4): [b.box((x + u * 0.78, y + 0.003, 1.65), (0.075, 0.005, 1.35), (0.92, 0.72, 0.28), SLAB, faces="Y", r=0.0) for u in (-1, 1)]
    for s in (-1, 1): b.span((150.4 if s < 0 else 160.2, 0, 0), (150.41 if s < 0 else 160.21, 0.001, 0.001), (0, 0, 0), PLAIN) if False else None
    n = 34; rise, run = (GAL - LOW) / n, 11.8 / n
    for i in range(n): b.box((161.0 - i * run - 0.03, LOW + (i + 1) * rise + 0.002, 6.0), (0.045, 0.008, 3.16), (0.30, 0.29, 0.29), METAL, faces="xXY", r=0.0) if False else None
    b.span((239.0, y - 1.3, -4.0), (239.2, y + 4.6, 0.4), BLACK, PLAIN, "x"); b.span((X2 + 0.1, y - 1.3, -4.0), (X2 + 0.3, y + 4.6, 0.4), BLACK, PLAIN, "X")
    b.put("case_red", (186.9, y, 6.95), math.pi - 0.1); b.solid((186.65, y, 6.85), (187.15, y + 0.34, 7.05))


# ---------------------------------------------------------------- all of it

@place("late")
def late(b, tape):
    global h3b
    def h3b(x, y): v = math.sin(x * 12.9898 + y * 78.233) * 43758.5453; return v - math.floor(v)
    b.tiny = 0.14; b.cell = 16.0; r = np.random.default_rng(38); tape_ = json.load(open(tape)); up = set()
    for t in tape_:                          # (which bits of the platform's ceiling are up: asked of the game)
        for q in t["ops"]:
            if q[0] == "box" and abs(q[3][0] - 3.09) < 1e-3 and abs(q[3][2] - 3.15) < 1e-3: up.add((int(round((q[2][0] - X0) / 3.09 - 0.5)), int(round((q[2][2] + 8.0) / 3.15 - 0.5))))
    h3b = lambda x, y: 1.0 if (int(round(x / 3.7)), int(round(y / 5.3))) in up else 0.0
    n3 = lambda z, *q: all(abs(a - c) < 2e-3 for a, c in zip(z, q))
    def skip(name, q):
        if q[0] != "box": return False
        c, z, kind = q[2], q[3], q[5]
        if kind == ROAD and z[0] > 40: return True
        if kind == METAL and z[0] > 40 and abs(z[1] - 0.14) < 1e-3: return True
        if kind == BOARD and n3(z, 0.24, 0.12, 2.3): return True
        if n3(z, 9.4, 0.4, 1.3) or n3(z, 9.0, 0.03, 1.0): return True
        if n3(z, 3.1, 0.12, 0.42) or n3(z, 3.0, 0.02, 0.34): return True
        return False
    b.read(tape, skip); main = b.now; b.where = part_of; thing = {t.name: t for t in b.things}
    train = [t["name"] for t in b.tape if sum(q[0] == "model" and q[3] == "car_gear" for q in t["ops"]) == 3]; i = [t["name"] for t in b.tape].index(train[0]); names = [t["name"] for t in b.tape[i:i + 4]]
    b.things = [t for t in b.things if t.name not in names]; b.boxes = [q for q in b.boxes if q[7] in b.things]; b.models = [q for q in b.models if q[3] in b.things]; tower = next(t["name"] for t in b.tape if t["own"] and t["name"] not in names and any(q[0] == "model" and q[3] == "car_gear" for q in t["ops"]))
    big = lambda p: abs(p.N[0][1]) < 0.5 and p.w * p.h > 9.0
    fine(b, lambda p: p.kind == TILE and big(p) and p.P[:, 0].min() < 141 and p.P[:, 0].max() > T1 - 0.6 and p.P[:, 1].min() < 17, 1.7, lambda P, N: grime(P, N, TILE_ * 0.92, LOW, 0.30, 28.0)); fine(b, lambda p: p.kind == TILE and big(p) and p.P[:, 0].max() < X1 + 1, 0.9, lambda P, N: grime(P, N, TILE_ * 0.92, 0.0, 0.25, TOP))
    fine(b, lambda p: p.kind == CONCRETE and p.w * p.h > 9.0 and p.P[:, 0].max() < 148, 1.6, lambda P, N: grime(P, N, CONC, LOW, 0.35, 14.0)); fine(b, lambda p: p.kind == SLAB and p.N[0][1] > 0.9 and p.w * p.h > (9.0 if p.P[:, 0].min() > X1 else 0.5) and p.P[:, 0].max() < 148, 1.3, lambda P, N: trodden(P, N, STONE_ * 0.95)); fine(b, lambda p: p.kind == BRICK and big(p) and p.P[:, 0].max() < 148, 1.3, lambda P, N: grime(P, N, DARKB * 1.02, BED, 0.4, 5.0))
    for p in main.patches:                   # (its tiles are as much bigger as it is)
        c = p.P.mean(0)
        if p.kind == TILE and T1 - 0.6 < c[0] < X2 + 0.2 and c[1] < 17: p.U = p.U / 2.6
    b.here = np.eye(4); lines_of(b, r); tunnels(b, r); platform_(b, r); hall_(b, r); stumps(b, r); bridge_(b, r); [inside_(b, M, r) for M in (C1, C2)]; slid(b, C1, r); inside_(b, C3, r); cabin_(b, r); booths(b, r); gallery_(b, r); clockroom(b, r); home_(b, r)
    b.now = thing[tower]; inside_(b, move((7.85, 0, 0)), r); b.now = main; b.here = np.eye(4); b.boxed()
    way = lambda pts, y, n=2.0, h=1.6: [(a[0] + (c[0] - a[0]) * t, y + h, a[1] + (c[1] - a[1]) * t) for a, c in zip(pts, pts[1:]) for t in np.linspace(0, 1, max(2, int(math.hypot(c[0] - a[0], c[1] - a[1]) / n)))]
    stand = [(x, 1.6, z) for x in np.arange(X0 + 1, 19, 2.6) for z in (0.7, 2.6, 4.6, 6.6)] + [(x, BED + 1.6, z) for x in np.arange(21.6, 70, 2.4) for z in (-0.7, -2.0, -3.4)] + [tuple((M @ np.array([x, 1.55, 0, 1.0]))[:3]) for M in (C1, C2, LANDED @ move((7.85, 0, 0))) for x in np.arange(-7, 7.1, 2.0)]
    stand += [(x, LOW + 1.6, z) for x in np.arange(T1 + 2, X2 - 1, 5.0) for z in np.arange(Z0 + 2, Z1 - 1, 5.0)] + [tuple(CAB + [x, 1.6, z]) for x in (-1.6, 0.4, 2.4) for z in (-0.3, 1.5)] + way([(100.6, 20.0), (93.9, 20.0)], LOW + 2.8) + [(x, GAL + 1.6, z) for x in (133.4, 136.4, 139.0) for z in np.arange(-12.6, 29, 3.4)] + [(x, GAL + 1.6, z) for x in (144.0, 146.4) for z in np.arange(-8, 11.4, 2.4)] + [(149.2 + 11.8 * k, GAL + 1.6 - 8.0 * k, 6.0) for k in np.linspace(0, 1, 7)] + [(x, LOW + h, z) for x in np.arange(162, 209, 2.4) for z in (0.8, 2.6, 4.6, 6.4) for h in (1.0, 1.7)] + [(x, LOW + 1.5, -1.5) for x in np.arange(162, 207, 4.0)]
    cars_ = [[(tuple((M @ np.array([x, 2.05, 0, 1.0]))[:3]), 0.06, 8.0) for x in (-6.0, -3.0, 0.0, 3.0, 6.0)] for M in (C1, C2)]
    south = [((-13.0, 1.3, -1.55 + s * 1.5), (86.0, 0.9), 2.6 * 86.0 * 0.9, (0, 0, s)) for s in (-1, 1)]; north = [((86.0, 1.3, NORTH + s * 1.5), (128.0, 0.9), 2.6 * 128.0 * 0.9, (0, 0, s)) for s in (-1, 1)]
    b.now = main; b.here = np.eye(4); cold = (0.78, 1.0, 0.88); on = [((x, TOP - 0.20, z), (0, -1, 0), 3.0, 0.16, 34.0, cold) for x, z in LEFT]
    for x, z in HIGH_ON: b.tube([(x - 4.4, 12.77, z + 0.15), (x + 4.4, 12.77, z + 0.15)], 0.045, tuple(np.array(cold) * 0.96), LIT, 8); on.append(((x, 12.60, z + 0.15), (0, -1, 0), 8.8, 0.4, 170.0, cold))
    for x in BULK_ON: b.lump((x, 2.35, -0.33), (0.085, 0.055, 0.035), (1.0, 0.70, 0.36), LIT, 0, 1, (8, 12)); on.append(((x, 2.35, -0.46), (0, -0.35, -1), 0.24, 0.16, 460.0, (1.0, 0.60, 0.26)))
    def moon(L): sky(L, (0.42, 0.56, 0.85), 0.24); sun(L, (0.2, 0.9, 0.2), 1.3, (0.60, 0.74, 1.0), 0.02); [pane_of_sky(L, *q) for q in on]; [pane_of_sky(L, (T1 + (i + 0.5) * 8.45, HIGH - 0.3, Z0 + (j + 0.5) * 9.25), (0, -1, 0), 6.5, 7.0, 0.48, (0.45, 0.60, 0.90)) for i, j in HOLES]
    return dict(dim=0.00002, size=3072, dens=17, glow=1.0, up=1.0, near=3.2, stand=stand, samples=48, tries=20, lit=lambda p: 0.0, sky=moon, apart=[{tower: LANDED}],
        lamps=[cars_[0] + cars_[1], [((16.5, 2.76, 0.55), 0.05, 9.0), (tuple(CAB + [-2.2, 1.9, -1.40]), 0.06, 16.0), ((43.35, BED + 2.45, -0.75), 0.05, 8.0), ((65.75, BED + 2.5, -0.30), 0.05, 9.0), ((100.2, BED + 2.6, -8.0), 0.06, 26.0)], south + north,
               [(tuple(FACE - [0.35, 0, 0]), (9.0, 9.0), 1000.0, (-1, 0, 0)), (tuple(FACE + [0.95, 0, 0]), (9.0, 9.0), 170.0, (1, 0, 0))], [((161.0 + 3.75 + i * 4.5, LOW + TOP - 0.25, z), (2.9, 0.34), 24.0) for i in range(10) for z in (1.7, 5.7)] + [((149.2 + 11.8 * k, GAL + 2.75 - 7.6 * k, 6.0), (1.5, 0.3), 9.0) for k in (0.12, 0.37, 0.62, 0.87)], [((TUBE[0], TOP - 0.25, TUBE[1]), (2.9, 0.34), 14.0)]],
        eyes=[((101.0, -7.0, 8.0), None, None)], look=((102.0, -10.4, 10.0), (130.0, 0.0, -6.0)))
