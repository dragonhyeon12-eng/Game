#!/usr/bin/env python3
"""Level 0 (the yellow rooms) material set: wallpaper, carpet, ceiling tile and a macro grime map.

Everything is generated here, from seeded noise, so it is original and repeatable:
    python3 tools/textures/level0_pbr.py [out_dir]          (default: assets/level0)

Each material is two files:
    <name>_albedo.png   sRGB base colour (no lighting baked in: no shadows, no highlights)
    <name>_nrh.png      R,G = tangent-space normal X,Y (OpenGL: +Y up), B = roughness, A = height
(normal Z is rebuilt in the shader). The grime map is a plain data texture (see grime()).

Physical sizes (the shader must use the same):
    wallpaper   1.00 m x 0.50 m   two 0.5 m strips, drop-matched, seams at u = 0 and 0.5 m
    carpet      0.80 m x 0.80 m
    ceiling     0.60 m x 0.60 m   one whole lay-in tile, bevelled edges (the shader rotates it per tile)
    paint       0.50 m x 0.50 m   the office's painted plasterboard: roller stipple, a little orange peel
    carpet tile 0.50 m x 0.50 m   one office carpet tile (the shader turns them a quarter each, like they're laid)
    block       0.80 m x 0.40 m   painted concrete blockwork, 400 x 200 mm modules, half-bond
    slab        2.00 m x 2.00 m   the maintenance wing's floor: power-floated concrete, sealed, worn
    grime       tileable, any size (sampled at 9.7 m and 23.3 m)
All tile (wrap) seamlessly except the ceiling tile and the carpet tile, which are one tile each.
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "..", "assets", "level0")


# ---------------------------------------------------------------- noise helpers (all periodic)

def _freqs(h, w):
    fy = np.fft.fftfreq(h)[:, None] * h
    fx = np.fft.fftfreq(w)[None, :] * w
    return fx, fy


def spectral(h, w, beta, seed, fmin=0.0, fmax=None, sx=1.0, sy=1.0):
    """Power-law noise (1/f^beta in power), periodic. sx/sy stretch the spectrum (anisotropy)."""
    rng = np.random.default_rng(seed)
    fx, fy = _freqs(h, w)
    f = np.sqrt((fx * sx) ** 2 + (fy * sy) ** 2)
    amp = np.zeros_like(f)
    nz = f > 0
    amp[nz] = f[nz] ** (-beta / 2.0)
    if fmin:
        amp *= np.clip((f - fmin * 0.5) / (fmin * 0.5 + 1e-9), 0, 1)
    if fmax:
        amp *= np.exp(-((f / fmax) ** 2))
    spec = amp * np.exp(2j * np.pi * rng.random((h, w)))
    n = np.fft.ifft2(spec).real
    return norm(n)


def norm(a, lo_pct=0.5, hi_pct=99.5):
    lo, hi = np.percentile(a, [lo_pct, hi_pct])
    return np.clip((a - lo) / (hi - lo + 1e-12), 0, 1)


def blur(a, sigma):
    """Periodic gaussian blur (sigma in px), per channel."""
    if sigma <= 0:
        return a
    h, w = a.shape[:2]
    fx, fy = np.fft.fftfreq(w)[None, :], np.fft.fftfreq(h)[:, None]
    g = np.exp(-2 * (np.pi ** 2) * (sigma ** 2) * (fx ** 2 + fy ** 2))
    if a.ndim == 2:
        return np.fft.ifft2(np.fft.fft2(a) * g).real
    return np.stack([np.fft.ifft2(np.fft.fft2(a[..., c]) * g).real for c in range(a.shape[2])], -1)


def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def normals(height, strength, wrap=True):
    """Height (0..1) -> tangent-space normal, OpenGL convention (+Y = up the image)."""
    if wrap:
        dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * 0.5
        dy = (np.roll(height, 1, 0) - np.roll(height, -1, 0)) * 0.5      # row up = +v
    else:
        dy, dx = np.gradient(height)
        dy = -dy
    nx, ny, nz = -dx * strength, -dy * strength, np.ones_like(height)
    l = np.sqrt(nx * nx + ny * ny + nz * nz)
    return nx / l, ny / l


def srgb_u8(rgb):
    return (np.clip(rgb, 0, 1) * 255 + 0.5).astype(np.uint8)


def save_albedo(name, rgb):
    Image.fromarray(srgb_u8(rgb), "RGB").save(os.path.join(OUT, name + "_albedo.png"), optimize=True)


def save_nrh(name, height, strength, rough, wrap=True):
    nx, ny = normals(height, strength, wrap)
    rgba = np.stack([nx * 0.5 + 0.5, ny * 0.5 + 0.5, np.clip(rough, 0, 1), np.clip(height, 0, 1)], -1)
    Image.fromarray(srgb_u8(rgba), "RGBA").save(os.path.join(OUT, name + "_nrh.png"), optimize=True)


def hex_rgb(h):
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)])


# ---------------------------------------------------------------- wallpaper

def wallpaper():
    """Mono-yellow vinyl-coated paper: 62.5 mm vertical stripe repeat - a broad band carrying a chain of small
    lozenges, then a pair of hairline pinstripes. Printed in two tones only a few percent apart, the way old
    office wallpaper is. Two 0.5 m strips, the second dropped half a repeat. Fibre, ink-density drift and a
    lifted seam at each strip edge."""
    W, H = 1024, 512                       # 1024 px per metre
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float64)
    strip = (xx >= 512).astype(np.float64)
    lx = xx % 512                           # within the strip
    ly = (yy + strip * 32) % 512            # drop match: second strip shifted half a motif
    px = lx % 64                            # stripe repeat
    py = ly % 64                            # motif repeat (down the band)

    # broad band 6..42 px, pinstripes at 48 and 55
    band = smoothstep(5.0, 7.0, px) * (1 - smoothstep(41.0, 43.0, px))
    pin = np.exp(-((px - 48.0) / 0.9) ** 2) + np.exp(-((px - 55.0) / 0.9) ** 2)
    # lozenges centred in the band, with a tiny dot between them
    dxl, dyl = np.abs(px - 24.0), np.abs(py - 32.0)
    loz_d = dxl / 8.0 + dyl / 13.0                                    # diamond metric
    loz = smoothstep(1.02, 0.9, loz_d) - 0.75 * smoothstep(0.62, 0.5, loz_d)       # outlined diamond, filled pale
    dot = smoothstep(2.6, 1.6, np.sqrt((px - 24.0) ** 2 + (py - 0.0) ** 2)) + smoothstep(2.6, 1.6, np.sqrt((px - 24.0) ** 2 + (py - 64.0) ** 2))
    motif = np.clip(loz + dot, 0, 1)
    motif = blur(motif, 0.6)

    # ink density drifts (printing rollers are never even) and the paper has fibre
    drift = spectral(H, W, 2.0, 11, fmax=6)
    fibre = spectral(H, W, 1.0, 12, fmin=40, sx=1.0, sy=0.35)       # fibres run a little vertical
    mottle = spectral(H, W, 1.6, 13, fmax=60)

    base = hex_rgb("cdb05e")                                         # the yellow
    band_c = hex_rgb("d4b867")
    ink = hex_rgb("b5974a")                                          # pinstripes / lozenge outline
    col = base[None, None, :] * np.ones((H, W, 1))
    col = col * (1 - band[..., None] * 0.6) + band_c * (band[..., None] * 0.6)
    ink_amt = np.clip(pin * 0.55 + motif * 0.5, 0, 1) * (0.75 + 0.5 * drift)[..., None].squeeze(-1)
    col = col * (1 - ink_amt[..., None]) + ink * ink_amt[..., None]
    col *= (0.975 + 0.05 * mottle)[..., None]
    col *= (0.985 + 0.03 * fibre)[..., None]

    # seams: a hairline gap and the paper edge lifting a little either side
    sd = np.minimum(np.abs(xx - 0.0), np.minimum(np.abs(xx - 512.0), np.abs(xx - 1024.0)))
    gap = np.exp(-(sd / 0.7) ** 2)
    col *= (1 - 0.28 * gap)[..., None]

    height = 0.45 + 0.12 * fibre + 0.10 * mottle + 0.18 * ink_amt
    lift = np.exp(-(sd / 3.5) ** 2) * 0.35 - gap * 0.45
    height = np.clip(height + lift, 0, 1)
    rough = 0.80 + 0.05 * fibre - 0.12 * ink_amt
    save_albedo("l0_wallpaper", col)
    save_nrh("l0_wallpaper", height, 2.2, rough)


# ---------------------------------------------------------------- carpet

def carpet():
    """Commercial loop-pile carpet, heathered: three yarn tones twisted together, rows of loops, crushed in
    places, fluff between. 0.8 m square."""
    N = 1024
    rng = np.random.default_rng(21)
    count = 56000
    ys = rng.integers(0, N, count)
    xs = rng.integers(0, N, count)
    amp = rng.uniform(0.55, 1.0, count)
    tones = np.array([hex_rgb("7b6136"), hex_rgb("957844"), hex_rgb("5f4a29"), hex_rgb("a88b52")])
    pick = rng.choice(4, count, p=[0.4, 0.3, 0.2, 0.1])
    hgt = np.zeros((N, N))
    col = np.zeros((N, N, 3))
    wsum = np.zeros((N, N))
    np.add.at(hgt, (ys, xs), amp)
    np.add.at(wsum, (ys, xs), 1.0)
    for c in range(3):
        np.add.at(col[..., c], (ys, xs), tones[pick][:, c])
    hgt = blur(hgt, 1.7)
    colb = blur(col, 2.2)
    wb = blur(wsum, 2.2)
    alb = colb / np.maximum(wb, 1e-4)[..., None]
    # loop rows (tufting gauge ~4 mm) and a slight crush pattern
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float64)
    rows = 0.5 + 0.5 * np.sin(2 * np.pi * xx / 5.12 + 0.6 * spectral(N, N, 2.0, 22, fmax=8) * 6.0)
    crush = spectral(N, N, 2.4, 23, fmax=10)
    fuzz = spectral(N, N, 0.8, 24, fmin=200)
    h = norm(hgt) * 0.7 + rows * 0.18 + fuzz * 0.12
    h *= 0.75 + 0.25 * crush
    h = norm(h)
    cav = 0.72 + 0.28 * h                                           # deep between loops: darker (it's the yarn itself, in shade)
    alb = alb * cav[..., None] * (0.94 + 0.12 * spectral(N, N, 2.0, 25, fmax=12))[..., None]
    rough = 0.93 + 0.05 * (1 - h)
    save_albedo("l0_carpet", alb)
    save_nrh("l0_carpet", h, 3.2, rough)


# ---------------------------------------------------------------- ceiling tile

def ceiling_tile():
    """A 600 mm mineral-fibre lay-in tile: the fissured, pin-perforated face, the factory bevel round the edge."""
    N = 1024                                                         # 1.7 px per mm
    S = 2                                                            # draw fissures supersampled
    rng = np.random.default_rng(31)
    def mask(draw_fn):
        canvas = Image.new("L", (N * S, N * S), 0)
        draw_fn(ImageDraw.Draw(canvas))
        return np.asarray(canvas.resize((N, N), Image.LANCZOS).filter(ImageFilter.GaussianBlur(0.6)), dtype=np.float64) / 255.0

    def fissures(d):            # short wandering grooves, about a millimetre wide
        for _ in range(1500):
            x, y = rng.uniform(0, N * S), rng.uniform(0, N * S)
            ang = rng.uniform(0, 2 * np.pi)
            pts = [(x, y)]
            for _ in range(rng.integers(2, 6)):
                ang += rng.normal(0, 0.8)
                ln = rng.uniform(3, 8) * S
                x, y = x + np.cos(ang) * ln, y + np.sin(ang) * ln
                pts.append((x, y))
            d.line(pts, fill=int(rng.uniform(150, 255)), width=int(rng.uniform(1.1, 2.2) * S), joint="curve")

    def pins(d):                # the needle perforations
        for _ in range(5200):
            x, y = rng.uniform(0, N * S), rng.uniform(0, N * S)
            r = rng.uniform(0.7, 1.3) * S
            d.ellipse([x - r, y - r, x + r, y + r], fill=255)

    fis = mask(fissures)
    pin = mask(pins)
    holes = np.clip(fis + pin, 0, 1)
    grain = spectral(N, N, 1.1, 32, fmin=60)
    lumps = spectral(N, N, 2.2, 33, fmax=30)
    # bevel: 9 mm wide, rounded
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float64)
    e = np.minimum(np.minimum(xx, N - 1 - xx), np.minimum(yy, N - 1 - yy))
    bevel = smoothstep(0.0, 16.0, e)
    h = (0.78 + 0.10 * grain + 0.08 * lumps - 0.35 * fis - 0.5 * pin)
    h = h * (0.25 + 0.75 * bevel)
    h = np.clip(h, 0, 1)
    base = hex_rgb("dcd7c4")
    alb = base[None, None, :] * (0.95 + 0.07 * grain + 0.04 * lumps)[..., None]
    alb *= (1 - 0.16 * fis - 0.3 * pin)[..., None]                   # grooves read by their shading, not ink
    alb *= (0.9 + 0.1 * bevel)[..., None]
    rough = 0.94 - 0.03 * grain
    save_albedo("l0_tile", alb)
    save_nrh("l0_tile", h, 3.0, rough, wrap=False)


# ---------------------------------------------------------------- office: paint on plasterboard

def paint():
    """Emulsion on plasterboard, rollered: a fine stipple, a softer orange peel, faint lap marks running up
    the wall where the roller overlapped. Near-white: the office's walls are tinted from it."""
    N = 512                                                          # 1 px per mm
    stip = spectral(N, N, 0.6, 51, fmin=90)
    peel = spectral(N, N, 1.8, 52, fmin=10, fmax=70)
    laps = spectral(N, N, 2.0, 53, sx=0.08, sy=1.0, fmax=14)         # vertical lap bands
    blotch = spectral(N, N, 2.4, 54, fmax=6)
    h = norm(0.55 * peel + 0.3 * stip + 0.15 * laps)
    base = hex_rgb("d9d6cd")
    alb = base[None, None, :] * (0.985 + 0.02 * laps + 0.015 * blotch - 0.012 * stip)[..., None]
    rough = 0.74 - 0.08 * peel + 0.04 * stip
    save_albedo("l0_paint", alb)
    save_nrh("l0_paint", h, 1.4, rough)


