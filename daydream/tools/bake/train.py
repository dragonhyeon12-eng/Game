"""THE 0:37: one carriage. Yellow doors, blue benches, lit panels along both sides of the ceiling."""
from kit import *

W, H, L = 1.42, 2.26, 8.0           # half the width, the height, half the length
DOORS = (-5.4, 0.0, 5.4)
DOOR_W, DOOR_H = 1.3, 1.95
EXP = 1.25


def put(before, at, turn=0.0):
    m = Matrix.Translation(g(*at)) @ Matrix.Rotation(math.radians(turn), 4, "Z"); bpy.context.view_layer.update()
    for o in set(bpy.data.objects) - before: o.matrix_world = m @ o.matrix_world


import kit, random
kit.SURE.update(("wall", "enamel", "plate", "trim", "ceil"))


def panel(i, strength, colour, dead=0.0):
    """A ceiling light: two tubes behind a milky sheet, brighter over them, dimmer toward the ends, with dust lying in it. `dead`: how far gone one of them is."""
    m = mat("lamp%d" % i, colour, 0.5, emit=1.0); nt = m.node_tree; b = nt.nodes["Principled BSDF"]; geo = nt.nodes.new("ShaderNodeNewGeometry"); sep = nt.nodes.new("ShaderNodeSeparateXYZ"); nt.links.new(geo.outputs["Position"], sep.inputs[0])
    def op(kind, a, c=None):
        n = nt.nodes.new("ShaderNodeMath"); n.operation = kind
        for k, v in enumerate((a, c)):
            if v is None: continue
            if isinstance(v, (int, float)): n.inputs[k].default_value = v
            else: nt.links.new(v, n.inputs[k])
        return n.outputs[0]
    ax = op("ABSOLUTE", sep.outputs["X"]); tubes = None
    for at, k in ((0.865, 1.0 - dead), (1.135, 1.0 - dead * 0.25)): d = op("DIVIDE", op("SUBTRACT", ax, at), 0.075); t = op("MULTIPLY", op("EXPONENT", op("MULTIPLY", op("MULTIPLY", d, d), -0.5)), k); tubes = t if tubes is None else op("ADD", tubes, t)
    dust = nt.nodes.new("ShaderNodeTexNoise"); dust.inputs["Scale"].default_value = 2.6; dust.inputs["Detail"].default_value = 7.0; nt.links.new(geo.outputs["Position"], dust.inputs["Vector"])
    v = op("MULTIPLY", op("ADD", op("MULTIPLY", tubes, 0.62), 0.42 * (1.0 - dead * 0.6)), op("ADD", op("MULTIPLY", dust.outputs[0], 0.7), 0.62)); nt.links.new(op("MULTIPLY", v, strength), b.inputs["Emission Strength"]); return m


