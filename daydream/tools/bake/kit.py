"""The baking kit: builds a place out of meshes, lights it with Cycles, and writes what the game loads:
    places/<place>.glb        the meshes (one per picture), with collision meshes named *-colonly
    places/<place>_<part>.png the finished picture of each mesh: colour and light together, as a camera would see it
    places/<place>_<part>_surf.png what it's made of (run with SURF=1): red = how rough, green = how metal, blue = how much sun falls on it
So the game itself works out no light at all. Everything here is in the GAME's axes (x right, y up, z toward you).
"""
import math, os, sys, time
import bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "places")


def g(x, y, z):                      # game axes -> Blender's
    return Vector((x, -z, y))


def reset(name, samples=96):
    _mats.clear(); STOOD.clear(); _specks.clear()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.name = name
    s.render.engine = "CYCLES"
    s.cycles.device = "CPU"
    s.cycles.samples = samples
    s.cycles.use_denoising = True
    s.cycles.max_bounces = 8
    s.cycles.diffuse_bounces = 6
    s.cycles.caustics_reflective = False
    s.cycles.caustics_refractive = False
    s.cycles.sample_clamp_indirect = 4.0
    s.view_settings.view_transform = "Raw"
    s.world = bpy.data.worlds.new("sky")
    return s


# ---------------------------------------------------------------- materials

_mats = {}


def srgb(c):
    return tuple(((v / 12.92) if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4) for v in c[:3]) + (1.0,)


def mat(name, color, rough=0.8, emit=0.0, noise=0.0, noise_scale=3.0, tiles=None, metal=0.0, alpha=1.0):
    """`color` as you'd pick it on screen. noise: gentle unevenness. tiles: (size x, size y, line width, line colour, axis)"""
    key = bpy.context.scene.name + name
    if key in _mats and _mats[key].name in bpy.data.materials:
        return _mats[key]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    col = nt.nodes.new("ShaderNodeRGB")
    col.outputs[0].default_value = srgb(color)
    out = col.outputs[0]
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    if tiles:
        sx, sy, line, lc, axis = tiles
        sep = nt.nodes.new("ShaderNodeSeparateXYZ")
        nt.links.new(geo.outputs["Position"], sep.inputs[0])
        pick = {"floor": ("X", "Y"), "wx": ("Y", "Z"), "wz": ("X", "Z")}[axis]
        masks = []
        for ax, size in zip(pick, (sx, sy)):
            a = nt.nodes.new("ShaderNodeMath"); a.operation = "DIVIDE"; a.inputs[1].default_value = size
            nt.links.new(sep.outputs[ax], a.inputs[0])
            f = nt.nodes.new("ShaderNodeMath"); f.operation = "FRACT"; nt.links.new(a.outputs[0], f.inputs[0])
            c = nt.nodes.new("ShaderNodeMath"); c.operation = "LESS_THAN"; c.inputs[1].default_value = line / size
            nt.links.new(f.outputs[0], c.inputs[0]); masks.append(c)
        mx = nt.nodes.new("ShaderNodeMath"); mx.operation = "MAXIMUM"
        nt.links.new(masks[0].outputs[0], mx.inputs[0]); nt.links.new(masks[1].outputs[0], mx.inputs[1])
        mix = nt.nodes.new("ShaderNodeMix"); mix.data_type = "RGBA"
        nt.links.new(mx.outputs[0], mix.inputs["Factor"]); nt.links.new(out, mix.inputs[6]); mix.inputs[7].default_value = srgb(lc)
        out = mix.outputs[2]
    if noise > 0.0:
        n = nt.nodes.new("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = noise_scale; n.inputs["Detail"].default_value = 8.0
        nt.links.new(geo.outputs["Position"], n.inputs["Vector"])
        r = nt.nodes.new("ShaderNodeMapRange"); r.inputs["From Min"].default_value = 0.3; r.inputs["From Max"].default_value = 0.7
        r.inputs["To Min"].default_value = 1.0 - noise; r.inputs["To Max"].default_value = 1.0 + noise * 0.4
        nt.links.new(n.outputs["Fac" if "Fac" in n.outputs else 0], r.inputs["Value"])
        mul = nt.nodes.new("ShaderNodeMix"); mul.data_type = "RGBA"; mul.blend_type = "MULTIPLY"; mul.inputs["Factor"].default_value = 1.0
        nt.links.new(out, mul.inputs[6]); nt.links.new(r.outputs[0], mul.inputs[7])
        out = mul.outputs[2]
    nt.links.new(out, b.inputs["Base Color"])
    if emit > 0.0:
        nt.links.new(out, b.inputs["Emission Color"])
        b.inputs["Emission Strength"].default_value = emit
    _mats[key] = m
    return m


# ---------------------------------------------------------------- shapes (each returns the object)

def _obj(name, me, m, group, density=1.0):
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    if m:
        me.materials.clear(); me.materials.append(m)
    o["group"] = group
    o["density"] = density
    return o


def mesh(name, verts, faces, m, group, density=1.0, smooth=False):
    me = bpy.data.meshes.new(name)
    me.from_pydata([g(*v) for v in verts], [], faces)
    me.update()
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    if smooth:
        for p in me.polygons: p.use_smooth = True
    return _obj(name, me, m, group, density)


def box(c, size, m, group, bevel=0.0, density=1.0, rot=0.0, segs=2):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=(size[0], size[2], size[1]), verts=bm.verts)
    if bevel > 0.0:
        bmesh.ops.bevel(bm, geom=bm.edges[:] , offset=min(bevel, min(size) * 0.49), segments=segs, affect="EDGES", profile=0.5)
    me = bpy.data.meshes.new("box"); bm.to_mesh(me); bm.free()
    if bevel > 0.0:
        for p in me.polygons: p.use_smooth = len(p.vertices) == 4 and p.area < max(size) * bevel * 2.2
    o = _obj("box", me, m, group, density)
    o.location = g(*c)
    o.rotation_euler = (0, 0, math.radians(rot))
    return o


