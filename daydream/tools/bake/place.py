"""What each place in the second half of the line really looks like: its details, its sun and lamps. First `tools/out.gd` writes the shapes down.
    python tools/bake/place.py <folder with the shapes> <place> [quick] [look]      quick: a small picture, few samples; look: only a photograph
Writes places/<place>.real, _light.png, _lean.png, _pano*.png (see tools/bake/real.py)."""
import math, os, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from real import *
from bits import *
from grow import *
import real

from how import *


# ---------------------------------------------------------------- the station

DOORS = [-21.4, -16.0, -10.6, -5.4, 0.0, 5.4, 10.6, 16.0, 21.4]; PILLARS = [-24.2, -13.3, -2.7, 8.0, 18.7]
STATION_SUN = (-0.10, 0.454, 0.885)
def hash2(x, y): v = math.sin(x * 127.1 + y * 311.7) * 43758.5453; return v - math.floor(v)
def gone(i, j, s, worn, half):              # (as in scripts/places/metro.gd)
    if worn == 0: return False
    x = -half + (i + 0.5) * 1.2; many = [0.0, 0.17, 0.22, 0.27, 0.34, 0.93][worn]
    if worn == 4 and s == 0 and x < -1.0 + 2.0 * math.sin(j * 1.3): many = 0.90
    return hash2(i * 1.0 + s * 50, j * 3.0) * 0.55 + (0.5 + 0.5 * math.sin(i * 0.83 + j * 1.9 + s * 2.0) * math.cos(i * 0.31 - j * 0.7)) * 0.45 < many


def way_out(b, x, z, d):
    """The top of the stairs: glass doors, and outside."""
    with at(b, (x, 0, z), 0.0 if d > 0 else math.pi):
        b.quad((2.3, 4.0, 9.62), (-2.3, 4.0, 9.62), (-2.3, 7.45, 9.62), (2.3, 7.45, 9.62), [(1.0, 0.97, 0.90)] * 2 + [(0.80, 0.90, 1.0)] * 2, LIT); b.quad((-2.0, 7.4, 7.2), (2.0, 7.4, 7.2), (2.0, 7.4, 9.6), (-2.0, 7.4, 9.6), (0.89, 0.88, 0.85), PLAIN)
        for i in range(5): b.box((-2.0 + i, 5.75, 9.3), (0.07 if i % 4 else 0.10, 3.3, 0.09), DARK, METAL)
        for y, h in ((4.14, 0.08), (6.30, 0.08), (7.36, 0.08)): b.box((0, y, 9.3), (4.0, h, 0.085), DARK, METAL)
        for i in range(4): b.box((-1.5 + i, 5.75, 9.3), (0.95, 3.2, 0.012), (0.86, 0.93, 0.94), GLASS, faces="z"); b.tube([(-1.5 + i + (0.36 if i % 2 == 0 else -0.36), 5.0, 9.25), (-1.5 + i + (0.36 if i % 2 == 0 else -0.36), 5.0, 9.19), (-1.5 + i + (0.36 if i % 2 == 0 else -0.36), 5.5, 9.19), (-1.5 + i + (0.36 if i % 2 == 0 else -0.36), 5.5, 9.25)], 0.014, STEEL, METAL, 7, 0.03)
        b.box((0, -0.02, 0.11), (4.0, 0.04, 0.34), (0.72, 0.69, 0.65), SLAB, faces="Y"); b.box((0, 4.105, 8.75), (3.4, 0.012, 0.8), (0.24, 0.23, 0.24), CLOTH, faces="xXYzZ")
        n = 24; h = 4.1 / n; t = 6.75 / n              # a strip on every step, and rails held off the wall
        for i in range(n): b.box((0, (i + 1) * h + 0.002, 0.25 + i * t + 0.03), (3.96, 0.008, 0.045), (0.30, 0.29, 0.29), METAL, faces="YzZ", r=0.0)
        for e in (-1, 1):
            for i in range(6): q = i / 5; y = 0.95 + 4.1 * (0.04 + q * 0.92); zz = 0.3 + 6.7 * (0.04 + q * 0.92); b.tube([(e * 1.92, y, zz), (e * 1.94, y - 0.07, zz), (e * 2.0, y - 0.08, zz)], 0.011, STEEL, METAL, 6, 0.02); b.post((e * 1.985, y - 0.08, zz), (e * 2.0, y - 0.08, zz), 0.034, STEEL, METAL, n=10)
        for e in (-1, 1): b.box((e * 1.96, 1.75, 0.31), (0.05, 3.5, 0.03), STEEL, METAL, faces="xXzZ"); b.box((0, 3.47, 0.31), (3.9, 0.05, 0.03), STEEL, METAL, faces="yYzZ")


