"""STILL LIFE: the Emporium (models/props/*.glb): glass display cases, heads on stands, dress forms, tall mirrors,
shoe shelving, the round planters, the directory, the security kiosk, the perfect family's dinner table.
Face Godot +Z (Blender -Y), origin on the floor at the footprint centre unless noted.
"""
import math
import random

from lib import *  # noqa: F401,F403
from office import obox

SKIN = M((0.9, 0.82, 0.75), 0.25)


def build(d):
    random.seed(53)

    def display_case(mb):      # a glass counter 1.8 long (X), 1.0 deep, 1.0 high, on a pale base, a shelf inside
        box(mb, (-0.9, -0.5, 0.0), (0.9, 0.5, 0.35), "base", 0.5)
        slab(mb, 0, 0, 0.36, 1.78, 0.98, 0.02, "base")
        for x in (-0.89, 0.89):
            slab(mb, x, 0, 0.68, 0.02, 1.0, 0.64, "glass")
        for y in (-0.49, 0.49):
            slab(mb, 0, y, 0.68, 1.8, 0.02, 0.64, "glass")
        slab(mb, 0, 0, 1.0, 1.8, 1.0, 0.02, "glass")
        slab(mb, 0, 0, 0.66, 1.7, 0.9, 0.015, "glass")
        for x in (-0.9, 0.9):
            for y in (-0.5, 0.5):
                slab(mb, x, y, 0.68, 0.025, 0.025, 0.66, "chrome")
        for k in range(7):     # little things for sale: bottles, compacts
            x = -0.7 + k * 0.23
            if k % 2:
                cyl(mb, (x, -0.1, 0.37), 0.03, 0.12, "item1", 10)
                cyl(mb, (x, -0.1, 0.49), 0.012, 0.03, "chrome", 6)
            else:
                cyl(mb, (x, 0.15, 0.675), 0.04, 0.015, "item2", 14)
    out(d, "display_case", {"base": M((0.95, 0.94, 0.95), 0.3), "glass": M((0.85, 0.92, 0.95), 0.05, 0, 0, 0.2, True), "chrome": CHROME,
                            "item1": M((0.85, 0.5, 0.6), 0.2, 0, 0, 0.85), "item2": M((0.2, 0.2, 0.22), 0.3, 0.6)}, display_case)

    def head_stand(mb):        # a wig head on a stem; the face toward +Z, the top of the head at 0.56
        cyl(mb, (0, 0, 0.0), 0.06, 0.012, "black", 12)
        cyl(mb, (0, 0, 0.012), 0.012, 0.2, "black", 8)
        lathe(mb, [(0.0, 0.2), (0.04, 0.2), (0.045, 0.27), (0.075, 0.3), (0.095, 0.38), (0.1, 0.45), (0.09, 0.52), (0.06, 0.555), (0.0, 0.565)],
              16, "skin", center=V((0, 0, 0)))
        sphere(mb, (0, -0.07, 0.4), 0.018, "skin", 5, 8)       # the nose
    out(d, "head_stand", {"black": BLACK, "skin": SKIN}, head_stand)

    def dress_form(mb):        # a headless torso on a turned pole and three feet
        for k in range(3):
            a = k * 2 * math.pi / 3
            rod(mb, (0, 0, 0.12), (math.cos(a) * 0.3, math.sin(a) * 0.3, 0.02), 0.012, "wood", 6)
        cyl(mb, (0, 0, 0.1), 0.018, 1.05, "wood", 8)
        prof = [(0.0, 1.1), (0.12, 1.1), (0.17, 1.18), (0.15, 1.38), (0.13, 1.45), (0.17, 1.58), (0.18, 1.66), (0.14, 1.72), (0.06, 1.76),
                (0.04, 1.82), (0.0, 1.83)]
        n = 18
        rings = []
        for (r, z) in prof:
            rings.append([V((math.cos(k * 2 * math.pi / n) * r * 1.25, math.sin(k * 2 * math.pi / n) * r * 0.8, z)) for k in range(n)])
        mb.loft(rings, "fab", lambda ri, p: [], cap_start=True, cap_end=True)
        cyl(mb, (0, 0, 1.82), 0.025, 0.06, "wood", 8)
    out(d, "dress_form", {"wood": DARKWOOD, "fab": M((0.85, 0.8, 0.7), 0.85)}, dress_form)

    def tall_mirror(mb):       # 1.2 wide, 2.0 high, on the wall (back on y=0), its middle at 1.4 (origin on the floor)
        frame_rect(mb, 0, 1.4, 1.2, 2.0, 0.06, -0.04, 0.0, "frame")
        slab(mb, 0, -0.015, 1.4, 1.1, 0.01, 1.9, "mirror")
    out(d, "tall_mirror", {"frame": M((0.78, 0.68, 0.45), 0.3, 0.8, k="metal"), "mirror": M((0.85, 0.9, 0.95), 0.02, 1.0)}, tall_mirror)

    def shoe_shelf(mb):        # shelving 2.2 long (X), 0.6 deep, 2.0 high, open to +Z; a pair of shoes or a box on each step
        box(mb, (-1.1, 0.2, 0.0), (1.1, 0.3, 2.0), "wood", 0.5)
        for x in (-1.08, 1.08):
            box(mb, (x - 0.02, -0.3, 0.0), (x + 0.02, 0.3, 2.0), "wood", 0.5)
        for k in range(5):
            z = 0.05 + k * 0.45
            box(mb, (-1.06, -0.3, z), (1.06, 0.2, z + 0.03), "wood", 0.5)
            for j in range(4):
                x = -0.8 + j * 0.53
                if (k + j) % 3 == 0:
                    slab(mb, x, -0.02, z + 0.11, 0.32, 0.2, 0.16, random.choice(["box1", "box2"]))
                else:
                    for s in (-1, 1):
                        obox(mb, (x + s * 0.07, -0.05, z + 0.07), (0.045, 0, 0), (0, 0.13, 0), (0, 0, 0.04), random.choice(["shoe1", "shoe2", "shoe3"]))
                        obox(mb, (x + s * 0.07, 0.03, z + 0.12), (0.04, 0, 0), (0, 0.05, 0), (0, 0, 0.05), "shoe1")
    out(d, "shoe_shelf", {"wood": M((0.85, 0.82, 0.78), 0.5, k="wood"), "box1": M((0.85, 0.75, 0.55), 0.7), "box2": M((0.3, 0.3, 0.32), 0.6),
                          "shoe1": M((0.12, 0.1, 0.09), 0.3), "shoe2": M((0.55, 0.3, 0.15), 0.35), "shoe3": M((0.9, 0.9, 0.88), 0.4)}, shoe_shelf)

    def planter_round(mb):     # a concrete drum 1.3 across, 0.7 high, filled with soil
        lathe(mb, [(0.0, 0.0), (0.62, 0.0), (0.65, 0.05), (0.65, 0.66), (0.62, 0.7), (0.56, 0.7), (0.56, 0.62), (0.0, 0.62)], 28, "stone",
              center=V((0, 0, 0)))
        cyl(mb, (0, 0, 0.6), 0.56, 0.03, "soil", 24)
        for k in range(10):
            a = random.uniform(0, 2 * math.pi)
            r = random.uniform(0.1, 0.45)
            sphere(mb, (math.cos(a) * r, math.sin(a) * r, 0.64), random.uniform(0.04, 0.08), "chips", 4, 6, 0.5)
    out(d, "planter_round", {"stone": M((0.32, 0.3, 0.28), 0.85, k="stone"), "soil": M((0.15, 0.1, 0.07), 0.95),
                             "chips": M((0.45, 0.32, 0.2), 0.9)}, planter_round)

    def mall_directory(mb):    # a backlit board 1.2 x 2.2, 0.15 thick, on a foot; the game writes the words
        rounded_box(mb, V((0, 0, 1.15)), (1.2, 0.15, 2.1), 0.03, "case")
        slab(mb, 0, -0.077, 1.25, 1.08, 0.004, 1.6, "panel")
        for k in range(6):
            slab(mb, -0.35, -0.08, 1.85 - k * 0.12, 0.25, 0.002, 0.06, ["c1", "c2", "c3"][k % 3])
        slab(mb, 0, 0, 0.05, 1.3, 0.4, 0.1, "case")
        slab(mb, 0, -0.08, 2.08, 1.0, 0.002, 0.1, "brand")
    out(d, "mall_directory", {"case": M((0.08, 0.08, 0.1), 0.35, 0.5), "panel": M((0.12, 0.13, 0.15), 0.3, 0, 0.4),
                              "c1": M((0.95, 0.4, 0.5), 0.3, 0, 1.2), "c2": M((0.3, 0.7, 0.95), 0.3, 0, 1.2), "c3": M((0.95, 0.8, 0.3), 0.3, 0, 1.2),
                              "brand": M((0.95, 0.9, 0.8), 0.3, 0, 1.5)}, mall_directory)

    def security_kiosk(mb):    # an island desk 3.2 x 2.0, 1.1 high; three monitors on the far side, screens toward -Y (Godot +Z)
        box(mb, (-1.6, -1.0, 0.0), (1.6, 1.0, 1.1), "body", 0.5)
        box(mb, (-1.7, -1.1, 1.1), (1.7, 1.1, 1.15), "top", 0.5)
        for x in (-1.0, 0.0, 1.0):
            slab(mb, x, -1.002, 0.55, 0.9, 0.004, 0.9, "panel")
        for k in range(3):
            x = -0.9 + k * 0.9
            obox(mb, (x, 0.4, 1.45), (0.35, 0, 0), (0, 0.03, 0), (0, 0, 0.23), "monitor")
            slab(mb, x, 0.368, 1.45, 0.62, 0.004, 0.38, "screen")
            cyl(mb, (x, 0.45, 1.15), 0.02, 0.1, "monitor", 6)
            slab(mb, x, 0.45, 1.16, 0.2, 0.15, 0.015, "monitor")
        slab(mb, 0.3, 0.1, 1.16, 0.46, 0.15, 0.02, "monitor")      # a keyboard
        cyl(mb, (-0.5, 0.05, 1.15), 0.04, 0.1, "mug", 10)
    out(d, "security_kiosk", {"body": M((0.12, 0.13, 0.16), 0.4, 0.4), "top": M((0.75, 0.72, 0.68), 0.4, k="wood"),
                              "panel": M((0.16, 0.17, 0.2), 0.4, 0.4), "monitor": M((0.06, 0.06, 0.07), 0.4),
                              "screen": M((0.3, 0.45, 0.4), 0.2, 0, 1.2), "mug": M((0.85, 0.85, 0.82), 0.3)}, security_kiosk)

    def dining_table_long(mb):     # 2.4 long (Godot Z: Blender Y), 1.2 wide, top at 0.78; four places laid, plastic food
        box(mb, (-0.6, -1.2, 0.72), (0.6, 1.2, 0.78), "wood", 0.6)
        for x in (-0.5, 0.5):
            for y in (-1.08, 1.08):
                turned_leg(mb, (x, y, 0.0), 0.72, 0.035, "wood")
        slab(mb, 0, 0, 0.785, 0.5, 2.2, 0.004, "runner")
        for k in range(4):
            y = 0.9 - k * 0.6
            cyl(mb, (0, y, 0.78), 0.14, 0.012, "plate", 24)
            for s in (-1, 1):
                rod(mb, (s * 0.2, y - 0.08, 0.784), (s * 0.2, y + 0.08, 0.784), 0.005, "steel", 4)
            lathe(mb, [(0.0, 0.0), (0.03, 0.0), (0.035, 0.09), (0.032, 0.09), (0.027, 0.005), (0.0, 0.005)], 12, "glass",
                  center=V((0.3, y + 0.12, 0.78)))
            if k < 3:
                sphere(mb, (0.0, y, 0.82), 0.06, "food", 6, 10, 0.6)
                for j in range(3):
                    sphere(mb, (0.05 * math.cos(j * 2.1), y + 0.05 * math.sin(j * 2.1), 0.81), 0.025, "peas", 5, 6)
        cyl(mb, (0.0, 0.0, 0.79), 0.06, 0.25, "vase", 12)
    out(d, "dining_table_long", {"wood": M((0.45, 0.3, 0.2), 0.45, k="wood"), "runner": M((0.75, 0.2, 0.18), 0.8), "plate": CERAMIC,
                                 "steel": CHROME, "glass": M((0.85, 0.9, 0.92), 0.05, 0, 0, 0.3, True), "food": M((0.45, 0.3, 0.15), 0.25),
                                 "peas": M((0.35, 0.6, 0.2), 0.3), "vase": M((0.85, 0.85, 0.8), 0.2, k="ceramic")}, dining_table_long)
