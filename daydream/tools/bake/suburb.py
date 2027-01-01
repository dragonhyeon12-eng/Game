"""8, Eternal Suburbia: the pink house, for miles."""
from how import *

PINK, TRIM, ROOF, BASE, PAPER = (0.93, 0.70, 0.74), (0.97, 0.96, 0.94), (0.56, 0.54, 0.60), (0.72, 0.70, 0.68), (0.97, 0.90, 0.84); W, D, EAVE, PEAK = 3.5, 2.7, 2.95, 5.55; SUN = (0.60, 0.60, 0.53); HALT = (-10.0, 0, -0.5)
def home(c, r): return (10.0 + 20 * c, 0, -13.0 - 26 * r)
OUT_, TEA = home(8, 2), home(2, 1)
FRONT, BACK, SIDE = [(-2.05, 1.55, 0.92, 1.15), (2.05, 1.55, 0.92, 1.15)], [(-1.6, 1.55, 0.92, 1.15), (1.6, 1.55, 0.92, 1.15)], (1.6, 0.9, 1.1)


def same(a, c, e=0.012): return all(abs(p - q) < e for p, q in zip(a, c))


def walls(b, hollow, seed=0, back=(), curtained=True):
    """The outside walls again, with real holes where the windows are."""
    door = [(2.98, 4.02, 0.16, 2.24)]; ins, kin = PAPER, PLAIN; hole = lambda x, y, w, h: (x - w / 2, x + w / 2, y - h / 2, y + h / 2)
    wall(b, (W, 0, D - 0.06), (-W, 0, D - 0.06), 0.16, EAVE, 0.12, PINK, PLANK, [hole(W - x, y, w, h) for x, y, w, h in FRONT] + door, ins, kin)
    wall(b, (-W, 0, -D + 0.06), (W, 0, -D + 0.06), 0.16, EAVE, 0.12, PINK, PLANK, [hole(x + W, y, w, h) for x, y, w, h in BACK] + list(back), ins, kin)
    for s in (-1, 1): z0, z1 = (D - 0.12) * s, (-D + 0.12) * s; wall(b, (s * (W - 0.06), 0, -z0), (s * (W - 0.06), 0, -z1), 0.16, EAVE, 0.12, PINK, PLANK, [hole(0.9 + D - 0.12, *SIDE[:1], SIDE[1], SIDE[2])], ins, kin)
    k = 0
    for l, z, t in ((FRONT, D, 0.0), (BACK, -D, math.pi)):
        for x, y, w, h in l:
            k += 1
            with at(b, (x, y, z), t): window(b, w, h, seed + k, curtained)
    for s in (-1, 1):
        k += 1
        with at(b, (s * W, SIDE[0], 0.9 * s), s * math.pi / 2): window(b, SIDE[1], SIDE[2], seed + k, curtained)
    for z, t in ((D, 0.0), (-D, math.pi)):          # up in the roof: a window with nothing much behind it
        with at(b, (0, 3.95, z), t): b.put("attic"); b.box((0, 0, 0.004), (0.86, 0.90, 0.004), (0.30, 0.30, 0.34), PLAIN, faces="Z"); b.box((0, 0, 0.018), (0.80, 0.84, 0.004), (0.86, 0.93, 0.96), GLASS, faces="Z"); [b.box((e * 0.24, 0.02, 0.0085), (0.26, 0.84, 0.003), (0.94, 0.90, 0.84), CLOTH, faces="Z") for e in (-1, 1)]


def window(b, w, h, seed=0, curtained=True):
    """A real one, with its curtains (its glass is put in here)."""
    big = (w / 0.92, h / 1.15, 1); up_ = 0.11 * big[1] if seed % 5 == 3 else 0.0; b.put("window_up" if up_ else "window", big=big)
    for y, z in ((h / 4 - 0.006, -0.030), (-h / 4 + 0.008 + up_, -0.068)): b.box((0, y, z), (w - 0.09, h / 2 - 0.05, 0.004), (0.86, 0.93, 0.96), GLASS, faces="Z")
    if not curtained: return
    b.put("curtain_rail", (0, h / 2 + 0.10, -0.232), big=(big[0], 1, 2.4))
    for s in (-1, 1): b.put("curtain_l", (s * (w / 2 + 0.07), h / 2 + 0.10, -0.232), big=((0.94 + 0.22 * hash3((seed, s, 1))) * big[0], (h + 0.20 + 0.03 * hash3((seed, s, 2))) / 1.36, 1), flip="x" if s > 0 else "", tint=(1.0, 0.98, 0.94))


