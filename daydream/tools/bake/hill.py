"""THE HOUSE ON THE HILL: a field, one enormous soft green hill, and a small pink house right on top of it."""
from kit import *
from arches import leaves

CX, CZ = 0.0, -78.0                  # the hill's middle
TOP = 31.0
R = (-110.0, -170.0, 110.0, 50.0)    # the ground: x0, z0, x1, z1


def height(x, z):
    dx, dz = x - CX, z - CZ; r = np.hypot(dx, dz); a = np.arctan2(dz, dx)
    k = r / 44.0
    bell = np.exp(-(k ** 2.35) * 1.25)
    # folds, like cloth hanging off the top: strongest half way down
    fold = 0.5 * np.sin(a * 7.0 + 1.3 * np.sin(a * 3.0) + 0.6) + 0.35 * np.sin(a * 13.0 + 2.0 + np.sin(a * 5.0)) + 0.25 * fbm(x, z, 14.0, 4)
    amp = np.exp(-((k - 0.86) / 0.34) ** 2)
    h = TOP * bell + fold * amp * 2.7 - 1.9 * amp * np.exp(-((np.abs(a - 1.72)) / 0.16) ** 2) * 1.3 - 1.7 * amp * np.exp(-((np.abs(a - 1.28)) / 0.10) ** 2)
    h = h + fbm(x, z, 26.0, 9) * 0.45 * np.clip(k - 0.9, 0, 1) + fbm(x, z, 7.0, 2, 3) * 0.10
    # flat for the house, and a softer way up from the front
    flat = 1.0 / (1.0 + np.exp((r - 7.5) * 1.6)); h = h * (1 - flat) + (TOP - 0.9) * flat
    way = np.exp(-((dx + 3.0 * np.sin(dz * 0.09)) / 4.5) ** 2) * (dz > 0) * np.clip((r - 6.0) / 8.0, 0, 1)
    t = np.clip((r - 6.5) / 62.0, 0, 1); ramp = (TOP - 0.9) * (0.5 + 0.5 * np.cos(np.pi * t))
    return h * (1 - way * 0.9) + ramp * way * 0.9


