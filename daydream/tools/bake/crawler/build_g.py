"""Puts it together in Blender: flesh, fittings, skeleton, controls, movement.   python build.py <out.blend>"""
import sys, os; HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import bpy, json, math, os, time, numpy as np
LIGHT = bool(os.environ.get('LIGHT'))          # the phone's copy: ropes with fewer sides, and no flesh (bake.py makes that)
from mathutils import Matrix, Vector, Quaternion
from joints import *; from rigmath import *; from fittings import SET; from sculpt import bspl, frame, unit
T0 = time.time(); say = lambda *a: print(round(time.time()-T0,1), *a, flush=True)
TEX = HERE+"/../../../places/"; PARTS = json.load(open("parts.json")); rng = np.random.default_rng(37)
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; sc.render.fps = 30
B = lambda v: np.stack([np.asarray(v)[...,0], -np.asarray(v)[...,2], np.asarray(v)[...,1]], -1)          # the game's way up -> Blender's

# ---------------------------------------------------------------- what it's made of
class N:          # nodes, briefly
    def __init__(s, name): s.m = bpy.data.materials.new(name); s.m.use_nodes = True; s.t = s.m.node_tree; s.p = s.t.nodes["Principled BSDF"]
    def __call__(s, kind, **v):
        n = s.t.nodes.new("ShaderNode"+kind)
        for k, x in v.items():
            if k.startswith("_"): setattr(n, k[1:], x)
        for k, x in v.items():
            if not k.startswith("_"): s.put(n.inputs[int(k[1:])] if k[0] == "i" and k[1:].isdigit() else n.inputs[k.replace("__"," ")], x)
        return n
    def put(s, sock, x):
        if hasattr(x, "outputs"): x = x.outputs[0]
        if isinstance(x, bpy.types.NodeSocket): s.t.links.new(x, sock)
        else: sock.default_value = (*x, 1) if isinstance(x, tuple) and len(x) == 3 and sock.type == "RGBA" else x
    def out(s, **v):
        for k, x in v.items(): s.put(s.p.inputs[k.replace("__"," ")], x)
    def mix(s, f, a, b, how="MIX"): n = s.t.nodes.new("ShaderNodeMix"); n.data_type = "RGBA"; n.blend_type = how; s.put(n.inputs[0], f); s.put(n.inputs[6], a); s.put(n.inputs[7], b); return n.outputs[2]
    def ramp(s, x, *stops): n = s.t.nodes.new("ShaderNodeValToRGB"); s.put(n.inputs[0], x); e = n.color_ramp.elements; [e.new(0.5) for _ in range(len(stops)-2)]; [(setattr(e[i], "position", q[0]), setattr(e[i], "color", (q[1],)*3+(1,))) for i, q in enumerate(stops)]; return n.outputs[0]
    def math(s, op, a, b=0.0): n = s.t.nodes.new("ShaderNodeMath"); n.operation = op; s.put(n.inputs[0], a); s.put(n.inputs[1], b); return n.outputs[0]
def skin():
    n = N("Flesh"); pos = n("Attribute", _attribute_name="rest").outputs["Vector"]; paint = n("SeparateColor", i0=n("Attribute", _attribute_name="paint").outputs["Color"]); sore, dark, grime = paint.outputs
    big = n("TexNoise", Vector=pos, Scale=5.0, Detail=5.0).outputs[0]; mid = n("TexNoise", Vector=pos, Scale=19.0, Detail=6.0, Roughness=0.62).outputs[0]; small = n("TexNoise", Vector=pos, Scale=130.0, Detail=4.0).outputs[0]
    c = n.mix(n.ramp(big,(0.34,0),(0.66,1)), (0.400,0.325,0.245), (0.215,0.225,0.190)); blotch = n("TexNoise", Vector=pos, Scale=9.0, Detail=5.0, Distortion=1.2).outputs[0]; c = n.mix(n.ramp(blotch,(0.50,0),(0.64,0.75)), c, (0.215,0.105,0.100)); c = n.mix(n.ramp(blotch,(0.30,0.65),(0.44,0)), c, (0.145,0.150,0.175)); c = n.mix(n.ramp(mid,(0.44,0),(0.64,0.80)), c, (0.170,0.120,0.105))          # drowned: waxy, then bruised
    warp = n("TexNoise", Vector=pos, Scale=8.0, Detail=2.0).outputs["Color"]; wp = n("VectorMath", _operation="ADD", i0=pos, i1=n("VectorMath", _operation="SCALE", i0=warp, Scale=0.10)); v = n("TexVoronoi", _feature="DISTANCE_TO_EDGE", Vector=wp, Scale=9.0).outputs[0]
    vein = n.math("MULTIPLY", n.ramp(v,(0.0,1),(0.045,0)), n.ramp(big,(0.42,0),(0.60,0.75))); c = n.mix(vein, c, (0.155,0.185,0.225))
    c = n.mix(n.math("MULTIPLY", sore, n.ramp(mid,(0.28,0.45),(0.60,1))), c, (0.275,0.075,0.062)); c = n.mix(dark, c, (0.058,0.030,0.034))
    ao = n("AmbientOcclusion", _samples=3, _only_local=True, Distance=0.055).outputs[1]; c = n.mix(n.ramp(ao,(0.25,0.92),(0.92,0)), c, (0.072,0.048,0.040)); run = n("TexNoise", Vector=n("VectorMath", _operation="MULTIPLY", i0=pos, i1=(26.0,2.2,26.0)), Scale=1.0, Detail=4.0).outputs[0]
    c = n.mix(n.math("MULTIPLY", grime, n.ramp(run,(0.38,0.15),(0.60,1))), c, (0.135,0.066,0.030))          # rust, run down from what's in it
    crease = n("TexNoise", Vector=n("VectorMath", _operation="MULTIPLY", i0=pos, i1=(14.0,46.0,14.0)), Scale=1.0, Detail=7.0, Distortion=0.8).outputs[0]; pore = n("TexVoronoi", Vector=pos, Scale=240.0).outputs[0]
    dry = n("TexVoronoi", _feature="DISTANCE_TO_EDGE", Vector=n("VectorMath", _operation="ADD", i0=pos, i1=n("VectorMath", _operation="SCALE", i0=n("TexNoise", Vector=pos, Scale=21.0, Detail=5.0).outputs["Color"], Scale=0.060)), Scale=30.0, Randomness=1.0).outputs[0]; where = n.math("MULTIPLY", n.ramp(n("TexNoise", Vector=pos, Scale=7.5, Detail=3.0).outputs[0],(0.50,0),(0.64,1)), n.ramp(small,(0.38,0.1),(0.56,1))); crack = n.math("MULTIPLY", n.ramp(dry,(0.0,1),(0.055,0)), where)          # dried out, and split like paint
    c = n.mix(n.math("MULTIPLY", crack, 0.85), c, (0.060,0.030,0.026)); lime_ = n("TexNoise", Vector=pos, Scale=13.0, Detail=9.0, Roughness=0.72).outputs[0]; lime = n.math("MULTIPLY", n.ramp(lime_,(0.555,0),(0.60,1)), n.ramp(small,(0.35,0.35),(0.55,1))); c = n.mix(n.math("MULTIPLY", lime, 0.42), c, (0.43,0.41,0.34))          # lime off the water, caked on
    scab = n.math("MULTIPLY", n.ramp(mid,(0.60,0),(0.66,1)), n.math("MAXIMUM", sore, 0.35)); c = n.mix(scab, c, (0.085,0.034,0.026)); grit = n("TexNoise", Vector=pos, Scale=420.0, Detail=3.0).outputs[0]
    add = lambda *q: q[0] if len(q) == 1 else n.math("ADD", q[0], add(*q[1:])); h = add(crease, n.math("MULTIPLY", small, 0.55), n.math("MULTIPLY", grit, 0.22), n.math("MULTIPLY", pore, 0.16), n.math("MULTIPLY", vein, 0.30), n.math("MULTIPLY", crack, -0.60), n.math("MULTIPLY", lime, 0.55), n.math("MULTIPLY", scab, 0.45)); bump = n("Bump", Strength=0.95, Distance=0.0085, Height=h)
    cav = n("Attribute", _attribute_name="hollow").outputs["Fac"]; c = n.mix(n.ramp(cav,(0.52,0),(0.95,0.94)), c, (0.050,0.026,0.024)); c = n.mix(n.ramp(cav,(0.02,0.50),(0.24,0)), c, (0.52,0.44,0.33))          # dark down between the muscles, pale where the bone's near
    lit = n("Attribute", _attribute_name="lit").outputs["Fac"]; glow = n.math("MULTIPLY", lit, n.ramp(mid,(0.30,1),(0.62,0.35))); glow = n.math("MULTIPLY", glow, n.math("SUBTRACT", 1.0, n.math("MULTIPLY", vein, 0.8))); G = n("Value"); G.label = G.name = "GLOW"; G.outputs[0].default_value = 1.0
    n.out(Base__Color=c, Roughness=n.math("ADD", n.ramp(mid,(0.3,0.64),(0.7,0.84)), n.math("MULTIPLY", lime, 0.12)), Normal=bump, Subsurface__Weight=0.07, Subsurface__Radius=(0.030,0.012,0.007), Subsurface__Scale=1.0, Specular__IOR__Level=0.32, Emission__Color=n.mix(n.ramp(glow,(0.25,0),(0.9,1)), (0.85,0.085,0.018), (1.0,0.40,0.09)), Emission__Strength=n.math("MULTIPLY", n.math("MULTIPLY", glow, 1.5), G.outputs[0])); n.m.cycles.emission_sampling = 'NONE'; return n.m
