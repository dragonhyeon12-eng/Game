"""Clouds, as pictures: a handful of single ones, and a sea of them from above (all round, for the room). clouds.py single|sea|all
Not Blender: each is a block of vapour, thinned by noise, with light let down through it and then looked through."""
import sys, os, math
import numpy as np
from PIL import Image
from scipy.ndimage import zoom, gaussian_filter
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "places")
W, H, D = 512, 320, 128
_noise = None


def billow(rng):
    """Cauliflower noise: rounded bumps with creases between, at five sizes, in a block that repeats."""
    out = np.zeros((D, H, W), np.float32); amp = 1.0; whole = 0.0
    for k in range(5):
        n = 2 ** k; a = rng.random((2 * n + 1, 5 * n + 1, 8 * n + 1), np.float32); a[-1] = a[0]; a[:, -1] = a[:, 0]; a[:, :, -1] = a[:, :, 0]
        b = zoom(a, (D / a.shape[0], H / a.shape[1], W / a.shape[2]), order=3 if k < 4 else 1, mode="grid-wrap", grid_mode=True)[:D, :H, :W]
        out += amp * np.clip(1 - np.abs(2 * b - 1), 0, 1) ** 1.4; whole += amp; amp *= 0.55
    return out / whole


def puff(seed, flat=0.0, wide=1.0):
    """One cloud: colour (0..1, sun and shade apart) and how much of it there is. -> sun, sky, alpha"""
    global _noise
    if _noise is None: _noise = billow(np.random.default_rng(5))
    rng = np.random.default_rng(seed); z, y, x = np.meshgrid(np.arange(D, dtype=np.float32), np.arange(H, dtype=np.float32), np.arange(W, dtype=np.float32), indexing="ij", sparse=True)
    base = H * 0.70; f = np.full((D, H, W), -1.0, np.float32); big = rng.uniform(0.40, 0.60)
    for i in range(15):
        t = rng.uniform(-1, 1); k = max(0.0, 1 - abs(t * 0.5 + 0.5 - big) * 1.7); r = (26 + 62 * k ** 1.3 * rng.uniform(0.75, 1.05)) * (1 - 0.25 * flat)
        cx = W * 0.5 + t * W * 0.33 * wide; cy = base - r * 0.55 - k * rng.uniform(0, 62) * (1 - 0.7 * flat); cz = D * 0.5 + rng.uniform(-1, 1) * 22
        d = 1 - np.sqrt((x - cx) ** 2 + ((y - cy) * 1.08) ** 2 + ((z - cz) * 1.15) ** 2) / r
        f = np.logaddexp(f * 9, d * 9) / 9
    n = np.roll(_noise, tuple(int(q) for q in rng.integers(0, 300, 3)), (0, 1, 2))
    f = f + (n - 0.62) * 0.95 - np.clip((y - base) / 26, 0, 3) * 0.6                                        # (flat underneath)
    edge = np.minimum(np.minimum(x, W - 1 - x) / 40, np.minimum(y, H - 1 - y) / 30); f -= np.clip(1 - edge, 0, 1)
    dens = np.clip(f * 5.5, 0, 1).astype(np.float32); dens = gaussian_filter(dens, 0.7)
    tau = np.zeros_like(dens); up = np.zeros_like(dens); ax = az = 0.0                                      # light comes from up, left and a little in front
    for j in range(1, H):
        ax += 0.75; az += 0.55; sx, sz = int(ax), int(az); ax -= sx; az -= sz; a = tau[:, j - 1] + dens[:, j - 1]
        if sx: a = np.roll(a, sx, 1); a[:, :sx] = 0
        if sz: a = np.roll(a, sz, 0); a[:sz] = 0
        tau[:, j] = a; up[:, j] = up[:, j - 1] * 0.985 + dens[:, j - 1]
    sun = 0.62 * np.exp(-tau * 0.085) + 0.38 * np.exp(-tau * 0.016); sky = 0.35 + 0.65 * np.exp(-up * 0.018)
    t = np.ones((H, W), np.float32); s0 = np.zeros((H, W), np.float32); s1 = np.zeros((H, W), np.float32)
    for k in range(D):
        a = 1 - np.exp(-dens[k] * 0.16); s0 += t * a * sun[k]; s1 += t * a * sky[k]; t *= 1 - a
    al = 1 - t; al = np.clip(al * 1.02, 0, 1); return s0 / np.maximum(al, 1e-3), s1 / np.maximum(al, 1e-3), al


