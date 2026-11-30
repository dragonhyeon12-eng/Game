"""The Easter egg (models/props/plush_oc.glb): a little plush of a guy sitting with his legs out - round white head,
dot eyes, a flat bored ":T" mouth, red headband, black hoodie with its hood up and white drawstrings, a jacket
tied round the waist, jeans, grey trainers, a katana across his back and a spiky pauldron on one shoulder.
About 0.42 tall; origin on the floor under him, facing Godot +Z (Blender -Y).
"""
import math

from lib import *  # noqa: F401,F403
from seafloor import lump

HC = V((0.0, 0.0, 0.30))      # the head's centre
HR = 0.11


def on_head(x, z, out_=0.0):
    """A point on the face (front of the head) at x, z."""
    dz = z - HC.z
    y = -math.sqrt(max(HR * HR - x * x - dz * dz, 0.0)) - out_
    return V((x, y, z))


def build(d):
    def plush(mb, finger=False):
        # ---- head and hood
        sphere(mb, HC, HR, "head", 14, 20)
        sphere(mb, HC + V((0, 0.04, 0.005)), 0.12, "hood", 12, 18)
        torus(mb, HC + V((0, -0.015, 0.0)), 0.108, 0.013, "hood", 28, 8, "y")            # the hood's rim round the face
        # headband: round the forehead, tails off the back
        band = HC + V((0, 0, 0.045))
        torus(mb, band, math.sqrt(HR * HR - 0.045 ** 2) + 0.004, 0.012, "band", 28, 7, "z")
        for s in (-1, 1):
            k = band + V((0.025 * s, 0.1, -0.005))
            mb.tube([k, k + V((0.03 * s, 0.035, -0.03)), k + V((0.045 * s, 0.05, -0.07))], [0.011, 0.01, 0.008], 6, "band", [],
                    cap_start=True, cap_end=True)
        # dot eyes, set dumbly far apart
        for s in (-1, 1):
            sphere(mb, on_head(0.064 * s, 0.302, -0.002), 0.0115, "ink", 6, 8)
        # the flat, bored mouth, squeezed in between them - and the little tick on its right end: ":T"
        pts = [on_head(x, 0.296, 0.0) for x in (-0.022, -0.007, 0.007, 0.02)]
        mb.tube(pts, [0.0042] * 4, 6, "ink", [], cap_start=True, cap_end=True)
        mb.tube([on_head(0.022, 0.286), on_head(0.022, 0.296), on_head(0.022, 0.306)], [0.0036] * 3, 6, "ink", [], cap_start=True, cap_end=True)

        # ---- body: the hoodie
        lathe(mb, [(0.0, 0.035), (0.07, 0.04), (0.088, 0.08), (0.085, 0.15), (0.072, 0.19), (0.045, 0.215), (0.0, 0.22)], 18, "hoodie")
        # drawstrings with white tips
        for s in (-1, 1):
            a, b = V((0.02 * s, -0.073, 0.198)), V((0.024 * s, -0.09, 0.15))
            rod(mb, a, b, 0.0035, "string", 5)
            cyl(mb, b + V((0, 0, -0.016)), 0.006, 0.018, "string", 8)
        # pocket seam
        torus(mb, V((0, -0.002, 0.11)), 0.086, 0.004, "seam", 24, 4, "z")
        # jacket tied round the waist: a band, the knot at the front, the sleeves hanging from it
        torus(mb, V((0, 0, 0.075)), 0.089, 0.017, "jacket", 26, 8, "z")
        lump(mb, (0.0, -0.1, 0.075), (0.026, 0.02, 0.022), "jacket", 7, 6, 10, 0.2, smooth=True)
        for s, ln in ((-1, 0.055), (1, 0.07)):
            p = V((0.01 * s, -0.105, 0.065))
            mb.tube([p, p + V((0.02 * s, -0.012, -ln * 0.5)), p + V((0.028 * s, -0.016, -ln))], [0.015, 0.014, 0.013], 8, "jacket", [],
                    cap_start=True, cap_end=True)

        # ---- arms, resting at his sides, white mitt hands (or the right one up, flipping you off)
        for s in (-1, 1):
            sh = V((0.075 * s, 0.0, 0.185))
            if finger and s == -1:
                elbow = sh + V((-0.03, -0.045, -0.02))
                fist = V((-0.07, -0.1, 0.215))
                mb.tube([sh, elbow, fist + V((0.0, 0.012, -0.018))], [0.027, 0.025, 0.022], 10, "hoodie", [], cap_start=True, cap_end=False)
                sphere(mb, fist, 0.025, "head", 8, 10)
                for k in (-1, 1, 2):                                         # the knuckles of the curled fingers
                    sphere(mb, fist + V((0.011 * k, -0.02, -0.004)), 0.0085, "head", 5, 8)
                mb.tube([fist + V((0, -0.012, 0.01)), fist + V((0, -0.014, 0.035)), fist + V((0, -0.013, 0.052))],
                        [0.0092, 0.0088, 0.0082], 8, "head", [], cap_start=True, cap_end=True)   # the finger
                continue
            hand = V((0.1 * s, -0.045, 0.085))
            mb.tube([sh, sh + V((0.02 * s, -0.01, -0.05)), hand], [0.027, 0.025, 0.022], 10, "hoodie", [], cap_start=True, cap_end=False)
            sphere(mb, hand + V((0.002 * s, -0.004, -0.012)), 0.024, "head", 8, 10)

        # ---- legs out in front, trainers toes-up
        for s in (-1, 1):
            hip = V((0.042 * s, -0.01, 0.05))
            ankle = V((0.052 * s, -0.16, 0.036))
            mb.tube([hip, hip + V((0.004 * s, -0.07, -0.008)), ankle], [0.033, 0.031, 0.027], 12, "jeans", [], cap_start=True, cap_end=True)
            torus(mb, ankle + V((0, 0.006, 0)), 0.028, 0.006, "seam", 16, 4, "y")     # turned-up cuff
            lump(mb, (0.053 * s, -0.182, 0.05), (0.034, 0.03, 0.048), "shoe", 20 + s, 7, 12, 0.05, smooth=True)
            lump(mb, (0.053 * s, -0.2, 0.05), (0.035, 0.007, 0.049), "sole", 30 + s, 6, 12, 0.03, smooth=True)
            for k in range(3):                                                         # laces
                z = 0.055 + k * 0.014
                rod(mb, (0.04 * s, -0.17 - 0.004 * k, z), (0.066 * s, -0.17 - 0.004 * k, z), 0.003, "sole", 4)

        # ---- the katana across his back: scabbard low-left to high-right, the hilt over his shoulder
        a, b = V((-0.11, 0.1, 0.05)), V((0.1, 0.1, 0.2))
        mb.tube([a, b], [0.012, 0.013], 8, "sheath", [], cap_start=True, cap_end=True)
        ax = (b - a).normalized()
        cyl_c = b + ax * 0.004
        mb.tube([cyl_c - ax * 0.004, cyl_c + ax * 0.006], [0.024, 0.024], 12, "guard", [], cap_start=True, cap_end=True)
        h0, h1 = b + ax * 0.01, b + ax * 0.1
        mb.tube([h0, h1], [0.011, 0.011], 8, "hilt", [], cap_start=False, cap_end=True)
        for k in range(5):                                                             # the white diamond wrap
            c = h0 + ax * (0.012 + k * 0.018)
            for side in (-1, 1):
                n = V((0, -1, 0)) * side
                lump(mb, tuple(c + n * 0.009), (0.007, 0.004, 0.006), "wrap", 50 + k * 2 + side, 4, 6, 0.0)
        # a strap across his chest to hold it
        strap = [V((0.09, 0.07, 0.205)), V((0.06, -0.06, 0.17)), V((0.0, -0.088, 0.13)), V((-0.06, -0.075, 0.09)), V((-0.1, 0.07, 0.06))]
        mb.tube(strap, [0.006] * len(strap), 6, "strap", [], cap_start=True, cap_end=True)

        # ---- the spiky pauldron on his right shoulder
        p = V((-0.078, 0.0, 0.195))
        lump(mb, tuple(p), (0.042, 0.045, 0.026), "spike", 61, 7, 12, 0.08)
        for k, (dx, dy, dz) in enumerate(((-0.6, -0.4, 0.7), (-0.8, 0.2, 0.6), (-0.4, 0.5, 0.8), (-0.2, -0.1, 1.0), (-0.95, -0.1, 0.2))):
            dvec = V((dx, dy, dz)).normalized()
            base = p + V((dvec.x * 0.03, dvec.y * 0.03, dvec.z * 0.015))
            mb.tube([base, base + dvec * 0.022, base + dvec * 0.042], [0.011, 0.006, 0.0008], 6, "spike", [], cap_start=True, cap_end=False)

    fabric = "fabric"
    mats = {"head": M((0.93, 0.93, 0.9), 0.9, k=fabric), "hood": M((0.05, 0.05, 0.055), 0.95, k=fabric),
                        "band": M((0.8, 0.07, 0.06), 0.85, k=fabric), "ink": M((0.02, 0.02, 0.02), 0.6),
                        "hoodie": M((0.06, 0.06, 0.065), 0.95, k=fabric), "string": M((0.92, 0.92, 0.9), 0.7),
                        "seam": M((0.03, 0.03, 0.035), 0.95), "jacket": M((0.1, 0.1, 0.11), 0.9, k=fabric),
                        "jeans": M((0.17, 0.28, 0.52), 0.9, k=fabric), "shoe": M((0.55, 0.56, 0.58), 0.8, k=fabric),
                        "sole": M((0.92, 0.92, 0.9), 0.7), "sheath": M((0.04, 0.04, 0.045), 0.4),
                        "guard": M((0.3, 0.3, 0.3), 0.4, 0.7), "hilt": M((0.03, 0.03, 0.03), 0.7),
                        "wrap": M((0.95, 0.95, 0.93), 0.6), "strap": M((0.12, 0.09, 0.07), 0.7),
                        "spike": M((0.12, 0.12, 0.14), 0.5, 0.4)}
    out(d, "plush_oc", mats, plush)
    out(d, "plush_oc_finger", mats, lambda mb: plush(mb, True))
