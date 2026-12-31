"""8, Eternal Suburbia: the pink house, for miles."""
from how import *

PINK, TRIM, ROOF, BASE, PAPER = (0.93, 0.70, 0.74), (0.97, 0.96, 0.94), (0.56, 0.54, 0.60), (0.72, 0.70, 0.68), (0.97, 0.90, 0.84); W, D, EAVE, PEAK = 3.5, 2.7, 2.95, 5.55; SUN = (0.60, 0.60, 0.53); HALT = (-10.0, 0, -0.5)
def home(c, r): return (10.0 + 20 * c, 0, -13.0 - 26 * r)
OUT_, TEA = home(8, 2), home(2, 1)
FRONT, BACK, SIDE = [(-2.05, 1.55, 0.92, 1.15), (2.05, 1.55, 0.92, 1.15)], [(-1.6, 1.55, 0.92, 1.15), (1.6, 1.55, 0.92, 1.15)], (1.6, 0.9, 1.1)


def same(a, c, e=0.012): return all(abs(p - q) < e for p, q in zip(a, c))


def sash(b, w, h, glass=True, seed=0):
    """What's in a window's hole, seen from outside (+z): two sashes, one behind the other, the lower a little up now and then."""
    up = 0.10 if seed % 5 == 3 else 0.0
    for y, z, o in ((h / 4, 0.0, 0), (-h / 4 + up, -0.035, 1)):
        hh = h / 2 + 0.02
        for s in (-1, 1): b.box((s * (w / 2 - 0.022), y, z), (0.044, hh, 0.035), TRIM, PLAIN); b.box((0, y + s * (hh / 2 - 0.02), z), (w - 0.088, 0.040, 0.035), TRIM, PLAIN)
        b.box((0, y, z), (0.018, hh - 0.08, 0.022), TRIM, PLAIN)
        if glass: b.box((0, y, z), (w - 0.088, hh - 0.08, 0.004), (0.86, 0.93, 0.96), GLASS, faces="Z")


def curtains(b, w, h, seed, col=(0.96, 0.93, 0.87)):
    """Just inside: a rail, one each side, and a strip across the top."""
    b.tube([(-w / 2 - 0.10, h / 2 + 0.07, -0.13), (w / 2 + 0.10, h / 2 + 0.07, -0.13)], 0.010, (0.70, 0.58, 0.40), METAL, 6)
    for s in (-1, 1):
        with at(b, (s * (w / 2 + 0.06), h / 2 + 0.07, -0.13), 0.0 if s < 0 else math.pi): curtain(b, w * (0.36 + 0.10 * hash3((seed, s, 1))), h + 0.20 + 0.03 * hash3((seed, s, 2)), col, 4, 0.024, seed * 2 + s, 0.55 if seed % 3 == 0 else 0.0)


def walls(b, hollow, seed=0):
    """The outside walls again, with real holes where the windows are."""
    door = [(2.98, 4.02, 0.16, 2.24)] if hollow else []; ins, kin = PAPER, PLAIN; hole = lambda x, y, w, h: (x - w / 2, x + w / 2, y - h / 2, y + h / 2)
    wall(b, (W, 0, D - 0.06), (-W, 0, D - 0.06), 0.16, EAVE, 0.12, PINK, PLANK, [hole(W - x, y, w, h) for x, y, w, h in FRONT] + door, ins, kin)
    wall(b, (-W, 0, -D + 0.06), (W, 0, -D + 0.06), 0.16, EAVE, 0.12, PINK, PLANK, [hole(x + W, y, w, h) for x, y, w, h in BACK], ins, kin)
    for s in (-1, 1): z0, z1 = (D - 0.12) * s, (-D + 0.12) * s; wall(b, (s * (W - 0.06), 0, -z0), (s * (W - 0.06), 0, -z1), 0.16, EAVE, 0.12, PINK, PLANK, [hole(0.9 + D - 0.12, *SIDE[:1], SIDE[1], SIDE[2])], ins, kin)
    k = 0
    for l, z, t in ((FRONT, D, 0.0), (BACK, -D, math.pi)):
        for x, y, w, h in l:
            k += 1
            with at(b, (x, y, z - math.copysign(0.045, z)), t): sash(b, w, h, True, seed + k); curtains(b, w, h, seed + k)
    for s in (-1, 1):
        k += 1
        with at(b, (s * (W - 0.045), SIDE[0], 0.9 * s), s * math.pi / 2): sash(b, SIDE[1], SIDE[2], True, seed + k); curtains(b, SIDE[1], SIDE[2], seed + k)
    for z, t in ((D, 0.0), (-D, math.pi)):          # up in the roof: a window with nothing much behind it
        with at(b, (0, 3.95, z), t): b.box((0, 0, 0.012), (0.86, 0.90, 0.02), (0.30, 0.30, 0.34), PLAIN, faces="Z"); b.box((0, 0, 0.034), (0.80, 0.84, 0.004), (0.86, 0.93, 0.96), GLASS, faces="Z"); [b.box((e * 0.24, 0.02, 0.024), (0.26, 0.84, 0.006), (0.94, 0.90, 0.84), CLOTH, faces="Z") for e in (-1, 1)]


