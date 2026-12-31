"""Makes the pictures of the models quicker to fetch: what's in their fourth channel is kept exactly by the format, noise and all, and was more than half of each.
How much of a metal something is comes in 16 steps, with anything that's nearly all or nearly none made so; how open it is to the light in 32, a little smoothed.
    python tools/bake/lighter.py            all of them, as they are in places/ (doing it twice changes nothing)"""
import glob, os
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter


def steps(a, n): return np.round(a * (n - 1)) / (n - 1)


def metal(a):
    """a: 1 not at all .. 0.5 all metal."""
    m = np.clip(2 - 2 * a, 0, 1); m = np.clip((m - 0.08) / 0.84, 0, 1); return 1 - steps(m, 16) * 0.5


def open_(a, soft=0.7):
    """a: 0.25 shut away .. 1 out in the open."""
    o = np.clip((a - 0.25) / 0.75, 0, 1); o = gaussian_filter(o, soft) if soft else o; return 0.25 + 0.75 * steps(np.clip(o, 0, 1), 32)


def lighter(folder, group):
    """Both of a group's pictures, as they are there. The one of how things slope goes to half the size: it can be coarser than what colour they are, and takes a quarter of the room."""
    f, g = ("%s/m_%s%s.png" % (folder, group, e) for e in ("", "_relief")); A, B = Image.open(f), Image.open(g)
    if B.size == A.size: B = B.resize((B.width // 2, B.height // 2), Image.BOX)
    a, b = np.asarray(A).copy(), np.asarray(B).copy()
    for q, how, n in ((a, metal, 16), (b, open_, 32)):
        if len(np.unique(q[..., 3])) > n: q[..., 3] = (np.clip(how(q[..., 3].astype(np.float32) / 255), 0, 1) * 255 + 0.5).astype(np.uint8)
    Image.fromarray(a, "RGBA").save(f); Image.fromarray(b, "RGBA").save(g); return f, a.shape, b.shape


if __name__ == "__main__":
    os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
    for f in sorted(glob.glob("places/m_*_relief.png")): print(*lighter("places", f[9:-11]))
