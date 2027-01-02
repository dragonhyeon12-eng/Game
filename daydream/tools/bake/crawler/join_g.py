"""python join_g.py: everything in one mesh with one material, and its three pictures. -> game/crawler.glb, crawler_coat.png, _relief.png, _glow.png"""
import bpy, numpy as np, os, sys
from PIL import Image; from scipy import ndimage as nd
W, H = 4096, 2048; AT = {"flesh": (0,0,2048), "face": (2048,0,1024), "parts": (3072,0,1024), "bits": (2048,1024,1024), "nails": (3072,1024,512), "eyes": (3584,1024,512)}; G = "gtex/"; OUT = "game/"; os.makedirs(OUT, exist_ok=True)
if "nopics" not in sys.argv:
    coat = np.zeros((H,W,4), np.uint8); rel = np.zeros((H,W,4), np.uint8); glow = np.zeros((H,W,3), np.uint8); BR = {"flesh":1.5,"face":1.5,"eyes":12.0}
    for n, (x, y, s) in AT.items():
        op = lambda k: np.asarray(Image.open(G+f"{n}_{k}.png").convert("RGB")); c = op("color"); full = c.sum(2) > 0
        d, i = nd.distance_transform_edt(~full, return_indices=True); far = d > 10; f = lambda a: (lambda q: (q.__setitem__(far, a[full].mean(0).round().astype(a.dtype)), q)[1])(a[i[0], i[1]].copy())
        me = f(op("metal"))[...,0].astype(float)/255 if os.path.exists(G+f"{n}_metal.png") else np.zeros((s,s)); nr = f(op("normal")).astype(float)/127.5-1; z = np.maximum(nr[...,2],0.25); sl = np.clip(0.5+nr[...,:2]/z[...,None]/2.4/0.8, 0, 1); ro = f(op("rough"))[...,0]; o = f(op("open"))[...,0].astype(float)/255 if n != "eyes" else np.ones((s,s)); o = np.clip(nd.gaussian_filter(o,1.0)*1.15, 0, 1)
        coat[y:y+s,x:x+s,:3] = f(c); coat[y:y+s,x:x+s,3] = np.round((1-me/2)*255); rel[y:y+s,x:x+s,:2] = np.round(sl*255); rel[y:y+s,x:x+s,2] = ro; rel[y:y+s,x:x+s,3] = np.round((0.25+0.75*o)*255); glow[y:y+s,x:x+s] = f(op("glow")); print(n, "covered", round(full.mean(),2), "open", round(o.mean(),2), flush=True)
    Image.fromarray(coat,"RGBA").save(OUT+"crawler_coat.png"); Image.fromarray(rel,"RGBA").resize((W//2,H//2), Image.BOX).save(OUT+"crawler_relief.png"); Image.fromarray(glow).resize((W//4,H//4), Image.BOX).save(OUT+"crawler_glow.png")
bpy.ops.wm.open_mainfile(filepath="g_base.blend"); sc = bpy.context.scene; O = bpy.data.objects; arm = O["Crawler"]; vl = bpy.context.view_layer; all_ = []
PL = {"Rope":((0.27,0.225,0.150),.6),"Tarred_rope":((0.055,0.047,0.036),.6),"Wire_rope":((0.17,0.145,0.11),.6),"Rubber":((0.030,0.029,0.028),.8),"Red_wire":((0.13,0.022,0.016),.8),"Grey_wire":((0.16,0.155,0.14),.8),"Wire":((0.17,0.085,0.045),.8),"Hair":((0.020,0.015,0.012),.8),"Steel":((0.16,0.11,0.08),.8),"Iron":((0.07,0.045,0.03),.8),"Lamp":((1.0,0.55,0.17),.4),"Light_inside":((0.7,0.30,0.09),.4),"Live_wire":((1.0,0.30,0.05),.4),"Lamp_in_its_chest":((1.0,0.52,0.18),.4)}
def paint(o, cols): a = o.data.color_attributes.new(name="Col", type="FLOAT_COLOR", domain="CORNER"); a.data.foreach_set("color", np.asarray(cols, np.float32).ravel()); o.data.color_attributes.active_color = a; o.data.color_attributes.render_color_index = 0
for n in ("RopeMass","Lights","Hair","Cables"):
    o = O[n]; print(n, [s.material.name for s in o.material_slots]); mi = np.zeros(len(o.data.polygons), int); o.data.polygons.foreach_get("material_index", mi); tot = np.zeros(len(mi), int); o.data.polygons.foreach_get("loop_total", tot); C = np.array([(*np.sqrt(PL.get(s.material.name.split(".")[0], ((.1,.1,.1),.8))[0]), PL.get(s.material.name.split(".")[0], (0,.8))[1]) for s in o.material_slots]); paint(o, np.repeat(C[mi], tot, axis=0)); o.data.uv_layers[0].name = "UVMap"; all_.append(o)
for n, (x, y, s) in AT.items():
    with bpy.data.libraries.load(f"glow_{n}.blend") as (a, d): d.objects = [q for q in a.objects if q != "Crawler"]
    for o in d.objects:
        sc.collection.objects.link(o)
        for q in list(o.data.attributes):
            if q.name in ('paint','lit','hollow','rest','shine','Col'): o.data.attributes.remove(o.data.attributes[q.name])
        u = o.data.uv_layers[0]; u.name = "UVMap"; k = np.zeros(len(o.data.loops)*2, np.float32); u.data.foreach_get("uv", k); k = k.reshape(-1,2); k = (k*s+np.array((x, H-y-s)))/np.array((W,H)); u.data.foreach_set("uv", k.astype(np.float32).ravel()); paint(o, np.ones((len(o.data.loops),4))); o.modifiers.clear(); all_.append(o)
bpy.ops.object.select_all(action="DESELECT")
for o in all_: o.hide_set(False); o.hide_render = False; o.data.materials.clear(); o.select_set(True)
vl.objects.active = all_[0]; bpy.ops.object.join(); o = vl.objects.active; o.name = o.data.name = "crawler"; m = bpy.data.materials.new("crawler"); m.use_nodes = True; o.data.materials.clear(); o.data.materials.append(m); o.data.polygons.foreach_set("material_index", np.zeros(len(o.data.polygons), np.int32))
v = m.node_tree.nodes.new("ShaderNodeVertexColor"); v.layer_name = "Col"; m.node_tree.links.new(v.outputs[0], m.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
o.modifiers.clear(); o.parent = arm; k = o.modifiers.new("Skeleton","ARMATURE"); k.object = arm; bpy.ops.object.vertex_group_limit_total(group_select_mode="ALL", limit=4); bpy.ops.object.vertex_group_normalize_all(group_select_mode="ALL", lock_active=False)
for q in list(O):
    if q not in (o, arm): O.remove(q)
arm.animation_data_create()
for a in ("crawl","wait","lunge"):
    with bpy.data.libraries.load(f"act_{a}.blend") as (src, dst): dst.actions = [a]
    bpy.data.actions[a].use_fake_user = True
arm.animation_data.action = bpy.data.actions["crawl"]; arm.animation_data.action_slot = bpy.data.actions["crawl"].slots[0]
print("triangles", sum(len(p.vertices)-2 for p in o.data.polygons), "layers", [u.name for u in o.data.uv_layers], [(a.name,a.domain) for a in o.data.color_attributes])
bpy.ops.wm.save_as_mainfile(filepath=OUT+"crawler_game.blend")
bpy.ops.export_scene.gltf(filepath=OUT+"crawler_raw.glb", export_format="GLB", export_image_format="NONE", export_animations=True, export_animation_mode="ACTIONS", export_force_sampling=True, export_optimize_animation_size=True, export_def_bones=True, export_skins=True, export_influence_nb=4, export_yup=True, export_tangents=False, export_cameras=False, export_lights=False, export_vertex_color="ACTIVE"); print("glb", os.path.getsize(OUT+"crawler_raw.glb")/1e6)