def outside(b, seed=0, mat_=True):
    """Everything on a house that a drawing of one leaves out."""
    r = np.random.default_rng(seed + 40); o = 0.42; drop = (PEAK - EAVE) / W * o; z = D + 0.40; low = EAVE - drop; slope = math.atan2(PEAK - EAVE, W)
    for s in (-1, 1):                      # gutters, and the pipes down from them
        x = s * (W + o + 0.055); P = []
        for q in (-z - 0.02, z + 0.02): P.append([[x + math.cos(a) * 0.058, low + 0.075 + math.sin(a) * 0.058, q] for a in np.linspace(math.pi, 2 * math.pi, 9)])
        g = grid(P, None, np.zeros((2, 9, 2)) + np.stack(np.meshgrid(np.linspace(0, 0.2, 9), [0, 2 * z]), -1), 0.19, 2 * z, TRIM, METAL); inner = Patch(g.P, -g.N, g.U, g.S, g.F[:, ::-1].copy(), g.w, g.h, TRIM, METAL); b.add(g); b.add(inner)
        for q in (-z - 0.02, z + 0.02): b.lathe((x, low + 0.075, q), (0, 0, math.copysign(1, q)), [(0, 0.058), (0.006, 0.058)], TRIM, METAL, 14)
        for q in np.linspace(-z + 0.3, z - 0.3, 6): b.box((x - s * 0.03, low + 0.080, q), (0.10, 0.012, 0.022), TRIM, METAL, r=0.0)
        q = s * (D + 0.02); b.tube([(x, low + 0.03, q), (x, low - 0.10, q), (s * (W + 0.09), low - 0.46, q - s * 0.10), (s * (W + 0.09), 0.22, q - s * 0.10), (s * (W + 0.22), 0.10, q - s * 0.10)], 0.034, TRIM, METAL, 9, 0.07); [b.box((s * (W + 0.05), y, q - s * 0.10), (0.10, 0.03, 0.085), TRIM, METAL, r=0.0) for y in (0.7, 1.9)]
        b.box((s * (W + 0.17), 0.03, q - s * 0.10), (0.42, 0.06, 0.24), (0.80, 0.78, 0.74), CONCRETE)
        # the eaves from below, and shingles that have lifted, slipped, or been put back
        for i in range(26):
            t, q = r.uniform(0.05, 0.95), r.uniform(-z + 0.15, z - 0.15); row = round(t * 4.6 / 0.32) * 0.32 / 4.6; p = np.array([s * (W + o) * (1 - row), low + (PEAK - low) * row + 0.13, q]); w = r.uniform(0.16, 0.30); c = np.array(ROOF) * r.uniform(0.82, 1.14); b.box(p + np.array([s * math.sin(slope), math.cos(slope), 0]) * 0.012, (0.34, 0.014, w), tuple(np.minimum(c, 1)), SHINGLE, faces="xXYzZ", tilt=(0, 0, -s * (slope + r.uniform(0.0, 0.05))), r=0.0)
    for i in range(20):                    # along the ridge
        q = -z + 0.16 + i * (2 * z - 0.32) / 19
        for s in (-1, 1): b.box((s * 0.085, PEAK + 0.155 - 0.02 * (i % 2), q), (0.23, 0.018, 0.345), tuple(np.array(ROOF) * (0.86 + 0.16 * r.random())), SHINGLE, faces="xXYzZ", tilt=(0, 0, -s * (slope + 0.02)), r=0.0)
    b.lathe((-1.5, 4.30, -1.6), (0, 1, 0), [(0, 0.055), (0.55, 0.055), (0.55, 0.075), (0.60, 0.075), (0.62, 0.05)], (0.62, 0.62, 0.64), METAL, 12); b.lathe((-1.5, 4.42, -1.6), (0, 1, 0), [(0, 0.16), (0.05, 0.10), (0.12, 0.062)], (0.50, 0.50, 0.53), METAL, 12, caps=False)
    for i in range(4): b.box((1.6 + (0.37 if i < 2 else -0.37) * (1 if i % 2 else 1) * 0, 4.40 + 0, -0.9), (0.78, 0.16, 0.78), (0.52, 0.52, 0.55), METAL, faces="xXzZ") if i == 0 else None
    # the front: a lamp, a number, a letter box, a bell, a mat, pots
    b.box((0.80, 2.05, D + 0.012), (0.12, 0.18, 0.024), (0.28, 0.28, 0.30), METAL); b.tube([(0.80, 2.07, D + 0.02), (0.80, 2.13, D + 0.09), (0.80, 2.10, D + 0.14)], 0.010, (0.28, 0.28, 0.30), METAL, 6, 0.03); b.lathe((0.80, 1.90, D + 0.14), (0, 1, 0), [(0, 0.035), (0.02, 0.05), (0.15, 0.06), (0.15, 0.085), (0.21, 0.02)], (0.28, 0.28, 0.30), METAL, 10); b.lathe((0.80, 1.915, D + 0.14), (0, 1, 0), [(0, 0.052), (0.135, 0.062)], (0.98, 0.94, 0.82), PLAIN, 10, caps=False)
    b.box((-0.80, 1.72, D + 0.012), (0.26, 0.17, 0.018), (0.24, 0.40, 0.50), PLAIN); [b.box((-0.86 + 0.06 * i, 1.72, D + 0.0225), (0.018 if i == 1 else 0.034, 0.085, 0.003), TRIM, PLAIN, faces="Z", r=0.0) for i in range(3)]; b.box((-0.80, 1.36, D + 0.05), (0.30, 0.20, 0.10), (0.36, 0.42, 0.46), METAL); b.box((-0.80, 1.475, D + 0.055), (0.32, 0.02, 0.13), (0.30, 0.36, 0.40), METAL, tilt=(0.25, 0, 0)); b.box((-0.80, 1.42, D + 0.103), (0.20, 0.022, 0.004), (0.05, 0.05, 0.06), PLAIN, faces="Z")
    b.box((0.70, 1.30, D + 0.012), (0.05, 0.09, 0.02), TRIM, PLAIN); b.post((0.70, 1.31, D + 0.02), (0.70, 1.31, D + 0.030), 0.013, (0.80, 0.66, 0.36), METAL)
    if mat_: b.box((0.03, 0.128, D + 0.40), (0.72, 0.016, 0.42), (0.52, 0.42, 0.32), CLOTH, 0.05); [b.box((0.03 - 0.26 + 0.13 * i, 0.1365, D + 0.40), (0.05, 0.002, 0.30), (0.40, 0.32, 0.24), CLOTH, 0.05, faces="Y", r=0.0) for i in range(5)]
    for x, q, h in ((-0.72, 0.15, 0.24), (0.66, 0.13, 0.18)): b.lathe((x, 0.12, D + 0.56), (0, 1, 0), [(0, q * 0.68), (h, q), (h, q * 1.12), (h + 0.035, q * 1.12), (h + 0.035, q * 0.92), (h - 0.02, q * 0.90)], (0.76, 0.46, 0.34), CONCRETE, 16, caps=False); b.post((x, 0.12 + h - 0.03, D + 0.56), (x, 0.12 + h - 0.02, D + 0.56), q * 0.9, (0.30, 0.22, 0.16), EARTH); bush(b, (x, 0.12 + h - 0.03, D + 0.56), int(seed + x * 9 + 30), (q * 1.35, q * 2.5, q * 1.35), "broad", q * 1.25, 26, 0.45, 0.6)
    # the side: a meter with its pipe, a hose on its reel, a grille low down, a tap, an air box round the back
    with at(b, (W, 1.42, -1.25), math.pi / 2): cabinet(b, 0.30, 0.42, 0.12, (0.66, 0.68, 0.68), False); b.lathe((0, 0.05, 0.12), (0, 0, 1), [(0, 0.08), (0.04, 0.08), (0.06, 0.05)], (0.80, 0.86, 0.88), METAL, 14); b.tube([(0, 0.21, 0.05), (0, 1.60, 0.05), (0, 1.72, 0.14)], 0.018, (0.62, 0.63, 0.64), METAL, 7, 0.05); b.tube([(0, -0.21, 0.05), (0, -1.45, 0.05)], 0.018, (0.62, 0.63, 0.64), METAL, 7)
    with at(b, (-W, 0.72, 0.2), -math.pi / 2):
        b.box((0, 0, 0.03), (0.10, 0.26, 0.05), (0.40, 0.42, 0.42), METAL); b.lathe((0, 0, 0.06), (0, 0, 1), [(0, 0.17), (0.0, 0.05), (0.13, 0.05), (0.13, 0.17)], (0.36, 0.40, 0.40), METAL, 18, caps=False); [b.tube([(math.cos(a) * q, math.sin(a) * q, 0.08 + 0.022 * (k % 4)) for a in np.linspace(0, 2 * math.pi, 18)], 0.011, (0.30, 0.52, 0.36), CLOTH, 5, caps=False) for k, q in enumerate((0.065, 0.075, 0.07, 0.08, 0.095, 0.10, 0.098, 0.105, 0.125, 0.12))]; b.tube([(0.125, 0, 0.12), (0.135, -0.35, 0.12), (0.12, -0.66, 0.20), (0.5, -0.70, 0.42), (0.9, -0.705, 0.36), (1.3, -0.705, 0.7), (0.9, -0.705, 1.0)], 0.011, (0.30, 0.52, 0.36), CLOTH, 6, 0.14); b.tube([(-0.35, -0.1, 0.0), (-0.35, -0.1, 0.08), (-0.35, -0.15, 0.09)], 0.012, (0.76, 0.62, 0.36), METAL, 7, 0.02); b.lathe((-0.35, -0.08, 0.055), (0, 1, 0), [(0, 0.008), (0.03, 0.008), (0.03, 0.028), (0.04, 0.028)], (0.70, 0.26, 0.20), METAL, 8)
    for x, z_, t in ((-2.6, D + 0.05, 0.0), (2.7, D + 0.05, 0.0), (0.0, -D - 0.05, math.pi)):
        with at(b, (x, 0.09, z_), t, big=0.5): vent(b, 0.7, 0.22, (0.40, 0.41, 0.43))
    with at(b, (-0.2, 0.0, -D - 0.42), math.pi):
        b.box((0, 0.05, 0), (0.98, 0.10, 0.52), (0.78, 0.76, 0.73), CONCRETE); b.box((0, 0.44, 0), (0.86, 0.68, 0.40), (0.86, 0.86, 0.83), METAL); b.lathe((0.14, 0.44, 0.20), (0, 0, 1), [(0, 0.25), (0.012, 0.25)], (0.16, 0.17, 0.18), METAL, 22); [b.lathe((0.14, 0.44, 0.216), (0, 0, 1), [(0, q), (0.006, q + 0.006), (0.0, q + 0.012)], (0.78, 0.78, 0.76), METAL, 22, caps=False) for q in (0.05, 0.10, 0.15, 0.20, 0.24)]; b.tube([(-0.36, 0.3, -0.2), (-0.36, 0.3, -0.36), (-0.36, 1.5, -0.38)], 0.02, (0.86, 0.86, 0.83), CLOTH, 7, 0.06)
    for i in range(3): b.box((r.uniform(-3, 3), 3.0 + r.uniform(0.1, 0.5), (D + 0.004) * (1 if i % 2 else -1)), (0.001, 0.001, 0.001), PINK, PLAIN) if False else None


