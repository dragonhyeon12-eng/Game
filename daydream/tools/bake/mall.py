"""11, The Shopping District: three floors under a glass roof with half its blinds down, at sunset."""
from how import *

W, HX, HZ, L_, F, ROOF, PARK = 12.0, 6.0, 15.0, 26.0, (0.0, 5.0, 10.0), 15.0, -5.0
CREAM, PINK, SAGE, YELLOW = (0.95, 0.90, 0.85), (0.93, 0.76, 0.74), (0.66, 0.76, 0.68), (0.96, 0.76, 0.28); BRASS, STEEL_, DARKM, BONE, OAK = (0.80, 0.66, 0.46), (0.74, 0.73, 0.73), (0.34, 0.32, 0.35), (0.97, 0.94, 0.92), (0.72, 0.53, 0.36)
TONES = [PINK, SAGE, (0.90, 0.80, 0.62), (0.72, 0.76, 0.86), (0.90, 0.72, 0.64)]; SUN = (-0.72, 0.42, 0.55); EAVE, RIDGE = 15.0, 20.6; BAY = 3.06; SL = math.hypot(12.0, 5.6)
# which bays of the sunny side have no blind, and how much of each: (which, from, to), from the gutter (0) to the ridge (1). The same in scripts/places/mall.gd.
OPEN = [(1, 0.0, 1.0), (3, 0.0, 0.55), (5, 0.35, 1.0), (7, 0.0, 1.0), (8, 0.0, 0.42), (10, 0.0, 1.0), (12, 0.45, 1.0), (13, 0.0, 1.0), (15, 0.0, 0.62), (16, 0.0, 1.0)]
AT = [(-2.3, 10, 15.9), (-7.0, 5, -7.7), (-7.0, 5, -10.3), (2.3, 5, -15.9), (6.9, 0, -5.4)]
KNOWN = {(2, 1, 1): (2, 1), (2, -1, 0): (2, 2), (2, 1, 4): (2, 3), (1, -1, 3): (2, 4), (1, 1, 1): (2, 0), (0, 1, 3): (2, 7), (0, -1, 4): (2, 9), (0, 1, 0): (1, 8), (1, 1, 3): (1, 6)}
PLANTERS = [((0, 0, 4.0), 2.4), ((-9.0, 5, -20.5), 1.4), ((9.0, 5, 6.0), 1.0), ((8.6, 10, -6.0), 1.0), ((-8.6, 10, 5.0), 1.0), ((0, 10, -21.0), 1.8), ((8.5, 0, 17), 1.4), ((-5.0, 0, -15.0), 1.6)]
BENCHES = [((8.6, 10, 2.0), math.pi / 2), ((-9.0, 10, -8.0), -math.pi / 2), ((8.8, 5, -4.0), math.pi / 2), ((-9.0, 5, 11.0), -math.pi / 2), ((3.4, 0, 8.0), 0.9), ((-7.8, 0, 9.0), -1.3)]
POSTS = [(s * 6.27, z) for s in (-1, 1) for z in (-15.25, -4.0, 4.0, 15.25)]
mix = lambda c, k: tuple(np.clip(np.array(c, float) * k, 0, 1)); soft = lambda c, k=0.5: tuple(np.clip(1 - (1 - np.array(c, float)) * k, 0, 1))


def slats(b, x0, x1, y0, y1, z, col, pitch=0.095, every=1):
    """A roller shutter: every slat of it bulges."""
    n = max(1, int(round((y1 - y0) / pitch))); h = (y1 - y0) / n; y, d, ny = [], [], []
    for i in range(n):
        for t, q, m in ((0.0, 0.0, 0.0), (0.10, 0.004, -0.75), (0.5, 0.013, 0.0), (0.90, 0.004, 0.75)): y.append(y0 + (i + t) * h); d.append(q); ny.append(m)
    y.append(y1); d.append(0.0); ny.append(0.0); y, d, ny = np.array(y), np.array(d), np.array(ny); X = np.linspace(x0, x1, 3); P = np.stack([np.broadcast_to(X, (len(y), 3)), np.broadcast_to(y[:, None], (len(y), 3)), np.broadcast_to((z + d)[:, None], (len(y), 3))], -1); N = np.stack([0 * P[..., 0], np.broadcast_to(ny[:, None], (len(y), 3)), 0 * P[..., 0] + 1], -1); N /= np.linalg.norm(N, axis=-1)[..., None]
    g = grid(P, N, np.stack([P[..., 0], -P[..., 1]], -1), x1 - x0, y1 - y0, col, METAL); q = np.cross(g.P[g.F[0][1]] - g.P[g.F[0][0]], g.P[g.F[0][2]] - g.P[g.F[0][0]]); g.F = g.F if q[2] * 1.0 > 0 or b.here[2, 2] != b.here[2, 2] else g.F[:, ::-1].copy(); b.add(g)


def sheet(b, P, col, kind=CLOTH, both=True, u=1.0, cols=None):
    """A piece of cloth from a net of points, with both its sides."""
    P = np.asarray(P, float); m, n = P.shape[:2]; U = np.stack([np.broadcast_to(np.linspace(0, 1, n) * np.linalg.norm(P[0, -1] - P[0, 0]), (m, n)), np.broadcast_to(np.linspace(0, 1, m)[:, None] * np.linalg.norm(P[-1, 0] - P[0, 0]), (m, n))], -1) * u; g = grid(P, None, U, float(U[..., 0].max()), float(U[..., 1].max()), col, kind)
    q = np.cross(g.P[g.F[0][1]] - g.P[g.F[0][0]], g.P[g.F[0][2]] - g.P[g.F[0][0]]); g.F = g.F if q @ g.N[g.F[0][0]] > 0 else g.F[:, ::-1].copy()
    if cols is not None: g.col = np.asarray(cols, float).reshape(-1, 3)
    b.add(g)
    if both: h = grid(P, None, U, float(U[..., 0].max()), float(U[..., 1].max()), col, kind); h.F = g.F[:, ::-1].copy(); h.N = -g.N if False else -h.N * np.sign((h.N * h.N).sum()) ; h.P = h.P; h.col = g.col.copy(); q = np.cross(h.P[h.F[0][1]] - h.P[h.F[0][0]], h.P[h.F[0][2]] - h.P[h.F[0][0]]); h.N = h.N if q @ h.N[h.F[0][0]] > 0 else -h.N; b.add(h)


def counter(b, p, wide, high, seed=1):
    """A shop's counter: so many lengths of it as it needs."""
    n = max(1, int(round(wide / 1.15)))
    with at(b, p): [b.put("shop_counter", (-wide / 2 + (i + 0.5) * wide / n, 0, 0), 0.0, big=(wide / n / 1.15, high / 0.90, 1.0), tint=mix((1, 1, 1), 0.94 + 0.06 * ((i * 7 + seed) % 3) / 2)) for i in range(n)]


def front(b, how, name, c, i, low, y):
    """Six metres of shop front. z is out."""
    r = np.random.default_rng(100 + i)
    for x in (-1, 1): b.span((min(x * 2.92, x * 3.0), 0, -0.22), (max(x * 2.92, x * 3.0), 4.6, 0.085), CREAM, PLAIN, faces="zZY")          # (no light comes between one shop and the next)
    for x in (-2.85, 2.85): b.put("pier", (x, 0, 0)); b.put("shutter_rail", (x * 0.945, 0, -0.035), 0.0 if x < 0 else math.pi)
    b.span((-2.71, 3.32, -0.14), (2.71, 4.52, 0.0), c, BOARD if i % 3 == 0 else PLAIN); b.span((-2.71, 4.50, -0.14), (2.71, 4.60, 0.10), CREAM, PLAIN); b.span((-2.71, 4.44, -0.04), (2.71, 4.50, 0.06), mix(CREAM, 0.97), PLAIN)
    b.box((0, 3.88, 0.048), (4.32, 0.80, 0.10), (1.0, 0.97, 0.92), PLAIN, r=0.006); b.put("signframe", (0, 3.88, 0.0), tint=near([mix(c, 0.72), BRASS, DARKM][i % 3], (0.93, 0.92, 0.90)))
    if i % 3 != 2: [b.put("swan", (x, 4.42, 0.0)) for x in (-1.4, 0.0, 1.4)]
    b.put("shutter_box", (0, 3.255, 0.06)); b.box((0, 0.004, -0.03), (5.4, 0.012, 0.14), mix(STEEL_, 0.85), METAL)
    if how < 2:
        col = mix([(0.80, 0.78, 0.78), (0.78, 0.76, 0.72), (0.72, 0.75, 0.77)][i % 3], r.uniform(0.92, 1.03)); slats(b, -2.67, 2.67, low + 0.10, 3.20, -0.036, col); b.put("shutter_foot", (0, low + 0.055, -0.03), tint=mix((1, 1, 1), r.uniform(0.88, 1.0)))
        if how == 0 and r.random() < 0.75: [b.put(["note_a", "note_b", "note_c"][int(r.integers(3))], (r.uniform(-2.0, 2.0), r.uniform(1.15, 1.8), -0.0215), 0.0, (0, r.normal(0, 0.05))) for _ in range(int(r.integers(1, 3)))]          # what people stick on it
    if (i * 7 + 2) % 5 < 2: b.put("awning_a" if i % 4 in (0, 3) else "awning_b", (0, 2.76, 0.05))
    elif (i * 3 + 1) % 4 == 0: b.put("blade_sign", (2.55, 2.98, 0.17), tint=soft(c, 0.7))          # one that hangs out over the walk