def tube(pts, r, m, group, sides=10, density=1.0, closed=False, round_corners=0.0):
    pts = [Vector(p) for p in pts]
    if round_corners > 0.0:
        new = [pts[0]]
        for i in range(1, len(pts) - 1):
            a, b, c = pts[i - 1], pts[i], pts[i + 1]
            d1 = (a - b).normalized() * min(round_corners, (a - b).length * 0.49); d2 = (c - b).normalized() * min(round_corners, (c - b).length * 0.49)
            for k in range(6):
                t = k / 5.0
                new.append((b + d1) * (1 - t) ** 2 + b * 2 * t * (1 - t) + (b + d2) * t * t)
        pts = new + [pts[-1]]
    cu = bpy.data.curves.new("tube", "CURVE"); cu.dimensions = "3D"
    sp = cu.splines.new("POLY"); sp.points.add(len(pts) - 1); sp.use_cyclic_u = closed
    for p, q in zip(sp.points, pts): p.co = (*g(*q), 1.0)
    cu.bevel_depth = r; cu.bevel_resolution = max((sides - 4) // 2, 0); cu.use_fill_caps = True
    return _curve(cu, m, group, density, True)


def _curve(cu, m, group, density, smooth):
    o = bpy.data.objects.new("c", cu); bpy.context.collection.objects.link(o)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
    bpy.data.objects.remove(o)
    for p in me.polygons: p.use_smooth = smooth
    return _obj("curve", me, m, group, density)


def rrect(cx, cy, w, h, r, n=8):
    """A rounded rectangle's outline (counter-clockwise)."""
    r = min(r, w * 0.5, h * 0.5); out = []
    for (sx, sy, a0) in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        for k in range(n + 1):
            a = math.radians(a0 + 90.0 * k / n)
            out.append((cx + sx * (w * 0.5 - r) + math.cos(a) * r, cy + sy * (h * 0.5 - r) + math.sin(a) * r))
    return out


def arch(cx, y0, w, h, n=20):
    """A doorway with a round top."""
    r = w * 0.5
    return [(cx - r, y0), (cx + r, y0)] + [(cx + math.cos(math.pi * k / n) * r, y0 + h - r + math.sin(math.pi * k / n) * r) for k in range(n + 1)]


def sheet(outer, holes, thick, at, facing, m, group, density=1.0, bevel=0.0):
    """A flat panel with holes, drawn as (across, up). facing: "x" (across = z) or "z" (across = x) or "y" (lying: across = x, up = z)"""
    cu = bpy.data.curves.new("sheet", "CURVE"); cu.dimensions = "2D"; cu.fill_mode = "BOTH"
    cu.extrude = thick * 0.5; cu.bevel_depth = bevel; cu.bevel_resolution = 1
    for loop in [outer] + list(holes):
        sp = cu.splines.new("POLY"); sp.points.add(len(loop) - 1); sp.use_cyclic_u = True
        for p, q in zip(sp.points, loop): p.co = (q[0], q[1], 0.0, 1.0)
    o = _curve(cu, m, group, density, False)
    to = {"x": lambda v: g(at[0] + v.z, at[1] + v.y, at[2] + v.x), "z": lambda v: g(at[0] + v.x, at[1] + v.y, at[2] + v.z),
          "y": lambda v: g(at[0] + v.x, at[1] + v.z, at[2] + v.y)}[facing]
    for v in o.data.vertices: v.co = to(v.co.copy())
    o.data.update()
    fix_normals(o)
    return o


def fix_normals(o):
    bm = bmesh.new(); bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free()


def profile(points, z0, z1, m, group, axis="z", density=1.0, smooth=True, close=True):
    """A closed outline (x, y) pulled along z (or, axis x: outline is (z, y) pulled along x)."""
    n = len(points); v = []
    for z in (z0, z1):
        for p in points: v.append((p[0], p[1], z) if axis == "z" else (z, p[1], p[0]))
    f = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n if close else n - 1)]
    if close: f += [tuple(range(n)), tuple(range(n, 2 * n))]
    o = mesh("profile", v, f, m, group, density)
    if smooth: shade(o, 40)
    return o