def outside(b, seed=0, mat_=True, shut=(0.56, 0.66, 0.76)):
    """Everything on a house that a drawing of one leaves out."""
    r = np.random.default_rng(seed + 40); o = 0.42; drop = (PEAK - EAVE) / W * o; z = D + 0.40; low = EAVE - drop; slope = math.atan2(PEAK - EAVE, W)
    for s in (-1, 1):                      # gutters, and the pipes down from them
        b.put("gutter", (s * 3.975, 0, 0), 0.0 if s > 0 else math.pi); b.box((s * (W + 0.17), 0.03, s * (D + 0.02) - s * 0.10), (0.42, 0.06, 0.24), (0.80, 0.78, 0.74), CONCRETE, r=0.012)
        # shingles that have lifted, slipped, or been put back
        for i in range(26):
            t, q = r.uniform(0.05, 0.95), r.uniform(-z + 0.15, z - 0.15); row = round(t * 4.6 / 0.32) * 0.32 / 4.6; p = np.array([s * (W + o) * (1 - row), low + (PEAK - low) * row + 0.13, q]); w = r.uniform(0.16, 0.30); c = np.array(ROOF) * r.uniform(0.82, 1.14); b.box(p + np.array([s * math.sin(slope), math.cos(slope), 0]) * 0.012, (0.34, 0.014, w), tuple(np.minimum(c, 1)), SHINGLE, faces="xXYzZ", tilt=(0, 0, -s * (slope + r.uniform(0.0, 0.05))), r=0.0)
    for i in range(20):                    # along the ridge
        q = -z + 0.16 + i * (2 * z - 0.32) / 19
        for s in (-1, 1): b.box((s * 0.085, PEAK + 0.155 - 0.02 * (i % 2), q), (0.23, 0.018, 0.345), tuple(np.array(ROOF) * (0.86 + 0.16 * r.random())), SHINGLE, faces="xXYzZ", tilt=(0, 0, -s * (slope + 0.02)), r=0.0)
    b.put("spout", (-1.5, 4.57, -1.6), tilt=(0, slope)); b.put("flashing", (1.6, 4.50, -0.9), tilt=(0, -slope), big=(1.10, 1, 1))
    # the front: shutters, a lamp, a number, a letter box, a bell, a mat, pots
    for x, y, w, h in FRONT: [b.put("shutter", (x + e * (w / 2 + 0.285), y, D), flip="x" if e > 0 else "", tint=shut) for e in (-1, 1)]
    b.put("wall_lamp", (0.90, 2.02, D)); b.lathe((0.90, 1.94, D + 0.14), (0, 1, 0), [(0, 0.030), (0.10, 0.036)], (0.98, 0.94, 0.82), PLAIN, 10, caps=False)
    b.put("letters", (-0.93, 1.34, D)); b.put("bell", (0.80, 1.28, D))
    if mat_: b.put("mat", (0.03, 0.122, D + 0.36), 0.05)
    for x, q, sd in ((-0.60, 1.0, 1), (0.60, 0.8, 2)): b.put("pot", (x, 0.121, D + 0.26 + 0.05 * sd), seed + x * 5, big=q); bush(b, (x, 0.12 + 0.19 * q, D + 0.26 + 0.05 * sd), int(seed + x * 9 + 30), (0.20 * q, 0.38 * q, 0.20 * q), "broad", 0.19 * q, 26, 0.45, 0.6)
    # the side: a meter with its pipe, a hose on its reel, a grille low down, and what hums round the back
    b.put("meter", (W, 1.42, -1.25), math.pi / 2); b.put("hose_reel", (-W, 0.72, 0.2), -math.pi / 2); b.put("cooler", (-0.2, 0.0, -D - 0.42), math.pi)
    for x, z_, t in ((-2.6, D + 0.05, 0.0), (2.7, D + 0.05, 0.0), (0.0, -D - 0.05, math.pi)):
        with at(b, (x, 0.09, z_), t, big=0.5): vent(b, 0.7, 0.22, (0.40, 0.41, 0.43))


