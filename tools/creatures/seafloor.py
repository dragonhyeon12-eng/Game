"""THE DEEP's seabed and sea cave (models/props/*.glb): boulders, dead coral and bones in the sand, the glowing rocks
that mark the path, glowing fungus and crystals in the cave, glow-worm threads on its roof.
Origin on the sand at the footprint centre unless noted.
"""
import math
import random

from lib import *  # noqa: F401,F403

ROCK = M((0.24, 0.25, 0.26), 0.9, k="stone")
BONE = M((0.6, 0.58, 0.52), 0.75)


def lump(mb, c, radii, mat, seed, rings=9, segs=14, rough=0.18, flat_bottom=None, smooth=False):
    """A closed, knobbly ellipsoid: a rock. Shared vertices, so the normals can't flip."""
    rnd = random.Random(seed)
    waves = [(V((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))).normalized(), rnd.uniform(1.5, 4.5), rnd.uniform(0, 6.3),
              rnd.uniform(0.3, 1.0)) for _ in range(7)]
    norm = sum(w[3] for w in waves)

    def bump(n):
        return 1.0 + rough * sum(a * math.sin(n.dot(d) * f + ph) for (d, f, ph, a) in waves) / norm

    c = V(c)
    top = mb.add_vert(c + V((0, 0, radii[2] * bump(V((0, 0, 1))))), [])
    rows = []
    for i in range(1, rings):
        th = math.pi * i / rings
        row = []
        for j in range(segs):
            ph = 2 * math.pi * j / segs
            n = V((math.sin(th) * math.cos(ph), math.sin(th) * math.sin(ph), math.cos(th)))
            p = c + V((n.x * radii[0], n.y * radii[1], n.z * radii[2])) * bump(n)
            if flat_bottom is not None:
                p.z = max(p.z, flat_bottom)
            row.append(mb.add_vert(p, []))
        rows.append(row)
    bot_z = c.z - radii[2] * bump(V((0, 0, -1)))
    bot = mb.add_vert(V((c.x, c.y, bot_z if flat_bottom is None else max(bot_z, flat_bottom))), [])
    uv = [(0, 0), (1, 0), (1, 1), (0, 1)]
    for j in range(segs):
        mb.add_face([top, rows[0][j], rows[0][(j + 1) % segs]], uv[:3], mat, smooth)
        mb.add_face([bot, rows[-1][(j + 1) % segs], rows[-1][j]], uv[:3], mat, smooth)
    for i in range(len(rows) - 1):
        for j in range(segs):
            a, b = rows[i][j], rows[i][(j + 1) % segs]
            cc, dd = rows[i + 1][(j + 1) % segs], rows[i + 1][j]
            mb.add_face([a, dd, cc, b], uv, mat, smooth)


