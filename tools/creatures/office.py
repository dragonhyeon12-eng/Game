"""The Backrooms' office and service corridors (models/props/*.glb): blinds, cubicle panels, keyboards, the desk
phone, the printer, the stopped clock, the propped glass doors, the lift doors, a mop bucket.
Face Godot +Z (Blender -Y), origin on the floor at the footprint centre unless noted.
"""
import math

from lib import *  # noqa: F401,F403

ALU = M((0.78, 0.78, 0.76), 0.35, 0.6)
SLAT = M((0.9, 0.89, 0.84), 0.35, 0.25)
CORD = M((0.86, 0.85, 0.8), 0.8)
PLASTIC_W = M((0.86, 0.85, 0.8), 0.45)
PLASTIC_G = M((0.42, 0.43, 0.44), 0.45, 0.2)
KEY = M((0.16, 0.16, 0.17), 0.5)
KEYCAP = M((0.22, 0.22, 0.23), 0.45)


def obox(mb, c, ax, ay, az, mat):
    """A box centred on c with half-extent vectors ax, ay, az (any orientation)."""
    c = V(c)
    ax, ay, az = V(ax), V(ay), V(az)
    if ax.cross(ay).dot(az) < 0:   # keep the corners right-handed so the faces wind outward
        ax = -ax
    p = [c + sx * ax + sy * ay + sz * az for sz in (-1, 1) for sy in (-1, 1) for sx in (-1, 1)]
    ids = [mb.add_vert(q, []) for q in p]     # one closed shell: the normals recalc then can't flip a side
    for q in ((0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3), (0, 4, 6, 2), (1, 3, 7, 5)):
        mb.add_face([ids[i] for i in q], [(0, 0), (1, 0), (1, 1), (0, 1)], mat, False)


def wedge(mb, x0, x1, lo, hi, slope_mat, side_mat):
    """A closed wedge across X: a sloping face from lo=(y, z) up to hi=(y, z), upright behind it at hi's y (a windscreen)."""
    (yl, zl), (yh, zh) = lo, hi
    p = [V((x, y, z)) for (y, z) in ((yl, zl), (yh, zh), (yh, zl)) for x in (x0, x1)]
    ids = [mb.add_vert(q, []) for q in p]       # A0 A1, B0 B1, C0 C1
    uv = [(0, 0), (1, 0), (1, 1), (0, 1)]
    mb.add_face([ids[i] for i in (0, 2, 3, 1)], uv, slope_mat, False)
    mb.add_face([ids[i] for i in (0, 1, 5, 4)], uv, side_mat, False)
    mb.add_face([ids[i] for i in (4, 5, 3, 2)], uv, side_mat, False)
    mb.add_face([ids[i] for i in (0, 4, 2)], uv[:3], side_mat, False)
    mb.add_face([ids[i] for i in (1, 3, 5)], uv[:3], side_mat, False)


def slat(mb, cz, w, depth, thick, tilt_deg, mat, cx=0.0):
    """A blind slat across X, tilted about its long axis."""
    t = math.radians(tilt_deg)
    obox(mb, (cx, 0, cz), (w / 2, 0, 0), (0, depth / 2 * math.cos(t), depth / 2 * math.sin(t)),
         (0, -thick / 2 * math.sin(t), thick / 2 * math.cos(t)), mat)


