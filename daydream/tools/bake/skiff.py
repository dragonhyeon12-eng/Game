"""The paper boat you ride in (stop 9): the same folded boat, made to be sat in. 3.7 m from end to end, open at the bow, the peak low and behind you,
so there's nothing between you and what's outside but the edge you'd rest an arm on. Squared paper, a candle in the bow.
    python tools/bake/skiff.py [look <picture>]          writes places/skiff.glb and places/prop_skiff.png"""
from kit import *

L, WIDE, FLOOR = 1.86, 0.84, 0.17
rng = np.random.default_rng(3)


def sheet_mat(name, colour, line, red=False, every=0.105):
    """Exercise-book paper: lines on it where the sheet was, however it's been folded since (`sheet`: metres on the paper it's folded from)."""
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; b = nt.nodes["Principled BSDF"]; b.inputs["Roughness"].default_value = 0.95; N = nt.nodes.new; K = nt.links.new
    a = N("ShaderNodeAttribute"); a.attribute_name = "sheet"; sep = N("ShaderNodeSeparateXYZ"); K(a.outputs["Vector"], sep.inputs[0]); geo = N("ShaderNodeNewGeometry")
    def math_(op, x, y=None):
        n = N("ShaderNodeMath"); n.operation = op; [K(v, n.inputs[i]) if hasattr(v, "links") else setattr(n.inputs[i], "default_value", v) for i, v in enumerate((x, y)) if v is not None]; return n.outputs[0]
    def mix(f, x, y):
        n = N("ShaderNodeMix"); n.data_type = "RGBA"; K(f, n.inputs["Factor"]); [K(v, n.inputs[i]) if hasattr(v, "links") else setattr(n.inputs[i], "default_value", v) for i, v in ((6, x), (7, y))]; return n.outputs[2]
    n1 = N("ShaderNodeTexNoise"); n1.inputs["Scale"].default_value = 2.2; n1.inputs["Detail"].default_value = 6.0; K(geo.outputs["Position"], n1.inputs["Vector"]); r = N("ShaderNodeMapRange"); r.inputs["From Min"].default_value = 0.3; r.inputs["From Max"].default_value = 0.7; r.inputs["To Min"].default_value = 0.90; r.inputs["To Max"].default_value = 1.0; K(n1.outputs[0], r.inputs["Value"])
    c = srgb(colour); near = math_("ABSOLUTE", math_("SUBTRACT", math_("FRACT", math_("DIVIDE", sep.outputs[1], every)), 0.5)); on = math_("MULTIPLY", math_("LESS_THAN", near, 0.032), 0.62); out = mix(on, c, srgb(line))
    if red: out = mix(math_("MULTIPLY", math_("LESS_THAN", math_("ABSOLUTE", math_("SUBTRACT", sep.outputs[0], 0.62)), 0.0045), 0.7), out, srgb((0.92, 0.46, 0.46)))
    mul = N("ShaderNodeMix"); mul.data_type = "RGBA"; mul.blend_type = "MULTIPLY"; mul.inputs["Factor"].default_value = 1.0; K(out, mul.inputs[6]); K(r.outputs[0], mul.inputs[7]); K(mul.outputs[2], b.inputs["Base Color"])
    # it's been handled: soft dents, and the odd sharp crease
    n2 = N("ShaderNodeTexVoronoi"); n2.feature = "DISTANCE_TO_EDGE"; n2.inputs["Scale"].default_value = 1.7; K(geo.outputs["Position"], n2.inputs["Vector"]); n3 = N("ShaderNodeTexNoise"); n3.inputs["Scale"].default_value = 5.0; n3.inputs["Detail"].default_value = 3.0; K(geo.outputs["Position"], n3.inputs["Vector"])
    h = math_("ADD", math_("MULTIPLY", math_("MINIMUM", n2.outputs[0], 0.016), 0.50), math_("MULTIPLY", n3.outputs[0], 0.030)); bump = N("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.55; bump.inputs["Distance"].default_value = 0.9; K(h, bump.inputs["Height"]); K(bump.outputs[0], b.inputs["Normal"])
    return m


def leaf(name, P, S, m, thick=0.013, density=1.0, angle=24):
    """A piece of the paper: [rows][columns] places, and where each is on the sheet."""
    P = np.asarray(P, float); S = np.asarray(S, float); n, k = P.shape[:2]; o = mesh(name, [tuple(p) for p in P.reshape(-1, 3)], [(i * k + j, i * k + j + 1, (i + 1) * k + j + 1, (i + 1) * k + j) for i in range(n - 1) for j in range(k - 1)], m, "skiff", density); me = o.data
    a = me.attributes.new("sheet", "FLOAT_VECTOR", "POINT"); a.data.foreach_set("vector", np.concatenate([S.reshape(-1, 2), np.zeros((n * k, 1))], 1).astype(np.float32).ravel()); s = o.modifiers.new("t", "SOLIDIFY"); s.thickness = thick; s.offset = 0.0; o["angle"] = angle; return o


def half(t): return WIDE * (1 - abs(t) ** 1.35) + 0.012                        # out to the edge
def edge(t): return 0.54 + 0.26 * abs(t) ** 2.1                              # and how high the edge is
def keel(t): return 0.0 if abs(t) < 0.70 else (abs(t) - 0.70) / 0.30 * edge(1.0) * 0.86
def flat(t): return 0.40 * max(1 - (abs(t) / 0.72) ** 1.3, 0.0) + 0.008
def side(t, y): k = (y - keel(t)) / (edge(t) - keel(t)); return flat(t) + (half(t) - flat(t)) * k          # how far out the side is, at a height


def build():
    paper = sheet_mat("paper", (0.965, 0.950, 0.915), (0.56, 0.70, 0.84), True); back = sheet_mat("back", (0.955, 0.938, 0.900), (0.70, 0.79, 0.88)); T = np.linspace(-1, 1, 41); dent = lambda *q: 0.006 * math.sin(q[0] * 5.1 + q[1] * 9.0 + 1.3 * q[2])
    P, S = [], []
    for t in T:                                # the hull: down one side, across, up the other
        r, s = [], []
        for z in (-1, 1):
            for k in ((1, 0.66, 0.33, 0) if z < 0 else (0, 0.33, 0.66, 1)): y = keel(t) + (edge(t) - keel(t)) * k; w = flat(t) + (half(t) - flat(t)) * k + 0.020 * math.sin(math.pi * k) * (1 - abs(t)); r.append((L * t * (1 + 0.03 * k * abs(t)), y, z * (w + dent(t, k, z) * (1 - abs(t))))); s.append((L * t * 0.92 + z * 0.1 + k * 0.10, z * (0.45 + 0.70 * k)))
        P.append(r); S.append(s)
    skin = lambda t, k, z: flat(t) + (half(t) - flat(t)) * k + 0.020 * math.sin(math.pi * k) * (1 - abs(t)) + dent(t, k, z) * (1 - abs(t))
    leaf("hull", P, S, paper, 0.016)
    for z in (-1, 1):                          # the flap folded up outside, on each side: its edge runs down from the middle
        P, S = [], []
        for t in np.arange(0, 0.801, 0.05):          # (the hull's own steps, so it lies on it everywhere)
            top, low = edge(t) - 0.022, keel(t) + 0.05 + (edge(t) - keel(t) - 0.05) * min(t / 0.84, 1) ** 1.6; P.append([(z * L * t * (1 + 0.03 * h * abs(t)), y, z * (skin(z * t, h, z) + 0.022)) for y, h in ((y, (y - keel(t)) / (edge(t) - keel(t))) for y in (low + (top - low) * k for k in (0, 0.25, 0.5, 0.75, 1)))]); S.append([(0.2 + t * 1.7 - k * 0.5, 0.3 + t * 0.8 + k * 0.4) for k in (0, 0.25, 0.5, 0.75, 1)])
        leaf("flap", P, S, back, 0.010)
    P, S = [], []                              # what you stand on
    for t in np.linspace(-0.735, 0.735, 25): w = side(t, FLOOR) - 0.010; P.append([(L * t, FLOOR + 0.004 * math.sin(t * 17 + j) + 0.018 * abs(j) ** 3, j * w) for j in (-1, -0.5, 0, 0.5, 1)]); S.append([(L * t, j * w + 0.05) for j in (-1, -0.5, 0, 0.5, 1)])
    leaf("floor", P, S, back, 0.010)
    # the peak: four faces, pulled up out of the middle and pushed back, no higher than your shoulder
    tip = (-0.98, 1.04); a, c = -1.42, -0.18
    for z in (-1, 1):
        for x0, o in ((a, 0), (c, 1)):
            P, S = [], []
            for i in range(9):
                v = i / 8; foot = np.array((-0.80, FLOOR + 0.006, z * 0.40)); top = np.array((tip[0], tip[1], z * 0.003)); end = np.array((x0, FLOOR + 0.006, z * 0.003)); left, right = foot + (top - foot) * v, end + (top - end) * v; row = [left + (right - left) * k + np.array((0, 0, z * 0.012 * math.sin(math.pi * k) * (1 - v))) for k in np.linspace(0, 1, 6)]; P.append(row); S.append([(p[0] * 0.8 + p[1] * (0.5 if o else -0.5), p[1] * 0.85 + p[0] * (0.35 if o else -0.35)) for p in row])
            leaf("peak", P, S, paper if o else back, 0.010)
    # and a fold across, to sit on
    P = [[(x, y, k * (side(x / L, min(y, 0.45)) - 0.012)) for k in (-1, -0.5, 0, 0.5, 1)] for x, y in ((-0.20, FLOOR), (-0.17, 0.41), (0.06, 0.42), (0.10, FLOOR))]; leaf("seat", P, [[(z_ + 0.4, q) for z_ in (-0.8, -0.4, 0, 0.4, 0.8)] for q in (0, 0.27, 0.50, 0.78)], back, 0.012, 1.0, 40)
    wax = mat("wax", (0.98, 0.94, 0.84), 0.6); wick = mat("wick", (0.05, 0.04, 0.04), 0.9); tin = mat("tin", (0.82, 0.78, 0.68), 0.4)
    lathe([(0.0, FLOOR + 0.012), (0.085, FLOOR + 0.012), (0.092, FLOOR + 0.030), (0.086, FLOOR + 0.030), (0.080, FLOOR + 0.020), (0.0, FLOOR + 0.020)], (1.02, 0, 0), tin, "skiff", 20, 1.4); lathe([(0.0, FLOOR + 0.02), (0.050, FLOOR + 0.02), (0.049, 0.352), (0.043, 0.362), (0.018, 0.352), (0.0, 0.350)], (1.02, 0, 0), wax, "skiff", 18, 1.6); lathe([(0, 0.35), (0.0035, 0.35), (0.0028, 0.385), (0, 0.387)], (1.02, 0, 0), wick, "skiff", 6)
    sky((0.90, 0.95, 1.0), (0.93, 0.97, 1.0), (0.70, 0.82, 0.84), 0.92); sun((-0.35, -0.85, -0.38), 1.7, (1.0, 0.97, 0.90), 9.0)


def clean(path):
    """Inside the folds, where nobody can see, it's black; from far off that would bleed out along the edges. There, the nearest paper goes on instead."""
    from PIL import Image; from scipy.ndimage import distance_transform_edt, binary_dilation
    p = np.asarray(Image.open(path).convert("RGB")); dark = binary_dilation(p.mean(-1) < 118, iterations=3); i = distance_transform_edt(dark, return_distances=False, return_indices=True); Image.fromarray(p[i[0], i[1]]).save(path, optimize=True)


if __name__ == "__main__":
    reset("skiff", 48); build()
    for o in list(bpy.data.objects):
        if o.type != "MESH": continue
        for md in list(o.modifiers): bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier=md.name)
        if "angle" in o: shade(o, o["angle"])
    if "look" in sys.argv: p = sys.argv[-1]; look(p, (3.4, 2.4, 3.0), (0, 0.4, 0), 42, (900, 620), 1.0, 24); look(p.replace(".png", "_in.png"), (0.34, 1.42, 0), (1.6, 0.85, 0), 90, (900, 620), 1.0, 24)
    else: a = join("skiff"); unwrap(a, 0.004); bake(a, 2048, OUT + "/prop_skiff.png", samples=24); clean(OUT + "/prop_skiff.png"); print(len(a.data.polygons), "faces"); export("skiff", ["skiff"])