@place("station0", "station1", "station2", "station3", "station4")
def station(b, tape):
    w = 5 if b.name == "last" else int(b.name[-1]); T = 4.5; H = 33.0 if w == 5 else 27.0; also = getattr(b, "also", None); over = last.over if w == 5 else lambda x, z: True; hung = {(4, 1.7), (9, 5.7), (7, -9.7), (2, -13.7)} if w in (3, 4) else set()
    def skip(name, q):
        if also and also(name, q): return True
        if q[0] == "box":
            c, z, col, kind = q[2], q[3], q[4], q[5]
            if z[0] > 90 and kind in (ROAD, METAL): return True          # the lines, and what they lie on
            if kind == LIT and abs(z[1] - 3.35) < 0.02: return True
            if abs(c[1] - (T - 0.13)) < 0.002 or abs(c[1] - (T - 0.19)) < 0.002:          # lamps that have come down at one end
                if any(abs(c[0] - (-H + 2.25 + i * 4.5)) < 0.1 and abs(c[2] - z_) < 0.1 for i, z_ in hung): return True
        return q[0] == "post" and abs(q[4] - 0.19) < 1e-3 and abs(q[3][1] - 0.72) < 1e-3
    b.read(tape, skip, lambda c, k: [0.72, 0.69, 0.65] if k == SLAB and abs(c[0] - 0.82) < 0.011 and abs(c[2] - 0.77) < 0.011 else c); r = np.random.default_rng(11); rail_c = (0.62, 0.64, 0.64)
    way_out(b, -10.6, 7.6, 1); way_out(b, 10.6, -15.6, -1)
    # the lines
    for t in (-1.55, -6.45):
        for s in (-0.72, 0.72): rail(b, -77, 77, t + s)
        for i in range(37):
            for e in (-1, 1):
                for s in (-0.72, 0.72):
                    for q in (-0.095, 0.095): b.box((e * (i + 0.5) * 0.9, -1.012, t + s + q), (0.10, 0.030, 0.06), (0.36, 0.30, 0.27), METAL, faces="xXYzZ", r=0.0)
    for a in ([(0.0, -1.12), (-0.35, -1.10), (-0.5, -1.068), (-2.6, -1.068), (-3.2, -1.14), (-3.68, -1.20)], [(-4.32, -1.20), (-4.8, -1.14), (-5.4, -1.068), (-7.5, -1.068), (-7.65, -1.10), (-8.0, -1.12)]): bed(b, -77, 77, a, seed=len(b.things))
    for z in (-3.72, -4.28): b.span((-77, -1.30, z - 0.05), (77, -1.16, z + 0.05), (0.62, 0.61, 0.58), CONCRETE, "YzZ", r=0.0)
    b.span((-77, -1.32, -4.24), (77, -1.29, -3.76), (0.30, 0.29, 0.28), CONCRETE, "Y")
    for s, z in ((1, 0.0), (-1, -8.0)):            # under the edge: a ledge of cables
        for i in range(26): b.box((-26.2 + i * 2.1, -0.52, z - s * 0.05), (0.05, 0.36, 0.10), OLD, METAL, faces="xXyYzZ")
        for k, (y, q) in enumerate(((-0.40, 0.022), (-0.50, 0.030), (-0.60, 0.018))): cable(b, [(-77, y, z - s * 0.10)] + [(-26.2 + i * 2.1, y, z - s * 0.10) for i in range(26)] + [(77, y, z - s * 0.10)], q, [(0.20, 0.20, 0.22), (0.24, 0.22, 0.20), (0.50, 0.22, 0.18)][k], 0.022 + 0.01 * k, 5, 4)
    # the tunnels
    for s in (-1, 1):
        for i in range(12):
            x = s * (H + 2.0 + i * 4.0); c = (0.36, 0.36, 0.38)
            for z in (-0.09, -7.91): b.box((x, 1.2, z), (0.34, 4.7, 0.18), c, CONCRETE, faces="xXzZ")
            b.box((x, 3.41, -4), (0.34, 0.18, 8.0), c, CONCRETE, faces="xXy")
        for z, q in ((-0.16, -1), (-7.84, 1)):
            for k, y in enumerate((0.7, 0.85, 1.0, 2.75)): b.tube([(s * H, y, z - q * 0.04), (s * (H + 50), y, z - q * 0.04)], 0.018 + 0.006 * (k % 2), (0.22, 0.22, 0.24), CLOTH, 5, caps=False)
        with at(b, (s * (H + 1.0), -1.1, -0.55 if s > 0 else -7.45), -s * math.pi / 2):          # a signal
            b.post((0, 0, 0), (0, 2.6, 0), 0.045, DARK, METAL); b.box((0, 2.3, 0.05), (0.26, 0.62, 0.16), (0.12, 0.12, 0.13), METAL)
            for k in range(2): b.post((0, 2.44 - k * 0.27, 0.12), (0, 2.44 - k * 0.27, 0.135), 0.075, [(1.0, 0.36, 0.28), (0.10, 0.16, 0.13)][k] if s > 0 else [(0.16, 0.08, 0.07), (0.45, 1.0, 0.62)][k], LIT if (k == 0) == (s > 0) else METAL, n=14); b.lathe((0, 2.44 - k * 0.27, 0.13), (0, 0, 1), [(0, 0.088), (0.10, 0.088)], (0.12, 0.12, 0.13), METAL, 14, caps=False)
    # overhead, on both sides
    for s, z0 in ((1, 0.0), (-1, -8.0)):
        Z = lambda z: z0 + s * z
        for z in (1.7, 5.7):
            for i in range(12):
                if (i, Z(z)) not in hung and w < 5:
                    with at(b, (-H + 2.25 + i * 4.5, T - 0.11, Z(z))): tubes(b)
        a, c = (-27, 0.4) if s > 0 else (2.4, 27); pipes(b, (a, T, Z(7.05)), (c, T, Z(7.05)), (0.055, 0.034, 0.024), ((0.80, 0.80, 0.77), (0.60, 0.42, 0.30), (0.72, 0.73, 0.73)), reach=0.36, every=3.0)
        for x in np.arange(a + 3, c, 6.0): joint(b, (x, T - 0.36 - 0.055, Z(7.05) - s * 0.0 + (0.034 + 0.024 + 0.03) * -1 * 0.0), (1, 0, 0), 0.055, (0.80, 0.80, 0.77)) if False else None
        a, c = (0.6, 27) if s > 0 else (-27, 2.2); duct(b, (a, T - 0.53, Z(6.95)), (c, T - 0.53, Z(6.95)), 0.55, 0.34, vents=()) ; 
        pipes(b, (-27, T, Z(3.7)), (27, T, Z(3.7)), (0.020, 0.020, 0.028, 0.016), ((0.74, 0.75, 0.75),) * 4, 0.02, 3.0, reach=0.36); pipes(b, (-27, T, Z(2.65)), (27, T, Z(2.65)), (0.030,), ((0.64, 0.20, 0.16),), 0.02, 3.4, reach=0.38)
        for i in range(17):
            if not over(-25.3 + i * 3.2, Z(2.65)): continue
            with at(b, (-25.3 + i * 3.2, T - 0.44, Z(2.65))): sprinkler(b)
        for i, x in enumerate((-20.6, -8.0, 3.2, 14.2, 25.0)):
            if not over(x, Z(4.9)): continue
            with at(b, (x, T - 0.38, Z(4.9)), 0.0 if s < 0 else math.pi, (0.35, 0)): speaker(b)
        for x in (-6.0, 11.6):
            if not over(x, Z(3.2)): continue
            with at(b, (x, T, Z(3.2))): dome(b)
        for i in range(20):                        # (hatches: not in line with anything)
            if i % 5 == 2 and w < 5: x = -25 + i * 2.7; b.box((x, T - 0.006, Z(3.35 - 0.1 * (i % 3))), (0.62, 0.012, 0.62), (0.80, 0.81, 0.82), METAL, faces="yxXzZ")
        # pillars
        for i, x in enumerate(PILLARS):
            x = x * s; z = Z(4.3)
            for u in (-1, 1):
                for v in (-1, 1): b.box((x + u * 0.272, 0.70, z + v * 0.272), (0.028, 1.06, 0.028), STEEL, METAL)
            f = -1 if i % 2 else 1; b.tube([(x + 0.10 * f, T - 0.3, z + s * 0.30), (x + 0.10 * f, 1.62, z + s * 0.30)], 0.013, (0.72, 0.73, 0.73), METAL, 7)
            with at(b, (x + 0.10 * f, 1.52, z + s * 0.28), 0.0 if s > 0 else math.pi): b.box((0, 0, 0.035), (0.13, 0.20, 0.07), (0.72, 0.73, 0.73), METAL); b.box((0, 0.02, 0.073), (0.05, 0.05, 0.01), [RED, (0.24, 0.42, 0.52)][i % 2], PLAIN)
            if i in (1, 3):
                with at(b, (x - 0.1, 3.05, z - s * 0.30), math.pi if s > 0 else 0.0, (0.0, 0)): camera_(b)
            if i in (0, 2, 4):
                with at(b, (x, 1.75, z - s * 0.282), math.pi if s > 0 else 0.0): b.box((0, 0, 0.008), (0.30, 0.42, 0.016), (0.94, 0.94, 0.92), METAL, faces="xXyYZ"); b.box((0, 0.13, 0.017), (0.26, 0.10, 0.002), YEL, PLAIN, faces="Z", r=0.0); arrow_at(b, i)
        # the wall
        W = Z(7.6); f = math.pi if s > 0 else 0.0
        for x in (-25.2, -17.4, -2.6, 4.6, 13.7, 21.6):
            with at(b, (x * s, 3.25, W), f): vent(b)
        with at(b, (-7.55 * s, 1.30, W), f): hose(b)
        with at(b, (-6.85 * s, 0.62, W), f): extinguisher(b)
        with at(b, (-1.6 * s, 1.78, W), f): line_map(b)
        with at(b, (10.3 * s, 1.35, W), f): phone(b)
        with at(b, (14.62 * s, 1.30, W), f): b.put("cabinet")
        with at(b, (15.14 * s, 1.48, W), f): cabinet(b, 0.32, 0.46, 0.14, (0.74, 0.75, 0.74), False)
        for k, x in enumerate((14.5, 14.62, 14.74, 15.14)): b.tube([(x * s, 1.7, W - s * 0.06), (x * s, T - 0.4 - 0.02 * k, W - s * 0.06)], 0.014, (0.72, 0.73, 0.73), METAL, 7); [b.box((x * s, y, W - s * 0.03), (0.06, 0.022, 0.065), OLD, METAL, r=0.0) for y in (2.3, 3.2)]
        for i, x in enumerate((-16.4, 5.2, 16.2)): b.put("bin", (x * s, 0, Z(7.15)), i * 1.3, (0, 0.012 * (i - 1)))
        for i, x in enumerate((-22.6, -14.1, 0.6, 18.0)):          # drains
            x = x * s + 0.3; z = Z(2.05 + 0.9 * (i % 2)); b.box((x, 0.002, z), (0.36, 0.008, 0.36), STEEL, METAL, faces="xXYzZ", r=0.0); [b.box((x - 0.13 + k * 0.052, 0.0075, z), (0.020, 0.002, 0.28), (0.06, 0.06, 0.06), PLAIN, faces="Y", r=0.0) for k in range(6)]
        for i, x in enumerate(DOORS):              # where to wait
            c0 = int((x + H) / 1.2); bad = [gone(c0 + q, j, 0 if s > 0 else 1, w, H) for q in (-1, 0, 1) for j in (0, 1)]
            if any(bad): continue
            for u in (-1, 1): b.box((x + u * 0.78, 0.003, Z(1.65)), (0.075, 0.005, 1.35), (0.92, 0.72, 0.28), SLAB, faces="Y", r=0.0); b.box((x + u * 0.95, 0.003, Z(2.30)), (0.34, 0.005, 0.075), (0.92, 0.72, 0.28), SLAB, faces="Y", r=0.0)
        for e in (-1, 1):
            with at(b, (e * H, 0, Z(5.4 + 0.3 * e)), -e * math.pi / 2): door(b, col=[(0.58, 0.67, 0.65), (0.80, 0.68, 0.40)][(e > 0) == (s > 0)]); b.box((0, 2.42, 0.02), (0.9, 0.22, 0.04), (0.94, 0.94, 0.92), METAL, faces="xXyYZ"); b.box((-0.3, 2.42, 0.042), (0.12, 0.12, 0.003), RED, PLAIN, faces="Z", r=0.0); [b.box((0.10, 2.455 - k * 0.055, 0.042), (0.52 - 0.14 * k, 0.026, 0.003), DARK, PLAIN, faces="Z", r=0.0) for k in range(2)]
            with at(b, (e * H, 1.5, Z(2.4)), -e * math.pi / 2): cabinet(b, 0.7, 1.0, 0.16, (0.72, 0.73, 0.72)); b.tube([(0.2, 0.5, 0.06), (0.2, T - 1.5, 0.06)], 0.018, (0.72, 0.73, 0.73), METAL, 7)
        if over(-10.6 * s, Z(6.75)):
          with at(b, (-10.6 * s, 3.05, Z(6.75)), f + math.pi): hanging_sign(b, up=T - 3.27, turns=(0.0, 0.0))
    for i, z in hung:                              # one end down
        with at(b, (-H + 2.25 + i * 4.5, T - 0.44, z), 0.10, (0.0, 0.17)): b.box((0, 0.02, 0), (3.1, 0.12, 0.42), (0.90, 0.90, 0.90), PLAIN); b.box((0, -0.045, 0), (3.0, 0.02, 0.34), (0.60, 0.61, 0.62), PLAIN, faces="yxXzZ"); tubes(b)
        x = -H + 2.25 + i * 4.5; cable(b, [(x - 1.2, T, z), (x - 1.35, T - 0.62, z + 0.05)], 0.009, DARK, 0.05); cable(b, [(x - 0.8, T, z + 0.1), (x - 1.45, T - 0.60, z - 0.05)], 0.007, RED, 0.12)
    # left behind
    b.here = move((9.25, 0, 6.95), rot(0, 0.7)); bucket(b); b.here = move((9.95, 0, 6.35), rot(0, 0.4)); wet_floor(b); b.put("suitcase", (3.35, 0, 7.05), math.pi + 0.12); b.here = move((-3.72, 0, 7.36), rot(0.16, 0.3)); umbrella(b); b.here = move((-19.45, 0.4635, 7.03), rot(0, 0.35)); paper(b); b.here = move((-18.35, 0.4635, 7.12)); cup(b); b.here = move((3.8, 0.4635, -15.0), rot(0, 2.6)); paper(b); b.here = np.eye(4)
    b.solid((9.05, 0, 6.75), (9.5, 1.0, 7.4)); b.solid((3.0, 0, 6.9), (3.7, 0.5, 7.3)); b.solid((9.75, 0, 6.2), (10.15, 0.6, 6.5))
    if w: rubble(b, w, H, r)
    if trains(b): b.things = [t for t in b.things if t.name not in trains(b)]; b.boxes = [q for q in b.boxes if q[7] in b.things]; b.models = [q for q in b.models if q[3] in b.things]
    stand = [(x, y, z) for x in np.linspace(-26, 26, 27) for z in (0.7, 2.6, 4.6, 6.8) for y in (0.9, 1.75)] + [(-10.6 + x, 1.6 + k * 0.6, 7.6 + k * 1.03) for k in range(7) for x in (-1.3, 1.3)]
    return dict(size=2048, dens=18, glow=9.0, up=1.0, stand=stand, samples=32, tries=40, lit=lambda p: 0.22 if p.w * p.h > 9 and abs(p.N[0][2]) > 0.9 else (1.0 if p.col[0][0] > 0.9 else 0.5), sky=lambda L: sun(L, STATION_SUN, 4.0), eyes=[((0, 1.7, 3.0), (-27, 0, -15.6), (27, 4.5, 7.6))], look=((-14, 1.6, 6.0), (6, 1.4, -4.0)))