def plain(name, col, rough, metal=0.0, noise=0.35, to=(0.10,0.055,0.03), pit=0.5, **k):          # what it was, and what's eating it
    n = N(name); g = n("TexCoord").outputs["Object"]; a = n("TexNoise", Vector=g, Scale=11.0, Detail=9.0, Roughness=0.72).outputs[0]; b = n("TexNoise", Vector=g, Scale=95.0, Detail=5.0, Roughness=0.7).outputs[0]; f = n.ramp(a,(0.41,0),(0.56,noise)); flake = n("TexVoronoi", _feature="DISTANCE_TO_EDGE", Vector=g, Scale=70.0).outputs[0]; c = n.mix(f, col, to); c = n.mix(n.math("MULTIPLY", n.ramp(b,(0.45,0),(0.70,0.7)), f), c, tuple(x*0.35 for x in to)); h = n.math("ADD", n.math("MULTIPLY", a, 1.0), n.math("ADD", n.math("MULTIPLY", b, 0.45), n.math("MULTIPLY", n.math("MULTIPLY", n.ramp(flake,(0,0),(0.08,1)), f), 0.35)))
    n.out(Base__Color=c, Roughness=n.math("MINIMUM", n.math("ADD", n.math("ADD", rough, n.math("MULTIPLY", f, 0.40)), n.math("MULTIPLY", n.math("SUBTRACT", b, 0.5), 0.35)), 1.0), Metallic=n.math("MULTIPLY", metal, n.math("SUBTRACT", 1.0, n.math("MULTIPLY", f, 0.85))), Normal=n("Bump", Strength=pit, Distance=0.006, Height=h), **k); return n.m
def laid(name, col, to, turns=3.0, pitch=17.0, rough=0.92, deep=0.0045):          # laid rope: strands going round it, and the fluff
    n = N(name); q = n("SeparateXYZ", i0=n("UVMap")); g = n("TexCoord").outputs["Object"]; fz = n("TexNoise", Vector=g, Scale=240.0, Detail=4.0).outputs[0]; a = n("TexNoise", Vector=g, Scale=7.0, Detail=6.0).outputs[0]; ph = n.math("ADD", n.math("MULTIPLY", q.outputs[0], 5.0*turns), n.math("MULTIPLY", q.outputs[1], pitch)); w = n.math("ABSOLUTE", n.math("SINE", n.math("MULTIPLY", ph, math.pi))); yarn = n.math("ABSOLUTE", n.math("SINE", n.math("MULTIPLY", n.math("SUBTRACT", n.math("MULTIPLY", q.outputs[0], 5.0*turns*5), n.math("MULTIPLY", q.outputs[1], pitch*2.5)), math.pi)))
    c = n.mix(n.ramp(a,(0.40,0),(0.62,0.9)), col, to); c = n.mix(n.ramp(w,(0.0,0.9),(0.45,0)), c, tuple(x*0.22 for x in to)); c = n.mix(n.ramp(fz,(0.4,0),(0.7,0.4)), c, tuple(min(1,x*1.7) for x in col)); n.out(Base__Color=c, Roughness=rough, Specular__IOR__Level=0.2, Normal=n("Bump", Strength=1.0, Distance=deep, Height=n.math("ADD", w, n.math("ADD", n.math("MULTIPLY", yarn, 0.22), n.math("MULTIPLY", fz, 0.35))))); return n.m
def lit_mat(name, col, strength):          # every light in it goes through a number called GLOW, so they can all breathe together
    n = N(name); G = n("Value"); G.label = G.name = "GLOW"; G.outputs[0].default_value = 1.0; n.out(Base__Color=tuple(min(1,x) for x in col), Roughness=0.5, Emission__Color=col, Emission__Strength=n.math("MULTIPLY", strength, G.outputs[0])); return n.m
def tile():
    n = N("Tile"); uv = n("UVMap"); b = n("TexBrick", _offset=0.0, Vector=uv, Scale=1.0, Color1=(0.145,0.235,0.225), Color2=(0.20,0.29,0.275), Mortar=(0.022,0.022,0.020), Mortar__Size=0.006, Brick__Width=0.10, Row__Height=0.10); a = n("TexNoise", Vector=n("TexCoord").outputs["Object"], Scale=7.0, Detail=6.0).outputs[0]
    c = n.mix(n.ramp(a,(0.50,0),(0.66,0.85)), b.outputs[0], (0.085,0.062,0.042)); n.out(Base__Color=c, Roughness=n.mix(n.ramp(a,(0.42,0),(0.60,1)), (0.38,)*3, (0.92,)*3), Normal=n("Bump", Strength=0.9, Distance=0.005, Height=n.math("ADD", n.math("MULTIPLY", b.outputs[1], -1.0), n.math("MULTIPLY", n("TexNoise", Vector=n("TexCoord").outputs["Object"], Scale=60.0, Detail=6.0).outputs[0], 0.7)))); return n.m
def shelf_mat(g):
    n = N("baths_"+g); a = n("TexImage"); a.image = bpy.data.images.load(TEX+f"m_{g}.png"); a.image.alpha_mode = "CHANNEL_PACKED"; r = n("TexImage"); r.image = bpy.data.images.load(TEX+f"m_{g}_relief.png"); r.image.colorspace_settings.name = "Non-Color"; r.image.alpha_mode = "CHANNEL_PACKED"
    q = n("SeparateColor", i0=r.outputs[0]); nm = n("NormalMap", Strength=1.0, Color=n("CombineColor", i0=q.outputs[0], i1=q.outputs[1], i2=1.0)); d = n("TexNoise", Vector=n("TexCoord").outputs["Object"], Scale=6.0, Detail=7.0).outputs[0]
    c = n.mix(n.ramp(d,(0.42,0.15),(0.58,0.92)), a.outputs[0], (0.090,0.052,0.030)); m = n.math("SUBTRACT", 2.0, n.math("MULTIPLY", a.outputs[1], 2.0)); m = n.math("MULTIPLY", n.math("MINIMUM", n.math("MAXIMUM", m, 0.0), 1.0), n.ramp(d,(0.42,1),(0.58,0.12))); n.out(Base__Color=c, Metallic=m, Roughness=n.math("MINIMUM", n.math("ADD", n.math("MAXIMUM", q.outputs[2], 0.42), n.math("MULTIPLY", n.ramp(d,(0.42,0),(0.60,1)), 0.40)), 1.0), Normal=n("Bump", Strength=0.65, Distance=0.004, Normal=nm, Height=n("TexNoise", Vector=n("TexCoord").outputs["Object"], Scale=85.0, Detail=7.0, Roughness=0.7).outputs[0])); return n.m
MATS = {}
def mat(k):
    if k in MATS: return MATS[k]
    MATS[k] = {"skin": skin, "tile": tile, "steel": lambda: plain("Steel", (0.30,0.32,0.315), 0.50, 0.9, 0.95, (0.125,0.058,0.028), 0.7), "iron": lambda: plain("Iron", (0.075,0.066,0.060), 0.62, 0.7, 1.0, (0.135,0.055,0.024), 0.9), "rubber": lambda: plain("Rubber", (0.016,0.016,0.017), 0.58, 0.0, 0.75, (0.075,0.066,0.056), 0.45), "copper": lambda: plain("Wire", (0.26,0.115,0.055), 0.55, 0.9, 0.75, (0.06,0.085,0.070)), "rope": lambda: laid("Rope", (0.27,0.225,0.150), (0.085,0.074,0.050)), "tarred": lambda: laid("Tarred_rope", (0.060,0.050,0.040), (0.022,0.019,0.016)), "strand": lambda: laid("Strand", (0.30,0.25,0.165), (0.095,0.080,0.052), 1.0, 40.0, 0.93, 0.0022), "redwire": lambda: plain("Red_wire", (0.145,0.022,0.016), 0.6, 0.0, 0.85, (0.060,0.040,0.032), 0.4), "greywire": lambda: plain("Grey_wire", (0.20,0.21,0.20), 0.62, 0.0, 0.85, (0.085,0.070,0.052), 0.4), "steelrope": lambda: laid("Wire_rope", (0.20,0.20,0.19), (0.105,0.052,0.026), 6.0, 26.0, 0.6, 0.0025), "nail": lambda: plain("Nails", (0.30,0.225,0.120), 0.5, 0.0, 0.95, (0.075,0.045,0.026), 0.6), "vent": lambda: lit_mat("Light_inside", (1.0,0.50,0.16), 9.0), "live": lambda: lit_mat("Live_wire", (1.0,0.34,0.06), 30.0), "heart": lambda: lit_mat("Lamp_in_its_chest", (1.0,0.58,0.22), 40.0), "con": lambda: plain("Concrete", (0.17,0.17,0.165), 0.9, 0.0, 0.5, (0.07,0.065,0.055)),
        "teeth": lambda: plain("Teeth", (0.50,0.415,0.27), 0.42, 0.0, 0.95, (0.17,0.095,0.045)), "hair": lambda: plain("Hair", (0.022,0.017,0.014), 0.45, 0.0, 0.2, (0.04,0.03,0.02)), "lamp": lamp, "eye": eye}[k]() if not k.startswith("m_") else shelf_mat(k[2:]); return MATS[k]
def lamp(): return lit_mat("Lamp", (1.0,0.60,0.20), 20.0)
def eye():
    n = N("Eye"); q = n("Attribute", _attribute_name="paint"); G = n("Value"); G.label = G.name = "GLOW_eyes"; G.outputs[0].default_value = 1.0; shine = n("Attribute", _attribute_name="shine").outputs["Fac"]
    n.out(Base__Color=q.outputs["Color"], Roughness=0.16, Coat__Weight=0.6, Coat__Roughness=0.06, Emission__Color=n.mix(n.ramp(shine,(0.35,0),(1.0,1)), (1.0,0.36,0.0), (1.0,0.60,0.0)), Emission__Strength=n.math("MULTIPLY", n.math("MULTIPLY", shine, 12.0), G.outputs[0])); return n.m

