"""THE LONG POOL: a pink room with a pool in it, open at the far end to the sea and the last of the sun."""
from kit import *

W, H = 3.6, 4.6                      # half the width; the height
Z0, Z1 = 3.0, -17.0                  # the back wall, the open end
PW, PZ0, PZ1 = 2.05, 0.6, -15.6      # the pool: half its width, from, to
DEEP = 1.7
OPEN = (-2.05, 3.6)                  # the opening in the far wall, x from, to
KERB = 0.34


def build(state):
    plaster = mat("plaster", (0.95, 0.83, 0.82), 0.85, noise=0.07, noise_scale=1.1)
    floor = mat("stone", (0.94, 0.82, 0.77), 0.8, noise=0.10, noise_scale=1.6)
    pale = mat("kerb", (0.96, 0.92, 0.90), 0.7, noise=0.06, noise_scale=2.0)
    basin = mat("basin", (0.50, 0.66, 0.62), 0.7, noise=0.08, noise_scale=1.0, tiles=(0.3, 0.3, 0.012, (0.40, 0.55, 0.52), "floor"))
    basinw = mat("basinw", (0.54, 0.69, 0.65), 0.7, noise=0.08, noise_scale=1.0)
    steel = mat("brass", (0.86, 0.72, 0.58), 0.3, noise=0.05)
    yellow = mat("yellow", (0.93, 0.70, 0.24), 0.45, noise=0.1, noise_scale=2.6)
    zm = (Z0 + Z1) * 0.5; zl = Z0 - Z1
    # floor either side, and behind
    for s in (-1, 1): box((s * (PW + KERB + W) * 0.5, -0.1, zm), (W - PW - KERB, 0.2, zl), floor, "room")
    box((0, -0.1, (Z0 + PZ0 + KERB) * 0.5), (2 * (PW + KERB), 0.2, Z0 - PZ0 - KERB), floor, "room")
    box((0, -0.1, (Z1 + PZ1 - KERB) * 0.5 - 0.4), (2 * (PW + KERB), 0.2, PZ1 - KERB - Z1 + 0.8), floor, "room")
    box((W + 1.35, -0.1, zm), (2.7, 0.2, zl), floor, "room", density=0.7)      # a ledge outside the arches
    # the kerb
    for s in (-1, 1): box((s * (PW + KERB * 0.5), 0.02, (PZ0 + PZ1) * 0.5), (KERB, 0.16, PZ0 - PZ1 + KERB * 2), pale, "room", 0.03, 1.1)
    for z in (PZ0 + KERB * 0.5, PZ1 - KERB * 0.5): box((0, 0.02, z), (2 * PW, 0.16, KERB), pale, "room", 0.03, 1.1)
    # the basin
    box((0, -DEEP - 0.05, (PZ0 + PZ1) * 0.5), (2 * PW, 0.1, PZ0 - PZ1), basin, "room", density=0.6)
    for s in (-1, 1): box((s * (PW + 0.05), -DEEP * 0.5 - 0.05, (PZ0 + PZ1) * 0.5), (0.1, DEEP, PZ0 - PZ1), basinw, "room", density=0.6)
    for z in (PZ0 + 0.05, PZ1 - 0.05): box((0, -DEEP * 0.5 - 0.05, z), (2 * PW, DEEP, 0.1), basinw, "room", density=0.6)
    for i in range(5): box((-1.35, -DEEP + 0.17 + i * 0.30, PZ0 - 0.16 - (4 - i) * 0.0 - (4 - i) * 0.3), (1.3, 0.34, 0.32), basinw, "room", density=0.6)
    # walls: the right one with arches on to the sea, the left one plain, the far one open, the roof
    t = 0.55
    arches = [arch(z, 0.012, 1.9, 3.1) for z in (-2.2, -5.4, -8.6, -11.8)]
    sheet([(Z1 - 0.3, -0.2), (Z0 + 0.3, -0.2), (Z0 + 0.3, H), (Z1 - 0.3, H)], arches, t, (W + t * 0.5, 0, 0), "x", plaster, "room")
    box((-W - 0.2, H * 0.5, zm), (0.4, H, zl + 0.6), plaster, "room")
    box((0, H + 0.2, zm), (2 * W + 1.5, 0.4, zl + 0.6), plaster, "room")
    sheet([(-W - 0.4, 0), (W + t, 0), (W + t, H), (-W - 0.4, H)], [rrect(1.9, 1.0, 1.0, 2.0, 0.04, 2)], 0.3, (0, 0, Z0 + 0.15), "z", plaster, "room")
    box((OPEN[0] * 0.5 - W * 0.5, H * 0.5, Z1 - 0.15), (OPEN[0] + W, H, 0.3), plaster, "room")
    box(((OPEN[0] + W) * 0.5, H - 0.2, Z1 - 0.15), (W - OPEN[0], 0.4, 0.3), plaster, "room")
    for i in range(3): box((-W + 0.35 + i * 0.50, H * 0.5, Z1 + 0.32 + 0.12 * (i % 2)), (0.30, H, 0.50), plaster, "room", 0.01)     # the fluted pier
    # what a plasterer would have done: a cornice, a skirting, a raised band round every arch, shallow beams between them
    for h, d in ((0.10, 0.16), (0.07, 0.10), (0.05, 0.05)):
        yy = H - {0.10: 0.05, 0.07: 0.135, 0.05: 0.195}[h]
        for s in (-1, 1): box((s * (W - d * 0.5), yy, zm), (d, h, zl), plaster, "room", 0.012, 0.7)
        box((0, yy, Z0 - d * 0.5), (2 * W, h, d), plaster, "room", 0.012, 0.7)
    box((-W + 0.012, 0.07, zm), (0.024, 0.14, zl), pale, "room", 0.006)
    for z in (-2.2, -5.4, -8.6, -11.8): sheet(arch(z, 0.014, 2.22, 3.26), [arch(z, 0.014, 2.05, 3.175)], 0.05, (W - 0.02, 0, 0), "x", pale, "room"); sheet(arch(z, 0.016, 2.06, 3.18), [arch(z, 0.016, 1.88, 3.09)], 0.05, (W - 0.048, 0, 0), "x", pale, "room"); box((W - 0.05, 3.19, z), (0.11, 0.26, 0.20), pale, "room", 0.015)
    for z in (-0.6, -3.8, -7.0, -10.2, -13.4): box((0, H - 0.09, z), (2 * W, 0.18, 0.46), plaster, "room", 0.015, 0.7); box((W - 0.09, 3.70, z), (0.18, 1.50, 0.40), plaster, "room", 0.015, 0.7); box((W - 0.07, 2.92, z), (0.14, 0.08, 0.34), plaster, "room", 0.012, 0.7)
    # the drain that runs round behind the kerb, and a lip on the boats' shelf
    gap = mat("gap", (0.20, 0.16, 0.17), 0.9)
    for s in (-1, 1):
        for d in (0.05, 0.09, 0.13): box((s * (PW + KERB + d), 0.0005, (PZ0 + PZ1) * 0.5), (0.018, 0.002, PZ0 - PZ1 + KERB * 2), gap, "room", density=0.8)
    box((-W + 0.235, 0.8205, -4.4), (0.50, 0.05, 3.48), pale, "room", 0.015, 1.1)
    for i in range(5): sheet(rrect(-3.05 - i * 0.68, 0.42, 0.56, 0.60, 0.02, 2), [rrect(-3.05 - i * 0.68, 0.42, 0.48, 0.52, 0.02, 2)], 0.02, (-W + 0.445, 0, 0), "x", pale, "room", 1.1)
    # the yellow door, in the wall behind you
    sheet(rrect(1.9, 1.03, 1.20, 2.12, 0.03, 2), [rrect(1.9, 0.99, 0.99, 2.0, 0.03, 2)], 0.05, (0, 0, Z0 - 0.02), "z", pale, "room", 1.0); lathe([(0.0, 0.0), (0.028, 0.0), (0.028, 0.02), (0.0, 0.03)], (1.52, 0.95, Z0 + 0.05), steel, "room", 12, 1.4)
    sheet(rrect(1.9, 1.0, 0.98, 1.98, 0.03, 2), [rrect(1.9, 1.38, 0.5, 0.92, 0.2)], 0.05, (0, 0, Z0 + 0.10), "z", yellow, "room", 1.3)
    # steps down at the open end: to the sea
    for i in range(3): box((0.9, -0.25 - i * 0.2, Z1 - 0.65 - i * 0.45), (6.2, 0.2, 0.9), floor, "room", density=0.7)
    # the ladder
    for s in (-0.25, 0.25):
        tube([(PW - 0.02, -1.0, -12.6 + s), (PW - 0.02, 0.55, -12.6 + s), (PW + 0.28, 0.86, -12.6 + s), (PW + 0.55, 0.55, -12.6 + s), (PW + 0.55, 0.1, -12.6 + s)], 0.024, steel, "room", 12, 1.5, round_corners=0.28)
    for y in (-0.25, -0.55, -0.85): tube([(PW - 0.02, y, -12.85), (PW - 0.02, y, -12.35)], 0.02, steel, "room", 8, 1.0)
    # five little shelves for the boats
    box((-W + 0.22, 0.42, -4.4), (0.44, 0.84, 3.4), pale, "room", 0.03, 1.1)
    # ---- not walked through
    col((W + 0.3, H * 0.5, zm), (0.6, H, zl + 1)); col((-W - 0.2, H * 0.5, zm), (0.4, H, zl + 1)); col((0, H * 0.5, Z0 + 0.2), (8, H, 0.4)); col((-W + 0.22, 0.5, -4.4), (0.5, 1.0, 3.5))
    col((OPEN[0] * 0.5 - W * 0.5, H * 0.5, Z1 + 0.1), (OPEN[0] + W, H, 0.9)); col((0, 1.5, Z1 - 1.6), (9, 5, 0.3))
    for s in (-1, 1): col((s * (PW + KERB + W) * 0.5 - s * KERB * 0.5, -0.1, zm), (W - PW, 0.2, zl + 3))
    col((0, -0.1, (Z0 + PZ0) * 0.5), (2 * W, 0.2, Z0 - PZ0)); col((0, -0.1, PZ1 - 1.6), (2 * W, 0.2, 3.2))
    if state == 0:                   # the sun low over the sea, to the right: in through the arches and the end
        sky((0.56, 0.66, 0.82), (1.0, 0.80, 0.70), (0.80, 0.74, 0.74), 2.6)
        sun((-0.80, -0.36, 0.62), 11.0, (1.0, 0.80, 0.66), 0.8)
    else:                            # gone: a violet dusk
        sky((0.20, 0.22, 0.42), (0.86, 0.56, 0.62), (0.44, 0.42, 0.58), 3.6)


