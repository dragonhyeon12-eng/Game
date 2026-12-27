#!/usr/bin/env python3
"""Make the browser version's textures smaller. Run on a COPY of the project, after its first --import and before
build.sh; then run --import once more:   tools/web/slim.py /path/to/copy

The game's own pictures are stored without any loss, which is most of the download. For the web they go in as good
lossy WebP instead: colours at 85, surface relief (normal maps) at 92. The Backrooms' packed maps (assets/level0,
several maps in one picture's channels) and small or flat pictures stay as they are."""
import os, re, sys

root = os.path.abspath(sys.argv[1])
if os.path.isdir(os.path.join(root, ".git")):
    sys.exit("This rewrites import settings: give it a copy, not the repository.")
done = kept = 0
for d, dirs, files in os.walk(root):
    dirs[:] = [x for x in dirs if x not in (".godot", ".git")]
    for f in files:
        if not re.search(r"\.(png|jpg|jpeg|webp)\.import$", f):
            continue
        p = os.path.join(d, f)
        s = open(p).read()
        name = f[: -len(".import")].lower()
        src = os.path.join(d, f[: -len(".import")])
        if "compress/mode=0" not in s or name.endswith("_nrh.png") or os.path.getsize(src) < 60_000:
            kept += 1
            continue
        relief = "nor" in name or name.endswith("_nr.png") or name == "ripple.png"
        s = s.replace("compress/mode=0", "compress/mode=1")
        s = re.sub(r"compress/lossy_quality=[\d.]+", "compress/lossy_quality=%s" % (0.92 if relief else 0.85), s)
        open(p, "w").write(s)
        for m in re.findall(r'"res://(\.godot/imported/[^"]+)"', s):      # gone, so the next --import makes it again
            t = os.path.join(root, m)
            if os.path.exists(t):
                os.remove(t)
        done += 1
print("slimmed %d pictures, left %d as they were" % (done, kept))