def room(b, seed=0):
    """What you can make out through the windows of the ones that are shut."""
    b.quad((-3.38, 0.165, 2.58), (3.38, 0.165, 2.58), (3.38, 0.165, -2.58), (-3.38, 0.165, -2.58), (0.66, 0.50, 0.36), BOARD); b.quad((-3.38, 2.9, -2.58), (3.38, 2.9, -2.58), (3.38, 2.9, 2.58), (-3.38, 2.9, 2.58), (0.97, 0.96, 0.94), PLAIN)
    b.box((0, 1.5, 0), (0.10, 2.7, 5.1), PAPER, PLAIN, faces="xX"); b.put("rug", (-1.9, 0.168, 0.3), 0.06); b.put("sofa", (-2.0, 0.165, -1.3)); b.put("standard_lamp", (-0.55, 0.165, 1.6)); b.put("picture1", (-1.9, 1.75, -2.575)); b.put("picture3", (-0.06, 1.7, 0.6), -math.pi / 2); b.put("picture2", (0.06, 1.7, 0.4), math.pi / 2)
    b.put("table", (2.0, 0.165, -0.3), 0.04); b.put("dining_chair", (1.2, 0.165, 0.45), 2.3); b.put("dining_chair", (2.6, 0.165, 0.75), 3.4); b.put("vase", (2.0, 0.892, -0.3)); b.put("dresser", (2.1, 0.165, -2.18))


def lot(b, c, r, rng):
    """What's lying about on one lawn. (Not much is the same twice.)"""
    o = np.array(home(c, r)); g = lambda x, z, y=0.0: o + [x, y, z]; pick = lambda *q: q[rng.integers(0, len(q))]
    for i in range(8):                     # stones to the front door
        if rng.random() < 0.08: continue
        b.put("paving", g(rng.uniform(-0.06, 0.06), 3.86 + i * 0.52, 0.004 + rng.uniform(0, 0.012)), rng.uniform(-0.12, 0.12) + (math.pi if rng.random() < 0.5 else 0), (rng.uniform(-0.03, 0.03), rng.uniform(-0.03, 0.03)), (rng.uniform(0.84, 1.08), 1, rng.uniform(0.86, 1.05)), tuple(np.array((1.0, 0.99, 0.97)) * rng.uniform(0.86, 1.05)))
    # its letter box
    x = 1.15 if rng.random() < 0.7 else -1.15; t = rng.uniform(-0.25, 0.25); lean = rng.normal(0, 0.05); col = pick((0.42, 0.50, 0.56), (0.86, 0.86, 0.84), (0.60, 0.26, 0.22), (0.36, 0.48, 0.38)); col = (0.96, 0.76, 0.28) if (c, r) == (8, 2) else col          # (yellow, like its door)
    with at(b, g(x, 7.35), t, (rng.normal(0, 0.03), lean)): b.put("mailpost"); b.put("mailbox", tint=col)
    k = (c * 7 + r * 5) % 9
    if k == 0:                             # washing
        for s in (-1, 1): b.put("washing_post", g(-7.2 + s * 1.72, -5.2), tilt=(0, rng.normal(0, 0.012)))
        for z in (-0.4, 0.0, 0.4): cable(b, [g(-8.9, -5.2 + z, 1.90), g(-5.5, -5.2 + z, 1.90)], 0.004, (0.90, 0.90, 0.88), 0.06, 4, 8)
        for i, (x, w, h, c2) in enumerate(((-8.3, 0.9, 1.05, (0.97, 0.97, 0.96)), (-7.1, 0.55, 0.62, (0.70, 0.82, 0.88)), (-6.4, 0.5, 0.7, (0.96, 0.84, 0.72)))):
            with at(b, g(x - w / 2, -5.2 + (0.4 if i == 1 else 0), 1.872)): curtain(b, w, h, c2, 2, 0.05, i + c)
    elif k == 2:                           # two chairs and a table
        for s, t in ((-1, 0.5), (1, -0.35)): b.put("slat_chair", g(-6.2 + s * 0.78, 3.2 + 0.2 * s), t)
        b.put("round_table", g(-6.2, 3.36), 0.3)
        with at(b, g(-6.14, 3.30, 0.625), 0.7): cup(b)
    elif k == 4:                           # a bath for the birds
        b.put("bird_bath", g(5.6, 3.0), c * 1.3); b.post(g(5.6, 3.0, 0.747), g(5.6, 3.0, 0.752), 0.29, (0.46, 0.62, 0.68), METAL)
    elif k == 5: b.put("ball", g(5.0, 4.6), 0.4, (0.7, 0.2)); b.put("trike", g(6.3, 2.6), 0.8)          # a small one's things
    elif k == 7:                           # the sprinkler's been left out, and its hose
        p = g(-5.8, 4.4); b.put("lawn_sprinkler", p, 0.4); b.tube([p + [0.18, 0.02, 0.0], p + [0.9, 0.015, 0.7], p + [1.8, 0.015, 0.1], p + [2.2, 0.015, -1.0], p + [2.32, 0.10, -1.7]], 0.011, (0.30, 0.52, 0.36), CLOTH, 6, 0.5)
    elif k == 8: [b.put("wheelie", g(4.1 + i * 0.66, -1.6 + rng.uniform(-0.1, 0.1)), rng.uniform(-0.3, 0.3), tint=[(0.36, 0.50, 0.42), (0.40, 0.43, 0.48)][i]) for i in range(2)]
    if k in (1, 3, 6):                     # a bed of flowers along the front, and what it's watered with
        for i in range(5):
            x = 1.35 + i * 0.42
            if rng.random() < 0.85: bush(b, g((1 if k != 3 else -1) * x, 3.05 + rng.uniform(-0.05, 0.08)), c * 40 + r * 9 + i, (0.24, rng.uniform(0.34, 0.52), 0.22), "slim" if i % 2 else "broad", 0.24, 22, 0.5, 0.65)
        if k != 1: b.put("watering_can", g((1 if k != 3 else -1) * 3.7, 3.3), rng.uniform(0, 6))