# ---------------------------------------------------------------- office: carpet tile

def carpet_tile():
    """A 500 mm commercial carpet tile: tight cut-loop in a cool grey-blue, the tufting rows running one way
    (so tiles laid quarter-turned read as a faint chequer), a firmer bound edge, and a little wear."""
    N = 512
    rng = np.random.default_rng(61)
    count = 30000
    ys = rng.integers(0, N, count)
    xs = rng.integers(0, N, count)
    tones = np.array([hex_rgb("3e4650"), hex_rgb("4c5560"), hex_rgb("313840"), hex_rgb("5e646b")])
    pick = rng.choice(4, count, p=[0.42, 0.28, 0.22, 0.08])
    hgt = np.zeros((N, N))
    col = np.zeros((N, N, 3))
    wsum = np.zeros((N, N))
    np.add.at(hgt, (ys, xs), rng.uniform(0.6, 1.0, count))
    np.add.at(wsum, (ys, xs), 1.0)
    for c in range(3):
        np.add.at(col[..., c], (ys, xs), tones[pick][:, c])
    hgt = blur(hgt, 1.2)
    alb = blur(col, 1.5) / np.maximum(blur(wsum, 1.5), 1e-4)[..., None]
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float64)
    rows = 0.5 + 0.5 * np.sin(2 * np.pi * yy / 3.4 + 2.0 * spectral(N, N, 2.0, 62, fmax=6))
    fuzz = spectral(N, N, 0.8, 63, fmin=120)
    e = np.minimum(np.minimum(xx, N - 1 - xx), np.minimum(yy, N - 1 - yy))
    edge = smoothstep(0.0, 5.0, e)
    h = norm(norm(hgt) * 0.55 + rows * 0.3 + fuzz * 0.15) * (0.55 + 0.45 * edge)
    alb = alb * (0.78 + 0.22 * h)[..., None] * (0.96 + 0.06 * spectral(N, N, 2.0, 64, fmax=8))[..., None]
    rough = 0.9 + 0.06 * (1 - h)
    save_albedo("l0_carpet_tile", alb)
    save_nrh("l0_carpet_tile", h, 2.6, rough, wrap=False)