def shade(o, angle=40):
    bpy.context.view_layer.objects.active = o
    for x in bpy.context.selected_objects: x.select_set(False)
    o.select_set(True)
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(angle))


def lathe(prof, at, m, group, segs=24, density=1.0):
    v = []; f = []; n = len(prof)
    for i in range(segs):
        a = math.tau * i / segs
        for r, y in prof: v.append((at[0] + math.cos(a) * r, at[1] + y, at[2] + math.sin(a) * r))
    for i in range(segs):
        for j in range(n - 1):
            f.append((i * n + j, i * n + j + 1, ((i + 1) % segs) * n + j + 1, ((i + 1) % segs) * n + j))
    o = mesh("lathe", v, f, m, group, density); fix_normals(o); shade(o, 40)
    return o


def col(c, size, rot=0.0):
    """A box you can't walk through (not drawn)."""
    o = box(c, size, None, "col-colonly", rot=rot)
    o.hide_render = True
    return o


def terrain(h, x0, z0, x1, z1, step, m, group, name=None):
    """Ground: a grid at height h(x, z) (numpy arrays in, array out). Also writes the heights for the game's grass and footing."""
    nx = int(round((x1 - x0) / step)) + 1; nz = int(round((z1 - z0) / step)) + 1
    X, Z = np.meshgrid(np.linspace(x0, x1, nx), np.linspace(z0, z1, nz)); Y = h(X, Z)
    v = [(float(a), float(b), float(c)) for a, b, c in zip(X.ravel(), Y.ravel(), Z.ravel())]
    f = [(j * nx + i, j * nx + i + 1, (j + 1) * nx + i + 1, (j + 1) * nx + i) for j in range(nz - 1) for i in range(nx - 1)]
    me = bpy.data.meshes.new("ground"); me.from_pydata([g(*q) for q in v], [], [t[::-1] for t in f]); me.update()
    for p in me.polygons: p.use_smooth = True
    if name:
        with open(os.path.join(OUT, name + "_heights.bin"), "wb") as fh:
            fh.write(np.array([nx, nz], np.int32).tobytes() + np.array([x0, z0, x1, z1], np.float32).tobytes() + Y.astype(np.float32).tobytes())
    o = _obj("ground", me, m, group)
    if o.data.polygons[0].normal.z < 0: o.data.flip_normals()
    return o


def fbm(x, z, scale, seed=0, octaves=5):
    """Smooth noise about -1..1"""
    rng = np.random.default_rng(seed); out = np.zeros_like(x, dtype=np.float64); amp = 1.0; tot = 0.0
    for k in range(octaves):
        t = rng.random((64, 64)); a = x / scale * 2 ** k + 13.7 * k; b = z / scale * 2 ** k + 7.1 * k
        i = np.floor(a).astype(int); j = np.floor(b).astype(int); u = a - i; w = b - j; u = u * u * (3 - 2 * u); w = w * w * (3 - 2 * w)
        s = lambda p, q: t[p % 64, q % 64]
        out += amp * ((s(i, j) * (1 - u) + s(i + 1, j) * u) * (1 - w) + (s(i, j + 1) * (1 - u) + s(i + 1, j + 1) * u) * w - 0.5) * 2; tot += amp; amp *= 0.5
    return out / tot


# ---------------------------------------------------------------- light

def sun(direction, strength, color=(1, 1, 1), soft=0.6):
    """direction: where the light travels, in the game's axes"""
    l = bpy.data.lights.new("sun", "SUN"); l.energy = strength; l.color = srgb(color)[:3]; l.angle = math.radians(soft)
    o = bpy.data.objects.new("sun", l); bpy.context.collection.objects.link(o)
    o.rotation_euler = g(*direction).to_track_quat("-Z", "Y").to_euler()
    return o


