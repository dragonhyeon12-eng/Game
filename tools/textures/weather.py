#!/usr/bin/env python3
"""Prepares the shared surface textures (models/textures/<name>/) for the wear shader (scripts/render/look.gdshaderinc).

1. Flattens each colour map: the soft light and dark patches the size of a hand or bigger are taken out, because they
   come round again with every repeat of the texture and are what gives the repeat away. The shader puts patches back
   at the scale of the room, where they never line up.
2. Packs roughness into the normal map's unused blue channel (<name>_nr.png: red/green normal, blue roughness): one
   texture to read instead of two. Roughness also gets fine smears, so a floor's shine breaks up like a real one's.
3. Makes assets/surface/wear.png, the map all surfaces share (it tiles):
     red    soft blotches (dirt, fading)       green  smears and fingermarks (shine)
     blue   scratches and scuffs               alpha  runs and drips (they fall along V)

  python3 tools/textures/weather.py            run once; reads the originals, from git if they've already been packed
"""
import io, os, subprocess
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
TEX = os.path.join(ROOT, "models", "textures")
BEFORE = "12529b8"          # the last version with separate roughness files
# name: how much of the patchiness goes (0..1), its size (share of the texture), added roughness smears
SETS = {
    "asphalt": (0.9, 1 / 40, 0.10), "concrete": (0.9, 1 / 45, 0.12), "plaster": (0.95, 1 / 60, 0.08),
    "wallpaper": (0.9, 1 / 30, 0.08), "metal": (0.8, 1 / 24, 0.14), "wood": (0.5, 1 / 10, 0.10),
    "carpet": (0.7, 1 / 24, 0.0), "pavers": (0.8, 1 / 8, 0.08), "tiles_ceiling": (0.5, 1 / 8, 0.03),
    "tiles_floor": (0.7, 1 / 8, 0.09), "tiles_pool": (0.7, 1 / 8, 0.05), "fabric": (0.0, 1, 0.02),
    "grass": (0.5, 1 / 24, 0.0), "marble": (0.0, 1, 0.06), "stone": (0.0, 1, 0.08), "woodgrain": (0.0, 1, 0.08),
}
rng = np.random.default_rng(11)


def original(name, what):
    path = f"models/textures/{name}/{name}_{what}.png"
    data = subprocess.run(["git", "show", f"{BEFORE}:{path}"], cwd=ROOT, capture_output=True, check=True).stdout
    return np.asarray(Image.open(io.BytesIO(data)).convert("RGB")).astype(np.float64) / 255


def blur(a, sigma):
    """Gaussian blur that wraps round (sigma in pixels)."""
    h, w = a.shape[:2]
    y, x = np.fft.fftfreq(h)[:, None], np.fft.fftfreq(w)[None]
    g = np.exp(-2 * (np.pi * sigma) ** 2 * (x * x + y * y))
    f = np.fft.fft2(a, axes=(0, 1))
    return np.real(np.fft.ifft2(f * (g[..., None] if a.ndim == 3 else g), axes=(0, 1)))


def cloud(h, w, slope, lo=1.0, hi=1e9, stretch=(1.0, 1.0)):
    """Tiling noise, 0..1, flat histogram: `slope` = how much bigger shapes outweigh small ones; lo..hi: cycles across."""
    n = np.fft.fft2(rng.standard_normal((h, w)))
    y, x = np.fft.fftfreq(h)[:, None] * h * stretch[0], np.fft.fftfreq(w)[None] * w * stretch[1]
    r = np.hypot(x, y)
    amp = np.where((r >= lo) & (r <= hi), 1 / np.maximum(r, 1) ** slope, 0)
    v = np.real(np.fft.ifft2(n * amp))
    rank = np.empty(v.size)
    rank[np.argsort(v, axis=None)] = np.linspace(0, 1, v.size)
    return rank.reshape(h, w)


def save(a, path):
    mode = {2: "L"}.get(a.ndim, "RGBA" if a.shape[-1] == 4 else "RGB")
    Image.fromarray(np.clip(a * 255 + 0.5, 0, 255).astype(np.uint8), mode).save(path, optimize=True)


def pack():
    for name, (flat, size, smear) in SETS.items():
        d, n, r = original(name, "diff"), original(name, "nor_gl"), original(name, "rough")[..., 1]
        h, w = d.shape[:2]
        if flat:
            low = blur(d, w * size)
            d = d * (1 - flat + flat * d.mean((0, 1)) / np.maximum(low, 0.02))
        if smear:
            s = cloud(*r.shape, 1.5, 3) * 0.7 + cloud(*r.shape, 0.9, 20) * 0.3
            r = r + (s - 0.5) * 2 * smear
        out = os.path.join(TEX, name, name)
        save(d, out + "_diff.png")
        save(np.dstack([n[..., 0], n[..., 1], np.clip(r, 0.03, 1)]), out + "_nr.png")
        print(name, "diff %.3f -> %.3f" % (blur(original(name, "diff"), w / 24).std(), blur(d, w / 24).std()))


def scratches(size):
    im = Image.new("L", (size * 3, size * 3), 0)
    dr = ImageDraw.Draw(im)
    for _ in range(170):
        x, y = rng.uniform(size, 2 * size, 2)
        a, bend = rng.uniform(0, np.pi), rng.normal(0, 0.012)
        long, light = rng.lognormal(4.0, 0.7), int(rng.uniform(50, 255))
        pts = []
        for _ in range(int(long / 6) + 2):
            pts.append((x, y))
            x, y, a = x + 6 * np.cos(a), y + 6 * np.sin(a), a + bend + rng.normal(0, 0.03)
        for ox in (-size, 0, size):
            for oy in (-size, 0, size):
                dr.line([(p[0] + ox, p[1] + oy) for p in pts], fill=light, width=1 if light < 200 else 2)
    im = im.crop((size, size, 2 * size, 2 * size)).filter(ImageFilter.GaussianBlur(0.6))
    scuffs = np.clip((cloud(size, size, 1.2, 6, stretch=(1, 0.35)) - 0.9) * 10, 0, 1) * cloud(size, size, 0.4, 60)
    return np.clip(np.asarray(im) / 255 + scuffs * 0.6, 0, 1)


def wear(size=512):
    blotch = cloud(size, size, 1.6, 1) * 0.75 + cloud(size, size, 0.8, 12) * 0.25
    smears = cloud(size, size, 1.3, 4, stretch=(1, 0.6)) * 0.6 + cloud(size, size, 0.7, 40) * 0.4
    # runs: long down V, only where a leak starts
    runs = cloud(size, size, 1.0, 6, stretch=(9, 1)) ** 3 * (0.35 + 0.65 * cloud(size, size, 1.5, 1, 6, (3, 1)))
    save(np.dstack([blotch, smears, scratches(size), runs]), os.path.join(ROOT, "assets", "surface", "wear.png"))


if __name__ == "__main__":
    pack()
    wear()