def room(b, seed=0):
    """What you can make out through the windows of the ones that are shut."""
    b.quad((-3.38, 0.165, 2.58), (3.38, 0.165, 2.58), (3.38, 0.165, -2.58), (-3.38, 0.165, -2.58), (0.66, 0.50, 0.36), BOARD); b.quad((-3.38, 2.9, -2.58), (3.38, 2.9, -2.58), (3.38, 2.9, 2.58), (-3.38, 2.9, 2.58), (0.97, 0.96, 0.94), PLAIN)
    b.box((0, 1.5, 0), (0.10, 2.7, 5.1), PAPER, PLAIN, faces="xX"); b.box((-1.9, 0.20, 0.2), (2.2, 0.02, 1.7), (0.62, 0.36, 0.34), CLOTH, faces="xXYzZ")
    b.box((-2.2, 0.45, -1.0), (1.3, 0.36, 0.72), (0.44, 0.56, 0.60), CLOTH, r=0.05); b.box((-2.2, 0.80, -1.30), (1.3, 0.56, 0.18), (0.44, 0.56, 0.60), CLOTH, r=0.05); [b.box((-2.2 + s * 0.62, 0.62, -1.0), (0.18, 0.44, 0.74), (0.44, 0.56, 0.60), CLOTH, r=0.05) for s in (-1, 1)]
    b.post((-0.6, 0.17, 1.6), (-0.6, 1.35, 1.6), 0.014, (0.66, 0.54, 0.34), METAL); b.lathe((-0.6, 1.30, 1.6), (0, 1, 0), [(0, 0.20), (0.26, 0.12)], (0.95, 0.88, 0.74), CLOTH, 16, caps=False); b.box((-1.5, 1.8, -2.55), (0.7, 0.5, 0.03), (0.60, 0.46, 0.34), BOARD); b.box((-1.5, 1.8, -2.532), (0.6, 0.4, 0.003), (0.70, 0.80, 0.84), PLAIN, faces="Z")
    b.box((2.0, 0.92, -0.5), (1.2, 0.05, 0.8), (0.74, 0.58, 0.40), BOARD); [b.box((2.0 + x, 0.54, -0.5 + z), (0.06, 0.74, 0.06), (0.74, 0.58, 0.40), BOARD) for x in (-0.5, 0.5) for z in (-0.32, 0.32)]; b.lathe((2.0, 0.945, -0.5), (0, 1, 0), [(0, 0.05), (0.10, 0.08), (0.20, 0.05), (0.24, 0.06)], (0.86, 0.90, 0.92), PLAIN, 14); b.box((3.1, 1.05, -1.6), (0.46, 1.76, 0.9), (0.90, 0.88, 0.84), BOARD)


