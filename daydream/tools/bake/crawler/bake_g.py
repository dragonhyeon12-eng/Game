"""The lighter copy: fewer triangles, and everything fine put into pictures.   python bake.py <flesh|face|things> : makes low_<set>.blend, pictures in tex/"""
import sys, os, time; HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import bpy, numpy as np, math
which = sys.argv[1]; T0 = time.time(); say = lambda *a: print(which, round(time.time()-T0,1), *a, flush=True); bpy.ops.wm.open_mainfile(filepath="still2.blend"); sc = bpy.context.scene; O = bpy.data.objects; arm = O["Crawler"]; vl = bpy.context.view_layer
SETS = {"flesh": (["Flesh"], 2048, 0), "face": (["Face","Teeth"], 1024, 0), "eyes": (["Eyes"], 512, 0), "parts": (["Fittings","Scrap"], 1024, None), "bits": (["Ropes","Lifebelt"], 1024, None), "nails": (["Nails"], 512, None)}; BRIGHT = {"flesh": 1.5, "face": 1.5, "eyes": 12.0, "parts": 20.0, "bits": 20.0, "nails": 20.0}
names, size, many = SETS[which]; sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = 4; sc.cycles.use_denoising = False
others = []
for o in list(O):
    if o.type == "MESH" and o.name not in names: others.append(o.name); o.hide_render = True
def only(*l): bpy.ops.object.select_all(action="DESELECT"); [o.select_set(True) for o in l]; vl.objects.active = l[-1]
low = []
for n in names:
    h = O[n]; h.modifiers.clear(); l = h.copy(); l.data = h.data.copy(); l.name = n+"_low"; sc.collection.objects.link(l); only(l); q = {"Flesh":19000,"Face":9500,"Teeth":2400,"Eyes":1100,"Fittings":5000,"Lifebelt":1000,"Scrap":5000,"Ropes":6500,"Nails":1700}.get(n)
    if q: m = l.modifiers.new("d","DECIMATE"); m.ratio = q/len(l.data.polygons); bpy.ops.object.modifier_apply(modifier="d")
    while l.data.uv_layers: l.data.uv_layers.remove(l.data.uv_layers[0]) if which != "things" else (_ for _ in ()).throw(StopIteration) if False else l.data.uv_layers.remove(l.data.uv_layers[0])
    l.data.uv_layers.new(name="atlas"); low.append(l)
only(*low); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.002, area_weight=0.3); bpy.ops.object.mode_set(mode="OBJECT")
say("cut and laid out", {l.name: len(l.data.polygons) for l in low})
img = {k: bpy.data.images.new(f"{which}_{k}", size, size, float_buffer=False, is_data=k not in ("color","glow")) for k in ("color","normal","rough","metal","glow","open")}
mat = bpy.data.materials.new(which+"_low"); mat.use_nodes = True; t = mat.node_tree; tx = {k: t.nodes.new("ShaderNodeTexImage") for k in img}; [setattr(tx[k], "image", img[k]) for k in img]
for l in low: l.data.materials.clear(); l.data.materials.append(mat); l.data.polygons.foreach_set("material_index", np.zeros(len(l.data.polygons), np.int32))
mats = {m for n in names for m in O[n].data.materials}; back = {}
def shine(sock):          # every material gives out what goes into that socket, so it can be photographed
    for m in mats:
        k = m.node_tree; p = k.nodes["Principled BSDF"]; out = next(x for x in k.nodes if x.type == "OUTPUT_MATERIAL"); e = k.nodes.get("show") or k.nodes.new("ShaderNodeEmission"); e.name = "show"; s = p.inputs[sock]; [k.links.remove(x) for x in e.inputs["Color"].links]
        if s.is_linked: k.links.new(s.links[0].from_socket, e.inputs["Color"])
        else: v = s.default_value; e.inputs["Color"].default_value = tuple(v) if hasattr(v, "__len__") else (v,v,v,1)
        k.links.new(e.outputs[0], out.inputs["Surface"])