def room_(b, i, open_):
    """What's behind it."""
    r = np.random.default_rng(300 + i); w = (0.96, 0.88, 0.80) if open_ else (0.62, 0.53, 0.54); fl = (0.72, 0.56, 0.42) if open_ else (0.44, 0.37, 0.38)
    n = 9
    for k in range(n): z0, z1 = -5.2 + 5.2 * k / n, -5.2 + 5.2 * (k + 1) / n; b.quad((-2.8, 0, z1), (2.8, 0, z1), (2.8, 0, z0), (-2.8, 0, z0), mix(fl, r.uniform(0.92, 1.06)), BOARD, u=[(0, z1 + k * 3.1), (5.6, z1 + k * 3.1), (5.6, z0 + k * 3.1), (0, z0 + k * 3.1)])
    b.box((0, -0.16, -2.6), (5.8, 0.30, 5.2), fl, PLAIN, faces="y"); b.quad((-2.8, 0, -5.2), (2.8, 0, -5.2), (2.8, 3.5, -5.2), (-2.8, 3.5, -5.2), w, PLAIN); b.quad((-2.8, 0, -0.1), (-2.8, 0, -5.2), (-2.8, 3.5, -5.2), (-2.8, 3.5, -0.1), w, PLAIN); b.quad((2.8, 0, -5.2), (2.8, 0, -0.1), (2.8, 3.5, -0.1), (2.8, 3.5, -5.2), w, PLAIN); b.quad((-2.8, 3.5, -5.2), (2.8, 3.5, -5.2), (2.8, 3.5, -0.1), (-2.8, 3.5, -0.1), mix(w, 1.02), PLAIN)
    b.k = 0.0; b.span((-2.95, -0.32, -5.42), (2.95, 3.72, -5.25), w, PLAIN, "Z"); b.span((-2.95, 3.55, -5.4), (2.95, 3.7, -0.15), w, PLAIN, "y"); b.k = 1.0
    b.box((0, 0.06, -5.19), (5.6, 0.12, 0.02), mix(w, 1.05), PLAIN); [b.box((s * 2.79, 0.06, -2.65), (0.02, 0.12, 5.1), mix(w, 1.05), PLAIN) for s in (-1, 1)]; b.box((0, 3.42, -5.17), (5.6, 0.10, 0.06), mix(w, 1.05), PLAIN); [b.box((s * 2.77, 3.42, -2.65), (0.06, 0.10, 5.1), mix(w, 1.05), PLAIN) for s in (-1, 1)]
    if open_:
        for z in (-1.5, -3.5):
            with at(b, (0, 3.43, z)): tubes(b)
    else:                                    # nothing but what they left it in
        for k in range(3): shelf_(b, (-1.6, 0.62 + 0.58 * k, -5.19), 0.0, 1.8); [b.put("carton_b", (-2.25 + 0.44 * j + r.normal(0, 0.03), 0.625 + 0.58 * k, -5.02), r.normal(0, 0.10), tint=mix((1, 1, 1), r.uniform(0.75, 0.95))) for j in range(4) if r.random() < 0.7]
        for j in range(5): x, z = r.uniform(-0.2, 2.2), r.uniform(-4.7, -1.2); t = r.uniform(0, 3); q = r.uniform(0.8, 1.15); b.put("carton_a", (x, 0, z), t, big=q, tint=mix((1, 1, 1), r.uniform(0.75, 0.95))); b.put("carton_b", (x + 0.02, 0.342 * q, z), t + r.normal(0, 0.3), tint=mix((1, 1, 1), r.uniform(0.75, 0.95))) if j % 2 else None


def shelf_(b, p, turn, long):
    """A shelf on a wall: p is where its top meets it."""
    n = max(1, int(round(long)))
    with at(b, p, turn): [b.put("wall_shelf", (-long / 2 + (i + 0.5) * long / n, 0, 0), big=(long / n, 1, 1)) for i in range(n)]


def shelves(b, x, z0, z1, s, seed=1, what=None, rows=(0.55, 1.05, 1.55, 2.05)):
    """Along a side wall (s: which), with things on: what(place, which)."""
    r = np.random.default_rng(seed); k = 0
    for y in rows:
        shelf_(b, (s * x, y + 0.015, (z0 + z1) / 2), -s * math.pi / 2, z1 - z0); z = z0 + 0.16
        while z < z1 - 0.12:
            if r.random() < 0.86 and what: what((s * (x - 0.16), y + 0.015, z), k)
            z += r.uniform(0.22, 0.42); k += 1


