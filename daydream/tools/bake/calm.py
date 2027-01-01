"""Takes the last of the baking noise out of the light pictures, so they can be kept without any loss and still be small.
(Kept with loss, the dim walls came out in coloured squares.)   python tools/bake/calm.py [place...]
Each dot becomes the average of the dots round it that are nearly the same, so edges and sunlight stay as sharp as they were."""
import sys, os, glob
import numpy as np
from PIL import Image
from concurrent.futures import ThreadPoolExecutor
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))

def calm(A, near, rad):
    s = A.copy(); w = np.ones(A.shape[:2], np.float32); near = near + 0.03 * A.max(2)
    for dy in range(-rad, rad + 1):
        for dx in range(-rad, rad + 1):
            if (dx or dy) and dx * dx + dy * dy <= rad * rad + 1:
                B = np.roll(A, (dy, dx), (0, 1)); k = (np.abs(B - A).max(2) <= near).astype(np.float32); s += B * k[..., None]; w += k
    return s / w[..., None]

def one(f):
    a = Image.open(f); flat = a.mode == "L"; A = np.asarray(a if flat else a.convert("RGB")).astype(np.float32); A = A[..., None] if flat else A
    C = calm(calm(A, 3.0, 2), 3.0, 2); C = np.clip(np.round(C), 0, 255).astype(np.uint8)
    before = os.path.getsize(f); Image.fromarray(C[..., 0] if flat else C).save(f, optimize=True); print(os.path.basename(f), before // 1024, "->", os.path.getsize(f) // 1024, "KB")

if __name__ == "__main__":
    want = sys.argv[1:]; fs = [f for f in sorted(glob.glob("places/*_light*.png")) if not want or os.path.basename(f).split("_light")[0] in want]
    with ThreadPoolExecutor(2) as e: list(e.map(one, fs))