# ---------------------------------------------------------------- shapes, with who pulls on each of their points
class Piece:
    def __init__(s, name): s.name = name; s.v = []; s.f = []; s.uv = []; s.m = []; s.w = []; s.n = 0; s.mats = []; s.smooth = []
    def add(s, v, f, m, w, uv=None, smooth=True):          # f: triangles or squares; w: {bone: numbers} or a bone's name
        v = np.asarray(v, float); f = [tuple(int(i)+s.n for i in q) for q in f]; s.v.append(v); s.f += f; s.n += len(v)
        if m not in s.mats: s.mats.append(m)
        s.m += [s.mats.index(m)]*len(f); s.smooth += [smooth]*len(f); s.uv += uv if uv is not None else [(0.0,0.0)]*sum(len(q) for q in f); s.w.append((s.n-len(v), len(v), {w: np.ones(len(v))} if isinstance(w, str) else w)); return s
    def done(s, arm):
        me = bpy.data.meshes.new(s.name); me.from_pydata(B(np.vstack(s.v)).tolist(), [], s.f); me.polygons.foreach_set("material_index", s.m); me.polygons.foreach_set("use_smooth", s.smooth); u = me.uv_layers.new(name="UVMap"); u.data.foreach_set("uv", np.array(s.uv, np.float32).ravel())
        for k in s.mats: me.materials.append(mat(k))
        o = bpy.data.objects.new(s.name, me); sc.collection.objects.link(o)
        for at, n, w in s.w:
            for b, x in w.items():
                g = o.vertex_groups.get(b) or o.vertex_groups.new(name=b); x = np.asarray(x)
                if np.allclose(x, x[0]): (x[0] > 0.002) and g.add(range(at, at+n), float(x[0]), "REPLACE")
                else: [g.add([int(at+i)], float(x[i]), "REPLACE") for i in np.where(x > 0.002)[0]]
        skinned(o, arm); return o
def skinned(o, arm): o.parent = arm; m = o.modifiers.new("Skeleton", "ARMATURE"); m.object = arm
def blend(a, b, t): return {a: np.ones(len(t))} if a == b else {a: 1-np.asarray(t), b: np.asarray(t)}
def keep(p, tol, longest):
    on = [0, len(p)-1]; todo = [(0, len(p)-1)]; L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]
    while todo:
        a, b = todo.pop()
        if b-a < 2: continue
        d = p[b]-p[a]; n = max(np.linalg.norm(d), 1e-9); q = p[a+1:b]-p[a]; off = np.linalg.norm(q-np.outer(q@d/n, d/n), axis=1); i = int(off.argmax()); i = a+1+(i if off[i] > tol else int(np.abs(L[a+1:b]-(L[a]+L[b])/2).argmin()))
        if off.max() > tol or L[b]-L[a] > longest: on.append(i); todo += [(a, i), (i, b)]
    return np.array(sorted(set(on)))
def tube(pc, pts, r, m, w, sides=7, every=0.06):
    pts = np.asarray(pts, float); r = np.broadcast_to(np.asarray(r, float), (len(pts),)).copy()
    if sides <= 7 and np.ptp(r) < 0.3*r.max():          # the game's copy: only as many points as its shape needs
        k = keep(pts, 0.014 if m == "hair" else 0.026, 0.45); w = w if isinstance(w, str) else {b: np.broadcast_to(x, (len(pts),))[k] for b, x in w.items()}; pts, r, sides = pts[k], r[k]*1.12, 3
    else: sides = min(sides, 6)
    if m == "hair": r = r*2.2
    t = np.gradient(pts, axis=0); t /= np.maximum(np.linalg.norm(t, axis=1)[:,None], 1e-9); x = np.cross(t[0], V(0,1,0.01)); x = x/max(np.linalg.norm(x),1e-9); ring = []; L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
    for i in range(len(pts)): x = x-t[i]*(x@t[i]); x /= max(np.linalg.norm(x),1e-9); z = np.cross(t[i], x); a = np.arange(sides)*2*np.pi/sides; ring.append(pts[i]+r[i]*(np.cos(a)[:,None]*x+np.sin(a)[:,None]*z))
    f, uv = [], []
    for i in range(len(pts)-1):
        for k in range(sides): q = (k+1)%sides; f.append((i*sides+k, (i+1)*sides+k, (i+1)*sides+q, i*sides+q)); uv += [(k/sides*0.2, L[i]), (k/sides*0.2, L[i+1]), ((k+1)/sides*0.2, L[i+1]), ((k+1)/sides*0.2, L[i])]
    f += [tuple(range(sides)), tuple(reversed(range((len(pts)-1)*sides, len(pts)*sides)))]; uv += [(0,0)]*2*sides
    if not isinstance(w, str): w = {b: np.repeat(np.broadcast_to(x, (len(pts),)), sides) for b, x in w.items()}
    pc.add(np.vstack(ring), f, m, w, uv)
def box(pc, M, s, m, w, chip=0.0):          # M: 3x4, where and how it's turned
    h = np.array(s)/2; c = np.array([[x,y,z] for x in (-1,1) for y in (-1,1) for z in (-1,1)])*h; c = c+rng.uniform(-chip, chip, c.shape); F = [(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)]; uv = []
    for q in F: p = c[list(q)]; ax = [a for a in range(3) if np.ptp(p[:,a]) > h[a]*1.0][:2]; uv += [tuple(p[i][ax]) for i in range(4)]
    pc.add(c@M[:,:3].T+M[:,3], F, m, w, uv, False)
def M(at, n, up): z = unit(np.asarray(n,float)); x = unit(np.cross(up, z)); return np.column_stack([x, np.cross(z, x), z, at])
def along(a, b, roll=0.0): F = frame(np.asarray(b)-a); x = F[0]*np.cos(roll)+F[2]*np.sin(roll); y = F[1]; return np.column_stack([x, y, np.cross(x, y), (np.asarray(a)+b)/2])
def whole(p, t):          # which of its separate bits each point belongs to
    w = np.unique(p.round(4), axis=0, return_inverse=True)[1].ravel(); l = np.arange(w.max()+1)
    while True:
        m = l.copy(); q = l[w[t]].min(1)
        for c in range(3): np.minimum.at(m, w[t[:,c]], q)
        if (m == l).all(): return l[w]
        l = m
def shelf(pc, what, M_, s, w, keep=None):
    g, n = what.split("/"); d = PARTS[what]; p0 = np.array(d["p"]).reshape(-1,3); p = p0*s; t = np.array(d["t"]).reshape(-1,3)[:, ::-1]; u = np.array(d["u"]).reshape(-1,2)
    if keep: l = whole(p0, t); ok = np.array([keep(p0[l == x].min(0), p0[l == x].max(0)) for x in l]); t = t[ok[t].all(1)]; used = np.unique(t); back = np.zeros(len(p), int); back[used] = np.arange(len(used)); p, u, t = p[used], u[used], back[t]
    v = p@M_[:,:3].T+M_[:,3]; pc.add(v, t, "m_"+g, w(v) if callable(w) else w, [(float(u[i][0]), 1-float(u[i][1])) for q in t for i in q]); return v

# ---------------------------------------------------------------- the skeleton
BONES = bones()
def skeleton():
    a = bpy.data.armatures.new("Skeleton"); o = bpy.data.objects.new("Crawler", a); sc.collection.objects.link(o); bpy.context.view_layer.objects.active = o; bpy.ops.object.mode_set(mode="EDIT"); E = a.edit_bones; col = {k: a.collections.new(k) for k in ("Skeleton","Ropes","Controls")}
    def put(n, h, t, par=None, deform=True, where="Skeleton", joined=False):
        b = E.new(n); b.head, b.tail = B(h), B(t); b.use_deform = deform; col[where].assign(b)
        if par: b.parent = E[par]; b.use_connect = joined and (b.head-E[par].tail).length < 1e-5
        return b
    for n, par, h, t, r in BONES: put(n, h, t, par, n != "root")
    for k, (par, *_ ) in ROPES.items():
        p = rope_rest(k); q = par
        for i in range(len(p)-1): put(f"{k}_{i+1:02d}", p[i], p[i+1], q, True, "Ropes"); q = f"{k}_{i+1:02d}"
    for n, j in LEGS.items():
        put("ik_"+n, j[4], j[4]+V(0,0,0.25), None, False, "Controls"); put("ankle_"+n, j[3], j[4], "ik_"+n, False, "Controls"); k = j[2]+unit((j[2]-(j[1]+j[3])/2))*0.9; put("knee_"+n, k, k+V(0,0.15,0), "root", False, "Controls")
    put("look", NK[6]+V(0,0,0.9), NK[6]+V(0,0,1.15), None, False, "Controls"); bpy.ops.object.mode_set(mode="POSE")
    for n in LEGS:
        t = o.pose.bones["tibia_"+n]; c = t.constraints.new("IK"); c.name = "foot goes here"; c.target = o; c.subtarget = "ankle_"+n; c.pole_target = o; c.pole_subtarget = "knee_"+n; c.chain_count = 2; f, tb = a.bones["femur_"+n], a.bones["tibia_"+n]; pole = a.bones["knee_"+n].head_local
        nrm = (tb.tail_local-f.head_local).cross(pole-f.head_local); pr = nrm.cross(f.tail_local-f.head_local); xa = f.matrix_local.to_3x3().col[0]; an = xa.angle(pr); c.pole_angle = -an if xa.cross(pr).angle(f.tail_local-f.head_local) < 1 else an
        r = o.pose.bones["foot_"+n].constraints.new("COPY_ROTATION"); r.target = o; r.subtarget = "ankle_"+n
    for b in o.pose.bones: b.rotation_mode = "QUATERNION"
    bpy.ops.object.mode_set(mode="OBJECT"); o.show_in_front = True; a.display_type = "STICK"; return o

