"""THE WHITE BATHS: a long white vault, a long green pool, and slots of light down both sides. (The tiles themselves are drawn by the game:
their lines are finer than any picture of the whole room could be.)"""
from kit import *

W, HS = 3.6, 3.2                     # half the width; where the walls turn into the vault (a half circle)
Z0, ZE, ZB = 3.2, -20.6, -23.2       # the wall behind you; the first of the arches inside arches; the wall at the very end
PW, PZ0, DEEP = 1.9, 1.0, 1.45       # the pool: half its width, where it starts, how deep
SLOTS = [-0.8 - 2.4 * k for k in range(8)]
SW, SH, T = 0.46, 3.0, 0.5           # a slot: width, height; the walls' thickness
SUN = (0.922, 0.374, -0.102)         # toward it


def arc(r, y, n=40, a0=0.0, a1=180.0): return [(math.cos(math.radians(a0 + (a1 - a0) * k / n)) * r, y + math.sin(math.radians(a0 + (a1 - a0) * k / n)) * r) for k in range(n + 1)]


def vault(m, group, density):
    p = arc(W, HS, 48); v = []; f = []; zs = np.linspace(Z0 + 0.1, ZE - 0.1, 9)
    for z in zs: v += [(x, y, float(z)) for x, y in p]
    n = len(p)
    for j in range(len(zs) - 1): f += [(j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i) for i in range(n - 1)]
    o = mesh("vault", v, f, m, group, density, True); q = o.data.polygons[24]
    r = arc(W + 0.36, HS, 32); k = len(r)          # (and something over it that's never seen: or the sun gets at the edges of the walls, just past where the two meet, and draws a bright line there)
    mesh("over", [(x, y, z) for z in (Z0 + 0.4, ZE - 0.1) for x, y in r], [(i, i + 1, k + i + 1, k + i) for i in range(k - 1)], m, "ghost")
    mesh("collar", [(x, y, Z0 - 0.02) for h in (W + 0.001, W + 0.42) for x, y in [(h, 0.0)] + arc(h, HS, 48) + [(-h, 0.0)]], [(i, i + 1, 51 + i + 1, 51 + i) for i in range(50)], m, "ghost")          # (and round the outside, hard up against the end wall, for the same reason)
    if q.normal.z > 0: o.data.flip_normals()
    return o


