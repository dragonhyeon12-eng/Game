"""Steelwork and odds (models/props/*.glb): lattice bracing for ABOVE's radio mast and tower crane, the mast's
ladder, OPEN SPACE's railway sleepers, the Emporium's escalator steps and the coins in its fountain.
"""
import math
import random

from lib import *  # noqa: F401,F403


def g2b(x, y, z):
    """Godot (x, y up, z) to Blender (x, -z, z up)."""
    return V((x, -z, y))


def build(d):
    for name, col in (("lattice_red", (0.8, 0.22, 0.15)), ("lattice_yellow", (0.85, 0.7, 0.1))):
        def braces(mb):        # two 1.5 m sections of a 1.2 m square tower: a zigzag brace on each face, struts between
            t = math.radians(50)
            for s in range(4):
                a = s * math.pi / 2
                ca, sa = math.cos(a), math.sin(a)
                rot = lambda x, y, z: (x * ca + z * sa, y, -x * sa + z * ca)     # about Y by the face's yaw
                for k, sgn in ((0, 1), (1, -1)):
                    cy = k * 1.5
                    dx, dy = -math.sin(t) * sgn * 0.85, math.cos(t) * 0.85
                    p0 = rot(-dx, cy - dy, 0.6)
                    p1 = rot(dx, cy + dy, 0.6)
                    rod(mb, g2b(*p0), g2b(*p1), 0.0175, "steel", 6)
                for y in (0.75, 2.25):
                    rod(mb, g2b(*rot(-0.6, y, 0.6)), g2b(*rot(0.6, y, 0.6)), 0.015, "steel", 6)
                    for x in (-0.6, 0.6):
                        sphere(mb, g2b(*rot(x, y, 0.6)), 0.03, "steel", 3, 6)
        out(d, name, {"steel": M(col, 0.45, 0.6, k="metal")}, braces)

    def mast_ladder(mb):       # 18 m: two rails 0.44 apart, rungs every 0.35, hoops every 1.5 m from 2.5 up; origin at its foot
        for x in (-0.22, 0.22):
            cyl(mb, (x, 0, 0.0), 0.02, 18.0, "steel", 8)
        for k in range(int(18.0 / 0.35)):
            cyl(mb, (-0.22, 0, 0.3 + k * 0.35), 0.015, 0.44, "steel", 6, "x")
        for k in range(11):
            z = 2.5 + k * 1.5
            pts = [V((0.24 * math.cos(math.pi * j / 10), -0.62 * math.sin(math.pi * j / 10), z)) for j in range(11)]
            mb.tube(pts, [0.012] * len(pts), 5, "steel", [], cap_end=True, cap_start=True)
    out(d, "mast_ladder", {"steel": M((0.75, 0.75, 0.75), 0.4, 0.8, k="metal")}, mast_ladder)

    def rail_sleeper(mb):      # 2.4 long across the track (X), 0.25 wide, 0.06 high above the ballast; plates under each rail
        box(mb, (-1.2, -0.125, -0.03), (1.2, 0.125, 0.06), "wood", 0.5)
        for x in (-0.72, 0.72):
            slab(mb, x, 0, 0.065, 0.32, 0.18, 0.012, "plate")
            for dx in (-0.12, 0.12):
                cyl(mb, (x + dx, 0, 0.07), 0.015, 0.02, "plate", 6)
    out(d, "rail_sleeper", {"wood": M((0.3, 0.25, 0.2), 0.85, k="wood"), "plate": M((0.25, 0.22, 0.2), 0.7, 0.6)}, rail_sleeper)

    def escalator_step(mb):    # a step 1.2 wide, 0.35 deep, 0.2 thick, cleated; its top on the origin; yellow edge toward Godot -Z
        box(mb, (-0.6, -0.175, -0.2), (0.6, 0.175, -0.01), "metal", 0.5)
        for k in range(24):
            x = -0.575 + k * 0.05
            box(mb, (x - 0.012, -0.17, -0.01), (x + 0.012, 0.17, 0.0), "cleat", 0.5)
        box(mb, (-0.6, 0.135, -0.004), (0.6, 0.17, 0.006), "edge", 0.5)
        for x in (-0.6, 0.57):
            box(mb, (x, -0.17, -0.004), (x + 0.03, 0.17, 0.006), "edge", 0.5)
    out(d, "escalator_step", {"metal": M((0.3, 0.3, 0.32), 0.5, 0.7, k="metal"), "cleat": M((0.42, 0.42, 0.44), 0.35, 0.8, k="metal"),
                              "edge": M((0.9, 0.75, 0.2), 0.5, 0, 0.6)}, escalator_step)

    def fountain_coins(mb):    # thirty-odd coins on the bottom of the fountain, 0.5 to 2 m from its middle
        rnd = random.Random(31)
        for k in range(34):
            a = rnd.uniform(0, 2 * math.pi)
            r = rnd.uniform(0.5, 2.0)
            cr = rnd.choice((0.0115, 0.0125, 0.014))
            cyl(mb, (math.cos(a) * r, math.sin(a) * r, 0.0), cr, 0.003, "copper" if k % 3 else "silver", 12)
    out(d, "fountain_coins", {"copper": M((0.72, 0.45, 0.25), 0.35, 0.9), "silver": M((0.75, 0.75, 0.72), 0.3, 0.9)}, fountain_coins)
