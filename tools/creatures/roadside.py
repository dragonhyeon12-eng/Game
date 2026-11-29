"""OPEN SPACE's road (models/props/*.glb): the level crossing's barrier, small road signs, the burger van in the
lay-by. Face Godot +Z (Blender -Y), origin on the floor at the footprint centre unless noted.
"""
import math

from lib import *  # noqa: F401,F403


def build(d):
    def crossing_barrier(mb):  # the post 2.8 high; the arm (down, across the road) reaches along -X 4.6 m; lamps are the game's
        box(mb, (-0.18, -0.18, 0.0), (0.18, 0.18, 1.2), "white", 0.4)
        cyl(mb, (0, 0, 1.2), 0.07, 1.6, "white", 12)
        slab(mb, 0, 0, 0.05, 0.5, 0.5, 0.1, "base")
        box(mb, (-0.25, -0.2, 0.75), (0.25, 0.2, 1.15), "motor", 0.3)
        for k in range(4):
            x = -0.6 - k * 1.0
            slab(mb, x, 0, 0.95, 1.0, 0.07, 0.11, "red" if k % 2 == 0 else "white")
        for k in range(4):
            slab(mb, -0.6 - k * 1.0, -0.04, 0.95, 0.3, 0.004, 0.06, "reflect")
        slab(mb, -4.6, 0, 0.95, 0.12, 0.09, 0.14, "red")
        for k in range(3):     # a skirt hanging under the arm
            for j in range(6):
                rod(mb, (-1.0 - k * 1.2 - j * 0.18, 0, 0.89), (-1.0 - k * 1.2 - j * 0.18, 0, 0.6), 0.008, "red" if j % 2 else "white", 4)
        slab(mb, 0, -0.08, 2.65, 0.5, 0.04, 0.5, "sign")
        slab(mb, 0, -0.1, 2.65, 0.42, 0.004, 0.06, "red")
    out(d, "crossing_barrier", {"white": M((0.92, 0.92, 0.9), 0.4), "base": CONCRETE, "motor": M((0.85, 0.85, 0.82), 0.4),
                                "red": M((0.85, 0.12, 0.1), 0.4), "reflect": M((0.95, 0.95, 0.9), 0.2, 0, 0.5),
                                "sign": M((0.95, 0.95, 0.92), 0.4)}, crossing_barrier)

    def road_sign_small(mb):   # a 0.6 x 0.35 plate on a 1.5 post (the game writes the words)
        cyl(mb, (0, 0.02, 0.0), 0.035, 1.55, "post", 10)
        slab(mb, 0, 0, 1.35, 0.6, 0.02, 0.35, "plate")
        frame_rect(mb, 0, 1.35, 0.6, 0.35, 0.015, -0.012, 0.012, "white")
        for z in (1.25, 1.45):
            torus(mb, (0, 0.035, z), 0.04, 0.006, "post", 12, 4, "z")
    out(d, "road_sign_small", {"post": M((0.85, 0.85, 0.85), 0.4, 0.6), "plate": M((0.1, 0.35, 0.15), 0.45), "white": WHITE}, road_sign_small)

    def burger_van(mb):        # a catering van 2.2 wide, 4.6 long (along Godot Z), 2.5 high; the hatch side faces -X
        rounded_box(mb, V((0, 0.2, 1.4)), (2.2, 3.8, 2.1), 0.15, "body")
        rounded_box(mb, V((0, -2.0, 1.0)), (2.1, 1.0, 1.3), 0.15, "body")
        obox_cab = [V((-1.0, -2.3, 1.5)), V((1.0, -2.3, 1.5)), V((1.0, -1.6, 2.2)), V((-1.0, -1.6, 2.2))]
        mb.add_face([mb.add_vert(p, []) for p in obox_cab], [(0, 0), (1, 0), (1, 1), (0, 1)], "glass", False)
        slab(mb, 0, -2.5, 0.75, 1.9, 0.02, 0.35, "grille")
        for x in (-0.75, 0.75):
            cyl(mb, (x, -2.52, 0.95), 0.1, 0.02, "lamp", 12, "y")
        slab(mb, 0, -2.5, 0.42, 2.15, 0.12, 0.2, "bumper")
        for (x, y) in ((-1.0, -1.6), (1.0, -1.6), (-1.0, 1.4), (1.0, 1.4)):
            cyl(mb, (x - 0.05 if x < 0 else x - 0.1, y, 0.35), 0.35, 0.15, "tyre", 18, "x")
            cyl(mb, (x - 0.06 if x < 0 else x + 0.04, y, 0.35), 0.2, 0.02, "hub", 14, "x")
        slab(mb, -1.11, 0.3, 1.6, 0.02, 2.4, 0.95, "hatch_frame")
        slab(mb, -1.115, 0.3, 1.6, 0.02, 2.3, 0.85, "shutter")
        for k in range(10):
            slab(mb, -1.125, 0.3, 1.2 + k * 0.085, 0.004, 2.3, 0.01, "slat")
        slab(mb, -1.25, 0.3, 1.13, 0.3, 2.4, 0.04, "counter")
        slab(mb, -1.115, 0.3, 2.25, 0.02, 2.4, 0.3, "stripe")
        slab(mb, 1.115, 0.3, 2.25, 0.02, 2.4, 0.3, "stripe")
        cyl(mb, (0.5, 1.2, 2.45), 0.12, 0.35, "steel", 10)
        slab(mb, 0, 2.11, 1.4, 1.6, 0.02, 1.5, "door")
        slab(mb, 0.6, 2.13, 1.4, 0.04, 0.03, 0.2, "steel")
    out(d, "burger_van", {"body": M((0.92, 0.92, 0.9), 0.35, 0.2), "glass": M((0.1, 0.12, 0.14), 0.1), "grille": BLACK,
                          "lamp": M((0.95, 0.95, 0.85), 0.2), "bumper": M((0.3, 0.3, 0.31), 0.5, 0.5), "tyre": RUBBER, "hub": STEEL,
                          "hatch_frame": M((0.7, 0.7, 0.72), 0.4, 0.6), "shutter": M((0.55, 0.57, 0.6), 0.4, 0.7), "slat": M((0.45, 0.47, 0.5), 0.4, 0.7),
                          "counter": STEEL, "stripe": M((0.85, 0.2, 0.15), 0.4), "steel": CHROME, "door": M((0.88, 0.88, 0.86), 0.35, 0.2)}, burger_van)