def sky(zenith, horizon, ground, strength=1.0):
    """A plain sky to light by: three colours from the top down."""
    w = bpy.context.scene.world; w.use_nodes = True; nt = w.node_tree; nt.nodes.clear()
    tc = nt.nodes.new("ShaderNodeTexCoord"); sep = nt.nodes.new("ShaderNodeSeparateXYZ"); nt.links.new(tc.outputs["Generated"], sep.inputs[0])
    mr = nt.nodes.new("ShaderNodeMapRange"); mr.inputs["From Min"].default_value = -1.0; nt.links.new(sep.outputs["Z"], mr.inputs["Value"])
    ramp = nt.nodes.new("ShaderNodeValToRGB"); e = ramp.color_ramp.elements
    e[0].position = 0.47; e[0].color = srgb(ground); e[1].position = 1.0; e[1].color = srgb(zenith)
    x = ramp.color_ramp.elements.new(0.505); x.color = srgb(horizon)
    nt.links.new(mr.outputs[0], ramp.inputs[0])
    bg = nt.nodes.new("ShaderNodeBackground"); bg.inputs["Strength"].default_value = strength
    out = nt.nodes.new("ShaderNodeOutputWorld")
    nt.links.new(ramp.outputs[0], bg.inputs[0]); nt.links.new(bg.outputs[0], out.inputs[0])


# ---------------------------------------------------------------- models off the shelf (tools/bake/shelf.py)

STOOD = []; _specks = []; _lit = {}


def stand(name, p=(0, 0, 0), turn=0.0, tilt=(0, 0), big=1.0, tint=(1, 1, 1), flip=""):
    """One of them, in the game's axes: `turn` and `tilt` in radians, as in the game."""
    from model import rot
    m = np.eye(4); m[:3, :3] = rot(tilt[0], turn, tilt[1]) @ np.diag(np.broadcast_to(big, 3) * [-1 if a in flip else 1 for a in "xyz"]); m[:3, 3] = p; STOOD.append([name, m, tuple(tint), _Thing])


class _Thing: name = "d0"; own = False; at = [np.eye(4)]; show = 0; layer = 0


def _in_the_way():
    """Puts them in the light's way."""
    if not STOOD or _specks: return
    import stand as st
    from real import Light
    L = Light.__new__(Light); L.bpy = bpy; L.scene = bpy.context.scene; L.mats = {}; L.size = 64; L.main = None; L.rest, L.lamps, L.alone = [], [], []; L.parts = [(None, [])]; o = st.in_the_way(L, "models", STOOD); o["group"] = "models"; d = st.dots(L, "dots", STOOD); d[0]["group"] = "models"; L.specks = [d]; L.standing = [STOOD]; _specks.append(L)


def _buried(L):
    """How much of what each point of the models sees is the back of something: it's inside a wall, or under the ground."""
    import stand as st
    c = L.scene; w = c.world; c.world = None; off = [o for o in bpy.data.objects if not o.hide_render and (o.type == "LIGHT" or o.get("group") == "ghost")]; was = []
    for o in off: o.hide_render = True
    for m in bpy.data.materials:
        nt = m.node_tree; b = next((q for q in nt.nodes if q.type == "BSDF_PRINCIPLED"), None) if nt else None
        if b is None: continue
        e, k = b.inputs["Emission Strength"], b.inputs["Emission Color"]; was.append((nt, b, e.default_value, tuple(k.default_value), [l.from_socket for l in e.links], [l.from_socket for l in k.links]))
        for q in (e, k):
            for l in list(q.links): nt.links.remove(l)
        n = nt.nodes.new("ShaderNodeNewGeometry"); n.name = "BURIED"; k.default_value = (1, 1, 1, 1); nt.links.new(n.outputs["Backfacing"], e)
    y = c.cycles.diffuse_bounces, c.cycles.max_bounces; c.cycles.diffuse_bounces = c.cycles.max_bounces = 1; a = st.bake(L, 24)[..., 0]; c.cycles.diffuse_bounces, c.cycles.max_bounces = y; c.world = w
    for nt, b, e, k, el, kl in was:
        nt.nodes.remove(nt.nodes["BURIED"]); b.inputs["Emission Strength"].default_value = e; b.inputs["Emission Color"].default_value = k
        for f in el: nt.links.new(f, b.inputs["Emission Strength"])
        for f in kl: nt.links.new(f, b.inputs["Emission Color"])
    for o in off: o.hide_render = False
    return a


