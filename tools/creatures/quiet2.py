"""THE QUIET's way in (models/props/*.glb): the ambulance (back doors open, nobody in it), the bay's bollards, the
chapel's pews, altar and candles, the café's coffee machine.
Face Godot +Z (Blender -Y), origin on the floor at the footprint centre unless noted.
"""
import math

from lib import *  # noqa: F401,F403
from office import obox, wedge

YELLOW = M((0.95, 0.85, 0.1), 0.35, 0, 0.15)
GREEN = M((0.1, 0.55, 0.3), 0.35)
BODY = M((0.95, 0.95, 0.92), 0.3, 0.15)


def build(d):
    def ambulance(mb):         # the front toward Godot -Z (Blender +Y); the back doors standing open at the rear
        box(mb, (-1.15, -2.8, 0.55), (1.15, 1.6, 2.7), "body", 0.5)
        box(mb, (-1.1, 1.6, 0.55), (1.1, 2.6, 1.55), "body", 0.5)
        box(mb, (-0.95, -2.7, 0.22), (0.95, 2.6, 0.56), "chassis", 0.05)
        wedge(mb, -1.08, 1.08, (2.6, 1.55), (1.6, 2.2), "glass", "body")
        box(mb, (-1.1, 2.6, 0.35), (1.1, 3.1, 1.05), "body", 0.5)
        slab(mb, 0, 3.11, 0.75, 1.7, 0.02, 0.3, "grille")
        for x in (-0.8, 0.8):
            slab(mb, x, 3.11, 0.92, 0.3, 0.02, 0.12, "lamp")
        slab(mb, 0, 3.13, 0.4, 2.15, 0.06, 0.18, "bumper")
        for s in (-1, 1):
            slab(mb, s * 1.11, 2.1, 1.25, 0.01, 0.8, 0.45, "glass")
            for k in range(8):           # the battenburg squares down each side
                y = -2.55 + k * 0.55
                slab(mb, s * 1.152, y, 0.85, 0.004, 0.55, 0.28, "yellow" if k % 2 == 0 else "green")
                slab(mb, s * 1.152, y, 1.13, 0.004, 0.55, 0.28, "green" if k % 2 == 0 else "yellow")
            slab(mb, s * 1.152, -0.6, 2.2, 0.004, 1.8, 0.2, "red")
        for (x, y) in ((-1.0, 2.0), (1.0, 2.0), (-1.0, -1.8), (1.0, -1.8)):
            cyl(mb, (-1.13 if x < 0 else 0.96, y, 0.38), 0.38, 0.17, "tyre", 18, "x")
            cyl(mb, (-1.14 if x < 0 else 1.12, y, 0.38), 0.22, 0.02, "hub", 14, "x")
        box(mb, (-0.75, 1.0, 2.7), (0.75, 1.8, 2.78), "bar", 0.2)          # the light bar (the beacons are the game's)
        # the back: open, dark inside, the doors swung wide
        slab(mb, 0, -2.801, 1.6, 2.0, 0.004, 1.9, "dark")
        for s in (-1, 1):
            hinge = V((s * 1.15, -2.8, 0.0))
            obox(mb, hinge + V((s * 0.08, -0.5, 1.6)), (0.03, 0, 0), (0, 0.5, 0), (0, 0, 0.95), "body")
            for k in range(4):
                slab(mb, s * 1.263, -3.0 - k * 0.2, 1.9, 0.004, 0.2, 0.4, "yellow" if k % 2 == 0 else "green")
        slab(mb, 0, -2.95, 0.3, 1.6, 0.3, 0.05, "step")
    out(d, "ambulance", {"body": BODY, "glass": M((0.08, 0.1, 0.12), 0.08), "grille": BLACK, "lamp": M((0.95, 0.95, 0.85), 0.2),
                         "bumper": M((0.3, 0.3, 0.31), 0.5, 0.4), "yellow": YELLOW, "green": GREEN, "red": M((0.85, 0.12, 0.1), 0.4),
                         "tyre": RUBBER, "hub": STEEL, "bar": M((0.15, 0.2, 0.5), 0.3, 0.3), "dark": M((0.03, 0.03, 0.035), 0.9),
                         "step": M((0.4, 0.41, 0.42), 0.5, 0.7), "chassis": M((0.06, 0.06, 0.065), 0.8)}, ambulance)

    def bollard(mb):           # a steel bollard 1.0 high, a reflective band near the top
        cyl(mb, (0, 0, 0.0), 0.06, 0.95, "steel", 12)
        lathe(mb, [(0.06, 0.95), (0.065, 0.97), (0.0, 1.01)], 12, "steel", center=V((0, 0, 0)))
        cyl(mb, (0, 0, 0.78), 0.062, 0.08, "band", 12)
    out(d, "bollard", {"steel": M((0.55, 0.57, 0.6), 0.35, 0.85, k="metal"), "band": M((0.95, 0.8, 0.2), 0.3, 0, 0.3)}, bollard)

    def pew(mb):               # 3.0 long; the seat at 0.48, the back behind it (Godot -Z)
        L = 1.5
        box(mb, (-L, -0.22, 0.44), (L, 0.24, 0.5), "wood", 0.5)
        obox(mb, (0, 0.27, 0.85), (L, 0, 0), (0, 0.03, 0.0), (0, 0.06, 0.38), "wood")
        for x in (-L, L):
            box(mb, (x - 0.04, -0.25, 0.0), (x + 0.04, 0.32, 0.9), "end", 0.4)
            cyl(mb, (x, 0.32, 0.9), 0.05, 0.05, "end", 10)
        box(mb, (-L + 0.05, 0.15, 0.08), (L - 0.05, 0.2, 0.14), "wood", 0.5)
        box(mb, (-L + 0.05, 0.3, 0.6), (L - 0.05, 0.42, 0.63), "wood", 0.5)       # the shelf for the hymn books behind
    out(d, "pew", {"wood": M((0.45, 0.3, 0.2), 0.45, k="wood"), "end": M((0.4, 0.26, 0.17), 0.45, k="wood")}, pew)

    def altar_table(mb):       # 2.2 long, 0.8 deep, 1.0 high, a white cloth hanging over it
        box(mb, (-1.1, -0.4, 0.9), (1.1, 0.4, 0.96), "wood", 0.5)
        for x in (-1.0, 1.0):
            for y in (-0.32, 0.32):
                box(mb, (x - 0.04, y - 0.04, 0.0), (x + 0.04, y + 0.04, 0.9), "wood", 0.3)
        box(mb, (-1.12, -0.42, 0.96), (1.12, 0.42, 0.975), "cloth", 0.5)
        for s in (-1, 1):
            slab(mb, 0, s * 0.425, 0.72, 2.24, 0.008, 0.5, "cloth")
        slab(mb, 0, -0.43, 0.75, 0.5, 0.004, 0.42, "gold")
    out(d, "altar_table", {"wood": DARKWOOD, "cloth": M((0.95, 0.94, 0.9), 0.85), "gold": M((0.85, 0.7, 0.35), 0.35, 0.2, 0.15)}, altar_table)

    def candle_row(mb):        # nine church candles in brass holders along X, 1.6 long, lit
        for k in range(9):
            x = -0.8 + k * 0.2
            h = 0.1 + (k % 3) * 0.03
            cyl(mb, (x, 0, 0.0), 0.035, 0.015, "brass", 12)
            cyl(mb, (x, 0, 0.015), 0.022, h, "wax", 10)
            lathe(mb, [(0.0, 0.0), (0.008, 0.01), (0.009, 0.03), (0.0, 0.055)], 8, "flame", center=V((x, 0, 0.015 + h + 0.004)))
            rod(mb, (x, 0, 0.015 + h), (x, 0, 0.015 + h + 0.008), 0.0012, "wick", 3)
    out(d, "candle_row", {"brass": BRASS, "wax": M((0.95, 0.93, 0.85), 0.5), "flame": M((1.0, 0.75, 0.3), 0.3, 0, 4.0),
                          "wick": BLACK}, candle_row)

    def coffee_machine(mb):    # a bean-to-cup machine, 0.5 x 0.5 x 0.7; the READY light is the game's
        rounded_box(mb, V((0, 0, 0.35)), (0.5, 0.5, 0.7), 0.03, "body")
        slab(mb, 0, -0.252, 0.5, 0.42, 0.004, 0.3, "panel")
        slab(mb, 0.08, -0.255, 0.55, 0.16, 0.003, 0.1, "screen")
        for k in range(4):
            cyl(mb, (-0.12 + (k % 2) * 0.06, -0.2565, 0.42 + (k // 2) * 0.05), 0.015, 0.005, "button", 10, "y")
        box(mb, (-0.12, -0.3, 0.18), (0.12, -0.2, 0.3), "body", 0.2)
        for x in (-0.03, 0.03):
            cyl(mb, (x, -0.26, 0.16), 0.008, 0.03, "steel", 6)
        slab(mb, 0, -0.27, 0.03, 0.3, 0.15, 0.02, "steel")
        lathe(mb, [(0.0, 0.0), (0.03, 0.0), (0.035, 0.08), (0.032, 0.08), (0.027, 0.005), (0.0, 0.005)], 12, "cup", center=V((0, -0.27, 0.04)))
        cyl(mb, (0.0, 0.1, 0.7), 0.12, 0.05, "body", 14)
    out(d, "coffee_machine", {"body": M((0.15, 0.15, 0.16), 0.35, 0.4), "panel": M((0.3, 0.3, 0.32), 0.3, 0.6), "screen": M((0.1, 0.25, 0.2), 0.2, 0, 0.6),
                              "button": M((0.8, 0.8, 0.78), 0.3), "steel": CHROME, "cup": CERAMIC}, coffee_machine)