# ---------------------------------------------------------------- maintenance: painted blockwork

def block():
    """Concrete blocks, 390 x 190 mm with 10 mm struck joints, laid half-bond, under two coats of grey paint:
    the block's open texture still shows through, the joints are a shallow groove, the odd chip."""
    W, H = 1024, 512                                                 # 1.28 px per mm
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float64)
    mod_w, mod_h = 512.0, 256.0                                      # 400 x 200 mm in px
    course = np.floor(yy / mod_h)
    off = (course % 2) * (mod_w * 0.5)
    bx = (xx + off) % mod_w
    by = yy % mod_h
    jd = np.minimum(np.minimum(bx, mod_w - bx), np.minimum(by, mod_h - by))     # distance to a joint (px)
    joint = 1 - smoothstep(4.0, 8.0, jd)
    pores = spectral(H, W, 0.7, 71, fmin=80)
    face = spectral(H, W, 1.9, 72, fmax=40)
    blk = np.floor((xx + off) / mod_w) + course * 7
    per = (np.sin(blk * 12.9898) * 43758.5453) % 1.0                 # per-block shade
    chips = smoothstep(0.86, 0.95, spectral(H, W, 1.2, 73, fmin=20, fmax=120)) * smoothstep(10.0, 3.0, jd)
    h = 0.62 + 0.12 * face + 0.18 * pores - 0.42 * joint - 0.25 * chips
    h = np.clip(h, 0, 1)
    base = hex_rgb("a4a6a2")
    alb = base[None, None, :] * (0.95 + 0.05 * per + 0.04 * face - 0.05 * (1 - pores))[..., None]
    alb *= (1 - 0.1 * joint - 0.12 * chips)[..., None]
    rough = 0.72 + 0.12 * (1 - pores) + 0.1 * joint
    save_albedo("l0_block", alb)
    save_nrh("l0_block", h, 2.0, rough)


