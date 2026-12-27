#!/usr/bin/env python3
"""Makes assets/surface/ripple.png: a tiling relief of small waves on still water (red, green: slope; blue: height).
The shaders slide two copies of it across each other (scripts/render/wet.gdshaderinc). Run: python3 tools/textures/ripples.py"""
import os
import numpy as np
from PIL import Image

N = 256
rng = np.random.default_rng(11)
y, x = np.mgrid[0:N, 0:N] / N * 2 * np.pi
h = np.zeros((N, N)); gx = np.zeros_like(h); gy = np.zeros_like(h)
for _ in range(90):
    k = rng.normal(size=2); k = np.round(k / np.linalg.norm(k) * rng.uniform(2, 17)).astype(int)      # whole waves, so it tiles
    m = np.hypot(*k)
    if m < 1.5:
        continue
    a = m ** -1.35; p = rng.uniform(0, 2 * np.pi); f = k[0] * x + k[1] * y + p
    h += a * np.sin(f); gx += a * k[0] * np.cos(f); gy += a * k[1] * np.cos(f)
s = 3.2 * max(gx.std(), gy.std())
out = np.stack([-gx / s, -gy / s, h / (3.2 * h.std())], -1)
img = Image.fromarray((np.clip(out * 0.5 + 0.5, 0, 1) * 255).round().astype(np.uint8))
img.save(os.path.join(os.path.dirname(__file__), "../../assets/surface/ripple.png"), optimize=True)
