"""THE SUNSET ROOF: a green marble pool with one soft edge, and three arches of pale wood with the evening behind them."""
from kit import *

FRONT, BACK = -4.4, -7.4             # the arches: from, to
AT = (-6.1, 0.0, 6.1)                # their middles
AW, AH, AR = 5.3, 4.2, 2.35          # outside: width, height, how round
SHELL = 0.13
SUN = {0: (-0.46, 0.20, -0.86), 1: (-0.50, 0.03, -0.86)}
# the pool's edge, going round (scripts/places/arches.gd has the same points)
EDGE = [(-9.0, -2.4), (-6.0, -2.4), (-3.0, -2.4), (0.0, -2.4), (1.9, -2.3), (2.9, -1.7), (3.0, -0.8), (2.3, 0.0), (1.55, 0.9), (1.25, 2.0), (1.35, 3.2), (1.8, 4.4), (2.0, 5.4), (1.5, 6.3), (0.3, 6.6), (-3.0, 6.6), (-6.0, 6.6), (-9.0, 6.6), (-9.35, 6.3), (-9.35, 2.0), (-9.35, -2.1)]
rng = np.random.default_rng(23)


def smooth(p, n=6):
    """A soft line through the points (Catmull-Rom), closed."""
    out = []; k = len(p); q = np.array(p, float)
    for i in range(k):
        a, b, c, d = q[i - 1], q[i], q[(i + 1) % k], q[(i + 2) % k]
        for j in range(n): t = j / n; out.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)))
    return out


def grown(p, by):
    """The same outline, that much further out."""
    q = np.array(p); t = np.roll(q, -1, 0) - np.roll(q, 1, 0); t /= np.linalg.norm(t, axis=1, keepdims=True); n = np.stack((t[:, 1], -t[:, 0]), 1)
    area = 0.5 * np.sum(q[:, 0] * np.roll(q[:, 1], -1) - np.roll(q[:, 0], -1) * q[:, 1]); return [tuple(v) for v in q + n * by * (1 if area > 0 else -1)]


