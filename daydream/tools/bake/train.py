"""THE 0:37: one carriage. Yellow doors, blue benches, lit panels along both sides of the ceiling."""
from kit import *

W, H, L = 1.42, 2.26, 8.0           # half the width, the height, half the length
DOORS = (-5.4, 0.0, 5.4)
DOOR_W, DOOR_H = 1.3, 1.95


def build():
    wall = mat("wall", (0.80, 0.80, 0.76), 0.5, noise=0.12, noise_scale=2.2)
    trim = mat("trim", (0.62, 0.62, 0.58), 0.45, noise=0.1)
    ceil = mat("ceil", (0.86, 0.85, 0.80), 0.6, noise=0.08, noise_scale=1.4)
    yellow = mat("yellow", (0.93, 0.66, 0.16), 0.4, noise=0.14, noise_scale=2.6)
    rubber = mat("rubber", (0.10, 0.10, 0.10), 0.7)
    black = mat("black", (0.07, 0.07, 0.075), 0.6)
    lamp = mat("lamp", (1.0, 0.94, 0.80), 0.5, emit=1.9)
    seat = mat("seat", (0.44, 0.66, 0.74), 0.45, noise=0.16, noise_scale=4.0)
    steel = mat("steel", (0.66, 0.67, 0.66), 0.35, noise=0.1)
    floor = mat("floor", (0.33, 0.36, 0.31), 0.7, noise=0.3, noise_scale=1.6)
    paper = mat("paper", (0.90, 0.88, 0.80), 0.8)

    box((0, -0.03, 0), (W * 2, 0.06, L * 2), floor, "shell", density=0.8)
    # ---- the sides
    windows = []
    for a, b in ((-8.0, -5.4), (-5.4, 0.0), (0.0, 5.4), (5.4, 8.0)):
        z0 = a + (0.85 if a > -8.0 else 0.25); z1 = b - (0.85 if b < 8.0 else 0.25)
        n = 2 if z1 - z0 > 2.5 else 1
        w = (z1 - z0) / n
        for i in range(n): windows.append((z0 + w * (i + 0.5), w - 0.16))
    for s in (-1, 1):
        holes = [rrect(d, DOOR_H * 0.5, DOOR_W, DOOR_H, 0.08, 4) for d in DOORS] + [rrect(c, 1.42, w, 0.86, 0.13) for c, w in windows]
        sheet([(-L, 0.004), (L, 0.004), (L, 2.02), (-L, 2.02)], holes, 0.05, (s * (W + 0.02), 0, 0), "x", wall, "shell")
        for c, w in windows:
            sheet(rrect(c, 1.42, w + 0.07, 0.93, 0.16), [rrect(c, 1.42, w - 0.02, 0.84, 0.12)], 0.02, (s * (W - 0.012), 0, 0), "x", rubber, "shell", 0.6)
            tube([(s * (W + 0.0), 1.70, c - w * 0.5), (s * (W + 0.0), 1.70, c + w * 0.5)], 0.012, rubber, "shell", 6, 0.6)
        for d in DOORS:
            for k in (-1, 1):
                c = d + k * DOOR_W * 0.25
                sheet(rrect(c, DOOR_H * 0.5, DOOR_W * 0.5 - 0.008, DOOR_H - 0.01, 0.05, 3), [rrect(c, 1.32, 0.36, 0.88, 0.17)], 0.03, (s * (W + 0.06), 0, 0), "x", yellow, "shell", 1.2, 0.004)
                sheet(rrect(c, 1.32, 0.42, 0.94, 0.2), [rrect(c, 1.32, 0.35, 0.87, 0.165)], 0.012, (s * (W + 0.04), 0, 0), "x", rubber, "shell", 0.6)
            box((s * (W + 0.045), 0.97, d), (0.012, 1.9, 0.016), rubber, "shell", density=0.5)
            box((s * (W - 0.02), 0.02, d), (0.10, 0.03, DOOR_W), trim, "shell", 0.006)
            box((s * (W - 0.01), 1.985, d), (0.03, 0.07, DOOR_W + 0.1), trim, "shell", 0.005)
        # the cove, and its lit panels
        profile([(s * W, 2.0), (s * 0.60, H), (s * 0.60, H + 0.03), (s * (W + 0.03), 2.03)], -L, L, ceil, "shell", smooth=False)
        ax, ay = s * (W - 0.10), 2.028; bx, by = s * 0.70, 2.226
        n = 15; step = (2 * L - 0.3) / n
        for i in range(n):
            z = -L + 0.15 + step * (i + 0.5); h = step * 0.5 - 0.06
            nx, ny = -s * 0.03, -0.035
            v = [(ax, ay, z - h), (ax, ay, z + h), (bx, by, z + h), (bx, by, z - h)]
            v += [(p[0] + nx, p[1] + ny, p[2]) for p in v]
            box((s * (W + 0.70 - 0.1) * 0.5, 2.127 - 0.01, z + step * 0.5), (0.02, 0.02, 0.035), trim, "fit", density=0.4)
            mesh("panel", v, [(4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], lamp, "fit", 0.7)
        # rails: a long one under the ceiling, loops at the bench ends, straps
        tube([(s * 0.66, 2.0, -L + 0.3), (s * 0.66, 2.0, L - 0.3)], 0.017, steel, "fit", 10, 0.7)
        for i in range(9): tube([(s * 0.66, 2.0, -7.2 + i * 1.8), (s * 0.63, H - 0.01, -7.2 + i * 1.8)], 0.012, steel, "fit", 8, 0.7)
        for i in range(24):
            z = -7.4 + i * 0.64
            if min(abs(z - d) for d in DOORS) < 0.75: continue
            tube([(s * 0.66, 2.0, z), (s * 0.66, 1.82, z)], 0.007, black, "fit", 6, 0.5)
            tube([(s * 0.66, 1.82, z), (s * 0.66, 1.72, z - 0.055), (s * 0.66, 1.72, z + 0.055)], 0.009, seat, "fit", 6, 0.6, closed=True)
    # ---- benches
    for a, b in ((-7.9, -6.25), (-4.55, -0.85), (0.85, 4.55), (6.25, 7.9)):
        for s in (-1, 1):
            n = round((b - a) / 0.47); w = (b - a) / n
            for i in range(n):
                p = [(0.03, 0.42), (0.03, 0.93), (0.055, 0.965), (0.09, 0.955), (0.115, 0.90), (0.15, 0.56), (0.19, 0.49), (0.26, 0.465), (0.47, 0.475), (0.52, 0.455), (0.535, 0.42), (0.51, 0.385), (0.30, 0.37)]
                o = profile([(s * (W - d), y) for d, y in p], a + i * w + 0.008, a + (i + 1) * w - 0.008, seat, "fit", density=1.15)
            box((s * (W - 0.26), 0.19, (a + b) * 0.5), (0.36, 0.36, b - a - 0.1), trim, "fit", density=0.6)
            col((s * (W - 0.27), 0.24, (a + b) * 0.5), (0.54, 0.48, b - a))
            for z in ([b] if a < -7 else [a] if b > 7 else [a, b]):
                x = s * (W - 0.60)
                tube([(s * W, 0.78, z), (x, 0.78, z), (x, 1.92, z), (s * W, 1.92, z)], 0.017, steel, "fit", 10, 0.8, round_corners=0.16)
                tube([(s * W, 0.30, z), (x, 0.30, z), (x, 0.80, z)], 0.017, steel, "fit", 10, 0.8, round_corners=0.12)
                tube([(s * W, 1.30, z), (x, 1.30, z)], 0.013, steel, "fit", 8, 0.7)
    # ---- the ceiling's middle: a dark grille
    sheet([(-0.62, -L), (0.62, -L), (0.62, L), (-0.62, L)], [], 0.03, (0, H + 0.015, 0), "y", ceil, "shell")
    box((0, H - 0.004, 0), (0.62, 0.02, 15.0), black, "shell", density=0.5)
    for i in range(11): box((-0.28 + i * 0.056, H - 0.03, 0), (0.016, 0.04, 14.9), black, "shell", density=0.35)
    for s in (-1, 1): box((s * 0.33, H - 0.025, 0), (0.03, 0.05, 15.0), trim, "shell", density=0.5)
    # ---- the ends, each with a yellow door
    for s in (-1, 1):
        z = s * L
        sheet([(-W, 0), (W, 0), (W, 2.0), (0.6, H), (-0.6, H), (-W, 2.0)], [rrect(0, 0.98, 0.78, 1.94, 0.10, 5), rrect(-1.0, 1.42, 0.52, 0.86, 0.12), rrect(1.0, 1.42, 0.52, 0.86, 0.12)], 0.05, (0, 0, z), "z", wall, "shell")
        for c in (-1.0, 1.0): sheet(rrect(c, 1.42, 0.58, 0.92, 0.15), [rrect(c, 1.42, 0.50, 0.84, 0.11)], 0.02, (0, 0, z - s * 0.03), "z", rubber, "shell", 0.6)
        sheet(rrect(0, 0.98, 0.77, 1.93, 0.10, 5), [rrect(0, 1.36, 0.46, 0.92, 0.18)], 0.035, (0, 0, z + s * 0.02), "z", yellow, "shell", 1.4, 0.004)
        sheet(rrect(0, 1.36, 0.53, 0.99, 0.21), [rrect(0, 1.36, 0.45, 0.91, 0.175)], 0.014, (0, 0, z - s * 0.002), "z", rubber, "shell", 0.7)
        sheet(rrect(0, 0.99, 0.90, 2.0, 0.14, 5), [rrect(0, 0.975, 0.77, 1.935, 0.10, 5)], 0.03, (0, 0, z - s * 0.03), "z", trim, "shell", 0.8)
        tube([(0.27, 0.92, z - s * 0.01), (0.27, 0.92, z - s * 0.06), (0.27, 1.10, z - s * 0.06), (0.27, 1.10, z - s * 0.01)], 0.011, steel, "fit", 8, 1.0)
        box((0, 2.09, z - s * 0.04), (0.62, 0.13, 0.03), black, "fit", 0.01)
        col((0, 1.1, z), (W * 2 + 0.4, 2.4, 0.2))
    for s in (-1, 1):
        col((s * (W + 0.08), 1.1, 0), (0.2, 2.4, L * 2 + 0.4))
        for z in (-2.7, 2.7): box((s * (W - 0.006), 2.0 - 0.10, z), (0.008, 0.10, 2.6), paper, "shell", density=1.6)      # (the line map goes on these)
    col((0, -0.1, 0), (W * 2 + 0.4, 0.2, L * 2 + 0.4))
    # ---- a low sun through the right-hand windows
    sky((0.50, 0.62, 0.82), (0.98, 0.80, 0.66), (0.42, 0.46, 0.34), 1.0)
    sun((-0.82, -0.42, -0.34), 9.0, (1.0, 0.76, 0.48), 1.0)


if __name__ == "__main__":
    fast = "look" in sys.argv
    reset("train", 40); build()
    if fast:
        look(sys.argv[-1], (0, 1.25, 6.6), (0, 0.95, -4), 78, (420, 520), 1.0, 40)
    else:
        eyes = [(x, y, z) for z in np.linspace(-7.6, 7.6, 9) for x in (-0.75, 0.0, 0.75) for y in (0.5, 1.2, 1.75)]
        a = ready("shell", eyes); b = ready("fit", eyes)
        bake(a, 2048, OUT + "/train_shell.png"); bake(b, 2048, OUT + "/train_fit.png"); look(OUT + "/train_pano.png", (0, 1.25, 0), (0, 1.25, -5), size=(1024, 512), samples=64, pano=True); export("train", ["shell", "fit"])
