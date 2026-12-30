"""Another exposure for pictures that are already baked, without working the light out again:
    python tools/bake/again.py 1.3,1.2,1.1 places/baths_room_dusk.png ...      (then put the same change in the place's EXP)"""
import sys, numpy as np
from PIL import Image


def tone(x):                         # (kit.py has the same)
    x = x * (1.0 + x / 9.0) / (1.0 + x * 0.55); x = np.clip(x, 0.0, 1.0); return np.where(x <= 0.0031308, x * 12.92, 1.055 * np.power(np.maximum(x, 1e-8), 1 / 2.4) - 0.055)


by = np.array([float(v) for v in sys.argv[1].split(",")]); X = np.linspace(0, 1.594, 8192); Y = tone(X)
for f in sys.argv[2:]:
    a = np.asarray(Image.open(f).convert("RGB")).astype(np.float32) / 255; b = tone(np.interp(a, Y, X) * by); d = np.random.default_rng(1).random(a.shape[:2])[..., None] - 0.5
    Image.fromarray((np.clip(b, 0, 1) * 255.0 + 0.5 + d * 0.9).clip(0, 255).astype(np.uint8)).save(f, optimize=True); print(f, a.mean((0, 1)).round(3), "->", b.mean((0, 1)).round(3))
