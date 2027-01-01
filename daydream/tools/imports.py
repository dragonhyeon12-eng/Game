"""How each picture and sound goes into the game: baked pictures as small lossy ones with mip levels, light maps as plain images.
Run after new files have been imported once, then import again."""
import glob, re, os, struct
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
n = 0
for f in glob.glob("places/*.png"):
    b = os.path.basename(f); i = f + ".import"
    if b.endswith("_plan.png"):
        want = '[remap]\n\nimporter="image"\ntype="Image"\n\n[deps]\n\nsource_file="res://%s"\n' % f
        if not os.path.exists(i) or 'importer="image"' not in open(i).read(): open(i, "w").write(want); n += 1
        continue
    if not os.path.exists(i): continue
    s = old = open(i).read(); q = 0.92 if b in ("ripples.png", "relief.png") else (0.80 if "pano" in b else 0.95 if "_light" in b else 0.82 if b.startswith("m_") else 0.86 if b.startswith("stuff") else 0.90 if "_lean" in b or "_shade" in b or "_relief" in b or b in ("leaves.png", "cherry_spray.png", "palm_frond.png") else 0.86)
    s = re.sub(r"compress/mode=\d", "compress/mode=%d" % (0 if b == "ripples.png" or b.endswith(("_floors.png", "_air.png")) or ("_light" in b and "colossus" not in b) else 1), s); s = re.sub(r"compress/lossy_quality=[\d.]+", "compress/lossy_quality=%s" % q, s)
    s = re.sub(r"mipmaps/generate=\w+", "mipmaps/generate=%s" % ("false" if b in ("sky_sea.png", "gobo.png") or b.endswith(("_light.png", "_lean.png", "_light2.png", "_light3.png", "_shade.png", "_floors.png", "_air.png")) else "true"), s); s = s.replace("detect_3d/compress_to=1", "detect_3d/compress_to=0")
    if b.startswith("m_"):
        s = s.replace("process/fix_alpha_border=true", "process/fix_alpha_border=false")
        s = re.sub(r"process/size_limit=\d+", "process/size_limit=0", s)
    if s != old: open(i, "w").write(s); n += 1
for f in glob.glob("places/*.glb"):
    i = f + ".import"
    if not os.path.exists(i): continue
    s = old = open(i).read(); s = s.replace("meshes/generate_lods=true", "meshes/generate_lods=false").replace("meshes/create_shadow_meshes=true", "meshes/create_shadow_meshes=false").replace("meshes/ensure_tangents=true", "meshes/ensure_tangents=false").replace("meshes/light_baking=1", "meshes/light_baking=0")
    if s != old: open(i, "w").write(s); n += 1
print(n, "changed")