# ---------------------------------------------------------------- its flesh
def hollow(v, f, big):          # 1 where it's sunk, 0 where it stands out
    from scipy.sparse import coo_matrix, diags
    e = np.vstack([f[:,[0,1]], f[:,[1,2]], f[:,[2,0]]]); e = np.vstack([e, e[:,::-1]]); A = coo_matrix((np.ones(len(e),np.float32), (e[:,0],e[:,1])), shape=(len(v),)*2).tocsr(); A.data[:] = 1; A = diags(1/np.maximum(np.asarray(A.sum(1)).ravel(),1)) @ A; p = v.copy(); fn = np.cross(v[f[:,1]]-v[f[:,0]], v[f[:,2]]-v[f[:,0]]); nn = np.zeros_like(v); [np.add.at(nn, f[:,c], fn) for c in range(3)]; nn /= np.maximum(np.linalg.norm(nn,axis=1),1e-12)[:,None]; out = np.zeros(len(v))
    for i in range(45):
        p = A @ p
        if i in (7,20,44): out += ((p-v)*nn).sum(1)/big*{7:0.9,20:0.55,44:0.35}[i]
    for _ in range(2): out = A @ out
    return np.clip(0.5+0.5*out, 0, 1).astype(np.float32)
def flesh(name, arm):
    d = np.load(f"{name}.npz"); v, f = d["v"].astype(float), d["f"]; me = bpy.data.meshes.new(name); me.vertices.add(len(v)); me.vertices.foreach_set("co", B(v).astype(np.float32).ravel()); me.loops.add(f.size); me.loops.foreach_set("vertex_index", f.ravel()); me.polygons.add(len(f)); me.polygons.foreach_set("loop_start", np.arange(0,f.size,3)); me.update(calc_edges=True); me.polygons.foreach_set("use_smooth", np.ones(len(f),bool))
    o = bpy.data.objects.new({"body":"Flesh","head":"Face","teeth":"Teeth"}[name], me); sc.collection.objects.link(o); me.materials.append(mat("teeth" if name == "teeth" else "skin")); paint = np.zeros((len(v),4), np.float32); paint[:,3] = 1; near = lambda c, r: np.exp(-((v-c)**2).sum(1)/(r*r))
    if name == "body":
        for n, j in {**LEGS, **ARMS}.items():
            s = 0.5 if n[0] == "E" else 1.0
            for k, r, x in ((1,0.13,0.5),(2,0.085,0.95),(3,0.070,0.9)): paint[:,0] += near(j[k], r*s)*x
            if n[0] == "A": [np.add(paint[:,0], near(p+V(0,0.018,0), 0.030)*0.8, out=paint[:,0]) for g in fingers(n) for p in g[1:3]]; [np.add(paint[:,1], near(g[3], 0.045)*0.9, out=paint[:,1]) for g in fingers(n)]
            elif n not in IRON or IRON[n][0] != 3: paint[:,1] += near(j[4], 0.20)*0.8
            if n in IRON: b, t, _ = IRON[n]; c = j[b]+(j[b+1]-j[b])*t; paint[:,0] += near(c, 0.16)*1.3; paint[:,2] += near(c, 0.24)*1.5
        for q in SET:
            if "lips" in q: c, nn, w, h = q["lips"]; r = np.linalg.norm((v-c)*V(1,1.3,1), axis=1); paint[:,0] += np.exp(-((r-w)/0.05)**2)*1.1; paint[:,2] += smooth(r, w*1.9, w*0.9)*1.2
        paint[:,2] += near(V(0,1.50,-1.05), 0.22)*1.4; paint[:,0] += near(V(0.60,1.76,0.05), 0.2)*0.7; inside = (((v-V(0,1.74,0.16))/V(0.36,0.17,0.49))**2).sum(1) < 1; paint[inside,1] = 0.92; paint[inside,0] = 1
        for c in (V(0.56,1.84,-0.11), V(0.57,1.74,-0.215), V(-0.58,1.70,0.09)): paint[:,0] += near(c, 0.09)*1.5
    elif name == "head":
        q = head_from(v); x, y, z = np.abs(q[:,0]), q[:,1], q[:,2]
        e = np.sqrt(((x-0.100)/0.072)**2+((y-0.480)/0.066)**2+((z-0.235)/0.10)**2); paint[:,1] += np.exp(-(e/0.95)**4)*0.78; paint[:,0] += np.exp(-((e-0.95)/0.35)**2)*0.55
        g = GAPE*(0.35+0.65*np.clip((z+0.02)/0.30,0,1)); m = (((q-V(0,0.205-0.03,0.11))/V(0.108,0.155,0.20))**2).sum(1); paint[:,0] += smooth(m, 1.9, 0.9)*1.2; paint[:,1] += smooth(z, 0.20, 0.06)*smooth(m, 1.25, 0.75)
        gum = np.exp(-((y-0.283)/0.020)**2)*smooth(z, 0.10, 0.2)+np.exp(-((y-(0.183-g))/0.022)**2)*smooth(z, 0.05, 0.14); paint[:,0] += gum*1.0; paint[:,1] += gum*0.25; paint[:,1] += np.exp(-(((x-0.016)/0.012)**2+((y-0.366)/0.02)**2+((z-0.31)/0.03)**2))*0.9
    paint = np.clip(paint, 0, 1); a = me.attributes.new("paint", "FLOAT_COLOR", "POINT"); a.data.foreach_set("color", paint.ravel()); a = me.attributes.new("rest", "FLOAT_VECTOR", "POINT"); a.data.foreach_set("vector", v.astype(np.float32).ravel())
    lit = np.zeros(len(v), np.float32)
    if name == "body":          # the lamp in its chest, seen through what's stretched over it: none through the ribs
        R = np.array(json.load(open("ribs.json"))); e = np.linalg.norm((v-V(0,1.745,0.14))/V(0.50,0.24,0.56), axis=1); ok = np.where(e < 1.7)[0]; d_ = np.full(len(ok), 9.0); a_, b_ = R[:,:-1].reshape(-1,3), R[:,1:].reshape(-1,3); q = v[ok]
        for a, b in zip(a_, b_): w = b-a; h = np.clip((q-a)@w/(w@w), 0, 1); np.minimum(d_, np.linalg.norm(q-a-h[:,None]*w, axis=1), out=d_)
        lit[ok] = smooth(e[ok], 1.45, 0.95)*(0.05+0.95*smooth(d_, 0.020, 0.048))*(1-0.75*smooth(q[:,1], 1.86, 1.97)); inside = (((v-V(0,1.74,0.16))/V(0.34,0.16,0.47))**2).sum(1) < 1; lit[inside] = 0.85
    elif name == "head": q = head_from(v); lit[:] = 0.30*np.exp(-((q-V(0,0.16,-0.02))**2/V(0.09,0.12,0.13)**2).sum(1))          # and a little of it up its throat
    a = me.attributes.new("lit", "FLOAT", "POINT"); a.data.foreach_set("value", lit); a = me.attributes.new("hollow", "FLOAT", "POINT"); a.data.foreach_set("value", hollow(v, f, {"body":0.0030,"head":0.0022,"teeth":0.002}[name]))
    names, W = weigh(v, name); W = np.round(W*50)/50; W /= W.sum(1, keepdims=True)
    for i, n in enumerate(names):
        w = W[:,i]; on = np.where(w > 0)[0]
        if len(on) == 0: continue
        g = o.vertex_groups.new(name=n); k = np.round(w[on]*50).astype(int)
        for x in np.unique(k): (x > 0) and g.add(on[k == x].tolist(), float(x/50), "REPLACE")
    skinned(o, arm); return o
def eyes(arm):
    pc = Piece("Eyes"); cols = []; sh = []
    for m in (-1,1):
        c = head_to(V(m*0.098,0.484*(1 if m > 0 else 0.992),0.205)); r = 0.0465*HEAD_S; n, k = 40, 26; gaze = unit(head_to(V(m*0.050,0.44,1.0))-c); F = frame(gaze); v = []; f = []
        for i in range(k+1):
            for q in range(n): t = np.pi*i/k; a = 2*np.pi*q/n; v.append(c+r*(F[1]*np.cos(t)+np.sin(t)*(F[0]*np.cos(a)+F[2]*np.sin(a)))); d = t; iris = smooth(d,0.40,0.36); pup = smooth(d,0.135,0.105); ring = np.exp(-((d-0.39)/0.045)**2); red = smooth(d,0.55,1.25)*(0.35+0.65*abs(np.sin(a*7+3*np.sin(a*3)+t*5))**6); base = V(0.62,0.57,0.47)*(1-red)+V(0.33,0.05,0.035)*red; base = base*(1-iris)+V(0.50,0.56,0.55)*iris; base = base*(1-0.6*ring); base = V(0.30,0.235,0.13)*(1-red)+V(0.16,0.025,0.015)*red; iris = smooth(d,0.56,0.50); base = base*(1-iris)+V(0.90,0.62,0.05)*iris; rays = 0.72+0.28*np.sin(a*23+2*np.sin(a*7)); sh.append(float(iris*(1-0.55*np.exp(-((d-0.50)/0.05)**2))*(0.45+0.55*smooth(d,0.46,0.16))*rays*(1-0.93*pup)+0.035*(1-iris)*smooth(d,1.3,0.5))); cols.append((*(base*(1-pup)+V(0.004,0.004,0.004)*pup), 1))
        for i in range(k):
            for q in range(n): f.append((i*n+q, (i+1)*n+q, (i+1)*n+(q+1)%n, i*n+(q+1)%n))
        pc.add(v, f, "eye", "head")
    o = pc.done(arm); a = o.data.attributes.new("paint", "FLOAT_COLOR", "POINT"); a.data.foreach_set("color", np.array(cols, np.float32).ravel()); a = o.data.attributes.new("shine", "FLOAT", "POINT"); a.data.foreach_set("value", np.array(sh, np.float32)); return o

