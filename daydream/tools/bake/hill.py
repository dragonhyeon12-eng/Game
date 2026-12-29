"""THE HOUSE ON THE HILL: a field, one enormous soft green hill, and a small pink house right on top of it."""
from kit import *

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
    for i in range(14): box((0, y + 0.42 + i * 0.2, z), (6.03, 0.012, 4.63), trim, "house", density=0.25)
    mesh("gable", [(-3, y + 3.05, z + 2.3), (3, y + 3.05, z + 2.3), (0, y + 5.3, z + 2.3), (-3, y + 3.05, z - 2.3), (3, y + 3.05, z - 2.3), (0, y + 5.3, z - 2.3)], [(0, 1, 2), (3, 5, 4), (0, 3, 4, 1)], pink, "house")
    for s in (-1, 1):
        a = math.atan2(2.25, 3.0); l = 4.25
        o = box((0, 0, 0), (l, 0.13, 5.4), roof, "house", 0.01); o.matrix_world = Matrix.Translation(g(s * 1.68, y + 4.12, z)) @ Matrix.Rotation(s * a, 4, "Y") @ Matrix.Identity(4)
        for zz in (2.62, -2.62):
            o = box((0, 0, 0), (l, 0.2, 0.08), trim, "house"); o.matrix_world = Matrix.Translation(g(s * 1.68, y + 4.10, z + zz)) @ Matrix.Rotation(s * a, 4, "Y")
        for zz in (2.33, -2.33): box((s * 2.98, y + 1.65, z + zz), (0.14, 2.8, 0.1), trim, "house")
    box((1.6, y + 5.0, z - 0.9), (0.62, 1.7, 0.62), pink, "house", 0.01); box((1.6, y + 5.88, z - 0.9), (0.76, 0.14, 0.76), trim, "house", 0.01)
    f = z + 2.3
    def window(cx, cy, w, h, zz=f, s=1, ax="z"):
        at = (0, 0, zz + s * 0.03) if ax == "z" else (zz + s * 0.03, 0, 0)
        sheet(rrect(cx, cy, w + 0.2, h + 0.2, 0.02, 1), [rrect(cx, cy, w, h, 0.01, 1)], 0.08, at, ax, trim, "house")
        c = (cx, cy, zz + s * 0.015) if ax == "z" else (zz + s * 0.015, cy, cx); d = lambda a, b: (a, b, 0.03) if ax == "z" else (0.03, b, a)
        box(c, d(w, h), glass, "house"); e = (c[0], c[1], c[2] + s * 0.02) if ax == "z" else (c[0] + s * 0.02, c[1], c[2]); box(e, d(0.05, h), trim, "house"); box(e, d(w, 0.05), trim, "house")
    window(-1.85, y + 1.75, 1.0, 1.15); window(1.85, y + 1.75, 1.0, 1.15); window(0, y + 4.0, 0.8, 0.8)
    for s in (-1, 1): window(z, y + 1.75, 1.0, 1.15, s * 3.0, s, "x")
    sheet(rrect(0, y + 1.33, 1.16, 2.12, 0.02, 1), [rrect(0, y + 1.29, 0.98, 2.0, 0.02, 1)], 0.10, (0, 0, f + 0.03), "z", trim, "house")
    box((0, y + 1.29, f + 0.01), (0.98, 2.0, 0.06), yellow, "house", 0.01, 1.6); lathe([(0.0, 0.0), (0.03, 0.0), (0.035, 0.03), (0.0, 0.05)], (0.36, y + 1.22, f + 0.05), trim, "house", 12)
    for i in range(2): box((0, y + 0.10 - i * 0.12, f + 0.35 + i * 0.32), (1.7 + i * 0.2, 0.2, 0.42), stone, "house", 0.015)
    for cx in (-1.85, 1.85): box((cx, y + 0.98, f + 0.16), (1.2, 0.18, 0.24), wood, "house", 0.01)      # window boxes
    # a little fence, and a letter box to tie a kite to
    for i in range(15):
        x = -5.2 + i * 0.36
        if -0.9 < x < 0.9: continue
        for xx in (x, ): box((xx, y + 0.42, z + 5.6), (0.07, 0.85, 0.03), trim, "house", 0.008, 0.8)
    for i in range(15):
        x = 0.95 + i * 0.36
        if x > 5.4: break
        box((x, y + 0.42, z + 5.6), (0.07, 0.85, 0.03), trim, "house", 0.008, 0.8)
    for a, b in ((-5.2, -0.95), (0.95, 5.3)):
        for h in (0.25, 0.62): box(((a + b) * 0.5, y + h, z + 5.575), (b - a, 0.06, 0.03), trim, "house", density=0.7)
    box((1.35, y + 0.55, z + 6.2), (0.08, 1.15, 0.08), wood, "house", 0.01); box((1.35, y + 1.22, z + 6.2), (0.24, 0.24, 0.46), yellow, "house", 0.05, 1.2)
    # a bench by the wall
    for h, d, t in ((0.45, 0.0, (1.5, 0.05, 0.42)), (0.78, -0.20, (1.5, 0.34, 0.04))): box((-1.85, y + h, f + 0.62 + d), t, wood, "house", 0.015, 1.2)
    for s in (-0.62, 0.62): box((-1.85 + s, y + 0.22, f + 0.62), (0.06, 0.45, 0.40), wood, "house", 0.01)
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
        b = ready("house", eyes); bake(a, 2048, OUT + "/hill_ground.png", samples=48); bake(b, 1024, OUT + "/hill_house.png"); export("hill", ["ground", "house"])