def lot(b, c, r, rng):
    """What's lying about on one lawn. (Not much is the same twice.)"""
    o = np.array(home(c, r)); g = lambda x, z, y=0.0: o + [x, y, z]; pick = lambda *q: q[rng.integers(0, len(q))]
    for i in range(8):                     # stones to the front door
        if rng.random() < 0.08: continue
        b.box(g(rng.uniform(-0.06, 0.06), 3.86 + i * 0.52, 0.010 + rng.uniform(0, 0.012)), (rng.uniform(0.62, 0.80), 0.055, rng.uniform(0.36, 0.44)), tuple(np.array((0.80, 0.78, 0.74)) * rng.uniform(0.90, 1.05)), SLAB, rng.uniform(-0.12, 0.12), tilt=(rng.uniform(-0.03, 0.03), 0, rng.uniform(-0.03, 0.03)), r=0.02)
    # its letter box
    x = 1.15 if rng.random() < 0.7 else -1.15; t = rng.uniform(-0.25, 0.25); lean = rng.normal(0, 0.05); col = pick((0.42, 0.50, 0.56), (0.86, 0.86, 0.84), (0.60, 0.26, 0.22), (0.36, 0.48, 0.38)); col = (0.96, 0.76, 0.28) if (c, r) == (8, 2) else col          # (yellow, like its door)
    with at(b, g(x, 7.35), t, (rng.normal(0, 0.03), lean)):
        b.box((0, 0.52, 0), (0.085, 1.10, 0.085), (0.90, 0.88, 0.84), BOARD); b.box((0, 1.08, 0), (0.18, 0.03, 0.44), (0.90, 0.88, 0.84), BOARD); b.box((0, 1.17, 0), (0.17, 0.15, 0.46), col, METAL, faces="xXyzZ"); b.lathe((0, 1.245, -0.23), (0, 0, 1), [(0, 0.085), (0.46, 0.085)], col, METAL, 16); b.box((0.095, 1.25, 0.10), (0.012, 0.16, 0.03), (0.80, 0.24, 0.18), PLAIN, tilt=(0 if rng.random() < 0.6 else -1.4, 0, 0)); b.box((0, 1.24, 0.234), (0.03, 0.02, 0.02), STEEL, METAL)
    near = r < 4 and c < 9; k = (c * 7 + r * 5) % 9
    if k == 0:                             # washing
        for s in (-1, 1): b.post(g(-7.2 + s * 1.7, -5.2), g(-7.2 + s * 1.72, -5.2, 1.9), 0.035, (0.80, 0.80, 0.78), METAL); b.box(g(-7.2 + s * 1.72, -5.2, 1.84), (0.05, 0.05, 0.9), (0.80, 0.80, 0.78), METAL)
        for z in (-0.4, 0.0, 0.4): cable(b, [g(-8.9, -5.2 + z, 1.86), g(-5.5, -5.2 + z, 1.86)], 0.004, (0.90, 0.90, 0.88), 0.06, 4, 8)
        for i, (x, w, h, c2) in enumerate(((-8.3, 0.9, 1.05, (0.97, 0.97, 0.96)), (-7.1, 0.55, 0.62, (0.70, 0.82, 0.88)), (-6.4, 0.5, 0.7, (0.96, 0.84, 0.72)))):
            with at(b, g(x - w / 2, -5.2 + (0.4 if i == 1 else 0), 1.835)): curtain(b, w, h, c2, 2, 0.05, i + c)
    elif k == 2:                           # two chairs and a table
        for s, t in ((-1, 0.5), (1, -0.35)):
            with at(b, g(-6.2 + s * 0.75, 3.2 + 0.2 * s), t): [b.box((0, 0.36 + 0.02 * i, 0.2 - i * 0.085), (0.52, 0.018, 0.07), (0.92, 0.90, 0.86), BOARD) for i in range(-1, 5)]; [b.box((0, 0.50 + i * 0.09, -0.24 - i * 0.035), (0.52, 0.075, 0.018), (0.92, 0.90, 0.86), BOARD, tilt=(-0.35, 0, 0)) for i in range(5)]; [b.box((e * 0.28, 0.28, z), (0.04, 0.56, 0.05), (0.92, 0.90, 0.86), BOARD) for e in (-1, 1) for z in (0.22, -0.26)]; [b.box((e * 0.28, 0.56, -0.02), (0.08, 0.025, 0.62), (0.92, 0.90, 0.86), BOARD) for e in (-1, 1)]
        b.lathe(g(-6.2, 3.3), (0, 1, 0), [(0, 0.20), (0.02, 0.20), (0.03, 0.03), (0.46, 0.03), (0.46, 0.26), (0.49, 0.26)], (0.92, 0.90, 0.86), METAL, 18); cup(b) if False else None
    elif k == 4:                           # a bath for the birds
        b.lathe(g(5.6, 3.0), (0, 1, 0), [(0, 0.20), (0.06, 0.18), (0.10, 0.09), (0.40, 0.07), (0.62, 0.10), (0.68, 0.30), (0.78, 0.38), (0.80, 0.36), (0.71, 0.20), (0.70, 0.0)], (0.82, 0.80, 0.76), CONCRETE, 24); b.post(g(5.6, 3.0, 0.745), g(5.6, 3.0, 0.750), 0.31, (0.46, 0.62, 0.68), METAL)
    elif k == 5:                           # a small one's things
        b.lump(g(5.0, 4.6, 0.13), (0.13, 0.13, 0.13), (0.90, 0.36, 0.28), PLAIN, 0, 1, (10, 14)); p = g(6.3, 2.6)
        with at(b, p, 0.8): b.lathe((-0.03, 0.18, 0.36), (1, 0, 0), [(0, 0.18), (0.06, 0.18)], (0.18, 0.18, 0.20), CLOTH, 18); [b.lathe((s * 0.24 - 0.025, 0.11, -0.28), (1, 0, 0), [(0, 0.11), (0.05, 0.11)], (0.18, 0.18, 0.20), CLOTH, 14) for s in (-1, 1)]; b.tube([(0, 0.18, 0.36), (0, 0.52, 0.27), (0, 0.24, 0.05), (0, 0.16, -0.28)], 0.02, (0.84, 0.28, 0.24), METAL, 8, 0.08); b.tube([(-0.24, 0.11, -0.28), (0.24, 0.11, -0.28)], 0.012, STEEL, METAL, 6); b.tube([(0, 0.50, 0.27), (0, 0.60, 0.24)], 0.014, STEEL, METAL, 6); b.tube([(-0.17, 0.62, 0.16), (-0.14, 0.62, 0.24), (0.14, 0.62, 0.24), (0.17, 0.62, 0.16)], 0.012, STEEL, METAL, 6, 0.04); b.box((0, 0.36, -0.10), (0.16, 0.04, 0.20), (0.20, 0.20, 0.22), CLOTH, r=0.02)
    elif k == 7:                           # the sprinkler's been left out, and its hose
        p = g(-5.8, 4.4); b.box(p + [0, 0.03, 0], (0.34, 0.03, 0.12), (0.30, 0.42, 0.40), METAL, 0.4); b.tube([p + [math.cos(-0.4) * q, 0.09 + 0.03 * math.cos(q * 6), math.sin(-0.4) * q] for q in np.linspace(-0.17, 0.17, 7)], 0.014, (0.80, 0.66, 0.30), METAL, 7); b.tube([p + [0.18, 0.02, 0.0], p + [0.9, 0.015, 0.7], p + [1.8, 0.015, 0.1], p + [2.2, 0.015, -1.0], p + [2.32, 0.10, -1.7]], 0.011, (0.30, 0.52, 0.36), CLOTH, 6, 0.5)
    elif k == 8: [bin_at(b, g(4.1 + i * 0.62, -1.6 + rng.uniform(-0.1, 0.1)), [(0.34, 0.46, 0.40), (0.40, 0.42, 0.46)][i], rng.uniform(-0.3, 0.3)) for i in range(2)]
    if k in (1, 3, 6):                     # a bed of flowers along the front
        for i in range(5):
            x = 1.35 + i * 0.42
            if rng.random() < 0.85: bush(b, g((1 if k != 3 else -1) * x, 3.05 + rng.uniform(-0.05, 0.08)), c * 40 + r * 9 + i, (0.24, rng.uniform(0.34, 0.52), 0.22), "slim" if i % 2 else "broad", 0.24, 22, 0.5, 0.65)