# ---------------------------------------------------------------- what it's picked up
def fittings(arm):
    pc = Piece("Fittings"); ring = Piece("Lifebelt")
    for q in SET:
        if "at" in q: shelf(pc, q["what"], M(q["at"], q["n"], q["up"]), np.array(q["s"]), q["bone"])
    c = SET[2]; Mc = M(c["at"], c["n"], c["up"])          # the clock says what they all say
    for k, (a, l, w) in enumerate((((37/60)*np.pi/6, 0.62, 1.2), (37*np.pi/30, 0.98, 0.9))): R = np.array([[np.cos(a),np.sin(a),0],[-np.sin(a),np.cos(a),0],[0,0,1]]); m = Mc.copy(); m[:,:3] = Mc[:,:3]@R; m[:,3] += Mc[:,2]*(0.062+0.004*k)*0.42; shelf(pc, "pool/pool_hand", m, np.array((w,l,1))*0.42, "spine4")
    d = unit(NK[1]-NK[0]+V(0,0.10,0)); shelf(ring, "pool/lifebelt", M(NK[0]*0.45+NK[1]*0.55+V(0,-0.03,0)-d*0.02, d+V(0.14,-0.10,0), V(0.15,1,0)), 0.66, lambda v: blend("neck1","neck2",np.full(len(v),0.25)), lambda lo, hi: hi[2] > 0.05)
    a, t = LEGS["B_L"][3:]; F = along(t, a, 0.3); shelf(pc, "pool/ladder", np.column_stack([F[:,:3], t+F[:,1]*0.725+F[:,0]*0.045]), np.array((0.40,0.445,0.40)), "foot_B_L")
    k, a = LEGS["D_L"][2:4]; F = along(k+(a-k)*0.46, a, 0.4); shelf(pc, "pool/valve", F, np.array((0.50,0.43,0.55)), "tibia_D_L", lambda lo, hi: hi[0] < 0.3); [shelf(pc, "pool/flange", np.column_stack([F[:,1], F[:,0], -F[:,2], k+(a-k)*x]), 0.34, "tibia_D_L") for x in (0.49,0.95)]
    ring.done(arm); return pc.done(arm)
def scrap(arm):
    pc = Piece("Scrap"); TAU = 2*np.pi
    def duct(a, b, w, bone, w2=None, roll=0.2):
        a, b = np.asarray(a,float), np.asarray(b,float); w2 = w2 or w; m = along(a, b, roll); L = np.linalg.norm(b-a); n = max(int(L/0.24), 1)
        for k in range(n):
            y0, y1 = -L/2+L*k/n, -L/2+L*(k+1)/n; wa, wb = w+(w2-w)*k/n, w+(w2-w)*(k+1)/n; v = [V(sx*wa/2,y0,sz*wa/2) for sx, sz in ((-1,1),(1,1),(1,-1),(-1,-1))]+[V(sx*wb/2,y1,sz*wb/2) for sx, sz in ((-1,1),(1,1),(1,-1),(-1,-1))]; f = []
            for s in range(4): i, j = s, (s+1)%4; c = (v[i]+v[j]+v[i+4]+v[j+4])/4; o = V(c[0],0,c[2]); o = o/np.linalg.norm(o); v.append(c+o*rng.uniform(-0.022,0.012)); q = len(v)-1; f += [(i,j,q),(j,j+4,q),(j+4,i+4,q),(i+4,i,q)]
            pc.add(np.array(v)@m[:,:3].T+m[:,3], f, "steel", bone, None, False)
        for k in range(n+1): w_ = w+(w2-w)*k/n+0.024; mm = m.copy(); mm[:,3] += m[:,1]*(-L/2+L*k/n); box(pc, mm, (w_,0.020,w_), "steel", bone, 0.002)
    def flex(pts, r, w, m="rubber"): p = bspl(pts, 56); tube(pc, p, r*(1+0.09*np.cos(np.arange(56)*np.pi)), m, w, 14)
    # a length of duct for a shin, and one let into the end of its back
    k, a, t = LEGS["C_R"][2:]; c = k+(a-k)*0.40; duct(c, a-(a-k)*0.03, 0.155, "tibia_C_R", 0.125, 0.5); flex([a-(a-k)*0.06, a, a+(t-a)*0.10], 0.062, blend("tibia_C_R","foot_C_R",np.linspace(0,1,56)))
    k, a, t = LEGS["D_L"][2:]; d = a-k; tube(pc, [k+d*0.44, k+d*0.62, k+d*0.80, k+d*0.97], 0.043, "iron", "tibia_D_L", 14); flex([a-d*0.06, a, a+(t-a)*0.10], 0.050, blend("tibia_D_L","foot_D_L",np.linspace(0,1,56)))
    duct(V(0,1.505,-1.06), V(0.03,1.50,-1.38), 0.24, "pelvis", 0.27, 0.1); flex([V(0,1.52,-0.90), V(0.0,1.505,-1.0), V(0,1.505,-1.10)], 0.115, "pelvis")
    # two more up out of its back, like chimneys: where it breathes
    for p, q, r, w in ((V(0.13,1.95,-0.33),V(0.22,2.30,-0.52),V(0.27,2.42,-0.78),0.125),(V(-0.10,1.94,-0.36),V(-0.17,2.18,-0.50),V(-0.20,2.25,-0.66),0.095)): duct(p, q, w, "spine1", None, 0.3); flex([q-(q-p)*0.05, q+(q-p)*0.14, q+(r-q)*0.4], w*0.50, "spine1"); duct(q+(r-q)*0.36, r, w, "spine1", w*1.25, 0.3)
    # a piece of a pillar, tiles and all, with its iron sticking out, for a foot
    a, t = LEGS["B_R"][3:]; d = unit(t-a); m = along(a+(t-a)*0.13, a+(t-a)*0.60, 0.5); box(pc, m, (0.150,np.linalg.norm(t-a)*0.47,0.150), "tile", "foot_B_R", 0.012); mm = m.copy(); box(pc, mm, (0.132,np.linalg.norm(t-a)*0.53,0.132), "con", "foot_B_R", 0.016)
    for i in range(6): an = i*TAU/6; o = (m[:,0]*np.cos(an)+m[:,2]*np.sin(an))*0.045; p0 = a+(t-a)*0.55+o; p2 = t+o*rng.uniform(0.3,2.2)+V(0,0.01,0); p1 = (p0+p2)/2+o*rng.uniform(-0.2,1.2); tube(pc, bspl([p0,p1,p2], 12), 0.0085, "iron", "foot_B_R", 6)
    # slabs of the wall, grown into its back
    for c, n, s, b, r in ((V(0.16,2.035,0.50),V(0.15,1,0.15),(0.20,0.30,0.05),"spine4",0.3),(V(0.34,1.955,0.38),V(0.62,1,0.1),(0.30,0.20,0.05),"spine3",-0.2),(V(-0.52,1.875,0.20),V(-1.0,0.8,0.1),(0.20,0.30,0.05),"spine3",0.5),(V(-0.24,1.80,-0.62),V(-0.5,1,-0.3),(0.20,0.20,0.045),"pelvis",0.2),(V(0.50,1.905,-0.24),V(0.9,0.9,-0.3),(0.20,0.20,0.05),"spine2",0.9),(V(0.02,2.08,-0.10),V(0.05,1,-0.1),(0.10,0.20,0.045),"spine2",0.2)):
        m = M(c, n, V(np.sin(r),0,np.cos(r))); box(pc, m, s, "tile", b, 0.014); mm = m.copy(); mm[:,3] -= m[:,2]*0.028; box(pc, mm, (s[0]*0.94,s[1]*0.96,0.05), "con", b, 0.018)
    # one tile plate on a thigh, strapped
    h, k = LEGS["A_R"][1:3]; m = along(h+(k-h)*0.42, h+(k-h)*0.78, 0.0); m[:,3] += m[:,2]*0.062; box(pc, m, (0.10,0.30,0.035), "tile", "femur_A_R", 0.008)
    return pc.done(arm)