def mix(c, k): return tuple(min(q * k, 1.0) for q in c)


def boards(b, regions, seed):
    """A floor: boards that end where they end, each from its own bit of tree, with the dark showing between them."""
    r = np.random.default_rng(seed)
    for x0, x1, z0, z1 in regions:
        b.quad((x0, 0.1585, z1), (x1, 0.1585, z1), (x1, 0.1585, z0), (x0, 0.1585, z0), (0.20, 0.14, 0.10), PLAIN); n = max(1, round((z1 - z0) / 0.128)); w = (z1 - z0) / n
        for i in range(n):
            x = x0 - r.uniform(0.0, 1.4)
            while x < x1 - 0.02:
                l = r.uniform(1.1, 2.3); a, c = max(x, x0), min(x + l, x1); x += l
                if c - a < 0.01: continue
                q = b.box(((a + c) / 2, 0.160, z0 + (i + 0.5) * w), (c - a - 0.0025, 0.010, w - 0.0028), tuple(np.array((0.74, 0.55, 0.38)) * r.uniform(0.84, 1.08) * [1, r.uniform(0.97, 1.02), r.uniform(0.93, 1.03)]), BOARD, faces="Y", r=0.0); q[5] = q[5] + r.uniform(-8, 8, 3)


def windows(L, h):
    for s in (-1, 1): pane_of_sky(L, h + np.array((s * 2.05, 1.55, 2.40)), (0, -0.15, -1), 0.80, 1.05, 1.7); pane_of_sky(L, h + np.array((s * 1.6, 1.55, -2.40)), (0, -0.15, 1), 0.80, 1.05, 1.5); pane_of_sky(L, h + np.array((s * 3.20, 1.6, 0.9 * s)), (-s, -0.15, 0), 0.80, 1.0, 1.5)