def end_light(state):
    """The wall at the end: lit from the water up."""
    m = mat("endwall", (0.70, 0.86, 0.88), 0.3); nt = m.node_tree; b = nt.nodes["Principled BSDF"]; geo = nt.nodes.new("ShaderNodeNewGeometry"); sep = nt.nodes.new("ShaderNodeSeparateXYZ"); nt.links.new(geo.outputs["Position"], sep.inputs[0])
    r = nt.nodes.new("ShaderNodeMapRange"); r.inputs["From Min"].default_value = 0.0; r.inputs["From Max"].default_value = 3.9; nt.links.new(sep.outputs["Z"], r.inputs["Value"])
    c = nt.nodes.new("ShaderNodeValToRGB"); e = c.color_ramp.elements; e[0].position = 0.0; e[0].color = srgb((0.90, 0.97, 0.99) if state == 0 else (0.62, 0.86, 0.90)); e[1].position = 1.0; e[1].color = srgb((0.34, 0.60, 0.68) if state == 0 else (0.16, 0.34, 0.50)); nt.links.new(r.outputs[0], c.inputs[0])
    nt.links.new(c.outputs[0], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = 0.50 if state == 0 else 0.9; return m


def build(state):
    white = mat("white", (0.93, 0.93, 0.91), 0.20, noise=0.03, noise_scale=0.8)
    deck = mat("deck", (0.90, 0.90, 0.87), 0.24, noise=0.05, noise_scale=1.4)
    trim = mat("trim", (0.42, 0.50, 0.49), 0.25)
    basin = mat("basin", (0.76, 0.89, 0.87), 0.25, noise=0.05, noise_scale=0.8)
    ring = mat("steel", (0.80, 0.80, 0.78), 0.3); lamp = mat("lamp", (0.95, 0.96, 0.92), 0.3, emit=0.0 if state == 0 else 9.0)
    zm = (Z0 + ZB) * 0.5; zl = Z0 - ZB
    for s in (-1, 1):
        sheet([(ZE - 0.1, -0.3), (Z0 + 0.1, -0.3), (Z0 + 0.1, HS), (ZE - 0.1, HS)], [arch(z, 0.012, SW, SH, 16) for z in SLOTS], T, (s * (W + T * 0.5), 0, 0), "x", white, "room", 0.9)
        box((s * (PW + W) * 0.5 + s * 0.06, -0.1, zm), (W - PW - 0.12, 0.2, zl), deck, "room", density=1.15)
        box((s * (PW + 0.06), -0.10, (PZ0 + 0.12 + ZB) * 0.5), (0.12, 0.2, PZ0 + 0.12 - ZB), trim, "room", density=1.0)
        box((s * (PW + 0.05), -DEEP * 0.5 - 0.2, (PZ0 + ZB) * 0.5), (0.1, DEEP, PZ0 - ZB), basin, "room", density=0.8)
        box((s * (W - 0.21), 0.21, -9.2), (0.42, 0.42, 1.5), white, "room", 0.012, 1.1)                # a tiled bench
        for k in range(6):                                                                                # lights under the water
            z = -1.2 - k * 3.9; o = lathe([(0.0, 0.0), (0.105, 0.0), (0.105, 0.012), (0.0, 0.012)], (0, 0, 0), lamp, "room", 20, 1.4); q = lathe([(0.105, 0.0), (0.14, 0.0), (0.14, 0.022), (0.105, 0.022)], (0, 0, 0), ring, "room", 20, 1.4)
            for x in (o, q): x.matrix_world = Matrix.Translation(g(s * PW, -0.72, z)) @ Matrix.Rotation(math.radians(-90 * s), 4, "Y")
    box((0, -0.1, (Z0 + PZ0) * 0.5 + 0.06), (2 * PW + 0.24, 0.2, Z0 - PZ0 - 0.12), deck, "room", density=1.15); box((0, -0.10, PZ0 + 0.06), (2 * PW, 0.2, 0.12), trim, "room")
    box((0, -DEEP - 0.05, (PZ0 + ZB) * 0.5), (2 * PW, 0.1, PZ0 - ZB), basin, "room", density=0.9); box((0, -DEEP * 0.5 - 0.2, PZ0 + 0.05), (2 * PW, DEEP, 0.1), basin, "room", density=0.8)
    vault(white, "room", 0.62)
    # the wall behind you, and the yellow door in it
    sheet([(-W - 0.012, -0.05), (W + 0.012, -0.05)] + arc(W + 0.012, HS, 48), [rrect(0.0, 1.035, 1.17, 2.09, 0.004, 1)], 0.3, (0, 0, Z0 + 0.15), "z", white, "room", 0.7)
    stand("door_frame", (0, 0, Z0 + 0.075), math.pi, tint=(0.92, 1.0, 1.0)); stand("yellow_door", (0, 0, Z0 + 0.09), math.pi); box((0, 1.05, Z0 + 0.32), (1.5, 2.3, 0.03), white, "ghost")
    # arches inside arches, down to the water
    X = W + 0.3
    for i, (r, y) in enumerate(((2.95, 2.7), (2.42, 2.35), (PW, 2.05))):
        z = ZE - 0.3 - i * 0.6; sheet([(X, -0.02), (X, 7.4), (-X, 7.4), (-X, -0.02), (-r, -0.02)] + arc(r, y, 36)[::-1] + [(r, -0.02)], [], 0.6, (0, 0, z), "z", white, "room", 0.9)
    box((0, 1.7, ZB - 0.05), (2 * PW + 0.6, 6.6, 0.1), end_light(state), "room", density=0.9)
    for s in (-1, 1): box((s * (PW + 0.15), 2.0, (ZE - 1.8 + ZB) * 0.5), (0.3, 5.0, abs(ZB - ZE + 1.8)), white, "room", density=0.6)
    box((0, 4.3, (ZE - 1.8 + ZB) * 0.5), (2 * PW + 0.6, 0.3, abs(ZB - ZE + 1.8)), white, "room", density=0.5)
    # the arches of light over the vault: the game lights them one by one; in the evening picture they're all lit
    if state == 1:
        warm = mat("warm", (1.0, 0.89, 0.73), 0.5, emit=13.0)
        for z in SLOTS:
            v = [(x, y, z + d) for x, y in arc(W - 0.012, HS, 40) for d in (-0.035, 0.035)]; mesh("band", v, [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(40)], warm, "ghost")
    # ---- not walked through
    for s in (-1, 1): col((s * (W + 0.2), 2.0, zm), (0.4, 5, zl + 1)); col((s * (W - 0.21), 0.3, -9.2), (0.44, 0.6, 1.5)); col((s * (2.95 + 1.0), 2.0, ZE - 0.5), (2.0, 5, 1.0)); col((s * (2.42 + 1.0), 2.0, ZE - 1.2), (2.0, 5, 1.0))
    col((0, -0.1, zm), (2 * W, 0.2, zl)); col((0, 2.0, Z0 + 0.2), (8, 5, 0.4)); col((0, 2.0, ZB), (8, 5, 0.4))
    if state == 0:
        sky((0.95, 0.96, 1.0), (1.0, 0.985, 0.94), (0.97, 0.94, 0.90), 9.0); sun(tuple(-c for c in SUN), 30.0, (1.0, 0.95, 0.86), 0.7)
    else:
        sky((0.20, 0.26, 0.50), (0.46, 0.48, 0.72), (0.30, 0.34, 0.52), 1.6)


if __name__ == "__main__":
    EXP = {0: np.array((1.48, 1.37, 1.44)), 1: np.array((1.70, 1.43, 1.41))}
    if "look" in sys.argv:
        for st in (0, 1):
            reset("baths", 24); build(st); box((0, -0.12, (PZ0 + ZB) * 0.5), (2 * PW, 0.01, PZ0 - ZB), mat("w", (0.35, 0.62, 0.58), 0.05), "w")
            look(sys.argv[-1].replace(".png", "%d.png" % st), (0.0, 1.65, 2.6), (0.0, 1.9, -10), 82, (380, 520), EXP[st], 20)
    else:
        only = [int(a) for a in sys.argv[1:] if a in "01"] or [0, 1]
        for st, tag in ((0, ""), (1, "_dusk")):
            if st not in only: continue
            reset("baths", 48); build(st)
            eyes = [(x, y, z) for z in np.linspace(-22.0, 2.8, 11) for x in (-3.2, 0.0, 3.2) for y in (-1.0, 0.4, 1.75)]
            a = ready("room", eyes); bake(a, 2048, OUT + "/baths_room%s.png" % tag, EXP[st]); look(OUT + "/baths_pano%s.png" % tag, (0, 0.7, -9.0), (0, 0.7, -20), size=(1024, 512), samples=64, pano=True, exposure=EXP[st]); light_models("baths", EXP[st], more=st == 0 and 1 in only)
            if st == 0: export("baths", ["room"])