def cables(arm):
    pc = Piece("Cables"); joint = {n: j for n, j in LEGS.items()}; lead = lambda n: np.linspace(0,1,n)
    def swag(a, ba, b, bb, sag, r=0.009, m="rubber", n=16): a, b = np.asarray(a,float), np.asarray(b,float); t = lead(n); p = a+(b-a)*t[:,None]; p[:,1] -= sag*4*t*(1-t); p += np.outer(np.sin(t*np.pi*2)*sag*0.18, unit(np.cross(b-a, V(0,1,0.01)))); tube(pc, p, r, m, blend(ba, bb, smooth(t,0.15,0.85)), 6)
    # round and round the joints, and where the metal goes in: wire
    def wind(a, b, r0, r1, turns, bone, m="copper", r=0.0042): n = int(turns*11); t = lead(n); F = frame(b-a); an = t*turns*2*np.pi; rr = (r0+(r1-r0)*t)*(1+0.10*np.sin(an*0.37)); tube(pc, a+(b-a)*t[:,None]+(np.cos(an)*rr)[:,None]*F[0]+(np.sin(an)*rr)[:,None]*F[2], r, m, bone if isinstance(bone, str) else blend(*bone, t), 5)
    for n, (b, t, what) in IRON.items(): j = LEGS[n]; c = j[b]+(j[b+1]-j[b])*t; d = unit(j[b+1]-j[b]); bn = ("tibia_" if b == 2 else "foot_")+n; R = {"ladder":0.085,"duct":0.105,"pier":0.110,"pipe":0.072}[what]; wind(c-d*0.17, c+d*0.05, 0.062, R*1.04, 9, bn); wind(c-d*0.02, c+d*0.05, R*1.02, R*1.05, 4, bn, "rubber", 0.007)
    for n, k, lo, hi, tn in (("A_R",1,0.40,0.80,6),("D_R",1,0.30,0.95,9),("C_L",2,0.10,0.55,7),("B_L",1,0.55,1.0,6),("A_L",2,0.55,0.98,8)): j = LEGS[n]; a = j[k]+(j[k+1]-j[k])*lo; b = j[k]+(j[k+1]-j[k])*hi; wind(a, b, 0.092 if k == 1 else 0.066, 0.066 if k == 1 else 0.050, tn, ("femur_" if k == 1 else "tibia_")+n, "rubber" if tn in (7,9) else "copper", 0.0075 if tn in (7,9) else 0.0042)
    # cables along the long bones, from joint to joint, slack
    for n, j in LEGS.items():
        side = unit(np.cross(j[2]-j[1], V(0,1,0)))*0.075
        if n[2] == "L" or n[0] in "BD": swag(j[1]+side, "femur_"+n, j[2]+side*0.9, "femur_"+n, 0.06+0.05*rng.random(), 0.0085)
        swag(j[1]+(j[2]-j[1])*0.72-side, "femur_"+n, j[2]+(j[3]-j[2])*0.40-side*0.8, "tibia_"+n, 0.10+0.10*rng.random(), 0.0075, "rubber" if n[0] in "AC" else "copper")
    # out of the vents, to the neck, to the legs
    for a, ba, b, bb, s, r in ((V(0.27,1.99,0.10),"spine3",V(0.05,2.06,0.88),"neck1",0.05,0.012),(V(-0.30,1.97,0.02),"spine2",V(-0.06,2.05,0.94),"neck1",0.10,0.010),(V(-0.42,1.90,-0.16),"spine2",LEGS["C_R"][2],"femur_C_R",0.35,0.010),(V(0.45,1.82,0.02),"spine3",LEGS["B_L"][1]*0.4+LEGS["B_L"][2]*0.6,"femur_B_L",0.22,0.010),(V(0.22,2.30,-0.52),"spine1",LEGS["D_L"][2],"femur_D_L",0.30,0.010),(V(0.05,1.52,-1.34),"pelvis",LEGS["D_R"][2],"femur_D_R",0.45,0.011),(V(0.30,1.60,0.30),"spine3",V(-0.34,1.58,0.10),"spine3",0.22,0.011),(V(0.36,1.60,-0.06),"spine2",V(-0.20,1.56,-0.30),"spine2",0.28,0.009),(V(-0.10,1.55,0.50),"spine3",V(0.10,1.52,-0.70),"pelvis",0.20,0.012),(V(0.60,1.74,0.20),"spine3",V(0.40,1.58,-0.75),"pelvis",0.26,0.010)): swag(a, ba, b, bb, s, r)
    # two of them up its neck, under the skin and out again, into the skull
    for off, r in ((V(0.065,0.02,0),0.0095),(V(-0.075,-0.01,0),0.008)):
        p = bspl(NK, 40); t = np.linspace(0,6,40); w = {f"neck{i+1}": np.clip(1-abs(t-i-0.5),0,1) for i in range(6)}; s = sum(w.values()); w["neck1"] = w["neck1"]+np.where(t<0.5,1-s,0); w["neck6"] = w["neck6"]+np.where(t>5.5,1-s,0); tube(pc, p+off*(1+0.20*np.sin(t*3.1)[:,None])+V(0,-0.02,0)*np.sin(t*2.3)[:,None], r, "rubber", w, 7)
    for k in range(9): a = V(rng.uniform(-.35,.35),1.57,rng.uniform(-.6,.5)); L = rng.uniform(0.15,0.55); b = "spine3" if a[2] > 0 else "spine2"; tube(pc, bspl([a, a-V(0.01,L*0.5,0.02), a-V(rng.uniform(-.05,.05),L,rng.uniform(-.05,.05))], 10), 0.0055, "copper" if k%2 else "rubber", b, 5)
    return pc.done(arm)
def ropes(arm):
    pc = Piece("Ropes")
    for k, (_, _, L, n, _) in ROPES.items():
        if k in HANKS: continue
        rest = rope_rest(k); m = 8 if k != "lane" else 9; t = np.linspace(0, n, n*m+1); i = np.minimum(t.astype(int), n-1); u = (t-i)[:,None]; p = bspl(rest, n*m+1); W = {}
        for b in range(n): w = np.clip(1.5-abs(t-b-0.5)*1.0, 0, 1); w = np.where(abs(t-b-0.5) < 0.5, np.minimum(1, 0.5+abs(0.5-abs(t-b-0.5))), np.clip(1.0-abs(t-b-0.5), 0, 0.5)); W[f"{k}_{b+1:02d}"] = w
        s = sum(W.values()); W = {b: w/s for b, w in W.items()}; at = lambda x: {b: float(np.interp(x, t, w)) for b, w in W.items() if np.interp(x, t, w) > 0.01}; pin = lambda x: (lambda d: lambda v: {b: np.full(len(v), q/sum(d.values())) for b, q in d.items()})(at(x)); pos = lambda x: np.array([np.interp(x, t, p[:,c]) for c in range(3)])
        if k != "chain": tube(pc, p, {"lane":0.011,"cable":0.021,"line":0.012,"flex":0.034}[k]*(1+(0.11*np.cos(np.arange(len(p))*np.pi) if k == "flex" else 0)), {"lane":"rope","cable":"rubber","line":"rope","flex":"steel"}[k], W, 9 if k == "flex" else 7)
        if k == "lane":
            step = 0.17; x = 0.9
            while x < n-0.2:
                q = int(round(x/step/ (n/L))); d = unit(pos(min(x+0.1,n))-pos(max(x-0.1,0))); F = frame(d); m_ = np.column_stack([F[1], F[0], -F[2], pos(x)])
                if int(x*10)%37 in (20,21,22) or abs(x-n*0.52) < 0.25 or abs(x-n*0.93) < 0.2:
                    shelf(pc, "night/lane_lamp", np.column_stack([F[1], V(0,1,0) if abs(F[1][1]) < 0.7 else F[0], np.cross(F[1], V(0,1,0) if abs(F[1][1]) < 0.7 else F[0]), pos(x)]), 0.80, pin(x)); c = pos(x)+V(0,0.085,0); a = np.linspace(0,np.pi,7); tube(pc, [c+V(0,0.034*np.cos(y),0) for y in a], 0.030*np.sin(a)+0.001, "lamp", {b: w for b, w in at(x).items()}, 8); LAMPS.append((k, x, c)); x += 1.2
                elif rng.random() < 0.80: shelf(pc, "night/lane_float_a" if int(x/1.1)%2 else "night/lane_float_b", m_, 0.80, pin(x))
                x += step*n/L
        if k == "chain":
            for c in range(int(L/0.40)): x = (c+0.5)*0.40*n/L; d = unit(pos(min(x+0.3,n))-pos(max(x-0.3,0))); F = frame(d, (1,0,0.2)); shelf(pc, "night/chain_length", np.column_stack([F[0], F[1], F[2], pos(x)-d*0.20]), np.array((1.9,0.80,1.9)), pin(x))
        if k == "cable":
            for c in range(7): e = p[-1]; a = c*0.9; tube(pc, bspl([p[-3], e, e+V(0.07*np.cos(a),0.012+0.03*(c%2),0.07*np.sin(a))+unit(p[-1]-p[-4])*0.09], 8), 0.0042, "copper", f"{k}_{n:02d}", 5)
        if k == "line": shelf(pc, "pool/tapwheel", np.column_stack([V(1,0,0),V(0,0,1),V(0,-1,0),p[-1]+V(0,0.03,0)]), 1.0, f"{k}_{n:02d}")
    return pc.done(arm)
LAMPS = []
def knit(pts, step):          # the same line, with points evenly along it
    step = step*2.3 if LIGHT else step
    d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]; n = max(4, int(d[-1]/step)); x = np.linspace(0, d[-1], n+1); return np.stack([np.interp(x, d, pts[:,i]) for i in range(3)], 1), x/d[-1]*(len(pts)-1)
def twist(pc, p, r_, w, pitch=0.11):          # three strands laid round each other: a rope you can count
    if LIGHT: return tube(pc, p[::3], r_*1.05, "rope", {b: x[::3] for b, x in w.items()}, 5)
    t = np.gradient(p, axis=0); t /= np.linalg.norm(t, axis=1)[:,None]; x = np.cross(t[0], V(0.1,1,0.01)); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]; X = []
    for i in range(len(p)): x = x-t[i]*(x@t[i]); x = x/np.linalg.norm(x); X.append(x)
    X = np.array(X); Y = np.cross(t, X)
    for k in range(3): a = L/pitch*2*np.pi+k*2*np.pi/3; tube(pc, p+(np.cos(a)[:,None]*X+np.sin(a)[:,None]*Y)*r_*0.56, r_*0.56, "strand", w, 5)
KINDS = (("rope",0.0125,26),("tarred",0.0140,12),("rubber",0.0085,24),("rubber",0.0050,20),("redwire",0.0040,12),("greywire",0.0048,14),("copper",0.0030,12),("steelrope",0.0068,14))
def pick(r, thin=False): w = np.array([k[2]*(0.3 if thin and k[1] > 0.008 else 1) for k in KINDS], float); k = KINDS[r.choice(len(KINDS), p=w/w.sum())]; return k[0], k[1]*r.uniform(0.85,1.15)
def bulb(gl, sc_, c, d, w, on=True, size=1.0):          # a bare lamp on a wire
    d = unit(d); tube(sc_, [c-d*0.030*size, c-d*0.002*size], 0.0125*size, "rubber", w, 9); a = np.linspace(0.18, np.pi, 8); tube(gl if on else sc_, [c+d*(0.018-0.023*np.cos(y))*size for y in a], 0.0195*np.sin(a)*size+0.0008, "lamp" if on else "steel", w, 10)
