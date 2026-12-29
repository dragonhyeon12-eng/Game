"""Clouds, as pictures: a sea of them from above (all round, for the room), and a handful of single ones."""
from kit import *


def heap(at, rad, n, seed, m, group="c", flat=0.35):
    """A cumulus: spheres heaped up, biggest in the middle, run together, then roughened twice."""
    rng = np.random.default_rng(seed); objs = []
    for i in range(n):
        t = rng.uniform(0, math.tau); r = rad * math.sqrt(rng.random()) * 0.95; k = 1 - r / rad
        s = rad * (0.20 + 0.34 * k * rng.uniform(0.6, 1.0)); y = rad * (0.10 + 0.75 * k * rng.random())
        bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, radius=s, location=g(at[0] + math.cos(t) * r, at[1] + y, at[2] + math.sin(t) * r)); objs.append(bpy.context.object)
    for x in bpy.context.selected_objects: x.select_set(False)
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]; bpy.ops.object.join(); o = bpy.context.object; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    r = o.modifiers.new("r", "REMESH"); r.mode = "VOXEL"; r.voxel_size = rad / 26
    for sc, st, d in ((0.30, 0.20, 1), (0.11, 0.085, 2), (0.045, 0.03, 3)):
        tx = bpy.data.textures.new("n%d%d" % (seed, d), "CLOUDS"); tx.noise_scale = rad * sc; tx.noise_depth = 2
        q = o.modifiers.new("d%d" % d, "DISPLACE"); q.texture = tx; q.strength = rad * st; q.mid_level = 0.45; q.texture_coords = "GLOBAL"
    o.data.materials.append(m); o["group"] = group; o["density"] = 1.0
    bpy.ops.object.shade_smooth(); return o


def white():
    m = mat("cloud", (0.97, 0.96, 0.98), 1.0); b = [n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"][0]
    b.inputs["Subsurface Weight"].default_value = 0.6; b.inputs["Subsurface Radius"].default_value = (9.0, 7.0, 7.0); b.inputs["Subsurface Scale"].default_value = 1.0
    return m


if __name__ == "__main__":
    small = "look" in sys.argv
    what = sys.argv[-1]
    if what in ("sea", "all", "look"):
        reset("sea", 32); m = white(); rng = np.random.default_rng(21); k = 0
        for ring, (dist, rad, cnt) in enumerate(((70, 17, 11), (125, 27, 15), (230, 44, 18), (420, 62, 26))):
            for i in range(cnt):
                a = math.tau * (i + rng.uniform(-0.35, 0.35)) / cnt; r = rad * rng.uniform(0.7, 1.35); d = dist * rng.uniform(0.85, 1.2)
                heap((math.cos(a) * d, -34 - r * 0.30 + ring * 1.5, math.sin(a) * d), r, 13, 100 + k, m); k += 1
        bpy.ops.mesh.primitive_circle_add(vertices=64, radius=900, fill_type="NGON", location=(0, 0, -39)); bpy.context.object.data.materials.append(m)
        sky((0.42, 0.44, 0.86), (0.86, 0.82, 0.96), (0.72, 0.66, 0.88), 0.8); sun((-0.42, -0.42, 0.88), 3.4, (1.0, 0.86, 0.74), 1.5)
        look(OUT + "/sky_sea.png", (0, 0, 0), (0, 0, -1), size=(1024, 512) if small else (3072, 1536), samples=24 if small else 40, pano=True)
    if what in ("single", "all"):
        for i in range(4):
            reset("one", 40); m = white(); heap((0, 0, 0), 10, 14 + i * 3, 300 + i, m)
            bpy.context.scene.render.film_transparent = True
            sky((0.55, 0.66, 0.95), (0.90, 0.90, 0.98), (0.80, 0.78, 0.86), 0.7); sun((-0.7, -0.55, -0.30), 3.2, (1.0, 0.95, 0.88), 2.0)
            look(OUT + "/cloud_%d.png" % i, (0, 2.5, 60), (0, 4.2, 0), 24, (512, 320), 1.0, 48)
