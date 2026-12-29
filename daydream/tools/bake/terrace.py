"""THE TERRACE: evening sun, a pergola, two wicker chairs, tea, and one tree on a round lawn, with the sea all round."""
from kit import *
from cloud import place

TREE = (-1.0, 0.0, -13.0)
PALM = (7.4, 0.0, 3.4)
rng = np.random.default_rng(11)


def wicker(at, rot, cane, group):
    n0 = set(bpy.data.objects)
    R = 0.31
    back = lambda a, y: (math.sin(a) * R * (1.0 + (y - 0.42) * 0.22), y, -math.cos(a) * R * (0.9 + (y - 0.42) * 0.55) + 0.02)
    # the seat: a woven round with a rim
    lathe([(0.0, 0.40), (0.27, 0.405), (0.315, 0.41), (0.325, 0.43), (0.31, 0.445), (0.26, 0.435), (0.0, 0.425)], (0, 0, 0.03), cane, group, 28, 2.0)
    top = lambda a: 0.93 - 0.24 * (abs(a) / 1.9) ** 2.2
    A = [(-1.9 + 3.8 * i / 26) for i in range(27)]
    for a in A[1:-1]: tube([back(a, 0.43), back(a, (0.43 + top(a)) * 0.5), back(a, top(a))], 0.0055, cane, group, 6, 1.3)
    tube([back(a, top(a)) for a in A], 0.017, cane, group, 8, 1.8); tube([back(a, top(a) - 0.05) for a in A[2:-2]], 0.008, cane, group, 6, 1.3)
    tube([back(a, 0.62) for a in A[1:-1]], 0.008, cane, group, 6, 1.3)
    for s in (-1, 1):
        e = back(s * 1.9, top(1.9)); tube([e, (s * 0.335, 0.64, 0.24), (s * 0.31, 0.44, 0.27), (s * 0.29, 0.0, 0.29)], 0.015, cane, group, 8, 1.5, round_corners=0.09)
        tube([(s * 0.24, 0.42, -0.20), (s * 0.27, 0.0, -0.27)], 0.015, cane, group, 8, 1.5)
        tube([(s * 0.285, 0.16, 0.28), (s * 0.262, 0.16, -0.24)], 0.008, cane, group, 6, 1.2)
    tube([(-0.285, 0.18, 0.28), (0.285, 0.18, 0.28)], 0.008, cane, group, 6, 1.2); tube([(-0.262, 0.18, -0.245), (0.262, 0.18, -0.245)], 0.008, cane, group, 6, 1.2)
    place(set(bpy.data.objects) - n0, at, rot)


