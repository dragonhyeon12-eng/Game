"""What the air and the surfaces need besides the baked light:
    places/<place>_holes.png   where the sun gets in: the wall with the windows in it, seen flat (white: open)
    places/gobo.png            trees beside the line, as the shade they throw: goes past the train's windows
    places/relief.png          red, green: fine unevenness (plaster, enamel, tile); blue: wiped, smeared, handled
    python tools/bake/air.py"""
import os, numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, gaussian_filter1d
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "places")
rng = np.random.default_rng(37)


def rr(u, v, cu, cv, w, h, r):                                    # a rounded rectangle: 1 inside
    a = np.abs(u - cu) - w / 2 + r; b = np.abs(v - cv) - h / 2 + r
    return (np.hypot(np.maximum(a, 0), np.maximum(b, 0)) + np.minimum(np.maximum(a, b), 0) - r < 0).astype(np.float32)


def grid(u0, u1, v0, v1, w, h, over=4):
    u = u0 + (np.arange(w * over) + 0.5) / (w * over) * (u1 - u0); v = v1 - (np.arange(h * over) + 0.5) / (h * over) * (v1 - v0)
    return np.meshgrid(u, v)


def save(name, a, over=4, soft=0.6):
    if over > 1: a = a.reshape(a.shape[0] // over, over, a.shape[1] // over, over).mean((1, 3))
    Image.fromarray((np.clip(gaussian_filter(a, soft), 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, name), optimize=True); print(name, a.shape)


def train():
    u, v = grid(-8, 8, 0, 2.26, 1024, 192); a = np.zeros_like(u)
    for x0, x1 in ((-8.0, -5.4), (-5.4, 0.0), (0.0, 5.4), (5.4, 8.0)):
        z0 = x0 + (0.85 if x0 > -8.0 else 0.25); z1 = x1 - (0.85 if x1 < 8.0 else 0.25); n = 2 if z1 - z0 > 2.5 else 1; w = (z1 - z0) / n
        for i in range(n): a = np.maximum(a, rr(u, v, z0 + w * (i + 0.5), 1.42, w - 0.18, 0.84, 0.12))
    for d in (-5.4, 0.0, 5.4):
        for k in (-1, 1): a = np.maximum(a, rr(u, v, d + k * 0.325, 1.32, 0.35, 0.87, 0.165))
    a *= 1 - (np.abs(v - 1.70) < 0.014); save("train_holes.png", a)


def pool():
    u, v = grid(-27, 3, 0, 4.6, 1024, 192); a = np.zeros_like(u)
    def arch(u, v, c, w=1.9, h=3.1): r = w / 2; return ((np.abs(u - c) < r) & (v > 0.012) & ((v < h - r) | (np.hypot(u - c, v - (h - r)) < r))).astype(np.float32)
    for c in (-2.2, -5.4, -8.6, -11.8): a = np.maximum(a, arch(u, v, c) * arch(u - 0.426, v + 0.247, c))            # (the wall's 55 cm thick: in at one side and out at the other)
    save("pool_holes.png", np.maximum(a, ((u < -17.2) & (v < 4.3)).astype(np.float32)))


def cloud():
    u, v = grid(-4.6, 4.6, 0, 3.7, 512, 256); a = rr(u, v, 0, 2.22, 7.3, 2.3, 0.01) * (1 - (np.abs(u - 0.12) < 0.06)); save("cloud_holes.png", a)


def baths():
    u, v = grid(-21, 3, 0, 3.2, 1024, 160); a = np.zeros_like(u); slot = lambda u, v, c: ((np.abs(u - c) < 0.23) & ((v < 2.77) | (np.hypot(u - c, v - 2.77) < 0.23))).astype(np.float32)
    for k in range(8): c = -0.8 - 2.4 * k; a = np.maximum(a, slot(u, v, c) * slot(u - 0.055, v + 0.203, c))
    save("baths_holes.png", a)


def noise(n, s, stretch=1.0):
    a = gaussian_filter(rng.standard_normal((n, n)), (s, s * stretch), mode="wrap"); return a / a.std()


def gobo():
    w = 1024; x = np.arange(w) / w * 260.0; a = np.zeros((64, w), np.float32); at = 6.0                              # 260 m of line
    while at < 250.0:
        wide = rng.uniform(16, 38); k = np.clip(1.15 - np.abs(x - at - wide / 2) / (wide / 2) * 1.0, 0, 1) ** 0.6; a = np.maximum(a, k[None] * rng.uniform(0.75, 1.0)); at += wide + rng.uniform(14, 46)
    leaf = gaussian_filter(rng.standard_normal((64, w)), (5, 5), mode="wrap"); leaf /= leaf.std(); a = np.clip(a * 1.25 + leaf * 0.16 * (a > 0.05), 0, 1); a = gaussian_filter(a, (4, 7), mode="wrap")
    save("gobo.png", 1.0 - a * 0.95, 1, 0.01)


def relief():
    n = 512; h = noise(n, 1.4) * 0.30 + noise(n, 3.5) * 0.5 + noise(n, 9) * 0.9 + noise(n, 30) * 1.6
    pits = gaussian_filter((rng.random((n, n)) > 0.9992).astype(float), 1.6, mode="wrap"); h -= pits / pits.max() * 2.4
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)); gy = (np.roll(h, 1, 0) - np.roll(h, -1, 0)); s = np.sqrt((gx ** 2 + gy ** 2).mean()) * 3.2
    smear = noise(n, 26) * 0.45 + noise(n, 7, 5.0) * 0.30 + noise(n, 2.0, 14.0) * 0.22; smear = 1 / (1 + np.exp(-smear * 1.7))
    Image.fromarray((np.clip(np.stack((gx / s * 0.5 + 0.5, gy / s * 0.5 + 0.5, smear), -1), 0, 1) * 255).astype(np.uint8)).save(os.path.join(OUT, "relief.png"), optimize=True); print("relief.png")


import sys
for f in (train, pool, cloud, baths, gobo, relief):
    if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]: f()
