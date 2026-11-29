"""THE DEEP's abyss (models/props/*.glb): the natural rock spans over the trenches, the beacon posts, the maze's
caged work lamps, the station's lit portholes, its mast and floodlights.
Face Godot +Z (Blender -Y), origin on the floor at the footprint centre unless noted.
"""
import math
import random

from lib import *  # noqa: F401,F403
from seafloor import lump

ROCK = M((0.2, 0.21, 0.22), 0.9, k="stone")
METAL = M((0.3, 0.32, 0.33), 0.5, 0.7, k="metal")


def build(d):
    def rock_span(mb):         # 9 m over a trench along Godot +Z from the origin; walk on top (dips 0.25 mid-way)
        rnd = random.Random(4)
        rings = []
        n = 19
        for i in range(n):
            f = i / (n - 1)
            y = -9.0 * f
            top = -0.25 * math.sin(math.pi * f)
            depth = 0.55 + 2.2 * (abs(f - 0.5) * 2) ** 2.2        # thin in the middle, a thick root at each end
            half = 0.72 + 0.16 * (abs(f - 0.5) * 2) ** 3
            ring = []
            for k in range(12):
                a = 2 * math.pi * k / 12
                c, sn = math.cos(a), math.sin(a)
                if sn >= 0:      # the top: flat to walk on, its edges rounded off
                    xx, zz = c * half, top - 0.12 * (1 - sn) + 0.015 * rnd.uniform(-1, 1)
                else:            # the belly: rough, narrowing downward
                    xx = c * half * (1 + 0.25 * sn) * (1.0 + 0.1 * rnd.uniform(-1, 1))
                    zz = top - 0.12 + sn * depth + 0.08 * rnd.uniform(-1, 1)
                ring.append(V((xx, y + 0.06 * rnd.uniform(-1, 1), zz)))
            rings.append(ring)
        mb.loft(rings, "rock", lambda ri, p: [], cap_start=True, cap_end=True, smooth=False)
        for k in range(7):                           # rubble and knuckles along its sides
            f = rnd.uniform(0.05, 0.95)
            s = rnd.choice((-1, 1))
            lump(mb, (s * 0.7, -9.0 * f, -0.4 - 0.25 * math.sin(math.pi * f)), (0.25, 0.35, 0.22), "rock", 300 + k, 5, 8, 0.3)
    out(d, "rock_span", {"rock": ROCK}, rock_span)

    def beacon_post(mb):       # a steel post 2.4 high; a cage on top round the game's lamp (at 2.6); a switch box
        slab(mb, 0, 0, 0.03, 0.6, 0.6, 0.06, "metal")
        for (x, y) in ((-0.24, -0.24), (0.24, -0.24), (-0.24, 0.24), (0.24, 0.24)):
            cyl(mb, (x, y, 0.06), 0.02, 0.02, "bolt", 8)
        cyl(mb, (0, 0, 0.06), 0.11, 2.2, "metal", 14)
        cyl(mb, (0, 0, 2.24), 0.16, 0.08, "metal", 14)
        for k in range(4):
            a = math.pi / 4 + k * math.pi / 2
            rod(mb, (math.cos(a) * 0.3, math.sin(a) * 0.3, 2.3), (math.cos(a) * 0.3, math.sin(a) * 0.3, 2.95), 0.012, "cage", 6)
        for z in (2.32, 2.62, 2.92):
            torus(mb, (0, 0, z), 0.3, 0.012, "cage", 20, 5, "z")
        cyl(mb, (0, 0, 2.95), 0.33, 0.05, "metal", 16)
        box(mb, (-0.14, -0.2, 0.95), (0.14, -0.1, 1.35), "box")
        rod(mb, (0.0, -0.21, 1.15), (0.0, -0.3, 1.15), 0.015, "metal", 6)
        rod(mb, (-0.06, -0.3, 1.15), (0.06, -0.3, 1.15), 0.018, "handle", 6)
        for z in (0.5, 0.9, 1.6, 2.0):          # hazard stripes up the post
            cyl(mb, (0, 0, z), 0.113, 0.08, "stripe", 14)
    out(d, "beacon_post", {"metal": METAL, "bolt": STEEL, "cage": M((0.2, 0.2, 0.2), 0.5, 0.6), "box": M((0.75, 0.6, 0.1), 0.5, 0.3),
                           "handle": M((0.7, 0.1, 0.08), 0.5), "stripe": M((0.85, 0.7, 0.1), 0.5, 0.2)}, beacon_post)

    def cage_lamp(mb):         # a caged work lamp hanging on its flex; origin at the bulb's middle
        lathe(mb, [(0.0, 0.0), (0.11, 0.0), (0.1, 0.03), (0.05, 0.07), (0.03, 0.1), (0.0, 0.1)], 16, "shade", center=V((0, 0, 0.05)))
        rod(mb, (0, 0, 0.15), (0, 0, 0.45), 0.005, "flex", 5)
        sphere(mb, (0, 0, -0.01), 0.05, "bulb", 6, 10, 1.3)
        for k in range(6):
            a = k * math.pi / 3
            pts = [V((math.cos(a) * 0.105, math.sin(a) * 0.105, 0.05)), V((math.cos(a) * 0.09, math.sin(a) * 0.09, -0.06)),
                   V((math.cos(a) * 0.03, math.sin(a) * 0.03, -0.11))]
            mb.tube(pts, [0.004] * 3, 4, "cage", [], cap_end=True, cap_start=True)
        torus(mb, (0, 0, -0.05), 0.095, 0.004, "cage", 16, 4, "z")
        cyl(mb, (0, 0, -0.115), 0.035, 0.008, "cage", 10)
    out(d, "cage_lamp", {"shade": M((0.2, 0.2, 0.18), 0.5, 0.5, k="metal"), "flex": BLACK, "bulb": M((0.95, 0.9, 0.7), 0.2, 0, 4.0),
                         "cage": M((0.15, 0.15, 0.15), 0.5, 0.6)}, cage_lamp)

    def porthole_lit(mb):      # a porthole with warm light behind its glass; back on y=0, facing Godot +Z, 0.9 across
        cyl(mb, (0, -0.02, 0), 0.35, 0.02, "glass", 28, "y")
        torus(mb, (0, -0.05, 0), 0.38, 0.05, "ring", 32, 10, "y")
        cyl(mb, (0, -0.012, 0), 0.45, 0.042, "ring", 32, "y")     # (its face 12 mm proud of the wall)
        for k in range(8):
            a = k * math.pi / 4 + math.pi / 8
            sphere(mb, (math.cos(a) * 0.42, -0.035, math.sin(a) * 0.42), 0.02, "bolt", 5, 8)
    out(d, "porthole_lit", {"glass": M((1.0, 0.85, 0.55), 0.2, 0, 8.0), "ring": M((0.45, 0.47, 0.48), 0.35, 0.8, k="metal"),
                            "bolt": M((0.35, 0.36, 0.36), 0.4, 0.8)}, porthole_lit)

    def station_mast(mb):      # a lattice mast 8 m high on the roof; the game's red light sits on top (at 8.2)
        for (x, y) in ((-0.25, -0.25), (0.25, -0.25), (0.25, 0.25), (-0.25, 0.25)):
            rod(mb, (x * 1.3, y * 1.3, 0.0), (x * 0.5, y * 0.5, 8.0), 0.03, "steel", 6)
        for k in range(9):
            z0, z1 = k * 0.9, (k + 1) * 0.9
            w0, w1 = 0.325 - 0.2 * z0 / 8.0, 0.325 - 0.2 * z1 / 8.0
            for s in range(4):
                a0 = [(-1, -1), (1, -1), (1, 1), (-1, 1)][s]
                a1 = [(-1, -1), (1, -1), (1, 1), (-1, 1)][(s + 1) % 4]
                if z1 <= 8.0:
                    rod(mb, (a0[0] * w0, a0[1] * w0, z0), (a1[0] * w1, a1[1] * w1, z1), 0.012, "steel", 4)
                    rod(mb, (a0[0] * w1, a0[1] * w1, z1), (a1[0] * w1, a1[1] * w1, z1), 0.012, "steel", 4)
        slab(mb, 0, 0, 0.05, 1.0, 1.0, 0.1, "steel")
        cyl(mb, (0, 0, 7.95), 0.16, 0.08, "steel", 12)
        for z in (5.0, 6.5):
            rod(mb, (0.15, 0, z), (0.6, 0, z), 0.02, "steel", 6)
            box(mb, (0.58, -0.08, z - 0.3), (0.64, 0.08, z + 0.3), "dish")
    out(d, "station_mast", {"steel": M((0.45, 0.47, 0.48), 0.4, 0.8, k="metal"), "dish": WHITE}, station_mast)

    def floodlight(mb):        # a floodlight on a bracket: housing 0.8 x 0.4, lens lit; origin at the lens middle, aimed +Z
        box(mb, (-0.4, 0.02, -0.2), (0.4, 0.3, 0.2), "housing")
        slab(mb, 0, 0.01, 0, 0.72, 0.02, 0.32, "lens")
        for k in range(6):
            slab(mb, -0.3 + k * 0.12, 0.24, 0.0, 0.015, 0.12, 0.4, "housing")
        rod(mb, (0, 0.3, -0.2), (0, 0.3, -0.45), 0.03, "housing", 8)
        slab(mb, 0, 0.3, -0.45, 0.3, 0.2, 0.04, "housing")
    out(d, "floodlight", {"housing": M((0.25, 0.26, 0.27), 0.5, 0.6, k="metal"), "lens": M((1.0, 0.95, 0.8), 0.2, 0, 12.0)}, floodlight)