def shops(b):
    inn = lambda y, s, z: at(b, (s * W, y, z), -s * math.pi / 2); i = 0; r = np.random.default_rng(77)
    for f in range(3):
        for s in (-1, 1):
            for u in range(5):
                if f == 0 and s < 0 and u == 2: continue
                how, name = KNOWN.get((f, s, u), (1 if f * 5 + u * 3 + s in (1, 5, 9, 13, 17, 21) else 0, 1 + (i * 4 + 4) % 9)); y, z = F[f], -12.0 + u * 6.0; low = [0.0, 1.05 + 0.5 * abs(math.sin(z * 3.0 + y)), 2.75][how]
                with inn(y, s, z): front(b, how, name, TONES[(i * 2 + f) % 5], i, low, y); room_(b, i, how == 2) if how else None
                i += 1
    face = lambda q: -np.sign(q[0]) * math.pi / 2; pale = lambda k, m=0.6: soft(TONES[k % 5], m)
    tin = lambda q, k: b.put("tea_caddy" if k % 4 == 3 else "tea_tin", q, (face(q) if abs(q[0]) > 2.4 else 0.0) + r.normal(0, 0.12), tint=pale(k, 0.9) if k % 4 != 3 else (1, 1, 1))
    box_ = lambda q, k: b.put("carton_b", q, face(q) + r.normal(0, 0.08), big=0.66, tint=mix((1, 1, 1), r.uniform(0.85, 1.0))) if k % 3 == 1 else b.put("gift_box", q, face(q) + r.normal(0, 0.12), big=(1.0, 0.85 + 0.25 * (k % 2), 1.0), tint=pale(k * 3, 1.0))
    # LAMPS
    with inn(F[2], 1, -6.0):
        counter(b, (0, 0, -4.6), 4.6, 0.9, 1)
        for k in range(6):
            x = -2.0 + k * 0.8
            if k == 3: continue
            b.put(["table_lamp_a", "table_lamp_b", "table_lamp_c"][k % 3], (x, 0.912, -4.58), r.normal(0, 0.4), tint=pale(k, 0.35))
            if k in (1, 4): b.lump((x, 1.335, -4.58), (0.045, 0.055, 0.045), (1.0, 0.88, 0.66), LIT, 0.0, k, (6, 9))
        for k in range(5):
            p = (-2.0 + k * 1.0, 2.5 + 0.3 * math.sin(k * 2.0), -2.6 - (k % 2)); b.tube([(p[0], 3.5, p[2]), (p[0], p[1] + 0.185, p[2])], 0.005, DARKM, CLOTH, 5); b.put("globe_lamp", (p[0], p[1] + 0.19, p[2]), k * 1.3)
            if k in (0, 3): b.lathe((p[0], p[1] + 0.19, p[2]), (0, 1, 0), [(-0.376, 0.0), (-0.372, 0.034), (-0.347, 0.095), (-0.301, 0.145), (-0.235, 0.179), (-0.190, 0.187), (-0.145, 0.179), (-0.100, 0.143), (-0.079, 0.096), (-0.070, 0.060)], (1.0, 0.92, 0.78), LIT, 22, k=0.4, caps=False)
        for x, z, t in ((2.3, -1.6, 0.4), (-2.3, -2.9, 2.0)): b.put("standing_lamp", (x, 0, z), t)
        shelves(b, 2.8, -4.1, -0.7, -1, 5, lambda q, k: b.put(["bud_vase", "candlestick", "shelf_clock", "bud_vase"][k % 4], q, face(q) + r.normal(0, 0.2), big=(1.0, 0.85, 1.0, 1.15)[k % 4], tint=pale(k, 0.6) if k % 4 in (0, 3) else (1, 1, 1)), (0.9, 1.5, 2.1)); b.box((0.3, 0.008, -2.2), (2.6, 0.016, 1.7), (0.72, 0.52, 0.50), CLOTH, 0.03); b.box((0.3, 0.010, -2.2), (2.3, 0.016, 1.4), (0.86, 0.74, 0.66), CLOTH, 0.03)
    # PILLOWS
    with inn(F[2], -1, -12.0):
        counter(b, (-0.8, 0, -4.5), 3.4, 0.5, 2); counter(b, (1.9, 0, -2.2), 0.9, 0.9, 3)
        cushion_ = lambda k, p, t, tilt, big=1.0: b.put("pillow_blue" if k % 3 == 1 else "pillow_plain", p, t, tilt, big, pale(k, 0.75))
        for k in range(11): cushion_(k, (-2.2 + (k % 4) * 0.92, 0.655 + (k // 4) * 0.215, -4.5 + 0.06 * math.sin(k * 5.0)), r.normal(0, 0.12), (r.normal(0, 0.04), r.normal(0, 0.05)))
        for k in range(7): cushion_(k + 2, (-1.7 + k * 0.42, 0.17 + 0.02 * (k % 2), -1.7 - (k % 2) * 0.75), k * 1.1, (r.normal(0, 0.12), r.normal(0, 0.12)))
        shelves(b, 2.8, -4.6, -0.8, 1, 6, lambda q, k: [b.put("cloth_roll", (q[0], q[1] + 0.122 * j, q[2] - 0.02 * j), r.normal(0, 0.05), big=(0.45, 0.72, 0.72), tint=pale(k + j, 0.8)) for j in range(1 + k % 2)] and None, (0.7, 1.3, 1.9)); shelves(b, 2.8, -4.6, -0.8, -1, 8, lambda q, k: cushion_(k, (q[0], q[1] + 0.13, q[2]), face(q), (1.15, 0), 0.46) if k % 2 else None, (0.8, 1.4, 2.0))
    # CLOUDS
    with inn(F[2], 1, 12.0):
        counter(b, (0.6, 0, -4.6), 2.2, 0.8, 4)
        for k in range(5):
            p = np.array([-1.9 + k * 0.95, 1.9 + 0.5 * math.sin(k * 2.3), -3.0 - (k % 2) * 0.9]); t = r.normal(0, 0.5); e = np.array([math.cos(t), 0, -math.sin(t)]); [b.tube([p + e * q * 0.13 + [0, 0.192, 0], (p[0] + e[0] * q * 0.06, 3.5, p[2] + e[2] * q * 0.06)], 0.0025, (0.8, 0.78, 0.8), PLAIN, 4) for q in (-1, 1)]; b.put("soft_cloud", p, t, big=(0.92, 1.08, 0.86, 1.0, 1.05)[k])
        [b.put("cloud_tub", (x, 0, -1.4), x) for x in (-2.35, 2.35)]
        shelves(b, 2.8, -4.4, -0.8, 1, 9, lambda q, k: b.put("cotton_jar", q, face(q) + r.normal(0, 0.15), tint=pale(k, 0.35)), (0.8, 1.35, 1.9))
    # TEA
    with inn(F[1], -1, 6.0):
        counter(b, (0, 0, -4.6), 4.6, 0.9, 5); counter(b, (0, 0, -2.4), 1.6, 0.86, 6)
        for k in range(9): tin((-2.0 + k * 0.50 + r.normal(0, 0.03), 0.912, -4.56 + r.normal(0, 0.05)), k)
        for s in (-1, 1): shelves(b, 2.8, -4.2, -0.7, s, 11 + s, tin, (0.7, 1.15, 1.6, 2.05))
        b.put("teapot", (-0.2, 0.872, -2.4), 0.4); [b.put("teacup", (0.25 + k * 0.24, 0.872, -2.3 - k * 0.14), k * 2.0) for k in range(2)]
        for x, z in ((-1.5, -1.5), (1.45, -3.1)): b.put("stool", (x, 0, z), x)
        b.box((0, 0.008, -2.2), (3.0, 0.016, 2.0), (0.56, 0.62, 0.52), CLOTH, -0.02); [b.tube([(x, 3.5, -2.4), (x, 2.45, -2.4)], 0.005, DARKM, CLOTH, 5) for x in (0.0,)]; b.put("tin_shade", (0, 2.215, -2.4)); b.lump((0, 2.272, -2.4), (0.040, 0.036, 0.040), (1.0, 0.90, 0.72), LIT, 0.0, 1, (6, 9)); b.now.patches[-1].k = 2.0
    # the one that's free
    with inn(F[1], 1, -6.0):
        counter(b, (0, 0, -4.6), 4.6, 0.8, 7); counter(b, (-2.1, 0, -2.4), 0.9, 0.8, 8); counter(b, (2.0, 0, -1.6), 1.0, 0.95, 9)
        b.put("teacup", (-0.7, 0.812, -4.5), 0.0, big=1.4); b.put("teapot", (-0.25, 0.812, -4.6), 0.6, big=1.3); b.put("till", (2.0, 0.963, -1.62), 0.0); b.put("pillow_plain", (-2.1, 0.94, -2.4), 0.2, (0, 0.05), 0.86, (1.0, 0.98, 0.96)); [b.put("cloth_roll", (-2.05, y, z), t, tint=c) for y, z, t, c in ((0.0, -1.70, 0.03, (1, 1, 1)), (0.0, -1.51, -0.04, (0.86, 0.95, 0.98)), (0.150, -1.605, 0.02, (1.0, 0.93, 0.89)))]
        shelves(b, 2.8, -4.2, -0.8, -1, 14, box_, (1.0, 1.55, 2.1)); shelves(b, 2.8, -4.2, -2.4, 1, 15, box_, (0.8, 1.4, 2.0)); [paper_bag(b, (x, 0, z), t, c) for x, z, t, c in ((0.9, -2.2, 0.3, PINK), (1.15, -2.45, -0.4, (0.80, 0.66, 0.50)), (-0.6, -3.7, 0.1, SAGE))]
    # SEEDS
    with inn(F[0], 1, 6.0):
        counter(b, (0, 0, -4.6), 4.6, 0.9, 10); [b.put("seed_rack", (-1.84 + k * 0.92, 0.912, -4.52), r.normal(0, 0.02)) for k in range(5)]
        for s in (-1, 1): shelves(b, 2.8, -4.2, -0.8, s, 17 + s, lambda q, k: (b.put("flower_pot", q, k * 1.7, tint=mix((1, 1, 1), r.uniform(0.85, 1.0))), blades(b, (q[0], q[1] + 0.12, q[2]), 2000 + k, 0.24, 3) if k % 2 else None)[1], (0.6, 1.2, 1.8))
        for j in range(26): a = r.uniform(0, 6.28); q = np.sqrt(r.uniform(0, 1)); sliver(b, (math.cos(a) * q * 2.1, 0.005, -2.4 + math.sin(a) * q * 1.8), r.uniform(0, 6), r.uniform(0.07, 0.20), r.uniform(0.015, 0.04), (0.66, 0.50, 0.38), BOARD, j, (r.normal(0, 0.12), r.normal(0, 0.12)))
        [fern(b, (x, 0, z), 60 + j, 0.62, 8, 0.5) for j, (x, z) in enumerate(((-1.7, -3.6), (1.6, -3.4), (0.5, -1.3), (-2.3, -1.6)))]; b.put("bucket", (2.2, 0, -1.5), 0.6)
    # UMBRELLAS, all of them open, all on the ceiling
    with inn(F[0], -1, 12.0):
        for k in range(6):
            p = np.array([-1.9 + (k % 3) * 1.9, 2.55 + 0.15 * math.sin(k * 2.0), -1.5 - (k // 3) * 2.0]); t = (r.normal(0, 0.07), r.normal(0, 0.07)); b.put("umbrella_a" if (k * 5) % 3 else "umbrella_b", p, k * 0.7, t, 1.0, pale(k * 2 + 1, 0.35)); m = rot(t[0], k * 0.7, t[1]) @ np.array([0, 0.555, 0]); b.tube([p + m, (p[0] + m[0], 3.5, p[2] + m[2])], 0.004, STEEL_, METAL, 4)
        for s in (-1, 1): b.put("umbrella_tub", (s * 2.2, 0, -4.4), s * 1.1)
        counter(b, (0, 0, -4.6), 2.6, 0.9, 12)


def paper_bag(b, p, t, col): b.put("paper_bag", p, t, tint=soft(col, 0.9))


def railing(b, a, e):
    """Glass in a shoe, a wooden rail on brass."""
    a, e = np.asarray(a, float), np.asarray(e, float); d = unit(e - a); L = np.linalg.norm(e - a); n = max(1, int(round(L / 1.55))); w = L / n; t = math.atan2(-d[2], d[0])
    for i in range(n): b.put("rail_bay", a + d * i * w, t, big=(w / 1.55, 1, 1)); b.box(a + d * (i + 0.5) * w + [0, 0.565, 0], (w - 0.022, 0.93, 0.014), (0.90, 0.95, 0.94), GLASS, t)
    b.box(e + [0, 0.56, 0] - d * 0.012, (0.022, 1.00, 0.045), BRASS, METAL, t, r=0.004)


def planter(b, c, r, i):
    c = np.asarray(c, float); s = np.random.default_rng(40 + i)
    b.put("bowl", c, i * 1.1, big=(r, 1, r), tint=[(1.0, 0.95, 0.92), (0.92, 0.85, 0.83), (1.0, 1.0, 0.96)][i % 3]); b.lathe(c + [0, 0.455, 0], (0, 1, 0), [(0, r * 0.95), (0.03, r * 0.6), (0.06, r * 0.25), (0.065, 0.0)], (0.34, 0.27, 0.21), EARTH, 24, caps=False)
    for k in range(int(r * 26)): a = s.uniform(0, 6.28); q = r * 0.92 * math.sqrt(s.uniform(0.1, 1)); p = c + [math.cos(a) * q, 0.47, math.sin(a) * q]; blades(b, p, i * 1000 + k, s.uniform(0.25, 0.55), 3, 0.5)
    for k in range(int(4 + r * 4)): a = k * 2.4 + i; q = r * s.uniform(0.45, 0.85); fern(b, c + [math.cos(a) * q, 0.48, math.sin(a) * q], i * 100 + k, s.uniform(0.38, 0.62), 7, s.uniform(0.35, 0.6))
    for k in range(int(3 + r * 5)): a = s.uniform(0, 6.28); hang(b, c + [math.cos(a) * r * 1.09, 0.53, math.sin(a) * r * 1.09], s.uniform(0.25, 0.50), i * 60 + k, 0.35, 2, 0.5)
    if i == 0: tree(b, c + [0, 0.45, 0], 9, 6.4, 2.9, 0.19, "broad", 0.40, hue=0.55, many=2.4, clear=0.42)
    elif r > 1.3: tree(b, c + [0, 0.45, 0], 20 + i, 3.0, 1.2, 0.075, "slim", 0.32, hue=0.5, many=1.5, clear=0.4)
    else: bush(b, c + [0, 0.45, 0], 30 + i, (0.52, 0.80, 0.52), "broad", 0.18, 190, 0.15, 0.55)


def seat_(b, p, t, i): b.put("mall_bench", p, t, tint=mix((1, 1, 1), 0.92 + 0.08 * (i % 2)))


def trolley(b, p, t, tilt=(0, 0)): b.put("trolley", p, t, tilt)


def cafe(b, p, t, i):
    r = np.random.default_rng(i)
    with at(b, p, t):
        b.put("cafe_table", (0, 0, 0), i * 0.9)
        for k in range(2 + i % 2):
            a = k * 2.3 + r.uniform(0, 0.6); q = (math.sin(a) * 0.62, 0, math.cos(a) * 0.62); fall = i == 2 and k == 0
            b.put("cafe_chair", q if not fall else (q[0] * 1.5, 0.21, q[2] * 1.5), a + math.pi + r.normal(0, 0.3), (0, 0) if not fall else (-1.45, 0.1))


def car(b, p, col, i):
    """Mostly garden now. Its nose is at -z."""
    r = np.random.default_rng(i)
    with at(b, p):
        b.put("car", tint=near(col, (0.93, 0.92, 0.90))); zc = [(-0.76, 0.805), (-0.22, 1.235), (0.98, 1.255), (1.40, 0.83)]; xs = (0.77, 0.60, 0.61, 0.76)          # what glass there is
        for s in (-1, 1): A = [np.array([s * xs[k] * 0.995, zc[k][1], zc[k][0]]) for k in range(4)]; q = [A[0], A[3], A[2], A[1]]; q = q if s < 0 else q[::-1]; b.quad(*q, (0.80, 0.88, 0.88), GLASS)
        for k, (u, v) in enumerate(((0, 1), (3, 2))): q = [(-xs[u] * 0.97, zc[u][1], zc[u][0]), (xs[u] * 0.97, zc[u][1], zc[u][0]), (xs[v] * 0.97, zc[v][1], zc[v][0]), (-xs[v] * 0.97, zc[v][1], zc[v][0])]; b.quad(*(q[::-1] if k == 0 else q), (0.80, 0.88, 0.88), GLASS)
        for k in range(9): blades(b, (r.uniform(-0.6, 0.6), 0.70, r.uniform(-1.75, -0.95)), i * 100 + k, r.uniform(0.35, 0.55), 3)
        [hang(b, (s * 0.80, 0.82, z), 0.45, i * 50 + abs(int(z * 9)), 0.4, 3) for s, z in ((-1, -1.5), (1, -1.1), (1, -1.6))]; ivy(b, (0.62, 1.27, 0.9), (0, 0, -1), (0.35, -0.94, 0), (0.94, 0.35, 0), 1.1, 0.7, i, 16, 0.22, off=0.02); [fern(b, (r.uniform(-0.4, 0.4), 0.60, z), i * 9 + int(z * 10), 0.42, 6) for z in (0.1, 1.0)]


def lamp_post(b, p): q = np.asarray(p, float); b.put("lever_post", q); cable(b, [q + [0.17, 0.015, 0], q + [0.5, 0.012, 0.16], q + [1.1, 0.012, 0.05]], 0.010, (0.24, 0.23, 0.25), 0.0)


@place("mall")
def mall(b, tape):
    fronts = lambda x, y, z: 11.55 < abs(x) < 18.2 and abs(z) < 15.06 and y > -0.35 and not (x < 0 and y < 5.05 and abs(z) < 3.06)
    def skip(name, q):
        if name != "d7": return name in ("d2", "d3", "d4")
        if q[0] == "model": return False
        m = np.vstack([np.array(q[1]).reshape(3, 4), [0, 0, 0, 1]]); w = lambda p: (m @ np.array([*p, 1.0]))[:3]
        if q[0] == "box":
            c, z, k = w(q[2]), q[3], q[5]
            if fronts(*c): return True
            if abs(c[0]) > 11.9 and abs(c[1] - 14.9) < 0.01 and z[2] > 50: return True
            if k == GLASS and z[1] > 0.9: return True
            if k == METAL and abs(z[1] - 0.08) < 1e-3 and abs(q[4][0] - 0.80) < 0.01 and c[0] > -12.3: return True
            if k == BOARD and abs(z[0] - 1.9) < 1e-3 and abs(z[2] - 0.52) < 1e-3: return True
            if abs(z[0] - 1.6) < 1e-3 and abs(z[1] - 0.40) < 1e-3 and abs(z[2] - 0.40) < 1e-3: return True
            if c[1] < -0.5 and any(np.abs(np.array(z) - d).max() < 1e-3 for d in ((1.75, 0.55, 4.0), (1.5, 0.50, 2.0), (1.52, 0.32, 1.8))): return True
            if c[1] < -4.9 and k == GRASS: return True
            if abs(z[0] - 24.0) < 1e-3 and abs(z[2] - 18.0) < 1e-3 and c[1] > 14: return True          # (the terrace: its end's right on the face of the wall)
            if c[1] > 15 and abs(z[0] - 1.6) < 1e-3 and abs(z[2] - 5.0) < 1e-3: return True
        if q[0] in ("post", "tri", "lump", "quad", "arch"):
            c = w(q[2]) if q[0] != "post" else (w(q[2]) + w(q[3])) / 2
            if q[0] != "arch" and q[0] != "quad" and fronts(*c): return True
            if q[0] == "post":
                a, e = w(q[2]), w(q[3])
                if min(a[1], e[1]) > 14.95 and max(abs(a[0]), abs(e[0])) < 12.1 and max(abs(a[2]), abs(e[2])) < 26.1: return True
                if abs(q[4] - 0.31) < 1e-3 and c[1] < -4: return True
                if any(np.hypot(c[0] - p[0][0], c[2] - p[0][2]) < 0.02 and abs(c[1] - p[0][1] - 0.3) < 0.3 for p in PLANTERS): return True
                if any(np.hypot(c[0] - p[0], c[2] - p[2]) < 0.02 and p[1] - 0.1 < c[1] < p[1] + 1.5 for p in AT): return True
        return False
    def paint(c, k):
        if k == SLAB and abs(c[0] - 0.93) < 0.005 and abs(c[2] - 0.84) < 0.005: return (0.90, 0.84, 0.80)
        return c
    b.read(tape, skip, paint); main = b.now; r = np.random.default_rng(12); b.tiny = 0.14; b.cell = 14.0; b.where = lambda c: "shaft" if c[0] < -12.05 and abs(c[2]) < 2.1 and c[1] < 5 else "under" if c[1] < -0.41 else "roof" if c[2] > 26.45 else ""; thing = {t.name: t for t in b.things}
    for n, l, h in (("d2", 2.4, 2.6), ("d3", 2.4, 2.6), ("d4", 6.0, 3.0)):          # the shutters that move
        b.now = thing[n]; slats(b, 0.0, l, 0.12, h, 0.0, (0.80, 0.78, 0.76)); slats_back(b, l, h); [b.put("shutter_foot", (l / 2, 0.056, e * 0.004), t, big=(l / 5.34, 1, 1.1), tint=(1.0, 0.86, 0.52)) for e, t in ((1, 0.0), (-1, math.pi))]
    b.now = main; shops(b)
    # between the floors, outside the shops: a moulding, all along
    for f in (1, 2):
        for s in (-1, 1): b.span((s * 11.90, F[f] - 0.42, -15.0), (s * 12.3, F[f] - 0.002, 15.0), CREAM, PLAIN); b.span((s * 11.84, F[f] - 0.16, -15.0), (s * 11.92, F[f] - 0.06, 15.0), mix(CREAM, 0.97), PLAIN)
    for s in (-1, 1): b.span((s * 11.90, 14.6, -L_), (s * 12.35, 15.10, L_), CREAM, PLAIN); b.span((s * 11.72, 14.86, -L_), (s * 11.95, 15.02, L_), (0.70, 0.62, 0.60), METAL); b.span((s * 11.82, 14.62, -L_), (s * 11.92, 14.72, L_), mix(CREAM, 0.97), PLAIN)
    for s in (-1, 1):                         # the plain ends: panels, a rail, a skirting
        for f in range(3):
            for z0, z1 in ((-25.9, -15.35), (15.35, 25.9)):
                x = s * (W - 0.0) if s > 0 else -W; o = -s
                if s > 0 and f and z0 > 0: z1 = 16.7 if f == 2 else 16.6          # (the back stairs begin here)
                n = 3 if z1 > 20 or z0 < 0 else 1; w = 2.9 if n == 3 else z1 - z0 - 0.24
                b.box((x + o * 0.015, F[f] + 0.10, (z0 + z1) / 2), (0.03, 0.20, z1 - z0), (0.62, 0.50, 0.46), MARBLE, r=0.006)
                for k in range(n): zc = z0 + (k + 0.5) * (z1 - z0) / n; [b.box((x + o * 0.012, y, zc), (0.024, 0.045, w), mix(CREAM, 1.02), PLAIN, r=0.010) for y in (F[f] + 0.75, F[f] + 3.9)]; [b.box((x + o * 0.012, F[f] + 2.325, zc + e * w / 2), (0.024, 3.195, 0.045), mix(CREAM, 1.02), PLAIN, r=0.010) for e in (-1, 1)]; b.box((x + o * 0.004, F[f] + 2.325, zc), (0.008, 3.06, w - 0.1), mix([PINK, SAGE][(k + f) % 2], 1.03), PLAIN, r=0.002)
                b.box((x + o * 0.03, F[f] + 1.02, (z0 + z1) / 2), (0.06, 0.05, z1 - z0), OAK, BOARD, r=0.014)
    # columns, from the floor to the glass
    for x, z in POSTS:
        for f in range(3):
            y = F[f]; b.put("col_base", (x, y, z)); b.lathe((x, y + 0.20, z), (0, 1, 0), [(0, 0.21), (3.95, 0.195)], (0.93, 0.87, 0.82), PLAIN, 26, caps=False); b.put("col_head", (x, y + 4.12, z), f * 0.0)
            b.lathe((x, y + 0.98, z), (0, 1, 0), [(0, 0.208), (0.01, 0.216), (0.05, 0.216), (0.06, 0.206)], BRASS, METAL, 26, caps=False); b.solid((x - 0.21, y, z - 0.21), (x + 0.21, y + 4.6, z + 0.21))
        s = np.sign(x)
        for dx, dz in ((-1, -1.2), (1, -1.2), (-1, 1.2), (1, 1.2)): q = np.array([x + dx * 2.0, 0, z + dz * 1.27]); q[1] = EAVE + (RIDGE - EAVE) * (1 - abs(q[0]) / W) - 0.12; b.tube([(x, 14.5, z), (x + dx * 0.35, 15.5, z + dz * 0.25), q], [0.075, 0.06, 0.045], BONE, METAL, 8) if abs(q[2]) < 25.8 else None
        b.lathe((x, 14.4, z), (0, 1, 0), [(0, 0.20), (0.25, 0.10), (0.35, 0.0)], BONE, METAL, 16, caps=False)
    # the roof: what's left of the glass is only its frame, and half the blinds
    tl = math.atan2(RIDGE - EAVE, W); q = lambda s, v, z, up=0.0: np.array([s * (W * (1 - v) + up * math.sin(tl) * 1.0), EAVE + (RIDGE - EAVE) * v + up * math.cos(tl), z])
    for i in range(18):
        z = -L_ + i * BAY
        for s in (-1, 1): b.box(q(s, 0.5, z), (SL + 0.05, 0.17, 0.085), BONE, METAL, tilt=(0, 0, -s * tl), r=0.012); b.box(q(s, 0.5, z, -0.10), (SL + 0.02, 0.025, 0.13), BONE, METAL, tilt=(0, 0, -s * tl), r=0.006)
        if i % 3 == 0: b.tube([q(-1, 0.02, z), (-4.0, 16.0, z), (4.0, 16.0, z), q(1, 0.02, z)], 0.018, (0.60, 0.58, 0.58), METAL, 6); [b.tube([(x, 16.0, z), q(np.sign(x), 1 - abs(x) / W, z)], 0.014, (0.60, 0.58, 0.58), METAL, 6) for x in (-4.0, 4.0)]
        if i < 17:
            for s in (-1, 1): [b.box(q(s, 0.5, z + BAY * f, 0.06), (SL, 0.05, 0.030), BONE, METAL, tilt=(0, 0, -s * tl), r=0.0, faces="yYzZ") for f in (0.3333, 0.6667)]
    for s in (-1, 1): [b.box(q(s, v, 0, 0.02), (0.075, 0.12, 52.0), BONE, METAL, tilt=(0, 0, -s * tl), r=0.010) for v in (0.17, 0.34, 0.51, 0.68, 0.85)]
    b.box((0, RIDGE - 0.02, 0), (0.24, 0.22, 52.0), BONE, METAL, r=0.02); b.box((0, RIDGE + 0.14, 0), (0.50, 0.03, 52.0), mix(BONE, 0.9), METAL)
    for s in (-1, 1):                         # the glass still in it, here and there
        for k in range(46): i, j, v = r.integers(17), r.integers(3), r.integers(6); a, c = v / 6 + 0.004, (v + 1) / 6 - 0.004; z0 = -L_ + i * BAY + j * BAY / 3 + 0.03; z1 = z0 + BAY / 3 - 0.06; f = [q(s, a, z0, 0.09), q(s, a, z1, 0.09), q(s, c, z1, 0.09), q(s, c, z0, 0.09)]; b.quad(*(f if s < 0 else f[::-1]), (0.90, 0.95, 0.96), GLASS); b.quad(*(f[::-1] if s < 0 else f), (0.90, 0.95, 0.96), GLASS)
    def blind(s, i, v0, v1):
        z0, z1 = -L_ + i * BAY + 0.06, -L_ + (i + 1) * BAY - 0.06; m, n = max(4, int((v1 - v0) * 22)), 9; V = np.linspace(v0, v1, m); Z = np.linspace(z0, z1, n); c = r.uniform(0.94, 1.0); P, C = [], []
        for a, v in enumerate(V):
            wave = abs(math.sin(v * 6 * math.pi)); sag = 0.05 + 0.13 * wave; P.append([q(s, v, z, -0.13 - sag * (1 - (2 * j / (n - 1) - 1) ** 2) * 0.9) for j, z in enumerate(Z)]); warm = np.array((1.0, 0.84, 0.70) if s < 0 else (0.90, 0.72, 0.72)); C.append([np.clip(warm * c * (0.80 + 0.20 * wave) * (0.93 + 0.07 * math.cos((j / (n - 1) - 0.5) * 3.0)) * (1.0 - 0.05 * ((j * 5 + a * 3) % 4 == 0)), 0, 1) for j in range(n)])
        P = np.array(P); g = grid(P, None, P[..., :2] * 0, 3, 3, (1, 1, 1), LIT, 0.62 if s < 0 else 0.42); g.col = np.array(C).reshape(-1, 3); w = np.cross(g.P[g.F[0][1]] - g.P[g.F[0][0]], g.P[g.F[0][2]] - g.P[g.F[0][0]]); g.F = g.F if w[1] < 0 else g.F[:, ::-1].copy(); b.add(g)
        b.k = 0.0; f = [q(s, v0, z0 - 0.05, -0.02), q(s, v0, z1 + 0.05, -0.02), q(s, v1, z1 + 0.05, -0.02), q(s, v1, z0 - 0.05, -0.02)]; f = f if s < 0 else f[::-1]; b.quad(*f, (0.8, 0.7, 0.6), PLAIN); b.quad(*f[::-1], (0.8, 0.7, 0.6), PLAIN); b.k = 1.0
        for v in (v0, v1): b.box(q(s, v, (z0 + z1) / 2, -0.15), (0.03, 0.03, z1 - z0), OAK, BOARD, tilt=(0, 0, -s * tl))
    gaps = {i: (a, c) for i, a, c in OPEN}
    for i in range(17):
        a, c = gaps.get(i, (0.5, 0.5))
        if i not in gaps: blind(-1, i, 0.0, 1.0)
        else: blind(-1, i, 0.0, a) if a > 0.02 else None; blind(-1, i, c, 1.0) if c < 0.98 else None
        if i in (2, 6, 11, 14): blind(1, i, 0.35 if i % 4 else 0.0, 1.0)
    # rails, planters, somewhere to sit
    x, z = HX, HZ
    R2 = [((x, -z), (x, z)), ((-x, -z), (-x, z)), ((-x, -z), (x, -z)), ((-x, z), (-5.6, z)), ((-3.2, z), (x, z))]; R1 = [((x, -z), (x, z)), ((-x, -z), (-x, 0)), ((-x, 6.4), (-x, z)), ((-x, z), (x, z)), ((-x, -z), (3.2, -z)), ((5.6, -z), (x, -z)), ((-2.8, 0), (-2.8, 6.4)), ((-x, 0), (-2.8, 0)), ((-3.2, 6.4), (-2.8, 6.4)), ((-x, 6.4), (-5.6, 6.4))]
    for f, l in ((1, R1), (2, R2)): [railing(b, (a[0], F[f], a[1]), (e[0], F[f], e[1])) for a, e in l]
    for i, (c, q_) in enumerate(PLANTERS): planter(b, c, q_, i)
    for i, (p, t) in enumerate(BENCHES): seat_(b, p, t, i)
    for p in AT: lamp_post(b, p)
    # the floors: bands of darker stone, a sun in the middle of the ground floor; the edges of the drop
    rose, sage, deep = (0.80, 0.62, 0.58), (0.60, 0.68, 0.62), (0.52, 0.42, 0.42); band = lambda x0, z0, x1, z1, y, c: b.span((x0, y - 0.01, z0), (x1, y + 0.0035, z1), c, MARBLE, "Y", r=0.0)
    for f in range(3):
        y = F[f]
        for s in (-1, 1):
            band(min(s * 11.35, s * 11.05), -15, max(s * 11.35, s * 11.05), 15, y, rose); band(min(s * 6.75, s * 6.45), -15, max(s * 6.75, s * 6.45), 15, y, rose)
            for k in range(6): zc = -15 + k * 6.0; band(min(s * 11.05, s * 6.75), zc - 0.10, max(s * 11.05, s * 6.75), zc + 0.10, y, sage if k % 2 else rose)
            for k in range(5): zc = -12 + k * 6.0; b.lathe((s * 8.9, y - 0.004, zc), (0, 1, 0), [(0.0075, 0.62), (0.0075, 0.50)], deep, MARBLE, 28, caps=False) if f else None; b.lathe((s * 8.9, y - 0.004, zc), (0, 1, 0), [(0.0075, 0.24), (0.0076, 0.0)], sage, MARBLE, 20, caps=False) if f else None
        for z0, z1 in ((-25.3, -25.0), (-16.0, -15.7), (15.7, 16.0), (25.0, 25.3)): band(-11.05, z0, 11.05 if not (f == 2 and z0 > 15) else 9.4, z1, y, rose)
        if f:                                 # what you see of the edge from below: a lip, a strip of brass, and pipes behind it
            for s in (-1, 1): b.span((s * 5.985, y - 0.42, -15.02), (s * 5.93, y + 0.0, 15.02) if not (f == 1 and s < 0) else (s * 5.93, y, 0.0), CREAM, PLAIN); b.span((s * 5.94, y - 0.12, -15), (s * 5.915, y - 0.08, 15) if not (f == 1 and s < 0) else (s * 5.915, y - 0.08, 0.0), BRASS, METAL)
            for zz in (-15.0, 15.0): s = np.sign(zz); b.span((-6.0, y - 0.42, zz - s * 0.015), (6.0, y, zz - s * 0.07), CREAM, PLAIN)
            if f == 1: b.span((-5.985, y - 0.42, 6.4), (-5.93, y, 15.0), CREAM, PLAIN)
    c0 = np.array([0, -0.004, 4.0]); b.lathe(c0, (0, 1, 0), [(0.0075, 4.6), (0.0075, 4.35)], rose, MARBLE, 64, caps=False); b.lathe(c0, (0, 1, 0), [(0.0075, 3.2), (0.0075, 3.05)], deep, MARBLE, 56, caps=False)
    for k in range(24): a = 2 * math.pi * k / 24; d, e = np.array([math.cos(a), 0, math.sin(a)]), np.array([-math.sin(a), 0, math.cos(a)]); l = 1.0 if k % 2 else 0.55; p = c0 + [0, 0.0078, 0]; g = Patch(np.array([p + d * 3.25 - e * 0.22, p + d * (3.25 + l), p + d * 3.25 + e * 0.22]), np.tile([0, 1.0, 0], (3, 1)), np.array([(0, 0), (l, 0.2), (0, 0.4)]), np.array([(0, 0), (l, 0.2), (0, 0.4)]), np.array([[0, 1, 2]]), l, 0.45, sage if k % 2 else rose, MARBLE); n_ = np.cross(g.P[1] - g.P[0], g.P[2] - g.P[0]); g.F = g.F if n_[1] > 0 else g.F[:, ::-1].copy(); b.add(g)
    # under each floor: rings where lamps were, pipes, things to put out fires with
    for f in (1, 2):
        y = F[f] - 0.4
        for s in (-1, 1):
            for z in np.arange(-13.5, 14, 3.0): b.put("downlight", (s * 9.0, y, z), z)
            for z in np.arange(-12.0, 13, 6.0): 
                with at(b, (s * 7.6, y, z)): sprinkler(b)
            b.tube([(s * 11.4, y - 0.09, -14.8), (s * 11.4, y - 0.09, 14.8)], 0.030, (0.70, 0.32, 0.28), METAL, 8); [b.box((s * 11.4, y - 0.05, z), (0.03, 0.10, 0.03), STEEL_, METAL) for z in np.arange(-13, 14, 3.2)]
        for z in (-10.5, 10.5):
            with at(b, (8.2 if z < 0 else -8.2, y, z)): dome(b)
        b.put("vent", (0, y, -20.0 if f == 1 else 20.5), 0.0, (math.pi / 2, 0), (2.0, 3.0, 1.0))
    for (x, y, z), t, k in (((-9.0, 9.6, -2.0), 0.0, 1), ((9.0, 4.6, -11.0), 0.0, -1), ((9.0, 9.6, 10.0), 0.0, -1), ((0.0, 4.6, 18.5), math.pi / 2, 1)):          # signs to somewhere
        b.put("way_sign", (x, y - 0.95, z), t, big=(k, 1, 1) if k > 0 else (1, 1, 1))
    # banners down the middle, and a clock
    for x, z, y0, y1, k in ((-2.6, -10.4, 16.0, 11.4, 0), (2.5, -3.6, 15.7, 10.2, 1), (-2.3, 9.4, 16.2, 11.8, 2), (2.9, 8.2, 15.4, 10.6, 3)):
        c = [PINK, (0.92, 0.80, 0.58), SAGE, (0.80, 0.66, 0.74)][k]; t = r.normal(0, 0.10); b.put("banner_a" if k % 2 else "banner_b", (x, y0, z), -t, big=(1, (y0 - y1) / 5.0, 1), tint=soft(c, 0.45)); [b.tube([(x + e * 0.62 * math.cos(t), y0, z + e * 0.62 * math.sin(t)), (x + e * 0.3, EAVE + (RIDGE - EAVE) * (1 - abs(x + e * 0.3) / W) - 0.05, z)], 0.005, DARKM, METAL, 4) for e in (-1, 1)]
    b.tube([(0, RIDGE - 0.1, -8.0), (0, 13.75, -8.0)], 0.022, DARKM, METAL, 8); b.put("big_clock", (0, 13.05, -8.0))
    # the far wall: three blind arches, like the ones on the roof
    for x, w_ in ((-7.4, 2.3), (0.0, 3.2), (7.4, 2.3)):
        y = 6.2 if x else 8.2; hoop(b, x, y, w_ - 0.0, 0.28, -L_, -L_ + 0.14, mix(CREAM, 1.02), PLAIN, n=26); hoop(b, x, y, w_ + 0.36, 0.08, -L_, -L_ + 0.08, mix(CREAM, 1.02), PLAIN, n=26); a = np.linspace(0, math.pi, 25); P = np.array([[(x, y, -L_ + 0.012)] * 25, [(x + math.cos(t) * w_, y + math.sin(t) * w_, -L_ + 0.012) for t in a]]); sheet(b, P, [(0.90, 0.72, 0.70), (0.93, 0.78, 0.66)][x == 0], PLAIN, False); g = b.now.patches[-1]
        if g.N[:, 2].mean() < 0: g.N = -g.N; g.F = g.F[:, ::-1].copy()
        b.box((x, y / 2, -L_ + 0.006), (2 * w_, y, 0.012), [(0.90, 0.72, 0.70), (0.93, 0.78, 0.66)][x == 0], PLAIN, faces="Z", r=0.0); [b.box((x + s * (w_ + 0.14), y / 2, -L_ + 0.07), (0.28, y, 0.14), mix(CREAM, 1.02), PLAIN, r=0.01) for s in (-1, 1)]; [b.put("arch_head", (x + s * (w_ + 0.14), y, -L_ + 0.05), big=(0.95, 1.2, 0.8)) for s in (-1, 1)]; [b.put("arch_foot", (x + s * (w_ + 0.14), 0.0, -L_ + 0.05), big=(0.80, 1.0, 0.72)) for s in (-1, 1)]; b.put("keystone", (x, y + w_ + 0.10, -L_ + 0.09), big=(1.4, 1.2, 1.0))
    b.box((0, 0.10, -L_ + 0.02), (23.9, 0.20, 0.04), (0.62, 0.50, 0.46), MARBLE)
    # escalators: rubber, brushes, the plates you step on to, lamps along the side
    for x, y1, y0, z1, z0 in ((-4.4, F[2], F[1], HZ, 6.4), (4.4, F[1], F[0], -HZ, -6.4)):
        s = np.sign(z0 - z1); d = unit([0, y0 - y1, z0 - z1])
        for e in (-1.05, 1.05):
            a, c = np.array([x + e, y1 + 0.955, z1]), np.array([x + e, y0 + 0.955, z0]); up_, dn = a - np.array([0, 0, s * 0.55]), c + np.array([0, 0, s * 0.55]); curl = [np.array([x + e, y1 + 0.955 - 0.24 * (1 - math.cos(t)), z1 - s * (0.55 + 0.24 * math.sin(t))]) for t in np.linspace(0.3, math.pi, 6)]; curl2 = [np.array([x + e, y0 + 0.955 - 0.24 * (1 - math.cos(t)), z0 + s * (0.55 + 0.24 * math.sin(t))]) for t in np.linspace(0.3, math.pi, 6)]
            b.tube(curl[::-1] + [up_, a, c, dn] + curl2, 0.040, (0.17, 0.16, 0.18), PLAIN, 9, 0.10); b.tube([a - [0, 0.05, 0], c - [0, 0.05, 0]], 0.020, BRASS, METAL, 6)
            for y_, z_, q_ in ((y1, z1, -s), (y0, z0, s)): b.put("newel", (x + e, y_, z_), 0.0 if q_ > 0 else math.pi)
            i_ = -np.sign(e); m = (a + c) / 2; l = np.linalg.norm(a - c); t = math.atan2(-(c - a)[1], abs((c - a)[2])) * (s)
            for h, w, c_, k in ((-0.80, 0.05, (0.18, 0.17, 0.19), CLOTH), (-0.88, 0.09, STEEL_, METAL), (-0.17, 0.02, BRASS, METAL)): b.box(m + [i_ * 0.058, h, 0], (0.022, w, l), c_, k, tilt=(t, 0, 0), r=0.0)
            for f in np.linspace(0.08, 0.92, 6): b.box(a + (c - a) * f + [i_ * 0.054, -0.55, 0], (0.012, 0.05, 0.16), (0.96, 0.92, 0.84), PLAIN, tilt=(t, 0, 0))
        for yy, zz, q_ in ((y1, z1, -s), (y0, z0, s)): b.put("comb", (x, yy, zz), 0.0 if q_ > 0 else math.pi)
    # things that were left
    trolley(b, (3.9, 0, 19.5), 0.6); trolley(b, (4.35, 0, 18.75), 0.75); trolley(b, (-8.9, 0.32, -9.4), 2.0, (0.0, 1.45)); trolley(b, (9.6, 5, 13.2), 2.4)
    for i, (x, z, t) in enumerate(((-3.6, 19.0, 0.2), (-6.4, 21.2, 1.4), (-2.4, 22.8, 2.5), (-8.8, 18.2, 0.8), (3.6, -19.4, 1.1), (6.8, -21.6, 2.0))): cafe(b, (x, 0, z), t, i)
    for x, y, z in ((7.2, 0, 11.4), (-7.1, 5, 13.6), (7.2, 5, -13.0), (-7.2, 10, 11.0), (7.2, 10, -11.6), (10.9, 0, -17.0)):
        with at(b, (x, y, z), x + z): bin_(b)
    b.put("directory", (10.4, 5, -1.2), -math.pi / 2)
    with at(b, (-1.9, 0, -10.2), 0.35): kiosk(b)
    for k in range(3):                      # sweets for a coin
        with at(b, (-11.35, 10, -2.3 + k * 0.42), math.pi / 2): b.put("gumball", tint=soft([(0.78, 0.30, 0.26), (0.90, 0.72, 0.36), (0.42, 0.56, 0.60)][k], 0.9)); b.lathe((0, 0.88, 0), (0, 1, 0), [(0, 0.10), (0.05, 0.150), (0.13, 0.165), (0.22, 0.14), (0.27, 0.08)], (0.93, 0.95, 0.95), GLASS, 18, caps=False)
    with at(b, (9.3, 10, -13.5), 0.5): wet_floor(b)
    with at(b, (8.6, 10, -13.0)): bucket(b)
    b.put("carton_a", (-10.2, 5, 4.4), 0.9); b.put("carton_b", (-10.18, 5.342, 4.42), 0.6); b.put("carton_b", (-9.75, 5, 4.75), 2.2)
    for x, y, z, t, c in ((9.3, 10, 1.55, 0.3, PINK), (-8.4, 5, 11.7, 1.1, (0.80, 0.66, 0.50)), (3.0, 0, 8.9, -0.3, SAGE)): paper_bag(b, (x, y, z), t, c)
    for i in range(70):                     # what's blown in: leaves and paper
        f = int(r.integers(3)); x, z = r.uniform(-11, 11), r.uniform(-24, 24)
        if f and abs(x) < 6.2 and abs(z) < 15.2: continue
        if f == 2 and x > 9 and z > 15.5: continue
        if i % 7 == 0:
            with at(b, (x, F[f] + 0.006, z), r.uniform(0, 6)): paper(b)
        else: b.box((x, F[f] + 0.012, z), (r.uniform(0.05, 0.09), 0.003, r.uniform(0.03, 0.05)), mix([(0.72, 0.52, 0.26), (0.62, 0.38, 0.22), (0.56, 0.54, 0.26)][i % 3], r.uniform(0.85, 1.1)), PLAIN, r.uniform(0, 6), tilt=(r.normal(0, 0.25), 0, r.normal(0, 0.25)), r=0.0)
    # and what's grown: down over the edges, up the columns, in from the roof
    for i, (x, z, d) in enumerate(((-5.9, -12.4, 1), (-5.9, -8.3, 1), (-5.9, -2.2, 1), (5.9, -9.6, -1), (5.9, -1.4, -1), (5.9, 6.9, -1), (5.9, 12.6, -1), (-5.9, 9.0, 1))):
        for f in ((1, 2) if i % 3 else (2,)):
            if f == 1 and x < 0 and 0 < z < 6.4: continue
            for k in range(3): hang(b, (x + d * 0.10, F[f] + 0.02, z + (k - 1) * 0.45 + r.normal(0, 0.1)), r.uniform(0.9, 2.6), i * 40 + f * 10 + k, r.uniform(0.45, 0.8), 4, r.uniform(0.35, 0.6))
            [blades(b, (x - d * 0.22, F[f], z + r.uniform(-0.8, 0.8)), i * 700 + f * 90 + k, r.uniform(0.25, 0.45), 3) for k in range(5)]
    for x in (-3.4, 0.4, 2.8): hang(b, (x, 14.95, 15.0 if False else -14.9 + 0 * x), 0.1, 5, 0.3, 1) if False else None
    for i, (bay, a, c) in enumerate(OPEN):
        z = -L_ + (bay + 0.5) * BAY
        for k in range(3): v = r.uniform(max(a, 0.03), min(c, 0.9)); p = q(-1, v, z + r.uniform(-1.2, 1.2), -0.05); hang(b, p, r.uniform(1.2, 3.2), 900 + i * 9 + k, r.uniform(0.4, 0.8), 4, r.uniform(0.4, 0.65))
    for i, (x, z) in enumerate(POSTS):
        if i % 3 == 1: continue
        f = (i * 2) % 3; [ivy(b, (x + math.cos(t) * 0.215, F[f] + 0.1, z + math.sin(t) * 0.215), (-math.sin(t), 0, math.cos(t)), (0, 1, 0), (math.cos(t), 0, math.sin(t)), 0.30, r.uniform(1.6, 3.8), i * 11 + int(t * 9), 16, 0.24, off=0.012) for t in np.linspace(0.3, 5.6, 5)]
    ivy(b, (-11.9, 5.1, -25.94), (1, 0, 0), (0, 1, 0), (0, 0, 1), 4.6, 6.4, 71, 120, 0.42, hue=0.5); ivy(b, (11.9, 10.05, -25.94), (-1, 0, 0), (0, 1, 0), (0, 0, 1), 4.2, 4.4, 73, 90, 0.40, hue=0.45); ivy(b, (11.94, 0.1, -25.8), (0, 0, 1), (0, 1, 0), (-1, 0, 0), 4.6, 3.8, 75, 90, 0.40, hue=0.45)
    terrace(b, r); below(b, r); staff(b, r)
    stand = [(x, F[f] + 1.6, z) for f in range(3) for x in (-10.5, -8.6, -7.0, 7.0, 8.6, 10.5) for z in range(-24, 25, 4) if not (f == 2 and x > 9 and z > 16)] + [(x, F[f] + 1.6, z) for f in range(3) for x in (-4, 0, 4) for z in (-24, -20, -17, 17, 20, 23)] + [(x, 1.6, z) for x in (-4, -1.5, 2.5, 5) for z in range(-13, 15, 4) if not (abs(x) < 3 and 1 < z < 7)] + [(x, ROOF + 1.6, z) for x in (-10, -6, -2, 2, 6, 10) for z in (28, 32, 36, 40, 42.5)] + [(0, y, z) for y, z in ((12, 18.5), (14, 21.5), (16, 25), (16.6, 27.5))]
    for (f, s, u), (how, _) in KNOWN.items():
        if how == 2: stand += [(s * (W + d), F[f] + 1.6, -12.0 + u * 6 + e) for d in (0.8, 2.0, 3.4) for e in (-1.6, 0, 1.6)]
    stand += [(-4.4, F[1] + 1.6 + t * 5, 6.4 + t * 8.6) for t in (0, 0.3, 0.6, 1)] + [(4.4, 1.6 + t * 5, -6.4 - t * 8.6) for t in (0, 0.3, 0.6, 1)] + [(-4.4, 6.6, 1.5), (-13.6, 1.6, 0.8), (-13.6, 1.6, -0.8), (-13.6, -3.4, 0.8), (8.6, 6.6, 25.0)] + [(x, 5.0 + (25.4 - z) / 8.5 * 5.0 + 1.6, z) for x in (10.4, 11.4) for z in (25.2, 23.6, 22.0, 20.4, 18.8, 17.4)] + [(x, PARK + 1.6, z) for x in range(-10, 24, 4) for z in (-11.5, -6, -2, 2, 6, 11.5)] + [(22.5, PARK + 1.6, -4), (26.0, PARK + 1.6, -4), (28.5, PARK + 1.6, -4)]
    def lit(p): c = p.P.mean(0); return 1.0 if p.thing.name == "d6" else 1.0
    def gain(p):
        c = p.P.mean(0)
        return 4.3 if c[1] < -0.42 else 0.46 if c[2] > 26.35 and c[1] > 14.5 else 1.0
    hidden = [((s * 12 - 0.12, y - 0.44, -26.1), (s * 12 + 0.12, y - 0.01, 26.1)) for s in (-1, 1) for y in (5.0, 10.0)] + [((-12.1, y - 0.44, s * 26 - 0.12), (12.1, y - 0.01, s * 26 + 0.12)) for s in (-1, 1) for y in (5.0, 10.0)]          # (inside the floors)
    hidden += [((x - 0.12, -0.65, -13.2), (x + 0.12, 0.0, 13.2)) for x in (-12, 24)] + [((-12.1, -0.65, s * 13 - 0.12), (24.1, 0.0, s * 13 + 0.12)) for s in (-1, 1)]          # and over the car park's ceiling
    hidden += [((11.9, 12.95, 16.8), (12.1, 13.45, 26.1)), ((9.7, 12.95, 25.9), (12.1, 13.45, 26.1))]          # and in the lid of the back stairs
    return dict(shut=hidden, gain=gain, size=2048, dens=24, glow=1.0, up=1.25, near=3.0, stand=stand, samples=70, tries=40, lit=lambda p: (5.5 if p.P[:, 1].mean() < -0.5 and p.w * p.h < 2 else 7.0 if p.w * p.h < 0.5 and abs(p.P[:, 0].mean()) > 12 and p.k == 1.0 else 1.0) * p.k, sky=lambda L: (sun(L, SUN, 4.2, (1.0, 0.72, 0.46), 0.014), sky(L, (0.96, 0.74, 0.80), 1.15), [pane_of_sky(L, (s * 9.0, 4.45, z), (-s * 0.12, -1.0, 0), 4.0, 9.0, 0.42, (1.0, 0.86, 0.80)) for s in (-1, 1) for z in (-18.0, -6.0, 6.0, 18.0)] + [pane_of_sky(L, (p[0] - 0.17, p[1], p[2]), (-1.0, -0.30, 0), 0.26, 0.26, 75.0, (1.0, 0.88, 0.70)) for p in STAFF]), lamps=[((p[0], p[1] + 1.55, p[2]), 0.10, 140.0) for p in AT] + [((-W + 0.34, 1.48, -2.25), 0.12, 100.0)], eyes=[((0.0, 7.4, -2.0), None, None)], look=((8.0, 11.6, 13.0), (-6.0, 9.0, -12.0)))


def slats_back(b, l, h):
    with at(b, (l, 0, 0), math.pi): slats(b, 0.0, l, 0.12, h, 0.0, (0.76, 0.74, 0.72))


STAFF = [(W, 8.02, 24.0), (W, 9.85, 20.9), (W, 11.90, 17.6)]          # (as in mall.gd)
def staff(b, r):
    """The back stairs: a painted band up both walls, a rail, lamps in cages with their pipe, what somebody's pinned up, what somebody's left."""
    top, foot, x0, x1 = 16.9, 25.4, 9.8, W; y = lambda z: 5.0 + (foot - z) / (foot - top) * 5.0; band = mix(SAGE, 0.86)
    for x, d in ((x1, -1), (x0, 1)):
        for k in range(6):                      # the band, in lengths (one goes round the corner onto the bottom step)
            za, zc = top + 0.02 + (foot - top) * k / 6, top + 0.02 + (foot - top) * (k + 1) / 6
            if d > 0 and zc > 24.0: zc = 24.0
            P = [np.array([x + d * 0.004, y(q) + e, q]) for q, e in ((za, -0.45), (zc, -0.45), (zc, 1.02), (za, 1.02))]; b.quad(*(P if d < 0 else P[::-1]), band, PLAIN)
            P = [np.array([x + d * 0.006, y(q) + e, q]) for q, e in ((za, 1.02), (zc, 1.02), (zc, 1.07), (za, 1.07))]; b.quad(*(P if d < 0 else P[::-1]), mix(SAGE, 0.55), PLAIN)
        z1 = foot - 0.1 if d < 0 else 23.9; b.tube([(x + d * 0.002, y(z1) + 0.93, z1), (x + d * 0.07, y(z1) + 0.93, z1), (x + d * 0.07, y(top + 0.3) + 0.93, top + 0.3), (x + d * 0.002, y(top + 0.3) + 0.93, top + 0.3)], 0.021, OAK, PLANK, 9, 0.04)
        for k in range(5): z = top + 0.7 + (z1 - top - 1.2) * k / 4; b.tube([(x, y(z) + 0.83, z), (x + d * 0.07, y(z) + 0.85, z), (x + d * 0.07, y(z) + 0.91, z)], 0.008, STEEL_, METAL, 6, 0.02)
    [b.put("cage_lamp", p, -math.pi / 2) for p in STAFF]
    q = [np.array(p) + [-0.02, 0.17, 0] for p in STAFF]; b.tube([q[0], q[0] + [0, 0.30, 0], q[1] + [0, 0.30, 0], q[2] + [0, 0.30, 0], q[2]], 0.012, (0.66, 0.67, 0.65), METAL, 6, 0.06); b.tube([q[1] + [0, 0.30, 0], q[1]], 0.012, (0.66, 0.67, 0.65), METAL, 6)
    for z, e, w, h, c, t in ((22.6, 1.42, 0.21, 0.30, (0.95, 0.93, 0.87), 0.03), (22.28, 1.46, 0.21, 0.30, (0.93, 0.87, 0.60), -0.05), (22.46, 1.13, 0.30, 0.21, (0.94, 0.91, 0.85), 0.02), (19.2, 1.55, 0.42, 0.30, (0.93, 0.80, 0.74), -0.02)):
        b.put("note_c" if w > 0.4 else "note_b" if w > h else "note_a", (x0 + 0.003, y(z) + e, z), math.pi / 2, (0, t), tint=soft(c, 0.5))
    b.put("carton_a", (11.62, 5.0, 25.70), 0.25); b.put("carton_b", (11.58, 5.342, 25.72), -0.12)
    b.put("broom", (10.04, 5.0, 25.80), 0.2, (0.10, 0.05))


def kiosk(b):
    """A cart with a roof, for something sweet."""
    b.put("kiosk"); [b.lathe((-0.6 + k * 0.38, 1.005, 0.12), (0, 1, 0), [(0, 0.07), (0.01, 0.08), (0.20, 0.08), (0.23, 0.055), (0.24, 0.055)], (0.92, 0.95, 0.95), GLASS, 16, caps=False) for k in range(4)]
    b.solid((-2.9, 0, -10.8), (-0.95, 2.0, -9.6)); [hang(b, (x, 2.20, z), 0.5, 800 + i, 0.35, 3) for i, (x, z) in enumerate(((-0.95, 0.60), (0.7, -0.6), (0.95, 0.3)))]


def terrace(b, r):
    """Up on the roof, at the arches."""
    y = ROOF; warm = (0.95, 0.83, 0.76); b.span((-W, y - 0.4, L_ + 0.01), (W, y, 44.0), (0.90, 0.80, 0.74), SLAB, "YZxX")
    for x in (-9.0, 9.0):                    # troughs
        b.put("roof_trough", (x, y, 34.0))
        b.box((x, y + 0.64, 34.0), (1.38, 0.06, 4.78), (0.36, 0.28, 0.21), EARTH, faces="Y"); [blades(b, (x + r.uniform(-0.6, 0.6), y + 0.66, 34 + r.uniform(-2.2, 2.2)), 5600 + int(x) * 40 + k, r.uniform(0.25, 0.5), 3) for k in range(24)]; [fern(b, (x + r.uniform(-0.4, 0.4), y + 0.66, 34 + r.uniform(-2.1, 2.1)), 580 + int(x) + k, 0.5, 7) for k in range(5)]; [hang(b, (x + e * 0.83, y + 0.75, 34 + r.uniform(-2.2, 2.2)), r.uniform(0.3, 0.6), 640 + int(x) + k, 0.4, 3) for k, e in enumerate((-1, 1, -1, 1))]
    for x in (-11.8, 11.8): [b.put("coping", (x, y + 1.13, 26.6 + (k + 0.5) * 17.2 / 9), 0.0, big=(1, 1, 17.2 / 18)) for k in range(9)]
    [b.put("coping", (-12.05 + (k + 0.5) * 24.1 / 12, y + 1.131, 43.8), math.pi / 2, big=(1, 1, 24.1 / 24)) for k in range(12)]; [b.box((x, y + 0.09, z), s, (0.80, 0.66, 0.60), PLAIN, r=0.01) for x, z, s in ((-11.575, 35.0, (0.05, 0.18, 17.2)), (11.575, 35.0, (0.05, 0.18, 17.2)), (0, 43.575, (23.2, 0.18, 0.05)))]
    for s in (-1, 1): b.box((s * 6.76, y + 0.09, L_ + 0.42), (10.4, 0.18, 0.05), (0.80, 0.66, 0.60), PLAIN, r=0.01); b.box((s * 6.0, y + 6.06, L_ + 0.2), (12.1, 0.14, 0.56), CREAM, PLAIN, r=0.02); b.box((s * 6.0, y + 5.7, L_ + 0.42), (12.0, 0.10, 0.06), CREAM, PLAIN, r=0.02)
    # the arches' bases and heads
    for x in (-6.0, 0.0, 6.0):
        for s in (-1, 1): b.put("arch_foot", (x + s * 1.68, y, L_ + 0.36)); b.put("arch_head", (x + s * 1.68, y + 1.70, L_ + 0.36))
        b.put("keystone", (x, y + 3.40, L_ + 0.40))
    # pots, a table for two, a lamp by the door, wires with bulbs on
    for i, (x, z, h) in enumerate(((-2.35, 27.2, 0.62), (2.4, 27.3, 0.70), (-10.7, 27.6, 0.80), (10.6, 42.4, 0.74), (-10.6, 42.5, 0.60), (4.0, 27.0, 0.40), (3.4, 26.95, 0.32))):
        q = 0.30 * h / 0.7; b.put("urn", (x, y, z), i * 1.3, big=h / 0.70, tint=[(1.0, 0.94, 0.90), (1, 1, 1), (0.88, 0.80, 0.76)][i % 3]); bush(b, (x, y + h * 0.60, z), 60 + i, (q * 1.3, h * 0.95, q * 1.3), ["broad", "slim"][i % 2], 0.15, 90, 0.35, 0.5)
    with at(b, (5.4, y, 36.4), 0.4): b.now = b.now; cafe(b, (0, 0, 0), 0.0, 7); b.lathe((0.08, 0.756, 0.05), (0, 1, 0), [(0, 0.03), (0.005, 0.04), (0.10, 0.045), (0.10, 0.041), (0.012, 0.036), (0.012, 0.0)], (0.95, 0.93, 0.90), PLAIN, 14, caps=False)
    for s in (-1, 1): b.put("roof_lamp", (s * 2.35, y + 2.45, L_ + 0.41)); b.lump((s * 2.35, y + 2.36, L_ + 0.62), (0.05, 0.06, 0.05), (1.0, 0.88, 0.66), LIT, 0.0, 1, (6, 8)); b.now.patches[-1].k = 1.0
    poles = [(-11.0, 29.5), (-3.8, 33.5), (4.6, 30.6), (11.0, 35.0), (3.0, 40.0), (-7.8, 41.8)]
    for x, z in ((-3.8, 33.5), (3.0, 40.0)): b.lathe((x, y, z), (0, 1, 0), [(0, 0.16), (0.03, 0.16), (0.05, 0.03), (2.9, 0.022)], DARKM, METAL, 12); b.solid((x - 0.10, y, z - 0.10), (x + 0.10, y + 2, z + 0.10))
    hi = lambda p: np.array([p[0], y + (1.2 if abs(p[0]) > 10 else 2.86 if p in ((-3.8, 33.5), (3.0, 40.0)) else 3.9), p[1]])
    for (a, c) in (((-11.0, 29.5), (-3.8, 33.5)), ((-3.8, 33.5), (3.0, 40.0)), ((3.0, 40.0), (11.0, 35.0)), ((-3.8, 33.5), (-1.3, 26.5)), ((3.0, 40.0), (-7.8, 43.6))):
        A, C = np.array([a[0], y + (2.86 if a in ((-3.8, 33.5), (3.0, 40.0)) else 1.25), a[1]]), np.array([c[0], y + (2.86 if c in ((-3.8, 33.5), (3.0, 40.0)) else 3.6 if c[1] < 27 else 1.25), c[1]]); T = np.linspace(0, 1, 14); P = [A + (C - A) * t - [0, 0.55 * 4 * t * (1 - t), 0] for t in T]; b.tube(P, 0.006, (0.20, 0.19, 0.21), CLOTH, 4); [(b.put("bulb_cap", p), b.lathe(p - [0, 0.04, 0], (0, -1, 0), [(0, 0.012), (0.03, 0.030), (0.055, 0.028), (0.075, 0.0)], (1.0, 0.86, 0.60) if k % 4 else (0.62, 0.56, 0.50), LIT if k % 4 else PLAIN, 8, k=1.0, caps=False)) for k, p in enumerate(P[1:-1])]
    b.put("rooftop_fan", (9.9, y, 28.0)); b.solid((9.1, y, 27.6), (10.7, y + 1.2, 28.4)); b.tube([(9.9 + q[0], y + q[1], 28.0 + q[2]) for q in ((0.75, 0.3, 0), (1.05, 0.3, 0), (1.05, 0.06, 0.3), (0.2, 0.05, 1.1))], 0.035, (0.8, 0.78, 0.76), CLOTH, 8, 0.12)
    b.tube([(-11.3, y + 6.0, L_ + 0.52), (-11.3, y + 0.25, L_ + 0.52), (-11.3, y + 0.06, L_ + 0.72)], 0.045, (0.78, 0.66, 0.60), METAL, 9, 0.08); [b.box((-11.3, y + h, L_ + 0.47), (0.14, 0.03, 0.13), (0.6, 0.5, 0.46), METAL) for h in (1.0, 2.8, 4.6)]
    ivy(b, (11.7, y + 0.05, L_ + 0.42), (-1, 0, 0), (0, 1, 0), (0, 0, 1), 3.6, 5.2, 81, 130, 0.36, hue=0.55); ivy(b, (-3.8, y + 5.9, L_ + 0.42), (-1, 0, 0), (0, -1, 0), (0, 0, 1), 5.0, 2.2, 83, 80, 0.36, hue=0.5); [hang(b, (x, y + 5.98, L_ + 0.50), r.uniform(0.8, 2.0), 820 + i, 0.6, 4) for i, x in enumerate((-9.6, -4.4, 3.2, 8.4))]
    for i in range(46): x, z = r.uniform(-11.3, 11.3), r.choice([r.uniform(26.6, 27.2), r.uniform(42.9, 43.5), r.uniform(27, 43)]); x = x if z < 27.3 or z > 42.8 else r.choice([-1, 1]) * r.uniform(11.0, 11.5); blades(b, (x, y, z), 5000 + i, r.uniform(0.2, 0.45), 3) if abs(x) > 1.7 or z > 28 else None


def below(b, r):
    """Where they parked the flowers."""
    hue = [(0.90, 0.50, 0.46), (0.50, 0.64, 0.78), (0.92, 0.80, 0.52), (0.94, 0.92, 0.90)]; k = 0; P = PARK
    for z in (-9.2, 9.2):
        for i in range(11):
            x = -9.6 + i * 3.0
            if (i * 5 + int(z)) % 4 == (3 if z > 0 else 3) and not (z < 0): continue
            if z < 0 and math.fmod(i * 5 + int(z), 4) == 3: continue
            k += 1
            if k % 4 == 0: car(b, (x, P, z), mix(hue[k // 4 % 4], 0.92), 60 + k)
            else:
                b.box((x, P + 0.045, z), (2.04, 0.11, 4.24), (0.46, 0.37, 0.28), EARTH, faces="Y", r=0.03); b.put("bed", (x, P, z), math.pi * (k % 2))
                for j in range(26): blades(b, (x + r.uniform(-0.95, 0.95), P + 0.10, z + r.uniform(-2.0, 2.0)), 7000 + k * 40 + j, r.uniform(0.22, 0.42), 3, r.uniform(0.35, 0.6))
            b.put("wheel_stop", (x, P, z + math.copysign(2.55, z))) if k % 4 == 0 else None
    for x in (-6.0, 2.0, 10.0, 18.0):         # columns: a bumper round the foot, stripes, a letter's worth of paint
        for z in (-4.4, 4.4):
            b.put("guard", (x, P, z), math.pi / 2 * int(abs(x + z) % 4))
            b.box((x, P + 0.06, z), (0.74, 0.12, 0.74), (0.74, 0.70, 0.70), CONCRETE, r=0.02)
        for z in np.arange(-12, 13, 4.0): b.box((x, -0.62, z), (0.62, 0.05, 0.03), (0.6, 0.56, 0.56), METAL)
    for z, q, c in ((-6.4, 0.055, (0.72, 0.30, 0.26)), (-6.65, 0.035, (0.74, 0.74, 0.74)), (6.5, 0.075, (0.70, 0.72, 0.72)), (6.8, 0.04, (0.46, 0.58, 0.66))): b.tube([(-12, -1.12, z), (24, -1.12, z)], q, c, METAL, 10); [b.box((x, -0.92, z), (0.03, 0.34, 0.03), STEEL_, METAL) for x in np.arange(-10, 24, 4.0)]; [b.lathe((x, -1.12, z), (1, 0, 0), [(-0.05, q + 0.004), (-0.05, q + 0.018), (0.05, q + 0.018), (0.05, q + 0.004)], mix(c, 0.9), METAL, 12, caps=False) for x in np.arange(-8, 24, 6.0)]
    duct(b, (-11.5, -1.25, 0.0 - 11.8), (23.5, -1.25, -11.8), 0.7, 0.36); 
    for x in np.arange(-9, 24, 6.0):
        with at(b, (x, -1.17, -6.4)): sprinkler(b)
    for x in (-8.0, 0.0, 8.0, 16.0):          # a tray round each lamp
        for z in (-2.2, 2.2): b.put("park_lamp", (x, -0.69, z), math.pi * (int(x) // 8 % 2))
    for x in (-3.0, 6.0, 15.0): b.put("drain", (x, P, 0.95))
    with at(b, (23.96, P + 1.35, 2.2), -math.pi / 2): hose(b)
    with at(b, (23.9, P + 0.9, 3.4), -math.pi / 2): extinguisher(b)
    with at(b, (23.95, P + 1.5, 6.6), -math.pi / 2): cabinet(b, 0.8, 1.2, 0.22)
    trolley(b, (20.6, P, 1.4), 2.6); trolley(b, (20.2, P, 2.1), 2.4)
    with at(b, (20.9, P, -7.6), 0.3): bin_(b)
    ivy(b, (-11.96, P + 0.05, 10.8), (0, 0, -1), (0, 1, 0), (1, 0, 0), 6.0, 3.6, 91, 110, 0.38, hue=0.45); ivy(b, (23.96, P + 0.05, 12.8), (0, 0, -1), (0, 1, 0), (-1, 0, 0), 5.0, 3.4, 93, 90, 0.38, hue=0.5); ivy(b, (4.0, P + 0.05, -12.96), (1, 0, 0), (0, 1, 0), (0, 0, 1), 7.0, 2.8, 95, 100, 0.38, hue=0.5)
    for x, z in ((-6.0, 4.4), (10.0, -4.4), (18.0, 4.4)): [ivy(b, (x + n[0] * 0.312 - n[2] * 0.28, P + 0.1, z + n[2] * 0.312 + n[0] * 0.28), (n[2], 0, -n[0]), (0, 1, 0), n, 0.56, 3.0, abs(int(x * 3 + z)) + j, 20, 0.26, off=0.012) for j, n in enumerate(((1, 0, 0), (0, 0, 1), (-1, 0, 0)))]
    for i in range(34): x, z = r.uniform(-11, 23), r.uniform(-6.6, 6.6); b.box((x, P + 0.012, z), (0.07, 0.003, 0.04), mix([(0.93, 0.66, 0.66), (0.95, 0.86, 0.60), (0.94, 0.90, 0.92)][i % 3], 1.0), PLAIN, r.uniform(0, 6), tilt=(r.normal(0, 0.2), 0, 0), r=0.0)
