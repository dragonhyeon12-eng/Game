"""THE ROOM ABOVE THE CLOUDS: one green chair, a wide window, and the sun crossing the floor."""
from kit import *

W, D, H = 4.6, 4.6, 3.7
CHAIR = (0.15, 0.0, -2.9)


def chair(at, rot, green, steel, group):
    n0 = set(bpy.data.objects)
    box((0, 0.445, 0), (0.50, 0.085, 0.48), green, group, 0.035, 2.0, segs=3)
    box((0, 0.80, -0.235), (0.46, 0.36, 0.055), green, group, 0.025, 2.0, segs=3)
    for s in (-1, 1):
        x = s * 0.275
        tube([(x, 0.0, 0.23), (x, 0.655, 0.20), (x, 0.665, -0.10), (x * 0.93, 0.62, -0.24)], 0.013, steel, group, 10, 1.6, round_corners=0.07)
        tube([(x * 0.9, 0.0, -0.30), (x * 0.9, 0.42, -0.21), (x * 0.86, 0.96, -0.27)], 0.013, steel, group, 10, 1.6, round_corners=0.05)
        box((x, 0.675, 0.05), (0.045, 0.022, 0.25), steel, group, 0.01, 1.6)
        tube([(x, 0.385, 0.215), (x * 0.9, 0.385, -0.215)], 0.010, steel, group, 8, 1.2)
        for z, xx in ((0.23, x), (-0.30, x * 0.9)): lathe([(0.0, 0.0), (0.018, 0.0), (0.018, 0.02), (0.0, 0.02)], (xx, 0, z), steel, group, 10)
    tube([(-0.275, 0.385, 0.215), (0.275, 0.385, 0.215)], 0.010, steel, group, 8, 1.2); tube([(-0.25, 0.385, -0.215), (0.25, 0.385, -0.215)], 0.010, steel, group, 8, 1.2)
    place(set(bpy.data.objects) - n0, at, rot)


def place(objs, at, rot):
    m = Matrix.Translation(g(*at)) @ Matrix.Rotation(math.radians(rot), 4, "Z")
    for o in objs: o.matrix_world = m @ o.matrix_world


