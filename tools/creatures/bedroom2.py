"""The bedroom (models/props/*.glb): its window (frame, sill, glazing bars, glass, a catch) and the posters.
Wall pieces: back on y=0 (the wall behind, Blender +Y), facing Godot +Z.
"""
from lib import *  # noqa: F401,F403

TRIM = M((0.85, 0.83, 0.78), 0.45)


def build(d):
    def sash_window(mb):       # fills an opening 1.4 x 1.1 in a 0.2 wall; origin at the opening's bottom middle, mid-wall
        W, H = 1.4, 1.1
        frame_rect(mb, 0, H / 2, W + 0.12, H + 0.1, 0.07, -0.13, -0.09, "trim")        # the architrave, room side
        frame_rect(mb, 0, H / 2, W, H, 0.06, -0.06, 0.04, "trim")                     # the frame in the reveal
        slab(mb, 0, -0.06, H / 2, 0.04, 0.05, H - 0.1, "trim")                       # mullion
        slab(mb, 0, -0.06, H / 2 + 0.05, W - 0.1, 0.05, 0.04, "trim")                # transom (the meeting rail)
        for x in (-W / 4, W / 4):
            slab(mb, x, -0.055, H * 0.27, 0.025, 0.03, H / 2 - 0.08, "trim")           # glazing bars
            slab(mb, x, -0.055, H * 0.76, 0.025, 0.03, H / 2 - 0.08, "trim")
        slab(mb, 0, -0.04, H / 2, W - 0.1, 0.006, H - 0.1, "glass")
        box(mb, (-W / 2 - 0.05, -0.23, -0.04), (W / 2 + 0.05, -0.08, 0.0), "trim")    # the sill, into the room
        box(mb, (-W / 2 - 0.02, -0.12, -0.12), (W / 2 + 0.02, -0.09, -0.04), "trim")  # apron under it
        box(mb, (-0.05, -0.1, H / 2 + 0.07), (0.05, -0.08, H / 2 + 0.1), "brass")     # the catch
        rod(mb, (0.0, -0.11, H / 2 + 0.085), (0.07, -0.11, H / 2 + 0.085), 0.006, "brass", 6)
    out(d, "sash_window", {"trim": TRIM, "glass": M((0.7, 0.8, 0.9), 0.05, 0.0, 0.0, 0.12, True), "brass": BRASS}, sash_window)

    def poster_band(mb):       # 0.6 x 0.85 gig poster, pinned, one corner lifting; centre on the origin
        slab(mb, 0, -0.002, 0, 0.6, 0.003, 0.85, "blue")
        slab(mb, 0, -0.004, 0.15, 0.4, 0.002, 0.3, "orange")
        for k in range(4):
            slab(mb, -0.12 + k * 0.03, -0.005, -0.12 - k * 0.04, 0.3 - k * 0.04, 0.002, 0.018, "white")
        slab(mb, 0, -0.005, 0.37, 0.46, 0.002, 0.05, "white")
        for (x, z) in ((-0.27, 0.4), (0.27, 0.4), (-0.27, -0.4)):
            cyl(mb, (x, -0.008, z), 0.008, 0.006, "pin", 8, "y")
        P = [V((0.3, -0.004, -0.425)), V((0.22, -0.004, -0.425)), V((0.3, -0.004, -0.34)), V((0.29, -0.05, -0.41))]
        obox_c = [mb.add_vert(p, []) for p in P]
        mb.add_face([obox_c[1], obox_c[2], obox_c[3]], [(0, 0), (1, 0), (1, 1)], "back", False)
        mb.add_face([obox_c[2], obox_c[1], obox_c[3]], [(0, 0), (1, 0), (1, 1)], "back", False)
    out(d, "poster_band", {"blue": M((0.12, 0.2, 0.35), 0.8), "orange": M((0.8, 0.55, 0.2), 0.8), "white": M((0.9, 0.88, 0.8), 0.8),
                           "pin": M((0.8, 0.15, 0.1), 0.3), "back": PAPER}, poster_band)

    def poster_hills(mb):      # 0.55 x 0.4 landscape print, taped; centre on the origin
        slab(mb, 0, -0.002, 0, 0.55, 0.003, 0.4, "sky")
        slab(mb, 0, -0.004, -0.1, 0.5, 0.002, 0.16, "green")
        slab(mb, 0.1, -0.005, -0.03, 0.24, 0.002, 0.1, "green2")
        cyl(mb, (-0.15, -0.005, 0.1), 0.045, 0.002, "sun", 14, "y")
        for (x, z) in ((-0.26, 0.19), (0.26, 0.19), (-0.26, -0.19), (0.26, -0.19)):
            slab(mb, x, -0.004, z, 0.06, 0.002, 0.025, "tape")
    out(d, "poster_hills", {"sky": M((0.55, 0.65, 0.75), 0.8), "green": M((0.4, 0.55, 0.35), 0.8), "green2": M((0.3, 0.45, 0.28), 0.8),
                            "sun": M((0.95, 0.85, 0.5), 0.7), "tape": M((0.9, 0.88, 0.75), 0.4, 0, 0, 0.6)}, poster_hills)