def house(m, y):
    pink, trim, roof, yellow, glass, stone, wood = m; z = CZ
    box((0, y + 0.12, z), (6.3, 0.35, 4.9), stone, "house", 0.02)
    box((0, y + 1.65, z), (6.0, 2.8, 4.6), pink, "house")
    # clapboards: each one hangs a little out over the one below, so each has a shadow under it
    def board(x0, x1, x2, z0, z1, y0, y1, d):        # (half widths at the bottom and the top; how far it stands out at the bottom)
        v = [(-x0 - d, y0, z0 - d), (x0 + d, y0, z0 - d), (x0 + d, y0, z1 + d), (-x0 - d, y0, z1 + d), (-x1 - 0.004, y1, z0 - 0.004), (x1 + 0.004, y1, z0 - 0.004), (x1 + 0.004, y1, z1 + 0.004), (-x1 - 0.004, y1, z1 + 0.004)] + [(-x0 + 0.02, y0, z0 + 0.02), (x0 - 0.02, y0, z0 + 0.02), (x0 - 0.02, y0, z1 - 0.02), (-x0 + 0.02, y0, z1 - 0.02)]
        fix_normals(mesh("board", v, [(0, 1, 9, 8), (1, 2, 10, 9), (2, 3, 11, 10), (3, 0, 8, 11), (4, 7, 6, 5), (8, 9, 10, 11), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], pink, "house", 0.9))
    for i in range(20): board(3.0, 3.0, 0, z - 2.3, z + 2.3, y + 0.25 + i * 0.14, y + 0.39 + i * 0.14, 0.022)
    for i in range(15): a = 3.05 + i * 0.14; b = a + 0.14; board(3.0 * (5.3 - a) / 2.25, 3.0 * (5.3 - b) / 2.25, 0, z - 2.3, z + 2.3, y + a, y + b, 0.022)
    mesh("gable", [(-3, y + 3.05, z + 2.3), (3, y + 3.05, z + 2.3), (0, y + 5.3, z + 2.3), (-3, y + 3.05, z - 2.3), (3, y + 3.05, z - 2.3), (0, y + 5.3, z - 2.3)], [(0, 1, 2), (3, 5, 4), (0, 3, 4, 1)], pink, "house")
    f = z + 2.3; carve("house", [((cx, y + 1.75, f - 0.15), (0.94, 1.16, 0.62)) for cx in (-1.85, 1.85)] + [((s * 2.85, y + 1.75, z), (0.62, 1.16, 0.94)) for s in (-1, 1)] + [((0, y + 1.17 + 0.06, f - 0.05), (1.05, 2.26, 0.42))]); dark = mat("indoors", (0.40, 0.36, 0.35), 0.95)
    for o in [q for q in bpy.data.objects if q.name.split(".")[0] == "board"]:          # (whole for the cutting; but what's between one and the next is never seen)
        bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.delete(bm, geom=[q for q in bm.faces if abs(q.normal.z) > 0.95 and q.calc_area() > 1.0], context="FACES"); bm.to_mesh(o.data); bm.free()
    for cx in (-1.85, 1.85): box((cx, y + 1.75, f - 0.445), (0.94, 1.16, 0.01), dark, "house", density=0.5)          # (a room, as far as you can make out)
    for s in (-1, 1): box((s * 2.555, y + 1.75, z), (0.01, 1.16, 0.94), dark, "house", density=0.5)
    for s in (-1, 1):
        a = math.atan2(2.25, 3.0); l = 4.25
        o = box((0, 0, 0), (l, 0.13, 5.4), roof, "house", 0.01); o.matrix_world = Matrix.Translation(g(s * 1.68, y + 4.12, z)) @ Matrix.Rotation(s * a, 4, "Y") @ Matrix.Identity(4)
        for zz in (2.62, -2.62):
            o = box((0, 0, 0), (l, 0.2, 0.08), trim, "house"); o.matrix_world = Matrix.Translation(g(s * 1.68, y + 4.10, z + zz)) @ Matrix.Rotation(s * a, 4, "Y")
        for zz in (2.33, -2.33): box((s * 2.98, y + 1.65, z + zz), (0.14, 2.8, 0.1), trim, "house")
    # shingles, no two quite alike; a cap along the ridge; gutters and a pipe down
    rng = np.random.default_rng(8); slates = [mat("roof%d" % k, c, 0.7, noise=0.10, noise_scale=7.0) for k, c in enumerate(((0.80, 0.82, 0.88), (0.74, 0.76, 0.84), (0.85, 0.85, 0.89)))]
    for s in (-1, 1):
        a = math.atan2(2.25, 3.0); at = Matrix.Translation(g(s * 1.68, y + 4.12, z)) @ Matrix.Rotation(s * a, 4, "Y")
        for r in range(12):
            q = -2.70 + (r % 2) * -0.13
            while q < 2.70:
                w = rng.uniform(0.24, 0.40); e0, e1 = max(q, -2.70), min(q + w, 2.70); q += w
                if e1 - e0 < 0.05: continue
                o = box((0, 0, 0), (0.42, 0.018, e1 - e0 - 0.008), slates[rng.integers(3)], "house", density=0.8)
                o.matrix_world = at @ Matrix.Translation((s * (-1.93 + r * 0.355 + rng.uniform(-0.012, 0.012)), (e0 + e1) * 0.5, 0.083)) @ Matrix.Rotation(-s * 0.045, 4, "Y")
        x = s * (1.68 + 2.16 * math.cos(a) + 0.03); yy = y + 4.12 - 2.16 * math.sin(a) - 0.01
        tube([(x, yy, z - 2.72), (x, yy, z + 2.72)], 0.055, trim, "house", 10, 0.8)
        tube([(x, yy, z + 2.50), (x - s * 0.12, yy - 0.16, z + 2.42), (s * 3.09, yy - 0.34, z + 2.38), (s * 3.09, y + 0.22, z + 2.38), (s * 3.22, y + 0.10, z + 2.44)], 0.036, trim, "house", 10, 0.8, round_corners=0.06)
        for h in (0.9, 2.0): box((s * 3.07, y + h, z + 2.38), (0.10, 0.03, 0.10), trim, "house")
    for k in range(18): box((0, y + 5.47, z - 2.55 + k * 0.30), (0.26, 0.05, 0.29), slates[k % 3], "house", 0.012, 0.9)
    for r in range(11):                                                                                                 # the chimney, in brick
        yy = y + 4.62 + r * 0.115; n = 3; m2 = mat("brick%d" % (r % 3), ((0.86, 0.66, 0.70), (0.90, 0.72, 0.76), (0.82, 0.62, 0.67))[r % 3], 0.85, noise=0.12, noise_scale=8.0)
        for f2 in range(4):
            for k in range(n):
                u = -0.32 + (k + 0.5) * 0.64 / n + (0.05 if r % 2 else -0.05) * (1 if k < n - 1 else 0.4); w = 0.64 / n - 0.014; c, t2 = ((u, 0.315), (w, 0.03)) if f2 < 2 else ((0.315, u), (0.03, w)); s = 1 if f2 % 2 else -1
                box((1.6 + (c[0] if f2 < 2 else s * c[0]), yy, z - 0.9 + (s * c[1] if f2 < 2 else c[1])), (t2[0], 0.101, t2[1]), m2, "house", 0.004, 0.9, segs=1)
    lathe([(0.0, 0.0), (0.13, 0.0), (0.12, 0.25), (0.145, 0.27), (0.145, 0.31), (0.10, 0.31), (0.09, 0.05), (0.0, 0.05)], (1.6, y + 5.95, z - 0.9), roof, "house", 16)
    box((1.6, y + 5.0, z - 0.9), (0.62, 1.7, 0.62), pink, "house", 0.01); box((1.6, y + 5.88, z - 0.9), (0.76, 0.14, 0.76), trim, "house", 0.01)
    # windows with curtains in them, the door, a small roof over it, shutters, boxes with something growing in them (tools/bake/shelf_home.py, shelf_dream.py)
    def window(p, turn, k):
        c, s_ = math.cos(turn), math.sin(turn); at = lambda x, yy, zz: (p[0] + x * c + zz * s_, p[1] + yy, p[2] - x * s_ + zz * c); stand("window", p, turn)
        stand("curtain_rail", at(0, 0.60, -0.232), turn, big=(0.96, 1, 2.0))
        for s in (-1, 1): stand("curtain_l", at(s * 0.51, 0.60, -0.232), turn, big=(0.98 + 0.10 * math.sin(k * 2 + s), 0.93, 1), flip="x" if s > 0 else "", tint=(1.0, 0.95, 0.93))
    for k, (p, t) in enumerate((((-1.85, y + 1.75, f + 0.022), 0.0), ((1.85, y + 1.75, f + 0.022), 0.0), ((-3.022, y + 1.75, z), -math.pi / 2), ((3.022, y + 1.75, z), math.pi / 2))): window(p, t, k)
    stand("attic", (0, y + 4.0, f + 0.026), big=(0.93, 0.90, 1)); box((0, y + 4.0, f + 0.020), (0.78, 0.80, 0.012), mat("indoors", (0.40, 0.36, 0.35), 0.95), "house", density=0.7)
    for s in (-1, 1): stand("curtain_l", (s * 0.41, y + 4.40, f + 0.031), big=(0.80, 0.58, 0.05), flip="x" if s > 0 else "", tint=(1.0, 0.95, 0.93))
    stand("doorcase", (0, y + 0.10, f + 0.022)); stand("front_door", (0, y + 0.10, f - 0.045), tint=(0.98, 0.80, 0.30)); box((0, y + 1.25, f - 0.255), (1.05, 2.26, 0.01), wood, "house", density=0.4)
    stand("stone_steps", (0, y, f + 0.06)); stand("porch_hood", (0, y + 2.42, f + 0.020)); stand("wall_lamp", (1.00, y + 2.66, f + 0.020)); lathe([(0.0, 0.0), (0.030, 0.0), (0.034, 0.05), (0.030, 0.10), (0.0, 0.10)], (1.00, y + 2.58, f + 0.16), mat("candle", (0.96, 0.92, 0.80), 0.4), "house", 10); stand("mat", (0, y + 0.202, f + 0.36), 0.04, big=0.82)
    for cx in (-1.85, 1.85):
        for s in (-1, 1): stand("shutter", (cx + s * 0.765, y + 1.75, f + 0.022), flip="x" if s > 0 else "", tint=(0.80, 0.82, 0.90))
        stand("window_box", (cx, y + 1.075, f + 0.020)); stand("geraniums", (cx, y + 1.045, f + 0.020), flip="x" if cx > 0 else "")
    stand("pot", (-0.74, y + 0.012, f + 0.42), 0.4, big=0.9); stand("geraniums", (-0.74, y + 0.20, f + 0.42 - 0.035), 0.0, big=(0.24, 0.9, 1.0))
    # a little fence, and a letter box to tie a kite to
    for x in (-5.36, -0.86, 0.80, 5.42): stand("picket_post", (x, y, z + 5.59), x * 0.02, tilt=(0.01 * math.sin(x * 3), 0.012 * math.cos(x * 5)))
    for k, x in enumerate((-4.60, -3.15, -1.68, 1.58, 3.04, 4.50)): stand("pickets", (x, y - 0.015 + 0.01 * math.sin(k * 4), z + 5.60), tilt=(0.02 * math.sin(k * 3), 0.006 * math.sin(k * 2.2)), flip="x" if k in (1, 4, 5) else "")
    stand("mailpost", (1.35, y, z + 6.2), 0.12, tilt=(0.0, 0.035)); stand("mailbox", (1.35, y, z + 6.2), 0.12, tilt=(0.0, 0.035), tint=(0.98, 0.80, 0.28))
    # a bench by the wall
    stand("garden_bench", (-1.85, y, f + 0.62)); rocks = [("rock1", -3.9, 6.6, 0.8), ("rock2", 2.4, 6.5, 0.6), ("rock3", 3.6, 3.4, 0.7), ("rock1", -2.9, 4.4, 0.45), ("rock2", 0.95, 3.45, 0.30)]
    for i, (n, x, zz, k) in enumerate(rocks): stand(n, (x, float(height(np.array([x]), np.array([z + zz]))[0]) - 0.02, z + zz), i * 1.7, big=k)
    col((0, y + 2.0, z), (6.2, 4.0, 4.8)); col((-1.85, y + 0.3, f + 0.62), (1.6, 0.6, 0.5)); col((1.35, y + 0.6, z + 6.2), (0.3, 1.4, 0.5))
    for a, b in ((-5.2, -0.95), (0.95, 5.3)): col(((a + b) * 0.5, y + 0.45, z + 5.6), (b - a, 0.9, 0.12))