def bin_at(b, p, col, t):
    with at(b, p, t): b.box((0, 0.52, 0), (0.50, 0.88, 0.52), col, PLAIN, r=0.03); b.box((0, 0.985, 0.0), (0.56, 0.055, 0.60), tuple(q * 0.92 for q in col), PLAIN, tilt=(0.03, 0, 0), r=0.02); b.box((0, 0.90, 0.29), (0.40, 0.04, 0.05), tuple(q * 0.9 for q in col), PLAIN); [b.lathe((s * 0.21, 0.10, -0.24), (s, 0, 0), [(0, 0.10), (0.05, 0.10)], (0.16, 0.16, 0.17), CLOTH, 12) for s in (-1, 1)]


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


def dresser(b, p, col=(0.58, 0.70, 0.70)):
    with at(b, p):
        b.box((0, 0.42, 0), (1.16, 0.74, 0.64), col, PLAIN); b.box((0, 0.805, 0.01), (1.26, 0.035, 0.72), (0.72, 0.55, 0.38), BOARD); b.box((0, 0.045, 0), (1.10, 0.03, 0.58), mix(col, 0.8), PLAIN); [b.box((x, 0.02, z), (0.05, 0.10, 0.05), (0.66, 0.50, 0.35), BOARD) for x in (-0.52, 0.52) for z in (-0.26, 0.26)]
        for y, h in ((0.68, 0.17), (0.45, 0.23), (0.19, 0.23)):
            for x in (-0.28, 0.28): b.box((x, y, 0.326), (0.53, h, 0.018), mix(col, 1.05), PLAIN, r=0.005); [b.lathe((x + e * 0.13, y, 0.335), (0, 0, 1), [(0, 0.007), (0.014, 0.007), (0.018, 0.015), (0.028, 0.012), (0.030, 0.0)], (0.86, 0.74, 0.48), METAL, 12) for e in (-1, 1)]