def glows():
    for m in mats:
        k = m.node_tree; p = k.nodes["Principled BSDF"]; out = next(x for x in k.nodes if x.type == "OUTPUT_MATERIAL"); e = k.nodes.get("show") or k.nodes.new("ShaderNodeEmission"); e.name = "show"; [k.links.remove(x) for x in e.inputs["Color"].links]; c, g = p.inputs["Emission Color"], p.inputs["Emission Strength"]
        if c.is_linked: k.links.new(c.links[0].from_socket, e.inputs["Color"])
        else: e.inputs["Color"].default_value = tuple(c.default_value)
        u = k.nodes.new("ShaderNodeMath"); u.operation = "DIVIDE"; u.inputs[1].default_value = BRIGHT[which]
        if g.is_linked: k.links.new(g.links[0].from_socket, u.inputs[0])
        else: u.inputs[0].default_value = g.default_value
        k.links.new(u.outputs[0], e.inputs["Strength"]); k.links.new(e.outputs[0], out.inputs["Surface"])
def normal_():
    for m in mats: k = m.node_tree; k.links.new(k.nodes["Principled BSDF"].outputs[0], next(x for x in k.nodes if x.type == "OUTPUT_MATERIAL").inputs["Surface"])
b = sc.render.bake; b.use_selected_to_active = True; b.cage_extrusion = {"flesh":0.016,"face":0.008,"parts":0.003,"bits":0.003,"nails":0.001,"eyes":0.001}[which]; b.max_ray_distance = {"flesh":0.034,"face":0.016,"parts":0.006,"bits":0.006,"nails":0.002,"eyes":0.002}[which]; b.margin = 6
for k, kind, sock in (("normal","NORMAL",None),("color","EMIT","Base Color"),("rough","EMIT","Roughness"),("metal","EMIT","Metallic"),("glow","EMIT","*")):
    if k == "metal" and which not in ("parts","bits"): continue
    sc.cycles.samples = {"color":6,"normal":3}.get(k,1); glows() if k == "glow" else shine(sock) if sock else normal_(); t.nodes.active = tx[k]
    for i, l in enumerate(low):
        for n in names: O[n].hide_render = O[n] != O[l.name[:-4]]
        for q in low: q.hide_render = q != l
        b.use_clear = i == 0; only(O[l.name[:-4]], l); bpy.ops.object.bake(type=kind, use_clear=i == 0)
    img[k].filepath_raw = f"gtex/{which}_{k}.png"; img[k].file_format = "PNG"; img[k].save(); say("photographed", k)
sc.world = sc.world or bpy.data.worlds.new("w"); sc.world.light_settings.distance = 0.32; t.nodes.active = tx["open"]; sc.cycles.samples = 16
for m in bpy.data.materials:
    if m == mat: continue
    m.use_nodes = True; k = m.node_tree; d = k.nodes.new("ShaderNodeBsdfDiffuse"); [k.links.new(d.outputs[0], x.inputs["Surface"]) for x in k.nodes if x.type == "OUTPUT_MATERIAL"]
for n in others: O[n].hide_render = n not in ("Flesh","Face","Fittings","Scrap","Lifebelt","Teeth")
for i, l in enumerate(low):
    for n in names: O[n].hide_render = False
    for q in low: q.hide_render = q != l
    only(O[l.name[:-4]], l); bpy.ops.object.bake(type="AO", use_clear=i == 0)
img["open"].filepath_raw = f"gtex/{which}_open.png"; img["open"].file_format = "PNG"; img["open"].save(); say("photographed open")
for n in names: bpy.data.objects.remove(O[n])
for n in others: bpy.data.objects.remove(O[n])
for l in low: l.name = l.name[:-4]; l.hide_render = False
# at most four bones a point
for l in low: only(l); bpy.ops.object.vertex_group_limit_total(group_select_mode="ALL", limit=4); bpy.ops.object.vertex_group_normalize_all(group_select_mode="ALL", lock_active=False)
bpy.data.libraries.write(f"glow_{which}.blend", set(low)); say("done")
