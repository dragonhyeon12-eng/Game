"""THE ROOM ABOVE THE CLOUDS: one green chair, a wide window, and the sun crossing the floor."""
from kit import *

W, D, H = 4.6, 4.6, 3.7
CHAIR = (0.15, 0.0, -2.9)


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
    for x0 in (-2.2, 2.2): stand("long_radiator", (x0, 0, -D))
    box((0, y0 - 0.055, -D + 0.10), (2 * wx + 0.30, 0.035, 0.26), white, "room", 0.010, 1.0)
    for s in (-1, 1): box((s * (W - 0.012), 2.62, 0.35), (0.024, 0.045, 2 * D - 0.7), white, "room", 0.008)
    for z in (-1.1, 2.0): stand("tube_light", (0, H, z))
    stand("socket", (1.45, 0.34, D), math.pi); stand("socket", (-4.6, 0.34, -1.4), math.pi / 2)
    stand("door_frame", (-2.4, 0, D + 0.045), math.pi); stand("yellow_door", (-2.4, 0, D + 0.06), math.pi); stand("steel_chair", CHAIR, math.pi)
    t = 0.13
    box((0, t * 0.5, -D + 0.012), (2 * W - 1.28, t, 0.024), dark, "room")
    for s in (-1, 1):
        box((s * (W - 0.012), t * 0.5, 0.35), (0.024, t, 2 * D - 0.7), dark, "room")
        box((s * (W - 0.32), t * 0.5, -D + 0.712), (0.664, t, 0.024), dark, "room"); box((s * (W - 0.652), t * 0.5, -D + 0.36), (0.024, t, 0.72), dark, "room")
    box((-3.77, t * 0.5, D - 0.012), (1.66, t, 0.024), dark, "room"); box((1.38, t * 0.5, D - 0.012), (6.44, t, 0.024), dark, "room")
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
            a = ready("room", eyes); bake(a, 2048, OUT + "/cloud_room%s.png" % tag)
            look(OUT + "/cloud_pano%s.png" % tag, (0, 1.2, 0), (0, 1.2, -5), size=(1024, 512), samples=64, pano=True)
            light_models("cloud", more=st == 0)
            if st == 0: export("cloud", ["room"])