def leaves(at, rad, n, size, m):
    """What throws the tree's shadow (the game draws its own leaves, that move)."""
    v = []; f = []
    for i in range(n):
        d = rng.normal(size=3); d /= np.linalg.norm(d); r = rng.random() ** 0.35
        c = np.array(at) + d * np.array(rad) * r; a, b = rng.normal(size=3), rng.normal(size=3); a /= np.linalg.norm(a); b -= a * a.dot(b); b /= np.linalg.norm(b)
        k = len(v); v += [tuple(c + (a * sa + b * sb) * size) for sa, sb in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; f.append((k, k + 1, k + 2, k + 3))
    return mesh("leaves", v, f, m, "ghost")


def trunk(at, bark, group):
    a = np.array(at); base = [a + (0, -0.1, 0), a + (0.02, 0.8, 0.02), a + (-0.06, 1.7, 0.0), a + (0.04, 2.5, 0.05)]
    v = []; f = []; n = 12; rad = (0.34, 0.20, 0.17, 0.15)
    for c, r in zip(base, rad):
        for i in range(n): t = math.tau * i / n; k = r * (1.0 + 0.12 * math.sin(3 * t + c[1])); v.append((c[0] + math.cos(t) * k, c[1], c[2] + math.sin(t) * k))
    for j in range(3):
        for i in range(n): f.append((j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i))
    mesh("trunk", v, f, bark, group, 1.2, True)
    for i in range(9):
        t = math.tau * i / 9 + 0.3; l = 1.1 + 0.5 * ((i * 7) % 5) / 5; y = 1.9 + 0.09 * i
        s = a + (0, y, 0); tube([tuple(s), tuple(s + (math.cos(t) * l * 0.45, l * 0.45, math.sin(t) * l * 0.45)), tuple(s + (math.cos(t) * l, l * 1.15, math.sin(t) * l))], 0.055 - 0.003 * i, bark, group, 7, 0.8, round_corners=0.4)


def palm(at, bark, leaf, group):
    a = np.array(at); lathe([(0.0, 0.0), (0.26, 0.0), (0.17, 0.4), (0.14, 1.5), (0.13, 2.9), (0.17, 3.3), (0.0, 3.42)], at, bark, group, 12)
    v = []; f = []
    for k in range(15):
        t = math.tau * k / 15 + 0.2 * (k % 3); L = 2.3 + 0.35 * ((k * 5) % 4) / 4; up = 0.75 - 0.55 * ((k * 7) % 5) / 5
        d = np.array((math.cos(t), 0, math.sin(t))); side = np.array((-d[2], 0, d[0]))
        P = lambda s: a + (0, 3.3, 0) + d * L * s + np.array((0, 1, 0)) * (up * 1.7 * s - 2.1 * s * s)
        for i in range(26):
            s0 = 0.12 + 0.88 * i / 26; p, q = P(s0), P(s0 + 0.022); ll = 0.62 * math.sin(math.pi * min(s0 * 0.9 + 0.12, 1.0)) + 0.06
            for sg in (-1, 1):
                tip = p + side * sg * ll * 0.86 + d * ll * 0.45 + np.array((0, -0.30 * ll, 0)); n = len(v); v += [tuple(p), tuple(q), tuple(tip)]; f.append((n, n + 1, n + 2))
        for i in range(8):
            p, q = P(i / 8), P((i + 1) / 8); n = len(v); w = side * 0.018 * (1.2 - i / 8); v += [tuple(p - w), tuple(p + w), tuple(q + w * 0.8), tuple(q - w * 0.8)]; f.append((n, n + 1, n + 2, n + 3))
    mesh("fronds", v, f, leaf, group, 0.35)


def build(state):
    peach = mat("peach", (0.94, 0.79, 0.68), 0.85, noise=0.06, noise_scale=0.9)
    beam = mat("beam", (0.94, 0.80, 0.70), 0.8, noise=0.06, noise_scale=1.5)
    tile = mat("tile", (0.90, 0.72, 0.68), 0.55, noise=0.07, noise_scale=0.7, tiles=(1.0, 1.0, 0.012, (0.97, 0.86, 0.82), "floor"))
    cane = mat("cane", (0.86, 0.62, 0.36), 0.6, noise=0.12, noise_scale=20.0)
    lawn = mat("lawn", (0.40, 0.46, 0.20), 0.95, noise=0.2, noise_scale=3.0)
    bark = mat("bark", (0.42, 0.32, 0.26), 0.9, noise=0.3, noise_scale=6.0)
    frond = mat("frond", (0.42, 0.48, 0.26), 0.7)
    cup = mat("cup", (0.96, 0.92, 0.86), 0.3); tea = mat("tea", (0.55, 0.28, 0.12), 0.2); wood = mat("wood", (0.80, 0.58, 0.38), 0.6, noise=0.12, noise_scale=8.0)
    yellow = mat("yellow", (0.93, 0.70, 0.24), 0.45, noise=0.1, noise_scale=2.6); brass = mat("brass", (0.86, 0.72, 0.58), 0.3)
    box((-2.0, -0.4, -6.0), (12.0, 0.8, 22.0), tile, "floor")                                   # x -8..4, z 5..-17
    box((3.86, 0.03, -6.0), (0.28, 0.10, 22.0), beam, "rest", 0.03, 0.8)
    # the house: one wall, and the corner it makes behind you
    box((-3.25, 1.75, 0.2), (0.5, 3.5, 9.6), peach, "rest", density=1.1); box((-0.2, 1.75, 5.2), (8.4, 3.5, 0.5), peach, "rest", density=0.7)
    # the pergola
    for i in range(13): box((0.45, 3.22, 4.4 - i * 0.70), (7.7, 0.26, 0.13), beam, "rest", 0.012, 0.8)
    box((3.35, 2.98, 0.35), (0.20, 0.26, 9.6), beam, "rest", 0.012, 0.8)
    for z in (-4.1, 4.4): lathe([(0.0, 0.0), (0.17, 0.0), (0.17, 0.05), (0.13, 0.09), (0.115, 0.2), (0.105, 2.72), (0.14, 2.76), (0.15, 2.86), (0.0, 2.86)], (3.35, 0, z), peach, "rest", 24)
    wicker((-1.75, 0, -1.7), 128.0, cane, "rest"); wicker((-1.15, 0, -3.0), 150.0, cane, "rest")
    # the table, a pot, two cups
    lathe([(0.0, 0.415), (0.27, 0.415), (0.275, 0.43), (0.27, 0.445), (0.0, 0.445)], (-0.45, 0, -2.2), wood, "rest", 28, 1.6)
    for k in range(3): t = math.tau * k / 3 + 0.5; tube([(-0.45 + math.cos(t) * 0.12, 0.42, -2.2 + math.sin(t) * 0.12), (-0.45 + math.cos(t) * 0.24, 0.0, -2.2 + math.sin(t) * 0.24)], 0.014, wood, "rest", 8, 1.4)
    for x, z in ((-0.58, -2.30), (-0.36, -2.08)):
        lathe([(0.0, 0.447), (0.024, 0.447), (0.036, 0.47), (0.040, 0.51), (0.036, 0.51), (0.032, 0.475), (0.0, 0.468)], (x, 0, z), cup, "rest", 20, 2.5); lathe([(0.0, 0.498), (0.036, 0.498)], (x, 0, z), tea, "rest", 16, 2.0)
        lathe([(0.0, 0.446), (0.055, 0.446), (0.062, 0.453), (0.0, 0.449)], (x, 0, z), cup, "rest", 20, 2.0)
    # the round lawn and its tree; a yellow door standing by it
    lathe([(0.0, 0.05), (2.3, 0.05), (2.42, 0.02), (2.45, 0.0)], TREE, lawn, "rest", 48, 0.7); trunk(TREE, bark, "rest")
    leaves((TREE[0], 3.75, TREE[2]), (1.75, 1.35, 1.75), 1500, 0.10, frond)
    dx, dz = -4.6, -15.0
    sheet(rrect(dx, 1.0, 0.98, 1.98, 0.03, 2), [rrect(dx, 1.38, 0.5, 0.92, 0.2)], 0.05, (0, 0, dz), "z", yellow, "rest", 1.2)
    sheet(rrect(dx, 1.03, 1.16, 2.10, 0.03, 2), [rrect(dx, 0.99, 0.99, 2.0, 0.03, 2)], 0.14, (0, 0, dz), "z", beam, "rest", 0.8)
    # the palm, on a round of its own in the water; a ladder; the low wall far off
    lathe([(0.0, 0.12), (1.0, 0.12), (1.05, 0.06), (1.05, -0.6)], PALM, beam, "rest", 36, 0.6); palm((PALM[0], 0.1, PALM[2]), bark, frond, "palm")
    for s in (-0.25, 0.25): tube([(4.06, -0.6, -9.0 + s), (4.06, 0.5, -9.0 + s), (3.8, 0.78, -9.0 + s), (3.55, 0.5, -9.0 + s), (3.55, 0.05, -9.0 + s)], 0.024, brass, "rest", 12, 1.2, round_corners=0.26)
    box((10.0, 0.05, -34.0), (120.0, 0.9, 0.8), peach, "rest", density=0.12)
    # ---- not walked through
    col((-2.0, -0.1, -6.0), (12.4, 0.2, 22.4)); col((-3.25, 1.75, 0.2), (0.5, 3.5, 9.6)); col((-0.2, 1.75, 5.2), (8.4, 3.5, 0.5))
    for c, s in (((4.35, 1.0, -6.0), (0.3, 2.4, 22)), ((-8.2, 1.0, -6), (0.3, 2.4, 22)), ((-2, 1.0, -17.2), (12.4, 2.4, 0.3)), ((-5.8, 1.0, 5.1), (5, 2.4, 0.3)), ((TREE[0], 1, TREE[2]), (0.5, 2, 0.5)), ((-0.45, 0.4, -2.2), (0.5, 0.8, 0.5)),
                 ((-1.75, 0.4, -1.7), (0.6, 0.8, 0.6)), ((-1.15, 0.4, -3.0), (0.6, 0.8, 0.6)), ((3.35, 1.4, -4.1), (0.3, 2.8, 0.3)), ((3.35, 1.4, 4.4), (0.3, 2.8, 0.3)), ((dx, 1, dz), (1.2, 2, 0.2))): col(c, s)
    # the sea throws a little light up
    if state == 0:
        sky((0.52, 0.62, 0.78), (0.99, 0.82, 0.70), (0.50, 0.54, 0.60), 1.15); sun((-0.88, -0.17, -0.42), 5.0, (1.0, 0.68, 0.42), 0.7)
    else:                            # the sun nearly in the water
        sky((0.34, 0.36, 0.62), (0.98, 0.62, 0.56), (0.50, 0.44, 0.56), 1.15); sun((-0.93, -0.06, -0.36), 2.6, (1.0, 0.56, 0.40), 1.2)


if __name__ == "__main__":
    if "look" in sys.argv:
        for st in (0, 1):
            reset("terrace", 40); build(st); box((40, -0.45, 0), (72, 0.01, 100), mat("sea", (0.35, 0.50, 0.54), 0.1), "w"); look(sys.argv[-1].replace(".png", "%d.png" % st), (0.6, 1.55, 3.6), (0.35, 1.45, -8), 72, (420, 520), 1.0, 32)
    else:
        for st, tag in ((0, ""), (1, "_late")):
            reset("terrace", 40); build(st)
            eyes = [(x, y, z) for z in np.linspace(-16, 4.2, 9) for x in (-6.5, -2.2, 0.5, 3.0) for y in (0.8, 1.7)]
            a = ready("rest", eyes); b = ready("floor", eyes); c = join("palm"); unwrap(c)
            bake(a, 2048, OUT + "/terrace_rest%s.png" % tag); bake(b, 2048, OUT + "/terrace_floor%s.png" % tag); bake(c, 512, OUT + "/terrace_palm%s.png" % tag)
            look(OUT + "/terrace_pano%s.png" % tag, (0.4, 1.4, -1.0), (0.4, 1.4, -5), size=(1024, 512), samples=64, pano=True)
            if st == 0: export("terrace", ["rest", "floor", "palm"])