def mass(arm):
    """everything it's caught: hanks of rope and wire dragging behind, a nest of it wound round the back half, slings from leg to leg"""
    pc = Piece("RopeMass"); gl = Piece("Lights"); r = np.random.default_rng(71); total = 0.0; count = 0
    for hi, h in enumerate(HANKS):
        rest = rope_rest(h); n = len(rest)-1; G = bspl(rest, n*8+1); T = np.linspace(0, n, n*8+1); tg = np.gradient(G, axis=0); tg /= np.linalg.norm(tg, axis=1)[:,None]; side = np.stack([tg[:,2], 0*tg[:,0], -tg[:,0]], 1); nn = np.linalg.norm(side, axis=1); down = smooth(G[:,1], 0.42, 0.05); d0 = unit(ROPES[h][4]); side = np.where(nn[:,None] > 0.25, side/np.maximum(nn,1e-6)[:,None], np.array((d0[2],0,-d0[0]))); flat = np.stack([np.cross(V(0,1,0), side[i]) for i in range(len(side))])*-1; s_ = np.r_[0, np.cumsum(np.linalg.norm(np.diff(G, axis=0), axis=1))]; par = ROPES[h][0]
        def strand(x1, off, a0, wob, kind, rad, lift, hero=False, coil=False, lamps=0):
            nonlocal total, count
            m = T <= x1; x = T[m]; q = s_[m]; phi = r.uniform(0, 6.28, 4); W_ = wob*(np.sin(q*2*np.pi/1.55+phi[0])+0.55*np.sin(q*2*np.pi/0.72+phi[1])+0.28*np.sin(q*2*np.pi/0.37+phi[2])); far = np.minimum(1, q/max(q[-1],1e-6)*1.5); O = side[m]*((off*(0.35+0.65*far)+W_)*down[m])[:,None]+np.array((np.cos(a0),0,np.sin(a0)))*((0.04+0.36*abs(off)*np.minimum(1,0.35+q)+0.45*wob*np.sin(q*5+phi[3]))*(1-down[m]))[:,None]; P = G[m]+O; pile = rad+lift*(0.5+0.5*np.sin(q*4.1+phi[1]))*down[m]; P[:,1] = np.maximum(P[:,1]-0.02*down[m], pile)*1.0; P[:,1] = np.where(down[m] > 0.98, pile, P[:,1])
            up = V(r.normal(0,0.07), r.uniform(0.10,0.24), r.normal(0,0.12)); P = np.vstack([P[0]+up, P[0]+up*0.45+V(r.normal(0,.03),0,r.normal(0,.03)), P]); x = np.r_[-1.0,-0.5,x]
            if coil:          # the end of it, still in its coil
                e = P[-1]; dd = unit((P[-1]-P[-3])*V(1,0,1)); sd = V(dd[2],0,-dd[0])*(1 if r.random() > 0.5 else -1); tt = np.linspace(0, r.uniform(1.6,3.2)*2*np.pi, 60)[1:]; R_ = r.uniform(0.11,0.21)*(1-0.05*tt/6.28); C = e+np.outer(R_*np.sin(tt), dd)+np.outer(R_[0]-R_*np.cos(tt), sd); C[:,1] = rad+0.5*rad*tt/6.28+0.006*np.sin(tt*2.3); P = np.vstack([P, C]); x = np.r_[x, np.full(len(C), x[-1])]
            P, k = knit(bspl(P, len(P)*3), 0.014 if hero else 0.045 if rad > 0.006 else 0.055); x = np.minimum(np.interp(k/(3*len(x)-1)*(len(x)-1), np.arange(len(x)), x), n-1e-3); W = {}
            for b in range(-1, n):
                w = np.clip(1-abs(np.clip(x-0.5,-1,n-1)-b), 0, 1)
                if w.max() > 0.01: W[par if b < 0 else f"{h}_{b+1:02d}"] = w
            if hero: twist(pc, P, rad, W)
            elif LIGHT: tube(pc, P, rad*1.05, kind, W, 4 if rad > 0.006 else 3)
            else: tube(pc, P, rad*(1 if kind != "copper" else 1+0.1*np.sin(np.arange(len(P)))), kind, W, 7 if rad > 0.009 else 6 if rad > 0.0045 else 5)
            total += np.linalg.norm(np.diff(P, axis=0), axis=1).sum(); count += 1
            for z in range(lamps): i = int(len(P)*(0.30+0.66*(z+0.5)/lamps+r.normal(0,0.02))); i = min(max(i,2),len(P)-3); w = {b: float(y[i]) for b, y in W.items() if y[i] > 0.01}; d = unit(V(r.normal(0,0.7), 0.9, r.normal(0,0.7))); c = P[i]+d*0.036; bulb(gl, pc, c, d, w, r.random() > 0.22)
            if kind in ("rubber","greywire") and not coil and r.random() < 0.55:          # its end's come apart; some are still live
                e = P[-1]; dd = unit(P[-1]-P[-3]); w = {b: float(y[-1]) for b, y in W.items() if y[-1] > 0.01}; hot = r.random() < 0.45
                for c in range(5): v_ = r.normal(0,1,3); v_[1] = abs(v_[1]); q_ = bspl([e-dd*0.01, e+dd*0.035+v_*0.006, e+dd*0.06+v_*0.022], 6); tube(pc, q_, 0.0016, "copper", w, 4); hot and c < 3 and tube(gl, q_[-3:], 0.0021, "live", w, 5)
        many = (23,19,17,16,18)[hi]
        for i in range(many): k, rad = pick(r); u = (i+0.5)/many; strand(n*(1.0 if i < 3 else r.uniform(0.38,1.0)), float(np.clip(r.normal(0,0.30),-0.75,0.75)), r.uniform(0,6.28), r.uniform(0.035,0.15), k, rad, r.uniform(0,0.055), False, k in ("rope","tarred","steelrope") and r.random() < 0.30)
        for i in range((2,2,1,1,1)[hi]): strand(n*r.uniform(0.8,1.0), r.normal(0,0.16), r.uniform(0,6.28), r.uniform(0.04,0.10), "strand", 0.0195, 0.02, True)
        strand(n*0.97, r.normal(0,0.20), r.uniform(0,6.28), 0.11, "rubber", 0.0058, 0.05, False, False, (6,5,4,4,3)[hi])          # a string of lamps
    # the nest: round and round the back half of it, some of it hanging
    half = lambda z: np.interp(z, [-1.1,-0.85,-0.6,-0.4,-0.2,0.1,0.5], [0.11,0.22,0.36,0.24,0.42,0.60,0.44]); top = lambda z: np.interp(z, [-1.1,-0.86,-0.5,-0.08,0.34], [1.58,1.68,1.90,2.07,2.11]); low = lambda z: np.interp(z, [-1.1,-0.75,-0.4,-0.1,0.5], [1.42,1.45,1.58,1.49,1.47]); BZ = [(-0.72,"pelvis"),(-0.30,"spine1"),(0.12,"spine2"),(0.50,"spine3")]
    def byz(z): o = {}; zs = [q[0] for q in BZ]; i = np.interp(z, zs, np.arange(4)); [o.__setitem__(b, np.clip(1-abs(i-k),0,1)) for k, (_, b) in enumerate(BZ) if np.clip(1-abs(i-k),0,1).max() > 0.01]; return o
    for i in range(46):
        k, rad = pick(r, i%3 == 0); z0 = r.uniform(-1.02,-0.22) if r.random() < 0.80 else r.uniform(-0.2,0.34); turns = r.uniform(0.9,2.6); t = np.linspace(0, turns*2*np.pi, int(turns*26)); a = t+r.uniform(0,6.28); z = z0+(t/t[-1]-0.5)*r.uniform(-0.30,0.30)+0.05*np.sin(a*2+r.uniform(0,6))+r.uniform(-0.22,0.22)*np.sin(a); z = np.clip(z,-1.10,0.45); hang = (r.uniform(0.02,0.14) if r.random() < 0.55 else r.uniform(0.2,0.75)); hw = half(z)+r.uniform(0.0,0.055)+0.02*np.sin(a*3+i); yt, yl = top(z)+r.uniform(-0.03,0.05), low(z)-r.uniform(0,0.05); mid = (yt+yl)/2; s1 = np.sin(a); x = hw*np.cos(a)*(1-0.25*np.clip(-s1,0,1)*(hang > 0.2)); y = mid+(yt-yl)/2*np.where(s1 > 0, s1**0.8 if False else np.abs(s1)**0.8, -np.abs(s1)**0.8)-hang*np.clip(-s1,0,1)**2.2*(0.6+0.4*np.sin(a*0.5+i)**2); P, _ = knit(bspl(np.stack([x,y,z],1), len(x)*2), 0.035); tube(pc, P, rad, k, byz(P[:,2]), 6); total += np.linalg.norm(np.diff(P,axis=0),axis=1).sum(); count += 1
    # loose ends, hanging off its belly
    for i in range(38):
        k, rad = pick(r, True); z = r.uniform(-0.95,0.45); x = r.uniform(-1,1)*half(z)*0.85; L = r.uniform(0.25,1.25); b = byz(np.array([z])); b = {q: float(w[0]) for q, w in b.items()}; c = r.uniform(-.10,.10,2); P = bspl([V(x,low(z)+0.14,z), V(x,low(z)-0.02,z), V(x+c[0],low(z)-L*0.5,z+c[1]), V(x+c[0]*0.4,low(z)-L,z+c[1]*0.5)], max(8,int(L/0.05))); tube(pc, P, rad*0.9, k, b, 5); total += L; count += 1
        if i%6 == 0: bulb(gl, pc, P[-1]-V(0,0.03,0), V(0,-1,0), b, True, 1.15)
    # slings, from leg to leg
    at = lambda n, t: LEGS[n][1]+(LEGS[n][2]-LEGS[n][1])*t
    for a, b in (("A_L","B_L"),("B_L","C_L"),("C_L","D_L"),("D_L","D_R"),("D_R","C_R"),("C_R","B_R"),("B_R","A_R")):
        for i in range(4 if a[0] != "A" and b[0] != "A" else 2): k, rad = pick(r, True); ta, tb = r.uniform(0.12,0.85,2); p0, p1 = at(a,ta), at(b,tb); t = np.linspace(0,1,26); P = p0+(p1-p0)*t[:,None]; P[:,1] -= r.uniform(0.18,0.75)*4*t*(1-t); P += np.outer(np.sin(t*np.pi)*r.uniform(-.15,.15), V(0,0,1)); w0 = unit(at(a,1)-at(a,0)); tube(pc, P, rad, k, blend("femur_"+a, "femur_"+b, smooth(t,0.1,0.9)), 6); total += 1.5; count += 1; [tube(pc, p_+np.stack([np.cos(y_)*0.083*F_[0]+np.sin(y_)*0.083*F_[2]+F_[1]*(y_/6.28-1.25)*0.020 for y_ in np.linspace(0,2.5*2*np.pi,34)]), rad, k, "femur_"+n_, 5) for p_, F_, n_ in ((p0,frame(at(a,1)-at(a,0)),a),(p1,frame(at(b,1)-at(b,0)),b))]
    # thin wires, wound loosely up its neck
    for i in range(5):
        k, rad = (("redwire",0.0042),("greywire",0.0046),("copper",0.0032),("rubber",0.0060),("rubber",0.0045))[i]; t = np.linspace(0, r.uniform(4.2,5.9), 120); p = np.stack([np.interp(t, np.linspace(0,6,120), bspl(NK,120)[:,c]) for c in range(3)],1); d = np.gradient(p,axis=0); d /= np.linalg.norm(d,axis=1)[:,None]; X_ = np.tile(V(1,0,0),(120,1)); Y_ = np.cross(d, X_); a = t*r.uniform(1.6,4.2)*(1 if i%2 else -1)+r.uniform(0,6); R_ = np.interp(t,[0,0.9,3,6],[0.175,0.112,0.083,0.100])*(1+0.12*np.sin(t*5+i)); w = {f"neck{q+1}": np.clip(1-abs(np.clip(t-0.5,0,5)-q),0,1) for q in range(6)}; tube(pc, p+(np.cos(a)*R_)[:,None]*X_+(np.sin(a)*R_)[:,None]*Y_-V(0,0.02,0)*abs(np.sin(t*2+i))[:,None], rad, k, w, 5); count += 1
    # the lamp in its chest, and light behind the vents in its back, and up the chimneys
    for c, R_ in ((V(0.02,1.745,0.13),0.062),): a = np.linspace(0.02,np.pi-0.02,14); tube(gl, [c+V(0,0,-R_*np.cos(y)*1.25) for y in a], R_*np.sin(a), "heart", "spine3", 18); [tube(pc, [c+V(0.075*np.cos(y)*np.sin(z),0.075*np.sin(y)*np.sin(z),-0.095*np.cos(z)) for z in np.linspace(0.1,3.04,12)], 0.0042, "iron", "spine3", 5) for y in np.arange(6)*np.pi/3]
    for q in SET[:2]: m = M(q["at"], q["n"], q["up"]); w_ = (0.20,0.19) if "drain" in q["what"] else (0.205,0.135); m[:,3] -= m[:,2]*0.045; v = np.array([[x*w_[0],y*w_[1],0] for x, y in ((-1,-1),(1,-1),(1,1),(-1,1))])@m[:,:3].T+m[:,3]; gl.add(v, [(0,1,2,3)], "vent", q["bone"], None, False)
    for p, q, w_ in ((V(0.22,2.30,-0.52),V(0.27,2.42,-0.78),0.140),(V(-0.17,2.18,-0.50),V(-0.20,2.25,-0.66),0.100)): m = along(p, q, 0.3); m[:,3] = p+(q-p)*0.80; v = np.array([[x*w_*0.47,0,y*w_*0.47] for x, y in ((-1,-1),(-1,1),(1,1),(1,-1))])@m[:,:3].T+m[:,3]; gl.add(v, [(0,1,2,3)], "vent", "spine1", None, False)
    print("rope and wire:", count, "lengths,", round(total), "metres"); pc.done(arm); return gl.done(arm)