def trains(b):
    """The names of what a train's made of: its body, two halves of its doors, the doors on its other side."""
    n = [t["name"] for t in b.tape if t["own"]]; big = [n.index(t["name"]) for t in b.tape if t["own"] and len(t["ops"]) == 435]; return [n[i + k] for i in big for k in range(4)]


@place("cars")
def cars(b, tape):
    """The train, on its own, as it stands at the platform (its light comes from there)."""
    ctx = Build("station0"); h = station(ctx, tape.replace("cars", "station0")); ctx.boxed(); glow(ctx, h); b.read(tape.replace("cars", "station0")); names = trains(b); b.things = [t for t in b.things if t.name in names]; b.boxes = [q for q in b.boxes if q[7] in b.things]; where = move((0, 0, -1.55)); body = b.things[0]; b.now = body; rub, cream, teal, dark = (0.10, 0.10, 0.11), (0.95, 0.93, 0.87), (0.36, 0.60, 0.68), (0.20, 0.20, 0.22)
    for i, t in enumerate(b.things): t.name = "d%d" % i; t.at = [where]
    for q in b.boxes:
        if q[3] == PLAIN: q[3] = METAL if q[2][0] < 0.34 or q[2][0] > 0.40 else CLOTH          # (the seats are the blue-green ones)
        if q[3] == METAL and q[1].max() > 1.0: q[6] = 0.012
    for i in range(3):
        x = (i - 1) * 16.0; l = 7.85
        for s in (-1, 1):
            z = s * 1.40
            for w in ((-7.35, -6.35), (-4.45, -0.95), (0.95, 4.45), (6.35, 7.35)):
                b.box((x + (w[0] + w[1]) / 2, 1.41, z), (w[1] - w[0] - 0.02, 0.96, 0.008), (0.80, 0.88, 0.90), GLASS, faces="zZ")
                if w[1] - w[0] > 2:
                    b.box((x + (w[0] + w[1]) / 2, 1.41, z), (0.05, 0.98, 0.10), dark, METAL); b.box((x + (w[0] + w[1]) / 2, 1.66, z), (w[1] - w[0], 0.028, 0.07), dark, METAL)
            for d in (-5.4, 0.0, 5.4):
                for e in (-1, 1): b.box((x + d + e * 0.665, 1.0, z), (0.035, 2.02, 0.13), rub, CLOTH, r=0.006); b.tube([(x + d + e * 0.78, 0.0, s * 1.06), (x + d + e * 0.78, 2.28, s * 1.06)], 0.016, (0.72, 0.73, 0.74), METAL, 8, caps=False)
                b.box((x + d, 2.045, z), (1.36, 0.05, 0.13), rub, CLOTH, r=0.006); b.box((x + d, -0.03, z + s * 0.05), (1.34, 0.05, 0.10), (0.60, 0.60, 0.60), METAL); b.box((x + d, 2.17, z + s * 0.055), (0.10, 0.045, 0.03), (0.96, 0.52, 0.20), LIT); b.box((x + d + 1.02, 1.22, z + s * 0.05), (0.09, 0.14, 0.02), (0.62, 0.63, 0.64), METAL); b.box((x + d + 1.02, 1.24, z + s * 0.062), (0.035, 0.035, 0.01), (0.34, 0.66, 0.44), PLAIN)
            b.box((x, 2.385, z + s * 0.055), (l * 2 - 0.05, 0.030, 0.05), (0.80, 0.79, 0.75), METAL, r=0.004); b.box((x + 2.7, 2.14, z + s * 0.050), (1.30, 0.20, 0.02), (0.07, 0.07, 0.08), METAL)          # a gutter; where it's going
            for k in range(11):
                if hash3((i, s, k)) > 0.25: b.box((x + 2.18 + k * 0.104, 2.14 + (hash3((i, k, 3)) - 0.5) * 0.03, z + s * 0.062), (0.066, 0.085, 0.004), (1.0, 0.70, 0.28), LIT, faces="Z" if s > 0 else "z")
            for q in (-7.0, -1.9, 1.9, 7.0): b.box((x + q, 1.17, z + s * 0.0465), (0.007, 2.34, 0.004), (0.40, 0.39, 0.37), METAL, faces="xXzZ", r=0.0)          # where its plates meet
            for q in range(7): b.box((x - 3.6 + q * 1.2, 0.235, z + s * 0.048), (0.010, 0.33, 0.006), (0.55, 0.54, 0.50), METAL, faces="xXzZ", r=0.0)
            # inside: rails with handles, seat ends, cards over the windows
            b.tube([(x - 7.5, 1.96, s * 0.62), (x + 7.5, 1.96, s * 0.62)], 0.014, (0.72, 0.73, 0.74), METAL, 7, caps=False)
            for q in (-6.4, -2.2, 2.2, 6.4): b.tube([(x + q, 1.96, s * 0.62), (x + q, 2.28, s * 0.62)], 0.012, (0.72, 0.73, 0.74), METAL, 6, caps=False)
            for q in range(26):
                h = x - 7.2 + q * 0.576; a = [math.pi * 2 * k / 8 for k in range(9)]; b.tube([(h, 1.95, s * 0.62), (h, 1.80, s * 0.62)], 0.011, (0.84, 0.82, 0.76), CLOTH, 4, caps=False); b.tube([(h + math.sin(k) * 0.052, 1.752 + math.cos(k) * 0.052, s * 0.62) for k in a], 0.0085, (0.92, 0.91, 0.87), PLAIN, 4, caps=False)
            for w in ((-7.6, -6.1), (-4.7, -0.7), (0.7, 4.7), (6.1, 7.6)):
                n = max(1, round((w[1] - w[0]) / 0.5))
                for k in range(n): c = x + w[0] + (k + 0.5) * (w[1] - w[0]) / n; b.box((c, 0.475, s * 1.10), ((w[1] - w[0]) / n - 0.012, 0.05, 0.42), teal, CLOTH, r=0.02); b.box((c, 0.70, s * 1.225), ((w[1] - w[0]) / n - 0.012, 0.42, 0.05), teal, CLOTH, r=0.02)
                for e in (w[0], w[1]): b.box((x + e, 0.62, s * 1.10), (0.025, 0.66, 0.48), (0.80, 0.80, 0.78), METAL)
            for k in range(8): b.box((x - 6.6 + k * 1.9, 2.06, s * 1.335), (0.62, 0.20, 0.004), [(0.94, 0.90, 0.80), (0.60, 0.74, 0.78), (0.90, 0.68, 0.56), (0.78, 0.82, 0.62)][(k * 3 + i + (s > 0)) % 4], BOARD, faces="zZ", r=0.0)
            # under it
            for q, w, h, c in ((-2.4, 1.6, 0.46, dark), (-0.5, 1.2, 0.36, (0.34, 0.34, 0.36)), (1.6, 1.9, 0.50, (0.28, 0.29, 0.31))): b.box((x + q, -0.62 - h / 2, s * 0.86), (w, h, 0.5), c, METAL, r=0.02); [b.box((x + q - w / 2 + (k + 0.5) * w / 4, -0.62 - h / 2, s * 1.115), (w / 4 - 0.05, h - 0.10, 0.012), tuple(v * 1.12 for v in c), METAL) for k in range(4)]
            b.lathe((x + 2.9, -0.80, s * 0.80), (1, 0, 0), [(0, 0.05), (0.03, 0.14), (0.9, 0.14), (0.93, 0.05)], (0.42, 0.43, 0.44), METAL, 14); b.tube([(x - 7.4, -0.68, s * 1.06), (x + 7.4, -0.68, s * 1.06)], 0.022, dark, METAL, 6, caps=False)
            for w in (-5.4, 5.4):
                for q in (-0.7, 0.7): b.lathe((x + w + q, -0.52, s * 0.80), (0, 0, s), [(0, 0.12), (0.05, 0.12), (0.06, 0.09), (0.09, 0.07), (0.09, 0.0)], (0.36, 0.33, 0.31), METAL, 12, caps=False); b.lathe((x + w + q, -0.38, s * 0.98), (0, 1, 0), [(0, 0.07), (0.05, 0.09), (0.10, 0.07), (0.15, 0.09), (0.20, 0.07)], (0.24, 0.23, 0.23), CLOTH, 10, caps=False)
        for s in (-1, 1):
            at_ = x + s * l; end = (i == 0 and s < 0) or (i == 2 and s > 0)
            if end:
                for q in (-1.05, 1.05): b.lathe((at_ + s * 0.02, 0.40, q), (s, 0, 0), [(0, 0.17), (0.09, 0.17), (0.11, 0.155), (0.11, 0.132)], (0.70, 0.71, 0.72), METAL, 18, caps=False); b.box((at_ + s * 0.05, 0.40, q - math.copysign(0.27, q)), (0.05, 0.10, 0.14), (0.62, 0.12, 0.10), METAL)
                b.box((at_ + s * 0.05, 1.0, 0.0), (0.03, 0.05, 0.86), dark, METAL); b.tube([(at_ + s * 0.075, 1.02, -0.2), (at_ + s * 0.08, 1.42, 0.08)], 0.009, dark, METAL, 5); b.box((at_ + s * 0.11, -0.45, 0), (0.18, 0.34, 2.5), dark, METAL, r=0.03); b.box((at_ + s * 0.30, -0.40, 0), (0.34, 0.20, 0.24), (0.30, 0.30, 0.32), METAL, r=0.03)
                for q in (-1.18, 1.18): b.tube([(at_ + s * 0.06, 0.9, q), (at_ + s * 0.11, 0.9, q), (at_ + s * 0.11, 1.7, q), (at_ + s * 0.06, 1.7, q)], 0.012, (0.72, 0.73, 0.74), METAL, 7, 0.03)
            else:
                for k in range(4): b.box((at_ + s * (0.03 + k * 0.032), 1.08, 0), (0.012, 2.14 + 0.05 * (k % 2), 1.26 + 0.05 * (k % 2)), (0.17, 0.17, 0.18), CLOTH, faces="xXyYzZ", r=0.0)
    return dict(size=1536, dens=26, glow=6.0, up=1.0, stand=[(x, y, z) for x in np.linspace(-23, 23, 24) for z in (2.0, 4.0, 1.55) for y in (0.9, 1.7)], near=2.6, samples=48, ctx=ctx, sky=lambda L: sun(L, STATION_SUN, 4.0), lit=lambda p: 1.5 if p.w * p.h > 0.3 else 0.6, eyes=[], look=((-6.0, 1.6, 3.2), (2.0, 1.0, -1.5)), apart=[{t.name: where for t in b.things}])