# ---------------------------------------------------------------- maintenance: concrete slab

def slab():
    """A power-floated concrete floor, sealed long ago: trowel swirls, fine aggregate showing where the seal
    has worn, hairline shrinkage cracks, rust and oil marks. 2 m square."""
    N = 1024                                                         # 2 mm per px
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float64)
    swirl_f = spectral(N, N, 2.2, 81, fmax=10)
    ang = np.arctan2(np.sin(yy / N * 2 * np.pi * 3 + swirl_f * 6), np.cos(xx / N * 2 * np.pi * 3 + swirl_f * 6))
    swirls = 0.5 + 0.5 * np.sin(ang * 9.0 + swirl_f * 20.0)
    swirls = 0.5 + (swirls - 0.5) * 0.45
    agg = smoothstep(0.7, 0.9, spectral(N, N, 0.6, 82, fmin=150))
    cloud = spectral(N, N, 2.4, 83, fmax=12)
    wear = smoothstep(0.55, 0.85, spectral(N, N, 2.0, 84, fmax=16))
    rng = np.random.default_rng(85)
    canvas = Image.new("L", (N, N), 0)
    d = ImageDraw.Draw(canvas)
    for _ in range(9):                                               # hairline cracks, wandering
        x, y = rng.uniform(0, N), rng.uniform(0, N)
        a = rng.uniform(0, 2 * np.pi)
        pts = [(x, y)]
        for _ in range(rng.integers(14, 34)):
            a += rng.normal(0, 0.12)
            step = rng.uniform(5, 11)
            x, y = x + np.cos(a) * step + rng.normal(0, 1.2), y + np.sin(a) * step + rng.normal(0, 1.2)
            pts.append((x, y))
        d.line(pts, fill=255, width=1)
    crack = np.asarray(canvas.filter(ImageFilter.GaussianBlur(0.7)), dtype=np.float64) / 255.0
    stain = smoothstep(0.72, 0.9, spectral(N, N, 2.6, 86, fmax=9))
    h = np.clip(0.6 + 0.08 * swirls + 0.1 * cloud + 0.12 * agg * wear - 0.5 * crack, 0, 1)
    base = hex_rgb("8d8b85")
    alb = base[None, None, :] * (0.9 + 0.12 * cloud + 0.03 * swirls)[..., None]
    alb = alb * (1 - 0.1 * agg[..., None] * wear[..., None]) + hex_rgb("b3aea3") * (0.08 * agg * wear)[..., None]
    alb *= (1 - 0.35 * crack)[..., None]
    alb = alb * (1 - stain[..., None] * 0.12) + hex_rgb("5a4a38") * (stain * 0.06)[..., None]
    rough = 0.45 + 0.3 * wear + 0.1 * (1 - swirls) * 0.5 + 0.15 * crack - 0.1 * stain
    save_albedo("l0_slab", alb)
    save_nrh("l0_slab", h, 1.6, rough)


# ---------------------------------------------------------------- grime

def grime():
    """Macro variation, tileable, sampled huge in world space so nothing repeats where you can see it:
        R  broad blotches (age, uneven fading, dirt)
        G  a smooth field the shader thresholds into water stains with tide-line rims
        B  vertical streak field (sampled stretched: drips down walls, wear lanes on carpet)
        A  medium breakup noise"""
    N = 1024
    r = spectral(N, N, 2.3, 41, fmax=40)
    g = blur(spectral(N, N, 2.6, 42, fmax=18), 2.0)
    g = norm(g)
    b = spectral(N, N, 1.6, 43, sx=1.0, sy=0.06, fmax=120)       # long in y
    a = spectral(N, N, 1.4, 44, fmin=12, fmax=220)
    rgba = np.stack([r, g, b, a], -1)
    Image.fromarray(srgb_u8(rgba), "RGBA").save(os.path.join(OUT, "l0_grime.png"), optimize=True)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    only = set(sys.argv[2:])
    for fn in (wallpaper, carpet, ceiling_tile, paint, carpet_tile, block, slab, grime):
        if only and fn.__name__ not in only:
            continue
        fn()
        print("made", fn.__name__)
