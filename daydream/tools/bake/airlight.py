"""How light the air is over every bit of floor: places/<place>_air.png, small and soft, from the floors (tools/bake/floors.py) and the light that was
worked out for them. Mist takes its brightness from it, so it's bright by a window and dark on a dark stair (shaders/vapour.gdshader).
   python tools/bake/airlight.py [place...]       (after floors.py)
One dot is a little over half a metre. What's kept is how it compares with the middle of the place: 1 is as light as most of it, and it goes up to 4."""
import sys, os, json
import numpy as np
from PIL import Image
from scipy import ndimage as nd
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
BY = 8
two = lambda a: (a[..., 0].astype(np.float64) * 256 + a[..., 1]) / 65535.0
info = json.load(open("places/floors.bin"))
for place in sys.argv[1:] or sorted(info):
    F = np.asarray(Image.open("places/%s_floors.png" % place).convert("RGB")); L = np.asarray(Image.open("places/%s_light.png" % place).convert("RGB")).astype(np.float32); L = (L / 255.0) ** 2 * 4.0
    w = info[place]["at"][3]; n = len(info[place]["storeys"]); h = F.shape[0] // n; out = []; seen = []
    for s in range(n):
        a, b, c = (F[s * h:(s + 1) * h, w * k:w * (k + 1)] for k in range(3)); there = (a[..., 2] > 0) & (c[..., 2] > 127)
        u, v = two(b), two(c); E = L[np.clip((v * L.shape[0]).astype(int), 0, L.shape[0] - 1), np.clip((u * L.shape[1]).astype(int), 0, L.shape[1] - 1)]; E = np.minimum(E, 1.6) * there[..., None]          # (a patch of sun is a small part of what lights the air over it)
        H, W = -(-h // BY), -(-w // BY); pad = lambda x: np.pad(x, ((0, H * BY - h), (0, W * BY - w)) + ((0, 0),) * (x.ndim - 2)).reshape((H, BY, W, BY) + x.shape[2:]).sum((1, 3)); e, m = pad(E), pad(there.astype(np.float32))
        seen.append((e / np.maximum(m, 1)[..., None])[m > BY * BY / 2]); S = 1.3; soft = lambda x, r: nd.gaussian_filter(x, (r, r) + (0,) * (x.ndim - 2)); q, k = soft(e, S), soft(m, S)
        for r in (3, 8, 24, 80): far = soft(m, r); q, k = np.where((k < 1.0)[..., None], q + soft(e, r) * 0.2, q), np.where(k < 1.0, k + far * 0.2, k)          # (where there's no floor: as it is round about)
        out.append(q / np.maximum(k, 1e-6)[..., None])
    mid = np.median(np.concatenate(seen), 0); O = np.concatenate(out) / np.maximum(mid, 0.01); O = np.sqrt(np.clip(O, 0, 4) / 4)
    Image.fromarray((O * 255 + 0.5).astype(np.uint8)).save("places/%s_air.png" % place, optimize=True); print("%-10s %4d x %-4d %d KB; the middle of it %s" % (place, O.shape[1], O.shape[0], os.path.getsize("places/%s_air.png" % place) // 1024, np.round(mid, 3)))
