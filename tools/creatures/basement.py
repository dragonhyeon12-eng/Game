"""COMPRESSION's basement (models/props/*.glb): the pipe runs along every wall and their brackets, the risers with
their gate valves, the vent grilles and junction boxes, the lit vent slats (and what's behind them), the drying
room's sheets, the freight elevator's gate and fuse box, the boiler, the tall cabinet.
Face Godot +Z (Blender -Y), origin on the floor at the footprint centre unless noted. Wall pieces: the origin
on the wall's face, the wall behind (Blender +Y).
"""
import math

from lib import *  # noqa: F401,F403
from office import obox

RUSTY = M((0.42, 0.26, 0.16), 0.75, 0.35, k="metal")
GREY = M((0.36, 0.38, 0.39), 0.5, 0.6, k="metal")
GREEN = M((0.22, 0.3, 0.24), 0.55, 0.4, k="metal")
STRUT = M((0.5, 0.52, 0.5), 0.5, 0.7, k="metal")
DARK = M((0.05, 0.05, 0.05), 0.8)
SKIN = M((0.76, 0.72, 0.68), 0.6)


def ring_x(mb, c, R, r, mat, seg=14, sides=5):
    """A ring around the X axis (a clamp on a pipe that runs along X)."""
    c = V(c)
    pts = [c + V((0, math.cos(2 * math.pi * k / seg) * R, math.sin(2 * math.pi * k / seg) * R)) for k in range(seg + 1)]
    mb.tube(pts, [r] * len(pts), sides, mat, [], cap_end=False)


