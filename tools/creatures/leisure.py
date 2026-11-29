"""THE DEEP's leisure centre (models/props/*.glb): the railings round the diving well and their gate, the changing
rooms' benches and cubicles, portholes, the trophy cabinet, the pump room's pump and drain cabinet, the turnstiles.
Face Godot +Z (Blender -Y), origin on the floor at the footprint centre unless noted.
"""
import math
import random

from lib import *  # noqa: F401,F403

RAIL = M((0.62, 0.64, 0.66), 0.3, 0.85, k="metal")
LAMINATE = M((0.86, 0.87, 0.9), 0.35)
DOOR_BLUE = M((0.36, 0.58, 0.7), 0.35)


def build(d):
    random.seed(23)

    def bar_railing(mb):       # one metre of railing along X: round rails at 0.08 and 1.3, a bar every 0.167
        for z in (0.08, 0.66, 1.3):
            rod(mb, (-0.5, 0, z), (0.5, 0, z), 0.018 if z > 1.0 else 0.013, "rail", 10)
        for k in range(6):
            x = -0.5 + (k + 0.5) / 6.0
            rod(mb, (x, 0, 0.0), (x, 0, 1.3), 0.011, "rail", 8)
    out(d, "bar_railing", {"rail": RAIL}, bar_railing)

    def bar_gate(mb):          # hinge on the origin; the gate reaches 1.4 along Godot +Z (Blender -Y)
        for z in (0.1, 1.3):
            rod(mb, (0, 0.0, z), (0, -1.4, z), 0.018, "rail", 10)
        rod(mb, (0, 0.0, 0.05), (0, 0.0, 1.36), 0.022, "rail", 10)
        rod(mb, (0, -1.4, 0.05), (0, -1.4, 1.36), 0.022, "rail", 10)
        for k in range(8):
            y = -0.05 - k * 0.185
            rod(mb, (0, y, 0.1), (0, y, 1.3), 0.011, "rail", 8)
        for z in (0.35, 1.05):
            cyl(mb, (-0.03, 0.0, z), 0.03, 0.08, "hinge", 10)
        # the padlock and its tag
        rounded_box(mb, V((-0.06, -1.3, 0.9)), (0.05, 0.06, 0.07), 0.01, "brass")
        torus(mb, (-0.06, -1.3, 0.955), 0.022, 0.005, "steel", 12, 5, "x")
        slab(mb, -0.08, -1.2, 0.95, 0.004, 0.12, 0.2, "tag")
    out(d, "bar_gate", {"rail": RAIL, "hinge": STEEL, "brass": BRASS, "steel": CHROME, "tag": PAPER}, bar_gate)

    def changing_bench(mb):    # 3.2 long, slatted, seat at 0.45
        for k in range(4):
            y = -0.16 + k * 0.105
            box(mb, (-1.6, y - 0.045, 0.41), (1.6, y + 0.045, 0.45), "wood", 0.5)
        for x in (-1.4, 0.0, 1.4):
            slab(mb, x, 0, 0.39, 0.06, 0.4, 0.03, "frame")
            for y in (-0.15, 0.15):
                rod(mb, (x, y, 0.0), (x, y, 0.39), 0.018, "frame", 8)
                cyl(mb, (x, y, 0.0), 0.025, 0.012, "foot", 8)
    out(d, "changing_bench", {"wood": M((0.62, 0.46, 0.3), 0.55, k="wood"), "frame": RAIL, "foot": RUBBER}, changing_bench)

    def cubicle_wall(mb):      # a laminate panel 1.4 deep (along Godot Z), 0.2 off the floor, on two steel feet
        slab(mb, 0, 0, 1.1, 0.03, 1.4, 1.8, "lam")
        rod(mb, (0, 0.7, 2.0), (0, -0.7, 2.0), 0.012, "steel", 8)
        for y in (-0.6, 0.6):
            cyl(mb, (0, y, 0.0), 0.03, 0.21, "steel", 10)
    out(d, "cubicle_wall", {"lam": LAMINATE, "steel": CHROME}, cubicle_wall)

    def cubicle_door(mb):      # 1.2 wide along X, 0.2 off the floor; an engaged/vacant indicator and a coat hook
        slab(mb, 0, 0, 1.1, 1.2, 0.03, 1.8, "door")
        for z in (0.45, 1.75):
            cyl(mb, (0.6, 0.0, z), 0.016, 0.12, "steel", 8)
        rounded_box(mb, V((-0.5, -0.02, 1.05)), (0.07, 0.015, 0.03), 0.006, "steel")
        slab(mb, -0.5, -0.028, 1.05, 0.04, 0.002, 0.014, "vacant")
        mb.tube([V((-0.4, 0.02, 1.6)), V((-0.4, 0.06, 1.6)), V((-0.4, 0.07, 1.65))], [0.007] * 3, 6, "steel", [])
    out(d, "cubicle_door", {"door": DOOR_BLUE, "steel": CHROME, "vacant": M((0.2, 0.7, 0.3), 0.3)}, cubicle_door)

    def porthole(mb):          # on a wall: back on y=0, facing Godot +Z; centred on the origin, 0.74 across
        torus(mb, (0, -0.03, 0), 0.34, 0.045, "ring", 32, 10, "y")
        cyl(mb, (0, -0.012, 0), 0.4, 0.032, "ring", 32, "y")      # (its face 12 mm proud of the wall)
        for k in range(8):
            a = k * math.pi / 4 + math.pi / 8
            sphere(mb, (math.cos(a) * 0.37, -0.025, math.sin(a) * 0.37), 0.018, "bolt", 5, 8)
    out(d, "porthole", {"ring": M((0.72, 0.74, 0.76), 0.25, 0.9, k="metal"), "bolt": BRASS}, porthole)

    def trophy_cabinet(mb):    # 2.2 long (X), 0.5 deep; a wooden base, glass above, trophies on two shelves
        box(mb, (-1.1, -0.25, 0.0), (1.1, 0.25, 0.9), "wood", 0.6)
        for x in (-0.55, 0.55):
            slab(mb, x, -0.252, 0.45, 1.0, 0.004, 0.75, "panel")
            cyl(mb, (x + 0.42, -0.26, 0.6), 0.014, 0.02, "brass", 8, "y")
        box(mb, (-1.1, -0.25, 1.98), (1.1, 0.25, 2.02), "wood", 0.6)
        slab(mb, 0, 0.24, 1.45, 2.2, 0.02, 1.1, "back")
        for x in (-1.09, 1.09):
            slab(mb, x, 0, 1.45, 0.02, 0.5, 1.1, "glass")
        slab(mb, 0, -0.245, 1.45, 2.18, 0.01, 1.1, "glass")
        for x in (-1.09, 1.09):
            slab(mb, x, -0.245, 1.45, 0.03, 0.03, 1.1, "wood")
        slab(mb, 0, 0, 1.4, 2.16, 0.46, 0.012, "glass")
        for k in range(9):
            x = -0.9 + k * 0.225
            z0 = 0.9 if k % 2 == 0 else 1.41
            kind = k % 3
            if kind == 0:     # a cup on a plinth
                slab(mb, x, 0.02, z0 + 0.03, 0.09, 0.09, 0.06, "plinth")
                lathe(mb, [(0.0, 0.06), (0.03, 0.06), (0.012, 0.09), (0.012, 0.13), (0.045, 0.16), (0.055, 0.24), (0.0, 0.22)], 14, "gold",
                      center=V((x, 0.02, z0)))
                for s in (-1, 1):
                    torus(mb, (x + s * 0.06, 0.02, z0 + 0.2), 0.022, 0.005, "gold", 10, 4, "y")
            elif kind == 1:   # a figure on a column
                slab(mb, x, 0.02, z0 + 0.03, 0.08, 0.08, 0.06, "plinth")
                cyl(mb, (x, 0.02, z0 + 0.06), 0.02, 0.12, "gold", 8)
                sphere(mb, (x, 0.02, z0 + 0.22), 0.025, "gold", 6, 8)
                rod(mb, (x, 0.02, z0 + 0.18), (x + 0.04, 0.02, z0 + 0.24), 0.008, "gold", 5)
            else:             # a medal on a stand, a shield
                slab(mb, x, 0.05, z0 + 0.12, 0.12, 0.012, 0.18, "plinth")
                cyl(mb, (x, 0.04, z0 + 0.13), 0.04, 0.008, "silver", 16, "y")
    out(d, "trophy_cabinet", {"wood": M((0.45, 0.32, 0.2), 0.45, k="wood"), "panel": M((0.4, 0.28, 0.17), 0.5, k="wood"),
                              "brass": BRASS, "back": M((0.2, 0.28, 0.45), 0.8), "glass": GLASS, "plinth": DARKWOOD,
                              "gold": M((0.85, 0.66, 0.25), 0.25, 0.95, k="metal"), "silver": CHROME}, trophy_cabinet)

    def water_pump(mb):        # the big pump: a motor and a volute on a skid, 2.0 x 1.6
        box(mb, (-1.0, -0.8, 0.0), (1.0, 0.8, 0.15), "skid", 0.5)
        cyl(mb, (-0.75, 0.0, 0.62), 0.42, 1.0, "motor", 24, "x")
        for k in range(10):
            x = -0.7 + k * 0.09
            torus(mb, (x, 0.0, 0.62), 0.43, 0.012, "motor", 24, 4, "x")
        cyl(mb, (-0.8, 0.0, 0.62), 0.44, 0.06, "motor", 24, "x")
        box(mb, (-0.55, -0.35, 0.15), (0.05, 0.35, 0.25), "skid", 0.5)
        cyl(mb, (0.25, 0.0, 0.62), 0.1, 0.25, "shaft", 12, "x")
        cyl(mb, (0.5, 0.0, 0.62), 0.52, 0.42, "volute", 28, "x")
        cyl(mb, (0.71, 0.0, 0.62), 0.2, 0.3, "volute", 16, "x")
        cyl(mb, (1.0, 0.0, 0.62), 0.27, 0.04, "flange", 16, "x")
        cyl(mb, (0.7, 0.0, 1.1), 0.18, 0.35, "volute", 16)
        cyl(mb, (0.7, 0.0, 1.42), 0.25, 0.04, "flange", 16)
        for k in range(8):
            a = k * math.pi / 4
            cyl(mb, (0.7 + math.cos(a) * 0.21, math.sin(a) * 0.21, 1.46), 0.015, 0.03, "bolt", 6)
        box(mb, (-0.5, -0.5, 1.04), (-0.2, -0.3, 1.2), "box", 0.3)
        rod(mb, (-0.35, -0.4, 1.04), (-0.6, -0.4, 0.75), 0.018, "cable", 6)
        slab(mb, -0.35, -0.503, 1.12, 0.1, 0.004, 0.05, "plate")
    out(d, "water_pump", {"skid": M((0.22, 0.23, 0.24), 0.6, 0.5), "motor": M((0.25, 0.4, 0.35), 0.45, 0.4),
                          "shaft": STEEL, "volute": M((0.27, 0.42, 0.37), 0.5, 0.4), "flange": M((0.3, 0.3, 0.31), 0.45, 0.7),
                          "bolt": STEEL, "box": M((0.3, 0.32, 0.34), 0.45, 0.4), "cable": RUBBER, "plate": PAPER}, water_pump)

    def control_cabinet(mb):   # 0.5 wide x 0.8 deep x 1.0 high, its door facing Godot +Z
        box(mb, (-0.4, -0.25, 0.0), (0.4, 0.25, 1.0), "case", 0.4)
        slab(mb, 0, -0.253, 0.52, 0.72, 0.004, 0.86, "door")
        for z in (0.2, 0.85):
            slab(mb, 0.34, -0.26, z, 0.025, 0.012, 0.08, "hinge")
        cyl(mb, (-0.3, -0.255, 0.55), 0.018, 0.02, "steel", 10, "y")
        for k in range(5):
            slab(mb, 0, -0.256, 0.2 + k * 0.025, 0.3, 0.002, 0.008, "vent")
        slab(mb, 0, -0.256, 0.82, 0.3, 0.002, 0.07, "plate")
        rounded_box(mb, V((0.0, 0.0, 1.03)), (0.22, 0.22, 0.06), 0.01, "case")
    out(d, "control_cabinet", {"case": M((0.3, 0.32, 0.34), 0.45, 0.5), "door": M((0.33, 0.35, 0.37), 0.4, 0.5), "hinge": STEEL,
                               "steel": CHROME, "vent": BLACK, "plate": M((0.85, 0.75, 0.2), 0.5)}, control_cabinet)

    def turnstile(mb):         # the post of a waist-high turnstile: 1.4 long (X), 0.16 wide; the arm is separate
        rounded_box(mb, V((0, 0, 0.5)), (1.4, 0.16, 1.0), 0.04, "steel")
        slab(mb, 0, 0, 1.005, 1.36, 0.14, 0.01, "top")
        slab(mb, 0.55, -0.081, 0.88, 0.14, 0.004, 0.1, "reader")
        slab(mb, 0.55, -0.083, 0.88, 0.06, 0.002, 0.04, "led")
        slab(mb, -0.55, -0.081, 0.88, 0.08, 0.004, 0.08, "arrow")
    out(d, "turnstile", {"steel": M((0.76, 0.78, 0.8), 0.25, 0.85, k="metal"), "top": M((0.2, 0.2, 0.21), 0.4),
                         "reader": BLACK, "led": M((0.9, 0.15, 0.1), 0.3, 0, 2.0), "arrow": M((0.2, 0.8, 0.3), 0.3, 0, 1.5)}, turnstile)