def arrow_at(b, i):
    with at(b, (0, -0.05, 0.018)): arrow(b, 0.24, turn=[0.0, math.pi / 2, -math.pi / 2][i % 3])


def rubble(b, worn, H, r):
    """Round every hole in the floor: bits of it, tipped and sunk."""
    n = int(H * 2 / 1.2)
    for s in (0, 1):
        z0, d = (0.0, 1) if s == 0 else (-8.0, -1)
        for j in range(6):
            for i in range(n):
                if not gone(i, j, s, worn, H): continue
                for k in range(int(r.integers(0, 4 if worn < 4 else 2))):
                    x = -H + (i + r.uniform(0.12, 0.88)) * 1.2; z = z0 + d * (0.4 + (j + r.uniform(0.12, 0.88)) * 1.2); shard(b, (x, -0.055, z), r.uniform(0, 6), r.uniform(0.07, 0.24), r.uniform(0.03, 0.06), (0.78, 0.76, 0.73), SLAB, int(r.integers(0, 9999)), (r.uniform(-0.16, 0.16), r.uniform(-0.16, 0.16)))


def glow(b, how):
    """A lamp's strength is its density: it has no other use for one."""
    for t in b.things:
        for p in t.patches:
            if p.kind == LIT: p.k = how["glow"] * how.get("lit", lambda p: 1.0)(p)