def windows(L, h):
    for s in (-1, 1): pane_of_sky(L, h + np.array((s * 2.05, 1.55, 2.40)), (0, -0.15, -1), 0.80, 1.05, 1.7); pane_of_sky(L, h + np.array((s * 1.6, 1.55, -2.40)), (0, -0.15, 1), 0.80, 1.05, 1.5); pane_of_sky(L, h + np.array((s * 3.20, 1.6, 0.9 * s)), (-s, -0.15, 0), 0.80, 1.0, 1.5)


def tablecloth(b, p, w, d, drop, col=(0.95, 0.93, 0.89)):
    """Over the edges and hanging in folds, a bit lower at the corners. p: the middle of the top; w, d: half the table."""
    p = np.array(p); r = np.random.default_rng(3); side = [(-drop, 0.034, 1.0), (-drop * 0.5, 0.024, 0.6), (-0.03, 0.010, 0.15), (-0.006, 0.003, 0.0)]
    n = 45; u = np.linspace(-1, 1, n); fold = 0.013 * np.sin(u * 19 + 1.0) + 0.008 * np.sin(u * 31 + 2.0); low = 0.035 * np.abs(u) ** 6
    for along, half, other, s in (("x", w, d, 1), ("x", w, d, -1), ("z", d, w, 1), ("z", d, w, -1)):
        P = np.zeros((5, n, 3))
        for k, (y, out, f) in enumerate(side + [(0.0, -0.012, 0.0)]): q = np.stack([u * (half + 0.02 * f + max(out, 0) * 0.9), np.full(n, y) - low * f, s * (other + out + fold * f)], -1); P[k] = q if along == "x" else q[:, [2, 1, 0]]
        S = np.stack(np.meshgrid(np.linspace(0, 2 * half, n), np.linspace(0, drop, 5)), -1)
        for flip in (False, True):
            g = grid(P + p + (0.0 if flip is False else 0.0), None, S, 2 * half, drop + 0.05, col, CLOTH, flip=flip); b.add(g)
    b.quad(p + [-w + 0.004, 0.0, d - 0.004], p + [w - 0.004, 0.0, d - 0.004], p + [w - 0.004, 0.0, -d + 0.004], p + [-w + 0.004, 0.0, -d + 0.004], col, CLOTH)