def light_models(place, exposure=1.0, samples=160, more=False):
    """What `stand` put here: how light each of their points is, as this place's pictures would have it. `more`: there's an evening to come; it's all written after that."""
    if not STOOD: return
    if SURF: return
    import stand as st
    _in_the_way(); L = _specks[0]; c = L.scene.cycles; was = c.use_denoising; c.use_denoising = False; L.buried = lambda dots=True: _buried(L); size, a = st.worked(L, STOOD, {"dots": samples}); c.use_denoising = was
    tint = np.concatenate([st.shelf()[n].col * t for n, _, t, _ in STOOD]); lin = np.where(tint <= 0.04045, tint / 12.92, ((np.maximum(tint, 0) + 0.055) / 1.055) ** 2.4); grey = np.maximum(lin @ [0.2126, 0.7152, 0.0722], 0.06)[:, None]          # (the game's own shoulder, undone: it does it again)
    y = np.clip(tone(a[:, :3] * grey, exposure), 0, 0.995) ** 2.2; b = 1 - 0.55 * y; x = (-b + np.sqrt(b * b + 4 * y / 9)) * 4.5; e = np.concatenate([x / grey, a[:, 3:5]], 1)
    for i, (n, *_) in enumerate(STOOD):
        if n == "yellow_door" and place in _lit: v = e[size[i]:size[i + 1], :3]; v += (v @ [0.2126, 0.7152, 0.0722])[:, None] * 0.55 - v * 0.55          # (the way out stays yellow, whatever colour the evening is)
    _lit.setdefault(place, []).append(e)
    if more: return
    l = _lit.pop(place); e = l[0]
    if len(l) > 1: e = np.concatenate([l[0], l[1][:, :3], np.zeros((len(e), 1))], 1)
    st.write(type("B", (), {"cell": 24.0, "where": staticmethod(lambda c: "")})(), STOOD, size, e, {"up": 1.0}, place)


# ---------------------------------------------------------------- pictures

def tone(x, exposure=1.0, contrast=1.0):
    """Light -> screen colour: a soft shoulder, so bright things go pale and never clip."""
    x = np.maximum(x[..., :3], 0.0) * exposure
    x = x * (1.0 + x / 9.0) / (1.0 + x * 0.55)
    x = np.clip(x, 0.0, 1.0)
    s = np.where(x <= 0.0031308, x * 12.92, 1.055 * np.power(np.maximum(x, 1e-8), 1 / 2.4) - 0.055)
    if contrast != 1.0:
        s = np.clip(0.5 + (s - 0.5) * contrast, 0, 1)
    return s


def save_png(path, a):
    from PIL import Image
    d = np.random.default_rng(1).random(a.shape[:2])[..., None] - 0.5          # (a little noise: no steps in soft gradients)
    Image.fromarray((np.clip(a, 0, 1) * 255.0 + 0.5 + d * 0.9).clip(0, 255).astype(np.uint8)).save(path, optimize=True)


def fill(a):
    """Nothing black between the pieces: every empty pixel takes the colour of what's nearest, so smaller mip levels don't bleed dark."""
    full = (a.sum(-1, keepdims=True) > 0.004).astype(np.float32); lv = [(a * full, full)]
    while lv[-1][0].shape[0] > 1:
        c, w = lv[-1]; n = c.shape[0] // 2; c = c.reshape(n, 2, n, 2, 3).sum((1, 3)); w = w.reshape(n, 2, n, 2, 1).sum((1, 3)); k = np.maximum(w, 1e-6); lv.append((np.where(w > 0, c / k, 0), (w > 0).astype(np.float32)))
    out = lv[-1][0]
    for c, w in reversed(lv[:-1]): out = np.where(w > 0, c, out.repeat(2, 0).repeat(2, 1))
    return out


def pixels(img):
    a = np.empty(img.size[0] * img.size[1] * 4, dtype=np.float32); img.pixels.foreach_get(a)
    return a.reshape(img.size[1], img.size[0], 4)[::-1]


def look(path, eye, at, fov=75, size=(600, 400), exposure=1.0, samples=48, contrast=1.0, pano=False):
    """A photograph of the place, straight from Cycles (to compare with the reference pictures; or a panorama for reflections)."""
    if (SURF or MODELS) and os.path.exists(path): return
    if os.environ.get("EYES"):             # (from somewhere else: EYES="x,y,z>x,y,z x,y,z>x,y,z")
        q = os.environ.pop("EYES").split()
        for i, e in enumerate(q): a, b = [tuple(map(float, k.split(","))) for k in e.split(">")]; look(path.replace(".png", "_%d.png" % i), a, b, 70, (560, 460), exposure, samples, contrast)
        sys.exit()
    s = bpy.context.scene; _in_the_way()
    c = bpy.data.cameras.new("eye"); o = bpy.data.objects.new("eye", c); bpy.context.collection.objects.link(o)
    o.location = g(*eye); d = g(*at) - g(*eye)
    if pano:
        c.type = "PANO"
        try: c.panorama_type = "EQUIRECTANGULAR"
        except Exception: c.cycles.panorama_type = "EQUIRECTANGULAR"
        o.rotation_euler = (math.pi / 2, 0, 0)       # the picture's middle looks along the game's -z
    else:
        c.lens_unit = "FOV"; c.angle = math.radians(fov); o.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    s.camera = o; s.render.resolution_x, s.render.resolution_y = size; s.render.resolution_percentage = 100
    keep = s.cycles.samples; s.cycles.samples = samples
    s.render.image_settings.file_format = "OPEN_EXR"; s.render.image_settings.color_depth = "32"; s.render.filepath = path + ".exr"
    bpy.ops.render.render(write_still=True)
    s.cycles.samples = keep
    img = bpy.data.images.load(path + ".exr"); a = pixels(img).copy(); bpy.data.images.remove(img); os.remove(path + ".exr")
    if s.render.film_transparent:
        k = np.clip(a[..., 3:4], 0, 1); save_png(path, np.concatenate((tone(a[..., :3] / np.maximum(k, 1e-3), exposure, contrast), k), -1))
    else: save_png(path, tone(a, exposure, contrast))
    bpy.data.objects.remove(o)