def beams(arm):
    for n, c, to, bone, e, kind, col in (("Eye_light_L",V(0.098,0.484,0.27),V(0.06,0.36,1.3),"head",26,"SPOT",(1.0,0.62,0.03)),("Eye_light_R",V(-0.098,0.480,0.27),V(-0.04,0.36,1.3),"head",26,"SPOT",(1.0,0.62,0.03)),("Chest_light",None,None,"spine3",9,"POINT",(1.0,0.42,0.12))):
        l = bpy.data.lights.new(n, kind); l.energy = e; l.color = col; p = head_to(c) if c is not None else V(0,1.42,0.12); o = bpy.data.objects.new(n, l); sc.collection.objects.link(o)
        if kind == "SPOT": l.spot_size = math.radians(38); l.spot_blend = 0.9; l.shadow_soft_size = 0.02
        else: l.shadow_soft_size = 0.20
        R = (Vector(B(head_to(to)-p)).to_track_quat("-Z","Y").to_matrix() if to is not None else Matrix.Identity(3)).to_4x4(); R.translation = Vector(B(p)); b = arm.data.bones[bone]; o.parent = arm; o.parent_type = "BONE"; o.parent_bone = bone; o.matrix_parent_inverse = Matrix.Identity(4); o.matrix_basis = (b.matrix_local @ Matrix.Translation((0,b.length,0))).inverted() @ R
def nails(arm):
    pc = Piece("Nails"); r = np.random.default_rng(9); L = json.load(open("nails.json")); O_ = np.array([q[0] for q in L]); names, W = weigh(O_, "body")
    for i, (o, x, n_, e, w, l) in enumerate(L):
        o, x, n_, e = map(np.array, (o, x, n_, e)); l = l*r.uniform(0.9,1.5); tip = r.uniform(-0.16,0.16,9); v = []; f = []
        for th in (0.0, -0.0011):
            for a in range(7):
                for b in range(9): u = a/6; ph = (b/8-0.5)*2.1; ww = w*(1-0.28*u**2); y = l*(u+(tip[b] if a == 6 else 0)-0.10*(1-np.cos(ph))*u); v.append(o-e*0.004+x*ww*np.sin(ph)+n_*(ww*np.cos(ph)-w*0.90+0.0013+th-0.30*l*u*u)+e*y)
        g = lambda k, a, b: k*63+a*9+b
        for a in range(6):
            for b in range(8): f += [(g(0,a,b),g(0,a,b+1),g(0,a+1,b+1),g(0,a+1,b)), (g(1,a,b),g(1,a+1,b),g(1,a+1,b+1),g(1,a,b+1))]
        f += [(g(0,6,b),g(0,6,b+1),g(1,6,b+1),g(1,6,b)) for b in range(8)]+[q for a in range(6) for q in ((g(0,a,0),g(0,a+1,0),g(1,a+1,0),g(1,a,0)),(g(0,a+1,8),g(0,a,8),g(1,a,8),g(1,a+1,8)))]; pc.add(np.array(v), f, "nail", names[int(W[i].argmax())])
    return pc.done(arm)
def hair(arm):
    pc = Piece("Hair"); r = np.random.default_rng(12)
    for i in range(96):
        a = r.uniform(0.9, 2*np.pi-0.9)+np.pi*0; clump = r.integers(0,13); a = 0.95+(2*np.pi-1.9)*(clump+r.normal(0,0.16))/12; u = r.uniform(0.35,0.95); d = V(np.sin(a)*np.sin(u*1.45), np.cos(u*1.45), np.cos(a)*np.sin(u*1.45)); p = V(0,0.625,-0.055)+d*V(0.206,0.286,0.301); L = r.uniform(0.45,1.15)*(1.0 if clump%3 else 0.6); out = V(d[0],0,d[2]); pts = [head_to(p), head_to(p+d*0.02+out*0.05+V(0,-0.05,0))]
        q = pts[-1]; v = unit(head_to(p+out)-head_to(p))*0.4+V(0,-0.4,0)
        for s in range(7): v = unit(v+V(0,-0.9,0)+V(np.sin(clump*2.1+s*0.9)*0.13,0,np.cos(clump*1.3+s*0.8)*0.13)); q = q+v*L*HEAD_S/3.6; pts.append(q)
        k = bspl(pts, 14); tube(pc, k, 0.0016*np.interp(np.linspace(0,1,14),[0,0.6,1],[1.1,1,0.25]), "hair", blend("head", "hair", smooth(np.linspace(0,1,14), 0.02, 0.42)), 3)
    return pc.done(arm)
if __name__ == "__main__":
    arm = skeleton(); say("skeleton", len(arm.data.bones))
    if LIGHT: o = mass(arm); hair(arm); cables(arm); print({x.name: len(x.data.polygons) for x in sc.objects if x.type == "MESH"}); bpy.ops.wm.save_as_mainfile(filepath=sys.argv[1]); sys.exit()
    obs = [flesh(n, arm) for n in ("body","head","teeth")]; say("flesh"); obs += [eyes(arm), fittings(arm), scrap(arm), cables(arm), ropes(arm), mass(arm), nails(arm), hair(arm)]; beams(arm); say("the rest", {o.name: len(o.data.polygons) for o in obs}, "lamps", LAMPS)
    bpy.ops.wm.save_as_mainfile(filepath=sys.argv[1]); say("saved")