ONLY = "above" in sys.argv
from calm import calm
import stand
from lend import lend, shut


def go(name, tape, quick=False, look=False):
    t0 = time.time(); b = Build(name); how = HOW[name](b, "%s/%s.json" % (tape, {"last": "last4", "complex": "complex1", "highwires": "highwires2", "mall": "mall3"}.get(name, name))); b.boxed(); import apart; print("%d faces lifted first" % apart.before(b.things, (SPRAY, GLASS)), flush=True); every = [p for t in b.things for p in t.patches]; size = how["size"] // ((4 if len(every) < 15000 else 2) if quick else 1); g = how["glow"]; up = how["up"]
    seen(b, how["stand"], near=how.get("near", 3.5), tries=how.get("tries", 0))
    glow(b, how)
    for t in b.things:                     # (these are lit as they're drawn)
        if t.name in how.get("bare", ()):
            for p in t.patches: p.k = 0.0
    d = pack(every, size, how["dens"]); print("%s: %d patches, %.1f texels to a metre, %.0f s" % (name, len(every), d, time.time() - t0), flush=True); save(b, size); print("%d faces lifted off others" % apart.mend("%s/%s.real" % (OUT, name)), flush=True)
    L = Light(b, size, 12 if quick else int(os.environ.get("SAMPLES", how.get("samples", 64))), how.get("apart", ()), how.get("ctx")); how.get("sky", lambda L: None)(L); ids = charts(b, size); lent = lambda a: lend(shut(a, ids, b.things, size, light_uv, how["shut"]) if "shut" in how else a, ids, b.things, size, light_uv, (LIT, GLASS, SPRAY, PROBE))
    if look: return photograph(L, how, look)
    if "calm" in sys.argv: return print("light %d KB" % png("%s/%s_light.png" % (OUT, name), np.sqrt(np.clip(calm(lent(np.load("%s/%s_E.npy" % (tape, name)).astype(np.float32)), ids) * up, 0, 4) / 4)))          # (only that, again)
    if "models" in sys.argv: how.setdefault("keep", tape); return stand.light(L, b, how, name)          # (only them)
    if ONLY: return ground(L, how, name)
    t = time.time(); hs = size // 2; ids2 = ids[::2, ::2] * (ids[::2, ::2] == ids[1::2, 1::2]); L.size = hs; bad2 = L.buried() > 0.30; bad = bad2.repeat(2, 0).repeat(2, 1); L.size = size; print("buried: %.1f%% of it, %.0f s" % (100 * (bad & (ids > 0)).sum() / max((ids > 0).sum(), 1), time.time() - t), flush=True); t = time.time()
    if "lean" in sys.argv: return which_way(L, np.load("%s/%s_E.npy" % (tape, name)).astype(np.float32), ids, ids2, bad2, name)          # (only that, again)
    A, B = L.bake(seed=1), L.bake(seed=2); print("light: %.0f s, about %.2f" % (time.time() - t, float(np.median(A[(ids > 0) & ~bad]))), flush=True); t = time.time(); light = mend(sift(mend(A, bad, ids), mend(B, bad, ids), ids), bad, ids); print("sift: %.0f s" % (time.time() - t), flush=True)
    light = fair(light, ids, every)
    if "gain" in how: g = np.array([1.0] + [how["gain"](p) for p in every if p.rect]); light = light * g[ids][..., None]
    np.save("%s/%s_E.npy" % (tape, name), light.astype(np.float16)); print("light %d KB" % png("%s/%s_light.png" % (OUT, name), np.sqrt(np.clip(calm(lent(light), ids) * up, 0, 4) / 4)), flush=True); t = time.time(); L.size = hs
    which_way(L, light, ids, ids2, bad2, name)
    if "above" in how: ground(L, how, name)
    if "lamps" in how: lamps(L, how, ids2, bad2, name)
    for i, (eye, lo, hi) in enumerate(how["eyes"]): pano(L, "%s/%s_pano%d.png" % (OUT, name, i), eye, up)
    how.setdefault("keep", tape); stand.light(L, b, how, name)
    print("%s: done in %.0f s" % (name, time.time() - t0), flush=True)