# ---------------------------------------------------------------- joining, unwrapping, baking, exporting

def join(group):
    objs = [o for o in bpy.data.objects if o.type == "MESH" and o.get("group") == group]
    for x in bpy.context.selected_objects: x.select_set(False)
    for o in objs:
        at = o.data.attributes.new("dens", "FLOAT", "FACE"); at.data.foreach_set("value", [float(o["density"])] * len(o.data.polygons)); o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if len(objs) > 1: bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active; o.name = group; o.data.name = group
    return o


def ready(group, eyes=None, others=(), planar=None, margin=0.0025):
    """Join, cull, unwrap. What's culled stays in the light's way as a second mesh, shrunk back a hair from the first."""
    o = join(group)
    if eyes:
        ghost = o.copy(); ghost.data = o.data.copy(); ghost["group"] = "ghost"; ghost.name = "ghost_" + group; bpy.context.collection.objects.link(ghost)
        n = len(o.data.polygons); keep = [p.center.copy() for p in o.data.polygons]
        cull(o, eyes, list(others))
        left = {tuple(round(c, 4) for c in p.center) for p in o.data.polygons}
        bm = bmesh.new(); bm.from_mesh(ghost.data); bm.faces.ensure_lookup_table()
        bmesh.ops.delete(bm, geom=[bm.faces[i] for i, c in enumerate(keep) if tuple(round(v, 4) for v in c) in left], context="FACES"); bm.to_mesh(ghost.data); bm.free()
    unwrap(o, margin, planar)
    return o


SURE = set()                                             # materials that are never dropped if they face you: walls behind things, where a sliver might show


def cull(o, eyes, block=None):
    """Drop every face that can't be seen from any of `eyes` (places the player's head can be): no picture spent on it."""
    from mathutils.bvhtree import BVHTree
    dg = bpy.context.evaluated_depsgraph_get(); trees = []
    for x in [o] + (block or []): bm = bmesh.new(); bm.from_mesh(x.data); trees.append(BVHTree.FromBMesh(bm)); bm.free()
    eyes = [g(*e) for e in eyes]; me = o.data; many = max(1, min(4, os.cpu_count() or 1))
    def part(k):                                         # (every fourth face each: the same work, shared out)
        dead = []
        for p in me.polygons:
            if p.index % many != k: continue
            if SURE and me.materials[p.material_index].name.split(".")[0] in SURE and any((e - p.center).dot(p.normal) > 0.0 for e in eyes): continue
            rng = np.random.default_rng((3, p.index)); vs = [me.vertices[i].co for i in p.vertices]; pts = [p.center + p.normal * 0.004]
            n = 3 if p.area < 0.02 else (10 if p.area < 1.0 else 40); n = max(n, int(sum((a - b).length for a, b in zip(vs, vs[1:] + vs[:1])) * 5))       # (slivers are long)
            for w in rng.dirichlet([0.7] * len(vs), n):
                q = Vector((0, 0, 0))
                for a, v in zip(w, vs): q += v * float(a)
                pts.append(q + p.normal * 0.004)
            seen = False
            for q in pts:
                for e in eyes:
                    d = e - q; l = d.length
                    if d.dot(p.normal) > 0.0 and all(t.ray_cast(q, d / l, l)[0] is None for t in trees): seen = True; break
                if seen: break
            if not seen: dead.append(p.index)
        return dead
    pids = []; dead = []
    for k in range(many):
        r, w = os.pipe(); pid = os.fork()
        if pid == 0: os.close(r); f = os.fdopen(w, "w"); f.write(" ".join(map(str, part(k)))); f.close(); os._exit(0)
        os.close(w); pids.append((pid, r))
    for pid, r in pids: dead += [int(i) for i in os.fdopen(r).read().split()]; assert os.waitpid(pid, 0)[1] == 0, "a helper failed"
    bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table(); n = len(bm.faces)
    bmesh.ops.delete(bm, geom=[bm.faces[i] for i in dead], context="FACES"); bm.to_mesh(me); bm.free()
    print("%s: %d of %d faces can be seen" % (o.name, n - len(dead), n), flush=True)