def build():
    glassy = lambda: mat("glassy", (0.88, 0.86, 0.80), 0.1)
    wall = mat("wall", (0.80, 0.80, 0.76), 0.5, noise=0.12, noise_scale=2.2)
    trim = mat("trim", (0.62, 0.62, 0.58), 0.45, noise=0.1)
    ceil = mat("ceil", (0.86, 0.85, 0.80), 0.6, noise=0.08, noise_scale=1.4)
    yellow = mat("enamel", (0.93, 0.66, 0.16), 0.4, noise=0.07, noise_scale=1.3)
    plate = mat("plate", (0.70, 0.71, 0.70), 0.35, noise=0.06, noise_scale=1.0); tread = mat("metal", (0.52, 0.53, 0.52), 0.45, noise=0.12); red = mat("red", (0.80, 0.17, 0.13), 0.35); green = mat("green", (0.16, 0.42, 0.32), 0.6)
    card = mat("card", (0.93, 0.90, 0.84), 0.8); leather = mat("leather", (0.52, 0.32, 0.20), 0.45, noise=0.2, noise_scale=7.0); cloth = mat("cloth", (0.62, 0.30, 0.32), 0.95, noise=0.15, noise_scale=20.0)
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
                sheet(rrect(c, DOOR_H * 0.5 - (0.010 if (s, d, k) in ((1, 0.0, 1), (-1, 5.4, -1)) else 0.0), DOOR_W * 0.5 - 0.008, DOOR_H - 0.01, 0.05, 3), [rrect(c, 1.32, 0.36, 0.88, 0.17)], 0.03, (s * (W + 0.06), 0, 0), "x", yellow, "shell", 1.2, 0.004)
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
            k = (i * 2 + (s > 0)) ; rr = random.Random(k * 7 + 1); warm = rr.random()
            mesh("panel", v, [(4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], panel(k, {9: 0.42, 20: 0.60, 14: 0.72}.get(k, rr.uniform(0.84, 1.10)), (1.0, 0.95 - warm * 0.05, 0.86 - warm * 0.12), {9: 0.95, 20: 0.7, 23: 0.35}.get(k, 0.0)), "fit", 0.7)
        # rails: a long one under the ceiling, loops at the bench ends, straps
        tube([(s * 0.66, 2.0, -L + 0.3), (s * 0.66, 2.0, L - 0.3)], 0.017, steel, "fit", 10, 0.7)
        for i in range(9): tube([(s * 0.66, 2.0, -7.2 + i * 1.8), (s * 0.63, H - 0.01, -7.2 + i * 1.8)], 0.012, steel, "fit", 8, 0.7)
        # (the straps aren't here: they swing. scripts/places/train.gd)
    # ---- benches
    blues = [mat("cloth%d" % i, c, 0.95, noise=0.13, noise_scale=3.0 + i) for i, c in enumerate(((0.40, 0.61, 0.70), (0.43, 0.64, 0.71), (0.38, 0.58, 0.68), (0.47, 0.65, 0.70), (0.36, 0.60, 0.63)))]
    rose = [mat("clothr%d" % i, c, 0.95, noise=0.15, noise_scale=3.5) for i, c in enumerate(((0.74, 0.46, 0.42), (0.70, 0.43, 0.41)))]; rr = random.Random(37); edge = mat("shellplastic", (0.58, 0.60, 0.58), 0.5, noise=0.1)
    for a, b in ((-7.9, -6.25), (-4.55, -0.85), (0.85, 4.55), (6.25, 7.9)):
        for s in (-1, 1):
            if s > 0 and a > 6: continue                                     # the bay by the back door: room for a chair on wheels, or a trunk
            n = round((b - a) / 0.47); w = (b - a) / n; kind = rose if s < 0 and a < -7 else blues
            for i in range(n):
                lean, lift, sag = rr.uniform(-0.005, 0.005), rr.uniform(-0.003, 0.003), rr.uniform(0.0, 0.010)
                p = [(0.03, 0.42), (0.03, 0.93), (0.055, 0.965), (0.09, 0.955), (0.115, 0.90), (0.15, 0.56), (0.19, 0.49 - sag * 0.5), (0.26, 0.465 - sag), (0.36, 0.463 - sag), (0.47, 0.475 - sag * 0.4), (0.52, 0.455), (0.535, 0.42), (0.51, 0.385), (0.30, 0.37)]
                m = blues[4] if (s, a, i) == (1, 0.85, 5) else kind[rr.randrange(len(kind) - (kind is blues))]
                o = profile([(s * (W - d - lean * (y > 0.5)), y + lift) for d, y in p], a + i * w + 0.007 + rr.uniform(0, 0.004), a + (i + 1) * w - 0.007 - rr.uniform(0, 0.004), m, "fit", density=1.25)
                if i: tube([(s * (W - 0.10), 0.93, a + i * w), (s * (W - 0.165), 0.55, a + i * w), (s * (W - 0.27), 0.458, a + i * w), (s * (W - 0.50), 0.462, a + i * w)], 0.006, edge, "fit", 6, 0.5, round_corners=0.05)
            box((s * (W - 0.20), 0.19, (a + b) * 0.5), (0.24, 0.36, b - a - 0.1), trim, "fit", density=0.6)
            col((s * (W - 0.27), 0.24, (a + b) * 0.5), (0.54, 0.48, b - a))
            for z in np.arange(a + 0.30, b - 0.1, 1.24): box((s * (W - 0.50), 0.19, float(z)), (0.030, 0.37, 0.045), trim, "fit", 0.004, 0.8)          # legs, out in the grass
            for z in ([b] if a < -7 else [a] if b > 7 else [a, b]):
                x = s * (W - 0.60)
                tube([(s * W, 0.78, z), (x, 0.78, z), (x, 1.92, z), (s * W, 1.92, z)], 0.017, steel, "fit", 10, 0.8, round_corners=0.16)
                tube([(s * W, 0.30, z), (x, 0.30, z), (x, 0.80, z)], 0.017, steel, "fit", 10, 0.8, round_corners=0.12)
                if (s, z) != (1, -0.85): tube([(s * W, 1.30, z), (x, 1.30, z)], 0.013, steel, "fit", 8, 0.7)
                if (s, z) == (-1, 0.85): [lathe([(0.0178, 0.0), (0.0192, 0.004), (0.0192, 0.024), (0.0178, 0.028)], (x, 1.02 + q * 0.024, z), mat("tape", (0.86, 0.78, 0.30), 0.7), "fit", 10, 0.8) for q in range(6)]          # somebody's mended it
    # ---- the ceiling's middle: a dark grille
    sheet([(-0.62, -L), (0.62, -L), (0.62, L), (-0.62, L)], [], 0.03, (0, H + 0.015, 0), "y", ceil, "shell")
    box((0, H - 0.004, 0), (0.62, 0.02, 15.0), black, "shell", density=0.5)
    for i in range(11): box((-0.28 + i * 0.056, H - 0.03, 0), (0.016, 0.04, 14.9), black, "shell", density=0.35)
    for s in (-1, 1): box((s * 0.33, H - 0.025, 0), (0.03, 0.05, 15.0), trim, "shell", density=0.5)
    # ---- brushed steel: beside every door from the floor to the cove, and all along under the windows and over them
    def sheet_steel(s, z0, z1, y0, y1): sheet([(z0, y0), (z1, y0), (z1, y1), (z0, y1)], [], 0.012, (s * (W - 0.012), 0, 0), "x", plate, "shell", 1.1); [lathe([(0.0, 0.0), (0.006, 0.0), (0.004, 0.003), (0.0, 0.004)], (0, 0, 0), trim, "fit", 6, 0.6).__setattr__("matrix_world", Matrix.Translation(g(s * (W - 0.018), y, z)) @ Matrix.Rotation(math.radians(-90 * s), 4, "Y")) for z in (z0 + 0.03, z1 - 0.03) for y in (y0 + 0.04, y1 - 0.04) if y > 0.5]
    for s in (-1, 1):
        for d in DOORS:
            for k in (-1, 1): a, b = sorted((d + k * (DOOR_W * 0.5 + 0.025), d + k * (DOOR_W * 0.5 + 0.215))); sheet_steel(s, a, b, 0.03, 1.94)
        for a, b in ((-7.98, -6.30), (-4.50, -0.90), (0.90, 4.50), (6.30, 7.98)): sheet_steel(s, a, b, 0.44, 0.935)
    # ---- the doors: a pressed panel under each window, a grip to pull, a strip to kick, a lock
        for d in DOORS:
            for k in (-1, 1):
                c = d + k * DOOR_W * 0.25; x = s * (W + 0.040)
                sheet(rrect(c, 0.47, 0.46, 0.62, 0.05, 4), [rrect(c, 0.47, 0.42, 0.58, 0.04, 4)], 0.010, (x, 0, 0), "x", yellow, "shell", 1.2, 0.003); box((x, 0.10, c), (0.008, 0.13, DOOR_W * 0.5 - 0.05), plate, "shell", density=1.0)
                tube([(x, 1.02, d + k * 0.075), (x - s * 0.035, 1.04, d + k * 0.075), (x - s * 0.035, 1.36, d + k * 0.075), (x, 1.38, d + k * 0.075)], 0.009, steel, "fit", 8, 1.0, round_corners=0.02)
            box((s * (W - 0.055), 0.006, d), (0.11, 0.012, DOOR_W + 0.06), tread, "shell", 0.003)
            for i in range(26): box((s * (W - 0.055), 0.0135, d - 0.62 + i * 0.0496), (0.085, 0.004, 0.012), tread, "shell", density=0.8)
            # over it: a lamp that says it's opening, a speaker. Beside it: a handle for emergencies, behind glass; a button to talk to the driver
            box((s * (W - 0.030), 1.985, d + 0.45), (0.03, 0.035, 0.09), lamp, "fit", 0.006); [box((s * (W - 0.027), 1.985, d - 0.45 + i * 0.012), (0.008, 0.04, 0.005), black, "fit", density=0.6) for i in range(9)]
            if (s, d) in ((1, 5.4), (-1, -5.4)): continue
            z = d + (0.76 if (s, d) != (-1, 5.4) else -0.76); box((s * (W - 0.035), 1.56, z), (0.045, 0.20, 0.13), red, "fit", 0.010); box((s * (W - 0.060), 1.57, z), (0.006, 0.13, 0.09), glassy(), "fit", 0.002); box((s * (W - 0.066), 1.545, z), (0.012, 0.018, 0.07), steel, "fit", 0.004)
            box((s * (W - 0.032), 1.28, z), (0.035, 0.17, 0.11), plate, "fit", 0.008); [box((s * (W - 0.051), 1.325 - i * 0.012, z), (0.004, 0.005, 0.06), black, "fit", density=0.6) for i in range(4)]; box((s * (W - 0.052), 1.235, z), (0.012, 0.03, 0.03), green, "fit", 0.006)
    # ---- under the benches: grilles the warm air comes out of. On the ceiling: two more speakers, two more lamps
        for a, b in ((-7.9, -6.25), (-4.55, -0.85), (0.85, 4.55), (6.25, 7.9)):
            if s > 0 and a > 6: continue
            x = s * (W - 0.32 - 0.004); n = 3 if b - a > 2 else 1
            for q in range(n):
                z = a + (b - a) * (q + 0.5) / n; box((x, 0.20, z), (0.006, 0.19, 0.62), black, "fit", density=0.5); [box((x - s * 0.007, 0.125 + i * 0.025, z), (0.014, 0.011, 0.62), trim, "fit", density=0.6) for i in range(7)]
    # ---- racks over the end benches, and what people have left on them
    for s in (-1, 1):
        for a, b in ((-7.92, -6.35), (6.35, 7.92)):
            for i in range(5): tube([(s * (W - 0.06 - i * 0.075), 1.885 + 0.006 * i, a), (s * (W - 0.06 - i * 0.075), 1.885 + 0.006 * i, b)], 0.0075 if i < 4 else 0.012, steel, "fit", 8, 0.8)
            for z in (a + 0.18, b - 0.18): tube([(s * W, 1.80, z), (s * (W - 0.20), 1.862, z), (s * (W - 0.37), 1.905, z)], 0.010, steel, "fit", 8, 0.8)
    def case(at, size, m):
        b = set(bpy.data.objects); w, h, d = size; box((0, h * 0.5, 0), size, m, "fit", 0.025, 1.3, segs=3); box((0, h * 0.5, 0), (w + 0.006, h + 0.006, 0.012), trim, "fit", 0.004); [box((x, h * 0.5, 0), (0.028, h + 0.010, d + 0.010), black, "fit", 0.004, 0.8) for x in (-w * 0.3, w * 0.3)]; tube([(-0.06, h, 0), (-0.05, h + 0.04, 0), (0.05, h + 0.04, 0), (0.06, h, 0)], 0.008, black, "fit", 8, 0.9, round_corners=0.02); put(b, *at)
    case((( W - 0.21, 1.925, -7.15), 90), (0.52, 0.17, 0.25), leather); case(((-W + 0.21, 1.925, 7.05), 86), (0.44, 0.15, 0.24), green); lathe([(0.0, 0.0), (0.15, 0.0), (0.15, 0.10), (0.155, 0.10), (0.155, 0.135), (0.0, 0.14)], (-W + 0.21, 1.925, -7.0), card, "fit", 28, 1.1)
    # on the seats: a book left open, a cup, a folded paper, a scarf; an umbrella hooked on a rail
    b = set(bpy.data.objects); mesh("book", [(-0.13, 0.012, -0.09), (0.0, 0.004, -0.09), (0.13, 0.014, -0.09), (-0.13, 0.012, 0.09), (0.0, 0.004, 0.09), (0.13, 0.014, 0.09), (-0.065, 0.028, -0.09), (0.065, 0.028, -0.09), (-0.065, 0.028, 0.09), (0.065, 0.028, 0.09)], [(0, 6, 8, 3), (6, 1, 4, 8), (1, 7, 9, 4), (7, 2, 5, 9)], card, "fit", 1.6); box((0, 0.002, 0), (0.28, 0.006, 0.20), cloth, "fit", 0.001, 1.3); put(b, (W - 0.33, 0.482, 3.05), 66)
    lathe([(0.0, 0.0), (0.028, 0.0), (0.038, 0.095), (0.040, 0.097), (0.040, 0.103), (0.036, 0.103), (0.034, 0.085), (0.0, 0.085)], (-W + 0.30, 0.480, -2.05), card, "fit", 20, 1.5); lathe([(0.0325, 0.035), (0.0375, 0.075)], (-W + 0.30, 0.480, -2.05), leather, "fit", 20, 1.3)
    b = set(bpy.data.objects); [box((0, 0.004 + i * 0.005, 0), (0.22 - i * 0.004, 0.004, 0.30), card, "fit", 0.001, 1.2) for i in range(4)]; put(b, (-W + 0.33, 0.480, 2.45), 12)
    for i in range(3): box((W - 0.36, 0.492 + i * 0.022, -3.3 + i * 0.012), (0.20, 0.022, 0.30 - i * 0.03), cloth, "fit", 0.010, 1.2, segs=3)
    ux, uz = W - 0.60, 4.55; tube([(ux, 0.02, uz - 0.05), (ux, 0.74, uz - 0.05)], 0.006, steel, "fit", 6, 0.8); lathe([(0.0, 0.0), (0.008, 0.02), (0.030, 0.16), (0.026, 0.34), (0.012, 0.56), (0.0, 0.58)], (ux, 0.10, uz - 0.05), green, "fit", 10, 1.1); tube([(ux, 0.70, uz - 0.05), (ux, 0.84, uz - 0.05), (ux, 0.86, uz + 0.02), (ux, 0.80, uz + 0.045)], 0.010, leather, "fit", 8, 1.0, round_corners=0.03)
    # by the end doors: something to put a fire out with
    lathe([(0.0, 0.0), (0.060, 0.0), (0.063, 0.02), (0.063, 0.33), (0.045, 0.385), (0.018, 0.40), (0.018, 0.43), (0.0, 0.43)], (-0.62, 0.09, L - 0.12), red, "fit", 24, 1.1); lathe([(0.0635, 0.13), (0.0640, 0.24)], (-0.62, 0.09, L - 0.12), card, "fit", 24, 0.9); box((-0.62, 0.55, L - 0.12), (0.03, 0.04, 0.12), black, "fit", 0.006); tube([(-0.60, 0.53, L - 0.12), (-0.54, 0.50, L - 0.11), (-0.53, 0.28, L - 0.10)], 0.008, black, "fit", 6, 0.8, round_corners=0.05); box((-0.62, 0.055, L - 0.12), (0.17, 0.05, 0.17), trim, "fit", 0.006)
    # ---- the ends, each with a yellow door
    for s in (-1, 1):
        z = s * L
        sheet([(-W, 0), (W, 0), (W, 2.0), (0.6, H), (-0.6, H), (-W, 2.0)], [rrect(0, 0.98, 0.78, 1.94, 0.10, 5), rrect(-1.0, 1.42, 0.52, 0.86, 0.12), rrect(1.0, 1.42, 0.52, 0.86, 0.12)], 0.05, (0, 0, z), "z", wall, "shell")
        for c in (-1.0, 1.0): sheet(rrect(c, 1.42, 0.58, 0.92, 0.15), [rrect(c, 1.42, 0.50, 0.84, 0.11)], 0.02, (0, 0, z - s * 0.03), "z", rubber, "shell", 0.6)
        sheet(rrect(0, 0.98, 0.77, 1.93, 0.10, 5), [rrect(0, 1.36, 0.46, 0.92, 0.18)], 0.035, (0, 0, z + s * 0.02), "z", yellow, "shell", 1.4, 0.004)
        sheet(rrect(0, 1.36, 0.53, 0.99, 0.21), [rrect(0, 1.36, 0.45, 0.91, 0.175)], 0.014, (0, 0, z - s * 0.002), "z", rubber, "shell", 0.7)
        for c in (-0.925, 0.925): sheet([(c - 0.455, 0.06), (c + 0.455, 0.06), (c + 0.455, 0.90), (c - 0.455, 0.90)], [], 0.012, (0, 0, z - s * 0.030), "z", plate, "shell", 1.1)
        box((0, 0.13, z - s * 0.002), (0.66, 0.17, 0.008), plate, "shell", density=1.0); sheet(rrect(0, 0.56, 0.54, 0.52, 0.05, 4), [rrect(0, 0.56, 0.50, 0.48, 0.04, 4)], 0.010, (0, 0, z - s * 0.001), "z", yellow, "shell", 1.2, 0.003)
        sheet(rrect(0, 0.99, 0.90, 2.0, 0.14, 5), [rrect(0, 0.975, 0.77, 1.935, 0.10, 5)], 0.03, (0, 0, z - s * 0.03), "z", trim, "shell", 0.8)
        tube([(0.27, 0.92, z - s * 0.01), (0.27, 0.92, z - s * 0.06), (0.27, 1.10, z - s * 0.06), (0.27, 1.10, z - s * 0.01)], 0.011, steel, "fit", 8, 1.0)
        box((0, 2.09, z - s * 0.04), (0.62, 0.13, 0.03), black, "fit", 0.01)
        col((0, 1.1, z), (W * 2 + 0.4, 2.4, 0.2))
    for s in (-1, 1):
        col((s * (W + 0.08), 1.1, 0), (0.2, 2.4, L * 2 + 0.4))
        for z in ((-2.7, 2.7) if s < 0 else (-2.7,)): box((s * (W - 0.006), 1.942, z), (0.008, 0.10, 3.36), paper, "shell", density=1.6)      # (the line map goes on these)
    # stickers: a hand that shouldn't be there, a pram, a wheelchair, and what schoolchildren leave. Some straighter than others
    for s, z, y, size, m, t in ((-1, -0.52, 1.80, 0.085, green, 3), (1, 0.50, 1.79, 0.085, green, -5), (1, 5.92, 1.80, 0.085, red, 2), (-1, 4.88, 0.93, 0.05, yellow, 24), (-1, 0.93, 1.66, 0.11, card, 1), (1, -4.62, 1.71, 0.11, green, -2), (1, 6.17, 1.52, 0.15, mat("sign", (0.20, 0.42, 0.66), 0.5), 1), (-1, -6.12, 1.60, 0.15, cloth, -1), (1, 1.02, 1.12, 0.035, cloth, 12), (1, 1.05, 1.085, 0.03, card, -20)):
        x = s * (W + 0.040 if abs(min((z - d for d in DOORS), key=abs)) < 0.6 else W - 0.0265); q = [(size * 0.5 * math.cos(k * math.tau / 16 + math.radians(t)) * (1.0 if size < 0.09 else 1.25), size * 0.5 * math.sin(k * math.tau / 16 + math.radians(t)) * (1.0 if size < 0.09 else 1.25)) for k in range(16)]
        if size >= 0.09: h = size * 0.5; q = [(h * math.cos(math.radians(t)) * a_ - h * math.sin(math.radians(t)) * b_, h * math.sin(math.radians(t)) * a_ + h * math.cos(math.radians(t)) * b_) for a_, b_ in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        sheet([(z + u, y + v) for u, v in q], [], 0.0012, (x, 0, 0), "x", m, "fit", 1.8)
    # the bay without a bench: a padded rail, and a trunk somebody means to come back for
    box((W - 0.05, 0.80, 7.05), (0.05, 0.13, 1.35), blues[2], "fit", 0.018, 1.2, segs=3); tube([(W, 0.98, 6.45), (W - 0.09, 0.98, 6.45), (W - 0.09, 0.98, 7.68), (W, 0.98, 7.68)], 0.015, steel, "fit", 10, 0.9, round_corners=0.05)
    case(((W - 0.33, 0.0, 7.10), 82), (0.86, 0.46, 0.44), leather); case(((W - 0.36, 0.462, 7.03), 97), (0.50, 0.17, 0.30), green); col((W - 0.33, 0.3, 7.10), (0.52, 0.62, 0.92))
    col((0, -0.1, 0), (W * 2 + 0.4, 0.2, L * 2 + 0.4))
    # ---- a low sun through the right-hand windows
    sky((0.46, 0.60, 0.86), (0.90, 0.80, 0.72), (0.36, 0.46, 0.24), 0.75)
    sun((-0.82, -0.42, -0.34), 15.0, (1.0, 0.76, 0.48), 0.6)


if __name__ == "__main__":
    fast = "look" in sys.argv
    reset("train", 40); build()
    if fast:
        look(sys.argv[-1], (0, 1.25, 6.6), (0, 0.95, -4), 78, (420, 520), 1.0, 40)
    else:
        eyes = [(x, y, z) for z in np.linspace(-7.6, 7.6, 9) for x in (-0.75, 0.0, 0.75) for y in (0.5, 1.2, 1.75)]
        a = ready("shell", eyes); b = ready("fit", eyes)
        bake(a, 2048, OUT + "/train_shell.png", EXP); bake(b, 2048, OUT + "/train_fit.png", EXP); look(OUT + "/train_pano.png", (0, 1.25, 0), (0, 1.25, -5), size=(1024, 512), samples=64, pano=True, exposure=EXP); export("train", ["shell", "fit"])