def build(state=0):
    grass = mat("grass", (0.50, 0.60, 0.17), 0.95, noise=0.20, noise_scale=0.22)
    m = (mat("pink", (0.93, 0.74, 0.82), 0.7, noise=0.05), mat("trim", (0.97, 0.95, 0.95), 0.6), mat("roof", (0.80, 0.82, 0.88), 0.7, noise=0.08, noise_scale=5.0), mat("yellow", (0.95, 0.78, 0.26), 0.5),
         mat("glass", (0.44, 0.52, 0.66), 0.2), mat("stone", (0.80, 0.77, 0.76), 0.9, noise=0.1), mat("wood", (0.72, 0.56, 0.42), 0.8, noise=0.15, noise_scale=6.0))
    terrain(height, *R, 1.0, grass, "ground", "hill")
    y = float(height(np.array([0.0]), np.array([CZ]))[0]); house(m, y); print("house stands at", y)
    sky((0.16, 0.40, 0.86), (0.62, 0.80, 0.98), (0.42, 0.50, 0.24), 0.8); sun((-0.88, -0.38, -0.28), 7.5, (1.0, 0.90, 0.66), 0.6)


if __name__ == "__main__":
    if "look" in sys.argv:
        reset("hill", 40); build(); look(sys.argv[-1], (0, 1.7, 24), (0, 14, -70), 62, (420, 700), 1.0, 32); look(sys.argv[-1].replace(".png", "b.png"), (4.0, 31.9, -66), (-0.5, 32.0, -80), 70, (480, 400), 1.0, 32)
    else:
        reset("hill", 40); build(); a = join("ground"); unwrap(a, planar=R); eyes = [(x, 30.1 + y, z) for x in (-9, -4, 0, 4, 9) for y in (0.8, 1.7) for z in (-88, -80, -74, -70, -66)] + [(0, 8, -20), (30, 20, -50), (-30, 20, -50)]
        b = ready("house", eyes); "house" in sys.argv or bake(a, 2048, OUT + "/hill_ground.png", samples=48); bake(b, 2048, OUT + "/hill_house.png"); light_models("hill"); export("hill", ["ground", "house"])