def frame(b, p, w, h, ground_, thing):
    """A picture on the back wall: a frame with a real edge to it, a mount, and something simple in it."""
    x, y, z = p; wood = (0.62, 0.46, 0.32)
    for q, s in (((0, h / 2 - 0.02), (w, 0.04)), ((0, -h / 2 + 0.02), (w, 0.04)), ((-w / 2 + 0.02, 0), (0.04, h - 0.08)), ((w / 2 - 0.02, 0), (0.04, h - 0.08))): b.box((x + q[0], y + q[1], z + 0.012), (s[0], s[1], 0.035), wood, BOARD, r=0.004)
    b.box((x, y, z - 0.004), (w - 0.06, h - 0.06, 0.012), (0.95, 0.94, 0.90), PLAIN, faces="Z", r=0.0); b.box((x, y, z + 0.0035), (w - 0.18, h - 0.18, 0.003), ground_, PLAIN, faces="Z", r=0.0); b.box((x, y - (h - 0.18) * 0.32, z + 0.0055), (w - 0.18, (h - 0.18) * 0.36, 0.002), thing, PLAIN, faces="Z", r=0.0); b.lathe((x + w * 0.10, y + h * 0.10, z + 0.0055), (0, 0, 1), [(0, min(w, h) * 0.10), (0.001, min(w, h) * 0.099)], (0.98, 0.90, 0.70), PLAIN, 20)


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
            if kind == BOARD and same(z, (1.2, 0.92, 0.7)): return True             # (the chest of drawers)
            if kind == PLANK and same(col, PINK) and min(z[0], z[2]) < 0.13 and z[1] < 2.9: return True
            if same(z, (0.62, 1.04, 5.0)): return True                              # (hedges)
            if kind == LIT and same(col, (0.86, 0.94, 1.0)): return True            # (windows, from inside)
            if same(z, (0.05, 1.15, 0.03)) or same(z, (0.92, 0.05, 0.03)): return True
            if kind == PLAIN and z[2] < 0.06 and abs(q[2][2]) < 0.001 and abs(q[2][0]) < 0.001 and min(z[0], z[1]) < 0.06: return True          # (the bars in the windows: they're sashes now)
        if q[0] == "quad":
            if q[7] == TOWN: return False
            if same(q[6], PAPER): return True
        return q[0] in ("lump", "post") and name in soft
    import json; t0 = json.load(open(tape)); own = [t for t in t0 if t["own"] and t["name"][0] == "m"]; one[0] = next(t["name"] for t in own if len(t["ops"]) > 60); far[0] = next(t["name"] for t in own if t["ops"][0][0] == "box" and same(t["ops"][0][3], (7.0, 2.95, 5.4))); sort = {}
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
        b.now = main; b.here = move(h); walls(b, True, 2 + i); outside(b, 2 + i, i == 1); b.here = np.eye(4)
    for i, n in enumerate(sort["bush"]): b.now = thing[n]; bush(b, (0, -0.02, 0), 11 + i, [(0.64, 0.98, 0.60), (0.56, 0.84, 0.62), (0.70, 0.78, 0.56)][i], "broad", 0.175, 270, [0.32, 0.0, 0.14][i], [0.5, 0.3, 0.7][i])
    for i, n in enumerate(sort["tree"]): b.now = thing[n]; tree(b, (0, 0, 0), [1, 5, 9][i], [5.6, 6.3, 5.0][i], [2.4, 2.1, 2.6][i], [0.15, 0.14, 0.16][i], ["broad", "slim", "broad"][i], 0.41, hue=[0.5, 0.35, 0.65][i], many=2.7)
    b.now = thing[sort["hedge"][0]]; hedge(b, (0.62, 1.04, 5.0), 3)
    b.now = main
    for r in range(4):
        for c in range(9): lot(b, c, r, rng)
    for r in range(5):                     # the road: its drains, its lids, its patches; and a hydrant here and there
        for c in range(9):
            x, z = 20.0 * c, -26.0 * r
            if (c + r) % 3 == 1: b.box((x + 6.0, 0.004, z + 3.18), (0.62, 0.012, 0.40), (0.34, 0.34, 0.36), METAL, faces="xXYzZ", r=0.0); [b.box((x + 5.76 + i * 0.08, 0.011, z + 3.18), (0.035, 0.002, 0.30), (0.05, 0.05, 0.05), PLAIN, faces="Y", r=0.0) for i in range(7)]
            if (c * 3 + r) % 5 == 2: b.post((x + 13.0, 0.0, z - 1.6), (x + 13.0, 0.010, z - 1.6), 0.33, (0.40, 0.40, 0.42), METAL); [b.lathe((x + 13.0, 0.010, z - 1.6), (0, 1, 0), [(0, q), (0.004, q + 0.012), (0, q + 0.024)], (0.44, 0.44, 0.46), METAL, 26, caps=False) for q in (0.08, 0.16, 0.24)]
            if (c * 5 + r * 2) % 7 == 3:
                with at(b, (x + 3.4, 0.0, z + (4.2 if r % 2 else -4.2)), 0.3 * c): b.lathe((0, 0, 0), (0, 1, 0), [(0, 0.15), (0.04, 0.15), (0.04, 0.10), (0.42, 0.10), (0.42, 0.13), (0.46, 0.13), (0.56, 0.10), (0.63, 0.04), (0.63, 0.03), (0.68, 0.03)], (0.80, 0.28, 0.22), METAL, 16); [b.lathe((0, 0.34, 0), (s, 0, 0), [(0.08, 0.05), (0.15, 0.05), (0.15, 0.065), (0.18, 0.065)], (0.80, 0.28, 0.22), METAL, 10) for s in (-1, 1)]; b.lathe((0, 0.32, 0), (0, 0, 1), [(0.08, 0.065), (0.16, 0.065), (0.16, 0.08), (0.20, 0.08)], (0.86, 0.84, 0.80), METAL, 12)
    halt(b, HALT, 1)
    for i, h in enumerate(homes):
        with at(b, h): boards(b, [(-3.38, 3.38, -2.58, 2.58)] if i else [(-3.38, -1.0, -2.58, 2.58), (1.0, 3.38, -2.58, 2.58), (-1.0, 1.0, 1.41, 2.58)], 60 + i)
    for t in b.things:                     # the front doors, from inside
        f = next((q for q in t0 if q["own"] and q["name"] == t.name), None)
        if f is None or f["ops"][0][0] != "box" or not same(f["ops"][0][3], (1.04, 2.08, 0.06)): continue
        c = tuple(f["ops"][0][4]); b.now = t
        for x in (0.27, 0.77):
            for y, hh in ((0.68, 0.62), (1.62, 0.78)): b.box((x, y, -0.034), (0.36, hh, 0.010), mix(c, 0.90), PLAIN, faces="zxXyY", r=0.003); b.box((x, y, -0.039), (0.28, hh - 0.08, 0.012), c, PLAIN, faces="zxXyY", r=0.004)
        b.lathe((0.92, 1.12, -0.030), (0, 0, -1), [(0, 0.030), (0.006, 0.030), (0.008, 0.012), (0.035, 0.012), (0.045, 0.028), (0.062, 0.026), (0.068, 0.0)], (0.86, 0.78, 0.52), METAL, 16); b.box((0.92, 0.98, -0.033), (0.05, 0.16, 0.006), (0.86, 0.78, 0.52), METAL)
    b.now = main
    for h in homes:                        # skirting, and a rail along the top
        with at(b, h):
            for y, t in ((0.215, 0.11), (2.62, 0.045)):
                for s in (-1, 1): b.box((s * 3.355, y, 0), (0.025, t, 5.1), TRIM, PLAIN, faces="xXYy")
                b.box((0, y, -2.555), (6.7, t, 0.025), TRIM, PLAIN, faces="ZYy"); [b.box((s * 1.995, y, 2.555), (2.75, t, 0.025), TRIM, PLAIN, faces="zYyxX") for s in (-1, 1)] if y < 1 else b.box((0, y, 2.555), (6.7, t, 0.025), TRIM, PLAIN, faces="zYy")
            for s in (-1, 1): b.box((s * 0.575, 1.24, 2.553), (0.10, 2.16, 0.036), TRIM, PLAIN, faces="zxXY", r=0.004)
            b.box((0, 2.335, 2.553), (1.30, 0.11, 0.040), TRIM, PLAIN, faces="zxXYy", r=0.004)
    for h in homes:                        # what you step over at the front door
        with at(b, h): b.box((0, 0.084, 2.668), (1.04, 0.168, 0.196), (0.62, 0.47, 0.34), BOARD, faces="YZz", r=0.012)
        with at(b, h):                       # and what closes the frame, and the foot of the walls
            for q in (-1, 1): b.box((q * 0.545, 1.20, 2.632), (0.052, 2.10, 0.176), TRIM, PLAIN, faces="x" if q > 0 else "X", r=0.0); b.box((0, 0.150, q * 2.66), (7.10, 0.02, 0.18), (0.72, 0.70, 0.68), BRICK, faces="Y", r=0.0); b.box((q * 3.46, 0.150, 0), (0.18, 0.02, 5.14), (0.72, 0.70, 0.68), BRICK, faces="Y", r=0.0)
            b.box((0, 2.265, 2.632), (1.04, 0.052, 0.176), TRIM, PLAIN, faces="y", r=0.0)
    # indoors, at the one with the way down: the edge of the floor round the stairs, a lamp, a picture, a coat, a plant
    with at(b, OUT_):
        for s in (-1, 1): b.box((s * 0.995, 0.074, -0.6), (0.014, 0.20, 4.02), TRIM, PLAIN, faces="x" if s > 0 else "X", r=0.0)
        b.box((0, 0.0, 1.396), (2.0, 0.34, 0.012), TRIM, PLAIN, faces="z", r=0.0); b.box((0, 0.171, 1.42), (2.0, 0.012, 0.09), (0.66, 0.50, 0.35), BOARD, faces="YzZ")
        b.tube([(0, 2.9, 0.2), (0, 2.30, 0.2)], 0.006, DARK, CLOTH, 5); b.lathe((0, 2.10, 0.2), (0, 1, 0), [(0, 0.24), (0.10, 0.16), (0.20, 0.03)], (0.95, 0.90, 0.80), CLOTH, 22, caps=False); b.lathe((0, 2.095, 0.2), (0, 1, 0), [(0.0, 0.235), (0.10, 0.155), (0.19, 0.03)][::-1], (0.95, 0.90, 0.80), CLOTH, 22, caps=False); b.lump((0, 2.11, 0.2), (0.045, 0.055, 0.045), (1.0, 0.86, 0.62), LIT, 0, 1, (8, 12))
        frame(b, (0.0, 1.85, -2.55), 0.72, 0.52, (0.86, 0.88, 0.84), (0.42, 0.56, 0.66)); b.box((-3.35, 1.72, 0.55), (0.03, 0.10, 0.9), (0.74, 0.58, 0.40), BOARD); [b.tube([(-3.335, 1.71, 0.22 + i * 0.22), (-3.27, 1.70, 0.22 + i * 0.22), (-3.255, 1.75, 0.22 + i * 0.22)], 0.009, STEEL, METAL, 6, 0.02) for i in range(4)]
        b.lathe((2.9, 0.16, -2.1), (0, 1, 0), [(0, 0.13), (0.30, 0.18), (0.32, 0.20), (0.35, 0.20), (0.35, 0.17), (0.28, 0.16), (0.28, 0.0)], (0.88, 0.86, 0.80), CONCRETE, 18, caps=False); bush(b, (2.9, 0.42, -2.1), 77, (0.34, 0.95, 0.34), "slim", 0.26, 60, 0.0, 0.4)
    # indoors, at the one with its table set
    with at(b, TEA):
        dresser(b, (-2.7, 0.26, -2.1)); b.box((0.0, 0.172, -0.5), (2.9, 0.012, 1.9), (0.70, 0.50, 0.46), CLOTH, faces="xXYzZ"); tablecloth(b, (0, 0.907, -0.6), 0.80, 0.515, 0.20)
        frame(b, (0.42, 1.78, -2.55), 0.62, 0.80, (0.80, 0.86, 0.88), (0.46, 0.60, 0.42)); frame(b, (-0.38, 1.92, -2.55), 0.40, 0.40, (0.94, 0.80, 0.70), (0.80, 0.52, 0.46))
        b.tube([(0, 2.9, -0.6), (0, 2.12, -0.6)], 0.006, DARK, CLOTH, 5); b.lathe((0, 1.92, -0.6), (0, 1, 0), [(0, 0.24), (0.10, 0.16), (0.20, 0.03)], (0.95, 0.90, 0.80), CLOTH, 22, caps=False); b.lathe((0, 1.915, -0.6), (0, 1, 0), [(0.0, 0.235), (0.10, 0.155), (0.19, 0.03)][::-1], (0.95, 0.90, 0.80), CLOTH, 22, caps=False)
        b.lump((0, 1.93, -0.6), (0.045, 0.055, 0.045), (1.0, 0.86, 0.62), LIT, 0, 1, (8, 12))
        for s, y in () and ((-1, 0.10), (1, 0.10)): b.box((s * 3.355, 0.21, 0), (0.025, 0.11, 5.1), TRIM, PLAIN, faces="xXY")
        [b.box((3.05, 0.45 + i * 0.42, 1.0), (0.32, 0.03, 1.0), (0.74, 0.58, 0.40), BOARD) for i in range(4)]; [b.box((3.05, 0.80, 1.0 + s * 0.5), (0.34, 1.32, 0.03), (0.74, 0.58, 0.40), BOARD) for s in (-1, 1)]
        for i in range(34): y = 0.465 + (i % 3) * 0.42; h = 0.20 + 0.10 * hash3((i, 1, 2)); b.box((3.04 + 0.02 * hash3((i, 3, 1)), y + h / 2, 0.56 + (i // 3) * 0.078 + 0.01 * hash3((i, 2, 5))), (0.16, h, 0.030 + 0.025 * hash3((i, 4, 4))), [(0.60, 0.30, 0.26), (0.36, 0.46, 0.54), (0.86, 0.78, 0.60), (0.44, 0.52, 0.38), (0.90, 0.86, 0.80)][i % 5], CLOTH, tilt=(0.10 if i % 7 == 3 else 0, 0, 0))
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