def paint(p, sunny, shade):
    s, k, a = p; s = np.clip(s * 1.15, 0, 1)[..., None]; k = np.clip(k, 0, 1)[..., None]
    c = np.array(shade) * (0.80 + 0.20 * k); return np.clip(c + (np.array(sunny) - c) * s ** 0.75, 0, 1), a


def spread(c, a):
    """Carry the colour out past the edge, so small sizes have no dark rim."""
    m = np.clip(a, 0, 1)[..., None]; w = m.copy(); o = c * m
    for s in (2, 6, 18, 60): g = gaussian_filter(c * m, (s, s, 0)); q = gaussian_filter(m, (s, s, 0)); o += g * (1 - np.clip(w, 0, 1)); w += q * (1 - np.clip(w, 0, 1))
    return np.where(m > 0.6, c, o / np.maximum(w, 1e-4))


def sea():
    w, h = 3072, 1536; e = (0.5 - (np.arange(h) + 0.5) / h) * 180; rng = np.random.default_rng(8)
    stops = [(-90, (0.80, 0.76, 0.92)), (-8, (0.82, 0.77, 0.93)), (0, (0.99, 0.90, 0.93)), (5, (0.96, 0.88, 0.96)), (16, (0.78, 0.80, 0.98)), (40, (0.52, 0.64, 0.95)), (90, (0.38, 0.50, 0.88))]
    im = np.stack([np.interp(e, [s[0] for s in stops], [s[1][k] for s in stops]) for k in range(3)], 1)[:, None].repeat(w, 1).astype(np.float32)
    keep = os.environ.get("CLOUDS_KEEP", "")                                                                 # (somewhere to keep the puffs while trying things)
    kinds = [tuple(q) for q in np.load(keep)["k"].astype(np.float32)] if keep and os.path.exists(keep) else [puff(700 + i, 0.75, 1.15) for i in range(9)]
    if keep and not os.path.exists(keep): np.savez(keep, k=np.array(kinds, np.float16))
    horizon = np.array((0.97, 0.89, 0.95))
    # elevation, width in degrees, how many, how lost in the haze
    for el, wd, cnt, lost in ((1.2, 9, 70, 0.80), (0.2, 13, 58, 0.66), (-1.6, 18, 46, 0.52), (-4.4, 26, 36, 0.38), (-8.5, 36, 28, 0.26), (-15, 50, 22, 0.15), (-25, 70, 18, 0.06), (-40, 95, 15, 0.0), (-60, 130, 12, 0.0)):
        for i in rng.permutation(cnt):
            a = (i + rng.uniform(-0.4, 0.4)) / cnt; s = wd * rng.uniform(0.75, 1.35); y0 = el + rng.uniform(-0.16, 0.10) * wd; pw = int(s / 360 * w); ph = int(pw * 0.5)
            c, al = paint(kinds[rng.integers(9)], (1.0, 0.975, 0.96), (0.74, 0.71, 0.90)); q = np.dstack([spread_cache(c, al), al]); q = np.asarray(Image.fromarray((q * 255).astype(np.uint8), "RGBA").resize((pw, ph), Image.LANCZOS), np.float32) / 255
            fade = np.clip(np.linspace(3.2, 0.0, ph), 0, 1)[:, None]                                        # (its foot sinks into the ones in front)
            top = int((0.5 - y0 / 180) * h - ph * 0.45); r0, r1 = max(top, 0), min(top + ph, h); cols = (int(a * w) + np.arange(pw)) % w
            if r1 <= r0: continue
            q = q[r0 - top:r1 - top]; m = (q[..., 3] * fade[r0 - top:r1 - top])[..., None]; part = im[r0:r1][:, cols]; im[r0:r1, cols] = part + (q[..., :3] * (1 - lost) + horizon * lost - part) * m
    im += rng.normal(0, 0.003, im.shape); Image.fromarray((np.clip(im, 0, 1) * 255 + 0.5).astype(np.uint8)).save(OUT + "/sky_sea.png")


_done = {}
def spread_cache(c, a):
    k = float(a.sum())
    if k not in _done: _done[k] = spread(c, a)
    return _done[k]


if __name__ == "__main__":
    what = sys.argv[-1]
    if what in ("single", "all"):
        for i, s in enumerate((301, 302, 303, 304)):
            c, a = paint(puff(s), (1.0, 0.995, 0.985), (0.70, 0.76, 0.90)); Image.fromarray((np.dstack([spread(c, a), a]) * 255 + 0.5).astype(np.uint8), "RGBA").save(OUT + "/cloud_%d.png" % i)
    if what in ("sea", "all"): sea()