def build(d):
    # ---------------------------------------------------------------- along the walls
    def pipe_run(mb):          # 1.02 long along X; origin on the wall at ceiling height, the pipes hang below it
        cyl(mb, (-0.51, -0.12, -0.2), 0.05, 1.02, "rust", 14, "x")
        cyl(mb, (-0.51, -0.24, -0.36), 0.035, 1.02, "grey", 12, "x")
        cyl(mb, (0.40, -0.12, -0.2), 0.062, 0.09, "rust", 14, "x")       # couplings
        cyl(mb, (0.41, -0.24, -0.36), 0.045, 0.07, "grey", 12, "x")
    out(d, "pipe_run", {"rust": RUSTY, "grey": GREY}, pipe_run)

    def pipe_bracket(mb):      # a strut down the wall, an arm under each pipe, clamps round them (same origin as pipe_run)
        slab(mb, 0, -0.02, -0.22, 0.04, 0.04, 0.46, "strut")
        slab(mb, 0, -0.09, -0.265, 0.04, 0.16, 0.03, "strut")
        slab(mb, 0, -0.16, -0.41, 0.04, 0.3, 0.03, "strut")
        ring_x(mb, (0, -0.12, -0.2), 0.057, 0.007, "clamp", 10, 4)
        ring_x(mb, (0, -0.24, -0.36), 0.042, 0.006, "clamp", 10, 4)
        for z in (-0.06, -0.38):
            cyl(mb, (0, -0.045, z), 0.009, 0.01, "clamp", 8, "y")
    out(d, "pipe_bracket", {"strut": STRUT, "clamp": STEEL}, pipe_bracket)

    def pipe_riser(mb):        # 1.0 high (the game stretches it to the ceiling), 0.1 off the wall, two clamps
        cyl(mb, (0, -0.1, 0.0), 0.045, 1.0, "green", 12)
        cyl(mb, (0, -0.1, 0.0), 0.075, 0.015, "green", 12)
        for z in (0.3, 0.78):
            torus(mb, (0, -0.1, z), 0.05, 0.006, "clamp", 14, 5, "z")
            slab(mb, 0, -0.03, z, 0.03, 0.06, 0.012, "clamp")
    out(d, "pipe_riser", {"green": GREEN, "clamp": STEEL}, pipe_riser)

    def gate_valve(mb):        # on a riser 0.1 off the wall; origin on the wall at the wheel's height
        cyl(mb, (0, -0.1, -0.1), 0.068, 0.2, "green", 14)
        for z in (-0.11, 0.09):
            cyl(mb, (0, -0.1, z), 0.085, 0.02, "green", 14)
        cyl(mb, (0, -0.2, 0), 0.03, 0.06, "green", 10, "y")
        rod(mb, (0, -0.25, 0), (0, -0.2, 0), 0.008, "steel", 6)
        torus(mb, (0, -0.24, 0), 0.13, 0.012, "wheel", 22, 6, "y")
        for k in range(4):
            a = math.pi / 4 + k * math.pi / 2
            rod(mb, (0, -0.24, 0), (math.cos(a) * 0.125, -0.24, math.sin(a) * 0.125), 0.008, "wheel", 5)
        cyl(mb, (0, -0.25, 0), 0.022, 0.025, "wheel", 10, "y")
    out(d, "gate_valve", {"green": GREEN, "steel": STEEL, "wheel": M((0.6, 0.12, 0.1), 0.45, 0.3)}, gate_valve)

    def wall_vent(mb):         # 0.6 x 0.38, 0.1 proud of the wall; origin on the wall at its centre
        frame_rect(mb, 0, 0, 0.6, 0.38, 0.035, -0.1, 0.0, "grey")
        slab(mb, 0, -0.005, 0, 0.55, 0.01, 0.33, "dark")
        t = math.radians(35)
        for k in range(4):
            obox(mb, (0, -0.07, -0.12 + k * 0.08), (0.265, 0, 0), (0, 0.03 * math.cos(t), 0.03 * math.sin(t)),
                 (0, -0.003 * math.sin(t), 0.003 * math.cos(t)), "slat")
        for x in (-0.27, 0.27):
            for z in (-0.16, 0.16):
                cyl(mb, (x, -0.104, z), 0.008, 0.005, "screw", 8, "y")
    out(d, "wall_vent", {"grey": M((0.3, 0.31, 0.32), 0.5, 0.6, k="metal"), "dark": DARK, "slat": M((0.08, 0.08, 0.08), 0.6, 0.4),
                         "screw": STEEL}, wall_vent)

    def wall_junction(mb):     # 0.35 x 0.45, 0.14 deep; origin on the wall at its centre
        rounded_box(mb, V((0, -0.065, 0)), (0.35, 0.13, 0.45), 0.012, "body")
        slab(mb, 0, -0.132, 0, 0.33, 0.006, 0.43, "lid")
        for x in (-0.145, 0.145):
            for z in (-0.195, 0.195):
                cyl(mb, (x, -0.136, z), 0.008, 0.004, "screw", 8, "y")
        obox(mb, (0, -0.136, 0.085), (0.035, 0, 0), (0, 0.001, 0), (0, 0, 0.03), "warn")
        cyl(mb, (0, -0.05, 0.225), 0.024, 0.035, "gland", 10)
        cyl(mb, (0.1, -0.05, -0.26), 0.018, 0.035, "gland", 10)
    out(d, "wall_junction", {"body": M((0.5, 0.5, 0.45), 0.5, 0.4, k="metal"), "lid": M((0.47, 0.47, 0.43), 0.45, 0.4, k="metal"),
                             "screw": STEEL, "warn": M((0.9, 0.75, 0.1), 0.4), "gland": M((0.1, 0.1, 0.1), 0.6)}, wall_junction)

    def conduit(mb):           # 1.0 high (stretched to fit), 0.05 off the wall, two saddle clips
        cyl(mb, (0, -0.05, 0.0), 0.02, 1.0, "grey", 8)
        for z in (0.25, 0.7):
            box(mb, (-0.03, -0.075, z - 0.012), (0.03, -0.0, z + 0.012), "clip")
    out(d, "conduit", {"grey": GREY, "clip": STEEL}, conduit)

    # ---------------------------------------------------------------- the vents
    def vent_slats_lit(mb):    # four slats with light coming through, origin at their middle, the light behind (+Y)
        frame_rect(mb, 0, 0.005, 0.58, 0.32, 0.03, -0.02, 0.012, "frame")
        for k in range(4):
            slab(mb, 0, 0, -0.1 + k * 0.07, 0.52, 0.02, 0.02, "slat")
        slab(mb, 0, 0.03, 0.005, 0.52, 0.006, 0.27, "glow")
    out(d, "vent_slats_lit", {"frame": M((0.2, 0.2, 0.2), 0.6, 0.5), "slat": M((0.9, 0.8, 0.6), 0.5, 0, 1.2),
                              "glow": M((0.95, 0.85, 0.6), 0.6, 0, 0.6)}, vent_slats_lit)

    def vent_fingers(mb):      # four fingers hooked out through the slats, pointing into the room (-Y)
        for k, (ln, r) in enumerate(((0.085, 0.0105), (0.1, 0.0115), (0.095, 0.011), (0.075, 0.0095))):
            x = -0.05 + k * 0.035
            path = [V((x, 0.03, 0.0)), V((x, 0.0, 0.006)), V((x, -ln * 0.55, 0.008)), V((x, -ln * 0.85, -0.004)), V((x, -ln, -0.03))]
            mb.tube(path, [r, r, r * 0.95, r * 0.85, r * 0.7], 8, "skin", [], cap_end=True, cap_start=True)
            for f in (0.0, 0.55, 0.85):   # knuckle creases
                torus(mb, path[1 if f == 0.0 else (2 if f == 0.55 else 3)], r * 1.02, 0.0015, "crease", 10, 3, "y")
            obox(mb, (x, -ln * 0.97, -0.012), (r * 0.65, 0, 0), (0, 0.0015, 0.006), (0, 0.009, -0.0015), "nail")
    out(d, "vent_fingers", {"skin": SKIN, "crease": M((0.6, 0.52, 0.5), 0.7), "nail": M((0.8, 0.74, 0.66), 0.35)}, vent_fingers)

    # ---------------------------------------------------------------- the drying room
    def hanging_sheet(mb):     # 1.45 wide, 2.3 down from the line (origin), folded over it, soft folds deepening down
        nx, nz = 14, 12
        def sheet(depth, off, phase, amp):
            ids = []
            for j in range(nz + 1):
                t = j / nz
                row = []
                for i in range(nx + 1):
                    u = i / nx
                    x = -0.725 + 1.45 * u
                    z = -depth * t - (0.03 * math.sin(u * 9.0 + 1.3) * t if j == nz else 0.0)
                    y = off + amp * math.sin(u * math.pi * 4.4 + phase) * (0.25 + 0.75 * t) + 0.01 * math.sin(u * 23.0) * t
                    row.append(mb.add_vert(V((x, y, z)), []))
                ids.append(row)
            for j in range(nz):
                for i in range(nx):
                    mb.add_face([ids[j][i], ids[j + 1][i], ids[j + 1][i + 1], ids[j][i + 1]],
                                [(i / nx, j / nz), (i / nx, (j + 1) / nz), ((i + 1) / nx, (j + 1) / nz), ((i + 1) / nx, j / nz)], "sheet", True)
        sheet(2.3, -0.008, 0.0, 0.035)
        sheet(0.42, 0.008, 1.1, 0.012)          # the fold hanging down the back
    out(d, "hanging_sheet", {"sheet": M((0.95, 0.94, 0.9), 0.95, 0, 0, 1.0, True, k="fabric")}, hanging_sheet)

    def sheet_pegs(mb):        # three wooden pegs holding a sheet on the line (the game draws the line)
        for x in (-0.55, 0.05, 0.6):
            for s in (-1, 1):
                obox(mb, (x + s * 0.004, 0, -0.02), (0.003, 0, 0), (0, 0.007, 0), (0, s * 0.004, 0.045), "peg")
            torus(mb, (x, 0, -0.005), 0.006, 0.0015, "spring", 8, 3, "y")
    out(d, "sheet_pegs", {"peg": M((0.6, 0.45, 0.3), 0.6, k="wood"), "spring": STEEL}, sheet_pegs)

    # ---------------------------------------------------------------- the hub
    def freight_gate(mb):      # half of the elevator's gate, 1.0 x 2.4; bars on the hub side
        frame_rect(mb, 0, 1.2, 1.0, 2.4, 0.05, -0.03, 0.03, "frame")
        slab(mb, 0, 0.0, 1.2, 0.92, 0.012, 2.32, "panel")
        for k in range(5):
            cyl(mb, (-0.4 + k * 0.2, -0.04, 0.05), 0.014, 2.3, "bar", 8)
        for z in (0.6, 1.2, 1.8):
            slab(mb, 0, -0.04, z, 0.92, 0.012, 0.04, "frame")
        box(mb, (0.36, -0.1, 1.05), (0.39, -0.03, 1.35), "bar")
    out(d, "freight_gate", {"frame": M((0.3, 0.32, 0.34), 0.5, 0.6, k="metal"), "panel": M((0.24, 0.25, 0.27), 0.55, 0.5, k="metal"),
                            "bar": M((0.46, 0.48, 0.5), 0.4, 0.7, k="metal")}, freight_gate)

    def fuse_box(mb):          # 0.55 x 0.75, 0.16 deep, its door swung open; origin at its centre, the wall behind
        slab(mb, 0, 0.02, 0, 0.55, 0.12, 0.75, "body")
        slab(mb, 0, -0.06, 0.2875, 0.55, 0.04, 0.175, "body")
        slab(mb, 0, -0.06, -0.3525, 0.55, 0.04, 0.045, "body")
        for x in (-0.2475, 0.2475):
            slab(mb, x, -0.06, -0.065, 0.055, 0.04, 0.53, "body")
        slab(mb, 0, -0.045, -0.065, 0.44, 0.01, 0.53, "inner")
        for i in range(3):
            slab(mb, -0.15 + i * 0.15, -0.06, -0.05, 0.08, 0.02, 0.25, "slot")
            slab(mb, -0.15 + i * 0.15, -0.072, 0.11, 0.06, 0.004, 0.03, "tag")
        hinge = V((-0.275, -0.08, 0))
        a = math.radians(150)
        dvec, perp = V((math.cos(a), -math.sin(a), 0)), V((math.sin(a), math.cos(a), 0))
        obox(mb, hinge + dvec * 0.275, dvec * 0.275, perp * 0.012, (0, 0, 0.375), "body")
        obox(mb, hinge + dvec * 0.275 + perp * 0.014, dvec * 0.17, perp * 0.002, (0, 0, 0.25), "warn")
    out(d, "fuse_box", {"body": M((0.3, 0.35, 0.3), 0.5, 0.5, k="metal"), "inner": M((0.15, 0.16, 0.15), 0.6),
                        "slot": DARK, "tag": PAPER, "warn": M((0.9, 0.75, 0.1), 0.4)}, fuse_box)

    def boiler(mb):            # 1.1 across, 1.8 high, a flue up into the ceiling, firebox door and gauge on the front
        lathe(mb, [(0.0, 0.12), (0.5, 0.12), (0.55, 0.17), (0.55, 1.6), (0.5, 1.72), (0.3, 1.79), (0.0, 1.81)], 24, "body",
              center=V((0, 0, 0)))
        for z in (0.35, 0.98, 1.55):
            torus(mb, (0, 0, z), 0.553, 0.012, "band", 32, 5, "z")
        for k in range(4):
            a = math.pi / 4 + k * math.pi / 2
            cyl(mb, (math.cos(a) * 0.4, math.sin(a) * 0.4, 0.0), 0.045, 0.13, "band", 8)
        cyl(mb, (0, 0, 1.78), 0.1, 0.95, "flue", 12)
        box(mb, (-0.2, -0.58, 0.3), (0.2, -0.5, 0.62), "door")
        rod(mb, (0.12, -0.6, 0.46), (0.12, -0.66, 0.46), 0.012, "steel", 6)
        rod(mb, (0.06, -0.66, 0.46), (0.18, -0.66, 0.46), 0.01, "steel", 6)
        cyl(mb, (0.25, -0.62, 1.25), 0.07, 0.08, "steel", 14, "y")
        cyl(mb, (0.25, -0.625, 1.25), 0.058, 0.004, "dial", 14, "y")
        rod(mb, (0.25, -0.53, 1.25), (0.25, -0.56, 1.25), 0.012, "steel", 6)
        for (x, z) in ((-0.55, 1.3), (0.55, 0.7)):     # pipes out of the sides
            cyl(mb, (x - (0.3 if x < 0 else 0), 0, z), 0.045, 0.3, "body", 10, "x")
    out(d, "boiler", {"body": M((0.3, 0.2, 0.15), 0.7, 0.4, k="metal"), "band": M((0.22, 0.15, 0.11), 0.6, 0.5, k="metal"),
                      "flue": M((0.2, 0.2, 0.2), 0.6, 0.5, k="metal"), "door": M((0.12, 0.1, 0.09), 0.6, 0.5),
                      "steel": STEEL, "dial": M((0.9, 0.88, 0.8), 0.3)}, boiler)

    def pipe_bundle(mb):       # three pipes, floor to 2.6, two straps; origin at the middle one's foot
        for i, c in enumerate(("p0", "p1", "p2")):
            x = -0.12 + i * 0.12
            cyl(mb, (x, 0, 0.0), 0.04, 2.6, c, 12)
            cyl(mb, (x, 0, 0.0), 0.065, 0.03, c, 12)
        for z in (0.9, 1.9):
            box(mb, (-0.18, -0.05, z - 0.02), (0.18, 0.05, z + 0.02), "strap")
    out(d, "pipe_bundle", {"p0": M((0.35, 0.3, 0.25), 0.6, 0.4, k="metal"), "p1": M((0.31, 0.27, 0.22), 0.6, 0.4, k="metal"),
                           "p2": M((0.28, 0.24, 0.2), 0.6, 0.4, k="metal"), "strap": STRUT}, pipe_bundle)

    def sagging_pipes(mb):     # two pipes 8 m along Godot Z, sagging between the hangers; origin on the floor below the first
        for (x, z0, r, m) in ((0.0, 2.05, 0.06, "p0"), (0.25, 1.93, 0.05, "p1")):
            pts = [V((x, -4.0 + k * 0.5, z0 - 0.07 * math.sin(math.pi * (k % 4) / 4))) for k in range(17)]
            mb.tube(pts, [r] * len(pts), 12, m, [], cap_end=True, cap_start=True)
            for k in (0, 4, 8, 12, 16):
                p = pts[k]
                torus(mb, p, r + 0.008, 0.006, "hanger", 12, 4, "y")
                rod(mb, p + V((0, 0, r)), p + V((0, 0, 0.7)), 0.008, "hanger", 5)
    out(d, "sagging_pipes", {"p0": M((0.3, 0.33, 0.3), 0.55, 0.5, k="metal"), "p1": M((0.27, 0.3, 0.27), 0.55, 0.5, k="metal"),
                             "hanger": STEEL}, sagging_pipes)

    def tall_cabinet(mb):      # 1.2 wide, 0.5 deep, 2.0 high: double doors, louvres, a padlock
        rounded_box(mb, V((0, 0, 1.0)), (1.2, 0.5, 2.0), 0.015, "body")
        slab(mb, 0, -0.252, 1.0, 0.006, 0.004, 1.9, "gap")
        for s in (-1, 1):
            for k in range(6):
                slab(mb, s * 0.3, -0.253, 1.65 + k * 0.035, 0.36, 0.004, 0.012, "gap")
            slab(mb, s * 0.3, -0.253, 0.3, 0.36, 0.004, 0.2, "label" if s < 0 else "body")
        for s in (-1, 1):
            box(mb, (s * 0.04 - 0.01, -0.28, 0.95), (s * 0.04 + 0.01, -0.25, 1.15), "steel")
        torus(mb, (0, -0.285, 1.02), 0.02, 0.004, "steel", 10, 4, "y")
        box(mb, (-0.025, -0.3, 0.95), (0.025, -0.285, 1.0), "brass")
    out(d, "tall_cabinet", {"body": M((0.3, 0.35, 0.35), 0.45, 0.6, k="metal"), "gap": DARK, "label": PAPER, "steel": STEEL,
                            "brass": BRASS}, tall_cabinet)
