"""What the goods train brings back to the last station: three wagons, each with a piece of an earlier stop on it, and where two of the things go.
(Shapes: scripts/places/last.gd, _garden_, _tub, _shop. They're made by themselves: they move.)"""
from how import *
from suburb import window, PINK, ROOF, TRIM

def ours(t): return any(q[0] == "model" and q[3] in ("flatcar", "post_box") for q in t["ops"])
SUN = (0.35, 0.86, 0.36)


def garden(b, r):
    for k in range(150):
        x, z = r.uniform(-3.9, 3.9), r.uniform(-0.70, 1.02)
        if abs(x) > 0.66 and not (abs(x - 1.05) < 0.1 and abs(z + 0.17) < 0.1): blades(b, (x, 0.09, z), 7000 + k, r.uniform(0.22, 0.42), 4, r.uniform(0.35, 0.6))
    for k, (x, z, h) in enumerate(((-3.3, -0.42, 0.62), (-2.75, -0.48, 0.42), (2.9, -0.46, 0.50), (3.5, -0.38, 0.72))): bush(b, (x, 0.08, z), 320 + k, (0.34, h, 0.30), ["broad", "slim"][k % 2], 0.17, 46, 0.5 if k % 2 else 0.0)
    tree(b, (-3.35, 0.08, 0.35), 8, 3.0, 1.0, 0.055, "broad", 0.26, hue=0.5, many=0.8, tidy=0.3, clear=0.42)
    for s in (-1, 1):
        for x in (1.90,):
            with at(b, (s * x, 1.53, -0.74)):
                for y, z in ((0.2815, -0.030), (-0.2795, -0.068)): b.box((0, y, z), (0.83, 0.525, 0.004), (0.86, 0.93, 0.96), GLASS, faces="Z")
                b.put("curtain_rail", (0, 0.675, -0.10)); [b.put("curtain_l", (e * 0.50, 0.675, -0.10), big=(1.02, 1.0, 0.5), flip="x" if e > 0 else "") for e in (-1, 1)]
    # the back of it: nothing but what holds it up
    w = (0.66, 0.52, 0.38)
    for x in (-3.2, -2.55, -1.25, -0.66, 0.66, 1.25, 2.55, 3.2): b.box((x, 1.38, -0.925), (0.07, 2.70, 0.10), w, BOARD, r=0.004)
    for y in (0.12, 0.84, 2.24, 2.66): b.box((0, y, -0.92), (6.5, 0.07, 0.09), w, BOARD, r=0.004)
    for x, e in ((-2.9, 1), (2.9, -1)): b.tube([(x, 1.9, -0.95), (x + e * 0.02, 0.05, -1.12)], 0.030, w, BOARD, 4, caps=True)
    for k in range(9): hang(b, (r.uniform(-3.9, 3.9), 0.05, 1.12), r.uniform(0.25, 0.5), 900 + k, 0.35, 3) if k not in (4,) else None
    for x in (-3.56, 3.56): b.box((x, 2.70, -0.66), (0.05, 0.60, 0.50), TRIM, PLAIN, tilt=(0, 0, 0), r=0.004) if False else None


def tub(b, r):
    white, teal = (0.94, 0.96, 0.95), (0.36, 0.66, 0.66); round_top(b, -1.6, 1.5, 0.70, -1.22, -1.10, white, TILE, 18); hoop(b, -1.6, 1.5, 0.70, 0.09, -1.10, -1.078, teal, TILE, 0.0, math.pi, 20)
    for s in (-1, 1): b.box((-1.6 + s * 0.745, 1.225, -1.089), (0.09, 0.55, 0.022), teal, TILE, r=0.003)
    b.box((-1.6, 0.935, -1.085), (1.62, 0.05, 0.10), teal, TILE, r=0.004)
    for k in range(8): hang(b, (r.uniform(-3.9, 3.9), -0.02, 1.16), r.uniform(0.2, 0.55), 940 + k, 0.3, 3)
    for k, (x, z) in enumerate(((-3.55, 0.75), (-3.2, 0.86), (3.6, 0.82))): fern(b, (x, 0.02, z), 60 + k, 0.34, 8)
    b.tube([(3.45, 2.3, -1.06), (3.45, 1.05, -1.06), (3.45, 0.80, -0.98), (3.45, 0.72, -0.82)], 0.022, STEEL, METAL, 9, 0.10); b.lathe((3.45, 1.35, -1.06), (0, 0, 1), [(0, 0.05), (0.05, 0.05), (0.06, 0.03)], STEEL, METAL, 12)          # a tap that's still on, nearly
    for x in np.arange(-3.5, 3.6, 1.0): b.box((x, 1.24, -1.25), (0.07, 2.40, 0.07), (0.36, 0.38, 0.40), METAL, r=0.003)