@place("suburbia")
def suburbia(b, tape):
    homes = [np.array(OUT_), np.array(TEA)]; one = [None]; far = [None]; b.tiny = 0.22
    def skip(name, q):
        if halt_skip(q, HALT): return True
        o = np.array([q[1][3], q[1][7], q[1][11]]); at_home = one[0] == name or any(np.abs(o - h).sum() < 0.02 and np.abs(np.array(q[1])[[0, 5, 10]] - 1).sum() < 0.01 for h in homes)
        if q[0] == "box":
            z, col, kind = q[3], q[4], q[5]
            if kind == GLASS: return name != far[0]
            if kind == BOARD and same(col, (0.80, 0.62, 0.44)) and z[0] > 1.9 and abs(z[1] - 0.16) < 0.01: return True          # (floors: they've boards now)
            if kind == PLANK and same(col, PINK) and min(z[0], z[2]) < 0.13 and z[1] < 2.9: return True
            if same(z, (0.62, 1.04, 5.0)): return True                              # (hedges)
            if kind == LIT and same(col, (0.86, 0.94, 1.0)): return True            # (windows, from inside)
            if same(z, (0.05, 1.15, 0.03)) or same(z, (0.92, 0.05, 0.03)): return True
            if kind == PLAIN and z[2] < 0.06 and abs(q[2][2]) < 0.001 and abs(q[2][0]) < 0.001 and min(z[0], z[1]) < 0.06: return True          # (the bars in the windows: they're sashes now)
        if q[0] == "quad":
            if q[7] == TOWN: return False
            if same(q[6], PAPER): return True
        return q[0] in ("lump", "post") and name in soft
    import json; t0 = json.load(open(tape)); own = [t for t in t0 if t["own"] and t["name"][0] == "m"]; one[0] = next(t["name"] for t in own if t["ops"][0][0] == "box" and same(t["ops"][0][3], (7.1, 0.16, 5.5))); far[0] = next(t["name"] for t in own if t["ops"][0][0] == "box" and same(t["ops"][0][3], (7.0, 2.95, 5.4))); sort = {}
    for t in own:
        f = t["ops"][0]
        if f[0] == "lump": sort.setdefault("bush", []).append(t["name"])
        elif f[0] == "post": sort.setdefault("tree", []).append(t["name"])
        elif f[0] == "box" and same(f[3], (0.62, 1.04, 5.0)): sort["hedge"] = [t["name"]]
    b.hollow = lambda q: q[3] == BRICK and q[4] == "xXzZ" and q[1][1] < 0.1          # (what the two houses you can go into stand on: there's a floor in it, and stairs)
    soft = set(sum(sort.values(), [])); b.read(tape, skip); main = b.now; rng = np.random.default_rng(12); thing = {t.name: t for t in b.things}
    for t in b.things:
        for p in t.patches:
            if p.kind == TOWN: p.k = 0.0                                             # (its light's from above)
    b.now = thing[far[0]]                  # the ones far off: their windows, frames and corners, flat
    for q in b.boxes:
        if q[7] is b.now and q[3] == GLASS: q[3] = METAL; q[2] = np.array((0.34, 0.40, 0.46)); b.box((q[0][0, 3], q[0][1, 3], q[0][2, 3] * 0.998), (1.16, 1.36, 0.04), TRIM, PLAIN, faces="zZ", r=0.0) if False else None
    for s in (-1, 1):
        for x in (2.05, 1.6): z = 2.755 if x > 2 else -2.755; [b.box((s * x + dx, 1.55 + dy, z), (w, h, 0.03), TRIM, PLAIN, faces="Z" if z > 0 else "z", r=0.0) for dx, dy, w, h in ((0, 0.6, 1.1, 0.09), (0, -0.6, 1.14, 0.09), (0.5, 0, 0.09, 1.2), (-0.5, 0, 0.09, 1.2), (0, 0, 0.05, 1.2), (0, 0, 1.0, 0.05))]
        b.box((s * 3.505, 1.6, 0.9 * s), (0.02, 1.2, 1.0), TRIM, PLAIN, faces="X" if s > 0 else "x", r=0.0); b.box((s * 3.52, 1.6, 0.9 * s), (0.02, 1.04, 0.84), (0.34, 0.40, 0.46), METAL, faces="X" if s > 0 else "x", r=0.0)
        for z in (-2.7, 2.7): b.box((s * 3.5, 1.5, z), (0.15, 2.9, 0.15), TRIM, PLAIN, faces="xXzZ", r=0.0)
        for z in (-3.12, 3.12): b.quad(*[(s * 3.92, 2.60, z), (0, 5.64, z), (0, 5.80, z), (s * 3.92, 2.76, z)][::1 if s * z < 0 else -1], TRIM, PLAIN)
    for z, f in ((2.71, "Z"), (-2.71, "z")): b.box((0, 3.95, z), (0.98, 1.02, 0.03), TRIM, PLAIN, faces=f, r=0.0); b.box((0, 3.95, z * 1.004), (0.80, 0.84, 0.03), (0.34, 0.40, 0.46), METAL, faces=f, r=0.0)
    b.now = thing[one[0]]; walls(b, False, 1); room(b, 1); outside(b, 1)
    for i, h in enumerate(homes): 
        b.now = main; b.here = move(h); walls(b, True, 2 + i); outside(b, 2 + i, i == 1, *([] if i else [(0.96, 0.76, 0.28)])); b.here = np.eye(4)
    for i, n in enumerate(sort["bush"]): b.now = thing[n]; bush(b, (0, -0.02, 0), 11 + i, [(0.64, 0.98, 0.60), (0.56, 0.84, 0.62), (0.70, 0.78, 0.56)][i], "broad", 0.175, 270, [0.32, 0.0, 0.14][i], [0.5, 0.3, 0.7][i])
    for i, n in enumerate(sort["tree"]): b.now = thing[n]; tree(b, (0, 0, 0), [1, 5, 9][i], [5.6, 6.3, 5.0][i], [2.4, 2.1, 2.6][i], [0.15, 0.14, 0.16][i], ["broad", "slim", "broad"][i], 0.41, hue=[0.5, 0.35, 0.65][i], many=2.7)
    b.now = thing[sort["hedge"][0]]; hedge(b, (0.62, 1.04, 5.0), 3)
    b.now = main
    for r in range(4):
        for c in range(9): lot(b, c, r, rng)
    for r in range(5):                     # the road: its drains, its lids, its patches; and a hydrant here and there
        for c in range(9):
            x, z = 20.0 * c, -26.0 * r
            if (c + r) % 3 == 1: b.put("gully", (x + 6.0, 0, z + 3.18))
            if (c * 3 + r) % 5 == 2: b.put("manhole", (x + 13.0, 0, z - 1.6), c * 0.7)
            if (c * 5 + r * 2) % 7 == 3: b.put("hydrant", (x + 3.4, 0.0, z + (4.2 if r % 2 else -4.2)), 0.3 * c); b.solid((x + 3.22, 0, z + (4.02 if r % 2 else -4.38)), (x + 3.58, 0.7, z + (4.38 if r % 2 else -4.02)))
    halt(b, HALT, 1)
    for i, h in enumerate(homes):
        with at(b, h): boards(b, [(-3.38, 3.38, -2.58, 2.58)] if i else [(-3.38, -1.0, -2.58, 2.58), (1.0, 3.38, -2.58, 2.58), (-1.0, 1.0, 1.41, 2.58)], 60 + i)
    b.now = main
    for h in homes:                        # skirting, and a rail along the top
        with at(b, h):
            for y, t in ((0.215, 0.11), (2.62, 0.045)):
                for s in (-1, 1): b.box((s * 3.355, y, 0), (0.025, t, 5.1), TRIM, PLAIN, faces="xXYy")
                b.box((0, y, -2.555), (6.7, t, 0.025), TRIM, PLAIN, faces="ZYy"); [b.box((s * 1.995, y, 2.555), (2.75, t, 0.025), TRIM, PLAIN, faces="zYyxX") for s in (-1, 1)] if y < 1 else b.box((0, y, 2.555), (6.7, t, 0.025), TRIM, PLAIN, faces="zYy")
    for h in homes:                        # the foot of the walls
        with at(b, h):
            for q in (-1, 1): b.box((0, 0.150, q * 2.66), (7.10, 0.02, 0.18), (0.72, 0.70, 0.68), BRICK, faces="Y", r=0.0); b.box((q * 3.46, 0.150, 0), (0.18, 0.02, 5.14), (0.72, 0.70, 0.68), BRICK, faces="Y", r=0.0)
    # indoors, at the one with the way down: the edge of the floor round the stairs, a lamp, a picture, a coat, a plant
    with at(b, OUT_):
        for s in (-1, 1): b.box((s * 0.995, 0.074, -0.6), (0.014, 0.20, 4.02), TRIM, PLAIN, faces="x" if s > 0 else "X", r=0.0)
        b.box((0, 0.0, 1.396), (2.0, 0.34, 0.012), TRIM, PLAIN, faces="z", r=0.0); b.box((0, 0.171, 1.42), (2.0, 0.012, 0.09), (0.66, 0.50, 0.35), BOARD, faces="YzZ")
        b.put("shade", (0, 2.10, 0.2)); b.lump((0, 2.10, 0.2), (0.045, 0.055, 0.045), (1.0, 0.86, 0.62), LIT, 0, 1, (8, 12))
        b.put("picture1", (0.0, 1.85, -2.57)); b.put("picture2", (3.365, 1.85, -0.9), -math.pi / 2); b.put("pegs", (-3.365, 1.72, 0.55), math.pi / 2); b.put("rug", (2.2, 0.166, 0.2), math.pi / 2, big=(0.72, 1, 0.72)); bush(b, (2.95, 0.46, -2.15), 77, (0.34, 0.95, 0.34), "slim", 0.26, 60, 0.0, 0.4)
        for s in (-1, 1): b.box((s * 1.03, 1.066, -0.8), (0.11, 0.035, 3.66), (0.52, 0.36, 0.22), BOARD, r=0.012)
        b.lump((-1.75, 1.545, -2.25), (0.045, 0.055, 0.045), (1.0, 0.86, 0.62), LIT, 0, 1, (8, 12)) if False else None
    # indoors, at the one with its table set
    with at(b, TEA):
        b.put("rug", (0.0, 0.166, -0.5), 0.02); b.put("picture2", (0.42, 1.78, -2.57)); b.put("picture3", (-0.38, 1.92, -2.57)); b.put("picture1", (-3.365, 1.75, 0.8), math.pi / 2)
        b.put("shade", (0, 2.145, -0.6)); b.lump((0, 2.145, -0.6), (0.045, 0.055, 0.045), (1.0, 0.86, 0.62), LIT, 0, 1, (8, 12)); bush(b, (3.05, 0.46, -2.2), 78, (0.34, 1.0, 0.34), "slim", 0.26, 60, 0.0, 0.4)
    eyes = [(x, 1.6, -26.0 * r + z) for x in np.linspace(-12, 182, 50) for r in range(5) for z in (-4.0, 0.0, 4.0)] + [(20.0 * c + dx, 1.6, -26.0 * r - 13) for c in range(10) for r in range(4) for dx in (-1, 1, 4, -4)] + [tuple(np.array(TEA) + (x, 1.5, z)) for x in (-2.3, 0, 2) for z in (-1.8, 0.4, 1.8)] + [tuple(np.array(OUT_) + (x, y, z)) for x, y, z in ((0, 1.5, 2.0), (-2, 1.5, 0), (2, 1.5, 0), (0, 0.4, -0.4), (0, -1.4, -4), (0, -1.4, -7))]
    def gain(p):                           # (your eyes get used to it, indoors)
        c = p.P.mean(0); mine = p.thing is not None and p.thing.own
        if mine: c = p.thing.at[0][:3, :3] @ c + p.thing.at[0][:3, 3]
        if mine and p.N[0][2] > 0.5: return 1.0          # (the outside of a door)
        for h in homes:
            q = c - h
            if abs(q[0]) < 3.455 and abs(q[2]) < 2.655 and 0.1 < q[1] < 2.97: return 2.5
            if h is homes[0] and q[1] < 0.1: return 3.0
        return 1.0
    foot = [(p[0] - 3.5, p[2] - 2.7, p[0] + 3.5, p[2] + 2.7) for p in (home(c, r) for c in range(-1, 10) for r in range(-1, 5))]
    return dict(size=2048, dens=40, glow=2.0, up=1.0, near=3.0, stand=eyes, samples=40, gain=gain, sky=lambda L: (sun(L, SUN, 2.1, (1.0, 0.91, 0.76)), sky(L, (0.50, 0.70, 1.0), 0.62), [windows(L, h) for h in homes]), eyes=[((30.0, 6.0, -26.0), None, None)], look=((3.0, 1.7, -4.0), (12.0, 1.6, -12.5)), above=((-30.0, -114.0, 210.0, 14.0), 2048, 1092, foot, (0.42, 0.51, 0.235)))
