"""ABOVE: the hotel's sixty-first floor and its roof, and the rooftops beyond (models/props/*.glb): wall sconces, the
DO NOT DISTURB hanger, the room-service tray, the ice machine, the lift doors, a hall console, water tanks, the
air-conditioning, bar tables, two drinks, the festoon poles, a satellite dish, the building site's mixer and pallets.
Face Godot +Z (Blender -Y), origin on the floor at the footprint centre unless noted.
"""
import math
import random

import mathutils

from lib import *  # noqa: F401,F403
from office import obox

BRASS_DARK = M((0.62, 0.48, 0.25), 0.35, 0.9, k="metal")
SHADE = M((1.0, 0.86, 0.62), 0.6, 0.0, 1.6)
GALV = M((0.6, 0.62, 0.63), 0.45, 0.8, k="metal")


def build(d):
    random.seed(61)

    def wall_sconce(mb):       # on a wall: back on y=0, its middle at the origin; a brass arm, a lit shade
        cyl(mb, (0, 0.0, -0.06), 0.045, 0.012, "brass", 16, "y")
        mb.tube([V((0, -0.01, -0.06)), V((0, -0.06, -0.06)), V((0, -0.09, -0.02))], [0.009] * 3, 8, "brass", [])
        lathe(mb, [(0.0, -0.02), (0.06, -0.02), (0.085, 0.12), (0.06, 0.12), (0.045, 0.0), (0.0, 0.0)], 18, "shade",
              center=V((0, -0.09, -0.02)))
        torus(mb, (0, -0.09, -0.02), 0.06, 0.004, "brass", 18, 4)
        torus(mb, (0, -0.09, 0.1), 0.085, 0.004, "brass", 18, 4)
    out(d, "wall_sconce", {"brass": BRASS_DARK, "shade": SHADE}, wall_sconce)

    def dnd_hanger(mb):        # hung on a door handle: centred, faces Godot +Z
        slab(mb, 0, 0, -0.06, 0.09, 0.004, 0.2, "red")
        torus(mb, (0, 0, 0.06), 0.032, 0.006, "red", 16, 4, "y")
        slab(mb, 0, -0.0025, -0.03, 0.07, 0.001, 0.012, "white")
        slab(mb, 0, -0.0025, -0.06, 0.07, 0.001, 0.012, "white")
        slab(mb, 0, -0.0025, -0.09, 0.05, 0.001, 0.01, "white")
    out(d, "dnd_hanger", {"red": M((0.82, 0.12, 0.1), 0.5), "white": M((0.95, 0.93, 0.88), 0.6)}, dnd_hanger)

    def room_service_tray(mb):     # on the carpet: a tray, a cloche, a plate with a slice of cake and one candle
        rounded_box(mb, V((0, 0, 0.015)), (0.5, 0.36, 0.03), 0.012, "steel")
        lathe(mb, [(0.0, 0.0), (0.13, 0.0), (0.135, 0.01), (0.125, 0.06), (0.09, 0.1), (0.04, 0.12), (0.0, 0.122)], 24, "chrome",
              center=V((-0.09, 0.02, 0.03)))
        sphere(mb, (-0.09, 0.02, 0.165), 0.014, "chrome", 6, 10)
        cyl(mb, (0.12, -0.02, 0.03), 0.1, 0.01, "plate", 24)
        # the slice: a wedge of sponge, white icing, a stripe of jam
        a0, a1 = -0.4, 0.4
        pts = [V((0.12, -0.02, 0.04))] + [V((0.12 + math.cos(a) * 0.075, -0.02 + math.sin(a) * 0.075, 0.04)) for a in (a0, (a0 + a1) / 2, a1)]
        for z0, z1, mat in ((0.04, 0.07, "sponge"), (0.07, 0.075, "jam"), (0.075, 0.1, "sponge"), (0.1, 0.11, "icing")):
            ring_lo = [V((p.x, p.y, z0)) for p in pts]
            ring_hi = [V((p.x, p.y, z1)) for p in pts]
            mb.loft([ring_lo, ring_hi], mat, lambda ri, p: [], cap_start=True, cap_end=True, smooth=False)
        cyl(mb, (0.15, -0.02, 0.11), 0.004, 0.05, "candle", 6)
        rod(mb, (0.15, -0.02, 0.16), (0.15, -0.02, 0.168), 0.0008, "wick", 3)
        slab(mb, -0.02, 0.13, 0.035, 0.14, 0.08, 0.01, "napkin")
        rod(mb, (0.2, 0.12, 0.034), (0.03, 0.15, 0.034), 0.004, "chrome", 5)
    out(d, "room_service_tray", {"steel": M((0.72, 0.73, 0.75), 0.3, 0.85, k="metal"), "chrome": CHROME, "plate": CERAMIC,
                                 "sponge": M((0.85, 0.68, 0.42), 0.8), "jam": M((0.6, 0.08, 0.12), 0.4), "icing": M((0.97, 0.95, 0.92), 0.5),
                                 "candle": M((0.55, 0.75, 0.95), 0.5), "wick": BLACK, "napkin": M((0.95, 0.95, 0.93), 0.9)}, room_service_tray)

    def ice_machine(mb):       # 0.9 wide, 0.7 deep, 1.4 high; the bin door and the scoop at the front
        rounded_box(mb, V((0, 0, 0.7)), (0.9, 0.7, 1.4), 0.03, "steel")
        slab(mb, 0, -0.352, 0.45, 0.7, 0.004, 0.45, "door")
        slab(mb, 0, -0.36, 0.7, 0.4, 0.02, 0.03, "handle")
        for k in range(12):
            slab(mb, 0, -0.352, 0.95 + k * 0.03, 0.7, 0.004, 0.012, "vent")
        slab(mb, 0.3, -0.353, 1.32, 0.18, 0.003, 0.06, "label")
        cyl(mb, (0.34, -0.355, 1.32), 0.008, 0.004, "led", 8, "y")
        for x in (-0.38, 0.38):
            for y in (-0.28, 0.28):
                cyl(mb, (x, y, -0.03), 0.025, 0.04, "foot", 8)
    out(d, "ice_machine", {"steel": M((0.8, 0.81, 0.82), 0.3, 0.85, k="metal"), "door": M((0.72, 0.73, 0.75), 0.35, 0.8),
                           "handle": BLACK, "vent": M((0.3, 0.3, 0.31), 0.5), "label": M((0.2, 0.35, 0.6), 0.5),
                           "led": M((0.3, 0.9, 0.4), 0.3, 0, 2.5), "foot": RUBBER}, ice_machine)

    def hotel_lift_doors(mb):  # on a wall: back on y=0; two brass leaves 1.08 each, a frame, the indicator above
        for s in (-1, 1):
            slab(mb, s * 0.55, -0.02, 1.15, 1.08, 0.04, 2.3, "leaf")
            frame_rect(mb, s * 0.55, 1.15, 0.9, 2.0, 0.015, -0.045, -0.04, "trim")
        frame_rect(mb, 0, 1.2, 2.3, 2.4, 0.08, -0.06, 0.0, "frame")
        slab(mb, 0, -0.03, 2.5, 0.5, 0.06, 0.16, "frame")
        slab(mb, 0, -0.061, 2.5, 0.4, 0.002, 0.1, "dial")
        for k in range(7):
            a = math.pi * (0.15 + 0.7 * k / 6)
            slab(mb, -math.cos(a) * 0.14, -0.063, 2.47 + math.sin(a) * 0.05, 0.004, 0.001, 0.01, "trim")
        rod(mb, (0, -0.064, 2.46), (0.1, -0.064, 2.5), 0.003, "black", 4)
        slab(mb, 1.3, -0.02, 1.05, 0.12, 0.04, 0.22, "frame")
        cyl(mb, (1.3, -0.04, 1.08), 0.018, 0.012, "button", 12, "y")
        cyl(mb, (1.3, -0.04, 1.0), 0.018, 0.012, "button", 12, "y")
    out(d, "hotel_lift_doors", {"leaf": M((0.62, 0.52, 0.36), 0.3, 0.9, k="metal"), "trim": BRASS_DARK, "frame": M((0.4, 0.33, 0.24), 0.35, 0.8),
                                "dial": M((0.95, 0.9, 0.78), 0.5), "black": BLACK, "button": M((1.0, 0.85, 0.6), 0.3, 0, 1.5)}, hotel_lift_doors)

    def hall_console(mb):      # 1.6 long (X), 0.45 deep, 0.8 high; turned legs and a drawer
        box(mb, (-0.8, -0.225, 0.76), (0.8, 0.225, 0.8), "wood", 0.6)
        box(mb, (-0.74, -0.19, 0.62), (0.74, 0.19, 0.76), "wood", 0.6)
        for x in (-0.7, 0.7):
            for y in (-0.17, 0.17):
                turned_leg(mb, (x, y, 0.0), 0.62, 0.028, "wood")
        for x in (-0.36, 0.36):
            slab(mb, x, -0.191, 0.69, 0.6, 0.004, 0.1, "front")
            sphere(mb, (x, -0.2, 0.69), 0.012, "brass", 5, 8)
        box(mb, (-0.7, -0.17, 0.12), (0.7, 0.17, 0.14), "wood", 0.6)
    out(d, "hall_console", {"wood": M((0.35, 0.22, 0.14), 0.4, k="wood"), "front": M((0.32, 0.2, 0.12), 0.45, k="wood"), "brass": BRASS}, hall_console)

    def water_tank(mb):        # a round tank on four legs, a conical lid, a ladder; 2.2 across, 4.2 high
        for x in (-0.8, 0.8):
            for y in (-0.8, 0.8):
                rod(mb, (x, y, 0.0), (x * 0.9, y * 0.9, 1.42), 0.06, "leg", 8)
        for k in range(4):
            a, b = [(-0.8, -0.8), (0.8, -0.8), (0.8, 0.8), (-0.8, 0.8)][k], [(-0.8, -0.8), (0.8, -0.8), (0.8, 0.8), (-0.8, 0.8)][(k + 1) % 4]
            rod(mb, (a[0], a[1], 0.15), (b[0] * 0.9, b[1] * 0.9, 1.3), 0.02, "leg", 6)
        slab(mb, 0, 0, 1.43, 2.0, 2.0, 0.06, "leg")
        cyl(mb, (0, 0, 1.46), 1.1, 2.1, "tank", 32)
        for z in (1.6, 2.2, 2.8, 3.4):
            torus(mb, (0, 0, z), 1.11, 0.025, "band", 32, 4)
        cone(mb, (0, 0, 3.56), 1.2, 0.05, 0.6, "lid", 32)
        cyl(mb, (0, 0, 4.14), 0.1, 0.08, "lid", 10)
        for x in (-0.2, 0.2):
            rod(mb, (x, -1.14, 0.0), (x, -1.14, 3.6), 0.018, "leg", 6)
        for k in range(12):
            rod(mb, (-0.2, -1.14, 0.3 * k + 0.25), (0.2, -1.14, 0.3 * k + 0.25), 0.012, "leg", 5)
    out(d, "water_tank", {"leg": M((0.3, 0.3, 0.31), 0.6, 0.6), "tank": GALV, "band": M((0.45, 0.46, 0.47), 0.5, 0.8),
                          "lid": M((0.47, 0.48, 0.5), 0.5, 0.7)}, water_tank)

    def water_tank_wood(mb):   # the old rooftop kind: staves and hoops
        for x in (-0.8, 0.8):
            for y in (-0.8, 0.8):
                rod(mb, (x, y, 0.0), (x * 0.9, y * 0.9, 1.42), 0.07, "leg", 8)
        slab(mb, 0, 0, 1.43, 2.0, 2.0, 0.08, "deck")
        n = 28
        for k in range(n):
            a = k * 2 * math.pi / n
            c = V((math.cos(a) * 1.08, math.sin(a) * 1.08, 2.51))
            t = V((-math.sin(a), math.cos(a), 0))
            r = V((math.cos(a), math.sin(a), 0))
            obox(mb, c, t * 0.124, r * 0.04, (0, 0, 1.05), "stave" if k % 3 else "stave2")
        for z in (1.7, 2.4, 3.1, 3.45):
            torus(mb, (0, 0, z), 1.13, 0.018, "hoop", 32, 4)
        cone(mb, (0, 0, 3.56), 1.22, 0.05, 0.6, "lid", 28)
    out(d, "water_tank_wood", {"leg": M((0.25, 0.24, 0.23), 0.7, 0.4), "deck": M((0.3, 0.25, 0.2), 0.8, k="wood"),
                               "stave": M((0.42, 0.33, 0.26), 0.8, k="wood"), "stave2": M((0.38, 0.3, 0.23), 0.8, k="wood"),
                               "hoop": RUST, "lid": M((0.3, 0.25, 0.2), 0.8, k="wood")}, water_tank_wood)

    def ac_unit(mb):           # a rooftop condenser: 1.6 x 1.3 x 1.2, a fan grille on top, louvres down the sides
        rounded_box(mb, V((0, 0, 0.62)), (1.6, 1.3, 1.1), 0.03, "case")
        for s in (-1, 1):
            for k in range(14):
                slab(mb, -0.6 + k * 0.092, s * 0.652, 0.6, 0.05, 0.004, 0.85, "louvre")
        cyl(mb, (0, 0, 1.17), 0.46, 0.05, "grille", 28)
        for k in range(8):
            torus(mb, (0, 0, 1.225), 0.06 + k * 0.05, 0.004, "wire", 28, 3)
        for k in range(4):
            a = k * math.pi / 2
            rod(mb, (0, 0, 1.225), (math.cos(a) * 0.45, math.sin(a) * 0.45, 1.225), 0.005, "wire", 4)
        for k in range(5):
            a = k * 2 * math.pi / 5
            obox(mb, (math.cos(a) * 0.2, math.sin(a) * 0.2, 1.19), (math.cos(a) * 0.18, math.sin(a) * 0.18, 0.0),
               (-math.sin(a) * 0.06, math.cos(a) * 0.06, 0.02), (0, 0, 0.004), "blade")
        for x in (-0.65, 0.65):
            slab(mb, x, 0, 0.04, 0.1, 1.4, 0.08, "rail")
        rod(mb, (0.8, 0.3, 0.3), (0.95, 0.3, 0.3), 0.025, "pipe", 8)
        rod(mb, (0.95, 0.3, 0.3), (0.95, 0.3, 0.0), 0.025, "pipe", 8)
    out(d, "ac_unit", {"case": M((0.66, 0.67, 0.68), 0.45, 0.4), "louvre": M((0.5, 0.51, 0.52), 0.5, 0.5), "grille": BLACK,
                       "wire": M((0.4, 0.4, 0.41), 0.4, 0.7), "blade": M((0.25, 0.25, 0.26), 0.4), "rail": M((0.3, 0.3, 0.31), 0.6, 0.5),
                       "pipe": M((0.7, 0.45, 0.3), 0.35, 0.9)}, ac_unit)

    def bar_table(mb):         # a round bistro table, top at 0.74
        cyl(mb, (0, 0, 0.72), 0.4, 0.035, "top", 28)
        torus(mb, (0, 0, 0.737), 0.4, 0.012, "rim", 28, 5)
        cyl(mb, (0, 0, 0.02), 0.035, 0.7, "steel", 10)
        cyl(mb, (0, 0, 0.0), 0.24, 0.025, "base", 24)
    out(d, "bar_table", {"top": M((0.88, 0.87, 0.84), 0.25, k="marble"), "rim": CHROME, "steel": M((0.25, 0.25, 0.26), 0.4, 0.8),
                         "base": M((0.2, 0.2, 0.21), 0.5, 0.7)}, bar_table)

    def two_drinks(mb):        # two tumblers, orange, ice in them; the origin between them on the table
        for (x, y) in ((-0.12, -0.05), (0.12, 0.1)):
            lathe(mb, [(0.0, 0.0), (0.033, 0.0), (0.036, 0.13), (0.031, 0.13), (0.029, 0.006), (0.0, 0.006)], 16, "glass", center=V((x, y, 0.0)))
            cyl(mb, (x, y, 0.006), 0.029, 0.07, "drink", 16)
            for k in range(3):
                rounded_box(mb, V((x + 0.01 * (k - 1), y + 0.008 * (k % 2), 0.08 + k * 0.012)), (0.02, 0.02, 0.018), 0.004, "ice")
            rod(mb, (x + 0.01, y, 0.04), (x + 0.03, y - 0.01, 0.17), 0.003, "straw", 5)
        slab(mb, 0.0, 0.25, 0.002, 0.1, 0.1, 0.004, "coaster")
    out(d, "two_drinks", {"glass": M((0.85, 0.9, 0.92), 0.05, 0.0, 0.0, 0.3, True), "drink": M((0.9, 0.45, 0.15), 0.1, 0, 0, 0.85),
                          "ice": M((0.9, 0.95, 1.0), 0.05, 0, 0, 0.6), "straw": M((0.9, 0.2, 0.25), 0.4), "coaster": M((0.7, 0.6, 0.45), 0.9)}, two_drinks)

    def festoon_pole(mb):      # 2.8 high, a weighted base, a hook at the top for the bulb string
        cyl(mb, (0, 0, 0.0), 0.2, 0.08, "base", 18)
        cyl(mb, (0, 0, 0.08), 0.03, 2.7, "pole", 10)
        mb.tube([V((0, 0, 2.75)), V((0, 0, 2.82)), V((0.06, 0, 2.84)), V((0.08, 0, 2.78))], [0.008] * 4, 6, "pole", [])
    out(d, "festoon_pole", {"base": M((0.2, 0.2, 0.21), 0.6, 0.5), "pole": M((0.25, 0.25, 0.26), 0.45, 0.7)}, festoon_pole)

    def satellite_dish(mb):    # a dish on a stand, tipped at the sky; 1.3 across
        cyl(mb, (0, 0, 0.0), 0.06, 1.0, "pole", 10)
        cyl(mb, (0, 0, 0.0), 0.25, 0.03, "pole", 12)
        c = V((0, -0.1, 1.25))
        # the dish: a shallow lathed bowl, turned to face up and toward Godot +Z
        n = 24
        rings = []
        for j in range(6):
            r = 0.65 * j / 5.0
            zz = 0.12 * (j / 5.0) ** 2
            ring = []
            for k in range(n):
                a = k * 2 * math.pi / n
                p = V((math.cos(a) * r, math.sin(a) * r, zz))
                p.rotate(mathutils.Euler((math.radians(-55), 0, 0)))
                ring.append(c + p)
            rings.append(ring)
        mb.loft(rings[1:], "dish", lambda ri, p: [], cap_start=True)
        tip = c + V((0, -0.58, 0.48))
        for k in range(3):
            a = k * 2 * math.pi / 3
            base = c + V((math.cos(a) * 0.5, math.sin(a) * 0.3, math.sin(a) * 0.35))
            rod(mb, base, tip, 0.008, "pole", 5)
        sphere(mb, tip, 0.04, "lnb", 6, 8)
        rod(mb, (0, 0, 1.0), c, 0.04, "pole", 8)
    out(d, "satellite_dish", {"pole": M((0.4, 0.4, 0.41), 0.5, 0.7), "dish": M((0.82, 0.82, 0.8), 0.45, 0.2), "lnb": BLACK}, satellite_dish)

    def cement_mixer(mb):      # a drum mixer on its frame and wheels, the drum tilted
        for y in (-0.45, 0.45):
            rod(mb, (-0.6, y, 0.35), (0.6, y, 0.35), 0.03, "frame", 6)
            cyl(mb, (0.55, y, 0.25), 0.25, 0.08, "tyre", 16, "y")
        rod(mb, (-0.6, 0, 0.35), (-1.0, 0, 0.3), 0.03, "frame", 6)
        rod(mb, (-0.6, -0.45, 0.35), (-0.6, -0.45, 0.0), 0.03, "frame", 6)
        rod(mb, (-0.6, 0.45, 0.35), (-0.6, 0.45, 0.0), 0.03, "frame", 6)
        rod(mb, (0, -0.45, 0.35), (0, -0.45, 1.0), 0.03, "frame", 6)
        rod(mb, (0, 0.45, 0.35), (0, 0.45, 1.0), 0.03, "frame", 6)
        rot = mathutils.Euler((0, math.radians(-35), 0))
        prof = [(0.0, -0.45), (0.3, -0.45), (0.5, -0.15), (0.5, 0.15), (0.32, 0.45), (0.25, 0.5), (0.2, 0.5)]
        n = 22
        rings = []
        for (r, z) in prof:
            ring = []
            for k in range(n):
                a = k * 2 * math.pi / n
                p = V((math.cos(a) * r, math.sin(a) * r, z))
                p.rotate(rot)
                ring.append(V((0, 0, 1.0)) + p)
            rings.append(ring)
        mb.loft(rings, "drum", lambda ri, p: [], cap_start=True)
        box(mb, (-0.5, -0.2, 0.4), (-0.15, 0.2, 0.75), "motor", 0.3)
    out(d, "cement_mixer", {"frame": M((0.25, 0.25, 0.26), 0.6, 0.5), "tyre": RUBBER, "drum": M((0.85, 0.55, 0.15), 0.45, 0.3),
                            "motor": M((0.3, 0.35, 0.32), 0.5, 0.4)}, cement_mixer)

    def pallet_stack(mb):      # three pallets of timber under a strap; 3.0 x 1.2, 0.8 high
        for k in range(2):
            z = k * 0.4
            for y in (-0.5, 0.0, 0.5):
                box(mb, (-1.5, y - 0.05, z), (1.5, y + 0.05, z + 0.1), "pallet", 0.5)
            for x in (-1.4, -0.7, 0.0, 0.7, 1.4):
                box(mb, (x - 0.05, -0.6, z + 0.1), (x + 0.05, 0.6, z + 0.12), "pallet", 0.5)
            for j in range(7):
                y = -0.55 + j * 0.183
                box(mb, (-1.45, y - 0.085, z + 0.12), (1.45, y + 0.085, z + 0.4), "plank" if j % 2 else "plank2", 0.4)
        for x in (-0.9, 0.9):
            slab(mb, x, 0, 0.4, 0.05, 1.22, 0.81, "strap")
    out(d, "pallet_stack", {"pallet": M((0.55, 0.45, 0.3), 0.85, k="wood"), "plank": M((0.72, 0.58, 0.38), 0.8, k="wood"),
                            "plank2": M((0.68, 0.54, 0.35), 0.8, k="wood"), "strap": M((0.15, 0.3, 0.6), 0.5)}, pallet_stack)
