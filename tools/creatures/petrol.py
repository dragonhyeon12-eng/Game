"""BLACKOUT: the petrol station, Mill Road and Larkspur Lane (models/props/*.glb): fuel pumps, the generator, the ice
chest, the shop's shelves, drinks fridges and till, the launderette's folding table, yard lamps, road barriers, the
junction box, a street sign, house 9's workbench, a garden shed and a trampoline.
Face Godot +Z (Blender -Y), origin on the floor at the footprint centre unless noted.
"""
import math
import random

from lib import *  # noqa: F401,F403
from office import obox

PAINT_W = M((0.9, 0.9, 0.88), 0.35)
RED = M((0.82, 0.14, 0.11), 0.4)
GREEN_BOX = M((0.15, 0.3, 0.2), 0.5, 0.3)
PRODUCT = [M((0.85, 0.2, 0.15), 0.4), M((0.95, 0.75, 0.2), 0.4), M((0.2, 0.45, 0.85), 0.4), M((0.3, 0.7, 0.3), 0.4),
           M((0.92, 0.9, 0.85), 0.4), M((0.55, 0.25, 0.6), 0.4)]


def build(d):
    random.seed(37)

    def fuel_pump(mb):         # 0.7 wide, 0.5 deep, 1.55 high; the display and the nozzle on the front (+Z)
        rounded_box(mb, V((0, 0, 0.78)), (0.7, 0.5, 1.4), 0.04, "body")
        slab(mb, 0, 0, 1.5, 0.74, 0.54, 0.1, "red")
        slab(mb, 0, 0, 0.06, 0.72, 0.52, 0.12, "base")
        slab(mb, 0, -0.252, 1.12, 0.5, 0.004, 0.32, "screen")
        for k in range(3):
            slab(mb, -0.1, -0.254, 1.24 - k * 0.1, 0.24, 0.002, 0.06, "digits")
        for k in range(3):
            slab(mb, 0.18 - k * 0.0, -0.255, 0.86 - k * 0.08, 0.06, 0.004, 0.05, ["b1", "b2", "b3"][k])
        slab(mb, -0.2, -0.26, 0.85, 0.16, 0.02, 0.3, "holster")
        rounded_box(mb, V((-0.2, -0.3, 0.86)), (0.06, 0.1, 0.2), 0.015, "nozzle")
        rod(mb, (-0.2, -0.3, 0.98), (-0.2, -0.34, 1.02), 0.012, "nozzle", 6)
        pts = [V((-0.2, -0.3, 0.74)), V((-0.32, -0.42, 0.45)), V((-0.42, -0.35, 0.15)), V((-0.36, -0.1, 0.12)), V((-0.32, 0.0, 0.5))]
        mb.tube(pts, [0.016] * len(pts), 7, "hose", [])
    out(d, "fuel_pump", {"body": PAINT_W, "red": RED, "base": M((0.3, 0.3, 0.31), 0.6), "screen": M((0.05, 0.08, 0.06), 0.2),
                         "digits": M((0.3, 0.95, 0.5), 0.3, 0, 2.0), "b1": M((0.2, 0.7, 0.3), 0.4), "b2": M((0.95, 0.8, 0.2), 0.4),
                         "b3": M((0.85, 0.2, 0.15), 0.4), "holster": BLACK, "nozzle": M((0.15, 0.15, 0.16), 0.4), "hose": RUBBER}, fuel_pump)

    def generator(mb):         # an enclosed diesel set on a skid: 2.2 x 1.2, 1.4 high
        slab(mb, 0, 0, 0.06, 2.3, 1.25, 0.12, "skid")
        rounded_box(mb, V((0, 0, 0.75)), (2.2, 1.2, 1.26), 0.04, "green")
        for s in (-1, 1):
            for k in range(10):
                slab(mb, -0.75 + k * 0.08, s * 0.602, 0.8, 0.05, 0.004, 0.7, "vent")
            slab(mb, 0.55, s * 0.602, 0.75, 0.7, 0.004, 1.0, "door")
            slab(mb, 0.3, s * 0.61, 0.75, 0.04, 0.02, 0.12, "handle")
        cyl(mb, (-0.7, 0.3, 1.38), 0.07, 0.35, "exhaust", 10)
        cyl(mb, (-0.7, 0.3, 1.73), 0.09, 0.03, "exhaust", 10)
        cyl(mb, (0.8, -0.3, 1.38), 0.06, 0.04, "cap", 10)
        slab(mb, 0.55, -0.606, 1.15, 0.3, 0.002, 0.1, "plate")
        slab(mb, 0.55, -0.607, 1.0, 0.08, 0.002, 0.03, "led")
    out(d, "generator", {"skid": M((0.2, 0.2, 0.21), 0.6, 0.5), "green": M((0.3, 0.42, 0.3), 0.5, 0.3), "vent": BLACK,
                         "door": M((0.33, 0.45, 0.33), 0.5, 0.3), "handle": STEEL, "exhaust": M((0.25, 0.22, 0.2), 0.6, 0.6),
                         "cap": M((0.85, 0.7, 0.15), 0.4), "plate": M((0.95, 0.85, 0.2), 0.5), "led": M((0.2, 0.95, 0.3), 0.3, 0, 2.5)}, generator)

    def ice_chest(mb):         # a white chest freezer, 1.2 x 0.7 x 1.0, ICE on the front (the game writes it)
        rounded_box(mb, V((0, 0, 0.5)), (1.2, 0.7, 0.94), 0.05, "white")
        rounded_box(mb, V((0, 0.02, 0.99)), (1.22, 0.72, 0.08), 0.03, "lid")
        slab(mb, 0, -0.36, 0.92, 0.4, 0.03, 0.04, "handle")
        slab(mb, 0, -0.352, 0.5, 0.9, 0.003, 0.35, "blue")
        slab(mb, 0.0, -0.352, 0.12, 1.1, 0.004, 0.06, "grille")
    out(d, "ice_chest", {"white": M((0.92, 0.93, 0.95), 0.35), "lid": M((0.88, 0.9, 0.93), 0.3), "handle": M((0.3, 0.32, 0.35), 0.4),
                         "blue": M((0.6, 0.8, 0.95), 0.4), "grille": M((0.4, 0.42, 0.45), 0.5)}, ice_chest)

    def shop_shelf(mb):        # a gondola 5.0 x 0.7, 1.5 high, stocked on both sides
        slab(mb, 0, 0, 0.75, 4.96, 0.06, 1.5, "metal")
        for x in (-2.48, 2.48):
            slab(mb, x, 0, 0.75, 0.04, 0.7, 1.5, "metal")
        slab(mb, 0, 0, 0.06, 5.0, 0.7, 0.12, "kick")
        for z in (0.15, 0.6, 1.05):
            for s in (-1, 1):
                slab(mb, 0, s * 0.19, z, 4.9, 0.3, 0.02, "metal")
                slab(mb, 0, s * 0.345, z + 0.02, 4.9, 0.01, 0.04, "edge")
                x = -2.4
                while x < 2.35:
                    kind = random.random()
                    mat = random.choice(["p0", "p1", "p2", "p3", "p4", "p5"])
                    if kind < 0.45:            # boxes of something
                        w = random.choice((0.12, 0.16, 0.2))
                        h = random.uniform(0.18, 0.32)
                        for j in range(2):
                            slab(mb, x + w / 2, s * (0.12 + j * 0.13), z + 0.01 + h / 2, w - 0.01, 0.11, h, mat)
                        x += w
                    elif kind < 0.8:           # cans and bottles
                        for j in range(3):
                            cyl(mb, (x + 0.04, s * (0.09 + j * 0.09), z + 0.01), 0.033, random.choice((0.12, 0.2, 0.26)), mat, 6)
                        x += 0.085
                    else:                      # crisps: soft packets
                        slab(mb, x + 0.08, s * 0.15, z + 0.13, 0.15, 0.08, 0.22, mat)
                        x += 0.17
        for s in (-1, 1):
            slab(mb, 0, s * 0.37, 1.47, 1.2, 0.01, 0.12, "sign")
    mats = {"metal": M((0.85, 0.85, 0.85), 0.4, 0.3), "kick": M((0.3, 0.3, 0.32), 0.5), "edge": M((0.85, 0.2, 0.15), 0.4),
            "sign": M((0.95, 0.85, 0.2), 0.4)}
    for i, p in enumerate(PRODUCT):
        mats[f"p{i}"] = p
    out(d, "shop_shelf", mats, shop_shelf)

    def drinks_fridge(mb):     # an upright chiller: 0.7 wide, 0.65 deep, 2.0 high, lit, a glass door, bottles inside
        box(mb, (-0.35, -0.3, 0.0), (0.35, 0.35, 2.0), "case", 0.4)
        slab(mb, 0, -0.29, 1.0, 0.62, 0.01, 1.7, "inside")
        for z in (0.35, 0.75, 1.15, 1.55):
            slab(mb, 0, -0.08, z, 0.6, 0.4, 0.01, "shelf")
            for k in range(5):
                x = -0.24 + k * 0.12
                kind = (k + int(z * 10)) % 3
                cyl(mb, (x, -0.2, z + 0.005), 0.032, 0.24 if kind else 0.16, ["b0", "b1", "b2"][kind], 10)
                if kind:
                    cyl(mb, (x, -0.2, z + 0.245), 0.012, 0.04, ["b0", "b1", "b2"][kind], 6)
        slab(mb, 0, -0.325, 1.0, 0.68, 0.02, 1.86, "frame")
        slab(mb, 0, -0.33, 1.0, 0.6, 0.01, 1.76, "glass")
        rod(mb, (0.28, -0.36, 0.7), (0.28, -0.36, 1.3), 0.012, "handle", 6)
        slab(mb, 0, -0.33, 1.94, 0.66, 0.02, 0.1, "light")
    out(d, "drinks_fridge", {"case": M((0.85, 0.86, 0.88), 0.4), "inside": M((0.9, 0.95, 1.0), 0.4, 0, 0.6), "shelf": CHROME,
                             "b0": M((0.85, 0.15, 0.12), 0.25), "b1": M((0.2, 0.6, 0.25), 0.2, 0, 0, 0.8), "b2": M((0.3, 0.45, 0.9), 0.2, 0, 0, 0.8),
                             "frame": M((0.2, 0.2, 0.22), 0.4, 0.5), "glass": M((0.8, 0.9, 0.95), 0.05, 0, 0, 0.18, True),
                             "handle": CHROME, "light": M((0.95, 0.98, 1.0), 0.3, 0, 2.0)}, drinks_fridge)

    def cash_register(mb):     # on the counter: keys and a little display; the drawer pulled out at the front
        rounded_box(mb, V((0, 0.02, 0.06)), (0.36, 0.3, 0.12), 0.015, "body")
        obox(mb, (0, -0.02, 0.15), (0.16, 0, 0), (0, 0.1, 0.035), (0, -0.015, 0.03), "body")
        for r in range(4):
            for c in range(5):
                obox(mb, (-0.1 + c * 0.05, -0.08 + r * 0.035, 0.137 + r * 0.011), (0.017, 0, 0), (0, 0.012, 0.004), (0, -0.003, 0.008),
                     "key" if c < 4 else "key2")
        slab(mb, 0.0, 0.14, 0.24, 0.22, 0.04, 0.1, "body")
        slab(mb, 0.0, 0.118, 0.245, 0.18, 0.002, 0.05, "display")
        box(mb, (-0.15, -0.36, 0.0), (0.15, -0.12, 0.06), "drawer", 0.2)
        for k in range(4):
            slab(mb, -0.105 + k * 0.07, -0.24, 0.035, 0.06, 0.2, 0.05, "tray")
        for k in range(3):
            slab(mb, -0.105 + k * 0.07, -0.25, 0.062, 0.05, 0.1, 0.004, "note")
    out(d, "cash_register", {"body": M((0.2, 0.2, 0.21), 0.4), "key": M((0.85, 0.85, 0.82), 0.4), "key2": M((0.85, 0.3, 0.25), 0.4),
                             "display": M((0.3, 0.95, 0.6), 0.3, 0, 1.5), "drawer": M((0.25, 0.25, 0.26), 0.4),
                             "tray": M((0.12, 0.12, 0.13), 0.6), "note": M((0.55, 0.6, 0.4), 0.8)}, cash_register)

    def folding_table(mb):     # 2.4 long, 1.0 wide, 0.9 high: a laminate top on steel trestles
        box(mb, (-1.2, -0.5, 0.86), (1.2, 0.5, 0.9), "top", 0.5)
        for x in (-1.0, 1.0):
            for y in (-0.42, 0.42):
                rod(mb, (x, y, 0.0), (x, y, 0.86), 0.016, "leg", 8)
            rod(mb, (x, -0.42, 0.2), (x, 0.42, 0.2), 0.012, "leg", 6)
        rod(mb, (-1.0, 0, 0.2), (1.0, 0, 0.2), 0.012, "leg", 6)
    out(d, "folding_table", {"top": M((0.82, 0.8, 0.74), 0.4), "leg": M((0.55, 0.55, 0.56), 0.4, 0.8)}, folding_table)

    def yard_lamp(mb):         # a garden post 2.5 high; the bulb at 2.6 is the game's
        cyl(mb, (0, 0, 0.0), 0.08, 0.15, "base", 10)
        cyl(mb, (0, 0, 0.15), 0.045, 2.3, "post", 10)
        cone(mb, (0, 0, 2.45), 0.05, 0.2, 0.08, "post", 12)
        cyl(mb, (0, 0, 2.53), 0.2, 0.02, "post", 12)
        for k in range(4):
            a = k * math.pi / 2
            rod(mb, (math.cos(a) * 0.18, math.sin(a) * 0.18, 2.55), (math.cos(a) * 0.05, math.sin(a) * 0.05, 2.78), 0.008, "post", 4)
        cone(mb, (0, 0, 2.76), 0.22, 0.03, 0.12, "post", 12)
    out(d, "yard_lamp", {"base": M((0.2, 0.2, 0.21), 0.6, 0.5), "post": M((0.18, 0.19, 0.2), 0.45, 0.7)}, yard_lamp)

    def road_barrier(mb):      # a 2.2 m plank barrier on A-frame legs, red and white
        for k in range(6):
            x = -1.1 + (k + 0.5) * 2.2 / 6
            slab(mb, x, 0, 0.55, 2.2 / 6, 0.04, 0.25, "red" if k % 2 == 0 else "white")
        for x in (-0.9, 0.9):
            for s in (-1, 1):
                rod(mb, (x, s * 0.3, 0.0), (x, 0.0, 0.7), 0.02, "leg", 6)
            rod(mb, (x, -0.25, 0.08), (x, 0.25, 0.08), 0.012, "leg", 5)
        for x in (-1.0, 1.0):
            cyl(mb, (x, 0.0, 0.7), 0.05, 0.05, "lamp", 10)
    out(d, "road_barrier", {"red": M((0.85, 0.15, 0.12), 0.4), "white": M((0.92, 0.92, 0.9), 0.4), "leg": M((0.3, 0.3, 0.31), 0.5, 0.6),
                            "lamp": M((1.0, 0.6, 0.1), 0.3, 0, 1.2)}, road_barrier)

    def junction_box(mb):      # a green feeder pillar, 1.2 x 0.6 x 1.6; the danger sign goes on the front
        box(mb, (-0.6, -0.3, 0.0), (0.6, 0.3, 1.5), "green", 0.5)
        obox(mb, (0, 0, 1.55), (0.63, 0, 0), (0, 0.33, 0), (0, 0, 0.05), "green")
        slab(mb, 0, 0, 0.04, 1.24, 0.64, 0.08, "plinth")
        for x in (-0.3, 0.3):
            slab(mb, x, -0.302, 0.75, 0.56, 0.004, 1.3, "door")
            cyl(mb, (x + (0.2 if x < 0 else -0.2), -0.31, 0.8), 0.02, 0.015, "lock", 8, "y")
        for k in range(6):
            slab(mb, 0, 0.302, 1.2 + k * 0.03, 0.8, 0.004, 0.012, "vent")
        slab(mb, 0, -0.305, 1.15, 0.5, 0.002, 0.32, "sign")
    out(d, "junction_box", {"green": GREEN_BOX, "plinth": CONCRETE, "door": M((0.17, 0.33, 0.22), 0.5, 0.3), "lock": STEEL,
                            "vent": BLACK, "sign": M((0.95, 0.85, 0.2), 0.5)}, junction_box)

    def street_sign(mb):       # a 1.6 x 0.3 name plate on two legs, its middle at 2.3 (the game writes the name)
        slab(mb, 0, 0, 2.3, 1.6, 0.03, 0.3, "plate")
        frame_rect(mb, 0, 2.3, 1.6, 0.3, 0.02, -0.018, 0.018, "white")
        for x in (-0.7, 0.7):
            cyl(mb, (x, 0.03, 0.0), 0.03, 2.45, "post", 10)
    out(d, "street_sign", {"plate": M((0.1, 0.3, 0.15), 0.5), "white": M((0.9, 0.9, 0.88), 0.4), "post": M((0.4, 0.4, 0.42), 0.5, 0.6)}, street_sign)

    def workbench(mb):         # 3.0 x 0.8, 0.9 high; a vice, drawers, tools on it
        box(mb, (-1.5, -0.4, 0.84), (1.5, 0.4, 0.9), "top", 0.5)
        for x in (-1.4, 1.4):
            for y in (-0.33, 0.33):
                box(mb, (x - 0.04, y - 0.04, 0.0), (x + 0.04, y + 0.04, 0.84), "frame", 0.3)
        box(mb, (-1.45, -0.36, 0.15), (1.45, 0.36, 0.18), "frame", 0.5)
        box(mb, (0.4, -0.38, 0.5), (1.3, 0.38, 0.84), "frame", 0.5)
        for k in range(2):
            slab(mb, 0.85, -0.385, 0.6 + k * 0.15, 0.85, 0.004, 0.13, "drawer")
            slab(mb, 0.85, -0.39, 0.6 + k * 0.15, 0.15, 0.01, 0.02, "steel")
        box(mb, (-1.3, -0.45, 0.9), (-1.0, -0.3, 1.0), "vice", 0.2)
        rod(mb, (-1.15, -0.48, 0.95), (-1.15, -0.62, 0.95), 0.012, "steel", 6)
        rod(mb, (-1.22, -0.62, 0.95), (-1.08, -0.62, 0.95), 0.008, "steel", 5)
        for k in range(3):     # trays of developer, stop, fix: a darkroom bench
            box(mb, (-0.6 + k * 0.42, -0.2, 0.9), (-0.25 + k * 0.42, 0.25, 0.95), "tray", 0.2)
            slab(mb, -0.425 + k * 0.42, 0.025, 0.94, 0.3, 0.4, 0.004, "liquid")
    out(d, "workbench", {"top": M((0.45, 0.36, 0.26), 0.7, k="wood"), "frame": M((0.38, 0.3, 0.22), 0.7, k="wood"),
                         "drawer": M((0.42, 0.33, 0.24), 0.7, k="wood"), "steel": STEEL, "vice": M((0.25, 0.3, 0.45), 0.5, 0.6),
                         "tray": M((0.85, 0.85, 0.82), 0.3), "liquid": M((0.3, 0.25, 0.15), 0.1)}, workbench)

    def garden_shed(mb):       # 2.2 x 3.0, 2.2 to the ridge; boards, a felt roof, a door and a window
        W, D, H = 2.2, 3.0, 1.9
        for k in range(int(H / 0.14)):
            z = k * 0.14
            for s in (-1, 1):
                box(mb, (-W / 2, s * D / 2 - 0.02 - (0.0 if s > 0 else 0.0), z), (W / 2, s * D / 2 + 0.02, z + 0.15), "board", 0.5)
                box(mb, (s * W / 2 - 0.02, -D / 2, z), (s * W / 2 + 0.02, D / 2, z + 0.15), "board", 0.5)
        for s in (-1, 1):       # the gables
            for k in range(5):
                z = H + k * 0.06
                w = W / 2 - k * 0.2
                box(mb, (-w, s * D / 2 - 0.02, z), (w, s * D / 2 + 0.02, z + 0.07), "board", 0.5)
        for s in (-1, 1):
            obox(mb, (s * 0.58, 0, H + 0.17), (0.66 * math.cos(math.radians(16)), 0, -s * 0.66 * math.sin(math.radians(16)) * 0),
                 (0, D / 2 + 0.1, 0), (0, 0, 0.02), "felt")
        slab(mb, 0, -D / 2 - 0.025, 0.9, 0.8, 0.02, 1.8, "door")
        for z in (0.3, 0.9, 1.5):
            slab(mb, 0, -D / 2 - 0.04, z, 0.7, 0.02, 0.08, "door")
        slab(mb, 0.25, -D / 2 - 0.045, 0.95, 0.12, 0.01, 0.03, "steel")
        slab(mb, W / 2 + 0.025, 0.6, 1.2, 0.02, 0.8, 0.5, "glass")
    out(d, "garden_shed", {"board": M((0.38, 0.3, 0.22), 0.8, k="wood"), "felt": M((0.12, 0.12, 0.13), 0.9), "door": M((0.33, 0.27, 0.2), 0.8, k="wood"),
                           "steel": RUST, "glass": M((0.1, 0.12, 0.14), 0.1)}, garden_shed)

    def trampoline(mb):        # 3.2 across, the mat at 0.45, springs and a padded rim
        cyl(mb, (0, 0, 0.44), 1.42, 0.01, "mat", 32)
        torus(mb, (0, 0, 0.45), 1.6, 0.05, "pad", 36, 8)
        for k in range(48):
            a = k * 2 * math.pi / 48
            rod(mb, (math.cos(a) * 1.42, math.sin(a) * 1.42, 0.445), (math.cos(a) * 1.58, math.sin(a) * 1.58, 0.45), 0.006, "steel", 4)
        for k in range(6):
            a = k * 2 * math.pi / 6
            mb.tube([V((math.cos(a) * 1.58, math.sin(a) * 1.58, 0.43)), V((math.cos(a) * 1.65, math.sin(a) * 1.65, 0.2)),
                     V((math.cos(a) * 1.62, math.sin(a) * 1.62, 0.0))], [0.025] * 3, 8, "steel", [])
    out(d, "trampoline", {"mat": M((0.05, 0.05, 0.06), 0.9), "pad": M((0.15, 0.4, 0.7), 0.6), "steel": M((0.6, 0.6, 0.62), 0.4, 0.7)}, trampoline)