def build(d):
    # ---------------------------------------------------------------- the windows' blinds
    W, H = 2.36, 1.32          # origin at the bottom of the hanging blind, centred; faces +Z into the room

    def blind_rail(mb):
        slab(mb, 0, 0, H + 0.03, W + 0.04, 0.06, 0.055, "rail")
        for x in (-W / 2 + 0.03, W / 2 - 0.03):
            slab(mb, x, 0, H + 0.03, 0.025, 0.065, 0.06, "end")

    def venetian_blind(mb):
        blind_rail(mb)
        n = 16
        for k in range(n):
            slat(mb, 0.05 + k * (H - 0.07) / (n - 1), W, 0.05, 0.004, 28.0, "slat")
        slab(mb, 0, 0, 0.012, W, 0.05, 0.022, "rail")
        for x in (-0.85, 0.0, 0.85):
            for y in (-0.022, 0.022):
                rod(mb, (x, y, 0.0), (x, y, H + 0.01), 0.0012, "cord", 4)
        rod(mb, (W / 2 - 0.08, -0.04, H + 0.02), (W / 2 - 0.08, -0.04, 0.45), 0.002, "cord", 4)
        cyl(mb, (W / 2 - 0.08, -0.04, 0.38), 0.008, 0.07, "end", 8)
    out(d, "venetian_blind", {"rail": ALU, "end": PLASTIC_W, "slat": SLAT, "cord": CORD}, venetian_blind)

    def venetian_blind_up(mb):      # pulled up: the slats stacked under the rail, the cord hanging long
        blind_rail(mb)
        n = 16
        for k in range(n):
            slat(mb, H - 0.02 - k * 0.019, W, 0.05, 0.004, 4.0 + (k % 3) * 2.0, "slat")
        slab(mb, 0, 0, H - 0.02 - n * 0.019 - 0.01, W, 0.05, 0.022, "rail")
        for x in (-0.85, 0.0, 0.85):
            rod(mb, (x, -0.024, H - 0.35), (x, -0.024, H + 0.01), 0.0012, "cord", 4)
        rod(mb, (W / 2 - 0.08, -0.04, H + 0.02), (W / 2 - 0.08, -0.04, 0.05), 0.002, "cord", 4)
        cyl(mb, (W / 2 - 0.08, -0.04, -0.02), 0.008, 0.07, "end", 8)
    out(d, "venetian_blind_up", {"rail": ALU, "end": PLASTIC_W, "slat": SLAT, "cord": CORD}, venetian_blind_up)

    # ---------------------------------------------------------------- the pods
    def cubicle(length):
        def fn(mb):
            T, PH = 0.05, 1.24
            for x in (-length / 2 + 0.02, length / 2 - 0.02):
                slab(mb, x, 0, PH / 2, 0.04, T + 0.012, PH, "alu")
            slab(mb, 0, 0, PH - 0.012, length, T + 0.02, 0.03, "alu")
            slab(mb, 0, 0, 0.035, length - 0.08, T + 0.006, 0.07, "base")
            slab(mb, 0, 0, PH / 2 + 0.03, length - 0.07, T, PH - 0.1, "fabric")
            # stitched seams down the panel every 1.2 m
            k = -length / 2 + 1.2
            while k < length / 2 - 0.3:
                slab(mb, k, 0, PH / 2 + 0.03, 0.012, T + 0.004, PH - 0.1, "seam")
                k += 1.2
            for x in (-length / 2 + 0.15, length / 2 - 0.15):
                slab(mb, x, 0, 0.008, 0.12, 0.3, 0.016, "base")
        return fn
    mats = {"alu": ALU, "base": PLASTIC_G, "fabric": M((0.4, 0.43, 0.48), 0.9), "seam": M((0.33, 0.35, 0.4), 0.9)}
    out(d, "cubicle_long", mats, cubicle(4.1))
    out(d, "cubicle_short", mats, cubicle(1.9))

    def keyboard(mb):          # on the desk: origin under its middle; keys toward +Z
        rounded_box(mb, V((0, 0, 0.011)), (0.46, 0.15, 0.022), 0.006, "case")
        for r in range(5):
            y = -0.055 + r * 0.026
            n = 14 if r < 4 else 0
            for k in range(n):
                slab(mb, -0.205 + k * 0.0315, y, 0.025, 0.026, 0.022, 0.008, "key")
        slab(mb, 0, 0.051, 0.025, 0.17, 0.022, 0.008, "key")               # the space bar
        slab(mb, -0.17, 0.051, 0.025, 0.06, 0.022, 0.008, "key")
        slab(mb, 0.17, 0.051, 0.025, 0.06, 0.022, 0.008, "key")
    out(d, "keyboard", {"case": KEY, "key": KEYCAP}, keyboard)

    def desk_phone(mb):        # the handset on top, the keypad toward +Z
        P = [V((x, y, z)) for x, y, z in ((-0.1, -0.09, 0.0), (0.1, -0.09, 0.0), (0.1, 0.1, 0.0), (-0.1, 0.1, 0.0),
                                           (-0.1, -0.09, 0.035), (0.1, -0.09, 0.035), (0.1, 0.1, 0.075), (-0.1, 0.1, 0.075))]
        for q in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (2, 3, 7, 6), (0, 4, 7, 3), (1, 2, 6, 5)):
            mb.add_face([mb.add_vert(P[i], []) for i in q], [(0, 0), (1, 0), (1, 1), (0, 1)], "body", False)
        for r in range(4):
            for c in range(3):
                obox(mb, (-0.055 + c * 0.03, -0.065 + r * 0.022, 0.04 + r * 0.0085), (0.011, 0, 0), (0, 0.008, 0.002), (0, -0.0015, 0.004), "key")
        for k in range(4):
            obox(mb, (0.05, -0.065 + k * 0.022, 0.04 + k * 0.0085), (0.014, 0, 0), (0, 0.007, 0.002), (0, -0.0015, 0.004),
                 "led" if k == 3 else "key")
        rounded_box(mb, V((0, 0.075, 0.1)), (0.21, 0.055, 0.04), 0.016, "body")          # the handset
        for x in (-0.085, 0.085):
            rounded_box(mb, V((x, 0.07, 0.083)), (0.05, 0.065, 0.03), 0.012, "body")
        pts = [V((-0.1, 0.09, 0.08))] + [V((-0.13 - 0.01 * k, 0.05 - 0.012 * k + 0.012 * math.sin(k * 1.9), 0.01 + 0.006 * math.cos(k * 1.9))) for k in range(10)]
        mb.tube(pts, [0.004] * len(pts), 5, "cord", [])
    out(d, "desk_phone", {"body": M((0.18, 0.18, 0.19), 0.4), "key": M((0.75, 0.74, 0.7), 0.4),
                          "led": M((0.9, 0.12, 0.1), 0.3, 0, 2.5), "cord": M((0.12, 0.12, 0.13), 0.5)}, desk_phone)

    def office_printer(mb):    # a cabinet with the printer on top; paper comes out the front (+Z) at 0.83
        box(mb, (-0.35, -0.3, 0.0), (0.35, 0.3, 0.8), "cab", 0.5)
        for k in range(2):
            z = 0.06 + k * 0.36
            slab(mb, 0, -0.302, z + 0.16, 0.64, 0.004, 0.32, "drawer")
            slab(mb, 0, -0.31, z + 0.28, 0.2, 0.016, 0.02, "handle")
        rounded_box(mb, V((0, 0.02, 0.97)), (0.62, 0.52, 0.3), 0.035, "body")
        slab(mb, 0, -0.27, 0.86, 0.46, 0.06, 0.04, "slot")
        slab(mb, 0, -0.34, 0.83, 0.32, 0.16, 0.008, "tray")
        slab(mb, 0, 0.14, 1.125, 0.5, 0.36, 0.012, "lid")
        slab(mb, 0.2, -0.2, 1.125, 0.16, 0.1, 0.016, "panel")
        slab(mb, 0.18, -0.21, 1.134, 0.07, 0.04, 0.002, "screen")
        for k in range(3):
            cyl(mb, (0.245, -0.235 + k * 0.022, 1.133), 0.005, 0.004, "led" if k == 0 else "key", 8)
        slab(mb, -0.33, 0.0, 0.5, 0.008, 0.2, 0.06, "vent")
    out(d, "office_printer", {"cab": M((0.45, 0.45, 0.46), 0.4, 0.5), "drawer": M((0.5, 0.5, 0.51), 0.4, 0.5), "handle": CHROME,
                              "body": PLASTIC_W, "slot": M((0.12, 0.12, 0.13), 0.6), "tray": M((0.3, 0.3, 0.31), 0.5),
                              "lid": M((0.25, 0.25, 0.26), 0.4), "panel": M((0.3, 0.3, 0.32), 0.4),
                              "screen": M((0.35, 0.6, 0.45), 0.2, 0, 1.2), "led": M((0.2, 0.9, 0.3), 0.3, 0, 2.5),
                              "key": M((0.6, 0.6, 0.6), 0.4), "vent": KEY}, office_printer)

    def led_clock(mb):         # wall: back on y=0 (Godot: its back to the wall, face toward +Z), 0.5 x 0.2
        rounded_box(mb, V((0, -0.014, 0.0)), (0.5, 0.028, 0.2), 0.012, "case")
        slab(mb, 0, -0.0285, 0.0, 0.44, 0.002, 0.15, "screen")
        cyl(mb, (0, -0.002, 0.11), 0.01, 0.03, "case", 8)
    out(d, "led_clock", {"case": M((0.06, 0.06, 0.065), 0.4), "screen": M((0.08, 0.015, 0.012), 0.15)}, led_clock)

    def glass_door(mb):        # 0.98 x 2.28, frameless glass with rails top and bottom, a bar each side at 1.0
        slab(mb, 0, 0, 1.14, 0.97, 0.012, 2.2, "glass")
        for z in (0.04, 2.24):
            slab(mb, 0, 0, z, 0.98, 0.04, 0.08, "alu")
        for y in (-0.045, 0.045):
            rod(mb, (-0.3, y, 1.0), (0.3, y, 1.0), 0.016, "steel", 10)
            for x in (-0.3, 0.3):
                rod(mb, (x, y, 1.0), (x, 0, 1.0), 0.01, "steel", 8)
        slab(mb, 0, -0.007, 1.45, 0.3, 0.002, 0.06, "decal")
        slab(mb, 0, 0.007, 1.45, 0.3, 0.002, 0.06, "decal")
    out(d, "glass_door", {"glass": M((0.7, 0.82, 0.84), 0.05, 0.0, 0.0, 0.25, True), "alu": ALU, "steel": CHROME,
                          "decal": M((0.85, 0.87, 0.88), 0.4, 0, 0, 0.7)}, glass_door)

    def lift_door(mb):         # one leaf, 0.84 x 2.2, brushed steel
        slab(mb, 0, 0, 1.1, 0.84, 0.05, 2.2, "steel")
        for y in (-0.026, 0.026):
            slab(mb, 0.0, y, 1.1, 0.8, 0.002, 2.14, "brushed")
            slab(mb, 0, y, 0.12, 0.8, 0.004, 0.2, "kick")
    out(d, "lift_door", {"steel": M((0.55, 0.56, 0.57), 0.35, 0.85, k="metal"), "brushed": M((0.66, 0.67, 0.68), 0.28, 0.9, k="metal"),
                         "kick": M((0.4, 0.41, 0.42), 0.5, 0.8)}, lift_door)

    def mop_bucket(mb):        # a yellow bucket on castors with its wringer, the mop leaning in it
        lathe(mb, [(0.0, 0.06), (0.17, 0.06), (0.2, 0.36), (0.21, 0.37), (0.19, 0.37), (0.165, 0.08), (0.0, 0.08)], 20, "yellow",
              center=V((0, 0, 0)))
        for k in range(4):
            a = k * math.pi / 2 + math.pi / 4
            cyl(mb, (math.cos(a) * 0.16, math.sin(a) * 0.16, 0.0), 0.025, 0.06, "black", 8)
        box(mb, (-0.12, 0.08, 0.36), (0.12, 0.2, 0.5), "grey", 0.3)
        rod(mb, (0.0, 0.14, 0.5), (0.0, 0.14, 0.75), 0.012, "grey")
        rod(mb, (-0.06, 0.14, 0.75), (0.06, 0.14, 0.75), 0.014, "black")
        mb.tube([V((-0.19, 0.0, 0.36)), V((0.0, 0.05, 0.5)), V((0.19, 0.0, 0.36))], [0.006] * 3, 6, "grey", [])
        top = V((-0.12, -0.18, 1.45))
        foot = V((0.02, -0.02, 0.1))
        rod(mb, top, foot, 0.012, "handle", 8)
        for k in range(14):
            a = k * 2 * math.pi / 14
            tip = foot + V((math.cos(a) * 0.09, math.sin(a) * 0.09, -0.05))
            rod(mb, foot + V((0, 0, 0.05)), tip, 0.008, "mop", 4)
    out(d, "mop_bucket", {"yellow": M((0.85, 0.68, 0.12), 0.45), "black": RUBBER, "grey": M((0.4, 0.4, 0.41), 0.5, 0.3),
                          "handle": M((0.55, 0.42, 0.28), 0.6, k="wood"), "mop": M((0.75, 0.72, 0.62), 0.95)}, mop_bucket)