def build(d):
    # ---------------------------------------------------------------- rocks
    for name, seed, rough in (("boulder_a", 11, 0.2), ("boulder_b", 23, 0.26), ("boulder_c", 37, 0.16)):
        def boulder(mb, seed=seed, rough=rough):     # 1.4 x 1.1 across, 0.8 high, a quarter of it sunk in the sand
            lump(mb, (0, 0, 0.15), (0.7, 0.55, 0.4), "rock", seed, 9, 16, rough)
            lump(mb, (0.35, -0.2, 0.05), (0.3, 0.26, 0.2), "rock", seed + 5, 6, 10, rough * 1.2)
        out(d, name, {"rock": ROCK}, boulder)

    def glow_rock(mb):         # a path marker: a lump that glows from inside, a smaller bluer one beside it
        lump(mb, (0, 0, 0.0), (0.3, 0.275, 0.225), "glow", 5, 8, 12, 0.22)
        lump(mb, (0.3, -0.2, -0.05), (0.15, 0.15, 0.125), "glow2", 9, 6, 10, 0.25)
        for k in range(6):
            a = k * 1.1
            lump(mb, (math.cos(a) * 0.32, math.sin(a) * 0.3, -0.2), (0.09, 0.08, 0.06), "dark", 40 + k, 5, 8, 0.3)
    out(d, "glow_rock", {"glow": M((0.15, 0.85, 0.75), 0.6, 0, 2.5), "glow2": M((0.15, 0.7, 0.9), 0.6, 0, 1.8),
                         "dark": M((0.12, 0.13, 0.13), 0.9)}, glow_rock)

    # ---------------------------------------------------------------- dead things in the sand
    def coral_dead(mb):        # a bleached branching coral lying on its side, about 1 m
        rnd = random.Random(3)

        def branch(p, dvec, ln, r, depth):
            q = p + dvec * ln
            mb.tube([p, p + dvec * (ln * 0.5) + V((0, 0, 0.02)), q], [r, r * 0.9, r * 0.75], 7, "bone", [], cap_end=True, cap_start=True)
            if depth > 0:
                for s in (-1, 1):
                    a = rnd.uniform(0.4, 0.8) * s
                    nd = V((dvec.x * math.cos(a) - dvec.y * math.sin(a), dvec.x * math.sin(a) + dvec.y * math.cos(a), dvec.z + rnd.uniform(0.0, 0.3))).normalized()
                    branch(q, nd, ln * rnd.uniform(0.55, 0.75), r * 0.7, depth - 1)
        branch(V((-0.45, 0, 0.06)), V((1, 0.1, 0.05)).normalized(), 0.4, 0.05, 3)
    out(d, "coral_dead", {"bone": BONE}, coral_dead)

    def bone_long(mb):         # a long bone half in the sand, 0.9
        mb.tube([V((-0.4, 0, 0.04)), V((-0.3, 0, 0.05)), V((0.3, 0, 0.05)), V((0.4, 0, 0.04))], [0.05, 0.028, 0.028, 0.045], 10, "bone", [],
                cap_end=False, cap_start=False)
        for x in (-0.42, 0.42):
            for s in (-1, 1):
                sphere(mb, (x, s * 0.03, 0.045), 0.045, "bone", 6, 8)
    out(d, "bone_long", {"bone": BONE}, bone_long)

    def rib_bones(mb):         # a spine and its ribs arching out of the sand, 1.2 long
        for k in range(8):
            y = -0.5 + k * 0.14
            lump(mb, (0, y, 0.05), (0.05, 0.06, 0.045), "bone", 60 + k, 5, 8, 0.1, smooth=True)
            for s in (-1, 1):
                pts = [V((s * (0.05 + 0.22 * math.sin(math.pi * t * 0.9)), y - 0.03 * t, 0.06 + 0.32 * math.sin(math.pi * t) * (1 - 0.06 * k)))
                       for t in (0.0, 0.25, 0.5, 0.75, 1.0)]
                mb.tube(pts, [0.016, 0.014, 0.012, 0.01, 0.008], 6, "bone", [], cap_end=True, cap_start=True)
    out(d, "rib_bones", {"bone": BONE}, rib_bones)

    # ---------------------------------------------------------------- the cave's light
    for name, col in (("fungus_glow_teal", (0.15, 0.95, 0.8)), ("fungus_glow_blue", (0.3, 0.6, 1.0))):
        def fungus(mb, col=col):    # a dark mossy stone, glowing caps and shelf fungus on it, 0.8 high
            lump(mb, (0, 0, 0.18), (0.4, 0.32, 0.3), "stone", 71, 7, 12, 0.25)
            lump(mb, (0.1, 0.05, 0.5), (0.22, 0.2, 0.2), "stone", 72, 6, 10, 0.25)
            rnd = random.Random(8)
            for k in range(9):
                a = rnd.uniform(0, 6.28)
                z = rnd.uniform(0.15, 0.72)
                r0 = 0.36 if z < 0.4 else 0.22
                p = V((math.cos(a) * r0, math.sin(a) * r0, z))
                rr = rnd.uniform(0.05, 0.11)
                lathe(mb, [(0.0, 0.0), (rr, 0.0), (rr * 0.95, 0.012), (rr * 0.6, 0.03), (0.0, 0.035)], 12, "cap", center=p)
                rod(mb, p + V((0, 0, -0.04)), p, 0.012, "stem", 5)
            for k in range(5):
                a = 0.7 + k * 1.2
                p = V((math.cos(a) * 0.38, math.sin(a) * 0.3, 0.3 + 0.08 * k))
                lathe(mb, [(0.0, 0.0), (0.03, 0.0), (0.03, 0.006), (0.0, 0.012)], 8, "cap", center=p)
        out(d, name, {"stone": M((0.07, 0.08, 0.08), 0.9, k="stone"), "cap": M(col, 0.5, 0, 2.5), "stem": M((0.55, 0.6, 0.6), 0.6, 0, 0.6)}, fungus)

    def crystal_glow(mb):      # a cluster of violet crystals growing out of a stone, 0.6 high
        lump(mb, (0, 0, 0.1), (0.3, 0.26, 0.2), "stone", 81, 6, 10, 0.25)
        rnd = random.Random(12)
        for k in range(9):
            a = rnd.uniform(0, 6.28)
            tilt = rnd.uniform(0.0, 0.55)
            ln = rnd.uniform(0.18, 0.45)
            r = ln * 0.13
            base = V((math.cos(a) * 0.12, math.sin(a) * 0.1, 0.18))
            axis = V((math.cos(a) * math.sin(tilt), math.sin(a) * math.sin(tilt), math.cos(tilt)))
            ring = []
            u = axis.cross(V((0, 0, 1)) if abs(axis.z) < 0.99 else V((1, 0, 0))).normalized()
            v = axis.cross(u)
            prof = [(r, 0.0), (r, ln * 0.75), (r * 0.06, ln)]
            rings = []
            for (rad, h) in prof:
                rings.append([base + axis * h + (u * math.cos(2 * math.pi * j / 6) + v * math.sin(2 * math.pi * j / 6)) * rad for j in range(6)])
            mb.loft(rings, "crystal", lambda ri, p: [], cap_start=True, cap_end=True, smooth=False)
    out(d, "crystal_glow", {"stone": M((0.07, 0.08, 0.08), 0.9, k="stone"), "crystal": M((0.6, 0.4, 1.0), 0.15, 0, 3.0)}, crystal_glow)

    def glow_worms(mb):        # a patch of glow-worm threads hanging from the roof (origin at the roof), beads glowing
        rnd = random.Random(19)
        for k in range(14):
            x, y = rnd.uniform(-0.7, 0.7), rnd.uniform(-0.7, 0.7)
            ln = rnd.uniform(0.15, 0.6)
            rod(mb, (x, y, 0.0), (x, y, -ln), 0.0015, "silk", 3)
            for b in range(rnd.randint(1, 3)):
                z = -ln * rnd.uniform(0.2, 0.9)
                sphere(mb, (x, y, z), 0.006, "drop", 3, 4)
            sphere(mb, (x, y, -ln), 0.012, "glow", 3, 6)
    out(d, "glow_worms", {"silk": M((0.6, 0.7, 0.75), 0.4, 0, 0, 0.5, True), "drop": M((0.5, 0.85, 1.0), 0.2, 0, 1.5),
                          "glow": M((0.5, 0.9, 1.0), 0.2, 0, 4.0)}, glow_worms)