def unwrap(o, margin=0.0025, planar=None):
    """One picture for the whole mesh: every patch at its true size (times its density). planar=(x0, z0, x1, z1): straight down instead."""
    me = o.data
    while me.uv_layers: me.uv_layers.remove(me.uv_layers[0])
    me.uv_layers.new(name="light")
    if planar:
        x0, z0, x1, z1 = planar; uv = me.uv_layers[0].data
        for l in me.loops:
            v = me.vertices[l.vertex_index].co; uv[l.index].uv = ((v.x - x0) / (x1 - x0), 1.0 - (-v.y - z0) / (z1 - z0))
        return
    bpy.context.view_layer.objects.active = o
    for x in bpy.context.selected_objects: x.select_set(False)
    o.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(50), island_margin=0.0, area_weight=0.0, correct_aspect=False, scale_to_bounds=False)
    bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.average_islands_scale()
    bpy.ops.object.mode_set(mode="OBJECT")
    d = me.attributes["dens"].data; uv = me.uv_layers[0].data
    for p in me.polygons:
        k = d[p.index].value
        if k != 1.0:
            for li in p.loop_indices: uv[li].uv *= k
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(rotate=True, scale=True, margin_method="FRACTION", margin=margin, shape_method="CONVEX")
    bpy.ops.object.mode_set(mode="OBJECT")


SURF = bool(os.environ.get("SURF"))           # only what things are made of; the light and the meshes are done
MODELS = bool(os.environ.get("MODELS"))       # only the light on the models that stand there; the rest is done
METAL = {"steel": (0.30, 1.0), "brass": (0.22, 1.0), "metal": (0.45, 1.0), "plate": (0.40, 0.95), "enamel": (0.36, 0.62), "red": (0.25, 0.0), "leather": (0.45, 0.0), "lamp": (0.30, 0.0), "glass": (0.06, 0.0), "glassy": (0.06, 0.0)}


def carve(group, holes):
    """Takes boxes (middle, size) out of everything there is of a group so far: real windows in what was solid."""
    cut = []
    for c, z in holes:
        o = box(c, z, None, "carve"); cut.append(o)
    lo = [np.array(c) - np.array(z) / 2 for c, z in holes]; hi = [np.array(c) + np.array(z) / 2 for c, z in holes]; bpy.context.view_layer.update()
    for o in [q for q in bpy.data.objects if q.type == "MESH" and q.get("group") == group]:
        P = np.array([(o.matrix_world @ v.co)[:] for v in o.data.vertices]); P = np.stack([P[:, 0], P[:, 2], -P[:, 1]], 1); a, b = P.min(0), P.max(0); hit = [k for k in range(len(holes)) if np.all(a < hi[k]) and np.all(b > lo[k])]
        if not hit: continue
        for k in hit: m = o.modifiers.new("cut", "BOOLEAN"); m.operation = "DIFFERENCE"; m.object = cut[k]; m.solver = "EXACT"
        me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); keep = list(o.data.materials); o.modifiers.clear(); o.data = me
        while len(me.materials) > max(1, len(keep)): me.materials.pop()
        if not me.materials and keep: me.materials.append(keep[0])
        for f in me.polygons: f.material_index = min(f.material_index, len(me.materials) - 1)
    for o in cut: bpy.data.objects.remove(o)


def in_game(built):
    """The mesh the game has already (its picture is laid out on it), made of what the one just built is made of."""
    from mathutils.bvhtree import BVHTree
    had = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=os.path.join(OUT, bpy.context.scene.name + ".glb")); new = [x for x in bpy.data.objects if x not in had]
    o = next(x for x in new if x.type == "MESH" and x.name.split(".")[0] == built.name); o.data = o.data.copy(); o.data.transform(o.matrix_world); o.parent = None; o.matrix_world = Matrix.Identity(4)
    for x in new:
        if x is not o: bpy.data.objects.remove(x)
    o.data.materials.clear(); faces = []; mats = []
    bm = bmesh.new(); bm.from_mesh(built.data); tree = BVHTree.FromBMesh(bm); bm.free()
    for m in built.data.materials: o.data.materials.append(m)
    for f in o.data.polygons:
        best = None
        for q, n, i, d in tree.find_nearest_range(f.center, 0.02) or [tree.find_nearest(f.center)]:
            k = d - 0.02 * f.normal.dot(n)                              # (nearest, and facing the same way)
            if best is None or k < best[0]: best = (k, i)
        f.material_index = built.data.polygons[best[1]].material_index
    built.hide_render = True
    return o