def build(state):
    wall = mat("wall", (0.92, 0.81, 0.81), 0.85, noise=0.05, noise_scale=1.0)
    ceil = mat("ceil", (0.92, 0.88, 0.90), 0.9)
    floor = mat("floor", (0.84, 0.77, 0.84), 0.4, noise=0.05, noise_scale=1.2)
    dark = mat("skirt", (0.22, 0.16, 0.24), 0.6)
    white = mat("white", (0.93, 0.89, 0.88), 0.6)
    orange = mat("mullion", (0.86, 0.45, 0.24), 0.5)
    green = mat("green", (0.05, 0.33, 0.28), 0.6, noise=0.15, noise_scale=9.0)
    steel = mat("steel", (0.42, 0.36, 0.40), 0.4)
    yellow = mat("yellow", (0.93, 0.70, 0.24), 0.45, noise=0.1, noise_scale=2.6)
    box((0, -0.05, 0), (2 * W, 0.1, 2 * D), floor, "room", density=1.25)
    box((0, H + 0.1, 0), (2 * W + 0.8, 0.2, 2 * D + 0.8), ceil, "room", density=0.5)
    for s in (-1, 1): box((s * (W + 0.15), H * 0.5, 0), (0.3, H, 2 * D + 0.6), wall, "room", density=0.7)
    wx, y0, y1 = 3.7, 1.02, 3.42
    sheet([(-W, 0), (W, 0), (W, H), (-W, H)], [rrect(0, (y0 + y1) * 0.5, 2 * wx, y1 - y0, 0.01, 1)], 0.34, (0, 0, -D - 0.17), "z", wall, "room")
    sheet([(-W, 0), (W, 0), (W, H), (-W, H)], [rrect(-2.4, 1.0, 1.0, 2.0, 0.02, 1)], 0.3, (0, 0, D + 0.15), "z", wall, "room", 0.7)
    for y, h in ((y0 - 0.02, 0.05), (y1 + 0.02, 0.05)): box((0, y, -D - 0.12), (2 * wx + 0.1, h, 0.34), white, "room", 0.008)
    for x in (-wx, wx): box((x, (y0 + y1) * 0.5, -D - 0.12), (0.06, y1 - y0, 0.34), white, "room", 0.008)
    box((0.12, (y0 + y1) * 0.5, -D - 0.14), (0.11, y1 - y0, 0.12), orange, "room", 0.01)
    for s in (-1, 1): box((s * (W - 0.32), H * 0.5, -D + 0.35), (0.64, H, 0.7), wall, "room", 0.01)       # the piers either side
    # a radiator under the window with its pipe, a deep sill, a picture rail, two lamps on the ceiling that nobody's switched on, a socket
    for x0 in (-2.2, 2.2):
        for k in range(22): box((x0 - 0.945 + k * 0.09, 0.50, -D + 0.12), (0.074, 0.60, 0.10), white, "room", 0.022, 1.0, segs=2)
        for y in (0.24, 0.76): tube([(x0 - 1.0, y, -D + 0.12), (x0 + 1.0, y, -D + 0.12)], 0.024, white, "room", 10, 0.9)
        tube([(x0 + 0.98, 0.24, -D + 0.12), (x0 + 1.10, 0.24, -D + 0.12), (x0 + 1.10, 0.0, -D + 0.12)], 0.013, steel, "room", 8, 0.9, round_corners=0.03); lathe([(0.0, 0.0), (0.024, 0.0), (0.026, 0.05), (0.0, 0.06)], (x0 + 1.10, 0.27, -D + 0.12), white, "room", 12)
        for s in (-0.7, 0.7): box((x0 + s, 0.10, -D + 0.12), (0.03, 0.20, 0.05), white, "room", 0.004)
    box((0, y0 - 0.055, -D + 0.10), (2 * wx + 0.30, 0.035, 0.26), white, "room", 0.010, 1.0)
    for s in (-1, 1): box((s * (W - 0.012), 2.62, 0.35), (0.024, 0.045, 2 * D - 0.7), white, "room", 0.008)
    for z in (-1.1, 2.0):
        box((0, H - 0.02, z), (2.5, 0.04, 0.13), white, "room", 0.008); tube([(-1.18, H - 0.085, z), (1.18, H - 0.085, z)], 0.019, mat("tube", (0.96, 0.95, 0.94), 0.25), "room", 10, 1.0)
        for s in (-1, 1): box((s * 1.20, H - 0.07, z), (0.035, 0.08, 0.06), white, "room", 0.006)
    box((-1.62, 1.18, D - 0.008), (0.085, 0.13, 0.014), white, "room", 0.004, 1.2); box((-1.62, 1.18, D - 0.018), (0.030, 0.05, 0.010), white, "room", 0.003, 1.2)
    sheet(rrect(-2.4, 1.03, 1.18, 2.10, 0.02, 2), [rrect(-2.4, 0.99, 0.99, 2.0, 0.02, 2)], 0.05, (0, 0, D - 0.01), "z", white, "room", 1.0); lathe([(0.0, 0.0), (0.028, 0.0), (0.028, 0.02), (0.0, 0.03)], (-2.02, 0.95, D + 0.03), steel, "room", 12, 1.4)
    t = 0.13
    box((0, t * 0.5, -D + 0.012), (2 * W - 1.28, t, 0.024), dark, "room")
    for s in (-1, 1):
        box((s * (W - 0.012), t * 0.5, 0.35), (0.024, t, 2 * D - 0.7), dark, "room")
        box((s * (W - 0.32), t * 0.5, -D + 0.712), (0.664, t, 0.024), dark, "room"); box((s * (W - 0.652), t * 0.5, -D + 0.36), (0.024, t, 0.72), dark, "room")
    box((-3.77, t * 0.5, D - 0.012), (1.66, t, 0.024), dark, "room"); box((1.38, t * 0.5, D - 0.012), (6.44, t, 0.024), dark, "room")
    sheet(rrect(-2.4, 1.0, 0.98, 1.98, 0.02, 2), [rrect(-2.4, 1.38, 0.5, 0.92, 0.2)], 0.05, (0, 0, D + 0.08), "z", yellow, "room", 1.2)
    chair(CHAIR, 180.0, green, steel, "chair")
    col((0, H * 0.5, -D), (2 * W, H, 0.5)); col((0, H * 0.5, D + 0.1), (2 * W, H, 0.3)); col((0, -0.1, 0), (2 * W, 0.2, 2 * D)); col((CHAIR[0], 0.45, CHAIR[2]), (0.6, 0.9, 0.6))
    for s in (-1, 1): col((s * (W + 0.1), H * 0.5, 0), (0.3, H, 2 * D)); col((s * (W - 0.32), H * 0.5, -D + 0.35), (0.7, H, 0.8))
    if state == 0:
        sky((0.44, 0.44, 0.80), (0.80, 0.74, 0.92), (0.80, 0.76, 0.94), 1.7); sun((-0.42, -0.50, 0.88), 9.0, (1.0, 0.88, 0.70), 0.5)
    else:                            # later: lower, rosier, from the other side
        sky((0.42, 0.40, 0.74), (0.98, 0.70, 0.70), (0.84, 0.72, 0.84), 1.5); sun((0.42, -0.34, 0.92), 7.0, (1.0, 0.76, 0.58), 0.6)


if __name__ == "__main__":
    if "look" in sys.argv:
        for st in (0, 1):
            reset("cloud", 40); build(st); look(sys.argv[-1].replace(".png", "%d.png" % st), (0.0, 1.55, 3.4), (0.05, 1.0, -4), 70, (480, 480), 1.0, 32)
    else:
        for st, tag in ((0, ""), (1, "_late")):
            reset("cloud", 40); build(st)
            eyes = [(x, y, z) for z in np.linspace(-3.6, 4.2, 6) for x in (-3.8, -1.3, 1.3, 3.8) for y in (0.7, 1.7)]
            a = ready("room", eyes); c = join("chair"); unwrap(c); bake(a, 2048, OUT + "/cloud_room%s.png" % tag); bake(c, 512, OUT + "/cloud_chair%s.png" % tag); c.hide_render = True
            look(OUT + "/cloud_pano%s.png" % tag, (0, 1.2, 0), (0, 1.2, -5), size=(1024, 512), samples=64, pano=True)
            if st == 0: export("cloud", ["room", "chair"])