def lamps(L, how, ids2, bad2, name):
    """The lamps you can put on: each by itself, three to a picture (_light2, _light3), one to a colour. (Whoever's drawing says what colour they really are.)"""
    import bpy; t = time.time(); hs = len(ids2); L.size = hs; out = np.zeros((hs, hs, 6)); world, L.scene.world = L.scene.world, None; off = [o for o in bpy.data.objects if o.type == "LIGHT"] + L.lamps
    for o in off: o.hide_render = True
    for i, q in enumerate(how["lamps"]):
        made = []
        for p, wide, power in q if type(q) is list else [q]:
            d = bpy.data.lights.new("one", "AREA" if type(wide) is tuple else "POINT"); d.energy = power * math.pi
            if type(wide) is tuple: d.shape = "RECTANGLE"; d.size, d.size_y = wide
            else: d.shadow_soft_size = wide
            o = bpy.data.objects.new("one", d); bpy.context.collection.objects.link(o); o.location = (p[0], -p[2], p[1]); made.append(o)
        A, B = (mend(L.bake(10, seed=20 + k), bad2, ids2) for k in (0, 1)); out[..., i] = sift(A, B, ids2).mean(-1); [bpy.data.objects.remove(o) for o in made]
    L.scene.world = world
    for o in off: o.hide_render = False
    for k in range((len(how["lamps"]) + 2) // 3): png("%s/%s_light%d.png" % (OUT, name, 2 + k), np.sqrt(np.clip(out[..., k * 3:k * 3 + 3], 0, 4) / 4))
    print("lamps: %.0f s; the brightest spots: %s" % (time.time() - t, np.percentile(out[ids2 > 0], 99.5, 0).round(2)), flush=True)


def even(D, w, ids, guide, wide=6, sigma=2.6):
    """Every one of D, blurred within its own bit of the pattern, and not across the edge of a patch of sun."""
    h, k = ids.shape; out = [np.zeros_like(d) for d in D]; sum_ = np.zeros((h, k), np.float32); g = np.log(guide + 0.02)
    for dy in range(-wide, wide + 1):
        for dx in range(-wide, wide + 1):
            a = slice(max(0, dy), h + min(0, dy)), slice(max(0, dx), k + min(0, dx)); b = slice(max(0, -dy), h + min(0, -dy)), slice(max(0, -dx), k + min(0, -dx))
            f = np.exp(-(dx * dx + dy * dy) / (2 * sigma ** 2)) * (ids[a] == ids[b]) * w[b] * np.exp(-((g[a] - g[b]) / 0.35) ** 2); sum_[a] += f
            for o, d in zip(out, D): o[a] += d[b] * f
    return [o / np.maximum(sum_, 1e-6) for o in out]


def which_way(L, light, ids, ids2, bad2, name):
    """Where the light comes from: everything tipped one way and then the other, with the same grain in both, so it's what's different that's left.
    (Smoothed BEFORE one's divided by the other. A dark speck divided into anything is enormous.)"""
    t = time.time(); hs = len(ids2); lean = np.ones((hs, hs, 3)); m = max(16, L.scene.cycles.samples // 2); guide = light.reshape(hs, 2, hs, 2, 3).mean((1, 3, 4)).astype(np.float32); w = ((ids2 > 0) & ~bad2).astype(np.float32); L.size = hs
    for i, a in enumerate(((1, 0), (0, 1))):
        two = []
        for d in (1, -1): L.lean((a[0] * d, a[1] * d)); two.append(L.bake(m, seed=3 + i).mean(-1))
        top = np.maximum(guide * 6 + 0.02, 0.05); two = [np.minimum(q, top) for q in two]; D, S = even([two[0] - two[1], two[0] + two[1]], w, ids2, guide); q = np.where(S > 1e-4, D / np.maximum(S, 1e-4), 0) * 1.732; q = mend(q[..., None].repeat(3, -1), bad2, ids2).mean(-1); lean[..., i] = np.clip(q, -1.2, 1.2) / 2.4 + 0.5
    L.lean(None); print("lean %d KB, %.0f s; at most this much in half of it, and in 98%%: %s" % (png("%s/%s_lean.png" % (OUT, name), lean), time.time() - t, np.percentile(np.abs(lean[..., :2][ids2 > 0] - 0.5) * 2.4, (50, 98)).round(2)), flush=True)


def ground(L, how, name):
    """The light on the ground as a picture (_shade.png), and what colour that makes the grass (_lawn.png)."""
    from scipy import ndimage as nd
    t = time.time(); rect, w, h, holes, paint = how["above"]; L.lean(None); high_ = how.get("above_y", 0.035); A, B = (L.above(rect, w, h, high_, samples=40 if "gaps" in how else 64, holes=holes) for _ in (0, 1)); a = (A + B) / 2; d = np.abs(A - B).mean(-1); flat = nd.gaussian_filter(a, (1.6, 1.6, 0)); rough = np.abs(a - flat).mean(-1); sure = nd.gaussian_filter(d, 2.0) * 1.6 + 0.02; k = np.clip(rough / sure - 0.8, 0, 1)[..., None]; a = flat * (1 - k) + a * k; up = how["up"]
    if "gaps" in how:                      # where the sun gets through: a sharper one, in patches
        import bpy; high, gaps, toward, col = how["gaps"]; world, L.scene.world = L.scene.world, None; lamps = [o for o in bpy.data.objects if o.type == "LIGHT"] + L.lamps
        for o in lamps: o.hide_render = True
        sun(L, toward, 1.0, col, 0.02); s = np.asarray(toward, float); hit = L.above(rect, w, h, high_, samples=16, holes=holes); X, Z = np.meshgrid(rect[0] + (np.arange(w) + 0.5) / w * (rect[2] - rect[0]), rect[1] + (np.arange(h) + 0.5) / h * (rect[3] - rect[1])); X, Z = X + s[0] / s[1] * high, Z + s[2] / s[1] * high; m = np.zeros((h, w))
        for x, z, gw, gd in gaps: e = np.minimum(gw - np.abs(X - x), gd - np.abs(Z - z)); m = np.maximum(m, np.clip(e / 0.9 + 0.5, 0, 1))
        a = a + nd.gaussian_filter(hit, (0.6, 0.6, 0)) * (m * m * (3 - 2 * m))[..., None]; bpy.data.objects.remove(bpy.data.objects["sun.001"]) if "sun.001" in bpy.data.objects else None; L.scene.world = world
        for o in lamps: o.hide_render = False
    print("ground %d KB, %.0f s; in the open: %s" % (png("%s/%s_shade.png" % (OUT, name), np.sqrt(np.clip(a * up, 0, 4) / 4)), time.time() - t, np.round(np.median(a.reshape(-1, 3), 0) * up, 3).tolist()), flush=True)
    r = np.random.default_rng(3); H, W = h // 2, w // 2; n = sum(nd.zoom(r.normal(0, 1, (int(H / q) + 2, int(W / q) + 2)), q, order=1)[:H, :W] * g for q, g in ((60, 0.5), (18, 0.35), (5, 0.25))); a = (a[0::2, 0::2] + a[1::2, 0::2] + a[0::2, 1::2] + a[1::2, 1::2]) / 4; c = np.asarray(paint, float) ** 2.2 * (1 + 0.16 * n[..., None] * np.array([1.2, 0.9, 0.5])); print("lawn %d KB" % png("%s/%s_lawn.png" % (OUT, name), tone(c * a * up)), flush=True)


def camera(L, eye, pano=False, at=None, fov=80):
    import bpy, math
    from mathutils import Vector
    g = lambda v: Vector((v[0], -v[2], v[1])); c = bpy.data.cameras.new("eye"); o = bpy.data.objects.new("eye", c); bpy.context.collection.objects.link(o); o.location = g(eye); L.scene.camera = o; c.clip_start = 0.02; c.clip_end = 2000
    if pano: c.type = "PANO"; c.panorama_type = "EQUIRECTANGULAR"; o.rotation_euler = (math.pi / 2, 0, 0)
    else: c.lens_unit = "FOV"; c.angle = math.radians(fov); o.rotation_euler = (g(at) - g(eye)).to_track_quat("-Z", "Y").to_euler()
    return o


def render(L, w, h, samples):
    import bpy
    s = L.scene; s.render.resolution_x, s.render.resolution_y, s.render.resolution_percentage = w, h, 100; keep = s.cycles.samples; s.cycles.samples = samples; s.cycles.use_denoising = True; s.render.image_settings.file_format = "OPEN_EXR"; s.render.image_settings.color_depth = "32"; f = "/tmp/real_%d.exr" % os.getpid(); s.render.filepath = f; bpy.ops.render.render(write_still=True); s.cycles.samples = keep; s.cycles.use_denoising = False; img = bpy.data.images.load(f); a = np.empty(w * h * 4, np.float32); img.pixels.foreach_get(a); bpy.data.images.remove(img); os.remove(f); return a.reshape(h, w, 4)[::-1, :, :3]


def pano(L, path, eye, up):
    t = time.time(); camera(L, eye, True); a = render(L, 1024, 512, 24); print("%s %d KB, %.0f s" % (os.path.basename(path), png(path, tone(a * up)), time.time() - t), flush=True)


def photograph(L, how, path):
    looks = [tuple(tuple(float(v) for v in p.split(",")) for p in q.split(">")) for q in os.environ["LOOKS"].split()] if "LOOKS" in os.environ else [how["look"]]; out = []          # (LOOKS="x,y,z>x,y,z ...": from, toward)
    for f, t in looks: camera(L, f, at=t); out.append(tone(render(L, *((1200, 700, 40) if len(looks) == 1 else (760, 460, 24))) * how["up"]))
    if len(out) % 2 and len(out) > 1: out.append(out[-1] * 0)
    png(path, out[0] if len(out) == 1 else np.concatenate([np.concatenate(out[i:i + 2], 1) for i in range(0, len(out), 2)]))


import suburb, complex_, wires, mall, last          # (the other places)


if __name__ == "__main__":
    a = sys.argv[1:]; tape = a[0]; look = next((q for q in a if q.endswith(".png")), False)
    for n in [q for q in a[1:] if q in HOW]: go(n, tape, "quick" in a, look)