def surf(built, size, path, margin=6):
    """What a mesh is made of, laid out like its picture. Quick: only the sun is worked out, and only where it falls straight on something."""
    t = time.time(); _in_the_way(); o = in_game(built); s = bpy.context.scene; img = bpy.data.images.new("surf", size, size, float_buffer=True, alpha=False); img.colorspace_settings.name = "Non-Color"
    b = s.render.bake; b.margin = margin; b.margin_type = "EXTEND"; s.cycles.use_denoising = False
    for x in bpy.context.selected_objects: x.select_set(False)
    o.select_set(True); bpy.context.view_layer.objects.active = o; ends = []
    for m in o.data.materials:
        nt = m.node_tree; n = nt.nodes.new("ShaderNodeTexImage"); n.image = img; nt.nodes.active = n; p = nt.nodes["Principled BSDF"]; k = m.name.split(".")[0]
        r, me = METAL.get(k, (p.inputs["Roughness"].default_value, p.inputs["Metallic"].default_value))
        e = nt.nodes.new("ShaderNodeEmission"); e.inputs[0].default_value = (r, me, 0, 1); out = next(q for q in nt.nodes if q.type == "OUTPUT_MATERIAL"); ends.append((nt, out, p)); nt.links.new(e.outputs[0], out.inputs[0])
    keep = s.cycles.samples; s.cycles.samples = 4; bpy.ops.object.bake(type="EMIT"); a = pixels(img).copy()
    for nt, out, p in ends: nt.links.new(p.outputs[0], out.inputs[0])
    lit = [m.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"] for m in bpy.data.materials if m.use_nodes and "Principled BSDF" in m.node_tree.nodes]; was = [e.default_value for e in lit]
    for e in lit: e.default_value = 0.0
    w = s.world; s.world = None; s.cycles.samples = 48; bpy.ops.object.bake(type="DIFFUSE", pass_filter={"DIRECT"}); l = pixels(img)[..., :3].max(-1); s.world = w; s.cycles.samples = keep; s.cycles.use_denoising = True
    for e, v in zip(lit, was): e.default_value = v
    top = float(np.percentile(l[l > 0.02], 98)) if (l > 0.02).any() else 1.0; a[..., 2] = np.clip(l / top, 0, 1); bpy.data.images.remove(img)
    save_png(path, fill(a[..., :3])); print("surf %s %d in %.0f s, sun up to %.2f" % (os.path.basename(path), size, time.time() - t, top), flush=True)


def bake(o, size, path, exposure=1.0, samples=None, contrast=1.0, margin=6):
    if SURF:
        if not any(q in path for q in ("_dusk", "_late", "ground")): surf(o, size // 2, path.replace(".png", "_surf.png"))
        return
    if MODELS: return
    t = time.time(); s = bpy.context.scene; _in_the_way()
    img = bpy.data.images.new("bake", size, size, float_buffer=True, alpha=False); img.colorspace_settings.name = "Non-Color"
    for m in o.data.materials:
        n = m.node_tree.nodes.new("ShaderNodeTexImage"); n.image = img; n.name = "BAKE"; m.node_tree.nodes.active = n
    for x in bpy.context.selected_objects: x.select_set(False)
    o.select_set(True); bpy.context.view_layer.objects.active = o
    keep = s.cycles.samples
    if samples: s.cycles.samples = samples
    b = s.render.bake; b.use_pass_direct = True; b.use_pass_indirect = True; b.use_pass_diffuse = True; b.use_pass_glossy = False
    b.use_pass_transmission = False; b.use_pass_emit = True; b.margin = margin; b.margin_type = "EXTEND"
    bpy.ops.object.bake(type="COMBINED")
    s.cycles.samples = keep
    a = pixels(img)
    for m in o.data.materials: m.node_tree.nodes.remove(m.node_tree.nodes["BAKE"])
    bpy.data.images.remove(img)
    save_png(path, fill(tone(a, exposure, contrast)))
    print("baked %s %d in %.0f s" % (os.path.basename(path), size, time.time() - t), flush=True)
    return a


def export(place, groups):
    for x in bpy.context.selected_objects: x.select_set(False)
    names = []
    cols = [o for o in bpy.data.objects if o.get("group") == "col-colonly"]
    if cols: join("col-colonly")
    for o in bpy.data.objects:
        if o.type == "MESH" and o.get("group") in groups + ["col-colonly"]:
            o.hide_render = False; o.select_set(True); names.append(o.name)
            o.data.materials.clear()
            if "dens" in o.data.attributes: o.data.attributes.remove(o.data.attributes["dens"])
    if SURF: return
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, place + ".glb"), use_selection=True, export_format="GLB", export_yup=True, export_apply=True,
        export_materials="NONE", export_animations=False, export_tangents=False)
    print("exported", place, names, os.path.getsize(os.path.join(OUT, place + ".glb")) // 1024, "KB", flush=True)