def turn(o, to):
    """An open sheet has no inside, so say which way it faces. to: a point (game axes) -> the way out of it."""
    p = o.data.polygons[len(o.data.polygons) // 2]; c = p.center
    if p.normal.dot(g(*to(c.x, c.z, -c.y))) < 0: o.data.flip_normals()
    return o


def hoop(cx, w, h, r, n=14):
    """Up one side, over, and down the other."""
    r = min(r, w * 0.5); out = [(cx + w * 0.5, 0.0)]
    for a0, sx in ((0, 1), (90, -1)):
        for k in range(n + 1): a = math.radians(a0 + 90 * k / n); out.append((cx + sx * (w * 0.5 - r) + math.cos(a) * r, h - r + math.sin(a) * r))
    return out + [(cx - w * 0.5, 0.0)]


def marble(name, a, b, vein, rough=0.2, scale=0.35):
    """Clouded stone with fine pale veins."""
    m = mat(name, a, rough); nt = m.node_tree; B = nt.nodes["Principled BSDF"]; geo = nt.nodes.new("ShaderNodeNewGeometry")
    N = lambda s, d, w: (lambda n: (n.inputs["Scale"].__setattr__("default_value", s), n.inputs["Detail"].__setattr__("default_value", d), n.inputs["Distortion"].__setattr__("default_value", w), nt.links.new(geo.outputs["Position"], n.inputs["Vector"]), n)[-1])(nt.nodes.new("ShaderNodeTexNoise"))
    base = nt.nodes.new("ShaderNodeValToRGB"); e = base.color_ramp.elements; e[0].position = 0.32; e[0].color = srgb(a); e[1].position = 0.70; e[1].color = srgb(b); nt.links.new(N(scale * 1.6, 9, 1.4).outputs[0], base.inputs[0]); out = base.outputs[0]
    for s, wide, k in ((scale, 0.010, 0.85), (scale * 2.3, 0.006, 0.45)):
        d = nt.nodes.new("ShaderNodeMath"); d.operation = "SUBTRACT"; d.inputs[1].default_value = 0.5; nt.links.new(N(s, 6, 0.9).outputs[0], d.inputs[0]); q = nt.nodes.new("ShaderNodeMath"); q.operation = "ABSOLUTE"; nt.links.new(d.outputs[0], q.inputs[0])
        r = nt.nodes.new("ShaderNodeMapRange"); r.inputs["From Min"].default_value = wide; r.inputs["From Max"].default_value = 0.0; r.inputs["To Max"].default_value = k; nt.links.new(q.outputs[0], r.inputs["Value"])
        x = nt.nodes.new("ShaderNodeMix"); x.data_type = "RGBA"; nt.links.new(r.outputs[0], x.inputs["Factor"]); nt.links.new(out, x.inputs[6]); x.inputs[7].default_value = srgb(vein); out = x.outputs[2]
    nt.links.new(out, B.inputs["Base Color"]); return m


def put(before, at, rot=0.0):
    m = Matrix.Translation(g(*at)) @ Matrix.Rotation(math.radians(rot), 4, "Z")
    for o in set(bpy.data.objects) - before: o.matrix_world = m @ o.matrix_world


def lounger(at, rot, wood, cloth):
    b = set(bpy.data.objects)
    box((0, 0.20, 0.0), (0.66, 0.06, 1.90), wood, "rest", 0.015, 1.2)
    for x in (-0.27, 0.27):
        for z in (-0.78, 0.78): box((x, 0.09, z), (0.06, 0.18, 0.06), wood, "rest", 0.008, 1.0)
    box((0, 0.285, 0.36), (0.62, 0.12, 1.16), cloth, "rest", 0.045, 1.5, segs=3)
    c, s = math.cos(math.radians(38)), math.sin(math.radians(38)); n0 = set(bpy.data.objects)       # the back, leaning
    box((0, 0.0, -0.42), (0.62, 0.12, 0.84), cloth, "rest", 0.045, 1.5, segs=3); box((0, -0.09, -0.42), (0.64, 0.035, 0.84), wood, "rest", 0.01, 1.0); box((0, 0.085, -0.72), (0.46, 0.10, 0.24), cloth, "rest", 0.045, 1.4, segs=3)
    for o in set(bpy.data.objects) - n0: o.matrix_world = Matrix.Translation(g(0, 0.285, -0.22)) @ Matrix.Rotation(math.radians(-38), 4, "X") @ o.matrix_world
    put(b, at, rot)


def globe(at, r, m, group):
    """A lamp of bent wire."""
    x, y, z = at
    for k in range(9): a = math.pi * k / 9; tube([(x + math.cos(a) * math.sin(t) * r, y + math.cos(t) * r * 0.86, z + math.sin(a) * math.sin(t) * r) for t in np.linspace(0, math.tau, 25)[:-1]], 0.0022, m, group, 4, 1.0, closed=True)
    for h in (-0.62, -0.2, 0.25, 0.66): q = math.sqrt(1 - h * h) * r; tube([(x + math.cos(t) * q, y + h * r * 0.86, z + math.sin(t) * q) for t in np.linspace(0, math.tau, 25)[:-1]], 0.0022, m, group, 4, 1.0, closed=True)


def leaves(at, rad, n, size, m, group="ghost"):
    v = []; f = []
    for i in range(n):
        d = rng.normal(size=3); d /= np.linalg.norm(d); c = np.array(at) + d * np.array(rad) * rng.random() ** 0.4; a, b = rng.normal(size=3), rng.normal(size=3); a /= np.linalg.norm(a); b -= a * a.dot(b); b /= np.linalg.norm(b); k = len(v)
        v += [tuple(c + (a * sa + b * sb) * size) for sa, sb in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; f.append((k, k + 1, k + 2, k + 3))
    return mesh("leaves", v, f, m, group)


LAMPS = [(-0.62, 2.35, -5.7), (0.0, 2.72, -5.5), (0.60, 2.40, -5.9)]        # in each arch


def build(state):
    stone = mat("stone", (0.88, 0.80, 0.74), 0.42, noise=0.06, noise_scale=0.8)
    rim = mat("rim", (0.90, 0.84, 0.78), 0.35, noise=0.05, noise_scale=1.2); dark = mat("gap", (0.24, 0.21, 0.20), 0.8)
    green = marble("marble", (0.30, 0.42, 0.35), (0.50, 0.60, 0.51), (0.86, 0.90, 0.82))
    boards = [mat("board%d" % i, c, 0.55, noise=0.14, noise_scale=2.2) for i, c in enumerate(((0.84, 0.71, 0.60), (0.80, 0.67, 0.56), (0.87, 0.75, 0.64), (0.82, 0.68, 0.58)))]
    outer = mat("outer", (0.86, 0.78, 0.70), 0.6, noise=0.05); brass = mat("brass", (0.84, 0.68, 0.46), 0.3); wood = mat("wood", (0.66, 0.50, 0.36), 0.55, noise=0.12, noise_scale=6.0)
    cloth = mat("cloth", (0.95, 0.92, 0.87), 0.95, noise=0.04, noise_scale=5.0); soil = mat("soil", (0.33, 0.28, 0.22), 0.95); pot = mat("pot", (0.80, 0.74, 0.68), 0.7, noise=0.06); frond = mat("frond", (0.30, 0.38, 0.20), 0.8); glassy = mat("glassy", (0.95, 0.90, 0.82), 0.1, emit=0.5 if state == 0 else 2.2)
    yellow = mat("yellow", (0.93, 0.70, 0.24), 0.45, noise=0.1, noise_scale=2.6); wall = mat("wall", (0.90, 0.82, 0.75), 0.8, noise=0.05, noise_scale=1.0)
    edge = smooth(EDGE); r1, r2 = grown(edge, 0.30), grown(edge, 0.328)
    # the floor, the stone round the water, and the water's bed
    sheet([(-13, -9.4), (11, -9.4), (11, 9.6), (-13, 9.6)], [r2], 0.4, (0, -0.2, 0), "y", stone, "floor", 1.0)
    sheet(r1, [edge], 0.4, (0, -0.196, 0), "y", rim, "floor", 1.1); sheet(r2, [r1], 0.1, (0, -0.053, 0), "y", dark, "floor", 0.5)
    sheet(grown(edge, 0.05), [], 0.1, (0, -1.35, 0), "y", green, "floor", 0.85)
    n = len(edge); turn(mesh("side", [(x, y, z) for y in (-0.002, -1.31) for x, z in grown(edge, -0.012)], [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], green, "floor", 0.8, True), lambda x, y, z: (-4 - x, 0, 2 - z))
    # the three arches
    for k, cx in enumerate(AT):
        o, i = hoop(cx, AW, AH, AR), hoop(cx, AW - 2 * SHELL, AH - SHELL, AR - SHELL); m = len(o)
        for j in range(m - 1):                                          # the inside: boards, running back
            (x0, y0), (x1, y1) = i[j], i[j + 1]; turn(mesh("b", [(x0, y0, FRONT), (x1, y1, FRONT), (x1, y1, BACK), (x0, y0, BACK)], [(0, 1, 2, 3)], boards[(j * 7 + k) % 4], "rest", 1.0), lambda x, y, z: (cx - x, 1.6 - y, 0))
        turn(mesh("out", [(x, y, z) for z in (FRONT, BACK) for x, y in o], [(j, j + 1, m + j + 1, m + j) for j in range(m - 1)], outer, "rest", 0.55, True), lambda x, y, z: (x - cx, y - 1.6, 0))
        for z, d in ((FRONT, 0.02), (BACK, -0.02)): turn(mesh("rim", [(x, y, z + d) for x, y in o + i], [(j, j + 1, m + j + 1, m + j) for j in range(m - 1)], outer, "rest", 1.0), lambda x, y, z: (0, 0, d))
        tube([(x, y, FRONT + 0.02) for x, y in o], 0.022, brass, "rest", 6, 0.8); tube([(x, y, FRONT + 0.02) for x, y in i], 0.012, brass, "rest", 6, 0.8)
        box((cx, (AH - SHELL) * 0.5, BACK + 0.10), (0.07, AH - SHELL, 0.07), brass, "rest", 0.008, 0.9); box((cx, 1.12, BACK + 0.10), (AW - 2 * SHELL, 0.06, 0.06), brass, "rest", 0.008, 0.9)
        for s in (-1, 1): box((cx + s * (AW * 0.5 - SHELL - 0.03), (AH - AR) * 0.5 + 0.2, BACK + 0.10), (0.05, AH - AR + 0.4, 0.06), brass, "rest", 0.008, 0.9)
        for q, (x, y, z) in enumerate(LAMPS):
            top = AH - SHELL; tube([(cx + x, y + 0.20, z), (cx + x, top - 0.01, z)], 0.0035, brass, "wires%d" % k, 5, 0.5); globe((cx + x, y, z), 0.235, brass, "wires%d" % k); lathe([(0.0, top - 0.03), (0.05, top - 0.03), (0.05, top), (0.0, top)], (cx + x, 0, z), brass, "rest", 12, 0.8)
            if state == 1: lathe([(0.0, -0.05), (0.045, -0.02), (0.045, 0.02), (0.0, 0.05)], (cx + x, y, z), mat("bulb", (1.0, 0.80, 0.54), 0.5, emit=480.0), "ghost", 12)
        shell = o + i[::-1]; c = mesh("c", [(x, y, z) for z in (FRONT, BACK) for x, y in shell], [(j, (j + 1) % (2 * m), 2 * m + (j + 1) % (2 * m), 2 * m + j) for j in range(2 * m)], None, "col-colonly"); c.hide_render = True
        col((cx, 0.6, BACK + 0.1), (AW, 1.4, 0.15))
    # the middle one: a wide low bed, bolsters, pillows
    box((0, 0.13, -5.75), (2.75, 0.10, 1.35), wood, "rest", 0.02, 1.1); box((0, 0.05, -5.75), (2.5, 0.10, 1.1), wood, "rest", 0.0, 0.5); box((0, 0.29, -5.75), (2.66, 0.23, 1.28), cloth, "rest", 0.07, 1.5, segs=3)
    for s in (-1, 1):
        x = tube([(s * 1.16, 0.50, -6.33), (s * 1.16, 0.50, -5.35)], 0.135, cloth, "rest", 24, 1.4); box((s * 0.52, 0.60, -6.20), (1.02, 0.46, 0.20), cloth, "rest", 0.085, 1.4, segs=3)
        b = set(bpy.data.objects); box((0, 0, 0), (0.46, 0.40, 0.13), cloth, "rest", 0.06, 1.4, segs=3); put(b, (s * 0.80, 0.60, -5.98), s * -24)
        lathe([(0.0, 0.0), (0.27, 0.0), (0.33, 0.12), (0.34, 0.42), (0.30, 0.44), (0.0, 0.40)], (s * 1.95, 0, -6.1), pot, "rest", 24, 1.0); leaves((s * 1.95, 0.72, -6.1), (0.48, 0.42, 0.48), 420, 0.05, frond)
    for k, cx in enumerate(AT):
        if k == 1: continue
        for i in range(3): lounger((cx - 1.5 + i * 1.5, 0, -5.75), (i - 1) * 5.0, wood, cloth)
        for i in range(2): lathe([(0.0, 0.0), (0.13, 0.0), (0.13, 0.03), (0.04, 0.05), (0.04, 0.34), (0.19, 0.36), (0.19, 0.385), (0.0, 0.385)], (cx - 0.75 + i * 1.5, 0, -5.5), wood, "rest", 20, 1.0); lathe([(0.0, 0.386), (0.035, 0.386), (0.035, 0.48), (0.0, 0.48)], (cx - 0.75 + i * 1.5, 0, -5.5), glassy, "rest", 14, 1.2)
    # behind: planting, a low wall. To the right and left the same wall
    box((-1, 0.30, -8.35), (24, 0.60, 1.1), wall, "rest", 0.02, 0.5); box((-1, 0.605, -8.35), (23.6, 0.02, 0.9), soil, "rest", density=0.25)
    for x, y, z, a, b, c in ((-1, 0.45, -9.15, 24, 0.9, 0.3), (10.6, 0.45, 0.2, 0.3, 0.9, 18.8), (-12.6, 0.45, 0.2, 0.3, 0.9, 18.8), (-1, 0.45, 9.3, 24, 0.9, 0.3)): box((x, y, z), (a, b, c), wall, "rest", 0.02, 0.5); col((x, 1.2, z), (a + 0.2, 2.4, c + 0.2))
    leaves((-1, 1.05, -8.4), (11.6, 0.42, 0.42), 3600, 0.10, frond); col((-1, 0.6, -8.35), (24, 1.4, 1.1))
    # two lanterns of ribbed glass, by the water
    for x, z, h in ((4.3, 3.0, 0.62), (4.95, 2.35, 0.50)):
        for k in range(26): t = math.tau * k / 26; tube([(x + math.cos(t) * 0.20, 0.03, z + math.sin(t) * 0.20), (x + math.cos(t) * 0.20, h, z + math.sin(t) * 0.20)], 0.009, glassy, "rest", 5, 0.7)
        for y in (0.015, h): lathe([(0.0, y - 0.012), (0.225, y - 0.012), (0.225, y + 0.012), (0.0, y + 0.012)], (x, 0, z), brass, "rest", 28, 1.0)
        lathe([(0.0, 0.03), (0.05, 0.03), (0.05, h * 0.45), (0.0, h * 0.45)], (x, 0, z), glassy, "rest", 14, 1.0); col((x, 0.3, z), (0.45, 0.6, 0.45))
    # a daybed in the open, and the yellow door by itself against the wall
    lounger((6.6, 0, -0.6), -28, wood, cloth); lounger((8.2, 0, -0.2), -34, wood, cloth)
    sheet(rrect(4.0, 1.0, 0.98, 1.98, 0.03, 2), [rrect(4.0, 1.38, 0.5, 0.92, 0.2)], 0.05, (10.0, 0, 0), "x", yellow, "rest", 1.2); sheet(rrect(4.0, 1.03, 1.16, 2.10, 0.03, 2), [rrect(4.0, 0.99, 0.99, 2.0, 0.03, 2)], 0.14, (10.0, 0, 0), "x", rim, "rest", 0.9)
    # ---- not walked through
    col((-1, -0.1, 0), (24.4, 0.2, 19.4)); col((0, 0.25, -5.75), (2.7, 0.5, 1.3)); col((10.0, 1, 4.0), (0.25, 2.1, 1.2))
    for s in (-1, 1): col((s * 1.95, 0.4, -6.1), (0.75, 1.1, 0.75))
    for cx in (AT[0], AT[2]):
        for i in range(3): col((cx - 1.5 + i * 1.5, 0.3, -5.9), (0.66, 0.6, 1.6))
    col((6.6, 0.3, -0.6), (0.8, 0.6, 1.5)); col((8.2, 0.3, -0.2), (0.8, 0.6, 1.5))
    if state == 0:
        sky((0.55, 0.62, 0.84), (1.0, 0.78, 0.60), (0.72, 0.60, 0.58), 1.35); sun(tuple(-c for c in SUN[0]), 4.6, (1.0, 0.70, 0.45), 1.2)
    else:
        sky((0.22, 0.30, 0.58), (0.90, 0.60, 0.50), (0.40, 0.38, 0.50), 1.1)


if __name__ == "__main__":
    EXP = {0: np.array((1.44, 1.38, 1.34)), 1: 1.35}
    if "look" in sys.argv:
        for st in (0, 1):
            reset("arches", 24); build(st); w = smooth(EDGE); mesh("w", [(x, -0.10, z) for x, z in w], [tuple(range(len(w)))], mat("w", (0.30, 0.42, 0.36), 0.04), "w")
            look(sys.argv[-1].replace(".png", "%d.png" % st), (1.6, 1.62, 8.6), (0.3, 1.75, -6), 82, (640, 400), EXP[st], 20)
    else:
        only = [int(a) for a in sys.argv[1:] if a in "01"] or [0, 1]
        for st, tag in ((0, ""), (1, "_dusk")):
            if st not in only: continue
            reset("arches", 40); build(st)
            eyes = [(x, y, z) for x, z in ((-11.5, 8.5), (-11.5, 0), (-11.5, -3.4), (-6.1, -3.3), (0, -3.3), (6.1, -3.3), (9.8, -3.4), (9.8, 0), (9.8, 8.5), (4.0, 0.5), (0.0, 8.2), (-6, 8.2), (-3, 2), (-6.8, -4.9), (6.8, -4.9), (1.2, -4.8), (-7.9, -5), (7.9, -5)) for y in (0.5, 1.1, 1.75)]
            a = ready("rest", eyes); b = ready("floor", eyes); "floor" in sys.argv or bake(a, 2048, OUT + "/arches_rest%s.png" % tag, EXP[st]); bake(b, 2048, OUT + "/arches_floor%s.png" % tag, EXP[st])
            if "floor" not in sys.argv or not os.path.exists(OUT + "/arches_pano%s.png" % tag): look(OUT + "/arches_pano%s.png" % tag, (0.0, 1.0, 0.5), (0, 1.0, -5), size=(1024, 512), samples=64, pano=True, exposure=EXP[st])
            if st == 0:
                w = smooth(EDGE); mesh("water", [(x, -0.10, z) for x, z in w], [tuple(range(len(w)))], None, "water"); [join("wires%d" % k) for k in range(3)]; join("water"); export("arches", ["rest", "floor", "wires0", "wires1", "wires2", "water"])