if __name__ == "__main__":
    if "look" in sys.argv:
        for st in ((0, 1) if sys.argv[-2] == "both" else (0,)):
            reset("pool", 40); build(st)
            box((0, -0.14, (PZ0 + PZ1) * 0.5), (2 * PW, 0.01, PZ0 - PZ1), mat("w", (0.35, 0.5, 0.48), 0.06), "w")
            look(sys.argv[-1].replace(".png", "%d.png" % st), (0.1, 1.75, 2.6), (0.15, 1.5, -10), 74, (420, 560), 1.0, 40)
    else:
        for st, tag in ((0, ""), (1, "_dusk")):
            reset("pool", 40); build(st); 
            eyes = [(x, y, z) for z in np.linspace(-16.5, 2.5, 9) for x in (-3.0, 0.0, 3.0) for y in (-1.3, 0.3, 1.75)] + [(x, 1.6, z) for x in (-1.0, 3.0) for z in (-18.0, -17.4)]
            a = ready("room", eyes)
            bake(a, 2048, OUT + "/pool_room%s.png" % tag)
            look(OUT + "/pool_pano%s.png" % tag, (0, 0.6, -7.5), (0, 0.6, -20), size=(1024, 512), samples=64, pano=True)
            if st == 0: export("pool", ["room"])
