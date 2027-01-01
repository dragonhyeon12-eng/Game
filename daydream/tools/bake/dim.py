"""Takes the edge off a place where the worked-out light came out too bright.   python tools/bake/dim.py <place> x0,y0,z0 x1,y1,z1 [most]
Everything inside that box keeps its light up to about half of `most`, and what's over that is squeezed in under it. (Run it once: it changes places/<place>_light.png.)"""
import sys, os
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import packed
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
place = sys.argv[1]; lo, hi = (np.array([float(x) for x in a.split(",")]) for a in sys.argv[2:4]); most = float(sys.argv[4]) if len(sys.argv) > 4 else 1.0
f = "places/%s_light.png" % place; A = np.asarray(Image.open(f).convert("RGB")).astype(np.float32); h, w = A.shape[:2]; mask = Image.new("L", (w, h)); pen = ImageDraw.Draw(mask); n = 0
all_ = packed.read("places/%s.real" % place); list_, at = packed.split(all_)
for m in list_:
    if "boxes" in m: continue
    n_ = packed.counts(m); q = [all_[at + sum(n_[:i]):at + sum(n_[:i + 1])] for i in range(7)]; at += sum(n_)
    P, L, T = np.frombuffer(q[0], np.float32).reshape(-1, 3), np.frombuffer(q[4], np.float32).reshape(-1, 2), np.frombuffer(q[5], np.uint32).reshape(-1, 3).astype(int)
    c = P[T].mean(1); inside = np.all((c > lo) & (c < hi), 1)
    for t in T[inside]: pen.polygon([(float(u) * w, float(v) * h) for u, v in L[t]], fill=255, outline=255); n += 1
M = np.asarray(nd.grey_dilation(np.asarray(mask), size=(3, 3))) > 0
E = (A / 255.0) ** 2 * 4.0; top = E.max(2); knee = most * 0.5; over = np.maximum(top - knee, 0.0); new = np.where(top > knee, knee + (most - knee) * (1.0 - np.exp(-over / (most - knee))), top); k = np.where(M, new / np.maximum(top, 1e-6), 1.0)
print(n, "pieces, %.1f%% of the picture; brightest there %.2f -> %.2f, middle %.2f -> %.2f" % (M.mean() * 100, top[M].max(), new[M].max(), np.median(top[M]), np.median(new[M])))
if n: Image.fromarray(np.clip(np.round(np.sqrt(E * k[..., None] / 4.0) * 255.0), 0, 255).astype(np.uint8)).save(f, optimize=True)