def shop(b, r):
    b.put("bed", (-2.4, 0.03, -0.55), math.pi / 2, big=(0.50, 1.0, 0.49))
    bush(b, (-2.9, 0.12, -0.55), 51, (0.42, 1.0, 0.40), "slim", 0.26, 70); bush(b, (-2.0, 0.12, -0.60), 52, (0.38, 0.62, 0.36), "broad", 0.22, 60, 0.4)
    for k in range(7): fern(b, (-2.4 + r.uniform(-0.95, 0.95), 0.12, -0.55 + r.uniform(-0.35, 0.35)), 400 + k, 0.36, 8)
    for k, (n, x, t) in enumerate((("tea_tin", 2.25, 0.2), ("tea_caddy", 2.50, -0.3), ("cotton_jar", 2.78, 0.0), ("tea_tin", 2.98, 1.1))): b.put(n, (x, 1.50, -0.95), t, tint=((0.95, 0.6, 0.55), (0.6, 0.8, 0.78), (1, 1, 1), (0.95, 0.85, 0.5))[k])
    b.put("shelf_clock", (2.35, 0.94, -0.72), 0.2); b.put("paper_bag", (2.80, 0.94, -0.50), 0.5); b.put("stool", (3.45, 0.04, 0.20), 0.6); b.put("newspaper", (-2.3, 0.535, 0.55), 1.3)
    cable(b, [(0.55, 0.06, -0.56), (0.45, 0.055, -0.8), (0.1, 0.055, -1.0), (0.0, 0.3, -1.085), (0.0, 1.8, -1.085)], 0.007, (0.13, 0.12, 0.13), 0.0)
    for x in np.arange(-3.5, 3.6, 1.0): b.box((x, 1.24, -1.25), (0.07, 2.40, 0.07), (0.66, 0.52, 0.38), BOARD, r=0.004)
    with at(b, (-0.5, 1.15, -1.095)): b.put("picture1") if False else b.box((0, 0, 0), (0.9, 1.25, 0.02), (0.52, 0.72, 0.70), PLAIN, r=0.006); [b.box((0, 0.35 - k * 0.16, 0.012), (0.6 - 0.1 * (k % 3), 0.035, 0.002), (0.93, 0.88, 0.78), PLAIN, faces="Z", r=0.0) for k in range(5)]
    for k in range(6): hang(b, (r.uniform(-3.9, 3.9), 0.02, 1.13), r.uniform(0.2, 0.5), 980 + k, 0.35, 3)


@place("wagons")
def wagons(b, tape):
    b.read(tape.replace("wagons", "last4")); names = [t["name"] for t in b.tape if ours(t)]; b.things = [t for t in b.things if t.name in names]; b.boxes = [q for q in b.boxes if q[7] in b.things]; b.models = [q for q in b.models if q[3] in b.things]; r = np.random.default_rng(37); b.tiny = 0.1; b.solids = []
    for i, t in enumerate(b.things): t.name = "d%d" % i
    for t, f in zip(b.things, (garden, tub, shop)): b.now = t; f(b, r)
    b.now = b.things[0]; stand = [(x, y, z) for x in np.linspace(-21, 4, 30) for z in (-1.2, 0.8, 3.0) for y in (0.9, 1.7)] + [(x, 1.6, -6.0) for x in np.linspace(-21, 4, 12)]
    return dict(size=1024, dens=46, glow=6.0, up=0.80, stand=stand, near=2.6, samples=64, sky=lambda L: (sun(L, SUN, 3.2, (1.0, 0.94, 0.83), 0.02), sky(L, (0.84, 0.92, 1.0), 1.25, 0.25)), eyes=[], look=((-3.0, 1.9, 4.0), (-7.0, 0.9, -2.0)))
